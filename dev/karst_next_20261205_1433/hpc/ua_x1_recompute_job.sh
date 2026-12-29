#!/usr/bin/env bash
# hpc/ua_x1_recompute_job.sh -- line UA, reading X1: submits and runs R/kn_ua_x1_recompute.R. From the login node:
#   bash hpc/ua_x1_recompute_job.sh --estimate TEXT [--dry-run]
# An array of 8 distance tasks, then one task with the tables; qos xxlarge, 1 CPU, 8G, 12:00:00; a monitor for each.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
label=ua_s2a_20261225
if [[ -n "${X1_WHAT:-}" && -n "${SLURM_JOB_ID:-}" ]]; then
  cd "${SLURM_SUBMIT_DIR}"
  source hpc/env.sh || exit 1
  [[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set" >&2; exit 1; }
  kn_load_hpc; kn_verify_sif
  cd "${KN_DIR}"
  case "${X1_WHAT}" in
    dist) kn_rscript R/kn_ua_x1_recompute.R dist --chunk "${SLURM_ARRAY_TASK_ID}" --of 8 ;;
    tables) kn_rscript R/kn_ua_x1_recompute.R test && kn_rscript R/kn_ua_x1_recompute.R tables ;;
  esac
  exit 0
fi
estimate=""; dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/env.sh"
cd "${KN_DIR}"
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required" >&2; exit 1; }
root="results_hpc/ua/${label}"
out="${root}/x1_recompute"
logs="${out}/logs"
if compgen -G "${out}/*.tsv" >/dev/null; then echo "refused: ${out} holds tables" >&2; exit 1; fi
if [[ ${dry} == 1 ]]; then echo "dry run, nothing submitted: ${estimate}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor is missing" >&2; exit 1; }
mkdir -p "${logs}"
echo "- $(date '+%Y-%m-%dT%H:%M:%S%z') kn2_ua_x1_recompute: memory 8G, wall time limit 12:00:00; ${estimate}" >> "${logs}/estimate.txt"
submit() {
  local w="$1" job mon; shift
  export X1_WHAT="${w}" KN_SUPERSEDE=""
  job="$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem=8G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" "$@" \
    --job-name="kn2_ua_x1_recompute_${w}" --output="${KN_DIR}/${logs}/%x_%j.out" --error="${KN_DIR}/${logs}/%x_%j.err" --export=ALL "${KN_DIR}/hpc/ua_x1_recompute_job.sh")"
  [[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id: ${job}" >&2; exit 1; }
  printf '%s\t%s\t%s\n' "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${w}" | tee -a "${logs}/jobs.tsv"
  mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="${KN_DIR}/${logs}/monitor_${job}_%j.out" \
    --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)" || { echo "the monitor of job ${job} could not be submitted" >&2; exit 3; }
  printf '%s\t%s\tmonitor of %s\n' "${mon}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" | tee -a "${logs}/jobs.tsv"
  last_job="${job}"
}
submit dist --array=1-8
submit tables --dependency="afterok:${last_job}"
