#!/usr/bin/env python3
# UA_M2.11: tables of report/REP_UA_M2_Ver1.md against the score tables, the rules of spec r4 worked out anew,
# and the numbers of the first page and of the gate note. Run from the study folder: python3 -I R/kn_ua_m2_report_check.py
# The note has no table. Standard library only. Prints only; writes nothing.
import csv, hashlib, re, sys
S = "results_local/ua/ua_s3m2_20261229/score_m2/"
REP = "report/REP_UA_M2_Ver1.md"
NOTE = "report/NOTE_UA_GM2_Ver1.md"
def sha(p): return hashlib.sha256(open(p, "rb").read()).hexdigest()
def tsv(n): return list(csv.DictReader(open(S + n), delimiter="\t", quoting=csv.QUOTE_NONE))
assert sha(S + "m2_manifest.tsv").startswith("b4e6a39d4000fdba")
for r in tsv("m2_manifest.tsv"):
    if r["role"] == "output": assert sha(S + r["file"]) == r["sha256"], r["file"]
assert sha(REP).startswith("27c8ff31cbea950b") and sha(NOTE).startswith("299ec52a7641f343")
M, B, C, G, F, FB = (tsv("m2_%s.tsv" % n) for n in ("map", "map_by", "changes", "guardrails", "fc", "fc_by"))

# ---------- 1. rules, spec r4 parts 3 to 5 ----------
print("== rules")
broken, falls = [], []
for r in M:
    d, lo, hi, sh, nb = float(r["diff_mean"]), float(r["lo"]), float(r["hi"]), float(r["share_default"]), int(r["n_bases"])
    if r["point"] == "1":
        st = "cannot pass" if nb < 6 else ("falls" if hi < 0 and d <= -0.1 * sh + 1e-12 else "not shown")
        if st == "falls": falls.append((r["fault"], r["set"], r["rate"]))
    else:
        st = "cannot be read" if nb < 6 else ("rises" if lo > 0 and d > 0.01 + 1e-12 else "not shown to rise")
        if st == "rises": broken.append(("map", r["fault"], r["set"], r["rate"]))
    if st != r["state"]: print("STATE DIFFERS", r["fault"], r["set"], r["rate"], st, r["state"])
ng = 0
for r in G:
    v, b = float(r["value"]), float(r["bound"])
    st = "cannot be read" if int(r["n_bases"]) < 6 else ("holds" if (v <= b + 1e-12 if r["sense"] == "<=" else v >= b - 1e-12) else "broken")
    if st != r["state"]: print("STATE DIFFERS", r["id"], r["measure"], r["set"], st, r["state"])
    if r["role"] == "rule":
        ng += 1
        if st != "holds": broken.append(("guard", r["id"], r["set"]))
for r in F:
    if r["role"] != "rule": continue
    if r["kind"] == "records": bad = float(r["share"]) > 0.05
    elif r["rate"] == "true": bad = r["word"] in ("worse", "behind")
    else: bad = float(r["hi"]) < 0
    if bad: broken.append(("fc", r["set"], r["rate"]))
    if ("broken" if bad else "holds") != r["state"]: print("STATE DIFFERS", r["kind"], r["set"], r["rate"])
print("falls:", falls); print("broken:", broken); print("guardrail readings of the rule:", ng)
print("verdict:", "does not pass" if broken or not falls else "passes on development data", "| table:", tsv("m2_verdict.tsv")[0]["value"])

# ---------- 2. tables ----------
def num(x, d=1, sign=True, scale=1.0):
    v = float(x) * scale; s = "%.*f" % (d, v)
    if float(s) == 0: return "%.*f" % (d, 0)
    return ("+" + s if sign and v > 0 else s).replace("-", "−")
def pct(x): return num(x, 1, False, 100) + "%"
def pt(x): return num(x, 1, True, 100)
def ci(lo, hi, d=1, sc=100): return "[%s, %s]" % (num(lo, d, True, sc), num(hi, d, True, sc))
def th(x): return format(int(x), ",")
def one(rows, **k):
    r = [x for x in rows if all(x[a] == b for a, b in k.items())]
    assert len(r) == 1, (k, len(r)); return r[0]
def cell(r, interval=True):
    s = "%s → %s; %s" % (pct(r["share_default"]), pct(r["share_g3"]), pt(r["diff_mean"]))
    if interval and r["lo"] != "NA": s += " " + ci(r["lo"], r["hi"])
    return s + "; median " + pt(r["diff_median"])
def sizes(r): return "%s / %s / %s" % (r["n_bases"], th(r["n_data_sets"]), th(r["n_pairs"]))

FA = {"Large steps fitted too low": "E", "Wrong sign on large steps": "S", "Steps off by at least the threshold": "W"}
SE = {"Own": "own_pool3", "Coupled": "cpl_old15", "Controls A": "bg-G", "Controls B": "bg-MG"}
RG = ("true", "default")
LIT = {"1.1e-4": "lit1", "4.9e-4": "lit2", "2.2e-3": "lit3"}
CL = {"whole-chromosome event": "chr", "context-dependent event": "ctx", "isolated-karyotype event": "iso"}
CP = {"Strongest": "str", "−0.50": "m0p50", "−0.25": "m0p25", "0": "p0p00", "+0.25": "p0p25"}
FS = {"Too low next to an event": "E", "Wrong sign": "S", "Off by the threshold": "W"}

def fcw(r, v="value"):
    return "%s %s %s" % (num(r[v], 4, True), ci(r["lo"], r["hi"], 4, 1), r["word"])
def fby(s, rate, by, level, meas="log_score", arm="G3", ref="F1b-m"):
    a = "+default" if rate == "default" else ""
    return one(FB, set=s, rate=rate, by=by, level=level, measure=meas, arm=arm + a, ref="-" if ref == "-" else ref + a)

def expect(head, row):
    h = "|".join(head); c0 = row[0]
    if h.startswith("Fault|Landscapes|Rate given|Bases"):
        f, s, rt = FA[c0], SE[row[1]], row[2]
        r2 = one(M, point="2", fault=f, set=s, rate=rt) if not (f == "E" and rt == "true") else one(M, point="2", fault=f, set=s, rate=rt)
        p1 = [x for x in M if x["point"] == "1" and x["fault"] == f and x["set"] == s and x["rate"] == rt]
        word = "**rises: broken**" if r2["state"] == "rises" else "not shown to rise"
        if p1 and p1[0]["state"] == "falls": word = "**falls**"
        return [c0, row[1], rt, "%s / %s / %s" % (r2["n_bases"], th(r2["n_data_sets"]), th(r2["n_pairs"])), pct(r2["share_default"]), pct(r2["share_g3"]),
                pt(r2["diff_mean"]) + " " + ci(r2["lo"], r2["hi"]), ci(p1[0]["lo"], p1[0]["hi"], 2 if f == "E" else 1) if p1 else "–",
                pt(r2["diff_median"]) + " " + ci(r2["med_lo"], r2["med_hi"]), word]
    if h.startswith("Landscapes|Rate given|Bases / data sets|New minus"):
        r = one(F, kind="log_score", set=SE[c0], rate=row[1]); rec = one(F, kind="records", set=SE[c0], rate=row[1])
        return [c0, row[1], "%s / %s" % (r["n_base"], th(fby(SE[c0], row[1], "day", "11")["n_units"])),
                "%s %s" % (num(r["D"], 4), ci(r["lo"], r["hi"], 4, 1)), "none exists" if r["gamma"] == "NA" else num(r["gamma"], 3, False), r["word"], r["state"]]
    if h.startswith("Fault, landscapes, true rate"):
        f, s, l = [x.strip() for x in c0.split(",")]
        key = dict(fault=FS[f], set={"own": "own_pool3", "coupled": "cpl_old15"}[s], by="true_rate", level=LIT[l])
        a, b = (one(B, rate=x, **key) for x in RG)
        assert sizes(a) == sizes(b)
        return [c0, sizes(a), cell(a), cell(b)]
    if h.startswith("Fault, class"):
        f, l = c0.split(", ", 1)
        a, b = (one(B, rate=x, fault=FS[f], set="own_pool3", by="class", level=CL[l]) for x in RG)
        assert sizes(a) == sizes(b)
        return [c0, sizes(a), cell(a), cell(b)]
    if h.startswith("Coupling|Bases / data sets / pairs"):
        a, b = (one(B, rate=x, fault="W", set="cpl_old15", by="coupling", level=CP[c0]) for x in RG)
        assert sizes(a) == sizes(b)
        return [c0, sizes(a), cell(a), cell(b)]
    if h.startswith("Landscapes, direction"):
        s, d = c0.split(", ")
        a, b = (one(B, rate=x, fault="W", set=SE[s], by="direction", level={"too low": "low", "too high": "high"}[d]) for x in RG)
        assert sizes(a) == sizes(b)
        return [c0, sizes(a), cell(a), cell(b)]
    if h.startswith("Landscapes|Fault|Pairs"):
        a, b = (one(C, fault=FA[row[1]], set=SE[c0], rate=x) for x in RG)
        w = lambda r: "%s → %s; %s repaired, %s new" % (th(r["n_fault_default"]), th(r["n_fault_g3"]), th(r["n_repaired"]), th(r["n_new"]))
        assert a["n_pairs"] == b["n_pairs"]
        return [c0, row[1], th(a["n_pairs"]), w(a), w(b)]
    if h.startswith("Guardrail|Bound"):
        ER, RK, CV, SG = "error ratio", "rank correlation, G3 minus default", "coverage, G3 minus default", "one-step sign accuracy, G3 minus default"
        g = {0: ("N-a", ER, "0"), 1: ("N-a", ER, "1"), 2: ("N-a", ER, "2"), 3: ("N-a", RK, "0"), 4: ("N-a", CV, "0"), 5: ("N-a", CV, "1"), 6: ("N-a", CV, "2"),
             7: ("N-b", ER, "0"), 8: ("N-b", ER, "1"), 9: ("N-b", ER, "2"), 10: ("N-b", SG, "1"),
             11: ("N-c", "failed fits, G3 minus default", "NA"), 12: ("N-c", "share of convergence code 1, G3 minus default", "NA"),
             13: ("N-c", "fitting time, median of G3 / default by data set (different runs)", "NA")}
        if row[2].startswith("Controls") or head[2] == "Controls A":
            m, sn = ("one-step error relative to zero, G3 / default", "1") if c0.startswith("One-step") else ("share of steps called large, G3 minus default", "NA")
            rs = [one(G, id="N-d", measure=m, set=x, rate="true", distance=sn) for x in ("bg-G", "bg-MG")]
        else:
            k = g[expect.gi]; expect.gi += 1
            rs = [one(G, id=k[0], measure=k[1], set=x, rate="true", distance=k[2]) for x in ("own_pool3", "cpl_old15")]
        out = [c0]
        b, sense, meas = float(rs[0]["bound"]), rs[0]["sense"], rs[0]["measure"]
        bs = num(b, 2, meas.startswith("share") or (sense == ">="))
        if "failed" in meas: bs = "0"
        if "fitting" in meas: bs = "2"
        out.append(("at most " if sense == "<=" else "at least ") + bs)
        for r in rs:
            v = float(r["value"]); mar = (b - v) if sense == "<=" else (v - b)
            if "failed" in meas: out.append("%d (margin %d)" % (v, mar))
            else:
                d = 2 if "fitting" in meas else 4
                sg = not ("ratio" in meas or "relative" in meas or "fitting" in meas)
                out.append("%s (margin %s)" % (num(v, d, sg), num(mar, d if d == 4 else 2, False)))
        return out
    if h.startswith("Class, true rate"):
        c, l = c0.split(", "); lv = CL[c[0].lower() + c[1:]] + ":" + LIT[l]
        a, b = (fby("own_pool3", x, "class", lv) for x in RG)
        return [c0, "%s / %s" % (a["n_base"], th(a["n_units"])), fcw(a), fcw(b)]
    if h.startswith("Coupling|Bases / scores"):
        a, b = (fby("cpl_old15", x, "coupling", CP[c0]) for x in RG)
        return [c0, "%s / %s" % (a["n_base"], th(a["n_units"])), fcw(a), fcw(b)]
    if h.startswith("Repaired forecast against"):
        ref = {"neutral": "N", "default KARST": "K0", "the true landscape": "T"}[c0]; out = [c0, row[1]]
        for s in ("own_pool3", "cpl_old15"):
            for arm in ("F1b-m", "G3"):
                r = fby(s, row[1], "all", "all", "log_score", arm, ref)
                out.append("%s %s %s" % (num(r["value"], 3), ci(r["lo"], r["hi"], 3, 1), r["word"]))
        return out
    if h.startswith("Landscapes|Rate given|Selection signal"):
        s, rt = SE[c0], row[1]
        d = fby(s, rt, "all", "all", "selection_signal")
        a = fby(s, rt, "all", "all", "selection_signal", "F1b-m", "-"); b = fby(s, rt, "all", "all", "selection_signal", "G3", "-")
        e0 = fby(s, rt, "all", "all", "error_frequent", "F1b-m", "G3"); e1 = fby(s, rt, "all", "all", "error_frequent")
        return [c0, rt, num(a["value"], 3, False), num(b["value"], 3, False), "%s %s" % (num(d["value"], 4), ci(d["lo"], d["hi"], 4, 1)), num(e0["value"], 4, False), num(e1["value"], 4, False)]
    if h.startswith("Coupling, driver event"):
        c, e = c0.split(", "); lv = CP[c] + ":" + ("event_yes" if e == "with event" else "event_no")
        a, b = (fby("cpl_old15", x, "class", lv) for x in RG)
        return [c0, "%s / %s" % (a["n_base"], th(a["n_units"])), fcw(a), fcw(b)]
    if h.startswith("Part|Bases / scores"):
        p = c0.split(", "); s = SE[p[0]]
        if p[1] == "true rate": by, lv = "true_rate", LIT[p[2]]
        elif p[1].startswith("day"): by, lv = "day", p[1].split()[1]
        else: by, lv = "half", p[1].split()[0]
        a, b = (fby(s, x, by, lv) for x in RG)
        return [c0, "%s / %s" % (a["n_base"], th(a["n_units"])), fcw(a), fcw(b)]
    if h.startswith("Fault, landscapes|Bases"):
        f, s = c0.split(", ")
        a, b = (one(B, rate=x, fault=FS[f], set=SE[s[0].upper() + s[1:]], by="all") for x in RG)
        assert sizes(a) == sizes(b)
        return [c0, sizes(a), cell(a), cell(b)]
    return None
expect.gi = 0

print("== tables of the report (the note has none)")
L = open(REP).read().split("\n"); i = 0; tot = [0, 0]
while i < len(L):
    if not L[i].startswith("|"): i += 1; continue
    j = i
    while j < len(L) and L[j].startswith("|"): j += 1
    rows = [[c.strip() for c in l.strip().strip("|").split("|")] for l in L[i:j]]
    head, body = rows[0], rows[2:]; n = bad = 0; skipped = 0
    for k, row in enumerate(body):
        e = expect(head, row)
        if e is None: skipped += 1; continue
        assert len(e) == len(row), (i + 1, head, e, row)
        for a, b in list(zip(row, e))[1:]:
            n += 1
            if a != b: bad += 1; print("  DIFF line", i + 3 + k, row[0], "| printed:", a, "| source:", b)
    print("line %d  %s | %s: rows %d, compared %d, different %d, not compared rows %d" % (i + 1, head[0], head[1], len(body), n, bad, skipped))
    tot[0] += n; tot[1] += bad; i = j
print("cells compared", tot[0], "different", tot[1])

# ---------- 3. derived statements ----------
print("== statements")
e = one(M, point="1", fault="E")
print("E true: bases", e["n_bases"], "median", e["diff_median"], "new pairs", one(C, fault="E", set="own_pool3", rate="true")["n_new"])
for x in B:
    if x["fault"] == "E" and x["set"] == "own_pool3" and x["rate"] == "true" and x["by"] == "true_rate":
        print("  rate", x["level"], "bases", x["n_bases"], "mean", x["diff_mean"], "median", x["diff_median"])
for s in ("own_pool3", "cpl_old15"):
    for rt in RG:
        r = one(F, kind="log_score", set=s, rate=rt)
        if r["gamma"] != "NA": print("D/gamma", s, round(float(r["D"]) / float(r["gamma"]), 4))
r = [x for x in G if x["role"] == "rule" and x["id"] in ("N-a", "N-b") and x["measure"] == "error ratio"]
print("error ratios: true rate min", min(float(x["value"]) for x in r), "; default rate below 1:",
      [(x["set"], x["id"], x["distance"], x["value"]) for x in G if x["role"] == "beside" and x["measure"] == "error ratio" and float(x["value"]) < 1])
print("share of allowed change left:", sorted((round(abs(float(x["bound"]) - float(x["value"])) / {"1.02": .02, "-0.01": .01, "-0.02": .02, "0.01": .01}[x["bound"]], 3), x["id"], x["set"], x["distance"])
      for x in G if x["role"] == "rule" and x["id"] != "N-c")[:6])

# 4 or 5 of the 11 bases: no new pair (no base rises), median 0 of 11 (at most 5 fall), median < 0 of the 5 bases at
# 1.1e-4 (at least 3), mean < 0 and median 0 of the 4 at 4.9e-4 (exactly 1), mean 0 of the 2 at 2.2e-3 (none).
rt = {x["level"]: x for x in B if x["fault"] == "E" and x["set"] == "own_pool3" and x["rate"] == "true" and x["by"] == "true_rate"}
assert float(e["diff_median"]) == 0 and one(C, fault="E", set="own_pool3", rate="true")["n_new"] == "0"
assert float(rt["lit1"]["diff_median"]) < 0 and int(rt["lit1"]["n_bases"]) == 5 and float(rt["lit2"]["diff_mean"]) < 0 and float(rt["lit2"]["diff_median"]) == 0 and float(rt["lit3"]["diff_mean"]) == 0
assert sum(int(rt[k]["n_bases"]) for k in rt) == int(e["n_bases"]) == 11
print("4 or 5 of 11 falling, none rising: follows")

print("== numbers of the gate note")
T = open(NOTE).read()
def has(t):
    print("  %s  %s" % ("found  " if t in T else "MISSING", t))
m = lambda pn, f, s, rt_: one(M, point=pn, fault=f, set=s, rate=rt_)
pm = lambda r: "%s %s" % (pt(r["diff_mean"]), ci(r["lo"], r["hi"]))
a, b = m("2", "S", "own_pool3", "default"), m("2", "S", "cpl_old15", "default")
has("own landscapes %s points (from %.0f%%), coupled %s (from %.0f%%)" % (pm(a), 100 * float(a["share_default"]), pm(b), 100 * float(b["share_default"])))
has("own %s, coupled %s" % (pm(m("2", "W", "own_pool3", "default")), pm(m("2", "W", "cpl_old15", "default"))))
has("True rate given, own: " + pm(m("2", "W", "own_pool3", "true")))
has("%s points, 98.3%% interval %s" % (pt(e["diff_mean"]), ci(e["lo"], e["hi"], 2)))
v = one(G, id="N-d", set="bg-G", rate="true", distance="1")["value"]
has("only by %s (%s, bound 1.02)" % (num(1.02 - float(v), 4, False), num(v, 4, False)))
for rt_, lab in (("true", "true rate"), ("default", "Default rate")):
    for s in ("own_pool3", "cpl_old15"):
        r = one(F, kind="log_score", set=s, rate=rt_); has("%s %s" % (num(r["D"], 4), ci(r["lo"], r["hi"], 4, 1)))
