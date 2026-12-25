#!/usr/bin/env bash
# l2d_s6_submit_Ver4.sh, step 6.12fix (L2D_6.4, 2026-12-20): Ver4 of l2d_s6_submit_Ver3.sh (unchanged); the names of the R scripts of defects 1 and 2 (kn_l2d_s6_export_Ver3.R, kn_l2d_s6_fc_units_Ver3.R, kn_l2d_s6_fc_score_Ver3.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D-S6 fix3`. L2D-S6 fix3
# Ver3 of l2d_s6_submit_Ver2.sh (sha256 c1b800d7b823a9130c389a5b1d6d11ac52fc88aaa40326f148f2dca6239c75c4), step 6.6b (L2D_6.6b, 2026-12-20): the build constant of G1 filled in with the 64 digits of build_sha256 of lib_l2d_form3 (c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938, from results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv, sha256 9d282e8ec3f4b8f204386c62ae620784ef97ea91f0202a2da71a9976224c4a4b, job 25565512); every reference to another stage-6 file names that file's latest version; no other change.   # L2D-S6 build constant filled   # L2D-S6 names
# Ver2 (fix round of L2D_6.3 after audit 6.5, log/L2D_6.5.md; hpc/l2d_s6_submit.sh is unchanged). Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: file names (Ver2 files), S1, S2 (the mark no longer turns two exports into a comment); the Ver2 R files and scripts.
# L2D-S6 change (begin; replaces the header of the original, lines 2-27)
# Submit one stage-6 L2d fit array (stage 6 of line L2d, step 6.3; design/D2d_U3U4_r2.md 12, 13; PLAN_L2d_AMENDMENT_3_r3.md 5.3, 7). A MARKED COPY of hpc/l2d_s4_submit_Ver2.sh (sha256 62fefe274513353190763f8b293f9d242a803bfbec09aefb9719e5419a48acf4,
# the version in force). Every change is marked `L2D-S6 change`. Run on the HPC login node through a login shell; it only submits, the fits run on compute nodes:
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_s6_submit_Ver4.sh TABLE --label l2d_s6_<date> --nodes DIR --array LIST --mem TIER [options]"'   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
#   TABLE        a task table of R/kn_l2d_s6_tasks_Ver3.R tasks: results_hpc/l2d/<label>/tables/tasks_l2d_s6_{check,modes,pilot}.tsv (relative to KN_DIR), with run2_tables_manifest.tsv beside it   # L2D-S6 fix1   # L2D-S6 names
#   --label      l2d_s6_<date>: the one label of stage 6 (the date of the first array); fits go to results_hpc/l2d/<label>/fits/karst/<rate_id>/, never to the stage-2 folder or to stage 3's or stage 4's label
#   --nodes      stage 2's node folder (truth objects' node files; KN_RUN2_NODES), read only
#   --array      task numbers of the table (not Slurm indices), e.g. 1-90 or 1-30,61-90; no % throttle
#   --mem        memory tier, one of 4G .. 1000G; a rerun after an out-of-memory goes on Tao's ladder 128G, 256G, 512G, 1000G (hpc/env.sh KN_TIERS)
#   --time       HH:MM:SS at most 12:00:00 (default 12:00:00)
#   --constraint a Slurm feature (the kind of node an identity task needs: note 4.1, item 7), passed to sbatch --constraint
#   --final      only at 1000G: a killed task records a failed row (below 1000G nothing is recorded as failed)
#   --supersede  REFUSED in stage 6 (a label is never overwritten)
#   --after JOBID  the array starts after JOBID ended with exit 0 (sbatch --dependency=afterok)
#   --estimate TEXT  the line of the estimate (tasks, memory, wall time, CPU hours, how it was made); it is appended to log/L2D_hpc_estimates.md before sbatch
#   --dry-run    everything except sbatch
# The gate of stage 6 is checked before the code hash: the build constant of lib_l2d_form3 for every table, log/gate_l2d_s6_checks.txt (PASS, the build, the label) for tasks_l2d_s6_pilot.tsv.
# Per task: qos xxlarge, one CPU, one fit; one add-hours monitor (qos small, 3 days) per array. Job name kn2_l2d_s6_fit_<check|modes|pilot>. The table against its manifest, the array's code hash (R/kn_run2_code_hash.R, under the study library's
# R_LIBS), both static checks (kn_static_check.sh and the split-guard check, which must have scanned every file named), the task numbers against the table, the cut into arrays below 100,000 indices and 4,000 characters. The submission log is
# log/L2d_s6/submissions/<time>__<tag>.txt; log/L2d_s6/jobs.tsv holds one line per array and monitor. Nothing is submitted by this file's author: step 6.6 and the following steps (RED) run it after the audit.
# L2D-S6 change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-S6 change (begin; the gate check and the gate-only mode; replaces the stage-4 gate block)
# The gate check of stage 6 (design/D2d_U3U4_r2.md 12 and 15.3; stage-4 note 3.1): the same text in hpc/l2d_s6_submit_Ver4.sh, hpc/l2d_s6_array_task_Ver4.sh, hpc/l2d_s6_job_Ver4.sh and hpc/l2d_s6_job_submit_Ver4.sh (the audit compares the texts).   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
#   l2d_s6_gate_check STUDY_FOLDER LABEL TABLE_FILE_NAME   returns 0 when the gate holds, else prints `refused: ...` to stderr and returns 1.
# The kind of the table is its file name (tasks_l2d_s6_check.tsv, tasks_l2d_s6_modes.tsv, tasks_l2d_s6_pilot.tsv, tasks_l2d_s6_export.tsv, and for the forecast copies tasks_l2d_s6_fc_xb.tsv); the table is never read.
# The gate files are always <study folder>/log/...; no environment variable names another file. <B> is computed here from the four files of the library at every call (never taken from the caller): the sha256 of the four
# lines `<sha256>  <path>` sorted by path in the C locale. Every kind: <B> equals the constant of G1. Kinds pilot, export and fc_xb: log/gate_l2d_s6_checks.txt has at least three lines, line 1 (trimmed) is PASS, line 2 is
# build_sha256=<B>, line 3 is label=<LABEL>. Kind fc_xb in addition: log/gate_l2d_s6_xb.txt with the same three lines.
l2d_s6_build_const="c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938"   # L2D-S6 build constant (G1): the full 64-digit build hash of lib_l2d_form3 (build_sha256 of its L2D_BUILD.tsv, pasted by the main session)   # L2D-S6 build constant filled
l2d_s6_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
l2d_s6_line() { awk -v n="$2" 'NR == n { print; exit }' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }
l2d_s6_gate_file() {   # file build label
  [[ -f "$1" && "$(awk 'END { print NR }' "$1")" -ge 3 ]] || { echo "refused: $1 is missing or has fewer than three lines" >&2; return 1; }
  [[ "$(l2d_s6_line "$1" 1)" == "PASS" ]] || { echo "refused: line 1 of $1 is not PASS" >&2; return 1; }
  [[ "$(l2d_s6_line "$1" 2)" == "build_sha256=$2" ]] || { echo "refused: line 2 of $1 does not name build $2" >&2; return 1; }
  [[ "$(l2d_s6_line "$1" 3)" == "label=$3" ]] || { echo "refused: line 3 of $1 is not label=$3" >&2; return 1; }
  return 0
}
l2d_s6_gate_check() {
  local study="$1" label="$2" table="$3" lib kind b f
  [[ "${label}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${label} is not l2d_s6_<date>" >&2; return 1; }
  case "${table}" in
    tasks_l2d_s6_check.tsv) kind=check ;; tasks_l2d_s6_modes.tsv) kind=modes ;; tasks_l2d_s6_pilot.tsv) kind=pilot ;; tasks_l2d_s6_export.tsv) kind=export ;; tasks_l2d_s6_fc_xb.tsv) kind=fc_xb ;;
    *) echo "refused: the table ${table} is not one of tasks_l2d_s6_check.tsv, tasks_l2d_s6_modes.tsv, tasks_l2d_s6_pilot.tsv, tasks_l2d_s6_export.tsv, tasks_l2d_s6_fc_xb.tsv" >&2; return 1 ;;
  esac
  lib="${study}/lib_l2d_form3/karst"
  for f in DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so; do [[ -f "${lib}/${f}" ]] || { echo "refused: the library file ${lib}/${f} is missing" >&2; return 1; }; done
  b="$(cd "${lib}" && l2d_s6_sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | l2d_s6_sha | awk '{ print $1 }')"
  [[ "${#l2d_s6_build_const}" -eq 64 && "${b}" == "${l2d_s6_build_const}" ]] || { echo "refused: the build hash of lib_l2d_form3 (${b}) is not the constant of G1 (or the constant is not filled in)" >&2; return 1; }
  if [[ "${kind}" == pilot || "${kind}" == export || "${kind}" == fc_xb ]]; then l2d_s6_gate_file "${study}/log/gate_l2d_s6_checks.txt" "${b}" "${label}" || return 1; fi
  if [[ "${kind}" == fc_xb ]]; then l2d_s6_gate_file "${study}/log/gate_l2d_s6_xb.txt" "${b}" "${label}" || return 1; fi
  return 0
}

# The gate-only mode: the test runs only the gate function and exits with its status, before hpc/env.sh is sourced. It can only make this script stop earlier; under Slurm it is refused.
if [[ -n "${KN_L2D_S6_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_S6_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_S6_GATE_ONLY}" == 1 ]]; then
    go_label=""; for ((go_i = 1; go_i < $#; go_i++)); do [[ "${!go_i}" == "--label" ]] && { go_j=$((go_i + 1)); go_label="${!go_j}"; }; done
    l2d_s6_gate_check "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" "${go_label}" "$(basename "${1:-none}")"; exit $?
  fi
fi
# L2D-S6 change (end)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_s6_submit_Ver4.sh TABLE --label l2d_s6_<date> --nodes DIR --array LIST --mem TIER [--time HH:MM:SS] [--constraint FEATURE] [--final] [--after JOBID] [--estimate TEXT] [--dry-run]"   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
table="${1:?${usage}}"; shift
label=""; nodes=""; array_list=""; mem=""; tl="12:00:00"; constraint=""; final=""; supersede=""; after=""; estimate=""; dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --nodes) nodes="${2:?}"; shift 2 ;; --array) array_list="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;;
    --constraint) constraint="${2:?}"; shift 2 ;; --final) final=1; shift ;; --supersede|--force) echo "refused: ${1} is not an option of stage 6 (a label is never overwritten; design/D2d_U3U4_r2.md 12)" >&2; exit 1 ;; --after) after="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;;   # L2D-S6 change
    --dry-run) dry=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${label}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label must be l2d_s6_<date> (${usage})" >&2; exit 1; }   # L2D-S6 change
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-6 label is never overwritten)" >&2; exit 1; }   # L2D-S6 change
[[ -n "${nodes}" && -n "${array_list}" && -n "${mem}" ]] || { echo "refused: --nodes, --array and --mem are required (${usage})" >&2; exit 1; }
[[ "${array_list}" != *%* ]] || { echo "refused: a % throttle in --array (no throttle)" >&2; exit 1; }
[[ "${array_list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --array must be a list of task numbers like 1-30,61-90" >&2; exit 1; }
re_con='^[A-Za-z0-9_.|&-]*$'
[[ "${constraint}" =~ ${re_con} ]] || { echo "refused: --constraint holds a character outside [A-Za-z0-9_.|&-]" >&2; exit 1; }
[[ -z "${after}" || "${after}" =~ ^[0-9]+$ ]] || { echo "refused: --after needs a job id" >&2; exit 1; }
tiers=(4G 8G 16G 32G 64G 128G 256G 512G 1000G); ok_tier=0; for t in "${tiers[@]}"; do [[ "${t}" == "${mem}" ]] && ok_tier=1; done
[[ ${ok_tier} == 1 ]] || { echo "refused: --mem ${mem} is not a tier (${tiers[*]})" >&2; exit 1; }
[[ -z "${final}" || "${mem}" == 1000G ]] || { echo "refused: --final only at the top tier 1000G" >&2; exit 1; }
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} ))
(( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
n_tasks="$(expand_list "${array_list}" | sort -u | wc -l | tr -d ' ')"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
case "${table}" in "results_hpc/l2d/${label}/tables/tasks_l2d_s6_"*.tsv) ;; *) echo "refused: the table must be results_hpc/l2d/${label}/tables/tasks_l2d_s6_<check|modes|pilot>.tsv (relative to KN_DIR)" >&2; exit 1 ;; esac   # L2D-S6 change
tag="$(basename "${table}" .tsv)"; tag="${tag#tasks_l2d_s6_}"; [[ "${tag}" =~ ^(check|modes|pilot)$ ]] || { echo "refused: the table's tag ${tag} is not check, modes or pilot" >&2; exit 1; }   # L2D-S6 change
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
[[ -d "${KN_DIR}/lib_l2d_form3/karst" ]] || { echo "refused: lib_l2d_form3 is not built (hpc/l2d_s6_build_Ver2.sh)" >&2; exit 1; }   # L2D-S6 change   # L2D-S6 fix1
[[ -d "${nodes}" ]] || { echo "refused: the node folder ${nodes} is not a folder" >&2; exit 1; }
nodes_abs="$(cd "${nodes}" && pwd -P)"
# ---- the table against its manifest ----
manifest="$(dirname "${table}")/run2_tables_manifest.tsv"; [[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest}" >&2; exit 1; }
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" && "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} is not the manifest's (${mf_sha:-none}; ${manifest})" >&2; exit 1; }
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_s6"; mkdir -p "${logd}/submissions" "${logd}/slurm" "results_hpc/l2d/${label}"   # L2D-S6 change
slog="${logd}/submissions/${stamp}__${tag}.txt"
{ echo "# l2d_s6_submit ${stamp}: table ${table}, label ${label}, array ${array_list}, memory ${mem}, time ${tl}, constraint ${constraint:-none}, nodes ${nodes_abs}"; echo "# table sha256 ${table_sha} = manifest ${manifest}"; } > "${slog}"   # L2D-S6 change
# L2D-S6 change (begin; the gate check before the code hash)
# the gate of stage 6, before anything is computed: the library constant for every table, the checks gate for the pilot table; a refusal ends the submission
l2d_s6_gate_check "${KN_DIR}" "${label}" "$(basename "${table}")" || { echo "refused: the gate of stage 6 does not hold (design/D2d_U3U4_r2.md 12; stage-4 note 3.1)" >&2; exit 1; }
# L2D-S6 change (end)
# ---- code hash (under the study library, as the tasks) ----
export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_form3" APPTAINERENV_KN_RUN2_KIND="fit" APPTAINERENV_KN_RUN2_METHOD="karst"   # L2D-S6 change (S2: the mark stands after the last assignment)
errf="${logd}/submissions/${stamp}__stderr.tmp"
st_h=0; hash_out="$(kn_rscript R/kn_run2_code_hash.R fit karst R/kn_l2d_s6_plugins_Ver2.R 2> "${errf}")" || st_h=$?   # L2D-S6 fix1
{ echo "## code hash (R_LIBS=${KN_DIR}/lib_l2d_form3); stdout:"; echo "${hash_out}"; echo "## its stderr:"; cat "${errf}"; } >> "${slog}"   # L2D-S6 change (S1)
[[ ${st_h} -eq 0 ]] || { echo "refused: could not compute the code hash (exit ${st_h}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; }
code_hash="$(echo "${hash_out}" | head -1)"; [[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: the first line of the code hash output is not a sha256: ${code_hash}" >&2; rm -f "${errf}"; exit 1; }
bad_line="$(echo "${hash_out}" | tail -n +2 | grep -Ev '^((runner|method) [0-9a-f]{64}|library ([0-9a-f]{64}|none|[^ ]+)|code_file [^ ]+)$' | head -1 || true)"
[[ -z "${bad_line}" ]] || { echo "refused: an unexpected line in the code hash output: ${bad_line}" >&2; rm -f "${errf}"; exit 1; }
code_files=(); while read -r t f; do [[ "${t}" == code_file ]] && code_files+=("${f}"); done <<< "${hash_out}"
# ---- both static checks on the runner's files, the plug-in, its code files and the L2d files ----
# L2D-S6 change (begin; the own list of the static checks names the stage-6 files)
own=(R/kn_run2_lib.R R/kn_run2_task.R R/kn_run2_code_hash.R R/kn_run2_arrays.R R/kn_measures.R R/kn_l2d_s6_plugins_Ver2.R R/kn_l2d_s6_checks_Ver2.R R/kn_l2d_s6_tasks_Ver3.R R/kn_l2d_s6_score_Ver2.R R/kn_l2d_s6_export_Ver3.R   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
     hpc/l2d_s6_array_task_Ver4.sh hpc/l2d_s6_submit_Ver4.sh hpc/l2d_s6_job_Ver4.sh hpc/l2d_s6_job_submit_Ver4.sh)   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
# L2D-S6 change (end)
paths=("${own[@]}"); paths+=(${code_files[@]+"${code_files[@]}"}); mapfile -t paths < <(printf '%s\n' "${paths[@]}" | awk '!seen[$0]++')
r_paths=(); for p in "${paths[@]}"; do [[ "${p}" == *.R && -f "${p}" ]] && r_paths+=("${p}"); done
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done; n_expected=$(( ${#r_paths[@]} - n_skip ))
st1=0; out1="$(bash scripts/kn_static_check.sh "${paths[@]}" 2>&1)" || st1=$?
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh ${paths[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; echo "${out2}"; echo "exit ${st2}"; echo "## scanned ${scanned:-?} R file(s); ${n_expected} must be scanned"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; cat "${slog}" >&2; rm -f "${errf}"; exit 1; fi
# ---- the tasks against the table, and the pieces ----
st_p=0; pieces="$(kn_rscript R/kn_run2_arrays.R "${array_list}" "${table}" fit karst 2> "${errf}")" || st_p=$?
{ echo "## array pieces: stderr of R/kn_run2_arrays.R:"; cat "${errf}"; } >> "${slog}"
[[ ${st_p} -eq 0 ]] || { echo "refused: the tasks do not fit the table or could not be cut (exit ${st_p}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; }
rm -f "${errf}"; [[ -n "${pieces}" ]] || { echo "refused: no array piece" >&2; exit 1; }
sum_n=0
while IFS= read -r line; do
  [[ "${line}" =~ ^([0-9]+)$'\t'([0-9][0-9,-]*)$'\t'([0-9]+)$ ]] || { echo "refused: a piece line is not <offset> TAB <list> TAB <count>: ${line}" >&2; exit 1; }
  pl="${BASH_REMATCH[2]}"; pn="${BASH_REMATCH[3]}"
  (( ${#pl} <= 4000 )) || { echo "refused: a piece's --array list is longer than 4,000 characters" >&2; exit 1; }
  [[ "$(expand_list "${pl}" | wc -l | tr -d ' ')" == "${pn}" ]] || { echo "refused: a piece's count does not match its list: ${line}" >&2; exit 1; }
  (( $(expand_list "${pl}" | sort -n | tail -1) <= 99999 )) || { echo "refused: a piece has an index above 99,999: ${line}" >&2; exit 1; }
  sum_n=$(( sum_n + pn ))
done <<< "${pieces}"
(( sum_n == n_tasks )) || { echo "refused: the pieces hold ${sum_n} tasks, not ${n_tasks}" >&2; exit 1; }
cpu_est="at most $(( n_tasks * secs / 3600 )) (tasks x time limit)"
line="- ${stamp} kn2_l2d_s6_fit_${tag}: ${n_tasks} tasks (table $(basename "${table}"), ${array_list}), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"   # L2D-S6 change
{ echo "## estimate: ${line#- }"; echo "## pieces (offset, --array, tasks):"; echo "${pieces}"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_l2d_s6_fit_${tag}"   # L2D-S6 change
con=(); [[ -n "${constraint}" ]] && con=(--constraint="${constraint}")
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
while IFS=$'\t' read -r offset alist n; do
# L2D-S6 change (begin; the sbatch call: KN_SUPERSEDE and KN_L2D_S6_GATE_ONLY exported empty, the stage-6 task script)
  array=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" ${con[@]+"${con[@]}"} ${dep[@]+"${dep[@]}"} \
    --job-name="${name}" --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" \
    --export=ALL,KN_TABLE="${table}",KN_ARRAY_OFFSET="${offset}",KN_MEM_TIER="${mem}",KN_FINAL_MEMORY="${final}",KN_CODE_HASH="${code_hash}",KN_SUPERSEDE=,KN_L2D_S6_GATE_ONLY=,KN_L2D_LABEL="${label}",KN_L2D_NODES="${nodes_abs}" \
    "${KN_DIR}/hpc/l2d_s6_array_task_Ver4.sh")   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
# L2D-S6 change (end)
  now_s="$(date --iso-8601=seconds)"
  printf '%s\t%s\tarray\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tconstraint %s\tcode_hash %s\ttable_sha256 %s\n' "${array}" "${now_s}" "${table}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${constraint:-none}" "${code_hash}" "${table_sha}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
  if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${array}" 3) || [[ -z "${monitor}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\t%s\tof %s\n' "${now_s}" "${table}" "${array}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
    echo "!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted. Submit it by hand:" >&2
    echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${array} 3" >&2
    exit 3
  fi
  printf '%s\t%s\tmonitor\t%s\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${table}" "${array}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
done <<< "${pieces}"
cat "${slog}"
