#!/usr/bin/env bash
# Rebuild the design tables on the HPC from the current cards/DESIGN_RANGES.tsv, design/tables/t0_active_set.tsv and
# design/seed_check/out (design/tables/kn_make_tables.R in the image, strict guard). Run after the span pre-check wrote the final
# active set (hpc/FREEZE_PATH.md, step 7). Writes design/tables/*.tsv and manifest.tsv; submit.sh compares the manifest with the files.
#   bash hpc/rebuild_tables.sh
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"
kn_load_hpc; kn_verify_sif; cd "${KN_DIR}"
kn_rscript design/tables/kn_make_tables.R
