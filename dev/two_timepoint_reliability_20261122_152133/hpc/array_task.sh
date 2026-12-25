#!/usr/bin/env bash
# One array task: Rscript SCRIPT TASK_FILE TASK_ID [SCRIPT_EXTRA...] inside the
# image, with RUN_LIB. A start failure of the image within 30 s is retried.
set -euo pipefail
source "${RUN_CODE:-/share/lab_crd/taoli/Project/karst_dev/two_timepoint_reliability_20261122_152133/code}/hpc/env.sh"
load_hpc_environment
id="${SLURM_ARRAY_TASK_ID}"
echo "Host $(hostname)  job ${SLURM_ARRAY_JOB_ID:-NA}_${id}  script ${SCRIPT}  $(date --iso-8601=seconds)"
IFS=':' read -r -a extra <<<"${SCRIPT_EXTRA:-}"
for attempt in 1 2 3 4 5; do
  status=0
  started=$(date +%s)
  container_rscript "${SCRIPT}" "${TASK_FILE}" "${id}" ${extra[@]+"${extra[@]}"} || status=$?
  quick=$(( $(date +%s) - started < 30 ))
  [[ ${status} -ne 0 && ( ${status} -eq 127 || ${quick} -eq 1 ) && ${attempt} -lt 5 ]] || break
  echo "The image did not start on $(hostname) (attempt ${attempt}); trying again" >&2
  sleep 30
done
[[ ${status} -eq 0 ]] || exit "${status}"
echo "Finished $(date --iso-8601=seconds)"
