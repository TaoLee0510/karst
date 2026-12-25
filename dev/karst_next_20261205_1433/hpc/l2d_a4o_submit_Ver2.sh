#!/usr/bin/env bash
# L2D-A4o fix1: Ver2 of l2d_a4o_submit.sh (sha256 c3128404aeaf14ff8ee6bc3c31f6df61693be2b542ed845b84adc2a810c15dec), step L2D_A4_1.2a_fix after the audit log/L2D_A4_1.3a.md; every change against it is marked `L2D-A4o fix1` (one line, or a block).
# L2D-A4o change (begin; replaces lines 2-25 of the original)
# l2d_a4o_submit_Ver2.sh -- one fit array of stage 1 of amendment 4 (line L2d), and the fits' protocol hash file.   # L2D-A4o fix1
# A MARKED COPY of hpc/l2d_s6_submit_Ver4.sh (sha256 b9be1c5cd769760badb79b46433d4766da5629be3f01669f08fa1dfca10e1348). Every change is marked `L2D-A4o change` (one line, or a block between
# `L2D-A4o change (begin ...)` and `L2D-A4o change (end)`); every other line is the original's. Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 2.10, 2.11, 6.3, 8.4.
#   bash hpc/l2d_a4o_submit_Ver2.sh protocol --label L [--lib PATH]...     writes <label folder>/protocol_sha256_fits.txt (once): every script, sourced file, library file and fit table   # L2D-A4o fix1
#   bash hpc/l2d_a4o_submit_Ver2.sh TABLE --label L --nodes DIR --array LIST --mem TIER [--lib PATH] [--time HH:MM:SS] [--constraint FEATURE] [--final] [--after JOBID] --estimate TEXT [--dry-run]   # L2D-A4o fix1
#   TABLE   results_hpc/l2d/<L>/tables/tasks_l2d_a4o_first.tsv        the four forms, the pilot rows of stages 3 and 6 (2,304 rows)         gate: code
#                                      tasks_l2d_a4o_rest.tsv         the four forms, the other rows (16,000)                                gate: code and fits
#                                      tasks_l2d_a4o_alfak_dev.tsv    missing alfak-dev fits of step 1.1  (--lib <dir>/lib_alfak_dev_f93b2d2)  gate: code
#                                      tasks_l2d_a4o_alfak_main.tsv   missing alfak-main fits             (--lib <dir>/lib_alfak_main_4ad82b0) gate: code
#   --label l2d_a4own_<date>. --time at most 04:00:00 (default). One row per task, qos xlarge through hpc/qos_xlarge_v2/sbatch, one add-hours monitor per array. A label is never overwritten.
# For an alfak table the runner's library hash must equal package E's (hpc/l2d_a4o_gate_Ver2.sh) or nothing is submitted. Job names kn2_l2d_a4o_fit_<first|rest|alfak_dev|alfak_main>; log log/L2d_a4/jobs.tsv.   # L2D-A4o fix1
# L2D-A4o change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-A4o change (begin; replaces lines 28-69 of the original)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/l2d_a4o_gate_Ver2.sh"   # L2D-A4o fix1
wrap_of() { echo "$1/hpc/qos_xlarge_v2/sbatch"; }
kind_of_table() { case "$1" in tasks_l2d_a4o_first.tsv) echo code ;; tasks_l2d_a4o_rest.tsv) echo fits ;; tasks_l2d_a4o_alfak_dev.tsv|tasks_l2d_a4o_alfak_main.tsv) echo code ;; *) echo "refused: $1 is not a fit table of this step" >&2; return 1 ;; esac; }
# The gate-only mode: the test runs only the gate and exits with its status, before hpc/env.sh is sourced. It can only make this script stop earlier; under Slurm it is refused.
if [[ -n "${KN_L2D_A4O_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_A4O_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_A4O_GATE_ONLY}" == 1 ]]; then
    go_label=""; for ((go_i = 1; go_i < $#; go_i++)); do [[ "${!go_i}" == "--label" ]] && { go_j=$((go_i + 1)); go_label="${!go_j}"; }; done
    go_kind="$(kind_of_table "$(basename "${1:-none}")")" || exit 1
    l2d_a4o_gate "$(cd "${here}/.." && pwd)" "${go_label}" "${go_kind}"; exit $?
  fi
fi
# L2D-A4o change (end)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
# L2D-A4o change (begin; replaces lines 71-82 of the original)
usage="usage: l2d_a4o_submit_Ver2.sh TABLE|protocol --label l2d_a4own_<date> --nodes DIR --array LIST --mem TIER [--lib PATH] [--time HH:MM:SS] [--constraint FEATURE] [--final] [--after JOBID] [--estimate TEXT] [--dry-run]"   # L2D-A4o fix1
table="${1:?${usage}}"; shift
label=""; nodes=""; array_list=""; mem=""; tl="04:00:00"; constraint=""; final=""; after=""; estimate=""; dry=0; libs=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --nodes) nodes="${2:?}"; shift 2 ;; --array) array_list="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --lib) libs+=("${2:?}"); shift 2 ;;
    --constraint) constraint="${2:?}"; shift 2 ;; --final) final=1; shift ;; --supersede|--force) echo "refused: ${1} is not an option of this step (a label is never overwritten)" >&2; exit 1 ;; --after) after="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;;
    --dry-run) dry=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
l2d_a4o_label_ok "${label}" || { echo "refused: --label must be l2d_a4own_<date> (${usage})" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
for l in ${libs[@]+"${libs[@]}"}; do
  [[ "${l}" == /* && -d "${l}/alfakR" ]] || { echo "refused: --lib ${l} is not an absolute path of a library folder that holds alfakR" >&2; exit 1; }
  case "$(basename "${l}")" in lib_alfak_dev_f93b2d2|lib_alfak_main_4ad82b0) ;; *) echo "refused: --lib ${l}: only lib_alfak_dev_f93b2d2 or lib_alfak_main_4ad82b0" >&2; exit 1 ;; esac
done
# ---- protocol: the hash file of the fits, made once per label after the tables ----
if [[ "${table}" == protocol ]]; then
  cd "${KN_DIR}"
  root="results_hpc/l2d/${label}"; t="${root}/tables"
  l2d_a4o_gate "${KN_DIR}" "${label}" code || { echo "refused: the code gate does not hold" >&2; exit 1; }
  files=(R/kn_boot_guard.R R/kn_guard.R R/kn_split_guard.R R/kn_split_guard_check.R R/kn_run2_lib.R R/kn_run2_task.R R/kn_run2_code_hash.R R/kn_run2_arrays.R R/kn_measures.R
         R/kn_l2d_a4o_plugins_Ver2.R R/kn_l2d_a4o_checks_Ver2.R R/kn_l2d_a4o_tasks.R R/kn_l2d_form3.patch R/kn_e2_plugins.R R/kn_run2_truth_lib.R R/kn_e2_lib.R R/kn_e2_fit.R R/kn_e2_forecast.R   # L2D-A4o fix1
         hpc/env.sh hpc/study_path.sh hpc/qos_xlarge_v2/sbatch hpc/l2d_a4o_gate_Ver2.sh hpc/l2d_a4o_submit_Ver2.sh hpc/l2d_a4o_array_task_Ver2.sh hpc/l2d_a4o_job_Ver2.sh hpc/l2d_a4o_job_submit_Ver2.sh scripts/kn_static_check.sh   # L2D-A4o fix1
         lib_l2d_form3/karst/DESCRIPTION lib_l2d_form3/karst/R/karst.rdb lib_l2d_form3/karst/R/karst.rdx lib_l2d_form3/karst/libs/karst.so
         "${t}/tasks_l2d_a4o_first.tsv" "${t}/tasks_l2d_a4o_rest.tsv" "${t}/run2_tables_manifest.tsv")
  n_alfak=0
  for m in dev main; do
    [[ -f "${t}/tasks_l2d_a4o_alfak_${m}.tsv" ]] || continue
    n_alfak=$((n_alfak + 1)); files+=("${t}/tasks_l2d_a4o_alfak_${m}.tsv"); found=0
    for l in ${libs[@]+"${libs[@]}"}; do if [[ "$(basename "${l}")" == "lib_alfak_${m}_"* ]]; then files+=("${l}/alfakR/DESCRIPTION" "${l}/alfakR/R/alfakR.rdb"); found=1; fi; done
    [[ ${found} == 1 ]] || { echo "refused: the table of missing alfak-${m} rows exists: --lib must name its library" >&2; exit 1; }
  done
  [[ ${n_alfak} -eq 0 ]] || files+=("${t}/run2_alfak_manifest.tsv")
  l2d_a4o_protocol_make "${KN_DIR}" "${root}/protocol_sha256_fits.txt" "${files[@]}" || exit 1
  echo "protocol file ${root}/protocol_sha256_fits.txt: ${#files[@]} file(s), sha256 $(l2d_a4o_sha1 "${root}/protocol_sha256_fits.txt")"
  exit 0
fi
# L2D-A4o change (end)
[[ -n "${nodes}" && -n "${array_list}" && -n "${mem}" ]] || { echo "refused: --nodes, --array and --mem are required (${usage})" >&2; exit 1; }
[[ "${array_list}" != *%* ]] || { echo "refused: a % throttle in --array (no throttle)" >&2; exit 1; }
[[ "${array_list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --array must be a list of task numbers like 1-30,61-90" >&2; exit 1; }
re_con='^[A-Za-z0-9_.|&-]*$'
[[ "${constraint}" =~ ${re_con} ]] || { echo "refused: --constraint holds a character outside [A-Za-z0-9_.|&-]" >&2; exit 1; }
[[ -z "${after}" || "${after}" =~ ^[0-9]+$ ]] || { echo "refused: --after needs a job id" >&2; exit 1; }
tiers=(4G 8G 16G 32G 64G 128G 256G 512G 1000G); ok_tier=0; for t in "${tiers[@]}"; do [[ "${t}" == "${mem}" ]] && ok_tier=1; done
[[ ${ok_tier} == 1 ]] || { echo "refused: --mem ${mem} is not a tier (${tiers[*]})" >&2; exit 1; }
[[ -z "${final}" || "${mem}" == 1000G ]] || { echo "refused: --final only at the top tier 1000G" >&2; exit 1; }
# L2D-A4o change (begin; replaces lines 92-94 of the original)
l2d_a4o_time_ok "${tl}" || exit 1
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]]
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} ))
# L2D-A4o change (end)
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
n_tasks="$(expand_list "${array_list}" | sort -u | wc -l | tr -d ' ')"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-A4o change (begin; replaces lines 99-104 of the original)
case "${table}" in "results_hpc/l2d/${label}/tables/tasks_l2d_a4o_"*.tsv) ;; *) echo "refused: the table must be results_hpc/l2d/${label}/tables/tasks_l2d_a4o_<first|rest|alfak_dev|alfak_main>.tsv (relative to KN_DIR)" >&2; exit 1 ;; esac
tag="$(basename "${table}" .tsv)"; tag="${tag#tasks_l2d_a4o_}"
gate_kind="$(kind_of_table "$(basename "${table}")")" || exit 1
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
# the method, plug-in file, library and manifest of the table
case "${tag}" in
  first|rest) method=karst; plugins=R/kn_l2d_a4o_plugins_Ver2.R; lib="${KN_DIR}/lib_l2d_form3"; manifest_name=run2_tables_manifest.tsv; want_lib=""   # L2D-A4o fix1
    [[ ${#libs[@]} -eq 0 ]] || { echo "refused: --lib is only for the alfak tables" >&2; exit 1; }
    [[ -d "${lib}/karst" ]] || { echo "refused: lib_l2d_form3 is not built" >&2; exit 1; } ;;
  alfak_dev|alfak_main) method="alfak-${tag#alfak_}"; plugins=R/kn_e2_plugins.R; manifest_name=run2_alfak_manifest.tsv
    [[ ${#libs[@]} -eq 1 && "$(basename "${libs[0]:-none}")" == "lib_alfak_${tag#alfak_}_"* ]] || { echo "refused: ${table} needs exactly one --lib, the library of ${method}" >&2; exit 1; }
    lib="${libs[0]}"; want_lib="${l2d_a4o_libhash_alfak_dev}"; [[ "${tag}" == alfak_main ]] && want_lib="${l2d_a4o_libhash_alfak_main}" ;;
esac
bind_ro="${KN_BIND_RO:-}"; extra_allowed="${KN_EXTRA_ALLOWED:-}"
case "$(cd "${lib}" && pwd -P)" in "$(pwd -P)"/*) ;; *) bind_ro="${bind_ro:+${bind_ro}:}${lib}"; extra_allowed="${extra_allowed:+${extra_allowed}:}${lib}" ;; esac
export KN_BIND_RO="${bind_ro}" KN_EXTRA_ALLOWED="${extra_allowed}"
[[ -d "${nodes}" ]] || { echo "refused: the node folder ${nodes} is not a folder" >&2; exit 1; }
nodes_abs="$(cd "${nodes}" && pwd -P)"
# L2D-A4o change (end)
# ---- the table against its manifest ----
# L2D-A4o change (begin; replaces lines 106-106 of the original)
manifest="$(dirname "${table}")/${manifest_name}"; [[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest}" >&2; exit 1; }
# L2D-A4o change (end)
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" && "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} is not the manifest's (${mf_sha:-none}; ${manifest})" >&2; exit 1; }
# L2D-A4o change (begin; replaces lines 110-110 of the original)
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_a4"; mkdir -p "${logd}/submissions" "${logd}/slurm" "results_hpc/l2d/${label}"
# L2D-A4o change (end)
slog="${logd}/submissions/${stamp}__${tag}.txt"
# L2D-A4o change (begin; replaces lines 112-112 of the original)
{ echo "# l2d_a4o_submit ${stamp}: table ${table}, label ${label}, method ${method}, library ${lib}, array ${array_list}, memory ${mem}, time ${tl}, constraint ${constraint:-none}, nodes ${nodes_abs}"; echo "# table sha256 ${table_sha} = manifest ${manifest}"; } > "${slog}"
# L2D-A4o change (end)
# L2D-A4o change (begin; replaces lines 113-131 of the original)
# the gate before anything is computed; the protocol file of the fits
l2d_a4o_gate "${KN_DIR}" "${label}" "${gate_kind}" || { echo "refused: the gate (${gate_kind}) does not hold" >&2; exit 1; }
protocol="results_hpc/l2d/${label}/protocol_sha256_fits.txt"
[[ -s "${protocol}" ]] || { echo "refused: ${protocol} is missing (hpc/l2d_a4o_submit_Ver2.sh protocol --label ${label})" >&2; exit 1; }   # L2D-A4o fix1
protocol_sha="$(l2d_a4o_sha1 "${protocol}")"
l2d_a4o_protocol_check "${KN_DIR}" "${protocol}" "${protocol_sha}" || exit 1
grep -qF -- "  ${table}" "${protocol}" || { echo "refused: the protocol file does not name ${table}" >&2; exit 1; }
# ---- code hash (under the library of the table, as the tasks) ----
export APPTAINERENV_R_LIBS="${lib}" APPTAINERENV_KN_RUN2_KIND="fit" APPTAINERENV_KN_RUN2_METHOD="${method}"
errf="${logd}/submissions/${stamp}__stderr.tmp"
st_h=0; hash_out="$(kn_rscript R/kn_run2_code_hash.R fit "${method}" "${plugins}" 2> "${errf}")" || st_h=$?
{ echo "## code hash (R_LIBS=${lib}); stdout:"; echo "${hash_out}"; echo "## its stderr:"; cat "${errf}"; } >> "${slog}"
[[ ${st_h} -eq 0 ]] || { echo "refused: could not compute the code hash (exit ${st_h}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; }
code_hash="$(echo "${hash_out}" | head -1)"; [[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: the first line of the code hash output is not a sha256: ${code_hash}" >&2; rm -f "${errf}"; exit 1; }
bad_line="$(echo "${hash_out}" | tail -n +2 | grep -Ev '^((runner|method) [0-9a-f]{64}|library ([0-9a-f]{64}|none|[^ ]+)|code_file [^ ]+)$' | head -1 || true)"
[[ -z "${bad_line}" ]] || { echo "refused: an unexpected line in the code hash output: ${bad_line}" >&2; rm -f "${errf}"; exit 1; }
if [[ -n "${want_lib}" ]]; then
  got_lib="$(echo "${hash_out}" | awk '$1 == "library" { print $2; exit }')"
  echo "## library hash of ${method}: ${got_lib}; package E's: ${want_lib}" >> "${slog}"
  [[ "${got_lib}" == "${want_lib}" ]] || { echo "refused: the library hash of ${method} (${got_lib}) is not package E's (${want_lib}): no row runs" >&2; rm -f "${errf}"; exit 1; }
fi
code_files=(); while read -r t f; do [[ "${t}" == code_file ]] && code_files+=("${f}"); done <<< "${hash_out}"
# ---- both static checks on the runner's files, the plug-in, its code files and this step's files ----
own=(R/kn_run2_lib.R R/kn_run2_task.R R/kn_run2_code_hash.R R/kn_run2_arrays.R R/kn_measures.R R/kn_l2d_a4o_plugins_Ver2.R R/kn_l2d_a4o_checks_Ver2.R R/kn_l2d_a4o_tasks.R   # L2D-A4o fix1
     hpc/l2d_a4o_gate_Ver2.sh hpc/l2d_a4o_array_task_Ver2.sh hpc/l2d_a4o_submit_Ver2.sh hpc/l2d_a4o_job_Ver2.sh hpc/l2d_a4o_job_submit_Ver2.sh)   # L2D-A4o fix1
# L2D-A4o change (end)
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
# L2D-A4o change (begin; replaces lines 142-142 of the original)
st_p=0; pieces="$(kn_rscript R/kn_run2_arrays.R "${array_list}" "${table}" fit "${method}" 2> "${errf}")" || st_p=$?
# L2D-A4o change (end)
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
# L2D-A4o change (begin; replaces lines 157-157 of the original)
line="- ${stamp} kn2_l2d_a4o_fit_${tag}: ${n_tasks} tasks (table $(basename "${table}"), ${array_list}), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"
# L2D-A4o change (end)
{ echo "## estimate: ${line#- }"; echo "## pieces (offset, --array, tasks):"; echo "${pieces}"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
# L2D-A4o change (begin; replaces lines 163-163 of the original)
name="kn2_l2d_a4o_fit_${tag}"; wrap="$(wrap_of "${KN_DIR}")"; [[ -x "${wrap}" ]] || { echo "refused: the sbatch wrapper ${wrap} is missing" >&2; exit 1; }
# L2D-A4o change (end)
con=(); [[ -n "${constraint}" ]] && con=(--constraint="${constraint}")
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
while IFS=$'\t' read -r offset alist n; do
# L2D-A4o change (begin; replaces lines 167-180 of the original)
  array=$("${wrap}" --parsable --qos=xlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" ${con[@]+"${con[@]}"} ${dep[@]+"${dep[@]}"} \
    --job-name="${name}" --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" \
    --export=ALL,KN_TABLE="${table}",KN_ARRAY_OFFSET="${offset}",KN_MEM_TIER="${mem}",KN_FINAL_MEMORY="${final}",KN_CODE_HASH="${code_hash}",KN_SUPERSEDE=,KN_L2D_A4O_GATE_ONLY=,KN_L2D_LABEL="${label}",KN_L2D_NODES="${nodes_abs}",KN_L2D_LIB="${lib}",KN_PROTOCOL_SHA="${protocol_sha}",KN_BIND_RO="${bind_ro}",KN_EXTRA_ALLOWED="${extra_allowed}" \
    "${KN_DIR}/hpc/l2d_a4o_array_task_Ver2.sh")   # L2D-A4o fix1
  now_s="$(date --iso-8601=seconds)"
  printf '%s\t%s\tarray\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tconstraint %s\tcode_hash %s\ttable_sha256 %s\n' "${array}" "${now_s}" "${table}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${constraint:-none}" "${code_hash}" "${table_sha}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
  if ! monitor=$(l2d_a4o_monitor "${wrap}" "${add_hours}" "${array}") || [[ -z "${monitor}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\t%s\tof %s\n' "${now_s}" "${table}" "${array}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
    echo "!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted. Submit it by hand:" >&2
    echo "  ${wrap} --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${array} 3" >&2
    exit 3
  fi
# L2D-A4o change (end)
  printf '%s\t%s\tmonitor\t%s\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${table}" "${array}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
done <<< "${pieces}"
cat "${slog}"
