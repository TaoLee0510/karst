#!/usr/bin/env bash
# hpc/l2d_a4c_gate.sh -- functions shared by the hpc/l2d_a4c_*.sh scripts of stage 2 of amendment 4 (line L2d; PLAN_L2d_AMENDMENT_4_r4.md, sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5).
# L2D-A4c fix1: second version (settings_Ver2; S9; remark 1; the pieces against the list asked for).   # L2D-A4c fix1
# Sourced only; it runs nothing by itself. It holds: the label rule, the time-limit rule, the build hash of lib_l2d_form3, the gate files, the protocol hash files, the static checks, the array pieces,
# the submission of one job or one array with its add-hours monitor.
# ORIGINALS: l2d_a4c_sha .. l2d_a4c_build, l2d_a4c_protocol_make/check/job_protocol, l2d_a4c_monitor follow hpc/l2d_a4o_gate_Ver2.sh (sha256 20498b59...); l2d_a4c_gate_c follows l2d_cpl_gate_file_c of
# hpc/l2d_cpl_fc_array_task_Ver3.sh (sha256 2ff0556f...); l2d_a4c_static, l2d_a4c_pieces_ok and l2d_a4c_sbatch follow the blocks of hpc/l2d_a4o_submit_Ver2.sh (sha256 2032aaab...). Full hashes: log/L2D_A4_2.1a.md.
# Gate files, written by the main session only, <study folder>/log/<name>: line 1 PASS, line 2 build_sha256=<build of lib_l2d_form3>, line 3 label=<LABEL>, line 4 code_list_sha256=<sha256 of the code list>.
#   gate_l2d_a4_cpl_code.txt     the audit passed. Every submission and task.
#   gate_l2d_a4_cpl_checks.txt   checks 1 and 2 passed. The timing tables, the probe and everything after.
#   gate_l2d_a4_cpl_main.txt     the timing was read and the probe passed. The main tables.
# Tables with a U4 row need stage C's log/gate_l2d_cpl_u4modes.txt as well, in stage C's own form (label = stage C's label).

_l2d_a4c_here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${_l2d_a4c_here}/l2d_a4c_settings_Ver2.sh"   # L2D-A4c fix1

l2d_a4c_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
l2d_a4c_sha1() { l2d_a4c_sha "$1" | awk '{ print $1 }'; }
l2d_a4c_line() { awk -v n="$2" 'NR == n { print; exit }' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }
l2d_a4c_label_ok() { [[ "$1" =~ ${l2d_a4c_label_re} ]]; }
# at most the limit of the settings (12:00:00)
l2d_a4c_time_ok() {
  [[ "$1" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; return 1; }
  (( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} <= l2d_a4c_time_max_secs )) || { echo "refused: time limit $1 is above ${l2d_a4c_time_default}" >&2; return 1; }
}
l2d_a4c_secs() { [[ "$1" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] && echo $(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} )); }
l2d_a4c_mem_ok() { case "$1" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${1:-<none>} is not a tier" >&2; return 1 ;; esac; }

l2d_a4c_build() {   # study folder; prints the build hash of lib_l2d_form3
  local lib="$1/lib_l2d_form3/karst" f
  for f in DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so; do [[ -f "${lib}/${f}" ]] || { echo "refused: the library file ${lib}/${f} is missing" >&2; return 1; }; done
  ( cd "${lib}" && l2d_a4c_sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | l2d_a4c_sha | awk '{ print $1 }' )
}
l2d_a4c_gate_file() {   # file build label code_list_sha
  [[ -f "$1" && "$(awk 'END { print NR }' "$1")" -ge 4 ]] || { echo "refused: $1 is missing or has fewer than four lines" >&2; return 1; }
  [[ "$(l2d_a4c_line "$1" 1)" == "PASS" ]] || { echo "refused: line 1 of $1 is not PASS" >&2; return 1; }
  [[ "$(l2d_a4c_line "$1" 2)" == "build_sha256=$2" ]] || { echo "refused: line 2 of $1 does not name build $2" >&2; return 1; }
  [[ "$(l2d_a4c_line "$1" 3)" == "label=$3" ]] || { echo "refused: line 3 of $1 is not label=$3" >&2; return 1; }
  [[ "$(l2d_a4c_line "$1" 4)" == "code_list_sha256=$4" ]] || { echo "refused: line 4 of $1 does not name the code list's sha256" >&2; return 1; }
}
l2d_a4c_gate_c() {   # file build : stage C's own form of the U4 gate (at least three lines, label = stage C's)
  [[ -f "$1" && "$(awk 'END { print NR }' "$1")" -ge 3 ]] || { echo "refused: $1 is missing or has fewer than three lines" >&2; return 1; }
  [[ "$(l2d_a4c_line "$1" 1)" == "PASS" ]] || { echo "refused: line 1 of $1 is not PASS" >&2; return 1; }
  [[ "$(l2d_a4c_line "$1" 2)" == "build_sha256=$2" ]] || { echo "refused: line 2 of $1 does not name build $2" >&2; return 1; }
  [[ "$(l2d_a4c_line "$1" 3)" == "label=${l2d_a4c_data_label}" ]] || { echo "refused: line 3 of $1 is not label=${l2d_a4c_data_label}" >&2; return 1; }
}
# l2d_a4c_gate STUDY LABEL code|checks|main [u4]: 0 when the gate holds (checks implies code, main implies checks), else `refused: ...` and 1.
l2d_a4c_gate() {
  local study="$1" label="$2" kind="$3" u4="${4:-}" b cl k
  l2d_a4c_label_ok "${label}" || { echo "refused: the label ${label} is not ${l2d_a4c_label_word}" >&2; return 1; }
  [[ "${kind}" == code || "${kind}" == checks || "${kind}" == main ]] || { echo "refused: unknown gate kind ${kind}" >&2; return 1; }
  [[ -z "${u4}" || "${u4}" == u4 ]] || { echo "refused: unknown gate option ${u4}" >&2; return 1; }
  b="$(l2d_a4c_build "${study}")" || return 1
  [[ "${b}" == "${l2d_a4c_build_const}" ]] || { echo "refused: the build hash of lib_l2d_form3 (${b}) is not the constant" >&2; return 1; }
  [[ -f "${study}/${l2d_a4c_code_list_run}" ]] || { echo "refused: the code list ${l2d_a4c_code_list_run} is missing" >&2; return 1; }   # L2D-A4c fix1
  cl="$(l2d_a4c_sha1 "${study}/${l2d_a4c_code_list_run}")"   # L2D-A4c fix1
  l2d_a4c_gate_file "${study}/${l2d_a4c_gate_code}" "${b}" "${label}" "${cl}" || return 1
  ( cd "${study}" && l2d_a4c_sha --status -c "${l2d_a4c_code_list_run}" ) || { echo "refused: a file of ${l2d_a4c_code_list_run} is missing or differs from the audited sha256" >&2; return 1; }   # L2D-A4c fix1
  if [[ "${kind}" == checks || "${kind}" == main ]]; then l2d_a4c_gate_file "${study}/${l2d_a4c_gate_checks}" "${b}" "${label}" "${cl}" || return 1; fi
  if [[ "${kind}" == main ]]; then l2d_a4c_gate_file "${study}/${l2d_a4c_gate_main}" "${b}" "${label}" "${cl}" || return 1; fi
  if [[ "${u4}" == u4 ]]; then l2d_a4c_gate_c "${study}/${l2d_a4c_gate_u4}" "${b}" || return 1; fi
  return 0
}

# l2d_a4c_protocol_make STUDY OUTFILE PATH...: one line `<sha256>  <path>` per file (relative to the study, or absolute); refuses to overwrite and a missing file.
l2d_a4c_protocol_make() {
  local study="$1" out="$2" p; shift 2
  [[ ! -e "${out}" ]] || { echo "refused: ${out} exists (a protocol file is never overwritten)" >&2; return 1; }
  for p in "$@"; do ( cd "${study}" && [[ -f "${p}" ]] ) || { echo "refused: the protocol file list names a missing file: ${p}" >&2; return 1; }; done
  ( cd "${study}" && for p in "$@"; do l2d_a4c_sha "${p}"; done ) > "${out}.tmp" && mv "${out}.tmp" "${out}"
}
# l2d_a4c_protocol_check STUDY FILE EXPECTED_SHA
l2d_a4c_protocol_check() {
  local study="$1" f="$2" want="$3"
  [[ -s "${f}" ]] || { echo "refused: the protocol file ${f} is missing" >&2; return 1; }
  [[ -n "${want}" && "$(l2d_a4c_sha1 "${f}")" == "${want}" ]] || { echo "refused: ${f} is not the protocol file of this submission" >&2; return 1; }
  ( cd "${study}" && l2d_a4c_sha --status -c "${f}" ) || { echo "refused: a file named in ${f} is missing or changed" >&2; return 1; }
}
# l2d_a4c_job_protocol STUDY LABEL SET SHA TABLE...: the protocol file of SET has the submitted sha256, its files are unchanged, and it names each TABLE.
l2d_a4c_job_protocol() {
  local study="$1" label="$2" set="$3" want="$4" f t; shift 4
  f="results_hpc/l2d/${label}/protocol_sha256_${set}.txt"
  l2d_a4c_protocol_check "${study}" "${study}/${f}" "${want}" || return 1
  [[ $# -gt 0 ]] || { echo "refused: no table to look for in ${f}" >&2; return 1; }
  for t in "$@"; do
    awk -v t="${t}" '{ p = $0; sub(/^[0-9a-f]+  /, "", p); if (p == t) found = 1 } END { exit found ? 0 : 1 }' "${study}/${f}" || { echo "refused: ${f} does not name the table ${t}" >&2; return 1; }
  done
}
# The stage C tables the tables of the label were made from: listed in the protocol files and equal to the sha256 recorded when the fit tables were made (there checked against stage C's manifest).
l2d_a4c_stagec_files() {   # prints the relative paths
  printf '%s\n' "${l2d_a4c_stagec_tables[@]}"   # L2D-A4c fix1 (S9: the names stand in the settings)
}
l2d_a4c_stagec_unchanged() {   # study manifest(run2_tables_manifest.tsv of the label)
  local study="$1" mf="$2" p want n=0
  [[ -f "${study}/${mf}" ]] || { echo "refused: ${mf} is missing" >&2; return 1; }
  while read -r p; do
    want="$(awk -F'\t' -v b="/${p}" '$1 == "input" { s = "/" $2; if (length(s) >= length(b) && substr(s, length(s) - length(b) + 1) == b) print $3 }' "${study}/${mf}" | head -1)"
    [[ -n "${want}" && -f "${study}/${p}" && "$(l2d_a4c_sha1 "${study}/${p}")" == "${want}" ]] || { echo "refused: ${p} is not the table the fit tables were made from (${mf})" >&2; return 1; }
    n=$((n + 1))
  done < <(l2d_a4c_stagec_files)
  (( n == l2d_a4c_stagec_count && n > 0 )) || { echo "refused: ${n} of ${l2d_a4c_stagec_count} input tables compared" >&2; return 1; }   # L2D-A4c fix1
}

# L2D-A4c fix1 (begin; remark 1: a job that neither squeue nor sacct shows yet is not an ended job)
# The wait of the login node for one job, bounded (HPC rule: nothing above 15 minutes there). 0 = the job has ended, 1 = it is still there after SECONDS_TO_WAIT, 2 = after that time neither
# squeue nor sacct shows it. squeue gives nothing, or fails for an id that has left the queue: sacct's state then says whether the job is over.
l2d_a4c_wait_job() {   # job seconds_to_wait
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
# L2D-A4c fix1 (end)
# The add-hours monitor of one job (settings: qos small, 3 days), through sbatch; prints the monitor's job id.
l2d_a4c_monitor() {   # monitor_script job
  sbatch --parsable --qos="${l2d_a4c_monitor_qos}" --time="${l2d_a4c_monitor_time}" --export="${l2d_a4c_monitor_export}" "$1" "$2" "${l2d_a4c_monitor_add}"
}
l2d_a4c_monitor_logged() {   # monitor_script job jobs_log slog label : exit 3 when the monitor was not submitted
  local m now_s; now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
  if ! m=$(l2d_a4c_monitor "$1" "$2") || [[ -z "${m}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\tof %s\t%s\n' "${now_s}" "$2" "$5" | tee -a "$3" >> "$4"
    echo "!!!! WARNING: the add-hours monitor of job $2 was NOT submitted; nothing more is submitted. Submit it by hand:" >&2
    echo "  sbatch --qos=${l2d_a4c_monitor_qos} --time=${l2d_a4c_monitor_time} --export=${l2d_a4c_monitor_export} $1 $2 ${l2d_a4c_monitor_add}" >&2
    return 3
  fi
  printf '%s\t%s\tmonitor\tof %s\ttime %s\t%s\n' "${m}" "${now_s}" "$2" "${l2d_a4c_monitor_time}" "$5" | tee -a "$3" >> "$4"
}
l2d_a4c_expand() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
# l2d_a4c_pieces_ok PIECES N_TASKS: every line <offset> TAB <list> TAB <count>, the counts add to N_TASKS.
l2d_a4c_pieces_ok() {
  local line pl pn sum_n=0
  [[ -n "$1" ]] || { echo "refused: no array piece" >&2; return 1; }
  while IFS= read -r line; do
    [[ "${line}" =~ ^([0-9]+)$'\t'([0-9][0-9,-]*)$'\t'([0-9]+)$ ]] || { echo "refused: a piece line is not <offset> TAB <list> TAB <count>: ${line}" >&2; return 1; }
    pl="${BASH_REMATCH[2]}"; pn="${BASH_REMATCH[3]}"
    (( ${#pl} <= 4000 )) || { echo "refused: a piece's --array list is longer than 4,000 characters" >&2; return 1; }
    [[ "$(l2d_a4c_expand "${pl}" | wc -l | tr -d ' ')" == "${pn}" ]] || { echo "refused: a piece's count does not match its list: ${line}" >&2; return 1; }
    (( $(l2d_a4c_expand "${pl}" | sort -n | tail -1) <= 99999 )) || { echo "refused: a piece has an index above 99,999: ${line}" >&2; return 1; }
    sum_n=$(( sum_n + pn ))
  done <<< "$1"
  (( sum_n == $2 )) || { echo "refused: the pieces hold ${sum_n} tasks, not $2" >&2; return 1; }
}
# l2d_a4c_static OUTLOG PATH...: both static checks; needs kn_rscript (hpc/env.sh) and runs from KN_DIR.
l2d_a4c_static() {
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
# The forecast table of a name <tag> (tasks_l2d_a4c_fc_<tag>.tsv): sets fc_gate (code|checks|main), fc_set (protocol set), fc_method, fc_u4 (u4 or empty).
l2d_a4c_fc_spec() {
  local tag="$1"; fc_u4=""; fc_set=fc
  case "${tag}" in
    check_alfak_dev|check_alfak_main|check_neutral) fc_gate=code ;;
    rerun_check_alfak_dev|rerun_check_alfak_main|rerun_check_neutral) fc_gate=code; fc_set=fc_rerun ;;
    timing_u1|timing_alfak_dev|timing_alfak_main|timing_neutral) fc_gate=checks ;;
    probe) fc_gate=checks; fc_set=fc_probe; fc_u4=u4 ;;
    main_forms) fc_gate=main; fc_u4=u4 ;;
    main_alfak_dev|main_alfak_main|main_neutral) fc_gate=main ;;
    *) echo "refused: ${tag} is not a forecast table of this stage" >&2; return 1 ;;
  esac
  case "${tag}" in *alfak_dev) fc_method=alfak-dev ;; *alfak_main) fc_method=alfak-main ;; *neutral) fc_method=ref_neutral ;; *) fc_method=karst ;; esac
}
# L2D-A4c fix1 (begin; M1: the pieces that come back are the list asked for)
# l2d_a4c_pieces_are PIECES LIST: 0 when the tasks (array index + offset) of all pieces are exactly the numbers of LIST, each once.
l2d_a4c_pieces_are() {
  local offset alist n got want
  got="$(while IFS=$'\t' read -r offset alist n; do l2d_a4c_expand "${alist}" | awk -v o="${offset}" '{ print $1 + o }'; done <<< "$1" | sort -n)"
  want="$(l2d_a4c_expand "$2" | sort -n -u)"
  [[ -n "${want}" && "${got}" == "${want}" ]] || { echo "refused: the array pieces do not hold exactly the tasks of the list asked for ($(printf '%s' "${want}" | grep -c . ) asked, $(printf '%s' "${got}" | grep -c . ) in the pieces)" >&2; return 1; }
}
# L2D-A4c fix1 (end)
