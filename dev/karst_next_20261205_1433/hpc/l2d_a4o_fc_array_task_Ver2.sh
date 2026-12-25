#!/usr/bin/env bash
# L2D-A4o fix1: Ver2 of l2d_a4o_fc_array_task.sh (sha256 648af52c26dd3830115f6cb44dd9ec1eeec750e88a07d8368c37adec0bf89070), step L2D_A4_1.2a_fix after the audit log/L2D_A4_1.3a.md; every change against it is marked `L2D-A4o fix1` (one line, or a block).
# L2D-A4o change (begin; replaces lines 2-15 of the original)
# l2d_a4o_fc_array_task_Ver2.sh -- one task of a forecast array of stage 1 of amendment 4 (line L2d): one row of one forecast table (R/kn_l2d_a4o_fc_task.R).   # L2D-A4o fix1
# A MARKED COPY of hpc/l2d_s6_fc_array_task_Ver5.sh (sha256 e2efb4e7c97ce257009cda17b924478c2da32af1ed4aa78b60e0d42b53b76672). Every change is marked `L2D-A4o change` (one line, or a block between
# `L2D-A4o change (begin ...)` and `L2D-A4o change (end)`); every other line is the original's. Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 6.3, 8.4.
# Submitted by hpc/l2d_a4o_fc_submit_Ver2.sh (--export=ALL): KN_TABLE KN_ARRAY_OFFSET KN_MEM_TIER KN_FINAL_MEMORY KN_SUPERSEDE (empty) KN_CODE_HASH KN_L2D_FC_STEP KN_L2D_A4O_FC KN_L2D_LABEL   # L2D-A4o fix1
#   KN_RUN2_KIND KN_RUN2_METHOD KN_RUN2_PLUGINS KN_RUN2_LIBS KN_BIND_RO KN_EXTRA_ALLOWED KN_PROTOCOL_SHA. Package E's run2 folder is read only; the forecast is written under the label folder.
# L2D-A4o change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-A4o change (begin; replaces lines 18-60 of the original)
kind_of_table() { case "$1" in tasks_l2d_a4o_fc_probe.tsv|tasks_l2d_a4o_fc_first.tsv|tasks_l2d_a4o_fc_alfak_dev.tsv|tasks_l2d_a4o_fc_alfak_main.tsv|tasks_l2d_a4o_fc_rerun.tsv) echo fits ;; tasks_l2d_a4o_fc_rest.tsv) echo fc ;; *) echo "refused: $1 is not a forecast table of this step" >&2; return 1 ;; esac; }
# The gate-only mode: the test runs only the gate and exits with its status, before hpc/env.sh is sourced. It can only make this script stop earlier; under Slurm it is refused.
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
# L2D-A4o change (begin; replaces lines 74-75 of the original)
: "${KN_TABLE:?}" "${KN_RUN2_KIND:?}" "${KN_L2D_LABEL:?}" "${KN_PROTOCOL_SHA:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
source "${kn_hpc}/hpc/l2d_a4o_gate_Ver2.sh" || exit 1   # L2D-A4o fix1
l2d_a4o_label_ok "${KN_L2D_LABEL}" || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_a4own_<date>" >&2; exit 1; }
# L2D-A4o change (end)
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
# L2D-FC fix1 (remark 13): the engine test switch of package E can never reach a task
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP   # L2D-FC fix1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-A4o change (begin; replaces lines 83-109 of the original)
: "${KN_L2D_A4O_FC:?}"
l2d_realpath() { (cd "$1" 2>/dev/null && pwd -P) || echo "$1"; }   # macOS: /var is a link to /private/var: paths of a guard are compared as physical paths
[[ "$(l2d_realpath "${KN_L2D_A4O_FC}")" == "$(l2d_realpath "${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}")" ]] || { echo "refused: KN_L2D_A4O_FC is not ${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
[[ "${KN_RUN2_LIBS:-}" != *lib_l2d* ]] || { echo "refused: a stage library (lib_l2d_*) is on the library path of a forecast task" >&2; exit 1; }
[[ "${KN_L2D_FC_STEP:-}" == forecast && "${KN_RUN2_KIND}" == forecast ]] || { echo "refused: KN_L2D_FC_STEP and KN_RUN2_KIND must be forecast" >&2; exit 1; }
: "${KN_RUN2_METHOD:?}" "${KN_RUN2_PLUGINS:?}"
case "$(basename "${KN_TABLE}")" in tasks_l2d_a4o_fc_alfak_dev.tsv) m=alfak-dev ;; tasks_l2d_a4o_fc_alfak_main.tsv) m=alfak-main ;; *) m=karst ;; esac
[[ "${KN_RUN2_METHOD}" == "${m}" && "${KN_RUN2_PLUGINS}" == R/kn_l2d_a4o_fc_plugins.R ]] || { echo "refused: the method or plug-in file does not belong to $(basename "${KN_TABLE}")" >&2; exit 1; }
# the protocol file of the forecasts, then the gate, before the Rscript call; the pinned engine library on the library path
gate_kind="$(kind_of_table "$(basename "${KN_TABLE}")")" || exit 1
protocol="results_hpc/l2d/${KN_L2D_LABEL}/protocol_sha256_$([[ "$(basename "${KN_TABLE}")" == tasks_l2d_a4o_fc_rerun.tsv ]] && echo fc_rerun || echo fc).txt"
l2d_a4o_protocol_check "${KN_DIR}" "${protocol}" "${KN_PROTOCOL_SHA}" || exit 1
grep -qF -- "  ${KN_TABLE}" "${protocol}" || { echo "refused: the protocol file does not name ${KN_TABLE}" >&2; exit 1; }
l2d_a4o_gate "${KN_DIR}" "${KN_L2D_LABEL}" "${gate_kind}" || { echo "refused: the gate (${gate_kind}) does not hold" >&2; exit 1; }
pinned=0; IFS=: read -r -a libs_a <<< "${KN_RUN2_LIBS:-}"
for l in ${libs_a[@]+"${libs_a[@]}"}; do if [[ "$(basename "${l}")" == lib_alfak_dev_f93b2d2 ]]; then pinned=1; fi; done
[[ ${pinned} == 1 ]] || { echo "refused: a forecast task uses the pinned engine library lib_alfak_dev_f93b2d2: it is not on KN_RUN2_LIBS" >&2; exit 1; }
script=R/kn_l2d_a4o_fc_task.R
# the stage-2 settings, passed into the container (kn_rscript runs with --cleanenv; APPTAINERENV_* is passed through)
export APPTAINERENV_KN_RUN2_KIND="${KN_RUN2_KIND}" APPTAINERENV_KN_RUN2_METHOD="${KN_RUN2_METHOD}" APPTAINERENV_KN_RUN2_PLUGINS="${KN_RUN2_PLUGINS}" \
       APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" APPTAINERENV_KN_RUN2_DATASETS="${KN_OUT}/datasets" \
       APPTAINERENV_R_LIBS="${KN_RUN2_LIBS:-}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}" \
       APPTAINERENV_KN_L2D_A4O_FC="${KN_L2D_A4O_FC}" APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"
# L2D-A4o change (end)
SECONDS=0
for attempt in 1 2; do
  status=0
  kn_rscript "${script}" "${KN_TABLE}" "${task}" || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac              # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
# L2D-A4o change (begin; replaces lines 119-122 of the original)
if [[ "${KN_FINAL_MEMORY:-}" == 1 ]]; then
  mkdir -p "${KN_L2D_A4O_FC}/failed"
  printf '%s\t%s\t%s\texit %d\tmem %s\n' "$(date --iso-8601=seconds)" "${KN_TABLE}" "${task}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${KN_L2D_A4O_FC}/failed/l2d_a4o_fc_final_memory_failed.tsv"
fi
# L2D-A4o change (end)
exit "${status}"
