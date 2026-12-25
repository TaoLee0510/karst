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
// Families of karst_next (package C2, landscape/DEFINITION.md); codes 0-8 are
// unchanged:
//   9  M  gated mixture of J components (each a landscape of family 0-8):
//         f(k) = f_founder + c H(k) sum_j a_j w_j(k) (F_j(k) - F_j(k0)), with
//         softmax, global or no gate and an optional height field H.
//   10 V  sparse driver layer on a background landscape of family 0-9:
//         f_D(k) = f(k) * product of the multipliers of the events active at k
//         (chromosome events, context events, hashed isolated karyotypes).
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
#include <cstdint>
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
  // karst_next (C2), families 9 and 10 (DEFINITION.md section 11)
  std::vector<int> mix_founder;               // M, V: k0, the reference state
  std::vector<Landscape> mix_comp;            // M: the J components (families 0-8)
  std::vector<double> mix_amp;                // M: a_j
  int mix_gate = 0;                           // M: 0 none, 1 global, 2 softmax
  std::vector<std::vector<std::vector<double>>> mix_gate_cen;  // M: per component, the rows of its 10 x n centroids
  double mix_gate_lambda = 1.0, mix_tau = 1.0;
  double mix_eta = 0.0, mix_height_lambda = 1.0, mix_c = 1.0;
  std::vector<std::vector<double>> mix_height_cen;
  std::vector<double> mix_f0;                 // M: F_j(k0), computed when the list is read
  double mix_ff = 0.0, mix_v0 = 0.0;          // M: f_founder = F_1(k0), v(k0)
  std::vector<Landscape> drv_bg;              // V: the background (one element)
  std::vector<int> drv_chr, drv_dir, drv_ctx; // V: per event: chromosome (0-based), direction, 0 chromosome / 1 context
  std::vector<double> drv_mult;               // V: M_e
  int drv_ctx_source = 0;                     // V: 0 none, 1 the background's softmax gate, 2 own gate
  std::vector<std::vector<std::vector<double>>> drv_ctx_cen;   // V: two 10 x n centroid matrices (source 2)
  double drv_ctx_lambda = 1.0;
  double drv_iso_threshold = 0.0, drv_iso_mult = 1.0;
  unsigned int drv_iso_seed = 0;
  int drv_q0 = 0;                             // V: the context at k0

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
    case 9:
      return mix_eval(k, nullptr, nullptr, nullptr);
    case 10:
      return drv_eval(k, nullptr, nullptr, nullptr, nullptr);
    default:
      Rcpp::stop("Unknown landscape family %d.", family);
    }
    return 0.0;
  }

  // ---- karst_next (C2): families 9 and 10, landscape/DEFINITION.md ------------
  static constexpr std::size_t kMaxJ = 16;

  // The unit-variance sum of sines of the gate and height fields (section 2):
  // (1 / sqrt(waves / 2)) * sum_r sin(|k - R_r| / lambda).
  static double unit_field(const std::vector<std::vector<double>>& cen, double lambda, const std::vector<int>& k) {
    const std::size_t n = k.size();
    double acc = 0.0;
    for (const auto& r : cen) {
      double d2 = 0.0;
      for (std::size_t c = 0; c < n; ++c) {
        double diff = static_cast<double>(k[c]) - r[c];
        d2 += diff * diff;
      }
      acc += std::sin(std::sqrt(d2) / lambda);
    }
    return acc * (1.0 / std::sqrt(static_cast<double>(cen.size()) / 2.0));
  }

  // Weights w_1..w_J of a mixture at k (section 2) and the dominant component
  // (1-based; 1 for gate none, 0 for gate global).
  void mix_weights(const std::vector<int>& k, double* w, int& dom) const {
    const std::size_t J = mix_comp.size();
    if (mix_gate == 0) { w[0] = 1.0; dom = 1; return; }
    if (mix_gate == 1) {
      for (std::size_t j = 0; j < J; ++j) w[j] = 1.0 / static_cast<double>(J);
      dom = 0;
      return;
    }
    double z[kMaxJ], e[kMaxJ];
    double m = -std::numeric_limits<double>::infinity();
    for (std::size_t j = 0; j < J; ++j) {
      z[j] = unit_field(mix_gate_cen[j], mix_gate_lambda, k);
      if (z[j] > m) m = z[j];
    }
    dom = 0;
    double sum = 0.0;
    for (std::size_t j = 0; j < J; ++j) {
      if (dom == 0 && z[j] == m) dom = static_cast<int>(j) + 1;
      e[j] = std::exp((z[j] - m) / mix_tau);
      sum = sum + e[j];
    }
    for (std::size_t j = 0; j < J; ++j) w[j] = e[j] / sum;
  }

  // Fitness of a mixture (section 4, in the order of its "Evaluation order").
  // Optional outputs: the weights (J values), the dominant component, H(k).
  double mix_eval(const std::vector<int>& k, double* w_out, int* dom_out, double* H_out) const {
    const bool founder = (k == mix_founder);
    if (founder && !w_out && !dom_out && !H_out) return mix_ff;
    const std::size_t J = mix_comp.size();
    double wl[kMaxJ];
    double* w = w_out ? w_out : wl;
    int dom = 0;
    mix_weights(k, w, dom);
    if (dom_out) *dom_out = dom;
    double Hk = 1.0;
    if (mix_eta != 0.0) Hk = std::exp(mix_eta * ((unit_field(mix_height_cen, mix_height_lambda, k) - mix_v0) / std::sqrt(2.0)));
    if (H_out) *H_out = Hk;
    if (founder) return mix_ff;
    double T = 0.0, T0 = 0.0;
    for (std::size_t j = 0; j < J; ++j) {
      const double aw = mix_amp[j] * w[j];
      T = T + aw * mix_comp[j].fitness(k);
      T0 = T0 + aw * mix_f0[j];
    }
    const double g = (mix_eta == 0.0) ? mix_c : mix_c * Hk;
    return g * T + (mix_ff - g * T0);
  }

  // Weights, dominant component and H of any landscape: a mixture's own, 1 / 1 / 1 otherwise.
  std::size_t n_weights() const { return family == 9 ? mix_comp.size() : 1; }
  void mix_parts(const std::vector<int>& k, double* w, int* dom, double* H) const {
    if (family == 9) {
      mix_eval(k, w, dom, H);
    } else {
      w[0] = 1.0; *dom = 1; *H = 1.0;
    }
  }

  // Bob Jenkins' one-at-a-time hash, 32 bits (section 6c).
  static std::uint32_t oaat(const unsigned char* b, std::size_t n) {
    std::uint32_t h = 0;
    for (std::size_t i = 0; i < n; ++i) {
      h += b[i];
      h += (h << 10);
      h ^= (h >> 6);
    }
    h += (h << 3);
    h ^= (h >> 11);
    h += (h << 15);
    return h;
  }
  // The byte string B(salt, k) of section 6c: salt, the 4 bytes of the event seed (least
  // significant first), k_c mod 256, four zero bytes.
  std::uint32_t iso_hash(unsigned char salt, const std::vector<int>& k) const {
    unsigned char buf[256];
    std::size_t m = 0;
    buf[m++] = salt;
    for (int sh = 0; sh < 32; sh += 8) buf[m++] = static_cast<unsigned char>((drv_iso_seed >> sh) & 255u);
    for (std::size_t c = 0; c < k.size(); ++c) buf[m++] = static_cast<unsigned char>(((k[c] % 256) + 256) % 256);
    for (int i = 0; i < 4; ++i) buf[m++] = 0;
    return oaat(buf, m);
  }

  // The context q(k) of a context event (section 6b).
  int drv_context(const std::vector<int>& k) const {
    if (drv_ctx_source == 1) {
      double w[kMaxJ];
      int dom = 0;
      drv_bg[0].mix_weights(k, w, dom);
      return dom;
    }
    const double z1 = unit_field(drv_ctx_cen[0], drv_ctx_lambda, k);
    const double z2 = unit_field(drv_ctx_cen[1], drv_ctx_lambda, k);
    return z1 >= z2 ? 1 : 2;
  }

  // Fitness of a driver layer (section 6). Optional outputs: the background fitness, the
  // multiplier, which events are active (E values, 0/1) and the isolated state (0, +1, -1).
  double drv_eval(const std::vector<int>& k, double* bg_out, double* mult_out, int* active_out, int* iso_out) const {
    const double fb = drv_bg[0].fitness(k);
    double mult = 1.0;
    int q = 0;
    bool have_q = false;
    for (std::size_t e = 0; e < drv_chr.size(); ++e) {
      const std::size_t c = static_cast<std::size_t>(drv_chr[e]);
      bool on = drv_dir[e] * (k[c] - mix_founder[c]) >= 1;
      if (on && drv_ctx[e] == 1) {
        if (!have_q) { q = drv_context(k); have_q = true; }
        on = (q == drv_q0);
      }
      if (active_out) active_out[e] = on ? 1 : 0;
      if (on) mult = mult * drv_mult[e];
    }
    int iso = 0;
    if (drv_iso_threshold > 0.0 && k != mix_founder && static_cast<double>(iso_hash(1, k)) < drv_iso_threshold) {
      iso = (iso_hash(2, k) < 2147483648u) ? 1 : -1;
      mult = mult * (iso == 1 ? drv_iso_mult : 1.0 / drv_iso_mult);
    }
    if (iso_out) *iso_out = iso;
    if (bg_out) *bg_out = fb;
    if (mult_out) *mult_out = mult;
    return fb * mult;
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

inline Landscape landscape_from_list(const Rcpp::List& x);

// karst_next (C2): families 9 and 10 (landscape/DEFINITION.md section 11).
inline std::vector<std::vector<double>> matrix_rows(SEXP m) {
  Rcpp::NumericMatrix mat(m);
  std::vector<std::vector<double>> out;
  for (int i = 0; i < mat.nrow(); ++i) {
    Rcpp::NumericVector row = mat.row(i);
    out.emplace_back(row.begin(), row.end());
  }
  return out;
}

inline void read_mixture(const Rcpp::List& x, Landscape& out, std::size_t n_chr) {
  {
    Rcpp::IntegerVector v = x["mix_founder"];
    out.mix_founder.assign(v.begin(), v.end());
  }
  if (out.mix_founder.size() != n_chr) Rcpp::stop("The mixture's founder has the wrong length.");
  Rcpp::List comps = x["mix_components"];
  const std::size_t J = static_cast<std::size_t>(comps.size());
  if (J < 1 || J > Landscape::kMaxJ) Rcpp::stop("A mixture needs 1 to %d components.", static_cast<int>(Landscape::kMaxJ));
  for (std::size_t j = 0; j < J; ++j) {
    out.mix_comp.push_back(landscape_from_list(Rcpp::List(comps[j])));
    if (out.mix_comp.back().family < 0 || out.mix_comp.back().family > 8)
      Rcpp::stop("A mixture component must be a landscape of family 0-8.");
    if (out.mix_comp.back().optimum.size() != n_chr) Rcpp::stop("A component has the wrong number of chromosomes.");
  }
  {
    Rcpp::NumericVector v = x["mix_amp"];
    out.mix_amp.assign(v.begin(), v.end());
  }
  if (out.mix_amp.size() != J) Rcpp::stop("A mixture needs one amplitude per component.");
  out.mix_gate = Rcpp::as<int>(x["mix_gate"]);
  if (out.mix_gate < 0 || out.mix_gate > 2) Rcpp::stop("The gate must be 0, 1 or 2.");
  if (out.mix_gate == 0 && J != 1) Rcpp::stop("Gate none needs exactly one component.");
  if (out.mix_gate == 2) {
    Rcpp::List g = x["mix_gate_centroids"];
    if (static_cast<std::size_t>(g.size()) != J) Rcpp::stop("A softmax gate needs one field per component.");
    for (std::size_t j = 0; j < J; ++j) {
      out.mix_gate_cen.push_back(matrix_rows(g[j]));
      if (out.mix_gate_cen.back().empty() || out.mix_gate_cen.back()[0].size() != n_chr) Rcpp::stop("A gate field has the wrong centroids.");
    }
    out.mix_gate_lambda = Rcpp::as<double>(x["mix_gate_lambda"]);
    out.mix_tau = Rcpp::as<double>(x["mix_tau"]);
    if (!(out.mix_gate_lambda > 0.0) || !(out.mix_tau > 0.0)) Rcpp::stop("The gate wavelength and temperature must be positive.");
  }
  out.mix_eta = Rcpp::as<double>(x["mix_eta"]);
  out.mix_c = Rcpp::as<double>(x["mix_c"]);
  if (out.mix_eta != 0.0) {
    out.mix_height_cen = matrix_rows(x["mix_height_centroids"]);
    out.mix_height_lambda = Rcpp::as<double>(x["mix_height_lambda"]);
    if (out.mix_height_cen.empty() || out.mix_height_cen[0].size() != n_chr || !(out.mix_height_lambda > 0.0))
      Rcpp::stop("The height field is not valid.");
  }
  // computed once, when the list is read (section 11)
  out.mix_f0.resize(J);
  for (std::size_t j = 0; j < J; ++j) out.mix_f0[j] = out.mix_comp[j].fitness(out.mix_founder);
  out.mix_ff = out.mix_f0[0];
  out.mix_v0 = out.mix_eta != 0.0 ? Landscape::unit_field(out.mix_height_cen, out.mix_height_lambda, out.mix_founder) : 0.0;
}

inline void read_driver(const Rcpp::List& x, Landscape& out, std::size_t n_chr) {
  {
    Rcpp::IntegerVector v = x["drv_founder"];
    out.mix_founder.assign(v.begin(), v.end());  // the member is shared with the mixture; the list field is drv_founder (section 11)
  }
  if (out.mix_founder.size() != n_chr) Rcpp::stop("The driver layer's reference state has the wrong length.");
  out.drv_bg.push_back(landscape_from_list(Rcpp::List(x["drv_background"])));
  if (out.drv_bg[0].family < 0 || out.drv_bg[0].family > 9) Rcpp::stop("A driver layer's background must be a landscape of family 0-9.");
  auto ints = [&](const char* name) {
    Rcpp::IntegerVector v = x[name];
    return std::vector<int>(v.begin(), v.end());
  };
  out.drv_chr = ints("drv_chr");
  out.drv_dir = ints("drv_dir");
  out.drv_ctx = ints("drv_ctx");
  {
    Rcpp::NumericVector v = x["drv_mult"];
    out.drv_mult.assign(v.begin(), v.end());
  }
  const std::size_t E = out.drv_chr.size();
  if (out.drv_dir.size() != E || out.drv_ctx.size() != E || out.drv_mult.size() != E) Rcpp::stop("Every driver event needs a chromosome, direction, kind and multiplier.");
  for (std::size_t e = 0; e < E; ++e) {
    if (out.drv_chr[e] < 0 || static_cast<std::size_t>(out.drv_chr[e]) >= n_chr) Rcpp::stop("A driver chromosome is out of range.");
    if (out.drv_dir[e] != 1 && out.drv_dir[e] != -1) Rcpp::stop("A driver direction must be +1 or -1.");
    if (!(out.drv_mult[e] > 0.0)) Rcpp::stop("A driver multiplier must be positive.");
  }
  out.drv_ctx_source = Rcpp::as<int>(x["drv_ctx_source"]);
  bool any_ctx = false;
  for (int c : out.drv_ctx) if (c == 1) any_ctx = true;
  if (any_ctx) {
    if (out.drv_ctx_source == 1) {
      if (out.drv_bg[0].family != 9 || out.drv_bg[0].mix_gate != 2) Rcpp::stop("Context source 1 needs a background with a softmax gate.");
    } else if (out.drv_ctx_source == 2) {
      Rcpp::List g = x["drv_ctx_centroids"];
      if (g.size() != 2) Rcpp::stop("Context source 2 needs two gate fields.");
      for (int j = 0; j < 2; ++j) out.drv_ctx_cen.push_back(matrix_rows(g[j]));
      out.drv_ctx_lambda = Rcpp::as<double>(x["drv_ctx_lambda"]);
      if (!(out.drv_ctx_lambda > 0.0)) Rcpp::stop("The context gate wavelength must be positive.");
    } else {
      Rcpp::stop("A context event needs a context source (1 or 2).");
    }
  }
  out.drv_iso_threshold = Rcpp::as<double>(x["drv_iso_threshold"]);
  out.drv_iso_seed = static_cast<unsigned int>(Rcpp::as<int>(x["drv_iso_seed"]));
  out.drv_iso_mult = Rcpp::as<double>(x["drv_iso_mult"]);
  if (out.drv_iso_threshold > 0.0 && !(out.drv_iso_mult > 0.0)) Rcpp::stop("The isolated multiplier must be positive.");
  if (n_chr + 9 > 256) Rcpp::stop("Too many chromosomes for the isolated-event hash buffer.");
  if (any_ctx) out.drv_q0 = out.drv_context(out.mix_founder);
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
  case 9:
    read_mixture(x, out, n_chr);
    break;
  case 10:
    read_driver(x, out, n_chr);
    break;
  default:
    break;
  }
  return out;
}

}  // namespace rvls

#endif
