#!/usr/bin/env bash
# One task of an L2d fit array (stage 3 of line L2d; design/D2d_PLUGIN_r2.md 3.1). Copied from hpc/run2_array_task.sh (not edited); changes: the plug-in file, the method (karst), the
# kind (fit), the library (lib_l2d_form) and the output and node roots are fixed here, not taken from the caller; the task number = SLURM_ARRAY_TASK_ID + KN_ARRAY_OFFSET; no retry for the
# exit codes that are not a container start (3 input missing, 4 out of memory in R, 5 guard refusal).
# Environment (hpc/l2d_form_submit_Ver2.sh, --export=ALL): KN_TABLE KN_ARRAY_OFFSET KN_MEM_TIER KN_FINAL_MEMORY KN_SUPERSEDE KN_CODE_HASH KN_L2D_LABEL KN_L2D_NODES
#   what the runner gets (APPTAINERENV_*): KN_RUN2_KIND=fit, KN_RUN2_METHOD=karst, KN_RUN2_PLUGINS=R/kn_l2d_form_plugins_Ver2.R, KN_RUN2_OUT=<KN_DIR>/results_hpc/l2d/<label>,
#   KN_RUN2_NODES=<stage 2's node folder>, KN_RUN2_REQUIRE_NODES=1, R_LIBS=<KN_DIR>/lib_l2d_form. The data-set folder stays at its stage-2 value (KN_OUT/datasets).
# The fits are written under results_hpc/l2d/<label>/fits/karst/<rate_id>/, never under the stage-2 folder.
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
: "${KN_TABLE:?}" "${KN_L2D_LABEL:?}" "${KN_L2D_NODES:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
[[ "${KN_L2D_LABEL}" =~ ^l2d_s3_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_s3_<date>" >&2; exit 1; }
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
# no test switch can reach the container (audit remark 15): KN_L2D_TEST would waive the library-folder rule of the plug-in
unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
out_root="${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}"
lib="${KN_DIR}/lib_l2d_form"
[[ -d "${lib}/karst" ]] || { echo "refused: ${lib}/karst is missing (hpc/l2d_form_build_Ver2.sh)" >&2; exit 1; }
# the output root is under results_hpc/l2d/ by construction (the label is checked above); the stage-2 folder is never named here
case "${out_root}" in "${KN_DIR}/results_hpc/l2d/"*) ;; *) echo "refused: the output root ${out_root} is not under results_hpc/l2d/" >&2; exit 1 ;; esac
# the settings of every L2d fit array, passed into the container (kn_rscript runs with --cleanenv; APPTAINERENV_* is passed through)
export APPTAINERENV_KN_RUN2_KIND="fit" APPTAINERENV_KN_RUN2_METHOD="karst" APPTAINERENV_KN_RUN2_PLUGINS="R/kn_l2d_form_plugins_Ver2.R" APPTAINERENV_KN_RUN2_OUT="${out_root}" \
       APPTAINERENV_KN_RUN2_NODES="${KN_L2D_NODES}" APPTAINERENV_KN_RUN2_REQUIRE_NODES="1" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" \
       APPTAINERENV_R_LIBS="${lib}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}"
SECONDS=0
for attempt in 1 2; do
  status=0
  kn_rscript R/kn_run2_task.R "${KN_TABLE}" "${task}" || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac              # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
if [[ "${KN_FINAL_MEMORY:-}" == 1 ]]; then
  mkdir -p "${out_root}/failed"
  printf '%s\t%s\t%s\texit %d\tmem %s\n' "$(date --iso-8601=seconds)" "${KN_TABLE}" "${task}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${out_root}/failed/final_memory_failed.tsv"
fi
exit "${status}"
