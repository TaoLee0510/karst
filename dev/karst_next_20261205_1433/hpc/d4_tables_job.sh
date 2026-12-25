#!/usr/bin/env bash
# The table job of package D (step D4-tab): one Slurm job that runs R/kn_d4_tables.R on every score record. Submitted by
# hpc/d4_tables_submit.sh (not by hand). Environment (--export=ALL): KN_TABLE KN_CELLS KN_LABEL KN_TABLES_MODE (empty or
# "--check-only") KN_TABLES_ALLOW (empty or "--allow-missing"). Same container call as the arrays (kn_rscript of hpc/env.sh); no retry (a table job is rerun by hand).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_TABLE:?}" "${KN_CELLS:?}" "${KN_LABEL:?}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
st=0; kn_rscript R/kn_d4_tables.R "${KN_TABLE}" "${KN_CELLS}" --label "${KN_LABEL}" ${KN_TABLES_MODE:+"${KN_TABLES_MODE}"} ${KN_TABLES_ALLOW:+"${KN_TABLES_ALLOW}"} || st=$?
exit "${st}"
