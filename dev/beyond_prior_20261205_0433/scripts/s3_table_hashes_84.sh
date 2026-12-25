#!/usr/bin/env bash
# SHA-256 of the combination array's table (results/step3/dev/tasks_s3_C1_b1.tsv), of tasks_84.tsv, and of the C1 rows of results/step3/dev/task_estimates_84.tsv (W3.6m).
# Same columns as scripts/s3_table_hashes.sh (table, tasks, sha256_table, sha256_estimate_rows) plus the two files' own names; run on the Mac and on the HPC and diff.
#   bash scripts/s3_table_hashes_84.sh > results/step3/dev/table_hashes_84.tsv
set -euo pipefail
here="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum | cut -d' ' -f1; else shasum -a 256 | cut -d' ' -f1; fi; }
d="${here}/results/step3/dev"
printf 'table\ttasks\tsha256_table\tsha256_estimate_rows\n'
t=tasks_s3_C1_b1.tsv
printf '%s\t%s\t%s\t%s\n' "${t}" "$(( $(wc -l < "${d}/${t}") - 1 ))" "$(sha < "${d}/${t}")" "$(awk -F'\t' -v t="${t}" 'NR > 1 && $1 == t' "${d}/task_estimates_84.tsv" | sha)"
printf '%s\t%s\t%s\t%s\n' "tasks_84.tsv" "$(( $(wc -l < "${d}/tasks_84.tsv") - 1 ))" "$(sha < "${d}/tasks_84.tsv")" "$(sha < "${d}/task_estimates_84.tsv")"
