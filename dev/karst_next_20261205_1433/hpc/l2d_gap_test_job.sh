#!/usr/bin/env bash
# hpc/l2d_gap_test_job.sh -- one test job of plan L2d-GAP on a compute node. A new file (hpc/l2d_gap_job.sh stays as it is). Submitted by hpc/l2d_gap_test_submit.sh.
# Environment (--export=ALL): KN_GAP_PART (rest|dataset), KN_GAP_ARGS (words separated by blanks). The code is checked against results_local/l2d_gap/code_set_gap_v2.txt.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/l2d_gap_settings.sh" || exit 1
l2d_gap_code_list=results_local/l2d_gap/code_set_gap_v2.txt
: "${KN_GAP_PART:?}" "${KN_GAP_ARGS:?}"
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
l2d_gap_code_check || { echo "refused: the code differs from ${l2d_gap_code_list}" >&2; exit 1; }
export APPTAINERENV_R_LIBS="${KN_DIR}/${l2d_gap_lib_name}"
files=(); r_files=()
while read -r _ f; do
  case "${f}" in R/kn_l2d_gap_*|R/tests/*l2d_gap*|hpc/l2d_gap_*) files+=("${f}"); [[ "${f}" != *.R ]] || r_files+=("${f}") ;; esac
done < "${l2d_gap_code_list}"
echo "## static check (${#files[@]} files)"; bash scripts/kn_static_check.sh "${files[@]}"
echo "## split-guard check (${#r_files[@]} R files)"; kn_rscript R/kn_split_guard_check.R "${r_files[@]}"
read -r -a args <<< "${KN_GAP_ARGS}"
st=0
case "${KN_GAP_PART}" in
  dataset) kn_rscript R/tests/test_l2d_gap_hpc_Ver2.R dataset "${args[@]}" || st=$? ;;
  rest) kn_rscript R/tests/test_l2d_gap.R || st=$?
        kn_rscript R/tests/test_l2d_gap_pick.R || st=$?
        kn_rscript R/tests/test_l2d_gap_hpc_Ver2.R rest "${args[@]}" || st=$? ;;
  *) echo "refused: KN_GAP_PART must be dataset or rest" >&2; exit 1 ;;
esac
exit "${st}"
