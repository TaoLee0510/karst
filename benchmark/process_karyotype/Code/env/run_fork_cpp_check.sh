#!/usr/bin/env bash
set -euo pipefail

project=$1
image=$2
build_id=$3
check=$4
shift 4
software="$project/Data/software"
archives="$software/fork/$build_id"
(cd "$archives" && sha256sum -c SHA256SUMS)
(cd "$software/native-deps" && sha256sum -c SHA256SUMS)
scratch=$(mktemp -d "${SLURM_TMPDIR:-/tmp}/process-karyotype-check.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
mkdir "$scratch/CLONES"
tar -xzf "$archives/CLONES-karyotype.tar.gz" --strip-components 1 -C "$scratch/CLONES"
tar -xOzf "$software/native-deps/indicators-3872f37.tar.gz" \
    indicators-3872f37abd90d7557bac5f834bfb45bd6c75259a/single_include/indicators/indicators.hpp \
    > "$scratch/CLONES/include/indicators.hpp"

apptainer exec --cleanenv --no-home --bind "$project:$project:ro" --bind "$scratch:$scratch" \
    --pwd "$scratch" --env "MAKEFLAGS=-j${SLURM_CPUS_PER_TASK:-1}" \
    "$image" bash -s -- "$check" "$@" <<'CONTAINER'
set -eo pipefail
source /usr/local/lib/pancankfls-runtime-env.sh
check=$1
shift
cmake -S CLONES -B build -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$PWD/install" -DBUILD_ONLY_LIBRARIES=TRUE \
    -DUSE_OPTIONAL_LIBS=FALSE -DBUILD_SHARED_LIBS=FALSE \
    -DCMAKE_AR=/usr/bin/ar -DCMAKE_RANLIB=/usr/bin/ranlib
cmake --build build --target install --config Release
c++ -std=c++17 -O2 -Iinstall/include "$check" install/lib/libCLONES.a -pthread -o run_check
"$PWD/run_check" "$@"
CONTAINER
