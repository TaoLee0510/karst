#!/usr/bin/env bash
# hpc/ua_s1_job_Ver2.sh -- (tables and scorer in their second versions) one single job of line UA, step 1.2s part A on a compute node (as hpc/l2d_gap_job_Ver2.sh): tables, remakecheck, state or score.
# Submitted by hpc/ua_s1_submit_Ver2.sh job MODE (--export=ALL): KN_UA_S1_MODE, KN_UA_S1_ARGS (words separated by blanks), KN_UA_S1_LABEL. Every mode runs the static checks of the code first.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_s1_settings_Ver2.sh" || exit 1
: "${KN_UA_S1_MODE:?}" "${KN_UA_S1_LABEL:?}"
[[ "${KN_UA_S1_LABEL}" =~ ${ua_s1_label_re} ]] || { echo "refused: the label is not ua_s1_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
ua_s1_code_check || { echo "refused: the code differs from ${ua_s1_code_list}" >&2; exit 1; }
ua_s1_print_list
export APPTAINERENV_R_LIBS="${KN_DIR}/${ua_s1_lib_name}"
ua_s1_checks
read -r -a args <<< "${KN_UA_S1_ARGS:-}"
case "${KN_UA_S1_MODE}" in
  tables)      kn_rscript R/kn_ua_s1_tables_Ver2.R make ${args[@]+"${args[@]}"} ;;
  remakecheck) kn_rscript R/kn_ua_s1_tables_Ver2.R remake-check ${args[@]+"${args[@]}"} ;;
  state)       kn_rscript R/kn_ua_s1_tables_Ver2.R state ${args[@]+"${args[@]}"} ;;
  score)       kn_rscript R/kn_ua_s1_score_Ver2.R ${args[@]+"${args[@]}"} ;;
  *) echo "refused: unknown mode ${KN_UA_S1_MODE}" >&2; exit 1 ;;
esac
