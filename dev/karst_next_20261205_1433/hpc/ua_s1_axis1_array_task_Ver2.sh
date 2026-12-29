#!/usr/bin/env bash
# hpc/ua_s1_axis1_array_task_Ver2.sh -- (profile step in its second version) one task of an array of line UA, step 1.2s part B: the six items' parts of about 100 data sets (R/kn_ua_axis1_profile_Ver2.R TABLE TASK).
# Submitted by hpc/ua_s1_axis1_submit_Ver2.sh (--export=ALL): KN_UA_S1_TABLE KN_UA_S1_LABEL KN_UA_S1_TAG KN_MEM_TIER. The karst library is the one of the table's stored fits.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_s1_axis1_settings_Ver2.sh" || exit 1
: "${KN_UA_S1_TABLE:?}" "${KN_UA_S1_LABEL:?}" "${KN_UA_S1_TAG:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
[[ "${KN_UA_S1_LABEL}" =~ ${ua_s1_label_re} ]] || { echo "refused: the label ${KN_UA_S1_LABEL} is not ua_s1_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
[[ "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: the array index is not a number" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
ua_s1_code_check || { echo "refused: the code differs from ${ua_s1_code_list}" >&2; exit 1; }
ua_s1_print_list
table="results_hpc/ua/${KN_UA_S1_LABEL}/tables/$(basename "${KN_UA_S1_TABLE}")"
[[ "${KN_UA_S1_TABLE}" == "${table}" && -f "${table}" ]] || { echo "refused: ${KN_UA_S1_TABLE} is not a table of the label ${KN_UA_S1_LABEL}" >&2; exit 1; }
case "$(basename "${table}")" in
  tasks_ua_axis1_own.tsv) lib="${ua_s1_axis1_lib_own}" ;;
  tasks_ua_axis1_cpl.tsv) lib="${ua_s1_axis1_lib_cpl}" ;;
  *) echo "refused: not a task table of this step: ${table}" >&2; exit 1 ;;
esac
export APPTAINERENV_KN_UA_S1_OUT="${KN_DIR}/results_hpc/ua/${KN_UA_S1_LABEL}" APPTAINERENV_KN_UA_S1_TAG="${KN_UA_S1_TAG}" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" APPTAINERENV_R_LIBS="${KN_DIR}/${lib}"
SECONDS=0
for attempt in 1 2; do
  status=0
  kn_rscript R/kn_ua_axis1_profile_Ver2.R "${KN_UA_S1_TABLE}" "${SLURM_ARRAY_TASK_ID}" || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac                      # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
exit "${status}"
