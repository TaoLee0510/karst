#!/usr/bin/env bash
# Install build/src_base and build/src_known into lib_base and lib_known on the HPC, inside the image
# (the image's R and compilers, with the flags benchmark_rc's builds use). A Slurm job:
#   sbatch --qos=xxlarge --time=01:00:00 --mem=8G --cpus-per-task=1 hpc/build_libs.sh
# Refuses to overwrite an installed package. Installs on the node's local disk, then copies, because R's
# file.access() reports the NFS share as not writable inside the image (as benchmark_rc's build_libs.sh).
# After the install it checks that lib_known's fit_sparse_joint() has the argument `driver_chromosomes`
# and lib_base's has not, and appends a line to log/builds.tsv.
#SBATCH --job-name=dl_build_libs
#SBATCH --output=/share/lab_crd/taoli/Project/karst_dev/driver_landscape_20261204_1610/logs/build_libs_%j.out
#SBATCH --error=/share/lab_crd/taoli/Project/karst_dev/driver_landscape_20261204_1610/logs/build_libs_%j.err
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source /share/lab_crd/taoli/Project/karst_dev/driver_landscape_20261204_1610/hpc/env.sh
dl_load_hpc
dl_verify_sif
cd "${DL_DIR}"
mkdir -p log logs
LOCAL="$(mktemp -d "${TMPDIR:-/tmp}/dl_build.XXXXXX")"
trap 'rm -rf "${LOCAL:?}"' EXIT
MAKEVARS="${LOCAL}/Makevars"
printf '%s\n' \
  'CXXFLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' \
  'CXX17FLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' > "${MAKEVARS}"

in_image() {
  apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${DL_DIR}" --bind "${DL_DIR}:${DL_DIR}" --bind "${LOCAL}:${LOCAL}" \
    "${DL_SIF}" /bin/bash -c "[ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
      export TMPDIR='${LOCAL}' R_MAKEVARS_USER='${MAKEVARS}'; $1"
}

install_one() {  # NAME SOURCE_DIR TARGET_LIB
  local name="$1" src="$2" target="$3"
  [[ -f "${src}/DESCRIPTION" ]] || { echo "no source in ${src}" >&2; exit 1; }
  [[ ! -e "${target}/karst" ]] || { echo "Refusing to overwrite ${target}/karst" >&2; exit 1; }
  mkdir -p "${target}" "${LOCAL}/src_${name}" "${LOCAL}/library_${name}"
  # a clean copy, without products of a build on another platform
  rsync -a --exclude='*.o' --exclude='*.so' --exclude='*.dll' "${src}/" "${LOCAL}/src_${name}/"
  in_image "set -euo pipefail
    ${DL_RSCRIPT%/Rscript}/R CMD INSTALL --no-multiarch --library='${LOCAL}/library_${name}' '${LOCAL}/src_${name}'
    cp -a '${LOCAL}/library_${name}/karst' '${target}/'
    if ldd '${target}/karst/libs/karst.so' 2>/dev/null | grep -q 'not found'; then echo 'unresolved shared library' >&2; exit 1; fi"
  echo "INSTALLED karst into ${target}"
}

install_one base  "${DL_DIR}/build/src_base"  "${DL_LIB_BASE}"
install_one known "${DL_DIR}/build/src_known" "${DL_LIB_KNOWN}"

check() {  # LIB EXPECT_ARGUMENT (yes|no)
  in_image "'${DL_RSCRIPT}' --vanilla -e '
    lib <- \"$1\"; library(karst, lib.loc = lib)
    stopifnot(startsWith(find.package(\"karst\"), lib))
    has <- \"driver_chromosomes\" %in% names(formals(fit_sparse_joint))
    cat(\"karst\", as.character(packageVersion(\"karst\")), \"from\", find.package(\"karst\"), \"driver_chromosomes:\", has, \"\\n\")
    stopifnot(identical(has, identical(\"$2\", \"yes\")))'"
}
check "${DL_LIB_BASE}" no
check "${DL_LIB_KNOWN}" yes
printf '%s\t%s\t%s\t%s\n' "$(date --iso-8601=seconds)" "$(hostname)" "${DL_SIF_SHA256}" \
  "lib_base=${DL_BUILD_karst_default} lib_known=${DL_BUILD_karst_known}" >> "${DL_DIR}/log/builds.tsv"
