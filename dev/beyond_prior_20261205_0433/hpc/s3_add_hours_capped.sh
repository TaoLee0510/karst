#!/usr/bin/env bash
# One pass of the capped add-hours monitor (D6 amended, 2026-12-05 13:45). Adapted from the lab's
# add_hours_to_running_array_jobs.sh (benchmark_rc Code/rc/monitor, read only): extends RUNNING tasks of an array that have less than
# THRESHOLD_HOURS left by ADD_HOURS, but never so that the task's end passes BP_CAP_EPOCH (= BP_MAINT_START minus 30 minutes). The
# extension is cut to the whole hours that fit under the cap; a task that cannot be extended by at least one hour is LOGGED, not extended.
#   BP_CAP_EPOCH=<epoch> THRESHOLD_HOURS=3 DRY_RUN=FALSE bash hpc/s3_add_hours_capped.sh ARRAY_ID ADD_HOURS
# Log: ${S3_DIR}/log/addhours_capped.tsv (time, array task, task end, cap, hours asked, hours given, outcome). Without BP_CAP_EPOCH it
# stops (use the lab's script for batch 2, after the maintenance). `BP_NOW_EPOCH` replaces the clock in a simulation.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/s3_env.sh"; source "${here}/s3_lib_batch.sh"
bp_refuse_if_simulation sim || exit 1
ARRAY_ID="${1:?usage: add_hours_capped.sh ARRAY_ID ADD_HOURS}"; ADD_HOURS="${2:?ADD_HOURS}"
: "${BP_CAP_EPOCH:?BP_CAP_EPOCH is not set: the capped monitor is for batch 1 only}"
THRESHOLD_HOURS="${THRESHOLD_HOURS:-3}"; DRY_RUN="${DRY_RUN:-TRUE}"; AUTO_CONFIRM="${AUTO_CONFIRM:-TRUE}"
for v in "${ARRAY_ID}" "${ADD_HOURS}" "${THRESHOLD_HOURS}"; do [[ "$v" =~ ^[0-9]+$ ]] || { echo "not a whole number: $v" >&2; exit 1; }; done
is_true() { case "$1" in TRUE|true|1|yes|YES) return 0 ;; *) return 1 ;; esac; }
time_to_seconds() {
  local value="$1" days=0 rest="$1" a="" b="" c="" h=0 m=0 s=0
  case "${value}" in ""|N/A|UNLIMITED|NOT_SET|INVALID) return 1 ;; esac
  if [[ "${rest}" == *-* ]]; then days="${rest%%-*}"; rest="${rest#*-}"; fi
  IFS=: read -r a b c <<< "${rest}"
  if [[ -n "${c}" ]]; then h="${a}"; m="${b}"; s="${c}"; elif [[ -n "${b}" ]]; then m="${a}"; s="${b}"; else s="${a}"; fi
  for p in "${days}" "${h}" "${m}" "${s}"; do [[ "${p}" =~ ^[0-9]+$ ]] || return 1; done
  echo $(( 10#${days} * 86400 + 10#${h} * 3600 + 10#${m} * 60 + 10#${s} ))
}
log="${S3_DIR}/log/addhours_capped.tsv"; mkdir -p "${S3_DIR}/log"
[[ -f "${log}" ]] || printf 'time\tarray_task\ttask_end\tcap\thours_asked\thours_given\toutcome\n' >> "${log}"
now=$(bp_now); threshold_s=$(( 10#${THRESHOLD_HOURS} * 3600 ))
seen=0; extended=0; cut=0; refused=0
while IFS='|' read -r task left; do
  [[ -n "${task}" ]] || continue
  seen=$((seen + 1))
  left_s=$(time_to_seconds "${left}") || { echo "SKIP: ${task} TimeLeft=${left} not parseable"; continue; }
  (( left_s < threshold_s )) || continue
  end=$(( now + left_s )); room=$(( BP_CAP_EPOCH - end )); give=${ADD_HOURS}
  if (( room < 3600 )); then
    printf '%s\t%s\t%s\t%s\t%s\t0\tNOT EXTENDED (task end within one hour of the cap)\n' "$(bp_epoch_fmt "${now}")" "${task}" "$(bp_epoch_fmt "${end}")" "$(bp_epoch_fmt "${BP_CAP_EPOCH}")" "${ADD_HOURS}" >> "${log}"
    echo "CANNOT EXTEND: ${task} ends $(bp_epoch_fmt "${end}"), cap $(bp_epoch_fmt "${BP_CAP_EPOCH}")"; refused=$((refused + 1)); continue
  fi
  outcome="extended"
  if (( give * 3600 > room )); then give=$(( room / 3600 )); outcome="extended, CUT to fit under the cap"; cut=$((cut + 1)); fi
  jobid=$(scontrol show job "${task}" | awk 'NR == 1 { for (i = 1; i <= NF; i++) if ($i ~ /^JobId=/) { sub(/^JobId=/, "", $i); print $i; exit } }')
  [[ "${jobid}" =~ ^[0-9]+$ ]] || { printf '%s\t%s\t%s\t%s\t%s\t0\tNOT EXTENDED (internal JobId not numeric: the last task of an array)\n' "$(bp_epoch_fmt "${now}")" "${task}" "$(bp_epoch_fmt "${end}")" "$(bp_epoch_fmt "${BP_CAP_EPOCH}")" "${ADD_HOURS}" >> "${log}"; refused=$((refused + 1)); continue; }
  echo "ADD: ${task} JobId=${jobid} TimeLeft=${left} +${give}h (asked ${ADD_HOURS}h; ${outcome})"
  if is_true "${DRY_RUN}"; then echo "  dry-run: printf 'y\\n' | s-add-job-hours ${jobid} ${give}"
  elif is_true "${AUTO_CONFIRM}"; then printf 'y\n' | s-add-job-hours "${jobid}" "${give}"
  else s-add-job-hours "${jobid}" "${give}"; fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$(bp_epoch_fmt "${now}")" "${task}" "$(bp_epoch_fmt "$(( end + give * 3600 ))")" "$(bp_epoch_fmt "${BP_CAP_EPOCH}")" "${ADD_HOURS}" "${give}" "${outcome}$(is_true "${DRY_RUN}" && echo ' (dry run)')" >> "${log}"
  extended=$((extended + 1))
done < <(squeue -h -r -j "${ARRAY_ID}" -t RUNNING -o "%i|%L")
echo "Done. running_tasks_seen: ${seen}; extended: ${extended} (cut to the cap: ${cut}); could not extend: ${refused}"
