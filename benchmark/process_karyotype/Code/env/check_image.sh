#!/usr/bin/env bash
set -euo pipefail

image=${1:?Provide the path to the RED image.}
project=${2:?Provide the absolute path to the project directory.}
provenance="$project/Results/00_provenance"
mkdir -p "$provenance"
scratch=$(mktemp -d "$provenance/.toolchain.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT

printf 'Time: %s\nHost: %s\nSlurm job: %s\n' \
  "$(date --iso-8601=seconds)" "$(hostname)" "${SLURM_JOB_ID:-none}"
apptainer --version
sha256sum "$image"

apptainer exec --cleanenv --no-home --bind "$scratch:$scratch" --pwd "$scratch" \
  "$image" /bin/bash -s <<'CONTAINER'
set -eo pipefail
source /usr/local/lib/pancankfls-runtime-env.sh
set -u

r=/app/eb/software/R/4.4.2-gfbf-2024a/bin/R
"$r" --version | sed -n '1p'
compiler=$("$r" CMD config CXX17)
standard_flags=$("$r" CMD config CXX17STD)
printf 'R CXX17: %s\nR CXX17STD: %s\n' "$compiler" "$standard_flags"
read -r -a cxx <<< "$compiler"
read -r -a flags <<< "$standard_flags"
"${cxx[@]}" --version | sed -n '1p'
make --version | sed -n '1p'

cat > main.cpp <<'CPP'
#include <filesystem>
#include <optional>

int main() {
    const std::optional<std::filesystem::path> path = std::filesystem::current_path();
    return path && path->is_absolute() ? 0 : 1;
}
CPP
"${cxx[@]}" "${flags[@]}" main.cpp -o r-cxx17-smoke
./r-cxx17-smoke
echo 'R C++17 compile, link and run: PASS'

command -v cmake
cmake --version | sed -n '1p'
cat > CMakeLists.txt <<'CMAKE'
cmake_minimum_required(VERSION 3.11)
project(ProcessToolchainProbe LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
add_executable(cmake-cxx17-smoke main.cpp)
install(TARGETS cmake-cxx17-smoke FILE_SET HEADERS)
CMAKE
cmake -S . -B build -DCMAKE_INSTALL_PREFIX="$PWD/install"
cmake --build build --target install
./install/bin/cmake-cxx17-smoke
echo 'CMake C++17 configure, build, install and run: PASS'
CONTAINER
