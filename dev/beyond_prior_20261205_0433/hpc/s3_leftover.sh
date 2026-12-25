#!/usr/bin/env bash
# Record the rows of a batch-1 table that have no result as LEFTOVERS FOR BATCH 2 (D6 amended): appended to
# step3/log/batch2_leftover.tsv (columns: written, table, row, task_id, config, dataset_id, reason), once per row. NEVER a
# failed-fit record: a task without a result is simply listed; the failed-fit record exists only at 1000G after the maintenance.
#   bash hpc/s3_leftover.sh ARRAY BATCH "reason" [ROWLIST]    ROWLIST (a comma list) defaults to every missing row
# Batch 2 then runs the leftover rows after BP_MAINT_END with `submit.sh ARRAY --batch 1 --array <rows> --mem <tier>`.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/s3_env.sh"; source "${here}/s3_lib_batch.sh"
array_name="${1:?usage: leftover.sh ARRAY BATCH reason [ROWLIST]}"; batch="${2:?BATCH}"; reason="${3:?reason}"; rows="${4:-}"
[[ -n "${rows}" ]] || rows="$(bash "${here}/s3_missing_rows.sh" "${array_name}" "${batch}")"
[[ -n "${rows}" ]] || { echo "no missing rows in ${array_name} batch ${batch}"; exit 0; }
table="tasks_${array_name}_b${batch}.tsv"; out="${S3_DIR}/log/batch2_leftover.tsv"
[[ -f "${out}" ]] || printf 'written\ttable\trow\ttask_id\tconfig\tdataset_id\treason\n' > "${out}"
now_s="$(bp_epoch_fmt "$(bp_now)")"
# many tasks may append at once: serialise with flock where it exists
if command -v flock >/dev/null 2>&1; then exec 9>"${out}.lock"; flock 9; fi
awk -F'\t' -v t="${table}" -v rows="${rows}" -v now="${now_s}" -v reason="${reason}" -v out="${out}" '
  BEGIN { n = split(rows, parts, ","); for (i = 1; i <= n; i++) { if (parts[i] ~ /-/) { split(parts[i], ab, "-"); for (k = ab[1]; k <= ab[2]; k++) want[k] = 1 } else want[parts[i]] = 1 }
          while ((getline line < out) > 0) { split(line, f, "\t"); seen[f[2] "\t" f[3]] = 1 } }
  FNR == 1 { for (i = 1; i <= NF; i++) { c[$i] = i }; next }
  ($c["row"] in want) && !((t "\t" $c["row"]) in seen) { printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n", now, t, $c["row"], $c["task_id"], $c["config"], $c["dataset_id"], reason >> out; k++ }
  END { printf "listed %d rows of %s as leftovers for batch 2 (%s)\n", k, t, reason }' "${BP_DIR}/results/step3/dev/${table}"
