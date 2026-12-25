#!/usr/bin/env bash
# trj_job_submit.sh -- submit a single compute-node job of line TRJ (step 2.3; design/DT_TRJ.md rev. 1, 11): the task tables, the presence check (step 3.1),
# item R (step 3.2) and the scoring step (4.3). It only submits: the R work runs on a compute node (hpc/trj_job.sh), never on a login node (HPC rule of
# 2026-12-13). Built on hpc/l1e_fc_job_submit.sh (not edited); change: both static checks run in the preparation job (hpc/trj_prep.sh, step `job`,
# `sbatch --wait`) and their output goes into the submission log; the job repeats the split-guard check before its mode.
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/trj_job_submit.sh MODE --label L [--score-label S] [--mem TIER] [--dry-run] -- ARGS"'
#   MODE make-tasks  R/kn_trj_make_tasks.R ARGS --label L        ARGS: --datasets T --populations T --fit-baseline T --forecast-baseline T --e-truth T [--presence F]
#                    (the tables go to <KN_OUT>/run2/trj/L/tables; refused if tasks_trj_fit.tsv is there)
#   MODE check-only  R/kn_trj_score.R --check-only --label L ARGS            (step 3.1; writes <L>/tables/trj_presence.tsv; refused if it exists)
#   MODE repro       R/kn_trj_score.R --repro --label L --score-label S ARGS  (step 3.2, items R1 to R4 and I1; refused if <L>/repro/S exists)
#   MODE score       R/kn_trj_score.R --tables --label L --score-label S ARGS (step 4.3, the table step; refused if <L>/score/S exists)
#   R/kn_trj_score.R is step 2.4's script: it must accept --label L and --score-label S as given here. ARGS: relative paths under KN_DIR, characters
#   [A-Za-z0-9_./,+-] only, `--name value` pairs; a %, a .., an absolute path, or one of the mode and label options is refused.
#   --mem TIER  128G (default), 256G, 512G or 1000G. An OUT_OF_MEMORY job is resubmitted by hand at the next tier.
# One job, qos xxlarge, 12:00:00, one CPU, one add-hours monitor (qos small, 3 days). Submission log: log/trj_submissions/<time>__job.txt; job ids: log/trj_jobs.tsv.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: trj_job_submit.sh make-tasks|check-only|repro|score --label L [--score-label S] [--mem TIER] [--dry-run] -- ARGS"
mode="${1:?${usage}}"; shift
label=""; slabel=""; mem=128G; dry=0
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in --label) label="${2:?}"; shift 2 ;; --score-label) slabel="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    --supersede) echo "refused: --supersede (a TRJ label is never overwritten)" >&2; exit 1 ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;; esac
done
[[ "${1:-}" == "--" ]] || { echo "refused: ARGS must follow -- (${usage})" >&2; exit 2; }
shift; args=("$@")
case "${mode}" in make-tasks|check-only|repro|score) ;; *) echo "refused: MODE ${mode} (${usage})" >&2; exit 1 ;; esac
case "${mem}" in 128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier of the ladder (128G 256G 512G 1000G)" >&2; exit 1 ;; esac
[[ "${label}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: --label L (letters, digits, _ . -; not beginning with a dot)" >&2; exit 1; }
[[ -z "${slabel}" || "${slabel}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: --score-label S (letters, digits, _ . -; not beginning with a dot)" >&2; exit 1; }
[[ "${mode}" != repro && "${mode}" != score || -n "${slabel}" ]] || { echo "refused: MODE ${mode} needs --score-label S" >&2; exit 1; }
joined="${args[*]:-}"
[[ -n "${joined}" && "${joined}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: ARGS empty or holding a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in "${args[@]}"; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
for x in "${args[@]}"; do case "${x}" in --label|--out|--score-label|--check-only|--repro|--tables|--code-hash|--supersede) echo "refused: ${x} is not for ARGS (the mode and the labels are options of this script)" >&2; exit 1 ;; esac; done
for (( i = 0; i < ${#args[@]}; i += 2 )); do
  [[ "${args[$i]}" =~ ^--[a-z][a-z0-9-]*$ ]] || { echo "refused: ARGS must be --name value pairs (${args[$i]})" >&2; exit 1; }
  v="${args[$((i + 1))]:-}"; [[ -n "${v}" && "${v}" != --* ]] || { echo "refused: ${args[$i]} needs a value" >&2; exit 1; }
done
case "${mode}" in make-tasks) script=R/kn_trj_make_tasks.R ;; *) script=R/kn_trj_score.R ;; esac
# The files of both checks (rule 8; fix round after audit 2.6, finding 5): the same list as hpc/trj_submit.sh, every R file the arrays, the single jobs and the
# preparation job source (R/kn_tables_lib.R and R/kn_tables_v4.R left out: see there). hpc/trj_job.sh repeats the split-guard check on the R files of this list.
own=(R/kn_trj_lib.R R/kn_trj_plugins.R R/kn_trj_fc_plugins.R R/kn_trj_target.R R/kn_trj_task.R R/kn_trj_truth.R R/kn_trj_make_tasks.R R/kn_trj_units.R
     R/kn_trj_score.R R/kn_trj_score_lib.R R/kn_e2_lib.R R/kn_e2_fit.R R/kn_e2_forecast.R R/kn_run2_truth_lib.R R/kn_run2_lib.R R/kn_run2_arrays.R
     R/kn_measures.R R/kn_forecast_measures.R R/kn_boot_guard.R R/kn_guard.R R/kn_split_guard.R R/kn_task_common.R R/kn_build.R
     landscape/code/sim/sim_api.R landscape/code/sim/landscape/landscape.R landscape/code/sim/landscape/kn_landscape.R "${script}"
     hpc/trj_submit.sh hpc/trj_prep.sh hpc/trj_array_task.sh hpc/trj_job_submit.sh hpc/trj_job.sh)
mapfile -t own < <(printf '%s\n' "${own[@]}" | awk '!seen[$0]++')
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
[[ -f "${script}" ]] || { echo "refused: the script of MODE ${mode} is missing: ${script}" >&2; exit 1; }
trj_out="${KN_OUT}/run2/trj/${label}"
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/trj_submissions log/trj
slog="log/trj_submissions/${stamp}__job.txt"
echo "# trj_job_submit ${stamp}: MODE ${mode}, label ${label} (${trj_out}), score label ${slabel:-none}, ARGS ${joined}, memory ${mem}" > "${slog}"
case "${mode}" in
  make-tasks) [[ ! -e "${trj_out}/tables/tasks_trj_fit.tsv" ]] || { echo "refused: ${trj_out}/tables/tasks_trj_fit.tsv exists (never overwritten)" >&2; exit 1; } ;;
  check-only) [[ ! -e "${trj_out}/tables/trj_presence.tsv" ]] || { echo "refused: ${trj_out}/tables/trj_presence.tsv exists (never overwritten)" >&2; exit 1; } ;;
  repro) [[ ! -e "${trj_out}/repro/${slabel}" ]] || { echo "refused: ${trj_out}/repro/${slabel} exists (never overwritten)" >&2; exit 1; } ;;
  score) [[ ! -e "${trj_out}/score/${slabel}" ]] || { echo "refused: ${trj_out}/score/${slabel} exists (never overwritten)" >&2; exit 1; } ;;
esac
for (( i = 0; i < ${#args[@]}; i += 2 )); do
  f="${args[$((i + 1))]}"; [[ -f "${f}" ]] || { echo "refused: the file of ${args[$i]} is missing: ${f}" >&2; exit 1; }
  echo "# ${args[$i]} ${f} sha256 $(sha256sum "${f}" | awk '{print $1}')" >> "${slog}"
done
# ---- rule 8: both static checks, in one short compute-node job (no R on the login node); their output goes into this log ----
prep="${KN_DIR}/log/trj_submissions/${stamp}__prep"; mkdir -p "${prep}"
export KN_PREP_STEP=job KN_PREP_TABLE="" KN_PREP_METHOD="" KN_PREP_LIST="" KN_PREP_SELECT="" KN_PREP_PLUGINS="" KN_PREP_DIR="${prep}" KN_PREP_OWN="${own[*]}" KN_PREP_CHECK=""
st_w=0
sbatch --wait --parsable --qos=xxlarge --time=00:30:00 --mem=8G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name=kn2_trj_prep \
  --output="${prep}/slurm.out" --error="${prep}/slurm.err" --export=ALL "${KN_DIR}/hpc/trj_prep.sh" >> "${slog}" || st_w=$?
[[ ${st_w} -eq 0 && -f "${prep}/prep.done" ]] || { echo "refused: the preparation job failed (exit ${st_w}); see ${prep}/slurm.err" >&2; exit 1; }
rd() { cat "${prep}/$1" 2>/dev/null || true; }
st1="$(rd static.exit)"; st2="$(rd guard.exit)"; expected="$(rd guard.expected)"; out2="$(rd guard.out)"
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## files checked:"; rd checked_paths.txt; echo "## scripts/kn_static_check.sh:"; rd static.out; echo "exit ${st1}"; echo "## split-guard check R/kn_split_guard_check.R:"; echo "${out2}"; echo "exit ${st2}"
  echo "## split-guard check scanned ${scanned:-?} R file(s); ${expected} must be scanned"; } >> "${slog}"
if [[ "${st1}" != 0 || "${st2}" != 0 ]]; then echo "refused: a static check did not exit 0 (kn_static_check ${st1}, kn_split_guard_check ${st2}); see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
if [[ "${scanned:-0}" -eq 0 || "${scanned:-0}" -lt "${expected:-1}" ]]; then echo "refused: the split-guard check scanned ${scanned:-0} R file(s), fewer than the ${expected} named; see ${slog}" >&2; exit 1; fi
echo "## estimate: 1 job (MODE ${mode}), memory ${mem}, time limit 12:00:00, one CPU; cpu_hours at most 12" >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_trj_${mode}"
export KN_TRJ_OWN="${own[*]}" KN_TRJ_ARGS="${joined}" KN_TRJ_MODE="${mode}" KN_TRJ_LABEL="${label}" KN_TRJ_SLABEL="${slabel}" KN_TRJ_OUT="${trj_out}"
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/log/trj/${name}_%j.out" --error="${KN_DIR}/log/trj/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/trj_job.sh")
now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime 12:00:00\tlabel %s\tscore_label %s\n' "${job}" "${now_s}" "${mode}" "${joined}" "${mem}" "${label}" "${slabel:-none}" | tee -a log/trj_jobs.tsv >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a log/trj_jobs.tsv >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a log/trj_jobs.tsv >> "${slog}"
cat "${slog}"
