#!/usr/bin/env bash
# Build one D2 library of karst inside the image, on the node (step D2 of karst_next; PLAN_Ver5 8.2 D2, 11.3 phase 2.2).
#   (cd KN_DIR; sbatch --qos=xxlarge --time=01:00:00 --mem=16G --cpus-per-task=1 hpc/d2_build.sh base)     -- submit from KN_DIR: the log paths are relative
#   (cd KN_DIR; sbatch --qos=xxlarge --time=01:00:00 --mem=16G --cpus-per-task=1 hpc/d2_build.sh oracle)
#     base     karst db9893c as exported (build/d2/src_db9893c)                        -> KN_DIR/lib_d2_base
#     oracle   the export + the patch stack of patches/ORDER.tsv, every option off     -> KN_DIR/lib_d2_oracle
# One library per build, in the study's own folder. Refuses to overwrite an existing library.
# The source is made on the node (build/d2/d2_build_common.sh, build/d2/make_src_d2.sh: tar, patch, sha256sum; every patch and
# the export are checked against their recorded sha256), then installed in the image with the R and the compiler flags the rc
# libraries were made with (benchmark_rc Code/env/build_libs.sh: R CMD INSTALL --library=<local> <source>, -O2 -ftree-vectorize
# -march=x86-64 -fno-math-errno), on the node's local disk, and copied. <library>/D2_BUILD.tsv records the hashes; one line is
# appended to log/builds.tsv. After both builds: hpc/d2_identity.sh (the identity check; no oracle fit before it passes).
# The local (Mac) variant is build/d2/build_local.sh.
#SBATCH --job-name=kn_d2_build
#SBATCH --output=logs/d2_build_%j.out
#SBATCH --error=logs/d2_build_%j.err
# (the log paths are relative to the folder the job is submitted from, which is KN_DIR: a #SBATCH line cannot hold a variable)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
name="${1:?usage: d2_build.sh base|oracle}"
[[ "${name}" == base || "${name}" == oracle ]] || { echo "usage: d2_build.sh base|oracle" >&2; exit 2; }
# Under sbatch this script runs from Slurm's spool folder, so env.sh is looked up in the folder the job was submitted from (KN_DIR); Slurm's own record of
# the job is compared with the submit folder (the check of hpc/build_lib.sh, copied).
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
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
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"; mkdir -p log logs
export D2_STUDY="${KN_DIR}"
source "${KN_DIR}/build/d2/d2_build_common.sh"
lib="${KN_DIR}/lib_d2_${name}"
[[ ! -e "${lib}/karst" ]] || { echo "Refusing to overwrite ${lib}/karst" >&2; exit 1; }
command -v patch >/dev/null 2>&1 || { echo "the node has no patch program (needed to make the source)" >&2; exit 1; }
LOCAL="$(mktemp -d "${TMPDIR:-/tmp}/kn_d2_build.XXXXXX")"; trap 'rm -rf "${LOCAL:?}"' EXIT
d2_prepare_src "${name}" "${LOCAL}/karst"
echo "source of ${name}: export ${D2_EXPORT_SHA}, order ${D2_ORDER_SHA}, tree ${D2_SOURCE_SHA}"
printf '%s\n' 'CXXFLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' 'CXX17FLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' > "${LOCAL}/Makevars"
mkdir -p "${LOCAL}/library" "${lib}"
kn_r="$(dirname "${KN_RSCRIPT}")/R"
# R's file.access() reports the share as not writable inside the image: install on the node's local disk, then copy (as the rc libraries).
apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${KN_DIR}" --bind "${KN_DIR}:${KN_DIR}" --bind "${LOCAL}:${LOCAL}" "${KN_SIF}" /bin/bash -c "
  [ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
  set -euo pipefail
  export TMPDIR='${LOCAL}' R_MAKEVARS_USER='${LOCAL}/Makevars'
  '${kn_r}' CMD INSTALL --library='${LOCAL}/library' '${LOCAL}/karst' > '${LOCAL}/install.log' 2>&1 || { cat '${LOCAL}/install.log' >&2; exit 1; }
  if command -v ldd >/dev/null 2>&1 && ldd '${LOCAL}/library/karst/libs/karst.so' 2>/dev/null | grep -q 'not found'; then echo 'unresolved shared library' >&2; exit 1; fi"
cp -a "${LOCAL}/library/karst" "${lib}/"
cp "${LOCAL}/install.log" "${lib}/D2_INSTALL.log"
d2_record "${name}" "${lib}" "image ${KN_SIF_SHA256}; R CMD INSTALL in the image; CXX17FLAGS -O2 -ftree-vectorize -march=x86-64 -fno-math-errno; job ${SLURM_JOB_ID:-none}"
export APPTAINERENV_R_LIBS="${lib}"
kn_rscript -e 'stopifnot(requireNamespace("karst")); d <- utils::packageDescription("karst"); stopifnot(identical(d$KnD2Build, commandArgs(TRUE)[1])); cat("karst", d$Version, "build", d$KnD2Build, "loads from", dirname(system.file(package = "karst")), "\n")' "${name}"
cat "${lib}/D2_BUILD.tsv"
printf '%s\t%s\t%s\t%s\n' "$(date --iso-8601=seconds)" "$(hostname)" "${KN_SIF_SHA256}" "lib_d2_${name}: build_sha256 $(d2_build_sha "${lib}"); source tree ${D2_SOURCE_SHA}; order ${D2_ORDER_SHA}; export ${D2_EXPORT_SHA}" >> "${KN_DIR}/log/builds.tsv"
