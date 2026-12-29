#!/usr/bin/env bash
# hpc/ua_m2_dry_job.sh -- line UA, module M2, by the main session: the readers of the scoring on real records, no table made (R/kn_ua_m2_gather_dry.R). KN_DRY_ARGS: label and version. Not part of the code list.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "${SLURM_SUBMIT_DIR:?}/hpc/env.sh"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
export APPTAINERENV_R_LIBS="${KN_DIR}/lib_alfak_dev_f93b2d2"
kn_rscript R/kn_ua_m2_gather_dry.R ${KN_DRY_ARGS:?}
