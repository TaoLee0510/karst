#!/usr/bin/env bash
# hpc/l2d_cpl_fc_protocol_Ver4.sh -- the protocol file of stage C's forecast side made AGAIN, from hpc/l2d_cpl_fc_protocol_list_Ver4.txt (line L2d, step C.F5r2; design/D2d_COUPLING_FC_r4.md section 6, log/ruling_l2d_cpl_fc_R2.txt).
# L2D_C.F5r2 (this file is new; every line of it is the step's own).
#   bash hpc/l2d_cpl_fc_protocol_Ver4.sh --l2d-root results_hpc/l2d/<label> --list hpc/l2d_cpl_fc_protocol_list_Ver4.txt        (run from the study folder, or by hpc/l2d_cpl_fc_job_submit_Ver4.sh protocol-again, which runs it on a compute node)
# What it does, in this order, and refuses (exit 1, nothing changed) at the first thing that is wrong:
#   1. the label folder is results_hpc/l2d/l2d_cpl_<date>; the list is hpc/l2d_cpl_fc_protocol_list_Ver4.txt; the first protocol file <label folder>/protocol_fc_sha256.txt exists and its sha256 is the one of the first version
#      (ec446813511a8c0a9e68efceb06c0cb2a41c733bc235b3dfc554faa912321895); <label folder>/protocol_fc_sha256_first.txt does not exist yet (this is done once);
#   2. every file of the list (an optional one, marked `?`, only where it exists; `@LABEL@` is the label) exists, and its sha256 is computed now;
#   3. EVERY line of the first protocol file (sha256 and path) is in the new one, unchanged: a file of the first protocol file that is no longer on the list, or whose sha256 differs now, is a refusal (nothing that was agreed may change silently);
#   4. the new file is written beside the first (protocol_fc_sha256_new.tmp), then the first is moved to protocol_fc_sha256_first.txt (never overwritten: mv -n) and the new one takes the name protocol_fc_sha256.txt (mv -n); if the second move fails the
#      first is moved back. Nothing is ever overwritten or deleted.
# L2D_C.F5r2_fix (begin; S2: a protocol file exists at EVERY moment, and a killed run can be repeated)
#   The first file is kept by a COPY (protocol_fc_sha256_first.txt, written as a .part file, compared by sha256, then renamed), and the new file, complete beside it, takes the name by ONE rename (mv -f): there is no moment without a protocol file.
#   A run after a kill: a leftover .part or .tmp file of this script is removed (they are never a protocol file); a kept copy with the first version's sha256 beside an unchanged first file (killed after the copy) is reused and the run goes on;
#   a kept copy beside a changed protocol file means it was made again already (refused, nothing to do); anything else (a kept file that is not the first version) is refused with the sentence that says what to look at.
#   No job or array of the label may be pending or running when this runs: a job that starts between a changed list and the new file reads the old file (the commands say so).
# L2D_C.F5r2_fix (end)
# It prints: the sha256 of the first file, how many lines the first and the new file hold, the lines that were added (path only), and the sha256 of the new file (the number that goes into line 6 of the gate files later).
# Login-node rule (2026-12-13): this is seconds of one core (about 70 sha256 sums), but the commands run it as a job. It runs no R and reads no result, record or value.
# Test hook: KN_L2D_PROTOCOL_TEST_FIRST_SHA replaces the sha256 of the first version; it is refused under Slurm.
set -euo pipefail
FIRST_SHA="ec446813511a8c0a9e68efceb06c0cb2a41c733bc235b3dfc554faa912321895"
if [[ -n "${KN_L2D_PROTOCOL_TEST_FIRST_SHA:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_PROTOCOL_TEST_FIRST_SHA is set under Slurm" >&2; exit 1; }
  FIRST_SHA="${KN_L2D_PROTOCOL_TEST_FIRST_SHA}"
fi
LIST_NAME="hpc/l2d_cpl_fc_protocol_list_Ver4.txt"
sha1() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{ print $1 }'; else shasum -a 256 "$1" | awk '{ print $1 }'; fi; }
refuse() { echo "refused: $*" >&2; exit 1; }
root=""; list=""
while [[ $# -gt 0 ]]; do
  case "$1" in --l2d-root) root="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;; *) refuse "unknown argument $1 (usage: --l2d-root results_hpc/l2d/<label> --list ${LIST_NAME})" ;; esac
done
study="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"; cd "${study}"
[[ -n "${root}" && -n "${list}" ]] || refuse "--l2d-root and --list are required"
[[ "${list}" == "${LIST_NAME}" ]] || refuse "--list must be ${LIST_NAME}"
root="${root%/}"; label="$(basename "${root}")"
[[ "${root}" == "results_hpc/l2d/${label}" && "${label}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || refuse "--l2d-root must be results_hpc/l2d/l2d_cpl_<date> (relative to the study folder)"
[[ -d "${root}" ]] || refuse "the label folder ${root} does not exist"
[[ -f "${list}" ]] || refuse "the list ${list} is missing"
first="${root}/protocol_fc_sha256.txt"; kept="${root}/protocol_fc_sha256_first.txt"; tmp="${root}/protocol_fc_sha256_new.tmp"; part="${root}/protocol_fc_sha256_first.part"   # L2D_C.F5r2_fix
# L2D_C.F5r2_fix (begin; S2: the state of an earlier, killed call)
[[ -f "${first}" ]] || refuse "there is no protocol file ${first}: a call of this script was killed in an older version of it, or the file was removed. Look at ${kept} (the first version, sha256 ${FIRST_SHA}) and put it back with: cp ${kept} ${first}; then run this script again"
fs="$(sha1 "${first}")"
if [[ -e "${part}" ]]; then rm -f "${part}"; echo "removed the leftover ${part} of a killed call"; fi
if [[ -e "${tmp}" ]]; then rm -f "${tmp}"; echo "removed the leftover ${tmp} of a killed call"; fi
have_kept=0
if [[ -e "${kept}" ]]; then
  ks="$(sha1 "${kept}")"
  [[ "${ks}" == "${FIRST_SHA}" ]] || refuse "${kept} exists and its sha256 is ${ks}, not ${FIRST_SHA}: it is not the first version; look at it, do not remove it"
  [[ "${fs}" == "${FIRST_SHA}" ]] || refuse "${kept} exists and ${first} is not the first version any more: the protocol file was made again already; nothing to do"
  have_kept=1; echo "${kept} holds the first version already (a killed call): going on"
fi
[[ "${fs}" == "${FIRST_SHA}" ]] || refuse "the first protocol file has sha256 ${fs}, not ${FIRST_SHA}: it is not the file this step makes again"
# L2D_C.F5r2_fix (end)
# the list -> the new lines, in the order of the list
: > "${tmp}"
n=0
while IFS= read -r line || [[ -n "${line}" ]]; do
  line="${line%%#*}"; line="$(echo "${line}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"; [[ -n "${line}" ]] || continue
  opt=0; [[ "${line}" == \?* ]] && { opt=1; line="${line#\?}"; }
  p="${line//@LABEL@/${label}}"
  if [[ ! -e "${p}" ]]; then
    [[ ${opt} == 1 ]] && continue
    rm -f "${tmp}"; refuse "${p}, a file of ${LIST_NAME}, does not exist"
  fi
  printf '%s  %s\n' "$(sha1 "${p}")" "${p}" >> "${tmp}"; n=$((n + 1))
done < "${list}"
[[ ${n} -gt 0 ]] || { rm -f "${tmp}"; refuse "the list is empty"; }
if [[ -n "$(cut -d' ' -f3- "${tmp}" | sort | uniq -d)" ]]; then rm -f "${tmp}"; refuse "the list names a path twice"; fi
# every line of the first protocol file must be in the new one, unchanged
while IFS= read -r l1 || [[ -n "${l1}" ]]; do
  [[ -n "${l1}" ]] || continue
  grep -qxF -- "${l1}" "${tmp}" || { rm -f "${tmp}"; refuse "a line of the first protocol file is not in the new one unchanged (a file that changed since, or one that is no longer on the list): ${l1##* }"; }
done < "${first}"
n1="$(grep -c . "${first}" | tr -d ' ')"; n2="$(grep -c . "${tmp}" | tr -d ' ')"
added="$(awk 'NR == FNR { a[$0] = 1; next } !($0 in a) { print $2 }' "${first}" "${tmp}")"
# L2D_C.F5r2_fix (begin; S2: the first version is kept by a copy checked by sha256, then ONE rename puts the new file in place; a protocol file exists at every moment)
stop_at() { [[ -n "${KN_L2D_PROTOCOL_TEST_STOP_AFTER:-}" && -z "${SLURM_JOB_ID:-}" && "${KN_L2D_PROTOCOL_TEST_STOP_AFTER}" == "$1" ]] && { echo "test hook: killed after ${1}" >&2; exit 137; }; return 0; }   # test hook, refused under Slurm
stop_at tmp
if [[ ${have_kept} == 0 ]]; then
  cp "${first}" "${part}"
  [[ "$(sha1 "${part}")" == "${FIRST_SHA}" ]] || { rm -f "${part}" "${tmp}"; refuse "the copy of the first protocol file does not have its sha256; nothing changed"; }
  mv -n "${part}" "${kept}"
  [[ -e "${kept}" && ! -e "${part}" && "$(sha1 "${kept}")" == "${FIRST_SHA}" ]] || { rm -f "${part}" "${tmp}"; refuse "the first protocol file could not be kept as ${kept}; nothing changed"; }
fi
stop_at copy
mv -f "${tmp}" "${first}"
[[ -f "${first}" && ! -e "${tmp}" ]] || refuse "the new protocol file could not take its name; the first version is still ${first} or ${kept}: look before you run again"
# L2D_C.F5r2_fix (end)
echo "protocol file made again: the first version (sha256 ${fs}, ${n1} line(s)) is kept as ${kept}; the new file ${first} holds ${n2} line(s); added (${n2} - ${n1} = $((n2 - n1))):"
echo "${added}" | sed 's/^/  + /'
echo "every one of the ${n1} lines of the first file is in the new file unchanged; the list is ${LIST_NAME}"
echo "sha256 of the new protocol file: $(sha1 "${first}")"
