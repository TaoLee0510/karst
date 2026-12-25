#!/usr/bin/env bash
# The pairing check C5 (BIAS_ARM.md 9 point 7, 11 C5), run on the HPC after the bias array and the fair data-set array have finished.
#   bash hpc/pair_check_bias.sh development     every development pair: a pair list is written to ${KN_OUT}/pair_check/ and a summary is printed
#   bash hpc/pair_check_bias.sh sealed          every sealed pair that has a file on both sides: prints TWO INTEGERS ONLY ("<pairs compared><TAB><pairs equal>"); status 1 on any inequality;
#                                               no sealed file is opened to find the cause (look at the development pairs). When the array is complete "pairs compared" is 15,680.
#                                               When it exits 0 this wrapper writes the two integers and the time to ${KN_OUT}/pair_check/sealed_pair_check_done.txt: hpc/lock_sealed_bias.sh
#                                               reads that file and locks the sealed folder only when both integers equal the number of sealed rows of the table.
# Order (main session): completeness check (hpc/missing_rows_bias.sh prints nothing), pairing check development, pairing check sealed, then the lock (hpc/lock_sealed_bias.sh lock).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
split="${1:?development|sealed}"
[[ "${split}" == development || "${split}" == sealed ]] || { echo "usage: pair_check_bias.sh development|sealed" >&2; exit 2; }
kn_load_hpc; kn_verify_sif; cd "${KN_DIR}"
if [[ "${split}" == sealed ]]; then
  out="$(kn_rscript R/kn_bias_pair_check.R design/tables/datasets_bias.tsv --split sealed)" || { echo "${out}"; exit 1; }
  echo "${out}"
  if [[ "${out}" =~ ^[0-9]+$'\t'[0-9]+$ ]]; then
    mkdir -p "${KN_OUT}/pair_check"; printf '%s\t%s\n' "${out}" "$(date --iso-8601=seconds)" > "${KN_OUT}/pair_check/sealed_pair_check_done.txt"
  fi
else
  kn_rscript R/kn_bias_pair_check.R design/tables/datasets_bias.tsv --split development
fi
