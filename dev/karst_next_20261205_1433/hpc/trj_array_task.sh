#!/usr/bin/env bash
# trj_array_task.sh -- one task of a line TRJ array (step 2.3; design/DT_TRJ.md rev. 1, 4.5, 11). Copied from hpc/l1e_fc_array_task.sh (not edited); changes:
# the script is chosen by KN_TRJ_STEP (truth: R/kn_trj_truth.R; fit, forecast: R/kn_trj_task.R with KN_RUN2_KIND = the step; units: R/kn_trj_units.R),
# KN_TRJ_OUT (the label folder, exactly <KN_OUT>/run2/trj/<label>) and KN_RUN2_OUT (<KN_OUT>/run2, package E's records, read only) are passed into the
# container; the failure list is <label folder>/failed/trj_final_memory_failed.tsv.
# Environment (hpc/trj_submit.sh, --export=ALL): KN_TRJ_STEP KN_TRJ_OUT KN_CODE_HASH KN_TABLE KN_ARRAY_OFFSET KN_RUN2_KIND KN_RUN2_METHOD KN_RUN2_PLUGINS
#   KN_MEM_TIER KN_FINAL_MEMORY KN_SUPERSEDE [KN_RUN2_LIBS KN_BIND_RO KN_EXTRA_ALLOWED]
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
: "${KN_TABLE:?}" "${KN_TRJ_STEP:?}" "${KN_TRJ_OUT:?}" "${KN_CODE_HASH:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
lab="${KN_TRJ_OUT#"${KN_OUT}/run2/trj/"}"
[[ "${KN_TRJ_OUT}" == "${KN_OUT}/run2/trj/${lab}" && "${lab}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: KN_TRJ_OUT is not ${KN_OUT}/run2/trj/<label>" >&2; exit 1; }
[[ "${KN_SUPERSEDE:-}" != 1 ]] || { echo "refused: KN_SUPERSEDE=1 (a TRJ label is never overwritten)" >&2; exit 1; }
[[ "${KN_CODE_HASH}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: KN_CODE_HASH is not a sha256" >&2; exit 1; }
case "${KN_TRJ_STEP}" in
  truth) script=R/kn_trj_truth.R ;;
  fit) script=R/kn_trj_task.R; [[ "${KN_RUN2_KIND:-}" == fit && "${KN_RUN2_PLUGINS:-}" == R/kn_trj_plugins.R ]] || { echo "refused: a fit array runs R/kn_trj_plugins.R with KN_RUN2_KIND=fit" >&2; exit 1; }; : "${KN_RUN2_METHOD:?}" ;;
  forecast) script=R/kn_trj_task.R; [[ "${KN_RUN2_KIND:-}" == forecast && "${KN_RUN2_PLUGINS:-}" == R/kn_trj_fc_plugins.R ]] || { echo "refused: a forecast array runs R/kn_trj_fc_plugins.R with KN_RUN2_KIND=forecast" >&2; exit 1; }; : "${KN_RUN2_METHOD:?}" ;;
  units) script=R/kn_trj_units.R ;;
  *) echo "unknown KN_TRJ_STEP ${KN_TRJ_STEP}" >&2; exit 2 ;;
esac
# the test-only and root variables never reach the container (audit 2.6, finding 16); this script sets none of them itself
unset APPTAINERENV_KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_TRJ_TEST APPTAINERENV_KN_TRJ_NBOOT APPTAINERENV_KN_E2_LOAD_SIM APPTAINERENV_KN_RUN2_DATASETS \
      APPTAINERENV_KN_RUN2_POPULATIONS APPTAINERENV_KN_RUN2_NODES
# the TRJ settings, passed into the container (kn_rscript runs with --cleanenv; APPTAINERENV_* is passed through; KN_CODE_HASH by kn_rscript itself)
export APPTAINERENV_KN_RUN2_KIND="${KN_RUN2_KIND:-}" APPTAINERENV_KN_RUN2_METHOD="${KN_RUN2_METHOD:-}" APPTAINERENV_KN_RUN2_PLUGINS="${KN_RUN2_PLUGINS:-}" \
       APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" APPTAINERENV_R_LIBS="${KN_RUN2_LIBS:-}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}" \
       APPTAINERENV_KN_TRJ_OUT="${KN_TRJ_OUT}" APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"
SECONDS=0
for attempt in 1 2; do
  status=0
  kn_rscript "${script}" "${KN_TABLE}" "${task}" || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac              # not a container start: no retry (as the pattern)
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
if [[ "${KN_FINAL_MEMORY:-}" == 1 ]]; then
  mkdir -p "${KN_TRJ_OUT}/failed"
  printf '%s\t%s\t%s\texit %d\tmem %s\n' "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${KN_TABLE}" "${task}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${KN_TRJ_OUT}/failed/trj_final_memory_failed.tsv"
fi
exit "${status}"
