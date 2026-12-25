#!/usr/bin/env bash
# Step 00: copy the code this run uses into snapshot/ (read-only afterwards) and hash
# originals and copies -> manifest/code_sha256.tsv. Run once in the run folder.
set -euo pipefail
RUN="$(cd "$(dirname "$0")/.." && pwd)"; REPO="$(cd "$RUN/../.." && pwd)"; DEV="$REPO/dev"
ALF="$HOME/Documents/GitHub/alfakR_dev2"
S="$RUN/snapshot"; [[ -z "$(ls -A "$S")" ]] || { echo "snapshot not empty" >&2; exit 1; }
cp_() { mkdir -p "$S/$(dirname "$2")"; cp -p "$1" "$S/$2"; echo "$1	snapshot/$2"; }
{
cd "$REPO"
for f in DESCRIPTION NAMESPACE LICENSE LICENSE.md NEWS.md; do [[ -f "$f" ]] && cp_ "$REPO/$f" "pkg/$f"; done
for f in R/*.R man/*.Rd; do cp_ "$REPO/$f" "pkg/$f"; done
for f in $(find src -type f ! -name '*.o' ! -name '*.so' | sort); do cp_ "$REPO/$f" "pkg/$f"; done
for f in $(find inst -type f 2>/dev/null | sort); do cp_ "$REPO/$f" "pkg/$f"; done
cp_ "$REPO/benchmark/paper/R/align.R" "benchmark/paper/R/align.R"
for f in DESCRIPTION src/abm_core.cpp src/RcppExports.cpp R/prediction_functions.R R/RcppExports.R; do cp_ "$ALF/$f" "alfakR_dev2_f93b2d2/$f"; done
cp_ "$DEV/p1_p2_20261121_2328/scripts/p1_forecast.R" "ref/old/p1_forecast.R"
cp_ "$DEV/p1_p2_20261121_2328/scripts/p1_fit.R" "ref/old/p1_fit.R"
for f in common.R s04_forecast.R score_lib.R s05_collect.R; do cp_ "$DEV/two_timepoint_reliability_20261122_152133/scripts/$f" "ref/ttr/$f"; done
for f in common.R p1_diag.R p1_collect.R p1a_forecast.R p1a_fit.R; do cp_ "$DEV/forecast_diag_20261123_101435/scripts/$f" "ref/fd/$f"; done
cp_ "$DEV/forecast_diag_20261123_101435/snapshot/pkg/src/transition_kernel.cpp" "ref/fd/transition_kernel.cpp"
} > "$RUN/manifest/snapshot_map.tsv"
out="$RUN/manifest/code_sha256.tsv"; printf "original\tsnapshot\tsha256_original\tsha256_snapshot\tidentical\n" > "$out"
while IFS=$'\t' read -r o s; do a=$(shasum -a 256 "$o" | cut -d' ' -f1); b=$(shasum -a 256 "$RUN/$s" | cut -d' ' -f1)
  printf "%s\t%s\t%s\t%s\t%s\n" "$o" "$s" "$a" "$b" "$([ "$a" = "$b" ] && echo TRUE || echo FALSE)" >> "$out"; done < "$RUN/manifest/snapshot_map.tsv"
chmod -R a-w "$S"
echo "files $(($(wc -l < "$out") - 1)), not identical $(awk -F'\t' 'NR>1 && $5!="TRUE"' "$out" | wc -l)"
