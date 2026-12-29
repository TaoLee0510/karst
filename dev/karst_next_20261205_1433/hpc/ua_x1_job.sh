#!/usr/bin/env bash
# hpc/ua_x1_job.sh -- line UA, exploratory reading X1 (R/kn_ua_x1_start_jump.R): 8 parts at the same time, then the reading. From the login node: bash hpc/ua_x1_job.sh ESTIMATE_TEXT
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
if [[ -n "${X1_WHAT:-}" && -n "${SLURM_JOB_ID:-}" ]]; then
  cd "${SLURM_SUBMIT_DIR}"; source hpc/env.sh; kn_load_hpc; cd "${KN_DIR}"
  if [[ "${X1_WHAT}" == part ]]; then kn_rscript R/kn_ua_x1_start_jump.R part "${SLURM_ARRAY_TASK_ID}" 8; else kn_rscript R/kn_ua_x1_start_jump.R read; fi
  exit 0
fi
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"; cd "${KN_DIR}"
est="${1:?estimate text}"; logs=log/UA_x1; mkdir -p "${logs}"
[[ ! -e results_hpc/ua/ua_s2a_20261225/x1_start_jump ]] || { echo "refused: the output folder exists" >&2; exit 1; }
echo "- $(date '+%Y-%m-%dT%H:%M:%S%z') kn2_ua_x1: ${est}" >> log/UA_hpc_estimates.md
submit() { local j m; j="$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem=32G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" "$@" --output="${KN_DIR}/${logs}/%x_%A_%a.out" --error="${KN_DIR}/${logs}/%x_%A_%a.err" --export=ALL "${KN_DIR}/hpc/ua_x1_job.sh")"
  m="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="${KN_DIR}/${logs}/monitor_${j}_%j.out" --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "$HOME"/submit_hourly_add_hours.sh "${j}" 3)"
  echo "${j} monitor ${m} $(date '+%Y-%m-%dT%H:%M:%S%z')" | tee -a "${logs}/jobs.txt"; last="${j}"; }
export X1_WHAT=part; submit --job-name=kn2_ua_x1_part --array=1-8
export X1_WHAT=read; submit --job-name=kn2_ua_x1_read --dependency="afterok:${last}"
