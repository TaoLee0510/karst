#!/usr/bin/env bash
# hpc/ua_s1_array_task_Ver2.sh -- (settings of the fix round) one task of an array of line UA, step 1.2s part A (as hpc/l2d_gap_array_task_Ver2.sh): one forecast of one data set and member, or the units of about 100 data sets.
# Submitted by hpc/ua_s1_submit_Ver2.sh (--export=ALL): KN_UA_S1_KIND (fc|units) KN_UA_S1_TABLE KN_UA_S1_LABEL KN_MEM_TIER KN_UA_S1_TAG (units).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_s1_settings_Ver2.sh" || exit 1
: "${KN_UA_S1_KIND:?}" "${KN_UA_S1_TABLE:?}" "${KN_UA_S1_LABEL:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
[[ "${KN_UA_S1_LABEL}" =~ ${ua_s1_label_re} ]] || { echo "refused: the label ${KN_UA_S1_LABEL} is not ua_s1_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
[[ "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: the array index is not a number" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
ua_s1_code_check || { echo "refused: the code differs from ${ua_s1_code_list}" >&2; exit 1; }
ua_s1_print_list
label_root="${KN_DIR}/results_hpc/ua/${KN_UA_S1_LABEL}"
table="results_hpc/ua/${KN_UA_S1_LABEL}/tables/$(basename "${KN_UA_S1_TABLE}")"
[[ "${KN_UA_S1_TABLE}" == "${table}" && -f "${table}" ]] || { echo "refused: ${KN_UA_S1_TABLE} is not a table of the label ${KN_UA_S1_LABEL}" >&2; exit 1; }
export APPTAINERENV_KN_UA_S1_OUT="${label_root}" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" APPTAINERENV_R_LIBS="${KN_DIR}/${ua_s1_lib_name}"
case "${KN_UA_S1_KIND}" in
  fc) script=R/kn_ua_s1_task.R ;;
  units) script=R/kn_ua_s1_units.R; export APPTAINERENV_KN_UA_S1_TAG="${KN_UA_S1_TAG:?}" ;;
  *) echo "refused: KN_UA_S1_KIND must be fc or units" >&2; exit 1 ;;
esac
SECONDS=0
for attempt in 1 2; do
  status=0
  kn_rscript "${script}" "${KN_UA_S1_TABLE}" "${SLURM_ARRAY_TASK_ID}" || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac                      # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
exit "${status}"
