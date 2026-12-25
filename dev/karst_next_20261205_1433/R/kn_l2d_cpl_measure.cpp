// L2d, stage C, step C.3: the coupling measure of design/D2d_COUPLING_r2.md section 2.2, as sums.
//
// g, l: n x 22 matrices of the gain step and the loss step of each chromosome at each sampled karyotype,
// in true rates; NA where the step is not a step of a unit (a neighbour outside copy numbers 1 to 8 or
// outside the landscape's own bounds, or f <= 0 at the karyotype or at either neighbour). A unit is
// (karyotype, chromosome) with both steps finite. For every unit:
//   - the other chromosomes of the karyotype that are units, in chromosome order, go alternately to
//     half A (ranks 1, 3, 5, ...) and half B (ranks 2, 4, ...); levA and levB are the medians of the gain
//     and loss steps of each half; each half needs at least 3 sides, else the unit is left out of the
//     split sums;
//   - the plain level `lev` is the median of the gain and loss steps of all the other unit
//     chromosomes (at least 5 sides), G = g - lev, L = l - lev.
// The sums are those of section 2.2:
//   split   : s_num = sum [ (g - levB)(l - levA) + (l - levB)(g - levA) ],
//             s_den = sum [ (l - levA)(l - levB) + (g - levA)(g - levB) ]; cpl = s_num / s_den;
//   plain   : p_gl = sum G L, p_gg = sum G^2, p_ll = sum L^2 (cpl_slope, cpl_cor, the variance ratio).
// The median of an even number of values is the mean of the two middle ones, as R's `median`.
// Written from the note's definition, not copied from the prototype of step C.1.
// [[Rcpp::plugins(cpp17)]]
#include <Rcpp.h>
#include <algorithm>
#include <cmath>
#include <vector>

static double kn_median(std::vector<double>& v) {
  const std::size_t n = v.size();
  if (n == 0) return NA_REAL;
  std::sort(v.begin(), v.end());
  return (n % 2 == 1) ? v[n / 2] : 0.5 * (v[n / 2 - 1] + v[n / 2]);
}

// [[Rcpp::export]]
Rcpp::List kn_cpl_sums_cpp(Rcpp::NumericMatrix g, Rcpp::NumericMatrix l) {
  if (g.nrow() != l.nrow() || g.ncol() != l.ncol()) Rcpp::stop("g and l must have the same size.");
  const int n = g.nrow(), C = g.ncol();
  double s_num = 0.0, s_den = 0.0, p_gl = 0.0, p_gg = 0.0, p_ll = 0.0;
  double n_split = 0.0, n_plain = 0.0, n_units = 0.0;
  std::vector<double> a, b, all;
  std::vector<int> ok(static_cast<std::size_t>(C));
  for (int i = 0; i < n; ++i) {
    for (int c = 0; c < C; ++c) ok[static_cast<std::size_t>(c)] = (R_finite(g(i, c)) && R_finite(l(i, c))) ? 1 : 0;
    for (int c = 0; c < C; ++c) {
      if (!ok[static_cast<std::size_t>(c)]) continue;
      n_units += 1.0;
      const double gc = g(i, c), lc = l(i, c);
      a.clear(); b.clear(); all.clear();
      int rank = 0;
      for (int d = 0; d < C; ++d) {
        if (d == c || !ok[static_cast<std::size_t>(d)]) continue;
        ++rank;
        std::vector<double>& half = (rank % 2 == 1) ? a : b;
        half.push_back(g(i, d)); half.push_back(l(i, d));
        all.push_back(g(i, d)); all.push_back(l(i, d));
      }
      if (all.size() >= 5) {
        const double lev = kn_median(all);
        const double G = gc - lev, L = lc - lev;
        p_gl += G * L; p_gg += G * G; p_ll += L * L; n_plain += 1.0;
      }
      if (a.size() >= 3 && b.size() >= 3) {
        const double la = kn_median(a), lb = kn_median(b);
        s_num += (gc - lb) * (lc - la) + (lc - lb) * (gc - la);
        s_den += (lc - la) * (lc - lb) + (gc - la) * (gc - lb);
        n_split += 1.0;
      }
    }
  }
  return Rcpp::List::create(Rcpp::Named("s_num") = s_num, Rcpp::Named("s_den") = s_den,
                            Rcpp::Named("p_gl") = p_gl, Rcpp::Named("p_gg") = p_gg, Rcpp::Named("p_ll") = p_ll,
                            Rcpp::Named("n_split") = n_split, Rcpp::Named("n_plain") = n_plain,
                            Rcpp::Named("n_units") = n_units);
}
