#!/usr/bin/env python3
"""Number check of REP_UA_stage2A2_Ver1.md and NOTE_UA_G2A2_Ver1.md (brief UA_2A.15c).
Run: python3 -I R/kn_ua_2a2_report_check.py [Ver1|Ver2]   (standard library, read only; default Ver1)."""
import csv, hashlib, os, re, sys
H = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
U = H + "/results_local/ua/ua_s2a2_20261226/"
Z2 = H + "/results_local/ua/ua_s2a_20261225/zsheet/"
def sha(p): return hashlib.sha256(open(p, "rb").read()).hexdigest()
def man(d, mf):
    return {r["file"]: r["sha256"] for r in csv.DictReader(open(d + mf), delimiter="\t") if r["role"] == "output"}
MAN = {U + "score_main/": man(U + "score_main/", "ua_manifest.tsv"),
       U + "score_default/": man(U + "score_default/", "ua_manifest.tsv"),
       U + "zsheet_b1/": man(U + "zsheet_b1/", "ua_z_manifest.tsv"),
       Z2: man(Z2, "ua_z_manifest.tsv")}
def load(d, f):
    assert sha(d + f) == MAN[d][f], "sha " + d + f
    return list(csv.DictReader(open(d + f), delimiter="\t"))
S = lambda f: load(U + "score_main/", f)
S0 = lambda f: load(U + "score_default/", f)
def one(t, **k):
    r = [x for x in t if all(x[a] == b for a, b in k.items())]
    assert len(r) == 1, (k, len(r))
    return r[0]
SETS = ["pilot_own_pool3", "pilot_cpl_old15", "pilot_bg-G", "pilot_bg-MG"]
OWN, CPL = SETS[0], SETS[1]

def tables(path):
    out, cur = [], []
    for i, l in enumerate(open(path, encoding="utf-8").read().split("\n"), 1):
        if l.startswith("|"):
            cur.append((i, [c.strip() for c in l.strip().strip("|").split("|")]))
        elif cur:
            out.append([cur[0]] + cur[2:]); cur = []
    return out

NUM = re.compile(r"[+\-−]?\d+(?:\.\d+)?(?:e-?\d+)?")
def nums(s): return NUM.findall(s)
CNT = {}
def cmpv(tab, line, label, printed, src):
    c = CNT.setdefault(tab, [0, 0]); c[0] += 1
    p = printed.replace("−", "-")
    d = len(p.split(".")[1]) if "." in p else 0
    ok = src not in (None, "", "NA") and abs(float(p) - float(src)) <= 0.5 * 10 ** -d + 1e-12
    if ok and d and float(p) != 0 and (p[0] in "+-") and (p[0] == "-") != (float(src) < 0): ok = False
    if not ok:
        c[1] += 1; print("DIFF", tab, "line", line, label, "printed", printed, "source", src)
def cmpw(tab, line, label, printed, src):
    c = CNT.setdefault(tab + " words", [0, 0]); c[0] += 1
    if printed != src:
        c[1] += 1; print("WORD", tab, "line", line, label, "printed", repr(printed), "source", repr(src))
def cell(tab, line, label, text, src, word=None):
    n = nums(text)
    if len(n) != len(src): print("SHAPE", tab, line, label, text, src)
    for a, b in zip(n, src): cmpv(tab, line, label, a, b)
    w = text.split("]")[-1].replace("*", "").strip() if "]" in text else ""
    if word is not None:
        cmpw(tab, line, label, w, word + (" (not known)" if word in ("not decided", "not read") else ""))

diff, fa, byrate, sel = S("ua_diff.tsv"), S("ua_fa.tsv"), S("ua_by_rate.tsv"), S("ua_sel.tsv")
fig2d, di, g52, guard = S("ua_fig2d.tsv"), S("ua_d_i.tsv"), S("ua_guard52.tsv"), S("ua_guardrails.tsv")
def D(sett, eng, a, b): return one(diff, set=sett, engine=eng, arm=a, ref=b)
def ivl(r): return [r["D"], r["lo"], r["hi"]]

VER = sys.argv[1] if len(sys.argv) > 1 else "Ver1"
rep = tables(H + f"/report/REP_UA_stage2A2_{VER}.md")
note = tables(H + f"/report/NOTE_UA_G2A2_{VER}.md")
# Ver2 adds a table "50 against 20 landscapes" in section 4
new50 = [t for t in rep if t[0][1][0].startswith("50 against 20")]
rep = [t for t in rep if t not in new50]
if new50:
    dr = S("ua_draws.tsv")
    for line, c in new50[0][1:]:
        rt, s = c[0].split(", ")
        a = {"Route 1": "K0m", "Route 2": "F1b-m"}[rt]
        r = one(dr, set=OWN if s == "own" else CPL, arm=a + "-p50", ref=a + "-p")
        for j, k in enumerate(["value", "abs_median", "abs_p90"]):
            cell("R11 50 against 20", line, c[0] + " " + k, c[1 + j], [r[k]])
# R1 first page
t = rep[0]
spec = {"Shrinkage, route 1": ("abm5", "K0m-z", "K0m"), "Shrinkage, route 2": ("abm5", "F1b-m-z", "F1b-m"),
        "Averaging, route 1 (calculation)": ("det", "K0m-p", "K0m"), "Averaging, route 2 (calculation)": ("det", "F1b-m-p", "F1b-m")}
for line, c in t[1:]:
    e, a, b = spec[c[0]]
    for j, s in enumerate([OWN, CPL]):
        r = D(s, e, a, b); cell("R1 first page", line, c[0] + " " + s, c[1 + j], ivl(r), r["word"])
# R2 and note table
pairs = {"Route 1 minus default KARST": ("K0m", "K0"), "Route 2 minus default KARST": ("F1b-m", "K0"),
         "Route 2 minus route 1": ("F1b-m", "K0m"), "Route 1 minus neutral": ("K0m", "N"), "Route 2 minus neutral": ("F1b-m", "N")}
for line, c in rep[1][1:]:
    a, b = pairs[c[0]]
    for j, s in enumerate(SETS):
        r = D(s, "abm5", a, b); cell("R2 routes", line, c[0] + " " + s, c[1 + j], ivl(r), r["word"])
# R3 F-a
fab = [("K0m-z", "K0m", OWN), ("K0m-z", "K0m", CPL), ("F1b-m-z", "F1b-m", OWN), ("F1b-m-z", "F1b-m", CPL)]
for line, c in rep[2][1:]:
    for j, (a, b, s) in enumerate(fab):
        r = one(fa, set=s, arm=a, ref=b, nodes="all", distance=c[0])
        cell("R3 map error", line, f"d{c[0]} {a} {s}", c[1 + j], [r["ratio"]])
# R4 other settings
sm = {"Weaker shrinkage": "c1", "Stronger shrinkage": "c4", "Only the model's own uncertainty": "sm", "Stronger only for karyotypes without cells": "tier"}
for line, c in rep[3][1:]:
    for j, (b, s) in enumerate([("K0m", OWN), ("K0m", CPL), ("F1b-m", OWN), ("F1b-m", CPL)]):
        r = D(s, "det", f"{b}-z.{sm[c[0]]}", b); cell("R4 settings", line, f"{c[0]} {b} {s}", c[1 + j], ivl(r), r["word"])
# R5 averaging
av = {"Route 1, 20 landscapes": ("K0m-p", "K0m"), "Route 2, 20 landscapes": ("F1b-m-p", "F1b-m"),
      "Route 1, shrunk, then 20 landscapes": ("K0m-zp", "K0m"), "Route 2, shrunk, then 20 landscapes": ("F1b-m-zp", "F1b-m"),
      "Route 1, with KARST's wider calibrated spread": ("K0m-p.cal", "K0m"), "Route 2, with KARST's wider calibrated spread": ("F1b-m-p.cal", "F1b-m")}
for line, c in rep[4][1:]:
    a, b = av[c[0]]
    for j, s in enumerate(SETS):
        r = D(s, "det", a, b); cell("R5 averaging", line, c[0] + " " + s, c[1 + j], ivl(r), r["word"])
# R6 by rate
br = dict(spec); br.update({"Route 1 minus default KARST": ("abm5", "K0m", "K0"), "Route 2 minus default KARST": ("abm5", "F1b-m", "K0"),
      "Route 1 minus neutral": ("abm5", "K0m", "N"), "Route 2 minus neutral": ("abm5", "F1b-m", "N")})
for line, c in rep[5][1:]:
    e, a, b = br[c[0]]
    for j, rt in enumerate(["lit1", "lit2", "lit3"]):
        r = one(byrate, set=OWN, engine=e, arm=a, ref=b, rate_id=rt); cell("R6 by rate", line, c[0] + " " + rt, c[1 + j], [r["D"]])
    cell("R6 by rate", line, c[0] + " coupled", c[4], [D(CPL, e, a, b)["D"]])
# R7 guardrails
gl = {"Error of the map, at most 1.02 times": ["F-a"], "Log score in the controls, interval not below −0.02": ["F-b log score"],
      "Selection signal from its own start, at most 0.03 lower": ["F-c signal from the own start"],
      "Selection signal from all starting cells, the same": ["F-c signal from all starting cells"],
      "Error at frequent karyotypes; missing scores": ["F-c per-major error", "F-d"]}
arms = [("K0m-z", "K0m", "Z"), ("F1b-m-z", "F1b-m", "Z"), ("K0m-p", "K0m", "P"), ("F1b-m-p", "F1b-m", "P")]
print("--- guardrail states from S (reading own)")
for line, c in rep[6][1:]:
    for j, (a, b, rung) in enumerate(arms):
        st = []
        for g in gl[c[0]]:
            for r in guard:
                if r["arm"] == a and r["ref"] == b and r["reading"] == "own" and r["id"].startswith(g):
                    st.append((r["id"].replace("F-a error of the map, distance ", "d"), r["set"].replace("pilot_", ""), r["state"]))
        broken = [x for x in st if x[2] != "holds"]
        print(line, c[0][:30], a, "n=%d" % len(st), "printed:", c[1 + j], "| not holding:", [(x[0][-14:], x[1], x[2]) for x in broken])
# R8 default rate
dflt, fd = S0("ua_default.tsv"), S0("ua_fd.tsv")
dr = {"Route 1, default fit (the guardrail)": "K0m+default", "Route 2, default fit (the guardrail)": "F1b-m+default",
      "Route 1, level freed (beside)": "K0m+balance_free", "Route 2, level freed (beside)": "F1b-m+balance_free"}
for line, c in rep[7][1:]:
    for j, s in enumerate(SETS):
        r = one(dflt, set=s, arm=dr[c[0]], ref="K0+default")
        cell("R8 default rate", line, c[0] + " " + s, c[1 + j], ivl(r))
        print("   word default", line, dr[c[0]], s, r["word"])
# R9 map accuracy
ma = S0("ua_map_accuracy.tsv")
q = {"Large steps": "r_large_all", "Small steps": "r_small"}
print("map quantities:", sorted({x["quantity"] for x in ma}))
for line, c in rep[8][1:]:
    name, s = c[0].split(", "); s = OWN if s == "own" else CPL
    for j, (fit, kind) in enumerate([("default", "value"), ("balance_free", "value"), ("balance_free", "minus default"), ("initial_free", "value"), ("initial_free", "minus default")]):
        r = one(ma, set=s, quantity=q[name], fit=fit, kind=kind)
        cell("R9 map accuracy", line, f"{c[0]} {fit} {kind}", c[1 + j], [r["value"], r["lo"], r["hi"]])
# R10 rules
cols = [("K0m", OWN), ("K0m", CPL), ("F1b-m", OWN), ("F1b-m", CPL)]
def f2d(s, a, b):
    r = one(fig2d, set=s, engine="abm5", arm=a, ref=b); return [r["estimate"], r["ci_low"], r["ci_high"]]
def selr(s, a, b, kind):
    r = one(sel, set=s, engine="abm5", arm=a, ref=b, kind=kind); return [r["estimate"], r["lo"], r["hi"]]
rows = rep[9][1:]
for line, c in rows:
    lab = c[0]
    for j, (a, s) in enumerate(cols):
        g = one(g52, set=s, engine="abm5", C=a)
        if lab.startswith("Rule so far: from all"): v = f2d(s, a, "N")
        elif lab.startswith("Rule so far: minus default"): v = f2d(s, a, "K0"); v = v[:len(nums(c[1 + j]))] if len(nums(c[1+j]))>3 else v
        elif lab.startswith("**Proposed rule:**"): v = [g["minus_N"], g["minus_N_lo"], g["minus_N_hi"]]
        elif lab.startswith("Proposed rule: minus default"): v = [g["minus_K0"], g["minus_K0_lo"], g["minus_K0_hi"]]
        elif lab.startswith("Beside 1"):
            r = one(di, set=s, engine="abm5", arm=a, reading="D", units="C"); v = [r["estimate"], r["lo"], r["hi"]]
        elif lab.startswith("Beside 2"):
            r = one(di, set=s, engine="abm5", arm=a, reading="I", units="C"); v = [r["estimate"], r["lo"], r["hi"]]
        else: continue
        cell("R10 rules", line, f"{lab[:28]} {a} {s}", c[1 + j], v)
print("--- K0 from own start")
for s in SETS[:2]:
    print([x for x in sel if x["set"] == s and x["engine"] == "abm5" and x["arm"] in ("K0",) and x["kind"] != "difference from all starting cells"])
# N1 note table
nm = dict(pairs); 
for line, c in note[0][1:]:
    lab = re.sub(r"\*\*| \(.*?\)", "", c[0])
    a, b = nm.get(lab, ("F1b-m", "T"))
    for j, s in enumerate([OWN, CPL]):
        r = D(s, "abm5", a, b)
        cell("N1 note", line, lab + " " + s, c[1 + j], ivl(r), r["word"] if "]" in c[1+j] and c[1+j].split("]")[-1].strip() else None)
print("tables rep", len(rep), "note", len(note))
for k, v in CNT.items(): print("COUNT", k, "compared", v[0], "differ", v[1])
