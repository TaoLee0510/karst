#!/usr/bin/env bash
# One task of a stage-2 array (step RUN-2). Copied from hpc/array_task.sh (sha256 d1ae48f5..., not edited); changes:
# the script (R/kn_run2_task.R, or R/kn_run2_truth.R for KN_RUN2_KIND=truth), the task number = SLURM_ARRAY_TASK_ID +
# KN_ARRAY_OFFSET (arrays cut below the Slurm limits), the stage-2 settings passed into the container, and no retry for
# the exit codes that are not a container start (3 input missing, 4 out of memory in R, 5 guard refusal).
# Environment (hpc/run2_submit.sh, --export=ALL): KN_CODE_HASH KN_TABLE KN_ARRAY_OFFSET KN_RUN2_KIND KN_RUN2_METHOD
#   KN_RUN2_PLUGINS KN_MEM_TIER KN_FINAL_MEMORY KN_SUPERSEDE KN_RUN2_REQUIRE_NODES [KN_RUN2_LIBS KN_BIND_RO KN_EXTRA_ALLOWED]
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
if [[ -n "${SLURM_JOB_ID:-}" ]]; then
  kn_cmd=""
  for kn_try in $(seq 1 "${KN_SCONTROL_TRIES:-5}"); do
    kn_cmd="$(scontrol show job "${SLURM_JOB_ID}" 2>/dev/null | tr ' ' '\n' | sed -n 's/^Command=//p' | head -1)" || true
    [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] && break
    echo "scontrol check ${kn_try}: Command=${kn_cmd:-none}; trying again in ${KN_SCONTROL_PAUSE:-10} s" >&2
    [[ "${kn_try}" -lt "${KN_SCONTROL_TRIES:-5}" ]] && sleep "${KN_SCONTROL_PAUSE:-10}"
  done
  [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] || { echo "refused: the script this job was submitted from cannot be read from Slurm (Command=${kn_cmd:-none})" >&2; exit 1; }
  [[ "$(cd "$(dirname "${kn_cmd}")/.." && pwd -P)" == "$(cd "${kn_hpc}" && pwd -P)" ]] || { echo "refused: ${kn_cmd} was submitted from ${kn_hpc}, which is another study folder" >&2; exit 1; }
fi
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_TABLE:?}" "${KN_RUN2_KIND:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
case "${KN_RUN2_KIND}" in
  fit|forecast) script=R/kn_run2_task.R; : "${KN_RUN2_METHOD:?}" "${KN_RUN2_PLUGINS:?}" ;;
  truth) script=R/kn_run2_truth.R ;;
  *) echo "unknown KN_RUN2_KIND ${KN_RUN2_KIND}" >&2; exit 2 ;;
esac
# the stage-2 settings, passed into the container (kn_rscript runs with --cleanenv; APPTAINERENV_* is passed through)
export APPTAINERENV_KN_RUN2_KIND="${KN_RUN2_KIND}" APPTAINERENV_KN_RUN2_METHOD="${KN_RUN2_METHOD:-}" APPTAINERENV_KN_RUN2_PLUGINS="${KN_RUN2_PLUGINS:-}" \
       APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" APPTAINERENV_KN_RUN2_REQUIRE_NODES="${KN_RUN2_REQUIRE_NODES:-}" \
       APPTAINERENV_R_LIBS="${KN_RUN2_LIBS:-}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}"
SECONDS=0
for attempt in 1 2; do
  status=0
  kn_rscript "${script}" "${KN_TABLE}" "${task}" || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac              # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
if [[ "${KN_FINAL_MEMORY:-}" == 1 ]]; then
  mkdir -p "${KN_OUT}/run2/failed"
  printf '%s\t%s\t%s\texit %d\tmem %s\n' "$(date --iso-8601=seconds)" "${KN_TABLE}" "${task}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${KN_OUT}/run2/failed/final_memory_failed.tsv"
fi
exit "${status}"
