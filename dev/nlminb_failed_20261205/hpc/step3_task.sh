#!/usr/bin/env bash
# One task of the step 3 array: R/step3_task.R on row SLURM_ARRAY_TASK_ID of step3_manifest.tsv.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source /share/lab_crd/taoli/Project/karst_dev/nlminb_failed_20261205/hpc/env.sh
nf_load_hpc
cd "${NF_DIR}"
for attempt in 1 2; do
  status=0
  nf_rscript R/step3_task.R || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  [[ ${SECONDS} -lt 60 && ${attempt} -eq 1 ]] || exit "${status}"
  sleep 30
done
