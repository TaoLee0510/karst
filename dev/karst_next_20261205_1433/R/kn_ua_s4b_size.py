"""Line UA, step 4.3a, revision 2: chances and prices added in D_UA_CONFIRM_DRAFT_r2.  Planning only, no result.

  python3 -I R/kn_ua_s4b_size.py OUTDIR       (run in the study folder; writes order.tsv, advice.tsv, balance.tsv, price_b.tsv)

Reads: m2_fc_by.tsv (score_m2 of ua_s3m2_20261229), OUTDIR/chance.tsv (R/kn_ua_s4_size.py), bal_counts.tsv (ua_bal_20261229).
order    the second claim, repaired forecast on the default trend against default KARST: chance of its pass line, as in kn_ua_s4_size.py.
advice   question T5: chance that the new trend is NOT shown above 0 on both sets (reading A), or on neither set (reading B). Sets independent.
balance  the add-on: wrong signs D (default setting) and B (balance_level = "free"), own landscapes, base values as in D_UA_M2_RUN_r4 part 3
         (pooled share, at least 20 large steps from at least 3 data sets); chance of each reading with 24 bases, 8 of them at 1.1e-4.
"""
import csv, math, sys
from collections import defaultdict
from statistics import NormalDist, mean, median, stdev
ND, K, Z = NormalDist(), 1.2533, 1.959964
out = sys.argv[1]
rows = lambda f: list(csv.DictReader(open(f), delimiter="\t"))
def write(name, head, body):
    with open(out + "/" + name, "x") as f:
        f.write("\t".join(head) + "\n")
        for b in body: f.write("\t".join("%.4f" % x if isinstance(x, float) else str(x) for x in b) + "\n")

body = []
for s, n in (("own_pool3", 24), ("cpl_old15", 16)):
    r = [x for x in rows("results_local/ua/ua_s3m2_20261229/score_m2/m2_fc_by.tsv") if x["measure"] == "log_score" and x["by"] == "all"
         and x["set"] == s and x["rate"] == "default" and x["arm"] == "F1b-m+default" and x["ref"] == "K0+default"][0]
    v, lo, hi, m = float(r["value"]), float(r["lo"]), float(r["hi"]), int(r["n_base"])
    se = (hi - lo) / (2 * Z); sd = se * math.sqrt(m) / K
    c = []
    for spread, unsure in ((1, 0), (1.5, 1)):
        a = spread * K * sd / math.sqrt(n); tot = math.hypot(a, se * unsure)
        c.append(1 - ND.cdf((max(.12, Z * a) - v) / tot))
    body.append([s, m, v, lo, hi, n] + c + [.12 / v])
write("order.tsv", ["set", "dev_bases", "value", "lo", "hi", "new_bases", "chance_as_development", "chance_careful", "margin_as_share_of_value"], body)

ch = {(x["set"], x["bases"]): x for x in rows(out + "/chance.tsv") if x["comparison"] == "G3-F1b-m" and x["rate"] == "default" and x["reading"] == "above0"}
o, c = ch[("own_pool3", "24")], ch[("cpl_old15", "16")]
write("advice.tsv", ["version", "own_above0", "coupled_above0", "A_not_shown_on_both", "B_shown_on_neither"],
      [[k, float(o[k]), float(c[k]), 1 - float(o[k]) * float(c[k]), (1 - float(o[k])) * (1 - float(c[k]))] for k in ("as_development", "careful_spread_1.5", "estimate_uncertain", "both")])

B = defaultdict(lambda: {"D": [0, 0, 0], "B": [0, 0, 0]}); rate = {}
for x in rows("results_local/ua/ua_bal_20261229/bal_counts.tsv"):
    if x["set"] != "own_pool3" and not x["set"].startswith("own"): continue
    if x["fit"] in "DB" and int(x["n_sign_den"]) > 0:
        a = B[x["base"]][x["fit"]]; a[0] += int(x["n_sign"]); a[1] += int(x["n_sign_den"]); a[2] += 1; rate[x["base"]] = x["rate_id"]
d = {b: 100 * (q["B"][0] / q["B"][1] - q["D"][0] / q["D"][1]) for b, q in B.items() if q["D"][1] >= 20 and q["D"][2] >= 3}
body = []
for name, sel, n in [("all", list(d), 24)] + [(r, [b for b in d if rate[b] == r], 8) for r in sorted(set(rate.values()))]:
    x = [d[b] for b in sel]; m, s = mean(x), stdev(x); se, sen = s / math.sqrt(len(x)), s / math.sqrt(n)
    body.append([name, len(x), m, min(x), max(x), s, n, ND.cdf((-Z * sen - m) / sen), ND.cdf((1 - m) / sen), ND.cdf((1 - m) / math.hypot(sen, se)), ND.cdf(1 / sen)])
write("balance.tsv", ["rate_id", "dev_bases", "diff_mean_points", "min", "max", "sd", "new_bases", "chance_interval_below0", "chance_value_at_most_1", "same_value_uncertain", "chance_value_at_most_1_if_truth_0"], body)

fit, read = {"own": .123 / 5, "cpl": .0231}, (.56 + .27) / 338
write("price_b.tsv", ["what", "own_and_controls", "coupled", "fits_cpu_h", "reading_cpu_h", "total"],
      [[w, a, b, a * fit["own"] + b * fit["cpl"], (a + b) * read, a * fit["own"] + b * fit["cpl"] + (a + b) * read]
       for w, a, b in (("in the test", 2016, 1890), ("development, own bases, at most", 1620, 0))])
