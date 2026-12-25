#!/usr/bin/env bash
# L2D-FC fix S-4c (Ver3 of hpc/l2d_fc_job_submit_Ver2.sh, which is unchanged; log/L2D_4.13f.md): MODE tables takes --units-tag TAG (required; u followed by digits; the folder <label folder>/fc_units_<TAG> and the protocol file <label folder>/protocol_sha256_<TAG>.txt must exist); every mode that runs the score script runs R/kn_l2d_fc_score_Ver3.R through hpc/l2d_fc_job_Ver3.sh; the own list names the Ver3 files. The ARGS value check skips --units-tag (a tag is not a path). No comment line stands inside a continued command (the defect of hpc/l2d_s4_job_submit_Ver2.sh, fixed in its Ver3). Nothing else differs.
# L2D-FC change (begin; the header)
# l2d_fc_job_submit_Ver3.sh -- submit the single compute-node jobs of the forecast side of stage 4 of line L2d (step 4.4, code B; design/D2d_STAGE4_r2.md 8.2, 9.3, 9.7): the task tables, the presence step, item R, the probe check,
# the classification of a forecast table, the table step and the recomputation compare. Marked copy of hpc/l1e_fc_job_submit.sh (not edited). It only submits: the R work runs on a compute node (hpc/l2d_fc_job_Ver3.sh), never on a
# login node (HPC rule of 2026-12-13). The one thing it does on the login node besides sbatch is a query of seconds (sacct), for the modes probe and classify (see below).
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_fc_job_submit_Ver3.sh MODE --fc-label l2d_s4_<date> [--score-label S] [--mem TIER] --estimate TEXT [--dry-run] -- ARGS"'
#   MODE make-tasks  R/kn_l2d_fc_make_tasks_Ver2.R   ARGS KIND [--s1-dir D] [--s3-dir D] [--first T] [--fit T] [--presence F] [--repro-table T] [--u2-table T]   (KIND repro, u2, probe, u0 or units; probe runs under lib_l2d_form)
#   MODE presence    R/kn_l2d_fc_score_Ver3.R --presence  ARGS [--tasks T] [--e4-tables-dir D]
#   MODE repro       R/kn_l2d_fc_score_Ver3.R --repro     ARGS --tasks T
#   MODE probe       R/kn_l2d_fc_score_Ver3.R --probe     ARGS --tasks T   (the submitter adds --states and --jobs from the usage files it writes; runs under lib_l2d_form)
#   MODE classify    R/kn_l2d_fc_score_Ver3.R --classify  ARGS KIND --tasks T [--presence-file F]   (KIND repro, probe, u2 or u0; --presence-file is REQUIRED for u2; the submitter adds --states and --jobs)
#   MODE tables      R/kn_l2d_fc_score_Ver3.R --tables    ARGS --units-table T --truth-cells F [--u2-table T] [--repro-file F] [--classes-file F] [--rows-file-u2 F] [--rows-file-u0 F] [--failed-share-file F] [--s4d-file F]   (needs --score-label S; <label>/fc_score/S must not exist)
#   MODE compare     R/kn_l2d_fc_score_Ver3.R --compare   ARGS DIR_A DIR_B   (two score folders under <label>/fc_score)
#   all paths relative to KN_DIR, characters [A-Za-z0-9_./,+-] only; a % or a .. is refused. --mem default 16G (tables: 64G). An OUT_OF_MEMORY job is resubmitted by hand at the next tier.
# probe and classify: this script writes two text files into results_hpc/l2d/<label>/usage/ before it submits (the jobs file from log/L2d_s4/fc_jobs.tsv: one line per array of the table, `<array job id> TAB <offset> TAB <order>`,
#   the offset from field 6 of an array line; the states from `SLURM_BITSTR_LEN=0 sacct -P -n -X -j <ids> --format=JobID,State,ReqMem,ExitCode`) and adds --states and --jobs to the job's arguments.
# One job, qos xxlarge, 12:00:00, one CPU, one add-hours monitor (qos small, 3 days). Submission log: log/L2d_s4/submissions/<time>__fc_job.txt; job ids: log/L2d_s4/fc_jobs.tsv; Slurm output: log/L2d_s4/slurm/.
# Estimate lines go to log/L2D_hpc_estimates.md before sbatch (required for a real submission), sacct lines (hpc/l2d_form_sacct.sh, used as it is) to log/L2D_hpc_actual.md.
# L2D-FC change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_fc_job_submit_Ver3.sh make-tasks|presence|repro|probe|classify|tables|compare --fc-label l2d_s4_<date> [--score-label S] [--mem TIER] --estimate TEXT [--dry-run] -- ARGS"   # L2D-FC change
mode="${1:?${usage}}"; shift
label=""; slabel=""; mem=""; dry=0; estimate=""   # L2D-FC change
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in --fc-label) label="${2:?}"; shift 2 ;; --score-label) slabel="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;   # L2D-FC change
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;; esac   # L2D-FC change
done
[[ "${1:-}" == "--" ]] || { echo "refused: ARGS must follow -- (${usage})" >&2; exit 2; }
shift; args=("$@")
case "${mode}" in make-tasks|presence|repro|probe|classify|tables|compare) ;; *) echo "refused: MODE ${mode} (${usage})" >&2; exit 1 ;; esac   # L2D-FC change
[[ -n "${mem}" ]] || { [[ "${mode}" == tables ]] && mem=64G || mem=16G; }
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
[[ "${label}" =~ ^l2d_s4_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --fc-label must be l2d_s4_<date>" >&2; exit 1; }   # L2D-FC change
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-4 label is never overwritten)" >&2; exit 1; }   # L2D-FC change
[[ -z "${slabel}" || "${slabel}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: --score-label S (letters, digits, _ . -; not beginning with a dot)" >&2; exit 1; }
[[ "${mode}" != tables || -n "${slabel}" ]] || { echo "refused: MODE ${mode} needs --score-label S" >&2; exit 1; }   # L2D-FC change
joined="${args[*]:-}"
[[ -n "${joined}" && "${joined}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: ARGS empty or holding a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in "${args[@]}"; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
for x in "${args[@]}"; do case "${x}" in --label|--l2d-root|--out|--score-label|--code-hash|--supersede|--force|--states|--jobs) echo "refused: ${x} is not for ARGS (the mode, the labels, the root and the usage files are fixed by this script)" >&2; exit 1 ;; esac; done   # L2D-FC change
# L2D-FC change (begin; the ARGS of each mode)
kinds_ok=(repro u2 probe u0 units)
case "${mode}" in
  make-tasks) allowed=(--s1-dir --s3-dir --first --fit --presence --repro-table --u2-table); need=() ;;
  presence) allowed=(--tasks --e4-tables-dir); need=() ;;
  repro) allowed=(--tasks); need=(--tasks) ;;
  probe) allowed=(--tasks); need=(--tasks) ;;
  classify) allowed=(--tasks --presence-file); need=(--tasks) ;;
  tables) allowed=(--units-table --truth-cells --u2-table --repro-file --classes-file --rows-file-u2 --rows-file-u0 --failed-share-file --s4d-file --units-tag); need=(--units-table --truth-cells --units-tag) ;;   # L2D-FC fix S-4c
  compare) allowed=(); need=() ;;
esac
first_arg=""
if [[ "${mode}" == compare ]]; then
  [[ ${#args[@]} -eq 2 ]] || { echo "refused: compare takes exactly two folders" >&2; exit 1; }
else
  declare -A val=()
  start=0
  if [[ "${mode}" == make-tasks || "${mode}" == classify ]]; then
    first_arg="${args[0]:-}"; ok=0; for k in "${kinds_ok[@]}"; do [[ "${first_arg}" == "${k}" ]] && ok=1; done
    [[ "${mode}" == classify && "${first_arg}" == units ]] && ok=0
    [[ ${ok} == 1 ]] || { echo "refused: MODE ${mode} needs a table kind as its first argument (repro, u2, probe or u0; make-tasks also takes units)" >&2; exit 1; }
    start=1
  fi
  for (( i = start; i < ${#args[@]}; i++ )); do
    ok=0; for k in ${allowed[@]+"${allowed[@]}"}; do [[ "${args[$i]}" == "${k}" ]] && ok=1; done
    [[ ${ok} == 1 ]] || { echo "refused: unknown argument ${args[$i]} for MODE ${mode}" >&2; exit 1; }
    v="${args[$((i + 1))]:-}"; [[ -n "${v}" && "${v}" != --* ]] || { echo "refused: ${args[$i]} needs a value" >&2; exit 1; }
    val["${args[$i]}"]="${v}"; i=$((i + 1))
  done
  for k in ${need[@]+"${need[@]}"}; do [[ -n "${val[$k]:-}" ]] || { echo "refused: ${k} is required for MODE ${mode}" >&2; exit 1; }; done
  if [[ "${mode}" == classify && "${first_arg}" == u2 && -z "${val["--presence-file"]:-}" ]]; then echo "refused: classify u2 needs --presence-file (trigger 4 of stop S-4d must be evaluated)" >&2; exit 1; fi   # L2D-FC fix1 (finding 5)
  if [[ "${mode}" == make-tasks && "${first_arg}" != probe && -z "${val["--s1-dir"]:-}" && ( "${first_arg}" == u2 || "${first_arg}" == repro || "${first_arg}" == u0 || "${first_arg}" == units ) ]]; then echo "refused: make-tasks ${first_arg} needs --s1-dir" >&2; exit 1; fi
  if [[ "${mode}" == make-tasks && "${first_arg}" == units && -z "${val["--s3-dir"]:-}" ]]; then echo "refused: make-tasks units needs --s3-dir" >&2; exit 1; fi
fi
# L2D-FC change (end)
# L2D-FC change (begin; the own list of the static checks names the stage-4 files)
own=(R/kn_l2d_fc_lib_Ver2.R R/kn_l2d_fc_plugins_Ver2.R R/kn_l2d_fc_task_Ver2.R R/kn_l2d_fc_make_tasks_Ver2.R R/kn_l2d_fc_units_Ver3.R R/kn_l2d_fc_score_Ver3.R R/kn_l1e_fc_lib.R R/kn_measures.R R/kn_forecast_measures.R R/kn_run2_lib.R
     hpc/l2d_fc_job_submit_Ver3.sh hpc/l2d_fc_job_Ver3.sh hpc/l2d_fc_prep_Ver3.sh)
# L2D-FC change (end)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
fc_out="${KN_DIR}/results_hpc/l2d/${label}"   # L2D-FC change
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_s4"; mkdir -p "${logd}/submissions" "${logd}/slurm" "${fc_out}"   # L2D-FC change
slog="${logd}/submissions/${stamp}__fc_job.txt"   # L2D-FC change
echo "# l2d_fc_job_submit ${stamp}: MODE ${mode}, label ${label}, score label ${slabel:-none}, ARGS ${joined}, memory ${mem}" > "${slog}"   # L2D-FC change
case "${mode}" in
  # L2D-FC change (begin; nothing that exists is overwritten)
  make-tasks) [[ ! -e "${fc_out}/tables/tasks_l2d_s4_fc_${first_arg}.tsv" ]] || { echo "refused: ${fc_out}/tables/tasks_l2d_s4_fc_${first_arg}.tsv exists (never overwritten)" >&2; exit 1; } ;;
  tables) [[ ! -e "${fc_out}/fc_score/${slabel}/l2d_s4_fc_cells.tsv" ]] || { echo "refused: ${fc_out}/fc_score/${slabel} has its tables (never overwritten)" >&2; exit 1; } ;;
  presence) [[ ! -e "${fc_out}/tables/l2d_s4_fc_presence.tsv" ]] || { echo "refused: ${fc_out}/tables/l2d_s4_fc_presence.tsv exists (never overwritten)" >&2; exit 1; } ;;
  repro) [[ ! -e "${fc_out}/tables/l2d_s4_fc_repro.tsv" ]] || { echo "refused: the item R table exists (never overwritten)" >&2; exit 1; } ;;
  probe) [[ ! -e "${fc_out}/tables/l2d_s4_fc_probe.tsv" ]] || { echo "refused: the probe table exists (never overwritten)" >&2; exit 1; } ;;
  # L2D-FC change (end)
esac
# L2D-FC change: a value may be a folder (--s1-dir, --s3-dir, --e4-tables-dir); a file's sha256 is logged
if [[ "${mode}" != compare ]]; then for k in "${!val[@]}"; do if [[ "${k}" == --units-tag ]]; then [[ "${val[$k]}" =~ ^u[0-9]+$ && -d "${fc_out}/fc_units_${val[$k]}" && -f "${fc_out}/protocol_sha256_${val[$k]}.txt" ]] || { echo "refused: --units-tag ${val[$k]}: a tag is u followed by digits, and ${fc_out}/fc_units_<TAG> and ${fc_out}/protocol_sha256_<TAG>.txt must exist" >&2; exit 1; }; echo "# --units-tag ${val[$k]}" >> "${slog}"; continue; fi; [[ -e "${val[$k]}" ]] || { echo "refused: the file or folder is missing: ${val[$k]}" >&2; exit 1; }; if [[ -f "${val[$k]}" ]]; then echo "# ${k} ${val[$k]} sha256 $(sha256sum "${val[$k]}" | awk '{print $1}')" >> "${slog}"; else echo "# ${k} ${val[$k]} (folder)" >> "${slog}"; fi; done; fi   # L2D-FC change
# ---- rule 8: both static checks. No R runs on the login node (HPC rule of 2026-12-13): scripts/kn_static_check.sh (perl) runs here; the split-guard check (R) runs as the first step
# of the compute-node job (hpc/l2d_fc_job_Ver3.sh), which stops before its mode if the check fails or scans too few files.   # L2D-FC change
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## split-guard check R/kn_split_guard_check.R: runs in the job (hpc/l2d_fc_job_Ver3.sh), not here"; } >> "${slog}"   # L2D-FC change
if [[ ${st1} -ne 0 ]]; then echo "refused: the static check failed; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
est_line="- ${stamp} kn2_l2d_fc_${mode}: 1 job (MODE ${mode}${first_arg:+ ${first_arg}}), memory ${mem}, wall time limit 12:00:00, one CPU, CPU hours at most 12; ${estimate:-no estimate text given: write one before a real submission}"   # L2D-FC change
echo "## estimate: ${est_line#- }" >> "${slog}"   # L2D-FC change
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }   # L2D-FC change
echo "${est_line}" >> log/L2D_hpc_estimates.md   # L2D-FC change
# L2D-FC change (begin; probe and classify: the two usage files of the table, written from fc_jobs.tsv and sacct, a query of seconds)
if [[ "${mode}" == probe || "${mode}" == classify ]]; then
  mtab="${val[--tasks]}"
  case "${mtab}" in "results_hpc/l2d/${label}/tables/tasks_l2d_s4_fc_"*.tsv) ;; *) echo "refused: --tasks must be results_hpc/l2d/${label}/tables/tasks_l2d_s4_fc_<kind>.tsv" >&2; exit 1 ;; esac
  mdir="results_hpc/l2d/${label}/usage"; mkdir -p "${mdir}"; mstem="$(basename "${mtab}" .tsv)__${stamp}"
  awk -F'\t' -v t="${mtab}" '$3 == "array" && $4 == t { n++; printf "%s\t%s\t%d\n", $1, $6, n }' "${logd}/fc_jobs.tsv" > "${mdir}/${mstem}__jobs.txt"
  [[ -s "${mdir}/${mstem}__jobs.txt" ]] || { echo "refused: no array of ${mtab} in ${logd}/fc_jobs.tsv" >&2; exit 1; }
  SLURM_BITSTR_LEN=0 sacct -P -n -X -j "$(cut -f1 "${mdir}/${mstem}__jobs.txt" | paste -sd, -)" --format=JobID,State,ReqMem,ExitCode > "${mdir}/${mstem}__states.txt"
  args+=(--states "${mdir}/${mstem}__states.txt" --jobs "${mdir}/${mstem}__jobs.txt"); joined="${args[*]}"
  echo "# usage files: ${mdir}/${mstem}__states.txt ${mdir}/${mstem}__jobs.txt" >> "${slog}"
fi
# L2D-FC change (end)
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_l2d_fc_${mode}"   # L2D-FC change
export KN_L2D_FC_OWN="${own[*]}" KN_L2D_FC_ARGS="${joined}" KN_L2D_FC_MODE="${mode}" KN_L2D_LABEL="${label}" KN_L2D_SLABEL="${slabel}" KN_L2D_S4_OUT="${fc_out}" KN_L2D_S4_GATE_ONLY="" KN_SUPERSEDE=""   # L2D-FC change: through ALL, not in the --export list; the test switch and KN_SUPERSEDE reach no task
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_fc_job_Ver3.sh")   # L2D-FC change
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime 12:00:00\tlabel %s\n' "${job}" "${now_s}" "${mode}" "${joined}" "${mem}" "${label}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC change
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC change
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC change
cat "${slog}"
