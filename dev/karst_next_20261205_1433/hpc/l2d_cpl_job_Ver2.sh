#!/usr/bin/env bash
# Ver2 of hpc/l2d_cpl_job.sh (which is unchanged), fix round L2D_C.6afix of audit L2D_C.6a (changed lines carry `L2D_C.6afix`): no card option and no card variable (finding 2), the measure kernel's folder is required (finding 5), the other Ver2 file names.   # L2D_C.6afix
# The job body of hpc/l2d_cpl_job_submit_Ver2.sh (sbatch, qos xxlarge; jobs kn2_l2d_cpl_qual_tables, kn2_l2d_cpl_qual_sum, kn2_l2d_cpl_qual_ds), step C.4. In the form of code A's hpc/l2d_cpl_gates_job_Ver3.sh   # L2D_C.6afix
# (not edited). Environment (--export=ALL): KN_CPL_JOB (tables|qualsum|qualds) KN_CPL_LABEL KN_CPL_BLOCK KN_CPL_NSOLVE KN_CPL_STAGE. The span check of the design note reads a real-data card file and is NOT part of this line (Tao, 2026-12-20, 3a): the job refuses a KN_CPL_CARD.   # L2D_C.6afix
# The R scripts run the PATCHED simulators and landscape code (lib_l2d_cpl_rvsim, lib_l2d_cpl_code under KN_DIR). Exit 0 only if the job's own verdict is good; a stop S-C2 (note 12.1) or a failed gate is exit 1.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-C label is never overwritten)" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_CPL_JOB:?}"; : "${KN_CPL_LABEL:?}"; KN_CPL_BLOCK="${KN_CPL_BLOCK:-41}"; KN_CPL_NSOLVE="${KN_CPL_NSOLVE:-4000}"; KN_CPL_STAGE="${KN_CPL_STAGE:-main}"   # L2D_C.6afix
[[ -z "${KN_CPL_CARD:-}" ]] || { echo "refused: KN_CPL_CARD is set: the span check that reads a real-data card file is not part of this line (Tao, 2026-12-20, 3a)" >&2; exit 1; }   # L2D_C.6afix
[[ "${KN_CPL_LABEL}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_CPL_LABEL} is not l2d_cpl_<date>" >&2; exit 1; }
[[ "${KN_CPL_BLOCK}" =~ ^[0-9]+$ && "${KN_CPL_NSOLVE}" =~ ^[0-9]+$ && "${KN_CPL_STAGE}" =~ ^(main|timing)$ ]] || { echo "refused: block, n-solve or stage is not valid" >&2; exit 1; }
# the check of the card path was here (removed, finding 2: the job refuses a KN_CPL_CARD above)   # L2D_C.6afix
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_measure; do [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing" >&2; exit 1; }; done   # L2D_C.6afix
KN_LIB="${KN_DIR}/lib_l2d_cpl_rvsim"      # the patched simulators; kn_rscript passes it as RVSIM_LIB
rd="results_hpc/l2d/${KN_CPL_LABEL}"; logd="log/L2d_cpl"; mkdir -p "${logd}"
export APPTAINERENV_KN_CPL_CODE="${KN_DIR}/lib_l2d_cpl_code" APPTAINERENV_KN_L2D_CPL_POPULATIONS="${KN_DIR}/${rd}/populations" APPTAINERENV_KN_L2D_CPL_DATASETS="${KN_DIR}/${rd}/datasets" \
       APPTAINERENV_KN_L2D_CPL_TRUTH="${KN_DIR}/${rd}/truths" APPTAINERENV_KN_L2D_CPL_QUAL="${KN_DIR}/${rd}/qual"
echo "l2d cpl job ${SLURM_JOB_ID:-local} (${KN_CPL_JOB}, ${KN_CPL_LABEL}) ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0
case "${KN_CPL_JOB}" in
  tables)
    [[ ! -e "${rd}/tables" ]] || { echo "refused: ${rd}/tables exists (a label is never overwritten)" >&2; exit 1; }
    kn_rscript R/kn_l2d_cpl_tables_Ver2.R "${rd}/tables" --block "${KN_CPL_BLOCK}" --n-solve "${KN_CPL_NSOLVE}" --stage "${KN_CPL_STAGE}" || st=1 ;;   # L2D_C.6afix
  qualsum)
    v="${logd}/gate_qual_${KN_CPL_LABEL}.txt"
    [[ ! -e "${rd}/qual_summary" && ! -e "${v}" ]] || { echo "refused: the summary or its verdict file exists (a label is never overwritten)" >&2; exit 1; }
    kn_rscript R/kn_l2d_cpl_qualify_Ver2.R summary "${rd}/tables/l2d_cpl_landscapes.tsv" --root "${rd}/qual" --out "${rd}/qual_summary" --verdict "${v}" || st=1   # L2D_C.6afix
    echo "verdict: $(head -n 1 "${v}" 2>/dev/null || echo none)" ;;
  qualds)
    [[ ! -e "${rd}/qual_dataset" ]] || { echo "refused: ${rd}/qual_dataset exists (a label is never overwritten)" >&2; exit 1; }
    echo "span check: not part of this line (Tao, 2026-12-20, 3a)"   # L2D_C.6afix
    kn_rscript R/kn_l2d_cpl_qualify_Ver2.R dataset "${rd}/tables/l2d_cpl_datasets.tsv" --populations "${rd}/populations" --out "${rd}/qual_dataset" || st=1 ;;   # L2D_C.6afix
  *) echo "refused: KN_CPL_JOB ${KN_CPL_JOB}" >&2; exit 1 ;;
esac
echo "l2d cpl job: exit ${st}"
exit "${st}"
