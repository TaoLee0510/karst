#!/usr/bin/env python3
# kn_ua_2a2_report_tab.py -- line UA, step 2A.15: fills the text templates of the report of stage 2A-2 with numbers from the score tables. Author: main session of line UA, 2026-12-26.
# Every number of the report that stands in a score table comes through a macro {{...}}; each table is checked against the manifest of its scoring before it is read.
#   python3 -I R/kn_ua_2a2_report_tab.py TEMPLATE OUT        run from the study folder
# Macros (set: own, cpl, cA, cB; engine: abm5, det; arm, ref: codes of the tables; "+default" stands in the names of the scoring default):
#   {{d set engine arm ref}}        ua_diff: D [lo, hi] word        {{dn ...}} without the word
#   {{r set engine arm ref rate}}   ua_by_rate, log score: D        rate: lit1, lit2, lit3
#   {{s set engine arm ref own|all}} ua_sel: difference of the selection signal [lo, hi]     {{sv set engine arm own|all}} its value
#   {{g arm ref reading rung set text}} ua_guardrails: value; text = part of the id, spaces as _     {{gs ...}} its state
#   {{fa set arm dist}}             ua_fa: ratio, nodes all        {{fa_pct set arm}} its range over distances, percent above 1    {{di set arm D|I}} ua_d_i, units C, abm5
#   {{pm set engine arm}}           ua_per_major: median            {{w set engine arm ref}} ua_w1_diff: D [lo, hi]
#   {{st set arm}}                  ua_start_share, percent         {{nb set}} {{nd set}} bases, data sets
#   {{p50 set arm}}                 ua_draws: 50 against 20 draws   {{z set b1|b2 stratum col}} ua_z_shares, s_floor, percent
#   {{dd set branch fit}}           ua_default: minus default KARST at the default rate, D [lo, hi]
#   {{ma set quantity fit [diff]}}  ua_map_accuracy: value, or with "diff" the difference to the default fit
#   {{f table key=value ... column}} any table, one row, three decimals with sign; {{fu ...}} without sign
import csv, hashlib, re, sys
ROOT = "results_local/ua/ua_s2a2_20261226/"
SETS = {"own": "pilot_own_pool3", "cpl": "pilot_cpl_old15", "cA": "pilot_bg-G", "cB": "pilot_bg-MG"}
MANIFEST_SHA = {"score_main": "a9f6d98f9234c94193410a27aab457f557692092949affa49906ce4972cf5cf4",
                "score_default": "005086b08031f9f84640b0456c533194c2c02608294bef6f4d28be981340b776",
                "zsheet_b1": "803d3dcf2c7bd6fd0e4d1d480eb746b17d8a76b30b2402056417ec1d6b4b4396",
                "zsheet_b2": "98bfa5e3b7f74d30baaf104e5e52e83c906123557d12c818c9a395312cf8b349"}
DIRS = {"zsheet_b2": "results_local/ua/ua_s2a_20261225/zsheet/"}      # the check sheet of 2A-1 stands for route 2 (spec 2.2)
MAN_NAME = {"zsheet_b1": "ua_z_manifest.tsv", "zsheet_b2": "ua_z_manifest.tsv"}
def place(folder):
    return DIRS.get(folder, ROOT + folder + "/")
_cache = {}

def sha(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()

def manifest(folder):
    key = ("manifest", folder)
    if key not in _cache:
        path = place(folder) + MAN_NAME.get(folder, "ua_manifest.tsv")
        if folder not in MANIFEST_SHA or sha(path) != MANIFEST_SHA[folder]:
            sys.exit("manifest of " + folder + " differs or is not known")
        with open(path, newline="") as f:
            _cache[key] = {r["file"]: r["sha256"] for r in csv.DictReader(f, delimiter="\t") if r.get("role") == "output"}
    return _cache[key]

def table(name, folder="score_main"):
    key = (folder, name)
    if key not in _cache:
        path = place(folder) + name + ".tsv"
        if manifest(folder).get(name + ".tsv") != sha(path):
            sys.exit(path + " differs from its manifest")
        with open(path, newline="") as f:
            rows = list(csv.DictReader(f, delimiter="\t"))
        if rows and "split" in rows[0]:
            sys.exit("refused: a column named split in " + path)
        _cache[key] = rows
    return _cache[key]

def one(rows, what):
    if len(rows) != 1:
        sys.exit("%d rows for %s" % (len(rows), what))
    return rows[0]

def pick(name, folder="score_main", **kv):
    return one([r for r in table(name, folder) if all(r[k] == v for k, v in kv.items())], name + " " + str(kv))

def num(x, sign=True, nd=3):
    v = float(x)
    s = ("%+." + str(nd) + "f") % v if sign else ("%." + str(nd) + "f") % v
    if float(s) == 0:
        s = ("%." + str(nd) + "f") % 0
    return s.replace("-", "\u2212")

def iv(r, a, b, c, sign=True):
    if r[b] in ("NA", ""):
        return num(r[a], sign) + " (no interval)"
    return "%s [%s, %s]" % (num(r[a], sign), num(r[b], sign), num(r[c], sign))

WORD = {"not decided": "not decided (not known)", "not read": "not read"}

def folder_of(arm):
    return "score_default" if arm.endswith("+default") or "+balance_free" in arm else "score_main"

def fill(m):
    a = m.group(1).split()
    k, a = a[0], a[1:]
    s = SETS.get(a[0]) if a else None
    if k in ("d", "dn"):
        r = pick("ua_diff", folder_of(a[2]), set=s, engine=a[1], arm=a[2], ref=a[3])
        return iv(r, "D", "lo", "hi") + ("" if k == "dn" else " " + WORD.get(r["word"], r["word"]))
    if k == "r":
        return num(pick("ua_by_rate", folder_of(a[2]), set=s, engine=a[1], arm=a[2], ref=a[3], rate_id=a[4], reading="log score")["D"])
    if k == "s":
        kind = {"own": "difference from the own start", "all": "difference from all starting cells"}[a[4]]
        return iv(pick("ua_sel", folder_of(a[2]), set=s, engine=a[1], arm=a[2], ref=a[3], kind=kind), "estimate", "lo", "hi")
    if k == "sv":
        kind = {"own": "signal from the own start", "all": "signal from all starting cells"}[a[3]]
        return iv(pick("ua_sel", folder_of(a[2]), set=s, engine=a[1], arm=a[2], ref="-", kind=kind), "estimate", "lo", "hi")
    if k in ("g", "gs"):
        text = a[5].replace("_", " ")
        r = one([x for x in table("ua_guardrails") if x["arm"] == a[0] and x["ref"] == a[1] and x["reading"] == a[2] and x["rung"] == a[3] and x["set"] == SETS[a[4]] and text in x["id"]], m.group(1))
        return r["state"] if k == "gs" else num(r["value"])
    if k == "fa":
        return num(pick("ua_fa", set=s, arm=a[1], nodes="all", distance=a[2])["ratio"], sign=False)
    if k == "dd":
        return iv(pick("ua_default", "score_default", set=s, branch=a[1], arm={"1": "K0m", "2": "F1b-m"}[a[1]] + "+" + a[2]), "D", "lo", "hi")
    if k == "ma":
        kind = "value" if len(a) == 3 else "minus default"
        return iv(pick("ua_map_accuracy", "score_default", set=s, quantity=a[1], fit=a[2], kind=kind), "value", "lo", "hi", sign=(kind != "value"))
    if k == "fa_pct":
        v = [100 * (float(pick("ua_fa", set=s, arm=a[1], nodes="all", distance=q)["ratio"]) - 1) for q in ("0", "1", "2")]
        return "%.0f%% to %.0f%%" % (min(v), max(v))
    if k == "di":
        return iv(pick("ua_d_i", set=s, engine="abm5", arm=a[1], reading=a[2], units="C"), "estimate", "lo", "hi")
    if k == "pm":
        rows = {r["arm_median"] for r in table("ua_per_major") if r["set"] == s and r["engine"] == a[1] and r["arm"] == a[2]}
        if len(rows) != 1:
            sys.exit("per-major median of " + m.group(1) + " is not one value")
        return num(rows.pop(), sign=False)
    if k == "w":
        return iv(pick("ua_w1_diff", folder_of(a[2]), set=s, engine=a[1], arm=a[2], ref=a[3]), "D", "lo", "hi")
    if k == "st":
        r = pick("ua_start_share", set=s, engine="abm5", arm=a[1])
        return "%.0f [%.0f, %.0f]" % tuple(100 * float(r[c]) for c in ("value", "lo", "hi"))
    if k == "p50":
        r = pick("ua_draws", set=s, arm=a[1], reading="50 against 20 draws")
        return "%s | %s | %s" % (num(r["value"], nd=4), num(r["abs_median"], False, 4), num(r["abs_p90"], False, 4))
    if k == "z":
        return "%.0f" % (100 * float(pick("ua_z_shares", "zsheet_" + a[1], set=s, denominator="s_floor", stratum=a[2])[a[3]]))
    if k in ("f", "fu"):
        kv = dict(x.split("=", 1) for x in a[1:-1])
        kv = {q: v.replace("_", " ") if q in ("reading", "id", "kind", "units") else v for q, v in kv.items()}
        folder = kv.pop("folder", "score_main")
        return num(pick(a[0], folder, **kv)[a[-1]], sign=(k == "f"))
    sys.exit("unknown macro " + m.group(1))

if __name__ == "__main__":
    text = open(sys.argv[1], encoding="utf-8").read()
    n = len(re.findall(r"\{\{(.+?)\}\}", text))
    out = re.sub(r"\{\{(.+?)\}\}", fill, text)
    open(sys.argv[2], "w", encoding="utf-8").write(out)
    print("macros filled:", n, "; lines:", out.count("\n"))
