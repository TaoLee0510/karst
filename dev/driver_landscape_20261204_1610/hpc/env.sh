# HPC settings of the driver-landscape study (PLAN_Ver2.md, section 10). Sourced by the other
# scripts of this folder. Writes only under DL_DIR; benchmark_rc is bound read only.
#
#   DL_DIR       the study folder on the HPC (code, data sets, libraries, results)
#   BRC          benchmark_rc on the HPC (repro.R, the own benchmark's scripts), read only
#   DL_SIF       the rc image: R 4.4.2, alfakR f93b2d2 (alfak-dev), the freeze's image
#   DL_LIB_BASE  karst db9893c1 as it is (KARST default)         built by hpc/build_libs.sh
#   DL_LIB_KNOWN karst db9893c1 + patches/driver_known.patch     built by hpc/build_libs.sh
DL_DIR="${DL_DIR:-/share/lab_crd/taoli/Project/karst_dev/driver_landscape_20261204_1610}"
BRC="${BRC:-/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc}"
DL_SIF="${DL_SIF:-/share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4/Code/env/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif}"
# The freeze's value (benchmark_rc Code/env/env.sh BENCH_SIF_SHA256); dl_verify_sif() checks the image against it.
DL_SIF_SHA256_EXPECTED=efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9
DL_RSCRIPT=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript
DL_LIB_BASE="${DL_DIR}/lib_base"
DL_LIB_KNOWN="${DL_DIR}/lib_known"
DL_ALFAK_COMMIT=f93b2d2
# Source commits recorded in every sidecar (DL_BUILD_<fit type>).
DL_BUILD_karst_default="db9893c1"
DL_BUILD_karst_known="db9893c1+driver_known.patch"
DL_BUILD_alfak="${DL_ALFAK_COMMIT}"
# Nodes left out (container start failures seen in the earlier rounds); the same list as the
# multi-start check and benchmark_rc.
DL_EXCLUDE="${DL_EXCLUDE:-hpctpa3pc0013,hpctpa3pc0020,hpctpa3pc0033,hpctpa3pc0063,hpctpa3pc0062,hpctpa3pc0028,hpctpa3pc0021,hpctpa3pc0024,hpctpa3pc0023,hpctpa3pc0016,hpctpa3pc0022,hpctpa3pc0061,hpctpa3pc0003,hpctpa3pc0027,hpctpa3pc0060,hpctpa3pc0007}"

# Memory and time limit per fit type: the resource table's proposal (results/step1/resources.md;
# G0 point 5). Override with --mem / --time of submit.sh only on the resource report's word.
dl_memory_of() { case "$1" in karst_default|karst_known) echo 8G ;; alfak) echo 16G ;; *) return 1 ;; esac; }
dl_time_of()   { case "$1" in karst_default|karst_known) echo 04:00:00 ;; alfak) echo 01:00:00 ;; *) return 1 ;; esac; }
dl_lib_of()    { case "$1" in karst_default) echo "${DL_LIB_BASE}" ;; karst_known) echo "${DL_LIB_KNOWN}" ;; alfak) echo image ;; *) return 1 ;; esac; }

# Slurm and apptainer on the PATH (login shells have them; a batch job may not).
dl_load_hpc() {
  if ! command -v sbatch >/dev/null 2>&1 || ! command -v apptainer >/dev/null 2>&1; then
    local options="$-"
    set +eu
    source /etc/profile >/dev/null 2>&1
    [[ "${options}" == *e* ]] && set -e
    [[ "${options}" == *u* ]] && set -u
  fi
  command -v apptainer >/dev/null 2>&1 || { echo "apptainer is unavailable" >&2; return 1; }
}

# The image is the freeze's: benchmark_rc records its SHA-256 with its size and modification time
# (Results/00_provenance/sif_sha256.txt, written by Code/common/identity.sh). Both must match; the
# image itself is not re-read. Exports DL_SIF_SHA256, which the runner needs for alfak.
dl_verify_sif() {
  local rec="${BRC}/Results/00_provenance/sif_sha256.txt" stamp sha
  [[ -e "${DL_SIF}" ]] || { echo "the image is missing: ${DL_SIF}" >&2; return 1; }
  [[ -s "${rec}" ]] || { echo "no recorded image hash: ${rec}" >&2; return 1; }
  stamp=$(stat -c '%s %Y' "${DL_SIF}")
  sha=$(sed -n 1p "${rec}")
  [[ "$(sed -n 2p "${rec}")" == "${stamp}" ]] || { echo "the image's size or time differs from the record: ${stamp}" >&2; return 1; }
  [[ "${sha}" == "${DL_SIF_SHA256_EXPECTED}" ]] || { echo "the recorded image hash is not the freeze's: ${sha}" >&2; return 1; }
  export DL_SIF_SHA256="${sha}"
}

# Rscript in the image, working folder DL_DIR: dl_rscript FIT_TYPE script [args...]
# The library of the fit type goes first on R's path inside R (DL_LIB, see R/dl_task.R). One thread.
# Isolation as benchmark_rc's bench_rscript (Code/env/env.sh): --cleanenv --no-home --no-mount bind-paths,
# only DL_DIR and BRC (read only) bound, so no user R library of the HPC home can be loaded.
# No RC_TASK_SEED: the fit seeds itself from its own key (R/dl_task.R). The values go in as
# APPTAINERENV_* because apptainer's --env splits at commas.
dl_rscript() {
  local fit_type="$1"; shift
  local lib; lib=$(dl_lib_of "${fit_type}")
  local build_var="DL_BUILD_${fit_type}"
  (
    export APPTAINERENV_DL_LIB="${lib}" APPTAINERENV_BRC="${BRC}" APPTAINERENV_DL_OUT="${DL_DIR}" \
           APPTAINERENV_DL_SIF_SHA256="${DL_SIF_SHA256:-}" APPTAINERENV_DL_SIF_SHA256_EXPECTED="${DL_SIF_SHA256_EXPECTED}" \
           "APPTAINERENV_${build_var}=${!build_var}" \
           APPTAINERENV_RC_FINAL_MEMORY="${RC_FINAL_MEMORY:-}" APPTAINERENV_RC_SIF_SHA256="${DL_SIF_SHA256:-}" \
           APPTAINERENV_SLURM_JOB_ID="${SLURM_JOB_ID:-}" APPTAINERENV_SLURM_ARRAY_JOB_ID="${SLURM_ARRAY_JOB_ID:-}" \
           APPTAINERENV_SLURM_ARRAY_TASK_ID="${SLURM_ARRAY_TASK_ID:-}" \
           APPTAINERENV_OMP_NUM_THREADS=1 APPTAINERENV_OPENBLAS_NUM_THREADS=1 APPTAINERENV_MKL_NUM_THREADS=1 \
           APPTAINERENV_OMP_THREAD_LIMIT=1 APPTAINERENV_R_DATATABLE_NUM_THREADS=1
    exec apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${DL_DIR}" --bind "${DL_DIR}:${DL_DIR}" --bind "${BRC}:${BRC}:ro" \
      "${DL_SIF}" /bin/bash -c '
        [ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
        exec '"${DL_RSCRIPT}"' --vanilla "$@"' rscript "$@"
  )
}
