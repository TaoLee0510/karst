#!/usr/bin/env bash
# L2D_C.F3 (begin; replaces lines 2-15 of the original; header)
# hpc/l2d_cpl_fc_array_task.sh -- one task of a forecast-side array of stage C of line L2d (step C.F3; design/D2d_COUPLING_FC_r4.md (sha256 729bae6a1673bcb300721c178d30c513ff9a2138d58ac6e8a445994955907ac2) 6, 7).
# A MARKED COPY of hpc/l2d_s6_fc_array_task_Ver5.sh (stage 6's, sha256 e2efb4e7c97ce257009cda17b924478c2da32af1ed4aa78b60e0d42b53b76672, the version in code_set_s6_v6.txt). Every change is marked `L2D_C.F3`; every other line is the original's.
# Changes: the label is l2d_cpl_<date> and the label folder is <KN_DIR>/results_hpc/l2d/<label> (KN_L2D_CPL_OUT, written; nothing is written below run2/, which stays package E's, read only); the script is chosen by KN_L2D_FC_STEP (forecast:
# R/kn_l2d_cpl_fc_task.R TABLE TASK; units: R/kn_l2d_cpl_fc_units.R TABLE TASK); the gate of stage C (note 6: the protocol file, the build hashes, the gate files) is checked before the Rscript call; KN_SUPERSEDE is refused; KN_L2D_CPLFC_GATE_ONLY
# (the gate test mode) is refused under Slurm; a stage library (lib_l2d_*) on the library path is refused and a forecast task needs the pinned engine library lib_alfak_dev_f93b2d2 on it; a reference task (ref_true_landscape, ref_neutral) runs
# with the PATCHED simulators of stage C: RVSIM_LIB is lib_l2d_cpl_rvsim and KN_CPL_CODE is lib_l2d_cpl_code (never R_LIBS); the failure list is <label folder>/failed/l2d_cpl_fc_final_memory_failed.tsv.
# Environment (hpc/l2d_cpl_fc_submit.sh, --export=ALL): KN_TABLE KN_ARRAY_OFFSET KN_L2D_FC_STEP KN_L2D_CPL_OUT KN_L2D_LABEL KN_RUN2_KIND KN_RUN2_METHOD KN_RUN2_PLUGINS KN_MEM_TIER KN_FINAL_MEMORY KN_SUPERSEDE (empty)
#   KN_CODE_HASH KN_L2D_CPLFC_GATE_ONLY (empty) [KN_RUN2_LIBS KN_BIND_RO KN_EXTRA_ALLOWED]
# L2D_C.F3 (end)
# L2D_C.F4_fix (begin; header of the fix round)
# hpc/l2d_cpl_fc_array_task_Ver3.sh: the fix round of step L2D_C.F4_fix on hpc/l2d_cpl_fc_array_task.sh (the first version stays). Changed: the same gate text as hpc/l2d_cpl_fc_submit_Ver3.sh (the fixed list of the protocol file, the U4 and fits gate files   # L2D_C.F4_fix2
# in stage C's own form: audit 3, 5); the Ver2 R scripts; KN_L2D_CHECK_SUB (the folder fc_check/<sub> of a rerun of a check row; audit 7d) reaches the container.
# L2D_C.F4_fix (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D_C.F3 (begin; replaces lines 18-60 of the original; the gate of stage C)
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
    l2d_cpl_fc_gate_check "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" "${KN_L2D_LABEL:-}" "$(basename "${KN_TABLE:-none}")" "$(IFS=: read -r -a go_l <<< "${KN_RUN2_LIBS:-}"; for go_x in ${go_l[@]+"${go_l[@]}"}; do [[ "$(basename "${go_x}")" == lib_alfak_dev_f93b2d2 ]] && echo "${go_x}"; done | head -1)"; exit $?
  fi
fi
# L2D_C.F3 (end)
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
: "${KN_TABLE:?}" "${KN_RUN2_KIND:?}" "${KN_L2D_LABEL:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"   # L2D-FC change
[[ "${KN_L2D_LABEL}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_cpl_<date>" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
# L2D-FC fix1 (remark 13): the engine test switch of package E can never reach a task
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP   # L2D-FC fix1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-FC change (begin; the label folder, KN_SUPERSEDE refused (G3), the gate before the Rscript call, no stage library)
: "${KN_L2D_CPL_OUT:?}"   # L2D-S6 change   # L2D_C.F3
l2d_realpath() { (cd "$1" 2>/dev/null && pwd -P) || echo "$1"; }   # L2D-S6 fix1 (macOS: /var is a link to /private/var): paths of a guard are compared as physical paths
[[ "$(l2d_realpath "${KN_L2D_CPL_OUT}")" == "$(l2d_realpath "${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}")" ]] || { echo "refused: KN_L2D_CPL_OUT is not ${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}" >&2; exit 1; }   # L2D-S6 change   # L2D-S6 fix1   # L2D_C.F3
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-C label is never overwritten)" >&2; exit 1; }   # L2D-S6 change   # L2D_C.F3
[[ "${KN_RUN2_LIBS:-}" != *lib_l2d* ]] || { echo "refused: a stage library (lib_l2d_*) is on the library path of a forecast task (N 8.2)" >&2; exit 1; }
# L2D_C.F3 (begin; replaces lines 89-96 of the original; the gate before the Rscript call)
# L2D_C.F3: the pinned engine library is found first; the gate of stage C is checked before the Rscript call, and the pinned engine library must be on the library path of a forecast task
engine_lib=""; IFS=: read -r -a libs_a <<< "${KN_RUN2_LIBS:-}"
for l in ${libs_a[@]+"${libs_a[@]}"}; do if [[ "$(basename "${l}")" == lib_alfak_dev_f93b2d2 ]]; then engine_lib="${l}"; fi; done
if [[ "${KN_L2D_FC_STEP:-}" == forecast ]]; then [[ -n "${engine_lib}" ]] || { echo "refused: a forecast task uses the pinned engine library lib_alfak_dev_f93b2d2: it is not on KN_RUN2_LIBS" >&2; exit 1; }; fi
l2d_cpl_fc_gate_check "${kn_hpc}" "${KN_L2D_LABEL}" "$(basename "${KN_TABLE}")" "${engine_lib}" || { echo "refused: the forecast gate of stage C does not hold (design/D2d_COUPLING_FC_r4.md 6)" >&2; exit 1; }
# L2D_C.F3 (end)
# L2D-FC change (end)
case "${KN_L2D_FC_STEP:-}" in   # L2D-FC change
  forecast) script=R/kn_l2d_cpl_fc_task_Ver3.R; : "${KN_RUN2_METHOD:?}" "${KN_RUN2_PLUGINS:?}" ;;   # L2D_C.F4_fix: the Ver2 script   # L2D_C.F4_fix2
             # L2D_C.F4_fix: KN_RUN2_PLUGINS must be R/kn_l2d_cpl_fc_plugins_Ver3.R (the task script refuses another)   # L2D_C.F4_fix2
  units) script=R/kn_l2d_cpl_fc_units_Ver3.R   # L2D_C.F4_fix: the Ver2 script   # L2D-FC fix S-4c: the Ver3 unit step; it needs the unit-folder tag, which reaches the container as APPTAINERENV_KN_L2D_UNITS_TAG   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix   # L2D_C.F3   # L2D_C.F4_fix2
         [[ "${KN_L2D_UNITS_TAG:-}" =~ ^u[0-9]+$ ]] || { echo "refused: KN_L2D_UNITS_TAG must be u followed by digits for STEP units (the unit-folder tag, e.g. u3)" >&2; exit 1; }   # L2D-FC fix S-4c
         export APPTAINERENV_KN_L2D_UNITS_TAG="${KN_L2D_UNITS_TAG}" ;;   # L2D-FC fix S-4c
  *) echo "unknown KN_L2D_FC_STEP ${KN_L2D_FC_STEP:-}" >&2; exit 2 ;;   # L2D-FC change
esac
# L2D_C.F3 (begin; inserted before line 105 of the original; the patched simulators for a reference)
# L2D_C.F3: a reference task runs with the PATCHED simulators of stage C (the library as RVSIM_LIB, the code as KN_CPL_CODE); no other task has them
if [[ "${KN_RUN2_METHOD:-}" == ref_true_landscape || "${KN_RUN2_METHOD:-}" == ref_neutral ]]; then
  for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim; do [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing (the patched simulators of stage C)" >&2; exit 1; }; done
  KN_LIB="${KN_DIR}/lib_l2d_cpl_rvsim"                  # kn_rscript passes it as RVSIM_LIB
  export APPTAINERENV_KN_CPL_CODE="${KN_DIR}/lib_l2d_cpl_code"
fi
# L2D_C.F3 (end)
# the stage-2 settings, passed into the container (kn_rscript runs with --cleanenv; APPTAINERENV_* is passed through)
# L2D_C.F3 (begin; a changed command of several lines)
export APPTAINERENV_KN_RUN2_KIND="${KN_RUN2_KIND}" APPTAINERENV_KN_RUN2_METHOD="${KN_RUN2_METHOD:-}" APPTAINERENV_KN_RUN2_PLUGINS="${KN_RUN2_PLUGINS:-}" \
       APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" APPTAINERENV_KN_RUN2_REQUIRE_NODES="${KN_RUN2_REQUIRE_NODES:-}" \
       APPTAINERENV_R_LIBS="${KN_RUN2_LIBS:-}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}" \
       APPTAINERENV_KN_L2D_CPL_OUT="${KN_L2D_CPL_OUT}" APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2" APPTAINERENV_KN_L2D_CHECK_SUB="${KN_L2D_CHECK_SUB:-}"   # L2D-FC change   # L2D-S6 change   # L2D_C.F4_fix: the check folder (audit 7d)
# L2D_C.F3 (end)
SECONDS=0
for attempt in 1 2; do
  status=0
  kn_rscript "${script}" "${KN_TABLE}" "${task}" || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac              # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
if [[ "${KN_FINAL_MEMORY:-}" == 1 ]]; then
  mkdir -p "${KN_L2D_CPL_OUT}/failed"           # L2D-FC change: the final-failure list lies under the label folder   # L2D-S6 change   # L2D_C.F3
  printf '%s\t%s\t%s\texit %d\tmem %s\n' "$(date --iso-8601=seconds)" "${KN_TABLE}" "${task}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${KN_L2D_CPL_OUT}/failed/l2d_cpl_fc_final_memory_failed.tsv"   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
fi
exit "${status}"
