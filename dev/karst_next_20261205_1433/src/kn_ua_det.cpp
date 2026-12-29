// kn_ua_det.cpp -- DET, the propagator of expected cell numbers of line UA (design/D_UA_STAGE2A_r3.md 5.2; engine rules of alfakR f93b2d2).
// Plain C++ through Rcpp, no other package. Two .Call entries: the sparse kernel Q and the stepper. Built by R/kn_ua_det.R (R CMD SHLIB).
//
// Kernel: Q_ij = product over chromosomes of T(parent copy number, child copy number); T comes from the caller (karst_pij_cpp of the package, so Q_ii = P_i).
// Entries below `cut` are dropped. Stored by parent row (compressed): row i holds columns col[ptr[i] .. ptr[i+1]-1].
//
// One step (all karyotypes at once, from the counts at the start of the step):
//   d_i = min(dt * max(f_i, 0), 1) * x_i;  x_j <- x_j - d_j + sum_i 2 Q_ij d_i.
// Lost daughters of parent i: 2 d_i (1 - sum_j Q_ij); born daughters: 2 d_i. x and the running sums are divided by sum(x) when sum(x) exceeds `rescale_at`.
#include <Rcpp.h>
#include <algorithm>
#include <cmath>
#include <vector>

using namespace Rcpp;

extern "C" SEXP kn_ua_det_kernel(SEXP karyotypes_s, SEXP table_s, SEXP cut_s) {
  BEGIN_RCPP
  IntegerMatrix K(karyotypes_s);
  NumericMatrix T(table_s);
  const double cut = as<double>(cut_s);
  if (!(cut > 0.0)) stop("the cut must be above 0");
  const int n = K.nrow(), p = K.ncol();
  std::vector<int> k(static_cast<size_t>(n) * p);
  for (int i = 0; i < n; ++i) {
    for (int c = 0; c < p; ++c) {
      const int m = K(i, c);
      if (m == NA_INTEGER || m < 0 || m >= T.nrow()) stop("a copy number is outside the transition table");
      k[static_cast<size_t>(i) * p + c] = m;
    }
  }
  const int nchild = T.ncol();
  IntegerVector ptr(n + 1);
  std::vector<int> col;
  std::vector<double> val;
  ptr[0] = 0;
  for (int i = 0; i < n; ++i) {
    if (i % 64 == 0) checkUserInterrupt();
    const int* ki = &k[static_cast<size_t>(i) * p];
    for (int j = 0; j < n; ++j) {
      const int* kj = &k[static_cast<size_t>(j) * p];
      double prod = 1.0;
      for (int c = 0; c < p; ++c) {
        if (kj[c] >= nchild) { prod = 0.0; break; }
        prod *= T(ki[c], kj[c]);
        if (prod < cut) break;
      }
      if (prod >= cut) { col.push_back(j); val.push_back(prod); }
    }
    if (col.size() > static_cast<size_t>(2147483000)) stop("the kernel has too many entries");
    ptr[i + 1] = static_cast<int>(col.size());
  }
  return List::create(_["ptr"] = ptr, _["col"] = wrap(col), _["val"] = wrap(val));
  END_RCPP
}

extern "C" SEXP kn_ua_det_run(SEXP ptr_s, SEXP col_s, SEXP val_s, SEXP f_s, SEXP x0_s, SEXP dt_s, SEXP read_s, SEXP rescale_s) {
  BEGIN_RCPP
  IntegerVector ptr(ptr_s), col(col_s), read(read_s);
  NumericVector val(val_s), f(f_s), x0(x0_s);
  const double dt = as<double>(dt_s), rescale_at = as<double>(rescale_s);
  const int n = x0.size();
  if (f.size() != n || ptr.size() != n + 1) stop("the kernel, the values and the start have different sizes");
  if (read.size() < 1) stop("no step to read");
  for (int r = 0; r < read.size(); ++r) {
    if (read[r] < 1 || (r > 0 && read[r] <= read[r - 1])) stop("the steps to read must be increasing and at least 1");
  }
  std::vector<double> rate(n), stay(n, 0.0);
  for (int i = 0; i < n; ++i) {
    if (!R_finite(f[i]) || !R_finite(x0[i]) || x0[i] < 0.0) stop("values and start must be finite, the start not negative");
    rate[i] = std::min(dt * std::max(f[i], 0.0), 1.0);
    for (int e = ptr[i]; e < ptr[i + 1]; ++e) stay[i] += val[e];
  }
  std::vector<double> x(x0.begin(), x0.end()), next(n), d(n);
  double born = 0.0, lost = 0.0, divided = 0.0, log_scale = 0.0;
  const int last = read[read.size() - 1];
  NumericMatrix out(n, read.size());
  NumericVector born_at(read.size()), lost_at(read.size()), divided_at(read.size()), scale_at(read.size());
  int r = 0;
  for (int step = 1; step <= last; ++step) {
    if (step % 64 == 0) checkUserInterrupt();
    for (int i = 0; i < n; ++i) { d[i] = rate[i] * x[i]; next[i] = x[i] - d[i]; }
    for (int i = 0; i < n; ++i) {
      if (!(d[i] > 0.0)) continue;
      for (int e = ptr[i]; e < ptr[i + 1]; ++e) next[col[e]] += 2.0 * val[e] * d[i];
      born += 2.0 * d[i];
      lost += 2.0 * d[i] * (1.0 - stay[i]);
      divided += d[i];
    }
    x.swap(next);
    double total = 0.0;
    for (int i = 0; i < n; ++i) total += x[i];
    if (!R_finite(total)) stop("the expected cell numbers overflowed");
    if (total > rescale_at) {
      for (int i = 0; i < n; ++i) x[i] /= total;
      born /= total; lost /= total; divided /= total;
      log_scale += std::log(total);
    }
    if (step == read[r]) {
      for (int i = 0; i < n; ++i) out(i, r) = x[i];
      born_at[r] = born; lost_at[r] = lost; divided_at[r] = divided; scale_at[r] = log_scale;
      ++r;
    }
  }
  return List::create(_["x"] = out, _["born"] = born_at, _["lost"] = lost_at, _["divided"] = divided_at, _["log_scale"] = scale_at);
  END_RCPP
}
