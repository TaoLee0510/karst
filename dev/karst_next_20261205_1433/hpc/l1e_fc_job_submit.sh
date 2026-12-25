#!/usr/bin/env bash
# l1e_fc_job_submit.sh -- submit the single compute-node jobs of stage F (step F.3; design/D1e_FORECAST.md 5, 10): the task tables, the F.5 check, item R, the table step
# of F.7 and the recomputation compare. It only submits: the R work runs on a compute node (hpc/l1e_fc_job.sh), never on a login node (HPC rule of 2026-12-13).
# Built like hpc/l1e_job_submit_Ver3.sh (not edited). No R runs here: the split-guard check's scanned count (minus the checker's exact-name skip list) is checked by the job itself.
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l1e_fc_job_submit.sh MODE --fc-label L [--score-label S] [--mem TIER] [--dry-run] -- ARGS"'
#   MODE make-tasks  R/kn_l1e_fc_make_tasks.R   ARGS --baseline T --d4 T --ol1b T --ol1c-map F [--presence F]     (--label L is added; <fc>/tables must not exist)
#   MODE check-only  R/kn_l1e_fc_score.R --check-only  ARGS --baseline T --d4 T --ol1b T --ol1c-map F --truth-cells F   (F.5; writes <fc>/tables/l1e_fc_presence.tsv ...)
#   MODE repro       R/kn_l1e_fc_score.R --repro       ARGS --tasks T                 (item R; needs --score-label S)
#   MODE tables      R/kn_l1e_fc_score.R --tables      ARGS --units-table T --truth-cells F [--repro-file F]   (F.7; needs --score-label S; <fc>/score/S must not exist;
#                    item S reads the one parameter set KL1F$item_s_params; no tolerance is given here, OPEN ITEM 1)
#   MODE compare     R/kn_l1e_fc_score.R --compare     ARGS DIR_A DIR_B               (recomputation of F.7; two score folders under <fc>/score)
#   all paths relative to KN_DIR, characters [A-Za-z0-9_./,+-] only; a % or a .. is refused. --mem default 16G (tables: 64G). An OUT_OF_MEMORY job is resubmitted by hand at the next tier.
# One job, qos xxlarge, 12:00:00, one CPU, one add-hours monitor (qos small, 3 days). Submission log: log/l1e_fc_submissions/<time>__job.txt; job ids: log/l1e_fc_jobs.tsv.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l1e_fc_job_submit.sh make-tasks|check-only|repro|tables|compare --fc-label L [--score-label S] [--mem TIER] [--dry-run] -- ARGS"
mode="${1:?${usage}}"; shift
label=""; slabel=""; mem=""; dry=0
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in --fc-label) label="${2:?}"; shift 2 ;; --score-label) slabel="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;; esac
done
[[ "${1:-}" == "--" ]] || { echo "refused: ARGS must follow -- (${usage})" >&2; exit 2; }
shift; args=("$@")
case "${mode}" in make-tasks|check-only|repro|tables|compare) ;; *) echo "refused: MODE ${mode} (${usage})" >&2; exit 1 ;; esac
[[ -n "${mem}" ]] || { [[ "${mode}" == tables ]] && mem=64G || mem=16G; }
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
[[ "${label}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: --fc-label L (letters, digits, _ . -; not beginning with a dot)" >&2; exit 1; }
[[ -z "${slabel}" || "${slabel}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: --score-label S (letters, digits, _ . -; not beginning with a dot)" >&2; exit 1; }
[[ "${mode}" != repro && "${mode}" != tables || -n "${slabel}" ]] || { echo "refused: MODE ${mode} needs --score-label S" >&2; exit 1; }
joined="${args[*]:-}"
[[ -n "${joined}" && "${joined}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: ARGS empty or holding a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in "${args[@]}"; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
for x in "${args[@]}"; do case "${x}" in --label|--out|--score-label|--check-only|--repro|--tables|--compare|--code-hash) echo "refused: ${x} is not for ARGS (the mode and the labels are options of this script)" >&2; exit 1 ;; esac; done
case "${mode}" in
  make-tasks) allowed=(--baseline --d4 --ol1b --ol1c-map --presence); need=(--baseline --d4 --ol1b --ol1c-map) ;;
  check-only) allowed=(--baseline --d4 --ol1b --ol1c-map --truth-cells); need=("${allowed[@]}") ;;
  repro) allowed=(--tasks); need=(--tasks) ;;
  tables) allowed=(--units-table --truth-cells --repro-file); need=(--units-table --truth-cells) ;;
  compare) allowed=(); need=() ;;
esac
if [[ "${mode}" == compare ]]; then
  [[ ${#args[@]} -eq 2 ]] || { echo "refused: compare takes exactly two folders" >&2; exit 1; }
else
  declare -A val=()
  for (( i = 0; i < ${#args[@]}; i++ )); do
    ok=0; for k in "${allowed[@]}"; do [[ "${args[$i]}" == "${k}" ]] && ok=1; done
    [[ ${ok} == 1 ]] || { echo "refused: unknown argument ${args[$i]} for MODE ${mode}" >&2; exit 1; }
    v="${args[$((i + 1))]:-}"; [[ -n "${v}" && "${v}" != --* ]] || { echo "refused: ${args[$i]} needs a value" >&2; exit 1; }
    val["${args[$i]}"]="${v}"; i=$((i + 1))
  done
  for k in "${need[@]}"; do [[ -n "${val[$k]:-}" ]] || { echo "refused: ${k} is required for MODE ${mode}" >&2; exit 1; }; done
fi
own=(R/kn_l1e_fc_lib.R R/kn_l1e_fc_plugins.R R/kn_l1e_fc_task.R R/kn_l1e_fc_make_tasks.R R/kn_l1e_fc_units.R R/kn_l1e_fc_score.R R/kn_measures.R R/kn_forecast_measures.R R/kn_run2_lib.R
     hpc/l1e_fc_job_submit.sh hpc/l1e_fc_job.sh hpc/l1e_fc_prep.sh)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
fc_out="${KN_OUT}/run2/l1e_fc/${label}"
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/l1e_fc_submissions log/l1e_fc
slog="log/l1e_fc_submissions/${stamp}__job.txt"
echo "# l1e_fc_job_submit ${stamp}: MODE ${mode}, label ${label}, score label ${slabel:-none}, ARGS ${joined}, memory ${mem}" > "${slog}"
case "${mode}" in
  make-tasks) [[ ! -e "${fc_out}/tables/tasks_l1e_fc.tsv" ]] || { echo "refused: ${fc_out}/tables/tasks_l1e_fc.tsv exists (never overwritten)" >&2; exit 1; } ;;
  tables) [[ ! -e "${fc_out}/score/${slabel}/l1e_fc_cells.tsv" ]] || { echo "refused: ${fc_out}/score/${slabel} has its tables (never overwritten)" >&2; exit 1; } ;;
  check-only) [[ ! -e "${fc_out}/tables/l1e_fc_presence.tsv" ]] || { echo "refused: ${fc_out}/tables/l1e_fc_presence.tsv exists (never overwritten)" >&2; exit 1; } ;;
  repro) [[ ! -e "${fc_out}/repro/${slabel}/l1e_fc_repro.tsv" ]] || { echo "refused: the item R table exists (never overwritten)" >&2; exit 1; } ;;
esac
if [[ "${mode}" != compare ]]; then for k in "${!val[@]}"; do [[ -f "${val[$k]}" ]] || { echo "refused: the file is missing: ${val[$k]}" >&2; exit 1; }; echo "# ${k} ${val[$k]} sha256 $(sha256sum "${val[$k]}" | awk '{print $1}')" >> "${slog}"; done; fi
# ---- rule 8: both static checks. No R runs on the login node (HPC rule of 2026-12-13): scripts/kn_static_check.sh (perl) runs here; the split-guard check (R) runs as the first step
# of the compute-node job (hpc/l1e_fc_job.sh), which stops before its mode if the check fails or scans too few files.
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## split-guard check R/kn_split_guard_check.R: runs in the job (hpc/l1e_fc_job.sh), not here"; } >> "${slog}"
if [[ ${st1} -ne 0 ]]; then echo "refused: the static check failed; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
echo "## estimate: 1 job (MODE ${mode}), memory ${mem}, time limit 12:00:00, one CPU; cpu_hours at most 12" >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_l1e_fc_${mode}"
export KN_L1E_FC_OWN="${own[*]}" KN_L1E_FC_ARGS="${joined}" KN_L1E_FC_MODE="${mode}" KN_L1E_FC_LABEL="${label}" KN_L1E_FC_SLABEL="${slabel}" KN_L1E_FC_OUT="${fc_out}"
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/log/l1e_fc/${name}_%j.out" --error="${KN_DIR}/log/l1e_fc/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l1e_fc_job.sh")
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime 12:00:00\tlabel %s\n' "${job}" "${now_s}" "${mode}" "${joined}" "${mem}" "${label}" | tee -a log/l1e_fc_jobs.tsv >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a log/l1e_fc_jobs.tsv >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a log/l1e_fc_jobs.tsv >> "${slog}"
cat "${slog}"
