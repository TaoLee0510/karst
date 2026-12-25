#!/usr/bin/env bash
# Submit the array of one fit type (and its add-hours monitor). Run on the HPC login node, and only
# after Tao's go-ahead (gate G1a).
#   bash hpc/submit.sh FIT_TYPE [--sens1pct] [--time HH:MM:SS] [--mem 8G] [--array 1-20,35]
#   FIT_TYPE   karst_default | karst_known | alfak
#   --sens1pct the sensitivity set's task table (tasks_<fit_type>_sens1pct.tsv)
#   --array    rows to run (default: all rows of the table); for a rerun of failed rows at more memory
# One task per array element, qos xxlarge, no throttle, at most 12 h (the monitor adds hours).
# Memory and time default to the resource table's proposal (hpc/env.sh). RC_FINAL_MEMORY=1 only at the
# top memory tier (a task that runs out of memory then records a failed fit).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/env.sh"

fit_type="${1:?usage: submit.sh FIT_TYPE [--sens1pct] [--time HH:MM:SS] [--mem 8G] [--array LIST]}"; shift
suffix=""; time_limit=""; mem=""; array_list=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --sens1pct) suffix="_sens1pct"; shift ;;
    --time)  time_limit="${2:?--time needs a value}"; shift 2 ;;
    --mem)   mem="${2:?--mem needs a value}"; shift 2 ;;
    --array) array_list="${2:?--array needs a value}"; shift 2 ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
[[ "${array_list}" != *%* ]] || { echo "refused: a % throttle in --array (no throttle in this study)" >&2; exit 1; }
dl_lib_of "${fit_type}" >/dev/null || { echo "unknown fit type ${fit_type}" >&2; exit 2; }
[[ -n "${time_limit}" ]] || time_limit="$(dl_time_of "${fit_type}")"
[[ -n "${mem}" ]] || mem="$(dl_memory_of "${fit_type}")"

# Slurm time as seconds, every format of sbatch --time: MM, MM:SS, HH:MM:SS, D-HH, D-HH:MM, D-HH:MM:SS.
# Without a day prefix the first field is minutes (MM, MM:SS) or hours (HH:MM:SS); after "D-" the fields
# are HH, HH:MM, HH:MM:SS. Anything else is refused. Refuse anything above 12:00:00 below.
to_seconds() {
  local t="$1" d=0 a b c rest
  [[ "${t}" =~ ^([0-9]+-)?[0-9]+(:[0-9]+){0,2}$ ]] || { echo "unreadable --time ${t}" >&2; return 1; }
  if [[ "${t}" == *-* ]]; then
    d="${t%%-*}"; rest="${t#*-}"
    IFS=: read -r a b c <<< "${rest}"
    echo $(( 10#${d} * 86400 + 10#${a} * 3600 + 10#${b:-0} * 60 + 10#${c:-0} ))
  else
    IFS=: read -r a b c <<< "${t}"
    if [[ -n "${c:-}" ]]; then echo $(( 10#${a} * 3600 + 10#${b} * 60 + 10#${c} ))
    elif [[ -n "${b:-}" ]]; then echo $(( 10#${a} * 60 + 10#${b} ))
    else echo $(( 10#${a} * 60 )); fi
  fi
}
secs="$(to_seconds "${time_limit}")" || exit 1
(( secs <= 43200 )) || { echo "refused: --time ${time_limit} is above 12:00:00 (the add-hours monitor extends running jobs)" >&2; exit 1; }

dl_load_hpc
dl_verify_sif
cd "${DL_DIR}"
table="results/step1/tasks_${fit_type}${suffix}.tsv"
[[ -f "${table}" ]] || { echo "the task table is missing: ${table}" >&2; exit 1; }
lib="$(dl_lib_of "${fit_type}")"
[[ "${lib}" == image || -d "${lib}/karst" ]] || { echo "the library is not built: ${lib} (run hpc/build_libs.sh)" >&2; exit 1; }
n=$(( $(wc -l < "${table}") - 1 ))
[[ -n "${array_list}" ]] || array_list="1-${n}"
mkdir -p log logs "results/step1/fits/${fit_type}"

array=$(sbatch --parsable --qos=xxlarge --time="${time_limit}" --mem="${mem}" --cpus-per-task=1 \
  --exclude="${DL_EXCLUDE}" --array="${array_list}" --job-name="dl_${fit_type}${suffix}" \
  --output="${DL_DIR}/logs/${fit_type}${suffix}_%A_%a.out" --error="${DL_DIR}/logs/${fit_type}${suffix}_%A_%a.err" \
  --export=ALL,DL_FIT_TYPE="${fit_type}",DL_TABLE="${table}",RC_FINAL_MEMORY="${RC_FINAL_MEMORY:-}" \
  "${DL_DIR}/hpc/array_task.sh")
# Record the array first: a failure of the monitor must not leave an array without a record.
now="$(date --iso-8601=seconds)"
printf '%s\t%s\tarray\t%s%s\t%s of %s tasks\tmem %s\ttime %s\n' \
  "${array}" "${now}" "${fit_type}" "${suffix}" "${array_list}" "${n}" "${mem}" "${time_limit}" | tee -a "${DL_DIR}/log/jobs.tsv"
monitor_cmd="sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ~/submit_hourly_add_hours.sh ${array} 3"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ~/submit_hourly_add_hours.sh "${array}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now}" "${array}" >> "${DL_DIR}/log/jobs.tsv"
  {
    echo "!!!!!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted !!!!!!!!"
    echo "The array ${array} is running without its monitor. Submit it by hand now:"
    echo "  ${monitor_cmd}"
  } >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\n' "${monitor}" "${now}" "${array}" | tee -a "${DL_DIR}/log/jobs.tsv"
