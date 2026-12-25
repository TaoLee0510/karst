#!/usr/bin/env bash
# The manual memory rule of the ruling of 2026-12-05 16:23, made a report: after an array has ended, every row WITHOUT a result file is listed with its Slurm state,
# MaxRSS and ReqMem and the ratio MaxRSS / ReqMem; a ratio >= 0.8 is flagged MEMORY (the cluster slows a task at its memory limit instead of killing it, so such a row can
# end as TIMEOUT or without a result). Flagged rows are resubmitted by hand at the next tier:  bash hpc/s3_submit.sh ARRAY --batch 1 --array <rows> --mem <next tier>
# (before the maintenance only if they can end before the cap; else they are leftovers with reason "memory (throttled)"). The median MaxRSS / ReqMem of the array is printed too.
#   bash hpc/s3_memory_report.sh ARRAY BATCH JOBID [ROOT]       writes ${S3_DIR}/actual/ARRAY_memory_JOBID.tsv (never overwritten) and prints it
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/s3_env.sh"
array_name="${1:?usage: s3_memory_report.sh ARRAY BATCH JOBID [ROOT]}"; batch="${2:?BATCH}"; jobid="${3:?JOBID}"; root="${4:-${S3_DIR}}"
[[ "${jobid}" =~ ^[0-9]+$ ]] || { echo "refused: job id '${jobid}'" >&2; exit 2; }
mkdir -p "${S3_DIR}/actual"; out="${S3_DIR}/actual/${array_name}_memory_${jobid}.tsv"
[[ ! -e "${out}" ]] || { echo "refused: ${out} exists (never overwritten)" >&2; exit 1; }
missing="$(bash "${here}/s3_missing_rows.sh" "${array_name}" "${batch}" "${root}")"
tmp="$(mktemp)"; trap 'rm -f "${tmp}"' EXIT
sacct -j "${jobid}" -P -n --format=JobID,State,MaxRSS,ReqMem,Elapsed > "${tmp}"
awk -F'|' -v rows="${missing}" '
  function mb(x,   v, u) { if (x == "" ) return -1; u = x; sub(/^[0-9.]+/, "", u); v = x + 0; gsub(/[A-Za-z]+$/, "", x); v = x + 0
    if (u ~ /^[Kk]/) return v / 1024; if (u ~ /^[Mm]/) return v; if (u ~ /^[Gg]/) return v * 1024; if (u ~ /^[Tt]/) return v * 1024 * 1024; return v / 1048576 }
  BEGIN { n = split(rows, parts, ","); for (i = 1; i <= n; i++) { if (parts[i] ~ /-/) { split(parts[i], ab, "-"); for (k = ab[1]; k <= ab[2]; k++) want[k] = 1 } else if (parts[i] != "") want[parts[i]] = 1 }
          print "row\tstate\tmaxrss_mb\treqmem_mb\tratio\tflag\telapsed" }
  { id = $1; row = id; sub(/^[0-9]+_/, "", row); step = ""; if (row ~ /\./) { step = row; sub(/^[0-9]+\./, "", step); sub(/\..*$/, "", row) }
    if (id ~ /\.batch$/) { rss[row] = mb($3); next } if (id ~ /\./) next
    state[row] = $2; req[row] = mb($4); el[row] = $5 }
  END { for (r in want) { ratio = (rss[r] > 0 && req[r] > 0) ? rss[r] / req[r] : -1
      printf "%s\t%s\t%.0f\t%.0f\t%.2f\t%s\t%s\n", r, (r in state ? state[r] : "no sacct record"), rss[r], req[r], ratio, (ratio >= 0.8 ? "MEMORY" : ""), el[r] } }' "${tmp}" | sort -n > "${out}"
cat "${out}"
awk -F'\t' 'NR > 1 && $5 >= 0.8 { m = m (m == "" ? "" : ",") $1 } END { print (m == "" ? "no row flagged (MaxRSS / ReqMem >= 0.8)" : "flagged rows: " m) }' "${out}"
awk -F'|' '$1 ~ /\.batch$/ { x = $3; u = x; sub(/^[0-9.]+/, "", u); gsub(/[A-Za-z]+$/, "", x); v = x + 0; if (u ~ /^[Kk]/) v /= 1024; else if (u ~ /^[Gg]/) v *= 1024; if (v > 0) print v }' "${tmp}" | sort -n | awk '{ a[NR] = $1 } END { if (NR) printf "median MaxRSS of the array: %.0f MB (%d tasks)\n", a[int((NR + 1) / 2)], NR }'
