#!/usr/bin/env bash
# One task of the main array: R/task.R on row SLURM_ARRAY_TASK_ID of manifest.tsv.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source /share/lab_crd/taoli/Project/karst_dev/multimode_20261204_1520/hpc/env.sh
mm_load_hpc
cd "${MM_DIR}"
# A container start can fail on a bad node: retry once after 30 s.
for attempt in 1 2; do
  status=0
  mm_rscript R/task.R || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  [[ ${SECONDS} -lt 60 && ${attempt} -eq 1 ]] || exit "${status}"
  sleep 30
done
