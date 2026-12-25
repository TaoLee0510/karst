#!/usr/bin/env bash
# One job: Rscript SCRIPT [ARGS...] inside the image with RUN_LIB.
#   sbatch [resources] hpc/single.sh SCRIPT [ARGS...]
set -euo pipefail
source "${RUN_CODE:-/share/lab_crd/taoli/Project/karst_dev/p1_fixed_propagation_20261123_143418/code}/hpc/env.sh"
load_hpc_environment
echo "Host $(hostname)  job ${SLURM_JOB_ID:-NA}  $*  $(date --iso-8601=seconds)"
container_rscript "$@"
echo "Finished $(date --iso-8601=seconds)"
