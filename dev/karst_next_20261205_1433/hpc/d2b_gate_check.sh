#!/usr/bin/env bash
# The pre-submission check of the O-L1b identity gate (fix round 1 of step 1.3, ruling 1 of log/D2b_A.md). Run before the
# 1.8 pilot and the 1.9 array of R/kn_d2b_plugins.R, beside the two static checks; its output goes into the submission log.
#   (cd KN_DIR; bash hpc/d2b_gate_check.sh [ORACLE_LIB])        ORACLE_LIB default: KN_DIR/lib_d2_oracle
# Exit 0 only when log/gate_d2b_identity.txt reads PASS, names the build hash of ORACLE_LIB (oracle_build_sha256) and names
# the current sha256 of R/kn_d2b_oracle.R, R/kn_d2b_fit.R, R/kn_d2b_plugins.R and R/kn_d2b_identity.R (the lines
# <file>_sha256 that hpc/d2b_identity.sh writes). The same check runs inside every task of the O-L1b plug-in
# (R/kn_d2b_fit.R, kn_d2b_gate_require, through the plug-in's library hash), so a task refuses even if this script was
# skipped; this script makes the refusal visible before the submission. Reads only the gate file, the four code files and
# the library files (no data, no result). Runs in seconds on a login node (hashes only).
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${here}"
export D2_STUDY="${here}"
source "${here}/build/d2/d2_build_common.sh"
lib="${1:-${here}/lib_d2_oracle}"
gate="${here}/log/gate_d2b_identity.txt"
fail=0
[[ -f "${gate}" ]] || { echo "D2B GATE FAIL: no ${gate} (hpc/d2b_identity.sh writes it)"; exit 1; }
verdict="$(head -1 "${gate}")"
val() { local n; n="$(grep -c "^$1=" "${gate}" || true)"; [[ "${n}" -eq 1 ]] && sed -n "s/^$1=//p" "${gate}" || echo "missing"; }
echo "gate ${gate}: verdict ${verdict}, time $(val time), results $(val results)"
[[ "${verdict}" == PASS ]] || { echo "DIFF verdict ${verdict} (PASS needed)"; fail=1; }
have="$(d2_build_sha "${lib}")"
want="$(val oracle_build_sha256)"
if [[ "${have}" == "${want}" ]]; then echo "SAME oracle_build_sha256 ${have}"; else echo "DIFF oracle_build_sha256: gate ${want}, ${lib} ${have}"; fail=1; fi
for f in R/kn_d2b_oracle.R R/kn_d2b_fit.R R/kn_d2b_plugins.R R/kn_d2b_identity.R; do
  k="$(basename "${f}" .R)_sha256"; have="$(d2_sha "${f}")"; want="$(val "${k}")"
  if [[ "${have}" == "${want}" ]]; then echo "SAME ${k} ${have}"; else echo "DIFF ${k}: gate ${want}, file ${have}"; fail=1; fi
done
if [[ ${fail} -eq 0 ]]; then echo "D2B GATE PASS"; else echo "D2B GATE FAIL"; fi
exit "${fail}"
