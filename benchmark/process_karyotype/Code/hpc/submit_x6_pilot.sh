#!/usr/bin/env bash
set -euo pipefail

project=${1:?Provide the absolute project path.}
stage=${2:?Provide tissues or fits.}
mode=${3:---dry-run}
[[ "$mode" == --dry-run || "$mode" == --submit ]]
cd "$project"
design="$project/Results/02_design"
manifest_dir="$project/Data/manifests"
logs="$project/Results/03_tissue_simulation/logs/x6_pilot"
temp_manifest=$(mktemp "${TMPDIR:-/tmp}/process-x6-pilot.XXXXXXXX")
trap 'rm -f -- "$temp_manifest"' EXIT

case "$stage" in
  tissues)
    awk -F '\t' 'BEGIN { print "tissue" }
      NR > 1 && $3 == "X6" && $4 == "exploration" && $1 != "X6_high_01" { print $1 }
    ' "$design/pilot.tsv" > "$temp_manifest"
    expected=3
    limit=00:30:00
    ;;
  fits)
    awk -F '\t' 'BEGIN { OFS = "\t"; print "task_id", "method" }
      NR > 1 && $3 == "exploration" && !($2 == "X6_high_01" &&
        (($5 == "x0p25" && $10 == "karst") || $5 == "x64")) { print $11, $10 }
    ' "$design/x6_pilot_fits.tsv" > "$temp_manifest"
    expected=104
    limit=00:45:00
    task=("$project/Code/hpc/x6_pilot_fit_task.sh" "$project")
    ;;
  *) echo "Unrecognized stage: $stage" >&2; exit 2 ;;
esac

count=$(($(wc -l < "$temp_manifest") - 1))
[[ "$count" == "$expected" ]]
printf '%s: %d tasks, 1 CPU, 8G, %s per task\n' "$stage" "$count" "$limit"
[[ "$mode" == --submit ]] || exit 0
source "$(dirname "$project")/review_2026_12/env/round_env.sh"

if [[ "$stage" == tissues ]]; then
  task=("$project/Code/hpc/native_task.sh" "$project" "$ROUND_SIF"
        Code/engines/native/run_x6_tissue.R --build deletion-fix --array)
else
  awk -F '\t' 'NR > 1 && $3 == "X6" && $4 == "exploration" { print $1 }' "$design/pilot.tsv" |
    while read -r tissue; do
      test -s "$project/Results/04_observation/X6/$tissue.rds"
      test -s "$project/Results/03_tissue_simulation/X6/$tissue/timing.tsv"
    done
  for fit in x0p25__karst x64__karst x64__alfak_dev x64__alfak_main; do
    test -s "$project/Results/07_scores/X6/X6_high_01__$fit.tsv"
  done
fi

mkdir -p "$manifest_dir" "$logs"
ledger="$logs/jobs.tsv"
if [[ -f "$ledger" ]] && awk -F '\t' -v stage="$stage" '$1 == stage { found = 1 } END { exit !found }' "$ledger"; then
  echo "Submission already recorded for $stage" >&2
  exit 2
fi
manifest="$manifest_dir/x6_pilot_pending_$stage.tsv"
cp "$temp_manifest" "$manifest"
job=$(sbatch --parsable --qos="$ROUND_QOS" --exclude="$ROUND_EXCLUDE" --chdir="$project" \
  --cpus-per-task=1 --array="0-$((count - 1))" --mem=8G --time="$limit" \
  --job-name="process_x6_$stage" --output="$logs/${stage}_%A_%a.out" \
  "${task[@]}" "$manifest")
job=${job%%;*}
printf '%s\t%s\t%s\n' "$stage" "$job" array >> "$ledger"
printf 'Array: %s\n' "$job"

monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --chdir="$project" \
  --output="$logs/monitor_%j.out" --error="$logs/monitor_%j.err" \
  --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE,ADD_HOURS_SCRIPT="$RC_HOME/Code/monitor/add_hours_to_running_array_jobs.sh" \
  "$RC_HOME/Code/monitor/submit_hourly_add_hours.sh" "$job" 3)
printf '%s\t%s\t%s\n' "$stage" "${monitor%%;*}" monitor >> "$ledger"
printf 'Monitor: %s\n' "${monitor%%;*}"
