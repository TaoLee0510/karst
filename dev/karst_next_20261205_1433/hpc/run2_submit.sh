#!/usr/bin/env bash
# Submit one stage-2 array group (step RUN-2; PLAN_Ver5 5 rule 8, 12, 13). Run on the HPC login node through a login shell:
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/run2_submit.sh KIND TABLE --report R.env [options]"'
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/run2_submit.sh KIND TABLE --pilot --method M --array LIST --mem TIER [options]"'
#
#   KIND      fit | forecast | truth
#   TABLE     task table relative to KN_DIR (R/kn_run2_make_tables.R: results/run2/tables/tasks_run2_*.tsv)
#   --report  a group's .env of R/kn_run2_resources.R (KN_KIND, KN_METHOD, KN_TABLE, KN_TASKS, KN_MEM, KN_TIME, KN_CPU_HOURS,
#             KN_VERDICT); nothing is typed by hand. Its verdict must be "ok", its kind and table must match.
#   --pilot   (E3 F9) the pilot itself, which has no report yet: --method, --array (the pilot's task numbers) and --mem are
#             required, --time is optional (default 12:00:00). Differences from a report submission: no report and no
#             verdict; the memory tier and time limit are given, not computed; the CPU-hour line is an upper bound (tasks x
#             time limit); the submission is marked "pilot" in the logs. Everything else is the same: the table check, both
#             static checks, the code hash, the cutting, one add-hours monitor per array. Pilot rows are production rows and
#             are kept (a later submission of their group skips them). Size cap: --max-tasks N (default 2000, E3 R6);
#             a pilot with more tasks is refused.
#   --plugins FILE   the plug-in file (fit and forecast; R/kn_run2_stub.R is refused unless KN_RUN2_ALLOW_STUB=1)
#   --array LIST     task numbers (not Slurm indices); with a report: inside its KN_TASKS (default: all of them)
#   --mem TIER       with --array: a rerun above the report's tier (fits: 128G, 256G, 512G or 1000G, Tao's ladder); with --pilot: the tier
#   --final          only at 1000G: a killed task records a failed row (below 1000G nothing is recorded as failed)
#   --supersede      with --array: a result that no longer matches is renamed .superseded.<time> and rerun
#   --check PATH     more files or folders for the two static checks (default: the runner's own files, the plug-in file and
#                    every code file the plug-in registers, E3 F3)
#   --exclude-path PATH   an exclusion from the path check (scripts/kn_static_check.sh), by exact path, reason in the package log
#   --exclude-guard PATH  an exclusion from the split-guard check (R/kn_split_guard_check.R), by exact path, reason in the package
#                    log (E3 F17: two lists). R/tests/test_kn_measures.R is always in the second list (D1 log; D3 F19)
#   --lib PATH       an R library the plug-in needs (R_LIBS of the tasks AND of the code hash; read-only bind when outside KN_DIR)
#   --no-require-nodes  (fit only) do not stop a two-time-point fit whose node file is missing. Default for kind fit: required
#                    (E3 F8); series rows are not touched by it
#   --manifest FILE  the manifest the table is compared with (default: run2_tables_manifest.tsv beside the table); a table that
#                    is not in it, or whose sha256 differs, is refused (E3 F7)
#   --dry-run        everything except sbatch: the checks, the hash and the pieces are written to the submission log
# Order: refusals (above; --time at most 12:00:00; no % throttle); the table's sha256 against the manifest; the --lib settings;
# the array's code hash (R/kn_run2_code_hash.R, under the same R_LIBS as the tasks; it also lists the plug-in's code files);
# both static checks on the runner's files, the plug-in file and its code files (both exit 0, and the split-guard check must
# have scanned at least one file, E3 F19); the task numbers checked against the table (kind and method) and cut into arrays
# below 100,000 indices and 4,000 characters (R/kn_run2_arrays.R); each array (qos xxlarge, one task per row, no throttle) with
# its own add-hours monitor (qos small, 3 days). The submission log log/run2_submissions/<time>__<kind>__<method>.txt holds the
# check outputs and counts, the table's sha256, the estimate line (tasks, memory, time, CPU-hours) and the array ids;
# log/run2_jobs.tsv one line per array and monitor.
# Based on hpc/submit_postmaint.sh (sha256 6e35957f..., not edited); the maintenance rules are void (Tao, 2026-12-11).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: run2_submit.sh KIND TABLE (--report FILE.env | --pilot --method M --array LIST --mem TIER [--time HH:MM:SS] [--max-tasks N]) [--plugins FILE] [--array LIST] [--mem TIER] [--final] [--supersede] [--check PATH]... [--exclude-path PATH]... [--exclude-guard PATH]... [--lib PATH]... [--no-require-nodes] [--manifest FILE] [--dry-run]"
kind="${1:?${usage}}"; table="${2:?${usage}}"; shift 2
report=""; plugins=""; array_list=""; mem_override=""; final=""; supersede=""; dry=0; require_nodes=1; pilot=0; pilot_method=""; pilot_time="12:00:00"; manifest=""; max_tasks=2000
checks=(); ex_path=(); ex_guard=(R/tests/test_kn_measures.R); libs=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --report) report="${2:?}"; shift 2 ;; --plugins) plugins="${2:?}"; shift 2 ;; --array) array_list="${2:?}"; shift 2 ;;
    --mem) mem_override="${2:?}"; shift 2 ;; --final) final=1; shift ;; --supersede) supersede=1; shift ;;
    --check) checks+=("${2:?}"); shift 2 ;; --exclude-path) ex_path+=("${2:?}"); shift 2 ;; --exclude-guard) ex_guard+=("${2:?}"); shift 2 ;;
    --lib) libs+=("${2:?}"); shift 2 ;; --no-require-nodes) require_nodes=""; shift ;; --manifest) manifest="${2:?}"; shift 2 ;;
    --pilot) pilot=1; shift ;; --method) pilot_method="${2:?}"; shift 2 ;; --time) pilot_time="${2:?}"; shift 2 ;;
    --max-tasks) max_tasks="${2:?}"; shift 2 ;;
    --dry-run) dry=1; shift ;;
    --exclude) echo "refused: --exclude is replaced by --exclude-path and --exclude-guard (two lists)" >&2; exit 2 ;;
    --require-nodes) shift ;;   # the default for kind fit
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
[[ "${kind}" == fit || "${kind}" == forecast || "${kind}" == truth ]] || { echo "refused: KIND must be fit, forecast or truth" >&2; exit 1; }
[[ "${kind}" == fit ]] || require_nodes=""
tiers=(4G 8G 16G 32G 64G 128G 256G 512G 1000G); idx_of() { local i; for i in "${!tiers[@]}"; do [[ "${tiers[$i]}" == "$1" ]] && { echo "$i"; return; }; done; echo -1; }
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
[[ "${array_list}" != *%* ]] || { echo "refused: a % throttle in --array (no throttle)" >&2; exit 1; }
[[ -z "${supersede}" || -n "${array_list}" ]] || { echo "refused: --supersede only with --array" >&2; exit 1; }
if [[ ${pilot} == 1 ]]; then
  [[ -z "${report}" ]] || { echo "refused: --pilot takes no --report" >&2; exit 1; }
  [[ -n "${pilot_method}" && -n "${array_list}" && -n "${mem_override}" ]] || { echo "refused: --pilot needs --method, --array and --mem" >&2; exit 1; }
  [[ "${kind}" != truth || "${pilot_method}" == truth ]] || { echo "refused: the method of kind truth is truth" >&2; exit 1; }
  [[ "$(idx_of "${mem_override}")" -ge 0 ]] || { echo "refused: --mem ${mem_override} is not a tier (${tiers[*]})" >&2; exit 1; }
  method="${pilot_method}"; mem="${mem_override}"; tl="${pilot_time}"; cpu_h=""; rep_tasks="${array_list}"; rep_n=""; basis="pilot"
else
  [[ -z "${pilot_method}" ]] || { echo "refused: --method only with --pilot (a report names its method)" >&2; exit 1; }
  [[ -n "${report}" && -f "${report}" ]] || { echo "refused: --report FILE.env (R/kn_run2_resources.R) is required (or --pilot)" >&2; exit 1; }
  getv() { grep "^$1=" "${report}" | head -1 | cut -d= -f2- || true; }
  for k in KN_KIND KN_METHOD KN_TABLE KN_TASKS KN_MEM KN_TIME KN_CPU_HOURS KN_VERDICT KN_N_TASKS; do grep -q "^${k}=" "${report}" || { echo "refused: the report lacks ${k}" >&2; exit 1; }; done
  [[ "$(getv KN_VERDICT)" == ok ]] || { echo "refused: the report's verdict is $(getv KN_VERDICT), not ok" >&2; exit 1; }
  [[ "$(getv KN_KIND)" == "${kind}" ]] || { echo "refused: the report is for kind $(getv KN_KIND), not ${kind}" >&2; exit 1; }
  [[ "$(getv KN_TABLE)" == "${table}" ]] || { echo "refused: the report is for table $(getv KN_TABLE), not ${table}" >&2; exit 1; }
  method="$(getv KN_METHOD)"; mem="$(getv KN_MEM)"; tl="$(getv KN_TIME)"; cpu_h="$(getv KN_CPU_HOURS)"; rep_tasks="$(getv KN_TASKS)"; rep_n="$(getv KN_N_TASKS)"; basis="$(getv KN_BASIS)"
  [[ "$(idx_of "${mem}")" -ge 0 ]] || { echo "refused: the report's memory ${mem} is not a tier" >&2; exit 1; }
  if [[ -n "${mem_override}" ]]; then
    [[ -n "${array_list}" ]] || { echo "refused: --mem only with --array (a rerun)" >&2; exit 1; }
    [[ "$(idx_of "${mem_override}")" -ge 0 ]] || { echo "refused: --mem ${mem_override} is not a tier (${tiers[*]})" >&2; exit 1; }
    [[ "$(idx_of "${mem_override}")" -gt "$(idx_of "${mem}")" ]] || { echo "refused: --mem ${mem_override} is not above the report's tier ${mem}" >&2; exit 1; }
    if [[ "${kind}" == fit ]]; then case "${mem_override}" in 128G|256G|512G|1000G) ;; *) echo "refused: a fit is rerun on Tao's ladder 128G, 256G, 512G, 1000G only" >&2; exit 1 ;; esac; fi
    mem="${mem_override}"
  fi
  if [[ -n "${array_list}" ]]; then
    outside="$(comm -23 <(expand_list "${array_list}" | sort -u) <(expand_list "${rep_tasks}" | sort -u) | head -3 | paste -sd, -)"
    [[ -z "${outside}" ]] || { echo "refused: --array holds tasks outside the report's group (${outside}, ...)" >&2; exit 1; }
  else array_list="${rep_tasks}"; fi
fi
if [[ "${kind}" != truth ]]; then
  [[ -n "${plugins}" && -f "${plugins}" ]] || { echo "refused: --plugins FILE is required for ${kind}" >&2; exit 1; }
  if [[ "$(basename "${plugins}")" == *stub* ]]; then
    [[ "${KN_RUN2_ALLOW_STUB:-0}" == 1 ]] || { echo "refused: ${plugins} is the stub (tests only); set KN_RUN2_ALLOW_STUB=1 only for a test" >&2; exit 1; }
    ex_guard+=("${plugins}")   # rule 9, split-guard check only: the stub reads nothing itself; its one readRDS is the planted guard probe (log/RUN2.md)
  fi
fi
[[ -z "${final}" || "${mem}" == 1000G ]] || { echo "refused: --final only at the top tier 1000G" >&2; exit 1; }
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} ))
(( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
n_tasks="$(expand_list "${array_list}" | sort -u | wc -l | tr -d ' ')"
if [[ ${pilot} == 1 ]]; then
  [[ "${max_tasks}" =~ ^[0-9]+$ ]] || { echo "refused: --max-tasks must be a number" >&2; exit 1; }
  (( n_tasks <= max_tasks )) || { echo "refused: the pilot has ${n_tasks} tasks, above its cap ${max_tasks} (--max-tasks; E3 R6)" >&2; exit 1; }
fi
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
# ---- the table against its manifest (E3 F7) ----
[[ -n "${manifest}" ]] || manifest="$(dirname "${table}")/run2_tables_manifest.tsv"
[[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest} for the table (R/kn_run2_make_tables.R writes it; --manifest FILE for another table)" >&2; exit 1; }
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" ]] || { echo "refused: the table $(basename "${table}") is not an output of ${manifest}" >&2; exit 1; }
[[ "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} differs from the manifest's ${mf_sha} (${manifest})" >&2; exit 1; }
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/run2_submissions logs results
slog="log/run2_submissions/${stamp}__${kind}__${method}.txt"
{
  echo "# run2_submit ${stamp}: kind ${kind}, method ${method}, table ${table}, $([[ ${pilot} == 1 ]] && echo "PILOT (no report)" || echo "report ${report}"), plugins ${plugins:-none}"
  echo "# table sha256 ${table_sha} = manifest ${manifest}"
  echo "# require nodes: ${require_nodes:-0}; libraries: ${libs[*]:-none}"
} > "${slog}"
# ---- the --lib settings, before the code hash: the hash is taken under the R_LIBS the tasks use (D2 log 7) ----
lib_path="$(IFS=:; echo "${libs[*]:-}")"
bind_ro="${KN_BIND_RO:-}"; extra_allowed="${KN_EXTRA_ALLOWED:-}"
for l in ${libs[@]+"${libs[@]}"}; do
  [[ -d "${l}" ]] || { echo "refused: --lib ${l} is not a folder" >&2; exit 1; }
  case "$(cd "${l}" && pwd -P)" in "$(pwd -P)"/*) ;; *) bind_ro="${bind_ro:+${bind_ro}:}${l}"; extra_allowed="${extra_allowed:+${extra_allowed}:}${l}" ;; esac
done
export KN_BIND_RO="${bind_ro}" KN_EXTRA_ALLOWED="${extra_allowed}" APPTAINERENV_R_LIBS="${lib_path}" \
       APPTAINERENV_KN_RUN2_KIND="${kind}" APPTAINERENV_KN_RUN2_METHOD="${method}"
# ---- code hash; the plug-in's code files ----
# E3 R3: the parsed output (stdout) is kept apart from messages and warnings (stderr, written to the log), and every line is
# validated: line 1 the hash; then "runner|method|library <hash or none>" and "code_file <path>" lines only.
errf="log/run2_submissions/${stamp}__stderr.tmp"
st_h=0; hash_out="$(kn_rscript R/kn_run2_code_hash.R "${kind}" "${method:--}" "${plugins:--}" 2> "${errf}")" || st_h=$?
{ echo "## code hash (under R_LIBS=${lib_path:-none}); stdout:"; echo "${hash_out}"; echo "## its stderr:"; cat "${errf}"; } >> "${slog}"
if [[ ${st_h} -ne 0 ]]; then echo "refused: could not compute the code hash (exit ${st_h}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; fi
code_hash="$(echo "${hash_out}" | head -1)"
[[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: the first line of the code hash output is not a sha256: ${code_hash}" >&2; rm -f "${errf}"; exit 1; }
if [[ "${kind}" != truth ]]; then
  bad_line="$(echo "${hash_out}" | tail -n +2 | grep -Ev '^((runner|method) [0-9a-f]{64}|library ([0-9a-f]{64}|none|[^ ]+)|code_file [^ ]+)$' | head -1 || true)"
  [[ -z "${bad_line}" ]] || { echo "refused: an unexpected line in the code hash output: ${bad_line}" >&2; rm -f "${errf}"; exit 1; }
else
  [[ "$(echo "${hash_out}" | wc -l | tr -d ' ')" == 1 ]] || { echo "refused: the truth code hash output has more than one line" >&2; rm -f "${errf}"; exit 1; }
fi
code_files=(); while read -r tag f; do [[ "${tag}" == code_file ]] && code_files+=("${f}"); done <<< "${hash_out}"
# ---- rule 8: both static checks on the runner files, the plug-in file and its code files ----
own=(R/kn_run2_lib.R R/kn_run2_task.R R/kn_run2_truth.R R/kn_run2_truth_lib.R R/kn_run2_truth_counts.R R/kn_run2_make_tables.R R/kn_run2_missing.R
     R/kn_run2_resources.R R/kn_run2_arrays.R R/kn_run2_code_hash.R hpc/run2_array_task.sh hpc/run2_submit.sh hpc/run2_missing_rows.sh
     R/kn_measures.R)   # E3 R5: sourced by the truth, table and count scripts
# R/kn_forecast_measures.R is sourced by no runner script (E4's scripts will); it is checked whenever it is present (E3 R5)
[[ -f R/kn_forecast_measures.R ]] && own+=(R/kn_forecast_measures.R)
paths=("${own[@]}"); [[ -n "${plugins}" ]] && paths+=("${plugins}"); paths+=(${code_files[@]+"${code_files[@]}"}) ; paths+=(${checks[@]+"${checks[@]}"})
mapfile -t paths < <(printf '%s\n' "${paths[@]}" | awk '!seen[$0]++')
xp=(); for e in ${ex_path[@]+"${ex_path[@]}"}; do xp+=(--exclude "${e}"); done
xg=(); for e in "${ex_guard[@]}"; do xg+=(--exclude "${e}"); done
r_paths=(); for p in "${paths[@]}"; do if [[ -d "${p}" || "${p}" == *.R || "${p}" == *.r ]]; then r_paths+=("${p}"); fi; done
{
  echo "# exclusions of the path check (rule 9, reasons in the package logs): ${ex_path[*]:-none}"
  echo "# exclusions of the split-guard check (rule 9, reasons in the package logs): ${ex_guard[*]}"
  echo "## scripts/kn_static_check.sh ${paths[*]}"
} >> "${slog}"
st1=0; out1="$(bash scripts/kn_static_check.sh ${xp[@]+"${xp[@]}"} "${paths[@]}" 2>&1)" || st1=$?
{ echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; } >> "${slog}"
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" "${xg[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "${out2}"; echo "exit ${st2}"; echo "## split-guard check scanned ${scanned:-?} R file(s) of ${#r_paths[@]} path(s) given"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 ]]; then echo "refused: a static check did not exit 0 (kn_static_check ${st1}, kn_split_guard_check ${st2}); see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
# E3 F19: a path that the check does not find is skipped silently ("scanned 0", exit 0). Every R file named (not a folder, not
# excluded) must have been scanned; at least one file in all.
n_expected=0; for p in "${r_paths[@]}"; do [[ -f "${p}" ]] || continue; skip=0; for e in "${ex_guard[@]}"; do [[ "${p}" == "${e}" ]] && skip=1; done; n_expected=$(( n_expected + 1 - skip )); done
echo "## split-guard check: ${n_expected} R file(s) named directly and not excluded" >> "${slog}"
if [[ ${#r_paths[@]} -gt 0 && ( "${scanned:-0}" -eq 0 || "${scanned:-0}" -lt ${n_expected} ) ]]; then echo "refused: the split-guard check scanned ${scanned:-0} R file(s), fewer than the ${n_expected} named (E3 F19); see ${slog}" >&2; exit 1; fi
# ---- tasks against the table, and the pieces ----
st_p=0; pieces="$(kn_rscript R/kn_run2_arrays.R "${array_list}" "${table}" "${kind}" "${method}" 2> "${errf}")" || st_p=$?
{ echo "## array pieces: stderr of R/kn_run2_arrays.R:"; cat "${errf}"; } >> "${slog}"
if [[ ${st_p} -ne 0 ]]; then echo "refused: the tasks do not fit the table or could not be cut (exit ${st_p}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; fi
rm -f "${errf}"
[[ -n "${pieces}" ]] || { echo "refused: no array piece" >&2; exit 1; }
# E3 R3: every piece line is "<offset> TAB <array list> TAB <count>", the list within the limits, the counts adding up to the
# tasks; checked for all lines before the first sbatch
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
if [[ ${pilot} == 1 ]]; then cpu_est="at most $(( n_tasks * secs / 3600 )) (pilot: tasks x time limit)"
else cpu_est="$(awk -v c="${cpu_h}" -v n="${n_tasks}" -v N="${rep_n}" 'BEGIN { printf "%.1f", (N > 0 ? c * n / N : c) }')"; fi
{
  echo "## estimate: tasks ${n_tasks}, memory ${mem}, time ${tl}, cpu_hours ${cpu_est} ($([[ ${pilot} == 1 ]] && echo "pilot" || echo "report ${cpu_h} for ${rep_n} tasks; ${basis}"))"
  echo "## pieces (offset, --array, tasks):"; echo "${pieces}"
} >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh   # the add-hours monitor in the user's HPC home (a tool, not data)
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_${kind}_${method}"
mode="$([[ ${pilot} == 1 ]] && echo pilot || echo report)"
while IFS=$'\t' read -r offset alist n; do
  array=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" \
    --job-name="${name}" --output="${KN_DIR}/logs/${name}_%A_%a.out" --error="${KN_DIR}/logs/${name}_%A_%a.err" \
    --export=ALL,KN_TABLE="${table}",KN_ARRAY_OFFSET="${offset}",KN_RUN2_KIND="${kind}",KN_RUN2_METHOD="${method}",KN_RUN2_PLUGINS="${plugins}",KN_MEM_TIER="${mem}",KN_FINAL_MEMORY="${final}",KN_CODE_HASH="${code_hash}",KN_SUPERSEDE="${supersede}",KN_RUN2_REQUIRE_NODES="${require_nodes}",KN_RUN2_LIBS="${lib_path}",KN_BIND_RO="${bind_ro}",KN_EXTRA_ALLOWED="${extra_allowed}" \
    "${KN_DIR}/hpc/run2_array_task.sh")
  now_s="$(date --iso-8601=seconds)"
  printf '%s\t%s\tarray\t%s\t%s/%s\t%s\t%s\t%s\tmem %s\ttime %s\tcpu_hours %s\tcode_hash %s\treport %s\ttable_sha256 %s\tmode %s\n' "${array}" "${now_s}" "${table}" "${kind}" "${method}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${cpu_est}" "${code_hash}" "${report:-none}" "${table_sha}" "${mode}" | tee -a log/run2_jobs.tsv >> "${slog}"
  if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${array}" 3) || [[ -z "${monitor}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\t%s\tof %s\n' "${now_s}" "${table}" "${array}" | tee -a log/run2_jobs.tsv >> "${slog}"
    echo "!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted. Submit it by hand:" >&2
    echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${array} 3" >&2
    exit 3
  fi
  printf '%s\t%s\tmonitor\t%s\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${table}" "${array}" | tee -a log/run2_jobs.tsv >> "${slog}"
done <<< "${pieces}"
cat "${slog}"
