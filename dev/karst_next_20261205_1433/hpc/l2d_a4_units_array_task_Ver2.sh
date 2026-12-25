#!/usr/bin/env bash
# L2D-A4s fix1: Ver2 of hpc/l2d_a4_units_array_task.sh (unchanged on disk): the second versions; the folder of the stored unit records (finding 2). Changed lines are marked `L2D-A4s fix1`.
# hpc/l2d_a4_units_array_task_Ver2.sh -- one task of the unit step of stage 1 of amendment 4 (line L2d): one row of the units table (step 1.2 part b, L2D_A4_1.2b).
# A marked copy of hpc/l2d_s6_fc_array_task_Ver5.sh (sha256 e2efb4e7c97ce257009cda17b924478c2da32af1ed4aa78b60e0d42b53b76672), units step only, with amendment 4's gate, protocol file and folders.
#SBATCH --cpus-per-task=1
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/l2d_a4_score_gate_Ver2.sh" || exit 1   # L2D-A4s fix1
l2d_a4s_same_folder "${kn_hpc}" || exit 1
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_TABLE:?}" "${KN_L2D_LABEL:?}" "${KN_L2D_A4_OUT:?}" "${KN_L2D_A4_UNITS_TAG:?}" "${KN_L2D_A4_PROTOCOL:?}" "${KN_L2D_A4_PROTOCOL_SHA:?}" "${KN_CODE_HASH:?}" "${KN_L2D_A4_STORED_UNITS:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP APPTAINERENV_R_LIBS APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_SMALL
[[ "${KN_L2D_A4_STORED_UNITS}" != /* && "${KN_L2D_A4_STORED_UNITS}" != *..* && "${KN_L2D_A4_STORED_UNITS}" == results_hpc/l2d/* && "$(basename "${KN_L2D_A4_STORED_UNITS}")" != "fc_units" ]] || { echo "refused: the folder of the stored unit records is wrong" >&2; exit 1; }   # L2D-A4s fix1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
l2d_a4s_gate "${KN_DIR}" "${KN_L2D_LABEL}" || exit 1
l2d_realpath() { (cd "$1" 2>/dev/null && pwd -P) || echo "$1"; }
[[ "$(l2d_realpath "${KN_L2D_A4_OUT}")" == "$(l2d_realpath "${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}")" ]] || { echo "refused: KN_L2D_A4_OUT is not ${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}" >&2; exit 1; }
[[ "${KN_L2D_A4_UNITS_TAG}" =~ ^u[0-9]+$ && "${KN_L2D_A4_PROTOCOL}" == "protocol_sha256_a4u_${KN_L2D_A4_UNITS_TAG}.txt" ]] || { echo "refused: the units tag or the protocol file's name is wrong" >&2; exit 1; }
l2d_a4s_protocol_check "${KN_DIR}" "${KN_L2D_A4_OUT}/${KN_L2D_A4_PROTOCOL}" "${KN_L2D_A4_PROTOCOL_SHA}" || exit 1
export APPTAINERENV_KN_L2D_A4_OUT="${KN_L2D_A4_OUT}" APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2" APPTAINERENV_KN_L2D_S4_ROOT="${KN_DIR}/results_hpc/l2d/l2d_s4_20261219" \
       APPTAINERENV_KN_L2D_A4_UNITS_TAG="${KN_L2D_A4_UNITS_TAG}" APPTAINERENV_KN_L2D_A4_PROTOCOL="${KN_L2D_A4_PROTOCOL}" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}"
SECONDS=0
status=0
for attempt in 1 2; do
  status=0
  kn_rscript R/kn_l2d_a4_units_own_Ver2.R "${KN_TABLE}" "${task}" --stored-units "${KN_L2D_A4_STORED_UNITS}" || status=$?   # L2D-A4s fix1
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac              # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
exit "${status}"
