#!/usr/bin/env bash
# One compute-node job of the toy's information table (design/D1e_FORM_P4_table.md r1; PLAN_OL1e step 2.3): Rscript R/kn_l1e_infotable.R on the
# stage-1 development data sets, truth objects and KARST fit records. Submitted by hpc/l1e_infotable_submit.sh (not by hand; never run on a login
# node: HPC login-node rule of 2026-12-13). Environment (--export=ALL): KN_KIT_ARGS (the R script's arguments, space-separated, checked by the
# submitter and again here). Same container call as the other jobs (kn_rscript of hpc/env.sh); no retry.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_KIT_ARGS:?}"
[[ "${KN_KIT_ARGS}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: KN_KIT_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
args=(); read -r -a args <<< "${KN_KIT_ARGS}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
echo "infotable job ${SLURM_JOB_ID:-local}: R/kn_l1e_infotable.R ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript R/kn_l1e_infotable.R "${args[@]}" || st=$?
echo "infotable job: exit ${st}"
exit "${st}"
