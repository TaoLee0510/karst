#!/usr/bin/env bash
# L2D-A4n fix1: Ver2 of hpc/l2d_a4n_units_array_task.sh (which stays): the _Ver2 files of fix round 1 of step 3.1 part b are named; no other line is changed unless marked.   # L2D-A4n fix1
# L2D-A4n change (begin): new header; the original's header follows
# hpc/l2d_a4n_units_array_task_Ver2.sh -- one task of the unit array of the ten new base seeds (line L2d, Amendment 4).   # L2D-A4n fix1
# A MARKED COPY of hpc/l2d_a4c_units_array_task_Ver2.sh (sha256 83c9c2b727d5f4b074ef96c3ac1eecfe6c0b187504307c646b3f518ff72b5f87).
# Changed lines stand between `L2D-A4n change (begin)` and `(end)`; every other line is the original's.
# L2D-A4n change (end)
# L2D-A4c: a MARKED COPY of hpc/l2d_a4_units_array_task_Ver2.sh (sha256 7469d218...), stage 1's audited array task. Changed blocks are marked `L2D-A4c change`: part b's gate, the values as asked for, stage C's folder;
# no --stored-units.
# L2D-A4n change (begin)
# hpc/l2d_a4n_units_array_task_Ver2.sh -- one task of the unit step of the ten new base seeds: one row of the units table.   # L2D-A4n fix1
# L2D-A4c fix1: this is its Ver2 (hpc/l2d_a4n_units_array_task_Ver2.sh; the first stays): the _Ver2 gate and unit step, the label pattern from the gate.   # L2D-A4c fix1   # L2D-A4n fix1
# L2D-A4n change (end)
#SBATCH --cpus-per-task=1
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
# L2D-A4n change (begin)
source "${kn_hpc}/hpc/l2d_a4n_units_gate_Ver2.sh" || exit 1   # L2D-A4c fix1   # L2D-A4n fix1
l2d_a4nu_same_folder "${kn_hpc}" || exit 1   # L2D-A4c change
# L2D-A4n change (end)
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_TABLE:?}" "${KN_L2D_LABEL:?}" "${KN_L2D_A4_OUT:?}" "${KN_L2D_A4_UNITS_TAG:?}" "${KN_L2D_A4_PROTOCOL:?}" "${KN_L2D_A4_PROTOCOL_SHA:?}" "${KN_CODE_HASH:?}" "${KN_L2D_A4_ASKED:?}" "${KN_L2D_A4_ASKED_SHA:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"   # L2D-A4c change
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
# L2D-A4c change (begin): what arrived is what was asked for (a value cut on the way is refused), and this index is one of the asked list
# L2D-A4n change (begin)
[[ "$(l2d_a4nu_sha_text "${KN_TABLE}|${offset}|${KN_L2D_LABEL}|${KN_L2D_A4_OUT}|${KN_L2D_A4_UNITS_TAG}|${KN_L2D_A4_PROTOCOL}|${KN_L2D_A4_PROTOCOL_SHA}|${KN_CODE_HASH}|${KN_L2D_A4_ASKED}")" == "${KN_L2D_A4_ASKED_SHA}" ]] \
  || { echo "refused: the values of this task are not the ones that were asked for" >&2; exit 1; }
grep -qx -- "${SLURM_ARRAY_TASK_ID}" <<< "$(l2d_a4nu_expand "${KN_L2D_A4_ASKED}")" || { echo "refused: array index ${SLURM_ARRAY_TASK_ID} is not in the asked list ${KN_L2D_A4_ASKED}" >&2; exit 1; }
# L2D-A4n change (end)
# L2D-A4c change (end)
task=$(( SLURM_ARRAY_TASK_ID + offset ))
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP APPTAINERENV_R_LIBS APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_SMALL
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
# L2D-A4n change (begin)
[[ "${KN_L2D_LABEL}" =~ ${l2d_a4nu_label_re} ]] || { echo "refused: the label must be ${l2d_a4nu_label_word}" >&2; exit 1; }   # L2D-A4c fix1
l2d_a4nu_gate "${KN_DIR}" "${KN_L2D_LABEL}" || exit 1   # L2D-A4c change
# L2D-A4n change (end)
l2d_realpath() { (cd "$1" 2>/dev/null && pwd -P) || echo "$1"; }
[[ "$(l2d_realpath "${KN_L2D_A4_OUT}")" == "$(l2d_realpath "${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}")" ]] || { echo "refused: KN_L2D_A4_OUT is not ${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}" >&2; exit 1; }
[[ "${KN_L2D_A4_UNITS_TAG}" =~ ^u[0-9]+$ && "${KN_L2D_A4_PROTOCOL}" == "protocol_sha256_a4u_${KN_L2D_A4_UNITS_TAG}.txt" ]] || { echo "refused: the units tag or the protocol file's name is wrong" >&2; exit 1; }
# L2D-A4n change (begin)
l2d_a4nu_protocol_check "${KN_DIR}" "${KN_L2D_A4_OUT}/${KN_L2D_A4_PROTOCOL}" "${KN_L2D_A4_PROTOCOL_SHA}" || exit 1   # L2D-A4c change
# L2D-A4c change (begin)
export APPTAINERENV_KN_L2D_A4_OUT="${KN_L2D_A4_OUT}" \
       APPTAINERENV_KN_L2D_A4_UNITS_TAG="${KN_L2D_A4_UNITS_TAG}" APPTAINERENV_KN_L2D_A4_PROTOCOL="${KN_L2D_A4_PROTOCOL}" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}"   # L2D-A4c change
# L2D-A4n change (end)
# L2D-A4c change (end)
SECONDS=0
status=0
for attempt in 1 2; do
  status=0
# L2D-A4n change (begin)
  kn_rscript R/kn_l2d_a4n_units.R "${KN_TABLE}" "${task}" || status=$?   # L2D-A4c fix1
# L2D-A4n change (end)
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac              # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
exit "${status}"
