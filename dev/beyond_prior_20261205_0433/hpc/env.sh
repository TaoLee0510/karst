# HPC settings of the "beyond the landscape prior" study, step 1 (brief W1.2). Sourced by the other
# scripts of this folder. Adapted from the driver study's hpc/env.sh (read only there). Writes only under
# BP_DIR; benchmark_rc and the driver study are bound read only.
#
#   BP_DIR       the study folder on the HPC (code, libraries, results)
#   BP_DRV       the driver study's folder on the HPC: the data sets of TB-D are read in place, read only
#   BRC          benchmark_rc on the HPC (repro.R, the own benchmark's scripts), read only
#   BP_SIF       the rc image: R 4.4.2, the freeze's image
#   BP_LIB       lib_bp: karst db9893c1 + driver_known.patch + the variant patches (W1.1), built by hpc/build_libs.sh
BP_DIR="${BP_DIR:-/share/lab_crd/taoli/Project/karst_dev/beyond_prior_20261205_0433}"
BP_DRV="${BP_DRV:-/share/lab_crd/taoli/Project/karst_dev/driver_landscape_20261204_1610}"
BRC="${BRC:-/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc}"
BP_SIF="${BP_SIF:-/share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4/Code/env/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif}"
# The freeze's value (benchmark_rc Code/env/env.sh BENCH_SIF_SHA256); bp_verify_sif() checks the image against it.
DL_SIF_SHA256_EXPECTED=efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9
BP_RSCRIPT=/app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript
BP_LIB="${BP_DIR}/lib_bp"
# The build record written to every sidecar: the source commit, plus the hash of the exported source that
# hpc/build_libs.sh wrote (log/lib_bp.src_sha256).
BP_BUILD_BASE="db9893c1+driver_known+bp_variants"   # the build is karst db9893c + driver_known.patch + the variant patches
bp_build_record() {
  local f="${BP_DIR}/log/lib_bp.src_sha256"
  # STABLE identifier of the build only: commit and variant set + SHA-256 of the exported source tree build/src_bp (hpc/build_libs.sh writes it; the same
  # recipe is scripts/bp_src_hash.sh). No path, host or run context: identical for every fit of one build on any machine.
  if [[ -s "${f}" ]]; then echo "${BP_BUILD_BASE}:$(sed -n 1p "${f}")"; else echo "${BP_BUILD_BASE}:unrecorded"; fi
}
# The arguments W1.1's build must have in fit_sparse_joint() (briefs/W1.1.md; the final names come from
# log/W1.1.md). hpc/build_libs.sh stops if one is missing. One place to change a name.
BP_REQUIRED_ARGUMENTS="driver_chromosomes initial_centring initial_prior_override history_combine driver_step chromosome_effect domain_observed major_residual_scale"

# Maintenance window (no array may run across it; PLAN_Ver4 section 2): local time of the cluster.
BP_MAINT_START="2026-12-08 12:00"   # reservation 2026Q4Maintenance (W1.5, log/hpc.md); it was 2026-12-09 06:00 until 2026-12-05 evening
BP_MAINT_END="2026-12-11 18:00"

# Nodes left out (container start failures seen in the earlier rounds); the driver study's list.
BP_EXCLUDE="${BP_EXCLUDE:-hpctpa3pc0013,hpctpa3pc0020,hpctpa3pc0033,hpctpa3pc0063,hpctpa3pc0062,hpctpa3pc0028,hpctpa3pc0021,hpctpa3pc0024,hpctpa3pc0023,hpctpa3pc0016,hpctpa3pc0022,hpctpa3pc0061,hpctpa3pc0003,hpctpa3pc0027,hpctpa3pc0060,hpctpa3pc0007}"

# The arrays (task tables results/step1/tasks_<array>_b<batch>.tsv).
BP_ARRAYS="tbd_base tbd_var_A0 tbd_var_A1 tbd_B7b tbd_X tbd_H tbo g1"

# First memory tier and time limit per array (results/step1/resources.md; the resource script's numbers).
# Memory tiers: 8G -> 16G -> 32G -> 64G -> 128G -> 256G -> 512G -> 1000G. A task that runs out of memory
# leaves no file; hpc/submit.sh --array <missing rows> --mem <next tier> reruns it. The failed-fit record
# (RC_FINAL_MEMORY=1) is written only at 1000G.
BP_TIERS="8G 16G 32G 64G 128G 256G 512G 1000G"
bp_memory_of() { case "$1" in tbd_base|tbd_var_A0|tbd_var_A1|tbd_B7b|tbd_X|tbd_H|tbo) echo 8G ;; g1) echo 16G ;; *) return 1 ;; esac; }
bp_time_of()   { case "$1" in tbd_base) echo 04:00:00 ;; tbd_var_A0|tbd_var_A1|tbd_B7b|tbd_X|tbd_H|tbo) echo 08:00:00 ;; g1) echo 12:00:00 ;; *) return 1 ;; esac; }
bp_next_tier() {  # the tier after $1, empty at the top
  local t prev=""
  for t in ${BP_TIERS}; do [[ "${prev}" == "$1" ]] && { echo "${t}"; return 0; }; prev="${t}"; done
  return 0
}

# Slurm and apptainer on the PATH (login shells have them; a batch job may not).
bp_load_hpc() {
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
# (Results/00_provenance/sif_sha256.txt). Both must match; the image itself is not re-read.
# Exports DL_SIF_SHA256 (recorded in every sidecar as image_sha256).
bp_verify_sif() {
  local rec="${BRC}/Results/00_provenance/sif_sha256.txt" stamp sha
  [[ -e "${BP_SIF}" ]] || { echo "the image is missing: ${BP_SIF}" >&2; return 1; }
  [[ -s "${rec}" ]] || { echo "no recorded image hash: ${rec}" >&2; return 1; }
  stamp=$(stat -c '%s %Y' "${BP_SIF}")
  sha=$(sed -n 1p "${rec}")
  [[ "$(sed -n 2p "${rec}")" == "${stamp}" ]] || { echo "the image's size or time differs from the record: ${stamp}" >&2; return 1; }
  [[ "${sha}" == "${DL_SIF_SHA256_EXPECTED}" ]] || { echo "the recorded image hash is not the freeze's: ${sha}" >&2; return 1; }
  export DL_SIF_SHA256="${sha}"
}

# Rscript in the image, working folder BP_DIR: bp_rscript script [args...]
# Isolation as benchmark_rc's bench_rscript: --cleanenv --no-home --no-mount bind-paths; only BP_DIR (read
# and write), BP_DRV and BRC (both read only) are bound, so no user R library can be loaded. One thread.
# No RC_TASK_SEED: the fit seeds itself from its own key (R/bp_task.R). BP_OUT is where results/step1/fits
# is written (default BP_DIR; hpc/submit.sh --replay sets replay/<name>). The values go in as APPTAINERENV_*
# because apptainer's --env splits at commas.
bp_rscript() {
  local out="${BP_OUT:-${BP_DIR}}"
  (
    export APPTAINERENV_BP_LIB="${BP_LIB}" APPTAINERENV_BRC="${BRC}" APPTAINERENV_BP_DRV="${BP_DRV}" APPTAINERENV_BP_OUT="${out}" \
           APPTAINERENV_BP_BUILD_HASH="$(bp_build_record)" APPTAINERENV_BP_RUN_CONTEXT="hpc" \
           APPTAINERENV_DL_SIF_SHA256="${DL_SIF_SHA256:-}" APPTAINERENV_DL_SIF_SHA256_EXPECTED="${DL_SIF_SHA256_EXPECTED}" \
           APPTAINERENV_RC_FINAL_MEMORY="${RC_FINAL_MEMORY:-}" APPTAINERENV_RC_SIF_SHA256="${DL_SIF_SHA256:-}" \
           APPTAINERENV_SLURM_JOB_ID="${SLURM_JOB_ID:-}" APPTAINERENV_SLURM_ARRAY_JOB_ID="${SLURM_ARRAY_JOB_ID:-}" \
           APPTAINERENV_SLURM_ARRAY_TASK_ID="${SLURM_ARRAY_TASK_ID:-}" \
           APPTAINERENV_OMP_NUM_THREADS=1 APPTAINERENV_OPENBLAS_NUM_THREADS=1 APPTAINERENV_MKL_NUM_THREADS=1 \
           APPTAINERENV_OMP_THREAD_LIMIT=1 APPTAINERENV_R_DATATABLE_NUM_THREADS=1
    exec apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${BP_DIR}" --bind "${BP_DIR}:${BP_DIR}" \
      --bind "${BP_DRV}:${BP_DRV}:ro" --bind "${BRC}:${BRC}:ro" \
      "${BP_SIF}" /bin/bash -c '
        [ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
        exec '"${BP_RSCRIPT}"' --vanilla "$@"' rscript "$@"
  )
}
