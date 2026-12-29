#!/usr/bin/env bash
# Ver4 of hpc/ua_m2_job_Ver3.sh (sha256 d2faeb9e1b7d90d25c64ac0ff66dc611f37226588c89f52a0e25c850cc7e2cf3): repair after the technical stop of check C3 (spec r4, part 6), by the main session of line UA.
# hpc/ua_m2_job_Ver4.sh -- made from hpc/ua_s2b_job_Ver2.sh by UA_M2.3D. One single job of line UA, module M2: a table step, a check, or the one scoring. Submitted by hpc/ua_m2_submit_Ver4.sh job MODE:
# KN_UA_M2_MODE, KN_UA_M2_ARGS (words separated by blanks), KN_UA_M2_LABEL. Every mode runs the static checks of the code first; --root is set here from the label.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_m2_settings_Ver4.sh" || exit 1
: "${KN_UA_M2_MODE:?}" "${KN_UA_M2_LABEL:?}"
[[ "${KN_UA_M2_LABEL}" =~ ${ua_m2_label_re} ]] || { echo "refused: the label is not ua_s3m2_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
ua_m2_code_check || { echo "refused: the code differs from ${ua_m2_code_list}" >&2; exit 1; }
ua_m2_print_list
ua_m2_gate_ok "${KN_UA_M2_LABEL}" || { echo "refused: the gates do not release the label ${KN_UA_M2_LABEL}" >&2; exit 1; }
label_root="${KN_DIR}/results_hpc/ua/${KN_UA_M2_LABEL}"
export APPTAINERENV_R_LIBS="${KN_DIR}/${ua_m2_lib_name}" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}"
ua_m2_checks
read -r -a args <<< "${KN_UA_M2_ARGS:-}"
for a in ${args[@]+"${args[@]}"}; do [[ "${a}" != --root ]] || { echo "refused: --root is set by the job from the label" >&2; exit 1; }; done
# the table step reads the karst build of every library (the stored default-rate fits and the U3 fits name theirs)
with_libs() {
  local libs="" d
  for d in "${KN_DIR}"/lib*; do [[ -f "${d}/karst/DESCRIPTION" ]] && libs="${libs:+${libs}:}${d}"; done
  export APPTAINERENV_R_LIBS="${KN_DIR}/${ua_m2_lib_name}${libs:+:${libs}}"
}
case "${KN_UA_M2_MODE}" in
  tables-test) with_libs; kn_rscript R/kn_ua_m2_tables_Ver4.R test --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  tables-main) with_libs; kn_rscript R/kn_ua_m2_tables_Ver4.R main --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  check-c[1-6]) n="${KN_UA_M2_MODE#check-c}"; kn_rscript R/kn_ua_m2_check_Ver4.R "C${n}" --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  score)       kn_rscript R/kn_ua_m2_score_Ver4.R --root "${label_root}" ${args[@]+"${args[@]}"} ;;
  *) echo "refused: unknown mode ${KN_UA_M2_MODE}" >&2; exit 1 ;;
esac
