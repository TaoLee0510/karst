#!/usr/bin/env bash
# One task of an array: R/fit_task.R on row SLURM_ARRAY_TASK_ID of FX_MANIFEST, into FX_OUT.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source /share/lab_crd/taoli/Project/karst_dev/nlminb_fix_20261205/hpc/env.sh
fx_load_hpc
cd "${FX_DIR}"
# A container start can fail on a bad node: retry once after 30 s.
for attempt in 1 2; do
  status=0
  fx_rscript R/fit_task.R || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  [[ ${SECONDS} -lt 60 && ${attempt} -eq 1 ]] || exit "${status}"
  sleep 30
done
