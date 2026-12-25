// driver: This file is a copy of benchmark/sparse_two_timepoint/abm.cpp with
// driver: the changes of work package W0.2 of the driver-landscape study. Every
// driver: change is marked with a comment starting "driver:". With no driver
// driver: (or shape 0) and no trace the simulation is the benchmark's, bit for
// driver: bit: the changes draw no random number and do not touch the loop.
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

// driver: The driver term of a landscape. `chr` holds 0-based chromosome
// driver: indices, `dir` the favoured direction (+1 gain, -1 loss), `ref` the
// driver: reference copy number. u = dir * (copy number - ref) is the number of
// driver: copies away from the reference in the favoured direction.
// driver: shape 0 = none, 1 = step, 2 = linear.
struct DriverSpec {
  std::vector<int> chr;
  std::vector<int> dir;
  std::vector<int> ref;
  double log_effect = 0.0;  // s = log m
  int shape = 0;
};

// driver: u of driver i for karyotype k.
inline int driver_u(const Karyotype& k, const DriverSpec& drv, std::size_t i) {
  return drv.dir[i] * (k[drv.chr[i]] - drv.ref[i]);
}

// driver: Fitness of a karyotype. With shape 0 or no driver this is exactly the
// driver: benchmark's grf_fitness (nothing is multiplied, so results are
// driver: bit-identical). Otherwise grf_fitness * exp(s * sum_c h(u_c)), with
// driver: h(u) = 1 if u >= 1 else 0 (step) or h(u) = u (linear). The sign of the
// driver: background is kept, so a clone with fitness <= 0 stays non-dividing.
double fitness_of(const Karyotype& k, const Rcpp::NumericMatrix& centroids, double wavelength,
                  const DriverSpec& drv) {
  const double base = grf_fitness(k, centroids, wavelength);
  if (drv.shape == 0 || drv.chr.empty()) return base;
  double h_sum = 0.0;
  for (std::size_t i = 0; i < drv.chr.size(); ++i) {
    const int u = driver_u(k, drv, i);
    h_sum += (drv.shape == 1) ? (u >= 1 ? 1.0 : 0.0) : static_cast<double>(u);
  }
  return base * std::exp(drv.log_effect * h_sum);
}

// driver: Build and check a DriverSpec from the R arguments (chromosomes are
// driver: 1-based in R). At most three drivers are allowed because the trace has
// driver: three favoured-fraction columns.
DriverSpec make_driver(const Rcpp::IntegerVector& chr, const Rcpp::IntegerVector& dir,
                       const Rcpp::IntegerVector& ref, double log_effect, int shape, int n_chr) {
  if (chr.size() != dir.size() || chr.size() != ref.size()) Rcpp::stop("Driver vectors differ in length.");
  if (chr.size() > 3) Rcpp::stop("At most three drivers are supported.");
  if (shape < 0 || shape > 2) Rcpp::stop("`driver_shape` must be 0, 1 or 2.");
  DriverSpec drv;
  drv.log_effect = log_effect;
  drv.shape = shape;
  for (int i = 0; i < chr.size(); ++i) {
    if (chr[i] < 1 || chr[i] > n_chr) Rcpp::stop("A driver chromosome is out of range.");
    if (dir[i] != 1 && dir[i] != -1) Rcpp::stop("A driver direction must be +1 or -1.");
    drv.chr.push_back(chr[i] - 1);
    drv.dir.push_back(dir[i]);
    drv.ref.push_back(ref[i]);
  }
  return drv;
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

// driver: One row of the trace per traced step, kept in column vectors.
struct Trace {
  std::vector<double> day, cells, n_karyotypes, fav1, fav2, fav3, mean_fitness, max_divide;
};

// driver: Append a trace row for the current population. It reads the
// driver: population and draws no random number. Fractions of cells with u >= 1
// driver: are NA for drivers that do not exist; mean_fitness is cell-weighted and
// driver: includes non-positive values; max_divide is the largest
// driver: fitness * delta_t over live clones, before the cap at 1 in the loop.
void trace_row(Trace& trace, const Population& population, const DriverSpec& drv, int step, double delta_t) {
  double cells = 0.0, fitness_sum = 0.0, max_divide = R_NaReal;
  double favoured[3] = {0.0, 0.0, 0.0};
  double n_clones = 0.0;
  for (const auto& entry : population) {
    const Clone& clone = entry.second;
    if (clone.count <= 0) continue;
    const double n = static_cast<double>(clone.count);
    cells += n;
    n_clones += 1.0;
    fitness_sum += n * clone.fitness;
    const double divide = clone.fitness * delta_t;
    if (ISNAN(max_divide) || divide > max_divide) max_divide = divide;
    for (std::size_t i = 0; i < drv.chr.size(); ++i) {
      if (driver_u(entry.first, drv, i) >= 1) favoured[i] += n;
    }
  }
  trace.day.push_back(step * delta_t);
  trace.cells.push_back(cells);
  trace.n_karyotypes.push_back(n_clones);
  const std::size_t n_driver = drv.chr.size();
  std::vector<double>* columns[3] = {&trace.fav1, &trace.fav2, &trace.fav3};
  for (std::size_t i = 0; i < 3; ++i) {
    const bool exists = i < n_driver && cells > 0.0;
    columns[i]->push_back(exists ? favoured[i] / cells : R_NaReal);
  }
  trace.mean_fitness.push_back(cells > 0.0 ? fitness_sum / cells : R_NaReal);
  trace.max_divide.push_back(max_divide);
}

}  // namespace

// driver: Which C++ standard library and compiler built this simulator. Its
// driver: trajectories depend on them (unordered_map order, binomial_distribution),
// driver: so the study records it in every background, trace and data set.
// [[Rcpp::export]]
std::string dl_cpp_info() {
  std::string lib = "unknown C++ library";
#if defined(_LIBCPP_VERSION)
  lib = "libc++ " + std::to_string(_LIBCPP_VERSION);
#elif defined(__GLIBCXX__)
  lib = "libstdc++ " + std::to_string(__GLIBCXX__);
#endif
  return lib + "; compiler " + std::string(__VERSION__);
}

// driver: Fitness of each row of `karyotypes` through the same function the
// driver: simulator uses (check C2 compares it with the R version).
// [[Rcpp::export]]
Rcpp::NumericVector dl_fitness_cpp(Rcpp::IntegerMatrix karyotypes,
                                   Rcpp::NumericMatrix centroids,
                                   double wavelength,
                                   Rcpp::IntegerVector driver_chr,
                                   Rcpp::IntegerVector driver_dir,
                                   Rcpp::IntegerVector driver_ref,
                                   double driver_log_effect,
                                   int driver_shape) {
  const int n_chr = karyotypes.ncol();
  if (centroids.ncol() != n_chr) Rcpp::stop("Centroids and karyotypes differ in dimension.");
  const DriverSpec drv = make_driver(driver_chr, driver_dir, driver_ref, driver_log_effect, driver_shape, n_chr);
  Rcpp::NumericVector out(karyotypes.nrow());
  for (int i = 0; i < karyotypes.nrow(); ++i) {
    Karyotype k(n_chr);
    for (int c = 0; c < n_chr; ++c) k[c] = karyotypes(i, c);
    out[i] = fitness_of(k, centroids, wavelength, drv);
  }
  return out;
}

// driver: Same arguments as the benchmark's stt_abm_cpp, plus the driver term
// driver: and `trace_every` (steps between trace rows, 0 = no trace).
// [[Rcpp::export]]
Rcpp::List dl_abm_cpp(Rcpp::IntegerMatrix initial_karyotypes,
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
                       Rcpp::IntegerVector driver_chr,        // driver: 1-based; length 0 = no driver
                       Rcpp::IntegerVector driver_dir,        // driver: +1 or -1 per driver
                       Rcpp::IntegerVector driver_ref,        // driver: reference copy number per driver
                       double driver_log_effect,              // driver: s = log m
                       int driver_shape,                      // driver: 0 none, 1 step, 2 linear
                       int trace_every) {                     // driver: steps between trace rows, 0 = none
  const int n_chr = initial_karyotypes.ncol();
  if (centroids.ncol() != n_chr) Rcpp::stop("Centroids and karyotypes differ in dimension.");
  // driver: validate and store the driver term
  const DriverSpec drv = make_driver(driver_chr, driver_dir, driver_ref, driver_log_effect, driver_shape, n_chr);
  if (trace_every < 0) Rcpp::stop("`trace_every` must be >= 0.");
  if (beta < 0.0 || beta >= 1.0) Rcpp::stop("`beta` must be in [0, 1).");
  std::mt19937_64 rng(static_cast<unsigned long long>(seed));
  std::uniform_real_distribution<double> unif(0.0, 1.0);

  Population population;
  auto add_cells = [&](const Karyotype& k, long long n) {
    auto it = population.find(k);
    if (it == population.end()) {
      population.emplace(k, Clone{n, fitness_of(k, centroids, wavelength, drv)});  // driver: was grf_fitness
    } else {
      it->second.count += n;
    }
  };
  for (int i = 0; i < initial_karyotypes.nrow(); ++i) {
    Karyotype k(n_chr);
    for (int c = 0; c < n_chr; ++c) k[c] = initial_karyotypes(i, c);
    if (!viable(k, min_cn, max_cn)) Rcpp::stop("An initial karyotype is outside the viability bounds.");
    if (initial_counts[i] > 0) add_cells(k, static_cast<long long>(initial_counts[i]));
  }

  std::vector<int> out_step;
  std::vector<std::string> out_label;
  std::vector<double> out_count;
  auto record = [&](int step) {
    for (const auto& entry : population) {
      if (entry.second.count <= 0) continue;
      out_step.push_back(step);
      out_label.push_back(label(entry.first));
      out_count.push_back(static_cast<double>(entry.second.count));
    }
  };
  // driver: trace rows, written at the same point of the loop as record()
  Trace trace;
  if (trace_every > 0) trace_row(trace, population, drv, 0, delta_t);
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
      long long n_erroneous = (beta > 0.0 && n_copies > 0)
        ? std::binomial_distribution<long long>(n_divide, p_any)(rng) : 0;
      // A faithful division replaces one parent by two: net +1.
      clone.count += n_divide - n_erroneous;
      // An erroneous division removes the parent and adds its viable daughters.
      clone.count -= n_erroneous;
      for (long long d = 0; d < n_erroneous; ++d) {
        int n_errors = truncated_error_count(n_copies, beta, p_any, rng);
        Karyotype first = parent, second = parent;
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
        if (viable(first, min_cn, max_cn)) births.emplace_back(first, 1);
        if (viable(second, min_cn, max_cn)) births.emplace_back(second, 1);
      }
    }
    for (const auto& birth : births) add_cells(birth.first, birth.second);

    double total = 0.0;
    for (auto it = population.begin(); it != population.end();) {
      if (it->second.count <= 0) it = population.erase(it);
      else { total += static_cast<double>(it->second.count); ++it; }
    }
    if (max_population > 0 && total > max_population) {
      double keep = std::min(culling_survival, max_population / total);
      for (auto it = population.begin(); it != population.end();) {
        it->second.count = std::binomial_distribution<long long>(it->second.count, keep)(rng);
        if (it->second.count <= 0) it = population.erase(it); else ++it;
      }
    }
    if (next_record < static_cast<std::size_t>(record_steps.size()) && record_steps[next_record] == step) {
      record(step);
      ++next_record;
    }
    if (trace_every > 0 && step % trace_every == 0) trace_row(trace, population, drv, step, delta_t);  // driver:
    if (population.empty()) break;
    if (step % 256 == 0) Rcpp::checkUserInterrupt();
  }
  // driver: the trace is a data frame, or NULL when no trace was asked for
  SEXP trace_out = R_NilValue;
  if (trace_every > 0) {
    trace_out = Rcpp::DataFrame::create(
      Rcpp::Named("day") = trace.day, Rcpp::Named("cells") = trace.cells,
      Rcpp::Named("n_karyotypes") = trace.n_karyotypes,
      Rcpp::Named("fav_1") = trace.fav1, Rcpp::Named("fav_2") = trace.fav2, Rcpp::Named("fav_3") = trace.fav3,
      Rcpp::Named("mean_fitness") = trace.mean_fitness, Rcpp::Named("max_divide") = trace.max_divide,
      Rcpp::Named("stringsAsFactors") = false);
  }
  return Rcpp::List::create(
    Rcpp::Named("step") = Rcpp::wrap(out_step),
    Rcpp::Named("karyotype") = Rcpp::wrap(out_label),
    Rcpp::Named("count") = Rcpp::wrap(out_count),
    Rcpp::Named("trace") = trace_out  // driver: new element
  );
}
