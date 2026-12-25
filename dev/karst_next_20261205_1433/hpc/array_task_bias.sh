#!/usr/bin/env bash
# One task of a bias array (BIAS_ARM.md 6.4). A new file: hpc/array_task.sh is not edited. Environment (set by hpc/submit_bias.sh through --export=ALL):
#   KN_KIND  dataset_bias (the bias task R/kn_dataset_bias_task.R)  |  dataset_c14 (check C14: the FAIR data-set task R/kn_dataset_task.R, run by this script and its environment
#            into a fresh results root KN_OUT_OVERRIDE; the root links the population folder and KN_EXTRA_ALLOWED/KN_BIND_RO hold the main results root, read only)
#   KN_TABLE the task table relative to KN_DIR     KN_REPLAY 1 for the replay (dataset_bias only)
#   KN_CODE_HASH, KN_BIAS_LIB_SHA256  the array's code hash and library hash (hpc/submit_bias.sh); each task stops if its own differs
#   KN_FINAL_MEMORY 1 only at the top memory tier: a killed task then records a failed task in failed/dataset_bias_failed.tsv (never at lower tiers)
# The task runs through kn_rscript of hpc/env.sh; no LC_* or LANG variable is set here (BIAS_ARM.md 3.3, check C14). The array index is the table's bias_task (50001 to 78480).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# Under sbatch this script runs from Slurm's spool folder, so env.sh is looked up in the folder the job was submitted from (KN_DIR); the same refusal as hpc/array_task.sh.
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
  [[ "$(cd "$(dirname "${kn_cmd}")/.." && pwd -P)" == "$(cd "${kn_hpc}" && pwd -P)" ]] || { echo "refused: ${kn_cmd} was submitted from ${kn_hpc}, which is another study folder; cd to the folder of the script first" >&2; exit 1; }
fi
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_KIND:?}" "${KN_TABLE:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
case "${KN_KIND}" in
  dataset_bias)
    script=R/kn_dataset_bias_task.R
    [[ -z "${KN_OUT_OVERRIDE:-}" ]] || { echo "refused: KN_OUT_OVERRIDE is for the C14 check only" >&2; exit 2; }
    unset KN_EXTRA_ALLOWED KN_BIND_RO KN_SUPERSEDE ;;   # whatever the submitting shell carried through --export=ALL: a bias task reads KN_OUT and the study only
  dataset_c14)
    script=R/kn_dataset_task.R
    [[ "${KN_REPLAY:-0}" != 1 ]] || { echo "refused: no replay in the C14 check" >&2; exit 2; }
    : "${KN_OUT_OVERRIDE:?the fresh results root of the C14 check}"
    [[ "${KN_OUT_OVERRIDE}" == "${KN_DIR}"/* && "${KN_OUT_OVERRIDE}" != "${KN_OUT}" ]] || { echo "refused: the fresh root must lie inside ${KN_DIR} and differ from ${KN_OUT}" >&2; exit 2; }
    KN_OUT="${KN_OUT_OVERRIDE}" ;;   # kn_rscript reads KN_OUT, KN_EXTRA_ALLOWED and KN_BIND_RO from this shell
  *) echo "unknown KN_KIND" >&2; exit 2 ;;
esac
export APPTAINERENV_KN_BIAS_LIB_SHA256="${KN_BIAS_LIB_SHA256:-}"   # kn_rscript passes a fixed list of variables; Apptainer takes any APPTAINERENV_*
extra=(); if [[ "${KN_REPLAY:-0}" == 1 ]]; then extra=(--replay); fi
SECONDS=0   # the window of the container-start retry below counts from here (the scontrol retries above, up to 40 s, must not use it up)
# A container start can fail on a bad node: retry once after 30 s, only when the first attempt was short. The task's own protocol (R/kn_task_common.R, kn_run_begin) moves an
# earlier attempt's leftovers aside, so the retry, an out-of-memory rerun at the next tier and a Slurm requeue after NODE_FAIL all start cleanly.
for attempt in 1 2; do
  status=0
  kn_rscript "${script}" "${KN_TABLE}" "${SLURM_ARRAY_TASK_ID}" ${extra[@]+"${extra[@]}"} || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
if [[ "${KN_FINAL_MEMORY:-}" == 1 && "${KN_KIND}" == dataset_bias ]]; then
  mkdir -p "${KN_OUT}/failed"
  printf '%s\t%s\t%s\texit %d\tmem %s\n' "$(date --iso-8601=seconds)" "${KN_TABLE}" "${SLURM_ARRAY_TASK_ID}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${KN_OUT}/failed/dataset_bias_failed.tsv"
fi
exit "${status}"
