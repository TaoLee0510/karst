#!/usr/bin/env bash
# hpc/l2d_gap_array_task_Ver2.sh -- Ver2 of hpc/l2d_gap_array_task.sh (which stays). Differs: settings Ver2 (code list v3 with its pinned sha256, printed by the task); the units of a row are made by R/kn_l2d_gap_units_Ver2.R.
#
# One task of an array of plan L2d-GAP: one row of one task table (a forecast of one data set and member, or the units of one data set).
# Follows the run steps of hpc/l2d_a4n_fc_array_task_Ver2.sh. Submitted by hpc/l2d_gap_submit_Ver2.sh (--export=ALL): KN_GAP_KIND (fc|units) KN_GAP_TABLE KN_L2D_LABEL KN_MEM_TIER KN_L2D_GAP_TAG (units).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/l2d_gap_settings_Ver2.sh" || exit 1
: "${KN_GAP_KIND:?}" "${KN_GAP_TABLE:?}" "${KN_L2D_LABEL:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
[[ "${KN_L2D_LABEL}" =~ ${l2d_gap_label_re} ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_gap_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
[[ "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: the array index is not a number" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
l2d_gap_code_check || { echo "refused: the code differs from ${l2d_gap_code_list}" >&2; exit 1; }
l2d_gap_print_list
label_root="${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}"
table="results_hpc/l2d/${KN_L2D_LABEL}/tables/$(basename "${KN_GAP_TABLE}")"
[[ "${KN_GAP_TABLE}" == "${table}" && -f "${table}" ]] || { echo "refused: ${KN_GAP_TABLE} is not a table of the label ${KN_L2D_LABEL}" >&2; exit 1; }
export APPTAINERENV_KN_L2D_GAP_OUT="${label_root}" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" APPTAINERENV_R_LIBS="${KN_DIR}/${l2d_gap_lib_name}"
case "${KN_GAP_KIND}" in
  fc) script=R/kn_l2d_gap_task.R ;;
  units) script=R/kn_l2d_gap_units_Ver2.R; export APPTAINERENV_KN_L2D_GAP_TAG="${KN_L2D_GAP_TAG:?}" ;;
  *) echo "refused: KN_GAP_KIND must be fc or units" >&2; exit 1 ;;
esac
SECONDS=0
for attempt in 1 2; do
  status=0
  kn_rscript "${script}" "${KN_GAP_TABLE}" "${SLURM_ARRAY_TASK_ID}" || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac                      # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
exit "${status}"
