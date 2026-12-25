#!/usr/bin/env python3
"""kn_build_cards.py -- package B4: build cards/<row>.yml, survey/DATASETS.tsv from the verified survey
sheets and the steward tables (no paper and no real-data file is read).

usage (run from the study folder):  python3 -I scripts/kn_build_cards.py
Inputs : survey/verified/{patients,pdx,organoids,cell_lines,field_status}.tsv,
         steward/cells_per_timepoint.tsv, steward/seen_check.tsv, survey/PROTOCOL.md
Outputs: cards/<card_id>.yml (card_id = row id with '-' replaced by '_'), survey/DATASETS.tsv,
         survey/b4_build_report.txt
"""
import csv, json, re, statistics, sys
from collections import Counter, defaultdict

STREAMS = ["patients", "pdx", "organoids", "cell_lines"]
PROTO = "survey/PROTOCOL.md"
INV = "dev/realdata_provenance_20261205/INVENTORY.md"
NR, NA = "not_reported", "not_applicable"

TIER_LINE = {
    "1": "| 1 | Single-cell DNA copy number, genome-wide, per cell |",
    "2": "| 2 | Copy number inferred from single-cell RNA, ATAC or multiome |",
}
V_LINE = {
    "V1": "| V1 | Tier 1, open access, `has_processed_cn_matrix` = yes, at least 100 cells after QC at each of at least 2 time points, `seen_by_karst` = no |",
    "V2": "| V2 | Tier 1, `seen_by_karst` = no, and needs copy-number calling (raw reads only) or is controlled access |",
    "V3": "| V3 | Tier 2 or tier 3, or `seen_by_karst` = yes or unknown, or tier 1 that misses V1 only on the 100-cell rule (Q3) |",
}

# ---------------------------------------------------------------------------------------------
# Hand-entered conversions of free-text sheet values into min / median / max (rule 9). Each entry:
#   values: the numbers the sheet text gives (used for min, max and the derived median)
#   kind: list (median derived from the values), bounds (the source gives bounds only; median not_reported),
#         single (one value)
# Nothing here comes from a paper; every number is a number of the sheet value of the same row.
# ---------------------------------------------------------------------------------------------
DAYS = {
    "patients-001": ("bounds", [42, 126]),
    "patients-004": ("single", [365]),
    "patients-006": ("single", [1826]),
    "patients-009": ("single", [243]),
    "patients-025": ("list", [14, 166]),
    "patients-050": ("single", [304]),
    "patients-051": ("bounds", [730, 5844]),
    "pdx-008": ("single", [28]),
    "cell_lines-007": ("single", [9]),
    "cell_lines-008": ("single", [9]),
    "pdx-033": ("bounds", [30, 42]),
    "organoids-001": ("single", [77]),
    "organoids-002": ("single", [70]),
    "organoids-004": ("single", [147]),
    "organoids-006": ("list", [220, 450]),
    "organoids-008": ("single", [18]),
    "cell_lines-004": ("list", [6, 15]),
    "cell_lines-005": ("list", [6, 18]),
    "cell_lines-009": ("single", [26]),
    "cell_lines-011": ("list", [2, 2, 3, 358]),
    "cell_lines-012": ("list", [2, 363]),
    "cell_lines-013": ("list", [7, 3, 20]),
    "cell_lines-014": ("list", [3, 10]),
    "cell_lines-017": ("list", [3, 4, 7]),
    "cell_lines-018": ("list", [1, 1, 2, 5, 2]),
    "cell_lines-019": ("list", [3, 3, 3]),
}
PASS = {
    "pdx-001": ("single", [1]), "pdx-002": ("single", [1]), "pdx-003": ("single", [1]), "pdx-004": ("single", [1]),
    "pdx-005": ("list", [1, 1, 1, 1, 5, 4]), "pdx-006": ("list", [1, 1]), "pdx-007": ("list", [1, 3]),
    "pdx-010": ("single", [2]), "pdx-011": ("single", [1]), "pdx-012": ("single", [1]),
    "pdx-027": ("single", [10]), "pdx-028": ("single", [9]),
    "organoids-001": ("single", [11]), "organoids-002": ("single", [10]), "organoids-003": ("single", [11]),
    "organoids-007": ("single", [10]),
    "cell_lines-001": ("list", [5, 21, 9]),
    "cell_lines-002": ("list", [5, 10, 5, 10, 10, 7, 10, 5, 5, 5, 5, 5]),
}
# cells: (kind, values, basis, qc). kind: list / bounds / single (one value, may be a mean or total / n)
CELLS = {
    "patients-001": ("single", [56], "total_divided", "after_qc"),
    "patients-005": ("list", [63, 54, 21], "per_time_point", "after_qc"),
    "patients-006": ("list", [54, 62], "per_time_point", "before_qc"),
    "patients-009": ("single", [603], "total_divided", "after_qc"),       # 1205 / 2 = 602.5, rounded up
    "patients-010": ("single", [1499], "total_divided", "before_qc"),     # 14994 / 10 = 1499.4
    "patients-011": ("list", [103, 114], "per_time_point", "after_qc"),
    "patients-012": ("single", [287], "total_divided", "after_qc"),
    "patients-028": ("single", [11887], "total_divided", "after_qc"),     # 142642 / 12
    "patients-050": ("single", [448], "total_divided", "after_qc"),       # 1345 / 3 = 448.3
    "patients-051": ("list", [527, 555], "per_time_point", "after_qc"),
    "patients-052": ("single", [21], "total_divided", "after_qc"),         # about 42 per patient / 2 time points
    "patients-053": ("list", [69, 76], "per_time_point", "before_qc"),
    "pdx-002": ("single", [403], "total_divided", "after_qc"),            # 2015 / 5
    "pdx-003": ("single", [221], "total_divided", "after_qc"),            # 1549 / 7 = 221.3
    "pdx-004": ("single", [219], "total_divided", "after_qc"),            # 2193 / 10 = 219.3
    "pdx-008": ("list", [97, 87], "per_time_point", "before_qc"),
    "pdx-009": ("single", [35], "total_divided", "after_qc"),             # 69 / 2 = 34.5, rounded up
    "pdx-014": ("list", [653, 578], "per_time_point", "after_qc"),
    "pdx-027": ("single", [2011], "total_divided", "after_qc"),           # 14075 / 7 = 2010.7
    "pdx-028": ("single", [3451], "total_divided", "after_qc"),           # 31062 / 9 = 3451.3
    "pdx-029": ("single", [3451], "total_divided", "after_qc"),
    "organoids-001": ("list", [705, 744], "per_time_point", "after_qc"),
    "organoids-002": ("list", [873, 999], "per_time_point", "after_qc"),
    "organoids-003": ("list", [354, 580], "per_time_point", "after_qc"),
    "cell_lines-001": ("single", [678], "total_divided", "after_qc"),     # 2713 / 4 = 678.3
    "cell_lines-006": ("single", [128], "total_divided", "after_qc"),     # 513 / 4 = 128.3
    "cell_lines-007": ("list", [34, 8, 37, 39, 16, 15, 22], "per_time_point", "before_qc"),
    "cell_lines-008": ("single", [8], "per_time_point", "before_qc"),
    "cell_lines-011": ("list", [11194, 9976, 3662, 4826, 1944], "per_time_point", "after_qc"),
    "cell_lines-012": ("list", [7513, 4020, 4272], "per_time_point", "after_qc"),
    "cell_lines-013": ("list", [13, 17, 66, 19], "per_time_point", "before_qc"),
    "cell_lines-017": ("list", [5087, 11348, 4656, 11545], "per_time_point", "after_qc"),
}
STEWARD_OPENED = {"pdx-005", "pdx-006"}
SAMPLE_DIV = {"patients-010", "patients-012", "patients-028", "patients-050", "pdx-027", "pdx-028", "pdx-029"}
CN_RES = {
    "variable bins averaging 220 kb": ("220 kb bins", "variable bins averaging 220 kb"),
    "variable bins, median 220 kb (11,927 bins)": ("220 kb bins", "variable bins, median 220 kb (11,927 bins)"),
    "50 kb bins (SPRINTER default)": ("50 kb bins", "50 kb bins (SPRINTER default)"),
    "inferred from expression (reanalysis)": (NR, None),
}


RESULT_RE = re.compile(r"evol|reveal|(?<!mono)clonal|subclon|persister|convergent|epigenom|transcription|metabolic|heterogene|aneuploidy score|inhibited|diminished|sensitivity|pronounced|resemble|Acquired genetic|cell state change|chromosomal instability|\\bCIN\\b|\\barise|emerg|dominan|adaptation|selection|dynamics|\\bshift", re.I)
REMOVED = Counter()


def bare(v):
    if isinstance(v, dict):
        return None
    return str(v)


QUOTE_OVERRIDE = {
    ("organoids-004", "interval_days"): "derived: (24 - 3) weeks * 7 days; inputs: tumor PDO 16T clones at two time points (weeks 3 and 24)",
    ("patients-010", "cells_per_timepoint_qc"): "derived: total sequenced cells / number of samples; inputs: 14,994 sequenced over 10 samples",
}


def design_part(t):
    """A verbatim piece of t without result vocabulary (longest), or None."""
    pieces = [x.strip() for x in re.split(r"\s\|\s|(?<=[.;])\s|,\s", t) if x.strip()]
    ok = [x for x in pieces if len(x) >= 40 and not RESULT_RE.search(x)]
    return max(ok, key=len) if ok else None


def sanitise(card, rid, stream):
    """B4-11: no result sentence in a quote, a locator or a data-set name. A flagged quote is cut to a verbatim
    design-only piece when one exists; otherwise it is the bare value with a quote_ref note that names the sheet
    row and field holding the verified quote. Counts by kind go to the build report."""
    ds = card["data_sets"][0]
    for name, f in list(ds.items()) + [("source." + k, v) for k, v in card["source"].items()]:
        if not isinstance(f, dict) or "source_quote" not in f:
            continue
        if (rid, name) in QUOTE_OVERRIDE:
            f["source_quote"] = QUOTE_OVERRIDE[(rid, name)]
            REMOVED["quote_restored"] += 1
        v = f["value"]
        qs = f["source_quote"] if isinstance(f["source_quote"], list) else [f["source_quote"]]
        new, ref = [], False
        for t in qs:
            if t and RESULT_RE.search(t) and not t.startswith("| "):
                dp = None if (isinstance(v, dict) or t.startswith("derived:")) else design_part(t)
                if dp:
                    REMOVED["quote_cut_to_design_part"] += 1
                    new.append(dp)
                else:
                    REMOVED["quote_replaced_by_value"] += 1
                    ref = True
                    if isinstance(v, dict):
                        new.append("derived: value computed from the survey text")
                    elif t.startswith("derived:"):
                        new.append(t.split("; inputs:")[0] + "; inputs: see quote_ref")
                    else:
                        new.append(bare(v) if not isinstance(v, list) else "; ".join(map(str, v)))
            else:
                new.append(t)
        f["source_quote"] = new if isinstance(f["source_quote"], list) else new[0]
        if ref:
            fn = name.split(".")[-1]
            tail = "quote_ref: survey/verified/%s.tsv, row %s, column %s_quote." % (stream, rid, fn)
            f["note"] = ((f.get("note", "") + " ") if f.get("note") else "") + tail
            f["note"] = f["note"][-200:] if len(f["note"]) > 200 else f["note"]
        loc = f.get("source_locator")
        if loc and RESULT_RE.search(loc):
            REMOVED["locator"] += 1
            del f["source_locator"]
    nm = ds.get("data_set_name", "")
    if RESULT_RE.search(nm):
        REMOVED["data_set_name"] += 1
        ds["data_set_name"] = f"{ds['unit_ids'][0]} ({ds['system']['value']})"[:300]


def short_cite(papers):
    out = []
    for part in [x.strip() for x in papers.split(";") if x.strip()]:
        if ". " not in part or len(part) <= 60:
            out.append(part)
            continue
        y = re.search(r"\((\d{4})\)", part) or re.search(r"\b((?:19|20)\d\d)\b", part)
        au = re.match(r"^(?:.*? in )?([A-Z][A-Za-z'\-]+) [A-Z]{1,3}(?:,| et al)", part)
        jr = re.sub(r"\s*[\d(].*$", "", re.split(r"\.\s", part)[-1]).strip(" ,.")
        out.append(f"{au.group(1) if au else 'first author not in sheet'} {y.group(1) if y else 'year n/a'} {jr}")
    return "; ".join(out)


def split_units(u):
    parts = [x.strip() for x in u.split(";") if x.strip()]
    if len(parts) > 1 and all(re.fullmatch(r"[A-Za-z0-9_./-]+", x) for x in parts):
        return parts
    return [u.strip()]


def norm_accessions(text):
    """Entries <repository>:<id>; a bare id gets its prefix. Returns (list, changed, notes)."""
    out, changed, notes = [], False, []
    for raw in re.split(r"[;\n]", text or ""):
        raw = raw.strip()
        if not raw or raw in ("not_reported", "not reported"):
            continue
        m = re.match(r"^(.*?)\s*\((.*)\)\s*$", raw)
        core, rem = (m.group(1).strip(), m.group(2)) if m else (raw, "")
        if rem:
            changed = True
            notes.append(f"{core}: {rem}")
        cand = None
        if re.fullmatch(r"[A-Za-z0-9_.-]+:[^\s]+", core):
            cand = core
        else:
            for pat, pre in ((r"(?:BioProject )?(PRJ[A-Z]+[0-9]+)", "BioProject:"), (r"(GSE[0-9]+)", "GEO:"), (r"(EGA[SD][0-9]+)", "EGA:"),
                             (r"(phs[0-9]+(?:\.v[0-9]+)?(?:\.p[0-9]+)?)", "dbGaP:"), (r"(SRP[0-9]+)", "SRA:"), (r"(HRA[0-9]+)", "GSA:"),
                             (r"CNSA (CNP[0-9]+)", "CNSA:"), (r"BloodPAC (BPDC[0-9]+)", "BloodPAC:"),
                             (r"Zenodo (10\.[0-9]+/\S+)", "Zenodo:")):
                mm = re.fullmatch(pat, core)
                if mm:
                    cand = pre + mm.group(1)
                    break
            if cand:
                changed = True
            else:
                notes.append("not an identifier, left out: " + core)
                changed = True
        if cand:
            out.append(cand)
    return out, changed, notes


def num(x):
    x = round(float(x), 4)
    return int(x) if x == int(x) else x


def rng(kind, vals):
    if kind == "single":
        return {"min": num(vals[0]), "median": num(vals[0]), "max": num(vals[0])}
    if kind == "bounds":
        return {"min": num(min(vals)), "median": NR, "max": num(max(vals))}
    return {"min": num(min(vals)), "median": num(statistics.median(vals)), "max": num(max(vals))}


def urls(s):
    u = re.findall(r"https?://[^\s;,)\]]+", s or "")
    u = ["https://" + x.split("://", 1)[1] for x in u]
    return [x.rstrip(".") for x in u]


def locator(s):
    t = re.sub(r"https?://[^\s;,)\]]+", "", s or "")
    t = re.sub(r"[\s;]+", " ", t).strip(" ()[];,")
    return t[:200]


def trunc(s, n=300):
    return s if len(s) <= n else s[:n]


def segment(quote, n):
    """The part of a sheet quote that holds the number n; the whole quote when none does."""
    pats = [str(n), f"{n:,}" if isinstance(n, int) else str(n)]
    for seg in re.split(r"\s\|\s", quote):
        for p in pats:
            if re.search(r"(?<![\d.,])" + re.escape(p) + r"(?![\d])", seg):
                seg = seg.strip()
                if len(re.findall(r"\d[\d,.]*", seg)) >= 4:
                    # several per-time-point numbers in one segment: keep this number and its label only
                    m = re.search(r"(?<![\d.,])" + re.escape(p) + r"(?![\d])", seg)
                    tail = re.match(r",\s*[A-Za-z]+\s*\d+", seg[m.end():])
                    lo = max(m.start() - 4, 0)
                    if lo and seg[lo - 1:lo].isalnum():
                        lo = m.start()
                    seg = seg[lo:m.end() + (tail.end() if tail else 0)].strip(" ,;")
                return seg
    return None


class Row:
    def __init__(self, d, fs):
        self.d, self.fs = d, fs
        self.id = d["row_id"]
        doi = d["doi_primary"].strip()
        self.doi_url = ("https://doi.org/" + doi) if doi.startswith("10.") else None
        self.fallback = self.doi_url or "https://europepmc.org/search?query=" + (d["unit_id"] or d["row_id"]).replace(" ", "%20")

    def val(self, f):
        v = (self.d.get(f) or "").strip()
        return NR if v.lower() in ("", "not reported", "not_reported", "none", "not found") else v

    def b3(self, f):
        st = self.fs.get(f)
        if st in ("verified", "corrected"):
            return st
        return "verified"  # absent_checked / absent_unchecked: the value is not_reported; B3 had nothing to set

    def q(self, f):
        return (self.d.get(f + "_quote") or "").strip()

    def link(self, f):
        u = urls(self.d.get(f + "_link"))
        return u if u else [self.fallback]


def field(row, f, value, quote=None, link=None, note=None, as_stated=None, extra=None, loc=None, b3=None, derived_from=None):
    """Make a field mapping. Empty quote only when value is not_reported / not_applicable."""
    q = row.q(f) if quote is None else quote
    lk = row.link(f) if link is None else link
    out = {"value": value}
    if as_stated:
        out["as_stated"] = as_stated
    if extra:
        out.update(extra)
    if isinstance(q, list):
        out["source_quote"] = [trunc(t) for t in q]
    else:
        out["source_quote"] = trunc(q) if value not in (NR, NA) else (trunc(q) if q else "")
    out["source_link"] = lk if len(lk) > 1 else lk[0]
    l = loc if loc is not None else locator(row.d.get(f + "_link"))
    if l:
        out["source_locator"] = l
    st = row.fs.get(f)
    if not derived_from and not b3 and st in ("absent_checked", "absent_unchecked") and value in (NR, "not_extracted"):
        b3 = st  # SCHEMA 2.3: B3's own status values
    elif not derived_from and not b3 and st in ("verified", "corrected") and value == NR and row.val(f) != NR:
        derived_from = "B4: B3 verified a text in the sheet that B4 did not enter as a value; card value not_reported"
    elif not derived_from and not b3 and st not in ("verified", "corrected"):
        derived_from = f"B4: B3 status {st or 'none'} but the card holds a value written by B4 from the survey sheet"
    if derived_from:
        out["b3"] = "derived"
        out["derived_from"] = derived_from[:300]
    else:
        out["b3"] = b3 or st
    if note:
        out["note"] = note[:200]
    return out


def range_field(row, f, kind, vals, what, note=None, extra=None, qsrc=None, lsrc=None, b3=None):
    r = rng(kind, vals)
    q = qsrc if qsrc is not None else row.q(f)
    lk = row.link(f) if lsrc is None else lsrc
    if kind == "single":
        quote, links = q, lk
    else:
        # B4-6: quote only the minimum and the maximum, as the sheet segment that holds the number, else the bare number
        pick = lambda n: (segment(q, n) if not q.startswith("derived:") else None) or str(n)
        quote = [pick(min(vals)), pick(max(vals))]
        links = [lk[0]] * 2 if len(lk) == 1 else (lk + [lk[-1]] * 2)[:2]
    return field(row, f, r, quote=quote, link=links, note=note, extra=extra, b3=b3,
                 derived_from="B4: min, median, max (or total divided by time points or samples, rounded) computed from the numbers in the verified sheet text")


def load():
    rows, fs = [], defaultdict(dict)
    for r in csv.DictReader(open("survey/verified/field_status.tsv"), delimiter="\t"):
        fs[r["row_id"]][r["field"]] = r["verify_status"]
    for s in STREAMS:
        for d in csv.DictReader(open(f"survey/verified/{s}.tsv"), delimiter="\t"):
            rows.append(Row(d, fs[d["row_id"]]))
    cells = defaultdict(list)
    cellfile = {}
    for r in csv.DictReader(open("steward/cells_per_timepoint.tsv"), delimiter="\t"):
        cells[r["row_id"]].append(r)
    seen = {r["row_id"]: r for r in csv.DictReader(open("steward/seen_check.tsv"), delimiter="\t")}
    return rows, cells, seen


def build(row, cells, seen):
    d, rid = row.d, row.id
    log = []
    # ---- seen_by_karst
    sv = d["seen_by_karst"].strip()
    if sv == "unknown" and rid in seen:
        verdict = seen[rid]["verdict"]
        seen_value = {"seen": "yes", "not_seen": "no", "undetermined": "unknown"}[verdict]
        seen_f = field(row, "seen_by_karst", seen_value,
                       quote="derived: steward comparison of this row's paper, accession and unit ids with the KARST source list; "
                             "inputs: INVENTORY.md sections 1 and 2 | steward verdict " + verdict,
                       link=[INV], loc="steward/seen_check.tsv",
                       derived_from="Steward (B4s), steward/seen_check.tsv: row compared with INVENTORY.md and the KARST source list; undetermined counts as seen",
                       note="Resolved by the steward (B4s); undetermined counts as seen.")
    else:
        seen_value = sv
        seen_f = field(row, "seen_by_karst", sv, link=[INV], loc="")
        if sv == "unknown":
            log.append("seen unknown, not in steward table")
    seen_flag = seen_value in ("yes", "unknown")

    # ---- cells
    steward = [c for c in cells.get(rid, []) if c["cells"].isdigit()]
    tp_counts = None  # for the V1 test only: numbers of cells per time point, never written to a card
    cells_f = None
    pending = rid in cells and any(c["cells"] == "not_obtainable_without_data" for c in cells[rid])
    qsheet = row.q("cells_per_timepoint_qc")
    if steward:
        # counts used for the V1 test only; they are not written to the card (ruling B4-1)
        tp_counts = [int(c["cells"]) for c in steward if c["basis"] == "after_qc"]
    if steward:
        aq = [int(c["cells"]) for c in steward if c["basis"] == "after_qc"]
        r = rng("list", aq)
        tbl = "iScience 2026 Table S5" if "isci" in steward[0]["link"] else "Funnell 2022 Supplementary Table 2"
        cells_f = field(
            row, "cells_per_timepoint_qc", r,
            quote=[f"{tbl} | rows of {d['unit_id']} | column sample_id, rows counted per passage | {r['min']}",
                   f"{tbl} | rows of {d['unit_id']} | column sample_id, rows counted per passage | {r['max']}"],
            link=[steward[0]["link"]] * 2, loc="steward/cells_per_timepoint.tsv",
            derived_from="Steward (B4s), steward/cells_per_timepoint.tsv: rows counted per passage (identifier columns only); B4 took min, median, max",
            extra={"basis": "per_time_point", "qc": "after_qc"},
            note=("Steward counts, after QC; admitted by Tao 2026-12-05 (RULES_Ver2). Passages flagged before QC lie inside the range." if rid in STEWARD_OPENED else "Steward counts, after QC, from the source table (RULES_Ver2 5.1)."))
    elif rid in CELLS:
        kind, vals, basis, qc = CELLS[rid]
        cells_f = range_field(row, "cells_per_timepoint_qc", kind, vals,
                              f"the cell counts in the sheet text of {rid}",
                              extra={"basis": basis, "qc": qc},
                              note=("Total divided by the number of time points or samples as the sheet states; rounded." if basis == "total_divided" else None))
        if basis == "total_divided":
            qq0 = row.q("cells_per_timepoint_qc")
            cells_f["source_quote"] = trunc(qq0 if qq0.startswith("derived:") else "derived: total cells / number of time points or samples; inputs: " + qq0)
        if kind == "bounds":
            cells_f["note"] = "The source gives bounds only."
    else:
        cells_f = field(row, "cells_per_timepoint_qc", NR, quote="", extra={"basis": "per_time_point", "qc": "after_qc"},
                        note="not_reported; basis and qc are placeholders.")
        if pending:
            cells_f["note"] = "Per-time-point counts not obtainable without data (steward B4s); not_reported here."
        if rid == "patients-002":
            cells_f["note"] = "Cohort mean 704 cells per sample (24,643 cells / 35 samples) is not a per-time-point count; not entered."
        if rid == "patients-004":
            cells_f["note"] = "Study states 300-2,500 cells per sample (4,238 cells over 3 samples); not a per-time-point count; not entered."
    if rid in CELLS and not steward:
        _, vals, basis, qc = CELLS[rid]
        if basis == "per_time_point" or basis == "range":
            tp_counts = list(vals) if basis == "per_time_point" else None
    if rid in SAMPLE_DIV and isinstance(cells_f["value"], dict):
        cells_f["note"] = "Total divided by the number of samples stated in the sheet, not by n_timepoints; rounded."
    cells_min = cells_f["value"]["min"] if isinstance(cells_f["value"], dict) else None
    cells_max = cells_f["value"]["max"] if isinstance(cells_f["value"], dict) else None

    # ---- intervals
    days_v = row.val("interval_days")
    if rid in DAYS:
        kind, vals = DAYS[rid]
        what = f"the interval values in the sheet text of {rid}"
        days_f = range_field(row, "interval_days", kind, vals, what,
                             note=("Bounds only; no median stated." if kind == "bounds" else None))
        if rid in ("cell_lines-007", "cell_lines-008"):
            days_f["note"] = "One interval of the series is stated (9 days, DPT1 to DPT10); the control interval is not reported."
        if d["interval_days"] and not re.fullmatch(r"[\d;. ]+", d["interval_days"].strip()):
            days_f["as_stated"] = d["interval_days"][:200]
        days_r = days_f["value"]
    else:
        days_f = field(row, "interval_days", NR, quote="" if days_v == NR else "",
                       note=("Sheet text is not an interval over time-point pairs: " + d["interval_days"][:120]) if days_v != NR else None)
        days_r = None
    sysv = d["system"].strip()
    if rid in PASS:
        kind, vals = PASS[rid]
        pas_f = range_field(row, "interval_passages", kind, vals, f"the passage differences in the sheet text of {rid}")
    else:
        pv = row.val("interval_passages")
        pas_f = field(row, "interval_passages", NA if sysv == "patient" else NR, quote="")
        pas_f["source_link"] = row.link("interval_passages")[0]
        if pv not in (NR, NA) and rid not in PASS:
            log.append("interval_passages text not converted: " + pv[:60])
    dt = row.val("doubling_time_hours")
    dt_num = None
    try:
        dt_num = float(dt)
    except ValueError:
        pass
    if dt_num:
        dt_f = field(row, "doubling_time_hours", num(dt_num))
    else:
        dt_f = field(row, "doubling_time_hours", NR, quote="",
                     note=("Sheet gives several values in text; no single value entered." if dt != NR else None))
    if dt_num and days_r:
        mult = 24.0 / dt_num
        iv = {k: (NR if days_r[k] == NR else round(days_r[k] * mult, 2)) for k in ("min", "median", "max")}
        iv = {k: (v if v == NR else num(v)) for k, v in iv.items()}
        div_f = field(row, "interval_divisions_est", iv,
                      quote=trunc("derived: interval_days * 24 / doubling_time_hours; inputs: " + (days_f["source_quote"] if isinstance(days_f["source_quote"], str) else days_f["source_quote"][0])[:120] + " | " + row.q("doubling_time_hours")[:120]),
                      link=list(dict.fromkeys(row.link("interval_days") + row.link("doubling_time_hours"))),
                      derived_from="B4: interval_days * 24 / doubling_time_hours, entry by entry")
    else:
        div_f = field(row, "interval_divisions_est", NA, quote="")
        div_f["source_link"] = row.link("interval_divisions_est")[0]

    for fld, ff in (("interval_days", days_f), ("interval_passages", pas_f), ("cells_per_timepoint_qc", cells_f)):
        if ff["b3"] != "derived" and isinstance(ff["value"], dict) and (
                ff["value"]["median"] != NR and (len(ff["source_quote"]) == 3 if isinstance(ff["source_quote"], list) else False)
                or (fld == "cells_per_timepoint_qc" and ff.get("basis") == "total_divided")):
            ff["b3"] = "derived"
            ff["derived_from"] = "B4: min, median, max (or total divided by time points or samples, rounded) computed from the numbers in the verified sheet text"

    # ---- cn_resolution
    cr = d["cn_resolution"].strip()
    cr_as = None
    if cr in CN_RES:
        cr, cr_as = CN_RES[cr]
    elif cr.lower() in ("", "not reported"):
        cr = NR
    cn_f = field(row, "cn_resolution", cr, as_stated=cr_as, quote=row.q("cn_resolution") if cr != NR else "",
                 derived_from=("B4: rewritten to the schema form of cn_resolution" if cr_as else None))

    # ---- processed CN
    hp = d["has_processed_cn_matrix"].strip()
    hp_val = "yes" if hp in ("integer_cn", "binned_reads") else hp
    hp_f = field(row, "has_processed_cn_matrix", hp_val, as_stated=(hp if hp in ("integer_cn", "binned_reads") else None),
                 derived_from=("B4: sheet value " + hp + " converted to yes" if hp in ("integer_cn", "binned_reads") else None))
    if not row.q("has_processed_cn_matrix") and hp_val != NR:
        hp_f["source_quote"] = "derived: no processed copy-number file is named in the data availability statement or file list read by the survey"
        if hp_f["b3"] != "derived":
            hp_f["b3"] = "derived"
            hp_f["derived_from"] = "B4: quote written by B4; B3 status " + (row.fs.get("has_processed_cn_matrix") or "none")
    lin = d["lineage_structure"].strip()
    lin_f = field(row, "lineage_structure", lin)
    if not row.q("lineage_structure"):
        if int(d["n_timepoints"]) == 2 and lin == "serial":
            lin_f["source_quote"] = "derived: n_timepoints = 2, so no time point has two later time points"
            lin_f["b3"] = "derived"; lin_f["derived_from"] = "B4: serial follows from n_timepoints = 2 (B3 status verified for the sheet value)"
        else:
            lin_f = field(row, "lineage_structure", NR, quote="")
            log.append("lineage_structure not_reported (sheet value without quote)")

    # ---- misc simple fields
    tier = d["tier"].strip()
    tier_f = field(row, "tier", int(tier), quote=TIER_LINE[tier], link=[PROTO], loc="section 4",
                   derived_from="B4: tier by the technology rule of survey/PROTOCOL.md section 4")
    tech = d["technology"].strip()
    tech_f = field(row, "technology", tech)
    acc_list, acc_changed, acc_notes = norm_accessions(d["accession"])
    acc_f = field(row, "accession", acc_list if acc_list else NR, quote=row.q("accession") if acc_list else "",
                  derived_from=("B4: accession written with a repository prefix; text in brackets moved to the note" if acc_changed else None),
                  note=("; ".join(acc_notes))[:200] if acc_notes else None)
    if d["accession"].strip() not in ("", "not_reported", "not reported") and not acc_list:
        log.append("accession text without entry: " + d["accession"][:80])
    lic = row.val("licence")
    lic_f = field(row, "licence", lic[:200] if lic != NR else NR, quote=row.q("licence") if lic != NR else "")
    ploidy = row.val("ploidy_or_wgd")
    pl_f = field(row, "ploidy_or_wgd", ploidy if ploidy == NR else ploidy[:300], quote=row.q("ploidy_or_wgd") if ploidy != NR else "")
    trt = row.val("treatment")
    trt_f = field(row, "treatment", trt, quote=row.q("treatment") if trt != NR else "")
    ntp = int(d["n_timepoints"])
    ds = {
        "unit_ids": split_units(d["unit_id"]),
        "row_ids": [rid],
        "data_set_name": d["data_set_name"][:300],
        "system": field(row, "system", sysv),
        "tissue": field(row, "tissue", d["tissue"].strip()),
        "technology": tech_f,
        "tier": tier_f,
        "cn_resolution": cn_f,
        "n_timepoints": field(row, "n_timepoints", ntp),
        "interval_days": days_f,
        "interval_passages": pas_f,
        "doubling_time_hours": dt_f,
        "interval_divisions_est": div_f,
        "cells_per_timepoint_qc": cells_f,
        "treatment": trt_f,
        "ploidy_or_wgd": pl_f,
        "lineage_structure": lin_f,
        "access": field(row, "access", d["access"].strip()),
        "accession": acc_f,
        "licence": lic_f,
        "has_processed_cn_matrix": hp_f,
        "seen_by_karst": seen_f,
    }
    if tech not in ("DLP+", "ACT", "10x_CNV", "scKaryo-seq", "scWGS_other", "targeted_scDNA_panel", "scRNA_inferred",
                    "multiome_inferred", "scATAC_inferred", "M-FISH", "SKY", "G-banding", "interphase_FISH"):
        ds["technology"]["value"] = "other"
        ds["technology"]["as_stated"] = tech

    # ---- V tier
    access = d["access"].strip()
    labs = [t for t in ("results_read_by_survey", "biased_sampling", "pre_sequencing_culture", "branching_passages", "no_paper") if t in d["notes"]]
    if rid in STEWARD_OPENED:
        labs.append("cell_table_opened_by_steward")
    label = ";".join(labs)
    if tier != "1" or seen_flag:
        v = "V3"
    elif access != "open":
        v = "V2"
    elif hp_val != "yes":
        v = "V2"
    else:
        # unseen, tier 1, open, processed CN: the 100-cell test
        if pending:
            v = "V1-pending"
        elif tp_counts is not None:
            v = "V1" if sum(1 for c in tp_counts if c >= 100) >= 2 else "V3"
        elif cells_max is not None and cells_max < 100:
            v = "V3"
        elif cells_min is not None and cells_min >= 100 and basis_ok(rid):
            v = "V1"
        else:
            v = "V1-pending"
            log.append("V1-pending: cells per time point unknown (not on steward list)")
    steward_note = " Cell counts admitted by Tao 2026-12-05 (RULES_Ver2)." if rid in STEWARD_OPENED else ""
    if True:
        ds["use_tier"] = field(row, "use_tier", v if v == "V1-pending" else v[:2], quote=V_LINE["V1" if v == "V1-pending" else v[:2]], link=[PROTO], loc="section 10",
                               derived_from="B4, from tier, access, has_processed_cn_matrix, cells_per_timepoint_qc and seen_by_karst of this entry, by the rule of survey/PROTOCOL.md section 10",
                               note=((("Labels: " + label + ".") if label else "") + steward_note)[:200] or None)
    else:
        # schema 2.1 has no V1-pending value: use_tier is left out; the table holds V1-pending
        pass
    src_doi = d["doi_primary"].strip()
    doi_ok = src_doi.startswith("10.")
    cite = short_cite(d["papers"].strip())[:400] or src_doi
    card = {
        "schema_version": 1,
        "card_id": rid.replace("-", "_"),
        "fictitious": False,
        "source": {
            "citation": ({"value": cite, "source_quote": trunc(src_doi), "source_link": row.fallback,
                          "b3": "derived", "derived_from": "B4: short citation taken from the sheet column papers; no B3 status for this field",
                          "note": "All papers of the row, short form from the survey sheet; titles not extracted."} if doi_ok else
                         {"value": NR, "source_quote": "", "source_link": row.fallback, "b3": "derived",
                          "derived_from": "B4: no paper found; B3 status none",
                          "note": ("No paper found: " + d["papers"].strip())[:200]}),
            "doi_primary": {"value": src_doi if doi_ok else NR,
                            "source_quote": ("https://doi.org/" + src_doi) if doi_ok else "",
                            "source_link": row.fallback, "b3": "derived",
                            "derived_from": "B4: DOI from the sheet; B3 opened every DOI (PROTOCOL section 11) but field_status has no row for it"},
        },
        "data_sets": [ds],
    }
    others = [x.strip() for x in re.split(r"[;,]", d["doi_other"]) if x.strip().startswith("10.")]
    if others:
        card["source"]["doi_other"] = {"value": others, "source_quote": [("https://doi.org/" + x) for x in others],
                                       "source_link": ["https://doi.org/" + x for x in others], "b3": "derived",
                                       "derived_from": "B4: DOIs from the sheet; no B3 status for this field"}
    return card, v, label, log, seen_value, tp_counts


def basis_ok(rid):
    return rid in CELLS and CELLS[rid][2] == "per_time_point"


# ----------------------------------------------------------------------------------------------
def emit(o, ind=0):
    sp = "  " * ind
    out = []
    if isinstance(o, dict):
        for k, v in o.items():
            if isinstance(v, (dict, list)) and v and not (isinstance(v, list) and all(not isinstance(i, (dict, list)) for i in v)):
                out.append(f"{sp}{k}:")
                out.extend(emit(v, ind + 1))
            else:
                out.append(f"{sp}{k}: {flow(v)}")
    elif isinstance(o, list):
        for i in o:
            if isinstance(i, dict):
                sub = emit(i, ind + 1)
                out.append(f"{sp}- " + sub[0].lstrip())
                out.extend(sub[1:])
            else:
                out.append(f"{sp}- {flow(i)}")
    return out


def flow(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v)
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    if isinstance(v, list):
        return "[" + ", ".join(flow(i) for i in v) + "]"
    if isinstance(v, dict):
        return "{" + ", ".join(f"{k}: {flow(x)}" for k, x in v.items()) + "}"
    return "null"


def write_md(r):
    st = ["patients", "pdx", "organoids", "cell_lines"]
    L = ["# Data sets kept by the survey (B4)\n",
         "Source: `survey/verified/*.tsv` (after B3), `steward/cells_per_timepoint.tsv`, `steward/seen_check.tsv`. Built by `scripts/kn_build_cards.py` (this file too); every row has a card in `cards/` (file name = row id with `_` for `-`), checked by `scripts/kn_validate_cards.R`. The table with all columns is `survey/DATASETS.tsv`. No paper and no real-data file was read for this step.\n",
         "## Counts by stream and V tier\n",
         "| Stream | V1 | V1-pending | V2 | V3 | Total |\n|---|---|---|---|---|---|"]
    for sname in st:
        c = Counter(x["v_tier"] for x in r if x["stream"] == sname)
        L.append(f"| {sname} | {c['V1']} | {c['V1-pending']} | {c['V2']} | {c['V3']} | {sum(c.values())} |")
    c = Counter(x["v_tier"] for x in r)
    L.append(f"| all | {c['V1']} | {c['V1-pending']} | {c['V2']} | {c['V3']} | {len(r)} |\n")
    L.append("Survey tier 1: %d rows, tier 2: %d rows. Seen by KARST (yes or unknown, counted as seen): %d rows; not seen: %d rows.\n" % (
        sum(x["tier"] == 1 for x in r), sum(x["tier"] == 2 for x in r), sum(x["seen_by_karst"] in ("yes", "unknown") for x in r), sum(x["seen_by_karst"] == "no" for x in r)))
    L.append("## V tier rules as applied\n")
    L.append("- V1: tier 1, unseen, open access, processed copy number (`integer_cn` or `binned_reads`), and at least 100 cells (after QC) at each of at least 2 time points.\n- V1-pending: as V1, but the cells per time point are `not_obtainable_without_data` (steward). The card carries `use_tier: V1-pending` (SCHEMA 2.2).\n- V2: tier 1, unseen, and controlled or not reported access, or no processed copy number in the sources read, or processed copy number unknown.\n- V3: tier 2, or seen (`yes`, `unknown`, steward `undetermined`), or tier 1 that misses V1 only on the 100-cell rule.\n- Labels (column `labels`, and the note of `use_tier` in the card): `results_read_by_survey`, `biased_sampling`, `pre_sequencing_culture`, `branching_passages`, `no_paper`, `cell_table_opened_by_steward`.\n")
    L.append("## V1 and V1-pending data sets\n")
    L.append("| Row | System | Tissue | Technology | Time points | Interval days | Interval passages | Cells per time point (min-max, median) | Access | Processed CN | V tier | Labels |\n|---|---|---|---|---|---|---|---|---|---|---|---|")
    for x in r:
        if x["v_tier"] in ("V1", "V1-pending"):
            L.append("| " + " | ".join(str(x[k]) for k in ("row_id", "system", "tissue", "technology", "n_timepoints", "interval_days", "interval_passages", "cells_per_timepoint_qc", "access", "processed_cn", "v_tier")) + " | " + (x["labels"] or "-") + " |")
    L.append("\nV1: pdx-005 (SA501), pdx-006 (SA604) and pdx-007 (SA919). Their cells per time point are the steward's per-time-point counts (`steward/cells_per_timepoint.tsv`). For SA501 and SA604 these are row counts over identifier columns only of the per-cell table of Funnell 2022 Supplementary Table 2; Tao admitted such counts on 2026-12-05 (option C, RULES_Ver2), and the label `cell_table_opened_by_steward` stays as provenance. For SA919 the counts come from Table S5 of the iScience 2026 paper (RULES_Ver2 5.1). Their fields are `b3: derived`. patients-002 and patients-004 are unseen, open and have processed copy number, but their cells per time point cannot be obtained without opening data; their cards hold `not_reported` for cells and use_tier V1-pending.\n")
    L.append("## Notes\n- Unseen tier-1 rows that miss only the 100-cell rule are V3 (pdx-008, cell_lines-007, cell_lines-008: before-QC counts under 100).\n- Cells: where the sheet gives a total, the card holds total divided, rounded (basis `total_divided`). For patients-010, -012, -028, -050 and pdx-027 to -029 the divisor is the number of samples the sheet states, not `n_timepoints`; the card note says so.\n- Fields B3 did not check (status absent_checked or absent_unchecked) carry `b3: absent_checked` (B3 searched, nothing found) or `absent_unchecked` (B3 did not search) with the value `not_reported`, as SCHEMA 2.3 defines.\n")
    open("survey/DATASETS.md", "w").write("\n".join(L))


def main():
    rows, cells, seen = load()
    table, report = [], []
    for row in rows:
        card, v, label, log, seen_v, tp = build(row, cells, seen)
        sanitise(card, row.id, row.d["stream"])
        ds = card["data_sets"][0]
        with open(f"cards/{card['card_id']}.yml", "w") as fh:
            fh.write("# Card built by scripts/kn_build_cards.py from the verified survey sheet and the steward tables.\n")
            fh.write("\n".join(emit(card)) + "\n")
        def rv(f):
            x = ds[f]["value"]
            if isinstance(x, dict):
                return f"{x['min']}-{x['max']} (median {x['median']})"
            return x
        table.append({
            "row_id": row.id, "system": ds["system"]["value"], "tissue": ds["tissue"]["value"],
            "technology": ds["technology"]["value"], "tier": ds["tier"]["value"], "n_timepoints": ds["n_timepoints"]["value"],
            "interval_days": rv("interval_days"), "interval_passages": rv("interval_passages"),
            "cells_per_timepoint_qc": rv("cells_per_timepoint_qc"), "cells_basis": ds["cells_per_timepoint_qc"].get("basis") if isinstance(ds["cells_per_timepoint_qc"]["value"], dict) else "",
            "cells_qc": ds["cells_per_timepoint_qc"].get("qc") if isinstance(ds["cells_per_timepoint_qc"]["value"], dict) else "",
            "access": ds["access"]["value"], "processed_cn": row.d["has_processed_cn_matrix"].strip(),
            "seen_by_karst": seen_v, "v_tier": v, "stream": row.d["stream"], "labels": label,
            "card": f"cards/{card['card_id']}.yml",
        })
        for l in log:
            report.append(f"{row.id}: {l}")
    cols = list(table[0].keys())
    with open("survey/DATASETS.tsv", "w") as fh:
        fh.write("\t".join(cols) + "\n")
        for t in table:
            fh.write("\t".join(str(t[c]) for c in cols) + "\n")
    write_md(table)
    report.append("B4-11 removed (by kind): " + ", ".join(f"{k} {v}" for k, v in sorted(REMOVED.items())))
    with open("survey/b4_build_report.txt", "w") as fh:
        fh.write("\n".join(report) + "\n")
    print(len(table), "cards")
    print(Counter(t["v_tier"] for t in table))
    print(Counter((t["stream"], t["v_tier"]) for t in table))


if __name__ == "__main__":
    main()
