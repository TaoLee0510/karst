#!/usr/bin/env bash
# Common lines of the HPC scripts of stage M1 of line L2d (step M1.7; design/D2d_RATE_M1_r2.md efaa61a2, sections 3.7, 6, 9). Sourced, never run: the caller sets kn_hpc
# (the folder that holds hpc/; under sbatch it is SLURM_SUBMIT_DIR) first. Written in the pattern of hpc/l2d_form_build_Ver2.sh and hpc/l2d_form_submit_Ver2.sh (not edited).
#   kn_m1_init            under sbatch: the script this job was submitted from must be a file of kn_hpc (another study folder is refused); then env.sh, the HPC and the image
#   kn_m1_estimate TEXT   appends the estimate line to log/L2D_hpc_estimates.md (before any sbatch or work)
#   kn_m1_actual TEXT     appends the actual line to log/L2D_hpc_actual.md
#   kn_m1_install SRC OUT PKG FLAGS   R CMD INSTALL SRC into OUT/PKG on the node's local disk inside the image, then copies it; refuses to overwrite
# Slurm commands need a login shell: ssh <host> 'bash -lc "cd <study folder> && ..."'. Login nodes only submit and query (squeue, sacct) and make short single-core checks.
kn_m1_init() {
  if [[ -n "${SLURM_JOB_ID:-}" ]]; then
    local kn_cmd="" kn_try
    for kn_try in $(seq 1 "${KN_SCONTROL_TRIES:-5}"); do
      kn_cmd="$(scontrol show job "${SLURM_JOB_ID}" 2>/dev/null | tr ' ' '\n' | sed -n 's/^Command=//p' | head -1)" || true
      [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] && break
      echo "scontrol check ${kn_try}: Command=${kn_cmd:-none}; trying again in ${KN_SCONTROL_PAUSE:-10} s" >&2
      [[ "${kn_try}" -lt "${KN_SCONTROL_TRIES:-5}" ]] && sleep "${KN_SCONTROL_PAUSE:-10}"
    done
    [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] || { echo "refused: the script this job was submitted from cannot be read from Slurm (Command=${kn_cmd:-none})" >&2; return 1; }
    [[ "$(cd "$(dirname "${kn_cmd}")/.." && pwd -P)" == "$(cd "${kn_hpc}" && pwd -P)" ]] || { echo "refused: ${kn_cmd} was submitted from ${kn_hpc}, which is another study folder" >&2; return 1; }
  fi
  source "${kn_hpc}/hpc/env.sh" || return 1
  kn_load_hpc; kn_verify_sif
  cd "${KN_DIR}"; mkdir -p log logs
}
kn_m1_estimate() { echo "- $(date +%Y%m%dT%H%M%S) $1" >> "${KN_DIR}/log/L2D_hpc_estimates.md"; }
kn_m1_actual() { echo "- $(date +%Y%m%dT%H%M%S) $1" >> "${KN_DIR}/log/L2D_hpc_actual.md"; }
# sha256 of the lines "<sha256>  <path>" of DESCRIPTION, R/<pkg>.rdb, R/<pkg>.rdx, libs/<pkg>.so (sorted in the C locale): the build hash of the plug-ins and of the study's records.
kn_m1_build_sha() { local lib="$1" pkg="$2"; ( cd "${lib}/${pkg}" && sha256sum DESCRIPTION "R/${pkg}.rdb" "R/${pkg}.rdx" "libs/${pkg}.so" | LC_ALL=C sort -k2 | sha256sum | awk '{print $1}' ); }
# kn_m1_install SRC_DIR LIB_DIR PKG: the compiler flags of the stage-2 libraries; installed on the node's local disk (R's file.access() reports the share as not writable in the image).
kn_m1_install() {
  local src="$1" lib="$2" pkg="$3" local_dir kn_r
  [[ ! -e "${lib}/${pkg}" ]] || { echo "Refusing to overwrite ${lib}/${pkg}" >&2; return 1; }
  local_dir="$(mktemp -d "${TMPDIR:-/tmp}/kn_m1_install.XXXXXX")"; mkdir -p "${local_dir}/library" "${lib}"
  printf '%s\n' 'CXXFLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' 'CXX17FLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' > "${local_dir}/Makevars"
  kn_r="$(dirname "${KN_RSCRIPT}")/R"
  apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${KN_DIR}" --bind "${KN_DIR}:${KN_DIR}" --bind "${local_dir}:${local_dir}" --bind "${src}:${src}" "${KN_SIF}" /bin/bash -c "
    [ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
    set -euo pipefail
    export TMPDIR='${local_dir}' R_MAKEVARS_USER='${local_dir}/Makevars'
    '${kn_r}' CMD INSTALL --library='${local_dir}/library' '${src}' > '${local_dir}/install.log' 2>&1 || { cat '${local_dir}/install.log' >&2; exit 1; }
    if command -v ldd >/dev/null 2>&1 && ldd '${local_dir}/library/${pkg}/libs/${pkg}.so' 2>/dev/null | grep -q 'not found'; then echo 'unresolved shared library' >&2; exit 1; fi" \
    || { rm -rf "${local_dir:?}"; return 1; }
  cp -a "${local_dir}/library/${pkg}" "${lib}/"; cp "${local_dir}/install.log" "${lib}/${pkg}_INSTALL.log"
  rm -rf "${local_dir:?}"
}
