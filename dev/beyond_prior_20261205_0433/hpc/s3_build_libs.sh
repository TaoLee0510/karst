#!/usr/bin/env bash
# Install build/src_s3 (karst db9893c + driver_known.patch + the step-1 variant patches + the step-3 patches of W3.2) into lib_s3 on the HPC,
# inside the image (the image's R and compilers, with the flags benchmark_rc's builds use). A Slurm job:
#   bash hpc/s3_submit_build.sh        (the same guard before sbatch; the job repeats it when it starts)
# Adapted from step 1's hpc/build_libs.sh (read only): the source is build/src_s3, the library lib_s3. It stops before compiling when the tree's SHA-256 is not
# S3_SRC_SHA256_EXPECTED (hpc/s3_env.sh). The tree must come from build/make_src_s3.sh (hpc/s3_sync_to_hpc.sh makes it so), not from a Mac tree with build products.
# Refuses to overwrite an installed package. Installs on the node's local disk, then copies, because R's
# file.access() reports the NFS share as not writable inside the image. After the install it checks that
# fit_sparse_joint() has every argument of BP_REQUIRED_ARGUMENTS (hpc/env.sh), writes the SHA-256 of the exported
# source (step3/log/lib_s3.src_sha256: over the sorted "path hash" lines of build/src_s3, without objects), and appends a
# line to step3/log/builds.tsv.
#SBATCH --job-name=bp3_build_libs
#SBATCH --output=/share/lab_crd/taoli/Project/karst_dev/beyond_prior_20261205_0433/step3/logs/build_libs_%j.out
#SBATCH --error=/share/lab_crd/taoli/Project/karst_dev/beyond_prior_20261205_0433/step3/logs/build_libs_%j.err
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
BP_HPC_DIR="${BP_HPC_DIR:-/share/lab_crd/taoli/Project/karst_dev/beyond_prior_20261205_0433/hpc}"
source "${BP_HPC_DIR}/s3_env.sh"; source "${BP_HPC_DIR}/s3_lib_batch.sh"
bp_refuse_if_simulation || exit 1
# the build job is limited to 1 h (#SBATCH / sbatch --time): it must not run into the maintenance
bp_guard_job "${BP_BUILD_SECONDS:-3600}" || exit 1
bp_load_hpc
bp_verify_sif
cd "${BP_DIR}"
mkdir -p "${S3_DIR}/log" "${S3_DIR}/logs"
LOCAL="$(mktemp -d "${TMPDIR:-/tmp}/bp_build.XXXXXX")"
trap 'rm -rf "${LOCAL:?}"' EXIT
MAKEVARS="${LOCAL}/Makevars"
printf '%s\n' \
  'CXXFLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' \
  'CXX17FLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' > "${MAKEVARS}"

in_image() {
  apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${BP_DIR}" --bind "${BP_DIR}:${BP_DIR}" --bind "${LOCAL}:${LOCAL}" \
    "${BP_SIF}" /bin/bash -c "[ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
      export TMPDIR='${LOCAL}' R_MAKEVARS_USER='${MAKEVARS}'; $1"
}

src="${BP_DIR}/build/src_s3"; target="${BP_LIB}"
[[ -f "${src}/DESCRIPTION" ]] || { echo "no source in ${src}" >&2; exit 1; }
[[ ! -e "${target}/karst" ]] || { echo "Refusing to overwrite ${target}/karst" >&2; exit 1; }
mkdir -p "${target}" "${LOCAL}/src_s3" "${LOCAL}/library_s3"
# the hash of the source as exported (the files that are built), before anything is compiled
( cd "${src}" && find . -type f ! -name '*.o' ! -name '*.so' ! -name '*.dll' ! -name '.DS_Store' -print0 | LC_ALL=C sort -z | xargs -0 sha256sum ) | sha256sum | cut -d' ' -f1 > "${LOCAL}/src_sha256"
got="$(cat "${LOCAL}/src_sha256")"
[[ "${got}" == "${S3_SRC_SHA256_EXPECTED}" ]] || { echo "the source tree ${src} has SHA-256 ${got}, not the expected ${S3_SRC_SHA256_EXPECTED}: not built" >&2; exit 1; }
# a clean copy, without products of a build on another platform
rsync -a --exclude='*.o' --exclude='*.so' --exclude='*.dll' "${src}/" "${LOCAL}/src_s3/"
in_image "set -euo pipefail
  ${BP_RSCRIPT%/Rscript}/R CMD INSTALL --no-multiarch --library='${LOCAL}/library_s3' '${LOCAL}/src_s3'
  cp -a '${LOCAL}/library_s3/karst' '${target}/'
  if ldd '${target}/karst/libs/karst.so' 2>/dev/null | grep -q 'not found'; then echo 'unresolved shared library' >&2; exit 1; fi"
echo "INSTALLED karst into ${target}"
[[ -e "${S3_DIR}/log/lib_s3.src_sha256" ]] && { echo "Refusing to overwrite step3/log/lib_s3.src_sha256" >&2; exit 1; }
cp "${LOCAL}/src_sha256" "${S3_DIR}/log/lib_s3.src_sha256"

in_image "'${BP_RSCRIPT}' --vanilla -e '
  lib <- \"${target}\"; library(karst, lib.loc = lib)
  stopifnot(startsWith(find.package(\"karst\"), lib))
  need <- strsplit(\"${BP_REQUIRED_ARGUMENTS}\", \" \", fixed = TRUE)[[1L]]
  have <- names(formals(fit_sparse_joint))
  cat(\"karst\", as.character(packageVersion(\"karst\")), \"from\", find.package(\"karst\"), \"\\n\")
  cat(\"missing arguments:\", paste(setdiff(need, have), collapse = \", \"), \"\\n\")
  stopifnot(all(need %in% have))'"
printf '%s\t%s\t%s\t%s\n' "$(date --iso-8601=seconds)" "$(hostname)" "${DL_SIF_SHA256}" \
  "lib_s3=$(bp_build_record)" >> "${S3_DIR}/log/builds.tsv"
