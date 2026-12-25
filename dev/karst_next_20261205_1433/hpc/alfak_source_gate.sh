#!/usr/bin/env bash
# Gate 1: the ABM-alfak source. Calls C2's landscape/hpc/check_alfak_source.sh on the review round's own tarball and hpc/check_patched_source.R (the chain original + extensions.patch + speed_B.patch, pinned; C7 gives the
# path; it lies under a sealed folder, so this is run by C7, not by a developer) and writes log/gate_alfak_source.txt (PASS or FAIL,
# bound to the current library's sources.tsv md5). hpc/submit.sh refuses every population array unless it says PASS.
#   bash hpc/alfak_source_gate.sh PATH_TO_ROUNDS_alfakR_4ad82b0.tar.gz
source /etc/profile >/dev/null 2>&1 || true
set -uo pipefail
fail() { echo "$*" >&2; exit 2; }
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh" || fail "env.sh refused"
tar_path="${1:?path of the review round alfakR tarball}"
mkdir -p "${KN_DIR}/log" || fail 'mkdir log'
if out=$(bash "${KN_DIR}/landscape/hpc/check_alfak_source.sh" "${tar_path}" 2>&1); then st=PASS; else st=FAIL; fi
echo "${out}"
# The library is built from the original source + extensions.patch + speed_B.patch (landscape/code/sim/sim_api.R). The check above says the ORIGINAL source is the
# one of alfakR 4ad82b0; this one says the study's own copy of it, both patches and the patched file the build uses are the pinned ones, and that the library's
# sources.tsv lists them (hpc/check_patched_source.R, run in the image). The identity of the patched simulator with the original is what the K1 gate (hpc/k1_compare.sh) and
# the replay gate then test, with this library.
kn_load_hpc || fail 'no apptainer'; kn_verify_sif || fail 'image not verified'; cd "${KN_DIR}" || fail 'no KN_DIR'
if out2=$(kn_rscript hpc/check_patched_source.R 2>&1); then st2=PASS; else st2=FAIL; fi
echo "${out2}"
[[ "${st2}" == PASS ]] || st=FAIL
kn_gate_write "${KN_DIR}/log/gate_alfak_source.txt" "${st}" "tarball ${tar_path}; patched source chain ${st2}"
echo "gate_alfak_source: ${st}"; [[ "${st}" == PASS ]]
