#!/usr/bin/env bash
# hpc/ua_m2_tool_job.sh -- line UA, module M2, by the main session: one of the helper programs of main (KN_TOOL: program and arguments); states and counts only. Not part of the code list.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "${SLURM_SUBMIT_DIR:?}/hpc/env.sh"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
export APPTAINERENV_R_LIBS="${KN_DIR}/lib_alfak_dev_f93b2d2"
kn_rscript ${KN_TOOL:?}
