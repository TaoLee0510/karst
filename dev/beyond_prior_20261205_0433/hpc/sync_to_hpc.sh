#!/usr/bin/env bash
# Copy the study to the HPC (key login). Run on this Mac by the main session or W1.5, never by a work package: it
# puts the code, the build source, the converted TB-O data sets, the G1 data sets and the task tables on the HPC.
# The data sets of TB-D are NOT copied: they are read in place from the driver study's folder on the HPC (BP_DRV),
# whose copy was verified by the driver study (W1.5a). The HPC only fits.
#   bash hpc/sync_to_hpc.sh            copy
#   DRY=1 bash hpc/sync_to_hpc.sh      list what would be copied
# The library lib_bp is built on the HPC by hpc/build_libs.sh, not copied. Nothing here deletes anything there.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOST=4482173@red.moffitt.org
HPC_DIR=/share/lab_crd/taoli/Project/karst_dev/beyond_prior_20261205_0433
opts=(-az --partial)
[[ "${DRY:-0}" == 1 ]] && opts+=(--dry-run -v)
ssh "${HOST}" "mkdir -p ${HPC_DIR}/log ${HPC_DIR}/logs ${HPC_DIR}/results/step1"
cd "${here}"
# code, plan, patches
rsync "${opts[@]}" --exclude='.DS_Store' R scripts hpc patches PLAN_Ver4.md "${HOST}:${HPC_DIR}/"
# build source (without objects built on the Mac)
rsync "${opts[@]}" --exclude='.DS_Store' --exclude='*.o' --exclude='*.so' --exclude='*.dll' --relative build/src_bp "${HOST}:${HPC_DIR}/"
# converted TB-O data sets and G1 data sets, the frame tables, the task tables
rsync "${opts[@]}" --exclude='.DS_Store' --relative results/step1/frame/tbo results/step1/frame/g1 results/step1/frame/oracle "${HOST}:${HPC_DIR}/"
rsync "${opts[@]}" --relative results/step1/frame/tbd.tsv results/step1/frame/tbo.tsv results/step1/frame/g1.tsv \
  results/step1/tasks.tsv results/step1/tasks_*.tsv results/step1/task_estimates.tsv results/step1/identity "${HOST}:${HPC_DIR}/"
