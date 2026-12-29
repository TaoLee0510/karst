# kn_ua_p3_recompute.py | line UA, pre-diagnostic P3. Second computation of the P3 score from the per-node table,
# by the main session (not the author of the scorer, whose code was not opened), from design/D_UA_P3_r2.md part 3.
# Usage: python3 R/kn_ua_p3_recompute.py results_local/ua/p3/score
import csv, sys, statistics as st
from math import comb
from collections import OrderedDict
d = sys.argv[1]
rd = lambda f: list(csv.DictReader(open(f"{d}/{f}"), delimiter="\t"))
num = lambda x: None if x in ("NA", "") else float(x)
nodes = OrderedDict()
for r in rd("p3_nodes.tsv"): nodes.setdefault(r["dataset_id"], []).append(r)
theirs = {r["dataset_id"]: r for r in rd("p3_datasets.tsv")}
read = {r["item"]: r["value"] for r in rd("p3_reading.tsv")}
sdcol = dict(mode="sd_model", normal="sd_normal", curv="sd_curv", quad="sd_quad")
worst = 0.0; m1 = m2 = m3 = full = 0; out = []
def cmp(a, b):
    global worst
    worst = max(worst, abs(a - b))
for ds, rows in nodes.items():
    t = theirs[ds]
    # reference shift: mean of (mode - truth) over the scored nodes, from the mode values, used for all
    shift = sum(num(r["mode"]) - num(r["truth"]) for r in rows) / len(rows)
    given = num(rows[0]["shift"])
    se, cov = {}, {}
    for v, s in sdcol.items():
        e = [num(r[v]) - given - num(r["truth"]) for r in rows]
        se[v] = sum(x * x for x in e) / len(e)
        cov[v] = sum(abs(x) <= 1.96 * num(r[s]) for x, r in zip(e, rows)) / len(e)
        cmp(se[v], num(t["se_" + v])) if "se_" + v in t else None
        cmp(cov[v], num(t["cov_" + v]))
    cmp(len(rows), num(t["n_scored"]))
    fm = num(t["full_med_sd"]); ratio = num(t["time_quad"]) / num(t["time_fit"]); cmp(ratio, num(t["time_ratio"]))
    m1 += se["quad"] < se["mode"]; m2 += abs(cov["quad"] - .95) < abs(cov["mode"] - .95); m3 += ratio <= .5; full += fm > .1
    out.append((ds.split("__")[2], len(rows), 100 * (se["quad"] / se["mode"] - 1), cov["mode"], cov["quad"], num(t["cov_cal_mode"]), num(t["cov_cal_quad"]), ratio, fm, given - shift,
                num(t["unstable_scored"]), num(t["move_median_sd"]), num(t["quad25_max_sd"])))
n = len(nodes); p = sum(comb(n, k) for k in range(m1, n + 1)) / 2 ** n
fails = not (m1 >= 10 and m2 >= 10 and m3 == n)
reading = "may be proposed" if not fails else ("not decided by this shortcut" if full >= 3 else "closes")
print(f"data sets {n}, bases {len({t['base_seed'] for t in theirs.values()})}; largest difference from the scorer {worst:.2e}")
print(f"rule 1: {m1} of {n} (sign p {p:.6f}); rule 2: {m2}; rule 3: {m3}; full above 0.1 sd: {full}; reading: {reading}; scorer: {read['reading']}")
ok = (m1, m2, m3, full) == tuple(int(read[k]) for k in ("rule1_sets", "rule2_sets", "rule3_sets", "full_sets_above")) and reading == read["reading"] and worst < 1e-10
print("AGREES" if ok else "DIFFERS")
print("rate nodes change% cov_mode cov_quad cal_mode cal_quad time_ratio full_med_sd shift_minus_mean unstable move_med_sd q25_max_sd")
for o in out: print(" ".join(x if isinstance(x, str) else f"{x:.4g}" for x in o))
