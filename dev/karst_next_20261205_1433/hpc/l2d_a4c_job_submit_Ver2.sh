#!/usr/bin/env bash
# hpc/l2d_a4c_job_submit.sh -- submits one job of stage 2 of amendment 4 (line L2d) that is not an array (hpc/l2d_a4c_job.sh runs it on a compute node; the login node only submits and asks sacct).
# Follows hpc/l2d_a4o_job_submit_Ver2.sh (sha256 716d91c3...) and, for the forecast jobs, hpc/l2d_a4o_fc_job_submit_Ver2.sh (cdfb634a...). Full hashes: log/L2D_A4_2.1a.md.
# L2D-A4c fix1 (begin)
# Second version (fix round L2D_A4_2.1a_fix). For --job timing this script also writes the output of the one sacct line of the timing arrays (S6), into <label folder>/usage/.
#   bash hpc/l2d_a4c_job_submit_Ver2.sh --job JOB --label L --mem TIER --estimate TEXT [--table TABLE] [--scope timing|all] [--node-kinds FILE] [--time HH:MM:SS] [--after JOBID] [--dry-run]
# L2D-A4c fix1 (end)
#   JOB  fit_tables fc_tables probe_table rerun_tables fit_nodes fit_check fit_classify fc_nodes fc_check fc_classify probe_check perfc timing
#   fit_classify, fc_classify: --table is the fit or forecast table (results_hpc/l2d/<L>/tables/...). probe_check takes the probe table itself. The states and jobs files are written here from
#   log/L2d_a4/jobs.tsv (fits) or fc_jobs.tsv (forecasts) and sacct, into <label folder>/usage/.
# --time at most 12:00:00 (default). qos xxlarge through sbatch (the settings), one add-hours monitor, an estimate line in log/L2D_hpc_estimates.md before sbatch. Both static checks first. Job name kn2_l2d_a4c_<JOB>.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-A4c fix1 (begin)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/l2d_a4c_gate_Ver2.sh"
usage="usage: l2d_a4c_job_submit_Ver2.sh --job JOB --label ${l2d_a4c_label_word} --mem TIER --estimate TEXT [--table TABLE] [--scope timing|all] [--node-kinds FILE] [--time HH:MM:SS] [--after JOBID] [--dry-run]"
# L2D-A4c fix1 (end)
job=""; label=""; mem=""; tl="${l2d_a4c_time_default}"; after=""; estimate=""; dry=0; table=""; scope=""; kinds=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --job) job="${2:?}"; shift 2 ;; --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --after) after="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;;
    --table) table="${2:?}"; shift 2 ;; --scope) scope="${2:?}"; shift 2 ;; --node-kinds) kinds="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    --supersede|--force) echo "refused: ${1} is not an option of this step (a label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
case "${job}" in fit_tables|fc_tables|probe_table|rerun_tables|fit_nodes|fit_check|fit_classify|fc_nodes|fc_check|fc_classify|probe_check|perfc|timing) ;; *) echo "refused: --job ${job:-<none>} (${usage})" >&2; exit 2 ;; esac
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
l2d_a4c_label_ok "${label}" || { echo "refused: --label must be ${l2d_a4c_label_word} (${usage})" >&2; exit 1; }
l2d_a4c_mem_ok "${mem}" || exit 1
l2d_a4c_time_ok "${tl}" || exit 1
[[ -z "${after}" || "${after}" =~ ^[0-9]+$ ]] || { echo "refused: --after needs a job id" >&2; exit 1; }
root="results_hpc/l2d/${label}"; t="${root}/tables"
case "${job}" in
  fit_classify) case "${table}" in "${t}/tasks_l2d_a4c_fit_"*.tsv) ;; *) echo "refused: fit_classify needs --table ${t}/tasks_l2d_a4c_fit_<kind>_<member>.tsv" >&2; exit 1 ;; esac ;;
  fc_classify) case "${table}" in "${t}/tasks_l2d_a4c_fc_"*.tsv) ;; *) echo "refused: fc_classify needs --table ${t}/tasks_l2d_a4c_fc_<name>.tsv" >&2; exit 1 ;; esac ;;
  probe_check) [[ -z "${table}" ]] || { echo "refused: probe_check takes no --table" >&2; exit 1; }; table="${t}/tasks_l2d_a4c_fc_probe.tsv" ;;
  *) [[ -z "${table}" ]] || { echo "refused: the job ${job} takes no --table" >&2; exit 1; } ;;
esac
if [[ "${job}" == perfc ]]; then [[ "${scope}" == timing || "${scope}" == all ]] || { echo "refused: perfc needs --scope timing|all" >&2; exit 1; }; else [[ -z "${scope}" ]] || { echo "refused: only perfc takes --scope" >&2; exit 1; }; fi
if [[ "${job}" == fit_check || "${job}" == fc_check ]]; then
  re_rel='^[A-Za-z0-9_./-]+$'; [[ "${kinds}" =~ ${re_rel} && "${kinds}" != /* && "${kinds}" != *..* ]] || { echo "refused: ${job} needs --node-kinds, a relative path under KN_DIR" >&2; exit 1; }
else [[ -z "${kinds}" ]] || { echo "refused: only fit_check and fc_check take --node-kinds" >&2; exit 1; }; fi
source "${here}/env.sh"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
[[ -z "${table}" || -f "${table}" ]] || { echo "refused: the table is missing: ${table}" >&2; exit 1; }
[[ -z "${kinds}" || -f "${kinds}" ]] || { echo "refused: the node-kinds file is missing: ${kinds}" >&2; exit 1; }
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_a4"; mkdir -p "${logd}/submissions" "${logd}/slurm" "${t}"
slog="${logd}/submissions/${stamp}__a4c_${job}.txt"
echo "# l2d_a4c_job_submit ${stamp}: --job ${job} --label ${label} table ${table:-none} scope ${scope:-none} node-kinds ${kinds:-none}, memory ${mem}, time ${tl}" > "${slog}"
states=""; jobsf=""
if [[ "${job}" == fit_classify || "${job}" == fc_classify || "${job}" == probe_check ]]; then
  jl="${logd}/jobs.tsv"; [[ "${job}" == fit_classify ]] || jl="${logd}/fc_jobs.tsv"
  mdir="${root}/usage"; mkdir -p "${mdir}"; mstem="$(basename "${table}" .tsv)__${stamp}"
  awk -F'\t' -v t="${table}" '$3 == "array" && $4 == t { n++; printf "%s\t%s\t%d\n", $1, $5, n }' "${jl}" > "${mdir}/${mstem}__jobs.txt"
  [[ -s "${mdir}/${mstem}__jobs.txt" ]] || { echo "refused: no array of ${table} in ${jl}" >&2; exit 1; }
  SLURM_BITSTR_LEN=0 sacct -P -n -X -j "$(cut -f1 "${mdir}/${mstem}__jobs.txt" | paste -sd, -)" --format=JobID,State,ReqMem,ExitCode > "${mdir}/${mstem}__states.txt"
  states="${mdir}/${mstem}__states.txt"; jobsf="${mdir}/${mstem}__jobs.txt"
  echo "# sacct files ${states} ${jobsf}" >> "${slog}"
fi
# L2D-A4c fix1 (begin)
# S6: the bound of each main array comes from the sacct times of its timing array. The arrays are those of the seven timing tables in the two job lists (fits, forecasts); the file holds, per
# array, its offset and table, and the output of the one sacct line. The job checks that every timing task is in it once.
if [[ "${job}" == timing ]]; then
  mdir="${root}/usage"; mkdir -p "${mdir}"; mstem="l2d_a4c_timing__${stamp}"; : > "${mdir}/${mstem}__jobs.txt"
  for k in fit_timing_u1 fit_timing_alfak_dev fit_timing_alfak_main fc_timing_u1 fc_timing_alfak_dev fc_timing_alfak_main fc_timing_neutral; do
    case "${k}" in fit_*) jl="${logd}/jobs.tsv" ;; *) jl="${logd}/fc_jobs.tsv" ;; esac
    tb="${t}/tasks_l2d_a4c_${k}.tsv"
    [[ -f "${jl}" ]] || { echo "refused: ${jl} is missing: no timing array to read" >&2; exit 1; }
    awk -F'\t' -v t="${tb}" '$3 == "array" && $4 == t { printf "%s\t%s\t%s\n", $1, $5, t }' "${jl}" >> "${mdir}/${mstem}__jobs.txt"
    grep -qF "${tb}" "${mdir}/${mstem}__jobs.txt" || { echo "refused: no array of ${tb} in ${jl}" >&2; exit 1; }
  done
  SLURM_BITSTR_LEN=0 sacct -P -n -X -j "$(cut -f1 "${mdir}/${mstem}__jobs.txt" | paste -sd, -)" --format=JobID,State,CPUTimeRAW > "${mdir}/${mstem}__sacct.txt"
  states="${mdir}/${mstem}__sacct.txt"; jobsf="${mdir}/${mstem}__jobs.txt"
  echo "# sacct files ${states} ${jobsf}" >> "${slog}"
fi
# the protocol file of the job, where one exists by then
# L2D-A4c fix1 (end)
pset=""
case "${job}" in
  probe_table|fit_nodes|fit_check|fit_classify) pset=fits ;;
  fc_nodes|fc_check|perfc|timing) pset=fc ;;
  probe_check) pset=fc_probe ;;
  fc_classify) case "$(basename "${table}")" in tasks_l2d_a4c_fc_probe.tsv) pset=fc_probe ;; tasks_l2d_a4c_fc_rerun_*.tsv) pset=fc_rerun ;; *) pset=fc ;; esac ;;
esac
export KN_PROTOCOL_SHA=""
if [[ -n "${pset}" ]]; then
# L2D-A4c fix1 (begin)
  pf="${root}/protocol_sha256_${pset}.txt"; [[ -s "${pf}" ]] || { echo "refused: ${pf} is missing (the protocol mode of hpc/l2d_a4c_submit_Ver2.sh or _fc_submit_Ver2.sh)" >&2; exit 1; }
# L2D-A4c fix1 (end)
  KN_PROTOCOL_SHA="$(l2d_a4c_sha1 "${pf}")"; echo "# protocol ${pf} sha256 ${KN_PROTOCOL_SHA}" >> "${slog}"
fi
# L2D-A4c fix1 (begin)
own=(R/kn_l2d_a4c_settings.R R/kn_l2d_a4c_settings_Ver2.R R/kn_l2d_a4c_tasks.R R/kn_l2d_a4c_checks_Ver2.R R/kn_l2d_a4c_fc_lib.R R/kn_l2d_a4c_fc_make_tasks.R R/kn_l2d_a4c_fc_checks_Ver2.R R/kn_l2d_a4o_checks_Ver2.R R/kn_l2d_a4o_fc_lib.R R/kn_l2d_a4o_fc_checks_Ver2.R R/kn_l1e_fc_lib.R R/kn_run2_lib.R R/kn_e2_lib.R
     hpc/l2d_a4c_gate_Ver2.sh hpc/l2d_a4c_settings.sh hpc/l2d_a4c_settings_Ver2.sh hpc/l2d_a4c_job_Ver2.sh hpc/l2d_a4c_job_submit_Ver2.sh)
# L2D-A4c fix1 (end)
l2d_a4c_static "${slog}" "${own[@]}" || exit 1
l2d_a4c_gate "${KN_DIR}" "${label}" code || { echo "refused: the code gate does not hold for job ${job}" >&2; exit 1; }
line="- ${stamp} ${l2d_a4c_job_prefix}_${job}: 1 task, memory ${mem}, wall time limit ${tl}, CPU hours at most $(( $(l2d_a4c_secs "${tl}") / 3600 )) (time limit); ${estimate:-no estimate text given: write one before a real submission}"
echo "## estimate: ${line#- }" >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
command -v sbatch >/dev/null 2>&1 || { echo "refused: sbatch is not on the path" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
export KN_L2D_JOB="${job}" KN_L2D_LABEL="${label}" KN_L2D_TABLE="${table}" KN_L2D_SCOPE="${scope}" KN_L2D_NODE_KINDS="${kinds}" KN_L2D_STATES="${states}" KN_L2D_JOBS="${jobsf}" KN_SUPERSEDE=""
name="${l2d_a4c_job_prefix}_${job}"
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
# L2D-A4c fix1 (begin)
j=$(sbatch --parsable --qos="${l2d_a4c_qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" ${dep[@]+"${dep[@]}"} \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_a4c_job_Ver2.sh")
# L2D-A4c fix1 (end)
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime %s\tlabel %s\n' "${j}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" "${table:-none}" "${mem}" "${tl}" "${label}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
l2d_a4c_monitor_logged "${add_hours}" "${j}" "${logd}/jobs.tsv" "${slog}" "${label}" || exit 3
cat "${slog}"
