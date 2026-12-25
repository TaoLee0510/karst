#!/usr/bin/env bash
# One compute-node job of L1-DEC (briefs/L1_DEC.md): Rscript R/kn_l1dec.R on the existing O-L1b and default fit records.
# Submitted by hpc/l1dec_job_submit.sh (not by hand; never run on a login node: HPC login-node rule of 2026-12-13).
# Modelled on hpc/d4b_job.sh. Environment (--export=ALL): KN_L1DEC_ARGS (the R script's arguments, space-separated, checked
# by the submitter and again here). Same container call as the other jobs (kn_rscript of hpc/env.sh); no retry.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L1DEC_ARGS:?}"
[[ "${KN_L1DEC_ARGS}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: KN_L1DEC_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
args=(); read -r -a args <<< "${KN_L1DEC_ARGS}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
echo "l1dec job ${SLURM_JOB_ID:-local}: R/kn_l1dec.R ${KN_L1DEC_ARGS} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript R/kn_l1dec.R "${args[@]}" || st=$?
echo "l1dec job: exit ${st}"
exit "${st}"
