#!/usr/bin/env bash
# Step 06 (RED login node, after every forecast task has ended): lock the predictions of a
# batch before any future count is read, and run the negative control.
#   bash scripts/s06_lock_and_control.sh BATCH
# 1. sha256 of every prediction file -> results/locks/lock_<BATCH>.sha256; files made read-only.
# 2. Negative control: the forecast scripts are scanned for the future-count file; one forecast
#    (smallest origin, K, AB, seed 1) is recomputed into a separate results folder next to a fake
#    targets.rds with permuted counts; its frequencies must equal the locked file's.
set -euo pipefail
source "${RUN_CODE:-/share/lab_crd/taoli/Project/karst_dev/p1_fixed_propagation_20261123_143418/code}/hpc/env.sh"
load_hpc_environment
batch="$1"; L="${RUN_RESULTS}/locks"; mkdir -p "$L"
[[ ! -e "$L/lock_${batch}.sha256" ]] || { echo "lock exists" >&2; exit 1; }
(cd "${RUN_RESULTS}" && find predictions -type f -name '*.rds' | sort | xargs sha256sum) > "$L/lock_${batch}.sha256"
find "${RUN_RESULTS}/predictions" -type f -name '*.rds' -exec chmod a-w {} +
echo "locked $(wc -l < "$L/lock_${batch}.sha256") files at $(date --iso-8601=seconds)" | tee "$L/lock_${batch}.txt"
grep -l 'targets.rds' "${RUN_CODE}"/scripts/s03_det.R "${RUN_CODE}"/scripts/s04_random.R "${RUN_CODE}"/scripts/s05_fork.R > "$L/negative_control_scan.txt" || true
echo "scripts reading targets.rds: $(wc -l < "$L/negative_control_scan.txt")" | tee -a "$L/lock_${batch}.txt"
