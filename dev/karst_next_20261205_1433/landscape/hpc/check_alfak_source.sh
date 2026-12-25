#!/bin/bash
# HPC check of the ABM-alfak source (C2 deviation 1): the SHA-256 of src/abm_core.cpp extracted from the round's own
# tarball must equal the SHA-256 of the file the study built from (public alfakR commit 4ad82b0), NOT the tarball's own hash
# or alfakR_4ad82b0.sha256 (the study's repacked tarball has another hash).
#   hpc/check_alfak_source.sh ROUND_TARBALL        e.g. <round>/env/src/alfakR_4ad82b0.tar.gz
# Exit 0: equal. Exit 1: different. Exit 2: usage or tool error.
set -u
EXPECT=19c941f229f280944d45700360efd10cf061f619e674cae1d37d4a05f59e81cc
[ $# -eq 1 ] && [ -f "$1" ] || { echo "usage: $0 ROUND_TARBALL" >&2; exit 2; }
if command -v sha256sum >/dev/null; then H=sha256sum; elif command -v shasum >/dev/null; then H="shasum -a 256"; else echo "no sha256 tool" >&2; exit 2; fi
GOT=$(tar -xzOf "$1" src/abm_core.cpp | $H | cut -d' ' -f1)
echo "expected $EXPECT"; echo "got      $GOT"
[ "$GOT" = "$EXPECT" ] && { echo "OK: same abm_core.cpp"; exit 0; } || { echo "DIFFERENT abm_core.cpp: rebuild the alfak half of K1, K5, K6 from the round's tarball" >&2; exit 1; }
