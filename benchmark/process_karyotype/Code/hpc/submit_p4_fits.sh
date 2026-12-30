#!/usr/bin/env bash
set -euo pipefail

project=${1:?Provide the absolute project path.}
method=${2:?Provide the fit method.}
mode=${3:---dry-run}
[[ "$mode" == --dry-run || "$mode" == --submit ]]
case "$method" in
  karst|alfak_dev|alfak_main) limit=01:00:00; expected=444 ;;
  karst_pairwise|karst_state_space) limit=02:00:00; expected=288 ;;
  *) echo "Unrecognized fit method: $method" >&2; exit 2 ;;
esac

manifest_dir="$project/Data/manifests"
logs="$project/Results/05_fits/logs"
temporary=$(mktemp "${TMPDIR:-/tmp}/process-fork-p4-fit.XXXXXXXX")
trap 'rm -f -- "$temporary"' EXIT
awk -F '\t' -v method="$method" 'NR == 1 || $7 == method { print }' \
  "$manifest_dir/fork_pilot_fits.tsv" > "$temporary"
count=$(($(wc -l < "$temporary") - 1))
[[ "$count" == "$expected" ]]
printf 'P4 %s: %d fits, 1 CPU, 12G, %s per task\n' "$method" "$count" "$limit"
[[ "$mode" == --submit ]] || exit 0

source "$(dirname "$project")/review_2026_12/env/round_env.sh"
design="$project/Results/02_design"
(cd "$design" && sha256sum -c --quiet DESIGN_SHA256)
test "$(wc -l < "$project/Results/03_tissue_simulation/p4_homogeneous/observations.tsv")" -eq 257
test "$(wc -l < "$project/Results/03_tissue_simulation/p4_border/observations.tsv")" -eq 267

mkdir -p "$logs"
ledger="$logs/fork_pilot_jobs.tsv"
key="array_fits_$method"
if [[ -f "$ledger" ]] && awk -F '\t' -v key="$key" '$1 == key { found = 1 }
  END { exit !found }' "$ledger"; then
  echo "A fit array for $method is already recorded." >&2
  exit 2
fi
manifest="$manifest_dir/fork_pilot_fits_$method.tsv"
cp "$temporary" "$manifest"
job=$(sbatch --parsable --qos="$ROUND_QOS" --exclude="$ROUND_EXCLUDE" --chdir="$project" \
  --cpus-per-task=1 --array="0-$((count - 1))" --mem=12G --time="$limit" \
  --job-name="process_p4_fit_$method" --output="$logs/p4_${method}_%A_%a.out" \
  "$project/Code/hpc/fork_pilot_task.sh" "$project" fits "$manifest")
job=${job%%;*}
printf '%s\t%s\tarray\n' "$key" "$job" >> "$ledger"
printf 'Array: %s\n' "$job"

monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --chdir="$project" \
  --output="$logs/monitor_%j.out" --error="$logs/monitor_%j.err" \
  --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE,ADD_HOURS_SCRIPT="$RC_HOME/Code/monitor/add_hours_to_running_array_jobs.sh" \
  "$RC_HOME/Code/monitor/submit_hourly_add_hours.sh" "$job" 3)
printf '%s\t%s\tmonitor\n' "$key" "${monitor%%;*}" >> "$ledger"
printf 'Monitor: %s\n' "${monitor%%;*}"
