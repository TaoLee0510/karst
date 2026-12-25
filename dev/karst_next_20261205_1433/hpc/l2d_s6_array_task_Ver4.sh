#!/usr/bin/env bash
# l2d_s6_array_task_Ver4.sh, step 6.12fix (L2D_6.4, 2026-12-20): Ver4 of l2d_s6_array_task_Ver3.sh (unchanged); the names of the R scripts of defects 1 and 2 (kn_l2d_s6_export_Ver3.R, kn_l2d_s6_fc_units_Ver3.R, kn_l2d_s6_fc_score_Ver3.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D-S6 fix3`. L2D-S6 fix3
# Ver3 of l2d_s6_array_task_Ver2.sh (sha256 618285f277b9c00dba490470d3f75cc279e2ba1e0c63c926ae94ee5241da939f), step 6.6b (L2D_6.6b, 2026-12-20): the build constant of G1 filled in with the 64 digits of build_sha256 of lib_l2d_form3 (c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938, from results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv, sha256 9d282e8ec3f4b8f204386c62ae620784ef97ea91f0202a2da71a9976224c4a4b, job 25565512); every reference to another stage-6 file names that file's latest version; no other change.   # L2D-S6 build constant filled   # L2D-S6 names
# Ver2 (fix round of L2D_6.3 after audit 6.5, log/L2D_6.5.md; hpc/l2d_s6_array_task.sh is unchanged). Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: file names (Ver2 files), S1; the plug-in is R/kn_l2d_s6_plugins_Ver2.R.
# L2D-S6 change (begin; replaces the header of the original, lines 2-12)
# One task of a stage-6 L2d fit array (stage 6 of line L2d, step 6.3; design/D2d_U3U4_r2.md 12, 13; PLAN_L2d_AMENDMENT_3_r3.md 5.3). A MARKED COPY of hpc/l2d_s4_array_task.sh (sha256 e3225eacd5bea0dcf6bbe11568ae33862b573d29ecbaddf69dd634f3110d19d8, the
# version in force). Every change is marked `L2D-S6 change`. Changes: the label is l2d_s6_<date>; the library is lib_l2d_form3 and the plug-in R/kn_l2d_s6_plugins_Ver2.R; the gate of stage 6 is checked before the Rscript call (the library's   # L2D-S6 fix1
# build constant for every table; for the pilot table also log/gate_l2d_s6_checks.txt: PASS, the build, the label); KN_SUPERSEDE is refused (G3: hpc/env.sh passes it into the container, the runner honours it); KN_L2D_S6_GATE_ONLY (the gate
# test mode) is refused under Slurm. The method (karst), the kind (fit), the output and node roots and the retry rule stay: the task number = SLURM_ARRAY_TASK_ID + KN_ARRAY_OFFSET; no retry for the exit codes that are not a container start
# (3 input missing, 4 out of memory in R, 5 guard refusal).
# Environment (hpc/l2d_s6_submit_Ver4.sh, --export=ALL): KN_TABLE KN_ARRAY_OFFSET KN_MEM_TIER KN_FINAL_MEMORY KN_SUPERSEDE (empty) KN_CODE_HASH KN_L2D_LABEL KN_L2D_NODES KN_L2D_S6_GATE_ONLY (empty)   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
#   what the runner gets (APPTAINERENV_*): KN_RUN2_KIND=fit, KN_RUN2_METHOD=karst, KN_RUN2_PLUGINS=R/kn_l2d_s6_plugins_Ver2.R, KN_RUN2_OUT=<KN_DIR>/results_hpc/l2d/<label>,   # L2D-S6 fix1
#   KN_RUN2_NODES=<stage 2's node folder>, KN_RUN2_REQUIRE_NODES=1, R_LIBS=<KN_DIR>/lib_l2d_form3. The data-set folder stays at its stage-2 value (KN_OUT/datasets).
# The fits are written under results_hpc/l2d/<label>/fits/karst/<rate_id>/, never under the stage-2 folder.
# L2D-S6 change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-S6 change (begin; the gate check and the gate-only mode; replaces the stage-4 gate block)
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
# L2D-S6 change (end)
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
: "${KN_TABLE:?}" "${KN_L2D_LABEL:?}" "${KN_L2D_NODES:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
[[ "${KN_L2D_LABEL}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_s6_<date>" >&2; exit 1; }   # L2D-S6 change
# L2D-S6 change (begin; KN_SUPERSEDE refused (G3))
# G3: a stage-6 label is never overwritten; hpc/env.sh would pass KN_SUPERSEDE into the container and the runner would honour it
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-6 label is never overwritten)" >&2; exit 1; }
# L2D-S6 change (end)
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
# no test switch can reach the container (audit remark 15): KN_L2D_TEST would waive the library-folder rule of the plug-in
unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
out_root="${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}"
lib="${KN_DIR}/lib_l2d_form3"   # L2D-S6 change
[[ -d "${lib}/karst" ]] || { echo "refused: ${lib}/karst is missing (hpc/l2d_s6_build_Ver2.sh)" >&2; exit 1; }   # L2D-S6 change   # L2D-S6 fix1
# the output root is under results_hpc/l2d/ by construction (the label is checked above); the stage-2 folder is never named here
case "${out_root}" in "${KN_DIR}/results_hpc/l2d/"*) ;; *) echo "refused: the output root ${out_root} is not under results_hpc/l2d/" >&2; exit 1 ;; esac
# the settings of every L2d fit array, passed into the container (kn_rscript runs with --cleanenv; APPTAINERENV_* is passed through)
# L2D-S6 fix1: the next line names a Ver2 file
# L2D-S6 change (S1: the next line differs from the original)
export APPTAINERENV_KN_RUN2_KIND="fit" APPTAINERENV_KN_RUN2_METHOD="karst" APPTAINERENV_KN_RUN2_PLUGINS="R/kn_l2d_s6_plugins_Ver2.R" APPTAINERENV_KN_RUN2_OUT="${out_root}" \
       APPTAINERENV_KN_RUN2_NODES="${KN_L2D_NODES}" APPTAINERENV_KN_RUN2_REQUIRE_NODES="1" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" \
       APPTAINERENV_R_LIBS="${lib}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}"
# L2D-S6 change (begin; the gate check before the Rscript call)
# the gate of stage 6 in every task, before the Rscript call: the library constant for every table, the checks gate for the pilot table
l2d_s6_gate_check "${kn_hpc}" "${KN_L2D_LABEL}" "$(basename "${KN_TABLE}")" || { echo "refused: the gate of stage 6 does not hold (design/D2d_U3U4_r2.md 12; stage-4 note 3.1)" >&2; exit 1; }
case "$(basename "${KN_TABLE}")" in tasks_l2d_s6_check.tsv|tasks_l2d_s6_modes.tsv|tasks_l2d_s6_pilot.tsv) ;; *) echo "refused: $(basename "${KN_TABLE}") is not a fit table of stage 6 (the export table is run by hpc/l2d_s6_job_Ver4.sh)" >&2; exit 1 ;; esac   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
# L2D-S6 change (end)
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
