#!/usr/bin/env bash
# Ver3 of hpc/l2d_cpl_gates_submit_Ver2.sh (which is unchanged), fix round L2D_C.6afix of audit L2D_C.6a (changed lines carry `L2D_C.6afix`): the names of the replaced files only (the build script Ver3, this pair of scripts Ver3); nothing else.   # L2D_C.6afix
# Ver2 of l2d_cpl_gates_submit.sh (which is unchanged), fix round of step C.3: follows the form of hpc/l2d_s6_job_submit_Ver3.sh.
# Submit the old-path gate and the law gate of stage C (job kn2_l2d_cpl_gates, qos xxlarge, one task; step C.7).
# Run on the HPC login node through a login shell; it only submits, the gates run on a compute node (hpc/l2d_cpl_gates_job_Ver3.sh):   # L2D_C.6afix
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_cpl_gates_submit_Ver3.sh --label l2d_cpl_<date> --tasks REL.tsv [--landscapes REL.tsv] --estimate TEXT [--mem TIER] [--time HH:MM:SS] [--dry-run]"'   # L2D_C.6afix
#   --tasks       the task table of R/kn_l2d_cpl_gate_old_Ver2.R (columns check, task_id, condition_id, landscape_id, split, file), made through the split guard
#                 from the stored development landscapes and populations of the eight conditions of design/D2d_COUPLING_r2.md 11.0; `file` of a
#                 population is <root>/<generator>/<population_id>.rds of stage M1's population task, with its .run.tsv beside it. Relative to KN_DIR.
#   --landscapes  (optional) columns task_id, landscape_id, split, file: the production landscapes whose tables the law gate checks (11.1, last row).
# The four lib_l2d_cpl_* folders must exist (hpc/l2d_cpl_build_Ver3.sh). Results: results_hpc/l2d/<label>/c7gates/ (never overwritten; the script refuses if it exists);   # L2D_C.6afix
# verdict files: log/L2d_cpl/gate_old_path_<label>.txt and gate_law_<label>.txt (first line PASS or FAIL).
# Same form as the build submitter (env.sh and study-folder check, kn_load_hpc/kn_verify_sif, static check, no --supersede/--force, KN_SUPERSEDE refused,
# tier and 12 h check, estimate line to log/L2D_hpc_estimates.md before sbatch, the add-hours monitor as COMMON gives it).
# Suggested --estimate text (measured on the Mac, 2026-12-20: a population from 5e4 cells to day 200 runs 3.3 s in ABM-Karst and 3.2 s in ABM-alfak; the
# fitness and parts of 8 landscapes at 5,045 karyotypes in two styles take seconds; the law gate 1 s; the HPC and the container start ten times slower
# still give under 10 minutes; the time limit is 1 h, 8G for the 2e6-cell cap):
#   "old-path and law gates: 2 populations re-run, expected 0.2 CPU-h, 8G"
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_cpl_gates_submit_Ver3.sh --label l2d_cpl_<date> --tasks REL.tsv [--landscapes REL.tsv] --estimate TEXT [--mem TIER] [--time HH:MM:SS] [--dry-run]"   # L2D_C.6afix
label=""; tasks=""; landscapes=""; mem="8G"; tl="01:00:00"; estimate=""; dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --tasks) tasks="${2:?}"; shift 2 ;; --landscapes) landscapes="${2:?}"; shift 2 ;;
    --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    --supersede|--force) echo "refused: ${1} is not an option of stage C (a label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-C label is never overwritten)" >&2; exit 1; }
[[ "${label}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label must be l2d_cpl_<date> (${usage})" >&2; exit 1; }
re_path='^[A-Za-z0-9_./-]+$'
for x in "${tasks}" "${landscapes}"; do
  [[ -z "${x}" ]] && continue
  [[ "${x}" =~ ${re_path} && "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ${x} must be a relative path under KN_DIR without .. and with only [A-Za-z0-9_./-]" >&2; exit 1; }
done
[[ -n "${tasks}" ]] || { echo "refused: --tasks is required (${usage})" >&2; exit 1; }
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} )); (( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
[[ -f "${tasks}" ]] || { echo "refused: the task table ${tasks} is not a file" >&2; exit 1; }
[[ -z "${landscapes}" || -f "${landscapes}" ]] || { echo "refused: the landscape table ${landscapes} is not a file" >&2; exit 1; }
for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim; do
  [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing: run hpc/l2d_cpl_build_Ver3.sh first" >&2; exit 1; }   # L2D_C.6afix
done
out="results_hpc/l2d/${label}/c7gates"
[[ ! -e "${out}" ]] || { echo "refused: ${out} exists (a label is never overwritten)" >&2; exit 1; }
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_cpl"; mkdir -p "${logd}/submissions" "${logd}/slurm"
for v in "${logd}/gate_old_path_${label}.txt" "${logd}/gate_law_${label}.txt"; do [[ ! -e "${v}" ]] || { echo "refused: ${v} exists (a label is never overwritten)" >&2; exit 1; }; done
slog="${logd}/submissions/${stamp}__gates.txt"
echo "# l2d_cpl_gates_submit_Ver3 ${stamp}: --label ${label} --tasks ${tasks} --landscapes ${landscapes:-none}, memory ${mem}, time ${tl}, tasks 1" > "${slog}"   # L2D_C.6afix
own=(R/kn_l2d_cpl_gate_old_Ver2.R R/kn_l2d_cpl_gate_law.R R/kn_l2d_cpl_landscape.R R/kn_l2d_cpl_measure.cpp hpc/l2d_cpl_gates_submit_Ver3.sh hpc/l2d_cpl_gates_job_Ver3.sh)   # L2D_C.6afix
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done; n_expected=$(( ${#r_paths[@]} - n_skip ))
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; echo "${out2}"; echo "exit ${st2}"; echo "## scanned ${scanned:-?} R file(s); ${n_expected} must be scanned"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
cpu_est="at most $(( secs / 3600 )) (tasks x time limit)"
line="- ${stamp} kn2_l2d_cpl_gates: 1 task(s), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"
{ echo "## estimate: ${line#- }"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_l2d_cpl_gates"
export KN_CPL_LABEL="${label}" KN_CPL_TASKS="${tasks}" KN_CPL_LANDSCAPES="${landscapes}" KN_SUPERSEDE=""          # through ALL; KN_SUPERSEDE reaches no task
job=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_cpl_gates_job_Ver3.sh")   # L2D_C.6afix
now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
printf '%s\t%s\tjob\tgates\t%s\tmem %s\ttime %s\n' "${job}" "${now_s}" "${label}" "${mem}" "${tl}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
cat "${slog}"
