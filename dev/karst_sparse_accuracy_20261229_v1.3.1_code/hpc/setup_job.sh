#!/usr/bin/env bash
# hpc/setup_job.sh -- on a compute node of RED: make the run folder from the copied export and build the three profiles (one after the other on one CPU). Submitted once per run:
#   sbatch --qos=xxlarge --time=02:00:00 --mem=8G --cpus-per-task=1 --job-name=kn2_ua_acc131_setup --export=ALL,ACC_CODE=...,RUN=...,ACC_EXPORT_TAR=...,ACC_EXPORT_SHA256=... hpc/setup_job.sh
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "${ACC_CODE:?}/scripts/study.sh"
[[ "${ACC_SITE}" == red ]] || { echo "this script runs on RED only" >&2; exit 4; }
bash "${CODE}/scripts/bootstrap.sh" --run "${RUN:?}" --base "${BASE}" --new
source "${CODE}/hpc/red_env.sh"; kn_load_hpc; kn_verify_sif
LOCAL="$(mktemp -d "${TMPDIR:-/tmp}/acc131_build.XXXXXX")"; trap 'rm -rf "${LOCAL:?}"' EXIT
export APPTAINERENV_ACC_LOCAL="${LOCAL}" APPTAINERENV_ACC_CODE="${CODE}" APPTAINERENV_RUN="${RUN}"
apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${RUN}" --bind "${CODE}:${CODE}:ro" --bind "${RESULTS}:${RESULTS}" --bind "${OLD}:${OLD}:ro" --bind "${LOCAL}:${LOCAL}" "${KN_SIF}" /bin/bash -c '
  set -e
  [ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
  bin="$(dirname "'"${KN_RSCRIPT}"'")"; export ACC_R="${bin}/R" ACC_RSCRIPT="${bin}/Rscript"
  for p in baseline patched-off research; do bash "${ACC_CODE}/scripts/build.sh" --run "${RUN}" --profiles "${p}"; done'
