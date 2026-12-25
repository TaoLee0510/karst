#!/usr/bin/env bash
# L2D-A4o fix1: Ver2 of l2d_a4o_array_task.sh (sha256 f6db0a6bd1d4dd96768985b7c1a0145986707c092b25e8ff7d16fba53ceeb221), step L2D_A4_1.2a_fix after the audit log/L2D_A4_1.3a.md; every change against it is marked `L2D-A4o fix1` (one line, or a block).
# L2D-A4o change (begin; replaces lines 2-15 of the original)
# l2d_a4o_array_task_Ver2.sh -- one task of a fit array of stage 1 of amendment 4 (line L2d): one row of one fit table.   # L2D-A4o fix1
# A MARKED COPY of hpc/l2d_s6_array_task_Ver4.sh (sha256 27d99e000a4ea8f097141ac6eb0ae5c7dbf5ee42b00f7086cb3a6f85a3dd76ee). Every change is marked `L2D-A4o change` (one line, or a block between
# `L2D-A4o change (begin ...)` and `L2D-A4o change (end)`); every other line is the original's. Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 6.3, 8.4.
# Submitted by hpc/l2d_a4o_submit_Ver2.sh (--export=ALL): KN_TABLE KN_ARRAY_OFFSET KN_MEM_TIER KN_FINAL_MEMORY KN_SUPERSEDE (empty) KN_CODE_HASH KN_L2D_LABEL KN_L2D_NODES KN_L2D_LIB KN_PROTOCOL_SHA KN_BIND_RO KN_EXTRA_ALLOWED.   # L2D-A4o fix1
# The method follows from the table: first, rest -> karst with R/kn_l2d_a4o_plugins_Ver2.R and lib_l2d_form3; alfak_dev, alfak_main -> that method with R/kn_e2_plugins.R and its library.   # L2D-A4o fix1
# The fits are written under results_hpc/l2d/<label>/fits/<method>/<rate_id>/. Before the Rscript call: the protocol hash file of the fits and the gate.
# L2D-A4o change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-A4o change (begin; replaces lines 18-58 of the original)
# The gate-only mode: the test runs only the gate and exits with its status, before hpc/env.sh is sourced. It can only make this script stop earlier; under Slurm it is refused.
kind_of_table() { case "$1" in tasks_l2d_a4o_first.tsv) echo code ;; tasks_l2d_a4o_rest.tsv) echo fits ;; tasks_l2d_a4o_alfak_dev.tsv|tasks_l2d_a4o_alfak_main.tsv) echo code ;; *) echo "refused: $1 is not a fit table of this step" >&2; return 1 ;; esac; }
if [[ -n "${KN_L2D_A4O_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_A4O_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_A4O_GATE_ONLY}" == 1 ]]; then
    here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/l2d_a4o_gate_Ver2.sh"   # L2D-A4o fix1
    go_kind="$(kind_of_table "$(basename "${KN_TABLE:-none}")")" || exit 1
    l2d_a4o_gate "$(cd "${here}/.." && pwd)" "${KN_L2D_LABEL:-}" "${go_kind}"; exit $?
  fi
fi
# L2D-A4o change (end)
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
# L2D-A4o change (begin; replaces lines 72-77 of the original)
source "${kn_hpc}/hpc/l2d_a4o_gate_Ver2.sh" || exit 1   # L2D-A4o fix1
: "${KN_TABLE:?}" "${KN_L2D_LABEL:?}" "${KN_L2D_NODES:?}" "${KN_L2D_LIB:?}" "${KN_PROTOCOL_SHA:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
l2d_a4o_label_ok "${KN_L2D_LABEL}" || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_a4own_<date>" >&2; exit 1; }
# a label is never overwritten; hpc/env.sh would pass KN_SUPERSEDE into the container and the runner would honour it
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
# L2D-A4o change (end)
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
# no test switch can reach the container (audit remark 15): KN_L2D_TEST would waive the library-folder rule of the plug-in
# L2D-A4o change (begin; replaces lines 82-82 of the original)
unset KN_L2D_TEST KN_L2D_TEST_GATE KN_L2D_TEST_SMALL APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST_SMALL
# L2D-A4o change (end)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-A4o change (begin; replaces lines 85-100 of the original)
out_root="${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}"
lib="${KN_L2D_LIB}"
gate_kind="$(kind_of_table "$(basename "${KN_TABLE}")")" || exit 1
case "$(basename "${KN_TABLE}")" in
  tasks_l2d_a4o_first.tsv|tasks_l2d_a4o_rest.tsv) method=karst; plugins=R/kn_l2d_a4o_plugins_Ver2.R   # L2D-A4o fix1
    [[ "${lib}" == "${KN_DIR}/lib_l2d_form3" && -d "${lib}/karst" ]] || { echo "refused: the library of a form fit is ${KN_DIR}/lib_l2d_form3" >&2; exit 1; } ;;
  *) method="$(basename "${KN_TABLE}" .tsv)"; method="alfak-${method#tasks_l2d_a4o_alfak_}"; plugins=R/kn_e2_plugins.R
    [[ "$(basename "${lib}")" == "lib_alfak_${method#alfak-}_"* && -d "${lib}/alfakR" ]] || { echo "refused: ${lib} is not the library of ${method}" >&2; exit 1; } ;;
esac
# the protocol file of the fits, then the gate, before the Rscript call
protocol="results_hpc/l2d/${KN_L2D_LABEL}/protocol_sha256_fits.txt"
l2d_a4o_protocol_check "${KN_DIR}" "${protocol}" "${KN_PROTOCOL_SHA}" || exit 1
grep -qF -- "  ${KN_TABLE}" "${protocol}" || { echo "refused: the protocol file does not name ${KN_TABLE}" >&2; exit 1; }
l2d_a4o_gate "${KN_DIR}" "${KN_L2D_LABEL}" "${gate_kind}" || { echo "refused: the gate (${gate_kind}) does not hold" >&2; exit 1; }
# the settings of the fit array, passed into the container (kn_rscript runs with --cleanenv; APPTAINERENV_* is passed through)
export APPTAINERENV_KN_RUN2_KIND="fit" APPTAINERENV_KN_RUN2_METHOD="${method}" APPTAINERENV_KN_RUN2_PLUGINS="${plugins}" APPTAINERENV_KN_RUN2_OUT="${out_root}" \
       APPTAINERENV_KN_RUN2_DATASETS="${KN_OUT}/datasets" APPTAINERENV_KN_RUN2_NODES="${KN_L2D_NODES}" APPTAINERENV_KN_RUN2_REQUIRE_NODES="1" APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" \
       APPTAINERENV_R_LIBS="${lib}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}"
# L2D-A4o change (end)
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
