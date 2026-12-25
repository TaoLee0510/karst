#!/usr/bin/env bash
# Rows of an array's task table whose result file does not exist yet (a task that ran out of memory, was killed, was not started because
# it would not end before the cap, or was stopped at the wall-clock limit, leaves none). Prints them as a comma list for hpc/s3_submit.sh --array.
#   bash hpc/s3_missing_rows.sh ARRAY BATCH [ROOT]     ROOT: S3_DIR (default) or a replay folder
# Reads columns row and output of results/step3/dev/tasks_<ARRAY>_b<BATCH>.tsv. Prints nothing when none is missing.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/s3_env.sh"
array_name="${1:?usage: missing_rows.sh ARRAY BATCH [ROOT]}"; batch="${2:?BATCH}"; root="${3:-${S3_DIR}}"
table="${BP_DIR}/results/step3/dev/tasks_${array_name}_b${batch}.tsv"
[[ -f "${table}" ]] || { echo "no task table ${table}" >&2; exit 1; }
awk -F'\t' -v root="${root}" '
  NR == 1 { for (i = 1; i <= NF; i++) { if ($i == "row") r = i; if ($i == "output") o = i }; next }
  { cmd = "test -e \"" root "/" $o "\""; if (system(cmd) != 0) { out = out (out == "" ? "" : ",") $r } }
  END { print out }' "${table}"
