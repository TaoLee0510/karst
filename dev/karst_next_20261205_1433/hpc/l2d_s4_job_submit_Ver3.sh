#!/usr/bin/env bash
# Ver3 (fix 2 of L2D_4.3 after the defect found on RED, log/L2D_4.6.md; hpc/l2d_s4_job_submit_Ver2.sh is unchanged): the `L2D-S4 fix1` comment lines inside the continued sbatch command are moved outside it (marked `L2D-S4 fix2`); the file names itself as Ver3 in its header, usage and own list.
# Ver2 (fix round of L2D_4.3 after the audit log/L2D_4.5.md; the audited hpc/l2d_s4_job_submit.sh is unchanged): it names R/kn_l2d_s4_checks_Ver2.R, R/kn_l2d_s4_score_Ver2.R and the Ver2 scripts of this folder. Every changed line is marked `L2D-S4 fix1`.
# L2D-S4 change (begin; the header)
# Submit one stage-4 L2d job that is not a fit array (design/D2d_STAGE4_r2.md 3.3). Marked copy of hpc/l2d_form_job_submit_Ver4.sh. Run on the HPC login node through a login shell; it only submits, the R work runs on compute nodes
# L2D-S4 fix1 (begin)
# (hpc/l2d_s4_job_Ver2.sh), never on a login node:
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_s4_job_submit_Ver3.sh --job JOB --label l2d_s4_<date> --mem TIER --estimate TEXT [--array LIST] [--time HH:MM:SS] [--after JOBID] [--dry-run] -- ARGS"'   # L2D-S4 fix2
# L2D-S4 fix1 (end)
#   JOB   frame | stored | identity_set | tasks | chk_identity | chk_carry | timing | missing | health | units | summary | recompute
#   --array LIST   for `units` only (the parts 1..N; ARGS then holds --of N); no % throttle
#   missing: ARGS starts with the task table (results_hpc/l2d/<label>/tables/tasks_l2d_s4_<first|fit>.tsv); this script writes the two text files R/kn_run2_missing.R needs into results_hpc/l2d/<label>/usage/
#     (the jobs file from log/L2d_s4/jobs.tsv: one line per array of the table, `<array job id> TAB <offset> TAB <order>`; the states from `SLURM_BITSTR_LEN=0 sacct -P -n -X -j <ids> --format=JobID,State,ReqMem,ExitCode`,
#     a query of seconds) and submits the job with the table, the states file and the jobs file as its arguments.
# L2D-S4 fix1 (begin)
#   ARGS (relative paths, characters [A-Za-z0-9_./,+-] only) as hpc/l2d_s4_job_Ver2.sh lists them. The output folder is results_hpc/l2d/<label>/tables/.
# L2D-S4 fix1 (end)
# Per task: qos xxlarge, one CPU; one add-hours monitor (qos small, 3 days) per submission; an estimate line (jobs, memory, wall time, CPU hours) is appended to log/L2D_hpc_estimates.md before sbatch.
# Both static checks on the job's files first (both exit 0, every R file scanned that the checker does not skip by exact name). Job name kn2_l2d_s4_<JOB>. Slurm output: log/L2d_s4/slurm/.
# Nothing is submitted by this file's author: step 4.6 (RED) runs it after the audit.
# L2D-S4 change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
# L2D-S4 fix1 (begin)
usage="usage: l2d_s4_job_submit_Ver3.sh --job JOB --label l2d_s4_<date> --mem TIER --estimate TEXT [--array LIST] [--time HH:MM:SS] [--after JOBID] [--dry-run] -- ARGS"   # L2D-S4 change   # L2D-S4 fix2
# L2D-S4 fix1 (end)
job_kind=""; label=""; mem=""; tl="12:00:00"; array_list=""; constraint=""; after=""; estimate=""; dry=0
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in
    --job) job_kind="${2:?}"; shift 2 ;; --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --array) array_list="${2:?}"; shift 2 ;;
    --constraint) constraint="${2:?}"; shift 2 ;; --after) after="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${1:-}" == "--" ]] && shift
args=("$@")
case "${job_kind}" in frame|stored|identity_set|tasks|chk_identity|chk_carry|timing|missing|health|units|summary|recompute) ;; *) echo "refused: --job ${job_kind:-<none>} (${usage})" >&2; exit 2 ;; esac   # L2D-S4 change
[[ "${label}" =~ ^l2d_s4_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label must be l2d_s4_<date> (${usage})" >&2; exit 1; }   # L2D-S4 change
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem:-<none>} is not a tier" >&2; exit 1 ;; esac
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} )); (( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
[[ -z "${after}" || "${after}" =~ ^[0-9]+$ ]] || { echo "refused: --after needs a job id" >&2; exit 1; }
re_con='^[A-Za-z0-9_.|&-]*$'; [[ "${constraint}" =~ ${re_con} ]] || { echo "refused: --constraint holds a character outside [A-Za-z0-9_.|&-]" >&2; exit 1; }
[[ "${array_list}" != *%* ]] || { echo "refused: a % throttle in --array (no throttle)" >&2; exit 1; }
if [[ "${job_kind}" == units ]]; then [[ "${array_list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --array LIST is required for ${job_kind}" >&2; exit 1; }   # L2D-S4 change
else [[ -z "${array_list}" ]] || { echo "refused: --array is only for units" >&2; exit 1; }; fi   # L2D-S4 change
joined="${args[*]:-}"
re_args='^[A-Za-z0-9_./,+ -]*$'; [[ "${joined}" =~ ${re_args} ]] || { echo "refused: ARGS hold a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in ${args[@]+"${args[@]}"}; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
for x in ${args[@]+"${args[@]}"}; do case "${x}" in --out|--l2d-root|--select-dir|--part|--index) echo "refused: ${x} is fixed by the job script" >&2; exit 1 ;; esac; done
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
n_tasks=1; [[ -n "${array_list}" ]] && n_tasks="$(expand_list "${array_list}" | sort -u | wc -l | tr -d ' ')"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_s4"; mkdir -p "${logd}/submissions" "${logd}/slurm" "results_hpc/l2d/${label}/tables"   # L2D-S4 change
slog="${logd}/submissions/${stamp}__${job_kind}.txt"
echo "# l2d_s4_job_submit ${stamp}: --job ${job_kind} --label ${label} ${joined}, memory ${mem}, time ${tl}, tasks ${n_tasks}, array ${array_list:-none}, constraint ${constraint:-none}" > "${slog}"   # L2D-S4 change
# L2D-S4 change (begin; job missing: the usage files of R/kn_run2_missing.R)
# job `missing`: the two text files of R/kn_run2_missing.R (one array line of jobs.tsv per row: <array job id> TAB <offset> TAB <order>; the states of those arrays from sacct, a query of seconds)
if [[ "${job_kind}" == missing ]]; then
  mtab="${args[0]:-}"; case "${mtab}" in "results_hpc/l2d/${label}/tables/tasks_l2d_s4_first.tsv"|"results_hpc/l2d/${label}/tables/tasks_l2d_s4_fit.tsv") ;; *) echo "refused: job missing needs the task table results_hpc/l2d/${label}/tables/tasks_l2d_s4_<first|fit>.tsv as its first argument" >&2; exit 1 ;; esac
  mdir="results_hpc/l2d/${label}/usage"; mkdir -p "${mdir}"; mstem="$(basename "${mtab}" .tsv)__${stamp}"
  awk -F'\t' -v t="${mtab}" '$3 == "array" && $4 == t { n++; printf "%s\t%s\t%d\n", $1, $5, n }' "${logd}/jobs.tsv" > "${mdir}/${mstem}__jobs.txt"
  [[ -s "${mdir}/${mstem}__jobs.txt" ]] || { echo "refused: no array of ${mtab} in ${logd}/jobs.tsv" >&2; exit 1; }
  SLURM_BITSTR_LEN=0 sacct -P -n -X -j "$(cut -f1 "${mdir}/${mstem}__jobs.txt" | paste -sd, -)" --format=JobID,State,ReqMem,ExitCode > "${mdir}/${mstem}__states.txt"
  args=("${mtab}" "${mdir}/${mstem}__states.txt" "${mdir}/${mstem}__jobs.txt" "${args[@]:1}"); joined="${args[*]}"
  echo "# job missing arguments: ${joined}" >> "${slog}"
fi
# L2D-S4 change (end)
# L2D-S4 change (begin; the own list of the static checks names the stage-4 files)
# L2D-S4 fix1 (begin)
own=(R/kn_l2d_form_plugins_Ver2.R R/kn_l2d_form_checks_Ver3.R R/kn_l2d_s4_tasks.R R/kn_l2d_s4_checks_Ver2.R R/kn_l2d_s4_score_Ver2.R R/kn_l2d_lib_Ver3.R R/kn_l1e_lib_Ver3.R R/kn_measures.R R/kn_run2_lib.R
     R/kn_run2_missing.R R/kn_d4_score_lib.R R/kn_d4_table_lib.R R/kn_d4b_score_lib.R hpc/l2d_s4_job_Ver2.sh hpc/l2d_s4_job_submit_Ver3.sh)   # L2D-S4 fix2
# L2D-S4 fix1 (end)
[[ ! -f R/kn_l2d_s4_recompute.R ]] || own+=(R/kn_l2d_s4_recompute.R)      # written by another agent in step 4.14
# L2D-S4 change (end)
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done; n_expected=$(( ${#r_paths[@]} - n_skip ))
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; echo "${out2}"; echo "exit ${st2}"; echo "## scanned ${scanned:-?} R file(s); ${n_expected} must be scanned"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
cpu_est="at most $(( n_tasks * secs / 3600 )) (tasks x time limit)"
line="- ${stamp} kn2_l2d_s4_${job_kind}: ${n_tasks} task(s), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"   # L2D-S4 change
{ echo "## estimate: ${line#- }"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_l2d_s4_${job_kind}"   # L2D-S4 change
# L2D-S4 change (begin; the test switch and KN_SUPERSEDE exported empty)
export KN_L2D_JOB="${job_kind}" KN_L2D_LABEL="${label}" KN_L2D_ARGS="${joined}" KN_L2D_S4_GATE_ONLY="" KN_SUPERSEDE=""          # through ALL, not in the --export list; the test switch and KN_SUPERSEDE reach no task
# L2D-S4 change (end)
arr=(); [[ -n "${array_list}" ]] && arr=(--array="${array_list}")
con=(); [[ -n "${constraint}" ]] && con=(--constraint="${constraint}")
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
# L2D-S4 change (begin; the stage-4 job script)
# L2D-S4 fix2 (begin; the fix1 comment lines inside the continued command are moved out: a comment after a backslash ended the command early)
job=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" ${arr[@]+"${arr[@]}"} ${con[@]+"${con[@]}"} ${dep[@]+"${dep[@]}"} \
  --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" --export=ALL "${KN_DIR}/hpc/l2d_s4_job_Ver2.sh")
# L2D-S4 fix2 (end)
# L2D-S4 change (end)
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime %s\n' "${job}" "${now_s}" "${job_kind}" "${joined}" "${mem}" "${tl}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
cat "${slog}"
