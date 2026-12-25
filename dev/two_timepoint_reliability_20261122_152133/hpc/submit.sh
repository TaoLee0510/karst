#!/usr/bin/env bash
# Submit one array: one task per row of TASK_FILE (header excluded), qos
# xxlarge, one CPU, no throttle, plus the add-hours monitor (qos small, 3 days).
#   hpc/submit.sh SCRIPT TASK_FILE MEM TIME [ARRAY]
# SCRIPT is relative to RUN_CODE. Env: SCRIPT_EXTRA (colon-separated extra
# arguments), DEPEND (job ids, afterok), JOB_NAME, CPUS (default 1).
# Every job is recorded in ${RUN_ROOT}/jobs.tsv.
set -euo pipefail
source "${RUN_CODE:-/share/lab_crd/taoli/Project/karst_dev/two_timepoint_reliability_20261122_152133/code}/hpc/env.sh"
load_hpc_environment
script="$1"; task_file="$(realpath "$2")"; mem="$3"; limit="$4"
n=$(($(wc -l <"${task_file}") - 1))
array="${5:-1-${n}}"
name="${JOB_NAME:-ttr_$(basename "${task_file}" .tsv)}"
mkdir -p "${RUN_LOGS}"
extra=(--exclude="${RUN_EXCLUDE}")
[[ -n "${DEPEND:-}" ]] && extra+=(--dependency="afterok:${DEPEND}")
job=$(sbatch --parsable "${extra[@]}" --qos=xxlarge --ntasks=1 --cpus-per-task="${CPUS:-1}" --mem="${mem}" --time="${limit}" \
  --array="${array}" --job-name="${name}" --output="${RUN_LOGS}/%x_%A_%a.out" \
  --export="ALL,RUN_CODE=${RUN_CODE},SCRIPT=${script},TASK_FILE=${task_file},SCRIPT_EXTRA=${SCRIPT_EXTRA:-}" \
  "${RUN_CODE}/hpc/array_task.sh")
job="${job%%;*}"
monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE \
  --output="${RUN_LOGS}/monitor_%j.out" "${HOME}/submit_hourly_add_hours.sh" "${job}" 3 2>/dev/null || echo NA)
monitor="${monitor%%;*}"
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${job}" "${monitor}" "${name}" "${script}" "${task_file}" "${n}" \
  "${mem}" "${limit}" "$(date --iso-8601=seconds)" >>"${RUN_ROOT}/jobs.tsv"
echo "array ${job} (${n} tasks, ${mem}, ${limit}); monitor ${monitor}"
