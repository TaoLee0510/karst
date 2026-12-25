"""Describe the shape of a downloaded Bollen et al. bin-level copy-number table (data only).

Usage: python3 -I cn_table_shape.py <file.csv>
Prints separator, number of cell/sample columns, chromosomes present, bins per chromosome,
and the set of distinct copy-number values. No statistics on cells are computed.
"""
import collections
import sys


def main():
    path = sys.argv[1]
    with open(path, encoding="utf-8") as fh:
        header = fh.readline().rstrip("\n")
        sep = ";" if header.count(";") > header.count(",") else ","
        cols = header.split(sep)
        bins = collections.Counter()
        values = collections.Counter()
        for line in fh:
            parts = line.rstrip("\n").split(sep)
            bins[parts[0]] += 1
            values.update(parts[3:])
    print("separator:", repr(sep))
    print("first three columns:", cols[:3])
    print("sample columns:", len(cols) - 3)
    order = sorted(bins, key=lambda c: (not c.isdigit(), int(c) if c.isdigit() else 0, c))
    print("chromosomes:", ",".join(order))
    print("bins per chromosome:", {c: bins[c] for c in order})
    print("distinct copy-number values:", sorted(values, key=lambda v: (len(v), v))[:40])
    suffix = collections.Counter()
    for c in cols[3:]:
        p = c.split(".")
        if len(p) > 2 and p[1].isdigit():
            suffix[p[1]] += 1
    if suffix:
        print("second-field suffix counts (photoconverted naming):", dict(suffix))


if __name__ == "__main__":
    main()
