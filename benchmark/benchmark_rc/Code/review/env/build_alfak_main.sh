#!/usr/bin/env bash
# Install alfak-main (alfakR 4ad82b0, the version that made the ALFA-K paper's
# fits) into a side library with the image's R and compilers, as the
# freeze installs karst (benchmark/paper/hpc/build_karst.sh). Run as a Slurm
# job:  sbatch [resources] env/build_alfak_main.sh
# Needs env/src/alfakR_4ad82b0.tar.gz (git archive of alfakR at 4ad82b0) and
# its sha256 in env/src/alfakR_4ad82b0.sha256; refuses to overwrite an install.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "${ROUND_HOME:?}/env/round_env.sh"

SRC_TAR="${ROUND_HOME}/env/src/alfakR_${ALFAK_MAIN_COMMIT}.tar.gz"
BUILD="${ROUND_HOME}/work/build/alfak_main_${ALFAK_MAIN_COMMIT}"
[[ -s "${SRC_TAR}" ]] || { echo "Missing ${SRC_TAR}" >&2; exit 1; }
(cd "$(dirname "${SRC_TAR}")" && sha256sum --check --strict "alfakR_${ALFAK_MAIN_COMMIT}.sha256")
[[ ! -e "${ALFAK_MAIN_LIB}/alfakR" ]] || { echo "Refusing to overwrite ${ALFAK_MAIN_LIB}/alfakR" >&2; exit 1; }
mkdir -p "${ALFAK_MAIN_LIB}" "${BUILD}/source"
tar -xzf "${SRC_TAR}" -C "${BUILD}/source"
grep -qx 'Package: alfakR' "${BUILD}/source/DESCRIPTION"
# The compiler flags the image's alfak-dev was built with (PANcanKFLs) and
# that karst uses.
printf '%s\n' \
  'CXXFLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' \
  'CXX17FLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' >"${BUILD}/Makevars"

# R's file.access() reports the NFS share as not writable inside the image:
# install on the node's local disk, then copy.
LOCAL="$(mktemp -d "${TMPDIR:-/tmp}/alfak_main_lib.XXXXXX")"
trap 'rm -rf "${LOCAL}"' EXIT
apptainer exec --cleanenv --bind "${ROUND_HOME}:${ROUND_HOME}" \
  --env "ALFAK_MAIN_LIB=${ALFAK_MAIN_LIB}" --env "BUILD=${BUILD}" --env "LOCAL=${LOCAL}" "${ROUND_SIF}" /bin/bash -c '
  set -euo pipefail
  source /usr/local/lib/pancankfls-runtime-env.sh
  export TMPDIR="${LOCAL}"
  export R_MAKEVARS_USER="${BUILD}/Makevars"
  mkdir -p "${LOCAL}/library"
  /app/eb/software/R/4.4.2-gfbf-2024a/bin/R CMD INSTALL --library="${LOCAL}/library" "${BUILD}/source"
  cp -a "${LOCAL}/library/alfakR" "${ALFAK_MAIN_LIB}/"
  export R_LIBS_USER="${ALFAK_MAIN_LIB}:${R_LIBS_USER:-}"
  /app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript --vanilla -e "
    stopifnot(normalizePath(find.package(\"alfakR\")) == normalizePath(file.path(Sys.getenv(\"ALFAK_MAIN_LIB\"), \"alfakR\")))
    library(alfakR)
    cat(\"ALFAK_MAIN\t\", as.character(packageVersion(\"alfakR\")), \"\t\", find.package(\"alfakR\"), \"\n\", sep = \"\")
    cat(\"EXPORTS\t\", paste(sort(getNamespaceExports(\"alfakR\")), collapse = \",\"), \"\n\", sep = \"\")
  "
  ldd "${ALFAK_MAIN_LIB}/alfakR/libs/alfakR.so"
  if ldd "${ALFAK_MAIN_LIB}/alfakR/libs/alfakR.so" | grep -q "not found"; then
    echo "Unresolved alfakR shared-library dependency" >&2
    exit 1
  fi
'
echo "ALFAK_MAIN_INSTALL_STATUS	PASS	${ALFAK_MAIN_LIB}"
