"""Read a downloaded .xlsx with the standard library only (data only).

Usage:
  python3 -I xlsx_peek.py sheets <file.xlsx>
  python3 -I xlsx_peek.py rows <file.xlsx> <sheet name or index> [first_row] [last_row]
  python3 -I xlsx_peek.py count <file.xlsx> <sheet> <col letter> <value>   # rows whose cell equals value
Prints cell values tab-separated, one spreadsheet row per line, with the row number first.
"""
import re
import sys
import zipfile
import xml.etree.ElementTree as ET

NS = {"m": "http://schemas.openxmlformats.org/spreadsheetml/2006/main",
      "r": "http://schemas.openxmlformats.org/officeDocument/2006/relationships",
      "pr": "http://schemas.openxmlformats.org/package/2006/relationships"}


def shared_strings(z):
    if "xl/sharedStrings.xml" not in z.namelist():
        return []
    root = ET.fromstring(z.read("xl/sharedStrings.xml"))
    out = []
    for si in root.findall("m:si", NS):
        out.append("".join(t.text or "" for t in si.iter("{%s}t" % NS["m"])))
    return out


def sheet_map(z):
    wb = ET.fromstring(z.read("xl/workbook.xml"))
    rels = ET.fromstring(z.read("xl/_rels/workbook.xml.rels"))
    target = {r.attrib["Id"]: r.attrib["Target"] for r in rels.findall("pr:Relationship", NS)}
    out = []
    for s in wb.find("m:sheets", NS).findall("m:sheet", NS):
        rid = s.attrib["{%s}id" % NS["r"]]
        t = target[rid].lstrip("/")
        if not t.startswith("xl/"):
            t = "xl/" + t
        out.append((s.attrib["name"], t))
    return out


def col_index(ref):
    letters = re.match(r"[A-Z]+", ref).group(0)
    n = 0
    for ch in letters:
        n = n * 26 + (ord(ch) - 64)
    return n - 1


def read_rows(z, path, sst):
    root = ET.fromstring(z.read(path))
    data = root.find("m:sheetData", NS)
    for row in data.findall("m:row", NS):
        r = int(row.attrib["r"])
        cells = {}
        for c in row.findall("m:c", NS):
            t = c.attrib.get("t")
            v = c.find("m:v", NS)
            if t == "s" and v is not None:
                val = sst[int(v.text)]
            elif t == "inlineStr":
                val = "".join(x.text or "" for x in c.iter("{%s}t" % NS["m"]))
            else:
                val = v.text if v is not None else ""
            cells[col_index(c.attrib["r"])] = val
        if cells:
            width = max(cells) + 1
            yield r, [cells.get(i, "") for i in range(width)]


def main():
    mode, path = sys.argv[1], sys.argv[2]
    with zipfile.ZipFile(path) as z:
        sst = shared_strings(z)
        sheets = sheet_map(z)
        if mode == "sheets":
            for i, (name, p) in enumerate(sheets):
                n = 0
                width = 0
                for _, cells in read_rows(z, p, sst):
                    n += 1
                    width = max(width, len(cells))
                print(i, name, "rows=%d maxcols=%d" % (n, width))
            return
        key = sys.argv[3]
        sel = [p for i, (name, p) in enumerate(sheets) if name == key or str(i) == key]
        if not sel:
            sys.exit("no such sheet")
        if mode == "rows":
            lo = int(sys.argv[4]) if len(sys.argv) > 4 else 1
            hi = int(sys.argv[5]) if len(sys.argv) > 5 else 10 ** 9
            for r, cells in read_rows(z, sel[0], sst):
                if lo <= r <= hi:
                    print(r, "\t".join(x.replace("\t", " ").replace("\n", " ")[:120] for x in cells), sep="\t")
        elif mode == "count":
            col, value = col_index(sys.argv[4]), sys.argv[5]
            n = sum(1 for _, cells in read_rows(z, sel[0], sst) if len(cells) > col and cells[col] == value)
            print(n)


if __name__ == "__main__":
    main()
