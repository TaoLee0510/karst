#!/usr/bin/env bash
# One compute-node task of the D1e large-step profile (design/D1e_PROFILE.md; step 1.4 of PLAN_OL1e): Rscript R/kn_l1e_Ver2.R on the existing
# truth objects, fit records and score records of one group. Submitted by hpc/l1e_job_submit_Ver2.sh (not by hand; never run on a login node:
# HPC login-node rule of 2026-12-13). Environment (--export=ALL): KN_L1E_ARGS (the R script's common arguments, space-separated, checked by
# the submitter and again here), KN_L1E_MODE (run: one array task per group, the group from SLURM_ARRAY_TASK_ID, 1 iso, 2 chr, 3 ctx;
# check: one job, the --check-only mode, no group). Same container call as the other jobs (kn_rscript of hpc/env.sh); no retry.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L1E_ARGS:?}"; : "${KN_L1E_MODE:?}"
[[ "${KN_L1E_ARGS}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: KN_L1E_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
args=(); read -r -a args <<< "${KN_L1E_ARGS}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
groups=(iso chr ctx)
case "${KN_L1E_MODE}" in
  run)
    t="${SLURM_ARRAY_TASK_ID:?}"; [[ "${t}" =~ ^[1-3]$ ]] || { echo "refused: array task ${t} is not 1, 2 or 3" >&2; exit 1; }
    args+=(--group "${groups[$((t - 1))]}") ;;
  check) args+=(--check-only) ;;
  *) echo "refused: KN_L1E_MODE ${KN_L1E_MODE}" >&2; exit 1 ;;
esac
echo "l1e job ${SLURM_JOB_ID:-local} (${KN_L1E_MODE}${SLURM_ARRAY_TASK_ID:+, task ${SLURM_ARRAY_TASK_ID}}): R/kn_l1e_Ver2.R ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript R/kn_l1e_Ver2.R "${args[@]}" || st=$?
echo "l1e job: exit ${st}"
exit "${st}"
