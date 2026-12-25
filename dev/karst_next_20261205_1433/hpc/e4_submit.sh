#!/usr/bin/env bash
# Submit an array of package E's step E4 (PLAN_Ver5 5 rule 8, 12, 13). Run on the HPC login node through a login shell:
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/e4_submit.sh STEP TABLE --mem TIER [options]"'
#   STEP score     TABLE = a score table of R/kn_e4_make_score_table.R; one task = one chunk (data set): R/kn_e4_score.R
#   STEP forecast  TABLE = tasks_e4_att_forecast.tsv of R/kn_e4_make_att_tables.R; one task = one forecast run: R/kn_e4_task.R
#                  (the copy of RUN-2's runner that finds item H's comparator fit) with the plug-ins of R/kn_e4_plugins.R
#   (B7b fits are not submitted here: hpc/run2_submit.sh fit tasks_e4_att_fit.tsv --manifest <DIR>/e4_att_tables_manifest.tsv
#    --plugins R/kn_d2_plugins.R --lib <KN_DIR>/lib_d2_oracle, unchanged.)
#   --mem TIER        memory tier of every task (4G ... 1000G); a rerun after running out of memory takes the next tier
#   --list LIST       chunks (score) or task numbers (forecast), e.g. "1-500,700"; default: all of the table (its development
#                     rows, counted through the split guard: R/kn_e4_score.R --check or R/kn_e4_task_list.R; F2)
#   --time HH:MM:SS   time limit (default 12:00:00; at most 12:00:00)
#   --sec-per-task S  seconds per task for the CPU-hour estimate line (default 60; take it from the pilot's sacct)
#   --final           only at 1000G: a task killed for memory is written to the final-failure list
#   --supersede       with --list: a result that no longer matches is renamed .superseded.<time> and rerun
#   --plugins FILE    (forecast) default R/kn_e4_plugins.R
#   --lib PATH        (forecast) an R library of the tasks and of the code hash (as hpc/run2_submit.sh: the image's alfakR f93b2d2
#                     is the engine; no alfak-main library first)
#   --check PATH      more files for the two static checks;  --manifest FILE  the manifest the table is compared with
#   --dry-run         everything except sbatch
# Order (as hpc/run2_submit.sh and hpc/d4_submit.sh, which are not edited): refusals; the table against its manifest; the code
# hash; both static checks (exit 0, every R file named scanned); the list checked against the table through the split guard; the
# pieces cut below 100,000 indices and 4,000 characters (R/kn_run2_arrays.R) and checked; each array (qos xxlarge, one task per
# row or chunk, no throttle) with its own add-hours monitor (qos small, 3 days). Logs: log/e4_submissions/<time>__<step>.txt and
# log/e4_jobs.tsv (columns as log/run2_jobs.tsv: job, time, "array", table, step, offset, list, n, ...).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: e4_submit.sh score|forecast TABLE --mem TIER [--list LIST] [--time HH:MM:SS] [--sec-per-task S] [--final] [--supersede] [--plugins FILE] [--lib PATH]... [--check PATH]... [--manifest FILE] [--dry-run]"
step="${1:?${usage}}"; table="${2:?${usage}}"; shift 2
mem=""; list=""; tl="12:00:00"; spt=60; final=""; supersede=""; dry=0; manifest=""; plugins="R/kn_e4_plugins.R"; checks=(); libs=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --mem) mem="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;;
    --sec-per-task) spt="${2:?}"; shift 2 ;; --final) final=1; shift ;; --supersede) supersede=1; shift ;;
    --plugins) plugins="${2:?}"; shift 2 ;; --lib) libs+=("${2:?}"); shift 2 ;;
    --check) checks+=("${2:?}"); shift 2 ;; --manifest) manifest="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
[[ "${step}" == score || "${step}" == forecast ]] || { echo "refused: STEP must be score or forecast" >&2; exit 1; }
tiers=(4G 8G 16G 32G 64G 128G 256G 512G 1000G); idx_of() { local i; for i in "${!tiers[@]}"; do [[ "${tiers[$i]}" == "$1" ]] && { echo "$i"; return; }; done; echo -1; }
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
[[ -n "${mem}" && "$(idx_of "${mem}")" -ge 0 ]] || { echo "refused: --mem must be a tier (${tiers[*]})" >&2; exit 1; }
[[ "${list}" != *%* ]] || { echo "refused: a % throttle in --list (no throttle)" >&2; exit 1; }
[[ -z "${list}" || "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --list must be a list of numbers" >&2; exit 1; }
[[ -z "${supersede}" || -n "${list}" ]] || { echo "refused: --supersede only with --list" >&2; exit 1; }
[[ -z "${final}" || "${mem}" == 1000G ]] || { echo "refused: --final only at the top tier 1000G" >&2; exit 1; }
[[ "${spt}" =~ ^[0-9]+$ ]] || { echo "refused: --sec-per-task must be a number" >&2; exit 1; }
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} ))
(( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
[[ "${step}" == forecast || ${#libs[@]} -eq 0 ]] || { echo "refused: --lib only for step forecast" >&2; exit 1; }
if [[ "${step}" == forecast && "$(basename "${plugins}")" == *stub* ]]; then echo "refused: the stub plug-in is for tests only" >&2; exit 1; fi
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
if [[ -z "${manifest}" ]]; then
  if [[ "${step}" == score ]]; then manifest="${table%.tsv}.manifest.tsv"; else manifest="$(dirname "${table}")/e4_att_tables_manifest.tsv"; fi
fi
[[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest} for the table" >&2; exit 1; }
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" ]] || { echo "refused: the table $(basename "${table}") is not an output of ${manifest}" >&2; exit 1; }
[[ "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} differs from the manifest's ${mf_sha} (${manifest})" >&2; exit 1; }
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/e4_submissions logs results
slog="log/e4_submissions/${stamp}__${step}.txt"; errf="log/e4_submissions/${stamp}__stderr.tmp"
{ echo "# e4_submit ${stamp}: step ${step}, table ${table}, memory ${mem}, time ${tl}, list ${list:-all}, plugins ${plugins}, libraries ${libs[*]:-none}"
  echo "# table sha256 ${table_sha} = manifest ${manifest}"; } > "${slog}"
lib_path="$(IFS=:; echo "${libs[*]:-}")"; bind_ro="${KN_BIND_RO:-}"; extra_allowed="${KN_EXTRA_ALLOWED:-}"
for l in ${libs[@]+"${libs[@]}"}; do
  [[ -d "${l}" ]] || { echo "refused: --lib ${l} is not a folder" >&2; exit 1; }
  case "$(cd "${l}" && pwd -P)" in "$(pwd -P)"/*) ;; *) bind_ro="${bind_ro:+${bind_ro}:}${l}"; extra_allowed="${extra_allowed:+${extra_allowed}:}${l}" ;; esac
done
export KN_BIND_RO="${bind_ro}" KN_EXTRA_ALLOWED="${extra_allowed}" APPTAINERENV_R_LIBS="${lib_path}" APPTAINERENV_KN_RUN2_KIND=forecast APPTAINERENV_KN_RUN2_METHOD=karst
# ---- code hash ----
code_files=()
if [[ "${step}" == score ]]; then
  st_h=0; hash_out="$(kn_rscript R/kn_e4_score.R --code-hash 2> "${errf}")" || st_h=$?
else
  [[ -f "${plugins}" ]] || { echo "refused: the plug-in file is missing: ${plugins}" >&2; exit 1; }
  st_h=0; hash_out="$(kn_rscript R/kn_e4_task.R --code-hash forecast karst "${plugins}" 2> "${errf}")" || st_h=$?
fi
{ echo "## code hash; stdout:"; echo "${hash_out}"; echo "## its stderr:"; cat "${errf}"; } >> "${slog}"
if [[ ${st_h} -ne 0 ]]; then echo "refused: could not compute the code hash (exit ${st_h}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; fi
code_hash="$(echo "${hash_out}" | head -1)"
[[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: the first line of the code hash output is not a sha256" >&2; rm -f "${errf}"; exit 1; }
if [[ "${step}" == score ]]; then
  [[ "$(echo "${hash_out}" | wc -l | tr -d ' ')" == 1 ]] || { echo "refused: the code hash output has more than one line" >&2; rm -f "${errf}"; exit 1; }
else
  bad_line="$(echo "${hash_out}" | tail -n +2 | grep -Ev '^((runner|method) [0-9a-f]{64}|library ([0-9a-f]{64}|none|[^ ]+)|code_file [^ ]+)$' | head -1 || true)"
  [[ -z "${bad_line}" ]] || { echo "refused: an unexpected line in the code hash output: ${bad_line}" >&2; rm -f "${errf}"; exit 1; }
  while read -r tag f; do [[ "${tag}" == code_file ]] && code_files+=("${f}"); done <<< "${hash_out}"
fi
# ---- rule 8: both static checks ----
own=(R/kn_e4_lib.R R/kn_e4_score.R R/kn_e4_task.R R/kn_e4_tables.R R/kn_e4_make_score_table.R R/kn_e4_make_att_tables.R R/kn_e4_missing.R
     R/kn_e4_task_list.R R/kn_forecast_measures.R R/kn_measures.R R/kn_run2_lib.R R/kn_run2_arrays.R hpc/e4_submit.sh hpc/e4_array_task.sh
     hpc/e4_missing_rows.sh)
paths=("${own[@]}"); [[ "${step}" == forecast ]] && paths+=("${plugins}"); paths+=(${code_files[@]+"${code_files[@]}"}) ; paths+=(${checks[@]+"${checks[@]}"})
mapfile -t paths < <(printf '%s\n' "${paths[@]}" | awk '!seen[$0]++')
r_paths=(); for p in "${paths[@]}"; do if [[ -d "${p}" || "${p}" == *.R || "${p}" == *.r ]]; then r_paths+=("${p}"); fi; done
echo "## scripts/kn_static_check.sh ${paths[*]}" >> "${slog}"
st1=0; out1="$(bash scripts/kn_static_check.sh "${paths[@]}" 2>&1)" || st1=$?
{ echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; } >> "${slog}"
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
n_expected=0; for p in "${r_paths[@]}"; do [[ -f "${p}" ]] && n_expected=$(( n_expected + 1 )); done
{ echo "${out2}"; echo "exit ${st2}"; echo "## split-guard check scanned ${scanned:-?} R file(s); ${n_expected} R file(s) named directly"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 ]]; then echo "refused: a static check did not exit 0 (kn_static_check ${st1}, kn_split_guard_check ${st2}); see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
if [[ "${scanned:-0}" -eq 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: the split-guard check scanned ${scanned:-0} R file(s), fewer than the ${n_expected} named; see ${slog}" >&2; exit 1; fi
# ---- the list against the table (through the split guard), then the pieces ----
if [[ "${step}" == score ]]; then
  st_c=0; chk="$(kn_rscript R/kn_e4_score.R --check "${table}" "${list:-all}" 2> "${errf}")" || st_c=$?
  { echo "## chunks against the table: stdout:"; echo "${chk}"; echo "## its stderr:"; cat "${errf}"; } >> "${slog}"
  if [[ ${st_c} -ne 0 ]]; then echo "refused: the chunks are not chunks of the table (exit ${st_c}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; fi
  list="$(echo "${chk}" | sed -n 's/^all //p')"
  st_p=0; pieces="$(kn_rscript R/kn_run2_arrays.R "${list}" 2> "${errf}")" || st_p=$?
else
  if [[ -z "${list}" ]]; then                    # F2: the task numbers counted through the split guard, never a plain count
    st_c=0; chk="$(kn_rscript R/kn_e4_task_list.R "${table}" 2> "${errf}")" || st_c=$?
    { echo "## tasks of the table (through the split guard): stdout:"; echo "${chk}"; echo "## its stderr:"; cat "${errf}"; } >> "${slog}"
    if [[ ${st_c} -ne 0 ]]; then echo "refused: the task list of the table could not be read (exit ${st_c}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; fi
    list="$(echo "${chk}" | sed -n 's/^all //p')"
  fi
  st_p=0; pieces="$(kn_rscript R/kn_run2_arrays.R "${list}" "${table}" forecast karst 2> "${errf}")" || st_p=$?
fi
{ echo "## array pieces: stderr of R/kn_run2_arrays.R:"; cat "${errf}"; } >> "${slog}"
if [[ ${st_p} -ne 0 ]]; then echo "refused: the list does not fit the table or could not be cut (exit ${st_p}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; fi
rm -f "${errf}"
[[ "${list}" =~ ^[0-9][0-9,-]*$ && -n "${pieces}" ]] || { echo "refused: no list or no array piece" >&2; exit 1; }
n_tasks="$(expand_list "${list}" | sort -u | wc -l | tr -d ' ')"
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
cpu_est="$(awk -v n="${n_tasks}" -v s="${spt}" 'BEGIN { printf "%.1f", n * s / 3600 }')"
{ echo "## estimate: tasks ${n_tasks} (step ${step}), memory ${mem}, time ${tl}, cpu_hours ${cpu_est} (${spt} s per task assumed)"
  echo "## pieces (offset, --array, tasks):"; echo "${pieces}"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh   # the add-hours monitor in the user's HPC home (a tool, not data)
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_e4_${step}"
while IFS=$'\t' read -r offset alist n; do
  array=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" \
    --job-name="${name}" --output="${KN_DIR}/logs/${name}_%A_%a.out" --error="${KN_DIR}/logs/${name}_%A_%a.err" \
    --export=ALL,KN_E4_STEP="${step}",KN_TABLE="${table}",KN_ARRAY_OFFSET="${offset}",KN_RUN2_KIND=forecast,KN_RUN2_METHOD=karst,KN_RUN2_PLUGINS="${plugins}",KN_MEM_TIER="${mem}",KN_FINAL_MEMORY="${final}",KN_CODE_HASH="${code_hash}",KN_SUPERSEDE="${supersede}",KN_RUN2_LIBS="${lib_path}",KN_BIND_RO="${bind_ro}",KN_EXTRA_ALLOWED="${extra_allowed}" \
    "${KN_DIR}/hpc/e4_array_task.sh")
  now_s="$(date --iso-8601=seconds)"
  printf '%s\t%s\tarray\t%s\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tcpu_hours %s\tcode_hash %s\ttable_sha256 %s\n' "${array}" "${now_s}" "${table}" "${step}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${cpu_est}" "${code_hash}" "${table_sha}" | tee -a log/e4_jobs.tsv >> "${slog}"
  if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${array}" 3) || [[ -z "${monitor}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\t%s\tof %s\n' "${now_s}" "${table}" "${array}" | tee -a log/e4_jobs.tsv >> "${slog}"
    echo "!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted. Submit it by hand:" >&2
    echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${array} 3" >&2
    exit 3
  fi
  printf '%s\t%s\tmonitor\t%s\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${table}" "${array}" | tee -a log/e4_jobs.tsv >> "${slog}"
done <<< "${pieces}"
cat "${slog}"
