#!/usr/bin/env bash
set -euo pipefail

project=${1:?Provide the absolute project path.}
mode=${2:---dry-run}
[[ "$mode" == --dry-run || "$mode" == --submit ]]
design="$project/Results/02_design"
manifest="$project/Data/manifests/p4_fork_homogeneous.tsv"
logs="$project/Results/03_tissue_simulation/logs/fork_pilot"
build=p4-quiet-time
qualification="$project/Results/01_engine_qualification/fork/$build"

diff "$manifest" <(awk -F '\t' 'BEGIN { print "tissue" }
  NR > 1 && $3 == "X1" && $4 == "exploration" && $12 == "homogeneous" && $16 == "fork" {
    print $1
  }' "$design/pilot.tsv")
count=$(($(wc -l < "$manifest") - 1))
[[ "$count" == 8 ]]
printf 'X1 homogeneous pilot: %d tissue tasks, 1 CPU, 12G, 06:00:00 per task\n' "$count"
[[ "$mode" == --submit ]] || exit 0

source "$(dirname "$project")/review_2026_12/env/round_env.sh"
(cd "$design" && sha256sum -c --quiet DESIGN_SHA256)
sha256sum -c --quiet "$qualification/build_sha256.txt"
test -s "$qualification/time_repair_checks.tsv"
test -s "$qualification/v6.tsv"
test -s "$project/Results/03_tissue_simulation/repair_timing/X1_grf_homogeneous_b1e-3_01/observation_check.tsv"

mkdir -p "$logs"
ledger="$logs/jobs.tsv"
if [[ -f "$ledger" ]] && awk -F '\t' '$1 == "homogeneous" && $3 == "array" { found = 1 }
  END { exit !found }' "$ledger"; then
  echo "A homogeneous pilot array is already recorded in the ledger." >&2
  exit 2
fi

job=$(sbatch --parsable --qos="$ROUND_QOS" --exclude="$ROUND_EXCLUDE" --chdir="$project" \
  --cpus-per-task=1 --array="0-$((count - 1))" --mem=12G --time=06:00:00 \
  --job-name=process_p4_homogeneous --output="$logs/homogeneous_%A_%a.out" \
  "$project/Code/hpc/native_task.sh" "$project" "$ROUND_SIF" \
  Code/engines/fork/run_fork_tissue.R --build karyotype --build-id "$build" --array "$manifest")
job=${job%%;*}
printf 'homogeneous\t%s\tarray\n' "$job" >> "$ledger"
printf 'Array: %s\n' "$job"

check=$(sbatch --parsable --qos="$ROUND_QOS" --exclude="$ROUND_EXCLUDE" --chdir="$project" \
  --cpus-per-task=1 --mem=4G --time=00:20:00 --dependency="afterok:$job" --kill-on-invalid-dep=yes \
  --job-name=process_p4_homogeneous_qc --output="$logs/homogeneous_qc_%j.out" \
  "$project/Code/hpc/check_p4_homogeneous.sh" "$project" "$manifest")
printf 'homogeneous\t%s\tcheck\n' "${check%%;*}" >> "$ledger"
printf 'Validation: %s\n' "${check%%;*}"

monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --chdir="$project" \
  --output="$logs/monitor_%j.out" --error="$logs/monitor_%j.err" \
  --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE,ADD_HOURS_SCRIPT="$RC_HOME/Code/monitor/add_hours_to_running_array_jobs.sh" \
  "$RC_HOME/Code/monitor/submit_hourly_add_hours.sh" "$job" 3)
printf 'homogeneous\t%s\tmonitor\n' "${monitor%%;*}" >> "$ledger"
printf 'Monitor: %s\n' "${monitor%%;*}"
