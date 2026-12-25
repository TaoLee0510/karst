#!/usr/bin/env bash
# Dry run on the Mac (one task at a time): the rows of results/step1/dryrun/rows.tsv through scripts/run_task.R, each
# run twice (the second must skip: "never overwrites"). One heavy R process.
#   bash scripts/bp_dry_run.sh [FAMILY ...]     default: every family; families that need the variant patches run only if
#                                               lib_bp exists (BP_LIB), the others run with BP_LIB (default lib_bp if built,
#                                               else the driver study's lib_known, which holds `driver_chromosomes` only)
# Writes results/step1/dryrun/out (results and sidecars), logs/, and appends to runs.tsv:
#   family, array, row, dataset_id, library, exit1, seconds1, peak_mb1 (/usr/bin/time -l), exit2, seconds2, result_unchanged
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${here}"
drv="$(cd "${here}/../driver_landscape_20261204_1610" && pwd)"
dry="${here}/results/step1/dryrun"; mkdir -p "${dry}/logs" "${dry}/out"
rows="${dry}/rows.tsv"
if [[ -n "${BP_LIB:-}" ]]; then lib="${BP_LIB}"; elif [[ -d "${here}/lib_bp/karst" ]]; then lib="${here}/lib_bp"; else lib="${drv}/lib_known"; fi
lib_bp_built=0; [[ -d "${here}/lib_bp/karst" ]] && lib_bp_built=1
echo "library: ${lib} (lib_bp built: ${lib_bp_built})"
export BP_LIB="${lib}" BP_OUT="${dry}/out" BP_DRV="${drv}" BP_BUILD_HASH="$(bash "${here}/scripts/bp_src_hash.sh")" BP_RUN_CONTEXT="dry run on the Mac"
want=("$@")
[[ -f "${dry}/runs.tsv" ]] || printf 'family\tarray\trow\tdataset_id\tlibrary\texit1\tseconds1\tpeak_mb1\texit2\tseconds2\tresult_unchanged\n' > "${dry}/runs.tsv"
tail -n +2 "${rows}" | while IFS=$'\t' read -r family array batch config row task_id dataset_id base_seconds needs_patch; do
  if [[ ${#want[@]} -gt 0 ]]; then [[ " ${want[*]} " == *" ${family} "* ]] || continue; fi
  if [[ "${needs_patch}" == "TRUE" && "${lib_bp_built}" == 0 ]]; then
    printf '%s\t%s\t%s\t%s\t%s\tNOT RUN (needs lib_bp)\t\t\t\t\t\n' "${family}" "${array}" "${row}" "${dataset_id}" "${lib}" >> "${dry}/runs.tsv"; continue
  fi
  table="results/step1/tasks_${array}_b${batch}.tsv"
  log="${dry}/logs/${array}_${row}.log"
  s=$(date +%s)
  /usr/bin/time -l Rscript scripts/run_task.R "${row}" "${table}" > "${log}" 2> "${log}.err"; e1=$?
  t1=$(( $(date +%s) - s ))
  peak=$(grep "maximum resident set size" "${log}.err" | awk '{print $1/1048576}')
  out="${dry}/out/$(awk -F'\t' -v r="${row}" 'NR==1{for(i=1;i<=NF;i++) if($i=="output") o=i; next} $1==r {print $o}' "${table}")"
  h1=$( [[ -f "${out}" ]] && shasum -a 256 "${out}" | cut -d' ' -f1 || echo none )
  s=$(date +%s)
  Rscript scripts/run_task.R "${row}" "${table}" > "${log}.2" 2>&1; e2=$?
  t2=$(( $(date +%s) - s ))
  h2=$( [[ -f "${out}" ]] && shasum -a 256 "${out}" | cut -d' ' -f1 || echo none )
  printf '%s\t%s\t%s\t%s\t%s\t%d\t%d\t%s\t%d\t%d\t%s\n' "${family}" "${array}" "${row}" "${dataset_id}" "${lib}" "${e1}" "${t1}" "${peak}" "${e2}" "${t2}" "$([[ ${h1} == ${h2} ]] && echo yes || echo NO)" >> "${dry}/runs.tsv"
done
cat "${dry}/runs.tsv"
