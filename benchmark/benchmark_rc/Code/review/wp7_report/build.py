#!/usr/bin/env python3
"""Assemble Ver8 in the review round using the archived Ver7 source files."""

# benchmark_rc: this builder assembles Ver8 from the archived Ver7 sources,
# i.e. results that benchmark_rc discards. It must not run here; Ver9 is
# built from benchmark_rc results only (Code/report).
import sys as _sys
_sys.exit("wp7_report is not used in benchmark_rc: Ver9 is built by Code/report from benchmark_rc results")

import argparse
import csv
import hashlib
import html
import os
import re
import shutil
import subprocess
import tarfile
import tempfile
from collections import defaultdict
from pathlib import Path

from panels import PAGES

ROUND = Path(__file__).resolve().parents[1]
REPO = ROUND.parents[1]
VER7 = ROUND / "archive" / "Ver7"
ARCHIVE = "karst_comparison_Ver7_sources.tar.gz"
PANEL_LEDGER = ROUND / "ledger" / "panel_ledger_ver7.tsv"
LEGACY_LABEL_LEDGER = ROUND / "tables" / "wp7" / "legacy_label_copies.tsv"
OMITTED = {
    "ver7__80_why_behind__e4_b4_lines",
    "ver7__80_why_behind__e4_b4_best_rate_table",
    "ver7__80_why_behind__e6_b6_estimates_table",
}


def sha(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def read_tsv(path):
    with path.open(newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f, delimiter="\t"))


def shorten(value, limit=210):
    return value if len(value) <= limit else value[:limit].rsplit(" ", 1)[0] + "…"


def text_label(value):
    value = value.replace("Sparse ABM simulator", "KARST's ABM simulator")
    value = re.sub(r"\balfak (?:dev2|dev)\b", "alfak-dev", value)
    value = re.sub(r"\balfak's (?!ABM)", "alfak-dev's ", value)
    value = re.sub(r"\balfak(?![-']|R|[\w])", "alfak-dev", value)
    value = re.sub(r"\bsamples? of (?=(?:one-step|karyotypes|one-copy))", "draw of ", value)
    value = re.sub(r"\b([Ss])amples\b", lambda m: "Time points" if m[1] == "S" else "time points", value)
    value = re.sub(r"\b([Ss])ample\b", lambda m: "Time point" if m[1] == "S" else "time point", value)
    return value


def wording(source, name):
    if name == "80_why_behind.html":
        source = re.sub(r'<section id="rate-lines"[^>]*>.*?</section>', "", source, flags=re.S)
        source = re.sub(r"<h3>Every attempt to estimate.*?<!--TABLE:rate/b6_estimates-->", "", source, flags=re.S)
        source = re.sub(r"<li><b>Estimates table\..*?</li>", "", source, flags=re.S)
        source = source.replace("and the attempts to read the rate from the data", "")
        source = source.replace(", and no attempt could set the rate from the data", "")
        source = re.sub(r"Then every attempt of the past studies to estimate.*?</p>", "</p>", source)
        source = source.replace("A higher rate narrows the gap on Salehi, so why not raise the default? This page measures the price where the truth is known, and asks whether the rate can be read from the data.",
                                "How does an assumed rate above the known simulated rate change landscape recovery?")
        source = re.sub(r"<li><b>None of the \{\{r_b6_attempts\}\}.*?</li>", "", source, flags=re.S)
        source = source.replace("and can the rate be read from the data?", "")
        source = source.replace("Price of a higher rate; reading the rate from the data", "Sensitivity to the assumed rate")
        source = source.replace("; {{r_b6_attempts}} estimation attempts", "")
        source = re.sub(r'(<section id="rate-[^"]+"[^>]*>.*?</h2>)',
                        r'\1<p><b>Rate principle.</b> Use independently supported rate information or report sensitivity.</p>',
                        source, flags=re.S)
    source = source.replace("href=\"#rate-lines\"", "href=\"#rate-harmonised\"")
    source = source.replace("they differ between methods", "KARST and alfak-dev share the list at a fixed input and minobs. The list can differ after CV selection and for alfak-main")
    source = source.replace("the true later population", "the later 1,000-cell record on the fitted support")
    source = source.replace("the true karyotype frequencies", "the frequencies in the stored 1,000-cell record on the fitted support")
    source = source.replace("the same inputs", "the paired inputs where stated")
    source = source.replace("every passage fitted", "every passage given")
    source = source.replace("Every time point is fitted", "Every time point is given")
    source = source.replace("scored at the next measured passage", "read at day 15 or 25 and compared with the next observed passage")
    source = re.sub(r"(<a href=\"#rate-landing\">)E8(</a>)", r"\1E7\2", source)
    pieces = re.split(r"(<[^>]*>)", source)
    for index, piece in enumerate(pieces):
        if index % 2:
            pieces[index] = re.sub(r'\b(data-title|data-part)="([^"]+)"',
                                   lambda m: f'{m[1]}="{text_label(m[2])}"', piece)
        else:
            pieces[index] = text_label(piece)
    return "".join(pieces)


def design_strip(row):
    detail = []
    for label, field in (("Task", "measure"), ("Design", "window"), ("Given", "timepoints_given"),
                         ("Fitted", "timepoints_fitted_per_method"), ("Horizon", "horizon"),
                         ("Scoring", "comparison")):
        value = row.get(field, "")
        if value and value not in {"NA", "NA (no fit)"}:
            detail.append(f"<b>{label}</b> {html.escape(shorten(text_label(value)))}")
    panel_id = html.escape(row["panel_id"])
    return f'<p class="design-strip" data-panel="{panel_id}"><a href="#prov-{panel_id}">Design</a> · ' + " · ".join(detail) + "</p>"


def locate_panel(source, row):
    path = row["figure_or_table_file"]
    anchored = re.search(r"/(figures|tables|flowcharts)/([\w./-]+?)\.(?:png|pdf|tsv)\b", path)
    if anchored:
        kind, name = anchored.groups()
        name = re.escape(name)
        if kind == "tables":
            marker = rf"<!--TABLE:{name}-->"
        elif kind == "flowcharts":
            marker = rf"<!--FLOWCHART:{name}:.*?</figure>"
        else:
            marker = rf'<figure[^>]*data-fig="{name}"[^>]*>.*?</figure>'
        found = re.search(marker, source, re.S)
        if not found:
            raise ValueError(f"{row['panel_id']}: cannot locate {path}")
        return found.end()
    anchor = re.search(r"\.html:(\d+)(?:-(\d+))?", path)
    if not anchor:
        raise ValueError(f"{row['panel_id']}: no inline source range")
    lines = source.splitlines(keepends=True)
    start = sum(map(len, lines[:int(anchor[1]) - 1]))
    end = sum(map(len, lines[:int(anchor[2] or anchor[1])]))
    if "table" in path:
        for match in re.finditer(r"<table\b.*?</table>", source, re.S):
            if match.start() < end and match.end() > start:
                return match.end()
    return end


def add_historical_panels(stage, rows):
    overview = stage / "tables" / "data" / "data_overview.tsv"
    overview.write_text(re.sub(r"\b(samples?)\b",
                               lambda m: "time points" if m[1] == "samples" else "time point",
                               overview.read_text()))
    by_section = defaultdict(list)
    for row in rows:
        by_section[Path(row["slide_file"]).name].append(row)
    for page in sorted((stage / "src" / "sections").glob("*.html")):
        source = page.read_text()
        additions = defaultdict(list)
        for row in by_section.pop(page.name, []):
            if row["panel_id"] not in OMITTED:
                additions[locate_panel(source, row)].append(design_strip(row))
        for end, strips in sorted(additions.items(), reverse=True):
            source = source[:end] + "\n" + "\n".join(strips) + "\n" + source[end:]
        if page.name == "80_why_behind.html":
            # The rate-selection page also contained a fit-completeness table.
            marker = "<!--TABLE:rate/b4_failures-->"
            keep = re.search(rf'{marker}\s*(<p class="design-strip".*?</p>)', source)
            if not keep:
                raise ValueError("missing historical Salehi fit completeness table")
            card = ('<section id="rate-fit-availability" class="slide" data-title="Salehi fit availability">\n'
                    '<h2>Fit availability across fixed rates</h2>\n'
                    '<p><b>Question.</b> How many fits were available at each preset rate and time-point design?</p>\n'
                    + marker + "\n" + keep[1] + "\n</section>\n")
            source = source.replace('<section id="rate-use"', card + '<section id="rate-use"', 1)
        page.write_text(wording(source, page.name))
    if by_section:
        raise ValueError(f"unknown historical sections: {list(by_section)}")


def stage_legacy_label_copies(stage, preview):
    if preview and not LEGACY_LABEL_LEDGER.is_file():
        return {}
    copies = {}
    root = ROUND / "figures" / "wp7" / "legacy_labels"
    for row in read_tsv(LEGACY_LABEL_LEDGER):
        for suffix in ("pdf", "png"):
            relative = f"{row['figure']}.{suffix}"
            source = root / relative
            target = stage / "figures" / relative
            if sha(target) != row[f"original_{suffix}_sha256"] or sha(source) != row[f"ver8_{suffix}_sha256"]:
                raise ValueError(f"legacy label copy failed verification: {relative}")
            shutil.copyfile(source, target)
            copies[f"figures/{relative}"] = source
    return copies


def render_stage(stage, output):
    build = stage / "code" / "build" / "build.js"
    source = build.read_text()
    old = "const REPORT = path.resolve(V11, '..');"
    if source.count(old) != 1:
        raise ValueError("Ver7 assembler has an unexpected layout")
    build.write_text(source.replace(old, "const REPORT = process.env.KARST_REPORT_DEPS;"))
    env = dict(os.environ, BUILD_OUT=str(output), KARST_REPORT_DEPS=str(REPO / "doc" / "report"))
    env.pop("BUILD_ONLY", None)
    subprocess.run(["node", str(build)], check=True, cwd=stage, env=env)


def display_table(source, columns, limit, filters):
    rows = read_tsv(source)
    if filters:
        rows = [row for row in rows if all(row[key] in values for key, values in filters.items())]
    if not rows:
        raise ValueError(f"report table has no rows: {source}")
    if not columns:
        columns = {key: key.replace("_", " ").capitalize() for key in rows[0]}
    if not columns.keys() <= rows[0].keys():
        raise ValueError(f"report columns absent from {source}: {columns.keys() - rows[0].keys()}")
    th = "".join(f"<th>{html.escape(label)}</th>" for label in columns.values())
    def show(value):
        value = {"karst": "KARST", "abm_karst": "KARST's ABM simulator",
                 "abm_alfak": "alfak's ABM simulator"}.get(value, value)
        value = text_label(value.replace("alfak_main", "alfak-main").replace("alfak_dev", "alfak-dev"))
        if re.fullmatch(r"-?\d+\.\d{4,}(?:e[+-]?\d+)?", value):
            value = f"{float(value):.4g}"
        return html.escape(value)
    tr = ["<tr>" + "".join(f"<td>{show(row[key])}</td>" for key in columns) + "</tr>" for row in rows[:limit]]
    shown = "" if len(rows) <= limit else f"<p>First {limit} of {len(rows)} rows. See the source table for every row.</p>"
    return '<div class="table-scroll"><table class="cmp"><thead><tr>' + th + "</tr></thead><tbody>" + "\n".join(tr) + "</tbody></table></div>" + shown


def add_new_pages(stage, historical, preview, label_copies):
    section_dir = stage / "src" / "sections"
    new_rows = []
    for page in PAGES:
        title, question, method, legend, findings = (html.escape(page[k]) for k in ("title", "question", "method", "legend", "findings"))
        section = [f'<section id="{page["id"]}" class="slide" data-part="Ver8 review" data-title="{title}">',
                   f"<h2>{title}</h2>", f'<p class="lede"><b>Question.</b> {question}</p>', f"<p><b>Method.</b> {method}</p>"]
        for panel in page["panels"]:
            original = ROUND / panel["path"]
            data_file = Path(str(original) + ".png") if panel["type"] == "figure" else original
            script = ROUND / panel["script"]
            for file in (script, ROUND / panel["table"]):
                if not file.is_file() and not preview:
                    raise FileNotFoundError(file)
            if not data_file.is_file():
                if not preview:
                    raise FileNotFoundError(data_file)
                section.append(f'<p><b>Pending in preview.</b> {html.escape(panel["caption"])}</p>')
                continue
            label = html.escape(panel["caption"])
            if panel["type"] == "figure":
                stem = original.name
                for extension in ("png", "pdf"):
                    folder = stage / "figures" / "review"
                    folder.mkdir(parents=True, exist_ok=True)
                    shutil.copyfile(f"{original}.{extension}", folder / f"{stem}.{extension}")
                script_copy = stage / "code" / "review" / script.name
                script_copy.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(script, script_copy)
                shutil.copystat(data_file, script_copy)
                (stage / "logs" / "figures" / f"review__{stem}.txt").write_text(f"code/review/{script.name}\n")
                section.append(f'<figure class="fig" data-fig="review/{stem}"><figcaption>{label}</figcaption></figure>')
            else:
                section.append(f"<h3>{label}</h3>" + display_table(original, panel.get("columns"),
                                                                    panel.get("limit", 14), panel.get("filters")))
            entry = dict(panel_id=f"ver8__{page['id']}__{panel['id']}", page_title=page["title"],
                         slide_file="wp7_report/panels.py", figure_or_table_file=str(data_file.relative_to(ROUND)),
                         measure=panel["measure"], window=panel.get("window", ""), timepoints_given=panel.get("given", ""),
                         timepoints_fitted_per_method=panel.get("fitted", ""), horizon=panel.get("horizon", ""),
                         comparison=panel.get("comparison", ""), script=panel["script"], methods=panel["methods"],
                         dataset=panel["dataset"], script_inputs=panel["table"], source_evidence=panel["table"])
            section.append(design_strip(entry))
            new_rows.append(entry)
        section.extend([f'<div class="howto"><h3>Legend</h3><p>{legend}</p></div>',
                        f'<div class="takeaway"><h3>Findings</h3><p>{findings}</p></div>', "</section>"])
        (section_dir / f"{page['order']}_{page['id']}.html").write_text("\n".join(section) + "\n")
    rows = historical + new_rows
    for row in rows:
        filename = re.match(r"^[^: (]+", row["figure_or_table_file"])[0]
        candidate = (REPO if row in historical else ROUND) / filename
        if row in historical:
            asset = re.search(r"figures/[\w./-]+\.(?:png|pdf)$", filename)
            if asset and asset[0] in label_copies:
                candidate = label_copies[asset[0]]
                row["ver8_label_copy"] = str(candidate.relative_to(REPO))
                row["label_copy_provenance"] = str(LEGACY_LABEL_LEDGER.relative_to(REPO))
        candidates = re.findall(r"(?:benchmark/|doc/|validation/)[\w./-]+\.(?:tsv|csv|json|rds|Rds)", row["script_inputs"])
        if row in historical:
            evidence = [REPO / name for name in dict.fromkeys(candidates)]
        else:
            evidence = [ROUND / row["script_inputs"]]
        row["panel_sha256"] = sha(candidate) if candidate.is_file() else ""
        row["input_sha256"] = "; ".join(f"{f.relative_to(REPO)} {sha(f)}" for f in evidence if f.is_file())
        row["archive_version"] = "Ver7 sources" if row in historical else "review_2026_12_tables_v1"
        row["report_disposition"] = "historical rate-selection material" if row["panel_id"] in OMITTED else "displayed"
    provenance = ['<section id="round-provenance" class="slide" data-title="Panel provenance"><h2>Panel provenance</h2>',
                  "<p>Builds used in this review are KARST 50e5889, alfak-dev (alfakR f93b2d2), and alfak-main (alfakR 4ad82b0). Historical rows retain the original fit and selection information.</p>"]
    visible = ("measure", "dataset", "methods", "settings", "window", "timepoints_given", "timepoints_fitted_per_method",
               "inclusion_note", "horizon", "karyotype_set_scored", "inputs_attempted_fitted_scored", "exclusions",
               "comparison", "replication_unit", "n_independent_units", "x_axis", "script", "script_inputs",
               "panel_sha256", "input_sha256", "archive_version", "report_disposition",
               "ver8_label_copy", "label_copy_provenance")
    for row in rows:
        panel_id = html.escape(row["panel_id"])
        text = "".join(f"<dt>{field.replace('_', ' ').capitalize()}</dt><dd>{html.escape(text_label(row[field]))}</dd>"
                       for field in visible if row.get(field) and row[field] != "NA")
        provenance.append(f'<details id="prov-{panel_id}"><summary>{panel_id}</summary><dl>{text}</dl></details>')
    provenance.append("</section>")
    (section_dir / "99_provenance.html").write_text("\n".join(provenance))
    return rows


def write_ledger(rows, out_dir):
    fields = list(dict.fromkeys(key for row in rows for key in row))
    with (out_dir / "panel_ledger.tsv").open("w", newline="") as f:
        writer = csv.DictWriter(f, fields, delimiter="\t")
        writer.writeheader()
        writer.writerows(rows)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--preview", action="store_true")
    args = parser.parse_args()
    archive = VER7 / ARCHIVE
    if sha(archive) != (VER7 / (ARCHIVE + ".sha256")).read_text().split()[0]:
        raise ValueError("archived Ver7 checksum differs")
    rows = read_tsv(PANEL_LEDGER)
    if len(rows) != len({r["panel_id"] for r in rows}) or not OMITTED <= {r["panel_id"] for r in rows}:
        raise ValueError("invalid historical panel ledger")
    out_dir = ROUND / ("work/report_preview" if args.preview else "archive/Ver8")
    out_dir.mkdir(parents=True, exist_ok=True)
    output = out_dir / "karst_comparison_Ver8.html"
    if not args.preview and output.with_suffix(".html.sha256").exists():
        raise ValueError("a delivered Ver8 is already recorded")
    with tempfile.TemporaryDirectory(prefix="ver8_", dir=ROUND / "work") as tmp:
        stage = Path(tmp)
        with tarfile.open(archive) as tar:
            tar.extractall(stage, filter="data")
        label_copies = stage_legacy_label_copies(stage, args.preview)
        add_historical_panels(stage, rows)
        rows = add_new_pages(stage, rows, args.preview, label_copies)
        head = stage / "src" / "skeleton_head.html"
        head.write_text(head.read_text().replace("Ver7", "Ver8"))
        style = stage / "src" / "style.css"
        with style.open("a") as f:
            f.write("\n.design-strip{margin:.55rem 0 1rem;padding:.45rem .7rem;border-left:3px solid #497589;font-size:.91rem;line-height:1.55;color:#263b46}\n")
        draft = stage / "karst_comparison_Ver8.html"
        render_stage(stage, draft)
        doc = draft.read_text()
        ids = set(re.findall(r'data-panel="([^"]+)"', doc))
        expected = {r["panel_id"] for r in rows} - OMITTED
        if ids != expected:
            raise ValueError(f"design strips are out of sync: missing {sorted(expected - ids)}, extra {sorted(ids - expected)}")
        shutil.copyfile(draft, output)
    write_ledger(rows, out_dir)
    print(f"Built {output} with {len(ids)} registered panels")


if __name__ == "__main__":
    main()
