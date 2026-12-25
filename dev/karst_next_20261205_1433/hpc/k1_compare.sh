#!/usr/bin/env bash
# Gate 2: K1 stored-trajectory compare: landscape/hpc/k1_replay_compare.R (C2's script, called as it is, not copied) with the
# study's own rvsim library. The stored truth and the review round's design tables lie under sealed benchmark_rc folders: C7
# (not a developer) runs this and passes them in. The ids come from R/kn_k1_pick.R (<KN_OUT>/replay/k1_ids.txt). Writes
# log/gate_k1.txt (PASS/FAIL bound to the library's sources.tsv md5); hpc/submit.sh refuses every population array unless PASS.
#   sbatch --qos=xxlarge --time=04:00:00 --mem=16G --wrap \
#     "bash hpc/k1_compare.sh STORED_TRUTH_DIR DESIGN_DIR PILOT_OUT_DIR ID [ID ...]"
# STORED_TRUTH_DIR and DESIGN_DIR are bound read only; PILOT_OUT_DIR must be under KN_DIR.
source /etc/profile >/dev/null 2>&1 || true
set -uo pipefail
fail() { echo "$*" >&2; exit 2; }
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh" || fail "env.sh refused"
stored="${1:?STORED_TRUTH_DIR}"; design="${2:?DESIGN_DIR}"; out="${3:?PILOT_OUT_DIR}"; shift 3
[[ "${out}" == "${KN_DIR}"/* ]] || { echo "PILOT_OUT_DIR must be under ${KN_DIR}" >&2; exit 2; }
kn_load_hpc || fail 'no apptainer'; kn_verify_sif || fail 'image not verified'; cd "${KN_DIR}" || fail 'no KN_DIR'; mkdir -p "${out}" log || fail mkdir
export KN_BIND_RO="${stored}:${design}"
APPTAINERENV_ROUND_HOME="${KN_DIR}/landscape/code" kn_rscript landscape/hpc/k1_replay_compare.R "${stored}" "${design}" "${out}" "$@"
st=$?
if [[ ${st} -eq 0 ]]; then res=PASS; else res=FAIL; fi
kn_gate_write "${KN_DIR}/log/gate_k1.txt" "${res}" "ids: $*"
echo "gate_k1: ${res}"; exit ${st}
