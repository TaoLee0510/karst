#!/usr/bin/env bash
# One task of an array. Environment (set by hpc/submit.sh through --export=ALL):
#   KN_CODE_HASH  the array's code hash (hpc/submit.sh); each task stops if its own differs
#   KN_KIND   population | dataset      KN_TABLE  the task table relative to KN_DIR      KN_REPLAY  1 for the replay gate
#   KN_FINAL_MEMORY  1 only at the top memory tier: a killed task then records a failed task (never at lower tiers)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# Under sbatch this script runs from Slurm's spool folder, so env.sh is looked up in the folder the job was submitted from (KN_DIR). That must be the folder this
# script was submitted FROM: Slurm's own record of the job (scontrol show job: Command=<the script as typed>) is compared with the submit folder; if the job
# is a Slurm job and its Command cannot be read, or it belongs to another folder (sbatch NEW/hpc/x.sh typed while standing in the old folder), the job stops.
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
if [[ -n "${SLURM_JOB_ID:-}" ]]; then
  # scontrol can fail for a moment on a busy controller: ask up to KN_SCONTROL_TRIES (5) times, KN_SCONTROL_PAUSE (10) seconds apart, before refusing the task
  kn_cmd=""
  for kn_try in $(seq 1 "${KN_SCONTROL_TRIES:-5}"); do
    kn_cmd="$(scontrol show job "${SLURM_JOB_ID}" 2>/dev/null | tr ' ' '\n' | sed -n 's/^Command=//p' | head -1)" || true
    [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] && break
    echo "scontrol check ${kn_try}: Command=${kn_cmd:-none}; trying again in ${KN_SCONTROL_PAUSE:-10} s" >&2
    [[ "${kn_try}" -lt "${KN_SCONTROL_TRIES:-5}" ]] && sleep "${KN_SCONTROL_PAUSE:-10}"
  done
  [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] || { echo "refused: the script this job was submitted from cannot be read from Slurm (Command=${kn_cmd:-none})" >&2; exit 1; }
  [[ "$(cd "$(dirname "${kn_cmd}")/.." && pwd -P)" == "$(cd "${kn_hpc}" && pwd -P)" ]] || { echo "refused: ${kn_cmd} was submitted from ${kn_hpc}, which is another study folder; cd to the folder of the script first" >&2; exit 1; }
fi
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_KIND:?}" "${KN_TABLE:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
case "${KN_KIND}" in
  population) script=R/kn_population_task.R ;;
  dataset)    script=R/kn_dataset_task.R ;;
  *) echo "unknown KN_KIND" >&2; exit 2 ;;
esac
extra=(); if [[ "${KN_REPLAY:-0}" == 1 ]]; then extra=(--replay); fi
SECONDS=0   # the window of the container-start retry below counts from here (the scontrol retries above, up to 40 s, must not use it up)
# A container start can fail on a bad node: retry once after 30 s, only when the first attempt was short. The task's own protocol
# (R/kn_task_common.R, kn_run_begin) moves an earlier attempt's leftovers aside, so the retry, an out-of-memory rerun at the next tier
# and a Slurm requeue after NODE_FAIL all start cleanly.
for attempt in 1 2; do
  status=0
  kn_rscript "${script}" "${KN_TABLE}" "${SLURM_ARRAY_TASK_ID}" ${extra[@]+"${extra[@]}"} || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
if [[ "${KN_FINAL_MEMORY:-}" == 1 ]]; then
  mkdir -p "${KN_OUT}/failed"
  printf '%s\t%s\t%s\texit %d\tmem %s\n' "$(date --iso-8601=seconds)" "${KN_TABLE}" "${SLURM_ARRAY_TASK_ID}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${KN_OUT}/failed/${KN_KIND}_failed.tsv"
fi
exit "${status}"
