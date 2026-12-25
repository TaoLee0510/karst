// Fitness and viability of karyotypes under a landscape of
// sim/landscape/landscape.h: the truth that scoring uses, from the same code
// the simulators run.
// [[Rcpp::plugins(cpp17)]]
#include <Rcpp.h>
#include "landscape.h"

// One fitness per row of `karyotypes` (integer copy numbers).
// [[Rcpp::export]]
Rcpp::NumericVector rv_landscape_fitness_cpp(Rcpp::List landscape, Rcpp::IntegerMatrix karyotypes) {
  const rvls::Landscape ls = rvls::landscape_from_list(landscape);
  if (!ls.active()) Rcpp::stop("The landscape has no family.");
  Rcpp::NumericVector out(karyotypes.nrow());
  std::vector<int> k(karyotypes.ncol());
  for (int i = 0; i < karyotypes.nrow(); ++i) {
    for (int c = 0; c < karyotypes.ncol(); ++c) k[c] = karyotypes(i, c);
    out[i] = ls.fitness(k);
  }
  return out;
}

// TRUE where the landscape's own viability rule (min_cn per chromosome) holds.
// [[Rcpp::export]]
Rcpp::LogicalVector rv_landscape_viable_cpp(Rcpp::List landscape, Rcpp::IntegerMatrix karyotypes) {
  const rvls::Landscape ls = rvls::landscape_from_list(landscape);
  Rcpp::LogicalVector out(karyotypes.nrow());
  std::vector<int> k(karyotypes.ncol());
  for (int i = 0; i < karyotypes.nrow(); ++i) {
    for (int c = 0; c < karyotypes.ncol(); ++c) k[c] = karyotypes(i, c);
    out[i] = ls.viable(k);
  }
  return out;
}

// karst_next (C2), DEFINITION.md section 11: the parts of the fitness of a mixture (family 9) or
// a driver layer (family 10), per karyotype, from the same code the simulators run. For any
// other family the background is the fitness, the weights are the single column 1, the dominant
// component is 1, H is 1, the multiplier is 1 and no event is active.
//   fitness     f_D(k)
//   background  f(k) (the fitness of the layer's background)
//   weights     n x J matrix of w_j(k) (J = 1 unless the landscape, or the background of a layer, is a mixture)
//   dominant    dom(k): 1-based; 1 for gate none (J = 1), 0 for gate global
//   height      H(k)
//   multiplier  product of the multipliers of the active events, the isolated one last
//   active      n x E integer matrix, 1 where an event is active (chromosome and context events)
//   isolated    0, +1 or -1: the isolated karyotype's state
// [[Rcpp::export]]
Rcpp::List rv_landscape_parts_cpp(Rcpp::List landscape, Rcpp::IntegerMatrix karyotypes) {
  const rvls::Landscape ls = rvls::landscape_from_list(landscape);
  if (!ls.active()) Rcpp::stop("The landscape has no family.");
  const bool layer = ls.family == 10;
  const rvls::Landscape& mixture = layer ? ls.drv_bg[0] : ls;
  const int n = karyotypes.nrow();
  const int J = static_cast<int>(mixture.n_weights());
  const int E = layer ? static_cast<int>(ls.drv_chr.size()) : 0;
  Rcpp::NumericVector fitness(n), background(n), height(n), multiplier(n);
  Rcpp::NumericMatrix weights(n, J);
  Rcpp::IntegerVector dominant(n), isolated(n);
  Rcpp::IntegerMatrix active(n, E);
  std::vector<int> k(karyotypes.ncol());
  std::vector<double> w(rvls::Landscape::kMaxJ);
  std::vector<int> act(E > 0 ? E : 1);
  for (int i = 0; i < n; ++i) {
    for (int c = 0; c < karyotypes.ncol(); ++c) k[c] = karyotypes(i, c);
    int dom = 0;
    double H = 1.0;
    mixture.mix_parts(k, w.data(), &dom, &H);
    for (int j = 0; j < J; ++j) weights(i, j) = w[j];
    dominant[i] = dom;
    height[i] = H;
    if (layer) {
      double bg = 0.0, mult = 1.0;
      int iso = 0;
      fitness[i] = ls.drv_eval(k, &bg, &mult, act.data(), &iso);
      background[i] = bg;
      multiplier[i] = mult;
      isolated[i] = iso;
      for (int e = 0; e < E; ++e) active(i, e) = act[e];
    } else {
      fitness[i] = ls.fitness(k);
      background[i] = fitness[i];
      multiplier[i] = 1.0;
      isolated[i] = 0;
    }
  }
  return Rcpp::List::create(Rcpp::Named("fitness") = fitness, Rcpp::Named("background") = background,
                            Rcpp::Named("weights") = weights, Rcpp::Named("dominant") = dominant,
                            Rcpp::Named("height") = height, Rcpp::Named("multiplier") = multiplier,
                            Rcpp::Named("active") = active, Rcpp::Named("isolated") = isolated);
}

// Test hook for check K2: the one-at-a-time hash of landscape.h on a vector of bytes (0..255),
// returned as a double (the 32-bit value).
// [[Rcpp::export]]
double rv_oaat_hash_cpp(Rcpp::IntegerVector bytes) {
  std::vector<unsigned char> b(bytes.begin(), bytes.end());
  return static_cast<double>(rvls::Landscape::oaat(b.data(), b.size()));
}

// Test hook for check K2: the hash B(salt, k) of an isolated-event landscape (family 10) for each row.
// [[Rcpp::export]]
Rcpp::NumericVector rv_iso_hash_cpp(Rcpp::List landscape, Rcpp::IntegerMatrix karyotypes, int salt) {
  const rvls::Landscape ls = rvls::landscape_from_list(landscape);
  if (ls.family != 10) Rcpp::stop("Not a driver layer.");
  Rcpp::NumericVector out(karyotypes.nrow());
  std::vector<int> k(karyotypes.ncol());
  for (int i = 0; i < karyotypes.nrow(); ++i) {
    for (int c = 0; c < karyotypes.ncol(); ++c) k[c] = karyotypes(i, c);
    out[i] = static_cast<double>(ls.iso_hash(static_cast<unsigned char>(salt), k));
  }
  return out;
}
