#!/usr/bin/env bash
# One small compute-node job: image sha256 and R/l1e_fc_diag_build.R inside the same container call as the item R tasks (kn_rscript of hpc/env.sh).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
echo "image ${KN_SIF}"; sha256sum "${KN_SIF}"
echo "R script sha256 $(sha256sum hpc/l1e_fc_diag_build.R)"
kn_rscript hpc/l1e_fc_diag_build.R
echo "diag exit $?"
