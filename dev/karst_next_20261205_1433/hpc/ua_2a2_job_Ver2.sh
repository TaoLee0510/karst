#!/usr/bin/env bash
# hpc/ua_2a2_job_Ver2.sh -- from hpc/ua_2a2_job.sh (sha256 d1982f4e576d20db499c7a74b3d871b78a8f92fa9609ebc79e92fdd30119a690), by step 2A.9f. Changed: it runs the _Ver2 scripts and settings.
# One single job of line UA, stage 2A-2 on a compute node (from hpc/ua_s2a_job_Ver2.sh): a table step, the check sheet of branch 1, or a scoring. Submitted by
# hpc/ua_2a2_submit_Ver2.sh job MODE (--export=ALL): KN_UA_S2A2_MODE, KN_UA_S2A2_ARGS (words separated by blanks), KN_UA_S2A2_LABEL. Every mode runs the static checks of the code first.
# ARGS: tables-default: --score DIR [--config-gate FILE]; tables-draws50, tables-runs20: --score DIR; score: --tag uN --set main|draws50|runs20|default --step-guardrails own|r3 [...]; the label folder is given by the job.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_2a2_settings_Ver2.sh" || exit 1
: "${KN_UA_S2A2_MODE:?}" "${KN_UA_S2A2_LABEL:?}"
[[ "${KN_UA_S2A2_LABEL}" =~ ${ua_2a2_label_re} ]] || { echo "refused: the label is not ua_s2a2_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP KN_UA_S2A2_TEST APPTAINERENV_KN_UA_S2A2_TEST
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
ua_2a2_code_check || { echo "refused: the code differs from ${ua_2a2_code_list}" >&2; exit 1; }
ua_2a2_print_list
label_root="${KN_DIR}/results_hpc/ua/${KN_UA_S2A2_LABEL}"
export APPTAINERENV_R_LIBS="${KN_DIR}/${ua_2a2_lib_name}" APPTAINERENV_KN_UA_S2A2_OUT="${label_root}" APPTAINERENV_KN_UA_S2A_IN="${KN_DIR}/results_hpc/ua/${ua_2a2_read_label}" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}"
ua_2a2_checks
read -r -a args <<< "${KN_UA_S2A2_ARGS:-}"
for a in ${args[@]+"${args[@]}"}; do [[ "${a}" != --root ]] || { echo "refused: --root is set by the job from the label" >&2; exit 1; }; done
release=0
[[ "${KN_UA_S2A2_MODE}" != tables-runs20 ]] || release=1
if [[ "${KN_UA_S2A2_MODE}" == score ]]; then for ((i = 0; i < ${#args[@]}; i++)); do [[ "${args[i]}" != --set || "${args[i+1]:-}" != runs20 ]] || release=1; done; fi
if [[ ${release} == 1 ]] && ! ua_2a2_runs20_ok; then echo "refused: the 20-run part is not released" >&2; exit 1; fi
# the table step reads the karst build of every library (the stored default-rate fits name theirs)
with_libs() {
  local libs="" d
  for d in "${KN_DIR}"/lib*; do [[ -f "${d}/karst/DESCRIPTION" ]] && libs="${libs:+${libs}:}${d}"; done
  export APPTAINERENV_R_LIBS="${KN_DIR}/${ua_2a2_lib_name}${libs:+:${libs}}"
}
case "${KN_UA_S2A2_MODE}" in
  tables-main)    with_libs; kn_rscript R/kn_ua_2a2_tables_Ver2.R main --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  tables-default) kn_rscript R/kn_ua_2a2_tables_Ver2.R default-fc --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  tables-draws50) kn_rscript R/kn_ua_2a2_tables_Ver2.R draws50 --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  tables-runs20)  kn_rscript R/kn_ua_2a2_tables_Ver2.R runs20 --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  zsheet)         kn_rscript R/kn_ua_2a2_zsheet_Ver2.R --root "${label_root}" ;;
  score)          kn_rscript R/kn_ua_2a2_score_Ver2.R --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  *) echo "refused: unknown mode ${KN_UA_S2A2_MODE}" >&2; exit 1 ;;
esac
