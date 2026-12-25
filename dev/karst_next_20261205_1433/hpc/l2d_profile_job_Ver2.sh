#!/usr/bin/env bash
# One compute-node task of the L2d stage-1 profile (design/D2d_PROFILE_r4.md; PLAN_L2d step 1.3): Rscript R/kn_l2d_profile_Ver2.R on the existing truth objects, default KARST
# fit records and target records of the development data sets. Submitted by hpc/l2d_profile_submit_Ver2.sh (not by hand; never run on a login node: HPC login-node rule of
# 2026-12-13). Environment (--export=ALL): KN_L2D_ARGS (the R script's common arguments, space-separated, checked by the submitter and again here), KN_L2D_MODE
#   check     one job: the check-only mode (--mode check)
#   run       one array task per group, the group from SLURM_ARRAY_TASK_ID (1 iso, 2 chr, 3 ctx, 4 bg-G, 5 bg-MG): --mode group
#   assemble  one job: --mode assemble (reads the five group folders)
#   join      one job: --mode join (8.1: the steps of the units against O-L1e's edge tables)
# Same container call as the other jobs (kn_rscript of hpc/env.sh); no retry.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L2D_ARGS:?}"; : "${KN_L2D_MODE:?}"
[[ "${KN_L2D_ARGS}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: KN_L2D_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
args=(); read -r -a args <<< "${KN_L2D_ARGS}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
groups=(iso chr ctx bg-G bg-MG)
case "${KN_L2D_MODE}" in
  run)
    t="${SLURM_ARRAY_TASK_ID:?}"; [[ "${t}" =~ ^[1-5]$ ]] || { echo "refused: array task ${t} is not 1 to 5" >&2; exit 1; }
    args+=(--mode group --group "${groups[$((t - 1))]}") ;;
  check) args+=(--mode check) ;;
  assemble) args+=(--mode assemble) ;;
  join) args+=(--mode join) ;;
  *) echo "refused: KN_L2D_MODE ${KN_L2D_MODE}" >&2; exit 1 ;;
esac
echo "l2d job ${SLURM_JOB_ID:-local} (${KN_L2D_MODE}${SLURM_ARRAY_TASK_ID:+, task ${SLURM_ARRAY_TASK_ID}}): R/kn_l2d_profile_Ver2.R ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript R/kn_l2d_profile_Ver2.R "${args[@]}" || st=$?
echo "l2d job: exit ${st}"
exit "${st}"
