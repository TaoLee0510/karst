#!/usr/bin/env bash
# Submit a job or an array of round review_2026_12, with its add-hours
# monitor, recorded in logs/jobs.tsv.
#   bash hpc/submit.sh NAME SCRIPT [TASK_FILE]
#     SCRIPT relative to the round's folder. With TASK_FILE: one array task
#     per line after the header, no throttle. Without: one job, arguments in
#     RV_ARGS.
#   Environment: CPUS (1), MEM (8G), TIME (08:00:00), DEPEND (job ids, colon
#   separated) with DEPEND_TYPE (afterany; aftercorr pairs array tasks), ALFAK (dev | main), ARRAY (a range instead of all
#   lines), NO_MONITOR=1 for a short single job.
# Time and record every array before submission. The user's standing approval
# covers the recommended arrays, with no concurrency throttle (DECISIONS.md).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
export ROUND_HOME="${ROUND_HOME:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${ROUND_HOME}/env/round_env.sh"
name=${1:?}; script=${2:?}; tf=${3:-}
mkdir -p "${ROUND_HOME}/logs"
dep=""; [[ -z "${DEPEND:-}" ]] || dep="--dependency=${DEPEND_TYPE:-afterany}:${DEPEND}"
array=""; exports="ALL,ROUND_HOME=${ROUND_HOME},RV_SCRIPT=${script},ALFAK=${ALFAK:-dev}"
if [[ -n "${tf}" ]]; then
  tf=$(readlink -f "${tf}")
  n=$(( $(wc -l < "${tf}") - 1 ))
  [[ ${n} -gt 0 ]] || { echo "task table has no data rows: ${tf}" >&2; exit 2; }
  [[ "${ARRAY:-}" != *%* ]] || { echo "array concurrency throttles are disabled for this round" >&2; exit 2; }
  array="--array=${ARRAY:-0-$(( n - 1 ))}"
  exports="${exports},TASK_FILE=${tf}"
  out="${ROUND_HOME}/logs/%x_%A_%a.out"
else
  [[ "${RV_ARGS:-}" != *,* ]] || { echo "RV_ARGS must not contain commas (sbatch --export splits on them)" >&2; exit 2; }
  exports="${exports},RV_ARGS=${RV_ARGS:-}"
  out="${ROUND_HOME}/logs/%x_%j.out"
fi
# qos xxlarge allows at most 12 h per job; the add-hours monitor extends running tasks
t="${TIME:-08:00:00}"; IFS=: read -r th tm ts <<< "${t}"
[[ "${t}" =~ ^[0-9]+:[0-9]{2}:[0-9]{2}$ ]] && (( 10#${th} * 3600 + 10#${tm} * 60 + 10#${ts} <= 43200 )) \
  || { echo "TIME ${t}: give at most 12:00:00 (qos xxlarge); the monitor adds hours" >&2; exit 2; }
j=$(sbatch --parsable --qos="${ROUND_QOS}" --cpus-per-task="${CPUS:-1}" --mem="${MEM:-8G}" --time="${TIME:-08:00:00}" \
  ${array} ${dep} --exclude="${ROUND_EXCLUDE}" --job-name="rv_${name}" --output="${out}" \
  --export="${exports}" "${ROUND_HOME}/hpc/job.sh")
m="none"; [[ "${NO_MONITOR:-0}" == 1 ]] || m=$(round_monitor "${j}")
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${j}" "${m}" "rv_${name}" "${script}" "${tf:-single}" "${ALFAK:-dev}" "$(date --iso-8601=seconds)" >> "${ROUND_HOME}/logs/jobs.tsv"
echo "${name} ${j} monitor ${m}"
