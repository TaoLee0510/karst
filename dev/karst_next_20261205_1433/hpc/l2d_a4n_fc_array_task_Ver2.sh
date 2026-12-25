#!/usr/bin/env bash
# L2D-A4n fix1: Ver2 of hpc/l2d_a4n_fc_array_task.sh (which stays): the _Ver2 files of fix round 1 of step 3.1 part b are named; no other line is changed unless marked.   # L2D-A4n fix1
# L2D-A4n change (begin): new header; the original's header follows
# hpc/l2d_a4n_fc_array_task_Ver2.sh -- one task of a forecast array of part b of step 3.1 (line L2d, Amendment 4): one row of one forecast table.   # L2D-A4n fix1
# A MARKED COPY of hpc/l2d_a4c_fc_array_task_Ver2.sh (sha256 ca0f85b7ace83e054814aed47350a6c17c2255baba25fbf50fd9f45aadcf247d).
# Changed lines stand between `L2D-A4n change (begin)` and `(end)`; every other line is the original's.
# L2D-A4n change (end)
# L2D-A4n change (begin)
# hpc/l2d_a4c_fc_array_task.sh -- one task of a forecast array of stage 2 of amendment 4 (line L2d): one row of one forecast table (R/kn_l2d_a4n_fc_task.R).
# Follows hpc/l2d_a4o_fc_array_task_Ver2.sh (sha256 c8a0bccf...); the patched simulators of the neutral method as hpc/l2d_cpl_fc_array_task_Ver3.sh (2ff0556f...). Full hashes: log/L2D_A4_2.1a.md.
# L2D-A4c fix1 (begin)
# Submitted by hpc/l2d_a4n_fc_submit_Ver2.sh (--export=ALL; every value goes through the environment):   # L2D-A4n fix1
# Variables: KN_TABLE KN_ARRAY_OFFSET KN_MEM_TIER KN_FINAL_MEMORY KN_SUPERSEDE (empty) KN_CODE_HASH KN_L2D_LABEL KN_RUN2_METHOD KN_RUN2_LIBS KN_BIND_RO
# L2D-A4c fix1 (end)
# KN_EXTRA_ALLOWED KN_PROTOCOL_SHA. Everything is read and written under the label folder.
# L2D-A4n change (end)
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
# L2D-A4n change (begin)
source "${kn_hpc}/hpc/l2d_a4n_run_gate_Ver2.sh" || exit 1   # L2D-A4c fix1   # L2D-A4n fix1
: "${KN_TABLE:?}" "${KN_L2D_LABEL:?}" "${KN_PROTOCOL_SHA:?}" "${KN_RUN2_METHOD:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
l2d_a4n_label_ok "${KN_L2D_LABEL}" || { echo "refused: the label ${KN_L2D_LABEL} is not ${l2d_a4n_label_word}" >&2; exit 1; }
# L2D-A4n change (end)
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
[[ "${KN_RUN2_LIBS:-}" != *lib_l2d* && "$(basename "${KN_RUN2_LIBS:-none}")" == lib_alfak_dev_f93b2d2 ]] || { echo "refused: the library path of a forecast task is the pinned engine library lib_alfak_dev_f93b2d2 alone" >&2; exit 1; }
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP KN_L2D_TEST KN_L2D_TEST_GATE KN_L2D_TEST_SMALL APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST_SMALL
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-A4n change (begin)
label_root="${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}"
table="results_hpc/l2d/${KN_L2D_LABEL}/tables/$(basename "${KN_TABLE}")"
[[ "${KN_TABLE}" == "${table}" ]] || { echo "refused: the table ${KN_TABLE} is not a table of the label ${KN_L2D_LABEL}" >&2; exit 1; }
tag="$(basename "${KN_TABLE}" .tsv)"; tag="${tag#tasks_l2d_a4n_fc_}"
l2d_a4nr_fc_spec "${tag}" || exit 1
[[ "${KN_RUN2_METHOD}" == "${fc_method}" ]] || { echo "refused: the method ${KN_RUN2_METHOD} does not belong to $(basename "${KN_TABLE}")" >&2; exit 1; }
l2d_a4nr_job_protocol "${KN_DIR}" "${KN_L2D_LABEL}" "${KN_PROTOCOL_SHA}" "${KN_TABLE}" || exit 1
l2d_a4nr_gate "${KN_DIR}" "${KN_L2D_LABEL}" ${fc_u4} || { echo "refused: the gate (fits${fc_u4:+ and U4}) does not hold" >&2; exit 1; }
if [[ -n "${fc_ref}" ]]; then
# L2D-A4n change (end)
  for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim; do [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing (the patched simulators of stage C)" >&2; exit 1; }; done
  KN_LIB="${KN_DIR}/lib_l2d_cpl_rvsim"                  # kn_rscript passes it as RVSIM_LIB
  export APPTAINERENV_KN_CPL_CODE="${KN_DIR}/lib_l2d_cpl_code"
fi
# L2D-A4n change (begin)
export APPTAINERENV_KN_RUN2_KIND=forecast APPTAINERENV_KN_RUN2_METHOD="${fc_method}" APPTAINERENV_KN_RUN2_PLUGINS=R/kn_l2d_a4n_fc_plugins.R APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" \
       APPTAINERENV_R_LIBS="${KN_RUN2_LIBS}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}" APPTAINERENV_KN_L2D_A4N_OUT="${label_root}"
# L2D-A4n change (end)
SECONDS=0
for attempt in 1 2; do
  status=0
# L2D-A4n change (begin)
  kn_rscript R/kn_l2d_a4n_fc_task.R "${KN_TABLE}" "${task}" || status=$?
# L2D-A4n change (end)
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac              # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
if [[ "${KN_FINAL_MEMORY:-}" == 1 ]]; then
  mkdir -p "${label_root}/failed"
# L2D-A4n change (begin)
  printf '%s\t%s\t%s\texit %d\tmem %s\n' "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${KN_TABLE}" "${task}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${label_root}/failed/l2d_a4n_fc_final_memory_failed.tsv"
# L2D-A4n change (end)
fi
exit "${status}"
