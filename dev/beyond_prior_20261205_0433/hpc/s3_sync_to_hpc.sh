#!/usr/bin/env bash
# Copy step 3's code and tables to the HPC (key login). Run on this Mac by the main session or the HPC worker, never by a work package.
#   bash hpc/s3_sync_to_hpc.sh            copy          DRY=1 bash hpc/s3_sync_to_hpc.sh      list what would be copied
# Puts: R/, scripts/, hpc/, patches/ (incl. patches/step3), build/src_s3 (made fresh by build/make_src_s3.sh, hash-checked, no objects; the HPC tree is made equal to it), the step-3 task tables, estimates and identity rows
# (results/step3/dev), and, unchanged and idempotent, step 1's frames that the tasks read in place (results/step1/frame/tbo, oracle, the frame tables).
# The data sets of TB-D are NOT copied: they are read in place from the driver study's folder (BP_DRV). lib_s3 is built on the HPC (hpc/s3_submit_build.sh).
# Results go to .../step3/ (S3_DIR), which this script creates. After the copy, compare per-file SHA-256 on both sides (Mac shasum -a 256, HPC sha256sum).
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOST=4482173@red.moffitt.org
HPC_DIR=/share/lab_crd/taoli/Project/karst_dev/beyond_prior_20261205_0433
opts=(-az --partial)
[[ "${DRY:-0}" == 1 ]] && opts+=(--dry-run -v)
ssh "${HOST}" "mkdir -p ${HPC_DIR}/log ${HPC_DIR}/step3/log ${HPC_DIR}/step3/logs ${HPC_DIR}/results/step3/dev"
cd "${here}"
rsync "${opts[@]}" --exclude='.DS_Store' R scripts hpc patches "${HOST}:${HPC_DIR}/"
# The build source is made fresh by build/make_src_s3.sh from the export of karst db9893c (no build products of this Mac), its SHA-256 is checked against the one
# hpc/s3_env.sh expects, and only then copied (the HPC tree is made equal to it; the build job checks the hash again).
expected="$(sed -n 's/^S3_SRC_SHA256_EXPECTED="\(.*\)"$/\1/p' hpc/s3_env.sh)"
tmp="$(mktemp -d)"; trap 'rm -rf "${tmp}"' EXIT
bash build/make_src_s3.sh build/src_db9893c "${tmp}/src_s3" > "${tmp}/make.log"
got="$( cd "${tmp}/src_s3" && find . -type f ! -name '*.o' ! -name '*.so' ! -name '*.dll' ! -name '.DS_Store' -print0 | LC_ALL=C sort -z | xargs -0 shasum -a 256 | shasum -a 256 | cut -d' ' -f1 )"
[[ "${got}" == "${expected}" ]] || { echo "the source made by build/make_src_s3.sh has SHA-256 ${got}, not the expected ${expected}: not synced" >&2; exit 1; }
ssh "${HOST}" "mkdir -p ${HPC_DIR}/build/src_s3"
rsync "${opts[@]}" --delete "${tmp}/src_s3/" "${HOST}:${HPC_DIR}/build/src_s3/"
rsync "${opts[@]}" --exclude='.DS_Store' --relative build/make_src_s3.sh build/make_src_bp.sh "${HOST}:${HPC_DIR}/"
rsync "${opts[@]}" --exclude='.DS_Store' --relative results/step1/frame/tbo results/step1/frame/oracle "${HOST}:${HPC_DIR}/"
rsync "${opts[@]}" --relative results/step1/frame/tbd.tsv results/step1/frame/tbo.tsv "${HOST}:${HPC_DIR}/"
# the step-3 tables, estimates and identity rows; any rsync error stops the script (set -e; nothing is hidden)
rsync "${opts[@]}" --exclude='dryrun' --exclude='dry_run' --exclude='dry_run_84' --exclude='*.superseded*' --exclude='.DS_Store' --relative \
  results/step3/dev/tasks.tsv results/step3/dev/tasks_*_b1.tsv results/step3/dev/task_estimates.tsv results/step3/dev/table_hashes.tsv results/step3/dev/identity \
  results/step3/dev/tasks_84.tsv results/step3/dev/task_estimates_84.tsv results/step3/dev/table_hashes_84.tsv results/step3/dev/replay_84 "${HOST}:${HPC_DIR}/"
