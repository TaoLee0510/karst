# hpc/red_env.sh -- source it with RUN set, on RED only: image, excluded nodes and memory tiers come from the old study's hpc/env.sh (read only); acc_rscript runs R in the image.
source "$(dirname "${BASH_SOURCE[0]}")/../scripts/acc_env.sh"
[[ "${ACC_SITE}" == red ]] || { echo "this script runs on RED only" >&2; return 4 2>/dev/null || exit 4; }
export KN_DIR="${OLD}"; source "${OLD}/hpc/env.sh"
ACC_JOB_PREFIX="kn2_ua_acc131_"
#   acc_rscript script [args...]: only the code, the results and the old study are visible; the old study read only
acc_rscript() {
  ( v=(CODE RESULTS OLD RUN BASE KN_STUDY RVSIM_LIB ACC_EXTRA_READ ACC_MEM_GB ACC_R_LIBS_BASE R_LIBS SLURM_JOB_ID SLURM_ARRAY_JOB_ID SLURM_ARRAY_TASK_ID SLURM_RESTART_COUNT OMP_NUM_THREADS OPENBLAS_NUM_THREADS MKL_NUM_THREADS)
    for n in "${v[@]}"; do [[ -z "${!n:-}" ]] || export "APPTAINERENV_${n}=${!n}"; done
    exec apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${RUN}" --bind "${CODE}:${CODE}:ro" --bind "${RESULTS}:${RESULTS}" --bind "${OLD}:${OLD}:ro" "${KN_SIF}" /bin/bash -c '
      [ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
      exec '"${KN_RSCRIPT}"' --vanilla "$@"' rscript "$@" )
}
