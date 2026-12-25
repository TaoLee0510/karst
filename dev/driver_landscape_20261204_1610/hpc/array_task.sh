#!/usr/bin/env bash
# One task of an array: scripts/run_task.R on row SLURM_ARRAY_TASK_ID of the task table.
# Environment (set by hpc/submit.sh through --export=ALL):
#   DL_FIT_TYPE  karst_default | karst_known | alfak
#   DL_TABLE     the task table, relative to DL_DIR (results/step1/tasks_<fit_type>[_sens1pct].tsv)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source /share/lab_crd/taoli/Project/karst_dev/driver_landscape_20261204_1610/hpc/env.sh
: "${DL_FIT_TYPE:?DL_FIT_TYPE is not set}" "${DL_TABLE:?DL_TABLE is not set}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1
dl_load_hpc
dl_verify_sif
cd "${DL_DIR}"
# A container start can fail on a bad node: retry once after 30 s (only when the first attempt was
# short). A fit that fails inside R is not retried.
for attempt in 1 2; do
  status=0
  dl_rscript "${DL_FIT_TYPE}" scripts/run_task.R "${SLURM_ARRAY_TASK_ID}" "${DL_TABLE}" || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  [[ ${SECONDS} -lt 60 && ${attempt} -eq 1 ]] || exit "${status}"
  sleep 30
done
