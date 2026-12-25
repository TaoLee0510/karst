#!/usr/bin/env bash
# The pre-submission check of the L2 identity gate (step D6 of karst_next; design/D5_L2.md 6; as hpc/d2b_gate_check.sh for
# O-L1b). Run before every L2 pilot or array (hpc/d5_submit.sh runs it first); its output goes into the submission log.
#   (cd KN_DIR; bash hpc/d5_gate_check.sh [L2_LIB])        L2_LIB default: KN_DIR/lib_d5_l2
# Exit 0 only when log/gate_d5_identity.txt reads PASS, names the build hash of L2_LIB (l2_build_sha256) and names the current
# sha256 of every L2 code file (build/d5/d5_build_common.sh D5_GATE_FILES: the lines <file>_sha256 that hpc/d5_identity.sh
# writes). The same check runs inside every task of the L2 plug-in (R/kn_d5_lib.R, kn_d5_identity, through the plug-in's
# library hash), so a task refuses even if this script was skipped; this script makes the refusal visible before the
# submission. Reads only the gate file, the code files and the library files (no data, no result). Seconds on a login node.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${here}"
export D2_STUDY="${here}"
source "${here}/build/d5/d5_build_common.sh"
lib="${1:-${here}/lib_d5_l2}"
gate="${here}/log/gate_d5_identity.txt"
fail=0
[[ -f "${gate}" ]] || { echo "D5 GATE FAIL: no ${gate} (hpc/d5_identity.sh writes it)"; exit 1; }
verdict="$(head -1 "${gate}")"
val() { local n; n="$(grep -c "^$1=" "${gate}" || true)"; [[ "${n}" -eq 1 ]] && sed -n "s/^$1=//p" "${gate}" || echo "missing"; }
echo "gate ${gate}: verdict ${verdict}, time $(val time), report $(val report)"
[[ "${verdict}" == PASS ]] || { echo "DIFF verdict ${verdict} (PASS needed)"; fail=1; }
have="$(d2_build_sha "${lib}")"; want="$(val l2_build_sha256)"
if [[ "${have}" == "${want}" ]]; then echo "SAME l2_build_sha256 ${have}"; else echo "DIFF l2_build_sha256: gate ${want}, ${lib} ${have}"; fail=1; fi
for f in "${D5_GATE_FILES[@]}"; do
  k="$(basename "${f}" .R)_sha256"; have="$(d2_sha "${f}")"; want="$(val "${k}")"
  if [[ "${have}" == "${want}" ]]; then echo "SAME ${k} ${have}"; else echo "DIFF ${k}: gate ${want}, file ${have}"; fail=1; fi
done
if [[ ${fail} -eq 0 ]]; then echo "D5 GATE PASS"; else echo "D5 GATE FAIL"; fi
exit "${fail}"
