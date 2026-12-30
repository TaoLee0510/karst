#!/usr/bin/env bash
# hpc/ua_bal_second_check_job.sh -- agent UA_B.2: the counts of R/kn_ua_bal_second_check.R. Submitted by hpc/ua_bal_submit.sh.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ -n "${SLURM_JOB_ID:-}" ]] || { echo "refused: submit with hpc/ua_bal_submit.sh" >&2; exit 2; }
cd "${SLURM_SUBMIT_DIR}"; source hpc/env.sh || exit 1; kn_load_hpc; kn_verify_sif; cd "${KN_DIR}"
prog=R/kn_ua_bal_second_check.R
with_lib() { local lib="$1"; shift; ( export APPTAINERENV_R_LIBS="${KN_DIR}/${lib}:${KN_DIR}/lib_alfak_dev_f93b2d2"; kn_rscript "$@" ); }
with_lib lib_d2_base "${prog}" read --pop own
with_lib lib_l2d_form3 "${prog}" read --pop cpl
with_lib lib_d2_base "${prog}" counts
