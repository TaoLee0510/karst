#!/usr/bin/env bash
# One task of an array of stage M1 of line L2d (step M1.7; design/D2d_RATE_M1_r2.md 4.2, 9: one population, one data set, one truth object, one fit or one forecast run per Slurm task).
# Written in the pattern of hpc/l2d_form_array_task_Ver2.sh (not edited). The task number = SLURM_ARRAY_TASK_ID + KN_ARRAY_OFFSET. No retry for the exit codes that are not a container start
# (3 input missing, 4 out of memory in R, 5 guard refusal).
# Environment (hpc/l2d_m1_submit_Ver2.sh, --export=ALL): KN_M1_KIND (population|dataset|truth|fit|forecast) KN_M1_METHOD (forecast: karst|ref_true_landscape|ref_neutral) KN_TABLE KN_ARRAY_OFFSET
#   KN_MEM_TIER KN_FINAL_MEMORY KN_SUPERSEDE KN_CODE_HASH KN_L2D_LABEL (l2d_m1p_<date>: the pilot AND its timing unit, one label, one folder; l2d_m1c_<date> for the core; l2d_m1g_gates for the gate-8b work folder)
# Results are under results_hpc/l2d/<label>/{populations,datasets,truths,nodes_by_rate,run2}/, never under the stage-2 folder. Libraries: fit lib_l2d_rate; forecast lib_l2d_engine; the three
# simulator tasks load the study's rvsim library (hpc/env.sh KN_LIB).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/l2d_m1_common.sh"
kn_m1_init
: "${KN_M1_KIND:?}" "${KN_TABLE:?}" "${KN_L2D_LABEL:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"
[[ "${KN_L2D_LABEL}" =~ ^l2d_m1[pcg]_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_m1<p|c>_<date> or l2d_m1g_gates" >&2; exit 1; }
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
# no test switch can reach the container: KN_L2D_TEST would waive the library-folder rules of the plug-ins
unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
out="${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}"
case "${out}" in "${KN_DIR}/results_hpc/l2d/"*) ;; *) echo "refused: the output root ${out} is not under results_hpc/l2d/" >&2; exit 1 ;; esac
export APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}" \
       APPTAINERENV_KN_L2D_M1_POPULATIONS="${out}/populations" APPTAINERENV_KN_L2D_M1_DATASETS="${out}/datasets" APPTAINERENV_KN_L2D_M1_TRUTH="${out}/truths"
case "${KN_M1_KIND}" in
  population) script=R/kn_l2d_m1_population_task_Ver2.R; args=("${KN_TABLE}" "${task}") ;;
  dataset)    script=R/kn_l2d_m1_dataset_task_Ver2.R;    args=("${KN_TABLE}" "${task}") ;;
  truth)      script=R/kn_l2d_m1_truth_task_Ver2.R;      args=("${KN_TABLE}" "${task}") ;;
  fit)
    [[ -d "${KN_DIR}/lib_l2d_rate/karst" ]] || { echo "refused: lib_l2d_rate/karst is missing (hpc/l2d_m1_build_Ver2.sh)" >&2; exit 1; }
    script=R/kn_run2_task.R; args=("${KN_TABLE}" "${task}")
    export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_rate" APPTAINERENV_KN_RUN2_KIND=fit APPTAINERENV_KN_RUN2_METHOD=karst APPTAINERENV_KN_RUN2_PLUGINS=R/kn_l2d_rate_plugins_Ver2.R \
           APPTAINERENV_KN_RUN2_OUT="${out}/run2" APPTAINERENV_KN_RUN2_DATASETS="${out}/datasets" APPTAINERENV_KN_RUN2_NODES="${out}/nodes_by_rate" APPTAINERENV_KN_RUN2_REQUIRE_NODES=1 ;;
  forecast)
    : "${KN_M1_METHOD:?}"; [[ "${KN_M1_METHOD}" =~ ^(karst|ref_true_landscape|ref_neutral)$ ]] || { echo "refused: forecast method ${KN_M1_METHOD}" >&2; exit 1; }
    [[ -d "${KN_DIR}/lib_l2d_engine/alfakR" ]] || { echo "refused: lib_l2d_engine/alfakR is missing (hpc/l2d_m1_build_Ver2.sh)" >&2; exit 1; }
    script=R/kn_run2_task.R; args=("${KN_TABLE}" "${task}")
    export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_engine" APPTAINERENV_KN_RUN2_KIND=forecast APPTAINERENV_KN_RUN2_METHOD="${KN_M1_METHOD}" APPTAINERENV_KN_RUN2_PLUGINS=R/kn_l2d_m1_engine_Ver2.R \
           APPTAINERENV_KN_RUN2_OUT="${out}/run2" APPTAINERENV_KN_RUN2_DATASETS="${out}/datasets" APPTAINERENV_KN_RUN2_POPULATIONS="${out}/populations" ;;
  gate8b)
    # task = (block - 1) * 9 + engine index * 3 + map (1 to 3); engines old, new, old12 (design note 6, gate 8b: 200 replicates per task); KN_TABLE is the gate table (a development table read through the guard)
    [[ -d "${KN_DIR}/lib_l2d_engine/alfakR" ]] || { echo "refused: lib_l2d_engine/alfakR is missing (hpc/l2d_m1_build_Ver2.sh)" >&2; exit 1; }
    engines=(old new old12); blk=$(( (task - 1) / 9 + 1 )); rem=$(( (task - 1) % 9 )); eng="${engines[$(( rem / 3 ))]}"; map=$(( rem % 3 + 1 ))
    script=R/kn_l2d_m1_gates_Ver2.R; args=(g8b-compute --table "${KN_TABLE}" --work "${out}/gates" --map "${map}" --engine "${eng}" --block "${blk}")
    export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_engine" ;;
  *) echo "refused: KN_M1_KIND ${KN_M1_KIND}" >&2; exit 1 ;;
esac
if [[ "${KN_M1_KIND}" == fit || "${KN_M1_KIND}" == forecast ]]; then
  export APPTAINERENV_KN_CODE_HASH="${KN_CODE_HASH:-}" APPTAINERENV_KN_SUPERSEDE="${KN_SUPERSEDE:-}"
fi
SECONDS=0
for attempt in 1 2; do
  status=0
  kn_rscript "${script}" "${args[@]}" || status=$?
  [[ ${status} -eq 0 ]] && exit 0
  case "${status}" in 3|4|5) break ;; esac              # not a container start: no retry
  [[ ${SECONDS} -lt ${KN_RETRY_WINDOW:-60} && ${attempt} -eq 1 ]] || break
  sleep "${KN_RETRY_PAUSE:-30}"
done
if [[ "${KN_FINAL_MEMORY:-}" == 1 ]]; then
  mkdir -p "${out}/failed"
  printf '%s\t%s\t%s\t%s\texit %d\tmem %s\n' "$(date --iso-8601=seconds)" "${KN_M1_KIND}" "${KN_TABLE}" "${task}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${out}/failed/final_memory_failed.tsv"
fi
exit "${status}"
