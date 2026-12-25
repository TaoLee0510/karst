#!/usr/bin/env bash
# Run locally: build a karst source archive NAME from the base commit plus the
# given patches (dev/patches/*.patch, applied in order), copy it to HPC
# ${DEV_DIR}/src/NAME.tar.gz and keep a local copy in dev/results/src/.
#   dev/hpc/make_src.sh NAME [PATCH ...]
set -euo pipefail
name="$1"; shift
base="${DEV_BASE:-b319cfd}"
root="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
work="$(mktemp -d)"; trap 'rm -rf "${work}"' EXIT
git -C "${root}" archive --format=tar "${base}" | tar -x -C "${work}"
for patch in "$@"; do
  git -C "${work}" init -q 2>/dev/null || true
  (cd "${work}" && git apply --whitespace=nowarn "${root}/${patch}")
done
rm -rf "${work}/.git"
# Only the package: drop benchmark/validation/doc folders from the archive.
rm -rf "${work}/benchmark" "${work}/validation" "${work}/doc" "${work}/dev"
mkdir -p "${root}/dev/results/src"
COPYFILE_DISABLE=1 tar --no-mac-metadata --no-xattrs -czf "${root}/dev/results/src/${name}.tar.gz" -C "${work}" .
host="${DEV_HOST:-4482173@red.moffitt.org}"
dir="${DEV_DIR:-/share/lab_crd/taoli/Project/karst_dev}"
rsync -a "${root}/dev/results/src/${name}.tar.gz" "${host}:${dir}/src/" 2>&1 | grep -v "post-quantum\|store now\|upgraded\|openssh.com" || true
echo "${name}: base ${base} + ${*:-no patches}; sha256 $(shasum -a 256 "${root}/dev/results/src/${name}.tar.gz" | cut -d' ' -f1)"
