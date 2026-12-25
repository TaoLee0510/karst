#!/usr/bin/env bash
# S5b-R: runs start/hpc/s5b_diag.R (diagnosis of the development bias data sets with no method file and no skip record). Submit from the study folder:
#   sbatch --qos=xxlarge --time=00:30:00 --mem=4G --cpus-per-task=1 --job-name=s5b_diag --exclude="${KN_EXCLUDE}" --output=logs/s5b_diag_%j.out --error=logs/s5b_diag_%j.err start/hpc/s5b_diag.sh
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
cd "${SLURM_SUBMIT_DIR}"; source hpc/env.sh || exit 1
kn_load_hpc; kn_verify_sif
kn_rscript start/hpc/s5b_diag.R
