# HPC settings of the karst_next study (package C5b). Sourced by the other scripts of this folder.
# Adapted from dev/driver_landscape_20261204_1610/hpc/env.sh (sha256 recorded in ../log/C5b.md). Writes only under KN_DIR.
#   KN_DIR     the study folder on the HPC (code, tables, libraries, results): outside the karst clone
#   KN_SIF     the rc image, read only (the freeze's: R 4.4.2)
#   KN_LIB     this study's rvsim library, built on the HPC by hpc/build_lib.sh
#   KN_OUT     results root (KN_DIR/results)
source "$(dirname "${BASH_SOURCE[0]}")/study_path.sh"   # KN_HPC_STUDY_DIR: the one setting that names the study folder (hpc/study_path.sh)
KN_DIR="${KN_DIR:-${KN_HPC_STUDY_DIR}}"
# a folder's scripts must run in that folder: KN_DIR (also from the environment) must be the folder that holds this hpc/ (the old folder's jobs and logs are never touched)
[[ "$(cd "${KN_DIR}" 2>/dev/null && pwd -P)" == "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)" ]] || { echo "env.sh: KN_DIR (${KN_DIR}) is not the folder of these scripts ($(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P))" >&2; return 1 2>/dev/null || exit 1; }
KN_SIF="${KN_SIF:-/share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4/Code/env/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif}"
KN_SIF_SHA256_EXPECTED=efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9
KN_RSCRIPT=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript
KN_LIB="${KN_DIR}/lib_rvsim_kn"
KN_OUT="${KN_OUT:-${KN_DIR}/results}"   # side line (SL4): may be set to the side-line folder, so that the results lie in <side folder>/<stem>/
# maintenance window (PLAN.md 12): no array may run across it
KN_MAINT_START="2026-12-08 12:00:00"   # scontrol show reservation: 2026Q4Maintenance; submit.sh checks it against the HPC at every submission
KN_MAINT_END="2026-12-11 18:00:00"
KN_EXCLUDE="${KN_EXCLUDE:-hpctpa3pc0013,hpctpa3pc0020,hpctpa3pc0033,hpctpa3pc0063,hpctpa3pc0062,hpctpa3pc0028,hpctpa3pc0021,hpctpa3pc0024,hpctpa3pc0023,hpctpa3pc0016,hpctpa3pc0022,hpctpa3pc0061,hpctpa3pc0003,hpctpa3pc0027,hpctpa3pc0060,hpctpa3pc0007}"
# memory tiers: a task that runs out of memory is rerun at the next tier; failed only at the top (KN_FINAL_MEMORY=1)
KN_TIERS=(4G 8G 16G 32G 64G 128G 256G 512G 1000G)

kn_load_hpc() {
  if ! command -v sbatch >/dev/null 2>&1 || ! command -v apptainer >/dev/null 2>&1; then
    local options="$-"; set +eu; source /etc/profile >/dev/null 2>&1
    [[ "${options}" == *e* ]] && set -e; [[ "${options}" == *u* ]] && set -u
  fi
  command -v apptainer >/dev/null 2>&1 || { echo "apptainer is unavailable" >&2; return 1; }
}

# The image's hash is checked by hpc/verify_sif.sh (sha256sum, once) which writes ${KN_DIR}/log/sif_verified.txt
# (sha, size, mtime). Here only size and mtime are compared with it; the benchmark_rc result folders are not read.
kn_verify_sif() {
  local rec="${KN_DIR}/log/sif_verified.txt" stamp
  [[ -e "${KN_SIF}" ]] || { echo "the image is missing: ${KN_SIF}" >&2; return 1; }
  [[ -s "${rec}" ]] || { echo "image not verified: run hpc/verify_sif.sh once" >&2; return 1; }
  stamp=$(stat -c '%s %Y' "${KN_SIF}")
  [[ "$(sed -n 2p "${rec}")" == "${stamp}" ]] || { echo "the image's size or time differs from the verified record" >&2; return 1; }
  [[ "$(sed -n 1p "${rec}")" == "${KN_SIF_SHA256_EXPECTED}" ]] || { echo "verified hash is not the freeze's" >&2; return 1; }
  export KN_SIF_SHA256="${KN_SIF_SHA256_EXPECTED}"
}

# Rscript in the image, working folder KN_DIR, only KN_DIR bound (KN_BIND_RO: extra read-only binds, ':'-separated,
# for the K1 stored-trajectory compare). --cleanenv --no-home --no-mount bind-paths: no user R library is visible.
#   kn_rscript script [args...]
kn_rscript() {
  (
    export APPTAINERENV_KN_STUDY="${KN_DIR}" APPTAINERENV_KN_OUT="${KN_OUT}" APPTAINERENV_RVSIM_LIB="${KN_LIB}" \
           APPTAINERENV_KN_SIF_SHA256="${KN_SIF_SHA256:-}" APPTAINERENV_KN_EXTRA_ALLOWED="${KN_EXTRA_ALLOWED:-}" \
           APPTAINERENV_KN_CODE_HASH="${KN_CODE_HASH:-}" APPTAINERENV_KN_SUPERSEDE="${KN_SUPERSEDE:-}" \
           APPTAINERENV_SLURM_JOB_ID="${SLURM_JOB_ID:-}" APPTAINERENV_SLURM_ARRAY_JOB_ID="${SLURM_ARRAY_JOB_ID:-}" \
           APPTAINERENV_SLURM_ARRAY_TASK_ID="${SLURM_ARRAY_TASK_ID:-}" \
           APPTAINERENV_OMP_NUM_THREADS=1 APPTAINERENV_OPENBLAS_NUM_THREADS=1 APPTAINERENV_MKL_NUM_THREADS=1 \
           APPTAINERENV_OMP_THREAD_LIMIT=1 APPTAINERENV_R_DATATABLE_NUM_THREADS=1
    binds=(--bind "${KN_DIR}:${KN_DIR}")
    case "${KN_OUT}/" in "${KN_DIR}/"*) ;; *) binds+=(--bind "${KN_OUT}:${KN_OUT}") ;; esac   # side line (SL4): results folder outside KN_DIR
    IFS=':' read -ra ro <<< "${KN_BIND_RO:-}"
    for p in ${ro[@]+"${ro[@]}"}; do if [[ -n "${p}" ]]; then binds+=(--bind "${p}:${p}:ro"); fi; done
    exec apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${KN_DIR}" "${binds[@]}" "${KN_SIF}" /bin/bash -c '
      [ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
      exec '"${KN_RSCRIPT}"' --vanilla "$@"' rscript "$@"
  )
}

# seconds since epoch of a "YYYY-MM-DD HH:MM:SS" local time (GNU date)
# md5 of the library's sources.tsv: what the gate files (log/gate_*.txt) are bound to
kn_lib_md5() { md5sum "${KN_LIB}/rvsim/sources.tsv" | awk '{print $1}'; }
# gate file: line 1 PASS, line 2 library_md5=<current library>; anything else is not a pass
kn_gate_ok() { [[ -s "$1" && "$(sed -n 1p "$1")" == PASS && "$(sed -n 2p "$1")" == "library_md5=$(kn_lib_md5)" ]]; }
kn_gate_write() { printf '%s\nlibrary_md5=%s\n%s\n%s\n' "$2" "$(kn_lib_md5)" "$(date --iso-8601=seconds)" "${3:-}" > "$1"; }
# The one place the maintenance start is turned into a Slurm deadline: one hour before it (KN_MAINT_START above). A job with --deadline is
# removed by Slurm if it cannot finish before it, so neither a task nor a monitor can start and run into the maintenance, however long it
# waited in the queue (a time limit counts from the START of a job, not from its submission). Empty after the window: no deadline then.
# (computed through epoch seconds: GNU date reads "06:00:00 - 1 hour" as a time-zone offset and gives 03:00, found by the harness)
kn_deadline_iso() { date -d "@$(( $(date -d "${KN_MAINT_START}" +%s) - 3600 ))" '+%Y-%m-%dT%H:%M:%S'; }
kn_epoch() { date -d "$1" +%s; }
