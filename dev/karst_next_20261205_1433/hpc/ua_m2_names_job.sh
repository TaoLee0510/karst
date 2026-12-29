#!/usr/bin/env bash
# hpc/ua_m2_names_job.sh -- line UA, module M2, by the main session: the dry run of the main table step before the freeze (R/kn_ua_m2_names_Ver3.R tables). Writes no table and opens no U3 record. Not part of the code list.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "${SLURM_SUBMIT_DIR:?}/hpc/env.sh"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
libs="${KN_DIR}/lib_alfak_dev_f93b2d2"
for d in "${KN_DIR}"/lib*; do [[ -f "${d}/karst/DESCRIPTION" ]] && libs="${libs}:${d}"; done
export APPTAINERENV_R_LIBS="${libs}"
kn_rscript R/kn_ua_m2_names_Ver3.R tables
