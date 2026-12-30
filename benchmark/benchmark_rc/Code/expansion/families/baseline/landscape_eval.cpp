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
