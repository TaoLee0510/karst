# kn_ua_x1_jump_share.py -- line UA, exploratory reading X1, second table: the day-0 jump beside the whole predicted distance of KARST at the model's level (K0m, 5 runs), unit by unit.
# Reason: the second author of X1 pointed out that X1's tables do not say how large the jump is against the predicted distance. Exploratory, after the results were seen; decides nothing.
# jump and own: from the first program (x1_start_jump/part_*) and from the second (x1_recompute/dist__*), compared; pred0: the stored value of the unit records, as in part_*.
# Run in results_local/ua/ua_s2a_20261225: python3 -I ../../../R/kn_ua_x1_jump_share.py
import csv, glob, statistics as st
def rd(p): return [r for f in sorted(glob.glob(p)) for r in csv.DictReader(open(f), delimiter="\t")]
A = rd("x1_start_jump/part_*.tsv"); B = {(r["dataset_id"], r["horizon"]): r for r in rd("x1_recompute/dist__*.tsv")}
assert len(A) == 1014 and len(B) >= 1012
d = max(abs(float(r[c]) - float(B[(r["dataset_id"], r["horizon"])][c])) for r in A if (r["dataset_id"], r["horizon"]) in B and r["pred0"] != "NA" for c in ("jump", "own"))
print("largest difference of jump and own between the two programs: %.1e" % d)
out = [("set", "horizon", "n_units", "n_with_jump", "median_jump", "median_pred0", "median_share", "share_q25", "share_q75")]
for s in sorted({r["set"] for r in A}):
    for h in ("11", "26", "70"):
        x = [(float(r["jump"]), float(r["pred0"])) for r in A if r["set"] == s and r["horizon"] == h and r["pred0"] not in ("NA", "")]
        q = [j / p for j, p in x if p > 0]
        k = st.quantiles(q, n=4, method="inclusive")
        out.append((s, h, len(x), sum(j > 1e-6 for j, _ in x), st.median(j for j, _ in x), st.median(p for _, p in x), k[1], k[0], k[2]))
with open("x1_start_jump/x1_jump_share.tsv", "w") as f: f.writelines("\t".join(map(str, r)) + "\n" for r in out)
for r in out: print(*(("%.3f" % v) if isinstance(v, float) else v for v in r), sep="  ")
