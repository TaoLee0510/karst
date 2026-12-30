#!/usr/bin/env bash
# Build the side libraries of benchmark_rc into Code/env/lib, with the image's
# R and compilers (the flags the image's alfak-dev was built with), from the
# source archives in Data/software, each checked against its sha256:
#   karst_50e5889          KARST (v1.1.4-rc1)
#   karst_db9893c          KARST (v1.1.4-rc2): as_alfak(seed =), for the seed records (karst db9893c)
#   alfak_main_4ad82b0     alfak-main (the ALFA-K paper's alfakR)
#   extra_r                CRAN packages the image lacks (Data/software/extra/ORDER)
#   rvsim                  the review round's simulators (Code/review/sim/build_rvsim.R)
# Run as a Slurm job:  sbatch [resources] Code/env/build_libs.sh karst|alfak_main|extra_r|rvsim [KARST_COMMIT|RVSIM_TARGET]
# Refuses to overwrite an installed package. rvsim takes an optional target
# library (a rebuild after a change of the simulator sources goes to a new
# folder, which then replaces Code/env/lib/rvsim on the login node).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "${BENCH_HOME:?}/Code/env/env.sh"
what=${1:?karst|alfak_main|extra_r|rvsim}
SW="${BENCH_HOME}/Data/software"
mkdir -p "${BENCH_LIB}"
(cd "${SW}" && sha256sum --check --strict SHA256SUMS)
MAKEVARS="${BENCH_HOME}/work/build/Makevars"
mkdir -p "$(dirname "${MAKEVARS}")"
printf '%s\n' \
  'CXXFLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' \
  'CXX17FLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' >"${MAKEVARS}"
# R's file.access() reports the NFS share as not writable inside the image:
# install on the node's local disk, then copy.
LOCAL="$(mktemp -d "${TMPDIR:-/tmp}/brc_build.XXXXXX")"
trap 'rm -rf "${LOCAL}"' EXIT

in_image() {
  apptainer exec --cleanenv --no-home --no-mount bind-paths --bind "${BENCH_HOME}:${BENCH_HOME}" \
    --env "BENCH_HOME=${BENCH_HOME}" --env "LOCAL=${LOCAL}" --env "MAKEVARS=${MAKEVARS}" \
    --env "BENCH_LIB=${BENCH_LIB}" --env "KARST_LIB=${KARST_LIB}" --env "ALFAK_MAIN_LIB=${ALFAK_MAIN_LIB}" \
    --env "EXTRA_LIB=${EXTRA_LIB}" --env "RVSIM_LIB=${RVSIM_LIB}" --env "SW=${SW}" \
    "${BENCH_SIF}" /bin/bash -c "source /usr/local/lib/pancankfls-runtime-env.sh; export TMPDIR=\"\${LOCAL}\" R_MAKEVARS_USER=\"\${MAKEVARS}\"; $1"
}

install_tarball() {  # TARBALL TARGET_LIB PACKAGE
  local tarball=$1 target=$2 pkg=$3
  [[ ! -e "${target}/${pkg}" ]] || { echo "Refusing to overwrite ${target}/${pkg}" >&2; exit 1; }
  mkdir -p "${target}"
  in_image "set -euo pipefail; mkdir -p \"\${LOCAL}/library\"; mkdir -p \"\${LOCAL}/src\"
    tar -xzf '${tarball}' -C \"\${LOCAL}/src\"
    d=\$(dirname \$(find \"\${LOCAL}/src\" -maxdepth 2 -name DESCRIPTION | head -1))
    grep -qx 'Package: ${pkg}' \"\${d}/DESCRIPTION\"
    /app/eb/software/R/4.4.2-gfbf-2024a/bin/R CMD INSTALL --library=\"\${LOCAL}/library\" \"\${d}\"
    cp -a \"\${LOCAL}/library/${pkg}\" '${target}/'
    if ldd '${target}/${pkg}/libs/${pkg}.so' 2>/dev/null | grep -q 'not found'; then echo 'unresolved shared library' >&2; exit 1; fi"
  echo "INSTALLED ${pkg} into ${target}"
}

case "${what}" in
  karst)      # optional COMMIT: another KARST build into its own folder (karst_<commit>), e.g. db9893c
              # (v1.1.4-rc2, as_alfak(seed =); DECISIONS.md 2026-12-04 12:52); the default stays the round's
    c="${2:-${KARST_COMMIT}}"
    install_tarball "${SW}/karst_${c}.tar.gz" "${BENCH_LIB}/karst_${c}" karst ;;
  alfak_main) install_tarball "${SW}/alfakR_${ALFAK_MAIN_COMMIT}.tar.gz" "${ALFAK_MAIN_LIB}" alfakR ;;
  extra_r)
    [[ -s "${SW}/extra/ORDER" ]] || { echo "Missing ${SW}/extra/ORDER" >&2; exit 1; }
    while read -r tarball; do
      [[ -n "${tarball}" ]] || continue
      install_tarball "${SW}/extra/${tarball}" "${EXTRA_LIB}" "${tarball%%_*}"
    done <"${SW}/extra/ORDER" ;;
  rvsim)
    RVSIM_LIB="${2:-${RVSIM_LIB}}"
    [[ "${RVSIM_LIB}" == "${BENCH_LIB}/"* ]] || { echo "rvsim target must be under ${BENCH_LIB}" >&2; exit 1; }
    [[ ! -e "${RVSIM_LIB}/rvsim" ]] || { echo "Refusing to overwrite ${RVSIM_LIB}/rvsim" >&2; exit 1; }
    mkdir -p "${RVSIM_LIB}"
    in_image "set -euo pipefail; export ROUND_HOME=\"\${BENCH_HOME}/Results/review\" R_LIBS_USER=\"\${KARST_LIB}:\${R_LIBS_USER:-}\"
      /app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript --vanilla \"\${BENCH_HOME}/Code/review/sim/build_rvsim.R\" \"\${RVSIM_LIB}\"" ;;
  *) echo "unknown target ${what}" >&2; exit 2 ;;
esac
# Record the build in Results/00_provenance/builds.tsv (appended; one line per build).
printf '%s\t%s\t%s\t%s\n' "${what}" "$(date --iso-8601=seconds)" "$(hostname)" "${BENCH_SIF_SHA256}" >> "${BENCH_HOME}/Results/00_provenance/builds.tsv"
