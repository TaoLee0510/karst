#!/bin/bash
# C2: copy the review round's simulator code into landscape/code/ and record
# source path and SHA-256 of each copied file in ORIGINS.tsv. Never edits the originals.
# Files marked "modified" in ORIGINS.tsv are edited afterwards by C2; their sha256_at_copy is the original's.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC=/Users/4482173/Documents/GitHub/karst/benchmark/benchmark_rc/Code
OUT="$HERE/ORIGINS.tsv"
printf 'path\torigin\tsha256_at_copy\n' > "$OUT"
copy() { # relative path under Code
  local rel="$1" dest="$2"
  mkdir -p "$HERE/$(dirname "$dest")"
  cp "$SRC/$rel" "$HERE/$dest"
  printf '%s\tbenchmark/benchmark_rc/Code/%s\t%s\n' "$dest" "$rel" "$(shasum -a 256 "$SRC/$rel" | cut -d' ' -f1)" >> "$OUT"
}
for f in landscape.h landscape.R landscape_eval.cpp; do copy review/sim/landscape/$f sim/landscape/$f; done
copy review/sim/abm_karst/abm.cpp sim/abm_karst/abm.cpp
copy review/sim/abm_alfak/extensions.patch sim/abm_alfak/extensions.patch
for f in sim_api.R build_rvsim.R 20_trajectory.R 30_datasets.R README.md; do copy review/sim/$f sim/$f; done
( cd "$SRC/expansion/families" && find . -type f | sort ) | while read -r f; do copy "expansion/families/${f#./}" "expansion/families/${f#./}"; done
