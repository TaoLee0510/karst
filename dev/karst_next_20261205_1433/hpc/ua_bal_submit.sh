#!/usr/bin/env bash
# hpc/ua_bal_submit.sh JOBNAME SCRIPT EXPORTS [ARRAY] [DEPENDENCY] -- line UA, small reading: one sbatch (qos xxlarge, 12 h, 1 CPU, 8G) with its own add-hours monitor (qos small, 3 days). Run on the login node.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."; source hpc/env.sh
mkdir -p log/UA_bal/slurm
opt=(); [[ -z "${4:-}" ]] || opt+=(--array="$4"); [[ -z "${5:-}" ]] || opt+=(--dependency="$5")
job="$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${KN_BAL_MEM:-8G}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" ${opt[@]+"${opt[@]}"} --job-name="kn2_ua_bal_$1" --output="log/UA_bal/slurm/$1_%A_%a.out" --export="ALL,$3" "$2")"
[[ "${job}" =~ ^[0-9]+$ ]] || { echo "no job id: ${job}" >&2; exit 1; }
mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="log/UA_bal/slurm/monitor_${job}_%j.out" --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "$HOME"/submit_hourly_add_hours.sh "${job}" 3)"
printf '%s\t%s\t%s\tmonitor %s\n' "$1" "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${mon}" | tee -a log/UA_bal/jobs.tsv
