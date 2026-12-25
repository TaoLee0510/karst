#!/usr/bin/env bash
# One compute-node job of the L2 R work of step 2.6 (fix round 1 of step D6, log/D7.md F3). Submitted by hpc/d5_job_submit.sh
# (not by hand; never run on a login node: HPC login-node rule of 2026-12-13). Modelled on hpc/d4b_job.sh (stage 2b).
# Environment (--export=ALL): KN_D5_STEP and KN_D5_ARGS (the R script's arguments, space-separated, checked by the submitter).
#   tables       R/kn_d5_make_tables.R      the task tables (check, cal, modes, d8) with their pilot lists and manifests
#   calibration  R/kn_d5_calibration.R      the calibration analysis, or the freeze (design/D5_L2_calibration.tsv, once)
#   modes        R/kn_d5_modes_analyse.R    the modes check's classes and verdict
# The test hook KN_D5_DESIGN_ROOT and the identity-job switch KN_D5_IDENTITY_JOB are removed here (with their APPTAINERENV_ and
# SINGULARITYENV_ forms): a job always reads and writes the study's own design/ and needs the L2 gate. Same container call as
# the arrays (kn_rscript of hpc/env.sh); no retry (a job is rerun by hand).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_D5_STEP:?}"
KN_D5_ARGS="${KN_D5_ARGS-}"
unset KN_D5_DESIGN_ROOT APPTAINERENV_KN_D5_DESIGN_ROOT SINGULARITYENV_KN_D5_DESIGN_ROOT \
      KN_D5_IDENTITY_JOB APPTAINERENV_KN_D5_IDENTITY_JOB SINGULARITYENV_KN_D5_IDENTITY_JOB
case "${KN_D5_STEP}" in
  tables) script=R/kn_d5_make_tables.R ;; calibration) script=R/kn_d5_calibration.R ;; modes) script=R/kn_d5_modes_analyse.R ;;
  *) echo "refused: unknown step ${KN_D5_STEP}" >&2; exit 1 ;;
esac
[[ -n "${KN_D5_ARGS}" || "${KN_D5_STEP}" == modes ]] || { echo "refused: no KN_D5_ARGS for step ${KN_D5_STEP}" >&2; exit 1; }
[[ -z "${KN_D5_ARGS}" || "${KN_D5_ARGS}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: KN_D5_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
args=(); [[ -z "${KN_D5_ARGS}" ]] || read -r -a args <<< "${KN_D5_ARGS}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
echo "d5 job ${SLURM_JOB_ID:-local}: ${KN_D5_STEP}: ${script} ${KN_D5_ARGS} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript "${script}" ${args[@]+"${args[@]}"} || st=$?
echo "d5 job: ${KN_D5_STEP} exit ${st}"
exit "${st}"
