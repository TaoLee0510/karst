#!/usr/bin/env bash
# Copy the held-out part of KARST's own simulation benchmark
# (benchmark/sparse_two_timepoint, the round named by KARST_OWN_ROUND) from the HPC
# into data/own_<round>/. Only what build/own_benchmark_summary.R,
# build/own_coverage.R and build/extract_data.R read: the metrics, the dataset
# index, and the held-out datasets, scored nodes and fits of the default model
# and of alfak (minobs 5, 10 and 20), at distances 0-2 and in the far-distance sweep.
#
#   KARST_HPC=user@host bash build/fetch_own.sh      (from doc/report)
#
# KARST_HPC_DIR is the round's results folder on the HPC; the default is
# benchmark/results/sparse_two_timepoint_<round> of the karst clone there, or
# benchmark/results/sparse_two_timepoint for e7e32f8. Files already present and
# equal are kept (rsync --checksum), so a rerun copies only what changed.
# OWN_FETCH=light copies only what build/extract_data.R reads (the metrics, the
# index, the datasets and the default model's fits), for a round whose summaries
# are made on the HPC (build_all.sh, OWN_SUMMARIES=keep).
set -euo pipefail
cd "$(dirname "$0")/.."
round="${KARST_OWN_ROUND:-6ae2a24}"
host="${KARST_HPC:?set KARST_HPC=user@host}"
base=/share/lab_crd/taoli/Project/karst/benchmark/results/sparse_two_timepoint
if [ "$round" = e7e32f8 ]; then default_src="$base"; else default_src="${base}_${round}"; fi
src="${KARST_HPC_DIR:-$default_src}"
out="data/own_${round}"
mkdir -p "$out"

fits=('heldout_*__karst_sparse_joint_balance.rds' 'heldout_*__alfak_minobs*.rds')
if [ "${OWN_FETCH:-full}" = light ]; then
  rsync -a --checksum --prune-empty-dirs \
    --include='/metrics_heldout.csv' --include='/dataset_index_heldout.csv' \
    --include='/datasets/' --include='/datasets/heldout_*.rds' \
    --include='/fits/' --include="/fits/${fits[0]}" \
    --include='/sweeps/' --include='/sweeps/far/' --include='/sweeps/far/metrics_far_heldout.csv' \
    --exclude='*' "${host}:${src}/" "$out/"
  ssh "$host" "cat '${src}/jobs.tsv'" > "$out/jobs.tsv"
  echo "copied (light) to $out: $(find "$out" -type f | wc -l | tr -d ' ') files"
  exit 0
fi
rsync -a --checksum --prune-empty-dirs \
  --include='/metrics_heldout.csv' --include='/dataset_index_heldout.csv' \
  --include='/datasets/' --include='/datasets/heldout_*.rds' \
  --include='/nodes/' --include='/nodes/heldout_*.rds' \
  --include='/fits/' --include="/fits/${fits[0]}" --include="/fits/${fits[1]}" \
  --include='/sweeps/' --include='/sweeps/far/' --include='/sweeps/far/metrics_far_heldout.csv' \
  --include='/sweeps/far/nodes/' --include='/sweeps/far/nodes/heldout_*.rds' \
  --include='/sweeps/far/fits/' --include="/sweeps/far/fits/${fits[0]}" --include="/sweeps/far/fits/${fits[1]}" \
  --exclude='*' \
  "${host}:${src}/" "$out/"
# the round the files belong to: the HPC folder holds the latest round only
ssh "$host" "cat '${src}/jobs.tsv'" > "$out/jobs.tsv"
echo "copied to $out: $(find "$out" -type f | wc -l | tr -d ' ') files"
