#!/usr/bin/env bash
# L2D_C.F3 (begin; replaces lines 2-30 of the original; header)
# hpc/l2d_cpl_fc_submit.sh -- submit an array of the forecast side of stage C of line L2d (step C.F3; design/D2d_COUPLING_FC_r4.md (sha256 729bae6a1673bcb300721c178d30c513ff9a2138d58ac6e8a445994955907ac2) 6, 8, 9).
# A MARKED COPY of hpc/l2d_s6_fc_submit_Ver5.sh (stage 6's, sha256 f3af7ffe0b6c1f48f758d263b5eee92a066b2795db62c421821bee0868565f07, the version in code_set_s6_v6.txt). Every change is marked `L2D_C.F3`; every other line is the original's.
# Run on the HPC login node through a login shell; it only submits, the R work runs on compute nodes (HPC login-node rule of 2026-12-13):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_cpl_fc_submit.sh STEP TABLE --fc-label l2d_cpl_<date> --mem TIER --estimate TEXT [--queue QOS] [--method M] [--lib <path of lib_alfak_dev_f93b2d2>] [options]"'
#   STEP forecast  TABLE = results_hpc/l2d/<label>/tables/tasks_l2d_cpl_fc_<check|ref_first|ref_main|probe|fc_first|fc_first_u4|fc_main|fc_main_u4>.tsv (relative to KN_DIR); one task = one forecast row: R/kn_l2d_cpl_fc_task.R with the plug-in
#                  R/kn_l2d_cpl_fc_plugins.R. EVERY forecast task uses the pinned engine library: --lib must name lib_alfak_dev_f93b2d2. The method of the array is the table's (karst for the form tables, ref_true_landscape for the two reference tables);
#                  the check table holds both: give --method karst and --list for the K0 rows, then --method ref_true_landscape and --list for the rest (one array = one method)
#   STEP units     TABLE = tasks_l2d_cpl_fc_units.tsv; one task = one data set: R/kn_l2d_cpl_fc_units.R
#   --queue QOS    the queue of every sbatch of the array and of its preparation job (default xxlarge; xlarge for now, Tao 2026-12-21: the wrapper hpc/qos_xlarge_v2/sbatch rewrites xxlarge to xlarge and caps the time); the add-hours monitor's
#                  call is the line's own, so that the wrapper recognises it
#   --fc-label L   the one stage-C label l2d_cpl_<date>: the label folder is <KN_DIR>/results_hpc/l2d/L (the table's own folder: <that>/tables/<TABLE>); nothing is ever written below run2/
#   --mem TIER, --list, --time, --sec-per-task, --final, --lib, --estimate, --dry-run, --units-tag: as the original
# Refusals: a label that is not l2d_cpl_<date>; the gate of the table (note 6: the protocol file and its hashes, the build hashes of the patched code and library and of the engine, and the gate files: ref_main needs
# log/gate_l2d_cpl_fc_ref.txt, the form tables log/gate_l2d_cpl_fc.txt, the U4 tables also log/gate_l2d_cpl_u4modes.txt); a provisional table; a table whose sha256 differs from its manifest; --supersede and a non-empty KN_SUPERSEDE (a label is
# never overwritten); a % throttle; a time limit above 12:00:00; a table of another name or outside <label folder>/tables; a step that does not fit the table; a forecast step without the pinned engine library.
# No R runs on the login node: the code hash, the split-guard check, the task list and the array pieces run in one short compute-node job (hpc/l2d_cpl_fc_prep.sh, submitted with its own add-hours monitor and waited for).
# Log files: log/L2d_cpl/submissions/<time>__fc_<step>.txt, log/L2d_cpl/fc_jobs.tsv, Slurm output log/L2d_cpl/slurm/. Estimate lines go to log/L2D_hpc_estimates.md, sacct lines (hpc/l2d_form_sacct.sh, used as it is) to log/L2D_hpc_actual.md.
# L2D_C.F3 (end)
# L2D_C.F4_fix (begin; header of the fix round)
# hpc/l2d_cpl_fc_submit_Ver3.sh: the fix round of step L2D_C.F4_fix on hpc/l2d_cpl_fc_submit.sh (the first version stays). Every changed line carries `L2D_C.F4_fix`. Changed (audit numbers): 3 the U4 and fits gate files in stage C's own form;   # L2D_C.F4_fix2
# 4 the time limit fits the queue (at most 04:00:00 with --queue xlarge, 12:00:00 only with xxlarge; default by queue); the commands put hpc/qos_xlarge_v2 first on the PATH and pass nothing the wrapper would not cut; 5 the protocol file must name
# every file of the fixed list hpc/l2d_cpl_fc_protocol_list_Ver3.txt; 19 --list goes through the exported environment, not inside --export (a comma ends a value there); 7 --constraint KIND (the feature of the stored side's kind of node; `unknown` is a   # L2D_C.F4_fix2
# stop) and --check-sub NAME (the folder fc_check/NAME of a check run, so that a rerun does not find the first result); 22 texts of stage 6 made stage C's; 24 the estimate lines say the time the queue sets.
#   --constraint KIND  the kind of node as hpc/l2d_form_nodekinds.sh prints it (AvailableFeatures; a comma means AND and goes to sbatch as `&`); only for the check table and the references; `unknown` is refused
#   --check-sub NAME   only for the check table: the rerun of R2 on a node of the stored side's kind (NAME r2rerun): the records go to <label>/fc_check/NAME/
# L2D_C.F4_fix (end)
# L2D_C.F4_fix2 (begin; header of the second fix round)
# hpc/l2d_cpl_fc_submit_Ver3.sh: the second fix round (step L2D_C.F4_fix2) on hpc/l2d_cpl_fc_submit_Ver2.sh (Ver2 stays). Every changed line carries `L2D_C.F4_fix2`. N3: --wait is refused with a message (there was none in Ver2; the
# state of an array is read, in seconds, by hpc/l2d_cpl_fc_state.sh JOBID). R3: the one wait of this script, for its own short preparation job, ends after at most 10 minutes (KN_L2D_CPLFC_PREP_WAIT_MAX, at most 840 s): then it exits 4
# with the id of the job and the command that reads it; nothing but the preparation job and its monitor was submitted, and a new submission makes a new preparation job. R1: the submission log's and the preparation folder's names hold the
# process id. S4/S2: the list file is hpc/l2d_cpl_fc_protocol_list_Ver3.txt; the files are the Ver3 names.
# L2D_C.F4_fix2 (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D_C.F3 (begin; replaces lines 33-76 of the original; the gate of stage C)
# The gate of stage C's forecast side (design/D2d_COUPLING_FC_r4.md 6, "Gate files"): the same text in hpc/l2d_cpl_fc_submit.sh and hpc/l2d_cpl_fc_array_task.sh (the audit compares the two texts).
#   l2d_cpl_fc_gate_check STUDY_FOLDER LABEL TABLE_FILE_NAME [ENGINE_LIB_FOLDER]   returns 0 when the gate holds, else prints `refused: ...` to stderr and returns 1.
# The kind of the table is its file name (tasks_l2d_cpl_fc_<check|ref_first|ref_main|probe|fc_first|fc_first_u4|fc_main|fc_main_u4|units>.tsv); the table is never read; any other name is refused. The gate files are always
# <study folder>/log/...; no environment variable names another file. Every kind: the protocol file <study>/results_hpc/l2d/<label>/protocol_fc_sha256.txt exists and the sha256 of every file it lists (paths relative to the study folder)
# is equal (note 6: "Every task and job compares the file at its start and stops on a difference"). Gate files (written by the main session only): line 1 PASS; line 2 label=<LABEL>; line 3 code_build=<sha256 of
# lib_l2d_cpl_code/BUILD.tsv>; line 4 library_build=<sha256 of lib_l2d_cpl_rvsim/rvsim/sources.tsv>; line 5 engine_build=<sha256 of DESCRIPTION>;<sha256 of R/alfakR.rdb> of the pinned engine; line 6 protocol_sha256=<sha256 of the
# protocol file>; the rest says what was read. The hashes are computed here at every call, never taken from the caller. ref_main needs log/gate_l2d_cpl_fc_ref.txt; every form table (fc_*) needs log/gate_l2d_cpl_fc.txt, and the two
# U4 tables also log/gate_l2d_cpl_u4modes.txt. check, ref_first, probe and units need no gate beyond the protocol file (they are the steps the gates wait for, or run no engine).
l2d_cpl_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
l2d_cpl_line() { awk -v n="$2" 'NR == n { print; exit }' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }
l2d_cpl_hash1() { l2d_cpl_sha "$1" | awk '{ print $1 }'; }
l2d_cpl_gate_file() {   # file label code_build library_build engine_build protocol_sha
  [[ -f "$1" && "$(awk 'END { print NR }' "$1")" -ge 6 ]] || { echo "refused: $1 is missing or has fewer than six lines" >&2; return 1; }
  [[ "$(l2d_cpl_line "$1" 1)" == "PASS" ]] || { echo "refused: line 1 of $1 is not PASS" >&2; return 1; }
  [[ "$(l2d_cpl_line "$1" 2)" == "label=$2" ]] || { echo "refused: line 2 of $1 is not label=$2" >&2; return 1; }
  [[ "$(l2d_cpl_line "$1" 3)" == "code_build=$3" ]] || { echo "refused: line 3 of $1 does not name the patched code build $3" >&2; return 1; }
  [[ "$(l2d_cpl_line "$1" 4)" == "library_build=$4" ]] || { echo "refused: line 4 of $1 does not name the patched library build $4" >&2; return 1; }
  [[ "$(l2d_cpl_line "$1" 5)" == "engine_build=$5" ]] || { echo "refused: line 5 of $1 does not name the engine build $5" >&2; return 1; }
  [[ "$(l2d_cpl_line "$1" 6)" == "protocol_sha256=$6" ]] || { echo "refused: line 6 of $1 does not name the protocol file $6" >&2; return 1; }
  return 0
}
# L2D_C.F4_fix (begin; the gate of the fix round: the fixed list of the protocol file, the U4 and fits gate files in stage C's own form)
# The same text in hpc/l2d_cpl_fc_submit_Ver3.sh and hpc/l2d_cpl_fc_array_task_Ver3.sh. What changed against the first version (audit 3 and 5): (a) the protocol file must name every file of the one fixed list hpc/l2d_cpl_fc_protocol_list_Ver3.txt   # L2D_C.F4_fix2
# (a file of it that is missing refuses; `?` marks one that is listed only where it exists), besides the check of every listed sha256; (b) log/gate_l2d_cpl_fits.txt and log/gate_l2d_cpl_u4modes.txt are read in stage C's OWN form (line 1 PASS; line 2
# build_sha256=<the build constant of lib_l2d_form3>; line 3 label=<label>; free text below) and are never rewritten; the forecast gates log/gate_l2d_cpl_fc_ref.txt and log/gate_l2d_cpl_fc.txt keep the six-line form. A form table (fc_*) needs
# the fits gate in addition to log/gate_l2d_cpl_fc.txt; the two U4 tables need the U4 mode gate as well.
l2d_cpl_form3_build="c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938"   # the build constant of lib_l2d_form3 (G1), as hpc/l2d_cpl_fc_job_Ver3.sh holds it   # L2D_C.F4_fix2
l2d_cpl_gate_file_c() {   # file label : stage C's own form
  [[ -f "$1" && "$(awk 'END { print NR }' "$1")" -ge 3 ]] || { echo "refused: $1 is missing or has fewer than three lines" >&2; return 1; }
  [[ "$(l2d_cpl_line "$1" 1)" == "PASS" ]] || { echo "refused: line 1 of $1 is not PASS" >&2; return 1; }
  [[ "$(l2d_cpl_line "$1" 2)" == "build_sha256=${l2d_cpl_form3_build}" ]] || { echo "refused: line 2 of $1 is not build_sha256= the build constant of lib_l2d_form3" >&2; return 1; }
  [[ "$(l2d_cpl_line "$1" 3)" == "label=$2" ]] || { echo "refused: line 3 of $1 is not label=$2" >&2; return 1; }
  return 0
}
l2d_cpl_protocol_names() {   # study label pf : every name of the fixed list is in the protocol file
  local study="$1" label="$2" pf="$3" lf="${1}/hpc/l2d_cpl_fc_protocol_list_Ver3.txt" line p opt n=0   # L2D_C.F4_fix2
  [[ -f "${lf}" ]] || { echo "refused: the fixed list of the protocol file ${lf} is missing" >&2; return 1; }
  while IFS= read -r line; do
    line="${line%%#*}"; line="$(echo "${line}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"; [[ -n "${line}" ]] || continue
    opt=0; [[ "${line}" == \?* ]] && { opt=1; line="${line#\?}"; }
    p="${line//@LABEL@/${label}}"; n=$((n + 1))
    if [[ ${opt} == 1 && ! -e "${study}/${p}" ]]; then continue; fi
    awk -v p="${p}" '$2 == p { f = 1 } END { exit f ? 0 : 1 }' "${pf}" || { echo "refused: the protocol file ${pf} lacks ${p}, a name of the fixed list" >&2; return 1; }
  done < "${lf}"
  [[ ${n} -gt 0 ]] || { echo "refused: the fixed list of the protocol file is empty" >&2; return 1; }
  return 0
}
# L2D_C.F4_fix (end)
l2d_cpl_fc_gate_check() {
  local study="$1" label="$2" table="$3" elib="${4:-}" kind need_ref=0 need_fc=0 need_u4=0 pf code lib eng prot
  [[ "${label}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${label} is not l2d_cpl_<date>" >&2; return 1; }
  case "${table}" in
    tasks_l2d_cpl_fc_check.tsv) kind=check ;; tasks_l2d_cpl_fc_ref_first.tsv) kind=ref_first ;; tasks_l2d_cpl_fc_ref_main.tsv) kind=ref_main; need_ref=1 ;; tasks_l2d_cpl_fc_probe.tsv) kind=probe ;;
    tasks_l2d_cpl_fc_fc_first.tsv|tasks_l2d_cpl_fc_fc_main.tsv) kind=fc; need_fc=1 ;; tasks_l2d_cpl_fc_fc_first_u4.tsv|tasks_l2d_cpl_fc_fc_main_u4.tsv) kind=fc_u4; need_fc=1; need_u4=1 ;; tasks_l2d_cpl_fc_units.tsv) kind=units ;;
    *) echo "refused: the table ${table} is not one of the nine tables of stage C's forecast side (tasks_l2d_cpl_fc_<check|ref_first|ref_main|probe|fc_first|fc_first_u4|fc_main|fc_main_u4|units>.tsv)" >&2; return 1 ;;
  esac
  for f in lib_l2d_cpl_code/BUILD.tsv lib_l2d_cpl_rvsim/rvsim/sources.tsv; do [[ -f "${study}/${f}" ]] || { echo "refused: ${study}/${f} is missing (the patched code and its library, built by hpc/l2d_cpl_build_Ver3.sh)" >&2; return 1; }; done
  code="$(l2d_cpl_hash1 "${study}/lib_l2d_cpl_code/BUILD.tsv")"; lib="$(l2d_cpl_hash1 "${study}/lib_l2d_cpl_rvsim/rvsim/sources.tsv")"
  pf="${study}/results_hpc/l2d/${label}/protocol_fc_sha256.txt"
  [[ -f "${pf}" ]] || { echo "refused: the protocol file ${pf} does not exist (note 6: it is written before step C.F5)" >&2; return 1; }
  (cd "${study}" && l2d_cpl_sha -c "${pf}" >/dev/null 2>&1) || { echo "refused: a file listed in ${pf} differs from its listed sha256 (or is missing)" >&2; return 1; }
  l2d_cpl_protocol_names "${study}" "${label}" "${pf}" || return 1   # L2D_C.F4_fix: every name of the fixed list is in the protocol file (audit 5b)
  prot="$(l2d_cpl_hash1 "${pf}")"
  eng=""
  if [[ ${need_ref} == 1 || ${need_fc} == 1 ]]; then
    [[ -n "${elib}" && -f "${elib}/alfakR/DESCRIPTION" && -f "${elib}/alfakR/R/alfakR.rdb" ]] || { echo "refused: the pinned engine library (${elib:-none}) has no alfakR/DESCRIPTION and alfakR/R/alfakR.rdb" >&2; return 1; }
    eng="$(l2d_cpl_hash1 "${elib}/alfakR/DESCRIPTION");$(l2d_cpl_hash1 "${elib}/alfakR/R/alfakR.rdb")"
  fi
  if [[ ${need_ref} == 1 ]]; then l2d_cpl_gate_file "${study}/log/gate_l2d_cpl_fc_ref.txt" "${label}" "${code}" "${lib}" "${eng}" "${prot}" || return 1; fi
  if [[ ${need_fc} == 1 ]]; then l2d_cpl_gate_file "${study}/log/gate_l2d_cpl_fc.txt" "${label}" "${code}" "${lib}" "${eng}" "${prot}" || return 1; l2d_cpl_gate_file_c "${study}/log/gate_l2d_cpl_fits.txt" "${label}" || return 1; fi   # L2D_C.F4_fix: the fits gate in stage C's own form (audit 3)
  if [[ ${need_u4} == 1 ]]; then l2d_cpl_gate_file_c "${study}/log/gate_l2d_cpl_u4modes.txt" "${label}" || return 1; fi   # L2D_C.F4_fix: the U4 gate in stage C's own form, never rewritten (audit 3)
  return 0
}

# The gate-only mode (the test hook): the test runs only the gate function and exits with its status, before hpc/env.sh is sourced. It can only make this script stop earlier; under Slurm it is refused.
if [[ -n "${KN_L2D_CPLFC_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_CPLFC_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_CPLFC_GATE_ONLY}" == 1 ]]; then
    go_label=""; go_lib=""; for ((go_i = 1; go_i < $#; go_i++)); do [[ "${!go_i}" == "--fc-label" ]] && { go_j=$((go_i + 1)); go_label="${!go_j}"; }; [[ "${!go_i}" == "--lib" ]] && { go_j=$((go_i + 1)); go_lib="${!go_j}"; }; done
    l2d_cpl_fc_gate_check "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" "${go_label}" "$(basename "${2:-none}")" "${go_lib}"; exit $?
  fi
fi
# L2D_C.F3 (end)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_cpl_fc_submit.sh forecast|units TABLE --fc-label l2d_cpl_<date> --mem TIER [--list LIST] [--time HH:MM:SS] [--sec-per-task S] [--final] [--lib PATH]... [--estimate TEXT] [--dry-run] [--units-tag TAG: required for units]"   # L2D-FC change   # L2D-FC fix S-4c   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix   # L2D_C.F3
step="${1:?${usage}}"; table="${2:?${usage}}"; shift 2
mem=""; list=""; tl=""; spt=95; final=""; dry=0; label=""; estimate=""; libs=(); plugins="R/kn_l2d_cpl_fc_plugins_Ver3.R"; qos="xxlarge"; method=""; engine_lib=""; constraint=""; check_sub=""   # L2D-FC change: --sec-per-task 125, no --map, the stage-4 plug-in   # L2D-S6 change   # L2D_C.F3   # L2D_C.F4_fix: tl by queue, the Ver2 plug-in, --constraint, --check-sub   # L2D_C.F4_fix2
utag=""   # L2D-FC fix S-4c: the unit-folder tag
while [[ $# -gt 0 ]]; do
  case "$1" in
    --queue) qos="${2:?}"; shift 2 ;; --method) method="${2:?}"; shift 2 ;; --fc-label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;;   # L2D_C.F3
    --sec-per-task) spt="${2:?}"; shift 2 ;; --final) final=1; shift ;; --lib) libs+=("${2:?}"); shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;;   # L2D-FC change
    --dry-run) dry=1; shift ;; --supersede) echo "refused: --supersede (a stage-C label is never overwritten)" >&2; exit 1 ;;   # L2D-FC change   # L2D_C.F4_fix: stage C's text
    --constraint) constraint="${2:?}"; shift 2 ;; --check-sub) check_sub="${2:?}"; shift 2 ;;   # L2D_C.F4_fix
    --units-tag) utag="${2:?}"; shift 2 ;;   # L2D-FC fix S-4c
    --wait) echo "refused: --wait is not an option: no script waits on a login node (HPC rule of 2026-12-13). Submit, then read the array in seconds with: bash hpc/l2d_cpl_fc_state.sh JOBID (exit 0 completed, 3 still pending or running, 1 failed)" >&2; exit 2 ;;   # L2D_C.F4_fix2: N3
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
# L2D_C.F3 (begin; inserted before line 91 of the original; queue and method)
# L2D_C.F3: the queue and the method of the array. The method is the table's (the references: ref_true_landscape; the form tables: karst); the check table holds both and asks for --method.
[[ "${qos}" =~ ^[a-z]+$ ]] || { echo "refused: --queue ${qos} is not a queue name" >&2; exit 1; }
case "$(basename "${table}")" in tasks_l2d_cpl_fc_ref_first.tsv|tasks_l2d_cpl_fc_ref_main.tsv) m_def=ref_true_landscape ;; tasks_l2d_cpl_fc_check.tsv) m_def="" ;; *) m_def=karst ;; esac
[[ -n "${method}" ]] || method="${m_def}"
[[ "${step}" == units ]] && method=karst
[[ "${method}" =~ ^(karst|ref_true_landscape|ref_neutral)$ ]] || { echo "refused: --method must be karst, ref_true_landscape or ref_neutral (the check table needs it)" >&2; exit 1; }
# L2D_C.F3 (end)
# L2D_C.F4_fix (begin; audit 4: the time limit fits the queue. xlarge: 04:00:00 at most (the wrapper cuts only what it rewrites from xxlarge, so a time above 4 hours with --queue xlarge would reach the queue as it is); xxlarge: 12:00:00)
if [[ -z "${tl}" ]]; then if [[ "${qos}" == xlarge ]]; then tl="04:00:00"; else tl="12:00:00"; fi; fi
max_secs=43200; [[ "${qos}" == xlarge ]] && max_secs=14400
# audit 7: a kind of node for a check or reference array; `unknown` is a stop, never a kind
[[ -z "${constraint}" || "${constraint}" =~ ^[A-Za-z0-9_.,-]+$ ]] || { echo "refused: --constraint is a kind of node as hpc/l2d_form_nodekinds.sh prints it (letters, digits, _ . , -)" >&2; exit 1; }
[[ "${constraint}" != unknown ]] || { echo "refused: --constraint unknown: a node that Slurm no longer knows has no kind (stop S-CF)" >&2; exit 1; }
[[ -z "${check_sub}" || "${check_sub}" =~ ^[a-z][a-z0-9_]*$ ]] || { echo "refused: --check-sub is a lower-case name" >&2; exit 1; }
[[ -z "${check_sub}" || "$(basename "${table}")" == tasks_l2d_cpl_fc_check.tsv ]] || { echo "refused: --check-sub is for the check table only" >&2; exit 1; }
[[ -z "${constraint}" || "${step}" == forecast ]] || { echo "refused: --constraint is for STEP forecast only" >&2; exit 1; }
# L2D_C.F4_fix (end)
[[ "${step}" == forecast || "${step}" == units ]] || { echo "refused: STEP must be forecast or units" >&2; exit 1; }
# L2D-FC fix S-4c (begin): the unit-folder tag belongs to STEP units and to nothing else
if [[ "${step}" == units ]]; then [[ "${utag}" =~ ^u[0-9]+$ ]] || { echo "refused: STEP units needs --units-tag TAG (u followed by digits, e.g. u3): the unit records go to <label folder>/fc_units_<TAG>/" >&2; exit 1; }
else [[ -z "${utag}" ]] || { echo "refused: --units-tag is only for STEP units" >&2; exit 1; }; fi
# L2D-FC fix S-4c (end)
tiers=(4G 8G 16G 32G 64G 128G 256G 512G 1000G); idx_of() { local i; for i in "${!tiers[@]}"; do [[ "${tiers[$i]}" == "$1" ]] && { echo "$i"; return; }; done; echo -1; }
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
[[ -n "${mem}" && "$(idx_of "${mem}")" -ge 0 ]] || { echo "refused: --mem must be a tier (${tiers[*]})" >&2; exit 1; }
[[ "${label}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --fc-label must be l2d_cpl_<date>" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-C label is never overwritten)" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
[[ "${list}" != *%* ]] || { echo "refused: a % throttle in --list (no throttle)" >&2; exit 1; }
[[ -z "${list}" || "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --list must be a list of numbers" >&2; exit 1; }
[[ -z "${final}" || "${mem}" == 1000G ]] || { echo "refused: --final only at the top tier 1000G" >&2; exit 1; }
[[ "${spt}" =~ ^[0-9]+$ ]] || { echo "refused: --sec-per-task must be a number" >&2; exit 1; }
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} ))
(( secs <= max_secs )) || { echo "refused: time limit ${tl} is above the limit of the queue ${qos} ($(( max_secs / 3600 )) hours); the add-hours monitor extends a running job" >&2; exit 1; }   # L2D_C.F4_fix
[[ "${step}" == forecast || ${#libs[@]} -eq 0 ]] || { echo "refused: --lib only for step forecast" >&2; exit 1; }
for l in ${libs[@]+"${libs[@]}"}; do [[ "${l}" != *lib_l2d* ]] || { echo "refused: --lib ${l}: a stage library (lib_l2d_*) is not on the library path of a forecast task (N 8.2)" >&2; exit 1; }; done   # L2D-FC change
# L2D-S6 change (begin; U 15.2): every forecast task uses the pinned engine library lib_alfak_dev_f93b2d2, named in the briefs of steps 6.12 and 6.13
if [[ "${step}" == forecast ]]; then
  pinned=0; for l in ${libs[@]+"${libs[@]}"}; do if [[ "$(basename "${l}")" == lib_alfak_dev_f93b2d2 ]]; then pinned=1; engine_lib="${l}"; fi; done   # L2D_C.F3
  [[ ${pinned} == 1 ]] || { echo "refused: every forecast task uses the pinned engine library: --lib PATH must name lib_alfak_dev_f93b2d2 (U 15.2)" >&2; exit 1; }
fi
# L2D-S6 change (end)
[[ "${table}" != /* && "${table}" != *..* ]] || { echo "refused: paths must be relative to KN_DIR" >&2; exit 1; }   # L2D-FC change
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-FC change (begin; the label folder, the gate before anything is computed, the table name and the step)
fc_out="${KN_DIR}/results_hpc/l2d/${label}"
l2d_cpl_fc_gate_check "${KN_DIR}" "${label}" "$(basename "${table}")" "${engine_lib}" || { echo "refused: the forecast gate of stage C does not hold (design/D2d_COUPLING_FC_r4.md 6, Gate files)" >&2; exit 1; }   # L2D-S6 change   # L2D_C.F3   # L2D_C.F4_fix: stage C's note
case "$(basename "${table}")" in
  tasks_l2d_cpl_fc_units.tsv) [[ "${step}" == units ]] || { echo "refused: the units table is run by STEP units" >&2; exit 1; } ;;   # L2D-S6 change   # L2D_C.F3
  *) [[ "${step}" == forecast ]] || { echo "refused: ${table} is run by STEP forecast" >&2; exit 1; } ;;
esac
tag="$(basename "${table}" .tsv)"; tag="${tag#tasks_l2d_cpl_fc_}"   # L2D-S6 change   # L2D_C.F3
# L2D-FC change (end)
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
[[ "$(cd "$(dirname "${table}")" && pwd -P)" == "$(readlink -f "${fc_out}/tables")" ]] || { echo "refused: the table is not in ${fc_out}/tables" >&2; exit 1; }
manifest="$(dirname "${table}")/tasks_l2d_cpl_fc_manifest.tsv"   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
[[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest} for the table" >&2; exit 1; }
[[ "$(awk -F'\t' '$1 == "provisional" { print $2 }' "${manifest}" | head -1)" == no ]] || { echo "refused: the table is PROVISIONAL (the manifest says provisional: it was not finished by its task-table job)" >&2; exit 1; }   # L2D_C.F4_fix
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" ]] || { echo "refused: the table $(basename "${table}") is not an output of ${manifest}" >&2; exit 1; }
[[ "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} differs from the manifest's ${mf_sha} (${manifest})" >&2; exit 1; }
# L2D_C.F3 (begin; replaces lines 137-138 of the original; one protocol file for every step)
[[ -f "${fc_out}/protocol_fc_sha256.txt" ]] || { echo "refused: the protocol file ${fc_out}/protocol_fc_sha256.txt does not exist (note 6: every task and job compares it at its start)" >&2; exit 1; }
# L2D_C.F3 (end)
stamp="$(date +%Y%m%dT%H%M%S)_$$"; logd="log/L2d_cpl"; mkdir -p "${logd}/submissions" "${logd}/slurm" "${fc_out}"   # L2D-FC change: the original's bare mkdir of two top-level folders is dropped   # L2D-S6 change   # L2D_C.F3   # L2D_C.F4_fix2: R1, the process id in the stamp
slog="${logd}/submissions/${stamp}__fc_${step}.txt"   # L2D-FC change
{ echo "# l2d_fc_submit ${stamp}: step ${step}, table ${table}, label ${label}, memory ${mem}, time ${tl}, list ${list:-all}, plugins ${plugins}, libraries ${libs[*]:-none}, units tag ${utag:-none}"   # L2D-FC change   # L2D-FC fix S-4c
  echo "# table sha256 ${table_sha} = manifest ${manifest}"; } > "${slog}"
lib_path="$(IFS=:; echo "${libs[*]:-}")"; bind_ro="${KN_BIND_RO:-}"; extra_allowed="${KN_EXTRA_ALLOWED:-}"
for l in ${libs[@]+"${libs[@]}"}; do
  [[ -d "${l}" ]] || { echo "refused: --lib ${l} is not a folder" >&2; exit 1; }
  case "$(cd "${l}" && pwd -P)" in "$(pwd -P)"/*) ;; *) bind_ro="${bind_ro:+${bind_ro}:}${l}"; extra_allowed="${extra_allowed:+${extra_allowed}:}${l}" ;; esac
done
# L2D_C.F3 (begin; a changed command of several lines)
export KN_BIND_RO="${bind_ro}" KN_EXTRA_ALLOWED="${extra_allowed}" APPTAINERENV_R_LIBS="${lib_path}" APPTAINERENV_KN_RUN2_KIND=forecast APPTAINERENV_KN_RUN2_METHOD="${method}" \
       APPTAINERENV_KN_L2D_CPL_OUT="${fc_out}" APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"   # L2D-FC change: the stage-C root is written, package E's run2 is read only   # L2D-S6 change
# L2D_C.F3 (end)
# ---- the R helpers (code hash, split-guard check, task list, array pieces) run in ONE compute-node job; the login node runs none (HPC rule of 2026-12-13, audit R1) ----
# L2D-S6 change (begin; the own list of the static checks names the stage-C files)   # L2D_C.F3
# L2D_C.F3 (begin; replaces lines 152-153 of the original; the own list of the static checks)
own=(R/kn_l2d_cpl_fc_lib_Ver3.R R/kn_l2d_cpl_fc_plugins_Ver3.R R/kn_l2d_cpl_fc_task_Ver3.R R/kn_l2d_cpl_fc_make_tasks_Ver3.R R/kn_l2d_cpl_fc_units_Ver3.R R/kn_l2d_cpl_fc_score_Ver3.R R/kn_l2d_cpl_fc_refcheck_Ver3.R R/kn_l1e_fc_lib.R R/kn_e4_task_list.R   # L2D_C.F4_fix   # L2D_C.F4_fix2
     R/kn_forecast_measures.R R/kn_measures.R R/kn_run2_lib.R R/kn_run2_arrays.R hpc/l2d_cpl_fc_submit_Ver3.sh hpc/l2d_cpl_fc_prep_Ver3.sh hpc/l2d_cpl_fc_array_task_Ver3.sh hpc/l2d_cpl_fc_job_submit_Ver3.sh hpc/l2d_cpl_fc_job_Ver3.sh)   # L2D_C.F4_fix: the Ver2 files   # L2D_C.F4_fix2
# L2D_C.F3 (end)
# L2D-S6 change (end)
[[ "${step}" == forecast && ! -f "${plugins}" ]] && { echo "refused: the plug-in file is missing: ${plugins}" >&2; exit 1; }
prep_rel="${logd}/submissions/${stamp}__fc_prep"; prep="${KN_DIR}/${prep_rel}"; mkdir -p "${prep}"   # L2D-FC change: the prepare folder is under log/L2d_cpl/submissions   # L2D-S6 change   # L2D_C.F3
# L2D-FC fix1 (begin; finding 9): the preparation job is an sbatch like the others. A dry run submits nothing, and a real submission writes an estimate line for it into log/L2D_hpc_estimates.md before the sbatch
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted, the preparation job (code hash, static checks, task list) included" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch, the preparation job's included)" >&2; exit 1; }
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }   # before the estimate line is written
echo "- ${stamp} kn2_l2d_cpl_fc_prep: 1 task (code hash, static checks, task list and array pieces of $(basename "${table}")), memory 4G, wall time limit 00:30:00, CPU hours at most 0.5; ${estimate}" >> log/L2D_hpc_estimates.md   # L2D-S6 change   # L2D_C.F3
# L2D-FC fix1 (end)
# L2D-FC change (begin; Tao 2026-12-18: every Slurm job gets an add-hours monitor, the preparation job included)
# The preparation job is submitted without --wait, so that its id is known; its add-hours monitor (qos small, 3 days) is started at once and the script then waits for the job and reads its exit code from sacct.
st_w=0
# L2D-S6 change (begin; the preparation job of stage C: its name and script)   # L2D_C.F3
# L2D_C.F3 (begin; a changed command of several lines)
export KN_PREP_LIST="${list}"   # L2D_C.F4_fix (audit 19): --list goes through the exported environment; inside --export a comma ends the value, so `--list 1,3,5` gave an array of one task without a word
prep_job=$(sbatch --parsable --qos="${qos}" --time=00:30:00 --mem=4G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name=kn2_l2d_cpl_fc_prep --output="${prep}/slurm.out" --error="${prep}/slurm.err" --export=ALL,KN_PREP_STEP="${step}",KN_PREP_TABLE="${table}",KN_PREP_PLUGINS="${plugins}",KN_PREP_METHOD="${method}",KN_PREP_DIR="${prep}",KN_PREP_OWN="${own[*]}",KN_PREP_CHECK="" "${KN_DIR}/hpc/l2d_cpl_fc_prep_Ver3.sh") || st_w=$?   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix   # L2D_C.F4_fix: the Ver2 script, the list in the environment   # L2D_C.F4_fix2
# L2D_C.F3 (end)
# L2D-S6 change (end)
[[ ${st_w} -eq 0 && "${prep_job}" =~ ^[0-9]+$ ]] || { echo "refused: the preparation job could not be submitted" >&2; exit 1; }
echo "${prep_job}" >> "${slog}"
printf '%s\t%s\tjob\tprep\t%s\tmem 4G\ttime 00:30:00\tlabel %s\n' "${prep_job}" "$(date --iso-8601=seconds)" "$(basename "${table}")" "${label}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC fix1 (finding 9): a `job` line, so that its sacct line is not missed
if ! prep_mon=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${prep_job}" 3) || [[ -z "${prep_mon}" ]]; then
  echo "!!!! WARNING: the add-hours monitor of the preparation job ${prep_job} was NOT submitted; nothing else is submitted. Submit it by hand if the job is still queued:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${prep_job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof preparation job %s\ttime 3-00:00:00\n' "${prep_mon}" "$(date --iso-8601=seconds)" "${prep_job}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"
# L2D_C.F4_fix2 (begin; R3: the wait for the preparation job is bounded (the login-node rule: nothing longer than 15 minutes); a longer queue wait ends the script, which says how to read the job and to submit again)
prep_wait_max="${KN_L2D_CPLFC_PREP_WAIT_MAX:-600}"; [[ "${prep_wait_max}" =~ ^[0-9]+$ && "${prep_wait_max}" -le 840 ]] || prep_wait_max=600
prep_sleep="${KN_L2D_CPLFC_PREP_SLEEP:-15}"; [[ "${prep_sleep}" =~ ^[0-9]+$ ]] || prep_sleep=15
t_w0=${SECONDS}
until [[ -z "$(squeue -h -j "${prep_job}" 2>/dev/null)" ]]; do
  if (( SECONDS - t_w0 >= prep_wait_max )); then
    echo "stopped waiting: the preparation job ${prep_job} (monitor ${prep_mon}) did not end in ${prep_wait_max} s (the login-node rule: nothing longer than 15 minutes). Nothing but the preparation job and its monitor was submitted. Read it with: bash hpc/l2d_cpl_fc_state.sh ${prep_job}; when it is COMPLETED, submit again (a new preparation job is made)" >&2
    echo "stopped waiting: preparation job ${prep_job}" >> "${slog}"; exit 4
  fi
  sleep "${prep_sleep}"
done
# L2D_C.F4_fix2 (end)
# L2D-FC fix1 (begin; finding 9): a failing sacct no longer ends the script silently (set -e with a pipe); the refusal says what to do
st_s=""
for try in 1 2 3 4 5 6; do st_s="$(sacct -j "${prep_job}" -n -X -P --format=ExitCode 2>/dev/null | head -1 || true)"; [[ -n "${st_s}" ]] && break; sleep 10; done
[[ -n "${st_s}" ]] || { echo "refused: sacct gave no exit code for the preparation job ${prep_job} after six tries; read it by hand (sacct -j ${prep_job}) and submit again" >&2; exit 1; }
[[ "${st_s}" == "0:0" ]] || { echo "refused: the preparation job ${prep_job} ended with exit code ${st_s}; see ${prep}/slurm.err" >&2; exit 1; }
# L2D-FC fix1 (end)
# L2D-FC change (end)
[[ ${st_w} -eq 0 && -f "${prep}/prep.done" ]] || { echo "refused: the preparation job failed (exit ${st_w}); see ${prep}/slurm.err" >&2; exit 1; }
rd() { cat "${prep}/$1" 2>/dev/null || true; }
st_h="$(rd hash.exit)"; hash_out="$(rd hash.out)"
{ echo "## code hash; stdout:"; echo "${hash_out}"; echo "## its stderr:"; rd hash.err; } >> "${slog}"
if [[ "${st_h}" != 0 ]]; then echo "refused: could not compute the code hash (exit ${st_h}):" >&2; rd hash.err >&2; exit 1; fi
code_hash="$(echo "${hash_out}" | head -1)"
[[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: the first line of the code hash output is not a sha256" >&2; exit 1; }
if [[ "${step}" == units ]]; then
  [[ "$(echo "${hash_out}" | wc -l | tr -d ' ')" == 1 ]] || { echo "refused: the code hash output has more than one line" >&2; exit 1; }
else
  bad_line="$(echo "${hash_out}" | tail -n +2 | grep -Ev '^((runner|method) [0-9a-f]{64}|library ([0-9a-f]{64}|none|[^ ]+)|code_file [^ ]+)$' | head -1 || true)"
  [[ -z "${bad_line}" ]] || { echo "refused: an unexpected line in the code hash output: ${bad_line}" >&2; exit 1; }
fi
# ---- rule 8: both static checks (their output is read from the job) ----
st1="$(rd static.exit)"; st2="$(rd guard.exit)"; expected="$(rd guard.expected)"; out2="$(rd guard.out)"
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh:"; rd static.out; echo "exit ${st1}"; echo "## split-guard check R/kn_split_guard_check.R:"; echo "${out2}"; echo "exit ${st2}"; echo "## split-guard check scanned ${scanned:-?} R file(s); ${expected} must be scanned"; } >> "${slog}"
if [[ "${st1}" != 0 || "${st2}" != 0 ]]; then echo "refused: a static check did not exit 0 (kn_static_check ${st1}, kn_split_guard_check ${st2}); see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
if [[ "${scanned:-0}" -eq 0 || "${scanned:-0}" -lt "${expected:-1}" ]]; then echo "refused: the split-guard check scanned ${scanned:-0} R file(s), fewer than the ${expected} named; see ${slog}" >&2; exit 1; fi
# ---- the list and the pieces ----
[[ "$(rd list.exit)" == 0 ]] || { echo "refused: the task list of the table could not be read:" >&2; rd list.err >&2; exit 1; }
list="$(sed -n 's/^all //p' "${prep}/list.out")"
{ echo "## tasks of the table (through the split guard):"; rd list.out; echo "## array pieces: stderr of R/kn_run2_arrays.R:"; rd pieces.err; } >> "${slog}"
[[ "$(rd pieces.exit)" == 0 ]] || { echo "refused: the list does not fit the table or could not be cut:" >&2; rd pieces.err >&2; exit 1; }
pieces="$(rd pieces.out)"
[[ "${list}" =~ ^[0-9][0-9,-]*$ && -n "${pieces}" ]] || { echo "refused: no list or no array piece" >&2; exit 1; }
n_tasks="$(expand_list "${list}" | sort -u | wc -l | tr -d ' ')"
sum_n=0
while IFS= read -r line; do
  [[ "${line}" =~ ^([0-9]+)$'\t'([0-9][0-9,-]*)$'\t'([0-9]+)$ ]] || { echo "refused: a piece line is not <offset> TAB <list> TAB <count>: ${line}" >&2; exit 1; }
  pl="${BASH_REMATCH[2]}"; pn="${BASH_REMATCH[3]}"
  (( ${#pl} <= 4000 )) || { echo "refused: a piece's --array list is longer than 4,000 characters" >&2; exit 1; }
  [[ "$(expand_list "${pl}" | wc -l | tr -d ' ')" == "${pn}" ]] || { echo "refused: a piece's count does not match its list: ${line}" >&2; exit 1; }
  (( $(expand_list "${pl}" | sort -n | tail -1) <= 99999 )) || { echo "refused: a piece has an index above 99,999: ${line}" >&2; exit 1; }
  sum_n=$(( sum_n + pn ))
done <<< "${pieces}"
(( sum_n == n_tasks )) || { echo "refused: the pieces hold ${sum_n} tasks, not ${n_tasks}" >&2; exit 1; }
cpu_est="$(awk -v n="${n_tasks}" -v s="${spt}" 'BEGIN { printf "%.1f", n * s / 3600 }')"
est_line="- ${stamp} kn2_l2d_cpl_fc_${tag}: ${n_tasks} tasks (table $(basename "${table}"), step ${step}), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est} (${spt} s per task assumed); ${estimate:-no estimate text given: write one before a real submission}"   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
{ echo "## estimate: tasks ${n_tasks} (step ${step}), memory ${mem}, time ${tl}, cpu_hours ${cpu_est} (${spt} s per task assumed)"
  echo "## pieces (offset, --array, tasks):"; echo "${pieces}"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }   # L2D-FC change
echo "${est_line}" >> log/L2D_hpc_estimates.md   # L2D-FC change
name="kn2_l2d_cpl_fc_${tag}"   # L2D-FC change: kn2_l2d_cpl_fc_<repro|probe|xbprobe|fc|u0|units|xb>   # L2D-S6 change   # L2D_C.F3
while IFS=$'\t' read -r offset alist n; do
# L2D-FC change (begin; the sbatch call: stage-4 task script and log folder; KN_SUPERSEDE and KN_L2D_S4_GATE_ONLY exported empty)
# L2D-S6 change (begin; the sbatch call of stage C: the stage-C root, the gate-only switch exported empty, the array task script)   # L2D_C.F3
# L2D_C.F3 (begin; a changed command of several lines)
  cons=(); [[ -z "${constraint}" ]] || cons=(--constraint="$(printf '%s' "${constraint}" | tr ',' '&')")   # L2D_C.F4_fix: the kind of node (audit 7c); a comma of AvailableFeatures means AND
  array=$(sbatch --parsable --qos="${qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" ${cons[@]+"${cons[@]}"} --job-name="${name}" --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" --export=ALL,KN_L2D_FC_STEP="${step}",KN_L2D_CPL_OUT="${fc_out}",KN_L2D_LABEL="${label}",KN_L2D_UNITS_TAG="${utag}",KN_TABLE="${table}",KN_ARRAY_OFFSET="${offset}",KN_RUN2_KIND="$([[ ${step} == forecast ]] && echo forecast || echo units)",KN_RUN2_METHOD="${method}",KN_RUN2_PLUGINS="${plugins}",KN_MEM_TIER="${mem}",KN_FINAL_MEMORY="${final}",KN_CODE_HASH="${code_hash}",KN_SUPERSEDE=,KN_L2D_CPLFC_GATE_ONLY=,KN_RUN2_LIBS="${lib_path}",KN_BIND_RO="${bind_ro}",KN_EXTRA_ALLOWED="${extra_allowed}",KN_L2D_CHECK_SUB="${check_sub}" "${KN_DIR}/hpc/l2d_cpl_fc_array_task_Ver3.sh")   # L2D_C.F4_fix: the Ver2 script; the check folder   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix   # L2D_C.F4_fix2
# L2D_C.F3 (end)
# L2D-S6 change (end)
# L2D-FC change (end)
  now_s="$(date --iso-8601=seconds)"
  printf '%s\t%s\tarray\t%s\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tcpu_hours %s\tcode_hash %s\ttable_sha256 %s\tlabel %s\n' "${array}" "${now_s}" "${table}" "${step}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${cpu_est}" "${code_hash}" "${table_sha}" "${label}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC change
  if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${array}" 3) || [[ -z "${monitor}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\t%s\tof %s\n' "${now_s}" "${table}" "${array}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC change
    echo "!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted. Submit it by hand:" >&2
    echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${array} 3" >&2
    exit 3
  fi
  printf '%s\t%s\tmonitor\t%s\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${table}" "${array}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC change
done <<< "${pieces}"
cat "${slog}"
