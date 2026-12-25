#!/usr/bin/env bash
# hpc/l2d_a4n_run_gate_Ver2.sh -- L2D-A4n fix1 (audit S2): Ver2 of hpc/l2d_a4n_run_gate.sh (which stays): l2d_a4nr_classified takes a STOP that the main session has accepted in log/gate_l2d_a4_new_accept.txt.
# hpc/l2d_a4n_run_gate.sh -- functions shared by the fit, forecast, check and job scripts of part b of step 3.1 (line L2d, Amendment 4). Sourced only; it runs nothing by itself.
# Here too: the general functions l2d_a4n_sha1, _line, _label_ok, _time_ok, _secs, _mem_ok, _protocol_make, _protocol_check, _monitor_logged, _expand, _pieces_ok, _pieces_are, _static (copies of this part's own, so that only the settings block of part a is sourced).
# Here: l2d_a4nr_build, _gate_file and _wait_job follow l2d_a4c_build, _gate_file and _wait_job of hpc/l2d_a4c_gate_Ver2.sh (sha256 2e6630fc47ab790e635b556869494bf9fa325a6d82acdc88a2d5c0913d30c3fd),
# l2d_a4nr_same_folder follows the scontrol block of hpc/l2d_a4c_array_task_Ver2.sh; a changed line carries `L2D-A4n change`. New: l2d_a4nr_gate (the gates of this part), _job_protocol, _fit_spec, _fc_spec.
# Gate files, written by the main session only: line 1 PASS, line 2 build_sha256=<build of lib_l2d_form3>, line 3 label=<LABEL>, line 4 code_list_sha256=<sha256 of the run code list>;
# the U4 gate has a fifth line marks=<none or form:level,...>.
_l2d_a4nr_here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${_l2d_a4nr_here}/l2d_a4n_fit_settings_Ver2.sh"   # L2D-A4n fix1

# ---- the general functions, copied from hpc/l2d_a4c_gate_Ver2.sh (sha256 2e6630fc...) with the names of this step and the settings of hpc/l2d_a4n_settings.sh ----
l2d_a4n_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
l2d_a4n_sha1() { l2d_a4n_sha "$1" | awk '{ print $1 }'; }
l2d_a4n_line() { awk -v n="$2" 'NR == n { print; exit }' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }
l2d_a4n_label_ok() { [[ "$1" =~ ${l2d_a4n_label_re} ]]; }
# at most the limit of the settings (12:00:00)
l2d_a4n_time_ok() {
  [[ "$1" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; return 1; }
  (( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} <= l2d_a4n_time_max_secs )) || { echo "refused: time limit $1 is above ${l2d_a4n_time_default}" >&2; return 1; }
}
l2d_a4n_secs() { [[ "$1" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] && echo $(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} )); }
l2d_a4n_mem_ok() { case "$1" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${1:-<none>} is not a tier" >&2; return 1 ;; esac; }
# l2d_a4n_protocol_make STUDY OUTFILE PATH...: one line `<sha256>  <path>` per file (relative to the study, or absolute); refuses to overwrite and a missing file.
l2d_a4n_protocol_make() {
  local study="$1" out="$2" p; shift 2
  [[ ! -e "${out}" ]] || { echo "refused: ${out} exists (a protocol file is never overwritten)" >&2; return 1; }
  for p in "$@"; do ( cd "${study}" && [[ -f "${p}" ]] ) || { echo "refused: the protocol file list names a missing file: ${p}" >&2; return 1; }; done
  ( cd "${study}" && for p in "$@"; do l2d_a4n_sha "${p}"; done ) > "${out}.tmp" && mv "${out}.tmp" "${out}"
}
# l2d_a4n_protocol_check STUDY FILE EXPECTED_SHA
l2d_a4n_protocol_check() {
  local study="$1" f="$2" want="$3"
  [[ -s "${f}" ]] || { echo "refused: the protocol file ${f} is missing" >&2; return 1; }
  [[ -n "${want}" && "$(l2d_a4n_sha1 "${f}")" == "${want}" ]] || { echo "refused: ${f} is not the protocol file of this submission" >&2; return 1; }
  ( cd "${study}" && l2d_a4n_sha --status -c "${f}" ) || { echo "refused: a file named in ${f} is missing or changed" >&2; return 1; }
}
# The add-hours monitor of one job (settings: qos small, 3 days), through sbatch; prints the monitor's job id.
l2d_a4n_monitor() {   # monitor_script job
  sbatch --parsable --qos="${l2d_a4n_monitor_qos}" --time="${l2d_a4n_monitor_time}" --export="${l2d_a4n_monitor_export}" "$1" "$2" "${l2d_a4n_monitor_add}"
}
l2d_a4n_monitor_logged() {   # monitor_script job jobs_log slog label : exit 3 when the monitor was not submitted
  local m now_s; now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
  if ! m=$(l2d_a4n_monitor "$1" "$2") || [[ -z "${m}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\tof %s\t%s\n' "${now_s}" "$2" "$5" | tee -a "$3" >> "$4"
    echo "!!!! WARNING: the add-hours monitor of job $2 was NOT submitted; nothing more is submitted. Submit it by hand:" >&2
    echo "  sbatch --qos=${l2d_a4n_monitor_qos} --time=${l2d_a4n_monitor_time} --export=${l2d_a4n_monitor_export} $1 $2 ${l2d_a4n_monitor_add}" >&2
    return 3
  fi
  printf '%s\t%s\tmonitor\tof %s\ttime %s\t%s\n' "${m}" "${now_s}" "$2" "${l2d_a4n_monitor_time}" "$5" | tee -a "$3" >> "$4"
}
l2d_a4n_expand() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
# l2d_a4n_pieces_ok PIECES N_TASKS: every line <offset> TAB <list> TAB <count>, the counts add to N_TASKS.
l2d_a4n_pieces_ok() {
  local line pl pn sum_n=0
  [[ -n "$1" ]] || { echo "refused: no array piece" >&2; return 1; }
  while IFS= read -r line; do
    [[ "${line}" =~ ^([0-9]+)$'\t'([0-9][0-9,-]*)$'\t'([0-9]+)$ ]] || { echo "refused: a piece line is not <offset> TAB <list> TAB <count>: ${line}" >&2; return 1; }
    pl="${BASH_REMATCH[2]}"; pn="${BASH_REMATCH[3]}"
    (( ${#pl} <= 4000 )) || { echo "refused: a piece's --array list is longer than 4,000 characters" >&2; return 1; }
    [[ "$(l2d_a4n_expand "${pl}" | wc -l | tr -d ' ')" == "${pn}" ]] || { echo "refused: a piece's count does not match its list: ${line}" >&2; return 1; }
    (( $(l2d_a4n_expand "${pl}" | sort -n | tail -1) <= 99999 )) || { echo "refused: a piece has an index above 99,999: ${line}" >&2; return 1; }
    sum_n=$(( sum_n + pn ))
  done <<< "$1"
  (( sum_n == $2 )) || { echo "refused: the pieces hold ${sum_n} tasks, not $2" >&2; return 1; }
}
# l2d_a4n_static OUTLOG PATH...: both static checks; needs kn_rscript (hpc/env.sh) and runs from KN_DIR.
l2d_a4n_static() {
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
# l2d_a4n_pieces_are PIECES LIST: 0 when the tasks (array index + offset) of all pieces are exactly the numbers of LIST, each once.
l2d_a4n_pieces_are() {
  local offset alist n got want
  got="$(while IFS=$'\t' read -r offset alist n; do l2d_a4n_expand "${alist}" | awk -v o="${offset}" '{ print $1 + o }'; done <<< "$1" | sort -n)"
  want="$(l2d_a4n_expand "$2" | sort -n -u)"
  [[ -n "${want}" && "${got}" == "${want}" ]] || { echo "refused: the array pieces do not hold exactly the tasks of the list asked for ($(printf '%s' "${want}" | grep -c . ) asked, $(printf '%s' "${got}" | grep -c . ) in the pieces)" >&2; return 1; }
}
# ---- the functions of this part ----

l2d_a4nr_build() {   # study folder; prints the build hash of lib_l2d_form3
  local lib="$1/lib_l2d_form3/karst" f
  for f in DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so; do [[ -f "${lib}/${f}" ]] || { echo "refused: the library file ${lib}/${f} is missing" >&2; return 1; }; done
  ( cd "${lib}" && l2d_a4n_sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | l2d_a4n_sha | awk '{ print $1 }' )   # L2D-A4n change
}
l2d_a4nr_gate_file() {   # file build label code_list_sha
  [[ -f "$1" && "$(awk 'END { print NR }' "$1")" -ge 4 ]] || { echo "refused: $1 is missing or has fewer than four lines" >&2; return 1; }
  [[ "$(l2d_a4n_line "$1" 1)" == "PASS" ]] || { echo "refused: line 1 of $1 is not PASS" >&2; return 1; }   # L2D-A4n change
  [[ "$(l2d_a4n_line "$1" 2)" == "build_sha256=$2" ]] || { echo "refused: line 2 of $1 does not name build $2" >&2; return 1; }   # L2D-A4n change
  [[ "$(l2d_a4n_line "$1" 3)" == "label=$3" ]] || { echo "refused: line 3 of $1 is not label=$3" >&2; return 1; }   # L2D-A4n change
  [[ "$(l2d_a4n_line "$1" 4)" == "code_list_sha256=$4" ]] || { echo "refused: line 4 of $1 does not name the code list's sha256" >&2; return 1; }   # L2D-A4n change
}
# l2d_a4nr_gate STUDY LABEL [u4]: 0 when the fits gate holds (and, with u4, the U4 gate), every file of the run code list unchanged; else `refused: ...` and 1.
l2d_a4nr_gate() {
  local study="$1" label="$2" u4="${3:-}" b cl f
  l2d_a4n_label_ok "${label}" || { echo "refused: the label ${label} is not ${l2d_a4n_label_word}" >&2; return 1; }
  [[ -z "${u4}" || "${u4}" == u4 ]] || { echo "refused: unknown gate option ${u4}" >&2; return 1; }
  b="$(l2d_a4nr_build "${study}")" || return 1
  [[ "${b}" == "${l2d_a4nr_build_const}" ]] || { echo "refused: the build hash of lib_l2d_form3 (${b}) is not the constant" >&2; return 1; }
  [[ -s "${study}/${l2d_a4nr_code_list}" ]] || { echo "refused: the code list ${l2d_a4nr_code_list} is missing or empty" >&2; return 1; }
  cl="$(l2d_a4n_sha1 "${study}/${l2d_a4nr_code_list}")"
  l2d_a4nr_gate_file "${study}/${l2d_a4nr_gate_fits}" "${b}" "${label}" "${cl}" || return 1
  if [[ "${u4}" == u4 ]]; then
    f="${study}/${l2d_a4nr_gate_u4}"
    l2d_a4nr_gate_file "${f}" "${b}" "${label}" "${cl}" || return 1
    [[ "$(l2d_a4n_line "${f}" 5)" =~ ${l2d_a4nr_marks_re} ]] || { echo "refused: line 5 of ${f} is not marks=<none or form:level,...>" >&2; return 1; }
  fi
  ( cd "${study}" && l2d_a4n_sha --status -c "${l2d_a4nr_code_list}" ) || { echo "refused: a file of ${l2d_a4nr_code_list} is missing or differs from the audited sha256" >&2; return 1; }
}
# l2d_a4nr_job_protocol STUDY LABEL SHA TABLE...: the run protocol file of the label has the submitted sha256, its files are unchanged, and it names each TABLE.
l2d_a4nr_job_protocol() {
  local study="$1" label="$2" want="$3" f t; shift 3
  f="results_hpc/l2d/${label}/${l2d_a4nr_protocol_name}"
  l2d_a4n_protocol_check "${study}" "${study}/${f}" "${want}" || return 1
  [[ $# -gt 0 ]] || { echo "refused: no table to look for in ${f}" >&2; return 1; }
  for t in "$@"; do
    awk -v t="${t}" '{ p = $0; sub(/^[0-9a-f]+  /, "", p); if (p == t) found = 1 } END { exit found ? 0 : 1 }' "${study}/${f}" || { echo "refused: ${f} does not name the table ${t}" >&2; return 1; }
  done
}
# The wait of the login node for one job, bounded (HPC rule). 0 = the job has ended, 1 = it is still there after SECONDS_TO_WAIT, 2 = after that time neither squeue nor sacct shows it.
l2d_a4nr_wait_job() {   # job seconds_to_wait
  local end=$(( SECONDS + $2 )) q s left seen
  while :; do
    seen=1
    q="$(squeue -h -j "$1" 2>/dev/null)" || q=""
    if [[ -z "${q}" ]]; then
      s="$(sacct -j "$1" -n -X -P --format=State 2>/dev/null | head -1 || true)"
      case "${s}" in PENDING*|RUNNING*|REQUEUED*|RESIZING*|SUSPENDED*|CONFIGURING*|COMPLETING*) ;; "") seen=0 ;; *) return 0 ;; esac
    fi
    left=$(( end - SECONDS ))
    if (( left <= 0 )); then (( seen == 1 )) && return 1; return 2; fi
    sleep "$(( left < 15 ? left : 15 ))"
  done
}
# The script Slurm was given must lie in this study folder (inside a job only).
l2d_a4nr_same_folder() {   # study
  local cmd="" try
  [[ -n "${SLURM_JOB_ID:-}" ]] || return 0
  for try in $(seq 1 "${KN_SCONTROL_TRIES:-5}"); do
    cmd="$(scontrol show job "${SLURM_JOB_ID}" 2>/dev/null | tr ' ' '\n' | sed -n 's/^Command=//p' | head -1)" || true
    [[ "${cmd}" == /* && -f "${cmd}" ]] && break
    echo "scontrol check ${try}: Command=${cmd:-none}; trying again in ${KN_SCONTROL_PAUSE:-10} s" >&2
    [[ "${try}" -lt "${KN_SCONTROL_TRIES:-5}" ]] && sleep "${KN_SCONTROL_PAUSE:-10}"
  done
  [[ "${cmd}" == /* && -f "${cmd}" ]] || { echo "refused: the script this job was submitted from cannot be read from Slurm (Command=${cmd:-none})" >&2; return 1; }
  [[ "$(cd "$(dirname "${cmd}")/.." && pwd -P)" == "$(cd "$1" && pwd -P)" ]] || { echo "refused: ${cmd} was submitted from another study folder" >&2; return 1; }
}
# A fit table of this part, by its tag <kind>_<member> (tasks_l2d_a4n_fit_<tag>.tsv): sets fit_kind, fit_member, fit_method, fit_plugins, fit_u4 (u4 or empty).
l2d_a4nr_fit_spec() {
  fit_kind="${1%%_*}"; fit_member="${1#*_}"; fit_u4=""
  case "$1" in
    first_forms|first_u1|first_alfak_dev|first_alfak_main|modes_forms|main_forms|main_u1|main_alfak_dev|main_alfak_main) ;;
    mainu4_forms) fit_u4=u4 ;;
    *) echo "refused: $1 is not a fit table of this step" >&2; return 1 ;;
  esac
  case "${fit_member}" in
    forms) fit_method=karst; fit_plugins=R/kn_l2d_s6_plugins_Ver2.R ;;
    u1) fit_method=karst; fit_plugins=R/kn_l2d_a4o_plugins_Ver2.R ;;
    alfak_dev) fit_method=alfak-dev; fit_plugins=R/kn_e2_plugins.R ;;
    alfak_main) fit_method=alfak-main; fit_plugins=R/kn_e2_plugins.R ;;
  esac
}
# A forecast table of this part, by its tag (tasks_l2d_a4n_fc_<tag>.tsv): sets fc_method, fc_u4 (u4 or empty), fc_ref (1 for the two references).
l2d_a4nr_fc_spec() {
  fc_u4=""; fc_ref=""
  case "$1" in
    T) fc_method=ref_true_landscape; fc_ref=1 ;;
    N) fc_method=ref_neutral; fc_ref=1 ;;
    forms) fc_method=karst ;;
    formsu4) fc_method=karst; fc_u4=u4 ;;
    alfak_dev) fc_method=alfak-dev ;;
    alfak_main) fc_method=alfak-main ;;
    *) echo "refused: $1 is not a forecast table of this step" >&2; return 1 ;;
  esac
}
# l2d_a4nr_classified ROOT TABLE_TAG fit|fc: the NEWEST classification attempt of the table finished and passed (R/kn_l2d_a4n_checks_Ver2.R writes __<suffix>_begin.txt first and __<suffix>_end.txt last).   # L2D-A4n fix1
# An older pass followed by a newer attempt that stopped, is pending or did not finish does not pass.
# L2D-A4n fix1 (begin; audit S2): a newest attempt that FINISHED with STOP passes when the main session has accepted exactly it (l2d_a4nr_accept_file). A pending or unfinished one never passes, and neither does a
# STOP that still has pending rows (line 2 of the end file). Every use is printed and kept in l2d_a4nr_accept_notes, which the submit scripts write into their log.
l2d_a4nr_accept_notes=""
# l2d_a4nr_accepted ROOT ITEM END_FILE: 0 when the accept file names ITEM (<table stem>__<stamp>) with the sha256 of END_FILE, for this label and run code list
l2d_a4nr_accepted() {
  local root="$1" item="$2" end="$3" study f label cl sha n note
  study="$(cd "${_l2d_a4nr_here}/.." && pwd)"
  f="${study}/${l2d_a4nr_accept_file}"
  [[ -f "${f}" ]] || return 1
  label="$(basename "${root}")"
  [[ "$(l2d_a4n_line "${f}" 1)" == "PASS" ]] || { echo "accept file not used: line 1 of ${l2d_a4nr_accept_file} is not PASS" >&2; return 1; }
  [[ "$(l2d_a4n_line "${f}" 2)" == "label=${label}" ]] || { echo "accept file not used: line 2 of ${l2d_a4nr_accept_file} is not label=${label}" >&2; return 1; }
  [[ -s "${study}/${l2d_a4nr_code_list}" ]] || return 1
  cl="$(l2d_a4n_sha1 "${study}/${l2d_a4nr_code_list}")"
  [[ "$(l2d_a4n_line "${f}" 3)" == "code_list_sha256=${cl}" ]] || { echo "accept file not used: line 3 of ${l2d_a4nr_accept_file} does not name the run code list's sha256" >&2; return 1; }
  sha="$(l2d_a4n_sha1 "${end}")"
  n="$(awk -v want="accept=${item} ${sha}" 'NR > 3 { sub(/^[[:space:]]+/, ""); sub(/[[:space:]]+$/, ""); if ($0 == want) { print NR; exit } }' "${f}")"
  [[ -n "${n}" ]] || { echo "accept file not used: ${l2d_a4nr_accept_file} has no line accept=${item} ${sha}" >&2; return 1; }
  note="ACCEPTED STOP: the classification ${item} is STOP and is taken as accepted by line ${n} of ${l2d_a4nr_accept_file} (end file sha256 ${sha}; accept file sha256 $(l2d_a4n_sha1 "${f}"))"
  echo "${note}"
  l2d_a4nr_accept_notes+="## ${note}"$'\n'
}
l2d_a4nr_classified() {
  local root="$1" stem="$2" sfx="$3" last="" end word
  [[ -d "${root}/failed" ]] && last="$(cd "${root}/failed" && ls | grep -E "^${stem}__[0-9]{8}T[0-9]{6}__${sfx}_begin[.]txt\$" | LC_ALL=C sort | tail -1 || true)"
  [[ -n "${last}" ]] || { echo "refused: ${stem} has not been classified (no ${root}/failed/${stem}__<stamp>__${sfx}_begin.txt)" >&2; return 1; }
  end="${root}/failed/${last%_begin.txt}_end.txt"
  [[ -f "${end}" ]] || { echo "refused: the newest classification of ${stem} did not finish (no ${end})" >&2; return 1; }
  word="$(l2d_a4n_line "${end}" 1)"
  [[ "${word}" != "PASS" ]] || return 0
  if [[ "${word}" == "STOP" && "$(l2d_a4n_line "${end}" 2)" == "pending=0" ]]; then
    l2d_a4nr_accepted "${root}" "${last%__${sfx}_begin.txt}" "${end}" && return 0
  fi
  echo "refused: the newest classification of ${stem} is ${word}, not PASS (${end})" >&2; return 1
}
# L2D-A4n fix1 (end)
