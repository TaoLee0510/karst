#!/usr/bin/env bash
# L2D-A4s fix1: Ver2 of hpc/l2d_a4_score_gate.sh (unchanged on disk): the code list v2, the second versions of the files, and the gate asks that the code list names every file of the steps. Changed lines are marked `L2D-A4s fix1`.
# l2d_a4_score_gate_Ver2.sh -- functions shared by hpc/l2d_a4_units_*_Ver2.sh and hpc/l2d_a4_score_job*_Ver2.sh (line L2d, amendment 4, step 1.2 part b; PLAN_L2d_AMENDMENT_4_r4.md, sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5).
# A new file (the patterns are those of stage 6's and of part a's gate file; neither is sourced). Sourced only; it runs nothing by itself: the label rule, the time limit, the gate, the code list, the protocol files.
#
# Gate, written by the main session only: log/gate_l2d_a4_score_code.txt, three lines `PASS`, `label=<LABEL>`, `code_list_sha256=<sha256 of the code list>`. Needed by every submission and task.
# Step 2.1 adds its own label pattern in its copy (l2d_a4s_label_re).

l2d_a4s_label_re='^l2d_a4own_[0-9]{8}$'
l2d_a4s_code_list="results_local/l2d_a4_dev/code_set_a4_score_v2.txt"   # L2D-A4s fix1
l2d_a4s_gate_name="log/gate_l2d_a4_score_code.txt"

l2d_a4s_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
l2d_a4s_sha1() { l2d_a4s_sha "$1" | awk '{ print $1 }'; }
l2d_a4s_line() { awk -v n="$2" 'NR == n { print; exit }' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }
l2d_a4s_label_ok() { [[ "$1" =~ ${l2d_a4s_label_re} ]]; }
# at most 04:00:00 (amendment 8.4)
l2d_a4s_time_ok() {
  [[ "$1" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; return 1; }
  (( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} <= 14400 )) || { echo "refused: time limit $1 is above 04:00:00" >&2; return 1; }
}
# l2d_a4s_gate STUDY LABEL: 0 when the gate holds and every file of the code list has its listed sha256.
l2d_a4s_gate() {
  local study="$1" label="$2" g
  l2d_a4s_label_ok "${label}" || { echo "refused: the label ${label} is not l2d_a4own_<date>" >&2; return 1; }
  g="${study}/${l2d_a4s_gate_name}"
  [[ -f "${g}" && "$(awk 'END { print NR }' "${g}")" -ge 3 ]] || { echo "refused: the gate ${g} is missing or has fewer than three lines" >&2; return 1; }
  [[ "$(l2d_a4s_line "${g}" 1)" == "PASS" ]] || { echo "refused: line 1 of ${g} is not PASS" >&2; return 1; }
  [[ "$(l2d_a4s_line "${g}" 2)" == "label=${label}" ]] || { echo "refused: line 2 of ${g} is not label=${label}" >&2; return 1; }
  [[ -f "${study}/${l2d_a4s_code_list}" ]] || { echo "refused: the code list ${l2d_a4s_code_list} is missing" >&2; return 1; }
  [[ "$(l2d_a4s_line "${g}" 3)" == "code_list_sha256=$(l2d_a4s_sha1 "${study}/${l2d_a4s_code_list}")" ]] || { echo "refused: line 3 of ${g} does not name the code list's sha256" >&2; return 1; }
  ( cd "${study}" && l2d_a4s_sha --status -c "${l2d_a4s_code_list}" ) || { echo "refused: a file of ${l2d_a4s_code_list} is missing or differs from the audited sha256" >&2; return 1; }
  # L2D-A4s fix1 (begin): a shorter code list must not pass: every file of the steps is named in it
  local f
  for f in "${l2d_a4s_units_files[@]}" "${l2d_a4s_score_files[@]}" "${l2d_a4s_shell_files[@]}"; do
    awk -v p="${f}" '$2 == p { found = 1 } END { exit !found }' "${study}/${l2d_a4s_code_list}" || { echo "refused: ${l2d_a4s_code_list} does not name ${f}" >&2; return 1; }
  done
  # L2D-A4s fix1 (end)
}
# The paths of the code list (relative to the study).
l2d_a4s_list_paths() { awk '{ print $2 }' "$1/${l2d_a4s_code_list}"; }
# The code hash of the R code of a step, as ka4u_code_hash computes it: sha256 of the files' sha256 values joined by newlines, in the order of ka4u_code_files.
l2d_a4s_common=(R/kn_l2d_a4_units_lib_Ver2.R R/kn_l1e_fc_lib.R R/kn_run2_lib.R R/kn_measures.R R/kn_forecast_measures.R R/kn_e4_lib.R R/kn_e2_lib.R R/kn_split_guard.R R/kn_guard.R R/kn_boot_guard.R)
l2d_a4s_units_files=(R/kn_l2d_a4_units_own_Ver2.R "${l2d_a4s_common[@]}")                                                                      # L2D-A4s fix1
l2d_a4s_score_files=(R/kn_l2d_a4_score_Ver2.R R/kn_l2d_a4_score_lib_Ver2.R R/kn_l2d_a4_units_own_Ver2.R "${l2d_a4s_common[@]}")                 # L2D-A4s fix1
l2d_a4s_shell_files=(hpc/l2d_a4_score_gate_Ver2.sh hpc/l2d_a4_units_submit_Ver2.sh hpc/l2d_a4_units_array_task_Ver2.sh hpc/l2d_a4_score_job_submit_Ver2.sh hpc/l2d_a4_score_job_Ver2.sh
                     hpc/env.sh hpc/study_path.sh hpc/qos_xlarge_v2/sbatch scripts/kn_static_check.sh R/kn_split_guard_check.R)                    # L2D-A4s fix1
l2d_a4s_code_hash() {   # study, files...
  local study="$1" p all; shift
  for p in "$@"; do [[ -f "${study}/${p}" ]] || { echo "refused: code file missing: ${p}" >&2; return 1; }; done
  all="$(for p in "$@"; do l2d_a4s_sha1 "${study}/${p}"; done)"
  printf '%s' "${all}" | l2d_a4s_sha | awk '{ print $1 }'
}
# l2d_a4s_protocol_make STUDY OUTFILE PATH...: one line `<sha256>  <path>` per file; a path is listed once; refuses to overwrite and a missing file.
l2d_a4s_protocol_make() {
  local study="$1" out="$2" p; shift 2
  [[ ! -e "${out}" ]] || { echo "refused: ${out} exists (a protocol file is never overwritten)" >&2; return 1; }
  for p in "$@"; do ( cd "${study}" && [[ -f "${p}" ]] ) || { echo "refused: the protocol file list names a missing file: ${p}" >&2; return 1; }; done
  ( cd "${study}" && for p in "$@"; do l2d_a4s_sha "${p}"; done ) | awk '!seen[$2]++' > "${out}.tmp" && mv "${out}.tmp" "${out}"
}
# l2d_a4s_protocol_check STUDY FILE EXPECTED_SHA
l2d_a4s_protocol_check() {
  local study="$1" f="$2" want="$3"
  [[ -s "${f}" ]] || { echo "refused: the protocol file ${f} is missing" >&2; return 1; }
  [[ -n "${want}" && "$(l2d_a4s_sha1 "${f}")" == "${want}" ]] || { echo "refused: ${f} is not the protocol file of this submission" >&2; return 1; }
  ( cd "${study}" && l2d_a4s_sha --status -c "${f}" ) || { echo "refused: a file named in ${f} is missing or changed" >&2; return 1; }
}
# The add-hours monitor of one job through the sbatch wrapper (qos small, 3 days); prints the monitor's job id.
l2d_a4s_monitor() { "$1" --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "$2" "$3" 3; }
# The job id of the script Slurm was given must lie in this study folder (stage 6's check).
l2d_a4s_same_folder() {   # study
  local cmd="" try
  [[ -n "${SLURM_JOB_ID:-}" ]] || return 0
  for try in $(seq 1 "${KN_SCONTROL_TRIES:-5}"); do
    cmd="$(scontrol show job "${SLURM_JOB_ID}" 2>/dev/null | tr ' ' '\n' | sed -n 's/^Command=//p' | head -1)" || true
    [[ "${cmd}" == /* && -f "${cmd}" ]] && break
    [[ "${try}" -lt "${KN_SCONTROL_TRIES:-5}" ]] && sleep "${KN_SCONTROL_PAUSE:-10}"
  done
  [[ "${cmd}" == /* && -f "${cmd}" ]] || { echo "refused: the script this job was submitted from cannot be read from Slurm (Command=${cmd:-none})" >&2; return 1; }
  [[ "$(cd "$(dirname "${cmd}")/.." && pwd -P)" == "$(cd "$1" && pwd -P)" ]] || { echo "refused: ${cmd} was submitted from $1, which is another study folder" >&2; return 1; }
}
