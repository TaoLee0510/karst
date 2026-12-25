#!/usr/bin/env bash
# L2D_C.13_fix (begin; the header of Ver4)
# l2d_cpl_fit_job_Ver4: Ver4 of hpc/l2d_cpl_fit_job_Ver3.sh (Ver3 is unchanged), the fix of step L2D_C.13_fix: the jobs units, summary, modes (and xw_units, xw_summary) run R/kn_l2d_cpl_score_Ver3.R; nothing else is changed.
# The one comment line that lists the four scripts of the gate text (inside the gate block) is left as in Ver3, so that the gate block stays the same text in the four scripts (the audit compares the texts).
# Every changed line is marked `L2D_C.13_fix`; the marks of Ver3, Ver2 and Ver1 stay.
# L2D_C.13_fix (end)
# L2D_C.12d_fix (begin; the header of Ver3)
# l2d_cpl_fit_job_Ver3: Ver3 of hpc/l2d_cpl_fit_job_Ver2.sh (Ver2 is unchanged), the fix of step L2D_C.12d: every reference to a replaced file names its Ver3 (kn_l2d_cpl_fit_tasks_Ver3.R and the four hpc/l2d_cpl_fit_*_Ver3.sh); nothing else is changed.
# Every changed line is marked `L2D_C.12d_fix`; the marks of Ver2 and Ver1 stay.
# L2D_C.12d_fix (end)
# L2D_C.6bfix (begin; the header of Ver2)
# l2d_cpl_fit_job_Ver2: Ver2 of hpc/l2d_cpl_fit_job.sh (Ver1 is unchanged), fix round L2D_C.6bfix of audit L2D_C.6b (log/L2D_C.6b.md). Every reference to a replaced file of code C names its Ver2 (kn_l2d_cpl_fit_tasks_Ver3.R, kn_l2d_cpl_score_Ver2.R, kn_l2d_cpl_prefit_Ver2.R and the four hpc/l2d_cpl_fit_*_Ver2.sh). New: jobs check103_units (an array, one task per part) and check103_summary (R/kn_l2d_cpl_check103.R units|summary, the test of note 10.3 on stage 1's stored data; output <root>/check103; finding 3);   # L2D_C.12d_fix
# xw_tasks takes --baseline T --run2-root DIR --ref-records F (finding 10); prefit_summary takes --qual F and no --gate-after (findings 8, 9); xw_units and xw_summary take --left-out F (finding 4); --kind in the arguments is refused (remark 15).
# Every changed line is marked `L2D_C.6bfix`; the marks of Ver1 stay.
# L2D_C.6bfix (end)
# l2d_s6_job_Ver4.sh, step 6.12fix (L2D_6.4, 2026-12-20): Ver4 of l2d_s6_job_Ver3.sh (unchanged); the names of the R scripts of defects 1 and 2 (kn_l2d_s6_export_Ver3.R, kn_l2d_s6_fc_units_Ver3.R, kn_l2d_s6_fc_score_Ver3.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D-S6 fix3`. L2D-S6 fix3
# Ver3 of l2d_s6_job_Ver2.sh (sha256 1add438fecf0e49c50118c5ffa531c8a6ae73a5ac9e28d3e8ecbe31968d6c977), step 6.6b (L2D_6.6b, 2026-12-20): the build constant of G1 filled in with the 64 digits of build_sha256 of lib_l2d_form3 (c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938, from results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv, sha256 9d282e8ec3f4b8f204386c62ae620784ef97ea91f0202a2da71a9976224c4a4b, job 25565512); every reference to another stage-6 file names that file's latest version; no other change.   # L2D-S6 build constant filled   # L2D-S6 names
# Ver2 (fix round of L2D_6.3 after audit 6.5, log/L2D_6.5.md; hpc/l2d_s6_job.sh is unchanged). Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: file names (Ver2 files), the Ver2 R files.
# L2D-CPL change (begin; replaces the header of the original, lines 2-31)
# l2d_cpl_fit_job_Ver3.sh, step C.5 (L2D_C.5, 2026-12-20): one compute-node task of the stage-C L2d jobs that are not fit arrays (design/D2d_COUPLING_r2.md 9, 10, 11.6 to 11.8, 14, 15.7; PLAN_L2d_AMENDMENT_3_r3.md 8.4, 8.5, 8.7). A MARKED COPY of hpc/l2d_s6_job_Ver4.sh   # L2D_C.6bfix   # L2D_C.12d_fix
# (sha256 f56103b604c6c9fa142d6fa1bd133c95697b0861477cfe20fc3dbbf35b1052cc, the version in force of code_set_s6_v5.txt). Every change is marked `L2D-CPL change`. Submitted by hpc/l2d_cpl_fit_job_submit_Ver3.sh (not by hand; never run on a login node: HPC login-node rule of 2026-12-13).   # L2D_C.6bfix   # L2D_C.12d_fix
# Environment (--export=ALL): KN_L2D_JOB, KN_L2D_LABEL, KN_L2D_ARGS (extra arguments, space-separated, checked by the submitter and again here), KN_L2D_NODES and KN_ARRAY_OFFSET (job export only).
#   frame, tasks, link          R/kn_l2d_cpl_fit_tasks_Ver3.R <job>   (--datasets T --populations T [--production]; link: --datasets T)   output <root>/tables   # L2D_C.6bfix   # L2D_C.12d_fix
#   xw_tasks                    R/kn_l2d_cpl_fit_tasks_Ver3.R xw      (--baseline T --run2-root DIR --ref-records F [--u2-have F])         output <root>/xw/tables   # L2D_C.6bfix   # L2D_C.12d_fix
#   prefit_units, prefit_summary        R/kn_l2d_cpl_prefit_Ver2.R units|summary   (units: --datasets T --truth-root DIR, one array task per part = SLURM_ARRAY_TASK_ID, --of N; summary: --of N --landscapes T [--qual T])   output <root>/prefit   # L2D_C.6bfix
#   xw_prefit_units, xw_prefit_summary  the same with --kind xw (units: --datasets the study's datasets.tsv, --truth-root stage 2's results, --truth-layout run2)           output <root>/xw/prefit
#   profile_check, profile_group, profile_assemble   R/kn_l2d_cpl_profile.R --mode check|group|assemble --label u0 --out <root>/s1 (cross-check: <root>/xw/s1)   (--baseline T --datasets T [--group G]); KN_RUN2_OUT is the label folder (the cross-check: stage 2's)
#   xw_profile_check, xw_profile_group, xw_profile_assemble   the same on the cross-check's data sets
#   units, summary, modes       R/kn_l2d_cpl_score_Ver3.R units|summary|modes   (units: one array task per part = SLURM_ARRAY_TASK_ID, --of N)   output <root>/tables   # L2D_C.6bfix   # L2D_C.13_fix
#   check103_units, check103_summary   R/kn_l2d_cpl_check103.R units|summary   (--s1-dir DIR --run2-root DIR --datasets T; units: one array task per part, --of N; summary: --of N)   output <root>/check103   # L2D_C.6bfix
#   xw_units, xw_summary        the same with --kind xw                                                                                output <root>/xw/tables
#   missing                     R/kn_run2_missing.R TABLE STATE_FILE JOBS_FILE, with KN_RUN2_OUT = <root> (the cross-check: <root>/xw) (the runner's own script, not edited)
# The study library lib_l2d_form3 is first in R_LIBS. Same container call as the other jobs (kn_rscript of hpc/env.sh); no retry.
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
    l2d_cpl_gate_check "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" "${KN_L2D_LABEL:-}" "$(basename "${KN_TABLE:-none}")"; exit $?
  fi
fi
# L2D-CPL change (end)
# the gate-only test mode is never valid in a task; KN_SUPERSEDE is refused (a stage-C label is never overwritten)   # L2D-CPL change
[[ -z "${KN_L2D_CPL_GATE_ONLY:-}" || -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_CPL_GATE_ONLY is set under Slurm" >&2; exit 1; }   # L2D-CPL change
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-C label is never overwritten)" >&2; exit 1; }   # L2D-CPL change
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L2D_JOB:?}"; : "${KN_L2D_LABEL:?}"; KN_L2D_ARGS="${KN_L2D_ARGS:-}"
[[ "${KN_L2D_LABEL}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_cpl_<date>" >&2; exit 1; }   # L2D-CPL change
re_args='^[A-Za-z0-9_./,+ -]*$'
[[ "${KN_L2D_ARGS}" =~ ${re_args} ]] || { echo "refused: KN_L2D_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
extra=(); read -r -a extra <<< "${KN_L2D_ARGS}"
for x in "${extra[@]:-}"; do [[ -z "${x}" || ( "${x}" != /* && "${x}" != *..* ) ]] || { echo "refused: the arguments must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
for x in "${extra[@]:-}"; do [[ "${x}" != --kind ]] || { echo "refused: --kind is set by the job name (xw_*), not by the arguments" >&2; exit 1; }; done   # L2D_C.6bfix
# no test switch can reach the container (audit remark 15): KN_L2D_TEST would waive the library-folder rule of the plug-in
unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
root="results_hpc/l2d/${KN_L2D_LABEL}"; tables="${root}/tables"; mkdir -p "${tables}"
export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_form3"   # L2D-S6 change
common=(--l2d-root "${root}" --out "${tables}")   # L2D-S6 change
# L2D-CPL change (begin; the cross-check keeps its own folder inside the label: <root>/xw)
case "${KN_L2D_JOB}" in xw_*) root_k="${root}/xw" ;; *) root_k="${root}" ;; esac
mkdir -p "${root_k}"
# L2D-CPL change (end)
# L2D-CPL change (begin; the job list)
# the gate is not needed to make tables, to arrange links, to run the pre-fit step or the scoring (the fits' gates stand at the submission of the arrays); the jobs that name a table of fits do not exist here
case "${KN_L2D_JOB}" in
  frame|tasks|link) script=R/kn_l2d_cpl_fit_tasks_Ver3.R; args=("${KN_L2D_JOB}" ${extra[@]+"${extra[@]}"} "${common[@]}") ;;   # L2D_C.6bfix   # L2D_C.12d_fix
  xw_tasks) script=R/kn_l2d_cpl_fit_tasks_Ver3.R; args=(xw ${extra[@]+"${extra[@]}"} --l2d-root "${root}" --out "${root}/xw/tables"); mkdir -p "${root}/xw/tables" ;;   # L2D_C.6bfix   # L2D_C.12d_fix
  prefit_units|xw_prefit_units) t="${SLURM_ARRAY_TASK_ID:?an array task}"; [[ "${t}" =~ ^[0-9]+$ ]] || { echo "refused: array task ${t}" >&2; exit 1; }
         script=R/kn_l2d_cpl_prefit_Ver2.R; args=(units ${extra[@]+"${extra[@]}"} --out "${root_k}/prefit" --part "${t}"); [[ "${KN_L2D_JOB}" == xw_* ]] && args+=(--kind xw) ;;   # L2D_C.6bfix
  prefit_summary|xw_prefit_summary) script=R/kn_l2d_cpl_prefit_Ver2.R; args=(summary ${extra[@]+"${extra[@]}"} --out "${root_k}/prefit"); [[ "${KN_L2D_JOB}" == xw_* ]] && args+=(--kind xw) ;;   # L2D_C.6bfix
  profile_check|xw_profile_check) script=R/kn_l2d_cpl_profile.R; args=(--mode check ${extra[@]+"${extra[@]}"} --label u0 --out "${root_k}/s1") ;;
  profile_group|xw_profile_group) script=R/kn_l2d_cpl_profile.R; args=(--mode group ${extra[@]+"${extra[@]}"} --label u0 --out "${root_k}/s1") ;;
  profile_assemble|xw_profile_assemble) script=R/kn_l2d_cpl_profile.R; args=(--mode assemble ${extra[@]+"${extra[@]}"} --label u0 --out "${root_k}/s1") ;;
  units|xw_units) t="${SLURM_ARRAY_TASK_ID:?an array task}"; [[ "${t}" =~ ^[0-9]+$ ]] || { echo "refused: array task ${t}" >&2; exit 1; }
         script=R/kn_l2d_cpl_score_Ver3.R; args=(units ${extra[@]+"${extra[@]}"} --l2d-root "${root_k}" --out "${root_k}/tables" --part "${t}"); [[ "${KN_L2D_JOB}" == xw_* ]] && args+=(--kind xw) ;;   # L2D_C.6bfix   # L2D_C.13_fix
  summary|xw_summary|modes) script=R/kn_l2d_cpl_score_Ver3.R; args=("${KN_L2D_JOB#xw_}" ${extra[@]+"${extra[@]}"} --l2d-root "${root_k}" --out "${root_k}/tables"); [[ "${KN_L2D_JOB}" == xw_* ]] && args+=(--kind xw) ;;   # L2D_C.6bfix   # L2D_C.13_fix
  # L2D_C.6bfix (begin; finding 3: the test of note 10.3 on stage 1's stored data)
  check103_units) t="${SLURM_ARRAY_TASK_ID:?an array task}"; [[ "${t}" =~ ^[0-9]+$ ]] || { echo "refused: array task ${t}" >&2; exit 1; }
         script=R/kn_l2d_cpl_check103.R; args=(units ${extra[@]+"${extra[@]}"} --out "${root}/check103" --part "${t}"); mkdir -p "${root}/check103" ;;
  check103_summary) script=R/kn_l2d_cpl_check103.R; args=(summary ${extra[@]+"${extra[@]}"} --out "${root}/check103"); mkdir -p "${root}/check103" ;;
  # L2D_C.6bfix (end)
  missing) script=R/kn_run2_missing.R; export APPTAINERENV_KN_RUN2_OUT="${KN_DIR}/${root}"; args=(${extra[@]+"${extra[@]}"}) ;;
# L2D-CPL change (8 line(s) of the original are left out here: units t="${SLURM_ARRAY_TASK_ID:?an array tas / script=R/kn_l2d_s6_score_Ver2.R; args=units  / summary script=R/kn_l2d_s6_score_Ver2.R; arg / export t="${SLURM_ARRAY_TASK_ID:?an array ta / : "${KN_L2D_NODES:?}"; [[ -d "${KN_L2D_NODES} / export APPTAINERENV_KN_RUN2_OUT="${KN_DIR}/${ / script=R/kn_l2d_s6_export_Ver3.R; args="${ta / recompute script=R/kn_l2d_s6_recompute.R; ar)
  *) echo "refused: KN_L2D_JOB ${KN_L2D_JOB}" >&2; exit 1 ;;
esac
# the run2 root of the readers: the label folder holds the fits and (arranged by `link`) the truth objects of the new data sets; for the cross-check it is stage 2's results
case "${KN_L2D_JOB}" in profile_*|prefit_*|units|summary|modes) export APPTAINERENV_KN_RUN2_OUT="${KN_DIR}/${root}" ;; esac
case "${KN_L2D_JOB}" in missing) [[ "${args[0]:-}" == "${root}/xw/"* ]] && export APPTAINERENV_KN_RUN2_OUT="${KN_DIR}/${root}/xw" ;; esac
# L2D-CPL change (end)
echo "l2d cpl job ${SLURM_JOB_ID:-local} (${KN_L2D_JOB}${SLURM_ARRAY_TASK_ID:+, task ${SLURM_ARRAY_TASK_ID}}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"   # L2D-CPL change
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "l2d job: exit ${st}"
exit "${st}"
