#!/usr/bin/env bash
set -euo pipefail

project=${1:?Provide the absolute project path.}
manifest=${2:?Provide the tissue manifest.}
{
  read -r header
  [[ "$header" == tissue ]]
  while read -r tissue; do
    timing="$project/Results/03_tissue_simulation/X1/$tissue/timing.tsv"
    awk -F '\t' -v tissue="$tissue" 'NR == 2 {
      ok = ($1 == tissue && $2 == "X1" && $3 == "homogeneous" &&
            $4 == 4 && $5 > 0 && $6 > 0 && $7 == "p4-quiet-time")
    } END { exit !(NR == 2 && ok) }' "$timing"
    bash "$project/Code/hpc/analysis_task.sh" "$project" \
      Code/steps/check_x1_pilot_tissue.R dev "$tissue"
  done
} < "$manifest"
