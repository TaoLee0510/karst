#!/usr/bin/env bash
# l2d_a4o_gate.sh -- functions shared by the hpc/l2d_a4o_*.sh scripts (line L2d, amendment 4, stage 1; PLAN_L2d_AMENDMENT_4_r4.md, sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5).
# A new file (no original). Sourced only; it runs nothing by itself. It holds: the label rule, the build hash of lib_l2d_form3, the gate files, the protocol hash files and the submission of the add-hours monitor.
#
# Gate files, written by the main session only, always <study folder>/log/<name>; line 1 is PASS, line 2 build_sha256=<B>, line 3 label=<LABEL>:
#   gate_l2d_a4_own_code.txt   the audit passed. A fourth line code_list_sha256=<sha256 of results_local/l2d_a4_dev/code_set_a4o_run_v1.txt>; every file of that list must have its listed sha256. Needed by every submission and task.
#   gate_l2d_a4_own_fits.txt   the carry-over passed. Needed by the second fit array and by every forecast.
#   gate_l2d_a4_own_fc.txt     the probe and the pilot comparison passed. Needed by the second forecast array.
# <B> is computed at every call from the four files of lib_l2d_form3 (sha256 of the four lines `<sha256>  <path>` sorted by path, C locale) and must equal the constant below.

l2d_a4o_build_const="c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938"
l2d_a4o_code_list="results_local/l2d_a4_dev/code_set_a4o_run_v1.txt"
# library hashes of package E's two alfak fit builds (the "library" line of the runner's code hash), from package E's submission records
l2d_a4o_libhash_alfak_dev="ed866bf49fa1c7b1788fdb64e02ef77032db19dc3ec64ffc4c856c6c931caf1b"
l2d_a4o_libhash_alfak_main="c17c6175eecfd6066cef84d4dcd4477a7bb2ec72bf0903aa82302b932ba21fc8"

l2d_a4o_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
l2d_a4o_sha1() { l2d_a4o_sha "$1" | awk '{ print $1 }'; }
l2d_a4o_line() { awk -v n="$2" 'NR == n { print; exit }' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }
l2d_a4o_label_ok() { [[ "$1" =~ ^l2d_a4own_[0-9]{8}$ ]]; }
# at most 04:00:00
l2d_a4o_time_ok() {
  [[ "$1" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; return 1; }
  (( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} <= 14400 )) || { echo "refused: time limit $1 is above 04:00:00" >&2; return 1; }
}

l2d_a4o_build() {   # study folder; prints B
  local lib="$1/lib_l2d_form3/karst" f
  for f in DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so; do [[ -f "${lib}/${f}" ]] || { echo "refused: the library file ${lib}/${f} is missing" >&2; return 1; }; done
  ( cd "${lib}" && l2d_a4o_sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | l2d_a4o_sha | awk '{ print $1 }' )
}
l2d_a4o_gate_file() {   # file build label lines
  [[ -f "$1" && "$(awk 'END { print NR }' "$1")" -ge "$4" ]] || { echo "refused: $1 is missing or has fewer than $4 lines" >&2; return 1; }
  [[ "$(l2d_a4o_line "$1" 1)" == "PASS" ]] || { echo "refused: line 1 of $1 is not PASS" >&2; return 1; }
  [[ "$(l2d_a4o_line "$1" 2)" == "build_sha256=$2" ]] || { echo "refused: line 2 of $1 does not name build $2" >&2; return 1; }
  [[ "$(l2d_a4o_line "$1" 3)" == "label=$3" ]] || { echo "refused: line 3 of $1 is not label=$3" >&2; return 1; }
}
# l2d_a4o_gate STUDY LABEL code|fits|fc: 0 when the gate holds (fits implies code, fc implies fits), else `refused: ...` and 1.
l2d_a4o_gate() {
  local study="$1" label="$2" kind="$3" b g
  l2d_a4o_label_ok "${label}" || { echo "refused: the label ${label} is not l2d_a4own_<date>" >&2; return 1; }
  [[ "${kind}" == code || "${kind}" == fits || "${kind}" == fc ]] || { echo "refused: unknown gate kind ${kind}" >&2; return 1; }
  b="$(l2d_a4o_build "${study}")" || return 1
  [[ "${b}" == "${l2d_a4o_build_const}" ]] || { echo "refused: the build hash of lib_l2d_form3 (${b}) is not the constant" >&2; return 1; }
  g="${study}/log/gate_l2d_a4_own_code.txt"
  l2d_a4o_gate_file "${g}" "${b}" "${label}" 4 || return 1
  [[ -f "${study}/${l2d_a4o_code_list}" ]] || { echo "refused: the code list ${l2d_a4o_code_list} is missing" >&2; return 1; }
  [[ "$(l2d_a4o_line "${g}" 4)" == "code_list_sha256=$(l2d_a4o_sha1 "${study}/${l2d_a4o_code_list}")" ]] || { echo "refused: line 4 of ${g} does not name the code list's sha256" >&2; return 1; }
  ( cd "${study}" && l2d_a4o_sha --status -c "${l2d_a4o_code_list}" ) || { echo "refused: a file of ${l2d_a4o_code_list} is missing or differs from the audited sha256" >&2; return 1; }
  if [[ "${kind}" == fits || "${kind}" == fc ]]; then l2d_a4o_gate_file "${study}/log/gate_l2d_a4_own_fits.txt" "${b}" "${label}" 3 || return 1; fi
  if [[ "${kind}" == fc ]]; then l2d_a4o_gate_file "${study}/log/gate_l2d_a4_own_fc.txt" "${b}" "${label}" 3 || return 1; fi
  return 0
}

# l2d_a4o_protocol_make STUDY OUTFILE PATH...: one line `<sha256>  <path>` per file (paths relative to the study, or absolute); refuses to overwrite and a missing file.
l2d_a4o_protocol_make() {
  local study="$1" out="$2" p; shift 2
  [[ ! -e "${out}" ]] || { echo "refused: ${out} exists (a protocol file is never overwritten)" >&2; return 1; }
  for p in "$@"; do ( cd "${study}" && [[ -f "${p}" ]] ) || { echo "refused: the protocol file list names a missing file: ${p}" >&2; return 1; }; done
  ( cd "${study}" && for p in "$@"; do l2d_a4o_sha "${p}"; done ) > "${out}.tmp" && mv "${out}.tmp" "${out}"
}
# l2d_a4o_protocol_check STUDY FILE EXPECTED_SHA: the file has the expected sha256 and every file it names has its listed sha256.
l2d_a4o_protocol_check() {
  local study="$1" f="$2" want="$3"
  [[ -s "${f}" ]] || { echo "refused: the protocol file ${f} is missing" >&2; return 1; }
  [[ -n "${want}" && "$(l2d_a4o_sha1 "${f}")" == "${want}" ]] || { echo "refused: ${f} is not the protocol file of this submission" >&2; return 1; }
  ( cd "${study}" && l2d_a4o_sha --status -c "${f}" ) || { echo "refused: a file named in ${f} is missing or changed" >&2; return 1; }
}

# l2d_a4o_monitor WRAPPER MONITOR_SCRIPT JOB: the add-hours monitor of one job, through the sbatch wrapper (qos small, 3 days); prints the monitor's job id.
l2d_a4o_monitor() {
  "$1" --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "$2" "$3" 3
}
