#!/usr/bin/env bash
# One compute-node job of D4b-tab (step 1.5 of PLAN_Ver6 11.4; run in 1.7, 1.8 and 1.10). Submitted by hpc/d4b_job_submit.sh
# (not by hand; never run on a login node: HPC login-node rule of 2026-12-13). Modelled on hpc/d4_tables_job.sh (stage 2).
# Environment (--export=ALL): KN_D4B_STEP and KN_D4B_ARGS (the R script's arguments, space-separated, checked by the submitter).
#   tasks        R/kn_d4b_make_tasks.R         the O-L1b task table of step 1.9 and the pilot list of 1.8
#   score_table  R/kn_d4b_make_score_table.R   the score task table of 1.10
#   free_check   R/kn_d4b_free_check.R         the free identity check of note 5.2 (1.8 on the pilot's tasks, 1.10 on all)
#   tables       R/kn_d4b_tables.R             the G-B1 cells and verdict
# The gate-file overrides of the tests (KN_D4B_GATE_D2B, KN_D4B_GATE_D2) are removed here: a job always reads the gates of
# KN_DIR/log/ (fix round 1, A5: the legacy SINGULARITYENV_ forms too; the table step also refuses an override inside a
# Slurm job). KN_D4B_ARGS may be empty for step tasks (A2). Same container call as the arrays (kn_rscript of hpc/env.sh); no retry (a job is rerun by hand).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_D4B_STEP:?}"
KN_D4B_ARGS="${KN_D4B_ARGS-}"                                   # empty only for step tasks (its default --out; A2 of log/D4b_A.md)
unset KN_D4B_GATE_D2B KN_D4B_GATE_D2 APPTAINERENV_KN_D4B_GATE_D2B APPTAINERENV_KN_D4B_GATE_D2 SINGULARITYENV_KN_D4B_GATE_D2B SINGULARITYENV_KN_D4B_GATE_D2
case "${KN_D4B_STEP}" in
  tasks) script=R/kn_d4b_make_tasks.R ;; score_table) script=R/kn_d4b_make_score_table.R ;;
  free_check) script=R/kn_d4b_free_check.R ;; tables) script=R/kn_d4b_tables.R ;;
  *) echo "refused: unknown step ${KN_D4B_STEP}" >&2; exit 1 ;;
esac
[[ -n "${KN_D4B_ARGS}" || "${KN_D4B_STEP}" == tasks ]] || { echo "refused: no KN_D4B_ARGS for step ${KN_D4B_STEP}" >&2; exit 1; }
[[ -z "${KN_D4B_ARGS}" || "${KN_D4B_ARGS}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: KN_D4B_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
args=(); [[ -z "${KN_D4B_ARGS}" ]] || read -r -a args <<< "${KN_D4B_ARGS}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
echo "d4b job ${SLURM_JOB_ID:-local}: ${KN_D4B_STEP}: ${script} ${KN_D4B_ARGS} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript "${script}" ${args[@]+"${args[@]}"} || st=$?
echo "d4b job: ${KN_D4B_STEP} exit ${st}"
exit "${st}"
