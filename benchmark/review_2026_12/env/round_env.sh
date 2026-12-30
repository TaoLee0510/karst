# Paths and builds of round review_2026_12, sourced by every shell script of
# the round. Nothing here writes into the rc freeze (benchmark/rc_1.1.4), which
# the round reads only.
#
#   ROUND_HOME    this round's folder (benchmark/review_2026_12)
#   ROUND_CODE    the tracked code (= ROUND_HOME; results sit in folders beside it)
#   RC_HOME       the rc freeze: its data/ and results_rc/ are read only
#   ROUND_SIF     the image both alfak builds and KARST run in (the freeze's)
#
# Builds (README.md, "Methods"):
#   KARST       karst 50e5889 (v1.1.4-rc1), the freeze's library
#   alfak-dev   alfakR f93b2d2 (branch alfakR_dev2), installed in the image
#   alfak-main  alfakR 4ad82b0 (the paper's version), side library built by
#               env/build_alfak_main.sh
ROUND_HOME="${ROUND_HOME:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
ROUND_CODE="${ROUND_HOME}"
RC_HOME="${RC_HOME:-$(cd "${ROUND_HOME}/../rc_1.1.4" && pwd)}"
RC_DATA="${RC_HOME}/data"
RC_FROZEN="${RC_HOME}/results_rc"
ROUND_SIF="${ROUND_SIF:-${RC_HOME}/Code/env/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif}"
ROUND_RSCRIPT=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript

KARST_COMMIT=50e5889
KARST_LIB="${KARST_LIB:-${RC_HOME}/Code/env/lib/karst_${KARST_COMMIT}}"
ALFAK_DEV_COMMIT=f93b2d2
ALFAK_MAIN_COMMIT=4ad82b0
ALFAK_MAIN_LIB="${ALFAK_MAIN_LIB:-${ROUND_HOME}/env/lib/alfak_main_${ALFAK_MAIN_COMMIT}}"
EXTRA_LIB="${EXTRA_LIB:-${RC_HOME}/Code/env/lib/extra_r}"
# The simulators as a package (sim/build_rvsim.R), so that array tasks do not compile.
RVSIM_LIB="${RVSIM_LIB:-${ROUND_HOME}/env/lib/rvsim}"

# Slurm: qos and the nodes left out (container start failures seen there)
ROUND_QOS="${ROUND_QOS:-xxlarge}"
ROUND_EXCLUDE="${ROUND_EXCLUDE:-hpctpa3pc0013,hpctpa3pc0020,hpctpa3pc0033,hpctpa3pc0063,hpctpa3pc0062,hpctpa3pc0028,hpctpa3pc0021,hpctpa3pc0024,hpctpa3pc0023,hpctpa3pc0016,hpctpa3pc0022,hpctpa3pc0061,hpctpa3pc0003,hpctpa3pc0027}"
export ROUND_HOME ROUND_CODE RC_HOME RC_DATA RC_FROZEN ROUND_SIF ROUND_RSCRIPT KARST_COMMIT KARST_LIB \
  ALFAK_DEV_COMMIT ALFAK_MAIN_COMMIT ALFAK_MAIN_LIB EXTRA_LIB RVSIM_LIB ROUND_QOS ROUND_EXCLUDE

case "$(realpath -m "${ROUND_HOME}")/" in
  "$(realpath -m "${RC_HOME}")"/*) echo "ROUND_HOME must not be inside the rc freeze" >&2
                                   return 1 2>/dev/null || exit 1 ;;
esac

# The add-hours monitor of a Slurm job (the freeze's copy), qos small, 3 days.
round_monitor() {
  mkdir -p "${ROUND_HOME}/logs"
  sbatch --parsable --qos=small --time=3-00:00:00 \
    --output="${ROUND_HOME}/logs/monitor_%j.out" --error="${ROUND_HOME}/logs/monitor_%j.err" \
    --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE,ADD_HOURS_SCRIPT="${RC_HOME}/Code/monitor/add_hours_to_running_array_jobs.sh" \
    "${RC_HOME}/Code/monitor/submit_hourly_add_hours.sh" "$1" 3
}

# Rscript inside the image. ALFAK selects the alfak build on the library path:
#   ALFAK=dev  (default) the image's alfakR f93b2d2
#   ALFAK=main alfak-main's side library first, so library(alfakR) loads 4ad82b0
# KARST's library comes next and EXTRA_LIB last. The rc freeze is bound read
# only, the round's folder writable. Runs in CONTAINER_PWD (default ROUND_HOME).
# Variables named in ROUND_PASS_ENV (space separated) are passed in.
round_rscript() {
  local envs=() v libs
  case "${ALFAK:-dev}" in
    dev)  libs="${KARST_LIB}" ;;
    main) [[ -d "${ALFAK_MAIN_LIB}/alfakR" ]] || { echo "alfak-main is not built: ${ALFAK_MAIN_LIB}" >&2; return 1; }
          libs="${ALFAK_MAIN_LIB}:${KARST_LIB}" ;;
    *) echo "ALFAK must be dev or main" >&2; return 1 ;;
  esac
  for v in ROUND_HOME RC_HOME RC_DATA RC_FROZEN ${ROUND_PASS_ENV:-}; do envs+=(--env "${v}=${!v:-}"); done
  # the prebuilt simulators, when built (RVSIM_BUILD=1 while building them)
  [[ "${RVSIM_BUILD:-0}" == 1 || ! -d "${RVSIM_LIB}/rvsim" ]] || envs+=(--env "RVSIM_LIB=${RVSIM_LIB}")
  apptainer exec --cleanenv --pwd "${CONTAINER_PWD:-${ROUND_HOME}}" \
    --bind "${RC_HOME}:${RC_HOME}:ro" --bind "${ROUND_HOME}:${ROUND_HOME}" \
    "${envs[@]}" --env "ROUND_LIBS=${libs}" --env "EXTRA_LIB=${EXTRA_LIB}" --env "ALFAK=${ALFAK:-dev}" \
    --env "SLURM_CPUS_PER_TASK=${SLURM_CPUS_PER_TASK:-1}" --env "SLURM_ARRAY_TASK_ID=${SLURM_ARRAY_TASK_ID:-}" \
    --env "SLURM_JOB_ID=${SLURM_JOB_ID:-}" \
    --env "OMP_NUM_THREADS=1" --env "OPENBLAS_NUM_THREADS=1" --env "MKL_NUM_THREADS=1" \
    "${ROUND_SIF}" /bin/bash -c '
      source /usr/local/lib/pancankfls-runtime-env.sh
      export R_LIBS_USER="${ROUND_LIBS}:${R_LIBS_USER:-}${EXTRA_LIB:+:${EXTRA_LIB}}"
      exec '"${ROUND_RSCRIPT}"' --vanilla "$@"' rscript "$@"
}
