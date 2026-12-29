#!/usr/bin/env bash
# hpc/l2d_gap_recompute_job_Ver2.sh -- Ver2 of hpc/l2d_gap_recompute_job.sh (which stays). Differs: the Ver2 program and test; mode `test` (the test suite in the image, made-up
# units only; 01:00:00); --names for the name table of part B.
#   bash hpc/l2d_gap_recompute_job_Ver2.sh submit test [--list FILE] [--dry-run]
# Plan L2d-GAP step 3.2: the re-computation (R/kn_l2d_gap_recompute.R) as one job on a compute node.
# On the login node (checks files and calls sbatch only; one add-hours monitor):
#   bash hpc/l2d_gap_recompute_job_Ver2.sh submit run     --tag uN        [--label l2d_gap_<date>] [--list FILE] [--dry-run]
#   bash hpc/l2d_gap_recompute_job_Ver2.sh submit compare --tag uN --theirs DIR [--names FILE] [--label L] [--list FILE] [--dry-run]
# DIR: the scorer's folder (below the study folder). FILE: the hash list the code must equal (default v2).
# The output is <label folder>/recompute_<tag>/; the program never overwrites a table.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
usage="usage: l2d_gap_recompute_job_Ver2.sh submit test | submit run|compare --tag uN [--theirs DIR] [--names FILE] [--label L] [--list FILE] [--dry-run]"
if [[ "${1:-}" == submit ]]; then
  shift
  here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  source "${here}/env.sh"
  mode="${1:?${usage}}"; shift
  [[ "${mode}" == test || "${mode}" == run || "${mode}" == compare ]] || { echo "${usage}" >&2; exit 2; }
  tag=""; theirs=""; label=l2d_gap_20261224; list=results_local/l2d_gap/code_set_gap_recompute_v2.txt; dry=0; names=R/kn_l2d_gap_recompute_names.tsv
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --tag) tag="${2:?}"; shift 2 ;; --theirs) theirs="${2:?}"; shift 2 ;; --label) label="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;; --names) names="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
      *) echo "${usage}" >&2; exit 2 ;;
    esac
  done
  [[ "${mode}" == test || "${tag}" =~ ^u[0-9]+$ ]] || { echo "refused: --tag uN" >&2; exit 1; }
  [[ "${label}" =~ ^l2d_gap_[0-9]{8}$ ]] || { echo "refused: --label must be l2d_gap_<date>" >&2; exit 1; }
  [[ "${mode}" != compare || -n "${theirs}" ]] || { echo "refused: compare needs --theirs" >&2; exit 1; }
  cd "${KN_DIR}"
  sha256sum --quiet -c "${list}" || { echo "refused: the code differs from ${list}" >&2; exit 1; }
  echo "hash list ${list} sha256 $(sha256sum "${list}" | awk '{print $1}')"
  name="kn2_l2d_gaprc_${mode}"
  queued="$(squeue -h -u "$(id -un)" -t all --name="${name}" -o '%i %T')" || { echo "refused: squeue failed" >&2; exit 1; }
  [[ -z "${queued}" ]] || { echo "refused: a job named ${name} is in the queue" >&2; exit 1; }
  add_hours="$HOME"/submit_hourly_add_hours.sh
  [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
  logd="results_hpc/l2d/${label}/recompute_log"
  tl=12:00:00; expect="expected wall 0.1 to 0.5 h, CPU-h at most 1"
  [[ "${mode}" != test ]] || { tl=01:00:00; expect="test suite on made-up units; expected wall under 0.1 h, CPU-h under 0.1"; }
  est="- $(date +%Y%m%dT%H%M%S) ${name}: 1 task, memory 8G, wall time limit ${tl}; ${expect}"
  if [[ ${dry} == 1 ]]; then echo "dry run, nothing submitted: ${est#- }"; exit 0; fi
  mkdir -p "${logd}"
  echo "${est}" >> log/L2D_hpc_estimates.md
  job="$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem=8G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
    --output="${KN_DIR}/${logd}/${name}_%j.out" --error="${KN_DIR}/${logd}/${name}_%j.err" \
    --export=ALL,GR_MODE="${mode}",GR_TAG="${tag}",GR_LABEL="${label}",GR_THEIRS="${theirs}",GR_LIST="${list}",GR_NAMES="${names}" "${KN_DIR}/hpc/l2d_gap_recompute_job_Ver2.sh")"
  [[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id: ${job}" >&2; exit 1; }
  printf '%s\t%s\t%s\n' "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${name}" | tee -a "${logd}/jobs.tsv"
  mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=kn2_l2d_gaprc_addhours --output="${KN_DIR}/${logd}/monitor_${job}_%j.out" \
    --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)" || { echo "the monitor of job ${job} could not be submitted: submit it by hand" >&2; exit 3; }
  printf '%s\t%s\tmonitor of %s\n' "${mon}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" | tee -a "${logd}/jobs.tsv"
  exit 0
fi

# ---- on the compute node ----
kn_hpc="${SLURM_SUBMIT_DIR:?run me through: submit}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${GR_MODE:?}" "${GR_LABEL:?}" "${GR_LIST:?}" "${GR_NAMES:?}"
[[ "${GR_MODE}" == test ]] || : "${GR_TAG:?}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
sha256sum --quiet -c "${GR_LIST}" || { echo "refused: the code differs from ${GR_LIST}" >&2; exit 1; }
echo "hash list ${GR_LIST} sha256 $(sha256sum "${GR_LIST}" | awk '{print $1}')"
files=(R/kn_l2d_gap_recompute_Ver2.R R/tests/test_l2d_gap_recompute_Ver2.R "${GR_NAMES}" hpc/l2d_gap_recompute_job_Ver2.sh)
echo "## static check"; bash scripts/kn_static_check.sh "${files[@]}"
echo "## split-guard check"; kn_rscript R/kn_split_guard_check.R R/kn_l2d_gap_recompute_Ver2.R R/tests/test_l2d_gap_recompute_Ver2.R
label="${KN_DIR}/results_hpc/l2d/${GR_LABEL}"
out="${label}/recompute_${GR_TAG:-}"
case "${GR_MODE}" in
  test)    export KN_OUT="${KN_DIR}/results_local"; kn_rscript R/tests/test_l2d_gap_recompute_Ver2.R ;;
  run)     kn_rscript R/kn_l2d_gap_recompute_Ver2.R run --label "${label}" --tag "${GR_TAG}" --out "${out}" ;;
  compare) kn_rscript R/kn_l2d_gap_recompute_Ver2.R compare --mine "${out}" --theirs "${GR_THEIRS}" --names "${KN_DIR}/${GR_NAMES}" ;;
  *) echo "refused: unknown mode ${GR_MODE}" >&2; exit 1 ;;
esac
