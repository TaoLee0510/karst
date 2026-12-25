// Deterministic (conditional-mean) propagation on an ordered list E, run
// p1_fixed_propagation_20261123_143418, step 03 of the plan.
// One step from state x (cells per karyotype, double):
//   a_i = max(f_i, 0) * dt
//   b_i = E[min(Poisson(n a_i), n)] at integer n (b(0) = 0), linear between
//         floor(x_i) and floor(x_i)+1 (closure 0); closure 1: b_i = x_i min(a_i, 1)
//   x'_j = x_j - b_j + sum_i 2 b_i P_ij
// P_ij: probability that ONE daughter of i is j, each chromosome copy
// missegregating independently with probability beta, direction +-1 with 1/2,
// enumerated up to m_max errors per division (the remainder is reported as an
// upper bound, never renormalised); daughters outside E are lost (reported).
// A parent with zero copies in total divides without daughters (native branch).
// Dilution: mode 0 auto (after growth, if the total is strictly > M, multiply by
// r = min(cull, M / T)); mode 1 fixed schedule (steps, r); mode 2 none.
// fp_det_joint advances two rate tables (K, N) together and dilutes both when
// either total exceeds M, with r = min(cull, M / max(T_K, T_N)): the common schedule.
// [[Rcpp::plugins(cpp17)]]
#include <Rcpp.h>
#include <unordered_map>
#include <vector>
#include <cmath>
#include <string>
#include <sstream>
#include <algorithm>
#include <functional>
using namespace Rcpp;

struct VH { std::size_t operator()(const std::vector<int>& v) const {
  std::size_t s = v.size(); for (int i : v) s ^= std::hash<int>{}(i) + 0x9e3779b9 + (s << 6) + (s >> 2); return s; } };

static std::vector<int> parse_lab(const std::string& s) {
  std::vector<int> v; std::stringstream ss(s); std::string t;
  while (std::getline(ss, t, '.')) v.push_back(std::stoi(t));
  return v;
}

struct Kernel {
  std::vector<int> start;          // row start per parent (size nE + 1)
  std::vector<int> child;          // child index in E
  std::vector<double> prob;        // P(one daughter = child)
  std::vector<double> out_mass;    // P(one daughter outside E), within <= m errors
  std::vector<double> tail;        // P(more than m errors) (upper bound of the omitted part)
  std::vector<int> zero_parent;    // 1 if the parent has no chromosome copy
};

static double lchoose_(int n, int k) { return R::lchoose((double) n, (double) k); }

// enumerate daughter changes of one parent with up to m errors in total
static void enumerate(const std::vector<int>& cn, double beta, int m,
                      std::vector<std::pair<std::vector<int>, double>>& out) {
  int C = cn.size(); int N = 0; for (int c : cn) N += c;
  double lq = std::log1p(-beta), lb = std::log(beta);
  // recursive over chromosomes: per chromosome e errors, plus count p (net = 2p - e)
  std::vector<int> d(C, 0);
  std::function<void(int, int, double)> rec = [&](int c, int used, double lp) {
    if (c == C) {
      // remaining copies of chromosomes processed with 0 errors already included per chromosome
      out.push_back({d, std::exp(lp)}); return; }
    int nc = cn[c];
    for (int e = 0; e <= std::min(nc, m - used); ++e) {
      double le = lchoose_(nc, e) + (e > 0 ? e * lb : 0.0) + (nc - e > 0 ? (nc - e) * lq : 0.0);
      for (int p = 0; p <= e; ++p) {
        double lpp = lchoose_(e, p) + e * std::log(0.5);
        d[c] = 2 * p - e;
        rec(c + 1, used + e, lp + le + lpp);
      }
    }
    d[c] = 0;
  };
  rec(0, 0, 0.0);
}

static Kernel build_kernel(const CharacterVector& E, double beta, int m) {
  int nE = E.size(); Kernel K;
  std::vector<std::vector<int>> cn(nE);
  std::unordered_map<std::vector<int>, int, VH> idx; idx.reserve(nE * 2);
  for (int i = 0; i < nE; ++i) { cn[i] = parse_lab(as<std::string>(E[i])); idx[cn[i]] = i; }
  K.start.assign(nE + 1, 0); K.out_mass.assign(nE, 0); K.tail.assign(nE, 0); K.zero_parent.assign(nE, 0);
  std::vector<std::pair<std::vector<int>, double>> ch;
  for (int i = 0; i < nE; ++i) {
    int N = 0; for (int c : cn[i]) N += c;
    K.start[i] = K.child.size();
    if (N == 0) { K.zero_parent[i] = 1; continue; }
    double within = 0; for (int e = 0; e <= std::min(m, N); ++e) within += R::dbinom(e, N, beta, 0);
    K.tail[i] = std::max(0.0, 1.0 - within);
    ch.clear(); enumerate(cn[i], beta, m, ch);
    // merge identical changes (e.g. +1 -1 on one chromosome = no change)
    std::unordered_map<std::vector<int>, double, VH> agg;
    for (auto& z : ch) agg[z.first] += z.second;
    std::vector<std::pair<int, double>> row;
    for (auto& z : agg) {
      std::vector<int> j = cn[i]; bool neg = false;
      for (size_t c = 0; c < j.size(); ++c) { j[c] += z.first[c]; if (j[c] < 0) neg = true; }
      if (neg) { K.out_mass[i] += z.second; continue; }   // cannot occur with <= copies errors; kept as a guard
      auto it = idx.find(j);
      if (it == idx.end()) K.out_mass[i] += z.second; else row.push_back({it->second, z.second});
    }
    std::sort(row.begin(), row.end());
    for (auto& z : row) { K.child.push_back(z.first); K.prob.push_back(z.second); }
  }
  K.start[nE] = K.child.size();
  return K;
}

// E[min(Poisson(n a), n)]
static double bint(double n, double a) {
  if (n <= 0 || a <= 0) return 0.0;
  double lam = n * a;
  if (n > 2000 && a < 0.5) return lam;   // P(X >= n) < 1e-300 here; P(X <= n - 2) = 1 to double precision
  double lo = (n >= 2) ? R::ppois(n - 2, lam, 1, 0) : 0.0;
  double hi = R::ppois(n - 1, lam, 0, 0);
  return lam * lo + n * hi;
}
static double bfrac(double x, double a, int closure) {
  if (x <= 0 || a <= 0) return 0.0;
  if (closure == 1) return x * std::min(a, 1.0);
  double n0 = std::floor(x), w = x - n0;
  if (w == 0) return bint(n0, a);
  return (1 - w) * bint(n0, a) + w * bint(n0 + 1, a);
}

struct StepLog { double boundary = 0, tail = 0, divisions = 0, sub1_mass = 0, sub1_div = 0; };

static StepLog one_step(std::vector<double>& x, const std::vector<double>& a, const Kernel& K, int closure, std::vector<double>& buf) {
  int nE = x.size(); StepLog L;
  buf.assign(nE, 0.0);
  for (int i = 0; i < nE; ++i) {
    double xi = x[i]; if (xi <= 0) continue;
    if (xi < 1) L.sub1_mass += xi;
    double b = bfrac(xi, a[i], closure);
    if (b <= 0) continue;
    L.divisions += b; if (xi < 1) L.sub1_div += b;
    buf[i] -= b;
    if (K.zero_parent[i]) continue;
    double twob = 2 * b;
    for (int k = K.start[i]; k < K.start[i + 1]; ++k) buf[K.child[k]] += twob * K.prob[k];
    L.boundary += twob * K.out_mass[i]; L.tail += twob * K.tail[i];
  }
  for (int i = 0; i < nE; ++i) x[i] += buf[i];
  return L;
}

static List finish_records(const std::vector<std::vector<double>>& rec, const IntegerVector& record_steps) {
  List out(rec.size());
  for (size_t r = 0; r < rec.size(); ++r) out[r] = NumericVector(rec[r].begin(), rec[r].end());
  out.attr("names") = as<CharacterVector>(record_steps);
  return out;
}

// [[Rcpp::export]]
List fp_det_kernel_check(CharacterVector E, double beta, int m_max) {
  Kernel K = build_kernel(E, beta, m_max);
  int nE = E.size(); NumericVector rowsum(nE), outm(nE), tl(nE); IntegerVector nnz(nE);
  for (int i = 0; i < nE; ++i) { double s = 0; for (int k = K.start[i]; k < K.start[i + 1]; ++k) s += K.prob[k];
    rowsum[i] = s; outm[i] = K.out_mass[i]; tl[i] = K.tail[i]; nnz[i] = K.start[i + 1] - K.start[i]; }
  IntegerVector ch(K.child.begin(), K.child.end()); NumericVector pr(K.prob.begin(), K.prob.end());
  IntegerVector st(K.start.begin(), K.start.end());
  return List::create(_["in_E"] = rowsum, _["out_of_E"] = outm, _["tail"] = tl, _["nnz"] = nnz, _["start"] = st, _["child"] = ch, _["prob"] = pr);
}

// [[Rcpp::export]]
NumericVector fp_det_b(NumericVector x, NumericVector a, int closure) {
  NumericVector out(x.size()); for (int i = 0; i < x.size(); ++i) out[i] = bfrac(x[i], a[i], closure); return out;
}

// [[Rcpp::export]]
List fp_det_run(CharacterVector E, NumericVector rates, NumericVector x0, double beta, double dt, int n_steps,
                IntegerVector record_steps, int mode, double M, double cull, IntegerVector fixed_steps, NumericVector fixed_r,
                int closure, int m_max) {
  int nE = E.size();
  if (rates.size() != nE || x0.size() != nE) stop("rates and x0 must have the length of E");
  Kernel K = build_kernel(E, beta, m_max);
  std::vector<double> a(nE), x(x0.begin(), x0.end()), buf;
  double max_fdt = 0; for (int i = 0; i < nE; ++i) { a[i] = std::max(rates[i], 0.0) * dt; max_fdt = std::max(max_fdt, a[i]); }
  std::unordered_map<int, double> sched; for (int k = 0; k < fixed_steps.size(); ++k) sched[fixed_steps[k]] = fixed_r[k];
  std::vector<std::vector<double>> rec; std::vector<int> ev_step; std::vector<double> ev_before, ev_r, ev_after;
  NumericVector tot(n_steps + 1), bnd(n_steps + 1), tl(n_steps + 1), dv(n_steps + 1), s1m(n_steps + 1), s1d(n_steps + 1);
  double T0 = 0; for (double v : x) T0 += v; tot[0] = T0;
  auto record = [&](int step) { for (int r = 0; r < record_steps.size(); ++r) if (record_steps[r] == step) {
    double T = 0; for (double v : x) T += v; std::vector<double> q(nE); for (int i = 0; i < nE; ++i) q[i] = x[i] / T; rec.push_back(q); } };
  record(0);
  bool negative = false;
  for (int step = 1; step <= n_steps; ++step) {
    StepLog L = one_step(x, a, K, closure, buf);
    double T = 0; for (double v : x) { T += v; if (v < -1e-9) negative = true; }
    double r = -1;
    if (mode == 0 && T > M) r = std::min(cull, M / T);
    if (mode == 1 && sched.count(step)) r = sched[step];
    if (r >= 0) { for (double& v : x) v *= r; ev_step.push_back(step); ev_before.push_back(T); ev_r.push_back(r); ev_after.push_back(T * r); T *= r; }
    tot[step] = T; bnd[step] = L.boundary; tl[step] = L.tail; dv[step] = L.divisions; s1m[step] = L.sub1_mass; s1d[step] = L.sub1_div;
    record(step);
  }
  return List::create(_["freq"] = finish_records(rec, record_steps),
    _["events"] = DataFrame::create(_["step"] = ev_step, _["total_before"] = ev_before, _["r"] = ev_r, _["total_after"] = ev_after),
    _["total"] = tot, _["boundary_loss"] = bnd, _["tail_bound"] = tl, _["divisions"] = dv, _["sub1_mass"] = s1m, _["sub1_divisions"] = s1d,
    _["negative_mass"] = negative, _["max_fdt"] = max_fdt, _["nnz"] = (int) K.child.size());
}

// [[Rcpp::export]]
List fp_det_joint(CharacterVector E, NumericVector rates_K, NumericVector rates_N, NumericVector x0, double beta, double dt,
                  int n_steps, IntegerVector record_steps, double M, double cull, int closure, int m_max) {
  int nE = E.size();
  Kernel K = build_kernel(E, beta, m_max);
  std::vector<double> aK(nE), aN(nE), xK(x0.begin(), x0.end()), xN(x0.begin(), x0.end()), buf;
  for (int i = 0; i < nE; ++i) { aK[i] = std::max(rates_K[i], 0.0) * dt; aN[i] = std::max(rates_N[i], 0.0) * dt; }
  std::vector<int> ev_step; std::vector<double> ev_TK, ev_TN, ev_r;
  for (int step = 1; step <= n_steps; ++step) {
    one_step(xK, aK, K, closure, buf); one_step(xN, aN, K, closure, buf);
    double TK = 0, TN = 0; for (double v : xK) TK += v; for (double v : xN) TN += v;
    double Tm = std::max(TK, TN);
    if (Tm > M) { double r = std::min(cull, M / Tm); for (double& v : xK) v *= r; for (double& v : xN) v *= r;
      ev_step.push_back(step); ev_TK.push_back(TK); ev_TN.push_back(TN); ev_r.push_back(r); }
  }
  return List::create(_["schedule"] = DataFrame::create(_["step"] = ev_step, _["total_K_before"] = ev_TK, _["total_N_before"] = ev_TN, _["r"] = ev_r));
}
