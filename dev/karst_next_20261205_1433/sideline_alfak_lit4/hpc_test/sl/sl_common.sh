# Common settings of the side line's HPC tests (SL4). Source from a script that runs on the HPC.
SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
OLD=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433        # read only: never written, built in or synced into
source /etc/profile >/dev/null 2>&1 || true
unset KN_DIR
source "${SIDE}/B/hpc/env.sh"      # KN_SIF, KN_RSCRIPT, KN_EXCLUDE, kn_load_hpc, kn_verify_sif (KN_DIR = SIDE/B)
kn_load_hpc; kn_verify_sif
# Rscript in the image, the whole side-line folder bound read-write, read-only extra binds in SL_BIND_RO (':'-separated); same flags as kn_rscript
sl_rscript() {
  (
    export APPTAINERENV_OMP_NUM_THREADS=1 APPTAINERENV_OPENBLAS_NUM_THREADS=1 APPTAINERENV_MKL_NUM_THREADS=1 APPTAINERENV_OMP_THREAD_LIMIT=1 \
           APPTAINERENV_SL_LIB="${SL_LIB:-}" APPTAINERENV_SL_TREE="${SL_TREE:-}" APPTAINERENV_SL_OLD="${OLD}" APPTAINERENV_SL_SIDE="${SIDE}"
    binds=(--bind "${SIDE}:${SIDE}")
    IFS=':' read -ra ro <<< "${SL_BIND_RO:-}"
    for p in ${ro[@]+"${ro[@]}"}; do if [[ -n "${p}" ]]; then binds+=(--bind "${p}:${p}:ro"); fi; done
    exec apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${SIDE}" "${binds[@]}" "${KN_SIF}" /bin/bash -c '
      [ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
      exec '"${KN_RSCRIPT}"' --vanilla "$@"' rscript "$@"
  )
}
