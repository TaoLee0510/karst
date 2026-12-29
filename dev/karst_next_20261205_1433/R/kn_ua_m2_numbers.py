# kn_ua_m2_numbers.py -- the three small calculations of design/D_UA_M2.md (line UA, module M2, 2026-12-28). It reads no data set, fit or forecast.
#   python3 R/kn_ua_m2_numbers.py
from math import comb, exp, expm1

RATES = (1.1e-4, 4.9e-4, 2.2e-3)      # the true rates lit1, lit2, lit3
DEFAULT = 5e-5

def f(gap, h):                        # (1 - exp(-gap h)) / gap: feeding over the history h
    x = gap * h
    if abs(x) < 1e-10: return h
    if x < -600: return float("inf")
    return -expm1(-x) / gap

def solve(g, lo, hi):                 # g falls with its argument
    for _ in range(300):
        m = (lo + hi) / 2
        if g(m) > 0: lo = m
        else: hi = m
    return (lo + hi) / 2

# 1. One frequent karyotype p feeds one neighbour j (first order, constant growth). The true gap d_p - d_j is GAP; the fit is told a rate k times too low. Which gap gives the same number of cells?
GAP = 0.05
print("1. gap per day that the fit needs; true gap", GAP, "; columns: true rate", RATES)
for h in (30, 70, 300, 1000, 3000):
    print("   first time point, history", h, [round(solve(lambda x: f(x, h) - b / DEFAULT * f(GAP, h), -2, 50), 4) for b in RATES])
for T in (11, 26, 70):
    print("   change over", T, "days, cloud in balance, free start",
          [round(solve(lambda x: exp(-x * T) / GAP + DEFAULT / b * f(x, T) - 1 / GAP, -0.5, 2.0), 4) for b in RATES])
print("   gap divided by the rate factor", [round(GAP * DEFAULT / b, 4) for b in RATES])

# 2. Expected cells at a neighbour of a karyotype with 200 counted cells and 2 copies, long history, one division a day: 200 * 2 P / gap, P = b (1 - b) for one copy more or less of two
print("2. expected cells", [(b, round(200 * 2 * b * (1 - b) / GAP, 2)) for b in (DEFAULT,) + RATES])

# 3. Bases that must fall so that the 95% percentile interval of a median over n bases lies below 0: the chance that a resample's median is not below 0 must stay under 2.5%
for n in (11, 23):
    m = (n + 1) // 2
    tail = [sum(comb(n, i) * (k / n) ** i * (1 - k / n) ** (n - i) for i in range(m, n + 1)) for k in range(n + 1)]
    kmax = max(k for k in range(n + 1) if tail[k] < 0.025)
    print("3. bases", n, ": at most", kmax, "may not fall, so", n - kmax, "must; chances for", kmax, "and", kmax + 1, ":", round(tail[kmax], 4), round(tail[kmax + 1], 4))
