#!/usr/bin/env bash
# Step 00: copy the working-tree code this run calls into snapshot/ and hash
# originals and copies (manifest/code_sha256.tsv). Run once, in the run folder:
#   bash scripts/s00_snapshot.sh
# Adapted from dev/two_timepoint_reliability_20261122_152133/scripts/s00_snapshot.sh.
set -euo pipefail
RUN="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$(cd "$RUN/../.." && pwd)"
OLD="$REPO/dev/p1_p2_20261121_2328"
TTR="$REPO/dev/two_timepoint_reliability_20261122_152133"
S="$RUN/snapshot"
[[ -z "$(ls -A "$S" 2>/dev/null)" ]] || { echo "snapshot/ is not empty; refusing" >&2; exit 1; }
cd "$REPO"
copy() { mkdir -p "$S/$(dirname "$2")"; cp -p "$1" "$S/$2"; }
# package source (no build products)
for f in DESCRIPTION NAMESPACE LICENSE LICENSE.md NEWS.md; do [[ -f "$f" ]] && copy "$f" "pkg/$f"; done
for f in R/*.R; do copy "$f" "pkg/$f"; done
for f in $(find src -type f ! -name '*.o' ! -name '*.so' ! -name '*.dll' | sort); do copy "$f" "pkg/$f"; done
for f in man/*.Rd; do copy "$f" "pkg/$f"; done
for f in $(find inst -type f 2>/dev/null | sort); do copy "$f" "pkg/$f"; done
# paper benchmark helpers (fit, salehi input, align list / ABM forecast)
for f in benchmark/paper/R/*.R; do copy "$f" "$f"; done
# own two-time-point benchmark: config, truth snapshots, landscape, generator
for f in benchmark/sparse_two_timepoint/*.R benchmark/sparse_two_timepoint/*.cpp; do copy "$f" "$f"; done
# dev helpers: NK family (P2 transfer protocol), dev ABMs
for f in dev/R/*.R; do copy "$f" "ref/dev_R/$(basename "$f")"; done
for f in dev/abm/*.cpp; do copy "$f" "ref/dev_abm/$(basename "$f")"; done
# earlier runs' scripts (read-only references; logic is copied into scripts/)
for f in "$OLD"/scripts/*.R; do copy "$f" "ref/old_p1p2/$(basename "$f")"; done
for f in "$TTR"/scripts/*.R "$TTR"/scripts/*.sh; do copy "$f" "ref/ttr/$(basename "$f")"; done
out="$RUN/manifest/code_sha256.tsv"
printf "original\tsnapshot\tsha256_original\tsha256_snapshot\tidentical\n" > "$out"
map_back() {
  local r="$1"
  case "$r" in
    pkg/*) echo "$REPO/${r#pkg/}" ;;
    benchmark/*) echo "$REPO/$r" ;;
    ref/dev_R/*) echo "$REPO/dev/R/${r#ref/dev_R/}" ;;
    ref/dev_abm/*) echo "$REPO/dev/abm/${r#ref/dev_abm/}" ;;
    ref/old_p1p2/*) echo "$OLD/scripts/${r#ref/old_p1p2/}" ;;
    ref/ttr/*) echo "$TTR/scripts/${r#ref/ttr/}" ;;
  esac
}
(cd "$S" && find . -type f | sed 's#^\./##' | sort) | while read -r r; do
  o="$(map_back "$r")"
  a="$(shasum -a 256 "$o" | cut -d' ' -f1)"; b="$(shasum -a 256 "$S/$r" | cut -d' ' -f1)"
  printf "%s\t%s\t%s\t%s\t%s\n" "$o" "snapshot/$r" "$a" "$b" "$([ "$a" = "$b" ] && echo TRUE || echo FALSE)" >> "$out"
done
chmod -R a-w "$S"
echo "files: $(($(wc -l < "$out") - 1)); not identical: $(awk -F'\t' 'NR>1 && $5!="TRUE"' "$out" | wc -l)"
