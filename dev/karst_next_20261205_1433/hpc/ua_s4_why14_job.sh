#!/usr/bin/env bash
# hpc/ua_s4_gaps_job.sh -- line UA, step 4.1b (UA_4.1): counts for three statements of the first pages. Submit with hpc/ua_bal_submit.sh.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "${SLURM_SUBMIT_DIR:?}/hpc/env.sh"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
kn_rscript R/kn_ua_s4_why14.R
