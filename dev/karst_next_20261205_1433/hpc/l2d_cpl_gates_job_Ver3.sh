#!/usr/bin/env bash
# Ver3 of hpc/l2d_cpl_gates_job_Ver2.sh (which is unchanged), fix round L2D_C.6afix of audit L2D_C.6a (changed lines carry `L2D_C.6afix`): the names of the replaced files only; nothing else.   # L2D_C.6afix
# Ver2 of l2d_cpl_gates_job.sh (which is unchanged), fix round of step C.3: the job body of hpc/l2d_cpl_gates_submit_Ver3.sh (sbatch, qos xxlarge, job   # L2D_C.6afix
# kn2_l2d_cpl_gates), in the form of hpc/l2d_s6_job_Ver3.sh. The old-path gate in its modes (the reference library and the patched one run in separate
# processes), then the law gate. Exit 0 only if both verdicts are PASS; a failure of either is stop S-C2 for the main session.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-C label is never overwritten)" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_CPL_LABEL:?}"; : "${KN_CPL_TASKS:?}"; KN_CPL_LANDSCAPES="${KN_CPL_LANDSCAPES:-}"
[[ "${KN_CPL_LABEL}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_CPL_LABEL} is not l2d_cpl_<date>" >&2; exit 1; }
re_path='^[A-Za-z0-9_./-]+$'
for x in "${KN_CPL_TASKS}" "${KN_CPL_LANDSCAPES}"; do
  [[ -z "${x}" ]] && continue
  [[ "${x}" =~ ${re_path} && "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ${x} must be a relative path under KN_DIR" >&2; exit 1; }
done
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim; do
  [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing" >&2; exit 1; }
done
out="results_hpc/l2d/${KN_CPL_LABEL}/c7gates"; logd="log/L2d_cpl"; v_old="${logd}/gate_old_path_${KN_CPL_LABEL}.txt"; v_law="${logd}/gate_law_${KN_CPL_LABEL}.txt"
[[ ! -e "${out}" && ! -e "${v_old}" && ! -e "${v_law}" ]] || { echo "refused: ${out} or a verdict file exists (a label is never overwritten)" >&2; exit 1; }
mkdir -p "${out}" "${logd}"
g="R/kn_l2d_cpl_gate_old_Ver2.R"
echo "l2d cpl job ${SLURM_JOB_ID:-local} (gates, ${KN_CPL_LABEL}): ${g} and R/kn_l2d_cpl_gate_law.R ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0
kn_rscript "${g}" --mode values --side old --home lib_l2d_cpl_ref_code --lib lib_l2d_cpl_ref_rvsim --tasks "${KN_CPL_TASKS}" --out "${out}/old_path" || st=1
kn_rscript "${g}" --mode values --side new --home lib_l2d_cpl_code --lib lib_l2d_cpl_rvsim --tasks "${KN_CPL_TASKS}" --out "${out}/old_path" || st=1
kn_rscript "${g}" --mode population --home lib_l2d_cpl_code --lib lib_l2d_cpl_rvsim --tasks "${KN_CPL_TASKS}" --out "${out}/old_path" || st=1
# diagnostic only, not part of any verdict: the same populations re-run with the REFERENCE library. If the patched library misses a stored population and the reference
# library misses it too, the stored population came from another build of the simulators and not from the patch (C.7 reads both result files).
kn_rscript "${g}" --mode population --home lib_l2d_cpl_ref_code --lib lib_l2d_cpl_ref_rvsim --tasks "${KN_CPL_TASKS}" --out "${out}/old_path_ref" || echo "diagnostic run with the reference library failed (not a verdict)" >&2
kn_rscript "${g}" --mode compare --out "${out}/old_path" --verdict "${v_old}" || st=1
law=(R/kn_l2d_cpl_gate_law.R --out "${out}/law" --verdict "${v_law}"); [[ -z "${KN_CPL_LANDSCAPES}" ]] || law+=(--landscapes "${KN_CPL_LANDSCAPES}")
kn_rscript "${law[@]}" || st=1
echo "verdicts: $(head -n 1 "${v_old}" 2>/dev/null || echo none) (old path), $(head -n 1 "${v_law}" 2>/dev/null || echo none) (law)"
echo "l2d cpl job: exit ${st}"
exit "${st}"
