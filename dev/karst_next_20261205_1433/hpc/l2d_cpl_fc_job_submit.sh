#!/usr/bin/env bash
# L2D_C.F3 (begin; replaces lines 2-26 of the original; header)
# hpc/l2d_cpl_fc_job_submit.sh -- submit the single compute-node jobs of the forecast side of stage C of line L2d (step C.F3; design/D2d_COUPLING_FC_r4.md (sha256 729bae6a1673bcb300721c178d30c513ff9a2138d58ac6e8a445994955907ac2) 6, 7, 9): the task tables, the presence
# of the check set, the checks R1, R2 and S, the probe, the classification of a forecast table, the references' checks C1 to C4, the table step and the recomputation compare. A MARKED COPY of hpc/l2d_s6_fc_job_submit_Ver5.sh (stage 6's, sha256
# e0a401b4bcc529e2ff92f361841f48bafb993bd67b0f9aef5d9ebb524ec415cf, the version in code_set_s6_v6.txt). Every change is marked `L2D_C.F3`; every other line is the original's. It only submits: the R work runs on a compute node
# (hpc/l2d_cpl_fc_job.sh), never on a login node (HPC rule of 2026-12-13). The one thing it does on the login node besides sbatch is a query of seconds (sacct), for the modes probe and classify (see below).
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_cpl_fc_job_submit.sh MODE --fc-label l2d_cpl_<date> [--score-label S] [--mem TIER] [--queue QOS] --estimate TEXT [--dry-run] -- ARGS"'
#   MODE make-tasks  R/kn_l2d_cpl_fc_make_tasks.R   ARGS KIND [--datasets T --populations T] [--option B] [--source-table T --s1-dir D --presence F]   (KIND check, ref_first, ref_main, probe, fc_first, fc_first_u4, fc_main, fc_main_u4 or units; probe runs under lib_l2d_form3)
#   MODE presence    R/kn_l2d_cpl_fc_score.R --presence  ARGS --source-table T --s1-dir D
#   MODE checks      R/kn_l2d_cpl_fc_score.R --checks    ARGS [--tasks T] [--node-kinds F]
#   MODE probe       R/kn_l2d_cpl_fc_score.R --probe     ARGS --tasks T   (the submitter adds --states and --jobs from the usage files it writes; runs under lib_l2d_form3)
#   MODE classify    R/kn_l2d_cpl_fc_score.R --classify  ARGS KIND --tasks T   (KIND as for make-tasks, units excluded; the submitter adds --states and --jobs)
#   MODE refcheck    R/kn_l2d_cpl_fc_refcheck.R          ARGS --units-table T [--slot first|all] [--c2-per-cell N] [--node-kinds F]   (C1 to C4 on every T of the slot; the PATCHED simulators are loaded: RVSIM_LIB = lib_l2d_cpl_rvsim)
#   MODE tables      R/kn_l2d_cpl_fc_score.R --tables    ARGS --units-table T --units-tag TAG [--classes-file F] [--rows-dir D] [--failed-share-file F] [--checks-file F] [--stop-file F] [--kept-file F] [--set-axis-file F]   (needs --score-label S; <label>/fc_score/S must not exist)
#   MODE compare     R/kn_l2d_cpl_fc_score.R --compare   ARGS DIR_A DIR_B   (two score folders under <label>/fc_score)
#   all paths relative to KN_DIR, characters [A-Za-z0-9_./,+-] only; a % or a .. is refused. --mem default 16G (tables: 64G). An OUT_OF_MEMORY job is resubmitted by hand at the next tier. --queue QOS: the queue of the job (default xxlarge; xlarge for
#   now, Tao 2026-12-21: the wrapper hpc/qos_xlarge_v2/sbatch rewrites it); the add-hours monitor's call is the line's own, so that the wrapper recognises it.
# probe and classify: this script writes two text files into results_hpc/l2d/<label>/usage/ before it submits (the jobs file from log/L2d_cpl/fc_jobs.tsv: one line per array of the table, `<array job id> TAB <offset> TAB <order>`,
#   the offset from field 6 of an array line; the states from `SLURM_BITSTR_LEN=0 sacct -P -n -X -j <ids> --format=JobID,State,ReqMem,ExitCode`) and adds --states and --jobs to the job's arguments.
# One job, 12:00:00, one CPU, one add-hours monitor (qos small, 3 days). Submission log: log/L2d_cpl/submissions/<time>__fc_job.txt; job ids: log/L2d_cpl/fc_jobs.tsv; Slurm output: log/L2d_cpl/slurm/.
# Estimate lines go to log/L2D_hpc_estimates.md before sbatch (required for a real submission), sacct lines (hpc/l2d_form_sacct.sh, used as it is) to log/L2D_hpc_actual.md.
# L2D_C.F3 (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
# L2D_C.F3 (begin; replaces lines 30-30 of the original; usage)
usage="usage: l2d_cpl_fc_job_submit.sh make-tasks|presence|checks|probe|classify|refcheck|tables|compare --fc-label l2d_cpl_<date> [--score-label S] [--mem TIER] [--queue QOS] --estimate TEXT [--dry-run] -- ARGS"
# L2D_C.F3 (end)
mode="${1:?${usage}}"; shift
label=""; slabel=""; mem=""; dry=0; estimate=""; qos="xxlarge"   # L2D-FC change   # L2D_C.F3
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in --queue) qos="${2:?}"; shift 2 ;; --fc-label) label="${2:?}"; shift 2 ;; --score-label) slabel="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;   # L2D-FC change   # L2D_C.F3
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;; esac   # L2D-FC change
done
[[ "${1:-}" == "--" ]] || { echo "refused: ARGS must follow -- (${usage})" >&2; exit 2; }
shift; args=("$@")
case "${mode}" in make-tasks|presence|checks|probe|classify|refcheck|tables|compare) ;; *) echo "refused: MODE ${mode} (${usage})" >&2; exit 1 ;; esac   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
[[ -n "${mem}" ]] || { [[ "${mode}" == tables ]] && mem=64G || mem=16G; }
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
[[ "${label}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --fc-label must be l2d_cpl_<date>" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-C label is never overwritten)" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
[[ -z "${slabel}" || "${slabel}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: --score-label S (letters, digits, _ . -; not beginning with a dot)" >&2; exit 1; }
[[ ( "${mode}" != tables && "${mode}" != dscores ) || -n "${slabel}" ]] || { echo "refused: MODE ${mode} needs --score-label S" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change
joined="${args[*]:-}"
[[ -n "${joined}" && "${joined}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: ARGS empty or holding a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in "${args[@]}"; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
for x in "${args[@]}"; do case "${x}" in --label|--l2d-root|--out|--score-label|--code-hash|--supersede|--force|--states|--jobs) echo "refused: ${x} is not for ARGS (the mode, the labels, the root and the usage files are fixed by this script)" >&2; exit 1 ;; esac; done   # L2D-FC change
# L2D_C.F3 (begin; replaces lines 50-86 of the original; the arguments of each mode)
# L2D_C.F3: the ARGS of each mode of stage C
kinds_ok=(check ref_first ref_main probe fc_first fc_first_u4 fc_main fc_main_u4 units)
case "${mode}" in
  make-tasks) allowed=(--datasets --populations --option --out --source-table --s1-dir --presence); need=() ;;
  presence) allowed=(--source-table --s1-dir); need=(--source-table --s1-dir) ;;
  checks) allowed=(--tasks --node-kinds); need=() ;;
  probe) allowed=(--tasks); need=(--tasks) ;;
  classify) allowed=(--tasks); need=(--tasks) ;;
  refcheck) allowed=(--units-table --slot --c2-per-cell --node-kinds --part --of); need=(--units-table) ;;
  tables) allowed=(--units-table --classes-file --rows-dir --failed-share-file --checks-file --stop-file --kept-file --set-axis-file --units-tag); need=(--units-table --units-tag) ;;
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
    [[ ${ok} == 1 ]] || { echo "refused: MODE ${mode} needs a table kind as its first argument (check, ref_first, ref_main, probe, fc_first, fc_first_u4, fc_main, fc_main_u4; make-tasks also takes units)" >&2; exit 1; }
    start=1
  fi
  for (( i = start; i < ${#args[@]}; i++ )); do
    ok=0; for k in ${allowed[@]+"${allowed[@]}"}; do [[ "${args[$i]}" == "${k}" ]] && ok=1; done
    [[ ${ok} == 1 ]] || { echo "refused: unknown argument ${args[$i]} for MODE ${mode}" >&2; exit 1; }
    v="${args[$((i + 1))]:-}"; [[ -n "${v}" && "${v}" != --* ]] || { echo "refused: ${args[$i]} needs a value" >&2; exit 1; }
    val["${args[$i]}"]="${v}"; i=$((i + 1))
  done
  for k in ${need[@]+"${need[@]}"}; do [[ -n "${val[$k]:-}" ]] || { echo "refused: ${k} is required for MODE ${mode}" >&2; exit 1; }; done
  if [[ "${mode}" == make-tasks ]]; then
    if [[ "${first_arg}" == check ]]; then for k in --source-table --s1-dir --presence; do [[ -n "${val[$k]:-}" ]] || { echo "refused: make-tasks check needs ${k}" >&2; exit 1; }; done
    elif [[ "${first_arg}" != probe ]]; then for k in --datasets --populations; do [[ -n "${val[$k]:-}" ]] || { echo "refused: make-tasks ${first_arg} needs ${k}" >&2; exit 1; }; done; fi
  fi
fi
# L2D_C.F3 (end)
# L2D_C.F3 (begin; replaces lines 87-90 of the original; the own list of the static checks)
own=(R/kn_l2d_cpl_fc_lib.R R/kn_l2d_cpl_fc_plugins.R R/kn_l2d_cpl_fc_task.R R/kn_l2d_cpl_fc_make_tasks.R R/kn_l2d_cpl_fc_units.R R/kn_l2d_cpl_fc_score.R R/kn_l2d_cpl_fc_refcheck.R R/kn_l1e_fc_lib.R R/kn_measures.R R/kn_forecast_measures.R R/kn_run2_lib.R
     hpc/l2d_cpl_fc_job_submit.sh hpc/l2d_cpl_fc_job.sh hpc/l2d_cpl_fc_prep.sh)
# L2D_C.F3 (end)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
fc_out="${KN_DIR}/results_hpc/l2d/${label}"   # L2D-FC change
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_cpl"; mkdir -p "${logd}/submissions" "${logd}/slurm" "${fc_out}"   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
slog="${logd}/submissions/${stamp}__fc_job.txt"   # L2D-FC change
echo "# l2d_fc_job_submit ${stamp}: MODE ${mode}, label ${label}, score label ${slabel:-none}, ARGS ${joined}, memory ${mem}" > "${slog}"   # L2D-FC change
# L2D_C.F3 (begin; replaces lines 97-107 of the original; nothing that exists is overwritten)
case "${mode}" in
  # L2D_C.F3: nothing that exists is overwritten
  make-tasks) [[ ! -e "${fc_out}/tables/tasks_l2d_cpl_fc_${first_arg}.tsv" ]] || { echo "refused: ${fc_out}/tables/tasks_l2d_cpl_fc_${first_arg}.tsv exists (never overwritten)" >&2; exit 1; } ;;
  tables) [[ ! -e "${fc_out}/fc_score/${slabel}/l2d_cpl_fc_cells.tsv" ]] || { echo "refused: ${fc_out}/fc_score/${slabel} has its tables (never overwritten)" >&2; exit 1; } ;;
  presence) [[ ! -e "${fc_out}/tables/l2d_cpl_fc_presence.tsv" ]] || { echo "refused: ${fc_out}/tables/l2d_cpl_fc_presence.tsv exists (never overwritten)" >&2; exit 1; } ;;
  checks) [[ ! -e "${fc_out}/tables/l2d_cpl_fc_checks.tsv" ]] || { echo "refused: the checks table exists (never overwritten)" >&2; exit 1; } ;;
  probe) [[ ! -e "${fc_out}/tables/l2d_cpl_fc_probe.tsv" ]] || { echo "refused: the probe table exists (never overwritten)" >&2; exit 1; } ;;
esac
# L2D_C.F3 (end)
# L2D_C.F3 (begin; replaces lines 108-110 of the original; the values of the arguments, the tag and the protocol file)
# L2D_C.F3: a value may be a file or a folder (it must exist and its sha256 is logged); the values of --option, --slot, --c2-per-cell, --part and --of are not paths; the unit-folder tag of a table job must name an existing folder
if [[ "${mode}" != compare ]]; then for k in "${!val[@]}"; do
  case "${k}" in --option|--slot|--c2-per-cell|--part|--of) echo "# ${k} ${val[$k]}" >> "${slog}"; continue ;; esac
  if [[ "${k}" == --units-tag ]]; then [[ "${val[$k]}" =~ ^u[0-9]+$ && -d "${fc_out}/fc_units_${val[$k]}" ]] || { echo "refused: --units-tag ${val[$k]}: a tag is u followed by digits and ${fc_out}/fc_units_<TAG> must exist" >&2; exit 1; }; echo "# --units-tag ${val[$k]}" >> "${slog}"; continue; fi
  [[ -e "${val[$k]}" ]] || { echo "refused: the file or folder is missing: ${val[$k]}" >&2; exit 1; }
  if [[ -f "${val[$k]}" ]]; then echo "# ${k} ${val[$k]} sha256 $(sha256sum "${val[$k]}" | awk '{print $1}')" >> "${slog}"; else echo "# ${k} ${val[$k]} (folder)" >> "${slog}"; fi
done; fi
# the one protocol file of stage C (note 6): every table and refcheck job compares it at its start
if [[ "${mode}" == tables || "${mode}" == refcheck ]]; then [[ -f "${fc_out}/protocol_fc_sha256.txt" ]] || { echo "refused: the protocol file ${fc_out}/protocol_fc_sha256.txt does not exist (note 6)" >&2; exit 1; }; fi
# L2D_C.F3 (end)
# ---- rule 8: both static checks. No R runs on the login node (HPC rule of 2026-12-13): scripts/kn_static_check.sh (perl) runs here; the split-guard check (R) runs as the first step
# of the compute-node job (hpc/l2d_cpl_fc_job.sh), which stops before its mode if the check fails or scans too few files.   # L2D-FC change   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix   # L2D_C.F3
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## split-guard check R/kn_split_guard_check.R: runs in the job (hpc/l2d_cpl_fc_job.sh), not here"; } >> "${slog}"   # L2D-FC change   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix   # L2D_C.F3
if [[ ${st1} -ne 0 ]]; then echo "refused: the static check failed; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
est_line="- ${stamp} kn2_l2d_cpl_fc_${mode}: 1 job (MODE ${mode}${first_arg:+ ${first_arg}}), memory ${mem}, wall time limit 12:00:00, one CPU, CPU hours at most 12; ${estimate:-no estimate text given: write one before a real submission}"   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
echo "## estimate: ${est_line#- }" >> "${slog}"   # L2D-FC change
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }   # L2D-FC change
echo "${est_line}" >> log/L2D_hpc_estimates.md   # L2D-FC change
# L2D-FC change (begin; probe and classify: the two usage files of the table, written from fc_jobs.tsv and sacct, a query of seconds)
if [[ "${mode}" == probe || "${mode}" == classify ]]; then   # L2D-S6 change   # L2D_C.F3
  mtab="${val[--tasks]}"
  case "${mtab}" in "results_hpc/l2d/${label}/tables/tasks_l2d_cpl_fc_"*.tsv) ;; *) echo "refused: --tasks must be results_hpc/l2d/${label}/tables/tasks_l2d_cpl_fc_<kind>.tsv" >&2; exit 1 ;; esac   # L2D-S6 change   # L2D_C.F3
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
name="kn2_l2d_cpl_fc_${mode}"   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
export KN_L2D_FC_OWN="${own[*]}" KN_L2D_FC_ARGS="${joined}" KN_L2D_FC_MODE="${mode}" KN_L2D_LABEL="${label}" KN_L2D_SLABEL="${slabel}" KN_L2D_CPL_OUT="${fc_out}" KN_L2D_CPLFC_GATE_ONLY="" KN_SUPERSEDE=""   # L2D-FC change: through ALL, not in the --export list; the test switch and KN_SUPERSEDE reach no task   # L2D-S6 change   # L2D_C.F3
# L2D-S6 change (begin; the sbatch call of stage C: the job script)   # L2D_C.F3
# L2D_C.F3 (begin; a changed command of several lines)
job=$(sbatch --parsable --qos="${qos}" --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_cpl_fc_job.sh")   # L2D-FC change   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
# L2D_C.F3 (end)
# L2D-S6 change (end)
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
