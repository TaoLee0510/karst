#!/usr/bin/env bash
# SHA-256 of every per-array task table and of its rows of results/step3/dev/task_estimates.tsv (the rows whose first column is the table's name, in file order),
# so that the tables of batch 1a (tbd_base, g1, tbo, tbd_H, tbd_var_A1, tbd_var_A0) can be checked on the HPC to be unchanged when batch 1b (tbd_B7b, tbd_X) is synced.
#   bash scripts/bp_table_hashes.sh [STUDY_DIR]       prints  table  rows  sha256_table  sha256_estimate_rows ; run it on the Mac and on the HPC and diff the output.
#   bash scripts/bp_table_hashes.sh > results/step3/dev/table_hashes.tsv     (a record to compare with later)
set -euo pipefail
here="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum | cut -d' ' -f1; else shasum -a 256 | cut -d' ' -f1; fi; }
est="${here}/results/step3/dev/task_estimates.tsv"
printf 'table\ttasks\tsha256_table\tsha256_estimate_rows\n'
for f in "${here}"/results/step3/dev/tasks_*_b[0-9]*.tsv; do
  t="$(basename "${f}")"
  n=$(( $(wc -l < "${f}") - 1 ))
  h1=$(sha < "${f}")
  h2=$(awk -F'\t' -v t="${t}" 'NR > 1 && $1 == t' "${est}" | sha)
  printf '%s\t%s\t%s\t%s\n' "${t}" "${n}" "${h1}" "${h2}"
done
