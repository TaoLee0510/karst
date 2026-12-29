#!/usr/bin/env python3
"""UA_2B.4c: compare every table of the stage 2B report and of the G2B note with the score tables.
Run: python3 -I R/kn_ua_s2b_report_check.py   (standard library only; reads, writes nothing)."""
import csv, hashlib, os, re

STUDY = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def p(x): return os.path.join(STUDY, x)
S = p("results_local/ua/ua_s2b_20261227/score_s2b")
P = p("results_local/ua/ua_s2a2_20261226/score_main")
P0 = p("results_local/ua/ua_s2a2_20261226/score_default")

def manifest(folder):
    out = {}
    for line in open(os.path.join(folder, "ua_manifest.tsv")):
        c = line.rstrip("\n").split("\t")
        if c[0] == "output":
            out[c[1]] = c[2]
    return out
M = {f: manifest(f) for f in (S, P, P0)}
def rd(folder, name):
    path = os.path.join(folder, name + ".tsv")
    assert hashlib.sha256(open(path, "rb").read()).hexdigest() == M[folder][name + ".tsv"], path
    return list(csv.DictReader(open(path), delimiter="\t"))
def one(rows, **kw):
    hit = [r for r in rows if all(r[k] == v for k, v in kw.items())]
    assert len(hit) == 1, (kw, len(hit))
    return hit[0]

def tables(path):
    lines = open(path, encoding="utf-8").read().split("\n")
    out, i = [], 0
    while i < len(lines):
        if lines[i].lstrip().startswith("|"):
            start, block = i + 1, []
            while i < len(lines) and lines[i].lstrip().startswith("|"):
                block.append([c.strip().replace("**", "") for c in lines[i].strip().strip("|").split("|")])
                i += 1
            out.append((start, block[0], block[2:]))
        else:
            i += 1
    return out

NUM = re.compile(r"[+\u2212-]?\d[\d,]*(?:\.\d+)?")
def nums(t): return [m.group(0).replace("\u2212", "-").replace(",", "") for m in NUM.finditer(t)]

class Count:
    def __init__(s): s.n = 0; s.bad = []
    def num(s, shown, src, where):
        s.n += 1
        d = len(shown.split(".")[1]) if "." in shown else 0
        if abs(float(shown) - src) > 0.5 * 10 ** -d + 1e-9:
            s.bad.append((where, shown, src))
    def word(s, shown, src, where):
        s.n += 1
        if shown != src:
            s.bad.append((where, shown, src))
    def cell(s, text, srcs, where):
        got = nums(text)
        if len(got) != len(srcs):
            s.bad.append((where, "count of numbers: " + text, srcs)); return
        for g, v in zip(got, srcs):
            s.num(g, v, where)
def f(r, *k): return [float(r[x]) for x in k]
def est(r, val="D"):
    return f(r, val) + (f(r, "lo", "hi") if r["lo"] not in ("", "NA") else [])
def wordof(text):
    t = re.sub(r"^.*?(\]|$)", "", text).strip() if "]" in text else ""
    return t.replace(" (not known)", "")

sd, sg, sg5 = rd(S, "ua_diff"), rd(S, "ua_guardrails"), rd(S, "ua_guard52")
pd_, pg5 = rd(P, "ua_diff"), rd(P, "ua_guard52")
ssel = rd(S, "ua_sel")
MAIN = ["held_own_pool3", "held_cpl_old15"]
PIL = ["pilot_own_pool3", "pilot_cpl_old15"]
R1, R2 = "K0m", "F1b-m"
def diff(rows, st, a, b, dflt=False):
    x = "+default" if dflt else ""
    return one(rows, set=st, engine="abm5", arm=a + x, ref=b + x)
ARMNAME = {"Route 1": R1, "Route 2": R2, "Default KARST": "K0", "neutral": "N", "the true landscape": "T"}
def pair(label):
    m = re.search(r"(Route 1|Route 2|Default KARST) minus (default KARST|neutral|route 1|the true landscape)", label, re.I)
    a = {"route 1": R1, "route 2": R2, "default karst": "K0"}[m.group(1).lower()]
    b = {"default karst": "K0", "neutral": "N", "route 1": R1, "the true landscape": "T"}[m.group(2).lower()]
    return a, b

def main_table(c, rows, dflt_rows=()):
    for row in rows:
        lab = row[0]
        dflt = bool(re.search(r"default (missegregation )?rate", lab, re.I)) or row[0] in dflt_rows
        a, b = pair(lab)
        for i, st in enumerate(MAIN):
            r = diff(sd, st, a, b, dflt)
            c.cell(row[i + 1], est(r), (lab, st))
            if wordof(row[i + 1]):
                c.word(wordof(row[i + 1]), r["word"], (lab, st, "word"))

def report(path):
    res = []
    for k, (line, head, rows) in enumerate(tables(path)):
        c = Count(); h = " | ".join(head); name = h[:90]
        if h.startswith("Log score, nat per cell | Own landscapes"):
            c.cell(head[1], [11, 635], "header"); c.cell(head[2], [9, 843], "header")
            main_table(c, rows)
        elif h.startswith("Log score | Own, new"):
            for row in rows:
                a, b = pair(row[0])
                for i, (tab, st) in enumerate(((sd, MAIN[0]), (pd_, PIL[0]), (sd, MAIN[1]), (pd_, PIL[1]))):
                    c.cell(row[i + 1], est(diff(tab, st, a, b)), (row[0], st))
        elif h.startswith("Log score | Day 11"):
            t = rd(S, "ua_diff_by_day")
            for row in rows:
                st = MAIN[0] if row[0].startswith("Own") else MAIN[1]
                ref = "K0" if "default" in row[0] else "N"
                for i, d in enumerate(("11", "26", "70")):
                    c.cell(row[i + 1], est(one(t, set=st, engine="abm5", arm=R2, ref=ref, horizon=d)), (row[0], d))
        elif h.startswith("Log score | Below 1"):
            t = rd(S, "ua_beside_bins")
            for row in rows:
                st = MAIN[0] if row[0].startswith("Own") else MAIN[1]
                for i, b in enumerate(("below1", "1to3", "above3")):
                    c.cell(row[i + 1], est(one(t, set=st, arm=R2, bin=b), "value"), (row[0], b))
        elif h.startswith("Driver event") or h.startswith("Coupling"):
            t = rd(S, "ua_by_landscape")
            ev = {"Whole-chromosome event": "chr", "Context-dependent event": "ctx", "Isolated-karyotype event": "iso"}
            lv = {"Strongest": "str", "\u22120.50": "m0p50", "\u22120.25": "m0p25", "0": "p0p00", "+0.25": "p0p25"}
            rt = {"1.1e\u22124": "lit1", "4.9e\u22124": "lit2", "2.2e\u22123": "lit3"}
            for row in rows:
                if h.startswith("Driver"):
                    st = MAIN[0]; cl = ev[row[0]] + (":" + rt[row[1]] if row[1] in rt else "")
                    cols = row[4:]
                else:
                    st = MAIN[1]; cl = lv[row[0]] + ":event_" + {"with": "yes", "without": "no"}[row[1]]
                    cols = row[4:]
                base = one(t, set=st, rate="true", **{"class": cl}, arm=R1, ref="K0")
                c.num(nums(row[2])[0], float(base["n_data_sets"]), (row[:2], "data sets"))
                c.num(nums(row[3])[0], float(base["n_base"]), (row[:2], "bases"))
                for cell, (a, b) in zip(cols, ((R1, "K0"), (R2, "K0"), (R1, "N"), (R2, "N"))):
                    c.cell(cell, est(one(t, set=st, rate="true", **{"class": cl}, arm=a, ref=b)), (row[:2], a, b))
        elif h.startswith("Log score | Own landscapes | Coupled landscapes | Controls A"):
            for row in rows:
                a, b = pair(row[0])
                for i, st in enumerate(MAIN + ["all_bg-G", "all_bg-MG"]):
                    r = diff(sd, st, a, b, True)
                    c.cell(row[i + 1], est(r), (row[0], st)); c.word(wordof(row[i + 1]), r["word"], (row[0], st, "word"))
        elif h.startswith("Guardrail | Bound") or h.startswith("Guardrail in the controls"):
            ctr = h.startswith("Guardrail in")
            sets = ["all_bg-G", "all_bg-MG"] if ctr else MAIN
            for row in rows:
                if row[0].startswith("Selection"):
                    for i, cell in enumerate(row[2:]):
                        arm = R1 if i < 2 else R2
                        c.word(cell, one(sg, C=arm, set=MAIN[i % 2], id="4.2 selection signal")["state"], (row[0], i))
                    continue
                gid = ("F-b log score C-K0, lower end" if ctr else "error at frequent karyotypes" if row[0].startswith("Error")
                       else "F-d records without a score or failing fm_check_run" if row[0].startswith("Share")
                       else "F-d default rate, C-K0 upper end")
                b = [float(one(sg, C=R1, set=s, id=gid)["bound"]) for s in sets]
                if len(nums(row[1])) == 2: c.cell(row[1], b, (row[0], "bound"))
                else: c.cell(row[1], b[:1], (row[0], "bound"))
                for i, cell in enumerate(row[2:]):
                    r = one(sg, C=R1 if i < 2 else R2, set=sets[i % 2], id=gid)
                    c.num(nums(cell)[0], float(r["value"]), (row[0], i)); c.word(cell.split()[-1], r["state"], (row[0], i, "state"))
        elif h.startswith("Selection signal | Route 1, own"):
            for row in rows:
                for i in range(4):
                    arm = R1 if i < 2 else R2; j = i % 2; lab = row[0]
                    if lab.startswith("Beside"):
                        ref = "N" if "neutral" in lab else "K0"
                        r = one(ssel, set=MAIN[j], engine="abm5", arm=arm, ref=ref, kind="difference from all starting cells")
                        v = f(r, "estimate", "lo", "hi")
                    else:
                        tab = pg5 if "pilot" in lab else sg5
                        r = one(tab, set=(PIL if "pilot" in lab else MAIN)[j], engine="abm5", C=arm)
                        key = "minus_N" if "neutral" in lab else "minus_K0"
                        v = f(r, key, key + "_lo", key + "_hi")
                    c.cell(row[i + 1], v, (lab, i))
        elif h.startswith("Log score | A, new"):
            t = rd(S, "ua_controls_by_half")
            for row in rows:
                a, b = pair(row[0])
                for i, st in enumerate(("all_bg-G:heldout", "all_bg-G:pilot", "all_bg-MG:heldout", "all_bg-MG:pilot")):
                    c.cell(row[i + 1], est(one(t, set=st, arm=a, ref=b)), (row[0], st))
        elif h.startswith("Median"):
            pm, ss = rd(S, "ua_per_major"), rd(S, "ua_start_share")
            for row in rows:
                for i, cell in enumerate(row[1:]):
                    st = MAIN[i // 4]; arm = ["K0", R1, R2, "N"][i % 4]
                    if row[0].startswith("Error"):
                        r = one(pm, set=st, engine="abm5", arm=arm, ref="N" if arm == "K0" else "K0")
                        c.cell(cell, [float(r["arm_median"])], (row[0], st, arm))
                    else:
                        r = one(ss, set=st, engine="abm5", arm=arm)
                        c.cell(cell, [100 * v for v in f(r, "value", "lo", "hi")], (row[0], st, arm))
        elif h.startswith("Log score | Own: minus alfak"):
            t = rd(S, "ua_alfak")
            cols = [(MAIN[0], "Am"), (MAIN[0], "Ad"), (MAIN[1], "Am"), (MAIN[1], "Ad")]
            for row in rows:
                for i, (st, al) in enumerate(cols):
                    if row[0].startswith("Data sets"):
                        r = one(t, set=st, arm="K0", ref=al)
                        c.cell(row[i + 1], [float(r["n_data_sets"]), float(r["n_data_sets"]) + float(r["n_without_alfak"])], (row[0], st, al))
                    else:
                        r = one(t, set=st, arm=ARMNAME[row[0]], ref=al)
                        c.cell(row[i + 1], est(r), (row[0], st, al))
        elif h.startswith("Name in this report"):
            want = [["K0", "N", "T"], ["C1 = K0m", "C2 = F1b-m"], ["held_own_pool3", "held_cpl_old15", "all_bg-G", "all_bg-MG"],
                    ["pilot_own_pool3", "pilot_cpl_old15", "pilot_bg-G", "pilot_bg-MG"], ["lit1", "lit2", "lit3", "+default"],
                    ["chr", "ctx", "iso"], ["str", "m0p50", "m0p25", "p0p00", "p0p25"], ["F-b", "F-c", "F-d", "4.2 (T1)"], ["Am", "Ad"]]
            for row, w in zip(rows, want):
                c.word(row[1], "; ".join(w), row[0])
        elif h.startswith("Log score, nat per cell | Own landscapes (11 new bases)"):
            pass
        else:
            c.bad.append(("unknown table", h, line))
        res.append((line, name, c))
    return res

def note(path):
    res = []
    for line, head, rows in tables(path):
        c = Count(); h = " | ".join(head)
        if h.startswith("Log score"):
            c.cell(head[1], [11], "header"); c.cell(head[2], [9], "header")
            # the last row carries "both at the default rate"
            main_table(c, rows)
        elif h.startswith("Change, in the plan"):
            # sources: report/REP_UA_stage1_supplement_Ver2.md (fit with the true rate, rates together)
            want = [[4.4, 2.4], [15, 1, 31], [20, 5], [2.4, 5.2], []]
            for row, w in zip(rows, want):
                got = nums(row[1])
                c.n += len(got)
                if [float(x) for x in got] != [float(x) for x in w]:
                    c.bad.append((row[0], got, w))
        else:
            c.bad.append(("unknown table", h, line))
        res.append((line, h[:90], c))
    return res

for title, fn, path in (("report", report, p("report/REP_UA_stage2B_Ver1.md")), ("note", note, p("report/NOTE_UA_G2B_Ver1.md"))):
    print("==", title)
    tn = tb = 0
    for line, name, c in fn(path):
        print(f"line {line}: compared {c.n}, differ {len(c.bad)} | {name}")
        for b in c.bad:
            print("    ", b)
        tn += c.n; tb += len(c.bad)
    print("total compared", tn, "differ", tb)

# sums used in section 7 and in the text
sec = p("results_local/ua/ua_s2b_20261227/second")
cmp_ = list(csv.DictReader(open(sec + "/compare.tsv"), delimiter="\t"))
print("second program: tables", len(cmp_), "rows", sum(int(r["rows"]) for r in cmp_), "differ", sum(int(r["differ"]) for r in cmp_),
      "max", max(max(float(r["max_value"]), float(r["max_interval"])) for r in cmp_))
for name in ("layer.tsv", "layer_default.tsv"):
    t = list(csv.DictReader(open(sec + "/" + name), delimiter="\t"))
    print(name, "values", sum(int(r["n"]) for r in t), "over", sum(int(r["n_over"]) for r in t), "one side", sum(int(r["one_side"]) for r in t))
nd = rd(S, "ua_no_distance")
print("coupled invalid truth by day", sorted({(r["horizon"], 843 - int(r["n_valid"])) for r in nd if r["set"] == "held_cpl_old15"}))

# the rules, parts 2 to 6 of design/D_UA_STAGE2B_r3.md, walked from S alone
def state_of(r):
    v, b, i = float(r["value"]), float(r["bound"]), r["id"]
    if int(r["n_base"]) < 6: return "cannot be read"
    if i.startswith("F-b"): ok = v >= -0.02
    elif i.startswith("error"): ok = v <= b
    elif i.startswith("F-d records"): ok = v <= 0.05
    elif i.startswith("F-d default"): ok = v >= 0            # value = upper end of C - K0
    else: return None
    return "holds" if ok else "broken"
bad = []
for r in sg:
    s = state_of(r)
    if s is None:
        g = one(sg5, set=r["set"], C=r["C"], engine="abm5")
        s = "holds" if float(g["minus_N_lo"]) > 0 and not (float(g["minus_K0_hi"]) < 0 and float(g["minus_K0"]) < -0.03) else "broken"
    if s != r["state"]: bad.append((r["C"], r["id"], r["set"], s, r["state"]))
print("guardrail rows", len(sg), "states differing from the rule", len(bad), bad)
def word(st, a, b): return diff(sd, st, a, b)["word"]
w21 = [word(st, R2, R1) for st in MAIN]
w = {a: [word(st, a, "K0") for st in MAIN] for a in (R1, R2)}
holds = {a: all(r["state"] == "holds" for r in sg if r["C"] == a) for a in (R1, R2)}
named = R2 if "better" in w21 and set(w21) <= {"better", "ahead"} and holds[R2] else R1
print("C2-C1", w21, "C-K0", w, "named", named, "verdict",
      "verified" if w[named] == ["better", "better"] and holds[named] else "not verified")
# the older reading of the signal (all starting cells; loss read on the point value)
for a in (R1, R2):
    for st in MAIN:
        n = one(ssel, set=st, engine="abm5", arm=a, ref="N", kind="difference from all starting cells")
        k = one(ssel, set=st, engine="abm5", arm=a, ref="K0", kind="difference from all starting cells")
        print("all cells", a, st, "above neutral", float(n["lo"]) > 0, "no loss over 0.03", float(k["estimate"]) >= -0.03)
# every guardrail also against neutral: controls
for a in (R1, R2):
    print("controls against neutral, lower ends", a, [round(float(diff(sd, st, a, "N")["lo"]), 3) for st in ("all_bg-G", "all_bg-MG")])
