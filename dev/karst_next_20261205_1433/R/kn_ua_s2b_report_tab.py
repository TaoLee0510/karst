#!/usr/bin/env python3
# kn_ua_s2b_report_tab.py -- line UA, step 2B.4: fills the text templates of the report of stage 2B with numbers from the score tables. Author: main session of line UA, 2026-12-27; from
# R/kn_ua_2a2_report_tab.py. Written and tried on the pilot tables before the scoring of stage 2B.
#   python3 -I R/kn_ua_s2b_report_tab.py TEMPLATE OUT --tables DIR --manifest-sha SHA        run from the study folder; DIR = score_s2b of the main label
#   python3 -I R/kn_ua_s2b_report_tab.py TEMPLATE OUT --tables DIR --pilot-test              DIR = tables of check A5 (pilot set names, no manifest); the text is marked as a trial
# Each table is checked against the manifest of its scoring before it is read. A column named `split` stops the program.
# Macros (set: own, cpl, cA, cB: stage 2B; pown, pcpl, pcA, pcB: the pilot, tables of stage 2A-2; arm, ref: codes; "+default" = both at the default rate):
#   {{d set arm ref}}        ua_diff: D [lo, hi] word     {{dn ...}} without the word     {{day set arm ref day}} the same by forecast day, without the word
#   {{nb set}} {{nd set}} {{nu set}}  bases, data sets, units of K0m - K0 at the true rate
#   {{l set class arm ref}}  ua_by_landscape: D [lo, hi]; +default in arm and ref = default rate     {{ln set class arm ref}} "data sets (bases)"
#   {{rate arm ref rate}}    ua_by_rate, own main set, log score (value only)                         {{ratesig arm ref rate}} ua_sel_rate
#   {{half name arm ref}}    ua_controls_by_half; name: G:heldout, G:pilot, MG:heldout, MG:pilot
#   {{alf set arm Am|Ad}}    ua_alfak: D [lo, hi]         {{alfn set arm Am|Ad}} "compared of all data sets"
#   {{s set arm ref own|all}} ua_sel: difference of the selection signal     {{sv set arm own|all}} its value     {{di set arm D|I}} ua_d_i, units C
#   {{g arm set text}} {{gb ...}} {{gs ...}}  ua_guardrails: value; bound; state (text = part of the id, spaces as _)     {{dec item [set]}} ua_decision, spaces as _
#   {{pm set arm}} ua_per_major: median      {{w set arm ref}} ua_w1_diff      {{st set arm}} ua_start_share, percent      {{ls set arm}} ua_ls
#   {{f table key=value ... column}} any table, one row, three decimals with sign; {{fu ...}} without sign; {{fr ...}} the text as it is
#   {{table land_own}} {{table land_cpl}}  whole tables by landscape and missegregation rate, with sizes
import csv, hashlib, re, sys
NEW = {"own": "held_own_pool3", "cpl": "held_cpl_old15", "cA": "all_bg-G", "cB": "all_bg-MG"}
OLD = {"own": "pilot_own_pool3", "cpl": "pilot_cpl_old15", "cA": "pilot_bg-G", "cB": "pilot_bg-MG"}
P_DIR = "results_local/ua/ua_s2a2_20261226/"
P_SHA = {"score_main": "a9f6d98f9234c94193410a27aab457f557692092949affa49906ce4972cf5cf4", "score_default": "005086b08031f9f84640b0456c533194c2c02608294bef6f4d28be981340b776"}
OPT = {"tables": None, "sha": None, "trial": False}
_cache = {}

def sha(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()

def rows_of(path):
    with open(path, newline="") as f:
        rows = list(csv.DictReader(f, delimiter="\t"))
    if rows and "split" in rows[0]:
        sys.exit("refused: a column named split in " + path)
    return rows

def manifest(where):
    if ("m", where) not in _cache:
        path, want = (OPT["tables"] + "/ua_manifest.tsv", OPT["sha"]) if where == "new" else (P_DIR + where + "/ua_manifest.tsv", P_SHA[where])
        if sha(path) != want:
            sys.exit("the manifest of " + where + " differs")
        _cache[("m", where)] = {r["file"]: r["sha256"] for r in rows_of(path) if r["role"] == "output"}
    return _cache[("m", where)]

def table(name, where="new"):
    if (where, name) not in _cache:
        rel = ("kh/" if name == "ua_kh" else "") + name + ".tsv"
        path = (OPT["tables"] + "/" if where == "new" else P_DIR + where + "/") + rel
        if not (where == "new" and OPT["trial"]):
            m = manifest(where)
            if m.get(rel, m.get(name + ".tsv")) != sha(path):
                sys.exit(path + " differs from its manifest")
        _cache[(where, name)] = rows_of(path)
    return _cache[(where, name)]

def pick(name, where="new", **kv):
    r = [x for x in table(name, where) if all(x[k] == v for k, v in kv.items())]
    if len(r) != 1:
        sys.exit("%d rows for %s %s" % (len(r), name, kv))
    return r[0]

def num(x, sign=True, nd=3):
    s = ("%+." if sign else "%.") + str(nd) + "f"
    s = s % float(x)
    if float(s) == 0:
        s = ("%." + str(nd) + "f") % 0
    return s.replace("-", "\u2212")

def iv(r, a, b, c, sign=True):
    if r[a] in ("NA", ""):
        return "no value"
    if r[b] in ("NA", ""):
        return num(r[a], sign)
    return "%s [%s, %s]" % (num(r[a], sign), num(r[b], sign), num(r[c], sign))

WORD = {"not decided": "not decided (not known)", "ahead, size open": "ahead"}

def setname(s):
    return OLD[s] if OPT["trial"] else NEW[s]

def where_set(s):
    if s in NEW:
        return "new", setname(s)
    if s[:1] == "p" and s[1:] in OLD:
        return "score_main", OLD[s[1:]]
    sys.exit("unknown set " + s)

def diff(s, arm, ref):
    w, name = where_set(s)
    if w == "score_main" and arm.endswith("+default"):
        return pick("ua_default", "score_default", set=name, arm=arm, ref=ref)
    return pick("ua_diff", w, set=name, engine="abm5", arm=arm, ref=ref)

def land(s, cls, arm, ref):
    rate = "default" if arm.endswith("+default") else "true"
    r = [x for x in table("ua_by_landscape") if x["set"] == setname(s) and x["class"] == cls and x["rate"].startswith(rate[:3]) and x["arm"] == arm and x["ref"] == ref]
    return r[0] if len(r) == 1 else None

KIND = (("chr", "Whole-chromosome event"), ("ctx", "Context-dependent event"), ("iso", "Isolated-karyotype event"))
RATE = (("lit1", "1.1e\u22124"), ("lit2", "4.9e\u22124"), ("lit3", "2.2e\u22123"))
LEVEL = (("str", "Strongest"), ("m0p50", "\u22120.50"), ("m0p25", "\u22120.25"), ("p0p00", "0"), ("p0p25", "+0.25"))
PAIRS = (("K0m", "K0"), ("F1b-m", "K0"), ("K0m", "N"), ("F1b-m", "N"))

def land_rows(s, classes):
    out = []
    for lead, cls in classes:
        r = [land(s, cls, a, b) for a, b in PAIRS]
        size = [x for x in r if x is not None]
        n = "%s | %s" % (size[0]["n_data_sets"], size[0]["n_base"]) if size else "0 | 0"
        out.append("| %s | %s | %s |" % (lead, n, " | ".join("no value" if x is None else iv(x, "D", "lo", "hi") for x in r)))
    return "\n".join(out)

def big_table(name):
    head = "| Data sets | Bases | Route 1 minus default KARST | Route 2 minus default KARST | Route 1 minus neutral | Route 2 minus neutral |\n"
    if name == "land_own":
        c = [("%s | %s" % (k[1], r[1]), k[0] + ":" + r[0]) for k in KIND for r in RATE] + [("%s | all three" % k[1], k[0]) for k in KIND]
        return "| Driver event | Missegregation rate " + head + "| --- | --- | --- | --- | --- | --- | --- | --- |\n" + land_rows("own", c)
    if name == "land_cpl":
        c = [("%s | %s" % (l[1], e[1]), l[0] + ":event_" + e[0]) for l in LEVEL for e in (("yes", "with"), ("no", "without"))]
        return "| Coupling | Driver event " + head + "| --- | --- | --- | --- | --- | --- | --- | --- |\n" + land_rows("cpl", c)
    sys.exit("unknown table " + name)

def fill(m):
    k, *a = m.group(1).split()
    if k in ("d", "dn"):
        r = diff(*a)
        return iv(r, "D", "lo", "hi") + ("" if k == "dn" else " " + WORD.get(r["word"], r["word"]))
    if k == "day":
        w, s = where_set(a[0])
        return iv(pick("ua_diff_by_day", w, set=s, engine="abm5", arm=a[1], ref=a[2], horizon=a[3]), "D", "lo", "hi")
    if k in ("nb", "nu"):
        return diff(a[0], "K0m", "K0")["n_base" if k == "nb" else "n_units"]
    if k == "nd":
        w, s = where_set(a[0])
        return str(sum(int(r["n"]) for r in table("ua_counts", w) if r["set"] == s and r["arm"] == "K0" and r["engine"] == "abm5"))
    if k in ("l", "ln"):
        r = land(*a)
        if r is None:
            return "no value"
        return "%s (%s)" % (r["n_data_sets"], r["n_base"]) if k == "ln" else iv(r, "D", "lo", "hi")
    if k == "rate":
        return num(pick("ua_by_rate", set=setname("own"), engine="abm5", arm=a[0], ref=a[1], rate_id=a[2], reading="log score")["D"])
    if k == "ratesig":
        return num(pick("ua_sel_rate", set=setname("own"), engine="abm5", arm=a[0], ref=a[1], rate_id=a[2])["estimate"])
    if k == "half":
        g, h = a[0].split(":")
        r = [x for x in table("ua_controls_by_half") if x["set"].endswith("bg-%s:%s" % (g, h)) and x["arm"] == a[1] and x["ref"] == a[2]]
        return iv(r[0], "D", "lo", "hi") if len(r) == 1 else ("no value" if OPT["trial"] else sys.exit("no row for " + m.group(1)))
    if k in ("alf", "alfn"):
        r = pick("ua_alfak", set=setname(a[0]), arm=a[1], ref=a[2] + ("+default" if a[1].endswith("+default") and OPT.get("alf_suffix", True) else ""))
        return iv(r, "D", "lo", "hi") if k == "alf" else "%s of %d" % (r["n_data_sets"], int(r["n_data_sets"]) + int(r["n_without_alfak"]))
    if k in ("s", "sv"):
        w, s = where_set(a[0])
        ref, side = (a[2], a[3]) if k == "s" else ("-", a[2])
        kind = {"own": "from the own start", "all": "from all starting cells"}[side]
        return iv(pick("ua_sel", w, set=s, engine="abm5", arm=a[1], ref=ref, kind=("difference " if k == "s" else "signal ") + kind), "estimate", "lo", "hi", sign=(k == "s"))
    if k == "di":
        return iv(pick("ua_d_i", set=setname(a[0]), engine="abm5", arm=a[1], reading=a[2], units="C"), "estimate", "lo", "hi")
    if k in ("g", "gb", "gs"):
        text = a[2].replace("_", " ")
        r = [x for x in table("ua_guardrails") if x["C"] == a[0] and x["set"] == setname(a[1]) and text in x["id"]]
        if len(r) != 1:
            sys.exit("%d rows for %s" % (len(r), m.group(1)))
        return r[0]["state"] if k == "gs" else num(r[0]["value" if k == "g" else "bound"])
    if k == "dec":
        return pick("ua_decision", item=a[0].replace("_", " "), set=setname(a[1]) if len(a) > 1 else "-")["value"]
    if k == "pm":
        w, s = where_set(a[0])
        v = {r["arm_median"] for r in table("ua_per_major", w) if r["set"] == s and r["engine"] == "abm5" and r["arm"] == a[1]}
        if len(v) != 1:
            sys.exit("the median of %s is not one value" % m.group(1))
        return num(v.pop(), sign=False)
    if k == "w":
        w, s = where_set(a[0])
        return iv(pick("ua_w1_diff", w, set=s, engine="abm5", arm=a[1], ref=a[2]), "D", "lo", "hi")
    if k == "ls":
        return iv(pick("ua_ls", set=setname(a[0]), engine="abm5", arm=a[1]), "value", "lo", "hi")
    if k == "st":
        r = pick("ua_start_share", set=setname(a[0]), engine="abm5", arm=a[1])
        return "%.0f%% [%.0f, %.0f]" % tuple(100 * float(r[c]) for c in ("value", "lo", "hi"))
    if k in ("f", "fu", "fr"):
        kv = {q: v.replace("_", " ") if q in ("kind", "id", "item", "reading") else (setname(v) if q == "set" else v) for q, v in (x.split("=", 1) for x in a[1:-1])}
        v = pick(a[0], **kv)[a[-1]]
        return v if k == "fr" else num(v, sign=(k == "f"))
    if k == "table":
        return big_table(a[0])
    sys.exit("unknown macro " + m.group(1))

if __name__ == "__main__":
    a = sys.argv[1:]
    tpl, out = a[0], a[1]
    i = 2
    while i < len(a):
        if a[i] == "--pilot-test":
            OPT["trial"] = True; i += 1
        elif a[i] in ("--tables", "--manifest-sha"):
            OPT["tables" if a[i] == "--tables" else "sha"] = a[i + 1]; i += 2
        else:
            sys.exit("unknown option " + a[i])
    if not OPT["tables"] or (not OPT["trial"] and not OPT["sha"]):
        sys.exit("--tables DIR and --manifest-sha SHA (or --pilot-test)")
    text = open(tpl, encoding="utf-8").read()
    n = len(re.findall(r"\{\{(.+?)\}\}", text))
    text = re.sub(r"\{\{(.+?)\}\}", fill, text)
    if OPT["trial"]:
        text = "**TRIAL ON THE PILOT TABLES, NOT A RESULT OF STAGE 2B**\n\n" + text
    open(out, "w", encoding="utf-8").write(text)
    print("macros filled:", n, "; lines:", text.count("\n"))
