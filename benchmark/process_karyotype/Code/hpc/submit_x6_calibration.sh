#!/usr/bin/env bash
set -euo pipefail

project=${1:?Provide the absolute project directory.}
round=$(dirname "$project")/review_2026_12
source "$round/env/round_env.sh"
cd "$project"
results="$project/Results/01_engine_qualification/native/deletion_fix"
gate="$results/G-N/PASS.tsv"
if [[ ! -s "$gate" ]] || ! awk -F '\t' 'NR==2 { ok=($1=="PASS" && $2==100 && $3==2200 && $4=="deletion-fix") } END { exit !ok }' "$gate"; then
  echo 'G-N requires 100 reviewed cells and 2,200 comparisons before X6.' >&2
  exit 2
fi

manifest="$project/Data/manifests"
x6="$results/X6"
ledger="$x6/jobs.tsv"
[[ ! -e "$ledger" ]] || { echo "An X6 submission ledger already exists at $ledger" >&2; exit 2; }
mkdir -p "$manifest" "$x6"
pilot_ids=()
validation_ids=()
printf 'stage\ttissue\tseed\n' > "$manifest/x6_forests.tsv"
printf 'stage\ttissue\tseed\trates\n' > "$manifest/x6_pilot.tsv"
printf 'stage\ttissue\tseed\trates\n' > "$manifest/x6_validation.tsv"
for i in {1..8}; do
  printf -v pilot 'pilot_%02d' "$i"
  printf -v validation 'validation_%02d' "$i"
  pilot_ids+=("$pilot")
  validation_ids+=("$validation")
  printf 'forest\t%s\t%d\nforest\t%s\t%d\n' "$pilot" "$((95300 + i))" \
    "$validation" "$((95400 + i))" >> "$manifest/x6_forests.tsv"
  printf 'pilot\t%s\t%d\t%s\n' "$pilot" "$((95300 + i))" "$x6/pilot_rates.tsv" >> "$manifest/x6_pilot.tsv"
  printf 'validation\t%s\t%d\t%s\n' "$validation" "$((95400 + i))" \
    "$x6/calibrated_rates.tsv" >> "$manifest/x6_validation.tsv"
done
pilot_ids_csv=$(IFS=,; echo "${pilot_ids[*]}")
validation_ids_csv=$(IFS=,; echo "${validation_ids[*]}")

printf 'stage\tjob\tmonitor\n' > "$ledger"
common=(--parsable --qos="$ROUND_QOS" --exclude="$ROUND_EXCLUDE" --chdir="$project" --cpus-per-task=1)
task="$project/Code/hpc/native_task.sh"

submit_array() {
  local stage=$1 dependency=$2 job monitor
  local file="$manifest/x6_$stage.tsv"
  local count
  count=$(($(wc -l < "$file") - 1))
  job=$(sbatch "${common[@]}" ${dependency:+--dependency=afterok:$dependency} \
    --array="0-$((count - 1))" --mem=8G --time=12:00:00 --job-name="x6_$stage" \
    --output="$x6/${stage}_%A_%a.out" "$task" "$project" "$ROUND_SIF" \
    Code/engines/native/run_x6_calibration.R --build deletion-fix --array "$file")
  monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --chdir="$project" \
    ${dependency:+--dependency=afterok:$dependency} --output="$x6/monitor_%j.out" \
    --error="$x6/monitor_%j.err" \
    --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE,ADD_HOURS_SCRIPT="$RC_HOME/Code/monitor/add_hours_to_running_array_jobs.sh" \
    "$RC_HOME/Code/monitor/submit_hourly_add_hours.sh" "$job" 3)
  printf '%s\t%s\t%s\n' "$stage" "$job" "$monitor" >> "$ledger"
  printf '%s\n' "$job"
}

submit_summary() {
  local stage=$1 dependency=$2 ids=$3 job
  job=$(sbatch "${common[@]}" --dependency="afterok:$dependency" --mem=2G --time=00:10:00 \
    --job-name="x6_$stage" --output="$x6/${stage}_%j.out" "$task" "$project" "$ROUND_SIF" \
    Code/engines/native/summarise_x6_calibration.R --build deletion-fix "$stage" "$ids")
  printf '%s\t%s\t-\n' "$stage" "$job" >> "$ledger"
  printf '%s\n' "$job"
}

forests=$(submit_array forests '')
grid=$(submit_summary grid "$forests" "$pilot_ids_csv")
pilot=$(submit_array pilot "$grid")
fit=$(submit_summary fit "$pilot" "$pilot_ids_csv")
validation=$(submit_array validation "$fit")
submit_summary report "$validation" "$validation_ids_csv" >/dev/null
cat "$ledger"
