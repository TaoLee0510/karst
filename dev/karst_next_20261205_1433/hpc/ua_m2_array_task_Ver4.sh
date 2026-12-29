#!/usr/bin/env bash
# Ver4 of hpc/ua_m2_array_task_Ver3.sh (sha256 ad32f48f60002310a6ed50e0b52643dda5c7896319051155b2944311dd9eeccf): repair after the technical stop of check C3 (spec r4, part 6), by the main session of line UA.
# hpc/ua_m2_array_task_Ver4.sh -- made from hpc/ua_s2b_array_task_Ver2.sh by UA_M2.3D. One task of an array of line UA, module M2: one row (map: one task of about 50 data sets) of a task table by
# R/kn_ua_m2_run_Ver4.R. Submitted by hpc/ua_m2_submit_Ver4.sh (--export=ALL): KN_UA_M2_KIND (bundle|fc|units|map) KN_UA_M2_TABLE KN_UA_M2_TABLE_SHA KN_UA_M2_LABEL KN_MEM_TIER KN_UA_M2_TAG (units, map).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_m2_settings_Ver4.sh" || exit 1
: "${KN_UA_M2_KIND:?}" "${KN_UA_M2_TABLE:?}" "${KN_UA_M2_LABEL:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
[[ "${KN_UA_M2_LABEL}" =~ ${ua_m2_label_re} ]] || { echo "refused: the label is not ua_s3m2_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
[[ "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: the array index is not a number" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
ua_m2_code_check || { echo "refused: the code differs from ${ua_m2_code_list}" >&2; exit 1; }
ua_m2_print_list
ua_m2_gate_ok "${KN_UA_M2_LABEL}" || { echo "refused: the gates do not release the label ${KN_UA_M2_LABEL}" >&2; exit 1; }
tables="results_hpc/ua/${KN_UA_M2_LABEL}/tables"
table="${tables}/$(basename "${KN_UA_M2_TABLE}")"
[[ "${KN_UA_M2_TABLE}" == "${table}" && -f "${table}" ]] || { echo "refused: ${KN_UA_M2_TABLE} is not a table of the label" >&2; exit 1; }
[[ "$(ua_m2_sha1 "${table}")" == "${KN_UA_M2_TABLE_SHA:-}" ]] || { echo "refused: the table differs from the one that was submitted (sha256)" >&2; exit 1; }
[[ "$(ua_m2_table_kind "$(basename "${table}")")" == "${KN_UA_M2_KIND}" ]] || { echo "refused: the table is not of the kind ${KN_UA_M2_KIND}" >&2; exit 1; }
manifest="$(ua_m2_manifest "${tables}")"
[[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest}" >&2; exit 1; }
export APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}"
libs="${KN_DIR}/${ua_m2_lib_name}"
extra=()
case "${KN_UA_M2_KIND}" in units|map) extra=("${KN_UA_M2_TAG:?}") ;; esac
if [[ "${KN_UA_M2_KIND}" != units ]]; then
  lib_table=""; [[ "${KN_UA_M2_KIND}" != bundle && "${KN_UA_M2_KIND}" != map ]] || lib_table="$(basename "${table}")"
  karst_lib="$(ua_m2_karst_lib "${manifest}" "${lib_table}")"
  ua_m2_lib_ok "${karst_lib}" || { echo "refused: the manifest names no usable karst library: '${karst_lib}'" >&2; exit 1; }
  libs="${libs}:${karst_lib}"
fi
export APPTAINERENV_R_LIBS="${libs}"
SECONDS=0
for attempt in 1 2; do
  status=0
  kn_rscript R/kn_ua_m2_run_Ver4.R "${KN_UA_M2_TABLE}" "${SLURM_ARRAY_TASK_ID}" ${extra[@]+"${extra[@]}"} || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac                      # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
exit "${status}"
