# Paths of the KARST 1.1.4 rc freeze, sourced by every script in Code/.
#
# RC_HOME is the rc_1.1.4 folder (this file's parent's parent). Nothing here
# points outside it:
#   Code/       this code (read only inside the image)
#   Code/env/   the image (SIF), karst sources, locks and built libraries
#   data/       the inputs (read only inside the image)
#   results_rc/ the frozen results (read only inside the image; never written)
#   RC_RESULTS  where a run writes, default RC_HOME/rerun (same layout as
#               results_rc/, so a rerun is checked by comparing the two)
# benchmark_rc (2026-12-03): this copy of the rc freeze's code regenerates the
# freeze's results with seeds. RC_HOME is benchmark_rc; the code is
# Code/rc, the inputs Data/rc, the output root Results/rc. There are no frozen
# results to read: RC_FROZEN points at a folder that does not exist and is not
# mounted, and RC_UPSTREAM is always the run's own output root. Every KARST
# library name (karst_6ae2a24, karst_cd342db, karst_v4, karst_wip,
# karst_50e5889) resolves to the one build, KARST 50e5889 (Code/env/lib).
RC_HOME="${RC_HOME:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
RC_CODE="${RC_HOME}/Code/rc"
RC_DATA="${RC_HOME}/Data/rc"
RC_FROZEN="${RC_HOME}/Data/rc/NO_FROZEN_RESULTS"
RC_RESULTS="${RC_RESULTS:-${RC_HOME}/Results/rc}"
RC_UPSTREAM="${RC_RESULTS}"
RC_SIF="${RC_SIF:-/share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4/Code/env/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif}"
RC_RSCRIPT=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript
# Slurm: qos and the nodes left out (container start failures seen there)
RC_QOS="${RC_QOS:-xxlarge}"
RC_EXCLUDE="${RC_EXCLUDE:-hpctpa3pc0013,hpctpa3pc0020,hpctpa3pc0033,hpctpa3pc0063,hpctpa3pc0062,hpctpa3pc0028,hpctpa3pc0021,hpctpa3pc0024,hpctpa3pc0023,hpctpa3pc0016,hpctpa3pc0022,hpctpa3pc0061,hpctpa3pc0003,hpctpa3pc0027,hpctpa3pc0060,hpctpa3pc0007}"
export RC_HOME RC_CODE RC_DATA RC_FROZEN RC_RESULTS RC_UPSTREAM RC_SIF RC_RSCRIPT RC_QOS RC_EXCLUDE
case "$(realpath -m "${RC_RESULTS}")/" in
  "$(realpath -m "${RC_FROZEN}")"/*) echo "RC_RESULTS must not be inside results_rc (the frozen results)" >&2
                                      return 1 2>/dev/null || exit 1 ;;
esac

# Identity of the code and the image (Code/common/identity.sh), on the login node.
source "${RC_HOME}/Code/common/identity.sh"
[[ -n "${RC_CODE_HASH:-}" ]] || bench_identity "${RC_HOME}" "${RC_SIF}"

# A task key without the absolute path of benchmark_rc (logical or physical
# spelling): "<home>/x" becomes "x".
rc_relative_key() {
  local k="$1" h
  for h in "${RC_HOME}" "$(realpath -m "${RC_HOME}")" "${BENCH_HOME:-}"; do
    [[ -n "${h}" ]] && k="${k//"${h}/"/}"
  done
  printf '%s' "${k}"
}

# The add-hours monitor of a Slurm job (Code/monitor), qos small, 3 days.
rc_monitor() {
  mkdir -p "${RC_RESULTS}/logs"
  sbatch --parsable --qos=small --time=3-00:00:00 --output="${RC_RESULTS}/logs/monitor_%j.out" --error="${RC_RESULTS}/logs/monitor_%j.err" \
    --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE,ADD_HOURS_SCRIPT="${RC_CODE}/monitor/add_hours_to_running_array_jobs.sh" \
    "${RC_CODE}/monitor/submit_hourly_add_hours.sh" "$1" 3
}

# Rscript inside the image: Code, data and results_rc read only, RC_RESULTS
# writable; KARST_LIB first on the library path, EXTRA_LIB last. Runs in
# CONTAINER_PWD. Variables named in RC_PASS_ENV (space separated) are passed in
# (empty when unset, as the as-run scripts did); those in RC_PASS_ENV_IF_SET
# only when they are set.
# A CONTAINER_PWD inside Code/ is replaced by the same folder of a mirror of
# Code/ (RC_RESULTS/work/Code: folders real, files symbolic links to Code/,
# Code/env left out), so that a script reads Code/ through relative paths but
# whatever it writes into its working folder (e.g. a plot device's
# Rplots.pdf) lands in RC_RESULTS. Remove RC_RESULTS/work after adding files to Code/.
rc_container_rscript() {
  mkdir -p "${RC_RESULTS}/work"
  local envs=() v pwd="${CONTAINER_PWD:?}" farm="${RC_RESULTS}/work/Code"
  case "${pwd}/" in
    "${RC_CODE}/"*)
      ( flock 9
        if [[ ! -e "${farm}/.built" ]]; then
          rm -rf "${farm}"; mkdir -p "${farm}"
          for v in "${RC_CODE}"/*; do [[ "$(basename "${v}")" == env ]] || cp -rs "${v}" "${farm}/"; done
          touch "${farm}/.built"
        fi ) 9> "${RC_RESULTS}/work/.lock"
      pwd="${farm}${pwd#"${RC_CODE}"}" ;;
  esac
  for v in RC_HOME RC_RESULTS RC_UPSTREAM ${RC_PASS_ENV:-}; do envs+=("${v}=${!v:-}"); done
  for v in ${RC_PASS_ENV_IF_SET:-}; do [[ -z "${!v+x}" ]] || envs+=("${v}=${!v}"); done
  # benchmark_rc: the task key is the working folder (as given, before the
  # mirror substitution) and the argument list, with every absolute path of
  # benchmark_rc made relative to it, so that the seeds do not depend on where
  # benchmark_rc lies. The R profile seeds the random number generator from it
  # before the script runs (Code/common/rprofile.R); a script may re-key from
  # what it computes (run_task.R: the fit's identity).
  # An RC_TASK_KEY inherited by an array task (sbatch --export=ALL from a shell
  # that exported it) would give every task the same seed.
  if [[ -n "${SLURM_ARRAY_TASK_ID:-}" && -n "${RC_TASK_KEY:-}" ]]; then
    echo "RC_TASK_KEY is set in array task ${SLURM_ARRAY_TASK_ID}; refusing (every task would get one seed)" >&2
    return 2
  fi
  local key="${RC_TASK_KEY:-rc|${CONTAINER_PWD}|$*${SLURM_ARRAY_TASK_ID:+|array_task=${SLURM_ARRAY_TASK_ID}}}"
  key=$(rc_relative_key "${key}")
  local seed; seed=$(printf '%s' "benchmark_rc|${key}" | sha256sum | cut -c1-8); seed=$(( 16#${seed} % 2147483647 ))
  # benchmark_rc path guard (PLAN section 5): the ALFA-K paper's published
  # outputs (Data/rc/reference) are hidden under an empty folder unless the
  # step reads them as a labelled reference or for the reproduction check
  # (RC_ALLOW_REFERENCE=1); a step that reads them otherwise fails.
  local mask=()
  if [[ "${RC_ALLOW_REFERENCE:-0}" != 1 ]]; then
    mkdir -p "${RC_HOME}/Results/00_provenance/empty_dir"
    mask=(--bind "${RC_HOME}/Results/00_provenance/empty_dir:${RC_DATA}/reference:ro")
  fi
  envs+=("KARST_LIB=${KARST_LIB:?}" "EXTRA_LIB=${EXTRA_LIB:-}" "BENCH_HOME=${RC_HOME}" "RC_TASK_KEY=${key}"
         "RC_TASK_SEED=${seed}" "RC_FINAL_MEMORY=${RC_FINAL_MEMORY:-}" "RC_CODE_HASH=${RC_CODE_HASH:-}"
         "RC_SIF_SHA256=${RC_SIF_SHA256:-}" "RC_ALLOW_REFERENCE=${RC_ALLOW_REFERENCE:-0}"
         "RC_SCRIPT=${CONTAINER_PWD#${RC_HOME}/}|$1" "R_PROFILE_USER=${RC_HOME}/Code/common/rprofile.R"
         "SLURM_CPUS_PER_TASK=${SLURM_CPUS_PER_TASK:-1}" "SLURM_ARRAY_TASK_ID=${SLURM_ARRAY_TASK_ID:-}"
         "SLURM_JOB_ID=${SLURM_JOB_ID:-}" "SLURM_ARRAY_JOB_ID=${SLURM_ARRAY_JOB_ID:-}"
         "OMP_NUM_THREADS=1" "OPENBLAS_NUM_THREADS=1" "MKL_NUM_THREADS=1" "OMP_THREAD_LIMIT=1" "R_DATATABLE_NUM_THREADS=1")
  # apptainer's --env splits its value at commas (a task key with commas broke
  # a job): every variable goes in as APPTAINERENV_<name>, which --cleanenv
  # keeps and which is not split; the subshell keeps them out of the caller
  (
    for v in "${envs[@]}"; do export "APPTAINERENV_${v%%=*}=${v#*=}"; done
    exec apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${pwd}" \
      --bind "${RC_HOME}/Code:${RC_HOME}/Code:ro" --bind "${RC_DATA}:${RC_DATA}:ro" ${mask[@]+"${mask[@]}"} \
      --bind "${RC_RESULTS}:${RC_RESULTS}" --bind "${RC_HOME}/Results/00_provenance:${RC_HOME}/Results/00_provenance" \
      "${RC_SIF}" /bin/bash -c '
        source /usr/local/lib/pancankfls-runtime-env.sh
        export R_LIBS_USER="${KARST_LIB}:${R_LIBS_USER:-}${EXTRA_LIB:+:${EXTRA_LIB}}"
        exec '"${RC_RSCRIPT}"' --no-save --no-restore --no-site-file --no-environ "$@"' rscript "$@"
  )
}
