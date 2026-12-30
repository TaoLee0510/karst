#!/usr/bin/env bash
# hpc/test_job.sh -- tests of the run on a compute node of RED. sbatch cuts --export at commas, so the list goes through the environment: ACC_CODE=... RUN=... ACC_TESTS=T02,T08 sbatch --qos=xxlarge --time=03:00:00 --mem=16G --cpus-per-task=1 --job-name=kn2_ua_acc131_tests --export=ALL hpc/test_job.sh
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "${ACC_CODE:?}/hpc/red_env.sh"; kn_load_hpc; kn_verify_sif
acc_rscript "${CODE}/scripts/run.R" --run "${RUN}" preflight --tests "${ACC_TESTS:?}"
