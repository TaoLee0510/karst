#!/usr/bin/env bash
# One compute-node job of the second check of the toy's information table (agent OL1E_2_3_info_check): static checks, then
# Rscript R/kn_l1e_infocheck2.R. Environment (--export=ALL): KN_CHK_ARGS (--stage1-label L --builder-label B --label NAME). Never on a login node.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_CHK_ARGS:?}"
[[ "${KN_CHK_ARGS}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: KN_CHK_ARGS character" >&2; exit 1; }
args=(); read -r -a args <<< "${KN_CHK_ARGS}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
echo "infocheck job ${SLURM_JOB_ID:-local}: ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
echo "## static check"; bash scripts/kn_static_check.sh R/kn_l1e_infocheck2.R hpc/l1e_infocheck2_job.sh; echo "static exit $?"
echo "## split-guard check"; kn_rscript R/kn_split_guard_check.R R/kn_l1e_infocheck2.R; echo "guard-check exit $?"
st=0; kn_rscript R/kn_l1e_infocheck2.R "${args[@]}" || st=$?
echo "infocheck job: exit ${st}"
exit "${st}"
