#!/usr/bin/env bash
# Run locally: copy the working tree (code only, dev/ included) to the HPC copy
# in ${DEV_DIR}/repo. Results, git metadata and large result folders stay out.
set -euo pipefail
host="${DEV_HOST:-4482173@red.moffitt.org}"
dir="${DEV_DIR:-/share/lab_crd/taoli/Project/karst_dev}"
root="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
ssh -o BatchMode=yes "${host}" "mkdir -p '${dir}/repo' '${dir}/results' '${dir}/src' '${dir}/lib'" 2>/dev/null
rsync -a --delete --filter='P dev/*/tasks/***' \
  --exclude '.git/' --exclude 'dev/results/' --exclude 'doc/report/' --exclude 'doc/literature/' \
  --exclude 'benchmark/results/' --exclude 'benchmark/paper/results*/' --exclude 'benchmark/paper/lib/' \
  --exclude 'validation/**/results/' --exclude '*.o' --exclude '*.so' \
  "${root}/" "${host}:${dir}/repo/" 2>&1 | grep -v "post-quantum\|store now\|upgraded\|openssh.com" || true
echo "synced ${root} -> ${host}:${dir}/repo"
