#!/usr/bin/env bash
# Stable build identifier of step 3: "db9893c1+driver_known+bp_variants+step3:<SHA-256 of the exported source tree build/src_s3>"; the same recipe as hpc/s3_build_libs.sh.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
h=$(cd "${here}/build/src_s3" && find . -type f ! -name '*.o' ! -name '*.so' ! -name '*.dll' ! -name '.DS_Store' -print0 | LC_ALL=C sort -z | xargs -0 shasum -a 256 | shasum -a 256 | cut -d' ' -f1)
echo "db9893c1+driver_known+bp_variants+step3:${h}"
