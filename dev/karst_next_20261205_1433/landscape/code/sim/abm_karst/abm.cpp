// KARST's ABM simulator for round review_2026_12: a copy of
// benchmark/sparse_two_timepoint/abm.cpp (the own benchmark's simulator) with
// the round's extensions, each off by default: a landscape family from
// sim/landscape/landscape.h, records at passages (before thinning) with a
// passage log, and missegregation rates per chromosome. With none of them
// given, the simulation is the original's, draw for draw (gate G2).
//
// Agent-based truth simulator for the sparse two-timepoint benchmark.
//
// Division and missegregation follow the ALFA-K simulations: in each step of
// length delta_t a cell divides with probability fitness * delta_t, every
// chromosome copy of a dividing cell missegregates independently with
// probability beta, and a missegregating copy goes to one daughter (+1) and is
// missing from the other (-1). When the population exceeds max_population it
// is thinned binomially, which models passaging.
//
// Three things differ from the ALFA-K simulator (alfakR 4ad82b0, which made
// the paper's simulations). Daughters with a copy number outside
// [min_cn, max_cn] die: real data contain no nullisomic karyotypes, and both
// fitting methods assume nullisomy is not viable. ALFA-K kills zero-copy
// daughters too, but has no upper limit. A clone with fitness <= 0 does not
// divide and survives until passaging thins it out; ALFA-K kills it in that
// step (the effect is assessed in doc/notes/nonpositive_fitness.md). And the
// number of dividing cells is binomial rather than a capped Poisson, so the
// mean growth factor per step is exactly 1 + fitness * delta_t for a clone of
// any size.
//
// Faithful divisions are added in bulk; only divisions with at least one
// missegregation are simulated one by one. This is the same process, not an
// approximation.

// [[Rcpp::plugins(cpp17)]]
#include <Rcpp.h>
#include <cmath>
#include <random>
#include <string>
#include <unordered_map>
#include <vector>
#include "landscape.h"

namespace {

typedef std::vector<int> Karyotype;

struct KaryotypeHash {
  std::size_t operator()(const Karyotype& k) const {
    std::size_t h = 1469598103934665603ULL;
    for (int v : k) {
      h ^= static_cast<std::size_t>(v + 1);
      h *= 1099511628211ULL;
    }
    return h;
  }
};

struct Clone {
  long long count;
  double fitness;
};

typedef std::unordered_map<Karyotype, Clone, KaryotypeHash> Population;

double grf_fitness(const Karyotype& k, const Rcpp::NumericMatrix& centroids, double wavelength) {
  const int n_waves = centroids.nrow();
  double total = 0.0;
  for (int w = 0; w < n_waves; ++w) {
    double squared = 0.0;
    for (std::size_t c = 0; c < k.size(); ++c) {
      double diff = static_cast<double>(k[c]) - centroids(w, c);
      squared += diff * diff;
    }
    total += std::sin(std::sqrt(squared) / wavelength);
  }
  return total / (M_PI * std::sqrt(static_cast<double>(n_waves)));
}

bool viable(const Karyotype& k, int min_cn, int max_cn) {
  for (int v : k) if (v < min_cn || v > max_cn) return false;
  return true;
}

std::string label(const Karyotype& k) {
  std::string out;
  for (std::size_t c = 0; c < k.size(); ++c) {
    if (c) out.push_back('.');
    out += std::to_string(k[c]);
  }
  return out;
}

// Number of missegregating copies in a division, given that there is at least
// one: a zero-truncated Binomial(n_copies, beta) drawn by inverse CDF.
int truncated_error_count(int n_copies, double beta, double p_any, std::mt19937_64& rng) {
  std::uniform_real_distribution<double> unif(0.0, 1.0);
  double target = unif(rng) * p_any;
  double term = std::pow(1.0 - beta, n_copies);  // P(k = 0)
  double cumulative = 0.0;
  for (int k = 1; k <= n_copies; ++k) {
    term *= (static_cast<double>(n_copies - k + 1) / k) * (beta / (1.0 - beta));
    cumulative += term;
    if (target <= cumulative) return k;
  }
  return n_copies;
}

// review_2026_12: errors per chromosome of one division that has at least
// one error, with rate beta_chr[c] per copy of chromosome c. The first
// chromosome with an error is drawn from its probability given no error
// before it; it gets a zero-truncated binomial number of errors and every
// later chromosome a binomial one. This is the conditional law of independent
// copies, exactly. q[c] = 1 - (1 - beta_chr[c])^k[c]; p_any = 1 - prod(1 - q).
std::vector<int> chromosome_errors(const Karyotype& parent, const std::vector<double>& beta_chr,
                                   const std::vector<double>& q, double p_any, std::mt19937_64& rng) {
  std::uniform_real_distribution<double> unif(0.0, 1.0);
  const std::size_t n = parent.size();
  std::vector<int> errors(n, 0);
  double target = unif(rng) * p_any, cumulative = 0.0, none_before = 1.0;
  std::size_t first = n - 1;
  for (std::size_t c = 0; c < n; ++c) {
    double here = none_before * q[c];
    if (here > 0.0 && target <= cumulative + here) { first = c; break; }
    cumulative += here;
    none_before *= 1.0 - q[c];
  }
  while (first > 0 && q[first] <= 0.0) --first;  // rounding at the end of the loop
  errors[first] = truncated_error_count(parent[first], beta_chr[first], q[first], rng);
  for (std::size_t c = first + 1; c < n; ++c) {
    if (parent[c] > 0 && beta_chr[c] > 0.0) errors[c] = std::binomial_distribution<int>(parent[c], beta_chr[c])(rng);
  }
  return errors;
}
}  // namespace

// [[Rcpp::export]]
Rcpp::List rv_abm_karst_cpp(Rcpp::IntegerMatrix initial_karyotypes,
                       Rcpp::NumericVector initial_counts,
                       Rcpp::NumericMatrix centroids,
                       double wavelength,
                       double beta,
                       double delta_t,
                       int n_steps,
                       Rcpp::IntegerVector record_steps,
                       double max_population,
                       double culling_survival,
                       int min_cn,
                       int max_cn,
                       double seed,
                       SEXP landscape_r = R_NilValue,
                       bool record_passages = false,
                       int passage_record_max_step = -1,
                       Rcpp::NumericVector beta_chr = Rcpp::NumericVector::create()) {
  // review_2026_12 extensions
  const rvls::Landscape landscape = Rf_isNull(landscape_r) ? rvls::Landscape() : rvls::landscape_from_list(Rcpp::List(landscape_r));
  const bool use_ls = landscape.active();
  const std::vector<double> beta_chr_vec(beta_chr.begin(), beta_chr.end());
  const bool use_beta_chr = !beta_chr_vec.empty();
  std::vector<int> out_kind;
  std::vector<double> pass_step, pass_before, pass_after;
  const int n_chr = initial_karyotypes.ncol();
  if (!use_ls && centroids.ncol() != n_chr) Rcpp::stop("Centroids and karyotypes differ in dimension.");
  if (use_beta_chr && static_cast<int>(beta_chr_vec.size()) != n_chr) Rcpp::stop("`beta_chr` needs one rate per chromosome.");
  if (beta < 0.0 || beta >= 1.0) Rcpp::stop("`beta` must be in [0, 1).");
  std::mt19937_64 rng(static_cast<unsigned long long>(seed));
  std::uniform_real_distribution<double> unif(0.0, 1.0);

  Population population;
  auto add_cells = [&](const Karyotype& k, long long n) {
    auto it = population.find(k);
    if (it == population.end()) {
      population.emplace(k, Clone{n, use_ls ? landscape.fitness(k) : grf_fitness(k, centroids, wavelength)});
    } else {
      it->second.count += n;
    }
  };
  for (int i = 0; i < initial_karyotypes.nrow(); ++i) {
    Karyotype k(n_chr);
    for (int c = 0; c < n_chr; ++c) k[c] = initial_karyotypes(i, c);
    if (!viable(k, min_cn, max_cn) || (use_ls && !landscape.viable(k))) Rcpp::stop("An initial karyotype is outside the viability bounds.");
    if (initial_counts[i] > 0) add_cells(k, static_cast<long long>(initial_counts[i]));
  }

  std::vector<int> out_step;
  std::vector<std::string> out_label;
  std::vector<double> out_count;
  auto record = [&](int step, int kind = 0) {
    for (const auto& entry : population) {
      if (entry.second.count <= 0) continue;
      out_step.push_back(step);
      out_label.push_back(label(entry.first));
      out_count.push_back(static_cast<double>(entry.second.count));
      out_kind.push_back(kind);
    }
  };
  std::size_t next_record = 0;
  if (next_record < static_cast<std::size_t>(record_steps.size()) && record_steps[next_record] == 0) {
    record(0);
    ++next_record;
  }

  std::vector<std::pair<Karyotype, long long>> births;
  for (int step = 1; step <= n_steps; ++step) {
    births.clear();
    for (auto& entry : population) {
      Clone& clone = entry.second;
      if (clone.count <= 0 || clone.fitness <= 0.0) continue;  // no division at non-positive fitness
      const Karyotype& parent = entry.first;
      double p_divide = std::min(1.0, clone.fitness * delta_t);
      long long n_divide = std::binomial_distribution<long long>(clone.count, p_divide)(rng);
      if (n_divide <= 0) continue;
      int n_copies = 0;
      for (int v : parent) n_copies += v;
      double p_any = 1.0 - std::pow(1.0 - beta, n_copies);
      std::vector<double> q_chr;
      if (use_beta_chr) {
        double none = 1.0;
        q_chr.resize(n_chr);
        for (int c = 0; c < n_chr; ++c) {
          q_chr[c] = 1.0 - std::pow(1.0 - beta_chr_vec[c], parent[c]);
          none *= 1.0 - q_chr[c];
        }
        p_any = 1.0 - none;
      }
      long long n_erroneous = ((use_beta_chr ? p_any > 0.0 : beta > 0.0) && n_copies > 0)
        ? std::binomial_distribution<long long>(n_divide, p_any)(rng) : 0;
      // A faithful division replaces one parent by two: net +1.
      clone.count += n_divide - n_erroneous;
      // An erroneous division removes the parent and adds its viable daughters.
      clone.count -= n_erroneous;
      for (long long d = 0; d < n_erroneous; ++d) {
        Karyotype first = parent, second = parent;
        if (use_beta_chr) {
          std::vector<int> errors = chromosome_errors(parent, beta_chr_vec, q_chr, p_any, rng);
          for (int c = 0; c < n_chr; ++c) {
            for (int e = 0; e < errors[c]; ++e) {
              if (unif(rng) < 0.5) { ++first[c]; --second[c]; } else { --first[c]; ++second[c]; }
            }
          }
          if (viable(first, min_cn, max_cn) && (!use_ls || landscape.viable(first))) births.emplace_back(first, 1);
          if (viable(second, min_cn, max_cn) && (!use_ls || landscape.viable(second))) births.emplace_back(second, 1);
          continue;
        }
        int n_errors = truncated_error_count(n_copies, beta, p_any, rng);
        std::vector<int> chosen;
        chosen.reserve(n_errors);
        while (static_cast<int>(chosen.size()) < n_errors) {
          int position = static_cast<int>(unif(rng) * n_copies);
          if (position >= n_copies) position = n_copies - 1;
          bool repeated = false;
          for (int previous : chosen) if (previous == position) { repeated = true; break; }
          if (!repeated) chosen.push_back(position);
        }
        for (int position : chosen) {
          int chr = 0, seen = 0;
          for (; chr < n_chr; ++chr) {
            seen += parent[chr];
            if (position < seen) break;
          }
          if (unif(rng) < 0.5) { ++first[chr]; --second[chr]; } else { --first[chr]; ++second[chr]; }
        }
        if (viable(first, min_cn, max_cn) && (!use_ls || landscape.viable(first))) births.emplace_back(first, 1);
        if (viable(second, min_cn, max_cn) && (!use_ls || landscape.viable(second))) births.emplace_back(second, 1);
      }
    }
    for (const auto& birth : births) add_cells(birth.first, birth.second);

    double total = 0.0;
    for (auto it = population.begin(); it != population.end();) {
      if (it->second.count <= 0) it = population.erase(it);
      else { total += static_cast<double>(it->second.count); ++it; }
    }
    if (max_population > 0 && total > max_population) {
      if (record_passages && (passage_record_max_step < 0 || step <= passage_record_max_step)) record(step, 1);
      pass_step.push_back(step);
      pass_before.push_back(total);
      double keep = std::min(culling_survival, max_population / total);
      for (auto it = population.begin(); it != population.end();) {
        it->second.count = std::binomial_distribution<long long>(it->second.count, keep)(rng);
        if (it->second.count <= 0) it = population.erase(it); else ++it;
      }
      double after = 0.0;
      for (const auto& entry : population) after += static_cast<double>(entry.second.count);
      pass_after.push_back(after);
    }
    if (next_record < static_cast<std::size_t>(record_steps.size()) && record_steps[next_record] == step) {
      record(step);
      ++next_record;
    }
    if (population.empty()) break;
    if (step % 256 == 0) Rcpp::checkUserInterrupt();
  }
  return Rcpp::List::create(
    Rcpp::Named("step") = Rcpp::wrap(out_step),
    Rcpp::Named("karyotype") = Rcpp::wrap(out_label),
    Rcpp::Named("count") = Rcpp::wrap(out_count),
    Rcpp::Named("kind") = Rcpp::wrap(out_kind),
    Rcpp::Named("passages") = Rcpp::DataFrame::create(
      Rcpp::Named("step") = Rcpp::wrap(pass_step),
      Rcpp::Named("total_before") = Rcpp::wrap(pass_before),
      Rcpp::Named("total_after") = Rcpp::wrap(pass_after))
  );
}
