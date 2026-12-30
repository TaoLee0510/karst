#!/usr/bin/env bash
# Submit one job of a dev script with free-form arguments, plus its monitor.
#   dev/hpc/submit_args.sh SCRIPT MEM TIME ["ARG ..."]      SCRIPT relative to DEV_REPO
# Env: DEV_LIB, DEV_RESULTS, DEPEND (job ids, afterok; DEPEND_TYPE), JOB_NAME.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/env.sh"
load_hpc_environment
script="$1"; mem="$2"; limit="$3"; args="${4:-}"
# benchmark_rc: qos xxlarge allows at most 12 h per job; the monitor extends running jobs
IFS=: read -r th tm ts <<< "${limit}"
[[ "${limit}" =~ ^[0-9]+:[0-9]{2}:[0-9]{2}$ ]] && (( 10#${th} * 3600 + 10#${tm} * 60 + 10#${ts} <= 43200 )) \
  || { echo "time ${limit}: give at most 12:00:00 (qos xxlarge)" >&2; exit 2; }
name="${JOB_NAME:-dev_$(basename "${script}" .R)}"
mkdir -p "${DEV_RESULTS}/logs"
dep=(); [[ -z "${DEPEND:-}" ]] || dep=(--dependency="${DEPEND_TYPE:-afterok}:${DEPEND}")  # benchmark_rc: afterok by default
job=$(sbatch --parsable ${dep[@]+"${dep[@]}"} --exclude="${DEV_EXCLUDE}" --qos="${RC_QOS}" --ntasks=1 --cpus-per-task=1 --mem="${mem}" \
  --time="${limit}" --job-name="${name}" --output="${DEV_RESULTS}/logs/%x_%j.out" \
  --export="ALL,RC_HOME=${RC_HOME},RC_RESULTS=${RC_RESULTS},RC_UPSTREAM=${RC_UPSTREAM},DEV_RESULTS=${DEV_RESULTS},DEV_LIB=${DEV_LIB},SCRIPT=${script},SCRIPT_ARGS=${args}" \
  "${DEV_REPO}/dev/hpc/args_task.sh")
monitor=$(rc_monitor "${job}" 2>/dev/null || echo NA)
printf '%s\t%s\t%s\t%s\t%s\t%s\n' "${job}" "${monitor}" "${name}" "${script}" "${args}" "$(date --iso-8601=seconds)" >>"${DEV_RESULTS}/jobs.tsv"
# benchmark_rc: also in the round-wide registry Results/00_provenance/jobs.tsv
R0="${RC_HOME}/Results/00_provenance/jobs.tsv"
[[ -s "${R0}" ]] || printf 'job\tmonitor\tname\tscript\ttask_file\talfak\tcpus\tmem\ttime\tsubmitted\n' > "${R0}"
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${job}" "${monitor}" "${name}" "${script}" "args: ${args}" dev 1 "${mem}" "${limit}" \
  "$(date --iso-8601=seconds)" >> "${R0}"
echo "job ${job} (${script}, lib ${DEV_LIB}); monitor ${monitor}"
