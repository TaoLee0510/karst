#!/usr/bin/env bash
# hpc/l2d_gap_job_Ver2.sh -- Ver2 of hpc/l2d_gap_job.sh (which stays). Differs: no mode `test` (audit R5); settings Ver2 (code list v3 with its pinned sha256, printed by the job, S5); the Ver2 table and score scripts.
#
# One single job of plan L2d-GAP on a compute node: tables, check, state, pilotcheck or score.
# Submitted by hpc/l2d_gap_submit_Ver2.sh job MODE (--export=ALL): KN_GAP_MODE, KN_GAP_ARGS (words separated by blanks), KN_L2D_LABEL. Every mode runs the static checks of the code first.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/l2d_gap_settings_Ver2.sh" || exit 1
: "${KN_GAP_MODE:?}" "${KN_L2D_LABEL:?}"
[[ "${KN_L2D_LABEL}" =~ ${l2d_gap_label_re} ]] || { echo "refused: the label is not l2d_gap_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
l2d_gap_code_check || { echo "refused: the code differs from ${l2d_gap_code_list}" >&2; exit 1; }
l2d_gap_print_list
export APPTAINERENV_R_LIBS="${KN_DIR}/${l2d_gap_lib_name}"
# the files of this plan's forecast code, by the code list (the start-share files of the same prefix belong to another step and are not listed)
files=(); r_files=()
while read -r _ f; do
  case "${f}" in R/kn_l2d_gap_*|R/tests/*l2d_gap*|hpc/l2d_gap_*) files+=("${f}"); [[ "${f}" != *.R ]] || r_files+=("${f}") ;; esac
done < "${l2d_gap_code_list}"
echo "## static check (${#files[@]} files)"; bash scripts/kn_static_check.sh "${files[@]}"
echo "## split-guard check (${#r_files[@]} R files)"; kn_rscript R/kn_split_guard_check.R "${r_files[@]}"
read -r -a args <<< "${KN_GAP_ARGS:-}"
case "${KN_GAP_MODE}" in
  tables)     kn_rscript R/kn_l2d_gap_tables_Ver2.R make ${args[@]+"${args[@]}"} ;;
  check)      kn_rscript R/kn_l2d_gap_tables_Ver2.R check-inputs ${args[@]+"${args[@]}"} ;;
  state)      kn_rscript R/kn_l2d_gap_tables_Ver2.R state ${args[@]+"${args[@]}"} ;;
  pilotcheck) kn_rscript R/kn_l2d_gap_tables_Ver2.R pilot-check ${args[@]+"${args[@]}"} ;;
  score)      kn_rscript R/kn_l2d_gap_score_Ver2.R ${args[@]+"${args[@]}"} ;;
  *) echo "refused: unknown mode ${KN_GAP_MODE}" >&2; exit 1 ;;
esac
