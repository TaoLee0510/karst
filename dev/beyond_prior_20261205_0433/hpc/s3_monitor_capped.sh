#!/usr/bin/env bash
# The add-hours monitor of batch 1 (qos small): every CHECK_INTERVAL_SECONDS one pass of hpc/s3_add_hours_capped.sh; ends when the array has
# left squeue for 3 consecutive checks, or at the cap. Submitted by hpc/s3_submit.sh --batch 1 with --time ending at the cap:
#   sbatch --qos=small --time=<until cap, at most 3 days> --export=ALL,BP_CAP_EPOCH=...,BP_ARRAY_NAME=..,BP_BATCH=..,THRESHOLD_HOURS=3,DRY_RUN=FALSE hpc/s3_monitor_capped.sh ARRAY_ID 3
# At the cap it cancels the rest of the array (running tasks have stopped themselves at 11:25) and lists every row without a result as a leftover.
#SBATCH --job-name=bp3_capped_add_hours
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=1G
#SBATCH --output=/share/lab_crd/taoli/Project/karst_dev/beyond_prior_20261205_0433/step3/logs/monitor_capped_%j.out
#SBATCH --error=/share/lab_crd/taoli/Project/karst_dev/beyond_prior_20261205_0433/step3/logs/monitor_capped_%j.err
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="${BP_HPC_DIR:-/share/lab_crd/taoli/Project/karst_dev/beyond_prior_20261205_0433/hpc}"
source "${here}/s3_env.sh"; source "${here}/s3_lib_batch.sh"
bp_refuse_if_simulation || exit 1
ARRAY_ID="${1:?usage: monitor_capped.sh ARRAY_ID ADD_HOURS}"; ADD_HOURS="${2:?ADD_HOURS}"
: "${BP_CAP_EPOCH:?BP_CAP_EPOCH is not set}"
interval="${CHECK_INTERVAL_SECONDS:-3600}"; missing=0
while (( $(bp_now) < BP_CAP_EPOCH )); do
  bash "${here}/s3_add_hours_capped.sh" "${ARRAY_ID}" "${ADD_HOURS}" || echo "pass failed (continuing)"
  if [[ -n "$(squeue -h -j "${ARRAY_ID}" 2>/dev/null)" ]]; then missing=0; else missing=$((missing + 1)); fi
  (( missing < ${MAX_MISSING_CHECKS:-3} )) || { echo "array ${ARRAY_ID} is gone from squeue: monitor ends"; exit 0; }
  left=$(( BP_CAP_EPOCH - $(bp_now) )); (( left > 0 )) || break
  (( left < interval )) && sleep "${left}" || sleep "${interval}"      # never sleep past the cap (AU-12)
done
echo "cap reached ($(bp_epoch_fmt "${BP_CAP_EPOCH}")): cancelling what is still pending of array ${ARRAY_ID} and listing the rows that have no result as leftovers"
scancel "${ARRAY_ID}" 2>/dev/null || true       # pending tasks only matter; running ones stop themselves at 11:25 (run_row_capped.sh)
if [[ -n "${BP_ARRAY_NAME:-}" && -n "${BP_BATCH:-}" ]]; then bash "${here}/s3_leftover.sh" "${BP_ARRAY_NAME}" "${BP_BATCH}" "monitor: cap reached, no result" || true; fi
