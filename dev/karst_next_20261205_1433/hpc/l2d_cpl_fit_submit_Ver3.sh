#!/usr/bin/env bash
# L2D_C.12d_fix (begin; the header of Ver3)
# l2d_cpl_fit_submit_Ver3: Ver3 of hpc/l2d_cpl_fit_submit_Ver2.sh (Ver2 is unchanged), the fix of step L2D_C.12d: every reference to a replaced file names its Ver3 (kn_l2d_cpl_fit_tasks_Ver3.R and the four hpc/l2d_cpl_fit_*_Ver3.sh); nothing else is changed.
# Every changed line is marked `L2D_C.12d_fix`; the marks of Ver2 and Ver1 stay.
# L2D_C.12d_fix (end)
# L2D_C.6bfix (begin; the header of Ver2)
# l2d_cpl_fit_submit_Ver2: Ver2 of hpc/l2d_cpl_fit_submit.sh (Ver1 is unchanged), fix round L2D_C.6bfix of audit L2D_C.6b (log/L2D_C.6b.md). Every reference to a replaced file of code C names its Ver2 (kn_l2d_cpl_fit_tasks_Ver3.R, kn_l2d_cpl_score_Ver2.R, kn_l2d_cpl_prefit_Ver2.R and the four hpc/l2d_cpl_fit_*_Ver2.sh). Nothing else is changed.   # L2D_C.12d_fix
# Every changed line is marked `L2D_C.6bfix`; the marks of Ver1 stay.
# L2D_C.6bfix (end)
# L2D-CPL change (begin; replaces the header of the original, lines 2-27)
# l2d_cpl_fit_submit_Ver3.sh, step C.5 (L2D_C.5, 2026-12-20): submit one stage-C L2d fit array (design/D2d_COUPLING_r2.md 15.3, 15.7; PLAN_L2d_AMENDMENT_3_r3.md 8.5, 13). A MARKED COPY of hpc/l2d_s6_submit_Ver4.sh (sha256 b9be1c5cd769760badb79b46433d4766da5629be3f01669f08fa1dfca10e1348,   # L2D_C.6bfix   # L2D_C.12d_fix
# the version in force of code_set_s6_v5.txt). Every change is marked `L2D-CPL change` (one line, or a block between `L2D-CPL change (begin)` and `L2D-CPL change (end)`); every other line is stage 6's. Run on the HPC login node through a login shell; it only submits, the fits run on compute nodes:
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_cpl_fit_submit_Ver3.sh TABLE --label l2d_cpl_<date> --nodes DIR --array LIST --mem TIER --estimate TEXT [options]"'   # L2D_C.6bfix   # L2D_C.12d_fix
#   TABLE        a task table of R/kn_l2d_cpl_fit_tasks_Ver3.R: results_hpc/l2d/<label>/tables/tasks_l2d_cpl_{first,modes,main}.tsv, or the cross-check's results_hpc/l2d/<label>/xw/tables/tasks_l2d_cpl_xw.tsv (relative to KN_DIR), with run2_tables_manifest.tsv beside it   # L2D_C.6bfix   # L2D_C.12d_fix
#   --label      l2d_cpl_<date>: the one label of stage C; fits go to results_hpc/l2d/<label>/fits/karst/<rate_id>/ (the cross-check: results_hpc/l2d/<label>/xw/fits/karst/<rate_id>/), never to the stage-2 folder or to another stage's label
#   --nodes      the folder of the node files (read only; KN_RUN2_NODES): results_hpc/l2d/<label>/truths/truth for the tables of the new data sets (made by `kn_l2d_cpl_fit_tasks_Ver3.R link`), stage 2's node folder for the cross-check   # L2D_C.6bfix   # L2D_C.12d_fix
#   --array      task numbers of the table (not Slurm indices), e.g. 1-90 or 1-30,61-90; no % throttle
#   --mem        memory tier, one of 4G .. 1000G; a rerun after an out-of-memory goes on Tao's ladder 128G, 256G, 512G, 1000G (hpc/env.sh KN_TIERS)
#   --time       HH:MM:SS at most 12:00:00 (default 12:00:00)
#   --constraint a Slurm feature, passed to sbatch --constraint
#   --final      only at 1000G: a killed task records a failed row (below 1000G nothing is recorded as failed)
#   --supersede  REFUSED in stage C (a label is never overwritten)
#   --after JOBID  the array starts after JOBID ended with exit 0 (sbatch --dependency=afterok)
#   --estimate TEXT  the line of the estimate (tasks, memory, wall time, CPU hours, how it was made); it is appended to log/L2D_hpc_estimates.md before sbatch
#   --dry-run    everything except sbatch
# The gate of stage C is checked before the code hash: the build constant of lib_l2d_form3 and log/gate_l2d_s6_checks.txt for every table (r3 8.5); for tasks_l2d_cpl_main.tsv also log/gate_l2d_cpl_fits.txt and log/gate_l2d_cpl_u4modes.txt.
# Per task: qos xxlarge, one CPU, one fit; one add-hours monitor (qos small, 3 days) per array. Job name kn2_l2d_cpl_fit_<first|modes|main|xw>. The table against its manifest, the array's code hash (R/kn_run2_code_hash.R, under the study library's
# R_LIBS; the plug-in is the one of stage 6, unchanged), both static checks (kn_static_check.sh and the split-guard check, which must have scanned every file named), the task numbers against the table, the cut into arrays below 100,000 indices and 4,000
# characters. The submission log is log/L2d_cpl/submissions/<time>__<tag>.txt; log/L2d_cpl/jobs.tsv holds one line per array and monitor. Nothing is submitted by this file's author: step C.12 (RED) runs it after the audit C.6 and the gates.
# L2D-CPL change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-CPL change (begin; the gate check of stage C and its gate-only mode; replaces the stage-6 gate block)
# The gate check of stage C (design/D2d_COUPLING_r2.md 15.3; PLAN_L2d_AMENDMENT_3_r3.md 8.5; stage-4 note 3.1): the same text in hpc/l2d_cpl_fit_submit_Ver3.sh, hpc/l2d_cpl_fit_array_task_Ver3.sh, hpc/l2d_cpl_fit_job_Ver3.sh and hpc/l2d_cpl_fit_job_submit_Ver3.sh (the audit compares the texts).   # L2D_C.6bfix   # L2D_C.12d_fix
#   l2d_cpl_gate_check STUDY_FOLDER LABEL TABLE_FILE_NAME   returns 0 when the gate holds, else prints `refused: ...` to stderr and returns 1.
# The kind of the table is its file name (tasks_l2d_cpl_first.tsv, tasks_l2d_cpl_modes.tsv, tasks_l2d_cpl_main.tsv, tasks_l2d_cpl_xw.tsv); the table is never read.
# The gate files are always <study folder>/log/...; no environment variable names another file. <B> is computed here from the four files of the library at every call (never taken from the caller): the sha256 of the four
# lines `<sha256>  <path>` sorted by path in the C locale. Every kind: <B> equals the constant of G1, and log/gate_l2d_s6_checks.txt (stage 6's checks, r3 8.5) has at least three lines, line 1 (trimmed) is PASS, line 2 is
# build_sha256=<B>, line 3 is label=l2d_s6_<date> (the label of stage 6). Kind main in addition: log/gate_l2d_cpl_fits.txt (after the realised-coupling gate and the count gate) and log/gate_l2d_cpl_u4modes.txt (after the mode
# check of U4), each with PASS, build_sha256=<B>, label=<LABEL>. The first array and the mode check need the checks file only (r3 8.5); the cross-check needs the checks file only (its data sets are stored).
l2d_cpl_build_const="c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938"   # L2D-CPL build constant (G1): the full 64-digit build hash of lib_l2d_form3 (the one of stage 6, step 6.6b)
l2d_cpl_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
l2d_cpl_line() { awk -v n="$2" 'NR == n { print; exit }' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }
l2d_cpl_gate_file() {   # file build label [re]: with `re` line 3 only has to read label=l2d_s6_<date> (the checks file of stage 6 names stage 6's label)
  [[ -f "$1" && "$(awk 'END { print NR }' "$1")" -ge 3 ]] || { echo "refused: $1 is missing or has fewer than three lines" >&2; return 1; }
  [[ "$(l2d_cpl_line "$1" 1)" == "PASS" ]] || { echo "refused: line 1 of $1 is not PASS" >&2; return 1; }
  [[ "$(l2d_cpl_line "$1" 2)" == "build_sha256=$2" ]] || { echo "refused: line 2 of $1 does not name build $2" >&2; return 1; }
  if [[ "${4:-}" == re ]]; then
    [[ "$(l2d_cpl_line "$1" 3)" =~ ^label=l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: line 3 of $1 is not label=l2d_s6_<date>" >&2; return 1; }
  else
    [[ "$(l2d_cpl_line "$1" 3)" == "label=$3" ]] || { echo "refused: line 3 of $1 is not label=$3" >&2; return 1; }
  fi
  return 0
}
l2d_cpl_gate_check() {
  local study="$1" label="$2" table="$3" lib kind b f
  [[ "${label}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${label} is not l2d_cpl_<date>" >&2; return 1; }
  case "${table}" in
    tasks_l2d_cpl_first.tsv) kind=first ;; tasks_l2d_cpl_modes.tsv) kind=modes ;; tasks_l2d_cpl_main.tsv) kind=main ;; tasks_l2d_cpl_xw.tsv) kind=xw ;;
    *) echo "refused: the table ${table} is not one of tasks_l2d_cpl_first.tsv, tasks_l2d_cpl_modes.tsv, tasks_l2d_cpl_main.tsv, tasks_l2d_cpl_xw.tsv" >&2; return 1 ;;
  esac
  lib="${study}/lib_l2d_form3/karst"
  for f in DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so; do [[ -f "${lib}/${f}" ]] || { echo "refused: the library file ${lib}/${f} is missing" >&2; return 1; }; done
  b="$(cd "${lib}" && l2d_cpl_sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | l2d_cpl_sha | awk '{ print $1 }')"
  [[ "${#l2d_cpl_build_const}" -eq 64 && "${b}" == "${l2d_cpl_build_const}" ]] || { echo "refused: the build hash of lib_l2d_form3 (${b}) is not the constant of G1 (or the constant is not filled in)" >&2; return 1; }
  l2d_cpl_gate_file "${study}/log/gate_l2d_s6_checks.txt" "${b}" "" re || return 1
  if [[ "${kind}" == main ]]; then
    l2d_cpl_gate_file "${study}/log/gate_l2d_cpl_fits.txt" "${b}" "${label}" || return 1
    l2d_cpl_gate_file "${study}/log/gate_l2d_cpl_u4modes.txt" "${b}" "${label}" || return 1
  fi
  return 0
}

# The gate-only mode: the test runs only the gate function and exits with its status, before hpc/env.sh is sourced. It can only make this script stop earlier; under Slurm it is refused.
if [[ -n "${KN_L2D_CPL_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_CPL_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_CPL_GATE_ONLY}" == 1 ]]; then
    go_label=""; for ((go_i = 1; go_i < $#; go_i++)); do [[ "${!go_i}" == "--label" ]] && { go_j=$((go_i + 1)); go_label="${!go_j}"; }; done
    l2d_cpl_gate_check "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" "${go_label}" "$(basename "${1:-none}")"; exit $?
  fi
fi
# L2D-CPL change (end)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_cpl_fit_submit_Ver3.sh TABLE --label l2d_cpl_<date> --nodes DIR --array LIST --mem TIER [--time HH:MM:SS] [--constraint FEATURE] [--final] [--after JOBID] [--estimate TEXT] [--dry-run]"   # L2D-CPL change   # L2D_C.6bfix   # L2D_C.12d_fix
table="${1:?${usage}}"; shift
label=""; nodes=""; array_list=""; mem=""; tl="12:00:00"; constraint=""; final=""; supersede=""; after=""; estimate=""; dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --nodes) nodes="${2:?}"; shift 2 ;; --array) array_list="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;;
    --constraint) constraint="${2:?}"; shift 2 ;; --final) final=1; shift ;; --supersede|--force) echo "refused: ${1} is not an option of stage C (a label is never overwritten; design/D2d_COUPLING_r2.md 15.3)" >&2; exit 1 ;; --after) after="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;;   # L2D-CPL change
    --dry-run) dry=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${label}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label must be l2d_cpl_<date> (${usage})" >&2; exit 1; }   # L2D-CPL change
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-C label is never overwritten)" >&2; exit 1; }   # L2D-CPL change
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
# L2D-CPL change (begin; the tables of stage C: three under <label>/tables/, the cross-check's under <label>/xw/tables/)
tag="$(basename "${table}" .tsv)"; tag="${tag#tasks_l2d_cpl_}"; [[ "${tag}" =~ ^(first|modes|main|xw)$ ]] || { echo "refused: the table's tag ${tag} is not first, modes, main or xw" >&2; exit 1; }
if [[ "${tag}" == xw ]]; then want_tab="results_hpc/l2d/${label}/xw/tables/tasks_l2d_cpl_xw.tsv"; else want_tab="results_hpc/l2d/${label}/tables/tasks_l2d_cpl_${tag}.tsv"; fi
[[ "${table}" == "${want_tab}" ]] || { echo "refused: the table must be ${want_tab} (relative to KN_DIR)" >&2; exit 1; }
# L2D-CPL change (end)
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
[[ -d "${KN_DIR}/lib_l2d_form3/karst" ]] || { echo "refused: lib_l2d_form3 is not built (hpc/l2d_s6_build_Ver2.sh)" >&2; exit 1; }   # L2D-CPL change
[[ -d "${nodes}" ]] || { echo "refused: the node folder ${nodes} is not a folder" >&2; exit 1; }
nodes_abs="$(cd "${nodes}" && pwd -P)"
# L2D-CPL change (begin; the node folder of a table of the new data sets is the arrangement made by `kn_l2d_cpl_fit_tasks_Ver3.R link`)   # L2D_C.6bfix   # L2D_C.12d_fix
[[ "${tag}" == xw || "${nodes_abs}" == "$(cd "${KN_DIR}/results_hpc/l2d/${label}/truths/truth" 2>/dev/null && pwd -P)" ]] || { echo "refused: for a table of the new data sets --nodes must be results_hpc/l2d/${label}/truths/truth (made by kn_l2d_cpl_fit_tasks_Ver3.R link)" >&2; exit 1; }   # L2D_C.6bfix   # L2D_C.12d_fix
# L2D-CPL change (end)
# ---- the table against its manifest ----
manifest="$(dirname "${table}")/run2_tables_manifest.tsv"; [[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest}" >&2; exit 1; }
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" && "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} is not the manifest's (${mf_sha:-none}; ${manifest})" >&2; exit 1; }
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_cpl"; mkdir -p "${logd}/submissions" "${logd}/slurm" "results_hpc/l2d/${label}"   # L2D-CPL change
slog="${logd}/submissions/${stamp}__${tag}.txt"
{ echo "# l2d_cpl_fit_submit ${stamp}: table ${table}, label ${label}, array ${array_list}, memory ${mem}, time ${tl}, constraint ${constraint:-none}, nodes ${nodes_abs}"; echo "# table sha256 ${table_sha} = manifest ${manifest}"; } > "${slog}"   # L2D-S6 change   # L2D-CPL change
# L2D-CPL change (begin; the gate check before the code hash)
# the gate of stage C, before anything is computed: the library constant and the checks gate of stage 6 for every table, the two gates of stage C for the main table; a refusal ends the submission
l2d_cpl_gate_check "${KN_DIR}" "${label}" "$(basename "${table}")" || { echo "refused: the gate of stage C does not hold (design/D2d_COUPLING_r2.md 15.3; PLAN_L2d_AMENDMENT_3_r3.md 8.5)" >&2; exit 1; }
# L2D-CPL change (end)
# ---- code hash (under the study library, as the tasks) ----
export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_form3" APPTAINERENV_KN_RUN2_KIND="fit" APPTAINERENV_KN_RUN2_METHOD="karst"   # L2D-CPL change
errf="${logd}/submissions/${stamp}__stderr.tmp"
st_h=0; hash_out="$(kn_rscript R/kn_run2_code_hash.R fit karst R/kn_l2d_s6_plugins_Ver2.R 2> "${errf}")" || st_h=$?   # L2D-CPL change (the plug-in is stage 6's, unchanged)
{ echo "## code hash (R_LIBS=${KN_DIR}/lib_l2d_form3); stdout:"; echo "${hash_out}"; echo "## its stderr:"; cat "${errf}"; } >> "${slog}"   # L2D-S6 change (S1)
[[ ${st_h} -eq 0 ]] || { echo "refused: could not compute the code hash (exit ${st_h}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; }
code_hash="$(echo "${hash_out}" | head -1)"; [[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: the first line of the code hash output is not a sha256: ${code_hash}" >&2; rm -f "${errf}"; exit 1; }
bad_line="$(echo "${hash_out}" | tail -n +2 | grep -Ev '^((runner|method) [0-9a-f]{64}|library ([0-9a-f]{64}|none|[^ ]+)|code_file [^ ]+)$' | head -1 || true)"
[[ -z "${bad_line}" ]] || { echo "refused: an unexpected line in the code hash output: ${bad_line}" >&2; rm -f "${errf}"; exit 1; }
code_files=(); while read -r t f; do [[ "${t}" == code_file ]] && code_files+=("${f}"); done <<< "${hash_out}"
# ---- both static checks on the runner's files, the plug-in, its code files and the L2d files ----
# L2D-CPL change (begin; the own list of the static checks names the stage-C files)
own=(R/kn_run2_lib.R R/kn_run2_task.R R/kn_run2_code_hash.R R/kn_run2_arrays.R R/kn_measures.R R/kn_l2d_s6_plugins_Ver2.R R/kn_l2d_s6_checks_Ver2.R R/kn_l2d_cpl_fit_tasks_Ver3.R R/kn_l2d_cpl_score_Ver2.R R/kn_l2d_cpl_prefit_Ver2.R R/kn_l2d_cpl_lib.R R/kn_l2d_cpl_profile.R   # L2D_C.6bfix   # L2D_C.12d_fix
     hpc/l2d_cpl_fit_array_task_Ver3.sh hpc/l2d_cpl_fit_submit_Ver3.sh hpc/l2d_cpl_fit_job_Ver3.sh hpc/l2d_cpl_fit_job_submit_Ver3.sh)   # L2D_C.6bfix   # L2D_C.12d_fix
# L2D-CPL change (end)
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
line="- ${stamp} kn2_l2d_cpl_fit_${tag}: ${n_tasks} tasks (table $(basename "${table}"), ${array_list}), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"   # L2D-S6 change   # L2D-CPL change
{ echo "## estimate: ${line#- }"; echo "## pieces (offset, --array, tasks):"; echo "${pieces}"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_l2d_cpl_fit_${tag}"   # L2D-CPL change
con=(); [[ -n "${constraint}" ]] && con=(--constraint="${constraint}")
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
while IFS=$'\t' read -r offset alist n; do
# L2D-CPL change (begin; the sbatch call: KN_SUPERSEDE and KN_L2D_CPL_GATE_ONLY exported empty, the stage-C task script, the kind of the table for the output folders)
  array=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" ${con[@]+"${con[@]}"} ${dep[@]+"${dep[@]}"} \
    --job-name="${name}" --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" \
    --export=ALL,KN_TABLE="${table}",KN_ARRAY_OFFSET="${offset}",KN_MEM_TIER="${mem}",KN_FINAL_MEMORY="${final}",KN_CODE_HASH="${code_hash}",KN_SUPERSEDE=,KN_L2D_CPL_GATE_ONLY=,KN_L2D_LABEL="${label}",KN_L2D_NODES="${nodes_abs}",KN_L2D_KIND="${tag}" \
    "${KN_DIR}/hpc/l2d_cpl_fit_array_task_Ver3.sh")   # L2D_C.6bfix   # L2D_C.12d_fix
# L2D-CPL change (end)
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
