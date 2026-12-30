# Paths and builds of the review round's code inside benchmark_rc, sourced by
# every shell script of the round. (Original: benchmark/review_2026_12/env/round_env.sh.)
#
# benchmark_rc (2026-12-03) regenerates every result with seeds:
#   ROUND_HOME   the round's workspace, Results/review: its code folders (lib,
#                sim, wp*, hpc, env/*.sh) are links into Code/review; data/,
#                fits/, scores/, tables/, figures/ ... are its results
#   RC_HOME      Results/review/.rc_view, a view with the rc freeze's layout:
#                Code -> Code/rc, data -> Data/rc, results_rc -> Results/rc
#                (the regenerated rc studies, never the frozen ones)
#   ROUND_SIF    the image (alfakR f93b2d2 = alfak-dev inside)
# The container binds benchmark_rc read only and ROUND_HOME writable, and
# seeds every R process from its task key (Code/common/rprofile.R).
ROUND_HOME="${ROUND_HOME:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
BENCH_HOME="${BENCH_HOME:-$(cd "${ROUND_HOME}/../.." && pwd)}"
ROUND_CODE="${BENCH_HOME}/Code/review"
RC_HOME="${ROUND_HOME}/.rc_view"
RC_DATA="${RC_HOME}/data"
RC_FROZEN="${RC_HOME}/results_rc"
ROUND_SIF="${ROUND_SIF:-/share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4/Code/env/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif}"
# identity of the code and the image, on the login node (Code/common/identity.sh)
source "${BENCH_HOME}/Code/common/identity.sh"
[[ -n "${RC_CODE_HASH:-}" ]] || bench_identity "${BENCH_HOME}" "${ROUND_SIF}"
ROUND_RSCRIPT=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript

KARST_COMMIT=50e5889
KARST_LIB="${BENCH_HOME}/Code/env/lib/karst_${KARST_COMMIT}"
ALFAK_DEV_COMMIT=f93b2d2
ALFAK_MAIN_COMMIT=4ad82b0
ALFAK_MAIN_LIB="${BENCH_HOME}/Code/env/lib/alfak_main_${ALFAK_MAIN_COMMIT}"
EXTRA_LIB="${BENCH_HOME}/Code/env/lib/extra_r"
# The simulators as a package (sim/build_rvsim.R), so that array tasks do not compile.
RVSIM_LIB="${BENCH_HOME}/Code/env/lib/rvsim"

# Slurm: qos and the nodes left out (container start failures seen there)
ROUND_QOS="${ROUND_QOS:-xxlarge}"
ROUND_EXCLUDE="${ROUND_EXCLUDE:-hpctpa3pc0013,hpctpa3pc0020,hpctpa3pc0033,hpctpa3pc0063,hpctpa3pc0062,hpctpa3pc0028,hpctpa3pc0021,hpctpa3pc0024,hpctpa3pc0023,hpctpa3pc0016,hpctpa3pc0022,hpctpa3pc0061,hpctpa3pc0003,hpctpa3pc0027,hpctpa3pc0060,hpctpa3pc0007}"
export ROUND_HOME BENCH_HOME ROUND_CODE RC_HOME RC_DATA RC_FROZEN ROUND_SIF ROUND_RSCRIPT KARST_COMMIT KARST_LIB \
  ALFAK_DEV_COMMIT ALFAK_MAIN_COMMIT ALFAK_MAIN_LIB EXTRA_LIB RVSIM_LIB ROUND_QOS ROUND_EXCLUDE

# The add-hours monitor of a Slurm job, qos small, 3 days.
round_monitor() {
  mkdir -p "${ROUND_HOME}/logs"
  sbatch --parsable --qos=small --time=3-00:00:00 \
    --output="${ROUND_HOME}/logs/monitor_%j.out" --error="${ROUND_HOME}/logs/monitor_%j.err" \
    --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE,ADD_HOURS_SCRIPT="${BENCH_HOME}/Code/rc/monitor/add_hours_to_running_array_jobs.sh" \
    "${BENCH_HOME}/Code/rc/monitor/submit_hourly_add_hours.sh" "$1" 3
}

# Rscript inside the image. ALFAK selects the alfak build on the library path:
#   ALFAK=dev  (default) the image's alfakR f93b2d2
#   ALFAK=main alfak-main's side library first, so library(alfakR) loads 4ad82b0
# KARST's library comes next and EXTRA_LIB last. Runs in CONTAINER_PWD
# (default ROUND_HOME). Variables named in ROUND_PASS_ENV (space separated)
# are passed in. The task key (default: script path relative to ROUND_HOME,
# arguments and alfak build) seeds the random number generator.
round_rscript() {
  local envs=() v libs
  case "${ALFAK:-dev}" in
    dev)  libs="${KARST_LIB}" ;;
    main) [[ -d "${ALFAK_MAIN_LIB}/alfakR" ]] || { echo "alfak-main is not built: ${ALFAK_MAIN_LIB}" >&2; return 1; }
          libs="${ALFAK_MAIN_LIB}:${KARST_LIB}" ;;
    *) echo "ALFAK must be dev or main" >&2; return 1 ;;
  esac
  for v in ROUND_HOME RC_HOME RC_DATA RC_FROZEN ${ROUND_PASS_ENV:-}; do envs+=("${v}=${!v:-}"); done
  # the prebuilt simulators, when built (RVSIM_BUILD=1 while building them)
  [[ "${RVSIM_BUILD:-0}" == 1 || ! -d "${RVSIM_LIB}/rvsim" ]] || envs+=("RVSIM_LIB=${RVSIM_LIB}")
  local script="$1"; shift
  local key="${RC_TASK_KEY:-review|${script#${ROUND_HOME}/}|$*|alfak=${ALFAK:-dev}}"
  # no absolute path of benchmark_rc in the key (seeds independent of where it lies)
  local h; for h in "${BENCH_HOME}" "$(realpath -m "${BENCH_HOME}")"; do key="${key//"${h}/"/}"; done
  local seed; seed=$(printf '%s' "benchmark_rc|${key}" | sha256sum | cut -c1-8); seed=$(( 16#${seed} % 2147483647 ))
  # benchmark_rc path guard (PLAN section 5): the ALFA-K paper's published
  # outputs (Data/rc/reference) are hidden under an empty folder unless the
  # step reads them as a labelled reference or for the reproduction check
  # (RC_ALLOW_REFERENCE=1); a step that reads them otherwise fails.
  local mask=()
  if [[ "${RC_ALLOW_REFERENCE:-0}" != 1 ]]; then
    mkdir -p "${ROUND_HOME}/.empty_dir"
    mask=(--bind "${ROUND_HOME}/.empty_dir:${BENCH_HOME}/Data/rc/reference:ro")
  fi
  # further writable folders of benchmark_rc (part E: Results/expansion), space
  # separated in ROUND_BIND_RW; empty by default (no change for the review round)
  local d r results; results="$(realpath -e "${BENCH_HOME}/Results")"
  for d in ${ROUND_BIND_RW:-}; do
    # resolved, so that ../ or a link (e.g. .rc_view/data -> Data/rc) cannot open a read-only input
    r="$(realpath -e "${d}" 2>/dev/null)" || { echo "ROUND_BIND_RW: ${d} does not exist" >&2; return 1; }
    [[ "${r}" == "${results}/"* && -d "${r}" && "${r}" != "${results}/review"* && "${d}" == "${BENCH_HOME}/Results/"* \
       && "${d}" != *"/../"* && "${d}" != *"/./"* && "${d}" != *".." ]] \
      || { echo "ROUND_BIND_RW: ${d} is not a folder under ${BENCH_HOME}/Results (outside Results/review)" >&2; return 1; }
    mask+=(--bind "${d}:${d}")
  done
  envs+=("ROUND_LIBS=${libs}"
         "EXTRA_LIB=${EXTRA_LIB}"
         "ALFAK=${ALFAK:-dev}"
         "BENCH_HOME=${BENCH_HOME}"
         "RC_TASK_KEY=${key}"
         "RC_TASK_SEED=${seed}"
         "RC_FINAL_MEMORY=${RC_FINAL_MEMORY:-}"
         "RC_CODE_HASH=${RC_CODE_HASH:-}"
         "RC_SIF_SHA256=${RC_SIF_SHA256:-}"
         "RC_ALLOW_REFERENCE=${RC_ALLOW_REFERENCE:-0}"
         "RC_SCRIPT=${script#${ROUND_HOME}/}"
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
    exec apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${CONTAINER_PWD:-${ROUND_HOME}}" \
      --bind "${BENCH_HOME}:${BENCH_HOME}:ro" --bind "${ROUND_HOME}:${ROUND_HOME}" ${mask[@]+"${mask[@]}"} \
      "${ROUND_SIF}" /bin/bash -c '
        source /usr/local/lib/pancankfls-runtime-env.sh
        export R_LIBS_USER="${ROUND_LIBS}:${R_LIBS_USER:-}${EXTRA_LIB:+:${EXTRA_LIB}}"
        exec '"${ROUND_RSCRIPT}"' --no-save --no-restore --no-site-file --no-environ "$@"' rscript "${script}" "$@"
  )
}
