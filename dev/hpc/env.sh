# Settings of the dev autorun on HPC (dev/PLAN.md); sourced by the other
# scripts. Everything is written under DEV_DIR; the karst clone (where the
# paper benchmark rounds run), the alfak2-era backup and the paper data are
# bound read-only.
DEV_DIR="${DEV_DIR:-/share/lab_crd/taoli/Project/karst_dev}"
DEV_REPO="${DEV_REPO:-${DEV_DIR}/repo}"
DEV_RESULTS="${DEV_RESULTS:-${DEV_DIR}/results}"
DEV_BACKUP_ROOT=/share/lab_crd/taoli/Project/alfak2_results_backup_2026-11-17
DEV_BACKUP="${DEV_BACKUP_ROOT}/validation/sparse_joint"
KARST_CLONE=/share/lab_crd/taoli/Project/karst
PAPER_DATA=/share/lab_crd/M010_ALFAK_2023/ALFA-K/data
ALFAK2_ERA_DIR=/share/lab_crd/taoli/Project/alfak2-paper-benchmark
# PANcanKFLs results of the real-data plan (dev/realdata), read only:
# data/ (inputs, NUMBAT outputs, annotation) and results/Annotation.
PANCAN_RESULTS=/share/lab_crd/taoli/Project/PANcanKFLs/Results
PANCAN_DATA=${PANCAN_RESULTS}/data
DEV_SIF=/share/lab_crd/taoli/Docker/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif
SIF_RSCRIPT=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript
# Packages the image lacks (glmmTMB), from the paper benchmark (read only).
EXTRA_LIB="${KARST_CLONE}/benchmark/paper/lib/extra_r"
# DEV_LIB names the karst build of a job: lib/<DEV_LIB> (e.g. karst_base).
DEV_LIB="${DEV_LIB:-karst_base}"
DEV_EXCLUDE="${DEV_EXCLUDE:-hpctpa3pc0013,hpctpa3pc0020,hpctpa3pc0033,hpctpa3pc0063}"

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

# Rscript inside the image with lib/${DEV_LIB} first on the library path.
container_rscript() {
  apptainer exec --cleanenv \
    --pwd "${DEV_REPO}" \
    --bind "${DEV_DIR}:${DEV_DIR}" \
    --bind "${DEV_BACKUP_ROOT}:${DEV_BACKUP_ROOT}:ro" \
    --bind "${KARST_CLONE}:${KARST_CLONE}:ro" \
    --bind "${PAPER_DATA}:${PAPER_DATA}:ro" \
    --bind "${ALFAK2_ERA_DIR}:${ALFAK2_ERA_DIR}:ro" \
    --bind "${PANCAN_RESULTS}:${PANCAN_RESULTS}:ro" \
    --env "DEV_REPO=${DEV_REPO}" --env "DEV_RESULTS=${DEV_RESULTS}" --env "DEV_BACKUP=${DEV_BACKUP}" \
    --env "DEV_LIBDIR=${DEV_DIR}/lib/${DEV_LIB}" --env "EXTRA_LIB=${EXTRA_LIB}" \
    --env "PAPER_DATA=${PAPER_DATA}" --env "KARST_CLONE=${KARST_CLONE}" --env "PANCAN_DATA=${PANCAN_DATA}" \
    --env "SLURM_ARRAY_TASK_ID=${SLURM_ARRAY_TASK_ID:-}" \
    --env "OMP_NUM_THREADS=1" --env "OPENBLAS_NUM_THREADS=1" --env "MKL_NUM_THREADS=1" \
    "${DEV_SIF}" /bin/bash -c '
      source /usr/local/lib/pancankfls-runtime-env.sh
      export R_LIBS_USER="${DEV_LIBDIR}:${R_LIBS_USER:-}:${EXTRA_LIB}"
      exec '"${SIF_RSCRIPT}"' --vanilla "$@"' rscript "$@"
}
