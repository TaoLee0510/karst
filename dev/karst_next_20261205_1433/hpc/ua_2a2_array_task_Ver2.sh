#!/usr/bin/env bash
# hpc/ua_2a2_array_task_Ver2.sh -- from hpc/ua_2a2_array_task.sh (sha256 1a598367fbe6826643f6f86695a089e54df5b4030481436f01ee9b95a4c2b371), by step 2A.9f. Changed: the table must have the sha256 that the
# submission passed on (R3); the units script and the settings are the _Ver2 files; submitted by hpc/ua_2a2_submit_Ver2.sh, which also passes KN_UA_S2A2_TABLE_SHA.
# One task of an array of line UA, stage 2A-2 (from hpc/ua_s2a_array_task_Ver2.sh): one fit bundle at the default rate, one forecast of one data set, arm, engine and
# fit, or the unit record of one data set. Submitted by hpc/ua_2a2_submit_Ver2.sh (--export=ALL): KN_UA_S2A2_KIND (bundle|fc|units) KN_UA_S2A2_TABLE KN_UA_S2A2_LABEL KN_MEM_TIER KN_UA_S2A2_TAG (units).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_2a2_settings_Ver2.sh" || exit 1
: "${KN_UA_S2A2_KIND:?}" "${KN_UA_S2A2_TABLE:?}" "${KN_UA_S2A2_LABEL:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
[[ "${KN_UA_S2A2_LABEL}" =~ ${ua_2a2_label_re} ]] || { echo "refused: the label ${KN_UA_S2A2_LABEL} is not ua_s2a2_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
[[ "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: the array index is not a number" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP KN_UA_S2A2_TEST APPTAINERENV_KN_UA_S2A2_TEST
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
ua_2a2_code_check || { echo "refused: the code differs from ${ua_2a2_code_list}" >&2; exit 1; }
ua_2a2_print_list
label_root="${KN_DIR}/results_hpc/ua/${KN_UA_S2A2_LABEL}"
table="results_hpc/ua/${KN_UA_S2A2_LABEL}/tables/$(basename "${KN_UA_S2A2_TABLE}")"
[[ "${KN_UA_S2A2_TABLE}" == "${table}" && -f "${table}" ]] || { echo "refused: ${KN_UA_S2A2_TABLE} is not a table of the label ${KN_UA_S2A2_LABEL}" >&2; exit 1; }
[[ "$(ua_2a2_sha1 "${table}")" == "${KN_UA_S2A2_TABLE_SHA:-}" ]] || { echo "refused: the table differs from the one that was submitted (sha256)" >&2; exit 1; }
info="$(ua_2a2_table_info "$(basename "${table}")")" || { echo "refused: unknown table name" >&2; exit 1; }
read -r t_kind t_mode t_engine <<< "${info}"
[[ "${t_kind}" == "${KN_UA_S2A2_KIND}" ]] || { echo "refused: the table is not of the kind ${KN_UA_S2A2_KIND}" >&2; exit 1; }
if ua_2a2_needs_release "${t_mode}" "${t_engine}" && ! ua_2a2_runs20_ok; then echo "refused: the 20-run part is not released" >&2; exit 1; fi
manifest="$(ua_2a2_manifest "results_hpc/ua/${KN_UA_S2A2_LABEL}/tables" "${t_mode}")"
[[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest}" >&2; exit 1; }
export APPTAINERENV_KN_UA_S2A_IN="${KN_DIR}/results_hpc/ua/${ua_2a2_read_label}" APPTAINERENV_KN_UA_S2A2_OUT="${label_root}" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}"
libs="${KN_DIR}/${ua_2a2_lib_name}"
case "${KN_UA_S2A2_KIND}" in
  bundle|fc)
    lib_table=""; script=R/kn_ua_2a2_propagate.R
    if [[ "${KN_UA_S2A2_KIND}" == bundle ]]; then lib_table="$(basename "${table}")"; script=R/kn_ua_2a2_fit.R; fi
    karst_lib="$(ua_2a2_karst_lib "${manifest}" "${lib_table}")"
    ua_2a2_lib_ok "${karst_lib}" || { echo "refused: the manifest names no usable karst library: '${karst_lib}'" >&2; exit 1; }
    libs="${libs}:${karst_lib}" ;;
  units) script=R/kn_ua_2a2_units_Ver2.R; export APPTAINERENV_KN_UA_S2A2_TAG="${KN_UA_S2A2_TAG:?}" ;;
  *) echo "refused: KN_UA_S2A2_KIND must be bundle, fc or units" >&2; exit 1 ;;
esac
export APPTAINERENV_R_LIBS="${libs}"
SECONDS=0
for attempt in 1 2; do
  status=0
  kn_rscript "${script}" "${KN_UA_S2A2_TABLE}" "${SLURM_ARRAY_TASK_ID}" || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac                      # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
exit "${status}"
