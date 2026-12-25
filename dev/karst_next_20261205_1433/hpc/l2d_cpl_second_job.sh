#!/usr/bin/env bash
# Job body of hpc/l2d_cpl_second_submit.sh (step C.8, agent L2D_C.8s; design/D2d_COUPLING_r2.md 11.2 part (a)): the second computation of the coupling of every landscape
# of a label's table (R/kn_l2d_cpl_second.R), in the form of hpc/l2d_cpl_job_Ver3.sh (not edited). One CPU. Environment (--export=ALL): KN_CPL_SECOND_MODE (run|summary), KN_CPL_LABEL,
# KN_CPL_SECOND_PARTS (N, for run: the array task id is the part K). The patched libraries are read from KN_DIR (lib_l2d_cpl_code, lib_l2d_cpl_rvsim); the measure kernel is not used.
# Exit 0 only if the R script exits 0 (a summary also exits 0 on a FAIL verdict: read line 1 of the verdict file).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-C label is never overwritten)" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_CPL_SECOND_MODE:?}"; : "${KN_CPL_LABEL:?}"; KN_CPL_SECOND_PARTS="${KN_CPL_SECOND_PARTS:-1}"
[[ "${KN_CPL_LABEL}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_CPL_LABEL} is not l2d_cpl_<date>" >&2; exit 1; }
[[ "${KN_CPL_SECOND_PARTS}" =~ ^[0-9]+$ ]] && (( KN_CPL_SECOND_PARTS >= 1 )) || { echo "refused: the number of parts is not valid" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim; do [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing" >&2; exit 1; }; done
KN_LIB="${KN_DIR}/lib_l2d_cpl_rvsim"      # the patched simulators; kn_rscript passes it as RVSIM_LIB
rd="results_hpc/l2d/${KN_CPL_LABEL}"; logd="log/L2d_cpl"; mkdir -p "${logd}"
tab="${rd}/tables/l2d_cpl_landscapes.tsv"; [[ -f "${tab}" ]] || { echo "refused: ${tab} is missing" >&2; exit 1; }
export APPTAINERENV_KN_CPL_CODE="${KN_DIR}/lib_l2d_cpl_code"
echo "l2d cpl second job ${SLURM_JOB_ID:-local}${SLURM_ARRAY_TASK_ID:+_${SLURM_ARRAY_TASK_ID}} (${KN_CPL_SECOND_MODE}, ${KN_CPL_LABEL}) ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0
case "${KN_CPL_SECOND_MODE}" in
  run)
    part="${SLURM_ARRAY_TASK_ID:-1}"
    [[ "${part}" =~ ^[0-9]+$ ]] && (( part >= 1 && part <= KN_CPL_SECOND_PARTS )) || { echo "refused: part ${part} is not in 1..${KN_CPL_SECOND_PARTS}" >&2; exit 1; }
    pf="${rd}/second/second_part_${part}_of_${KN_CPL_SECOND_PARTS}.tsv"
    [[ ! -e "${pf}" ]] || { echo "refused: ${pf} exists (a part is never overwritten)" >&2; exit 1; }
    kn_rscript R/kn_l2d_cpl_second.R run "${tab}" --out "${rd}/second" --part "${part}" --of "${KN_CPL_SECOND_PARTS}" || st=1 ;;
  summary)
    v="${logd}/gate_second_${KN_CPL_LABEL}.txt"
    [[ ! -e "${rd}/second_summary" && ! -e "${v}" ]] || { echo "refused: the summary or its verdict file exists (a label is never overwritten)" >&2; exit 1; }
    kn_rscript R/kn_l2d_cpl_second.R summary "${tab}" --root "${rd}/second" --out "${rd}/second_summary" --verdict "${v}" || st=1
    echo "verdict: $(head -n 1 "${v}" 2>/dev/null || echo none)" ;;
  *) echo "refused: KN_CPL_SECOND_MODE ${KN_CPL_SECOND_MODE}" >&2; exit 1 ;;
esac
echo "l2d cpl second job: exit ${st}"
exit "${st}"
