#!/usr/bin/env bash
# L2D-A4c: a MARKED COPY of hpc/l2d_a4_score_job_Ver2.sh (sha256 b7f3284d...), stage 1's audited single job. Changed blocks are marked `L2D-A4c change`: part b's gate and three modes.
# hpc/l2d_a4c_units_job.sh -- one single job of part b (L2D_A4_2.1b): the units table, stage C's rows files, or the unit states.
# L2D-A4c fix1: this is its Ver2 (hpc/l2d_a4c_units_job_Ver2.sh; the first stays): the _Ver2 gate and R files, the label pattern from the gate.   # L2D-A4c fix1
#SBATCH --cpus-per-task=1
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/l2d_a4c_units_gate_Ver2.sh" || exit 1   # L2D-A4c fix1
l2d_a4cu_same_folder "${kn_hpc}" || exit 1   # L2D-A4c change
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L2D_A4_MODE:?}" "${KN_L2D_LABEL:?}" "${KN_CODE_HASH:?}" "${KN_L2D_A4_ASKED_SHA:?}"   # L2D-A4c change
# L2D-A4c change (begin): what arrived is what was asked for
[[ "$(l2d_a4cu_sha_text "${KN_L2D_A4_MODE}|${KN_L2D_LABEL}|${KN_CODE_HASH}|${KN_L2D_A4_ROWS_TAG:-}|${KN_L2D_A4_UNITS_TAG:-}|${KN_L2D_A4_STATES_TAG:-}|${KN_L2D_A4_FC_ROWS:-}|${KN_L2D_A4_FIT_ROWS:-}")" == "${KN_L2D_A4_ASKED_SHA}" ]] \
  || { echo "refused: the values of this job are not the ones that were asked for" >&2; exit 1; }
# L2D-A4c change (end)
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP APPTAINERENV_R_LIBS APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_SMALL
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
l2d_a4cu_gate "${KN_DIR}" "${KN_L2D_LABEL}" || exit 1   # L2D-A4c change
root="results_hpc/l2d/${KN_L2D_LABEL}"
export APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2" APPTAINERENV_KN_L2D_CPL_ROOT="${KN_DIR}/results_hpc/l2d/${l2d_a4c_data_label}"   # L2D-A4c change
# L2D-A4c change (begin)
case "${KN_L2D_A4_MODE}" in
  make-units-tasks) [[ "${KN_L2D_LABEL}" =~ ${l2d_a4cu_label_re} ]] || { echo "refused: the label must be ${l2d_a4cu_label_word}" >&2; exit 1; }   # L2D-A4c fix1
    script=R/kn_l2d_a4c_units_Ver2.R; args=(make-tasks --l2d-root "${root}"); own=("${l2d_a4cu_units_files[@]}") ;;   # L2D-A4c fix1
  rows) [[ "${KN_L2D_LABEL}" =~ ${l2d_a4cu_label_re} ]] || { echo "refused: the label must be ${l2d_a4cu_label_word}" >&2; exit 1; }   # L2D-A4c fix1
    : "${KN_L2D_A4_ROWS_TAG:?}"
    script=R/kn_l2d_a4c_rows_Ver2.R; args=(--l2d-root "${root}" --rows-tag "${KN_L2D_A4_ROWS_TAG}"); own=("${l2d_a4cu_rows_files[@]}")   # L2D-A4c fix1
    read -r -a fc_rows <<< "${KN_L2D_A4_FC_ROWS:-}"; read -r -a fit_rows <<< "${KN_L2D_A4_FIT_ROWS:-}"
    for f in ${fc_rows[@]+"${fc_rows[@]}"}; do args+=(--fc-rows "${f}"); done
    for f in ${fit_rows[@]+"${fit_rows[@]}"}; do args+=(--fit-rows "${f}"); done ;;
  states) : "${KN_L2D_A4_UNITS_TAG:?}" "${KN_L2D_A4_STATES_TAG:?}"
    if [[ "${KN_L2D_LABEL}" =~ ${l2d_a4cu_own_label_re} ]]; then table="${root}/tables/tasks_l2d_a4o_units.tsv"; else table="${root}/tables/${l2d_a4cu_units_table}"; fi
    script=R/kn_l2d_a4_unit_states_Ver2.R; args=(--l2d-root "${root}" --units-tag "${KN_L2D_A4_UNITS_TAG}" --table "${table}" --states-tag "${KN_L2D_A4_STATES_TAG}"); own=("${l2d_a4cu_states_files[@]}") ;;   # L2D-A4c fix1
  *) echo "refused: KN_L2D_A4_MODE ${KN_L2D_A4_MODE}" >&2; exit 1 ;;
esac
[[ "$(l2d_a4cu_code_hash "${KN_DIR}" "${own[@]}")" == "${KN_CODE_HASH}" ]] || { echo "refused: the code differs from the submitted one" >&2; exit 1; }
l2d_a4cu_split_check "${own[@]}" || exit 1
# L2D-A4c change (end)
echo "l2d_a4c job ${SLURM_JOB_ID:-local} (${KN_L2D_A4_MODE}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"   # L2D-A4c change
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "l2d_a4c job: exit ${st}"   # L2D-A4c change
exit "${st}"
