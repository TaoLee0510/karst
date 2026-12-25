#!/usr/bin/env bash
# Submit hpc/single.sh from the login node (run over ssh from the Mac):
#   hpc/sb1.sh NAME MEM TIME SCRIPT [ARGS...]
set -euo pipefail
source "${RUN_CODE:-/share/lab_crd/taoli/Project/karst_dev/two_timepoint_reliability_20261122_152133/code}/hpc/env.sh"
load_hpc_environment
name="$1"; mem="$2"; limit="$3"; shift 3
mkdir -p "${RUN_LOGS}"
job=$(sbatch --parsable --exclude="${RUN_EXCLUDE}" --qos=xxlarge --ntasks=1 --cpus-per-task="${CPUS:-1}" --mem="${mem}" \
  --time="${limit}" --job-name="${name}" --output="${RUN_LOGS}/%x_%j.out" ${DEPEND:+--dependency=afterok:${DEPEND}} \
  --export="ALL,RUN_CODE=${RUN_CODE}" "${RUN_CODE}/hpc/single.sh" "$@")
job="${job%%;*}"
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${job}" "NA" "${name}" "$1" "-" "1" "${mem}" "${limit}" \
  "$(date --iso-8601=seconds)" >>"${RUN_ROOT}/jobs.tsv"
echo "job ${job} ${name}"
