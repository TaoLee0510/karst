#!/usr/bin/env bash
# One task of an array: hpc/s3_run_row_capped.sh on row SLURM_ARRAY_TASK_ID of the task table (the cap logic is there).
# Environment (set by hpc/s3_submit.sh through --export=ALL):
#   BP_TABLE  the task table, relative to BP_DIR (results/step3/dev/tasks_<array>_b<batch>.tsv)
#   BP_OUT    where results/step3/dev/fits is written (default BP_DIR; replays: replay/<name>)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
export BP_HPC_DIR="${BP_HPC_DIR:-/share/lab_crd/taoli/Project/karst_dev/beyond_prior_20261205_0433/hpc}"
source "${BP_HPC_DIR}/s3_env.sh"; source "${BP_HPC_DIR}/s3_lib_batch.sh"
bp_refuse_if_simulation dry || exit 1
: "${BP_TABLE:?BP_TABLE is not set}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1
if [[ "${BP_DRY:-0}" != 1 ]]; then bp_load_hpc; bp_verify_sif; fi
cd "${BP_DIR}"
exec bash "${BP_HPC_DIR}/s3_run_row_capped.sh" "${BP_TABLE}" "${SLURM_ARRAY_TASK_ID}"
