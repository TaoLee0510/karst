#!/usr/bin/env bash
# ua_s2b_array_task_Ver2.sh -- made from hpc/ua_s2b_array_task.sh (sha256 9986a4188a928f5209d66faa124fe508446a85876f50f08d61f15acd89c12635) by UA_2B.1f (briefs/UA_2B.1f_fix.md). Changed: the _Ver2 scripts, settings and code list.
# hpc/ua_s2b_array_task_Ver2.sh -- from hpc/ua_2a2_array_task_Ver2.sh. One task of an array of line UA, stage 2B: one row of a task table by R/kn_ua_s2b_run_Ver2.R. Submitted by
# hpc/ua_s2b_submit_Ver2.sh (--export=ALL): KN_UA_S2B_KIND (bundle|fc|units) KN_UA_S2B_TABLE KN_UA_S2B_TABLE_SHA KN_UA_S2B_LABEL KN_MEM_TIER KN_UA_S2B_TAG (units).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_s2b_settings_Ver2.sh" || exit 1
: "${KN_UA_S2B_KIND:?}" "${KN_UA_S2B_TABLE:?}" "${KN_UA_S2B_LABEL:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
[[ "${KN_UA_S2B_LABEL}" =~ ${ua_s2b_label_re} ]] || { echo "refused: the label is not ua_s2b_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
[[ "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: the array index is not a number" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
ua_s2b_code_check || { echo "refused: the code differs from ${ua_s2b_code_list}" >&2; exit 1; }
ua_s2b_print_list
ua_s2b_gate_ok "${KN_UA_S2B_LABEL}" || { echo "refused: the opening gate does not release the label ${KN_UA_S2B_LABEL}" >&2; exit 1; }
tables="results_hpc/ua/${KN_UA_S2B_LABEL}/tables"
table="${tables}/$(basename "${KN_UA_S2B_TABLE}")"
[[ "${KN_UA_S2B_TABLE}" == "${table}" && -f "${table}" ]] || { echo "refused: ${KN_UA_S2B_TABLE} is not a table of the label" >&2; exit 1; }
[[ "$(ua_s2b_sha1 "${table}")" == "${KN_UA_S2B_TABLE_SHA:-}" ]] || { echo "refused: the table differs from the one that was submitted (sha256)" >&2; exit 1; }
[[ "$(ua_s2b_table_kind "$(basename "${table}")")" == "${KN_UA_S2B_KIND}" ]] || { echo "refused: the table is not of the kind ${KN_UA_S2B_KIND}" >&2; exit 1; }
manifest="$(ua_s2b_manifest "${tables}")"
[[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest}" >&2; exit 1; }
export APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}"
libs="${KN_DIR}/${ua_s2b_lib_name}"
extra=()
if [[ "${KN_UA_S2B_KIND}" == units ]]; then extra=("${KN_UA_S2B_TAG:?}"); else
  lib_table=""; [[ "${KN_UA_S2B_KIND}" != bundle ]] || lib_table="$(basename "${table}")"
  karst_lib="$(ua_s2b_karst_lib "${manifest}" "${lib_table}")"
  ua_s2b_lib_ok "${karst_lib}" || { echo "refused: the manifest names no usable karst library: '${karst_lib}'" >&2; exit 1; }
  libs="${libs}:${karst_lib}"
fi
export APPTAINERENV_R_LIBS="${libs}"
SECONDS=0
for attempt in 1 2; do
  status=0
  kn_rscript R/kn_ua_s2b_run_Ver2.R "${KN_UA_S2B_TABLE}" "${SLURM_ARRAY_TASK_ID}" ${extra[@]+"${extra[@]}"} || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac                      # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
exit "${status}"
