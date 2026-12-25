#!/usr/bin/env bash
# One task of a stage F array (step F.3; design/D1e_FORECAST.md 5, 11). Copied from hpc/e4_array_task.sh (not edited); changes: the script is chosen by
# KN_L1E_FC_STEP (forecast: R/kn_l1e_fc_task.R TABLE TASK; units: R/kn_l1e_fc_units.R TABLE TASK), KN_L1E_FC_OUT (the label folder, below
# <KN_OUT>/run2/l1e_fc/) and KN_L1E_FC_MAP (the frozen O-L1c mapping, units) are passed into the container; the failure list is <label folder>/failed/l1e_fc_final_memory_failed.tsv.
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
: "${KN_L1E_FC_OUT:?}"
[[ "${KN_L1E_FC_OUT}" == "${KN_OUT}/run2/l1e_fc/"* ]] || { echo "refused: KN_L1E_FC_OUT is not below ${KN_OUT}/run2/l1e_fc/" >&2; exit 1; }
[[ "${KN_SUPERSEDE:-}" != 1 ]] || { echo "refused: KN_SUPERSEDE=1 (a stage F label is never overwritten)" >&2; exit 1; }
case "${KN_L1E_FC_STEP:-}" in
  forecast) script=R/kn_l1e_fc_task.R; : "${KN_RUN2_METHOD:?}" "${KN_RUN2_PLUGINS:?}" ;;
  units) script=R/kn_l1e_fc_units.R ;;
  *) echo "unknown KN_L1E_FC_STEP ${KN_L1E_FC_STEP:-}" >&2; exit 2 ;;
esac
# the stage-2 settings, passed into the container (kn_rscript runs with --cleanenv; APPTAINERENV_* is passed through)
export APPTAINERENV_KN_RUN2_KIND="${KN_RUN2_KIND}" APPTAINERENV_KN_RUN2_METHOD="${KN_RUN2_METHOD:-}" APPTAINERENV_KN_RUN2_PLUGINS="${KN_RUN2_PLUGINS:-}" \
       APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" APPTAINERENV_KN_RUN2_REQUIRE_NODES="${KN_RUN2_REQUIRE_NODES:-}" \
       APPTAINERENV_R_LIBS="${KN_RUN2_LIBS:-}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}" \
       APPTAINERENV_KN_L1E_FC_OUT="${KN_L1E_FC_OUT}" APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2" APPTAINERENV_KN_L1E_FC_MAP="${KN_L1E_FC_MAP:-}"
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
  mkdir -p "${KN_L1E_FC_OUT}/failed"           # the final-failure list lies under the label folder (audit C2; N 10)
  printf '%s\t%s\t%s\texit %d\tmem %s\n' "$(date --iso-8601=seconds)" "${KN_TABLE}" "${task}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${KN_L1E_FC_OUT}/failed/l1e_fc_final_memory_failed.tsv"
fi
exit "${status}"
