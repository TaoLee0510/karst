#!/usr/bin/env bash
# L2D-A4s fix2: Ver3 of hpc/l2d_a4_score_job_Ver2.sh (unchanged on disk): MODE score only, the gate of the scorer (code list v3) and the third version of the scorer. Changed lines are marked `L2D-A4s fix2`.
# L2D-A4s fix1: Ver2 of hpc/l2d_a4_score_job.sh (unchanged on disk): the second versions. Changed lines are marked `L2D-A4s fix1`.
# hpc/l2d_a4_score_job_Ver3.sh -- the single job of the unit and score side of amendment 4 (line L2d): the units table or the scorer (step 1.2 part b, L2D_A4_1.2b).
# A marked copy of hpc/l2d_s6_fc_job_Ver5.sh (sha256 7061b7a90dff67c91bfccc3e9e07f511b509d7ab1103290260d4dcbd01ad9163), changed: the gate and protocol of amendment 4; two modes; no compiled study library.
#SBATCH --cpus-per-task=1
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/l2d_a4_score_gate_Ver3.sh" || exit 1   # L2D-A4s fix2
l2d_a4s_same_folder "${kn_hpc}" || exit 1
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L2D_A4_MODE:?}" "${KN_L2D_LABEL:?}" "${KN_CODE_HASH:?}"
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP APPTAINERENV_R_LIBS APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_SMALL
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
l2d_a4s_gate "${KN_DIR}" "${KN_L2D_LABEL}" || exit 1
root="results_hpc/l2d/${KN_L2D_LABEL}"
export APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"
case "${KN_L2D_A4_MODE}" in
  score) : "${KN_L2D_A4_ARGS:?}" "${KN_L2D_SLABEL:?}" "${KN_L2D_A4_PROTOCOL:?}" "${KN_L2D_A4_PROTOCOL_SHA:?}"
         [[ "${KN_L2D_A4_ARGS}" =~ ^[A-Za-z0-9_./,+\ -]+$ && "${KN_L2D_SLABEL}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: ARGS or the score label holds a bad character" >&2; exit 1; }
         [[ "${KN_L2D_A4_PROTOCOL}" == "${root}/protocol_sha256_a4s_${KN_L2D_SLABEL}.txt" ]] || { echo "refused: the protocol file's name is wrong" >&2; exit 1; }
         l2d_a4s_protocol_check "${KN_DIR}" "${KN_L2D_A4_PROTOCOL}" "${KN_L2D_A4_PROTOCOL_SHA}" || exit 1
         extra=(); read -r -a extra <<< "${KN_L2D_A4_ARGS}"
         script=R/kn_l2d_a4_score_Ver3.R; args=(--out "${root}/a4_score/${KN_L2D_SLABEL}" --protocol "${KN_L2D_A4_PROTOCOL}" "${extra[@]}"); own=("${l2d_a4s_score_files[@]}") ;;
  *) echo "refused: KN_L2D_A4_MODE ${KN_L2D_A4_MODE}" >&2; exit 1 ;;
esac
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
[[ -n "${skip_list}" ]] || { echo "refused: cannot read .KSG_CHECK_SKIP from R/kn_split_guard_check.R" >&2; exit 1; }
n_skip=0; for p in "${own[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done
n_expected=$(( ${#own[@]} - n_skip ))
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${own[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
echo "split-guard check: exit ${st2}, scanned ${scanned:-?} R file(s), ${n_expected} must be scanned"; echo "${out2}"
if [[ ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: the split-guard check failed or scanned too few files" >&2; exit 1; fi
echo "l2d_a4 job ${SLURM_JOB_ID:-local} (${KN_L2D_A4_MODE}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "l2d_a4 job: exit ${st}"
exit "${st}"
