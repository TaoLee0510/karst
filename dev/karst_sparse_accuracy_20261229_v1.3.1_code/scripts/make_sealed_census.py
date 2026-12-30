#!/usr/bin/env python3
"""make_sealed_census.py -- writes config/SEALED_census.tsv: the register of sealed real-data roots of KARST-next, unchanged, plus one exception row for each of ten
simulation code files (Tao, 2026-12-29: "A"). Only the `census` command uses this copy (R/boot.R checks it); every other process uses the original list.
The rest of the folders these files lie in stays sealed. Opens nothing but the original list."""
import os, sys
code = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); root = os.path.dirname(os.path.dirname(code))
FILES = ["dev/R/families.R", "dev/R/r10_wgd.R", "dev/phase0/d1_families.R", "benchmark/paper/R/abm.R", "benchmark/paper/R/config.R"] + [
    "validation/sparse_joint/%s/setup.R" % d for d in ("short_interval", "lattice_residual", "multi_timepoint", "patient_regrowth", "cloud_level")]
src = open(os.path.join(root, "dev/karst_next_20261205_1433/isolation/SEALED.tsv"), encoding="utf-8").read()
if not src.endswith("\n"): sys.exit("the original list does not end with a line break")
n = len(src.split("\n", 1)[0].split("\t"))
rows = [[root + "/" + f, "mac", "simulation code inside a sealed folder", "allowed_simulation", "not real data", "Tao, 2026-12-29, answer A", "yes", "this one file, for the landscape register only"] for f in FILES]
if any(len(r) != n for r in rows) or len(rows) != 10: sys.exit("wrong shape")
open(os.path.join(code, "config", "SEALED_census.tsv"), "w", encoding="utf-8").write(src + "".join("\t".join(r) + "\n" for r in rows))
print("original rows kept, exceptions added:", len(rows))
