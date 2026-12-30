"""Line UA, step 4.3a: how many base landscapes show what difference, and the price.  Planning only, no result.

  python3 -I R/kn_ua_s4_size.py OUTDIR        (run in the study folder; writes size.tsv, chance.tsv, trend_share.tsv, price.tsv, boot_check.tsv)

Reads two development score tables of module M2 and nothing else: m2_fc.tsv, m2_fc_by.tsv (score_m2 of ua_s3m2_20261229).
Assumptions
  A1  The values of the bases are independent and roughly normal. Their spread is taken back from the 95% interval of the median:
      se = (hi - lo) / (2 * 1.96), sd = se * sqrt(n) / 1.2533.  (se of a median of normal values = 1.2533 sd / sqrt(n).)
  A2  New bases have the same mean and spread as the development bases. "careful" = spread 1.5 times larger.
  A3  "chance, estimate uncertain": the true difference is drawn from normal(development value, its se), then the new median.
  A4  An interval of the new test is value +- 1.96 se. boot_check.tsv compares this with the percentile bootstrap that the scorer uses.
"""
import csv, math, os, random, sys
from statistics import NormalDist, median

ND, K = NormalDist(), 1.2533
S = "results_local/ua/ua_s3m2_20261229/score_m2/"
MARGIN, HARM = 0.12, -0.02        # nat per cell: 10% of the possible gain over default KARST (1.18 own, 1.11 coupled); the plan's bound for the controls
rows = lambda f: list(csv.DictReader(open(f), delimiter="\t"))
num = lambda x: None if x in ("NA", "") else float(x)

fc = [r for r in rows(S + "m2_fc.tsv") if r["kind"] == "log_score"]
by = [r for r in rows(S + "m2_fc_by.tsv") if r["measure"] == "log_score"]

def reading(set_, rate, ref):
    if ref == "F1b-m":
        r = [x for x in fc if x["set"] == set_ and x["rate"] == rate][0]; v = num(r["D"])
    else:
        a, b = ("G3", ref) if rate == "true" else ("G3+default", ref + "+default")
        r = [x for x in by if x["by"] == "all" and x["set"] == set_ and x["rate"] == rate and x["arm"] == a and x["ref"] == b][0]; v = num(r["value"])
    n, lo, hi = int(r["n_base"]), num(r["lo"]), num(r["hi"])
    se = (hi - lo) / (2 * 1.959964)
    return dict(set=set_, rate=rate, ref=ref, n=n, v=v, lo=lo, hi=hi, gamma=num(r["gamma"]), se=se, sd=se * math.sqrt(n) / K)

def chance(R, n, kind, spread=1.0, unsure=False):
    """Chance that the reading comes out, normal approximation."""
    s = spread * K * R["sd"] / math.sqrt(n)
    tot = math.hypot(s, R["se"]) if unsure else s
    z = 1.959964
    up = lambda bound: 1 - ND.cdf((bound - R["v"]) / tot)      # P(new median > bound)
    if kind == "better":  return up(max(MARGIN, z * s))        # interval above 0 and value above the margin
    if kind == "above0":  return up(z * s)
    if kind == "below0":  return 1 - up(-z * s)
    if kind == "no_harm": return up(HARM + z * s)              # lower end above the harm bound
    if kind == "inside":                                       # interval within +-10% of the possible gain
        g = 0.1 * R["gamma"]; a, b = -g + z * s, g - z * s
        return max(0.0, up(a) - up(b)) if b > a else 0.0

out = sys.argv[1]; os.makedirs(out, exist_ok=True)
def write(name, head, body):
    with open(os.path.join(out, name), "w") as f:
        f.write("\t".join(head) + "\n")
        for b in body: f.write("\t".join(("%.4f" % x if isinstance(x, float) else str(x)) for x in b) + "\n")

SETS, RATES, NS = ("own_pool3", "cpl_old15"), ("true", "default"), (12, 16, 20, 24, 30, 36, 40, 48, 60)
size, ch = [], []
for ref in ("K0", "F1b-m", "N"):
    for set_ in SETS:
        for rate in RATES:
            R = reading(set_, rate, ref)
            need = math.ceil((((1.959964 + ND.inv_cdf(0.8)) * K * R["sd"]) / abs(R["v"])) ** 2)
            smallest = [(1.959964 + ND.inv_cdf(0.8)) * K * R["sd"] / math.sqrt(n) for n in (12, 24, 36, 60)]
            size.append(["G3-" + ref, set_, rate, R["n"], R["v"], R["lo"], R["hi"], R["sd"], need] + smallest)
            kinds = {"K0": ("better",), "N": ("above0", "below0"), "F1b-m": ("no_harm", "above0") + (("inside",) if rate == "true" else ())}[ref]
            for k in kinds:
                for n in NS:
                    ch.append(["G3-" + ref, set_, rate, k, n, chance(R, n, k), chance(R, n, k, 1.5), chance(R, n, k, 1.0, True), chance(R, n, k, 1.5, True)])
write("size.tsv", ["comparison", "set", "rate", "dev_bases", "value", "lo", "hi", "sd_between_bases", "bases_to_show_it_differs_from_0_80pct", "smallest_shown_n12", "n24", "n36", "n60"], size)
write("chance.tsv", ["comparison", "set", "rate", "reading", "bases", "as_development", "careful_spread_1.5", "estimate_uncertain", "both"], ch)

share = []
for r in by:
    if r["arm"].split("+")[0] == "G3" and r["ref"].split("+")[0] == "F1b-m" and r["set"] in SETS and r["rate"] == "true" and num(r["lo"]) is not None:
        g = num(r["gamma"]); share.append([r["set"], r["by"], r["level"], int(r["n_base"]), num(r["value"]), num(r["lo"]), num(r["hi"]), g, 100 * num(r["value"]) / g, 100 * num(r["lo"]) / g, 100 * num(r["hi"]) / g])
for r in fc:
    if r["set"] in SETS and r["rate"] == "true":
        g = num(r["gamma"]); share.append([r["set"], "all", "all", int(r["n_base"]), num(r["D"]), num(r["lo"]), num(r["hi"]), g, 100 * num(r["D"]) / g, 100 * num(r["lo"]) / g, 100 * num(r["hi"]) / g])
write("trend_share.tsv", ["set", "by", "level", "bases", "value", "lo", "hi", "possible_gain", "pct", "pct_lo", "pct_hi"], share)

# Bootstrap check of A4: made-up normal bases, percentile interval of the median, 400 trials of 600 resamples.
rng, bc = random.Random(20261229), []
for ref, set_, rate, n, kind in (("K0", "own_pool3", "default", 36, "better"), ("K0", "cpl_old15", "default", 24, "better"),
                                 ("F1b-m", "own_pool3", "default", 36, "no_harm"), ("F1b-m", "own_pool3", "default", 36, "above0"),
                                 ("N", "own_pool3", "default", 36, "below0"), ("N", "cpl_old15", "default", 24, "below0")):
    R, hit = reading(set_, rate, ref), 0
    for _ in range(400):
        x = [rng.gauss(R["v"], R["sd"]) for _ in range(n)]
        m = sorted(median(rng.choices(x, k=n)) for _ in range(600)); lo, hi, v = m[14], m[585], median(x)
        hit += {"better": lo > 0 and v > MARGIN, "no_harm": lo > HARM, "above0": lo > 0, "below0": hi < 0}[kind]
    bc.append(["G3-" + ref, set_, rate, kind, n, hit / 400, chance(R, n, kind)])
write("boot_check.tsv", ["comparison", "set", "rate", "reading", "bases", "bootstrap", "normal"], bc)

# Prices, CPU-hours per data set. Sources: log/L2D_hpc_actual.md (jobs kn2_l2d_a4n_*, a4c_*), results_local/l2d_confirm_plan/price.R, results_local/ua/ua_s2b_20261227/UA_hpc_actual_20261227b.md
BUNDLE, FC, UNIT = 70.28 / 3372, 787.31 / 6744, 28.55 / 3372
p = {"cpl": dict(fit=.0231, k0=.0332, N=438.05 / 1800, T=241.42 / 899, data=.0267 + .008, alfak=.0127 + .1667 + .135),
     "own": dict(fit=.123 / 5, k0=.0262, N=.1028, T=.0945, data=.0076 + .014, alfak=.0131 + .0863 + .0686)}
per = {k: 4 * q["fit"] + 2 * q["k0"] + 4 * (BUNDLE + FC) + 2 * q["N"] + q["T"] + q["data"] + 2 * UNIT for k, q in p.items()}
def plan(name, own, own2, cpl, cpl2):
    no, nk, nc = (own + own2) * 54, (own + own2) * 9, (cpl + cpl2) * 90      # own: 6 event conditions x 9 designs; controls: 1 background x 9; coupled: 10 x 9
    ua = (no + nk) * per["own"] + nc * per["cpl"]
    return [name, own, own2, cpl, cpl2, no, nk, nc, no + nk + nc, ua, no * p["own"]["alfak"] + nc * p["cpl"]["alfak"]]
write("price.tsv", ["plan", "own", "own_second_sim", "coupled", "coupled_second_sim", "data_sets_own", "controls", "coupled_sets", "all", "cpu_h_this_test", "cpu_h_alfak_beside"],
      [plan("recommended", 24, 8, 16, 5), plan("larger", 36, 12, 24, 8), plan("joined with line L2d's test", 36, 12, 40, 12), plan("sealed half, own only, at most", 24, 8, 0, 0)])
print("per data set, own %.3f coupled %.3f" % (per["own"], per["cpl"]))
