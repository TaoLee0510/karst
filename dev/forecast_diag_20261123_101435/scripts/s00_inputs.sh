#!/usr/bin/env bash
# Step 00 / 12: SHA-256 of every pre-existing file this run reads (read-only inputs),
# locally; run at the start and again at the end, then compared.
#   bash scripts/s00_inputs.sh OUT.tsv
set -euo pipefail
RUN="$(cd "$(dirname "$0")/.." && pwd)"; DEV="$(cd "$RUN/.." && pwd)"; out="$1"
OLD="$DEV/p1_p2_20261121_2328"; TTR="$DEV/two_timepoint_reliability_20261122_152133"
{
  ls "$DEV"/PLAN_P1_DIAGNOSTICS_ALFAK_ORACLE_P2_CONFIRM_CLAUDE_20261123.md "$DEV"/HANDOFF_1.1.3_Ver5.md "$DEV"/README.md "$DEV"/PLAN_TWO_TIMEPOINT_RELIABILITY_CLAUDE_20261122.md
  find "$TTR/p1/inventory" "$TTR/p1/collect" "$TTR/p1/scores" "$TTR/p1/reliability" "$TTR/p2_design" -type f
  ls "$TTR/reproduce.md" "$TTR/manifest/entry.md" "$TTR/manifest/sources.tsv" "$TTR/scripts/common.R" "$TTR/scripts/s05_collect.R" "$TTR/scripts/score_lib.R" "$TTR/scripts/s11_p2_power.R"
  ls "$OLD/p1/fit_summary.tsv" "$OLD/p1/instance_scores.tsv" "$OLD/p1/alfak.tsv" "$OLD/p1/forecast_index.tsv" "$OLD/p2/freeze/freeze.json"
  find "$OLD/p1/fit_status" "$OLD/p2/confirm" "$OLD/inputs/devbench/truth" -type f
  find "$OLD/scripts" -name '*.R' -type f
} | grep -v '\.DS_Store$' | sort | while read -r f; do
  printf '%s\t%s\t%s\n' "${f#$DEV/}" "$(shasum -a 256 "$f" | cut -d' ' -f1)" "$(stat -f %z "$f")"
done | awk 'BEGIN{print "path_from_dev\tsha256\tbytes"}{print}' > "$out"
echo "$(($(wc -l < "$out") - 1)) files"
