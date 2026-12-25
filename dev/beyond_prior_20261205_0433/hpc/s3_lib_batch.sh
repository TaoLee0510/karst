# Batch logic of step 3: step 1's lib_batch.sh (cap, maintenance, time limits; sourced unchanged) with bp_max_est reading step 3's estimates.
_s3_here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${_s3_here}/lib_batch.sh"
# The longest central estimate (seconds) of rows in a table: bp_max_est TABLE [ROWLIST]. Reads results/step3/dev/task_estimates.tsv (table, row, task_id, est_c, est_u)
# and, when it exists, task_estimates_84.tsv (the same columns; the combination array s3_C1 of section 8.4, W3.6m).
bp_max_est() {
  local table="$1" rows="${2:-}" est="${BP_DIR}/${S3_TABLES}/task_estimates.tsv" est84="${BP_DIR}/${S3_TABLES}/task_estimates_84.tsv"
  [[ -f "${est}" ]] || { echo "no ${est}" >&2; return 1; }
  [[ -f "${est84}" ]] || est84=""
  awk -F'\t' -v t="${table}" -v rows="${rows}" '
    BEGIN { n = split(rows, parts, ","); for (i = 1; i <= n; i++) { if (parts[i] ~ /-/) { split(parts[i], ab, "-"); lo[i] = ab[1]; hi[i] = ab[2] } else { lo[i] = parts[i]; hi[i] = parts[i] } } }
    FNR == 1 { next }
    $1 != t { next }
    { ok = (rows == ""); for (i = 1; !ok && i <= n; i++) if ($2 + 0 >= lo[i] + 0 && $2 + 0 <= hi[i] + 0) ok = 1
      if (ok && $4 + 0 > m) m = $4 + 0 }
    END { printf "%d\n", m + 0.999 }' "${est}" ${est84:+"${est84}"}
}
