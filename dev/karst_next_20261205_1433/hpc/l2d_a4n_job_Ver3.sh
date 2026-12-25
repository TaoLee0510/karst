#!/usr/bin/env bash
# L2D-A4n fix2: hpc/l2d_a4n_job_Ver3.sh is a new version of hpc/l2d_a4n_job_Ver2.sh (sha256 6893ff999af7eedab89e349678b2510988c257cce908e2a68078fb274a986989), which is unchanged. Changed and new lines carry `L2D-A4n fix2`.
# L2D-A4n fix2: every job refuses when design/tables/t0_candidates.tsv exists; the tables job prints the source of the candidates of t0 and stops unless built in; the completeness job claims its attempt first (F2); the _Ver3 gate.
# L2D-A4n fix1: hpc/l2d_a4n_job_Ver2.sh is a new version of hpc/l2d_a4n_job.sh (sha256 9038a5a3d1431b3fb615832055b09ab65106787f96ce1cdbc1ee87004e27d527), which is unchanged. Changed and new lines carry `L2D-A4n fix1`.
# L2D-A4n fix1: repeatable completeness and newest-attempt count gate (M1), the protocol list checked (S2), exit 20 or 1 named in the last line (remark 4), the restart refusal (remark 8), the header (remark 2).
# hpc/l2d_a4n_job.sh -- L2D-A4n change: marked copy of hpc/l2d_cpl_job_Ver3.sh (sha256 ea0c848772109ea752a6387c0c0a2efd181bc56935d9106e0e6c06c2f00db78c), step L2D_A4_3.1a. The original is unchanged. Every changed line is marked `L2D-A4n change`.
# hpc/l2d_a4n_job.sh -- the single jobs of stage 3, part a, of Amendment 4 (line L2d, step L2D_A4_3.1a). The comments below are the original's; the modes, labels, names, gate and protocol are changed in the marked lines.   # L2D-A4n change
# Modes (KN_A4N_JOB): seeds (the seed check alone; no gate, no protocol), tables, qualsum, complete, countgate. A missed gate (count gate S-A4-3, qualification gates, completeness FAIL, or a stop S-A4-1: seed hit, block in use, third replacement) is exit 20; a crash or a refusal is exit 1; the last line names which.   # L2D-A4n change   # L2D-A4n fix1
# The job body of hpc/l2d_a4n_job_submit_Ver3.sh (sbatch, the queue of hpc/l2d_a4n_settings.sh; jobs kn2_l2d_a4n_seeds, _tables, _qualsum, _complete, _countgate).   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
# (not edited). Environment (--export=ALL): KN_A4N_JOB (seeds|tables|qualsum|complete|countgate) KN_L2D_LABEL KN_A4N_PROTOCOL_SHA. The span check of the design note reads a real-data card file and is NOT part of this line (Tao, 2026-12-20, 3a): there is no card option, this job does not look at KN_CPL_CARD, and the R qualification script refuses --card.   # L2D_C.6afix   # L2D-A4n change   # L2D-A4n fix1
# The R scripts run the PATCHED simulators and landscape code (lib_l2d_cpl_rvsim, lib_l2d_cpl_code under KN_DIR). Exit 0 only if the verdict of the job is good.   # L2D-A4n change   # L2D-A4n fix1
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
named=0   # an exit before the last line below is a refusal or a crash, never a missed gate   # L2D-A4n fix1
trap 'rc_=$?; [[ ${named} -eq 1 ]] || echo "l2d a4n job: exit ${rc_}: CRASH or refusal before a verdict (not a missed gate)"' EXIT   # L2D-A4n fix1
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label of this stage is never overwritten)" >&2; exit 1; }   # L2D-A4n change
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/l2d_a4n_gate_Ver3.sh" || exit 1   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
: "${KN_A4N_JOB:?}"; : "${KN_L2D_LABEL:?}"   # L2D-A4n change
l2d_a4n_label_ok "${KN_L2D_LABEL}" || { echo "refused: the label ${KN_L2D_LABEL} is not ${l2d_a4n_label_word}" >&2; exit 1; }   # L2D-A4n change
case "${KN_A4N_JOB}" in seeds|tables|qualsum|complete|countgate) ;; *) echo "refused: KN_A4N_JOB ${KN_A4N_JOB}" >&2; exit 1 ;; esac   # L2D-A4n change
# the completeness job claims an attempt folder HERE, before anything below can fail (finding F2 of the re-check)   # L2D-A4n fix2
[[ "${KN_A4N_JOB}" != complete || ! -d "${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}" ]] || l2d_a4n_claim_attempt "${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}" || exit 1   # L2D-A4n fix2
# L2D-A4n change: removed the card and gate-task checks (no card option or gate-task mode here)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# every job of this stage: design/tables/t0_candidates.tsv must be ABSENT in this stage (brief L2D_A4_3.1a_fix2)   # L2D-A4n fix2
l2d_a4n_absent_ok "${KN_DIR}" || exit 1   # L2D-A4n fix2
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
rc=0   # the exit status of the R script (or 1 for a refusal inside this job)   # L2D-A4n fix1
rlog="${logd}/submissions/${SLURM_JOB_ID:-local}__${KN_A4N_JOB}__r.txt"; mkdir -p "${logd}/submissions"   # seeds and tables: the R output is kept, to tell a stop S-A4-1 from a crash   # L2D-A4n fix1
case "${KN_A4N_JOB}" in   # L2D-A4n change
  seeds)   # L2D-A4n change
    [[ ! -e "${rd}/seed_check" && ! -e "${rd}/tables" ]] || { echo "refused: ${rd}/seed_check or ${rd}/tables exists (a label is never overwritten)" >&2; exit 1; }   # L2D-A4n change
    kn_rscript R/kn_l2d_a4n_tables.R "${rd}/seed_check" --seeds-only 2>&1 | tee "${rlog}" || rc=$?   # L2D-A4n fix1
    if [[ ${rc} -ne 0 ]] && grep -q "STOP S-A4-1" "${rlog}"; then rc=${l2d_a4n_exit_gate}; fi ;;   # L2D-A4n fix1
  tables)   # L2D-A4n change
    if [[ -e "${rd}/tables" || -e "${rd}/${l2d_a4n_protocol_name}" ]]; then   # L2D-A4n fix1
      echo "refused: ${rd}/tables or ${rd}/${l2d_a4n_protocol_name} exists (a label is never overwritten). Restart count of this job: ${SLURM_RESTART_COUNT:-0}. The main session must look at: (1) ${rd}/tables: ${#l2d_a4n_tables[@]} files are expected, each with the sha256 that l2d_a4n_manifest.tsv gives; (2) ${rd}/${l2d_a4n_protocol_name}: present or not; (3) the out and err files of this job in ${logd}/slurm, and sacct -D for a restart after a node failure. No script removes or overwrites anything; no array of this label can run without the protocol file." >&2   # L2D-A4n fix1
      exit 1   # L2D-A4n fix1
    fi   # L2D-A4n fix1
    # what the protocol file will hold, apart from the tables, is listed and read BEFORE anything is written: an unreadable file must not leave tables without a protocol file   # L2D-A4n fix1
    l2d_a4n_protocol_expected "${KN_DIR}" > /dev/null || exit 1   # L2D-A4n fix1
    listed="$(l2d_a4n_protocol_files "${KN_DIR}" "${KN_L2D_LABEL}")" || { echo "refused: the protocol file list could not be taken; nothing is written" >&2; exit 1; }   # L2D-A4n fix1
    while IFS= read -r p; do   # L2D-A4n fix1
      [[ "${p}" == "${rd}/tables/"* ]] || ( cd "${KN_DIR}" && l2d_a4n_sha "${p}" > /dev/null ) || { echo "refused: a file of the protocol list cannot be read: ${p}; nothing is written" >&2; exit 1; }   # L2D-A4n fix1
    done <<< "${listed}"   # L2D-A4n fix1
    # the source of the candidates of t0 that the design reader returns, printed; anything but the built-in constants stops the job before anything is written   # L2D-A4n fix2
    kn_rscript R/kn_l2d_a4n_t0_source.R 2>&1 | tee "${rlog%.txt}_t0.txt" || { echo "refused: the candidates of t0 of the design reader could not be confirmed as the built-in constants; nothing is written" >&2; exit 1; }   # L2D-A4n fix2
    kn_rscript R/kn_l2d_a4n_tables.R "${rd}/tables" 2>&1 | tee "${rlog}" || rc=$?   # L2D-A4n change   # L2D-A4n fix1
    if [[ ${rc} -ne 0 ]] && grep -q "STOP S-A4-1" "${rlog}"; then rc=${l2d_a4n_exit_gate}; fi   # L2D-A4n fix1
    if [[ ${rc} -eq 0 ]]; then   # the data protocol of the label: made once, after the tables   # L2D-A4n change   # L2D-A4n fix1
      # the list with its exit status, and its length against a count taken by itself   # L2D-A4n fix1
      n_exp="$(l2d_a4n_protocol_expected "${KN_DIR}")" || rc=1   # L2D-A4n fix1
      listed="$(l2d_a4n_protocol_files "${KN_DIR}" "${KN_L2D_LABEL}")" || { echo "refused: the protocol file list could not be taken; no protocol file is written" >&2; rc=1; }   # L2D-A4n fix1
      protocol_list=(); while IFS= read -r p; do [[ -z "${p}" ]] || protocol_list+=("${p}"); done <<< "${listed}"   # L2D-A4n fix1
      if [[ ${rc} -eq 0 && ${#protocol_list[@]} -ne ${n_exp} ]]; then echo "refused: the protocol file list holds ${#protocol_list[@]} files, ${n_exp} expected; no protocol file is written" >&2; rc=1; fi   # L2D-A4n fix1
      if [[ ${rc} -eq 0 ]]; then l2d_a4n_protocol_make "${KN_DIR}" "${KN_DIR}/${rd}/${l2d_a4n_protocol_name}" "${protocol_list[@]}" || rc=1; fi   # L2D-A4n fix1
      [[ ${rc} -ne 0 ]] || echo "protocol ${rd}/${l2d_a4n_protocol_name}: $(wc -l < "${rd}/${l2d_a4n_protocol_name}" | tr -d ' ') files (expected ${n_exp}), sha256 $(l2d_a4n_sha1 "${rd}/${l2d_a4n_protocol_name}")"   # L2D-A4n change   # L2D-A4n fix1
    fi ;;   # L2D-A4n change
  qualsum)   # L2D-A4n change
    v="${logd}/gate_qual_${KN_L2D_LABEL}.txt"   # L2D-A4n change
    [[ ! -e "${rd}/qual_summary" && ! -e "${v}" ]] || { echo "refused: the summary or its verdict file exists (a label is never overwritten)" >&2; exit 1; }   # L2D-A4n change
    kn_rscript R/kn_l2d_a4n_qualify_Ver2.R summary "${rd}/tables/l2d_a4n_landscapes.tsv" --root "${rd}/qual" --out "${rd}/qual_summary" --verdict "${v}" || rc=$?   # L2D-A4n change   # L2D-A4n fix1
    echo "verdict: $(head -n 1 "${v}" 2>/dev/null || echo none)" ;;   # L2D-A4n change
  complete)   # L2D-A4n change
    # no refusal of an existing checks folder: every run claims its own checks/attempt_NNN (the R script prints its name)   # L2D-A4n fix1
    kn_rscript R/kn_l2d_a4n_complete_Ver2.R "${rd}" || rc=$? ;;   # L2D-A4n change   # L2D-A4n fix1
  countgate)   # L2D-A4n change
    [[ ! -e "${rd}/count_gate" ]] || { echo "refused: ${rd}/count_gate exists (a label is never overwritten)" >&2; exit 1; }   # L2D-A4n change
    l2d_a4n_completeness_pass "${rd}" || exit 1   # L2D-A4n fix1
    kn_rscript R/kn_l2d_a4n_count_gate_Ver2.R "${rd}" || rc=$? ;;   # L2D-A4n change   # L2D-A4n fix1
esac
named=1   # L2D-A4n fix1
case "${rc}" in   # L2D-A4n fix1
  0) echo "l2d a4n job: exit 0 (${KN_A4N_JOB}: done, no gate missed)"; exit 0 ;;   # L2D-A4n fix1
  "${l2d_a4n_exit_gate}") echo "l2d a4n job: exit ${l2d_a4n_exit_gate}: MISSED GATE (${KN_A4N_JOB}); read its verdict or its stop line"; exit "${l2d_a4n_exit_gate}" ;;   # L2D-A4n fix1
  *) echo "l2d a4n job: exit 1: CRASH or refusal (${KN_A4N_JOB}, R exit ${rc}); not a missed gate, not a verdict"; exit 1 ;;   # L2D-A4n fix1
esac   # L2D-A4n fix1
