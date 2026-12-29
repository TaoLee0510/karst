#!/usr/bin/env bash
# hpc/ua_s2a_job_Ver2.sh -- one single job of line UA, step 2A.2 on a compute node (as hpc/ua_s1_job_Ver2.sh): tables, state, detbuild, v1, v2, det2, zsheet or score.
# det2: the comparison of the second DET implementation (R/kn_ua_det_compare.R). Submitted by hpc/ua_s2a_submit_Ver2.sh job MODE (--export=ALL): KN_UA_S2A_MODE, KN_UA_S2A_ARGS (words separated by blanks), KN_UA_S2A_LABEL. Every mode runs the static checks of the code first.
# ARGS: tables: --pilot FILE --pilot-sha256 SHA --s1-root DIR [--gap-root DIR]; score: --tag uN --rung-s-after-failure end|next --f1c yes|no [...]; the label folder is given by the job.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_s2a_settings_Ver2.sh" || exit 1
: "${KN_UA_S2A_MODE:?}" "${KN_UA_S2A_LABEL:?}"
[[ "${KN_UA_S2A_LABEL}" =~ ${ua_s2a_label_re} ]] || { echo "refused: the label is not ua_s2a_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
ua_s2a_code_check || { echo "refused: the code differs from ${ua_s2a_code_list}" >&2; exit 1; }
ua_s2a_print_list
label_root="${KN_DIR}/results_hpc/ua/${KN_UA_S2A_LABEL}"
manifest="results_hpc/ua/${KN_UA_S2A_LABEL}/tables/ua_s2a_manifest.tsv"
export APPTAINERENV_R_LIBS="${KN_DIR}/${ua_s2a_lib_name}" APPTAINERENV_KN_UA_S2A_OUT="${label_root}" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}"
ua_s2a_checks
read -r -a args <<< "${KN_UA_S2A_ARGS:-}"
for a in ${args[@]+"${args[@]}"}; do [[ "${a}" != --root ]] || { echo "refused: --root is set by the job from the label" >&2; exit 1; }; done
with_karst() {                                                  # the DET checks and the forecasts need the karst library the manifest names
  local lib
  [[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest}" >&2; exit 1; }
  lib="$(ua_s2a_karst_lib "${manifest}" "")"
  ua_s2a_lib_ok "${lib}" || { echo "refused: the manifest names no usable karst library: '${lib}'" >&2; exit 1; }
  export APPTAINERENV_R_LIBS="${KN_DIR}/${ua_s2a_lib_name}:${lib}"
}
case "${KN_UA_S2A_MODE}" in
  tables)   kn_rscript R/kn_ua_s2a_tables_Ver2.R make --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  state)    kn_rscript R/kn_ua_s2a_tables_Ver2.R state --root "${label_root}" ;;
  detbuild) kn_rscript R/kn_ua_det.R --build ;;
  v1)       with_karst; kn_rscript R/kn_ua_det_checks_Ver2.R --v1 ;;
  v2)       with_karst; kn_rscript R/kn_ua_det_checks_Ver2.R --v2 "results_hpc/ua/${KN_UA_S2A_LABEL}/tables/tasks_ua_s2a_v2.tsv" ;;
  det2)     kn_rscript R/kn_ua_det_compare.R --root "${label_root}" ;;
  zsheet)   kn_rscript R/kn_ua_zsheet_Ver2.R --root "${label_root}" ;;
  score)    kn_rscript R/kn_ua_s2a_score_Ver2.R --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  *) echo "refused: unknown mode ${KN_UA_S2A_MODE}" >&2; exit 1 ;;
esac
