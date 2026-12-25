#!/usr/bin/env bash
# Ver3 of hpc/l2d_cpl_job_submit_Ver2.sh (which is unchanged), step C.7t (changed lines carry `L2D_C.7t`): the KIND gate_tasks (R/kn_l2d_cpl_gate_tasks.R: the task tables of the old-path gate and the law gate, through the split guard, into results_hpc/l2d/<label>/gate_tasks/; no library needed), the Ver3 names of the two job files. Nothing else is changed.   # L2D_C.7t
# Ver2 of hpc/l2d_cpl_job_submit.sh (which is unchanged), fix round L2D_C.6afix of audit L2D_C.6a (changed lines carry `L2D_C.6afix`): no --card option (finding 2), the measure kernel's folder is required (finding 5), the other Ver2 file names.   # L2D_C.6afix
# Submit one single job of stage C of line L2d (step C.4; design/D2d_COUPLING_r2.md 12.1, 15.4, 11.2 to 11.5, 11.7). In the form of code A's hpc/l2d_cpl_gates_submit_Ver3.sh (not edited): env.sh and the   # L2D_C.6afix
# study-folder check, kn_load_hpc/kn_verify_sif, both static checks, no --supersede/--force, KN_SUPERSEDE refused, the tier and the 12 h check, the estimate line before sbatch, the add-hours monitor as COMMON gives it.
# Run on the HPC login node through a login shell; it only submits, the work runs on a compute node (hpc/l2d_cpl_job_Ver3.sh):   # L2D_C.7t
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_cpl_job_submit_Ver3.sh KIND --label l2d_cpl_<date> --estimate TEXT [--mem TIER] [--time HH:MM:SS] [--block 41] [--n-solve 4000] [--stage main|timing] [--after JOBID] [--dry-run]"'   # L2D_C.7t
#   KIND    tables   the seed check, the truth-only selection of the 15 base seeds, the landscape records, the four design tables of stage C, the seed-check and selection tables, the manifest:
#                    R/kn_l2d_cpl_tables_Ver2.R into results_hpc/l2d/<label>/tables/ (job kn2_l2d_cpl_qual_tables). A stop S-C2 of note 12.1 (more than 3 of 15 replaced for a truth-only reason, no reserve left) ends the job   # L2D_C.6afix
#                    with exit 1 after the selection table is written.
#           qualsum  the gates 11.2 to 11.5 over the results of the qual array (job kn2_l2d_cpl_qual_sum): verdict file log/L2d_cpl/gate_qual_<label>.txt (first line PASS or FAIL), tables in results_hpc/l2d/<label>/qual_summary/
#           gate_tasks  the task tables of the C.7 gates (design/D2d_COUPLING_r2.md 11.0, 11.1) from the stored development landscapes and populations of the design: R/kn_l2d_cpl_gate_tasks.R into results_hpc/l2d/<label>/gate_tasks/ (job kn2_l2d_cpl_job_gate_tasks); options --pop-root REL (default results/populations), --stage-c-populations REL.tsv with --stage-c-pop-root REL (the law gate's production landscapes)   # L2D_C.7t
#           qualds   11.7: informativeness of the populations of the label, the counts of informative landscapes per condition and generator (job kn2_l2d_cpl_qual_ds); the span check of the design note reads a real-data card file and is NOT part of this line (Tao, 2026-12-20): --card is refused   # L2D_C.6afix
# A label is never overwritten (the tables job refuses if results_hpc/l2d/<label>/tables exists; a verdict file is never replaced). Logs: log/L2d_cpl/. Needs the five lib_l2d_cpl_* folders (hpc/l2d_cpl_build_Ver3.sh; the tables and   # L2D_C.6afix
# qualification jobs use lib_l2d_cpl_code and lib_l2d_cpl_rvsim).
# Suggested --estimate for tables: "design tables: 25 seeds checked, 15 to 25 seeds solved at 4,000 karyotypes, 1 CPU, about 1 to 3 CPU-h, 16G" (Mac, 400 karyotypes: about a minute for 15 seeds; the solves scale with the sample).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_cpl_job_submit_Ver3.sh tables|qualsum|qualds|gate_tasks --label l2d_cpl_<date> --estimate TEXT [--mem TIER] [--time HH:MM:SS] [--block 41] [--n-solve 4000] [--stage main|timing] [--after JOBID] [--pop-root REL] [--stage-c-populations REL.tsv --stage-c-pop-root REL] [--dry-run]"   # L2D_C.7t
kind="${1:?${usage}}"; shift
label=""; mem="16G"; tl="03:00:00"; estimate=""; dry=0; block="41"; nsolve="4000"; stage="main"; after=""   # L2D_C.6afix
pop_root="results/populations"; sc_pops=""; sc_root=""   # L2D_C.7t
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    --block) block="${2:?}"; shift 2 ;; --n-solve) nsolve="${2:?}"; shift 2 ;; --stage) stage="${2:?}"; shift 2 ;; --after) after="${2:?}"; shift 2 ;;   # L2D_C.6afix
    --pop-root) pop_root="${2:?}"; shift 2 ;; --stage-c-populations) sc_pops="${2:?}"; shift 2 ;; --stage-c-pop-root) sc_root="${2:?}"; shift 2 ;;   # L2D_C.7t
    --card|--card=*) echo "refused: --card is not an option of this line: the span check reads a real-data card file and is not run here (Tao, 2026-12-20, 3a)" >&2; exit 1 ;;   # L2D_C.6afix
    --supersede|--force) echo "refused: ${1} is not an option of stage C (a label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-C label is never overwritten)" >&2; exit 1; }
case "${kind}" in tables) name="kn2_l2d_cpl_qual_tables" ;; qualsum) name="kn2_l2d_cpl_qual_sum" ;; qualds) name="kn2_l2d_cpl_qual_ds" ;; gate_tasks) name="kn2_l2d_cpl_job_gate_tasks" ;; *) echo "refused: KIND ${kind} (${usage})" >&2; exit 1 ;; esac   # L2D_C.7t
[[ "${label}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label must be l2d_cpl_<date> (${usage})" >&2; exit 1; }
[[ "${block}" =~ ^[0-9]+$ && "${nsolve}" =~ ^[0-9]+$ && "${stage}" =~ ^(main|timing)$ ]] || { echo "refused: --block, --n-solve or --stage is not valid (${usage})" >&2; exit 1; }
# the check of the --card path was here (removed, finding 2: no option names a card)   # L2D_C.6afix
[[ -z "${after}" || "${after}" =~ ^[0-9]+$ ]] || { echo "refused: --after needs a job id" >&2; exit 1; }
# L2D_C.7t (begin)
for x in "${pop_root}" "${sc_pops}" "${sc_root}"; do
  [[ -z "${x}" ]] && continue
  [[ "${x}" =~ ^[A-Za-z0-9_./-]+$ && "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ${x} must be a relative path under KN_DIR (only A-Z a-z 0-9 _ . / - and no ..)" >&2; exit 1; }
done
[[ -z "${sc_pops}" && -z "${sc_root}" ]] || [[ -n "${sc_pops}" && -n "${sc_root}" ]] || { echo "refused: --stage-c-populations and --stage-c-pop-root go together" >&2; exit 1; }
[[ "${kind}" == gate_tasks || ( -z "${sc_pops}" && "${pop_root}" == results/populations ) ]] || { echo "refused: --pop-root and --stage-c-* belong to KIND gate_tasks" >&2; exit 1; }
# L2D_C.7t (end)
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} )); (( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
[[ "${kind}" == gate_tasks ]] || for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_measure; do [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing: run hpc/l2d_cpl_build_Ver3.sh first" >&2; exit 1; }; done   # L2D_C.7t (gate_tasks needs no library)
logd="log/L2d_cpl"; rd="results_hpc/l2d/${label}"
case "${kind}" in
  tables)  [[ ! -e "${rd}/tables" ]] || { echo "refused: ${rd}/tables exists (a label is never overwritten)" >&2; exit 1; } ;;
  qualsum) [[ -f "${rd}/tables/l2d_cpl_landscapes.tsv" && -d "${rd}/qual" ]] || { echo "refused: ${rd}/tables/l2d_cpl_landscapes.tsv or ${rd}/qual is missing (run the tables job and the qual array first)" >&2; exit 1; }
           [[ ! -e "${rd}/qual_summary" && ! -e "${logd}/gate_qual_${label}.txt" ]] || { echo "refused: the summary or its verdict file exists (a label is never overwritten)" >&2; exit 1; } ;;
  qualds)  [[ -f "${rd}/tables/l2d_cpl_datasets.tsv" && -d "${rd}/populations" ]] || { echo "refused: ${rd}/tables/l2d_cpl_datasets.tsv or ${rd}/populations is missing" >&2; exit 1; }
           [[ ! -e "${rd}/qual_dataset" ]] || { echo "refused: ${rd}/qual_dataset exists (a label is never overwritten)" >&2; exit 1; } ;;
  # L2D_C.7t (begin)
  gate_tasks) [[ ! -e "${rd}/gate_tasks" ]] || { echo "refused: ${rd}/gate_tasks exists (a label is never overwritten)" >&2; exit 1; }
           [[ -d "${pop_root}" ]] || { echo "refused: the population root ${pop_root} is not a folder under ${KN_DIR}" >&2; exit 1; }
           [[ -z "${sc_pops}" || ( -f "${sc_pops}" && -d "${sc_root}" ) ]] || { echo "refused: ${sc_pops} or ${sc_root} is missing" >&2; exit 1; } ;;
  # L2D_C.7t (end)
esac
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p "${logd}/submissions" "${logd}/slurm"
slog="${logd}/submissions/${stamp}__${kind}.txt"
echo "# l2d_cpl_job_submit ${stamp}: kind ${kind}, label ${label}, memory ${mem}, time ${tl}, block ${block}, n-solve ${nsolve}, stage ${stage}, tasks 1" > "${slog}"
own=(R/kn_l2d_cpl_task_common_Ver2.R R/kn_l2d_cpl_tables_Ver2.R R/kn_l2d_cpl_qualify_Ver2.R R/kn_l2d_cpl_landscape.R R/kn_l2d_cpl_truth_task_Ver2.R hpc/l2d_cpl_job_submit_Ver3.sh hpc/l2d_cpl_job_Ver3.sh)   # L2D_C.7t (the two Ver3 names)
[[ "${kind}" != gate_tasks ]] || own+=(R/kn_l2d_cpl_gate_tasks.R)   # L2D_C.7t
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; echo "${out2}"; echo "exit ${st2}"; echo "## scanned ${scanned:-?} R file(s); ${#r_paths[@]} given"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${#r_paths[@]} ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
cpu_est="at most $(( secs / 3600 )) (tasks x time limit)"
line="- ${stamp} ${name}: 1 task(s), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"
{ echo "## estimate: ${line#- }"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
export KN_CPL_JOB="${kind}" KN_CPL_LABEL="${label}" KN_CPL_BLOCK="${block}" KN_CPL_NSOLVE="${nsolve}" KN_CPL_STAGE="${stage}" KN_CPL_POP_ROOT="${pop_root}" KN_CPL_STAGEC_POPS="${sc_pops}" KN_CPL_STAGEC_ROOT="${sc_root}" KN_SUPERSEDE=""          # through ALL; KN_SUPERSEDE reaches no task   # L2D_C.7t
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
job=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" ${dep[@]+"${dep[@]}"} --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_cpl_job_Ver3.sh")   # L2D_C.7t
now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime %s\n' "${job}" "${now_s}" "${kind}" "${label}" "${mem}" "${tl}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
cat "${slog}"
