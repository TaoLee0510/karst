# Settings of run p1_fixed_propagation_20261123_143418 on RED. Everything is written
# under RUN_ROOT; the paper data, the karst clone, earlier dev results, the OLD
# run (p1_p2_20261121_2328) and the TTR run (two_timepoint_reliability_20261122_152133)
# are bound read-only.
RUN_ID=p1_fixed_propagation_20261123_143418
RUN_ROOT="${RUN_ROOT:-/share/lab_crd/taoli/Project/karst_dev/${RUN_ID}}"
RUN_CODE="${RUN_ROOT}/code"
RUN_RESULTS="${RUN_RESULTS:-${RUN_ROOT}/results}"
RUN_TASKS="${RUN_ROOT}/tasks"
RUN_LOGS="${RUN_ROOT}/logs"
RUN_LIB="${RUN_ROOT}/lib/karst_fp"
PAPER_DATA=/share/lab_crd/M010_ALFAK_2023/ALFA-K/data
KARST_CLONE=/share/lab_crd/taoli/Project/karst
DEV_RESULTS_RO=/share/lab_crd/taoli/Project/karst_dev/results
OLD_RO=/share/lab_crd/taoli/Project/karst_dev/p1_p2_20261121_2328
TTR_RO=/share/lab_crd/taoli/Project/karst_dev/two_timepoint_reliability_20261122_152133
FD_RO=/share/lab_crd/taoli/Project/karst_dev/forecast_diag_20261123_101435
RUN_SIF=/share/lab_crd/taoli/Docker/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif
SIF_RSCRIPT=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript
EXTRA_LIB="${KARST_CLONE}/benchmark/paper/lib/extra_r"
RUN_EXCLUDE="${RUN_EXCLUDE:-hpctpa3pc0013,hpctpa3pc0016,hpctpa3pc0020,hpctpa3pc0021,hpctpa3pc0022,hpctpa3pc0023,hpctpa3pc0024,hpctpa3pc0028,hpctpa3pc0033,hpctpa3pc0062,hpctpa3pc0063}"

load_hpc_environment() {
  if ! command -v sbatch >/dev/null 2>&1 || ! command -v apptainer >/dev/null 2>&1; then
    local options="$-"
    set +eu
    source /etc/profile >/dev/null 2>&1
    [[ "${options}" == *e* ]] && set -e
    [[ "${options}" == *u* ]] && set -u
  fi
  command -v apptainer >/dev/null 2>&1 || { echo "apptainer is unavailable" >&2; return 1; }
}

# Rscript inside the image with RUN_LIB first on the library path. Each task
# gets its own TMPDIR (Rcpp caches, temporary files) under the job's scratch.
container_rscript() {
  local tmp="${TMPDIR:-/tmp}/fp_${SLURM_JOB_ID:-x}_${SLURM_ARRAY_TASK_ID:-0}_$$"
  mkdir -p "${tmp}"
  apptainer exec --cleanenv \
    --pwd "${RUN_CODE}" \
    --bind "${RUN_ROOT}:${RUN_ROOT}" \
    --bind "${tmp}:${tmp}" \
    --bind "${PAPER_DATA}:${PAPER_DATA}:ro" \
    --bind "${KARST_CLONE}:${KARST_CLONE}:ro" \
    --bind "${DEV_RESULTS_RO}:${DEV_RESULTS_RO}:ro" \
    --bind "${OLD_RO}:${OLD_RO}:ro" \
    --bind "${TTR_RO}:${TTR_RO}:ro" \
    --bind "${FD_RO}:${FD_RO}:ro" \
    --env "RUN_ROOT=${RUN_ROOT}" --env "RUN_CODE=${RUN_CODE}" --env "RUN_RESULTS=${RUN_RESULTS}" \
    --env "RUN_TASKS=${RUN_TASKS}" --env "RUN_LIB=${RUN_LIB}" --env "EXTRA_LIB=${EXTRA_LIB}" \
    --env "PAPER_DATA=${PAPER_DATA}" --env "KARST_CLONE=${KARST_CLONE}" --env "DEV_RESULTS_RO=${DEV_RESULTS_RO}" \
    --env "OLD_RO=${OLD_RO}" --env "TTR_RO=${TTR_RO}" --env "FD_RO=${FD_RO}" --env "TMPDIR=${tmp}" \
    --env "COLLECT_MODE=${COLLECT_MODE:-old}" --env "P2_BASE=${P2_BASE:-p2_confirm}" \
    --env "SLURM_ARRAY_TASK_ID=${SLURM_ARRAY_TASK_ID:-}" --env "SLURM_JOB_ID=${SLURM_JOB_ID:-}" \
    --env "OMP_NUM_THREADS=1" --env "OPENBLAS_NUM_THREADS=1" --env "MKL_NUM_THREADS=1" \
    "${RUN_SIF}" /bin/bash -c '
      source /usr/local/lib/pancankfls-runtime-env.sh
      export R_LIBS_USER="${RUN_LIB}:${R_LIBS_USER:-}:${EXTRA_LIB}"
      exec '"${SIF_RSCRIPT}"' --vanilla "$@"' rscript "$@"
  local status=$?
  rm -rf "${tmp}"
  return ${status}
}
