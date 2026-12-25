#!/usr/bin/env bash
# l2d_s6_fc_job_submit_Ver5.sh, step 6.13fix (L2D_6.13fix, 2026-12-20): Ver5 of l2d_s6_fc_job_submit_Ver4.sh (unchanged); the names of the R scripts that follow the fix of the unit step for data sets planned in one arm only (kn_l2d_s6_fc_units_Ver4.R, kn_l2d_s6_fc_score_Ver4.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D_6.13fix`. L2D_6.13fix
# l2d_s6_fc_job_submit_Ver4.sh, step 6.12fix (L2D_6.4, 2026-12-20): Ver4 of l2d_s6_fc_job_submit_Ver3.sh (unchanged); the names of the R scripts of defects 1 and 2 (kn_l2d_s6_export_Ver3.R, kn_l2d_s6_fc_units_Ver3.R, kn_l2d_s6_fc_score_Ver3.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D-S6 fix3`. L2D-S6 fix3
# Ver3 of l2d_s6_fc_job_submit_Ver2.sh (sha256 bd9259a53c54f7240e987017573b2b97cbb723b8a5218c6376badb7bced83a7e), step 6.6b (L2D_6.6b, 2026-12-20): every reference to another stage-6 file names that file's latest version; no other change.   # L2D-S6 names
# Ver2 of hpc/l2d_s6_fc_job_submit.sh: the fix round of L2D_6.4 after audit 6.5 (log/L2D_6.5.md, briefs/L2D_6.5_fixB.md); hpc/l2d_s6_fc_job_submit.sh is unchanged. Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: the names of the Ver2 files (the own list of the static checks, the job script).   # L2D-S6 fix1
# L2D-S6 change (begin; replaces lines 2-20 of the original: the header)
# hpc/l2d_s6_fc_job_submit_Ver5.sh -- submit the single compute-node jobs of the forecast side of stage 6 of line L2d (step 6.4, code B; design/D2d_U3U4_r2.md (sha256 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) 15.2, 15.3): the task tables, the presence step,   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
# item R, the probe checks, the classification of a forecast table, the table step, package D at distance 2 and the recomputation compare. A MARKED COPY of hpc/l2d_fc_job_submit_Ver3.sh (stage 4's, sha256
# b1e69f806cb755d1dd3542ba3a1b27d404a1f4a0998227257a9667f2ebd66c81, the version in force). Every change is marked `L2D-S6 change`; every other line is the original's. It only submits: the R work runs on a compute node
# (hpc/l2d_s6_fc_job_Ver5.sh), never on a login node (HPC rule of 2026-12-13). The one thing it does on the login node besides sbatch is a query of seconds (sacct), for the modes probe, xbprobe and classify (see below).   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_s6_fc_job_submit_Ver5.sh MODE --fc-label l2d_s6_<date> [--score-label S] [--mem TIER] --estimate TEXT [--dry-run] -- ARGS"'   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
#   MODE make-tasks  R/kn_l2d_s6_fc_make_tasks_Ver2.R   ARGS KIND [--s1-dir D] [--s3-dir D] [--first T] [--fit T] [--presence F] [--repro-table T] [--fc-table T] [--xb-table T] [--hng-list F]   (KIND repro, fc, probe, xbprobe, u0, units or xb; probe and xbprobe run under lib_l2d_form3)   # L2D-S6 fix1
#   MODE presence    R/kn_l2d_s6_fc_score_Ver4.R --presence  ARGS [--tasks T] [--e4-tables-dir D]   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   MODE repro       R/kn_l2d_s6_fc_score_Ver4.R --repro     ARGS --tasks T   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   MODE probe       R/kn_l2d_s6_fc_score_Ver4.R --probe     ARGS --tasks T   (the submitter adds --states and --jobs from the usage files it writes; runs under lib_l2d_form3)   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   MODE xbprobe     R/kn_l2d_s6_fc_score_Ver4.R --xbprobe   ARGS --tasks T   (the same, for the records the export task wrote)   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   MODE classify    R/kn_l2d_s6_fc_score_Ver4.R --classify  ARGS KIND --tasks T [--presence-file F]   (KIND repro, probe, xbprobe, fc, xb or u0; --presence-file is REQUIRED for fc and xb; the submitter adds --states and --jobs)   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   MODE tables      R/kn_l2d_s6_fc_score_Ver4.R --tables    ARGS --units-table T --truth-cells F --units-tag TAG [--fc-table T] [--repro-file F] [--classes-file F] [--rows-file-fc F] [--rows-file-xb F] [--rows-file-u0 F] [--failed-share-file F] [--s6d-file F]   (needs --score-label S; <label>/fc_score/S must not exist)   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   MODE dscores     R/kn_l2d_s6_fc_score_Ver4.R --dscores-xb ARGS --fit-dir D --xb-dir D --units-tag TAG   (needs --score-label S)   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   MODE compare     R/kn_l2d_s6_fc_score_Ver4.R --compare   ARGS DIR_A DIR_B   (two score folders under <label>/fc_score)   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   all paths relative to KN_DIR, characters [A-Za-z0-9_./,+-] only; a % or a .. is refused. --mem default 16G (tables: 64G). An OUT_OF_MEMORY job is resubmitted by hand at the next tier.
# probe, xbprobe and classify: this script writes two text files into results_hpc/l2d/<label>/usage/ before it submits (the jobs file from log/L2d_s6/fc_jobs.tsv: one line per array of the table, `<array job id> TAB <offset> TAB <order>`,
#   the offset from field 6 of an array line; the states from `SLURM_BITSTR_LEN=0 sacct -P -n -X -j <ids> --format=JobID,State,ReqMem,ExitCode`) and adds --states and --jobs to the job's arguments.
# One job, qos xxlarge, 12:00:00, one CPU, one add-hours monitor (qos small, 3 days). Submission log: log/L2d_s6/submissions/<time>__fc_job.txt; job ids: log/L2d_s6/fc_jobs.tsv; Slurm output: log/L2d_s6/slurm/.
# Estimate lines go to log/L2D_hpc_estimates.md before sbatch (required for a real submission), sacct lines (hpc/l2d_form_sacct.sh, used as it is) to log/L2D_hpc_actual.md.
# L2D-S6 change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_s6_fc_job_submit_Ver5.sh make-tasks|presence|repro|probe|xbprobe|classify|tables|dscores|compare --fc-label l2d_s6_<date> [--score-label S] [--mem TIER] --estimate TEXT [--dry-run] -- ARGS"   # L2D-FC change   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
mode="${1:?${usage}}"; shift
label=""; slabel=""; mem=""; dry=0; estimate=""   # L2D-FC change
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in --fc-label) label="${2:?}"; shift 2 ;; --score-label) slabel="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;   # L2D-FC change
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;; esac   # L2D-FC change
done
[[ "${1:-}" == "--" ]] || { echo "refused: ARGS must follow -- (${usage})" >&2; exit 2; }
shift; args=("$@")
case "${mode}" in make-tasks|presence|repro|probe|xbprobe|classify|tables|dscores|compare) ;; *) echo "refused: MODE ${mode} (${usage})" >&2; exit 1 ;; esac   # L2D-FC change   # L2D-S6 change
[[ -n "${mem}" ]] || { [[ "${mode}" == tables ]] && mem=64G || mem=16G; }
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
[[ "${label}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --fc-label must be l2d_s6_<date>" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-6 label is never overwritten)" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change
[[ -z "${slabel}" || "${slabel}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: --score-label S (letters, digits, _ . -; not beginning with a dot)" >&2; exit 1; }
[[ ( "${mode}" != tables && "${mode}" != dscores ) || -n "${slabel}" ]] || { echo "refused: MODE ${mode} needs --score-label S" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change
joined="${args[*]:-}"
[[ -n "${joined}" && "${joined}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: ARGS empty or holding a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in "${args[@]}"; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
for x in "${args[@]}"; do case "${x}" in --label|--l2d-root|--out|--score-label|--code-hash|--supersede|--force|--states|--jobs) echo "refused: ${x} is not for ARGS (the mode, the labels, the root and the usage files are fixed by this script)" >&2; exit 1 ;; esac; done   # L2D-FC change
# L2D-FC change (begin; the ARGS of each mode)
kinds_ok=(repro fc probe xbprobe u0 units xb)   # L2D-S6 change
case "${mode}" in
  make-tasks) allowed=(--s1-dir --s3-dir --first --fit --presence --repro-table --fc-table --xb-table --hng-list); need=() ;;   # L2D-S6 change
  presence) allowed=(--tasks --e4-tables-dir); need=() ;;
  repro) allowed=(--tasks); need=(--tasks) ;;
  probe) allowed=(--tasks); need=(--tasks) ;;
  xbprobe) allowed=(--tasks); need=(--tasks) ;;   # L2D-S6 change
  classify) allowed=(--tasks --presence-file); need=(--tasks) ;;
  tables) allowed=(--units-table --truth-cells --fc-table --repro-file --classes-file --rows-file-fc --rows-file-xb --rows-file-u0 --failed-share-file --s6d-file --units-tag); need=(--units-table --truth-cells --units-tag) ;;   # L2D-FC fix S-4c   # L2D-S6 change
  dscores) allowed=(--fit-dir --xb-dir --units-tag); need=(--fit-dir --xb-dir --units-tag) ;;   # L2D-S6 change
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
    [[ ${ok} == 1 ]] || { echo "refused: MODE ${mode} needs a table kind as its first argument (repro, fc, probe, xbprobe, u0 or xb; make-tasks also takes units)" >&2; exit 1; }   # L2D-S6 change
    start=1
  fi
  for (( i = start; i < ${#args[@]}; i++ )); do
    ok=0; for k in ${allowed[@]+"${allowed[@]}"}; do [[ "${args[$i]}" == "${k}" ]] && ok=1; done
    [[ ${ok} == 1 ]] || { echo "refused: unknown argument ${args[$i]} for MODE ${mode}" >&2; exit 1; }
    v="${args[$((i + 1))]:-}"; [[ -n "${v}" && "${v}" != --* ]] || { echo "refused: ${args[$i]} needs a value" >&2; exit 1; }
    val["${args[$i]}"]="${v}"; i=$((i + 1))
  done
  for k in ${need[@]+"${need[@]}"}; do [[ -n "${val[$k]:-}" ]] || { echo "refused: ${k} is required for MODE ${mode}" >&2; exit 1; }; done
  if [[ "${mode}" == classify && ( "${first_arg}" == fc || "${first_arg}" == xb ) && -z "${val["--presence-file"]:-}" ]]; then echo "refused: classify ${first_arg} needs --presence-file (trigger 4 of stop S-6d must be evaluated)" >&2; exit 1; fi   # L2D-S6 change
  if [[ "${mode}" == make-tasks && "${first_arg}" != probe && "${first_arg}" != xbprobe && -z "${val["--s1-dir"]:-}" && ( "${first_arg}" == fc || "${first_arg}" == xb || "${first_arg}" == repro || "${first_arg}" == u0 || "${first_arg}" == units ) ]]; then echo "refused: make-tasks ${first_arg} needs --s1-dir" >&2; exit 1; fi   # L2D-S6 change
  if [[ "${mode}" == make-tasks && "${first_arg}" == units && -z "${val["--s3-dir"]:-}" ]]; then echo "refused: make-tasks units needs --s3-dir" >&2; exit 1; fi
fi
# L2D-FC change (end)
# L2D-S6 change (begin; the own list of the static checks names the stage-6 files)
own=(R/kn_l2d_s6_fc_lib.R R/kn_l2d_s6_fc_plugins.R R/kn_l2d_s6_fc_task.R R/kn_l2d_s6_fc_make_tasks_Ver2.R R/kn_l2d_s6_fc_units_Ver4.R R/kn_l2d_s6_fc_score_Ver4.R R/kn_l1e_fc_lib.R R/kn_measures.R R/kn_forecast_measures.R R/kn_run2_lib.R   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
     hpc/l2d_s6_fc_job_submit_Ver5.sh hpc/l2d_s6_fc_job_Ver5.sh hpc/l2d_s6_fc_prep_Ver4.sh)   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
# L2D-S6 change (end)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
fc_out="${KN_DIR}/results_hpc/l2d/${label}"   # L2D-FC change
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_s6"; mkdir -p "${logd}/submissions" "${logd}/slurm" "${fc_out}"   # L2D-FC change   # L2D-S6 change
slog="${logd}/submissions/${stamp}__fc_job.txt"   # L2D-FC change
echo "# l2d_fc_job_submit ${stamp}: MODE ${mode}, label ${label}, score label ${slabel:-none}, ARGS ${joined}, memory ${mem}" > "${slog}"   # L2D-FC change
case "${mode}" in
  # L2D-S6 change (begin; nothing that exists is overwritten)
  make-tasks) [[ ! -e "${fc_out}/tables/tasks_l2d_s6_fc_${first_arg}.tsv" ]] || { echo "refused: ${fc_out}/tables/tasks_l2d_s6_fc_${first_arg}.tsv exists (never overwritten)" >&2; exit 1; } ;;
  tables) [[ ! -e "${fc_out}/fc_score/${slabel}/l2d_s6_fc_cells.tsv" ]] || { echo "refused: ${fc_out}/fc_score/${slabel} has its tables (never overwritten)" >&2; exit 1; } ;;
  dscores) [[ ! -e "${fc_out}/fc_score/${slabel}/l2d_s6_fc_dscores_xb.tsv" ]] || { echo "refused: ${fc_out}/fc_score/${slabel}/l2d_s6_fc_dscores_xb.tsv exists (never overwritten)" >&2; exit 1; } ;;
  presence) [[ ! -e "${fc_out}/tables/l2d_s6_fc_presence.tsv" ]] || { echo "refused: ${fc_out}/tables/l2d_s6_fc_presence.tsv exists (never overwritten)" >&2; exit 1; } ;;
  repro) [[ ! -e "${fc_out}/tables/l2d_s6_fc_repro.tsv" ]] || { echo "refused: the item R table exists (never overwritten)" >&2; exit 1; } ;;
  probe) [[ ! -e "${fc_out}/tables/l2d_s6_fc_probe.tsv" ]] || { echo "refused: the probe table exists (never overwritten)" >&2; exit 1; } ;;
  xbprobe) [[ ! -e "${fc_out}/tables/l2d_s6_fc_xbprobe.tsv" ]] || { echo "refused: the xb probe table exists (never overwritten)" >&2; exit 1; } ;;
  # L2D-S6 change (end)
esac
# L2D-FC change: a value may be a folder (--s1-dir, --s3-dir, --e4-tables-dir); a file's sha256 is logged
if [[ "${mode}" != compare ]]; then for k in "${!val[@]}"; do if [[ "${k}" == --units-tag ]]; then [[ "${val[$k]}" =~ ^u[0-9]+$ && -d "${fc_out}/fc_units_${val[$k]}" && -f "${fc_out}/protocol_sha256_${val[$k]}.txt" ]] || { echo "refused: --units-tag ${val[$k]}: a tag is u followed by digits, and ${fc_out}/fc_units_<TAG> and ${fc_out}/protocol_sha256_<TAG>.txt must exist" >&2; exit 1; }; echo "# --units-tag ${val[$k]}" >> "${slog}"; continue; fi; [[ -e "${val[$k]}" ]] || { echo "refused: the file or folder is missing: ${val[$k]}" >&2; exit 1; }; if [[ -f "${val[$k]}" ]]; then echo "# ${k} ${val[$k]} sha256 $(sha256sum "${val[$k]}" | awk '{print $1}')" >> "${slog}"; else echo "# ${k} ${val[$k]} (folder)" >> "${slog}"; fi; done; fi   # L2D-FC change
if [[ "${mode}" == tables || "${mode}" == dscores ]]; then [[ -f "${fc_out}/protocol_xb_sha256.txt" ]] || { echo "refused: the protocol file ${fc_out}/protocol_xb_sha256.txt does not exist (U 15.3)" >&2; exit 1; }; fi   # L2D-S6 change
# ---- rule 8: both static checks. No R runs on the login node (HPC rule of 2026-12-13): scripts/kn_static_check.sh (perl) runs here; the split-guard check (R) runs as the first step
# of the compute-node job (hpc/l2d_s6_fc_job_Ver5.sh), which stops before its mode if the check fails or scans too few files.   # L2D-FC change   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## split-guard check R/kn_split_guard_check.R: runs in the job (hpc/l2d_s6_fc_job_Ver5.sh), not here"; } >> "${slog}"   # L2D-FC change   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
if [[ ${st1} -ne 0 ]]; then echo "refused: the static check failed; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
est_line="- ${stamp} kn2_l2d_s6_fc_${mode}: 1 job (MODE ${mode}${first_arg:+ ${first_arg}}), memory ${mem}, wall time limit 12:00:00, one CPU, CPU hours at most 12; ${estimate:-no estimate text given: write one before a real submission}"   # L2D-FC change   # L2D-S6 change
echo "## estimate: ${est_line#- }" >> "${slog}"   # L2D-FC change
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }   # L2D-FC change
echo "${est_line}" >> log/L2D_hpc_estimates.md   # L2D-FC change
# L2D-FC change (begin; probe and classify: the two usage files of the table, written from fc_jobs.tsv and sacct, a query of seconds)
if [[ "${mode}" == probe || "${mode}" == xbprobe || "${mode}" == classify ]]; then   # L2D-S6 change
  mtab="${val[--tasks]}"
  case "${mtab}" in "results_hpc/l2d/${label}/tables/tasks_l2d_s6_fc_"*.tsv) ;; *) echo "refused: --tasks must be results_hpc/l2d/${label}/tables/tasks_l2d_s6_fc_<kind>.tsv" >&2; exit 1 ;; esac   # L2D-S6 change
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
name="kn2_l2d_s6_fc_${mode}"   # L2D-FC change   # L2D-S6 change
export KN_L2D_FC_OWN="${own[*]}" KN_L2D_FC_ARGS="${joined}" KN_L2D_FC_MODE="${mode}" KN_L2D_LABEL="${label}" KN_L2D_SLABEL="${slabel}" KN_L2D_S6_OUT="${fc_out}" KN_L2D_S6_GATE_ONLY="" KN_SUPERSEDE=""   # L2D-FC change: through ALL, not in the --export list; the test switch and KN_SUPERSEDE reach no task   # L2D-S6 change
# L2D-S6 change (begin; the sbatch call of stage 6: the job script)
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_s6_fc_job_Ver5.sh")   # L2D-FC change   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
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
