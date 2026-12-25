#!/usr/bin/env bash
# Build lib_d5_l2 inside the image, on a compute node (step D6 of karst_next writes it, step 2.5 runs it; design/D5_L2.md 6).
#   (cd KN_DIR; sbatch --qos=xxlarge --time=01:00:00 --mem=16G --cpus-per-task=1 hpc/d5_build.sh)   -- submit from KN_DIR
#     l2   the export of karst db9893c + the patch stack of patches/ORDER_D5.tsv (the 8 stage-2 rows, then 3 L2 patches),
#          every option off by default                                                 -> KN_DIR/lib_d5_l2
# One library, in the study's own folder. Refuses to overwrite an existing library. Made as hpc/d2_build.sh makes the stage-2
# builds (that file is not edited): the source on the node (build/d5/make_src_d5.sh: tar, patch, sha256sum; every patch and the
# export checked against their recorded sha256), installed in the image with the R and the compiler flags of the rc libraries
# (-O2 -ftree-vectorize -march=x86-64 -fno-math-errno) on the node's local disk, then copied. <library>/D5_BUILD.tsv records the
# hashes; one line is appended to log/builds.tsv. Then hpc/d5_identity.sh (no L2 fit runs before it passes).
# The local (Mac) variant is build/d5/build_local.sh.
#SBATCH --job-name=kn_d5_build
#SBATCH --output=logs/d5_build_%j.out
#SBATCH --error=logs/d5_build_%j.err
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ $# -eq 0 ]] || { echo "usage: d5_build.sh (no argument: the one build l2)" >&2; exit 2; }
# Under sbatch this script runs from Slurm's spool folder: env.sh is looked up in the folder the job was submitted from (KN_DIR),
# and Slurm's own record of the job is compared with it (the check of hpc/d2_build.sh, copied).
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
source "${KN_DIR}/build/d5/d5_build_common.sh"
lib="${KN_DIR}/lib_d5_l2"
[[ ! -e "${lib}/karst" ]] || { echo "Refusing to overwrite ${lib}/karst" >&2; exit 1; }
command -v patch >/dev/null 2>&1 || { echo "the node has no patch program (needed to make the source)" >&2; exit 1; }
LOCAL="$(mktemp -d "${TMPDIR:-/tmp}/kn_d5_build.XXXXXX")"; trap 'rm -rf "${LOCAL:?}"' EXIT
d5_prepare_src "${LOCAL}/karst"
echo "source of l2: export ${D5_EXPORT_SHA}, order ${D5_ORDER_SHA} (stage-2 order ${D5_D2_ORDER_SHA}), tree ${D5_SOURCE_SHA}"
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
cp "${LOCAL}/install.log" "${lib}/D5_INSTALL.log"
d5_record "${lib}" "image ${KN_SIF_SHA256}; R CMD INSTALL in the image; CXX17FLAGS -O2 -ftree-vectorize -march=x86-64 -fno-math-errno; job ${SLURM_JOB_ID:-none}"
export APPTAINERENV_R_LIBS="${lib}"
kn_rscript -e 'stopifnot(requireNamespace("karst")); d <- utils::packageDescription("karst"); stopifnot(identical(d$KnD5Build, "l2")); cat("karst", d$Version, "build", d$KnD5Build, "loads from", dirname(system.file(package = "karst")), "\n")'
cat "${lib}/D5_BUILD.tsv"
printf '%s\t%s\t%s\t%s\n' "$(date --iso-8601=seconds)" "$(hostname)" "${KN_SIF_SHA256}" "lib_d5_l2: build_sha256 $(d2_build_sha "${lib}"); source tree ${D5_SOURCE_SHA}; order ${D5_ORDER_SHA}; stage-2 order ${D5_D2_ORDER_SHA}; export ${D5_EXPORT_SHA}" >> "${KN_DIR}/log/builds.tsv"
