#!/usr/bin/env bash
# Copy the code of this run (snapshot, scripts, hpc, manifest, inputs) to
# RUN_ROOT/code on HPC. Only this run's folder is touched; nothing is deleted.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
remote=4482173@red.moffitt.org
root=/share/lab_crd/taoli/Project/karst_dev/p1_p2_20261121_2328
ssh -o BatchMode=yes "${remote}" "mkdir -p ${root}/code ${root}/results ${root}/tasks ${root}/logs ${root}/lib"
rsync -az --no-perms --no-owner --no-group \
  "${here}/snapshot" "${here}/scripts" "${here}/hpc" "${here}/manifest" "${here}/inputs" "${here}/tasks" \
  "${remote}:${root}/code/"
echo "synced to ${remote}:${root}/code"
