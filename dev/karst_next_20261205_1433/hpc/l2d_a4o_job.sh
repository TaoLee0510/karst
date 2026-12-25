#!/usr/bin/env bash
# L2D-A4o change (begin; replaces lines 2-21 of the original)
# l2d_a4o_job.sh -- one compute-node job of stage 1 of amendment 4 (line L2d) that is not an array: the fit tables, the node list, the carry-over and the fit classification.
# A MARKED COPY of hpc/l2d_s6_job_Ver4.sh (sha256 f56103b604c6c9fa142d6fa1bd133c95697b0861477cfe20fc3dbbf35b1052cc). Every change is marked `L2D-A4o change` (one line, or a block between
# `L2D-A4o change (begin ...)` and `L2D-A4o change (end)`); every other line is the original's. Submitted by hpc/l2d_a4o_job_submit.sh (not by hand; never run on a login node).
# Environment (--export=ALL): KN_L2D_JOB, KN_L2D_LABEL, KN_L2D_ARGS (space-separated relative paths, checked by the submitter and again here).
#   tasks      R/kn_l2d_a4o_tasks.R tasks       (--s1-dir DIR --s3-dir DIR --baseline TABLE)
#   alfak      R/kn_l2d_a4o_tasks.R alfak       (--s1-dir DIR --baseline TABLE --missing FILE)
#   nodes      R/kn_l2d_a4o_checks.R nodes      (--s3-root DIR --s6-root DIR)
#   carryover  R/kn_l2d_a4o_checks.R carryover  (--s3-root DIR --s6-root DIR --node-kinds FILE)
#   classify   R/kn_l2d_a4o_checks.R classify   (--tasks TABLE --states FILE --jobs FILE)
# Outputs under results_hpc/l2d/<label>/. lib_l2d_form3 is R_LIBS. The code gate is checked before the Rscript call.
# L2D-A4o change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-A4o change (begin; replaces lines 24-67 of the original)
# The gate-only mode: the test runs only the gate and exits with its status. It can only make this script stop earlier; under Slurm it is refused.
if [[ -n "${KN_L2D_A4O_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_A4O_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_A4O_GATE_ONLY}" == 1 ]]; then
    here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/l2d_a4o_gate.sh"
    l2d_a4o_gate "$(cd "${here}/.." && pwd)" "${KN_L2D_LABEL:-}" code; exit $?
  fi
fi
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
# L2D-A4o change (end)
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
# L2D-A4o change (begin; replaces lines 70-77 of the original)
: "${KN_L2D_JOB:?}"; : "${KN_L2D_LABEL:?}"; KN_L2D_ARGS="${KN_L2D_ARGS:-}"
source "${kn_hpc}/hpc/l2d_a4o_gate.sh" || exit 1
l2d_a4o_label_ok "${KN_L2D_LABEL}" || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_a4own_<date>" >&2; exit 1; }
re_args='^[A-Za-z0-9_./,+ -]*$'
[[ "${KN_L2D_ARGS}" =~ ${re_args} ]] || { echo "refused: KN_L2D_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
extra=(); read -r -a extra <<< "${KN_L2D_ARGS}"
for x in "${extra[@]:-}"; do [[ -z "${x}" || ( "${x}" != /* && "${x}" != *..* ) ]] || { echo "refused: the arguments must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
# no test switch can reach the container: KN_L2D_TEST would waive the count checks of the table builder
unset KN_L2D_TEST KN_L2D_TEST_GATE KN_L2D_TEST_SMALL APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST_SMALL
# L2D-A4o change (end)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
root="results_hpc/l2d/${KN_L2D_LABEL}"; tables="${root}/tables"; mkdir -p "${tables}"
export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_form3"   # L2D-S6 change
common=(--l2d-root "${root}" --out "${tables}")   # L2D-S6 change
# L2D-A4o change (begin; replaces lines 83-105 of the original)
# the code gate before the Rscript call
l2d_a4o_gate "${KN_DIR}" "${KN_L2D_LABEL}" code || { echo "refused: the code gate does not hold for job ${KN_L2D_JOB}" >&2; exit 1; }
case "${KN_L2D_JOB}" in
  tasks|alfak) script=R/kn_l2d_a4o_tasks.R; args=("${KN_L2D_JOB}" ${extra[@]+"${extra[@]}"} "${common[@]}") ;;
  nodes|carryover|classify) script=R/kn_l2d_a4o_checks.R; args=("${KN_L2D_JOB}" ${extra[@]+"${extra[@]}"} "${common[@]}") ;;
  *) echo "refused: KN_L2D_JOB ${KN_L2D_JOB}" >&2; exit 1 ;;
esac
# L2D-A4o change (end)
echo "l2d job ${SLURM_JOB_ID:-local} (${KN_L2D_JOB}${SLURM_ARRAY_TASK_ID:+, task ${SLURM_ARRAY_TASK_ID}}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "l2d job: exit ${st}"
exit "${st}"
