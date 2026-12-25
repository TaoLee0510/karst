#!/usr/bin/env bash
# L2D-A4n fix2: hpc/l2d_a4n_array_task_Ver3.sh is a new version of hpc/l2d_a4n_array_task_Ver2.sh (sha256 97e8176aaa601aee6557da82f7c8f699489b95bc59af5a4c2965d079b48dc17a), which is unchanged. Changed and new lines carry `L2D-A4n fix2`.
# L2D-A4n fix2: every array task refuses when design/tables/t0_candidates.tsv exists; the _Ver3 gate.
# L2D-A4n fix1: hpc/l2d_a4n_array_task_Ver2.sh is a new version of hpc/l2d_a4n_array_task.sh (sha256 c8495a8705d8fce8f6e43f040c2d4b3e3663a8126253f6a06984f95c3c9756cf), which is unchanged. Changed and new lines carry `L2D-A4n fix1`.
# L2D-A4n fix1: sources hpc/l2d_a4n_gate_Ver2.sh; the qualification task is R/kn_l2d_a4n_qualify_Ver2.R. Nothing else differs.
# hpc/l2d_a4n_array_task.sh -- L2D-A4n change: marked copy of hpc/l2d_cpl_array_task_Ver2.sh (sha256 30436dcc1de739eac81b1a4533b9b7c7a11bd7a4c781dbcc542e668c27641ffc), step L2D_A4_3.1a. The original is unchanged. Every changed line is marked `L2D-A4n change`.
# Ver2 of hpc/l2d_cpl_array_task.sh (which is unchanged), fix round L2D_C.6afix of audit L2D_C.6a (changed lines carry `L2D_C.6afix`): the measure kernel's folder is required (finding 5), the other Ver2 file names.   # L2D_C.6afix
# One task of an array of stage C of line L2d (step C.4; design/D2d_COUPLING_r2.md 15.5; one population, one data set, one truth object or one landscape qualification per Slurm task).
# In the form of hpc/l2d_m1_array_task_Ver2.sh (not edited). The task number = SLURM_ARRAY_TASK_ID + KN_ARRAY_OFFSET. No retry for the exit codes that are not a container start
# (3 input missing, 4 out of memory in R, 5 guard refusal).
# Environment (hpc/l2d_a4n_submit_Ver3.sh, --export=ALL; L2D-A4n fix1): KN_A4N_KIND (population|dataset|truth|qual) KN_TABLE KN_ARRAY_OFFSET KN_MEM_TIER KN_FINAL_MEMORY KN_L2D_LABEL (l2d_a4new_<yyyymmdd>) KN_A4N_PROTOCOL_SHA.   # L2D-A4n change   # L2D-A4n fix2
# Results are under results_hpc/l2d/<label>/{populations,datasets,truths,qual}/. The tasks run the PATCHED simulators and landscape code of stage C (folders lib_l2d_cpl_rvsim and lib_l2d_cpl_code
# under KN_DIR, built by hpc/l2d_cpl_build_Ver3.sh), never the study's own library (hpc/env.sh's KN_LIB is set to the patched one here, before kn_rscript reads it).   # L2D_C.6afix
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/l2d_a4n_gate_Ver3.sh" || exit 1   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"; mkdir -p log
l2d_a4n_absent_ok "${KN_DIR}" || exit 1   # design/tables/t0_candidates.tsv must be ABSENT in this stage (brief L2D_A4_3.1a_fix2)   # L2D-A4n fix2
: "${KN_A4N_KIND:?}" "${KN_TABLE:?}" "${KN_L2D_LABEL:?}" "${KN_A4N_PROTOCOL_SHA:?}" "${SLURM_ARRAY_TASK_ID:?not an array task}"   # L2D-A4n change
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label of this stage is never overwritten)" >&2; exit 1; }   # L2D-A4n change
l2d_a4n_label_ok "${KN_L2D_LABEL}" || { echo "refused: the label ${KN_L2D_LABEL} is not ${l2d_a4n_label_word}" >&2; exit 1; }   # L2D-A4n change
re_path='^[A-Za-z0-9_./-]+$'
[[ "${KN_TABLE}" =~ ${re_path} && "${KN_TABLE}" != /* && "${KN_TABLE}" != *..* && "${KN_TABLE}" == "results_hpc/l2d/${KN_L2D_LABEL}/tables/"*.tsv ]] || { echo "refused: the table must be results_hpc/l2d/${KN_L2D_LABEL}/tables/<name>.tsv (relative to KN_DIR)" >&2; exit 1; }
offset="${KN_ARRAY_OFFSET:-0}"
[[ "${offset}" =~ ^[0-9]+$ && "${SLURM_ARRAY_TASK_ID}" =~ ^[0-9]+$ ]] || { echo "refused: offset or array index is not a number" >&2; exit 1; }
task=$(( SLURM_ARRAY_TASK_ID + offset ))
for d in "${l2d_a4n_libs[@]}"; do [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing" >&2; exit 1; }; done   # L2D-A4n change
# every task checks the gate, the code list and the data protocol first   # L2D-A4n change
l2d_a4n_gate "${KN_DIR}" "${KN_L2D_LABEL}" || exit 1   # L2D-A4n change
l2d_a4n_job_protocol "${KN_DIR}" "${KN_L2D_LABEL}" "${KN_A4N_PROTOCOL_SHA}" "${KN_TABLE}" || exit 1   # L2D-A4n change
out="${KN_DIR}/results_hpc/l2d/${KN_L2D_LABEL}"
case "${out}" in "${KN_DIR}/results_hpc/l2d/"*) ;; *) echo "refused: the output root ${out} is not under results_hpc/l2d/" >&2; exit 1 ;; esac
KN_LIB="${KN_DIR}/lib_l2d_cpl_rvsim"      # the patched simulators; kn_rscript passes it as RVSIM_LIB
export APPTAINERENV_KN_MEM_TIER="${KN_MEM_TIER:-}" APPTAINERENV_KN_ARRAY_OFFSET="${offset}" APPTAINERENV_KN_CPL_CODE="${KN_DIR}/lib_l2d_cpl_code" \
       APPTAINERENV_KN_L2D_CPL_POPULATIONS="${out}/populations" APPTAINERENV_KN_L2D_CPL_DATASETS="${out}/datasets" APPTAINERENV_KN_L2D_CPL_TRUTH="${out}/truths" APPTAINERENV_KN_L2D_CPL_QUAL="${out}/qual"
case "${KN_A4N_KIND}" in   # L2D-A4n change
  population) script=R/kn_l2d_a4n_population_task.R; args=("${KN_TABLE}" "${task}") ;;   # L2D-A4n change
  dataset)    script=R/kn_l2d_a4n_dataset_task.R;    args=("${KN_TABLE}" "${task}") ;;   # L2D-A4n change
  truth)      script=R/kn_l2d_a4n_truth_task.R;      args=("${KN_TABLE}" "${task}") ;;   # L2D-A4n change
  qual)       script=R/kn_l2d_a4n_qualify_Ver2.R;    args=(task "${KN_TABLE}" "${task}") ;;   # L2D-A4n change   # L2D-A4n fix1
  *) echo "refused: KN_A4N_KIND ${KN_A4N_KIND}" >&2; exit 1 ;;   # L2D-A4n change
esac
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
  printf '%s\t%s\t%s\t%s\texit %d\tmem %s\n' "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${KN_A4N_KIND}" "${KN_TABLE}" "${task}" "${status}" "${SLURM_MEM_PER_NODE:-}" >> "${out}/failed/final_memory_failed.tsv"   # L2D-A4n change
fi
exit "${status}"
