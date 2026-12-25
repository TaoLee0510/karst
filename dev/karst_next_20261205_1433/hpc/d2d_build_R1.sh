#!/usr/bin/env bash
# From the RED main study after audit, checksum verification and both static checks.
# sbatch --qos=xxlarge --time=01:00:00 --mem=16G --cpus-per-task=1 hpc/d2d_build_R1.sh
# One immutable library under STUDY/lib_d2d_l1r1. Separate identity gate by the runner.
#SBATCH --job-name=kn_d2d_build_R1
#SBATCH --output=logs/d2d_build_R1_%j.out
#SBATCH --error=logs/d2d_build_R1_%j.err
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ $# -eq 0 ]] || { echo "usage: d2d_build_R1.sh (no argument: one O-L1d build)" >&2; exit 2; }
# Under sbatch this script runs from Slurm's spool folder: env.sh is looked up in the folder the job was submitted from (KN_DIR),
# and Slurm's own record of the job is compared with it (the check of hpc/d2_build.sh, copied).
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
[[ -n "${SLURM_JOB_ID:-}" && -n "${SLURM_SUBMIT_DIR:-}" ]] || { echo "Submit via sbatch" >&2; exit 1; }
if [[ -n "${SLURM_JOB_ID:-}" ]]; then
  kn_cmd=""
  for kn_try in $(seq 1 "${KN_SCONTROL_TRIES:-5}"); do
    kn_cmd="$(scontrol show job "${SLURM_JOB_ID}" 2>/dev/null | tr ' ' '\n' | sed -n 's/^Command=//p' | head -1)" || true
    [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] && break
    echo "scontrol check ${kn_try}: Command=${kn_cmd:-none}; trying again in ${KN_SCONTROL_PAUSE:-10} s" >&2
    [[ "${kn_try}" -lt "${KN_SCONTROL_TRIES:-5}" ]] && sleep "${KN_SCONTROL_PAUSE:-10}"
  done
  [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] || { echo "refused: the script this job was submitted from cannot be read from Slurm (Command=${kn_cmd:-none})" >&2; exit 1; }
  [[ "$(cd "$(dirname "${kn_cmd}")/.." && pwd -P)" == "$(cd "${kn_hpc}" && pwd -P)" ]] || { echo "refused: ${kn_cmd} was submitted from ${kn_hpc}, which is another study folder; cd to the folder of the script first" >&2; exit 1; }
fi
source "${kn_hpc}/hpc/env.sh" || exit 1
[[ "$(cd "$KN_DIR" && pwd -P)" == /share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_main ]]
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"; mkdir -p log logs
export D2_STUDY="${KN_DIR}"
source "${KN_DIR}/build/d2d/common_R1.sh"
lib="${KN_DIR}/lib_d2d_l1r1"
[[ ! -e "$lib" && ! -L "$lib" ]] || { echo "Refusing to overwrite $lib" >&2; exit 1; }
command -v patch >/dev/null
LOCAL="$(mktemp -d "${TMPDIR:-/tmp}/kn_d2d_build_R1.XXXXXX")"; trap 'rm -rf "${LOCAL:?}"' EXIT
d2d_r1_source "${LOCAL}/karst"
printf '%s\n' 'CXXFLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' 'CXX17FLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' > "${LOCAL}/Makevars"
mkdir -p "${LOCAL}/library"
kn_r="$(dirname "${KN_RSCRIPT}")/R"
# R's file.access() reports the share as not writable inside the image: install on the node's local disk, then copy (as the rc libraries).
apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${KN_DIR}" --bind "${KN_DIR}:${KN_DIR}" --bind "${LOCAL}:${LOCAL}" "${KN_SIF}" /bin/bash -c "
  [ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
  set -euo pipefail
  export TMPDIR='${LOCAL}' R_MAKEVARS_USER='${LOCAL}/Makevars'
  '${kn_r}' CMD INSTALL --library='${LOCAL}/library' '${LOCAL}/karst' > '${LOCAL}/install.log' 2>&1 || { cat '${LOCAL}/install.log' >&2; exit 1; }
  if command -v ldd >/dev/null 2>&1 && ldd '${LOCAL}/library/karst/libs/karst.so' 2>/dev/null | grep -q 'not found'; then echo 'unresolved shared library' >&2; exit 1; fi"
mkdir "$lib"
cp -a "${LOCAL}/library/karst" "${lib}/"
cp "${LOCAL}/install.log" "${lib}/D2D_INSTALL.log"
export APPTAINERENV_R_LIBS="${lib}"
kn_rscript -e 'lib <- commandArgs(TRUE)[1]; library(karst,lib.loc=lib); d <- utils::packageDescription("karst", lib.loc=lib); stopifnot(identical(d$KnD2dBuild,"l1r1"),identical(d$Version,"1.1.4"),identical(as.character(getRversion()),"4.4.2"),identical(normalizePath(getLoadedDLLs()[["karst"]][["path"]]), normalizePath(file.path(lib,"karst/libs/karst.so")))); print(sessionInfo()); print(packageVersion("TMB"))' "$lib"
d2d_r1_record "$lib" "image ${KN_SIF_SHA256}; R CMD INSTALL in the image; CXX17FLAGS -O2 -ftree-vectorize -march=x86-64 -fno-math-errno; job ${SLURM_JOB_ID}"
