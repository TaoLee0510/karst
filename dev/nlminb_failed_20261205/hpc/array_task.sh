#!/usr/bin/env bash
# One task of the refit array: R/refit_task.R on row SLURM_ARRAY_TASK_ID of manifest.tsv.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source /share/lab_crd/taoli/Project/karst_dev/nlminb_failed_20261205/hpc/env.sh
nf_load_hpc
cd "${NF_DIR}"
# A container start can fail on a bad node: retry once after 30 s.
for attempt in 1 2; do
  status=0
  nf_rscript R/refit_task.R || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  [[ ${SECONDS} -lt 60 && ${attempt} -eq 1 ]] || exit "${status}"
  sleep 30
done
