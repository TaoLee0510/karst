#!/usr/bin/env bash
# L2D_C.12d_fix (begin; the header of Ver3)
# l2d_cpl_fit_array_task_Ver3: Ver3 of hpc/l2d_cpl_fit_array_task_Ver2.sh (Ver2 is unchanged), the fix of step L2D_C.12d: every reference to a replaced file names its Ver3 (kn_l2d_cpl_fit_tasks_Ver3.R and the four hpc/l2d_cpl_fit_*_Ver3.sh); nothing else is changed.
# Every changed line is marked `L2D_C.12d_fix`; the marks of Ver2 and Ver1 stay.
# L2D_C.12d_fix (end)
# L2D_C.6bfix (begin; the header of Ver2)
# l2d_cpl_fit_array_task_Ver2: Ver2 of hpc/l2d_cpl_fit_array_task.sh (Ver1 is unchanged), fix round L2D_C.6bfix of audit L2D_C.6b (log/L2D_C.6b.md). Every reference to a replaced file of code C names its Ver2 (kn_l2d_cpl_fit_tasks_Ver3.R, kn_l2d_cpl_score_Ver2.R, kn_l2d_cpl_prefit_Ver2.R and the four hpc/l2d_cpl_fit_*_Ver2.sh). Nothing else is changed.   # L2D_C.12d_fix
# Every changed line is marked `L2D_C.6bfix`; the marks of Ver1 stay.
# L2D_C.6bfix (end)
# l2d_s6_array_task_Ver4.sh, step 6.12fix (L2D_6.4, 2026-12-20): Ver4 of l2d_s6_array_task_Ver3.sh (unchanged); the names of the R scripts of defects 1 and 2 (kn_l2d_s6_export_Ver3.R, kn_l2d_s6_fc_units_Ver3.R, kn_l2d_s6_fc_score_Ver3.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D-S6 fix3`. L2D-S6 fix3
# Ver3 of l2d_s6_array_task_Ver2.sh (sha256 618285f277b9c00dba490470d3f75cc279e2ba1e0c63c926ae94ee5241da939f), step 6.6b (L2D_6.6b, 2026-12-20): the build constant of G1 filled in with the 64 digits of build_sha256 of lib_l2d_form3 (c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938, from results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv, sha256 9d282e8ec3f4b8f204386c62ae620784ef97ea91f0202a2da71a9976224c4a4b, job 25565512); every reference to another stage-6 file names that file's latest version; no other change.   # L2D-S6 build constant filled   # L2D-S6 names
# Ver2 (fix round of L2D_6.3 after audit 6.5, log/L2D_6.5.md; hpc/l2d_s6_array_task.sh is unchanged). Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: file names (Ver2 files), S1; the plug-in is R/kn_l2d_s6_plugins_Ver2.R.
# L2D-CPL change (begin; replaces the header of the original, lines 2-17)
# l2d_cpl_fit_array_task_Ver3.sh, step C.5 (L2D_C.5, 2026-12-20): one task of a stage-C L2d fit array (design/D2d_COUPLING_r2.md 15.3; PLAN_L2d_AMENDMENT_3_r3.md 8.5). A MARKED COPY of hpc/l2d_s6_array_task_Ver4.sh (sha256 27d99e000a4ea8f097141ac6eb0ae5c7dbf5ee42b00f7086cb3a6f85a3dd76ee,   # L2D_C.6bfix   # L2D_C.12d_fix
# the version in force of code_set_s6_v5.txt). Every change is marked `L2D-CPL change`. Changes: the label is l2d_cpl_<date>; the library is lib_l2d_form3 and the plug-in R/kn_l2d_s6_plugins_Ver2.R, both unchanged; the gate of stage C is checked before the
# Rscript call (the library's build constant and log/gate_l2d_s6_checks.txt for every table; for the main table also log/gate_l2d_cpl_fits.txt and log/gate_l2d_cpl_u4modes.txt); KN_SUPERSEDE is refused (G3); KN_L2D_CPL_GATE_ONLY (the gate test mode) is refused
# under Slurm. The method (karst), the kind (fit), the output root and the retry rule stay: the task number = SLURM_ARRAY_TASK_ID + KN_ARRAY_OFFSET; no retry for the exit codes that are not a container start (3 input missing, 4 out of memory in R, 5 guard refusal).
# Environment (hpc/l2d_cpl_fit_submit_Ver3.sh, --export=ALL): KN_TABLE KN_ARRAY_OFFSET KN_MEM_TIER KN_FINAL_MEMORY KN_SUPERSEDE (empty) KN_CODE_HASH KN_L2D_LABEL KN_L2D_NODES KN_L2D_KIND (first|modes|main|xw) KN_L2D_CPL_GATE_ONLY (empty)   # L2D_C.6bfix   # L2D_C.12d_fix
#   what the runner gets (APPTAINERENV_*): KN_RUN2_KIND=fit, KN_RUN2_METHOD=karst, KN_RUN2_PLUGINS=R/kn_l2d_s6_plugins_Ver2.R, KN_RUN2_OUT=<KN_DIR>/results_hpc/l2d/<label> (the cross-check: <label>/xw), KN_RUN2_NODES=<the node folder>,
#   KN_RUN2_REQUIRE_NODES=1, R_LIBS=<KN_DIR>/lib_l2d_form3. The data sets are those of step C.4, <label>/datasets/<generator>/<dataset_id>.rds (KN_RUN2_DATASETS); the cross-check's are stage 2's (the data-set folder stays at its stage-2 value, KN_OUT/datasets).
# The fits are written under <KN_RUN2_OUT>/fits/karst/<rate_id>/, never under the stage-2 folder or another label.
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
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
if [[ -n "${SLURM_JOB_ID:-}" ]]; then
  kn_cmd=""
  for kn_try in $(seq 1 "${KN_SCONTROL_TRIES:-5}"); do
    kn_cmd="$(scontrol show job "${SLURM_JOB_ID}" 2>/dev/null | tr ' ' '\n' | sed -n 's/^Command=//p' | head -1)" || true
    [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] && break
    echo "scontrol check ${kn_try}: Command=${kn_cmd:-none}; trying again in ${KN_SCONTROL_PAUSE:-10} s" >&2
    [[ "${kn_try}" -lt "${KN_SCONTROL_TRIES:-5}" ]] && sleep "${KN_SCONTROL_PAUSE:-10}"
  done
  [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] || { echo "refused: the script this job was submitted from cannot be read from Slurm (Command=${kn_cmd:-none})" >&2; exit 1; }
  [[ "$(cd "$(dirname "${kn_cmd}")/.." && pwd -P)" == "$(cd "${kn_hpc}" && pwd -P)" ]] || { echo "refused: ${kn_cmd} was submitted from ${kn_hpc}, which is another study folder" >&2; exit 1; }
fi
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_TABLE:?}" "${KN_L2D_LABEL:?}" "${KN_L2D_NODES:?}" "${KN_L2D_KIND:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"   # L2D-CPL change
[[ "${KN_L2D_LABEL}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_cpl_<date>" >&2; exit 1; }   # L2D-CPL change
# L2D-CPL change (begin; KN_SUPERSEDE refused (G3))
# G3: a stage-C label is never overwritten; hpc/env.sh would pass KN_SUPERSEDE into the container and the runner would honour it
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-C label is never overwritten)" >&2; exit 1; }
# L2D-CPL change (end)
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
# no test switch can reach the container (audit remark 15): KN_L2D_TEST would waive the library-folder rule of the plug-in
unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-CPL change (begin; the output root of a table of the new data sets is the label folder, the cross-check's is <label>/xw; the table must be the one of its kind and label)
label_root="${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}"
case "${KN_L2D_KIND}" in
  first|modes|main) out_root="${label_root}"; want_tab="results_hpc/l2d/${KN_L2D_LABEL}/tables/tasks_l2d_cpl_${KN_L2D_KIND}.tsv" ;;
  xw) out_root="${label_root}/xw"; want_tab="results_hpc/l2d/${KN_L2D_LABEL}/xw/tables/tasks_l2d_cpl_xw.tsv" ;;
  *) echo "refused: KN_L2D_KIND ${KN_L2D_KIND} is not first, modes, main or xw" >&2; exit 1 ;;
esac
[[ "${KN_TABLE}" == "${want_tab}" ]] || { echo "refused: the table ${KN_TABLE} is not ${want_tab}" >&2; exit 1; }
lib="${KN_DIR}/lib_l2d_form3"
[[ -d "${lib}/karst" ]] || { echo "refused: ${lib}/karst is missing (hpc/l2d_s6_build_Ver2.sh)" >&2; exit 1; }
# L2D-CPL change (end)
# the output root is under results_hpc/l2d/ by construction (the label is checked above); the stage-2 folder is never named here
case "${out_root}" in "${KN_DIR}/results_hpc/l2d/"*) ;; *) echo "refused: the output root ${out_root} is not under results_hpc/l2d/" >&2; exit 1 ;; esac
# the settings of every L2d fit array, passed into the container (kn_rscript runs with --cleanenv; APPTAINERENV_* is passed through)
# L2D-S6 fix1: the next line names a Ver2 file
# L2D-S6 change (S1: the next line differs from the original)
export APPTAINERENV_KN_RUN2_KIND="fit" APPTAINERENV_KN_RUN2_METHOD="karst" APPTAINERENV_KN_RUN2_PLUGINS="R/kn_l2d_s6_plugins_Ver2.R" APPTAINERENV_KN_RUN2_OUT="${out_root}" \
       APPTAINERENV_KN_RUN2_NODES="${KN_L2D_NODES}" APPTAINERENV_KN_RUN2_REQUIRE_NODES="1" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" \
       APPTAINERENV_R_LIBS="${lib}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}"
# L2D-CPL change (begin; the data sets of step C.4 are under the label folder; the cross-check reads stage 2's, the runner's default)
if [[ "${KN_L2D_KIND}" != xw ]]; then export APPTAINERENV_KN_RUN2_DATASETS="${label_root}/datasets"; fi
# L2D-CPL change (end)
# L2D-CPL change (begin; the gate check before the Rscript call)
# the gate of stage C in every task, before the Rscript call: the library constant and the checks gate of stage 6 for every table, the two gates of stage C for the main table
l2d_cpl_gate_check "${kn_hpc}" "${KN_L2D_LABEL}" "$(basename "${KN_TABLE}")" || { echo "refused: the gate of stage C does not hold (design/D2d_COUPLING_r2.md 15.3; PLAN_L2d_AMENDMENT_3_r3.md 8.5)" >&2; exit 1; }
# L2D-CPL change (end)
SECONDS=0
for attempt in 1 2; do
  status=0
  kn_rscript R/kn_run2_task.R "${KN_TABLE}" "${task}" || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac              # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
if [[ "${KN_FINAL_MEMORY:-}" == 1 ]]; then
  mkdir -p "${out_root}/failed"
  printf '%s\t%s\t%s\texit %d\tmem %s\n' "$(date --iso-8601=seconds)" "${KN_TABLE}" "${task}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${out_root}/failed/final_memory_failed.tsv"
fi
exit "${status}"
