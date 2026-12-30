#!/usr/bin/env bash
# Submit a job or an array of benchmark_rc, with its add-hours monitor,
# recorded in Results/00_provenance/jobs.tsv.
#   bash Code/hpc/submit.sh NAME SCRIPT [TASK_FILE]
#     SCRIPT relative to BENCH_HOME. With TASK_FILE: one array task per line
#     after the header, no throttle. Without: one job, arguments in BENCH_ARGS.
#   Environment: CPUS (1), MEM (8G), TIME (12:00:00), DEPEND (job ids, colon
#   separated) with DEPEND_TYPE (afterany; aftercorr pairs array tasks),
#   ALFAK (dev | main), ARRAY (a range instead of all lines), NO_MONITOR=1 for a
#   short single job.
# Before every launch the static check (Code/common/check_rng.R, run locally)
# must pass; DECISIONS.md records timing evidence and resources.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
export BENCH_HOME="${BENCH_HOME:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
source "${BENCH_HOME}/Code/env/env.sh"
name=${1:?}; script=${2:?}; tf=${3:-}
[[ -f "${BENCH_HOME}/${script}" ]] || { echo "no script ${script}" >&2; exit 2; }
logs="${BENCH_HOME}/Results/00_provenance/logs"; mkdir -p "${logs}"
dep=""; [[ -z "${DEPEND:-}" ]] || dep="--dependency=${DEPEND_TYPE:-afterany}:${DEPEND}"
array=""; exports="ALL,BENCH_HOME=${BENCH_HOME},BENCH_SCRIPT=${script},ALFAK=${ALFAK:-dev}"
if [[ -n "${tf}" ]]; then
  tf=$(readlink -f "${tf}")
  n=$(( $(wc -l < "${tf}") - 1 ))
  [[ ${n} -gt 0 ]] || { echo "task table has no data rows: ${tf}" >&2; exit 2; }
  [[ "${ARRAY:-}" != *%* ]] || { echo "array concurrency throttles are not used" >&2; exit 2; }
  array="--array=${ARRAY:-0-$(( n - 1 ))}"
  exports="${exports},TASK_FILE=${tf}"
  out="${logs}/%x_%A_%a.out"
else
  [[ "${BENCH_ARGS:-}" != *,* ]] || { echo "BENCH_ARGS must not contain commas (sbatch --export splits on them)" >&2; exit 2; }
  exports="${exports},BENCH_ARGS=${BENCH_ARGS:-}"
  out="${logs}/%x_%j.out"
fi
# qos xxlarge allows at most 12 h per job; the add-hours monitor extends running tasks
t="${TIME:-12:00:00}"; IFS=: read -r th tm ts <<< "${t}"
[[ "${t}" =~ ^[0-9]+:[0-9]{2}:[0-9]{2}$ ]] && (( 10#${th} * 3600 + 10#${tm} * 60 + 10#${ts} <= 43200 )) \
  || { echo "TIME ${t}: give at most 12:00:00 (qos xxlarge); the monitor adds hours" >&2; exit 2; }
j=$(sbatch --parsable --qos="${BENCH_QOS}" --cpus-per-task="${CPUS:-1}" --mem="${MEM:-8G}" --time="${TIME:-12:00:00}" \
  ${array} ${dep} --exclude="${BENCH_EXCLUDE}" --job-name="brc_${name}" --output="${out}" \
  --export="${exports}" "${BENCH_HOME}/Code/hpc/job.sh")
m="none"; [[ "${NO_MONITOR:-0}" == 1 ]] || m=$(bench_monitor "${j}")
[[ -f "${BENCH_HOME}/Results/00_provenance/jobs.tsv" ]] || \
  printf 'job\tmonitor\tname\tscript\ttask_file\talfak\tcpus\tmem\ttime\tsubmitted\n' > "${BENCH_HOME}/Results/00_provenance/jobs.tsv"
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${j}" "${m}" "brc_${name}" "${script}" "${tf:-single}" "${ALFAK:-dev}" \
  "${CPUS:-1}" "${MEM:-8G}" "${TIME:-12:00:00}" "$(date --iso-8601=seconds)" >> "${BENCH_HOME}/Results/00_provenance/jobs.tsv"
echo "${name} ${j} monitor ${m}"
