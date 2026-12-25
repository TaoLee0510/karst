#!/usr/bin/env bash
# Submit the second computation of the coupling (step C.8, agent L2D_C.8s; design/D2d_COUPLING_r2.md 11.2 part (a)). In the form of hpc/l2d_cpl_job_submit_Ver3.sh (not edited):
# env.sh and the study-folder check, kn_load_hpc/kn_verify_sif, both static checks, no --supersede/--force, KN_SUPERSEDE refused, the tier and the 12 h check, the estimate line before
# sbatch (required), the add-hours monitor in qos small for 3 days. Run on the HPC login node through a login shell; it only submits, the work runs on compute nodes:
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_cpl_second_submit.sh run --label l2d_cpl_<date> --parts 11 --estimate TEXT [--mem TIER] [--time HH:MM:SS] [--dry-run]"'
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_cpl_second_submit.sh summary --label l2d_cpl_<date> --estimate TEXT --after JOBID [--dry-run]"'
#   run      an array of N tasks (one CPU each, qos xxlarge, no throttle); task K computes rows K, K+N, ... of the label's landscape table into results_hpc/l2d/<label>/second/ (job kn2_l2d_cpl_qual_second)
#   summary  one job after the array: results_hpc/l2d/<label>/second_summary/ and the verdict file log/L2d_cpl/gate_second_<label>.txt (line 1 PASS or FAIL)
# A label's second/ folder, summary and verdict are never overwritten. Needs results_hpc/l2d/<label>/tables/l2d_cpl_landscapes.tsv and the folders lib_l2d_cpl_code, lib_l2d_cpl_rvsim.
# Suggested --estimate for run: "second computation of cpl: 165 landscapes at 4,000 karyotypes in 11 tasks, 1 CPU each, about 5 s per landscape (Mac), about 0.3 CPU-h in all, 16G".
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_cpl_second_submit.sh run|summary --label l2d_cpl_<date> --estimate TEXT [--parts N] [--mem TIER] [--time HH:MM:SS] [--after JOBID] [--dry-run]"
kind="${1:?${usage}}"; shift
label=""; mem="16G"; tl="02:00:00"; estimate=""; dry=0; parts="11"; after=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    --parts) parts="${2:?}"; shift 2 ;; --after) after="${2:?}"; shift 2 ;;
    --supersede|--force) echo "refused: ${1} is not an option of stage C (a label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-C label is never overwritten)" >&2; exit 1; }
[[ "${kind}" == run || "${kind}" == summary ]] || { echo "refused: KIND ${kind} (${usage})" >&2; exit 1; }
name="kn2_l2d_cpl_qual_second"
[[ "${label}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label must be l2d_cpl_<date> (${usage})" >&2; exit 1; }
[[ "${parts}" =~ ^[0-9]+$ ]] && (( parts >= 1 && parts <= 1000 )) || { echo "refused: --parts must be 1 to 1000" >&2; exit 1; }
[[ -z "${after}" || "${after}" =~ ^[0-9]+$ ]] || { echo "refused: --after needs a job id" >&2; exit 1; }
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} )); (( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim; do [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing: run hpc/l2d_cpl_build_Ver3.sh first" >&2; exit 1; }; done
logd="log/L2d_cpl"; rd="results_hpc/l2d/${label}"
[[ -f "${rd}/tables/l2d_cpl_landscapes.tsv" ]] || { echo "refused: ${rd}/tables/l2d_cpl_landscapes.tsv is missing (run the tables job first)" >&2; exit 1; }
case "${kind}" in
  run)     [[ ! -e "${rd}/second" ]] || { echo "refused: ${rd}/second exists (a label is never overwritten)" >&2; exit 1; } ;;
  summary) [[ -d "${rd}/second" ]] || { echo "refused: ${rd}/second is missing (run the array first)" >&2; exit 1; }
           [[ ! -e "${rd}/second_summary" && ! -e "${logd}/gate_second_${label}.txt" ]] || { echo "refused: the summary or its verdict file exists (a label is never overwritten)" >&2; exit 1; } ;;
esac
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p "${logd}/submissions" "${logd}/slurm"
slog="${logd}/submissions/${stamp}__second_${kind}.txt"
ntask=1; [[ "${kind}" == run ]] && ntask="${parts}"
echo "# l2d_cpl_second_submit ${stamp}: kind ${kind}, label ${label}, memory ${mem}, time ${tl}, parts ${parts}, tasks ${ntask}" > "${slog}"
own=(R/kn_l2d_cpl_second.R hpc/l2d_cpl_second_submit.sh hpc/l2d_cpl_second_job.sh)
r_paths=(R/kn_l2d_cpl_second.R)
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; echo "${out2}"; echo "exit ${st2}"; echo "## scanned ${scanned:-?} R file(s); ${#r_paths[@]} given"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${#r_paths[@]} ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
cpu_est="at most $(( ntask * secs / 3600 )) (tasks x time limit)"
line="- ${stamp} ${name}: ${ntask} task(s), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"
{ echo "## estimate: ${line#- }"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
export KN_CPL_SECOND_MODE="${kind}" KN_CPL_LABEL="${label}" KN_CPL_SECOND_PARTS="${parts}" KN_SUPERSEDE=""          # through ALL; KN_SUPERSEDE reaches no task
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterany:${after}")
arr=(); [[ "${kind}" == run ]] && arr=(--array="1-${parts}")
job=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" ${dep[@]+"${dep[@]}"} ${arr[@]+"${arr[@]}"} --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" --export=ALL "${KN_DIR}/hpc/l2d_cpl_second_job.sh")
now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
printf '%s\t%s\tjob\tsecond_%s\t%s\tmem %s\ttime %s\n' "${job}" "${now_s}" "${kind}" "${label}" "${mem}" "${tl}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
cat "${slog}"
