#!/usr/bin/env bash
# L2D-FC fix S-4c (Ver3 of hpc/l2d_fc_array_task_Ver2.sh, which is unchanged; log/L2D_4.13f.md): STEP units runs R/kn_l2d_fc_units_Ver3.R and needs KN_L2D_UNITS_TAG (u followed by digits; the unit records go to <label folder>/fc_units_<TAG>/); the file names in the header comments point at the Ver3 files. Nothing else differs.
# L2D-FC change (begin; the header)
# One task of a forecast-side array of stage 4 of line L2d (step 4.4, code B; design/D2d_STAGE4_r2.md 8.2). Marked copy of hpc/l1e_fc_array_task.sh (not edited); changes: the label is l2d_s4_<date> and the label
# folder is <KN_DIR>/results_hpc/l2d/<label> (KN_L2D_S4_OUT, written; nothing is written below run2/, which stays package E's, read only); the script is chosen by KN_L2D_FC_STEP (forecast: R/kn_l2d_fc_task_Ver2.R TABLE TASK;
# units: R/kn_l2d_fc_units_Ver3.R TABLE TASK); the forecast gate of 8.2 is checked before the Rscript call (tables u2 and u0); KN_SUPERSEDE is refused (hpc/env.sh passes it into the container and the runner honours it);
# KN_L2D_S4_GATE_ONLY (the gate test mode) is refused under Slurm; a stage library (lib_l2d_*) on the library path is refused; the failure list is <label folder>/failed/l2d_s4_fc_final_memory_failed.tsv.
# Environment (hpc/l2d_fc_submit_Ver3.sh, --export=ALL): KN_TABLE KN_ARRAY_OFFSET KN_L2D_FC_STEP KN_L2D_S4_OUT KN_L2D_LABEL KN_RUN2_KIND KN_RUN2_METHOD KN_RUN2_PLUGINS KN_MEM_TIER KN_FINAL_MEMORY KN_SUPERSEDE (empty)
#   KN_CODE_HASH KN_L2D_S4_GATE_ONLY (empty) [KN_RUN2_LIBS KN_BIND_RO KN_EXTRA_ALLOWED]
# L2D-FC change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-FC change (begin; the forecast gate and the gate-only mode)
# The forecast gate of stage 4 (design/D2d_STAGE4_r2.md 8.2): the same text in hpc/l2d_fc_submit_Ver3.sh and hpc/l2d_fc_array_task_Ver3.sh (the audit compares the two texts).
#   l2d_fc_gate_check STUDY_FOLDER LABEL TABLE_FILE_NAME   returns 0 when the gate holds, else prints `refused: ...` to stderr and returns 1.
# The kind of the table is its file name (tasks_l2d_s4_fc_<repro|probe|u2|u0|units>.tsv); the table is never read; any other name is refused. The tables repro, probe and units need no gate (the first two are the
# checks the gate waits for, and a unit task runs no engine). The tables u2 and u0 need log/gate_l2d_s4_fc.txt: at least two lines, line 1 (trimmed) PASS, line 2 (trimmed) label=<LABEL>.
# The gate file is always <study folder>/log/gate_l2d_s4_fc.txt; no environment variable names another file.
l2d_fc_line() { awk -v n="$2" 'NR == n { print; exit }' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }
l2d_fc_gate_check() {
  local study="$1" label="$2" table="$3" kind g
  [[ "${label}" =~ ^l2d_s4_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${label} is not l2d_s4_<date>" >&2; return 1; }
  case "${table}" in
    tasks_l2d_s4_fc_repro.tsv) kind=repro ;; tasks_l2d_s4_fc_probe.tsv) kind=probe ;; tasks_l2d_s4_fc_units.tsv) kind=units ;;
    tasks_l2d_s4_fc_u2.tsv) kind=u2 ;; tasks_l2d_s4_fc_u0.tsv) kind=u0 ;;
    *) echo "refused: the table ${table} is not one of tasks_l2d_s4_fc_repro.tsv, tasks_l2d_s4_fc_probe.tsv, tasks_l2d_s4_fc_u2.tsv, tasks_l2d_s4_fc_u0.tsv, tasks_l2d_s4_fc_units.tsv" >&2; return 1 ;;
  esac
  if [[ "${kind}" == u2 || "${kind}" == u0 ]]; then
    g="${study}/log/gate_l2d_s4_fc.txt"
    [[ -f "${g}" && "$(awk 'END { print NR }' "${g}")" -ge 2 ]] || { echo "refused: the forecast gate ${g} is missing or has fewer than two lines" >&2; return 1; }
    [[ "$(l2d_fc_line "${g}" 1)" == "PASS" ]] || { echo "refused: line 1 of ${g} is not PASS" >&2; return 1; }
    [[ "$(l2d_fc_line "${g}" 2)" == "label=${label}" ]] || { echo "refused: line 2 of ${g} is not label=${label}" >&2; return 1; }
  fi
  return 0
}

# The gate-only mode (3.1): the test runs only the gate function and exits with its status, before hpc/env.sh is sourced. It can only make this script stop earlier; under Slurm it is refused.
if [[ -n "${KN_L2D_S4_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_S4_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_S4_GATE_ONLY}" == 1 ]]; then
    l2d_fc_gate_check "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" "${KN_L2D_LABEL:-}" "$(basename "${KN_TABLE:-none}")"; exit $?
  fi
fi
# L2D-FC change (end)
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
: "${KN_TABLE:?}" "${KN_RUN2_KIND:?}" "${KN_L2D_LABEL:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"   # L2D-FC change
[[ "${KN_L2D_LABEL}" =~ ^l2d_s4_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_s4_<date>" >&2; exit 1; }   # L2D-FC change
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
# L2D-FC fix1 (remark 13): the engine test switch of package E can never reach a task
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP   # L2D-FC fix1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-FC change (begin; the label folder, KN_SUPERSEDE refused (G3), the gate before the Rscript call, no stage library)
: "${KN_L2D_S4_OUT:?}"
[[ "${KN_L2D_S4_OUT}" == "${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}" ]] || { echo "refused: KN_L2D_S4_OUT is not ${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-4 label is never overwritten)" >&2; exit 1; }
[[ "${KN_RUN2_LIBS:-}" != *lib_l2d* ]] || { echo "refused: a stage library (lib_l2d_*) is on the library path of a forecast task (N 8.2)" >&2; exit 1; }
l2d_fc_gate_check "${kn_hpc}" "${KN_L2D_LABEL}" "$(basename "${KN_TABLE}")" || { echo "refused: the forecast gate of stage 4 does not hold (design/D2d_STAGE4_r2.md 8.2)" >&2; exit 1; }
# L2D-FC change (end)
case "${KN_L2D_FC_STEP:-}" in   # L2D-FC change
  forecast) script=R/kn_l2d_fc_task_Ver2.R; : "${KN_RUN2_METHOD:?}" "${KN_RUN2_PLUGINS:?}" ;;   # L2D-FC change
  units) script=R/kn_l2d_fc_units_Ver3.R   # L2D-FC fix S-4c: the Ver3 unit step; it needs the unit-folder tag, which reaches the container as APPTAINERENV_KN_L2D_UNITS_TAG
         [[ "${KN_L2D_UNITS_TAG:-}" =~ ^u[0-9]+$ ]] || { echo "refused: KN_L2D_UNITS_TAG must be u followed by digits for STEP units (the unit-folder tag, e.g. u3)" >&2; exit 1; }   # L2D-FC fix S-4c
         export APPTAINERENV_KN_L2D_UNITS_TAG="${KN_L2D_UNITS_TAG}" ;;   # L2D-FC fix S-4c
  *) echo "unknown KN_L2D_FC_STEP ${KN_L2D_FC_STEP:-}" >&2; exit 2 ;;   # L2D-FC change
esac
# the stage-2 settings, passed into the container (kn_rscript runs with --cleanenv; APPTAINERENV_* is passed through)
export APPTAINERENV_KN_RUN2_KIND="${KN_RUN2_KIND}" APPTAINERENV_KN_RUN2_METHOD="${KN_RUN2_METHOD:-}" APPTAINERENV_KN_RUN2_PLUGINS="${KN_RUN2_PLUGINS:-}" \
       APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" APPTAINERENV_KN_RUN2_REQUIRE_NODES="${KN_RUN2_REQUIRE_NODES:-}" \
       APPTAINERENV_R_LIBS="${KN_RUN2_LIBS:-}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}" \
       APPTAINERENV_KN_L2D_S4_OUT="${KN_L2D_S4_OUT}" APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"   # L2D-FC change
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
  mkdir -p "${KN_L2D_S4_OUT}/failed"           # L2D-FC change: the final-failure list lies under the label folder
  printf '%s\t%s\t%s\texit %d\tmem %s\n' "$(date --iso-8601=seconds)" "${KN_TABLE}" "${task}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${KN_L2D_S4_OUT}/failed/l2d_s4_fc_final_memory_failed.tsv"   # L2D-FC change
fi
exit "${status}"
