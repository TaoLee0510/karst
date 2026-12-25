#!/usr/bin/env bash
# Run a task table locally in chunks of 40 rows, WORKERS processes at once.
#   dev/phase0/run_local.sh SCRIPT TASK_FILE [WORKERS]
set -euo pipefail
script="$1"; table="$2"; workers="${3:-6}"
n=$(($(wc -l <"${table}") - 1))
seq 1 40 "${n}" | xargs -P "${workers}" -I{} sh -c 'Rscript '"${script}"' '"${table}"' {}-$(( {} + 39 ))'
