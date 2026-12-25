#!/usr/bin/env bash
# Dry run on the Mac (one task at a time; one heavy R process): rows of a step-3 table through scripts/s3_run_task.R, each run twice
# (the second must skip). Output under results/step3/dev/dryrun/out (BP_OUT).
#   bash scripts/s3_dry_run.sh TABLE ROW [ROW ...]        e.g.  bash scripts/s3_dry_run.sh results/step3/dev/tasks_s3_comp_b1.tsv 598 168
# Library: lib_s3 only (the runner stops for any other library, audit M1). DRY_DIR: where the records go (default results/step3/dev/dryrun).
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; cd "${here}"
table="${1:?table}"; shift
dry="${DRY_DIR:-${here}/results/step3/dev/dryrun}"; mkdir -p "${dry}/logs" "${dry}/out"
drv="$(cd "${here}/../driver_landscape_20261204_1610" && pwd)"
lib="${here}/lib_s3"; [[ -d "${lib}/karst" ]] || { echo "lib_s3 is not built: ${lib}" >&2; exit 1; }
export BP_BUILD_HASH="$(bash "${here}/scripts/s3_src_hash.sh")" BP_RUN_CONTEXT="dry run on the Mac, lib_s3"
export BP_LIB="${BP_LIB:-${lib}}" BP_OUT="${dry}/out" BP_DRV="${drv}"
[[ -f "${dry}/runs.tsv" ]] || printf 'table\trow\tlibrary\texit1\tseconds1\tpeak_mb1\texit2\tseconds2\tresult_unchanged\n' > "${dry}/runs.tsv"
for row in "$@"; do
  log="${dry}/logs/$(basename "${table}" .tsv)_${row}.log"
  s=$(date +%s); /usr/bin/time -l Rscript scripts/s3_run_task.R "${row}" "${table}" > "${log}" 2> "${log}.err"; e1=$?; t1=$(( $(date +%s) - s ))
  peak=$(grep "maximum resident set size" "${log}.err" | awk '{print $1/1048576}')
  out="${dry}/out/$(awk -F'\t' -v r="${row}" 'NR==1{for(i=1;i<=NF;i++) if($i=="output") o=i; next} $1==r {print $o}' "${table}")"
  h1=$( [[ -f "${out}" ]] && shasum -a 256 "${out}" | cut -d' ' -f1 || echo none )
  s=$(date +%s); Rscript scripts/s3_run_task.R "${row}" "${table}" > "${log}.2" 2>&1; e2=$?; t2=$(( $(date +%s) - s ))
  h2=$( [[ -f "${out}" ]] && shasum -a 256 "${out}" | cut -d' ' -f1 || echo none )
  printf '%s\t%s\t%s\t%d\t%d\t%s\t%d\t%d\t%s\n' "$(basename "${table}")" "${row}" "${lib}" "${e1}" "${t1}" "${peak}" "${e2}" "${t2}" "$([[ ${h1} == ${h2} ]] && echo yes || echo NO)" >> "${dry}/runs.tsv"
done
cat "${dry}/runs.tsv"
