#!/usr/bin/env bash
# hpc/ua_s2b_job.sh -- from hpc/ua_2a2_job_Ver2.sh. One single job of line UA, stage 2B: a table step, a check, or the one scoring. Submitted by hpc/ua_s2b_submit.sh job MODE:
# KN_UA_S2B_MODE, KN_UA_S2B_ARGS (words separated by blanks), KN_UA_S2B_LABEL. Every mode runs the static checks of the code first; --root is set here from the label.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_s2b_settings.sh" || exit 1
: "${KN_UA_S2B_MODE:?}" "${KN_UA_S2B_LABEL:?}"
[[ "${KN_UA_S2B_LABEL}" =~ ${ua_s2b_label_re} ]] || { echo "refused: the label is not ua_s2b_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
ua_s2b_code_check || { echo "refused: the code differs from ${ua_s2b_code_list}" >&2; exit 1; }
ua_s2b_print_list
ua_s2b_gate_ok "${KN_UA_S2B_LABEL}" || { echo "refused: the opening gate does not release the label ${KN_UA_S2B_LABEL}" >&2; exit 1; }
label_root="${KN_DIR}/results_hpc/ua/${KN_UA_S2B_LABEL}"
export APPTAINERENV_R_LIBS="${KN_DIR}/${ua_s2b_lib_name}" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}"
ua_s2b_checks
read -r -a args <<< "${KN_UA_S2B_ARGS:-}"
for a in ${args[@]+"${args[@]}"}; do [[ "${a}" != --root ]] || { echo "refused: --root is set by the job from the label" >&2; exit 1; }; done
# the table step and the draw read the karst build of every library (the stored default-rate fits name theirs)
with_libs() {
  local libs="" d
  for d in "${KN_DIR}"/lib*; do [[ -f "${d}/karst/DESCRIPTION" ]] && libs="${libs:+${libs}:}${d}"; done
  export APPTAINERENV_R_LIBS="${KN_DIR}/${ua_s2b_lib_name}${libs:+:${libs}}"
}
case "${KN_UA_S2B_MODE}" in
  tables-test) with_libs; kn_rscript R/kn_ua_s2b_tables.R test --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  tables-main) with_libs; kn_rscript R/kn_ua_s2b_tables.R main --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  chain-draw)  with_libs; kn_rscript R/kn_ua_s2b_check_chain.R draw ${args[@]+"${args[@]}"} ;;
  chain-compare) kn_rscript R/kn_ua_s2b_check_chain.R compare --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  check-old)   kn_rscript R/kn_ua_s2b_check_old.R ${args[@]+"${args[@]}"} ;;
  check-run)   kn_rscript R/kn_ua_s2b_check_run.R --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  score)       kn_rscript R/kn_ua_s2b_score.R --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  *) echo "refused: unknown mode ${KN_UA_S2B_MODE}" >&2; exit 1 ;;
esac
