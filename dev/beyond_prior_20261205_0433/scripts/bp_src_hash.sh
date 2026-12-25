#!/usr/bin/env bash
# The stable build identifier: "db9893c1+driver_known+bp_variants:<SHA-256 of the exported source tree build/src_bp>". The SAME recipe as hpc/build_libs.sh
# (sorted "sha256  ./path" lines of every file except objects and .DS_Store, hashed again), so a Mac dry run and the HPC build give the same string for the
# same tree. No path, host or run context.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
h=$(cd "${here}/build/src_bp" && find . -type f ! -name '*.o' ! -name '*.so' ! -name '*.dll' ! -name '.DS_Store' -print0 | LC_ALL=C sort -z | xargs -0 shasum -a 256 | shasum -a 256 | cut -d' ' -f1)
echo "db9893c1+driver_known+bp_variants:${h}"
