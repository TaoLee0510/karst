"""Line UA, step 4.4 (UA_4.4): numbers of the two drafts, the note and REP_UA_BAL_Ver2 worked out again from the stored tables.
  python3 -I R/kn_ua_s4_drafts.py        (run in the study folder; prints only, writes nothing)
"""
import csv, collections
def rows(f): return list(csv.DictReader(open("results_local/ua/" + f), delimiter="\t"))
S = "ua_s3m2_20261229/score_m2/"
print("# forecast, all units (m2_fc_by.tsv)")
for r in rows(S + "m2_fc_by.tsv"):
    if r["measure"] == "log_score" and r["by"] == "all" and r["set"] in ("own_pool3", "cpl_old15") and r["arm"].split("+")[0] in ("G3", "F1b-m"):
        print(r["set"], r["rate"], r["arm"], r["ref"], *["%+.4f" % float(r[c]) for c in ("value", "lo", "hi")], r["word"], "gamma", r["gamma"][:5])
print("# new against default trend (m2_fc.tsv)")
for r in rows(S + "m2_fc.tsv"):
    if r["kind"] == "log_score": print(r["set"], r["rate"], *["%+.4f" % float(r[c]) for c in ("D", "lo", "hi")], r["word"])
g = {(r["set"], r["ref"]): float(r["gamma"]) for r in rows(S + "m2_fc_by.tsv") if r["measure"] == "log_score" and r["by"] == "all" and r["rate"] == "true" and r["arm"] == "G3"}
print("# pass line: 10% of the gain", [(s, round(.1 * g[s, "K0"], 3)) for s in ("own_pool3", "cpl_old15")], "shares of 0.12", round(.12 / .3885, 3), round(.12 / .5133, 3))
ch = {(r["comparison"], r["set"], r["bases"], r["reading"]): r for r in rows("s4/chance.tsv") if r["rate"] == "default"}
for k in ("as_development", "both"):
    a, b = float(ch["G3-F1b-m", "own_pool3", "24", "above0"][k]), float(ch["G3-F1b-m", "cpl_old15", "16", "above0"][k])
    print("# T5", k, "own", a, "coupled", b, "on both", round(a * b, 3), "not on both", round(1 - a * b, 3), "on neither", round((1 - a) * (1 - b), 3))
own, ctl, cpl = (24 + 8) * 54, (24 + 8) * 9, (16 + 5) * 90
def price(fit, k0, N, T, data): return 4 * fit + 2 * k0 + 4 * (70.28 / 3372 + 787.31 / 6744) + 2 * N + T + data + 2 * 28.55 / 3372
po, pc = price(.123 / 5, .0262, .1028, .0945, .0216), price(.0231, .0332, 438.05 / 1800, 241.42 / 899, .0347)
print("# data sets", own, ctl, cpl, own + ctl + cpl, "price per", round(po, 3), round(pc, 3), "total", round((own + ctl) * po + cpl * pc))
print("# T6 price: in test", 2016 + 1890, "fits", round(2016 * .123 / 5 + 1890 * .0231 + 3906 * .83 / 338, 1), "development", round(1620 * (.123 / 5 + .83 / 338), 1))
print("# balance.tsv"); [print(*list(r.values())[:11]) for r in rows("s4/balance.tsv")]
print("# trend shares named")
for r in rows("s4/trend_share.tsv"):
    if (r["level"].startswith("p0p25") or r["level"] == "iso:lit1"): print(r["set"], r["by"], r["level"], r["pct"][:5], r["pct_hi"][:5])
B = "ua_bal_20261229/"
print("# balance reading (bal_table.tsv)")
for r in rows(B + "bal_table.tsv"):
    if r["set"] == "own_pool3" and r["by"] in ("all", "true_rate") and r["fault"] in ("S", "W"):
        print(r["by"], r["level"], r["fault"], r["n_bases"], r["n_data_sets"], r["n_pairs"], *[round(100 * float(r[c]), 1) for c in ("share_D", "share_B", "share_N", "share_T")])
a = collections.defaultdict(lambda: collections.defaultdict(int))
for r in rows(B + "bal_counts.tsv"):
    if r["set"] == "own_pool3":
        x = a[r["base"]]; f = r["fit"]
        x["n" + f] += int(r["n_den"]); x["w" + f] += int(r["n_low"]) + int(r["n_high"])
d = sorted(100 * (x["wB"] / x["nB"] - x["wD"] / x["nD"]) for x in a.values())
print("# by base, W difference", [round(v, 2) for v in d], "mean", round(sum(d) / len(d), 2), "without two largest falls", round(sum(d[2:]) / len(d[2:]), 2))
