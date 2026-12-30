# Paths, builds and the container call of benchmark_rc, sourced by every shell
# script. benchmark_rc regenerates every result of the review round with
# seeds (doc/plan/benchmark_rc_plan.md). It reads nothing from
# benchmark/review_2026_12 or benchmark/rc_1.1.4/results_rc: the container
# binds only BENCH_HOME, so those folders are not visible to any R process.
#
#   BENCH_HOME   this folder (benchmark/benchmark_rc)
#   BENCH_SIF    the image (the rc freeze's; alfakR f93b2d2 = alfak-dev inside)
#   *_LIB        side libraries built by Code/env/build_libs.sh into Code/env/lib
BENCH_HOME="${BENCH_HOME:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
BENCH_SIF="${BENCH_SIF:-/share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4/Code/env/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif}"
# identity of the code and the image, on the login node (Code/common/identity.sh)
source "${BENCH_HOME}/Code/common/identity.sh"
[[ -n "${RC_CODE_HASH:-}" ]] || bench_identity "${BENCH_HOME}" "${BENCH_SIF}"
BENCH_SIF_SHA256=efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9
BENCH_RSCRIPT=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript

KARST_COMMIT=50e5889
ALFAK_DEV_COMMIT=f93b2d2
ALFAK_MAIN_COMMIT=4ad82b0
BENCH_LIB="${BENCH_HOME}/Code/env/lib"
KARST_LIB="${BENCH_LIB}/karst_${KARST_COMMIT}"
ALFAK_MAIN_LIB="${BENCH_LIB}/alfak_main_${ALFAK_MAIN_COMMIT}"
EXTRA_LIB="${BENCH_LIB}/extra_r"
RVSIM_LIB="${BENCH_LIB}/rvsim"

# Slurm: qos and the nodes left out (container start failures seen in the round)
BENCH_QOS="${BENCH_QOS:-xxlarge}"
BENCH_EXCLUDE="${BENCH_EXCLUDE:-hpctpa3pc0013,hpctpa3pc0020,hpctpa3pc0033,hpctpa3pc0063,hpctpa3pc0062,hpctpa3pc0028,hpctpa3pc0021,hpctpa3pc0024,hpctpa3pc0023,hpctpa3pc0016,hpctpa3pc0022,hpctpa3pc0061,hpctpa3pc0003,hpctpa3pc0027,hpctpa3pc0060,hpctpa3pc0007}"
export BENCH_HOME BENCH_SIF BENCH_SIF_SHA256 BENCH_RSCRIPT KARST_COMMIT ALFAK_DEV_COMMIT ALFAK_MAIN_COMMIT \
  BENCH_LIB KARST_LIB ALFAK_MAIN_LIB EXTRA_LIB RVSIM_LIB BENCH_QOS BENCH_EXCLUDE

# The add-hours monitor of a Slurm job: qos small, 3 days.
bench_monitor() {
  mkdir -p "${BENCH_HOME}/Results/00_provenance/logs"
  sbatch --parsable --qos=small --time=3-00:00:00 \
    --output="${BENCH_HOME}/Results/00_provenance/logs/monitor_%j.out" \
    --error="${BENCH_HOME}/Results/00_provenance/logs/monitor_%j.err" \
    --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE,ADD_HOURS_SCRIPT="${BENCH_HOME}/Code/rc/monitor/add_hours_to_running_array_jobs.sh" \
    "${BENCH_HOME}/Code/rc/monitor/submit_hourly_add_hours.sh" "$1" 3
}

# SHA-256 of a string, as a 31-bit seed (first 8 hex digits mod 2^31 - 1).
bench_seed() {
  local h; h=$(printf '%s' "$1" | sha256sum | cut -c1-8)
  echo $(( 16#${h} % 2147483647 ))
}

# Rscript inside the image.
#   ALFAK=dev  (default) the image's alfakR f93b2d2
#   ALFAK=main alfak-main's side library first, so library(alfakR) loads 4ad82b0
# RC_TASK_KEY identifies the task (default: script path and arguments). The R
# profile Code/common/rprofile.R seeds the random number generator from it
# before the script runs. Only BENCH_HOME is bound (writable).
bench_rscript() {
  local script="$1"; shift
  local rel="${script#${BENCH_HOME}/}" libs
  case "${ALFAK:-dev}" in
    dev)  libs="${KARST_LIB}:${RVSIM_LIB}" ;;
    main) [[ -d "${ALFAK_MAIN_LIB}/alfakR" ]] || { echo "alfak-main is not built: ${ALFAK_MAIN_LIB}" >&2; return 1; }
          libs="${ALFAK_MAIN_LIB}:${KARST_LIB}:${RVSIM_LIB}" ;;
    *) echo "ALFAK must be dev or main" >&2; return 1 ;;
  esac
  local key="${RC_TASK_KEY:-${rel}|$*|alfak=${ALFAK:-dev}}"
  # no absolute path of benchmark_rc in the key (seeds independent of where it lies)
  local h; for h in "${BENCH_HOME}" "$(realpath -m "${BENCH_HOME}")"; do key="${key//"${h}/"/}"; done
  local seed; seed=$(bench_seed "benchmark_rc|${key}")
  local envs=() v
  for v in ${BENCH_PASS_ENV:-}; do envs+=("${v}=${!v:-}"); done
  # benchmark_rc path guard (PLAN section 5): the ALFA-K paper's published
  # outputs (Data/rc/reference) are hidden under an empty folder unless the
  # step reads them as a labelled reference or for the reproduction check
  # (RC_ALLOW_REFERENCE=1); a step that reads them otherwise fails.
  local mask=()
  if [[ "${RC_ALLOW_REFERENCE:-0}" != 1 ]]; then
    mkdir -p "${BENCH_HOME}/Results/00_provenance/empty_dir"
    mask=(--bind "${BENCH_HOME}/Results/00_provenance/empty_dir:${BENCH_HOME}/Data/rc/reference:ro")
  fi
  envs+=("BENCH_HOME=${BENCH_HOME}"
         "BENCH_LIBS=${libs}"
         "EXTRA_LIB=${EXTRA_LIB}"
         "ALFAK=${ALFAK:-dev}"
         "RC_TASK_KEY=${key}"
         "RC_TASK_SEED=${seed}"
         "RC_FINAL_MEMORY=${RC_FINAL_MEMORY:-}"
         "RC_CODE_HASH=${RC_CODE_HASH:-}"
         "RC_SIF_SHA256=${RC_SIF_SHA256:-}"
         "RC_ALLOW_REFERENCE=${RC_ALLOW_REFERENCE:-0}"
         "RC_SCRIPT=${rel}"
         "R_PROFILE_USER=${BENCH_HOME}/Code/common/rprofile.R"
         "SLURM_CPUS_PER_TASK=${SLURM_CPUS_PER_TASK:-1}"
         "SLURM_ARRAY_TASK_ID=${SLURM_ARRAY_TASK_ID:-}"
         "SLURM_JOB_ID=${SLURM_JOB_ID:-}"
         "SLURM_ARRAY_JOB_ID=${SLURM_ARRAY_JOB_ID:-}"
         "OMP_NUM_THREADS=1"
         "OPENBLAS_NUM_THREADS=1"
         "MKL_NUM_THREADS=1"
         "OMP_THREAD_LIMIT=1"
         "R_DATATABLE_NUM_THREADS=1")
  # apptainer's --env splits its value at commas: every variable goes in as
  # APPTAINERENV_<name>, which --cleanenv keeps and which is not split; the
  # subshell keeps them out of the caller
  (
    for v in "${envs[@]}"; do export "APPTAINERENV_${v%%=*}=${v#*=}"; done
    exec apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${CONTAINER_PWD:-${BENCH_HOME}}" \
      --bind "${BENCH_HOME}:${BENCH_HOME}" ${mask[@]+"${mask[@]}"} \
      "${BENCH_SIF}" /bin/bash -c '
        source /usr/local/lib/pancankfls-runtime-env.sh
        export R_LIBS_USER="${BENCH_LIBS}:${R_LIBS_USER:-}${EXTRA_LIB:+:${EXTRA_LIB}}"
        exec '"${BENCH_RSCRIPT}"' --no-save --no-restore --no-site-file --no-environ "$@"' rscript "${script}" "$@"
  )
}
