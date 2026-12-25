#!/usr/bin/env bash
# hpc/l2d_a4n_job.sh -- L2D-A4n change: marked copy of hpc/l2d_cpl_job_Ver3.sh (sha256 ea0c848772109ea752a6387c0c0a2efd181bc56935d9106e0e6c06c2f00db78c), step L2D_A4_3.1a. The original is unchanged. Every changed line is marked `L2D-A4n change`.
# hpc/l2d_a4n_job.sh -- the single jobs of stage 3, part a, of Amendment 4 (line L2d, step L2D_A4_3.1a). The comments below are the original's; the modes, labels, names, gate and protocol are changed in the marked lines.   # L2D-A4n change
# Modes (KN_A4N_JOB): seeds (the seed check alone; no gate, no protocol), tables, qualsum, complete, countgate. A missed count gate (S-A4-3), a seed-check hit or a third replacement (S-A4-1) is exit 1.   # L2D-A4n change
# The job body of hpc/l2d_a4n_job_submit.sh (sbatch, the queue of hpc/l2d_a4n_settings.sh; jobs kn2_l2d_a4n_seeds, _tables, _qualsum, _complete, _countgate).   # L2D-A4n change
# (not edited). Environment (--export=ALL): KN_A4N_JOB (seeds|tables|qualsum|complete|countgate) KN_L2D_LABEL KN_A4N_PROTOCOL_SHA. The span check of the design note reads a real-data card file and is NOT part of this line (Tao, 2026-12-20, 3a): the job refuses a KN_CPL_CARD.   # L2D_C.6afix   # L2D-A4n change
# The R scripts run the PATCHED simulators and landscape code (lib_l2d_cpl_rvsim, lib_l2d_cpl_code under KN_DIR). Exit 0 only if the verdict of the job is good; a stop of the seed check, of the replacement cap or of the count gate, or a failed gate, is exit 1.   # L2D-A4n change
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label of this stage is never overwritten)" >&2; exit 1; }   # L2D-A4n change
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/l2d_a4n_gate.sh" || exit 1   # L2D-A4n change
: "${KN_A4N_JOB:?}"; : "${KN_L2D_LABEL:?}"   # L2D-A4n change
l2d_a4n_label_ok "${KN_L2D_LABEL}" || { echo "refused: the label ${KN_L2D_LABEL} is not ${l2d_a4n_label_word}" >&2; exit 1; }   # L2D-A4n change
case "${KN_A4N_JOB}" in seeds|tables|qualsum|complete|countgate) ;; *) echo "refused: KN_A4N_JOB ${KN_A4N_JOB}" >&2; exit 1 ;; esac   # L2D-A4n change
# L2D-A4n change: removed the card and gate-task checks (no card option or gate-task mode here)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
for d in "${l2d_a4n_libs[@]}"; do [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing" >&2; exit 1; }; done   # L2D-A4n change
KN_LIB="${KN_DIR}/lib_l2d_cpl_rvsim"      # the patched simulators; kn_rscript passes it as RVSIM_LIB
rd="results_hpc/l2d/${KN_L2D_LABEL}"; logd="${l2d_a4n_logd}"; mkdir -p "${logd}"   # L2D-A4n change
export APPTAINERENV_KN_CPL_CODE="${KN_DIR}/lib_l2d_cpl_code" APPTAINERENV_KN_L2D_CPL_POPULATIONS="${KN_DIR}/${rd}/populations" APPTAINERENV_KN_L2D_CPL_DATASETS="${KN_DIR}/${rd}/datasets" \
       APPTAINERENV_KN_L2D_CPL_TRUTH="${KN_DIR}/${rd}/truths" APPTAINERENV_KN_L2D_CPL_QUAL="${KN_DIR}/${rd}/qual"
echo "l2d a4n job ${SLURM_JOB_ID:-local} (${KN_A4N_JOB}, ${KN_L2D_LABEL}) ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"   # L2D-A4n change
# the gate and the data protocol first (the seed check alone needs neither)   # L2D-A4n change
if [[ "${KN_A4N_JOB}" != seeds ]]; then   # L2D-A4n change
  l2d_a4n_gate "${KN_DIR}" "${KN_L2D_LABEL}" || exit 1   # L2D-A4n change
  [[ "${KN_A4N_JOB}" == tables ]] || { : "${KN_A4N_PROTOCOL_SHA:?}"; l2d_a4n_job_protocol "${KN_DIR}" "${KN_L2D_LABEL}" "${KN_A4N_PROTOCOL_SHA}" "${rd}/tables/l2d_a4n_datasets.tsv" || exit 1; }   # L2D-A4n change
fi   # L2D-A4n change
st=0   # L2D-A4n change
case "${KN_A4N_JOB}" in   # L2D-A4n change
  seeds)   # L2D-A4n change
    [[ ! -e "${rd}/seed_check" && ! -e "${rd}/tables" ]] || { echo "refused: ${rd}/seed_check or ${rd}/tables exists (a label is never overwritten)" >&2; exit 1; }   # L2D-A4n change
    kn_rscript R/kn_l2d_a4n_tables.R "${rd}/seed_check" --seeds-only || st=1 ;;   # L2D-A4n change
  tables)   # L2D-A4n change
    [[ ! -e "${rd}/tables" && ! -e "${rd}/${l2d_a4n_protocol_name}" ]] || { echo "refused: ${rd}/tables or its protocol file exists (a label is never overwritten)" >&2; exit 1; }   # L2D-A4n change
    kn_rscript R/kn_l2d_a4n_tables.R "${rd}/tables" || st=1   # L2D-A4n change
    if [[ ${st} -eq 0 ]]; then   # the data protocol of the label: made once, after the tables   # L2D-A4n change
      protocol_list=(); while IFS= read -r p; do protocol_list+=("${p}"); done < <(l2d_a4n_protocol_files "${KN_DIR}" "${KN_L2D_LABEL}")   # L2D-A4n change
      l2d_a4n_protocol_make "${KN_DIR}" "${KN_DIR}/${rd}/${l2d_a4n_protocol_name}" "${protocol_list[@]}" || st=1   # L2D-A4n change
      [[ ${st} -ne 0 ]] || echo "protocol ${rd}/${l2d_a4n_protocol_name}: $(wc -l < "${rd}/${l2d_a4n_protocol_name}" | tr -d ' ') files, sha256 $(l2d_a4n_sha1 "${rd}/${l2d_a4n_protocol_name}")"   # L2D-A4n change
    fi ;;   # L2D-A4n change
  qualsum)   # L2D-A4n change
    v="${logd}/gate_qual_${KN_L2D_LABEL}.txt"   # L2D-A4n change
    [[ ! -e "${rd}/qual_summary" && ! -e "${v}" ]] || { echo "refused: the summary or its verdict file exists (a label is never overwritten)" >&2; exit 1; }   # L2D-A4n change
    kn_rscript R/kn_l2d_a4n_qualify.R summary "${rd}/tables/l2d_a4n_landscapes.tsv" --root "${rd}/qual" --out "${rd}/qual_summary" --verdict "${v}" || st=1   # L2D-A4n change
    echo "verdict: $(head -n 1 "${v}" 2>/dev/null || echo none)" ;;   # L2D-A4n change
  complete)   # L2D-A4n change
    [[ ! -e "${rd}/checks" ]] || { echo "refused: ${rd}/checks exists (a label is never overwritten)" >&2; exit 1; }   # L2D-A4n change
    kn_rscript R/kn_l2d_a4n_complete.R "${rd}" || st=1 ;;   # L2D-A4n change
  countgate)   # L2D-A4n change
    [[ ! -e "${rd}/count_gate" ]] || { echo "refused: ${rd}/count_gate exists (a label is never overwritten)" >&2; exit 1; }   # L2D-A4n change
    [[ "$(head -n 1 "${rd}/checks/completeness_verdict.txt" 2>/dev/null || true)" == PASS ]] || { echo "refused: the completeness verdict of ${rd} is not PASS (run the complete job first)" >&2; exit 1; }   # L2D-A4n change
    kn_rscript R/kn_l2d_a4n_count_gate.R "${rd}" || st=1 ;;   # L2D-A4n change
esac
echo "l2d a4n job: exit ${st}"   # L2D-A4n change
exit "${st}"
