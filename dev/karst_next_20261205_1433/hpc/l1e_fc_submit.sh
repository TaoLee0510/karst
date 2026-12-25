#!/usr/bin/env bash
# Submit an array of stage F (step F.3; design/D1e_FORECAST.md 5, 11; PLAN_Ver6 5 rule 8). Built on hpc/e4_submit.sh (not edited). Run on the HPC login node
# through a login shell; it only submits, the R work runs on compute nodes (HPC login-node rule of 2026-12-13):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l1e_fc_submit.sh STEP TABLE --fc-label L --mem TIER [options]"'
#   STEP forecast  TABLE = tasks_l1e_fc.tsv or tasks_l1e_fc_default.tsv of R/kn_l1e_fc_make_tasks.R; one task = one forecast row: R/kn_l1e_fc_task.R
#                  (the copy of RUN-2's runner that writes under the label folder) with the plug-in R/kn_l1e_fc_plugins.R
#   STEP units     TABLE = tasks_l1e_fc_units.tsv; one task = one data set: R/kn_l1e_fc_units.R (needs --map, the frozen O-L1c mapping)
#   --fc-label L      the label folder <KN_OUT>/run2/l1e_fc/L (the table's own folder: <that>/tables/<TABLE>); never overwritten
#   --mem TIER        memory tier of every task (4G ... 1000G); a rerun after running out of memory takes the next tier
#   --list LIST       task numbers, e.g. "1-500,700"; default: all of the table (its development rows, counted through the split guard: R/kn_e4_task_list.R)
#   --time HH:MM:SS   time limit (default 12:00:00; at most 12:00:00)
#   --sec-per-task S  seconds per task for the CPU-hour estimate line (default 115; the note's base, N 11)
#   --final           only at 1000G: a task killed for memory is written to the final-failure list
#   --map FILE        (units) the frozen D1c mapping, relative to KN_DIR
#   --lib PATH        (forecast) an R library of the tasks and of the code hash (the image's alfakR f93b2d2 is the engine; no alfak-main library first)
#   --dry-run         everything except sbatch
# No R runs on the login node (HPC rule of 2026-12-13): the code hash, the split-guard check, the task list and the array pieces run in one short compute-node job (hpc/l1e_fc_prep.sh,
# `sbatch --wait`); this script reads its text files. Refusals: a provisional table (its manifest says `provisional yes`); a table whose sha256 differs from its manifest; --supersede (a label is never overwritten);
# a % throttle; a time limit above 12:00:00; a label folder outside <KN_OUT>/run2/l1e_fc/. Order: refusals; the table against its manifest; the code hash; both
# static checks (exit 0, every R file named scanned); the list through the split guard; the pieces cut below 100,000 indices and 4,000 characters; each array
# (qos xxlarge, one task per row or data set, no throttle) with its own add-hours monitor (qos small, 3 days). Logs: log/l1e_fc_submissions/<time>__<step>.txt and
# log/l1e_fc_jobs.tsv.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l1e_fc_submit.sh forecast|units TABLE --fc-label L --mem TIER [--list LIST] [--time HH:MM:SS] [--sec-per-task S] [--final] [--map FILE] [--lib PATH]... [--dry-run]"
step="${1:?${usage}}"; table="${2:?${usage}}"; shift 2
mem=""; list=""; tl="12:00:00"; spt=115; final=""; dry=0; label=""; mapf=""; libs=(); plugins="R/kn_l1e_fc_plugins.R"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --fc-label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;;
    --sec-per-task) spt="${2:?}"; shift 2 ;; --final) final=1; shift ;; --map) mapf="${2:?}"; shift 2 ;; --lib) libs+=("${2:?}"); shift 2 ;;
    --dry-run) dry=1; shift ;; --supersede) echo "refused: --supersede (a stage F label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
[[ "${step}" == forecast || "${step}" == units ]] || { echo "refused: STEP must be forecast or units" >&2; exit 1; }
tiers=(4G 8G 16G 32G 64G 128G 256G 512G 1000G); idx_of() { local i; for i in "${!tiers[@]}"; do [[ "${tiers[$i]}" == "$1" ]] && { echo "$i"; return; }; done; echo -1; }
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
[[ -n "${mem}" && "$(idx_of "${mem}")" -ge 0 ]] || { echo "refused: --mem must be a tier (${tiers[*]})" >&2; exit 1; }
[[ "${label}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: --fc-label L (letters, digits, _ . -; not beginning with a dot)" >&2; exit 1; }
[[ "${list}" != *%* ]] || { echo "refused: a % throttle in --list (no throttle)" >&2; exit 1; }
[[ -z "${list}" || "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --list must be a list of numbers" >&2; exit 1; }
[[ -z "${final}" || "${mem}" == 1000G ]] || { echo "refused: --final only at the top tier 1000G" >&2; exit 1; }
[[ "${spt}" =~ ^[0-9]+$ ]] || { echo "refused: --sec-per-task must be a number" >&2; exit 1; }
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} ))
(( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
[[ "${step}" == forecast || ${#libs[@]} -eq 0 ]] || { echo "refused: --lib only for step forecast" >&2; exit 1; }
[[ "${step}" == units || -z "${mapf}" ]] || { echo "refused: --map only for step units" >&2; exit 1; }
[[ "${table}" != /* && "${table}" != *..* && "${mapf}" != /* && "${mapf}" != *..* ]] || { echo "refused: paths must be relative to KN_DIR" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
fc_out="${KN_OUT}/run2/l1e_fc/${label}"
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
[[ "$(cd "$(dirname "${table}")" && pwd -P)" == "$(readlink -f "${fc_out}/tables")" ]] || { echo "refused: the table is not in ${fc_out}/tables" >&2; exit 1; }
manifest="$(dirname "${table}")/tasks_l1e_fc_manifest.tsv"
[[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest} for the table" >&2; exit 1; }
[[ "$(awk -F'\t' '$1 == "provisional" { print $2 }' "${manifest}" | head -1)" == no ]] || { echo "refused: the table is PROVISIONAL (made without the presence table of --check-only)" >&2; exit 1; }
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" ]] || { echo "refused: the table $(basename "${table}") is not an output of ${manifest}" >&2; exit 1; }
[[ "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} differs from the manifest's ${mf_sha} (${manifest})" >&2; exit 1; }
if [[ "${step}" == units ]]; then
  [[ -n "${mapf}" && -f "${mapf}" ]] || { echo "refused: step units needs --map <the frozen mapping> (a file under KN_DIR)" >&2; exit 1; }
fi
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/l1e_fc_submissions logs results
slog="log/l1e_fc_submissions/${stamp}__${step}.txt"
{ echo "# l1e_fc_submit ${stamp}: step ${step}, table ${table}, label ${label}, memory ${mem}, time ${tl}, list ${list:-all}, plugins ${plugins}, libraries ${libs[*]:-none}, map ${mapf:-none}"
  echo "# table sha256 ${table_sha} = manifest ${manifest}"; } > "${slog}"
lib_path="$(IFS=:; echo "${libs[*]:-}")"; bind_ro="${KN_BIND_RO:-}"; extra_allowed="${KN_EXTRA_ALLOWED:-}"
for l in ${libs[@]+"${libs[@]}"}; do
  [[ -d "${l}" ]] || { echo "refused: --lib ${l} is not a folder" >&2; exit 1; }
  case "$(cd "${l}" && pwd -P)" in "$(pwd -P)"/*) ;; *) bind_ro="${bind_ro:+${bind_ro}:}${l}"; extra_allowed="${extra_allowed:+${extra_allowed}:}${l}" ;; esac
done
export KN_BIND_RO="${bind_ro}" KN_EXTRA_ALLOWED="${extra_allowed}" APPTAINERENV_R_LIBS="${lib_path}" APPTAINERENV_KN_RUN2_KIND=forecast APPTAINERENV_KN_RUN2_METHOD=karst \
       APPTAINERENV_KN_L1E_FC_OUT="${fc_out}" APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2" APPTAINERENV_KN_L1E_FC_MAP="${mapf:+${KN_DIR}/${mapf}}"
# ---- the R helpers (code hash, split-guard check, task list, array pieces) run in ONE compute-node job; the login node runs none (HPC rule of 2026-12-13, audit R1) ----
own=(R/kn_l1e_fc_lib.R R/kn_l1e_fc_plugins.R R/kn_l1e_fc_task.R R/kn_l1e_fc_make_tasks.R R/kn_l1e_fc_units.R R/kn_l1e_fc_score.R R/kn_e4_task_list.R
     R/kn_forecast_measures.R R/kn_measures.R R/kn_run2_lib.R R/kn_run2_arrays.R hpc/l1e_fc_submit.sh hpc/l1e_fc_prep.sh hpc/l1e_fc_array_task.sh hpc/l1e_fc_job_submit.sh hpc/l1e_fc_job.sh)
[[ "${step}" == forecast && ! -f "${plugins}" ]] && { echo "refused: the plug-in file is missing: ${plugins}" >&2; exit 1; }
prep_rel="log/l1e_fc_submissions/${stamp}__prep"; prep="${KN_DIR}/${prep_rel}"; mkdir -p "${prep}"
st_w=0
sbatch --wait --parsable --qos=xxlarge --time=00:30:00 --mem=4G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name=kn2_l1e_fc_prep \
  --output="${prep}/slurm.out" --error="${prep}/slurm.err" \
  --export=ALL,KN_PREP_STEP="${step}",KN_PREP_TABLE="${table}",KN_PREP_LIST="${list}",KN_PREP_PLUGINS="${plugins}",KN_PREP_DIR="${prep}",KN_PREP_OWN="${own[*]}",KN_PREP_CHECK="" \
  "${KN_DIR}/hpc/l1e_fc_prep.sh" >> "${slog}" || st_w=$?
[[ ${st_w} -eq 0 && -f "${prep}/prep.done" ]] || { echo "refused: the preparation job failed (exit ${st_w}); see ${prep}/slurm.err" >&2; exit 1; }
rd() { cat "${prep}/$1" 2>/dev/null || true; }
st_h="$(rd hash.exit)"; hash_out="$(rd hash.out)"
{ echo "## code hash; stdout:"; echo "${hash_out}"; echo "## its stderr:"; rd hash.err; } >> "${slog}"
if [[ "${st_h}" != 0 ]]; then echo "refused: could not compute the code hash (exit ${st_h}):" >&2; rd hash.err >&2; exit 1; fi
code_hash="$(echo "${hash_out}" | head -1)"
[[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: the first line of the code hash output is not a sha256" >&2; exit 1; }
if [[ "${step}" == units ]]; then
  [[ "$(echo "${hash_out}" | wc -l | tr -d ' ')" == 1 ]] || { echo "refused: the code hash output has more than one line" >&2; exit 1; }
else
  bad_line="$(echo "${hash_out}" | tail -n +2 | grep -Ev '^((runner|method) [0-9a-f]{64}|library ([0-9a-f]{64}|none|[^ ]+)|code_file [^ ]+)$' | head -1 || true)"
  [[ -z "${bad_line}" ]] || { echo "refused: an unexpected line in the code hash output: ${bad_line}" >&2; exit 1; }
fi
# ---- rule 8: both static checks (their output is read from the job) ----
st1="$(rd static.exit)"; st2="$(rd guard.exit)"; expected="$(rd guard.expected)"; out2="$(rd guard.out)"
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh:"; rd static.out; echo "exit ${st1}"; echo "## split-guard check R/kn_split_guard_check.R:"; echo "${out2}"; echo "exit ${st2}"; echo "## split-guard check scanned ${scanned:-?} R file(s); ${expected} must be scanned"; } >> "${slog}"
if [[ "${st1}" != 0 || "${st2}" != 0 ]]; then echo "refused: a static check did not exit 0 (kn_static_check ${st1}, kn_split_guard_check ${st2}); see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
if [[ "${scanned:-0}" -eq 0 || "${scanned:-0}" -lt "${expected:-1}" ]]; then echo "refused: the split-guard check scanned ${scanned:-0} R file(s), fewer than the ${expected} named; see ${slog}" >&2; exit 1; fi
# ---- the list and the pieces ----
[[ "$(rd list.exit)" == 0 ]] || { echo "refused: the task list of the table could not be read:" >&2; rd list.err >&2; exit 1; }
list="$(sed -n 's/^all //p' "${prep}/list.out")"
{ echo "## tasks of the table (through the split guard):"; rd list.out; echo "## array pieces: stderr of R/kn_run2_arrays.R:"; rd pieces.err; } >> "${slog}"
[[ "$(rd pieces.exit)" == 0 ]] || { echo "refused: the list does not fit the table or could not be cut:" >&2; rd pieces.err >&2; exit 1; }
pieces="$(rd pieces.out)"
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
name="kn2_l1e_fc_${step}"
while IFS=$'\t' read -r offset alist n; do
  array=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" \
    --job-name="${name}" --output="${KN_DIR}/logs/${name}_%A_%a.out" --error="${KN_DIR}/logs/${name}_%A_%a.err" \
    --export=ALL,KN_L1E_FC_STEP="${step}",KN_L1E_FC_OUT="${fc_out}",KN_L1E_FC_MAP="${mapf:+${KN_DIR}/${mapf}}",KN_TABLE="${table}",KN_ARRAY_OFFSET="${offset}",KN_RUN2_KIND="$([[ ${step} == forecast ]] && echo forecast || echo units)",KN_RUN2_METHOD=karst,KN_RUN2_PLUGINS="${plugins}",KN_MEM_TIER="${mem}",KN_FINAL_MEMORY="${final}",KN_CODE_HASH="${code_hash}",KN_SUPERSEDE="",KN_RUN2_LIBS="${lib_path}",KN_BIND_RO="${bind_ro}",KN_EXTRA_ALLOWED="${extra_allowed}" \
    "${KN_DIR}/hpc/l1e_fc_array_task.sh")
  now_s="$(date --iso-8601=seconds)"
  printf '%s\t%s\tarray\t%s\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tcpu_hours %s\tcode_hash %s\ttable_sha256 %s\tlabel %s\n' "${array}" "${now_s}" "${table}" "${step}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${cpu_est}" "${code_hash}" "${table_sha}" "${label}" | tee -a log/l1e_fc_jobs.tsv >> "${slog}"
  if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${array}" 3) || [[ -z "${monitor}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\t%s\tof %s\n' "${now_s}" "${table}" "${array}" | tee -a log/l1e_fc_jobs.tsv >> "${slog}"
    echo "!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted. Submit it by hand:" >&2
    echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${array} 3" >&2
    exit 3
  fi
  printf '%s\t%s\tmonitor\t%s\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${table}" "${array}" | tee -a log/l1e_fc_jobs.tsv >> "${slog}"
done <<< "${pieces}"
cat "${slog}"
