#!/usr/bin/env bash
# l2d_s6_fc_array_task_Ver5.sh, step 6.13fix (L2D_6.13fix, 2026-12-20): Ver5 of l2d_s6_fc_array_task_Ver4.sh (unchanged); the names of the R scripts that follow the fix of the unit step for data sets planned in one arm only (kn_l2d_s6_fc_units_Ver4.R, kn_l2d_s6_fc_score_Ver4.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D_6.13fix`. L2D_6.13fix
# l2d_s6_fc_array_task_Ver4.sh, step 6.12fix (L2D_6.4, 2026-12-20): Ver4 of l2d_s6_fc_array_task_Ver3.sh (unchanged); the names of the R scripts of defects 1 and 2 (kn_l2d_s6_export_Ver3.R, kn_l2d_s6_fc_units_Ver3.R, kn_l2d_s6_fc_score_Ver3.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D-S6 fix3`. L2D-S6 fix3
# Ver3 of l2d_s6_fc_array_task_Ver2.sh (sha256 d4a8ea6e71a32ba310ee6a2953d70b6875089380ff70167e016c6f13319b9d1b), step 6.6b (L2D_6.6b, 2026-12-20): the build constant of G1 filled in with the 64 digits of build_sha256 of lib_l2d_form3 (c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938, from results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv, sha256 9d282e8ec3f4b8f204386c62ae620784ef97ea91f0202a2da71a9976224c4a4b, job 25565512); every reference to another stage-6 file names that file's latest version; no other change.   # L2D-S6 build constant filled   # L2D-S6 names
# Ver2 of hpc/l2d_s6_fc_array_task.sh: the fix round of L2D_6.4 after audit 6.5 (log/L2D_6.5.md, briefs/L2D_6.5_fixB.md); hpc/l2d_s6_fc_array_task.sh is unchanged. Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: S5 (the same gate function text as the Ver2 submit script); the check of KN_L2D_S6_OUT compares physical paths (the audit's test failure on macOS); the names of the Ver2 files.   # L2D-S6 fix1
# L2D-S6 change (begin; replaces lines 2-10 of the original: the header)
# hpc/l2d_s6_fc_array_task_Ver5.sh -- one task of a forecast-side array of stage 6 of line L2d (step 6.4, code B; design/D2d_U3U4_r2.md (sha256 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) 15.2, 15.3). A MARKED COPY of hpc/l2d_fc_array_task_Ver3.sh (stage 4's, sha256   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
# da74ea01167da7156ae7946b0086b0c6265ab53760dbee11818428fed0de2104, the version in force). Every change is marked `L2D-S6 change`; every other line is the original's. Changes: the label is l2d_s6_<date> and the label folder is
# <KN_DIR>/results_hpc/l2d/<label> (KN_L2D_S6_OUT, written; nothing is written below run2/, which stays package E's, read only); the script is chosen by KN_L2D_FC_STEP (forecast: R/kn_l2d_s6_fc_task.R TABLE TASK; units:
# R/kn_l2d_s6_fc_units_Ver4.R TABLE TASK); the forecast gate of stage 6 is checked before the Rscript call (the library constant of G1 for every table; log/gate_l2d_s6_fc.txt for the tables fc and u0; the checks and export gates for the   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
# table xb); KN_SUPERSEDE is refused (hpc/env.sh passes it into the container and the runner honours it); KN_L2D_S6_GATE_ONLY (the gate test mode) is refused under Slurm; a stage library (lib_l2d_*) on the library path is refused and
# a forecast task needs the pinned engine library lib_alfak_dev_f93b2d2 on it (U 15.2); the failure list is <label folder>/failed/l2d_s6_fc_final_memory_failed.tsv.
# Environment (hpc/l2d_s6_fc_submit_Ver5.sh, --export=ALL): KN_TABLE KN_ARRAY_OFFSET KN_L2D_FC_STEP KN_L2D_S6_OUT KN_L2D_LABEL KN_RUN2_KIND KN_RUN2_METHOD KN_RUN2_PLUGINS KN_MEM_TIER KN_FINAL_MEMORY KN_SUPERSEDE (empty)   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
#   KN_CODE_HASH KN_L2D_S6_GATE_ONLY (empty) [KN_RUN2_LIBS KN_BIND_RO KN_EXTRA_ALLOWED]
# L2D-S6 change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-S6 change (begin; replaces lines 13-44 of the original: the forecast gate of stage 6 and the gate-only mode)

# The forecast gate of stage 6 (design/D2d_U3U4_r2.md 15.2, 15.3; the gate function of code A, hpc/l2d_s6_submit_Ver4.sh, with the forecast kinds): the same text in hpc/l2d_s6_fc_submit_Ver5.sh and hpc/l2d_s6_fc_array_task_Ver5.sh (the audit compares the two texts).   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
#   l2d_s6_fc_gate_check STUDY_FOLDER LABEL TABLE_FILE_NAME   returns 0 when the gate holds, else prints `refused: ...` to stderr and returns 1.
# The kind of the table is its file name (tasks_l2d_s6_fc_<repro|probe|xbprobe|units|fc|u0|xb>.tsv); the table is never read; any other name is refused. The gate files are always <study folder>/log/...; no environment variable names another file.
# <B> is computed here from the four files of lib_l2d_form3 at every call (never taken from the caller): the sha256 of the four lines `<sha256>  <path>` sorted by path in the C locale. Every kind: <B> equals the constant of G1 (until the main
# session has filled it in, every check refuses). Kinds fc and u0: log/gate_l2d_s6_fc.txt has at least three lines, line 1 (trimmed) is PASS, line 2 is build_sha256=<B>, line 3 is label=<LABEL>. Kind xb: log/gate_l2d_s6_fc.txt, log/gate_l2d_s6_checks.txt and   # L2D-S6 fix1
# log/gate_l2d_s6_xb.txt, each so. The kinds repro, probe, xbprobe and units need no gate beyond G1 (the first three are the checks the gates wait for, and a unit task runs no engine).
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
l2d_s6_fc_gate_check() {
  local study="$1" label="$2" table="$3" lib kind b f
  [[ "${label}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${label} is not l2d_s6_<date>" >&2; return 1; }
  case "${table}" in
    tasks_l2d_s6_fc_repro.tsv) kind=repro ;; tasks_l2d_s6_fc_probe.tsv) kind=probe ;; tasks_l2d_s6_fc_xbprobe.tsv) kind=xbprobe ;; tasks_l2d_s6_fc_units.tsv) kind=units ;;
    tasks_l2d_s6_fc_fc.tsv) kind=fc ;; tasks_l2d_s6_fc_u0.tsv) kind=u0 ;; tasks_l2d_s6_fc_xb.tsv) kind=xb ;;
    *) echo "refused: the table ${table} is not one of tasks_l2d_s6_fc_repro.tsv, tasks_l2d_s6_fc_probe.tsv, tasks_l2d_s6_fc_xbprobe.tsv, tasks_l2d_s6_fc_units.tsv, tasks_l2d_s6_fc_fc.tsv, tasks_l2d_s6_fc_u0.tsv, tasks_l2d_s6_fc_xb.tsv" >&2; return 1 ;;
  esac
  lib="${study}/lib_l2d_form3/karst"
  for f in DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so; do [[ -f "${lib}/${f}" ]] || { echo "refused: the library file ${lib}/${f} is missing" >&2; return 1; }; done
  b="$(cd "${lib}" && l2d_s6_sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | l2d_s6_sha | awk '{ print $1 }')"
  [[ "${#l2d_s6_build_const}" -eq 64 && "${b}" == "${l2d_s6_build_const}" ]] || { echo "refused: the build hash of lib_l2d_form3 (${b}) is not the constant of G1 (or the constant is not filled in)" >&2; return 1; }
  if [[ "${kind}" == fc || "${kind}" == u0 || "${kind}" == xb ]]; then l2d_s6_gate_file "${study}/log/gate_l2d_s6_fc.txt" "${b}" "${label}" || return 1; fi   # L2D-S6 fix1
  if [[ "${kind}" == xb ]]; then l2d_s6_gate_file "${study}/log/gate_l2d_s6_checks.txt" "${b}" "${label}" || return 1; l2d_s6_gate_file "${study}/log/gate_l2d_s6_xb.txt" "${b}" "${label}" || return 1; fi
  return 0
}

# The gate-only mode (3.1): the test runs only the gate function and exits with its status, before hpc/env.sh is sourced. It can only make this script stop earlier; under Slurm it is refused.
if [[ -n "${KN_L2D_S6_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_S6_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_S6_GATE_ONLY}" == 1 ]]; then
    l2d_s6_fc_gate_check "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" "${KN_L2D_LABEL:-}" "$(basename "${KN_TABLE:-none}")"; exit $?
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
: "${KN_TABLE:?}" "${KN_RUN2_KIND:?}" "${KN_L2D_LABEL:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"   # L2D-FC change
[[ "${KN_L2D_LABEL}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_s6_<date>" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
# L2D-FC fix1 (remark 13): the engine test switch of package E can never reach a task
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP   # L2D-FC fix1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-FC change (begin; the label folder, KN_SUPERSEDE refused (G3), the gate before the Rscript call, no stage library)
: "${KN_L2D_S6_OUT:?}"   # L2D-S6 change
l2d_realpath() { (cd "$1" 2>/dev/null && pwd -P) || echo "$1"; }   # L2D-S6 fix1 (macOS: /var is a link to /private/var): paths of a guard are compared as physical paths
[[ "$(l2d_realpath "${KN_L2D_S6_OUT}")" == "$(l2d_realpath "${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}")" ]] || { echo "refused: KN_L2D_S6_OUT is not ${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}" >&2; exit 1; }   # L2D-S6 change   # L2D-S6 fix1
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-6 label is never overwritten)" >&2; exit 1; }   # L2D-S6 change
[[ "${KN_RUN2_LIBS:-}" != *lib_l2d* ]] || { echo "refused: a stage library (lib_l2d_*) is on the library path of a forecast task (N 8.2)" >&2; exit 1; }
# L2D-S6 change (begin; U 15.2): the gate of stage 6 before the Rscript call, and the pinned engine library on the library path of a forecast task
l2d_s6_fc_gate_check "${kn_hpc}" "${KN_L2D_LABEL}" "$(basename "${KN_TABLE}")" || { echo "refused: the forecast gate of stage 6 does not hold (design/D2d_U3U4_r2.md 15.2, 15.3)" >&2; exit 1; }
if [[ "${KN_L2D_FC_STEP:-}" == forecast ]]; then
  pinned=0; IFS=: read -r -a libs_a <<< "${KN_RUN2_LIBS:-}"
  for l in ${libs_a[@]+"${libs_a[@]}"}; do if [[ "$(basename "${l}")" == lib_alfak_dev_f93b2d2 ]]; then pinned=1; fi; done
  [[ ${pinned} == 1 ]] || { echo "refused: a forecast task uses the pinned engine library lib_alfak_dev_f93b2d2 (U 15.2): it is not on KN_RUN2_LIBS" >&2; exit 1; }
fi
# L2D-S6 change (end)
# L2D-FC change (end)
case "${KN_L2D_FC_STEP:-}" in   # L2D-FC change
  forecast) script=R/kn_l2d_s6_fc_task.R; : "${KN_RUN2_METHOD:?}" "${KN_RUN2_PLUGINS:?}" ;;   # L2D-FC change   # L2D-S6 change
  units) script=R/kn_l2d_s6_fc_units_Ver4.R   # L2D-FC fix S-4c: the Ver3 unit step; it needs the unit-folder tag, which reaches the container as APPTAINERENV_KN_L2D_UNITS_TAG   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
         [[ "${KN_L2D_UNITS_TAG:-}" =~ ^u[0-9]+$ ]] || { echo "refused: KN_L2D_UNITS_TAG must be u followed by digits for STEP units (the unit-folder tag, e.g. u3)" >&2; exit 1; }   # L2D-FC fix S-4c
         export APPTAINERENV_KN_L2D_UNITS_TAG="${KN_L2D_UNITS_TAG}" ;;   # L2D-FC fix S-4c
  *) echo "unknown KN_L2D_FC_STEP ${KN_L2D_FC_STEP:-}" >&2; exit 2 ;;   # L2D-FC change
esac
# the stage-2 settings, passed into the container (kn_rscript runs with --cleanenv; APPTAINERENV_* is passed through)
export APPTAINERENV_KN_RUN2_KIND="${KN_RUN2_KIND}" APPTAINERENV_KN_RUN2_METHOD="${KN_RUN2_METHOD:-}" APPTAINERENV_KN_RUN2_PLUGINS="${KN_RUN2_PLUGINS:-}" \
       APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" APPTAINERENV_KN_RUN2_REQUIRE_NODES="${KN_RUN2_REQUIRE_NODES:-}" \
       APPTAINERENV_R_LIBS="${KN_RUN2_LIBS:-}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}" \
       APPTAINERENV_KN_L2D_S6_OUT="${KN_L2D_S6_OUT}" APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"   # L2D-FC change   # L2D-S6 change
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
  mkdir -p "${KN_L2D_S6_OUT}/failed"           # L2D-FC change: the final-failure list lies under the label folder   # L2D-S6 change
  printf '%s\t%s\t%s\texit %d\tmem %s\n' "$(date --iso-8601=seconds)" "${KN_TABLE}" "${task}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${KN_L2D_S6_OUT}/failed/l2d_s6_fc_final_memory_failed.tsv"   # L2D-FC change   # L2D-S6 change
fi
exit "${status}"
