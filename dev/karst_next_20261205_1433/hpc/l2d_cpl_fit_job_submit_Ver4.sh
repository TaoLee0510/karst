#!/usr/bin/env bash
# L2D_C.13_fix (begin; the header of Ver4)
# l2d_cpl_fit_job_submit_Ver4: Ver4 of hpc/l2d_cpl_fit_job_submit_Ver3.sh (Ver3 is unchanged), the fix of step L2D_C.13_fix: it submits hpc/l2d_cpl_fit_job_Ver4.sh and its static-check list names R/kn_l2d_cpl_score_Ver3.R, hpc/l2d_cpl_fit_job_Ver4.sh and itself; nothing else is changed.
# The one comment line that lists the four scripts of the gate text (inside the gate block) is left as in Ver3, so that the gate block stays the same text in the four scripts (the audit compares the texts).
# Every changed line is marked `L2D_C.13_fix`; the marks of Ver3, Ver2 and Ver1 stay.
# L2D_C.13_fix (end)
# L2D_C.12d_fix (begin; the header of Ver3)
# l2d_cpl_fit_job_submit_Ver3: Ver3 of hpc/l2d_cpl_fit_job_submit_Ver2.sh (Ver2 is unchanged), the fix of step L2D_C.12d: every reference to a replaced file names its Ver3 (kn_l2d_cpl_fit_tasks_Ver3.R and the four hpc/l2d_cpl_fit_*_Ver3.sh); nothing else is changed.
# Every changed line is marked `L2D_C.12d_fix`; the marks of Ver2 and Ver1 stay.
# L2D_C.12d_fix (end)
# L2D_C.6bfix (begin; the header of Ver2)
# l2d_cpl_fit_job_submit_Ver2: Ver2 of hpc/l2d_cpl_fit_job_submit.sh (Ver1 is unchanged), fix round L2D_C.6bfix of audit L2D_C.6b (log/L2D_C.6b.md). Every reference to a replaced file of code C names its Ver2 (kn_l2d_cpl_fit_tasks_Ver3.R, kn_l2d_cpl_score_Ver2.R, kn_l2d_cpl_prefit_Ver2.R and the four hpc/l2d_cpl_fit_*_Ver2.sh). New jobs check103_units (an array: --array LIST required) and check103_summary; --kind in ARGS is refused (remark 15); the static checks list R/kn_l2d_cpl_check103.R.   # L2D_C.12d_fix
# Every changed line is marked `L2D_C.6bfix`; the marks of Ver1 stay.
# L2D_C.6bfix (end)
# l2d_s6_job_submit_Ver4.sh, step 6.12fix (L2D_6.4, 2026-12-20): Ver4 of l2d_s6_job_submit_Ver3.sh (unchanged); the names of the R scripts of defects 1 and 2 (kn_l2d_s6_export_Ver3.R, kn_l2d_s6_fc_units_Ver3.R, kn_l2d_s6_fc_score_Ver3.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D-S6 fix3`. L2D-S6 fix3
# Ver3 of l2d_s6_job_submit_Ver2.sh (sha256 e8bd6c23a939f53a7747c55aed26d9058f4bd007e246f79cde64783916d47417), step 6.6b (L2D_6.6b, 2026-12-20): the build constant of G1 filled in with the 64 digits of build_sha256 of lib_l2d_form3 (c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938, from results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv, sha256 9d282e8ec3f4b8f204386c62ae620784ef97ea91f0202a2da71a9976224c4a4b, job 25565512); every reference to another stage-6 file names that file's latest version; no other change.   # L2D-S6 build constant filled   # L2D-S6 names
# Ver2 (fix round of L2D_6.3 after audit 6.5, log/L2D_6.5.md; hpc/l2d_s6_job_submit.sh is unchanged). Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: file names (Ver2 files), S1 (the --supersede refusal in the option case is marked); the Ver2 R files and scripts.
# L2D-CPL change (begin; replaces the header of the original, lines 2-24)
# l2d_cpl_fit_job_submit_Ver4.sh, step C.5 (L2D_C.5, 2026-12-20): submit one stage-C L2d job that is not a fit array (design/D2d_COUPLING_r2.md 9, 10, 11.6 to 11.8, 15.7; PLAN_L2d_AMENDMENT_3_r3.md 8.4, 8.5, 8.7). A MARKED COPY of hpc/l2d_s6_job_submit_Ver4.sh (sha256   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
# e41f1850ff9ffab61bef147e77631bbec715da6739c677479ba9e667534e38c2, the version in force of code_set_s6_v5.txt). Every change is marked `L2D-CPL change`. Run on the HPC login node through a login shell; it only submits, the R work runs on compute nodes
# (hpc/l2d_cpl_fit_job_Ver4.sh), never on a login node:   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_cpl_fit_job_submit_Ver4.sh --job JOB --label l2d_cpl_<date> --mem TIER --estimate TEXT [--array LIST] [--time HH:MM:SS] [--after JOBID] [--dry-run] -- ARGS"'   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
#   JOB   frame | tasks | link | xw_tasks | prefit_units | prefit_summary | xw_prefit_units | xw_prefit_summary | profile_check | profile_group | profile_assemble | xw_profile_check | xw_profile_group | xw_profile_assemble | units | summary | modes | xw_units | xw_summary | check103_units | check103_summary | missing   # L2D_C.6bfix
#   --array LIST   for prefit_units, xw_prefit_units, units and xw_units (the parts 1..N); no % throttle
#   missing: ARGS starts with the task table (results_hpc/l2d/<label>/tables/tasks_l2d_cpl_<first|modes|main>.tsv or results_hpc/l2d/<label>/xw/tables/tasks_l2d_cpl_xw.tsv); this script writes the two text files R/kn_run2_missing.R needs into <root>/usage/
#     (the jobs file from log/L2d_cpl/jobs.tsv: one line per array of the table, `<array job id> TAB <offset> TAB <order>`; the states from `SLURM_BITSTR_LEN=0 sacct -P -n -X -j <ids> --format=JobID,State,ReqMem,ExitCode`, a query of seconds) and submits the job with them.
#   ARGS (relative paths, characters [A-Za-z0-9_./,+-] only) as hpc/l2d_cpl_fit_job_Ver4.sh lists them. The output folders are named there.   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
# Per task: qos xxlarge, one CPU; one add-hours monitor (qos small, 3 days) per submission; an estimate line (jobs, memory, wall time, CPU hours) is appended to log/L2D_hpc_estimates.md before sbatch.
# Both static checks on the job's files first (both exit 0, every R file scanned that the checker does not skip by exact name). Job name kn2_l2d_cpl_<JOB>. Slurm output: log/L2d_cpl/slurm/.
# Nothing is submitted by this file's author: the steps of RED (C.7 and following) run it after the audit C.6.
# L2D-CPL change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-CPL change (begin; the gate check of stage C and its gate-only mode; replaces the stage-6 gate block)
# The gate check of stage C (design/D2d_COUPLING_r2.md 15.3; PLAN_L2d_AMENDMENT_3_r3.md 8.5; stage-4 note 3.1): the same text in hpc/l2d_cpl_fit_submit_Ver3.sh, hpc/l2d_cpl_fit_array_task_Ver3.sh, hpc/l2d_cpl_fit_job_Ver3.sh and hpc/l2d_cpl_fit_job_submit_Ver3.sh (the audit compares the texts).   # L2D_C.6bfix   # L2D_C.12d_fix
#   l2d_cpl_gate_check STUDY_FOLDER LABEL TABLE_FILE_NAME   returns 0 when the gate holds, else prints `refused: ...` to stderr and returns 1.
# The kind of the table is its file name (tasks_l2d_cpl_first.tsv, tasks_l2d_cpl_modes.tsv, tasks_l2d_cpl_main.tsv, tasks_l2d_cpl_xw.tsv); the table is never read.
# The gate files are always <study folder>/log/...; no environment variable names another file. <B> is computed here from the four files of the library at every call (never taken from the caller): the sha256 of the four
# lines `<sha256>  <path>` sorted by path in the C locale. Every kind: <B> equals the constant of G1, and log/gate_l2d_s6_checks.txt (stage 6's checks, r3 8.5) has at least three lines, line 1 (trimmed) is PASS, line 2 is
# build_sha256=<B>, line 3 is label=l2d_s6_<date> (the label of stage 6). Kind main in addition: log/gate_l2d_cpl_fits.txt (after the realised-coupling gate and the count gate) and log/gate_l2d_cpl_u4modes.txt (after the mode
# check of U4), each with PASS, build_sha256=<B>, label=<LABEL>. The first array and the mode check need the checks file only (r3 8.5); the cross-check needs the checks file only (its data sets are stored).
l2d_cpl_build_const="c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938"   # L2D-CPL build constant (G1): the full 64-digit build hash of lib_l2d_form3 (the one of stage 6, step 6.6b)
l2d_cpl_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
l2d_cpl_line() { awk -v n="$2" 'NR == n { print; exit }' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }
l2d_cpl_gate_file() {   # file build label [re]: with `re` line 3 only has to read label=l2d_s6_<date> (the checks file of stage 6 names stage 6's label)
  [[ -f "$1" && "$(awk 'END { print NR }' "$1")" -ge 3 ]] || { echo "refused: $1 is missing or has fewer than three lines" >&2; return 1; }
  [[ "$(l2d_cpl_line "$1" 1)" == "PASS" ]] || { echo "refused: line 1 of $1 is not PASS" >&2; return 1; }
  [[ "$(l2d_cpl_line "$1" 2)" == "build_sha256=$2" ]] || { echo "refused: line 2 of $1 does not name build $2" >&2; return 1; }
  if [[ "${4:-}" == re ]]; then
    [[ "$(l2d_cpl_line "$1" 3)" =~ ^label=l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: line 3 of $1 is not label=l2d_s6_<date>" >&2; return 1; }
  else
    [[ "$(l2d_cpl_line "$1" 3)" == "label=$3" ]] || { echo "refused: line 3 of $1 is not label=$3" >&2; return 1; }
  fi
  return 0
}
l2d_cpl_gate_check() {
  local study="$1" label="$2" table="$3" lib kind b f
  [[ "${label}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${label} is not l2d_cpl_<date>" >&2; return 1; }
  case "${table}" in
    tasks_l2d_cpl_first.tsv) kind=first ;; tasks_l2d_cpl_modes.tsv) kind=modes ;; tasks_l2d_cpl_main.tsv) kind=main ;; tasks_l2d_cpl_xw.tsv) kind=xw ;;
    *) echo "refused: the table ${table} is not one of tasks_l2d_cpl_first.tsv, tasks_l2d_cpl_modes.tsv, tasks_l2d_cpl_main.tsv, tasks_l2d_cpl_xw.tsv" >&2; return 1 ;;
  esac
  lib="${study}/lib_l2d_form3/karst"
  for f in DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so; do [[ -f "${lib}/${f}" ]] || { echo "refused: the library file ${lib}/${f} is missing" >&2; return 1; }; done
  b="$(cd "${lib}" && l2d_cpl_sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | l2d_cpl_sha | awk '{ print $1 }')"
  [[ "${#l2d_cpl_build_const}" -eq 64 && "${b}" == "${l2d_cpl_build_const}" ]] || { echo "refused: the build hash of lib_l2d_form3 (${b}) is not the constant of G1 (or the constant is not filled in)" >&2; return 1; }
  l2d_cpl_gate_file "${study}/log/gate_l2d_s6_checks.txt" "${b}" "" re || return 1
  if [[ "${kind}" == main ]]; then
    l2d_cpl_gate_file "${study}/log/gate_l2d_cpl_fits.txt" "${b}" "${label}" || return 1
    l2d_cpl_gate_file "${study}/log/gate_l2d_cpl_u4modes.txt" "${b}" "${label}" || return 1
  fi
  return 0
}

# The gate-only mode: the test runs only the gate function and exits with its status, before hpc/env.sh is sourced. It can only make this script stop earlier; under Slurm it is refused.
if [[ -n "${KN_L2D_CPL_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_CPL_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_CPL_GATE_ONLY}" == 1 ]]; then
    go_label=""; go_table="none"; for ((go_i = 1; go_i < $#; go_i++)); do [[ "${!go_i}" == "--label" ]] && { go_j=$((go_i + 1)); go_label="${!go_j}"; }; [[ "${!go_i}" == "--gate-table" ]] && { go_j=$((go_i + 1)); go_table="${!go_j}"; }; done
    l2d_cpl_gate_check "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" "${go_label}" "${go_table}"; exit $?
  fi
fi
# L2D-CPL change (end)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_cpl_fit_job_submit_Ver4.sh --job JOB --label l2d_cpl_<date> --mem TIER --estimate TEXT [--array LIST] [--time HH:MM:SS] [--after JOBID] [--dry-run] -- ARGS"   # L2D-CPL change   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
job_kind=""; label=""; mem=""; tl="12:00:00"; array_list=""; constraint=""; after=""; estimate=""; nodes=""; dry=0   # L2D-CPL change
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in
    --job) job_kind="${2:?}"; shift 2 ;; --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --array) array_list="${2:?}"; shift 2 ;;
    --constraint) constraint="${2:?}"; shift 2 ;; --nodes) echo "refused: --nodes is not an option of the stage-C jobs (no job reads a node folder)" >&2; exit 1 ;; --supersede|--force) echo "refused: ${1} is not an option of stage C (a label is never overwritten)" >&2; exit 1 ;; --gate-table) shift 2 ;; --after) after="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;   # L2D-S6 change (S1)   # L2D-CPL change
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${1:-}" == "--" ]] && shift
args=("$@")
case "${job_kind}" in frame|tasks|link|xw_tasks|prefit_units|prefit_summary|xw_prefit_units|xw_prefit_summary|profile_check|profile_group|profile_assemble|xw_profile_check|xw_profile_group|xw_profile_assemble|units|summary|modes|xw_units|xw_summary|check103_units|check103_summary|missing) ;; *) echo "refused: --job ${job_kind:-<none>} (${usage})" >&2; exit 2 ;; esac   # L2D-CPL change   # L2D_C.6bfix
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-C label is never overwritten)" >&2; exit 1; }   # L2D-CPL change
[[ "${label}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label must be l2d_cpl_<date> (${usage})" >&2; exit 1; }   # L2D-CPL change
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem:-<none>} is not a tier" >&2; exit 1 ;; esac
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} )); (( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
[[ -z "${after}" || "${after}" =~ ^[0-9]+$ ]] || { echo "refused: --after needs a job id" >&2; exit 1; }
re_con='^[A-Za-z0-9_.|&-]*$'; [[ "${constraint}" =~ ${re_con} ]] || { echo "refused: --constraint holds a character outside [A-Za-z0-9_.|&-]" >&2; exit 1; }
[[ "${array_list}" != *%* ]] || { echo "refused: a % throttle in --array (no throttle)" >&2; exit 1; }
# L2D-CPL change (begin; the array jobs of stage C)
# L2D_C.6bfix (begin; check103_units is an array too)
if [[ "${job_kind}" == prefit_units || "${job_kind}" == xw_prefit_units || "${job_kind}" == units || "${job_kind}" == xw_units || "${job_kind}" == check103_units ]]; then [[ "${array_list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --array LIST is required for ${job_kind}" >&2; exit 1; }
else [[ -z "${array_list}" ]] || { echo "refused: --array is only for prefit_units, xw_prefit_units, units, xw_units and check103_units" >&2; exit 1; }; fi
# L2D_C.6bfix (end)
# L2D-CPL change (end)
joined="${args[*]:-}"
re_args='^[A-Za-z0-9_./,+ -]*$'; [[ "${joined}" =~ ${re_args} ]] || { echo "refused: ARGS hold a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in ${args[@]+"${args[@]}"}; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
for x in ${args[@]+"${args[@]}"}; do case "${x}" in --out|--l2d-root|--part|--index|--label|--kind|--supersede|--force) echo "refused: ${x} is fixed or refused by the job script" >&2; exit 1 ;; esac; done   # L2D-CPL change   # L2D_C.6bfix
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
n_tasks=1; [[ -n "${array_list}" ]] && n_tasks="$(expand_list "${array_list}" | sort -u | wc -l | tr -d ' ')"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_cpl"; mkdir -p "${logd}/submissions" "${logd}/slurm" "results_hpc/l2d/${label}/tables"   # L2D-CPL change
nodes_abs=""   # L2D-CPL change
slog="${logd}/submissions/${stamp}__${job_kind}.txt"
echo "# l2d_cpl_fit_job_submit ${stamp}: --job ${job_kind} --label ${label} ${joined}, memory ${mem}, time ${tl}, tasks ${n_tasks}, array ${array_list:-none}, constraint ${constraint:-none}, nodes ${nodes_abs:-none}" > "${slog}"   # L2D-S6 change   # L2D-CPL change
# L2D-CPL change (begin; job missing: the usage files of R/kn_run2_missing.R)
# job `missing`: the two text files of R/kn_run2_missing.R (one array line of jobs.tsv per row: <array job id> TAB <offset> TAB <order>; the states of those arrays from sacct, a query of seconds)
if [[ "${job_kind}" == missing ]]; then
  mtab="${args[0]:-}"; case "${mtab}" in "results_hpc/l2d/${label}/tables/tasks_l2d_cpl_first.tsv"|"results_hpc/l2d/${label}/tables/tasks_l2d_cpl_modes.tsv"|"results_hpc/l2d/${label}/tables/tasks_l2d_cpl_main.tsv"|"results_hpc/l2d/${label}/xw/tables/tasks_l2d_cpl_xw.tsv") ;; *) echo "refused: job missing needs the task table results_hpc/l2d/${label}/tables/tasks_l2d_cpl_<first|modes|main>.tsv (or results_hpc/l2d/${label}/xw/tables/tasks_l2d_cpl_xw.tsv) as its first argument" >&2; exit 1 ;; esac
  mdir="results_hpc/l2d/${label}/usage"; mkdir -p "${mdir}"; mstem="$(basename "${mtab}" .tsv)__${stamp}"
  awk -F'\t' -v t="${mtab}" '$3 == "array" && $4 == t { n++; printf "%s\t%s\t%d\n", $1, $5, n }' "${logd}/jobs.tsv" > "${mdir}/${mstem}__jobs.txt"
  [[ -s "${mdir}/${mstem}__jobs.txt" ]] || { echo "refused: no array of ${mtab} in ${logd}/jobs.tsv" >&2; exit 1; }
  SLURM_BITSTR_LEN=0 sacct -P -n -X -j "$(cut -f1 "${mdir}/${mstem}__jobs.txt" | paste -sd, -)" --format=JobID,State,ReqMem,ExitCode > "${mdir}/${mstem}__states.txt"
  args=("${mtab}" "${mdir}/${mstem}__states.txt" "${mdir}/${mstem}__jobs.txt" "${args[@]:1}"); joined="${args[*]}"
  echo "# job missing arguments: ${joined}" >> "${slog}"
fi
# L2D-CPL change (end)
# L2D-CPL change (begin; the own list of the static checks names the stage-C files)
own=(R/kn_l2d_s6_plugins_Ver2.R R/kn_l2d_s6_checks_Ver2.R R/kn_l2d_cpl_fit_tasks_Ver3.R R/kn_l2d_cpl_score_Ver3.R R/kn_l2d_cpl_prefit_Ver2.R R/kn_l2d_cpl_check103.R R/kn_l2d_cpl_lib.R R/kn_l2d_cpl_profile.R R/kn_l1e_lib_Ver3.R R/kn_measures.R R/kn_run2_lib.R   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
     R/kn_run2_missing.R R/kn_d4_score_lib.R R/kn_d4_table_lib.R R/kn_d4b_score_lib.R hpc/l2d_cpl_fit_job_Ver4.sh hpc/l2d_cpl_fit_job_submit_Ver4.sh)   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
# L2D-CPL change (end)
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done; n_expected=$(( ${#r_paths[@]} - n_skip ))
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; echo "${out2}"; echo "exit ${st2}"; echo "## scanned ${scanned:-?} R file(s); ${n_expected} must be scanned"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
# L2D-CPL change (begin; no job of stage C needs a gate at submission: the gates stand at the submission of the fit arrays)
# L2D-CPL change (end)
cpu_est="at most $(( n_tasks * secs / 3600 )) (tasks x time limit)"
line="- ${stamp} kn2_l2d_cpl_${job_kind}: ${n_tasks} task(s), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"   # L2D-S6 change   # L2D-CPL change
{ echo "## estimate: ${line#- }"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_l2d_cpl_${job_kind}"   # L2D-CPL change
# L2D-CPL change (begin; the test switch and KN_SUPERSEDE exported empty)
export KN_L2D_JOB="${job_kind}" KN_L2D_LABEL="${label}" KN_L2D_ARGS="${joined}" KN_L2D_CPL_GATE_ONLY="" KN_SUPERSEDE="" KN_L2D_NODES="" KN_ARRAY_OFFSET=0 KN_MEM_TIER="${mem}"          # through ALL, not in the --export list; the test switch and KN_SUPERSEDE reach no task
# L2D-CPL change (end)
arr=(); [[ -n "${array_list}" ]] && arr=(--array="${array_list}")
con=(); [[ -n "${constraint}" ]] && con=(--constraint="${constraint}")
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
# L2D-CPL change (begin; the stage-C job script; no comment line inside the continued command: a comment after a backslash ended the command early in stage 4)
job=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" ${arr[@]+"${arr[@]}"} ${con[@]+"${con[@]}"} ${dep[@]+"${dep[@]}"} \
  --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" --export=ALL "${KN_DIR}/hpc/l2d_cpl_fit_job_Ver4.sh")   # L2D_C.6bfix   # L2D_C.12d_fix   # L2D_C.13_fix
# L2D-CPL change (end)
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
