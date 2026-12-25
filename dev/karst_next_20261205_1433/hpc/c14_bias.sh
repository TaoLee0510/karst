#!/usr/bin/env bash
# Check C14, the environment (BIAS_ARM.md 11, open point 4): 20 fair data-set tasks of the development half are run again by the bias array's script and environment into a
# FRESH results root and must give files identical in content to the fair array's. Nothing is written into the main results root. By hand, on the HPC:
#   bash hpc/c14_bias.sh prepare       creates ${KN_DIR}/results_c14, links the main population folder into it and picks the 20 rows into it (R/kn_c14_bias.R pick: c14_rows.tsv, c14_array.txt;
#                                      nothing is written into the main results root)
#   bash hpc/submit_bias.sh design/tables/datasets.tsv --report R.env --c14 ${KN_DIR}/results_c14 --array "$(cat ${KN_DIR}/results_c14/c14_array.txt)"
#                                      (hpc/array_task_bias.sh runs R/kn_dataset_task.R through kn_rscript; its KN_EXTRA_ALLOWED and KN_BIND_RO hold the main results root, read only,
#                                       as for the replay gate; a linked population folder resolves to the main root and the strict guard of R/kn_task_common.R allows KN_OUT and those roots only)
#   bash hpc/c14_bias.sh compare       compares the 20 files with the fair array's (content; timing fields left out); writes results_c14/c14_verdict.txt
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
mode="${1:?prepare|compare}"
kn_load_hpc; kn_verify_sif; cd "${KN_DIR}"
root="${KN_DIR}/results_c14"
case "${mode}" in
  prepare)
    [[ ! -e "${root}" ]] || { echo "refused: ${root} exists already (a fresh root is used once)" >&2; exit 1; }
    mkdir -p "${root}"
    ln -s "${KN_OUT}/populations" "${root}/populations"
    kn_rscript R/kn_c14_bias.R pick "${root}"
    echo "fresh root ${root} (populations linked). Array: $(cat "${root}/c14_array.txt")" ;;
  compare) kn_rscript R/kn_c14_bias.R compare "${root}" ;;
  *) echo "usage: c14_bias.sh prepare|compare" >&2; exit 2 ;;
esac
