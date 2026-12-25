#!/usr/bin/env bash
# Build the patched karst (src_patch) into FX_DIR/lib with the image's R and
# the benchmark's compiler flags (benchmark_rc Code/rc/paper/hpc/build_karst.sh),
# on the node's local disk, then copy. Compares karst.so with the round's build.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source /share/lab_crd/taoli/Project/karst_dev/nlminb_fix_20261205/hpc/env.sh
fx_load_hpc
[[ ! -e "${FX_LIB}/karst" ]] || { echo "Refusing to overwrite ${FX_LIB}/karst" >&2; exit 1; }
BUILD="$(mktemp -d "${TMPDIR:-/tmp}/fx_build.XXXXXX")"
LOCAL="$(mktemp -d "${TMPDIR:-/tmp}/fx_lib.XXXXXX")"
trap 'rm -rf "${BUILD}" "${LOCAL}"' EXIT
mkdir -p "${FX_LIB}" "${BUILD}/source"
cp -a "${FX_DIR}/src_patch/." "${BUILD}/source/"
grep -qx 'Package: karst' "${BUILD}/source/DESCRIPTION"
printf '%s\n' \
  'CXXFLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' \
  'CXX17FLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' >"${BUILD}/Makevars"
apptainer exec --cleanenv --bind "${FX_DIR}:${FX_DIR}" --bind "${BUILD}:${BUILD}" --bind "${LOCAL}:${LOCAL}" \
  --env "FX_LIB=${FX_LIB}" --env "BUILD=${BUILD}" --env "LOCAL=${LOCAL}" "${FX_SIF}" /bin/bash -c '
  set -euo pipefail
  source /usr/local/lib/pancankfls-runtime-env.sh
  export TMPDIR="${LOCAL}"
  export R_MAKEVARS_USER="${BUILD}/Makevars"
  mkdir -p "${LOCAL}/library"
  /app/eb/software/R/4.4.2-gfbf-2024a/bin/R CMD INSTALL --library="${LOCAL}/library" "${BUILD}/source"
  cp -a "${LOCAL}/library/karst" "${FX_LIB}/"
  export R_LIBS_USER="${FX_LIB}:${R_LIBS_USER:-}"
  /app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript --vanilla -e "
    stopifnot(normalizePath(find.package(\"karst\")) == normalizePath(file.path(Sys.getenv(\"FX_LIB\"), \"karst\")))
    stopifnot(exists(\"sparse_joint_nlminb_failure_modes\", envir = asNamespace(\"karst\")))
    cat(\"KARST_VERSION\t\", as.character(packageVersion(\"karst\")), \"\n\", sep = \"\")
  "
'
sha256sum "${FX_LIB}/karst/libs/karst.so" "${FX_BASE_LIB}/karst/libs/karst.so"
echo "BUILD_STATUS	PASS	${FX_LIB}"
