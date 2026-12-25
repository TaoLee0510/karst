#!/usr/bin/env bash
# One compute-node job of D5-tab (step 2.6a of PLAN_Ver6 11.4; run in steps 2.6 and 2.7). Submitted by hpc/d5t_job_submit.sh
# (not by hand; never run on a login node: HPC login-node rule of 2026-12-13). Modelled on hpc/d4b_job.sh and hpc/d5_job.sh.
# Environment (--export=ALL): KN_D5T_STEP and KN_D5T_ARGS (the R script's arguments, space-separated, checked by the submitter).
#   d8_tasks     R/kn_d5_make_tables_Ver2.R    the D8 task tables (stage d8), refused unless the ledger tie holds
#   score_table  R/kn_d5t_make_score_table.R   the score task table of a stage (cal, d8, de8)
#   check        R/kn_d5t_check.R              the free check (note 8.1 item 5) and the T1 reproduction (note 8.3)
#   tables       R/kn_d5t_tables.R             the N-d table for the freeze, the D8 verdicts, or the DE8 criteria
# The test hooks KN_D5T_ROOT, KN_D5_DESIGN_ROOT and KN_D5_IDENTITY_JOB are removed here (with their APPTAINERENV_ and
# SINGULARITYENV_ forms): a job always reads the study's own design/ and log/. Same container call as the arrays (kn_rscript of
# hpc/env.sh); no retry (a job is rerun by hand).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_D5T_STEP:?}" "${KN_D5T_ARGS:?}"
unset KN_D5T_ROOT APPTAINERENV_KN_D5T_ROOT SINGULARITYENV_KN_D5T_ROOT KN_D5_DESIGN_ROOT APPTAINERENV_KN_D5_DESIGN_ROOT SINGULARITYENV_KN_D5_DESIGN_ROOT \
      KN_D5_IDENTITY_JOB APPTAINERENV_KN_D5_IDENTITY_JOB SINGULARITYENV_KN_D5_IDENTITY_JOB
case "${KN_D5T_STEP}" in
  d8_tasks) script=R/kn_d5_make_tables_Ver2.R ;; score_table) script=R/kn_d5t_make_score_table.R ;;
  check) script=R/kn_d5t_check.R ;; tables) script=R/kn_d5t_tables.R ;;
  *) echo "refused: unknown step ${KN_D5T_STEP}" >&2; exit 1 ;;
esac
[[ "${KN_D5T_ARGS}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: KN_D5T_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
read -r -a args <<< "${KN_D5T_ARGS}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
echo "d5t job ${SLURM_JOB_ID:-local}: ${KN_D5T_STEP}: ${script} ${KN_D5T_ARGS} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "d5t job: ${KN_D5T_STEP} exit ${st}"
exit "${st}"
