#!/usr/bin/env bash
# hpc/ua_p3_array_task_Ver2.sh -- Ver2 (fix round UA_P3F): one task of line UA, pre-diagnostic P3: the values of one data set (R/kn_ua_p3_quadrature_Ver2.R: fit, timed refit and quadrature in one R process on one core).
# Submitted by hpc/ua_p3_submit_Ver2.sh (--export=ALL): KN_UA_P3_TABLE KN_UA_P3_LABEL KN_UA_P3_BUNDLE_ROOT (may be empty) KN_MEM_TIER.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_p3_settings_Ver2.sh" || exit 1
: "${KN_UA_P3_TABLE:?}" "${KN_UA_P3_LABEL:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
[[ "${KN_UA_P3_LABEL}" =~ ${ua_p3_label_re} ]] || { echo "refused: the label ${KN_UA_P3_LABEL} is not ua_p3_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
[[ "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: the array index is not a number" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
ua_p3_code_check || { echo "refused: the code differs from ${ua_p3_code_list} or an earlier list" >&2; exit 1; }
ua_p3_print_list
label_root="${KN_DIR}/results_hpc/ua/${KN_UA_P3_LABEL}"
table="results_hpc/ua/${KN_UA_P3_LABEL}/tables/$(basename "${KN_UA_P3_TABLE}")"
[[ "${KN_UA_P3_TABLE}" == "${table}" && -f "${table}" ]] || { echo "refused: ${KN_UA_P3_TABLE} is not a table of the label ${KN_UA_P3_LABEL}" >&2; exit 1; }
manifest="results_hpc/ua/${KN_UA_P3_LABEL}/tables/ua_p3_manifest.tsv"
[[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest}" >&2; exit 1; }
karst_lib="$(ua_p3_karst_lib "${manifest}" "$(basename "${table}")")"
ua_p3_lib_ok "${karst_lib}" || { echo "refused: the manifest names no usable karst library: '${karst_lib}'" >&2; exit 1; }
export APPTAINERENV_R_LIBS="${KN_DIR}/${ua_p3_lib_name}:${karst_lib}" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}"
extra=()
[[ -z "${KN_UA_P3_BUNDLE_ROOT:-}" ]] || extra=(--bundle-root "${KN_DIR}/${KN_UA_P3_BUNDLE_ROOT}")
echo "node $(hostname), cpu $(awk -F': ' '/^model name/ { print $2; exit }' /proc/cpuinfo 2>/dev/null)"
SECONDS=0
for attempt in 1 2; do
  status=0
  kn_rscript R/kn_ua_p3_quadrature_Ver2.R "${KN_UA_P3_TABLE}" "${SLURM_ARRAY_TASK_ID}" --root "${label_root}" ${extra[@]+"${extra[@]}"} || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac                      # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
exit "${status}"
