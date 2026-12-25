#!/usr/bin/env bash
# L2D-A4n fix1: Ver2 of hpc/l2d_a4n_units_job.sh (which stays): the _Ver2 files of fix round 1 of step 3.1 part b are named; no other line is changed unless marked.   # L2D-A4n fix1
# L2D-A4n change (begin): new header; the original's header follows
# hpc/l2d_a4n_units_job_Ver2.sh -- one single job of the unit step of the ten new base seeds (line L2d, Amendment 4).   # L2D-A4n fix1
# A MARKED COPY of hpc/l2d_a4c_units_job_Ver2.sh (sha256 144bff07f9941d77bfe55fe0abb50bc1a887a405031fed24567dc70c19b111ac).
# Changed lines stand between `L2D-A4n change (begin)` and `(end)`; every other line is the original's.
# L2D-A4n change (end)
# L2D-A4c: a MARKED COPY of hpc/l2d_a4_score_job_Ver2.sh (sha256 b7f3284d...), stage 1's audited single job. Changed blocks are marked `L2D-A4c change`: part b's gate and three modes.
# L2D-A4n change (begin)
# hpc/l2d_a4n_units_job_Ver2.sh -- one single job of the unit step of the ten new base seeds: the units table or the unit states.   # L2D-A4n fix1
# L2D-A4c fix1: this is its Ver2 (hpc/l2d_a4n_units_job_Ver2.sh; the first stays): the _Ver2 gate and R files, the label pattern from the gate.   # L2D-A4c fix1   # L2D-A4n fix1
# L2D-A4n change (end)
#SBATCH --cpus-per-task=1
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
# L2D-A4n change (begin)
source "${kn_hpc}/hpc/l2d_a4n_units_gate_Ver2.sh" || exit 1   # L2D-A4c fix1   # L2D-A4n fix1
l2d_a4nu_same_folder "${kn_hpc}" || exit 1   # L2D-A4c change
# L2D-A4n change (end)
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L2D_A4_MODE:?}" "${KN_L2D_LABEL:?}" "${KN_CODE_HASH:?}" "${KN_L2D_A4_ASKED_SHA:?}"   # L2D-A4c change
# L2D-A4c change (begin): what arrived is what was asked for
# L2D-A4n change (begin)
[[ "$(l2d_a4nu_sha_text "${KN_L2D_A4_MODE}|${KN_L2D_LABEL}|${KN_CODE_HASH}|${KN_L2D_A4_UNITS_TAG:-}|${KN_L2D_A4_STATES_TAG:-}")" == "${KN_L2D_A4_ASKED_SHA}" ]] \
  || { echo "refused: the values of this job are not the ones that were asked for" >&2; exit 1; }
# L2D-A4n change (end)
# L2D-A4c change (end)
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP APPTAINERENV_R_LIBS APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_SMALL
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-A4n change (begin)
l2d_a4nu_gate "${KN_DIR}" "${KN_L2D_LABEL}" || exit 1   # L2D-A4c change
root="results_hpc/l2d/${KN_L2D_LABEL}"
:   # no folder of another stage is passed into the container   # L2D-A4c change
# L2D-A4c change (begin)
case "${KN_L2D_A4_MODE}" in
  make-units-tasks) [[ "${KN_L2D_LABEL}" =~ ${l2d_a4nu_label_re} ]] || { echo "refused: the label must be ${l2d_a4nu_label_word}" >&2; exit 1; }   # L2D-A4c fix1
    script=R/kn_l2d_a4n_units.R; args=(make-tasks --l2d-root "${root}"); own=("${l2d_a4nu_units_files[@]}") ;;   # L2D-A4c fix1
  states) : "${KN_L2D_A4_UNITS_TAG:?}" "${KN_L2D_A4_STATES_TAG:?}"
    [[ "${KN_L2D_LABEL}" =~ ${l2d_a4nu_label_re} ]] || { echo "refused: the label must be ${l2d_a4nu_label_word}" >&2; exit 1; }
    table="${root}/tables/${l2d_a4nu_units_table}"
    script=R/kn_l2d_a4n_states.R; args=(--l2d-root "${root}" --units-tag "${KN_L2D_A4_UNITS_TAG}" --table "${table}" --states-tag "${KN_L2D_A4_STATES_TAG}"); own=("${l2d_a4nu_states_files[@]}") ;;   # L2D-A4c fix1
  *) echo "refused: KN_L2D_A4_MODE ${KN_L2D_A4_MODE}" >&2; exit 1 ;;
esac
[[ "$(l2d_a4nu_code_hash "${KN_DIR}" "${own[@]}")" == "${KN_CODE_HASH}" ]] || { echo "refused: the code differs from the submitted one" >&2; exit 1; }
l2d_a4nu_split_check "${own[@]}" || exit 1
# L2D-A4c change (end)
echo "l2d_a4n job ${SLURM_JOB_ID:-local} (${KN_L2D_A4_MODE}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"   # L2D-A4c change
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "l2d_a4n job: exit ${st}"   # L2D-A4c change
# L2D-A4n change (end)
exit "${st}"
