#!/usr/bin/env bash
# L2D-A4n fix1: Ver2 of hpc/l2d_a4n_fit_array_task.sh (which stays): the _Ver2 files of fix round 1 of step 3.1 part b are named; no other line is changed unless marked.   # L2D-A4n fix1
# L2D-A4n change (begin): new header; the original's header follows
# hpc/l2d_a4n_fit_array_task_Ver2.sh -- one task of a fit array of part b of step 3.1 (line L2d, Amendment 4): one row of one fit table of the new label.   # L2D-A4n fix1
# A MARKED COPY of hpc/l2d_a4c_array_task_Ver2.sh (sha256 60474ebea9e21637d4274401205761f18d9c0baa0ac1a357a76036ed0c728baf).
# Changed lines stand between `L2D-A4n change (begin)` and `(end)`; every other line is the original's.
# L2D-A4n change (end)
# hpc/l2d_a4c_array_task.sh -- one task of a fit array of stage 2 of amendment 4 (line L2d): one row of one fit table.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 6.3, 8.4.
# Follows hpc/l2d_a4o_array_task_Ver2.sh (sha256 8bebce7d...); the data, node and write folders are stage 2's (as hpc/l2d_cpl_fit_array_task_Ver3.sh passes them into the container). Full hashes: log/L2D_A4_2.1a.md.
# L2D-A4c fix1 (begin)
# L2D-A4n change (begin)
# Submitted by hpc/l2d_a4n_fit_submit_Ver2.sh (--export=ALL; every value goes through the environment):   # L2D-A4n fix1
# Variables: KN_TABLE KN_ARRAY_OFFSET KN_MEM_TIER KN_FINAL_MEMORY KN_SUPERSEDE (empty) KN_CODE_HASH KN_L2D_LABEL KN_L2D_LIB KN_PROTOCOL_SHA KN_BIND_RO KN_EXTRA_ALLOWED.
# L2D-A4c fix1 (end)
#   every table:  data sets <label folder>/datasets, nodes <label folder>/truths/truth (the links of the tables job); fits written under <label folder>/fits/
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
: "${KN_TABLE:?}" "${KN_L2D_LABEL:?}" "${KN_PROTOCOL_SHA:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
l2d_a4n_label_ok "${KN_L2D_LABEL}" || { echo "refused: the label ${KN_L2D_LABEL} is not ${l2d_a4n_label_word}" >&2; exit 1; }
# L2D-A4n change (end)
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
unset KN_L2D_TEST KN_L2D_TEST_GATE KN_L2D_TEST_SMALL APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST_SMALL
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-A4n change (begin)
label_root="${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}"
table="results_hpc/l2d/${KN_L2D_LABEL}/tables/$(basename "${KN_TABLE}")"
[[ "${KN_TABLE}" == "${table}" ]] || { echo "refused: the table ${KN_TABLE} is not a table of the label ${KN_L2D_LABEL}" >&2; exit 1; }
tag="$(basename "${KN_TABLE}" .tsv)"; tag="${tag#tasks_l2d_a4n_fit_}"
l2d_a4nr_fit_spec "${tag}" || exit 1
member="${fit_member}"; method="${fit_method}"; plugins="${fit_plugins}"
out_root="${label_root}"; datasets="${label_root}/datasets"; nodes="${label_root}/truths/truth"
lib="${KN_L2D_LIB:-}"
case "${member}" in
  forms|u1) [[ "${lib}" == "${KN_DIR}/lib_l2d_form3" && -d "${lib}/karst" ]] || { echo "refused: the library of a KARST fit is ${KN_DIR}/lib_l2d_form3" >&2; exit 1; } ;;
  alfak_dev) [[ -z "${lib}" || ( "$(basename "${lib}")" == lib_alfak_dev_f93b2d2 && -d "${lib}/alfakR" ) ]] || { echo "refused: ${lib} is not the library of alfak-dev" >&2; exit 1; } ;;
  alfak_main) [[ "$(basename "${lib:-none}")" == lib_alfak_main_4ad82b0 && -d "${lib}/alfakR" ]] || { echo "refused: ${lib:-no library} is not the library of alfak-main" >&2; exit 1; } ;;
esac
[[ -d "${nodes}" && -d "${datasets}" ]] || { echo "refused: the node folder ${nodes} or the data-set folder ${datasets} is missing" >&2; exit 1; }
l2d_a4nr_job_protocol "${KN_DIR}" "${KN_L2D_LABEL}" "${KN_PROTOCOL_SHA}" "${KN_TABLE}" || exit 1
l2d_a4nr_gate "${KN_DIR}" "${KN_L2D_LABEL}" ${fit_u4} || { echo "refused: the gate (fits${fit_u4:+ and U4}) does not hold" >&2; exit 1; }
# L2D-A4n change (end)
export APPTAINERENV_KN_RUN2_KIND="fit" APPTAINERENV_KN_RUN2_METHOD="${method}" APPTAINERENV_KN_RUN2_PLUGINS="${plugins}" APPTAINERENV_KN_RUN2_OUT="${out_root}" \
       APPTAINERENV_KN_RUN2_DATASETS="${datasets}" APPTAINERENV_KN_RUN2_NODES="${nodes}" APPTAINERENV_KN_RUN2_REQUIRE_NODES="1" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" \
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
  printf '%s\t%s\t%s\texit %d\tmem %s\n' "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${KN_TABLE}" "${task}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${out_root}/failed/final_memory_failed.tsv"
fi
exit "${status}"
