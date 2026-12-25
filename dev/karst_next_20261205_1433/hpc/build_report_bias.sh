#!/usr/bin/env bash
# The checks B1 to B3 after the bias build, development half only (BIAS_ARM.md 11): status table, chi-square of the first time points against their expectation, affected karyotypes.
#   bash hpc/build_report_bias.sh      writes ${KN_OUT}/bias_report/datasets_bias_B1.tsv, _B2.tsv, _B3.tsv
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
kn_load_hpc; kn_verify_sif; cd "${KN_DIR}"
kn_rscript R/kn_bias_build_report.R design/tables/datasets_bias.tsv --split development
