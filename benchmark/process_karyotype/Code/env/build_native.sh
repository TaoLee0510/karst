#!/usr/bin/env bash
set -euo pipefail

project=${1:?Provide the absolute project path.}
image=${2:?Provide the RED image path.}
variant=${3:-native}
software="$project/Data/software"
results="$project/Results/01_engine_qualification/native"
case "$variant" in
  native) ;;
  deletion-fix) results="$results/deletion_fix" ;;
  *) echo "Unknown build variant: $variant" >&2; exit 2 ;;
esac
lib="$project/env/lib/process-$variant"
mkdir -p "$results" "$project/env/lib"
if [[ -e "$lib" ]]; then
  echo "Native library already exists at $lib" >&2
  exit 2
fi

# R INSTALL rejects the NFS directory in the image's file.access check.
scratch=$(mktemp -d "${SLURM_TMPDIR:-/tmp}/process-karyotype-native.XXXXXXXX")
publish=$(mktemp -d "$project/env/lib/.process-$variant.XXXXXXXX")
trap 'rm -rf -- "$scratch" "$publish"' EXIT
(cd "$software" && sha256sum -c SHA256SUMS)
(cd "$software/native-deps" && sha256sum -c SHA256SUMS)
mkdir "$scratch/source" "$scratch/library" "$scratch/tmp"
tar -xzf "$software/ProCESS-1.1.6.tar.gz" --strip-components 1 -C "$scratch/source"
mkdir "$scratch/source/CLONES"
tar -xzf "$software/CLONES-c28cebd.tar.gz" --strip-components 1 -C "$scratch/source/CLONES"
tar -xOzf "$software/native-deps/indicators-3872f37.tar.gz" \
  indicators-3872f37abd90d7557bac5f834bfb45bd6c75259a/single_include/indicators/indicators.hpp \
  > "$scratch/source/CLONES/include/indicators.hpp"
test -s "$scratch/source/CLONES/include/indicators.hpp"

if [[ "$variant" == deletion-fix ]]; then
  native_so="$project/env/lib/process-native/ProCESS/libs/ProCESS.so"
  native_before=$(sha256sum "$native_so")
  python3 - "$scratch/source/CLONES/src/allele.cpp" > "$results/whole_fragment_deletion.diff" <<'PY'
import difflib
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
original = path.read_text()
old = """            (void)fragments.extract(it);

            fragments[new_fragment.get_initial_position()] = std::move(new_fragment);
        }
    }

    return true;
}

CLONES::map<GenomicPosition, std::shared_ptr<SID>> Allele::get_mutations() const"""
new = old.replace("std::move(new_fragment);\n        }", "std::move(new_fragment);\n        } else {\n            fragments.erase(it);\n        }")
if original.count(old) != 1:
    raise ValueError("Pinned allele removal block was not found exactly once")
updated = original.replace(old, new)
path.write_text(updated)
sys.stdout.writelines(difflib.unified_diff(original.splitlines(keepends=True),
    updated.splitlines(keepends=True), fromfile="CLONES/c28cebd/src/allele.cpp",
    tofile="CLONES/c28cebd+whole-fragment-deletion/src/allele.cpp"))
PY
  cat "$results/whole_fragment_deletion.diff"
fi

apptainer exec --cleanenv --no-home --bind "$project:$project:ro" --bind "$scratch:$scratch" --pwd "$scratch" \
  --env "TMPDIR=$scratch/tmp" --env "MAKEFLAGS=-j${SLURM_CPUS_PER_TASK:-1}" \
  "$image" bash -s -- "$software/native-deps" <<'CONTAINER'
set -eo pipefail
source /usr/local/lib/pancankfls-runtime-env.sh
set -u

deps=$1
r=/app/eb/software/R/4.4.2-gfbf-2024a/bin/R
export R_LIBS_USER="$PWD/library${R_LIBS_USER:+:$R_LIBS_USER}"
while IFS= read -r archive; do
  "$r" CMD INSTALL --no-multiarch --library="$PWD/library" "$deps/$archive"
done < "$deps/R_SOURCES_ORDER"

# Build the native static library before Make starts any wrapper objects.
# The image's bundled ar requires libfl, so use the system archive tools.
cmake -S source/CLONES -B source/_builds -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$PWD/source/_install" -DBUILD_ONLY_LIBRARIES=TRUE \
  -DUSE_OPTIONAL_LIBS=FALSE -DBUILD_SHARED_LIBS=FALSE \
  -DCMAKE_AR=/usr/bin/ar -DCMAKE_RANLIB=/usr/bin/ranlib
cmake --build source/_builds --target install --config Release
cp source/_install/lib/libCLONES.a source/_install/lib/libCLONES.so
test -s source/_install/include/cna.hpp
"$r" CMD INSTALL --no-multiarch --library="$PWD/library" "$PWD/source"
"$r" --vanilla --slave -e 'library(ProCESS); stopifnot(packageVersion("ProCESS") == "1.1.6"); print(sessionInfo())'
CONTAINER

cp -a "$scratch/library/." "$publish/"
mv "$publish" "$lib"
printf 'Installed ProCESS 1.1.6 (%s) in %s\n' "$variant" "$lib"
if [[ "$variant" == deletion-fix ]]; then
  [[ $(sha256sum "$native_so") == "$native_before" ]]
  sha256sum "$native_so" "$lib/ProCESS/libs/ProCESS.so" "$results/whole_fragment_deletion.diff" \
    > "$results/build_sha256.txt"
  cat "$results/build_sha256.txt"
fi
