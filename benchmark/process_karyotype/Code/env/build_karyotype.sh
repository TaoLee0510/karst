#!/usr/bin/env bash
set -euo pipefail

project=$1
image=$2
build_id=$3
software="$project/Data/software"
archives="$software/fork/$build_id"
results="$project/Results/01_engine_qualification/fork/$build_id"
library_root="$project/env/lib/process-karyotype-builds"
lib="$library_root/$build_id"
if [[ -e "$lib" ]]; then
    printf 'The fork library already exists at %s\n' "$lib" >&2
    exit 2
fi
mkdir -p "$results" "$library_root"
(cd "$archives" && sha256sum -c SHA256SUMS)
(cd "$software/native-deps" && sha256sum -c SHA256SUMS)

scratch=$(mktemp -d "${SLURM_TMPDIR:-/tmp}/process-karyotype-build.XXXXXXXX")
publish=$(mktemp -d "$library_root/.$build_id.XXXXXXXX")
trap 'rm -rf -- "$scratch" "$publish"' EXIT
mkdir -p "$scratch/source/CLONES" "$scratch/lib" "$scratch/tmp"
tar -xzf "$archives/ProCESS-karyotype.tar.gz" --strip-components 1 -C "$scratch/source"
tar -xzf "$archives/CLONES-karyotype.tar.gz" --strip-components 1 -C "$scratch/source/CLONES"
tar -xOzf "$software/native-deps/indicators-3872f37.tar.gz" \
    indicators-3872f37abd90d7557bac5f834bfb45bd6c75259a/single_include/indicators/indicators.hpp \
    > "$scratch/source/CLONES/include/indicators.hpp"

apptainer exec --cleanenv --no-home --bind "$project:$project:ro" --bind "$scratch:$scratch" \
    --pwd "$scratch" --env "TMPDIR=$scratch/tmp" --env "MAKEFLAGS=-j${SLURM_CPUS_PER_TASK:-1}" \
    "$image" bash -s -- "$software/native-deps" <<'CONTAINER'
set -eo pipefail
source /usr/local/lib/pancankfls-runtime-env.sh
set -u
r=/app/eb/software/R/4.4.2-gfbf-2024a/bin/R
deps=$1
export R_LIBS_USER="$PWD/lib${R_LIBS_USER:+:$R_LIBS_USER}"
while IFS= read -r archive; do
    "$r" CMD INSTALL --no-multiarch --library="$PWD/lib" "$deps/$archive"
done < "$deps/R_SOURCES_ORDER"
cmake -S source/CLONES -B source/_builds -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$PWD/source/_install" -DBUILD_ONLY_LIBRARIES=TRUE \
    -DUSE_OPTIONAL_LIBS=FALSE -DBUILD_SHARED_LIBS=FALSE \
    -DCMAKE_AR=/usr/bin/ar -DCMAKE_RANLIB=/usr/bin/ranlib
cmake --build source/_builds --target install --config Release
cp source/_install/lib/libCLONES.a source/_install/lib/libCLONES.so
# The upstream documentation target runs a nested package build.
# Serialise the wrapper install so the two makes do not share objects concurrently.
MAKEFLAGS=-j1 "$r" CMD INSTALL --no-multiarch --library="$PWD/lib" "$PWD/source"
"$r" --vanilla --slave -e '
    library(ProCESS)
    stopifnot(find.package("ProCESS") == file.path(getwd(), "lib", "ProCESS"))
    sim <- TissueSimulation(width = 30L, height = 30L, seed = 110L)
    sim$enable_karyotypes(22L, 0, NULL, 8L, list(family = 4L), 0.3, 0.1, 0)
    sim$place_karyotype_cell(rep(2L, 22L), 15L, 15L, "founder", "")
    stopifnot(sum(sim$get_karyotype_counts()$counts) == 1)
'
CONTAINER
cp -a "$scratch/lib/." "$publish/"
mv "$publish" "$lib"
cp "$archives/"{SHA256SUMS,sources.tsv} "$results/"
sha256sum "$lib/ProCESS/libs/ProCESS.so" > "$results/build_sha256.txt"
cat "$results/"{sources.tsv,build_sha256.txt}
