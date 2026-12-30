#!/usr/bin/env python3
"""report_tables_g0.py TABLES_DIR OUT.md -- the tables of the G0 report as markdown, by landscape type and true missegregation rate, from the TSV files of scripts/export_tables.R.
Selects and formats; computes nothing but the counts named in the text. Landscape tables follow the family rule of plan 3.5 (R/baseline_more.R)."""
import csv, sys, collections
d, out = sys.argv[1], sys.argv[2]
def read(n):
    with open(f"{d}/{n}.tsv", encoding="utf-8", newline="") as f: return list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))
GROUPS = [("A", "Own landscapes with a driver event"), ("B", "Coupled landscapes, no event"), ("C1", "One smooth random field"), ("C2", "Patchy mixture of three fields"), ("TRJ patchy", "Trajectory set, patchy"), ("TRJ structured", "Trajectory set, structured")]
RATES = [("r1", "5e-5"), ("lit1", "1.1e-4"), ("lit2", "4.9e-4"), ("lit3", "2.2e-3"), ("lit1 to lit3", "all above 5e-5")]
NAMES = {"U0": "KARST", "K0": "KARST forecast map", "R2": "KARST, repaired map", "UAC": "KARST, repaired map + new trend (comparator)", "AD": "alfak-dev", "AM": "alfak-main", "NC": "no change", "N0": "equal rates", "Nmatch": "equal rates on the repaired map", "N": "equal rates, informed", "T": "true landscape"}
f = lambda v, k=2: "–" if v in ("", "NA", None) else f"{float(v):.{k}f}"
def ci(r, k=2): return f(r["estimate"], k) + ("" if r["ci_low"] in ("NA", "") else f" [{f(r['ci_low'], k)}, {f(r['ci_high'], k)}]") + (f" ({r['n_family']})" if r["estimate"] not in ("NA", "") else "")
L = []; add = L.append
def table(rows, key, columns, arm, k=2):
    idx = {key(r): r for r in rows if r["beta_input"] == arm}; seen = {(r["group"], r["rate_id"]) for r in rows if r["beta_input"] == arm}
    add("| Landscapes | True rate | " + " | ".join(c[1] for c in columns) + " |"); add("|---|---|" + "---|" * len(columns))
    for g, gn in GROUPS:
        for q, qn in RATES:
            if (g, q) not in seen or (q == "lit1 to lit3" and sum((g, z) in seen for z in ("lit1", "lit2", "lit3")) < 2): continue
            add(f"| {gn} | {qn} | " + " | ".join(ci(idx[(g, q) + c[0]], k) if (g, q) + c[0] in idx else "–" for c in columns) + " |")
    add("")
land, gain, vers, flow, split, shift = (read(n) for n in ("more_landscape", "baseline_gain", "more_versus", "baseline_flow", "baseline_split", "more_shift"))
VIEWS = [("U0 native", NAMES["U0"]), ("K0 map", NAMES["K0"]), ("R2 map", NAMES["R2"]), ("UAC native", "KARST with the new trend (comparator)"), ("AD map", NAMES["AD"]), ("AM map", NAMES["AM"])]
for arm, an in (("D", "the default rate 5e-5 is supplied"), ("O", "the true rate is supplied")):
    for m, t in (("ratio", "Error of the steps between neighbouring karyotypes, as a multiple of the error of calling every step zero (below 1 is better than zero steps)"), ("BA", "Balanced accuracy of the direction of steps (0.5 is chance; a step without a value counts as missed)"), ("wrong large", "Share of truly large steps with the wrong direction, among those with a fitted value"), ("missed large", "Share of truly large steps that are wrong, zero or without a value"), ("coverage", "Share of the steps that have a value")):
        add(f"**{t}; {an}.**"); add(""); table([r for r in land if r["measure"] == m and r["part"] == "all steps"], lambda r: (r["group"], r["rate_id"], r["view"]), [((v,), n) for v, n in VIEWS], arm)
    for m, t in (("ratio", "error as a multiple of zero steps"), ("BA", "balanced accuracy"), ("wrong large", "share of truly large steps with the wrong direction")):
        add(f"**Unmodified KARST by place of the step, {t}; {an}.** Inside: both karyotypes belong to the fitted domain."); add(""); table([r for r in land if r["measure"] == m and r["view"] == "U0 native"], lambda r: (r["group"], r["rate_id"], r["part"]), [((x,), x) for x in ("all steps", "inside the fitted domain", "outside the fitted domain", "both ends seen")], arm)
    add(f"**KARST forecast map against alfak on the steps where all maps have a value, paired; {an}.** Error ratio below 1 and positive accuracy differences favour KARST; negative differences in wrong large steps favour KARST."); add("")
    table([r for r in vers if r["view"] == "K0 map"], lambda r: (r["group"], r["rate_id"], r["against"], r["measure"]), [((v, m), f"{n}: {t}") for v, n in (("AD table", "alfak-dev"), ("AM table", "alfak-main")) for m, t in (("error ratio", "error ratio"), ("BA difference", "balanced accuracy"), ("wrong large difference", "wrong large steps"))], arm)
    add(f"**Forecast: log score per cell minus that of no change, mean of 11, 26 and 70 days; {an}.{' The true landscape is forecast at the true rate only, so here it stands at 5e-5 alone.' if arm == 'D' else ''}**"); add(""); table([r for r in gain if r["against"] == "NC" and r["horizon"].startswith("mean")], lambda r: (r["group"], r["rate_id"], r["method"]), [((m,), NAMES[m]) for m in ("K0", "R2", "UAC", "AD", "AM", "N0", "Nmatch", "N", "T")], arm, 3)
    add(f"**What the fitted differences add: log score per cell of the repaired map minus that of the same map with equal rates; {an}.**"); add(""); table([r for r in gain if r["against"] == "Nmatch"], lambda r: (r["group"], r["rate_id"], r["method"], r["horizon"]), [(("R2", h), t) for h, t in (("11", "11 days"), ("26", "26 days"), ("70", "70 days"), ("mean of 11, 26, 70", "mean of the three"))], arm, 3)
    add(f"**Data sets with a forecast at 70 days, of those planned; {an}.**"); add("")
    c = collections.defaultdict(lambda: [0, 0])
    for r in flow:
        if r["beta_input"] == arm and r["horizon"] == "70": z = c[(r["group"], r["rate_id"], r["method"])]; z[1] += int(r["sets"]); z[0] += int(r["sets"]) if r["status"] == "ok" else 0
    ms = ["K0", "R2", "UAC", "AD", "AM"]; add("| Landscapes | True rate | " + " | ".join(NAMES[m] for m in ms) + " |"); add("|---|---|" + "---|" * len(ms))
    for g, gn in GROUPS:
        for q, qn in RATES[:4]:
            if any((g, q, m) in c for m in ms): add(f"| {gn} | {qn} | " + " | ".join("%d of %d" % tuple(c[(g, q, m)]) if (g, q, m) in c else "–" for m in ms) + " |")
    add("")
add("**Where KARST's squared step error sits, default rate supplied.** Direct part of the supplied rate: the same division rates read with the supplied instead of the true rate; what the wrong rate does inside the fit is not in it. Steps at a frequent karyotype: their share of all steps, their share of the squared error, and the most that removing one common shift per frequent karyotype could take off the whole squared error."); add("")
x = [dict(r, method="supplied rate") for r in split if r["measure"] == "beta_share" and r["method"] == "U0" and r["scale"] == "native"] + [dict(r, method=r["measure"]) for r in shift if r["view"] == "U0 native"]
table(x, lambda r: (r["group"], r["rate_id"], r["method"]), [(("supplied rate",), "Direct part of the supplied rate"), (("share_steps",), "At a frequent karyotype: share of steps"), (("share_error",), "share of the squared error"), (("removable",), "removable by one shift each, at most")], "D")
add("**What the default rate costs against the true rate, same sets, true rates above 5e-5.** Error ratio: default over true rate, above 1 is worse with the default. Differences: default minus true rate."); add("")
arms = {(r["group"], r["rate_id"], r["view"], r["part"], r["measure"]): r for r in read("more_arms")}; fa = {(r["group"], r["rate_id"], r["method"]): r for r in read("baseline_arms") if r["measure"] == "log score difference"}
add("| Landscapes | True rate | KARST: error ratio, all steps | inside the fitted domain | outside | KARST: balanced accuracy | KARST: large steps with the wrong direction | repaired map: log score | alfak-dev: error ratio | alfak-dev: log score |"); add("|---|---|---|---|---|---|---|---|---|---|")
for g, gn in GROUPS:
    for q, qn in RATES[1:]:
        if q == "lit1 to lit3" and g == "B": continue
        z = [arms.get((g, q) + k) for k in (("U0 native", "all steps", "error ratio"), ("U0 native", "inside the fitted domain", "error ratio"), ("U0 native", "outside the fitted domain", "error ratio"), ("U0 native", "all steps", "BA difference"), ("U0 native", "all steps", "wrong large difference"))] + [fa.get((g, q, "R2")), arms.get((g, q, "AD map", "all steps", "error ratio")), fa.get((g, q, "AD"))]
        if any(z): add(f"| {gn} | {qn} | " + " | ".join(ci(r) if r else "–" for r in z) + " |")
add("")
add("**Pilot sets, default rate supplied: share of large steps to a neighbour without cells that point the wrong way (the neighbour on the other side has cells).** Of the 338 pilot sets only those in landscape families with at least 20 such steps from 3 sets enter; their numbers stand in the table."); add("")
add("| Landscapes | True rate | Setting | Families / sets / steps | Default setting | This setting | Difference |"); add("|---|---|---|---|---|---|---|")
PANEL = dict(GROUPS); PANEL["shown apart: coupled with event, hinge twin"] = "Coupled landscapes with an event (shown apart)"; order = {q: i for i, (q, _) in enumerate(RATES + [("all", "all rates")])}; rank = list(PANEL)
for r in sorted(read("m2"), key=lambda r: (rank.index(r["panel"]), order[r["rate_id"]], r["setting"])):
    if r["scale"] == "G": add(f"| {PANEL[r['panel']]} | {dict(RATES + [('all', 'all rates')])[r['rate_id']]} | {'level of the cloud free' if r['setting'] == 'balance_free' else 'starting shares free'} | {r['families']} / {r['sets']} / {r['cases']} | {100 * float(r['default_wrong']):.1f}% | {100 * float(r['other_wrong']):.1f}% | {100 * float(r['difference']):+.1f}" + ("" if r["low"] == "NA" else f" [{100 * float(r['low']):+.1f}, {100 * float(r['high']):+.1f}]") + " |")
open(out, "w", encoding="utf-8").write("\n".join(L) + "\n"); print(len(L), "lines")
