#!/usr/bin/env bash
# L2D-M1 S4_fix (step M1.16, brief L2D_M1.S4_fix): Ver7 of hpc/l2d_m1_score_submit_Ver6.sh (unchanged). Changes (marked `# L2D-M1 S4_fix`): the job script it submits is hpc/l2d_m1_score_job_Ver6.sh and the scorer in the static-check and split-guard lists is R/kn_l2d_m1_score_Ver6.R; before anything is written an existing output folder is refused (tagged or not), a non-default --interval needs --out-tag, and stage core refuses --interval bootstrap. The R file list is the same as in Ver6, so the count that must be scanned is the same; Tao's two exact-path exclusions (R/kn_tables_lib.R, R/kn_tables_v4.R) are kept.
# L2D-M1 S1 (step M1.16, brief L2D_M1.S1): Ver6 of hpc/l2d_m1_score_submit_Ver5.sh (unchanged). Changes: the job script it submits, hpc/l2d_m1_score_job_Ver6.sh; the scorer in the static-check and split-guard lists, R/kn_l2d_m1_score_Ver6.R; its own name; three optional passes (--also-label, --interval, --out-tag; see below). Tao's two exact-path exclusions (R/kn_tables_lib.R, R/kn_tables_v4.R) are kept as they were; the list of R files is the same as in Ver5, so the count that must be scanned is the same.
# L2D-M1 score fix2 (step M1.13d, brief L2D_M1.13d): Ver4 of hpc/l2d_m1_score_submit_Ver3.sh (unchanged; Ver2 and Ver1 unchanged too): the only changes are the job script it submits, hpc/l2d_m1_score_job_Ver4.sh, the scorer in the static-check list, R/kn_l2d_m1_score_Ver4.R, and its own name. Tao's two exclusions (R/kn_tables_lib.R, R/kn_tables_v4.R; chat 2026-12-19, "按建议，允许按确切路径排除这两个库") are kept as they were.
# L2D-M1 score fix3 (step M1.13d): Ver5 of hpc/l2d_m1_score_submit_Ver4.sh (unchanged). The only changes are the job script it submits, hpc/l2d_m1_score_job_Ver4.sh, the scorer in the static-check list, R/kn_l2d_m1_score_Ver4.R, and its own name. Tao's two exclusions (R/kn_tables_lib.R, R/kn_tables_v4.R) are kept as they were.
# Submit the scorer of stage M1 of line L2d as one sbatch job (step M1.13, brief L2D_M1.13a). Run on the HPC login node through a login shell; it only submits, the R work runs on a compute node
# (hpc/l2d_m1_score_job_Ver6.sh), never on the login node:
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_m1_score_submit_Ver7.sh --stage timing|pilot|core --label l2d_m1p_<date>|l2d_m1c_<date> --fits TABLE --mem TIER --time HH:MM:SS --estimate TEXT [--sacct FILE] [--also-label l2d_m1p_<date>] [--interval auto|bootstrap|exact] [--out-tag TAG] [--dry-run]"'
#   --stage  timing or pilot go with a pilot label l2d_m1p_<date> (the timing unit and the pilot are one round under the pilot label); core goes with l2d_m1c_<date>
#   --fits   the round's fits task table, a path relative to the study folder ([A-Za-z0-9_./+-], no ..); l2d_m1_forecasts.tsv and l2d_m1_datasets.tsv must lie beside it (the scorer reads all three)
#   --mem    a memory tier of env.sh (4G ... 1000G); --time at most 12:00:00; --sacct (optional) a file the scorer turns into table C5 (CPU hours by kind of task)
#   --also-label  (optional, L2D-M1 S1) a pilot label l2d_m1p_<date> whose results folder is read, read only, for the files not found under --label (the core reads the pilot's records so)
#   --interval    (optional, L2D-M1 S1) auto (default: bootstrap for timing and pilot, exact for core), bootstrap or exact; the reproduction runs force it on the pilot
#   --out-tag     (optional, L2D-M1 S1) the output folder becomes results_hpc/l2d/<label>/score_<stage>_<tag>; the job refuses a folder that exists (the reproduction runs; the default folder is never touched)
# One job (qos xxlarge, one CPU, job name kn2_l2d_m1_score), so one add-hours monitor (qos small, 3 days; the rule for every job, Tao 2026-12-17). Results under results_hpc/l2d/<label>/score_<stage>/.
# Before sbatch: the arguments are checked; both static checks run on the files the job will run (both must exit 0 and scan every R file the checker does not skip by exact name); the monitor script
# is looked for (refused before anything is written if it is missing); the estimate line (jobs, memory, wall time, CPU hours) is appended to log/L2D_hpc_estimates.md. Slurm output: log/L2d_m1/slurm/.
# The job is recorded in log/L2d_m1/jobs.tsv (one line for the job, one for its monitor). --dry-run checks everything, prints what it would submit and writes nothing but the submission file.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_m1_score_submit_Ver7.sh --stage timing|pilot|core --label l2d_m1p_<date>|l2d_m1c_<date> --fits TABLE --mem TIER --time HH:MM:SS --estimate TEXT [--sacct FILE] [--also-label l2d_m1p_<date>] [--interval auto|bootstrap|exact] [--out-tag TAG] [--dry-run]"
stage=""; label=""; fits=""; mem=""; tl=""; sacct_file=""; estimate=""; dry=0; also_label=""; interval=""; out_tag=""   # L2D-M1 S1
while [[ $# -gt 0 ]]; do
  case "$1" in
    --stage) stage="${2:?${usage}}"; shift 2 ;; --label) label="${2:?${usage}}"; shift 2 ;; --fits) fits="${2:?${usage}}"; shift 2 ;; --mem) mem="${2:?${usage}}"; shift 2 ;;
    --time) tl="${2:?${usage}}"; shift 2 ;; --sacct) sacct_file="${2:?${usage}}"; shift 2 ;; --estimate) estimate="${2:?${usage}}"; shift 2 ;; --dry-run) dry=1; shift ;;
    --also-label) also_label="${2:?${usage}}"; shift 2 ;; --interval) interval="${2:?${usage}}"; shift 2 ;; --out-tag) out_tag="${2:?${usage}}"; shift 2 ;;   # L2D-M1 S1
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${stage}" =~ ^(timing|pilot|core)$ ]] || { echo "refused: --stage ${stage:-<none>} (${usage})" >&2; exit 2; }
if [[ "${stage}" == core ]]; then [[ "${label}" =~ ^l2d_m1c_[A-Za-z0-9_.-]+$ ]] || { echo "refused: stage core needs --label l2d_m1c_<date> (${usage})" >&2; exit 1; }
else [[ "${label}" =~ ^l2d_m1p_[A-Za-z0-9_.-]+$ ]] || { echo "refused: stage ${stage} needs --label l2d_m1p_<date> (${usage})" >&2; exit 1; }; fi
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem:-<none>} is not a tier" >&2; exit 1 ;; esac
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: --time must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} )); (( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
(( secs > 0 )) || { echo "refused: time limit ${tl} is zero" >&2; exit 1; }
re_path='^[A-Za-z0-9_./+-]+$'
[[ "${fits}" =~ ${re_path} && "${fits}" != /* && "${fits}" != *..* ]] || { echo "refused: --fits must be a relative path of [A-Za-z0-9_./+-] without .. (${fits:-<none>})" >&2; exit 1; }
[[ -z "${sacct_file}" || ( "${sacct_file}" =~ ${re_path} && "${sacct_file}" != /* && "${sacct_file}" != *..* ) ]] || { echo "refused: --sacct must be a relative path of [A-Za-z0-9_./+-] without .." >&2; exit 1; }
# L2D-M1 S1: the three new options
[[ -z "${also_label}" || "${also_label}" =~ ^l2d_m1p_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --also-label must be a pilot label l2d_m1p_<date> (${also_label})" >&2; exit 1; }
[[ -z "${also_label}" || "${also_label}" != "${label}" ]] || { echo "refused: --also-label must differ from --label" >&2; exit 1; }
[[ -z "${interval}" || "${interval}" =~ ^(auto|bootstrap|exact)$ ]] || { echo "refused: --interval must be auto, bootstrap or exact (${interval})" >&2; exit 1; }
[[ -z "${out_tag}" || "${out_tag}" =~ ^[A-Za-z0-9_.-]+$ ]] || { echo "refused: --out-tag must be [A-Za-z0-9_.-] (${out_tag})" >&2; exit 1; }
[[ "${stage}" != core || "${interval}" != bootstrap ]] || { echo "refused: stage core does not take --interval bootstrap (core note item 4: the exact rule is fixed)" >&2; exit 1; }   # L2D-M1 S4_fix
case "${stage}" in core) idef=exact ;; *) idef=bootstrap ;; esac   # L2D-M1 S4_fix: the stage default of the scorer
[[ -z "${interval}" || "${interval}" == auto || "${interval}" == "${idef}" || -n "${out_tag}" ]] || { echo "refused: --interval ${interval} is not the default of stage ${stage} (${idef}); it needs --out-tag" >&2; exit 1; }   # L2D-M1 S4_fix
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
script="hpc/l2d_m1_score_job_Ver6.sh"; scorer="R/kn_l2d_m1_score_Ver6.R"
[[ -f "${script}" ]] || { echo "refused: ${script} is missing" >&2; exit 1; }
[[ -f "${scorer}" ]] || { echo "refused: ${scorer} is missing" >&2; exit 1; }
[[ -f "${fits}" ]] || { echo "refused: the fits table ${fits} is missing" >&2; exit 1; }
[[ -z "${sacct_file}" || -f "${sacct_file}" ]] || { echo "refused: the sacct file ${sacct_file} is missing" >&2; exit 1; }
[[ -z "${also_label}" || -d "results_hpc/l2d/${also_label}" ]] || { echo "refused: the folder results_hpc/l2d/${also_label} (the --also-label results) is missing" >&2; exit 1; }   # L2D-M1 S1
out_dir="results_hpc/l2d/${label}/score_${stage}${out_tag:+_${out_tag}}"   # L2D-M1 S4_fix
[[ ! -e "${out_dir}" ]] || { echo "refused: the output folder ${out_dir} exists (no run overwrites an output folder; use --out-tag)" >&2; exit 1; }   # L2D-M1 S4_fix: tagged or not
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
[[ ${dry} == 1 || -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
name="kn2_l2d_m1_score"; logd="log/L2d_m1"; mkdir -p "${logd}/submissions" "${logd}/slurm" log
stamp="$(date +%Y%m%dT%H%M%S)"; slog="${logd}/submissions/${stamp}__score_${stage}.txt"
echo "# l2d_m1_score_submit_Ver7 ${stamp}: --stage ${stage} --label ${label} --fits ${fits} --sacct ${sacct_file:-none} --also-label ${also_label:-none} --interval ${interval:-auto} --out-tag ${out_tag:-none}, memory ${mem}, time ${tl}" > "${slog}"
# the files the job runs: the job script, this file, the scorer and the files it sources (kn_task_common.R sources the study's table and build code, the plug-in file sources E2's plug-ins and the table library)
own=(R/kn_l2d_m1_score_Ver6.R R/kn_l2d_rate_plugins_Ver2.R R/kn_e2_plugins.R R/kn_task_common.R R/kn_boot_guard.R R/kn_guard.R R/kn_tables_lib.R R/kn_tables_v4.R R/kn_build.R R/kn_split_guard.R
     R/kn_run2_lib.R R/kn_measures.R R/kn_forecast_measures.R hpc/l2d_m1_score_job_Ver6.sh hpc/l2d_m1_score_submit_Ver7.sh hpc/l2d_m1_common.sh)
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
# Ver2 (Tao's exclusion, 2026-12-19, chat: "按建议，允许按确切路径排除这两个库"): exactly two sourced libraries are left out of the SPLIT-GUARD scan (R/kn_split_guard_check.R) by exact path, `--exclude`. Their code names id
# columns (population_id, dataset_id) beside readers inside function bodies but reads nothing when sourced; the scorer reads every table through kn_split_guard_start. Nothing broader is excluded: any other file the
# scan flags still refuses. The path check (scripts/kn_static_check.sh) scans ALL files of `own`, these two included. The count that must be scanned is lowered by exactly these two.
excl=(R/kn_tables_lib.R R/kn_tables_v4.R); ex_args=(); for p in "${excl[@]}"; do ex_args+=(--exclude "${p}"); done
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done; n_expected=$(( ${#r_paths[@]} - n_skip - ${#excl[@]} ))
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" "${ex_args[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]} ${ex_args[*]}"; echo "${out2}"; echo "exit ${st2}"; echo "## scanned ${scanned:-?} R file(s); ${n_expected} must be scanned"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
cpu_est="at most $(( (secs + 3599) / 3600 )) (one task x time limit)"
line="- ${stamp} ${name}: 1 task, memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; stage ${stage}, label ${label}${also_label:+, also-label ${also_label}}${interval:+, interval ${interval}}${out_tag:+, out-tag ${out_tag}}; ${estimate:-no estimate text given: write one before a real submission}"   # L2D-M1 S1: the options in the estimate line
echo "## estimate: ${line#- }" >> "${slog}"
if [[ ${dry} == 1 ]]; then
  echo "## dry run: nothing submitted" >> "${slog}"
  echo "## would run: sbatch --qos=xxlarge --time=${tl} --mem=${mem} --cpus-per-task=1 --job-name=${name} --export=ALL,KN_SCORE_FITS=${fits},KN_SCORE_STAGE=${stage},KN_SCORE_LABEL=${label}${also_label:+,KN_SCORE_ALSO_LABEL=${also_label}}${interval:+,KN_SCORE_INTERVAL=${interval}}${out_tag:+,KN_SCORE_OUT_TAG=${out_tag}} ${KN_DIR}/${script}" >> "${slog}"
  echo "## would then run: sbatch --qos=small --time=3-00:00:00 (the add-hours monitor of the job, threshold 3)" >> "${slog}"
  cat "${slog}"; exit 0
fi
echo "${line}" >> log/L2D_hpc_estimates.md                       # BEFORE sbatch
ex="ALL,KN_SCORE_FITS=${fits},KN_SCORE_STAGE=${stage},KN_SCORE_LABEL=${label}"; [[ -z "${sacct_file}" ]] || ex="${ex},KN_SCORE_SACCT=${sacct_file}"
[[ -z "${also_label}" ]] || ex="${ex},KN_SCORE_ALSO_LABEL=${also_label}"; [[ -z "${interval}" ]] || ex="${ex},KN_SCORE_INTERVAL=${interval}"; [[ -z "${out_tag}" ]] || ex="${ex},KN_SCORE_OUT_TAG=${out_tag}"   # L2D-M1 S1
job=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export="${ex}" "${KN_DIR}/${script}")
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\t%s\t%s\tstage %s\tlabel %s\tmem %s\ttime %s\n' "${job}" "${now_s}" "${name}" "${script}" "${stage}" "${label}" "${mem}" "${tl}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
cat "${slog}"
