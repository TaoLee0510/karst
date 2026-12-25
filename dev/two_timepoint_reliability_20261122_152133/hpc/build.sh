#!/usr/bin/env bash
# Install the snapshot of the package source (code/snapshot/pkg) into RUN_LIB
# with the image's R, as dev/hpc/build.sh does (node-local install, then copy).
#   sbatch [resources] hpc/build.sh
set -euo pipefail
source "${RUN_CODE:-/share/lab_crd/taoli/Project/karst_dev/two_timepoint_reliability_20261122_152133/code}/hpc/env.sh"
load_hpc_environment
[[ ! -e "${RUN_LIB}/karst" ]] || { echo "Refusing to overwrite ${RUN_LIB}/karst" >&2; exit 1; }
build="${RUN_ROOT}/build/karst_ttr"
rm -rf "${build}"; mkdir -p "${RUN_LIB}" "${build}"
cp -a "${RUN_CODE}/snapshot/pkg" "${build}/source"
find "${build}/source/src" \( -name '*.o' -o -name '*.so' \) -delete
printf '%s\n' 'CXXFLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' \
  'CXX17FLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' >"${build}/Makevars"
local_dir="$(mktemp -d "${TMPDIR:-/tmp}/karst_ttr_lib.XXXXXX")"
trap 'rm -rf "${local_dir}"' EXIT
apptainer exec --cleanenv --bind "${RUN_ROOT}:${RUN_ROOT}" --env "LIB=${RUN_LIB}" --env "BUILD=${build}" \
  --env "LOCAL=${local_dir}" "${RUN_SIF}" /bin/bash -c '
  set -euo pipefail
  source /usr/local/lib/pancankfls-runtime-env.sh
  export TMPDIR="${LOCAL}" R_MAKEVARS_USER="${BUILD}/Makevars"
  mkdir -p "${LOCAL}/library"
  /app/eb/software/R/4.4.2-gfbf-2024a/bin/R CMD INSTALL --library="${LOCAL}/library" "${BUILD}/source"
  cp -a "${LOCAL}/library/karst" "${LIB}/"
'
echo "BUILD_STATUS PASS ${RUN_LIB}"
