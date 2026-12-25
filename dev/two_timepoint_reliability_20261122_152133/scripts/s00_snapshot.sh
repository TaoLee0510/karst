#!/usr/bin/env bash
# Step 00: copy the code this run calls into snapshot/ and hash originals and copies.
#   bash scripts/s00_snapshot.sh        (run in the run folder)
set -euo pipefail
RUN="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$(cd "$RUN/../.." && pwd)"
OLD="$REPO/dev/p1_p2_20261121_2328"
S="$RUN/snapshot"
cd "$REPO"
copy() { # copy() SRC DEST_REL
  mkdir -p "$S/$(dirname "$2")"; cp -p "$1" "$S/$2"
}
# package source (no build products)
for f in DESCRIPTION NAMESPACE LICENSE NEWS.md; do copy "$f" "pkg/$f"; done
for f in R/*.R; do copy "$f" "pkg/$f"; done
for f in $(find src -type f ! -name '*.o' ! -name '*.so' ! -name '*.dll' | sort); do copy "$f" "pkg/$f"; done
for f in man/*.Rd; do copy "$f" "pkg/$f"; done
# benchmark helpers and the simulator used by P2 designs
for f in benchmark/paper/R/*.R; do copy "$f" "benchmark/paper/R/$(basename "$f")"; done
for f in benchmark/sparse_two_timepoint/*.R benchmark/sparse_two_timepoint/*.cpp; do copy "$f" "benchmark/sparse_two_timepoint/$(basename "$f")"; done
# historical multi-time-point study (behaviour reference only)
for f in validation/sparse_joint/salehi_horizon/*.R; do copy "$f" "ref/salehi_horizon/$(basename "$f")"; done
# OLD run scripts (behaviour reference and reused helpers)
for f in "$OLD"/scripts/*.R; do copy "$f" "ref/old_p1p2/$(basename "$f")"; done
# NK / family generators for the P2 transfer design
for f in dev/R/families.R dev/R/common.R; do copy "$f" "ref/dev_R/$(basename "$f")"; done
for f in dev/abm/*.cpp; do copy "$f" "ref/dev_abm/$(basename "$f")"; done
# hashes: original path, copy path, sha256 of each, identical flag
out="$RUN/manifest/code_sha256.tsv"
printf "original\tsnapshot\tsha256_original\tsha256_snapshot\tidentical\n" > "$out"
map_back() { # snapshot relative path -> original absolute path
  local r="$1"
  case "$r" in
    pkg/*) echo "$REPO/${r#pkg/}" ;;
    benchmark/*) echo "$REPO/$r" ;;
    ref/salehi_horizon/*) echo "$REPO/validation/sparse_joint/salehi_horizon/${r#ref/salehi_horizon/}" ;;
    ref/old_p1p2/*) echo "$OLD/scripts/${r#ref/old_p1p2/}" ;;
    ref/dev_R/*) echo "$REPO/dev/R/${r#ref/dev_R/}" ;;
    ref/dev_abm/*) echo "$REPO/dev/abm/${r#ref/dev_abm/}" ;;
  esac
}
(cd "$S" && find . -type f | sed 's#^\./##' | sort) | while read -r r; do
  o="$(map_back "$r")"
  a="$(shasum -a 256 "$o" | cut -d' ' -f1)"; b="$(shasum -a 256 "$S/$r" | cut -d' ' -f1)"
  printf "%s\t%s\t%s\t%s\t%s\n" "$o" "snapshot/$r" "$a" "$b" "$([ "$a" = "$b" ] && echo TRUE || echo FALSE)" >> "$out"
done
echo "files: $(($(wc -l < "$out") - 1)); not identical: $(awk -F'\t' 'NR>1 && $5!="TRUE"' "$out" | wc -l)"
