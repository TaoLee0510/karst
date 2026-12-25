# HPC settings of the multi-start check (../PLAN.md). Sourced by the other
# scripts. Writes only under MM_DIR; benchmark_rc is bound read only.
MM_DIR="${MM_DIR:-/share/lab_crd/taoli/Project/karst_dev/multimode_20261204_1520}"
BRC=/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc
MM_SIF=/share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4/Code/env/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif
MM_RSCRIPT=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript
# The build that made the benchmark_rc fits (run.Rds `package`).
MM_KARST_LIB="${BRC}/Code/env/lib/karst_50e5889"
MM_EXCLUDE="${MM_EXCLUDE:-hpctpa3pc0013,hpctpa3pc0020,hpctpa3pc0033,hpctpa3pc0063,hpctpa3pc0062,hpctpa3pc0028,hpctpa3pc0021,hpctpa3pc0024,hpctpa3pc0023,hpctpa3pc0016,hpctpa3pc0022,hpctpa3pc0061,hpctpa3pc0003,hpctpa3pc0027,hpctpa3pc0060,hpctpa3pc0007}"

mm_load_hpc() {
  if ! command -v sbatch >/dev/null 2>&1 || ! command -v apptainer >/dev/null 2>&1; then
    local options="$-"
    set +eu
    source /etc/profile >/dev/null 2>&1
    [[ "${options}" == *e* ]] && set -e
    [[ "${options}" == *u* ]] && set -u
  fi
  command -v apptainer >/dev/null 2>&1 || { echo "apptainer is unavailable" >&2; return 1; }
}

# Rscript in the rc image, working folder MM_DIR, karst 50e5889 first.
mm_rscript() {
  apptainer exec --cleanenv \
    --pwd "${MM_DIR}" \
    --bind "${MM_DIR}:${MM_DIR}" \
    --bind "${BRC}:${BRC}:ro" \
    --env "MM_LIB=${MM_KARST_LIB}" --env "MM_ENGINE=${MM_DIR}/R/mm_engine.R" --env "BRC=${BRC}" \
    --env "SLURM_ARRAY_TASK_ID=${SLURM_ARRAY_TASK_ID:-}" \
    --env "OMP_NUM_THREADS=1" --env "OPENBLAS_NUM_THREADS=1" --env "MKL_NUM_THREADS=1" \
    "${MM_SIF}" /bin/bash -c '
      [ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
      export R_LIBS_USER="${MM_LIB}:${R_LIBS_USER:-}"
      exec '"${MM_RSCRIPT}"' --vanilla "$@"' rscript "$@"
}
