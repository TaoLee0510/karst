"""Describe data frames in a downloaded .RData without R (data only).

A minimal reader for R's XDR serialization (format version 2/3) written for
inventory: it reports, for every data.frame-like list, the column names, the
number of rows and, for factor or character columns, the number of rows per
level. Numeric values are never printed, so tables reserved for confirmation
can be checked for availability without reading their effects.

Closures, environments, promises and bytecode are not interpreted; if one is
met the reader stops with an error rather than guessing.

Usage: python3 -I rdata_frames.py <file.RData>
"""
import bz2
import collections
import gzip
import lzma
import struct
import sys

NILVALUE, REFSXP, GLOBALENV, EMPTYENV, BASEENV, MISSINGARG, BASENAMESPACE = 254, 255, 253, 242, 241, 251, 247


class Reader:
    def __init__(self, data):
        self.d = data
        self.i = 0
        self.refs = []

    def int(self):
        v = struct.unpack(">i", self.d[self.i:self.i + 4])[0]
        self.i += 4
        return v

    def raw(self, n):
        b = self.d[self.i:self.i + n]
        self.i += n
        return b

    def item(self):
        flags = self.int()
        typ = flags & 0xFF
        has_attr = bool(flags & (1 << 9))
        has_tag = bool(flags & (1 << 10))
        if typ in (NILVALUE, GLOBALENV, EMPTYENV, BASEENV, MISSINGARG, BASENAMESPACE):
            return None
        if typ == REFSXP:
            idx = flags >> 8
            if idx == 0:
                idx = self.int()
            return self.refs[idx - 1]
        if typ == 1:  # SYMSXP
            name = self.item()
            self.refs.append(("sym", name))
            return ("sym", name)
        if typ in (2, 6):  # LISTSXP, LANGSXP
            attr = self.item() if has_attr else None
            tag = self.item() if has_tag else None
            car = self.item()
            cdr = self.item()
            node = ("list", tag[1] if tag else None, car, cdr, attr)
            return node
        if typ == 9:  # CHARSXP
            n = self.int()
            return None if n == -1 else self.raw(n).decode("utf-8", "replace")
        if typ in (10, 13):  # LGLSXP, INTSXP
            n = self.int()
            vals = list(struct.unpack(">%di" % n, self.raw(4 * n)))
            return self.wrap(("int", vals), has_attr)
        if typ == 14:  # REALSXP
            n = self.int()
            self.raw(8 * n)
            return self.wrap(("real", n), has_attr)
        if typ == 16:  # STRSXP
            n = self.int()
            vals = [self.item() for _ in range(n)]
            return self.wrap(("str", vals), has_attr)
        if typ == 19:  # VECSXP
            n = self.int()
            vals = [self.item() for _ in range(n)]
            return self.wrap(("vec", vals), has_attr)
        if typ == 22:  # EXTPTRSXP (e.g. data.table self reference): structure only
            ref = ("extptr", None)
            self.refs.append(ref)
            self.item()
            self.item()
            return self.wrap(ref, has_attr)
        if typ == 25:  # S4SXP: slots are attributes
            return self.wrap(("s4", None), has_attr)
        if typ == 23:  # WEAKREFSXP
            ref = ("weakref", None)
            self.refs.append(ref)
            return self.wrap(ref, has_attr)
        raise ValueError("unsupported SEXP type %d at byte %d" % (typ, self.i))

    def wrap(self, obj, has_attr):
        attrs = {}
        if has_attr:
            node = self.item()
            while node and node[0] == "list":
                attrs[node[1]] = node[2]
                node = node[3]
        return (obj, attrs)


def describe(name, obj):
    body, attrs = obj
    cls = attrs.get("class")
    cls = cls[0][1] if cls else []
    if body[0] != "vec" or "data.frame" not in cls:
        print("object", name, "kind", body[0], "class", cls)
        return
    cols = attrs["names"][0][1]
    rn = attrs.get("row.names")
    nrow = None
    if rn and rn[0][0] == "int" and len(rn[0][1]) == 2 and rn[0][1][0] == -2147483648:
        nrow = abs(rn[0][1][1])
    elif rn:
        nrow = len(rn[0][1]) if rn[0][0] in ("int", "str") else rn[0][1]
    print("data.frame", name, "rows", nrow, "columns", cols)
    for cname, col in zip(cols, body[1]):
        cbody, cattrs = col
        if "levels" in cattrs:
            levels = cattrs["levels"][0][1]
            counts = collections.Counter(cbody[1])
            print("   factor", cname, {levels[k - 1] if k > 0 else "NA": v for k, v in sorted(counts.items())})
        elif cbody[0] == "str":
            print("   character", cname, dict(collections.Counter(cbody[1])))
        else:
            print("   ", cbody[0], cname, "(values not printed)")


def main():
    with open(sys.argv[1], "rb") as fh:
        data = fh.read()
    for magic, fn in ((b"\x1f\x8b", gzip.decompress), (b"BZh", bz2.decompress), (b"\xfd7zXZ\x00", lzma.decompress)):
        if data.startswith(magic):
            data = fn(data)
            break
    if not data.startswith(b"RDX"):
        sys.exit("not an RDX file")
    data = data[5:]
    if not data.startswith(b"X\n"):
        sys.exit("not XDR format")
    r = Reader(data[2:])
    version = r.int()
    r.int()
    r.int()
    if version == 3:
        n = r.int()
        r.raw(n)
    node = r.item()
    while node and node[0] == "list":
        describe(node[1], node[2])
        node = node[3]


if __name__ == "__main__":
    main()
