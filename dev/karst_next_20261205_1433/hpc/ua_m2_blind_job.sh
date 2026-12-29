#!/usr/bin/env bash
# hpc/ua_m2_blind_job.sh -- line UA, module M2, by the main session: the table step of both programs on the real structure of a label with made-up values of the new form (R/kn_ua_m2_blind_tables.R). KN_DRY_ARGS: label, version, version of the second program. Not part of the code list.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "${SLURM_SUBMIT_DIR:?}/hpc/env.sh"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
export APPTAINERENV_R_LIBS="${KN_DIR}/lib_alfak_dev_f93b2d2"
kn_rscript R/kn_ua_m2_blind_tables.R ${KN_DRY_ARGS:?}
