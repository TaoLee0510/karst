#!/usr/bin/env bash
# L2D-A4n fix1: Ver2 of hpc/l2d_a4n_run_job_submit.sh (which stays): the _Ver2 files of fix round 1 of step 3.1 part b are named; no other line is changed unless marked.   # L2D-A4n fix1
# L2D-A4n change (begin): new header; the original's header follows
# hpc/l2d_a4n_run_job_submit_Ver2.sh -- submits one job of part b of step 3.1 (line L2d, Amendment 4) that is not an array.   # L2D-A4n fix1
# A MARKED COPY of hpc/l2d_a4c_job_submit_Ver2.sh (sha256 f0cd7f65906ca05fdace936c01ecf727b160e9ed6d3267aca24ece68d341e2c7).
# Changed lines stand between `L2D-A4n change (begin)` and `(end)`; every other line is the original's.
# L2D-A4n change (end)
# hpc/l2d_a4c_job_submit.sh -- submits one job of stage 2 of amendment 4 (line L2d) that is not an array (hpc/l2d_a4c_job.sh runs it on a compute node; the login node only submits and asks sacct).
# Follows hpc/l2d_a4o_job_submit_Ver2.sh (sha256 716d91c3...) and, for the forecast jobs, hpc/l2d_a4o_fc_job_submit_Ver2.sh (cdfb634a...). Full hashes: log/L2D_A4_2.1a.md.
# L2D-A4c fix1 (begin)
# Second version (fix round L2D_A4_2.1a_fix). For --job timing this script also writes the output of the one sacct line of the timing arrays (S6), into <label folder>/usage/.
# L2D-A4n change (begin)
#   bash hpc/l2d_a4n_run_job_submit_Ver2.sh --job JOB --label L --mem TIER --estimate TEXT [--table TABLE] [--rows-file FILE] [--node-kinds FILE] [--constraint FEATURE] [--time HH:MM:SS] [--after JOBID] [--dry-run]   # L2D-A4n fix1
# L2D-A4c fix1 (end)
#   JOB  tables fit_classify start_check fc_classify perfc refcheck refcheck_kinds refcheck_eval refcheck_second refcheck_collect
#   fit_classify, fc_classify: --table is the fit or forecast table (results_hpc/l2d/<L>/tables/...). The states and jobs files are written here from log/L2d_a4/jobs.tsv (fits) or fc_jobs.tsv
#   (forecasts) and sacct, into <label folder>/usage/. refcheck_kinds, refcheck_second: --rows-file and --node-kinds; refcheck_eval: --rows-file and --constraint (the stored side's kind of node).
#   All jobs need the fits gate; all but tables need the run's protocol file (hpc/l2d_a4n_fit_submit_Ver2.sh protocol).   # L2D-A4n fix1
# --time at most 12:00:00 (default). qos xxlarge through sbatch (the settings), one add-hours monitor, an estimate line in log/L2D_hpc_estimates.md before sbatch. Both static checks first. Job name kn2_l2d_a4n_<JOB>.
# L2D-A4n change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-A4c fix1 (begin)
# L2D-A4n change (begin)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/l2d_a4n_run_gate_Ver2.sh"   # L2D-A4n fix1
usage="usage: l2d_a4n_run_job_submit_Ver2.sh --job JOB --label ${l2d_a4n_label_word} --mem TIER --estimate TEXT [--table TABLE] [--rows-file FILE] [--node-kinds FILE] [--list TASKS] [--constraint FEATURE] [--time HH:MM:SS] [--after JOBID] [--dry-run]"   # L2D-A4n fix1
# L2D-A4c fix1 (end)
job=""; label=""; mem=""; tl="${l2d_a4n_time_default}"; after=""; estimate=""; dry=0; table=""; rows=""; kinds=""; constraint=""; list=""   # L2D-A4n fix1
# L2D-A4n change (end)
while [[ $# -gt 0 ]]; do
  case "$1" in
    --job) job="${2:?}"; shift 2 ;; --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --after) after="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;;
# L2D-A4n change (begin)
    --table) table="${2:?}"; shift 2 ;; --rows-file) rows="${2:?}"; shift 2 ;; --node-kinds) kinds="${2:?}"; shift 2 ;; --constraint) constraint="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
# L2D-A4n change (end)
    --list) list="${2:?}"; shift 2 ;;   # L2D-A4n fix1
    --supersede|--force) echo "refused: ${1} is not an option of this step (a label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
# L2D-A4n change (begin)
case "${job}" in tables|fit_classify|start_check|fc_classify|perfc|refcheck|refcheck_kinds|refcheck_eval|refcheck_second|refcheck_collect|records) ;; *) echo "refused: --job ${job:-<none>} (${usage})" >&2; exit 2 ;; esac   # L2D-A4n fix1
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
l2d_a4n_label_ok "${label}" || { echo "refused: --label must be ${l2d_a4n_label_word} (${usage})" >&2; exit 1; }
l2d_a4n_mem_ok "${mem}" || exit 1
l2d_a4n_time_ok "${tl}" || exit 1
# L2D-A4n change (end)
[[ -z "${after}" || "${after}" =~ ^[0-9]+$ ]] || { echo "refused: --after needs a job id" >&2; exit 1; }
root="results_hpc/l2d/${label}"; t="${root}/tables"
case "${job}" in
# L2D-A4n change (begin)
  fit_classify) case "${table}" in "${t}/tasks_l2d_a4n_fit_"*.tsv) ;; *) echo "refused: fit_classify needs --table ${t}/tasks_l2d_a4n_fit_<kind>_<member>.tsv" >&2; exit 1 ;; esac ;;
  fc_classify) case "${table}" in "${t}/tasks_l2d_a4n_fc_"*.tsv) ;; *) echo "refused: fc_classify needs --table ${t}/tasks_l2d_a4n_fc_<name>.tsv" >&2; exit 1 ;; esac ;;
  records) case "${table}" in "${t}/tasks_l2d_a4n_fit_"*.tsv|"${t}/tasks_l2d_a4n_fc_"*.tsv) ;; *) echo "refused: records needs --table, a fit or forecast table of ${t}" >&2; exit 1 ;; esac   # L2D-A4n fix1
    [[ "${list}" =~ ^[0-9]+(-[0-9]+)?(,[0-9]+(-[0-9]+)?)*$ ]] || { echo "refused: records needs --list, numbers and ranges like 1,181,361-362" >&2; exit 1; } ;;   # L2D-A4n fix1
  *) [[ -z "${table}" ]] || { echo "refused: the job ${job} takes no --table" >&2; exit 1; } ;;
esac
[[ "${job}" == records || -z "${list}" ]] || { echo "refused: only records takes --list" >&2; exit 1; }   # L2D-A4n fix1
re_rel='^[A-Za-z0-9_./-]+$'
for x in ${rows:+"${rows}"} ${kinds:+"${kinds}"}; do [[ "${x}" =~ ${re_rel} && "${x}" != /* && "${x}" != *..* ]] || { echo "refused: --rows-file and --node-kinds are relative paths under KN_DIR: ${x}" >&2; exit 1; }; done
case "${job}" in
  refcheck_kinds|refcheck_second) [[ -n "${rows}" && -n "${kinds}" ]] || { echo "refused: ${job} needs --rows-file and --node-kinds" >&2; exit 1; } ;;
  refcheck_eval) [[ -n "${rows}" && -z "${kinds}" && -n "${constraint}" ]] || { echo "refused: refcheck_eval needs --rows-file and --constraint (the kind of node of the stored side), and no --node-kinds" >&2; exit 1; } ;;
  refcheck) [[ -z "${rows}" ]] || { echo "refused: refcheck takes no --rows-file" >&2; exit 1; } ;;
  *) [[ -z "${rows}" && -z "${kinds}" ]] || { echo "refused: the job ${job} takes no --rows-file or --node-kinds" >&2; exit 1; } ;;
esac
[[ "${job}" == refcheck_eval || -z "${constraint}" ]] || { echo "refused: only refcheck_eval takes --constraint" >&2; exit 1; }
re_con='^([A-Za-z0-9_.:-]+(&[A-Za-z0-9_.:-]+)*)?$'; [[ "${constraint}" =~ ${re_con} ]] || { echo "refused: --constraint must be features [A-Za-z0-9_.:-] joined by &" >&2; exit 1; }
# L2D-A4n change (end)
source "${here}/env.sh"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
[[ -z "${table}" || -f "${table}" ]] || { echo "refused: the table is missing: ${table}" >&2; exit 1; }
[[ -z "${kinds}" || -f "${kinds}" ]] || { echo "refused: the node-kinds file is missing: ${kinds}" >&2; exit 1; }
# L2D-A4n change (begin)
[[ -z "${rows}" || -f "${rows}" ]] || { echo "refused: the rows file is missing: ${rows}" >&2; exit 1; }
stamp="$(date +%Y%m%dT%H%M%S)"; logd="${l2d_a4n_logd}"; mkdir -p "${logd}/submissions" "${logd}/slurm" "${t}"
slog="${logd}/submissions/${stamp}__a4n_${job}.txt"
echo "# l2d_a4n_run_job_submit ${stamp}: --job ${job} --label ${label} table ${table:-none} list ${list:-none} rows ${rows:-none} node-kinds ${kinds:-none} constraint ${constraint:-none}, memory ${mem}, time ${tl}" > "${slog}"   # L2D-A4n fix1
states=""; jobsf=""
if [[ "${job}" == fit_classify || "${job}" == fc_classify || "${job}" == records ]]; then   # L2D-A4n fix1
# L2D-A4n change (end)
  jl="${logd}/jobs.tsv"; case "${table}" in */tasks_l2d_a4n_fc_*) jl="${logd}/fc_jobs.tsv" ;; esac   # L2D-A4n fix1: by the table, not by the job
  mdir="${root}/usage"; mkdir -p "${mdir}"; mstem="$(basename "${table}" .tsv)__${stamp}"
  awk -F'\t' -v t="${table}" '$3 == "array" && $4 == t { n++; printf "%s\t%s\t%d\n", $1, $5, n }' "${jl}" > "${mdir}/${mstem}__jobs.txt"
  [[ -s "${mdir}/${mstem}__jobs.txt" ]] || { echo "refused: no array of ${table} in ${jl}" >&2; exit 1; }
  SLURM_BITSTR_LEN=0 sacct -P -n -X -j "$(cut -f1 "${mdir}/${mstem}__jobs.txt" | paste -sd, -)" --format=JobID,State,ReqMem,ExitCode > "${mdir}/${mstem}__states.txt"
  states="${mdir}/${mstem}__states.txt"; jobsf="${mdir}/${mstem}__jobs.txt"
  echo "# sacct files ${states} ${jobsf}" >> "${slog}"
fi
# L2D-A4c fix1 (begin)
# L2D-A4n change (begin)
# the protocol file of the job, where one exists by then
# L2D-A4c fix1 (end)
export KN_PROTOCOL_SHA=""
if [[ "${job}" != tables ]]; then
# L2D-A4c fix1 (begin)
  pf="${root}/${l2d_a4nr_protocol_name}"; [[ -s "${pf}" ]] || { echo "refused: ${pf} is missing (the protocol mode of hpc/l2d_a4n_fit_submit_Ver2.sh)" >&2; exit 1; }   # L2D-A4n fix1
# L2D-A4c fix1 (end)
  KN_PROTOCOL_SHA="$(l2d_a4n_sha1 "${pf}")"; echo "# protocol ${pf} sha256 ${KN_PROTOCOL_SHA}" >> "${slog}"
fi
# L2D-A4c fix1 (begin)
own=()
while read -r p; do [[ "${p}" == R/tests/* ]] || own+=("${p}"); done < <(awk '{ sub(/^[0-9a-f]+  /, ""); print }' "${l2d_a4nr_code_list}")   # test files are not run by a job
# L2D-A4c fix1 (end)
l2d_a4n_static "${slog}" "${own[@]}" || exit 1
l2d_a4nr_gate "${KN_DIR}" "${label}" || { echo "refused: the fits gate does not hold for job ${job}" >&2; exit 1; }
line="- ${stamp} ${l2d_a4n_job_prefix}_${job}: 1 task, memory ${mem}, wall time limit ${tl}, CPU hours at most $(( $(l2d_a4n_secs "${tl}") / 3600 )) (time limit); ${estimate:-no estimate text given: write one before a real submission}"
# L2D-A4n change (end)
echo "## estimate: ${line#- }" >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
command -v sbatch >/dev/null 2>&1 || { echo "refused: sbatch is not on the path" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
# L2D-A4n change (begin)
export KN_L2D_JOB="${job}" KN_L2D_LABEL="${label}" KN_L2D_TABLE="${table}" KN_L2D_ROWS_FILE="${rows}" KN_L2D_NODE_KINDS="${kinds}" KN_L2D_LIST="${list}" KN_L2D_STATES="${states}" KN_L2D_JOBS="${jobsf}" KN_SUPERSEDE=""   # L2D-A4n fix1
name="${l2d_a4n_job_prefix}_${job}"
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
con=(); [[ -n "${constraint}" ]] && con=(--constraint="${constraint}")
# L2D-A4c fix1 (begin)
j=$(sbatch --parsable --qos="${l2d_a4n_qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" ${dep[@]+"${dep[@]}"} ${con[@]+"${con[@]}"} \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_a4n_run_job_Ver2.sh")   # L2D-A4n fix1
# L2D-A4c fix1 (end)
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime %s\tlabel %s\n' "${j}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" "${table:-none}" "${mem}" "${tl}" "${label}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
l2d_a4n_monitor_logged "${add_hours}" "${j}" "${logd}/jobs.tsv" "${slog}" "${label}" || exit 3
# L2D-A4n change (end)
cat "${slog}"
