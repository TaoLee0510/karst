#!/usr/bin/env bash
# L2D-A4n fix2: hpc/l2d_a4n_gate_Ver3.sh is a new version of hpc/l2d_a4n_gate_Ver2.sh (sha256 9fd1676ef3e3924d0f0c3f85f0f7ec6744fbe7255ceff930452af687a506eaca), which is unchanged. Changed and new lines carry `L2D-A4n fix2`.
# L2D-A4n fix2: the code list of version 3, the design tables without t0_candidates.tsv; two new functions at the end (the file that must be absent; the claim of a completeness attempt by the shell).
# L2D-A4n fix1: hpc/l2d_a4n_gate_Ver2.sh is a new version of hpc/l2d_a4n_gate.sh (sha256 d313fdbb96a3512f18386873b308a53d54b23f71fd98a3d88a9dfdc5133ac1e5), which is unchanged. Changed and new lines carry `L2D-A4n fix1`.
# L2D-A4n fix1: a time limit of zero is refused (remark 1), the protocol list is taken with its exit status and counted (S2), the newest completeness attempt (M1), the code list of version 2.
# hpc/l2d_a4n_gate.sh -- L2D-A4n change: marked copy of hpc/l2d_a4c_gate_Ver2.sh (sha256 2e6630fc47ab790e635b556869494bf9fa325a6d82acdc88a2d5c0913d30c3fd), step L2D_A4_3.1a. The original is unchanged.
# L2D-A4n change: functions shared by the hpc/l2d_a4n_*.sh scripts (stage 3, part a, of Amendment 4, line L2d). Only the functions this stage needs are copied; every changed line is marked.
# L2D-A4n change: not copied: the build hash of lib_l2d_form3, stage C's U4 gate, the stage-C table comparison, the forecast table specs, the bounded wait of the login node (no job here is waited for).
# L2D-A4n change: the gate file, written by the main session only: <study>/log/gate_l2d_a4_new_data.txt: line 1 PASS, line 2 label=<label>, line 3 code_list_sha256=<sha256 of the code list>.
# Sourced only; it runs nothing by itself.   # L2D-A4n change
_l2d_a4n_here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"   # L2D-A4n change
source "${_l2d_a4n_here}/l2d_a4n_settings_Ver3.sh"   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2

l2d_a4n_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }   # L2D-A4n change
l2d_a4n_sha1() { l2d_a4n_sha "$1" | awk '{ print $1 }'; }   # L2D-A4n change
l2d_a4n_line() { awk -v n="$2" 'NR == n { print; exit }' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }   # L2D-A4n change
l2d_a4n_label_ok() { [[ "$1" =~ ${l2d_a4n_label_re} ]]; }   # L2D-A4n change
# above zero (Slurm reads 00:00:00 as no limit) and at most the limit of the settings (12:00:00)   # L2D-A4n fix1
l2d_a4n_time_ok() {   # L2D-A4n change
  [[ "$1" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; return 1; }
  (( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} > 0 )) || { echo "refused: time limit $1: Slurm reads zero as no limit" >&2; return 1; }   # L2D-A4n fix1
  (( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} <= l2d_a4n_time_max_secs )) || { echo "refused: time limit $1 is above ${l2d_a4n_time_default}" >&2; return 1; }   # L2D-A4n change
}
l2d_a4n_secs() { [[ "$1" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] && echo $(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} )); }   # L2D-A4n change
l2d_a4n_mem_ok() { case "$1" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${1:-<none>} is not a tier" >&2; return 1 ;; esac; }   # L2D-A4n change
l2d_a4n_gate_file() {   # file label code_list_sha   # L2D-A4n change
  [[ -f "$1" && "$(awk 'END { print NR }' "$1")" -ge 3 ]] || { echo "refused: $1 is missing or has fewer than three lines" >&2; return 1; }   # L2D-A4n change
  [[ "$(l2d_a4n_line "$1" 1)" == "PASS" ]] || { echo "refused: line 1 of $1 is not PASS" >&2; return 1; }   # L2D-A4n change
  [[ "$(l2d_a4n_line "$1" 2)" == "label=$2" ]] || { echo "refused: line 2 of $1 is not label=$2" >&2; return 1; }   # L2D-A4n change
  [[ "$(l2d_a4n_line "$1" 3)" == "code_list_sha256=$3" ]] || { echo "refused: line 3 of $1 does not name the code list's sha256" >&2; return 1; }   # L2D-A4n change
}
# l2d_a4n_gate STUDY LABEL: 0 when the label is this stage's, the gate file names it and the code list, and every file of the code list is unchanged; else `refused: ...` and 1.   # L2D-A4n change
l2d_a4n_gate() {   # L2D-A4n change
  local study="$1" label="$2" cl   # L2D-A4n change
  l2d_a4n_label_ok "${label}" || { echo "refused: the label ${label} is not ${l2d_a4n_label_word}" >&2; return 1; }   # L2D-A4n change
  [[ -f "${study}/${l2d_a4n_code_list_v3}" && -s "${study}/${l2d_a4n_code_list_v3}" ]] || { echo "refused: the code list ${l2d_a4n_code_list_v3} is missing or empty" >&2; return 1; }   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
  cl="$(l2d_a4n_sha1 "${study}/${l2d_a4n_code_list_v3}")"   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
  l2d_a4n_gate_file "${study}/${l2d_a4n_gate_file}" "${label}" "${cl}" || return 1   # L2D-A4n change
  ( cd "${study}" && l2d_a4n_sha --status -c "${l2d_a4n_code_list_v3}" ) || { echo "refused: a file of ${l2d_a4n_code_list_v3} is missing or differs from the audited sha256" >&2; return 1; }   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
}   # L2D-A4n change

# l2d_a4n_protocol_make STUDY OUTFILE PATH...: one line `<sha256>  <path>` per file (relative to the study, or absolute); refuses to overwrite and a missing file.   # L2D-A4n change
l2d_a4n_protocol_make() {   # L2D-A4n change
  local study="$1" out="$2" p; shift 2
  [[ ! -e "${out}" ]] || { echo "refused: ${out} exists (a protocol file is never overwritten)" >&2; return 1; }
  for p in "$@"; do ( cd "${study}" && [[ -f "${p}" ]] ) || { echo "refused: the protocol file list names a missing file: ${p}" >&2; return 1; }; done
  ( cd "${study}" && for p in "$@"; do l2d_a4n_sha "${p}" || exit 1; done ) > "${out}.tmp" || { echo "refused: a file of the protocol list could not be read; no protocol file is written" >&2; rm -f "${out}.tmp"; return 1; }   # L2D-A4n fix1
  [[ $# -gt 0 && "$(awk 'END { print NR }' "${out}.tmp")" -eq $# ]] || { echo "refused: the protocol file would not hold one line for each of the $# files; it is not written" >&2; rm -f "${out}.tmp"; return 1; }   # L2D-A4n fix1
  mv "${out}.tmp" "${out}"   # L2D-A4n fix1
}
# l2d_a4n_protocol_check STUDY FILE EXPECTED_SHA   # L2D-A4n change
l2d_a4n_protocol_check() {   # L2D-A4n change
  local study="$1" f="$2" want="$3"
  [[ -s "${f}" ]] || { echo "refused: the protocol file ${f} is missing" >&2; return 1; }
  [[ -n "${want}" && "$(l2d_a4n_sha1 "${f}")" == "${want}" ]] || { echo "refused: ${f} is not the protocol file of this submission" >&2; return 1; }   # L2D-A4n change
  ( cd "${study}" && l2d_a4n_sha --status -c "${f}" ) || { echo "refused: a file named in ${f} is missing or changed" >&2; return 1; }   # L2D-A4n change
}
# l2d_a4n_job_protocol STUDY LABEL SHA TABLE...: the protocol file has the submitted sha256, its files are unchanged, and it names each TABLE.   # L2D-A4n change
l2d_a4n_job_protocol() {   # L2D-A4n change
  local study="$1" label="$2" want="$3" f t; shift 3   # L2D-A4n change
  f="results_hpc/l2d/${label}/${l2d_a4n_protocol_name}"   # L2D-A4n change
  l2d_a4n_protocol_check "${study}" "${study}/${f}" "${want}" || return 1   # L2D-A4n change
  [[ $# -gt 0 ]] || { echo "refused: no table to look for in ${f}" >&2; return 1; }
  for t in "$@"; do
    awk -v t="${t}" '{ p = $0; sub(/^[0-9a-f]+  /, "", p); if (p == t) found = 1 } END { exit found ? 0 : 1 }' "${study}/${f}" || { echo "refused: ${f} does not name the table ${t}" >&2; return 1; }
  done
}
# The add-hours monitor of one job (settings: qos small, 3 days), through sbatch; prints the monitor's job id.
l2d_a4n_monitor() {   # monitor_script job   # L2D-A4n change
  sbatch --parsable --qos="${l2d_a4n_monitor_qos}" --time="${l2d_a4n_monitor_time}" --export="${l2d_a4n_monitor_export}" "$1" "$2" "${l2d_a4n_monitor_add}"   # L2D-A4n change
}
l2d_a4n_monitor_logged() {   # monitor_script job jobs_log slog label : exit 3 when the monitor was not submitted   # L2D-A4n change
  local m now_s; now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
  if ! m=$(l2d_a4n_monitor "$1" "$2") || [[ -z "${m}" ]]; then   # L2D-A4n change
    printf 'NONE\t%s\tmonitor FAILED\tof %s\t%s\n' "${now_s}" "$2" "$5" | tee -a "$3" >> "$4"
    echo "!!!! WARNING: the add-hours monitor of job $2 was NOT submitted; nothing more is submitted. Submit it by hand:" >&2
    echo "  sbatch --qos=${l2d_a4n_monitor_qos} --time=${l2d_a4n_monitor_time} --export=${l2d_a4n_monitor_export} $1 $2 ${l2d_a4n_monitor_add}" >&2   # L2D-A4n change
    return 3
  fi
  printf '%s\t%s\tmonitor\tof %s\ttime %s\t%s\n' "${m}" "${now_s}" "$2" "${l2d_a4n_monitor_time}" "$5" | tee -a "$3" >> "$4"   # L2D-A4n change
}
l2d_a4n_expand() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }   # L2D-A4n change
# l2d_a4n_pieces_ok PIECES N_TASKS: every line <offset> TAB <list> TAB <count>, the counts add to N_TASKS.   # L2D-A4n change
l2d_a4n_pieces_ok() {   # L2D-A4n change
  local line pl pn sum_n=0
  [[ -n "$1" ]] || { echo "refused: no array piece" >&2; return 1; }
  while IFS= read -r line; do
    [[ "${line}" =~ ^([0-9]+)$'\t'([0-9][0-9,-]*)$'\t'([0-9]+)$ ]] || { echo "refused: a piece line is not <offset> TAB <list> TAB <count>: ${line}" >&2; return 1; }
    pl="${BASH_REMATCH[2]}"; pn="${BASH_REMATCH[3]}"
    (( ${#pl} <= 4000 )) || { echo "refused: a piece's --array list is longer than 4,000 characters" >&2; return 1; }
    [[ "$(l2d_a4n_expand "${pl}" | wc -l | tr -d ' ')" == "${pn}" ]] || { echo "refused: a piece's count does not match its list: ${line}" >&2; return 1; }   # L2D-A4n change
    (( $(l2d_a4n_expand "${pl}" | sort -n | tail -1) <= 99999 )) || { echo "refused: a piece has an index above 99,999: ${line}" >&2; return 1; }   # L2D-A4n change
    sum_n=$(( sum_n + pn ))
  done <<< "$1"
  (( sum_n == $2 )) || { echo "refused: the pieces hold ${sum_n} tasks, not $2" >&2; return 1; }
}
# l2d_a4n_static OUTLOG PATH...: both static checks; needs kn_rscript (hpc/env.sh) and runs from KN_DIR.   # L2D-A4n change
l2d_a4n_static() {   # L2D-A4n change
  local slog="$1" p out1 out2 st1=0 st2=0 n_skip=0 n_expected scanned skip_list; shift
  local r_paths=()
  for p in "$@"; do [[ "${p}" == *.R && -f "${p}" ]] && r_paths+=("${p}"); done
  skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
  for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done; n_expected=$(( ${#r_paths[@]} - n_skip ))
  out1="$(bash scripts/kn_static_check.sh "$@" 2>&1)" || st1=$?
  out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
  scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
  { echo "## scripts/kn_static_check.sh $*"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; echo "${out2}"; echo "exit ${st2}"; echo "## scanned ${scanned:-?} R file(s); ${n_expected} must be scanned"; } >> "${slog}"
  if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} || "${n_expected}" -lt 1 ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; return 1; fi
}
# l2d_a4n_pieces_are PIECES LIST: 0 when the tasks (array index + offset) of all pieces are exactly the numbers of LIST, each once.   # L2D-A4n change
l2d_a4n_pieces_are() {   # L2D-A4n change
  local offset alist n got want
  got="$(while IFS=$'\t' read -r offset alist n; do l2d_a4n_expand "${alist}" | awk -v o="${offset}" '{ print $1 + o }'; done <<< "$1" | sort -n)"   # L2D-A4n change
  want="$(l2d_a4n_expand "$2" | sort -n -u)"   # L2D-A4n change
  [[ -n "${want}" && "${got}" == "${want}" ]] || { echo "refused: the array pieces do not hold exactly the tasks of the list asked for ($(printf '%s' "${want}" | grep -c . ) asked, $(printf '%s' "${got}" | grep -c . ) in the pieces)" >&2; return 1; }
}

# l2d_a4n_protocol_files STUDY LABEL: the relative paths the data protocol holds: the files of the code list, the design tables, stage C's landscape table, the label's tables, every file of the three libraries.   # L2D-A4n change
l2d_a4n_protocol_files() {   # L2D-A4n change
  local study="$1" label="$2" t d   # L2D-A4n change
  ( cd "${study}" && awk '{ sub(/^[0-9a-f]+  /, ""); print }' "${l2d_a4n_code_list_v3}" ) || return 1   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
  printf '%s\n' "${l2d_a4n_code_list_v3}" "${l2d_a4n_design_tables_v3[@]}" "${l2d_a4n_stagec_landscapes}"   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
  for t in "${l2d_a4n_tables[@]}"; do printf 'results_hpc/l2d/%s/tables/%s\n' "${label}" "${t}"; done   # L2D-A4n change
  for d in "${l2d_a4n_libs[@]}"; do [[ -d "${study}/${d}" ]] || { echo "refused: the library folder ${d} is missing" >&2; return 1; }; ( set -o pipefail; cd "${study}" && find "${d}" -type f | LC_ALL=C sort ) || { echo "refused: the library folder ${d} could not be listed" >&2; return 1; }; done   # L2D-A4n change   # L2D-A4n fix1
}   # L2D-A4n change
# l2d_a4n_protocol_expected STUDY: how many files the protocol list must hold, counted by itself: the lines of the code list, the list itself, the design tables, stage C's table, the label's   # L2D-A4n fix1
# tables, and the files of the three libraries (one mark per file found, so no file name can change the count). Every library folder holds at least one file.   # L2D-A4n fix1
l2d_a4n_protocol_expected() {   # L2D-A4n fix1
  local study="$1" d n k   # L2D-A4n fix1
  n="$(awk 'END { print NR }' "${study}/${l2d_a4n_code_list_v3}")" || { echo "refused: the code list could not be read" >&2; return 1; }   # L2D-A4n fix1   # L2D-A4n fix2
  [[ "${n}" -ge 1 ]] || { echo "refused: the code list is empty" >&2; return 1; }   # L2D-A4n fix1
  n=$(( n + 1 + ${#l2d_a4n_design_tables_v3[@]} + 1 + ${#l2d_a4n_tables[@]} ))   # L2D-A4n fix1   # L2D-A4n fix2
  for d in "${l2d_a4n_libs[@]}"; do   # L2D-A4n fix1
    k="$(set -o pipefail; cd "${study}" && find "${d}" -type f -exec printf '.' \; | wc -c | tr -d ' ')" || { echo "refused: the library folder ${d} could not be listed" >&2; return 1; }   # L2D-A4n fix1
    [[ "${k}" -ge 1 ]] || { echo "refused: no file in the library folder ${d}" >&2; return 1; }   # L2D-A4n fix1
    n=$(( n + k ))   # L2D-A4n fix1
  done   # L2D-A4n fix1
  echo "${n}"   # L2D-A4n fix1
}   # L2D-A4n fix1
# The newest completeness attempt of a label's folder RD (checks/attempt_NNN); nothing when there is none.   # L2D-A4n fix1
l2d_a4n_newest_attempt() {   # L2D-A4n fix1
  local d last=""   # L2D-A4n fix1
  for d in "$1"/checks/attempt_[0-9][0-9][0-9]; do [[ ! -d "${d}" ]] || last="${d}"; done   # L2D-A4n fix1
  printf '%s' "${last}"   # L2D-A4n fix1
}   # L2D-A4n fix1
# 0 only when the newest completeness attempt is a PASS of the stage main; an older attempt is never looked at.   # L2D-A4n fix1
l2d_a4n_completeness_pass() {   # label folder   # L2D-A4n fix1
  local last f   # L2D-A4n fix1
  last="$(l2d_a4n_newest_attempt "$1")"   # L2D-A4n fix1
  [[ -n "${last}" ]] || { echo "refused: the completeness verdict: no attempt under $1/checks (run the complete job first)" >&2; return 1; }   # L2D-A4n fix1
  f="${last}/completeness_verdict.txt"   # L2D-A4n fix1
  [[ -f "${f}" && "$(l2d_a4n_line "${f}" 1)" == PASS && "$(l2d_a4n_line "${f}" 2)" == "stage main" ]] || { echo "refused: the completeness verdict of the newest attempt (${last}) is not a PASS of the stage main" >&2; return 1; }   # L2D-A4n fix1
}   # L2D-A4n fix1

# design/tables/t0_candidates.tsv must be ABSENT in this stage (brief L2D_A4_3.1a_fix2): 0 when it is absent in the study folder STUDY; else `refused: ...` and 1. A link, dangling or not, counts as present.   # L2D-A4n fix2
l2d_a4n_absent_ok() {   # study folder   # L2D-A4n fix2
  [[ ! -e "$1/${l2d_a4n_absent_file}" && ! -L "$1/${l2d_a4n_absent_file}" ]] && return 0   # L2D-A4n fix2
  echo "refused: ${l2d_a4n_absent_file} exists. It must be absent in this stage: with it the design reader takes the candidate days of t0 from this file and not from the built-in constants, and the first day would change against stage C." >&2; return 1   # L2D-A4n fix2
}   # L2D-A4n fix2
# The shell claims a completeness attempt of its own (a folder without a verdict) BEFORE anything in a complete job can fail (finding F2 of the re-check): a job that dies before R starts   # L2D-A4n fix2
# then leaves this folder as the newest attempt, and the count gate refuses; a job that reaches R gets the next number from the R script, whose verdict is then the newest.   # L2D-A4n fix2
l2d_a4n_claim_attempt() {   # label folder   # L2D-A4n fix2
  local last n=1 d   # L2D-A4n fix2
  mkdir -p "$1/checks" || { echo "refused: $1/checks cannot be made" >&2; return 1; }   # L2D-A4n fix2
  last="$(l2d_a4n_newest_attempt "$1")"; [[ -z "${last}" ]] || n=$(( 10#${last##*_} + 1 ))   # L2D-A4n fix2
  while (( n <= 999 )); do   # L2D-A4n fix2
    d="$(printf '%s/checks/attempt_%03d' "$1" "${n}")"   # L2D-A4n fix2
    if mkdir "${d}" 2>/dev/null; then echo "claim of the shell before the R script (job ${SLURM_JOB_ID:-local}): no verdict belongs here" > "${d}/claim.txt" || true; echo "claimed ${d}"; return 0; fi   # L2D-A4n fix2
    [[ -d "${d}" ]] || { echo "refused: ${d} cannot be made" >&2; return 1; }   # L2D-A4n fix2
    n=$(( n + 1 ))   # L2D-A4n fix2
  done   # L2D-A4n fix2
  echo "refused: 999 completeness attempts" >&2; return 1   # L2D-A4n fix2
}   # L2D-A4n fix2
