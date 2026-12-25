#!/usr/bin/env bash
# Replay of rows of a task table into a separate folder (G1a, F1). Run as a Slurm job, never on the login node:
#   sbatch ... --wrap "bash hpc/replay.sh NAME LIB TABLE ROW [ROW ...]"
#   NAME   pre/<name> or post/<name> (letters, digits, underscore): the output goes to ${DL_DIR}/replay/NAME
#   LIB    base | known | image   (lib_base, lib_known, or the image's own packages)
#   TABLE  task table, relative to DL_DIR (results/step1/tasks_<fit_type>[_sens1pct].tsv)
# The container call is dl_rscript()'s (hpc/env.sh, lines 69-80), with two values changed: DL_LIB comes from LIB,
# DL_OUT is ${DL_DIR}/replay/${NAME}. Rows run one after another; a failed row is recorded and the next row runs;
# the exit status is non-zero if any row failed.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source /share/lab_crd/taoli/Project/karst_dev/driver_landscape_20261204_1610/hpc/env.sh
NAME="${1:?usage: replay.sh NAME LIB TABLE ROW [ROW ...]}"; LIBARG="${2:?LIB}"; TABLE="${3:?TABLE}"; shift 3
[[ $# -gt 0 ]] || { echo "no rows" >&2; exit 2; }
[[ "${NAME}" =~ ^(pre|post)/[A-Za-z0-9_]+$ ]] || { echo "refused: NAME '${NAME}' must match ^(pre|post)/[A-Za-z0-9_]+$" >&2; exit 2; }
case "${LIBARG}" in
  base)  fit_type=karst_default ;;
  known) fit_type=karst_known ;;
  image) fit_type=alfak ;;
  *) echo "refused: LIB must be base, known or image" >&2; exit 2 ;;
esac
for row in "$@"; do [[ "${row}" =~ ^[0-9]+$ ]] || { echo "refused: row '${row}' is not a number" >&2; exit 2; }; done
[[ "${TABLE}" =~ ^results/step1/tasks_[a-z_0-9]+\.tsv$ ]] || { echo "refused: TABLE '${TABLE}'" >&2; exit 2; }
dl_load_hpc
dl_verify_sif
cd "${DL_DIR}"
mkdir -p "${DL_DIR}/replay/${NAME}"

replay_rscript() {
  local lib; lib=$(dl_lib_of "${fit_type}")
  local build_var="DL_BUILD_${fit_type}"
  (
    export APPTAINERENV_DL_LIB="${lib}" APPTAINERENV_BRC="${BRC}" APPTAINERENV_DL_OUT="${DL_DIR}/replay/${NAME}" \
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

failed=0
for row in "$@"; do
  status=0
  replay_rscript scripts/run_task.R "${row}" "${TABLE}" || status=$?
  printf '%s\t%s\t%s\t%s\texit %d\n' "$(date --iso-8601=seconds)" "${NAME}" "${TABLE}" "${row}" "${status}" >> "${DL_DIR}/replay/${NAME}/rows.tsv"
  [[ ${status} -eq 0 ]] || failed=$((failed + 1))
done
echo "replay ${NAME}: ${failed} of $# rows failed"
[[ ${failed} -eq 0 ]]
