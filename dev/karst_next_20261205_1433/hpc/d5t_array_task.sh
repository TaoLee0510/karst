#!/usr/bin/env bash
# One task of the score array of D5-tab (step 2.6a of PLAN_Ver6 11.4, run in 2.6 and 2.7): every fit of one data set (one chunk
# of tasks_d5t_score_<stage>.tsv). A copy of hpc/d4b_array_task.sh (stage 2b; not edited); changes: the script is
# R/kn_d5t_score.R, the final-failure list is d5t_score_final_memory_failed.tsv, the test hooks are unset. Exit
# codes of the script that are not a container start (3 input missing, 4 out of memory in R, 5 guard refusal) are not retried.
# Environment (hpc/d5t_submit.sh, --export=ALL): KN_CODE_HASH KN_TABLE KN_ARRAY_OFFSET KN_MEM_TIER KN_SUPERSEDE KN_FINAL_MEMORY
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
unset KN_D5T_ROOT APPTAINERENV_KN_D5T_ROOT SINGULARITYENV_KN_D5T_ROOT KN_D5_DESIGN_ROOT APPTAINERENV_KN_D5_DESIGN_ROOT SINGULARITYENV_KN_D5_DESIGN_ROOT \
      KN_D5_IDENTITY_JOB APPTAINERENV_KN_D5_IDENTITY_JOB SINGULARITYENV_KN_D5_IDENTITY_JOB          # fix round 1, A14 b
: "${KN_TABLE:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
chunk=$(( SLURM_ARRAY_TASK_ID + offset ))
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
export APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}"
SECONDS=0
for attempt in 1 2; do
  status=0
  kn_rscript R/kn_d5t_score.R "${KN_TABLE}" "${chunk}" || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac              # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
if [[ "${KN_FINAL_MEMORY:-}" == 1 ]]; then
  mkdir -p "${KN_OUT}/run2/failed"
  printf '%s\t%s\t%s\texit %d\tmem %s\n' "$(date --iso-8601=seconds)" "${KN_TABLE}" "chunk ${chunk}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${KN_OUT}/run2/failed/d5t_score_final_memory_failed.tsv"
fi
exit "${status}"
