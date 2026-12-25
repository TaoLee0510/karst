#!/usr/bin/env bash
# The gradient probe of stop S-6b (line L2d, stage 6; brief L2D_6.9a). New file; the stage-6 files are not changed. ONE file, two roles:
#   on a login node (no Slurm job around it)   it is the SUBMITTER: build-constant gate, both static checks, an estimate line in log/L2D_hpc_estimates.md, then sbatch of this same
#                                              file (qos xxlarge, 1 CPU, 16G, 01:00:00, job name kn2_l2d_s6_gradprobe) and one add-hours monitor (qos small, 3 days). It never runs R on the login node
#                                              except the second static check (seconds, one core, as hpc/l2d_s6_job_submit_Ver3.sh does).
#   inside the Slurm job (KN_L2D_GP_TASK=1)    it is the TASK: the gate again, then R/kn_l2d_s6_gradprobe.R in the study container with lib_l2d_form3 first in R_LIBS.
# Usage on the HPC (a login shell; nothing is run by hand on a compute node):
#   ssh red.moffitt.org 'bash -lc "cd /share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433 && bash hpc/l2d_s6_gradprobe_job.sh --label l2d_s6_20261220"'
#   options: --label l2d_s6_<date> (required), --dry-run (everything but the sbatch calls), -- ARGS (relative paths, characters [A-Za-z0-9_./,+ -] only; for R/kn_l2d_s6_gradprobe.R, for example
#            `--reps 9` or `--fit ID --point start --params 2,3`; --l2d-root and --out are fixed here). Without ARGS the three fits of stop S-6b are probed (R/kn_l2d_s6_gradprobe.R header).
# Reads the stored records under results_hpc/l2d/<label>/fits/karst/ through the split guard (inside R). Writes l2d_s6_gradprobe.tsv and l2d_s6_gradprobe_summary.txt to
# results_hpc/l2d/<label>/tables/ (never overwritten). Slurm output: log/L2d_s6/slurm/. The estimate: 1 task, 16G, at most 1 CPU hour (limit 01:00:00); expected a few minutes (about 100 evaluations of an inner
# optimisation per parameter and point). After the job the runner records sacct (CPU hours, wall time, failures).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# The gate check of stage 6 (design/D2d_U3U4_r2.md 12 and 15.3; stage-4 note 3.1): the same text as in hpc/l2d_s6_job_Ver3.sh and hpc/l2d_s6_job_submit_Ver3.sh, here for the table kind `check` (the build constant only).
#   l2d_s6_gate_check STUDY_FOLDER LABEL TABLE_FILE_NAME   returns 0 when the gate holds, else prints `refused: ...` to stderr and returns 1.
l2d_s6_build_const="c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938"   # L2D-S6 build constant (G1): the full 64-digit build hash of lib_l2d_form3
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
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-6 label is never overwritten)" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
re_args='^[A-Za-z0-9_./,+ -]*$'

# ---- the task (inside the Slurm job) ------------------------------------------------------------------------------------------------------------
if [[ -n "${SLURM_JOB_ID:-}" && "${KN_L2D_GP_TASK:-}" == 1 ]]; then
  : "${KN_L2D_LABEL:?}"; KN_L2D_ARGS="${KN_L2D_ARGS:-}"
  [[ "${KN_L2D_LABEL}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_s6_<date>" >&2; exit 1; }
  [[ "${KN_L2D_ARGS}" =~ ${re_args} ]] || { echo "refused: KN_L2D_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
  extra=(); read -r -a extra <<< "${KN_L2D_ARGS}"
  for x in "${extra[@]:-}"; do [[ -z "${x}" || ( "${x}" != /* && "${x}" != *..* ) ]] || { echo "refused: the arguments must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
  unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE      # no test switch reaches the container
  l2d_s6_gate_check "${kn_hpc}" "${KN_L2D_LABEL}" tasks_l2d_s6_check.tsv || { echo "refused: the gate of stage 6 does not hold for the gradient probe" >&2; exit 1; }
  kn_load_hpc; kn_verify_sif
  cd "${KN_DIR}"
  root="results_hpc/l2d/${KN_L2D_LABEL}"; tables="${root}/tables"; mkdir -p "${tables}"
  export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_form3"
  echo "l2d gradprobe job ${SLURM_JOB_ID} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname)): R/kn_l2d_s6_gradprobe.R --l2d-root ${root} --out ${tables} ${extra[*]:-}"
  st=0; kn_rscript R/kn_l2d_s6_gradprobe.R --l2d-root "${root}" --out "${tables}" ${extra[@]+"${extra[@]}"} || st=$?
  echo "l2d gradprobe job: exit ${st}"
  exit "${st}"
fi

# ---- the submitter (a login node) ------------------------------------------------------------------------------------------------------------------
[[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: the submitter does not run inside a Slurm job" >&2; exit 1; }
usage="usage: bash hpc/l2d_s6_gradprobe_job.sh --label l2d_s6_<date> [--dry-run] [-- ARGS]"
label=""; dry=0
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    --supersede|--force) echo "refused: ${1} is not an option of stage 6 (a label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${1:-}" == "--" ]] && shift
args=("$@")
[[ "${label}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label must be l2d_s6_<date> (${usage})" >&2; exit 1; }
joined="${args[*]:-}"
[[ "${joined}" =~ ${re_args} ]] || { echo "refused: ARGS hold a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in ${args[@]+"${args[@]}"}; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
for x in ${args[@]+"${args[@]}"}; do case "${x}" in --out|--l2d-root|--supersede|--force) echo "refused: ${x} is fixed or refused by this script" >&2; exit 1 ;; esac; done
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
[[ -d "results_hpc/l2d/${label}/fits/karst" ]] || { echo "refused: results_hpc/l2d/${label}/fits/karst is not a folder" >&2; exit 1; }
l2d_s6_gate_check "${KN_DIR}" "${label}" tasks_l2d_s6_check.tsv || { echo "refused: the gate of stage 6 does not hold for the gradient probe" >&2; exit 1; }
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_s6"; mkdir -p "${logd}/submissions" "${logd}/slurm"
slog="${logd}/submissions/${stamp}__gradprobe.txt"
echo "# l2d_s6_gradprobe_job ${stamp}: --label ${label} ${joined}, memory 16G, time 01:00:00, tasks 1" > "${slog}"
# both static checks on the files of the job first (both exit 0; every R file scanned that the checker does not skip by exact name)
own=(R/kn_l2d_s6_gradprobe.R R/kn_l2d_s6_checks_Ver2.R R/kn_run2_lib.R hpc/l2d_s6_gradprobe_job.sh)
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done; n_expected=$(( ${#r_paths[@]} - n_skip ))
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; echo "${out2}"; echo "exit ${st2}"; echo "## scanned ${scanned:-?} R file(s); ${n_expected} must be scanned"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
line="- ${stamp} kn2_l2d_s6_gradprobe: 1 task, memory 16G, wall time limit 01:00:00, CPU hours at most 1 (1 task x time limit); three stored fits, about 100 inner-optimisation evaluations per parameter and point, expected a few minutes"
{ echo "## estimate: ${line#- }"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_l2d_s6_gradprobe"
export KN_L2D_GP_TASK=1 KN_L2D_LABEL="${label}" KN_L2D_ARGS="${joined}" KN_L2D_TEST="" KN_SUPERSEDE=""          # through ALL; the test switch and KN_SUPERSEDE reach no task
job=$(sbatch --parsable --qos=xxlarge --time=01:00:00 --mem=16G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%A.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A.err" --export=ALL "${KN_DIR}/hpc/l2d_s6_gradprobe_job.sh")
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\tgradprobe\t%s\tmem 16G\ttime 01:00:00\n' "${job}" "${now_s}" "${joined}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
cat "${slog}"
