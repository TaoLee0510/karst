#!/usr/bin/env bash
# hpc/ua_bal_job.sh -- line UA, small reading (design/D_UA_BAL.md), by the main session. KN_BAL_MODE: list, read (task = the array index), table. KN_BAL_LIB: the karst library of the default fits.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "${SLURM_SUBMIT_DIR:?}/hpc/env.sh"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
export APPTAINERENV_R_LIBS="${KN_DIR}/${KN_BAL_LIB:?}:${KN_DIR}/lib_alfak_dev_f93b2d2"
kn_rscript R/kn_ua_bal_read.R "${KN_BAL_MODE:?}" ${SLURM_ARRAY_TASK_ID:-}
