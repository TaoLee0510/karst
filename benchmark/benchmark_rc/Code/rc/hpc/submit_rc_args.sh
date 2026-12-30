#!/usr/bin/env bash
# Submit one job of an rc / Kester / patch script with free-form arguments
# (Code/hpc/rc_job.sh with RC_ARGS), with its add-hours monitor; recorded in
# RC_RESULTS/logs/jobs.tsv.
#   bash Code/hpc/submit_rc_args.sh NAME SCRIPT "ARG ..."      SCRIPT relative to Code/
#     CPUS, MEM (16G), TIME (08:00:00), DEPEND, KARST_LIB override.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/rc_env.sh"
name=${1:?}; script=${2:?}; args=${3:?}
mkdir -p "${RC_RESULTS}/logs"
# benchmark_rc: afterok by default (DEPEND_TYPE=afterany to start after a failure too)
dep=""; [[ -z "${DEPEND:-}" ]] || dep="--dependency=${DEPEND_TYPE:-afterok}:${DEPEND}"
# qos xxlarge allows at most 12 h per job; the add-hours monitor extends running tasks
t="${TIME:-08:00:00}"; IFS=: read -r th tm ts <<< "${t}"
[[ "${t}" =~ ^[0-9]+:[0-9]{2}:[0-9]{2}$ ]] && (( 10#${th} * 3600 + 10#${tm} * 60 + 10#${ts} <= 43200 )) \
  || { echo "TIME ${t}: give at most 12:00:00 (qos xxlarge); the monitor adds hours" >&2; exit 2; }
j=$(sbatch --parsable --qos="${RC_QOS}" --cpus-per-task="${CPUS:-1}" --mem="${MEM:-16G}" --time="${TIME:-08:00:00}" \
  ${dep} --exclude="${RC_EXCLUDE}" --job-name="rc_${name}" --output="${RC_RESULTS}/logs/%x_%j.out" \
  --export=ALL,RC_HOME="${RC_HOME}",RC_RESULTS="${RC_RESULTS}",RC_UPSTREAM="${RC_UPSTREAM}",RC_SCRIPT="${script}",RC_ARGS="${args}",OR_CORES="${CPUS:-1}" \
  "${RC_CODE}/hpc/rc_job.sh")
m=$(rc_monitor "${j}")
printf '%s\t%s\t%s\t%s\t%s\t%s\n' "${j}" "${m}" "rc_${name}" "${script}" "args" "$(date --iso-8601=seconds)" >> "${RC_RESULTS}/logs/jobs.tsv"
# benchmark_rc: also in the round-wide registry Results/00_provenance/jobs.tsv
R0="${RC_HOME}/Results/00_provenance/jobs.tsv"
[[ -s "${R0}" ]] || printf 'job\tmonitor\tname\tscript\ttask_file\talfak\tcpus\tmem\ttime\tsubmitted\n' > "${R0}"
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${j}" "${m}" "rc_${name}" "${script}" "args: ${args}" dev "${CPUS:-1}" "${MEM:-16G}" \
  "${TIME:-08:00:00}" "$(date --iso-8601=seconds)" >> "${R0}"
echo "${name} ${j} monitor ${m}"
