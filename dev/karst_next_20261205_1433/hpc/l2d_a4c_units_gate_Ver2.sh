#!/usr/bin/env bash
# hpc/l2d_a4c_units_gate.sh -- the shell settings and functions of part b of step 2.1 (line L2d, amendment 4, L2D_A4_2.1b): units table, unit array, rows files, unit states. Sourced only; it runs nothing.
# Queue, time limit and monitor come from part a's settings block hpc/l2d_a4c_settings.sh (sourced; nothing else of part a is). Functions marked `copied from` are copies of part a's hpc/l2d_a4c_gate.sh
# (sha256 8f26215f...) and of hpc/l2d_a4_score_gate_Ver2.sh (stage 1's), so that a fix round of part a cannot change this step.
# Gate file, written by the main session only, <study folder>/log/gate_l2d_a4_cpl_units_code.txt:
#   line 1 PASS | line 2 label=<l2d_a4cpl_<date>> | line 3 code_list_sha256=<sha256 of the code list of this step> | line 4 (only for unit states on stage 1's label) states_label=<l2d_a4own_<date>>
# Every submission, job and task checks it and then compares every file of the code list with its sha256.
# L2D-A4c fix1 (begin): Ver2 of hpc/l2d_a4c_units_gate.sh (which stays). Code list v2 and the _Ver2 files; the label patterns of the units, rows and states jobs stand in this file only (audit S4). Gate file,
# protocol file name, record format, ids and counts are unchanged.
# L2D-A4c fix1 (end)

_l2d_a4cu_here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${_l2d_a4cu_here}/l2d_a4c_settings.sh"

# the settings of this step (step 3.1 copies the files and changes this block and R/kn_l2d_a4c_units_settings_Ver2.R)   # L2D-A4c fix1
l2d_a4cu_code_list='results_local/l2d_a4_dev/code_set_a4c_units_v2.txt'   # L2D-A4c fix1
l2d_a4cu_gate_file='log/gate_l2d_a4_cpl_units_code.txt'
l2d_a4cu_job_prefix="${l2d_a4c_job_prefix}_units"
l2d_a4cu_own_label_re='^l2d_a4own_[0-9]{8}$'
l2d_a4cu_label_re='^l2d_a4cpl_[0-9]{8}$'        # L2D-A4c fix1 (audit S4): the label of the units, rows and states jobs, in this one place on the shell side (part a's pattern is not used here)
l2d_a4cu_label_word='l2d_a4cpl_<date>'          # L2D-A4c fix1
l2d_a4cu_units_table='tasks_l2d_a4c_units.tsv'
l2d_a4cu_units_manifest='tasks_l2d_a4c_units_manifest.tsv'
l2d_a4cu_source_table='tasks_l2d_cpl_fc_units.tsv'
l2d_a4cu_source_manifest='tasks_l2d_cpl_fc_manifest.tsv'
l2d_a4cu_common=(R/kn_l2d_a4_units_lib_Ver2.R R/kn_l1e_fc_lib.R R/kn_run2_lib.R R/kn_measures.R R/kn_forecast_measures.R R/kn_e4_lib.R R/kn_e2_lib.R R/kn_split_guard.R R/kn_guard.R R/kn_boot_guard.R)
# the R files of each part, in the order of ka4u_code_files (the code hash)
l2d_a4cu_units_files=(R/kn_l2d_a4c_units_Ver2.R R/kn_l2d_a4c_units_settings_Ver2.R "${l2d_a4cu_common[@]}")   # L2D-A4c fix1
l2d_a4cu_rows_files=(R/kn_l2d_a4c_rows_Ver2.R R/kn_l2d_a4c_units_Ver2.R R/kn_l2d_a4c_units_settings_Ver2.R R/kn_l2d_a4_score_lib_Ver3.R "${l2d_a4cu_common[@]}")   # L2D-A4c fix1
l2d_a4cu_states_files=(R/kn_l2d_a4_unit_states_Ver2.R R/kn_l2d_a4_units_own_Ver2.R R/kn_l2d_a4_score_lib_Ver3.R R/kn_l2d_a4c_units_settings_Ver2.R "${l2d_a4cu_common[@]}")   # L2D-A4c fix1
l2d_a4cu_shell_files=(hpc/l2d_a4c_units_gate_Ver2.sh hpc/l2d_a4c_units_submit_Ver2.sh hpc/l2d_a4c_units_array_task_Ver2.sh hpc/l2d_a4c_units_job_submit_Ver2.sh hpc/l2d_a4c_units_job_Ver2.sh hpc/l2d_a4c_settings.sh hpc/env.sh hpc/study_path.sh)   # L2D-A4c fix1

l2d_a4cu_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }                    # copied from l2d_a4c_sha
l2d_a4cu_sha1() { l2d_a4cu_sha "$1" | awk '{ print $1 }'; }                                                                     # copied from l2d_a4c_sha1
l2d_a4cu_sha_text() { printf '%s' "$1" | l2d_a4cu_sha | awk '{ print $1 }'; }
l2d_a4cu_line() { awk -v n="$2" 'NR == n { print; exit }' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }           # copied from l2d_a4c_line
# copied from l2d_a4c_time_ok, _secs, _mem_ok
l2d_a4cu_time_ok() {
  [[ "$1" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; return 1; }
  (( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} <= l2d_a4c_time_max_secs )) || { echo "refused: time limit $1 is above ${l2d_a4c_time_default}" >&2; return 1; }
}
l2d_a4cu_mem_ok() { case "$1" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${1:-<none>} is not a tier" >&2; return 1 ;; esac; }
# The code hash of the R code of a part, as ka4u_code_hash computes it (copied from l2d_a4s_code_hash).
l2d_a4cu_code_hash() {   # study, files...
  local study="$1" p all; shift
  for p in "$@"; do [[ -f "${study}/${p}" ]] || { echo "refused: code file missing: ${p}" >&2; return 1; }; done
  all="$(for p in "$@"; do l2d_a4cu_sha1 "${study}/${p}"; done)"
  l2d_a4cu_sha_text "${all}"
}
# l2d_a4cu_gate STUDY LABEL: 0 when the gate holds for LABEL (a label of this study, or stage 1's label, which only the unit states take), else `refused: ...` and 1.
l2d_a4cu_gate() {
  local study="$1" label="$2" f cl own=0 want
  if [[ "${label}" =~ ${l2d_a4cu_own_label_re} ]]; then own=1; else
    [[ "${label}" =~ ${l2d_a4cu_label_re} ]] || { echo "refused: the label ${label} is not ${l2d_a4cu_label_word}" >&2; return 1; }   # L2D-A4c fix1
  fi
  f="${study}/${l2d_a4cu_gate_file}"; want=$(( 3 + own ))
  [[ -f "${study}/${l2d_a4cu_code_list}" ]] || { echo "refused: the code list ${l2d_a4cu_code_list} is missing" >&2; return 1; }
  cl="$(l2d_a4cu_sha1 "${study}/${l2d_a4cu_code_list}")"
  [[ -f "${f}" && "$(awk 'END { print NR }' "${f}")" -ge ${want} ]] || { echo "refused: ${f} is missing or has fewer than ${want} lines" >&2; return 1; }
  [[ "$(l2d_a4cu_line "${f}" 1)" == "PASS" ]] || { echo "refused: line 1 of ${f} is not PASS" >&2; return 1; }
  if (( own )); then
    local l2; l2="$(l2d_a4cu_line "${f}" 2)"; [[ "${l2#label=}" =~ ${l2d_a4cu_label_re} && "${l2}" == label=* ]] || { echo "refused: line 2 of ${f} is not label=${l2d_a4cu_label_word}" >&2; return 1; }   # L2D-A4c fix1
    [[ "$(l2d_a4cu_line "${f}" 4)" == "states_label=${label}" ]] || { echo "refused: line 4 of ${f} is not states_label=${label}" >&2; return 1; }
  else
    [[ "$(l2d_a4cu_line "${f}" 2)" == "label=${label}" ]] || { echo "refused: line 2 of ${f} is not label=${label}" >&2; return 1; }
  fi
  [[ "$(l2d_a4cu_line "${f}" 3)" == "code_list_sha256=${cl}" ]] || { echo "refused: line 3 of ${f} does not name the code list's sha256" >&2; return 1; }
  ( cd "${study}" && l2d_a4cu_sha --status -c "${l2d_a4cu_code_list}" ) || { echo "refused: a file of ${l2d_a4cu_code_list} is missing or differs from the audited sha256" >&2; return 1; }
}
# copied from l2d_a4s_protocol_make (a path is listed once) and l2d_a4c_protocol_check
l2d_a4cu_protocol_make() {
  local study="$1" out="$2" p; shift 2
  [[ ! -e "${out}" ]] || { echo "refused: ${out} exists (a protocol file is never overwritten)" >&2; return 1; }
  for p in "$@"; do ( cd "${study}" && [[ -f "${p}" ]] ) || { echo "refused: the protocol file list names a missing file: ${p}" >&2; return 1; }; done
  ( cd "${study}" && for p in "$@"; do l2d_a4cu_sha "${p}"; done ) | awk '!seen[$2]++' > "${out}.tmp" && mv "${out}.tmp" "${out}"
}
l2d_a4cu_protocol_check() {
  local study="$1" f="$2" want="$3"
  [[ -s "${f}" ]] || { echo "refused: the protocol file ${f} is missing" >&2; return 1; }
  [[ -n "${want}" && "$(l2d_a4cu_sha1 "${f}")" == "${want}" ]] || { echo "refused: ${f} is not the protocol file of this submission" >&2; return 1; }
  ( cd "${study}" && l2d_a4cu_sha --status -c "${f}" ) || { echo "refused: a file named in ${f} is missing or changed" >&2; return 1; }
}
# copied from l2d_a4c_monitor and l2d_a4c_monitor_logged (real sbatch, the settings of part a)
l2d_a4cu_monitor_logged() {   # monitor_script job jobs_log slog label : 3 when the monitor was not submitted
  local m now_s; now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
  if ! m=$(sbatch --parsable --qos="${l2d_a4c_monitor_qos}" --time="${l2d_a4c_monitor_time}" --export="${l2d_a4c_monitor_export}" "$1" "$2" "${l2d_a4c_monitor_add}") || [[ -z "${m}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\tof %s\t%s\n' "${now_s}" "$2" "$5" | tee -a "$3" >> "$4"
    echo "!!!! WARNING: the add-hours monitor of job $2 was NOT submitted; nothing more is submitted. Submit it by hand:" >&2
    echo "  sbatch --qos=${l2d_a4c_monitor_qos} --time=${l2d_a4c_monitor_time} --export=${l2d_a4c_monitor_export} $1 $2 ${l2d_a4c_monitor_add}" >&2
    return 3
  fi
  printf '%s\t%s\tmonitor\tof %s\ttime %s\t%s\n' "${m}" "${now_s}" "$2" "${l2d_a4c_monitor_time}" "$5" | tee -a "$3" >> "$4"
}
l2d_a4cu_expand() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }   # copied from l2d_a4c_expand
# copied from l2d_a4s_same_folder: the script Slurm was given must lie in this study folder.
l2d_a4cu_same_folder() {   # study
  local cmd="" try
  [[ -n "${SLURM_JOB_ID:-}" ]] || return 0
  for try in $(seq 1 "${KN_SCONTROL_TRIES:-5}"); do
    cmd="$(scontrol show job "${SLURM_JOB_ID}" 2>/dev/null | tr ' ' '\n' | sed -n 's/^Command=//p' | head -1)" || true
    [[ "${cmd}" == /* && -f "${cmd}" ]] && break
    [[ "${try}" -lt "${KN_SCONTROL_TRIES:-5}" ]] && sleep "${KN_SCONTROL_PAUSE:-10}"
  done
  [[ "${cmd}" == /* && -f "${cmd}" ]] || { echo "refused: the script this job was submitted from cannot be read from Slurm (Command=${cmd:-none})" >&2; return 1; }
  [[ "$(cd "$(dirname "${cmd}")/.." && pwd -P)" == "$(cd "$1" && pwd -P)" ]] || { echo "refused: the submitted script lies outside this study folder (${cmd})" >&2; return 1; }
}
# The split-guard check of the R files of a part, in the image (on a compute node; needs kn_rscript, from KN_DIR). It must scan every file it is given except those the check itself skips.
l2d_a4cu_split_check() {   # R files...
  local skip_list p n_skip=0 n_expected out st=0 scanned
  skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
  [[ -n "${skip_list}" ]] || { echo "refused: cannot read .KSG_CHECK_SKIP from R/kn_split_guard_check.R" >&2; return 1; }
  for p in "$@"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done
  n_expected=$(( $# - n_skip ))
  out="$(kn_rscript R/kn_split_guard_check.R "$@" 2>&1)" || st=$?
  scanned="$(echo "${out}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
  echo "split-guard check: exit ${st}, scanned ${scanned:-?} R file(s), ${n_expected} must be scanned"; echo "${out}"
  [[ ${st} -eq 0 && "${scanned:-0}" -ge ${n_expected} && ${n_expected} -ge 1 ]] || { echo "refused: the split-guard check failed or scanned too few files" >&2; return 1; }
}
