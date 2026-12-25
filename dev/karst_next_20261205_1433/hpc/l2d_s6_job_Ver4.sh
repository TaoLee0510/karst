#!/usr/bin/env bash
# l2d_s6_job_Ver4.sh, step 6.12fix (L2D_6.4, 2026-12-20): Ver4 of l2d_s6_job_Ver3.sh (unchanged); the names of the R scripts of defects 1 and 2 (kn_l2d_s6_export_Ver3.R, kn_l2d_s6_fc_units_Ver3.R, kn_l2d_s6_fc_score_Ver3.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D-S6 fix3`. L2D-S6 fix3
# Ver3 of l2d_s6_job_Ver2.sh (sha256 1add438fecf0e49c50118c5ffa531c8a6ae73a5ac9e28d3e8ecbe31968d6c977), step 6.6b (L2D_6.6b, 2026-12-20): the build constant of G1 filled in with the 64 digits of build_sha256 of lib_l2d_form3 (c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938, from results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv, sha256 9d282e8ec3f4b8f204386c62ae620784ef97ea91f0202a2da71a9976224c4a4b, job 25565512); every reference to another stage-6 file names that file's latest version; no other change.   # L2D-S6 build constant filled   # L2D-S6 names
# Ver2 (fix round of L2D_6.3 after audit 6.5, log/L2D_6.5.md; hpc/l2d_s6_job.sh is unchanged). Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: file names (Ver2 files), the Ver2 R files.
# L2D-S6 change (begin; replaces the header of the original, lines 2-31)
# One compute-node task of the stage-6 L2d jobs that are not fit arrays (stage 6 of line L2d, step 6.3; design/D2d_U3U4_r2.md 12, 13, 15.3). A MARKED COPY of hpc/l2d_s4_job_Ver2.sh (sha256 aa578d826312007a433237905ad444a8e9eb46f878991d6f5e64c6a4bc876222,
# the version in force). Every change is marked `L2D-S6 change`. Submitted by hpc/l2d_s6_job_submit_Ver4.sh (not by hand; never run on a login node: HPC login-node rule of 2026-12-13).   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
# Environment (--export=ALL): KN_L2D_JOB, KN_L2D_LABEL, KN_L2D_ARGS (extra arguments, space-separated, checked by the submitter and again here), KN_L2D_NODES and KN_ARRAY_OFFSET (job export only).
#   frame          R/kn_l2d_s6_tasks_Ver3.R frame          (needs --s3-dir DIR [--hng-list FILE])   # L2D-S6 fix1   # L2D-S6 names
#   tasks          R/kn_l2d_s6_tasks_Ver3.R tasks          (needs --s3-dir DIR --baseline TABLE [--hng-list FILE])   # L2D-S6 fix1   # L2D-S6 names
#   export_table   R/kn_l2d_s6_tasks_Ver3.R export         (needs --s3-dir DIR --baseline TABLE [--hng-list FILE]; the export table of 15.3; the checks gate must read PASS)   # L2D-S6 fix1   # L2D-S6 names
#   chk_source, chk_identity, chk_control, chk_compare, chk_rebuild_collect, chk_modes, chk_r8, chk_times, chk_timing, chk_gate
#                  R/kn_l2d_s6_checks_Ver2.R <the mode without chk_>   (the options of the mode: --run2-root DIR --select-dir DIR [--node-kinds FILE] [--s3-root DIR] [--s4-root DIR] [--stage2-lib DIR --study-lib DIR --base-export DIR] [--gate-file FILE] ...)   # L2D-S6 fix1
#   chk_rebuild    R/kn_l2d_s6_checks_Ver2.R rebuild --index = SLURM_ARRAY_TASK_ID  (one array task per fit, 150; needs --select-dir DIR)   # L2D-S6 fix1
#   missing        R/kn_run2_missing.R TABLE STATE_FILE JOBS_FILE, with KN_RUN2_OUT = results_hpc/l2d/<label> (the runner's own script, not edited)
#   units          R/kn_l2d_s6_score_Ver2.R units          one array task per part (--part = SLURM_ARRAY_TASK_ID; needs --s1-dir DIR --run2-root DIR --s3-dir DIR --s4-root DIR --of N [--hng-list FILE])   # L2D-S6 fix1
#   summary        R/kn_l2d_s6_score_Ver2.R summary        ([--s3-dir DIR] [--s1-dir DIR] [--failed-dir DIR] [--of N])   # L2D-S6 fix1
#   export         R/kn_l2d_s6_export_Ver3.R TABLE TASK    one array task per stored fit of a new form (task = SLURM_ARRAY_TASK_ID + KN_ARRAY_OFFSET; the second export under rule (b) of D4, 15.3); the gate of stage 6 is checked first   # L2D-S6 fix1   # L2D-S6 fix3
#   recompute      R/kn_l2d_s6_recompute.R            (written by another agent in step 6.14)
# Outputs: results_hpc/l2d/<label>/tables/ (recompute: results_hpc/l2d/<label>/recompute/). The study library lib_l2d_form3 is first in R_LIBS. Same container call as the other jobs (kn_rscript of hpc/env.sh); no retry.
# L2D-S6 change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-S6 change (begin; the gate check and the gate-only mode of the jobs)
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
    l2d_s6_gate_check "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" "${KN_L2D_LABEL:-}" "$(basename "${KN_TABLE:-none}")"; exit $?
  fi
fi
# the gate-only test mode is never valid in a task; KN_SUPERSEDE is refused (a stage-6 label is never overwritten)
[[ -z "${KN_L2D_S6_GATE_ONLY:-}" || -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_S6_GATE_ONLY is set under Slurm" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-6 label is never overwritten)" >&2; exit 1; }
# L2D-S6 change (end)
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L2D_JOB:?}"; : "${KN_L2D_LABEL:?}"; KN_L2D_ARGS="${KN_L2D_ARGS:-}"
[[ "${KN_L2D_LABEL}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_s6_<date>" >&2; exit 1; }   # L2D-S6 change
re_args='^[A-Za-z0-9_./,+ -]*$'
[[ "${KN_L2D_ARGS}" =~ ${re_args} ]] || { echo "refused: KN_L2D_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
extra=(); read -r -a extra <<< "${KN_L2D_ARGS}"
for x in "${extra[@]:-}"; do [[ -z "${x}" || ( "${x}" != /* && "${x}" != *..* ) ]] || { echo "refused: the arguments must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
# no test switch can reach the container (audit remark 15): KN_L2D_TEST would waive the library-folder rule of the plug-in
unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
root="results_hpc/l2d/${KN_L2D_LABEL}"; tables="${root}/tables"; mkdir -p "${tables}"
export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_form3"   # L2D-S6 change
common=(--l2d-root "${root}" --out "${tables}")   # L2D-S6 change
# L2D-S6 change (begin; the job list)
case "${KN_L2D_JOB}" in
  chk_*|export) l2d_s6_gate_check "${kn_hpc}" "${KN_L2D_LABEL}" "$([[ "${KN_L2D_JOB}" == export ]] && echo tasks_l2d_s6_export.tsv || echo tasks_l2d_s6_check.tsv)" || { echo "refused: the gate of stage 6 does not hold for job ${KN_L2D_JOB}" >&2; exit 1; } ;;
  export_table) l2d_s6_gate_check "${kn_hpc}" "${KN_L2D_LABEL}" tasks_l2d_s6_export.tsv || { echo "refused: the gate of stage 6 does not hold for job export_table" >&2; exit 1; } ;;
esac
case "${KN_L2D_JOB}" in
  frame|tasks) script=R/kn_l2d_s6_tasks_Ver3.R; args=("${KN_L2D_JOB}" ${extra[@]+"${extra[@]}"} "${common[@]}") ;;   # L2D-S6 fix1   # L2D-S6 names
  export_table) script=R/kn_l2d_s6_tasks_Ver3.R; args=(export ${extra[@]+"${extra[@]}"} "${common[@]}") ;;   # L2D-S6 fix1   # L2D-S6 names
  chk_rebuild) t="${SLURM_ARRAY_TASK_ID:?an array task}"; [[ "${t}" =~ ^[0-9]+$ ]] || { echo "refused: array task ${t}" >&2; exit 1; }
         script=R/kn_l2d_s6_checks_Ver2.R; args=(rebuild ${extra[@]+"${extra[@]}"} "${common[@]}" --index "${t}") ;;   # L2D-S6 fix1
  chk_source|chk_identity|chk_control|chk_compare|chk_rebuild_collect|chk_modes|chk_r8|chk_times|chk_timing|chk_gate) script=R/kn_l2d_s6_checks_Ver2.R; args=("${KN_L2D_JOB#chk_}" ${extra[@]+"${extra[@]}"} "${common[@]}") ;;   # L2D-S6 fix1
  missing) script=R/kn_run2_missing.R; export APPTAINERENV_KN_RUN2_OUT="${KN_DIR}/${root}"; args=(${extra[@]+"${extra[@]}"}) ;;
  units) t="${SLURM_ARRAY_TASK_ID:?an array task}"; [[ "${t}" =~ ^[0-9]+$ ]] || { echo "refused: array task ${t}" >&2; exit 1; }
         script=R/kn_l2d_s6_score_Ver2.R; args=(units ${extra[@]+"${extra[@]}"} "${common[@]}" --part "${t}") ;;   # L2D-S6 fix1
  summary) script=R/kn_l2d_s6_score_Ver2.R; args=(summary ${extra[@]+"${extra[@]}"} "${common[@]}") ;;   # L2D-S6 fix1
  export) t="${SLURM_ARRAY_TASK_ID:?an array task}"; o="${KN_ARRAY_OFFSET:-0}"; [[ "${t}" =~ ^[0-9]+$ && "${o}" =~ ^[0-9]+$ ]] || { echo "refused: array task ${t} or offset ${o}" >&2; exit 1; }
         : "${KN_L2D_NODES:?}"; [[ -d "${KN_L2D_NODES}" ]] || { echo "refused: the node folder ${KN_L2D_NODES} is not a folder" >&2; exit 1; }
         export APPTAINERENV_KN_RUN2_OUT="${KN_DIR}/${root}" APPTAINERENV_KN_RUN2_NODES="${KN_L2D_NODES}" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}"
         script=R/kn_l2d_s6_export_Ver3.R; args=("${tables}/tasks_l2d_s6_export.tsv" "$(( t + o ))") ;;   # L2D-S6 fix1   # L2D-S6 fix3
  recompute) script=R/kn_l2d_s6_recompute.R; args=(${extra[@]+"${extra[@]}"} --l2d-root "${root}" --out "${root}/recompute") ;;
  *) echo "refused: KN_L2D_JOB ${KN_L2D_JOB}" >&2; exit 1 ;;
esac
# L2D-S6 change (end)
echo "l2d job ${SLURM_JOB_ID:-local} (${KN_L2D_JOB}${SLURM_ARRAY_TASK_ID:+, task ${SLURM_ARRAY_TASK_ID}}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "l2d job: exit ${st}"
exit "${st}"
