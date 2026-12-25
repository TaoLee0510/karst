#!/usr/bin/env bash
# trj_submit.sh -- submit an array of line TRJ (step 2.3; design/DT_TRJ.md rev. 1, 4.5, 11; PLAN_TRJ 5; PLAN_Ver5 5 rule 8). Built on hpc/l1e_fc_submit.sh (not
# edited). Run on the HPC login node through a login shell; it only submits, the R work runs on compute nodes (HPC rule of 2026-12-13):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/trj_submit.sh STEP TABLE --label L --mem TIER [options]"'
#   STEP truth     TABLE = tasks_trj_truth.tsv;    one task = one population: R/kn_trj_truth.R TABLE TASK (writes truths/trj/ under the label)
#   STEP fit       TABLE = tasks_trj_fit.tsv;      one task = one fit: R/kn_trj_task.R, plug-in file R/kn_trj_plugins.R; needs --method
#   STEP forecast  TABLE = tasks_trj_forecast.tsv; one task = one forecast run: R/kn_trj_task.R, plug-in file R/kn_trj_fc_plugins.R; needs --method
#   STEP units     TABLE = tasks_trj_units.tsv;    one task = one population: R/kn_trj_units.R TABLE TASK (step 2.4)
#   --label L          the label folder <KN_OUT>/run2/trj/L: every record of the array is written there (one label for truth, fits and forecasts: the fit rows
#                      read their node files from it, the TRJ-C forecasts their fits); never overwritten
#   --table-label T    the label folder whose tables/ holds TABLE (default L; item R3 runs the same table under a second label)
#   --mem TIER         memory tier of every task: 128G, 256G, 512G or 1000G (Tao's ladder); a rerun after running out of memory takes the next tier
#   --method M         (fit, forecast) the method of the array: karst, alfak-dev, alfak-main (fit and forecast), ref_neutral, ref_true_landscape (forecast)
#   --select S         rows of the step's kind and method that match S (col=value or col!=value, joined by ","; alternatives with "|"; columns variant arm
#                      rate_id item trj_case pilot r_sample), counted through the split guard; e.g. --select variant=TRJ-C,arm=default,rate_id!=lit4
#   --list LIST        task numbers instead of --select, e.g. "1-500,700" (checked against the table's kind and method); no % throttle
#   --time HH:MM:SS    time limit (default 12:00:00; at most 12:00:00)
#   --sec-per-task S   seconds per task for the CPU-hour estimate line (default 600)
#   --final            only at 1000G: a task killed for memory is written to the final-failure list <label>/failed/trj_final_memory_failed.tsv
#   --lib PATH         (fit, forecast) an R library of the tasks and of the code hash, first in R_LIBS (karst: the 1.1.4 rc library; alfak-main: the 4ad82b0
#                      library; forecasts: none, the image's alfakR f93b2d2 is the engine)
#   --dry-run          everything except the arrays and their monitors (the preparation job does run: it is where the checks are made)
# No R runs on the login node: the code hash, both static checks, the task list and the array pieces run in one short compute-node job (hpc/trj_prep.sh,
# `sbatch --wait`); this script reads its text files. Refusals: a provisional table (its manifest says `provisional yes`); a table whose sha256 differs
# from its manifest; a table that is not the step's; --supersede (a label is never overwritten); a % throttle; a time limit above 12:00:00; a memory tier
# outside the ladder; --final below 1000G; a label folder outside <KN_OUT>/run2/trj/. Order: refusals; the table against its manifest; the code hash; both
# static checks (exit 0, every R file named scanned); the list through the split guard; the pieces below 100,000 indices and 4,000 characters; each array
# (qos xxlarge, one task per row, no throttle) with its own add-hours monitor (qos small, 3 days). Logs: log/trj_submissions/<time>__<step>.txt and
# log/trj_jobs.tsv.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: trj_submit.sh truth|fit|forecast|units TABLE --label L --mem TIER [--table-label T] [--method M] [--select S | --list LIST] [--time HH:MM:SS] [--sec-per-task S] [--final] [--lib PATH]... [--dry-run]"
step="${1:?${usage}}"; table="${2:?${usage}}"; shift 2
mem=""; list=""; select=""; tl="12:00:00"; spt=600; final=""; dry=0; label=""; tlabel=""; method=""; libs=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --table-label) tlabel="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --method) method="${2:?}"; shift 2 ;;
    --select) select="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --sec-per-task) spt="${2:?}"; shift 2 ;;
    --final) final=1; shift ;; --lib) libs+=("${2:?}"); shift 2 ;; --dry-run) dry=1; shift ;;
    --supersede) echo "refused: --supersede (a TRJ label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
case "${step}" in
  truth) want_table=tasks_trj_truth.tsv; plugins=""; script=R/kn_trj_truth.R ;;
  fit) want_table=tasks_trj_fit.tsv; plugins=R/kn_trj_plugins.R; script=R/kn_trj_task.R ;;
  forecast) want_table=tasks_trj_forecast.tsv; plugins=R/kn_trj_fc_plugins.R; script=R/kn_trj_task.R ;;
  units) want_table=tasks_trj_units.tsv; plugins=""; script=R/kn_trj_units.R ;;
  *) echo "refused: STEP must be truth, fit, forecast or units" >&2; exit 1 ;;
esac
tiers=(128G 256G 512G 1000G); in_tiers() { local t; for t in "${tiers[@]}"; do [[ "${t}" == "$1" ]] && return 0; done; return 1; }
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
[[ -n "${mem}" ]] && in_tiers "${mem}" || { echo "refused: --mem must be a tier of the ladder (${tiers[*]})" >&2; exit 1; }
[[ -z "${final}" || "${mem}" == 1000G ]] || { echo "refused: --final only at the top tier 1000G" >&2; exit 1; }
[[ "${label}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: --label L (letters, digits, _ . -; not beginning with a dot)" >&2; exit 1; }
[[ -n "${tlabel}" ]] || tlabel="${label}"
[[ "${tlabel}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: --table-label T (letters, digits, _ . -; not beginning with a dot)" >&2; exit 1; }
[[ "${list}" != *%* && "${select}" != *%* ]] || { echo "refused: a % throttle (no throttle)" >&2; exit 1; }
[[ -z "${list}" || "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --list must be a list of numbers" >&2; exit 1; }
[[ -z "${list}" || -z "${select}" ]] || { echo "refused: --list and --select together" >&2; exit 1; }
[[ -z "${select}" || "${select}" =~ ^[a-z_]+!?=[A-Za-z0-9_.|-]+(,[a-z_]+!?=[A-Za-z0-9_.|-]+)*$ ]] || { echo "refused: --select must be col=value terms joined by , (value characters A-Za-z0-9_.|-)" >&2; exit 1; }
[[ "${spt}" =~ ^[0-9]+$ ]] || { echo "refused: --sec-per-task must be a number" >&2; exit 1; }
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} ))
(( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
if [[ "${step}" == fit || "${step}" == forecast ]]; then
  case "${step}:${method}" in fit:karst|fit:alfak-dev|fit:alfak-main|forecast:karst|forecast:alfak-dev|forecast:alfak-main|forecast:ref_neutral|forecast:ref_true_landscape) ;;
    *) echo "refused: --method ${method:-<none>} is not a ${step} method of line TRJ" >&2; exit 1 ;; esac
else
  [[ -z "${method}" ]] || { echo "refused: --method only for the steps fit and forecast" >&2; exit 1; }
  [[ ${#libs[@]} -eq 0 ]] || { echo "refused: --lib only for the steps fit and forecast" >&2; exit 1; }
fi
[[ "${table}" != /* && "${table}" != *..* ]] || { echo "refused: TABLE must be relative to KN_DIR, without .." >&2; exit 1; }
[[ "$(basename "${table}")" == "${want_table}" ]] || { echo "refused: step ${step} runs the table ${want_table}, not $(basename "${table}")" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
trj_out="${KN_OUT}/run2/trj/${label}"
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
[[ -d "${KN_OUT}/run2/trj/${tlabel}/tables" && "$(cd "$(dirname "${table}")" && pwd -P)" == "$(cd "${KN_OUT}/run2/trj/${tlabel}/tables" && pwd -P)" ]] || { echo "refused: the table is not in ${KN_OUT}/run2/trj/${tlabel}/tables" >&2; exit 1; }
[[ -f "${script}" ]] || { echo "refused: the task script is missing: ${script}" >&2; exit 1; }
[[ -z "${plugins}" || -f "${plugins}" ]] || { echo "refused: the plug-in file is missing: ${plugins}" >&2; exit 1; }
manifest="$(dirname "${table}")/tasks_trj_manifest.tsv"
[[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest} for the table" >&2; exit 1; }
[[ "$(awk -F'\t' '$1 == "provisional" { print $2 }' "${manifest}" | head -1)" == no ]] || { echo "refused: the table is PROVISIONAL (made without the presence table of --check-only)" >&2; exit 1; }
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" && $2 == b { print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" ]] || { echo "refused: the table $(basename "${table}") is not an output of ${manifest}" >&2; exit 1; }
[[ "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} differs from the manifest's ${mf_sha} (${manifest})" >&2; exit 1; }
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/trj_submissions logs
slog="log/trj_submissions/${stamp}__${step}.txt"
{ echo "# trj_submit ${stamp}: step ${step}, method ${method:-none}, table ${table}, table label ${tlabel}, label ${label} (${trj_out}), memory ${mem}, time ${tl}, list ${list:-none}, select ${select:-none}, plugins ${plugins:-none}, libraries ${libs[*]:-none}"
  echo "# table sha256 ${table_sha} = manifest ${manifest}"; } > "${slog}"
lib_path="$(IFS=:; echo "${libs[*]:-}")"; bind_ro="${KN_BIND_RO:-}"; extra_allowed="${KN_EXTRA_ALLOWED:-}"
for l in ${libs[@]+"${libs[@]}"}; do
  [[ -d "${l}" ]] || { echo "refused: --lib ${l} is not a folder" >&2; exit 1; }
  case "$(cd "${l}" && pwd -P)" in "$(pwd -P)"/*) ;; *) bind_ro="${bind_ro:+${bind_ro}:}${l}"; extra_allowed="${extra_allowed:+${extra_allowed}:}${l}" ;; esac
done
export KN_BIND_RO="${bind_ro}" KN_EXTRA_ALLOWED="${extra_allowed}" APPTAINERENV_R_LIBS="${lib_path}" APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2" APPTAINERENV_KN_TRJ_OUT="${trj_out}"
# ---- the R helpers (code hash, both static checks, task list, array pieces) run in ONE compute-node job; the login node runs none ----
# The files of both checks (rule 8; fix round after audit 2.6, finding 5): every R file the arrays, the single jobs and the preparation job source, directly or
# through another file (the same list in hpc/trj_job_submit.sh). Not listed: R/kn_tables_lib.R and R/kn_tables_v4.R, which only R/kn_task_common.R sources
# (stage-1 setup of the truth task); the split-guard check flags them as libraries with a reader, so naming them would refuse every submission. The _r0/_r1
# copies are never listed.
own=(R/kn_trj_lib.R R/kn_trj_plugins.R R/kn_trj_fc_plugins.R R/kn_trj_target.R R/kn_trj_task.R R/kn_trj_truth.R R/kn_trj_make_tasks.R R/kn_trj_units.R
     R/kn_trj_score.R R/kn_trj_score_lib.R R/kn_e2_lib.R R/kn_e2_fit.R R/kn_e2_forecast.R R/kn_run2_truth_lib.R R/kn_run2_lib.R R/kn_run2_arrays.R
     R/kn_measures.R R/kn_forecast_measures.R R/kn_boot_guard.R R/kn_guard.R R/kn_split_guard.R R/kn_task_common.R R/kn_build.R
     landscape/code/sim/sim_api.R landscape/code/sim/landscape/landscape.R landscape/code/sim/landscape/kn_landscape.R "${script}"
     hpc/trj_submit.sh hpc/trj_prep.sh hpc/trj_array_task.sh hpc/trj_job_submit.sh hpc/trj_job.sh)
mapfile -t own < <(printf '%s\n' "${own[@]}" | awk '!seen[$0]++')
prep_rel="log/trj_submissions/${stamp}__prep"; prep="${KN_DIR}/${prep_rel}"; mkdir -p "${prep}"
export KN_PREP_STEP="${step}" KN_PREP_TABLE="${table}" KN_PREP_METHOD="${method}" KN_PREP_LIST="${list}" KN_PREP_SELECT="${select}" KN_PREP_PLUGINS="${plugins}" \
       KN_PREP_DIR="${prep}" KN_PREP_OWN="${own[*]}" KN_PREP_CHECK=""
st_w=0
sbatch --wait --parsable --qos=xxlarge --time=00:30:00 --mem=8G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name=kn2_trj_prep \
  --output="${prep}/slurm.out" --error="${prep}/slurm.err" --export=ALL "${KN_DIR}/hpc/trj_prep.sh" >> "${slog}" || st_w=$?
[[ ${st_w} -eq 0 && -f "${prep}/prep.done" ]] || { echo "refused: the preparation job failed (exit ${st_w}); see ${prep}/slurm.err" >&2; exit 1; }
rd() { cat "${prep}/$1" 2>/dev/null || true; }
{ echo "## helpers written by the preparation job (sha256):"; rd helpers.sha256; } >> "${slog}"
st_h="$(rd hash.exit)"; hash_out="$(rd hash.out)"
{ echo "## code hash; stdout:"; echo "${hash_out}"; echo "## its stderr:"; rd hash.err; } >> "${slog}"
if [[ "${st_h}" != 0 ]]; then echo "refused: could not compute the code hash (exit ${st_h}):" >&2; rd hash.err >&2; exit 1; fi
code_hash="$(echo "${hash_out}" | head -1)"
[[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: the first line of the code hash output is not a sha256" >&2; exit 1; }
if [[ "${step}" == truth || "${step}" == units ]]; then
  [[ "$(echo "${hash_out}" | wc -l | tr -d ' ')" == 1 ]] || { echo "refused: the code hash output has more than one line" >&2; exit 1; }
else
  bad_line="$(echo "${hash_out}" | tail -n +2 | grep -Ev '^((runner|method) [0-9a-f]{64}|library ([0-9a-f]{64}|none|[^ ]+)|code_file [^ ]+)$' | head -1 || true)"
  [[ -z "${bad_line}" ]] || { echo "refused: an unexpected line in the code hash output: ${bad_line}" >&2; exit 1; }
fi
# ---- rule 8: both static checks (their output is read from the job) ----
st1="$(rd static.exit)"; st2="$(rd guard.exit)"; expected="$(rd guard.expected)"; out2="$(rd guard.out)"
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## files checked:"; rd checked_paths.txt; echo "## scripts/kn_static_check.sh:"; rd static.out; echo "exit ${st1}"; echo "## split-guard check R/kn_split_guard_check.R:"; echo "${out2}"; echo "exit ${st2}"
  echo "## split-guard check scanned ${scanned:-?} R file(s); ${expected} must be scanned"; } >> "${slog}"
if [[ "${st1}" != 0 || "${st2}" != 0 ]]; then echo "refused: a static check did not exit 0 (kn_static_check ${st1}, kn_split_guard_check ${st2}); see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
if [[ "${scanned:-0}" -eq 0 || "${scanned:-0}" -lt "${expected:-1}" ]]; then echo "refused: the split-guard check scanned ${scanned:-0} R file(s), fewer than the ${expected} named; see ${slog}" >&2; exit 1; fi
# ---- the list and the pieces ----
{ echo "## tasks (through the split guard):"; rd list.out; rd list.err; echo "## array pieces: stderr of R/kn_run2_arrays.R:"; rd pieces.err; } >> "${slog}"
[[ "$(rd list.exit)" == 0 ]] || { echo "refused: the task list could not be made:" >&2; rd list.err >&2; exit 1; }
list="$(sed -n 's/^all //p' "${prep}/list.out")"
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
{ echo "## estimate: tasks ${n_tasks} (step ${step}, method ${method:-none}), memory ${mem}, time ${tl}, cpu_hours ${cpu_est} (${spt} s per task assumed)"
  echo "## pieces (offset, --array, tasks):"; echo "${pieces}"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh   # the add-hours monitor in the user's HPC home (a tool, not data)
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_trj_${step}${method:+_${method}}"
export KN_TRJ_STEP="${step}" KN_TRJ_OUT="${trj_out}" KN_TABLE="${table}" KN_RUN2_KIND="${step}" KN_RUN2_METHOD="${method}" KN_RUN2_PLUGINS="${plugins}" \
       KN_MEM_TIER="${mem}" KN_FINAL_MEMORY="${final}" KN_CODE_HASH="${code_hash}" KN_SUPERSEDE="" KN_RUN2_LIBS="${lib_path}"
while IFS=$'\t' read -r offset alist n; do
  export KN_ARRAY_OFFSET="${offset}"
  array=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" \
    --job-name="${name}" --output="${KN_DIR}/logs/${name}_%A_%a.out" --error="${KN_DIR}/logs/${name}_%A_%a.err" --export=ALL "${KN_DIR}/hpc/trj_array_task.sh")
  now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
  printf '%s\t%s\tarray\t%s\t%s\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tcpu_hours %s\tcode_hash %s\ttable_sha256 %s\tlabel %s\n' "${array}" "${now_s}" "${table}" "${step}" "${method:-none}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${cpu_est}" "${code_hash}" "${table_sha}" "${label}" | tee -a log/trj_jobs.tsv >> "${slog}"
  if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${array}" 3) || [[ -z "${monitor}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\t%s\tof %s\n' "${now_s}" "${table}" "${array}" | tee -a log/trj_jobs.tsv >> "${slog}"
    echo "!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted. Submit it by hand:" >&2
    echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${array} 3" >&2
    exit 3
  fi
  printf '%s\t%s\tmonitor\t%s\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${table}" "${array}" | tee -a log/trj_jobs.tsv >> "${slog}"
done <<< "${pieces}"
cat "${slog}"
