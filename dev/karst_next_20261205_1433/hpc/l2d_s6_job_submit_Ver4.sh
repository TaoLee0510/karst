#!/usr/bin/env bash
# l2d_s6_job_submit_Ver4.sh, step 6.12fix (L2D_6.4, 2026-12-20): Ver4 of l2d_s6_job_submit_Ver3.sh (unchanged); the names of the R scripts of defects 1 and 2 (kn_l2d_s6_export_Ver3.R, kn_l2d_s6_fc_units_Ver3.R, kn_l2d_s6_fc_score_Ver3.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D-S6 fix3`. L2D-S6 fix3
# Ver3 of l2d_s6_job_submit_Ver2.sh (sha256 e8bd6c23a939f53a7747c55aed26d9058f4bd007e246f79cde64783916d47417), step 6.6b (L2D_6.6b, 2026-12-20): the build constant of G1 filled in with the 64 digits of build_sha256 of lib_l2d_form3 (c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938, from results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv, sha256 9d282e8ec3f4b8f204386c62ae620784ef97ea91f0202a2da71a9976224c4a4b, job 25565512); every reference to another stage-6 file names that file's latest version; no other change.   # L2D-S6 build constant filled   # L2D-S6 names
# Ver2 (fix round of L2D_6.3 after audit 6.5, log/L2D_6.5.md; hpc/l2d_s6_job_submit.sh is unchanged). Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: file names (Ver2 files), S1 (the --supersede refusal in the option case is marked); the Ver2 R files and scripts.
# L2D-S6 change (begin; replaces the header of the original, lines 2-24)
# Submit one stage-6 L2d job that is not a fit array (stage 6 of line L2d, step 6.3; design/D2d_U3U4_r2.md 12, 13, 15.3). A MARKED COPY of hpc/l2d_s4_job_submit_Ver3.sh (sha256 f334bf5303bef4d7ec83bbff18ee56915a28e82ad4a5d2d3ae639ab3366be298, the version in
# force). Every change is marked `L2D-S6 change`. Run on the HPC login node through a login shell; it only submits, the R work runs on compute nodes (hpc/l2d_s6_job_Ver4.sh), never on a login node:   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_s6_job_submit_Ver4.sh --job JOB --label l2d_s6_<date> --mem TIER --estimate TEXT [--array LIST] [--nodes DIR] [--time HH:MM:SS] [--after JOBID] [--dry-run] -- ARGS"'   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
#   JOB   frame | tasks | export_table | chk_source | chk_identity | chk_control | chk_compare | chk_rebuild | chk_rebuild_collect | chk_modes | chk_r8 | chk_times | chk_timing | chk_gate | missing | units | summary | export | recompute
#   --array LIST   for `units`, `chk_rebuild` and `export` (the parts 1..N, the 150 fits of the rebuild array, the task numbers of the export table); no % throttle
#   --nodes DIR    for `export` only: stage 2's node folder (read only; KN_L2D_NODES)
#   export (15.3): the second export under rule (b) of D4; one array task per stored fit of a new form; the checks gate log/gate_l2d_s6_checks.txt must read PASS for the build and the label, at submission and in every task. `--supersede` is refused.
#   missing: ARGS starts with the task table (results_hpc/l2d/<label>/tables/tasks_l2d_s6_<check|modes|pilot>.tsv); this script writes the two text files R/kn_run2_missing.R needs into results_hpc/l2d/<label>/usage/
#     (the jobs file from log/L2d_s6/jobs.tsv: one line per array of the table, `<array job id> TAB <offset> TAB <order>`; the states from `SLURM_BITSTR_LEN=0 sacct -P -n -X -j <ids> --format=JobID,State,ReqMem,ExitCode`,
#     a query of seconds) and submits the job with the table, the states file and the jobs file as its arguments.
#   ARGS (relative paths, characters [A-Za-z0-9_./,+-] only) as hpc/l2d_s6_job_Ver4.sh lists them. The output folder is results_hpc/l2d/<label>/tables/.   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
# Per task: qos xxlarge, one CPU; one add-hours monitor (qos small, 3 days) per submission; an estimate line (jobs, memory, wall time, CPU hours) is appended to log/L2D_hpc_estimates.md before sbatch.
# Both static checks on the job's files first (both exit 0, every R file scanned that the checker does not skip by exact name). Job name kn2_l2d_s6_<JOB>. Slurm output: log/L2d_s6/slurm/.
# Nothing is submitted by this file's author: the steps of RED (6.6 and following) run it after the audit.
# L2D-S6 change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-S6 change (begin; the gate check and the gate-only mode of the job submitter)
# The gate check of stage 6 (design/D2d_U3U4_r2.md 12 and 15.3; stage-4 note 3.1): the same text in hpc/l2d_s6_submit_Ver4.sh, hpc/l2d_s6_array_task_Ver4.sh, hpc/l2d_s6_job_Ver4.sh and hpc/l2d_s6_job_submit_Ver4.sh (the audit compares the texts).   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
#   l2d_s6_gate_check STUDY_FOLDER LABEL TABLE_FILE_NAME   returns 0 when the gate holds, else prints `refused: ...` to stderr and returns 1.
# The kind of the table is its file name (tasks_l2d_s6_check.tsv, tasks_l2d_s6_modes.tsv, tasks_l2d_s6_pilot.tsv, tasks_l2d_s6_export.tsv, and for the forecast copies tasks_l2d_s6_fc_xb.tsv); the table is never read.
# The gate files are always <study folder>/log/...; no environment variable names another file. <B> is computed here from the four files of the library at every call (never taken from the caller): the sha256 of the four
# lines `<sha256>  <path>` sorted by path in the C locale. Every kind: <B> equals the constant of G1. Kinds pilot, export and fc_xb: log/gate_l2d_s6_checks.txt has at least three lines, line 1 (trimmed) is PASS, line 2 is
# build_sha256=<B>, line 3 is label=<LABEL>. Kind fc_xb in addition: log/gate_l2d_s6_xb.txt with the same three lines.
l2d_s6_build_const="c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938"   # L2D-S6 build constant (G1): the full 64-digit build hash of lib_l2d_form3 (build_sha256 of its L2D_BUILD.tsv, pasted by the main session)   # L2D-S6 build constant filled
l2d_s6_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
l2d_s6_line() { awk -v n="$2" 'NR == n { print; exit }' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }
l2d_s6_gate_file() {   # file build label
  [[ -f "$1" && "$(awk 'END { print NR }' "$1")" -ge 3 ]] || { echo "refused: $1 is missing or has fewer than three lines" >&2; return 1; }
  [[ "$(l2d_s6_line "$1" 1)" == "PASS" ]] || { echo "refused: line 1 of $1 is not PASS" >&2; return 1; }
  [[ "$(l2d_s6_line "$1" 2)" == "build_sha256=$2" ]] || { echo "refused: line 2 of $1 does not name build $2" >&2; return 1; }
  [[ "$(l2d_s6_line "$1" 3)" == "label=$3" ]] || { echo "refused: line 3 of $1 is not label=$3" >&2; return 1; }
  return 0
}
l2d_s6_gate_check() {
  local study="$1" label="$2" table="$3" lib kind b f
  [[ "${label}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${label} is not l2d_s6_<date>" >&2; return 1; }
  case "${table}" in
    tasks_l2d_s6_check.tsv) kind=check ;; tasks_l2d_s6_modes.tsv) kind=modes ;; tasks_l2d_s6_pilot.tsv) kind=pilot ;; tasks_l2d_s6_export.tsv) kind=export ;; tasks_l2d_s6_fc_xb.tsv) kind=fc_xb ;;
    *) echo "refused: the table ${table} is not one of tasks_l2d_s6_check.tsv, tasks_l2d_s6_modes.tsv, tasks_l2d_s6_pilot.tsv, tasks_l2d_s6_export.tsv, tasks_l2d_s6_fc_xb.tsv" >&2; return 1 ;;
  esac
  lib="${study}/lib_l2d_form3/karst"
  for f in DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so; do [[ -f "${lib}/${f}" ]] || { echo "refused: the library file ${lib}/${f} is missing" >&2; return 1; }; done
  b="$(cd "${lib}" && l2d_s6_sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | l2d_s6_sha | awk '{ print $1 }')"
  [[ "${#l2d_s6_build_const}" -eq 64 && "${b}" == "${l2d_s6_build_const}" ]] || { echo "refused: the build hash of lib_l2d_form3 (${b}) is not the constant of G1 (or the constant is not filled in)" >&2; return 1; }
  if [[ "${kind}" == pilot || "${kind}" == export || "${kind}" == fc_xb ]]; then l2d_s6_gate_file "${study}/log/gate_l2d_s6_checks.txt" "${b}" "${label}" || return 1; fi
  if [[ "${kind}" == fc_xb ]]; then l2d_s6_gate_file "${study}/log/gate_l2d_s6_xb.txt" "${b}" "${label}" || return 1; fi
  return 0
}

# The gate-only mode: the test runs only the gate function and exits with its status, before hpc/env.sh is sourced. It can only make this script stop earlier; under Slurm it is refused.
if [[ -n "${KN_L2D_S6_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_S6_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_S6_GATE_ONLY}" == 1 ]]; then
    go_label=""; go_table="none"; for ((go_i = 1; go_i < $#; go_i++)); do [[ "${!go_i}" == "--label" ]] && { go_j=$((go_i + 1)); go_label="${!go_j}"; }; [[ "${!go_i}" == "--gate-table" ]] && { go_j=$((go_i + 1)); go_table="${!go_j}"; }; done
    l2d_s6_gate_check "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" "${go_label}" "${go_table}"; exit $?
  fi
fi
# L2D-S6 change (end)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_s6_job_submit_Ver4.sh --job JOB --label l2d_s6_<date> --mem TIER --estimate TEXT [--array LIST] [--nodes DIR] [--time HH:MM:SS] [--after JOBID] [--dry-run] -- ARGS"   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
job_kind=""; label=""; mem=""; tl="12:00:00"; array_list=""; constraint=""; after=""; estimate=""; nodes=""; dry=0   # L2D-S6 change
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in
    --job) job_kind="${2:?}"; shift 2 ;; --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --array) array_list="${2:?}"; shift 2 ;;
    --constraint) constraint="${2:?}"; shift 2 ;; --nodes) nodes="${2:?}"; shift 2 ;; --supersede|--force) echo "refused: ${1} is not an option of stage 6 (a label is never overwritten)" >&2; exit 1 ;; --gate-table) shift 2 ;; --after) after="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;   # L2D-S6 change (S1)
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${1:-}" == "--" ]] && shift
args=("$@")
case "${job_kind}" in frame|tasks|export_table|chk_source|chk_identity|chk_control|chk_compare|chk_rebuild|chk_rebuild_collect|chk_modes|chk_r8|chk_times|chk_timing|chk_gate|missing|units|summary|export|recompute) ;; *) echo "refused: --job ${job_kind:-<none>} (${usage})" >&2; exit 2 ;; esac   # L2D-S6 change
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-6 label is never overwritten)" >&2; exit 1; }   # L2D-S6 change
[[ "${label}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label must be l2d_s6_<date> (${usage})" >&2; exit 1; }   # L2D-S6 change
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem:-<none>} is not a tier" >&2; exit 1 ;; esac
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} )); (( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
[[ -z "${after}" || "${after}" =~ ^[0-9]+$ ]] || { echo "refused: --after needs a job id" >&2; exit 1; }
re_con='^[A-Za-z0-9_.|&-]*$'; [[ "${constraint}" =~ ${re_con} ]] || { echo "refused: --constraint holds a character outside [A-Za-z0-9_.|&-]" >&2; exit 1; }
[[ "${array_list}" != *%* ]] || { echo "refused: a % throttle in --array (no throttle)" >&2; exit 1; }
if [[ "${job_kind}" == units || "${job_kind}" == chk_rebuild || "${job_kind}" == export ]]; then [[ "${array_list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --array LIST is required for ${job_kind}" >&2; exit 1; }   # L2D-S6 change
else [[ -z "${array_list}" ]] || { echo "refused: --array is only for units, chk_rebuild and export" >&2; exit 1; }; fi   # L2D-S6 change
if [[ "${job_kind}" == export ]]; then [[ -n "${nodes}" ]] || { echo "refused: --nodes DIR is required for export" >&2; exit 1; }; else [[ -z "${nodes}" ]] || { echo "refused: --nodes is only for export" >&2; exit 1; }; fi   # L2D-S6 change
joined="${args[*]:-}"
re_args='^[A-Za-z0-9_./,+ -]*$'; [[ "${joined}" =~ ${re_args} ]] || { echo "refused: ARGS hold a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in ${args[@]+"${args[@]}"}; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
for x in ${args[@]+"${args[@]}"}; do case "${x}" in --out|--l2d-root|--part|--index|--supersede|--force) echo "refused: ${x} is fixed or refused by the job script" >&2; exit 1 ;; esac; done   # L2D-S6 change
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
n_tasks=1; [[ -n "${array_list}" ]] && n_tasks="$(expand_list "${array_list}" | sort -u | wc -l | tr -d ' ')"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_s6"; mkdir -p "${logd}/submissions" "${logd}/slurm" "results_hpc/l2d/${label}/tables"   # L2D-S6 change
nodes_abs=""; if [[ "${job_kind}" == export ]]; then [[ -d "${nodes}" ]] || { echo "refused: the node folder ${nodes} is not a folder" >&2; exit 1; }; nodes_abs="$(cd "${nodes}" && pwd -P)"; fi   # L2D-S6 change
slog="${logd}/submissions/${stamp}__${job_kind}.txt"
echo "# l2d_s6_job_submit ${stamp}: --job ${job_kind} --label ${label} ${joined}, memory ${mem}, time ${tl}, tasks ${n_tasks}, array ${array_list:-none}, constraint ${constraint:-none}, nodes ${nodes_abs:-none}" > "${slog}"   # L2D-S6 change
# L2D-S6 change (begin; job missing: the usage files of R/kn_run2_missing.R)
# job `missing`: the two text files of R/kn_run2_missing.R (one array line of jobs.tsv per row: <array job id> TAB <offset> TAB <order>; the states of those arrays from sacct, a query of seconds)
if [[ "${job_kind}" == missing ]]; then
  mtab="${args[0]:-}"; case "${mtab}" in "results_hpc/l2d/${label}/tables/tasks_l2d_s6_check.tsv"|"results_hpc/l2d/${label}/tables/tasks_l2d_s6_modes.tsv"|"results_hpc/l2d/${label}/tables/tasks_l2d_s6_pilot.tsv") ;; *) echo "refused: job missing needs the task table results_hpc/l2d/${label}/tables/tasks_l2d_s6_<check|modes|pilot>.tsv as its first argument" >&2; exit 1 ;; esac   # L2D-S6 change
  mdir="results_hpc/l2d/${label}/usage"; mkdir -p "${mdir}"; mstem="$(basename "${mtab}" .tsv)__${stamp}"
  awk -F'\t' -v t="${mtab}" '$3 == "array" && $4 == t { n++; printf "%s\t%s\t%d\n", $1, $5, n }' "${logd}/jobs.tsv" > "${mdir}/${mstem}__jobs.txt"
  [[ -s "${mdir}/${mstem}__jobs.txt" ]] || { echo "refused: no array of ${mtab} in ${logd}/jobs.tsv" >&2; exit 1; }
  SLURM_BITSTR_LEN=0 sacct -P -n -X -j "$(cut -f1 "${mdir}/${mstem}__jobs.txt" | paste -sd, -)" --format=JobID,State,ReqMem,ExitCode > "${mdir}/${mstem}__states.txt"
  args=("${mtab}" "${mdir}/${mstem}__states.txt" "${mdir}/${mstem}__jobs.txt" "${args[@]:1}"); joined="${args[*]}"
  echo "# job missing arguments: ${joined}" >> "${slog}"
fi
# L2D-S6 change (end)
# L2D-S6 change (begin; the own list of the static checks names the stage-6 files)
own=(R/kn_l2d_s6_plugins_Ver2.R R/kn_l2d_s6_checks_Ver2.R R/kn_l2d_s6_tasks_Ver3.R R/kn_l2d_s6_score_Ver2.R R/kn_l2d_s6_export_Ver3.R R/kn_l2d_lib_Ver3.R R/kn_l1e_lib_Ver3.R R/kn_measures.R R/kn_run2_lib.R   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
     R/kn_run2_missing.R R/kn_d4_score_lib.R R/kn_d4_table_lib.R R/kn_d4b_score_lib.R hpc/l2d_s6_job_Ver4.sh hpc/l2d_s6_job_submit_Ver4.sh)   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
[[ ! -f R/kn_l2d_s6_recompute.R ]] || own+=(R/kn_l2d_s6_recompute.R)      # written by another agent in step 6.14
# L2D-S6 change (end)
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done; n_expected=$(( ${#r_paths[@]} - n_skip ))
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; echo "${out2}"; echo "exit ${st2}"; echo "## scanned ${scanned:-?} R file(s); ${n_expected} must be scanned"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
# L2D-S6 change (begin; the gate of stage 6 at submission, for the jobs that need the library or the checks gate)
case "${job_kind}" in
  chk_*|export) l2d_s6_gate_check "${KN_DIR}" "${label}" "$([[ "${job_kind}" == export ]] && echo tasks_l2d_s6_export.tsv || echo tasks_l2d_s6_check.tsv)" || { echo "refused: the gate of stage 6 does not hold for job ${job_kind}" >&2; exit 1; } ;;
  export_table) l2d_s6_gate_check "${KN_DIR}" "${label}" tasks_l2d_s6_export.tsv || { echo "refused: the gate of stage 6 does not hold for job export_table" >&2; exit 1; } ;;
esac
# L2D-S6 change (end)
cpu_est="at most $(( n_tasks * secs / 3600 )) (tasks x time limit)"
line="- ${stamp} kn2_l2d_s6_${job_kind}: ${n_tasks} task(s), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"   # L2D-S6 change
{ echo "## estimate: ${line#- }"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_l2d_s6_${job_kind}"   # L2D-S6 change
# L2D-S6 change (begin; the test switch and KN_SUPERSEDE exported empty; the node folder of the export)
export KN_L2D_JOB="${job_kind}" KN_L2D_LABEL="${label}" KN_L2D_ARGS="${joined}" KN_L2D_S6_GATE_ONLY="" KN_SUPERSEDE="" KN_L2D_NODES="${nodes_abs}" KN_ARRAY_OFFSET=0 KN_MEM_TIER="${mem}"          # through ALL, not in the --export list; the test switch and KN_SUPERSEDE reach no task
# L2D-S6 change (end)
arr=(); [[ -n "${array_list}" ]] && arr=(--array="${array_list}")
con=(); [[ -n "${constraint}" ]] && con=(--constraint="${constraint}")
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
# L2D-S6 change (begin; the stage-6 job script; no comment line inside the continued command: a comment after a backslash ended the command early in stage 4)
job=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" ${arr[@]+"${arr[@]}"} ${con[@]+"${con[@]}"} ${dep[@]+"${dep[@]}"} \
  --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" --export=ALL "${KN_DIR}/hpc/l2d_s6_job_Ver4.sh")   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
# L2D-S6 change (end)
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
