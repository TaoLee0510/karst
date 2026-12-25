#!/usr/bin/env bash
# L2D-S4 change (begin; the header)
# One task of a stage-4 L2d fit array (stage 4 of line L2d; design/D2d_STAGE4_r2.md 3.1, 3.2). Marked copy of hpc/l2d_form_array_task_Ver2.sh (not edited); changes: the label is l2d_s4_<date>, the gate of 3.1 is
# checked before the Rscript call, KN_SUPERSEDE is refused (G3: hpc/env.sh passes it into the container, the runner honours it), KN_L2D_S4_GATE_ONLY (the gate test mode) is refused under Slurm.
# The plug-in file, method, kind, library, node folder, output root rule and retry rule stay: the plug-in file, the method (karst), the kind (fit), the library (lib_l2d_form) and the output and node roots are fixed
# here, not taken from the caller; the task number = SLURM_ARRAY_TASK_ID + KN_ARRAY_OFFSET; no retry for the exit codes that are not a container start (3 input missing, 4 out of memory in R, 5 guard refusal).
# Environment (hpc/l2d_s4_submit.sh, --export=ALL): KN_TABLE KN_ARRAY_OFFSET KN_MEM_TIER KN_FINAL_MEMORY KN_SUPERSEDE (empty) KN_CODE_HASH KN_L2D_LABEL KN_L2D_NODES KN_L2D_S4_GATE_ONLY (empty)
#   what the runner gets (APPTAINERENV_*): KN_RUN2_KIND=fit, KN_RUN2_METHOD=karst, KN_RUN2_PLUGINS=R/kn_l2d_form_plugins_Ver2.R, KN_RUN2_OUT=<KN_DIR>/results_hpc/l2d/<label>,
#   KN_RUN2_NODES=<stage 2's node folder>, KN_RUN2_REQUIRE_NODES=1, R_LIBS=<KN_DIR>/lib_l2d_form. The data-set folder stays at its stage-2 value (KN_OUT/datasets).
# The fits are written under results_hpc/l2d/<label>/fits/karst/<rate_id>/, never under the stage-2 folder.
# L2D-S4 change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-S4 change (begin; the gate check and the gate-only mode of 3.1)
# The gate check of stage 4 (design/D2d_STAGE4_r2.md 3.1): the same text in hpc/l2d_s4_submit.sh and hpc/l2d_s4_array_task.sh (the audit compares the two texts).
#   l2d_s4_gate_check STUDY_FOLDER LABEL TABLE_FILE_NAME   returns 0 when the gate holds, else prints `refused: ...` to stderr and returns 1.
# The kind of the table is its file name (tasks_l2d_s4_identity.tsv, tasks_l2d_s4_first.tsv, tasks_l2d_s4_fit.tsv); the table is never read. The gate files are always <study folder>/log/...; no environment variable
# names another file. <B> is computed here from the four files of the library at every call (never taken from the caller): the sha256 of the four lines `<sha256>  <path>` sorted by path in the C locale.
# Part 1: log/gate_l2d_s3_checks.txt has at least two lines, line 1 (trimmed) is PASS, line 2 (trimmed) is build_sha256=<B>, and <B> equals the constant of G1. Part 2 (table fit only):
# log/gate_l2d_s4_start.txt reads PASS for <B> and its line 3 (trimmed) is label=<LABEL>.
l2d_s4_build_const="45c76b1b30e1639b13f38b38d3c89fdbba6b3c9e696990fbcf59c63f73f5a9fe"   # L2D-S4 build constant (G1): the full 64-digit build hash of lib_l2d_form (build_sha256 of results_hpc/l2d/l2d_s3_build/L2D_BUILD.tsv, pasted by the main session)
l2d_s4_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
l2d_s4_line() { awk -v n="$2" 'NR == n { print; exit }' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }
l2d_s4_gate_check() {
  local study="$1" label="$2" table="$3" lib kind b g f
  [[ "${label}" =~ ^l2d_s4_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${label} is not l2d_s4_<date>" >&2; return 1; }
  case "${table}" in
    tasks_l2d_s4_identity.tsv) kind=identity ;; tasks_l2d_s4_first.tsv) kind=first ;; tasks_l2d_s4_fit.tsv) kind=fit ;;
    *) echo "refused: the table ${table} is not one of tasks_l2d_s4_identity.tsv, tasks_l2d_s4_first.tsv, tasks_l2d_s4_fit.tsv" >&2; return 1 ;;
  esac
  lib="${study}/lib_l2d_form/karst"
  for f in DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so; do [[ -f "${lib}/${f}" ]] || { echo "refused: the library file ${lib}/${f} is missing" >&2; return 1; }; done
  b="$(cd "${lib}" && l2d_s4_sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | l2d_s4_sha | awk '{ print $1 }')"
  [[ "${#l2d_s4_build_const}" -eq 64 && "${b}" == "${l2d_s4_build_const}" ]] || { echo "refused: the build hash of lib_l2d_form (${b}) is not the constant of G1 (or the constant is not filled in)" >&2; return 1; }
  g="${study}/log/gate_l2d_s3_checks.txt"
  [[ -f "${g}" && "$(awk 'END { print NR }' "${g}")" -ge 2 ]] || { echo "refused: part 1: ${g} is missing or has fewer than two lines" >&2; return 1; }
  [[ "$(l2d_s4_line "${g}" 1)" == "PASS" ]] || { echo "refused: part 1: line 1 of ${g} is not PASS" >&2; return 1; }
  [[ "$(l2d_s4_line "${g}" 2)" == "build_sha256=${b}" ]] || { echo "refused: part 1: line 2 of ${g} does not name build ${b}" >&2; return 1; }
  if [[ "${kind}" == fit ]]; then
    g="${study}/log/gate_l2d_s4_start.txt"
    [[ -f "${g}" && "$(awk 'END { print NR }' "${g}")" -ge 3 ]] || { echo "refused: part 2: ${g} is missing or has fewer than three lines" >&2; return 1; }
    [[ "$(l2d_s4_line "${g}" 1)" == "PASS" ]] || { echo "refused: part 2: line 1 of ${g} is not PASS" >&2; return 1; }
    [[ "$(l2d_s4_line "${g}" 2)" == "build_sha256=${b}" ]] || { echo "refused: part 2: line 2 of ${g} does not name build ${b}" >&2; return 1; }
    [[ "$(l2d_s4_line "${g}" 3)" == "label=${label}" ]] || { echo "refused: part 2: line 3 of ${g} is not label=${label}" >&2; return 1; }
  fi
  return 0
}

# The gate-only mode (3.1): the test runs only the gate function and exits with its status, before hpc/env.sh is sourced. It can only make this script stop earlier; under Slurm it is refused.
if [[ -n "${KN_L2D_S4_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_S4_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_S4_GATE_ONLY}" == 1 ]]; then
    l2d_s4_gate_check "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" "${KN_L2D_LABEL:-}" "$(basename "${KN_TABLE:-none}")"; exit $?
  fi
fi
# L2D-S4 change (end)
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
[[ "${KN_L2D_LABEL}" =~ ^l2d_s4_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_s4_<date>" >&2; exit 1; }   # L2D-S4 change
# L2D-S4 change (begin; KN_SUPERSEDE refused (G3))
# G3: a stage-4 label is never overwritten; hpc/env.sh would pass KN_SUPERSEDE into the container and the runner would honour it
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-4 label is never overwritten)" >&2; exit 1; }
# L2D-S4 change (end)
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
# no test switch can reach the container (audit remark 15): KN_L2D_TEST would waive the library-folder rule of the plug-in
unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
out_root="${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}"
lib="${KN_DIR}/lib_l2d_form"
[[ -d "${lib}/karst" ]] || { echo "refused: ${lib}/karst is missing (hpc/l2d_form_build_Ver2.sh)" >&2; exit 1; }
# the output root is under results_hpc/l2d/ by construction (the label is checked above); the stage-2 folder is never named here
case "${out_root}" in "${KN_DIR}/results_hpc/l2d/"*) ;; *) echo "refused: the output root ${out_root} is not under results_hpc/l2d/" >&2; exit 1 ;; esac
# the settings of every L2d fit array, passed into the container (kn_rscript runs with --cleanenv; APPTAINERENV_* is passed through)
export APPTAINERENV_KN_RUN2_KIND="fit" APPTAINERENV_KN_RUN2_METHOD="karst" APPTAINERENV_KN_RUN2_PLUGINS="R/kn_l2d_form_plugins_Ver2.R" APPTAINERENV_KN_RUN2_OUT="${out_root}" \
       APPTAINERENV_KN_RUN2_NODES="${KN_L2D_NODES}" APPTAINERENV_KN_RUN2_REQUIRE_NODES="1" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" \
       APPTAINERENV_R_LIBS="${lib}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}"
# L2D-S4 change (begin; the gate check before the Rscript call)
# the gate of stage 4 (3.1) in every task, before the Rscript call: part 1 for every table, part 2 for the fit table
l2d_s4_gate_check "${kn_hpc}" "${KN_L2D_LABEL}" "$(basename "${KN_TABLE}")" || { echo "refused: the gate of stage 4 does not hold (design/D2d_STAGE4_r2.md 3.1)" >&2; exit 1; }
# L2D-S4 change (end)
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
