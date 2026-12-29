#!/usr/bin/env bash
# hpc/ua_s2b_trial_job.sh -- one trial job of line UA, stage 2B: R/kn_ua_s2b_trial_old.R with the arguments given to sbatch. Pilot records only.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
cd "${SLURM_SUBMIT_DIR:?}"
source hpc/env.sh; source hpc/ua_s2b_settings.sh
kn_load_hpc; kn_verify_sif
ua_s2b_code_check || { echo "refused: the code differs from its list" >&2; exit 1; }
export APPTAINERENV_R_LIBS="${KN_DIR}/${ua_s2b_lib_name}"
kn_rscript R/kn_ua_s2b_trial_old.R "$@"
