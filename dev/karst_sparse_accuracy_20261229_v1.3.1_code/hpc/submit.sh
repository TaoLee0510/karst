#!/usr/bin/env bash
# hpc/submit.sh --run DIR --stage S (--timing-only | --pending-only) [--dry-run]       run on the login node of RED: one short single-core listing, then sbatch
# One task per fit, one CPU, qos xxlarge (12 h), no throttle; one array per memory tier (cut at the scheduler's MaxArraySize), each with its add-hours monitor (qos small, 3 days).
# ACC_FAKE=1 (tests on the Mac): R runs natively and sbatch is only printed.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
RUN="" STAGE="" MODE="" DRY=0
while [[ $# -gt 0 ]]; do case "$1" in --run) RUN="$2"; shift 2;; --stage) STAGE="$2"; shift 2;; --timing-only|--pending-only) MODE="$1"; shift;; --dry-run) DRY=1; shift;; *) echo "unknown argument: $1" >&2; exit 2;; esac; done
[[ -n "${RUN}" && "${STAGE}" =~ ^[A-Za-z0-9][A-Za-z0-9-]*$ && -n "${MODE}" ]] || { echo "usage: submit.sh --run DIR --stage S (--timing-only | --pending-only) [--dry-run]" >&2; exit 2; }
here="$(dirname "${BASH_SOURCE[0]}")"
if [[ "${ACC_FAKE:-0}" == 1 ]]; then DRY=1; source "${here}/../scripts/acc_env.sh"; ACC_JOB_PREFIX=kn2_ua_acc131_; KN_EXCLUDE=none; acc_rscript() { Rscript --vanilla "$@"; }; max=${ACC_FAKE_MAX:-1001}
else source "${here}/red_env.sh"; kn_load_hpc; max="$(scontrol show config | awk '$1=="MaxArraySize"{print $3}')"; fi
rows="${RUN}/logs/${STAGE}_submit"; mkdir -p "${RUN}/logs/slurm" "${rows}"
version="$(ls "${RUN}/manifest/stages/${STAGE}/" | sed -n 's/^tasks[.]v\([0-9][0-9]\)[.]tsv$/\1/p' | tail -1)"; [[ -n "${version}" ]] || { echo "no task list for ${STAGE}" >&2; exit 3; }
# an array that is still queued or running holds rows that look untouched: never submit beside it
if [[ ${DRY} -eq 0 ]] && squeue -h -u "${USER}" -o '%j' | grep -qx "${ACC_JOB_PREFIX}${STAGE}"; then echo "refused: jobs of this stage are still in the queue; wait or run hpc/monitor.sh" >&2; exit 4; fi
acc_rscript "${CODE}/scripts/run.R" --run "${RUN}" validate --stage "${STAGE}"
pending="$(acc_rscript "${CODE}/scripts/run.R" --run "${RUN}" pending --stage "${STAGE}" "${MODE}")"
[[ -n "${pending}" ]] || { echo "nothing to submit"; exit 0; }
while read -r mem spec; do
  # expand the numbers, cut into blocks below MaxArraySize; an index may not reach it either, so the list is refused when it is longer
  top="$(tr ',-' '\n\n' <<< "${spec}" | sort -n | tail -1)"; [[ "${top}" -lt "${max}" ]] || { echo "refused: task number ${top} is not below MaxArraySize ${max}; split the stage" >&2; exit 4; }
  cmd=(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}G" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${spec}" --job-name="${ACC_JOB_PREFIX}${STAGE}" --output="${RUN}/logs/slurm/${STAGE}_%A_%a.out"
       --export="ALL,ACC_CODE=${CODE},RUN=${RUN},ACC_STAGE=${STAGE},ACC_VERSION=${version},ACC_MEM_GB=${mem}" "${CODE}/hpc/worker.sh")
  if [[ ${DRY} -eq 1 ]]; then echo "would run: ${cmd[*]}"; continue; fi
  job="$("${cmd[@]}")"; [[ "${job}" =~ ^[0-9]+$ ]] || { echo "no job id: ${job}" >&2; exit 1; }
  mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="${RUN}/logs/slurm/monitor_${job}_%j.out" --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "$HOME"/submit_hourly_add_hours.sh "${job}" 3)"
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${STAGE}" "${version}" "${job}" "${mem}" "${spec}" "${mon}" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" | tee -a "${RUN}/logs/jobs.tsv"
done <<< "${pending}"
