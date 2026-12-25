# HPC settings of the nlminb fix evaluation (../PLAN.md). Sourced by the other
# scripts. Writes only under FX_DIR; benchmark_rc is bound read only.
FX_DIR="${FX_DIR:-/share/lab_crd/taoli/Project/karst_dev/nlminb_fix_20261205}"
FX_COUNT=/share/lab_crd/taoli/Project/karst_dev/nlminb_failed_20261205
BRC=/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc
FX_SIF=/share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4/Code/env/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif
FX_R=/app/eb/software/R/4.4.2-gfbf-2024a/bin
# The patched build (50e5889 + patch/nlminb_failure.diff), and the round's own build.
FX_LIB="${FX_DIR}/lib"
FX_BASE_LIB="${BRC}/Code/env/lib/karst_50e5889"
FX_EXCLUDE="${FX_EXCLUDE:-hpctpa3pc0013,hpctpa3pc0020,hpctpa3pc0033,hpctpa3pc0063,hpctpa3pc0062,hpctpa3pc0028,hpctpa3pc0021,hpctpa3pc0024,hpctpa3pc0023,hpctpa3pc0016,hpctpa3pc0022,hpctpa3pc0061,hpctpa3pc0003,hpctpa3pc0027,hpctpa3pc0060,hpctpa3pc0007}"

fx_load_hpc() {
  if ! command -v sbatch >/dev/null 2>&1 || ! command -v apptainer >/dev/null 2>&1; then
    local options="$-"
    set +eu
    source /etc/profile >/dev/null 2>&1
    [[ "${options}" == *e* ]] && set -e
    [[ "${options}" == *u* ]] && set -u
  fi
  command -v apptainer >/dev/null 2>&1 || { echo "apptainer is unavailable" >&2; return 1; }
}

# Rscript in the rc image, working folder FX_DIR, the patched karst first.
fx_rscript() {
  apptainer exec --cleanenv \
    --pwd "${FX_DIR}" \
    --bind "${FX_DIR}:${FX_DIR}" --bind "${FX_COUNT}:${FX_COUNT}:ro" \
    --bind "${BRC}:${BRC}:ro" \
    --env "FX_LIB=${FX_LIB}" --env "BRC=${BRC}" --env "FX_COUNT=${FX_COUNT}" \
    --env "FX_MANIFEST=${FX_MANIFEST:-}" --env "FX_OUT=${FX_OUT:-}" --env "FX_ROW=${FX_ROW:-}" \
    --env "PAPER_DATA=${BRC}/Data/rc/paper" --env "PAPER_REF=${BRC}/Data/rc/reference/paper" \
    --env "BENCH_RESULTS=${FX_DIR}/paper_bench" \
    --env "SLURM_ARRAY_TASK_ID=${SLURM_ARRAY_TASK_ID:-}" \
    --env "OMP_NUM_THREADS=1" --env "OPENBLAS_NUM_THREADS=1" --env "MKL_NUM_THREADS=1" \
    "${FX_SIF}" /bin/bash -c '
      [ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
      export R_LIBS_USER="${FX_LIB}:${R_LIBS_USER:-}"
      exec '"${FX_R}"'/Rscript --vanilla "$@"' rscript "$@"
}
