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
// Families of the review expansion (E1, Code/expansion/families/README.md);
// codes 0-4 above are unchanged:
//   5 P  competing peaks: f0 + scale * sum over peaks r (the rows of
//        `centroids`) of exp(-|k - r|^2 / (2 lambda^2)): two peaks of equal
//        height `scale` and width `lambda` (copy-number units).
//   6 T  three-way epistasis: the A form plus sum over triplets t of trip_b_t
//        when all three designated events of t are present, 0 otherwise. An
//        event (chromosome trip_c, direction trip_d = +1 gain or -1 loss) is
//        present when trip_d * (k_c - 2) >= 1.
//   7 K  discrete multistate NK: f0 + scale * mean over chromosomes c of the
//        lookup value nk_table[c][k_c, k_nbr(c, 1), ..., k_nbr(c, K)], copy
//        numbers 1..n_states.
//   8 S  limiting-subunit dosage saturation: f0 + scale * sum over complexes j
//        of cx_weight_j * min(min over subunits u of j of
//        supply[k_sub_src(u)], cx_demand_j) / cx_demand_j, copy numbers
//        1..n_states.
// K and S are defined for copy numbers 1..n_states only: any other copy
// number gives fitness 0, and such karyotypes are not viable (min_cn 1,
// max_cn n_states; decision D1).
// The constants f0, scale, w, o, b, bonus and min_cn come from R
// (sim/landscape/landscape.R), which sets them from the truth alone.
//
// Viability: on top of each simulator's own copy-number rule, a karyotype with
// k_c < min_cn_c or k_c > max_cn_c for any chromosome c is not viable (a
// daughter dies at birth). An empty min_cn or max_cn means no extra rule.
#ifndef REVIEW_2026_12_LANDSCAPE_H
#define REVIEW_2026_12_LANDSCAPE_H

#include <Rcpp.h>
#include <algorithm>
#include <cmath>
#include <limits>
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
  // review expansion (E1), families 5-8
  std::vector<int> max_cn;
  std::vector<int> trip_c, trip_d;  // T: three per triplet (chromosome 0-based, direction)
  std::vector<double> trip_b;       // T: one per triplet
  int n_states = 0;                 // K, S: copy numbers 1..n_states
  std::vector<int> nk_nbr;          // K: n_nbr neighbours (0-based) per chromosome, by chromosome
  std::vector<double> nk_table;     // K: per chromosome a block of n_states^(n_nbr + 1) values
  std::vector<int> sub_src, sub_cx; // S: source chromosome and complex (0-based) of each subunit
  std::vector<double> cx_weight, cx_demand, supply;  // S: per complex; supply per copy number

  bool active() const { return family >= 0; }

  bool in_states(const std::vector<int>& k) const {
    for (int v : k) if (v < 1 || v > n_states) return false;
    return true;
  }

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
    case 5: {
      double acc = 0.0;
      for (const auto& r : centroids) {
        double d2 = 0.0;
        for (std::size_t c = 0; c < n; ++c) {
          double diff = static_cast<double>(k[c]) - r[c];
          d2 += diff * diff;
        }
        acc += std::exp(-d2 / (2.0 * lambda * lambda));
      }
      return f0 + scale * acc;
    }
    case 6: {
      double q = 0.0;
      for (std::size_t c = 0; c < n; ++c) {
        double diff = static_cast<double>(k[c]) - optimum[c];
        q += weight[c] * diff * diff;
      }
      double f = f0 - scale * q;
      for (std::size_t t = 0; t < trip_b.size(); ++t) {
        bool present = true;
        for (std::size_t e = 3 * t; e < 3 * t + 3; ++e) {
          if (trip_d[e] * (k[trip_c[e]] - 2) < 1) { present = false; break; }
        }
        if (present) f += trip_b[t];
      }
      return f;
    }
    case 7: {
      if (!in_states(k)) return 0.0;
      if (nk_nbr.size() % n != 0) Rcpp::stop("The NK landscape has %d chromosomes.", static_cast<int>(nk_nbr.size()));
      const std::size_t n_nbr = nk_nbr.size() / n;
      const std::size_t states = static_cast<std::size_t>(n_states);
      std::size_t block = states;
      for (std::size_t j = 0; j < n_nbr; ++j) block *= states;
      double s = 0.0;
      for (std::size_t c = 0; c < n; ++c) {
        std::size_t index = static_cast<std::size_t>(k[c] - 1), unit = states;
        for (std::size_t j = 0; j < n_nbr; ++j) {
          index += static_cast<std::size_t>(k[nk_nbr[c * n_nbr + j]] - 1) * unit;
          unit *= states;
        }
        s += nk_table[c * block + index];
      }
      return f0 + scale * (s / static_cast<double>(n));
    }
    case 8: {
      if (!in_states(k)) return 0.0;
      // each complex's output: its scarcest subunit's supply, capped at demand
      std::vector<double> output(cx_weight.size(), std::numeric_limits<double>::infinity());
      for (std::size_t u = 0; u < sub_src.size(); ++u) {
        const double s = supply[k[sub_src[u]] - 1];
        if (s < output[sub_cx[u]]) output[sub_cx[u]] = s;
      }
      double score = 0.0;
      for (std::size_t j = 0; j < cx_weight.size(); ++j) {
        score += cx_weight[j] * std::min(output[j], cx_demand[j]) / cx_demand[j];
      }
      return f0 + scale * score;
    }
    default:
      Rcpp::stop("Unknown landscape family %d.", family);
    }
    return 0.0;
  }

  bool viable(const std::vector<int>& k) const {
    if (!min_cn.empty()) {
      for (std::size_t c = 0; c < k.size(); ++c) if (k[c] < min_cn[c]) return false;
    }
    if (!max_cn.empty()) {
      for (std::size_t c = 0; c < k.size(); ++c) if (k[c] > max_cn[c]) return false;
    }
    return true;
  }
};

// Read a landscape from its R list (sim/landscape/landscape.R:
// rv_landscape_for_cpp). An empty list gives an inactive landscape.
// K and S are defined on copy numbers 1..n_states only, so their viability
// bounds must be exactly that (decision D1): min_cn 1 and max_cn n_states on
// every chromosome.
inline void check_state_viability(const Landscape& out, std::size_t n_chr) {
  if (out.min_cn.size() != n_chr || out.max_cn.size() != n_chr)
    Rcpp::stop("K and S landscapes need min_cn and max_cn for every chromosome.");
  for (std::size_t c = 0; c < n_chr; ++c)
    if (out.min_cn[c] < 1 || out.max_cn[c] != out.n_states)
      Rcpp::stop("K and S landscapes need min_cn >= 1 and max_cn == n_states.");
}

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
  // review expansion (E1): fields of families 5-8, absent from the lists of
  // families 0-4 (which therefore read exactly as before)
  auto has = [&](const char* name) { return x.containsElementNamed(name); };
  if (has("max_cn")) out.max_cn = ints("max_cn");
  if (has("trip_c")) out.trip_c = ints("trip_c");  // 0-based
  if (has("trip_d")) out.trip_d = ints("trip_d");
  if (has("trip_b")) out.trip_b = num("trip_b");
  if (has("n_states")) out.n_states = Rcpp::as<int>(x["n_states"]);
  if (has("nk_nbr")) out.nk_nbr = ints("nk_nbr");  // 0-based
  if (has("nk_table")) out.nk_table = num("nk_table");
  if (has("sub_src")) out.sub_src = ints("sub_src");  // 0-based
  if (has("sub_cx")) out.sub_cx = ints("sub_cx");    // 0-based
  if (has("cx_weight")) out.cx_weight = num("cx_weight");
  if (has("cx_demand")) out.cx_demand = num("cx_demand");
  if (has("supply")) out.supply = num("supply");
  const std::size_t n_chr = out.optimum.size();
  switch (out.family) {
  case 5:
    if (out.centroids.empty() || !(out.lambda > 0.0)) Rcpp::stop("A competing-peaks landscape needs peaks and a width > 0.");
    break;
  case 6:
    if (out.trip_c.size() != 3 * out.trip_b.size() || out.trip_d.size() != out.trip_c.size())
      Rcpp::stop("A three-way landscape needs three events per triplet.");
    for (int c : out.trip_c) if (c < 0 || static_cast<std::size_t>(c) >= n_chr) Rcpp::stop("A triplet chromosome is out of range.");
    break;
  case 7: {
    if (out.n_states < 1 || n_chr == 0 || out.nk_nbr.size() % n_chr != 0) Rcpp::stop("An NK landscape needs states and neighbours.");
    std::size_t block = static_cast<std::size_t>(out.n_states);
    for (std::size_t j = 0; j < out.nk_nbr.size() / n_chr; ++j) block *= static_cast<std::size_t>(out.n_states);
    if (out.nk_table.size() != n_chr * block) Rcpp::stop("The NK lookup table has the wrong size.");
    for (int c : out.nk_nbr) if (c < 0 || static_cast<std::size_t>(c) >= n_chr) Rcpp::stop("An NK neighbour is out of range.");
    check_state_viability(out, n_chr);
    break;
  }
  case 8:
    if (out.n_states < 1 || static_cast<int>(out.supply.size()) != out.n_states || out.sub_src.size() != out.sub_cx.size() ||
        out.cx_weight.size() != out.cx_demand.size() || out.cx_weight.empty())
      Rcpp::stop("A limiting-subunit landscape needs supplies, subunits and complexes.");
    for (std::size_t u = 0; u < out.sub_src.size(); ++u) {
      if (out.sub_src[u] < 0 || static_cast<std::size_t>(out.sub_src[u]) >= n_chr ||
          out.sub_cx[u] < 0 || static_cast<std::size_t>(out.sub_cx[u]) >= out.cx_weight.size())
        Rcpp::stop("A subunit's source or complex is out of range.");
    }
    for (double d : out.cx_demand) if (!(d > 0.0)) Rcpp::stop("Every complex needs a demand > 0.");
    {
      std::vector<int> members(out.cx_weight.size(), 0);
      for (int j : out.sub_cx) ++members[static_cast<std::size_t>(j)];
      for (int m : members) if (m < 1) Rcpp::stop("Every complex needs at least one subunit.");
    }
    check_state_viability(out, n_chr);
    break;
  default:
    break;
  }
  return out;
}

}  // namespace rvls

#endif
