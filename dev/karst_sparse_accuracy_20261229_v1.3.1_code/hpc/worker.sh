#!/usr/bin/env bash
# hpc/worker.sh -- one task of a stage: the array index is the row of the task list. Environment from submit.sh: ACC_CODE, RUN, ACC_STAGE, ACC_VERSION, ACC_MEM_GB.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "${ACC_CODE:?}/hpc/red_env.sh"
kn_load_hpc; kn_verify_sif
acc_rscript "${CODE}/scripts/run.R" --run "${RUN}" task --stage "${ACC_STAGE:?}" --version "${ACC_VERSION:?}" --index "${SLURM_ARRAY_TASK_ID:?}"
