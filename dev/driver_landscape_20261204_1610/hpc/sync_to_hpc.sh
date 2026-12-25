#!/usr/bin/env bash
# Copy the study to the HPC (key login). Run on this Mac, never by a work package: it puts the code,
# the builds' sources, the data sets and the task tables on the HPC. The HPC only fits.
#   bash hpc/sync_to_hpc.sh            copy
#   DRY=1 bash hpc/sync_to_hpc.sh      list what would be copied
# The libraries (lib_base, lib_known) are built on the HPC by hpc/build_libs.sh, not copied. Results of
# fits are written on the HPC only, so nothing here deletes anything there.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOST=4482173@red.moffitt.org
HPC_DIR=/share/lab_crd/taoli/Project/karst_dev/driver_landscape_20261204_1610
opts=(-az --partial)
[[ "${DRY:-0}" == 1 ]] && opts+=(--dry-run -v)
ssh "${HOST}" "mkdir -p ${HPC_DIR}/log ${HPC_DIR}/logs ${HPC_DIR}/results/step1"
cd "${here}"
# code, plan, patch
rsync "${opts[@]}" --exclude='.DS_Store' R scripts hpc patches PLAN_Ver2.md "${HOST}:${HPC_DIR}/"
# build sources (without objects built on the Mac)
rsync "${opts[@]}" --exclude='.DS_Store' --exclude='*.o' --exclude='*.so' --exclude='*.dll' \
  --relative build/src_base build/src_known "${HOST}:${HPC_DIR}/"
# data sets (the main and the sensitivity set), manifest, task tables
rsync "${opts[@]}" --exclude='.DS_Store' --exclude='units' --relative \
  results/step1/datasets results/step1/datasets_sens1pct "${HOST}:${HPC_DIR}/"
rsync "${opts[@]}" --relative results/step1/manifest.tsv results/step1/tasks_*.tsv "${HOST}:${HPC_DIR}/"
