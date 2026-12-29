#!/usr/bin/env bash
# hpc/ua_m2_second_submit_Ver3.sh -- submits one part of the second program of module M2 from the login node, in the study folder:
#   bash hpc/ua_m2_second_submit_Ver3.sh PART --mem 8G --estimate TEXT [--label ua_s3m2_YYYYMMDD] [--chunks N] [--only LIST] [--after JOBID] [--dry-run]
#   PART = tests | map | units | tables | compare. map is an array of N chunks (no throttle); --only LIST reruns those chunks at a higher
#   memory step (N unchanged). qos xxlarge, 12:00:00, 1 CPU; one add-hours monitor per job (qos small, 3 days).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
code_list=results_local/ua/code/code_set_ua_m2_second_Ver3.txt
usage="usage: ua_m2_second_submit_Ver3.sh tests|map|units|tables|compare --mem M --estimate TEXT [--label L] [--chunks N] [--only LIST] [--after ID] [--dry-run]"
part="${1:-}"; shift || true
case "${part}" in tests|map|units|tables|compare) ;; *) echo "${usage}" >&2; exit 2 ;; esac
mem=""; estimate=""; label=""; chunks=""; only=""; after=""; dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --mem) mem="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --label) label="${2:?}"; shift 2 ;;
    --chunks) chunks="${2:?}"; shift 2 ;; --only) only="${2:?}"; shift 2 ;; --after) after="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    *) echo "${usage}" >&2; exit 2 ;;
  esac
done
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/env.sh"
cd "${KN_DIR}"
[[ "${mem}" =~ ^[0-9]+G$ ]] || { echo "refused: --mem <n>G is required" >&2; exit 1; }
[[ "${part}" != tables || "${mem%G}" -ge 32 ]] || { echo "refused: the part tables needs --mem 32G or more" >&2; exit 1; }
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required" >&2; exit 1; }
if [[ "${part}" == tests ]]; then label="ua_s3m2_20260102"; else [[ "${label}" =~ ^ua_s3m2_[0-9]{8}$ ]] || { echo "refused: --label ua_s3m2_YYYYMMDD is required" >&2; exit 1; }; fi
[[ "${part}" != map || "${chunks}" =~ ^[1-9][0-9]*$ ]] || { echo "refused: map needs --chunks N" >&2; exit 1; }
[[ "$(sha256sum "${code_list}" | awk '{print $1}')" == "$(awk 'NR == 1 {print $1}' "${code_list%.txt}.sha256")" ]] || { echo "refused: the code list differs from its sha256" >&2; exit 1; }
sha256sum --quiet -c "${code_list}" || { echo "refused: the code differs from ${code_list}" >&2; exit 1; }
[[ "${label}" != ua_s3m2_20261228 && "${label}" != ua_s3m2_20260101 ]] || { echo "refused: an old label of this module, never scored" >&2; exit 1; }
logs="results_hpc/ua/${label}/second/logs"
queued="$(squeue -h -u "$(id -un)" -o '%j' | grep -Fxc "kn2_ua_m2_second_${part}" || true)"
[[ "${queued}" == 0 || -n "${after}" ]] || { echo "refused: a job of this part is in the queue" >&2; exit 1; }
array=()
[[ "${part}" != map ]] || array=(--array="${only:-1-${chunks}}")
dep=()
[[ -z "${after}" ]] || dep=(--dependency=afterok:"${after}" --kill-on-invalid-dep=yes)
if [[ ${dry} == 1 ]]; then echo "dry run, nothing submitted: ${part} ${label} mem ${mem} ${array[*]+${array[*]}}; ${estimate}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor is missing" >&2; exit 1; }
mkdir -p "${logs}"
echo "- $(date '+%Y-%m-%dT%H:%M:%S%z') ${part}: mem ${mem}; wall time limit 12:00:00; ${estimate}" >> "${logs}/estimate.txt"
export UM_PART="${part}" UM_LABEL="${label}" UM_CHUNKS="${chunks}" KN_SUPERSEDE=""
job="$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" ${array[@]+"${array[@]}"} ${dep[@]+"${dep[@]}"} \
  --job-name="kn2_ua_m2_second_${part}" --output="${KN_DIR}/${logs}/%x_%A_%a.out" --error="${KN_DIR}/${logs}/%x_%A_%a.err" --export=ALL "${KN_DIR}/hpc/ua_m2_second_job_Ver3.sh")"
[[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id: ${job}" >&2; exit 1; }
printf '%s\t%s\t%s\n' "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${part}" | tee -a "${logs}/jobs.tsv"
mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="${KN_DIR}/${logs}/monitor_${job}_%j.out" \
  --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)" || { echo "the monitor of job ${job} could not be submitted: submit it by hand" >&2; exit 3; }
printf '%s\t%s\tmonitor of %s\n' "${mon}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" | tee -a "${logs}/jobs.tsv"
