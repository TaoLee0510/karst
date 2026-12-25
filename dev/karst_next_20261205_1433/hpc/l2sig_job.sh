#!/usr/bin/env bash
# The one compute-node job of L2-SIG (brief briefs/L2_SIG.md; no fit). Submitted by hpc/l2sig_job_submit.sh (not by hand; never
# run on a login node: HPC login-node rule of 2026-12-13). Modelled on hpc/d5t_job.sh.
# Environment (--export=ALL): KN_L2SIG_ARGS (the arguments of R/kn_l2sig.R, space-separated, checked by the submitter).
# KN_RUN2_OUT is removed here (with its APPTAINERENV_ and SINGULARITYENV_ forms): the output always goes to
# <KN_OUT>/run2/l2sig/<label>. Same container call as the arrays (kn_rscript of hpc/env.sh); no retry (a job is rerun by hand).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L2SIG_ARGS:?}"
unset KN_RUN2_OUT APPTAINERENV_KN_RUN2_OUT SINGULARITYENV_KN_RUN2_OUT
script=R/kn_l2sig.R
[[ "${KN_L2SIG_ARGS}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: KN_L2SIG_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
read -r -a args <<< "${KN_L2SIG_ARGS}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
echo "l2sig job ${SLURM_JOB_ID:-local}: ${script} ${KN_L2SIG_ARGS} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "l2sig job: exit ${st}"
exit "${st}"
