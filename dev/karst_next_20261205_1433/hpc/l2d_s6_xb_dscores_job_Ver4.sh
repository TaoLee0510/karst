#!/usr/bin/env bash
# l2d_s6_xb_dscores_job_Ver4.sh, step 6.12fix (L2D_6.4, 2026-12-20): Ver4 of l2d_s6_xb_dscores_job_Ver3.sh (unchanged); the names of the R scripts of defects 1 and 2 (kn_l2d_s6_export_Ver3.R, kn_l2d_s6_fc_units_Ver3.R, kn_l2d_s6_fc_score_Ver3.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D-S6 fix3`. L2D-S6 fix3
# Ver3 of l2d_s6_xb_dscores_job_Ver2.sh, step 6.6c (L2D_6.4, 2026-12-20): the launcher is R/kn_l2d_s6_xb_dscores_Ver2.R (the fix of its --out check) and the two scripts name each other by their Ver3 names; nothing else is changed. L2D-S6 fix2
# Ver2 of l2d_s6_xb_dscores_job.sh (sha256 25fa0faf207c425331ea83312234ea9e0001035f92b368bac57a7cf37f709765), step 6.6b (L2D_6.6b, 2026-12-20): the build constant of G1 filled in with the 64 digits of build_sha256 of lib_l2d_form3 (c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938, from results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv, sha256 9d282e8ec3f4b8f204386c62ae620784ef97ea91f0202a2da71a9976224c4a4b, job 25565512); every reference to another stage-6 file names that file's latest version; no other change.   # L2D-S6 build constant filled   # L2D-S6 names
# hpc/l2d_s6_xb_dscores_job_Ver4.sh -- one compute-node task of the run of package D's scores of the `-xb` records (stage 6 of line L2d, the fix round of step 6.4 after audit 6.5, M2; design/D2d_U3U4_r2.md (sha256 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) 15.3).   # L2D-S6 names L2D-S6 fix2   # L2D-S6 fix3
# A NEW script (no copy): it runs R/kn_l2d_s6_xb_dscores_Ver2.R, the launcher that sources code A's scorer unchanged and switches it to the `-xb` variants. Submitted by hpc/l2d_s6_xb_dscores_submit_Ver4.sh (not by hand; never   # L2D-S6 names L2D-S6 fix2   # L2D-S6 fix3
# run on a login node: HPC login-node rule of 2026-12-13). Environment (--export=ALL): KN_L2D_XB_JOB (units: one array task per part, --part = SLURM_ARRAY_TASK_ID; collect: one job), KN_L2D_LABEL (l2d_s6_<date>),
# KN_L2D_ARGS (the launcher's arguments after the mode, space-separated, checked by the submitter and again here), KN_SUPERSEDE (refused), KN_L2D_S6_GATE_ONLY (refused under Slurm).
# The study library lib_l2d_form3 is first in R_LIBS (the records are read with their fit states, as code A's score jobs read them). Outputs: results_hpc/l2d/<label>/xb_dscores/ only. The gate is the one of the xb forecasts
# (the table tasks_l2d_s6_fc_xb.tsv): the library constant of G1, and log/gate_l2d_s6_fc.txt, log/gate_l2d_s6_checks.txt and log/gate_l2d_s6_xb.txt, each PASS for the build and the label.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# The forecast gate of stage 6 (design/D2d_U3U4_r2.md 15.2, 15.3; the gate function of code A, hpc/l2d_s6_submit_Ver4.sh, with the forecast kinds): the same text in hpc/l2d_s6_fc_submit_Ver4.sh and hpc/l2d_s6_fc_array_task_Ver4.sh (the audit compares the two texts).   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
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

# The gate-only mode: the test runs only the gate function and exits with its status, before hpc/env.sh is sourced. It can only make this script stop earlier; under Slurm it is refused.
if [[ -n "${KN_L2D_S6_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_S6_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_S6_GATE_ONLY}" == 1 ]]; then
    l2d_s6_fc_gate_check "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" "${KN_L2D_LABEL:-}" tasks_l2d_s6_fc_xb.tsv; exit $?
  fi
fi
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-6 label is never overwritten)" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L2D_XB_JOB:?}"; : "${KN_L2D_LABEL:?}"; KN_L2D_ARGS="${KN_L2D_ARGS:-}"
[[ "${KN_L2D_LABEL}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_s6_<date>" >&2; exit 1; }
re_args='^[A-Za-z0-9_./,+ -]*$'
[[ "${KN_L2D_ARGS}" =~ ${re_args} ]] || { echo "refused: KN_L2D_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
extra=(); read -r -a extra <<< "${KN_L2D_ARGS}"
for x in ${extra[@]+"${extra[@]}"}; do [[ "${x}" != /* && "${x}" != *..* && "${x}" != --supersede && "${x}" != --force && "${x}" != --out && "${x}" != --part && "${x}" != --l2d-root ]] || { echo "refused: ${x} is not for KN_L2D_ARGS (relative paths only; the root, the folder and the part are fixed by this script)" >&2; exit 1; }; done
unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
l2d_s6_fc_gate_check "${kn_hpc}" "${KN_L2D_LABEL}" tasks_l2d_s6_fc_xb.tsv || { echo "refused: the gate of the xb forecasts does not hold (design/D2d_U3U4_r2.md 15.3)" >&2; exit 1; }
root="results_hpc/l2d/${KN_L2D_LABEL}"; out="${root}/xb_dscores"; mkdir -p "${out}"
export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_form3"
case "${KN_L2D_XB_JOB}" in
  units) t="${SLURM_ARRAY_TASK_ID:?an array task}"; [[ "${t}" =~ ^[0-9]+$ ]] || { echo "refused: array task ${t}" >&2; exit 1; }
         args=(units ${extra[@]+"${extra[@]}"} --l2d-root "${root}" --out "${out}" --part "${t}") ;;
  collect) args=(collect ${extra[@]+"${extra[@]}"} --l2d-root "${root}" --out "${out}") ;;
  *) echo "refused: KN_L2D_XB_JOB ${KN_L2D_XB_JOB}" >&2; exit 1 ;;
esac
echo "l2d xb dscores job ${SLURM_JOB_ID:-local} (${KN_L2D_XB_JOB}${SLURM_ARRAY_TASK_ID:+, task ${SLURM_ARRAY_TASK_ID}}): R/kn_l2d_s6_xb_dscores_Ver2.R ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"   # L2D-S6 fix2
st=0; kn_rscript R/kn_l2d_s6_xb_dscores_Ver2.R "${args[@]}" || st=$?   # L2D-S6 fix2
echo "l2d xb dscores job: exit ${st}"
exit "${st}"
