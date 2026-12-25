#!/usr/bin/env bash
# Submit one array of step 3 (and its add-hours monitor). Run on the HPC login node.
#   bash hpc/s3_submit.sh ARRAY --batch 1|2 [--time HH:MM:SS] [--mem 8G] [--array 1-20,35] [--need-hours H] [--replay pre/NAME|post/NAME]
#   ARRAY         s3_comp | s3_cal | s3_K0a | s3_K0b | s3_K0c | s3_A0s | s3_K1a | s3_K1a_wide | s3_C1 (hpc/s3_env.sh BP_ARRAYS)
#   --batch       1 = every task (tables results/step3/dev/tasks_<ARRAY>_b1.tsv), 2 = the leftovers of batch 1 (no table; they run as batch-1 rows after the maintenance). D6 amended 2026-12-05 13:45:
#                 batch 1 is submitted BEFORE the maintenance, batch 2 (and the leftovers of batch 1) only after BP_MAINT_END.
#   --array       rows to run (default: all rows of the table); a rerun of rows without a result at the next memory tier, or a replay
#   --mem         a tier: 8G 16G 32G 64G 128G 256G 512G 1000G. RC_FINAL_MEMORY=1 exactly at 1000G (the failed-fit record); batch 1
#                 before the maintenance never runs at 1000G (its rows go to step3/log/batch2_leftover.tsv instead).
#   --need-hours  the longest task the rows are expected to need (default: the longest central estimate of the rows in
#                 results/step3/dev/task_estimates.tsv); batch 1 is refused if the time left to the cap is shorter
#   --replay      write the fits to S3_DIR/replay/<pre|post>/NAME instead of S3_DIR/fits
# Rules in force (PLAN_Ver4 section 2, amended): qos xxlarge on the command line, --time at most 12:00:00, no throttle, one task per array
# element, the add-hours monitor in qos small with every array.
# BATCH 1 BEFORE THE MAINTENANCE: CAP = BP_MAINT_START - 30 min. Per-task --time = min(12:00:00, CAP - now - 30 min) (a --time given is cut to it);
#   NO --deadline (ruling of 2026-12-05 14:32). hpc/s3_run_row_capped.sh holds the cap in the task: a task that starts before the maintenance runs its
#   fit under a wall clock ending at BP_MAINT_START minus 35 min (2026-12-08 11:25) and sends its row to step3/log/batch2_leftover.tsv if 1.5 x its
#   central estimate does not fit or if it is stopped; a task that starts after the maintenance runs normally. Refused if the time left is
#   shorter than the need; the monitor is hpc/s3_monitor_capped.sh in qos small (--time at most 3 days, ending at the CAP), which never extends
#   a task past the CAP.
# AFTER THE MAINTENANCE: no cap; the monitor is the lab's (qos small, 3 days).  INSIDE the maintenance: refused.
# Simulation: BP_DRY=1 prints the sbatch commands; BP_NOW_EPOCH=<epoch> replaces the clock; BP_DIR points at a local copy (scripts/bp_batch_simulate.sh).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/s3_env.sh"; source "${here}/s3_lib_batch.sh"
bp_refuse_if_simulation dry || exit 1

array_name="${1:?usage: submit.sh ARRAY --batch 1|2 [--time HH:MM:SS] [--mem 8G] [--array LIST] [--need-hours H] [--replay NAME]}"; shift
time_limit=""; mem=""; array_list=""; need_hours=""; replay=""; batch=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --batch) batch="${2:?--batch needs 1 or 2}"; shift 2 ;;
    --time)  time_limit="${2:?--time needs a value}"; shift 2 ;;
    --mem)   mem="${2:?--mem needs a value}"; shift 2 ;;
    --array) array_list="${2:?--array needs a value}"; shift 2 ;;
    --need-hours) need_hours="${2:?--need-hours needs a value}"; shift 2 ;;
    --replay) replay="${2:?--replay needs a name}"; shift 2 ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
refuse() { echo "refused: $*" >&2; exit 1; }
[[ " ${BP_ARRAYS} " == *" ${array_name} "* ]] || { echo "unknown array ${array_name}" >&2; exit 2; }
[[ "${batch}" == 1 || "${batch}" == 2 ]] || refuse "--batch 1 or 2 is required"
[[ "${array_list}" != *%* ]] || refuse "a % throttle in --array (no throttle in this study)"
[[ -z "${replay}" || "${replay}" =~ ^(pre|post)/[A-Za-z0-9_]+$ ]] || refuse "--replay '${replay}' must match ^(pre|post)/[A-Za-z0-9_]+$"
[[ -n "${mem}" ]] || mem="$(bp_memory_of "${array_name}")"
[[ " ${BP_TIERS} " == *" ${mem} "* ]] || refuse "--mem ${mem} is not a tier (${BP_TIERS})"
if [[ "${mem}" == "1000G" ]]; then export RC_FINAL_MEMORY=1; else
  [[ "${RC_FINAL_MEMORY:-}" != "1" ]] || refuse "RC_FINAL_MEMORY=1 below the top memory tier (1000G)"
  export RC_FINAL_MEMORY=""
fi

# Slurm time as seconds, every format of sbatch --time: MM, MM:SS, HH:MM:SS, D-HH, D-HH:MM, D-HH:MM:SS.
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
time_given=0; [[ -z "${time_limit}" ]] || time_given=1
if (( time_given )); then
  secs="$(to_seconds "${time_limit}")" || exit 1
  (( secs <= 43200 )) || refuse "--time ${time_limit} is above 12:00:00 (the add-hours monitor extends running jobs)"
else
  time_limit="$(bp_time_of "${array_name}")"; secs="$(to_seconds "${time_limit}")"
fi

table="tasks_${array_name}_b${batch}.tsv"
now=$(bp_now); m0=$(bp_maint_start_epoch); m1=$(bp_maint_end_epoch); cap=$(bp_cap_epoch)
monitor_mode="lab"; monitor_time="3-00:00:00"
if (( now >= m1 )); then
  :                                                      # after the maintenance: no cap
elif (( now >= m0 )); then
  refuse "now is inside the maintenance (${BP_MAINT_START} to ${BP_MAINT_END})"
else
  [[ "${batch}" == 1 ]] || refuse "batch 2 (leftovers) only after the end of the maintenance (${BP_MAINT_END})"
  [[ "${mem}" != "1000G" ]] || refuse "batch 1 before the maintenance does not run at 1000G; list the rows with hpc/s3_leftover.sh for batch 2"
  left=$(bp_batch1_time_limit_s "${now}") || refuse "less than 35 minutes to the cap $(bp_epoch_fmt "${cap}") (maintenance start minus 30 min): nothing sensible fits"
  (( time_given )) || secs=43200                          # batch 1: the per-task time is min(12:00:00, cap - now - 30 min), not the array default
  (( secs <= left )) || { echo "note: per-task time $(bp_hms "${secs}") cut to the cap: $(bp_hms "${left}")" >&2; secs="${left}"; }
  if [[ -n "${need_hours}" ]]; then need_s=$(awk -v h="${need_hours}" 'BEGIN { printf "%d", h * 3600 }'); else
    need_s=$(bp_max_est "${table}" "${array_list}") || refuse "no estimate for ${table} (results/step3/dev/task_estimates.tsv)"; fi
  (( secs >= need_s )) || refuse "the per-task time to the cap ($(bp_hms "${secs}")) is shorter than the longest expected task at the first tier ($(bp_hms "${need_s}")); submit after the maintenance"
  time_limit="$(bp_hms "${secs}")"
  # no --deadline (ruling 3): the cap is held inside the task (hpc/s3_run_row_capped.sh: the fit runs under a wall clock ending at
  # BP_MAINT_START minus 35 min; a row that does not fit, or is stopped, goes to the leftover list)
  monitor_mode="capped"; monitor_time="$(bp_dhms "$(( cap - now > 259200 ? 259200 : cap - now ))")"   # at most 3 days (AU-12)
fi

if [[ "${BP_DRY:-0}" != 1 ]]; then bp_load_hpc; bp_verify_sif; fi
cd "${BP_DIR}"
[[ -f "results/step3/dev/${table}" ]] || refuse "the task table is missing: results/step3/dev/${table}"
[[ "${BP_DRY:-0}" == 1 || -d "${BP_LIB}/karst" ]] || refuse "the library is not built: ${BP_LIB} (run hpc/s3_submit_build.sh)"
if [[ "${BP_DRY:-0}" != 1 ]]; then   # the library must be the build of the expected source (audit M2)
  rec="$(sed -n 1p "${S3_DIR}/log/lib_s3.src_sha256" 2>/dev/null || true)"
  [[ -n "${rec}" ]] || refuse "step3/log/lib_s3.src_sha256 is missing: lib_s3 was not built by hpc/s3_build_libs.sh"
  [[ "${rec}" == "${S3_SRC_SHA256_EXPECTED}" ]] || refuse "step3/log/lib_s3.src_sha256 (${rec}) is not the expected source hash ${S3_SRC_SHA256_EXPECTED}"
fi
n=$(( $(wc -l < "results/step3/dev/${table}") - 1 ))
[[ -n "${array_list}" ]] || array_list="1-${n}"
out_root="${S3_DIR}"
if [[ -n "${replay}" ]]; then out_root="${S3_DIR}/replay/${replay}"; [[ "${BP_DRY:-0}" == 1 ]] || mkdir -p "${out_root}"; fi
[[ "${BP_DRY:-0}" == 1 ]] || mkdir -p "${S3_DIR}/log" "${S3_DIR}/logs" "${out_root}/fits"
label="bp3_${array_name}_b${batch}${replay:+_replay}"
sb=(sbatch --parsable --qos=xxlarge --time="${time_limit}" --mem="${mem}" --cpus-per-task=1
    --exclude="${BP_EXCLUDE}" --array="${array_list}" --job-name="${label}"
    --output="${S3_DIR}/logs/${array_name}_b${batch}${replay:+_replay}_%A_%a.out" --error="${S3_DIR}/logs/${array_name}_b${batch}${replay:+_replay}_%A_%a.err"
    --export="ALL,BP_TABLE=results/step3/dev/${table},BP_OUT=${out_root},RC_FINAL_MEMORY=${RC_FINAL_MEMORY:-}"
    "${BP_DIR}/hpc/s3_array_task.sh")
if [[ "${BP_DRY:-0}" == 1 ]]; then
  echo "[dry] ${sb[*]}"; array="DRY1"
else
  array=$("${sb[@]}")
fi
# Record the array first: a failure of the monitor must not leave an array without a record.
now_s="$(bp_epoch_fmt "${now}")"
if [[ "${BP_DRY:-0}" != 1 ]]; then
  printf '%s\t%s\tarray\t%s batch %s%s\t%s of %s tasks\tmem %s\ttime %s\tcap %s\n' \
    "${array}" "${now_s}" "${array_name}" "${batch}" "${replay:+ replay ${replay}}" "${array_list}" "${n}" "${mem}" "${time_limit}" "$([[ ${monitor_mode} == capped ]] && bp_epoch_fmt "${cap}" || echo none)" | tee -a "${S3_DIR}/log/jobs.tsv"
fi
if [[ "${monitor_mode}" == capped ]]; then
  monitor_cmd=(sbatch --parsable --qos=small --time="${monitor_time}" --export="ALL,BP_CAP_EPOCH=${cap},BP_ARRAY_NAME=${array_name},BP_BATCH=${batch},THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE" "${BP_DIR}/hpc/s3_monitor_capped.sh" "${array}" 3)
else
  monitor_cmd=(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ~/submit_hourly_add_hours.sh "${array}" 3)
fi
if [[ "${BP_DRY:-0}" == 1 ]]; then echo "[dry] ${monitor_cmd[*]}"; echo "[dry] per-task time ${time_limit}; cap $(bp_epoch_fmt "${cap}"); monitor ${monitor_mode} ${monitor_time}"; exit 0; fi
if ! monitor=$("${monitor_cmd[@]}") || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${array}" >> "${S3_DIR}/log/jobs.tsv"
  {
    echo "!!!!!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted !!!!!!!!"
    echo "The array ${array} is running without its monitor. Submit it by hand now:"
    echo "  ${monitor_cmd[*]}"
  } >&2
  exit 3
fi
printf '%s\t%s\tmonitor (%s)\tof %s\n' "${monitor}" "${now_s}" "${monitor_mode}" "${array}" | tee -a "${S3_DIR}/log/jobs.tsv"
