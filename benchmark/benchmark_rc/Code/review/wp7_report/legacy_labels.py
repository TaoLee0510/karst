#!/usr/bin/env python3
"""Create Ver8 copies of the archived figures that need time-point labels."""

import csv
from collections import defaultdict
import re
import shutil
import struct
import subprocess
import tarfile
import tempfile
from hashlib import sha256
from itertools import groupby
from pathlib import Path

from pypdf import PdfReader, PdfWriter
from pypdf.generic import ArrayObject, ByteStringObject, ContentStream, DictionaryObject, FloatObject, NameObject
from reportlab.pdfbase.pdfmetrics import stringWidth

from build import ARCHIVE, OMITTED, PANEL_LEDGER, ROUND, VER7, read_tsv, sha

PATTERN = re.compile(r"\bsamples?\b", re.IGNORECASE)
FIGURES = (
    "data/salehi_sampling", "data/simulator_timeline", "paper/fig1g_beat_baseline",
    "paper/fig1g_beat_baseline_ends", "paper/fig2b_cv_by_length", "paper/supp2a_accuracy",
    "paper/supp2c_example", "paper/supp2de_example", "paper/supp3_misseg_pearson",
    "paper/supp5a_angle", "paper/supp5b_beat_baseline_cvneg", "paper/supp5b_beat_baseline_cvpos",
)


def time_point(match):
    word = match[0]
    return ("Time" if word[0].isupper() else "time") + (" points" if word.lower() == "samples" else " point")


def updated_labels(text, methods):
    text = PATTERN.sub(time_point, text)
    text = re.sub(r"\bSparse ABM simulator\b", "KARST's ABM simulator", text, flags=re.IGNORECASE)
    if "alfak-main (alfakR 4ad82b0" in methods:
        text = re.sub(r"\bpublished alfak(?![\w-])", "published alfak-main", text, flags=re.IGNORECASE)
    if "alfak-dev (alfakR f93b2d2" in methods:
        text = re.sub(r"\balfak (?:dev2|dev)\b", "alfak-dev", text, flags=re.IGNORECASE)
        text = re.sub(r"\balfak(?![\w'-])", "alfak-dev", text, flags=re.IGNORECASE)
    return text


def pdf_text(path):
    return subprocess.run(["pdftotext", "-layout", str(path), "-"], check=True, capture_output=True, text=True).stdout


def rewrite_show(parts, fonts, font_operands, scale, methods):
    result = []
    changed = 0
    font = fonts[font_operands[0]]
    ansi = font.get("/Encoding") == "/WinAnsiEncoding"

    # Cairo can put widely separated legend entries in one text operation.
    for _, run in groupby(parts, lambda part: not isinstance(part, (str, bytes)) and abs(part) >= 500):
        run = list(run)
        strings = [part for part in run if isinstance(part, (str, bytes))]
        if ansi:
            old = "".join((part.original_bytes if isinstance(part, str) else bytes(part)).decode("cp1252", errors="replace")
                          for part in strings)
        else:
            old = "".join(part for part in strings if isinstance(part, str))
        new = updated_labels(old, methods)
        if new == old:
            result.append(([ArrayObject(run)], b"TJ"))
            continue
        if not ansi:
            raise ValueError(f"unexpected font for {old!r}")
        first, widths = int(font["/FirstChar"]), font["/Widths"]
        def advance(text):
            glyphs = [code - first for code in text.encode("cp1252")]
            if all(0 <= i < len(widths) and widths[i] > 0 for i in glyphs):
                return sum(widths[i] for i in glyphs)
            return None
        old_width = advance(old)
        if old_width is None:
            raise ValueError(f"could not measure {old!r}")
        old_width -= sum(part for part in run if not isinstance(part, (str, bytes)))
        new_width = advance(new)
        fallback = new_width is None
        if fallback:
            names = {"Helvetica", "Helvetica-Bold", "Helvetica-Oblique", "Helvetica-BoldOblique"}
            face = str(font["/BaseFont"]).split("+")[-1]
            if face not in names:
                face = "Helvetica"
            key = NameObject("/Ver8" + face.replace("-", ""))
            if key not in fonts:
                fonts[key] = DictionaryObject({
                    NameObject("/Type"): NameObject("/Font"), NameObject("/Subtype"): NameObject("/Type1"),
                    NameObject("/BaseFont"): NameObject("/" + face),
                    NameObject("/Encoding"): NameObject("/WinAnsiEncoding"),
                })
            result.append(([key, font_operands[1]], b"Tf"))
            new_width = stringWidth(new, face, 1000)
        new_scale = float(scale) * old_width / new_width
        result.extend([([FloatObject(new_scale)], b"Tz"),
                       ([ByteStringObject(new.encode("cp1252"))], b"Tj"), ([FloatObject(scale)], b"Tz")])
        if fallback:
            result.append((font_operands, b"Tf"))
        changed += 1
    return result, changed


def rewrite_pdf(source, target, methods):
    reader = PdfReader(source)
    writer = PdfWriter(clone_from=reader)
    changed = 0
    for page in writer.pages:
        fonts = page["/Resources"]["/Font"]
        content = ContentStream(page.get_contents(), writer)
        rendered = []
        scale = 100
        font_operands = None
        for operands, operator in content.operations:
            if operator == b"Tf":
                font_operands = operands
            elif operator == b"Tz":
                scale = operands[0]
            if operator in {b"TJ", b"Tj"}:
                parts = operands[0] if operator == b"TJ" else operands
                new, count = rewrite_show(parts, fonts, font_operands, scale, methods)
                if count:
                    rendered.extend(new)
                    changed += count
                    continue
            rendered.append((operands, operator))
        content.operations = rendered
        page.replace_contents(content)
    if not changed:
        raise ValueError(f"no legacy terms rewritten in {source}")
    with target.open("wb") as file:
        writer.write(file)
    expected = updated_labels(pdf_text(source), methods).split()
    actual = pdf_text(target).split()
    if actual != expected:
        first = next((i for i, (old, new) in enumerate(zip(expected, actual)) if old != new), min(len(expected), len(actual)))
        raise ValueError(f"{target.name}: expected {expected[first:first + 5]}, got {actual[first:first + 5]}")
    return changed


def main():
    archive = VER7 / ARCHIVE
    if sha(archive) != (VER7 / (ARCHIVE + ".sha256")).read_text().split()[0]:
        raise ValueError("archived Ver7 checksum differs")
    out = ROUND / "figures" / "wp7" / "legacy_labels"
    ledger = ROUND / "tables" / "wp7" / "legacy_label_copies.tsv"
    rows = []
    methods = defaultdict(set)
    for row in read_tsv(PANEL_LEDGER):
        match = re.search(r"figures/([\w./-]+)\.(?:png|pdf)\b", row["figure_or_table_file"])
        if match and row["panel_id"] not in OMITTED:
            methods[match[1]].add(row["methods"])
    with tempfile.TemporaryDirectory(prefix="legacy_labels_", dir=ROUND / "work") as temp, tarfile.open(archive) as tar:
        tmp = Path(temp)
        names = [m.name[len("figures/"):-4] for m in tar.getmembers()
                 if m.isfile() and m.name.startswith("figures/") and m.name.endswith(".pdf")]
        for name in names:
            original = tmp / "source.pdf"
            original.write_bytes(tar.extractfile(f"figures/{name}.pdf").read())
            figure_methods = " ".join(sorted(methods[name]))
            old = pdf_text(original)
            if old == updated_labels(old, figure_methods):
                continue
            final = tmp / name
            final.parent.mkdir(parents=True, exist_ok=True)
            pdf, png = final.with_suffix(".pdf"), final.with_suffix(".png")
            count = rewrite_pdf(original, pdf, figure_methods)
            base_png = tar.extractfile(f"figures/{name}.png").read()
            width, height = struct.unpack(">II", base_png[16:24])
            subprocess.run(["pdftoppm", "-png", "-singlefile", "-scale-to-x", str(width),
                            "-scale-to-y", str(height), str(pdf), str(final)], check=True)
            rows.append(dict(figure=name, replacements=count, original_pdf_sha256=sha(original),
                             original_png_sha256=sha256(base_png).hexdigest(),
                             ver8_pdf_sha256=sha(pdf), ver8_png_sha256=sha(png)))
        if not set(FIGURES) <= {row["figure"] for row in rows}:
            raise ValueError("missing legacy time-point figure copies")
        shutil.copytree(tmp, out, dirs_exist_ok=True, ignore=shutil.ignore_patterns("source.pdf"))
    ledger.parent.mkdir(parents=True, exist_ok=True)
    with ledger.open("w", newline="") as f:
        writer = csv.DictWriter(f, list(rows[0]), delimiter="\t")
        writer.writeheader()
        writer.writerows(rows)
    print(f"Verified terminology in {len(rows)} legacy figure copies")


if __name__ == "__main__":
    main()
