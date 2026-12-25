"""List printable strings inside a downloaded .RData file without loading it in R.

R's own deserializer is not used: the file is treated as bytes only
(decompressed if gzip/bzip2/xz), and runs of printable characters are printed.
This shows object, column and level names so that a table location can be cited.

Usage: python3 -I rdata_strings.py <file.RData> [min_len]
"""
import bz2
import gzip
import lzma
import re
import sys


def raw_bytes(path):
    with open(path, "rb") as fh:
        data = fh.read()
    if data[:2] == b"\x1f\x8b":
        return gzip.decompress(data)
    if data[:3] == b"BZh":
        return bz2.decompress(data)
    if data[:6] == b"\xfd7zXZ\x00":
        return lzma.decompress(data)
    return data


def main():
    path = sys.argv[1]
    n = int(sys.argv[2]) if len(sys.argv) > 2 else 3
    data = raw_bytes(path)
    print("header:", data[:5])
    seen = []
    for m in re.finditer(rb"[\x20-\x7e]{%d,}" % n, data):
        s = m.group(0).decode("ascii")
        if s not in seen:
            seen.append(s)
    for s in seen:
        print(s)


if __name__ == "__main__":
    main()
