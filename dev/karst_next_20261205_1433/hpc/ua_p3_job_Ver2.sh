#!/usr/bin/env bash
# hpc/ua_p3_job_Ver2.sh -- Ver2 (fix round UA_P3F): one single job of line UA, pre-diagnostic P3 on a compute node: count, pick or score. Submitted by hpc/ua_p3_submit_Ver2.sh job MODE (--export=ALL): KN_UA_P3_MODE, KN_UA_P3_ARGS
# (words separated by blanks; count only: --pilot FILE --pilot-sha256 SHA), KN_UA_P3_LABEL. Every mode runs the static checks of the P3 files first.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_p3_settings_Ver2.sh" || exit 1
: "${KN_UA_P3_MODE:?}" "${KN_UA_P3_LABEL:?}"
[[ "${KN_UA_P3_LABEL}" =~ ${ua_p3_label_re} ]] || { echo "refused: the label is not ua_p3_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
ua_p3_code_check || { echo "refused: the code differs from ${ua_p3_code_list} or an earlier list" >&2; exit 1; }
ua_p3_print_list
label_root="${KN_DIR}/results_hpc/ua/${KN_UA_P3_LABEL}"
export APPTAINERENV_R_LIBS="${KN_DIR}/${ua_p3_lib_name}:${KN_DIR}/${ua_p3_count_lib}" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}"
ua_p3_checks
read -r -a args <<< "${KN_UA_P3_ARGS:-}"
for a in ${args[@]+"${args[@]}"}; do [[ "${a}" != --root ]] || { echo "refused: --root is set by the job from the label" >&2; exit 1; }; done
case "${KN_UA_P3_MODE}" in
  count) kn_rscript R/kn_ua_p3_pick_Ver2.R count --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  pick)  [[ ${#args[@]} -eq 0 ]] || { echo "refused: pick takes no argument" >&2; exit 1; }
         kn_rscript R/kn_ua_p3_pick_Ver2.R pick --root "${label_root}" ;;
  score) [[ ${#args[@]} -eq 0 ]] || { echo "refused: score takes no argument" >&2; exit 1; }
         kn_rscript R/kn_ua_p3_score_Ver2.R --root "${label_root}" ;;
  *) echo "refused: unknown mode ${KN_UA_P3_MODE}" >&2; exit 1 ;;
esac
