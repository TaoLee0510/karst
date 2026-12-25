// Landscape families of round review_2026_12, shared by both simulators
// (sim/abm_alfak, sim/abm_karst) and by the truth used for scoring
// (landscape_eval.cpp). One definition of fitness for every use.
//
// Fitness is the per-day division rate of a karyotype k (copy numbers of n
// chromosomes). Families (sim/README.md, "Landscape families"):
//   0 G  Gaussian random field: sum over centroids r of sin(|k - r| / lambda),
//        scaled by 1 / (pi sqrt(n_waves)), written as each simulator writes
//        it so that both reproduce their original simulations bit for bit:
//        grf_style 1 (alfak's ABM): acc * (1 / (3.14159 * sqrt(n_waves)));
//        grf_style 0 (KARST's ABM): acc / (M_PI * sqrt(n_waves)).
//   1 A  additive optimum: f0 - scale * sum_c w_c (k_c - o_c)^2, with f0 chosen
//        so that the founder has fitness `founder_fitness` (R side).
//   2 E  pairwise epistasis: the A form plus sum over pairs (i, j) of
//        b_ij (k_i - 2)(k_j - 2).
//   3 D  dosage balance: f0 - scale * sum_c w_c (k_c / p - 1)^2
//        + sum_c bonus_c (k_c / p - 1), p = sum_c w_c k_c / sum_c w_c (the
//        weighted mean ploidy); chromosomes with min_cn_c = 2 are lethal when
//        monosomic (viability, below).
//   4 N  flat: f0 for every viable karyotype.
// The constants f0, scale, w, o, b, bonus and min_cn come from R
// (sim/landscape/landscape.R), which sets them from the truth alone.
//
// Viability: on top of each simulator's own copy-number rule, a karyotype with
// k_c < min_cn_c for any chromosome c is not viable (a daughter dies at
// birth). An empty min_cn means no extra rule.
#ifndef REVIEW_2026_12_LANDSCAPE_H
#define REVIEW_2026_12_LANDSCAPE_H

#include <Rcpp.h>
#include <cmath>
#include <string>
#include <vector>

namespace rvls {

struct Landscape {
  int family = -1;  // -1: none (the simulator's original GRF path)
  std::vector<std::vector<double>> centroids;
  double lambda = 1.0;
  int grf_style = 0;
  double f0 = 0.0;
  double scale = 0.0;
  std::vector<double> optimum, weight, bonus;
  std::vector<int> pair_i, pair_j;
  std::vector<double> pair_b;
  std::vector<int> min_cn;

  bool active() const { return family >= 0; }

  double fitness(const std::vector<int>& k) const {
    const std::size_t n = k.size();
    switch (family) {
    case 0: {
      if (lambda <= 0.0) return 0.0;
      double acc = 0.0;
      for (const auto& r : centroids) {
        double d2 = 0.0;
        for (std::size_t c = 0; c < n; ++c) {
          double diff = static_cast<double>(k[c]) - r[c];
          d2 += diff * diff;
        }
        acc += std::sin(std::sqrt(d2) / lambda);
      }
      if (grf_style == 1) {
        double fitness_scalar = 1 / (3.14159 * std::sqrt(static_cast<double>(centroids.size())));
        return acc * fitness_scalar;
      }
      return acc / (M_PI * std::sqrt(static_cast<double>(centroids.size())));
    }
    case 1:
    case 2: {
      double q = 0.0;
      for (std::size_t c = 0; c < n; ++c) {
        double diff = static_cast<double>(k[c]) - optimum[c];
        q += weight[c] * diff * diff;
      }
      double f = f0 - scale * q;
      if (family == 2) {
        for (std::size_t p = 0; p < pair_b.size(); ++p) {
          f += pair_b[p] * (k[pair_i[p]] - 2.0) * (k[pair_j[p]] - 2.0);
        }
      }
      return f;
    }
    case 3: {
      double wsum = 0.0, wk = 0.0;
      for (std::size_t c = 0; c < n; ++c) { wsum += weight[c]; wk += weight[c] * k[c]; }
      double ploidy = wk / wsum;
      if (ploidy <= 0.0) return -1.0;
      double imbalance = 0.0, gain = 0.0;
      for (std::size_t c = 0; c < n; ++c) {
        double rel = static_cast<double>(k[c]) / ploidy - 1.0;
        imbalance += weight[c] * rel * rel;
        gain += bonus[c] * rel;
      }
      return f0 - scale * imbalance + gain;
    }
    case 4:
      return f0;
    default:
      Rcpp::stop("Unknown landscape family %d.", family);
    }
    return 0.0;
  }

  bool viable(const std::vector<int>& k) const {
    if (min_cn.empty()) return true;
    for (std::size_t c = 0; c < k.size(); ++c) if (k[c] < min_cn[c]) return false;
    return true;
  }
};

// Read a landscape from its R list (sim/landscape/landscape.R:
// rv_landscape_for_cpp). An empty list gives an inactive landscape.
inline Landscape landscape_from_list(const Rcpp::List& x) {
  Landscape out;
  if (x.size() == 0) return out;
  out.family = Rcpp::as<int>(x["family"]);
  auto num = [&](const char* name) {
    Rcpp::NumericVector v = x[name];
    return std::vector<double>(v.begin(), v.end());
  };
  auto ints = [&](const char* name) {
    Rcpp::IntegerVector v = x[name];
    return std::vector<int>(v.begin(), v.end());
  };
  Rcpp::NumericMatrix cen = x["centroids"];
  for (int i = 0; i < cen.nrow(); ++i) {
    Rcpp::NumericVector row = cen.row(i);
    out.centroids.emplace_back(row.begin(), row.end());
  }
  out.lambda = Rcpp::as<double>(x["lambda"]);
  out.grf_style = Rcpp::as<int>(x["grf_style"]);
  out.f0 = Rcpp::as<double>(x["f0"]);
  out.scale = Rcpp::as<double>(x["scale"]);
  out.optimum = num("optimum");
  out.weight = num("weight");
  out.bonus = num("bonus");
  out.pair_i = ints("pair_i");  // 0-based
  out.pair_j = ints("pair_j");
  out.pair_b = num("pair_b");
  out.min_cn = ints("min_cn");
  if (out.family == 0 && out.centroids.empty()) Rcpp::stop("A GRF landscape needs centroids.");
  return out;
}

}  // namespace rvls

#endif
