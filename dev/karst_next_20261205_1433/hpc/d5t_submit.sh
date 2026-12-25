#!/usr/bin/env bash
# Submit the score array of D5-tab (step 2.6a of PLAN_Ver6 11.4, run in steps 2.6 and 2.7; PLAN 5 rule 8, 12, 13). A copy of
# hpc/d4b_submit.sh (stage 2b; not edited); changes: the score step is R/kn_d5t_score.R (code hash, chunk check), the array
# task hpc/d5t_array_task.sh, the table tasks_d5t_score_<stage>.tsv with d5t_score_tables_manifest_<stage>.tsv, the static
# checks name the D5-tab files, the L2 identity gate must pass first (hpc/d5_gate_check.sh KN_DIR/lib_d5_l2, exit 0; its output
# in the submission log), the split-guard count leaves out the files the checker skips by exact name (as
# hpc/d4b_job_submit_Ver2.sh), the Slurm output goes to DEST/log/ with DEST = <KN_OUT>/run2/d5t (never a login-node run), and
# the logs are log/d5t_submissions/ and log/d5t_jobs.tsv. A test hook (KN_D5T_ROOT, KN_D5_DESIGN_ROOT, KN_D5_IDENTITY_JOB) in
# the environment is refused. Run on the HPC login node through a login shell (it only submits):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/d5t_submit.sh TABLE --mem TIER [options]"'
#
#   TABLE        tasks_d5t_score_<stage>.tsv relative to KN_DIR (R/kn_d5t_make_score_table.R), compared with
#                d5t_score_tables_manifest_<stage>.tsv beside it (or --manifest FILE)
#   --mem TIER   the memory tier of every task (4G ... 1000G); start at 8G (fix round 1: stage 2's score arrays peaked at 638 MB on
#                the 4G tier, log/hpc_actual.md); a rerun of chunks that ran out of memory takes the next tier
#   --chunks LIST  chunk numbers (data sets); default: every chunk of TABLE
#   --time HH:MM:SS  time limit (default 12:00:00; at most 12:00:00)
#   --sec-per-chunk S  the seconds per chunk for the CPU-hour estimate line (default 60; replace it by the first array's sacct)
#   --final      only at 1000G: a chunk killed for memory is written to the final-failure list
#   --supersede  with --chunks: a score that no longer matches its inputs or code is renamed .superseded.<time> and rerun
#   --check PATH more files or folders for the two static checks
#   --manifest FILE  the manifest the table is compared with
#   --dry-run    everything except sbatch
# Order as hpc/d4b_submit.sh: refusals; the table against its manifest; the L2 gate; the code hash (R/kn_d5t_score.R
# --code-hash, exported as KN_CODE_HASH); both static checks (every R file named must be scanned, less the checker's skip list);
# the chunks against the table (R/kn_d5t_score.R --check); the pieces below 100,000 indices and 4,000 characters
# (R/kn_run2_arrays.R); each array (qos xxlarge, one data set per task, no throttle) with its own add-hours monitor (qos small,
# 3 days). The submission log holds the check outputs, the table's sha256, the code hash, the estimate line and the array ids.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
for v in KN_D5T_ROOT KN_D5_DESIGN_ROOT KN_D5_IDENTITY_JOB; do for p in "" APPTAINERENV_ SINGULARITYENV_; do
  n="${p}${v}"; [[ -z "${!n:-}" ]] || { echo "refused: ${n} is set (a test hook; unset it)" >&2; exit 1; }
done; done
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: d5t_submit.sh TABLE --mem TIER [--chunks LIST] [--time HH:MM:SS] [--sec-per-chunk S] [--final] [--supersede] [--check PATH]... [--manifest FILE] [--dry-run]"
table="${1:?${usage}}"; shift
mem=""; chunks=""; tl="12:00:00"; spc=60; final=""; supersede=""; dry=0; manifest=""; checks=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --mem) mem="${2:?}"; shift 2 ;; --chunks) chunks="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;;
    --sec-per-chunk) spc="${2:?}"; shift 2 ;; --final) final=1; shift ;; --supersede) supersede=1; shift ;;
    --check) checks+=("${2:?}"); shift 2 ;; --manifest) manifest="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
tiers=(4G 8G 16G 32G 64G 128G 256G 512G 1000G); idx_of() { local i; for i in "${!tiers[@]}"; do [[ "${tiers[$i]}" == "$1" ]] && { echo "$i"; return; }; done; echo -1; }
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
[[ -n "${mem}" && "$(idx_of "${mem}")" -ge 0 ]] || { echo "refused: --mem must be a tier (${tiers[*]})" >&2; exit 1; }
[[ "${chunks}" != *%* ]] || { echo "refused: a % throttle in --chunks (no throttle)" >&2; exit 1; }
[[ -z "${chunks}" || "${chunks}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --chunks must be a list of numbers" >&2; exit 1; }
[[ -z "${supersede}" || -n "${chunks}" ]] || { echo "refused: --supersede only with --chunks" >&2; exit 1; }
[[ -z "${final}" || "${mem}" == 1000G ]] || { echo "refused: --final only at the top tier 1000G" >&2; exit 1; }
[[ "${spc}" =~ ^[0-9]+$ ]] || { echo "refused: --sec-per-chunk must be a number" >&2; exit 1; }
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} ))
(( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
# ---- the table against its manifest ----
stg="$(basename "${table}" | sed -n 's/^tasks_d5t_score_\(cal\|d8\|de8\)\.tsv$/\1/p')"
[[ -n "${stg}" ]] || { echo "refused: ${table} is not a D5-tab score table (tasks_d5t_score_<stage>.tsv)" >&2; exit 1; }
[[ -n "${manifest}" ]] || manifest="$(dirname "${table}")/d5t_score_tables_manifest_${stg}.tsv"
[[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest} for the table (R/kn_d5t_make_score_table.R writes it)" >&2; exit 1; }
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" ]] || { echo "refused: the table $(basename "${table}") is not an output of ${manifest}" >&2; exit 1; }
[[ "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} differs from the manifest's ${mf_sha} (${manifest})" >&2; exit 1; }
dest="${KN_OUT}/run2/d5t"
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/d5t_submissions "${dest}/log"
slog="log/d5t_submissions/${stamp}__score_${stg}.txt"
errf="log/d5t_submissions/${stamp}__stderr.tmp"
echo "# d5t_submit ${stamp}: table ${table}, memory ${mem}, time ${tl}, chunks ${chunks:-all}" > "${slog}"
echo "# table sha256 ${table_sha} = manifest ${manifest}" >> "${slog}"
# ---- the L2 identity gate (note 8.1): no score of an L2 record before it passed ----
st_g=0; gate_out="$(bash hpc/d5_gate_check.sh "${KN_DIR}/lib_d5_l2" 2>&1)" || st_g=$?
{ echo "## hpc/d5_gate_check.sh"; echo "${gate_out}"; echo "exit ${st_g}"; } >> "${slog}"
if [[ ${st_g} -ne 0 ]]; then echo "refused: the L2 identity gate does not pass (hpc/d5_gate_check.sh exit ${st_g}); see ${slog}" >&2; echo "${gate_out}" >&2; exit 1; fi
# ---- code hash ----
st_h=0; hash_out="$(kn_rscript R/kn_d5t_score.R --code-hash 2> "${errf}")" || st_h=$?
{ echo "## code hash (R/kn_d5t_score.R --code-hash); stdout:"; echo "${hash_out}"; echo "## its stderr:"; cat "${errf}"; } >> "${slog}"
if [[ ${st_h} -ne 0 ]]; then echo "refused: could not compute the code hash (exit ${st_h}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; fi
[[ "$(echo "${hash_out}" | wc -l | tr -d ' ')" == 1 ]] || { echo "refused: the code hash output has more than one line" >&2; rm -f "${errf}"; exit 1; }
code_hash="${hash_out}"
[[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: the code hash output is not a sha256: ${code_hash}" >&2; rm -f "${errf}"; exit 1; }
# ---- rule 8: both static checks on the score step's files ----
own=(R/kn_d5t_score.R R/kn_d5t_score_lib.R R/kn_d4b_score_lib.R R/kn_d4_score_lib.R R/kn_d5t_make_score_table.R R/kn_d5t_tie_lib.R R/kn_measures.R
     R/kn_run2_lib.R R/kn_run2_arrays.R R/kn_split_guard.R R/kn_e2_lib.R R/kn_d2_lib.R R/kn_d5_lib.R hpc/d5t_submit.sh hpc/d5t_array_task.sh hpc/d5_gate_check.sh)
paths=("${own[@]}" ${checks[@]+"${checks[@]}"})
r_paths=(); for p in "${paths[@]}"; do if [[ -d "${p}" || "${p}" == *.R || "${p}" == *.r ]]; then r_paths+=("${p}"); fi; done
echo "## scripts/kn_static_check.sh ${paths[*]}" >> "${slog}"
st1=0; out1="$(bash scripts/kn_static_check.sh "${paths[@]}" 2>&1)" || st1=$?
{ echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; } >> "${slog}"
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
[[ -n "${skip_list}" ]] || { echo "refused: cannot read .KSG_CHECK_SKIP from R/kn_split_guard_check.R" >&2; exit 1; }
n_expected=0; for p in "${r_paths[@]}"; do if [[ -f "${p}" ]] && ! grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_expected=$(( n_expected + 1 )); fi; done
{ echo "${out2}"; echo "exit ${st2}"; echo "## split-guard check scanned ${scanned:-?} R file(s); ${n_expected} R file(s) named directly and not on the checker's exact-name skip list"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 ]]; then echo "refused: a static check did not exit 0 (kn_static_check ${st1}, kn_split_guard_check ${st2}); see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
if [[ "${scanned:-0}" -eq 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: the split-guard check scanned ${scanned:-0} R file(s), fewer than the ${n_expected} named; see ${slog}" >&2; exit 1; fi
# ---- chunks against the table (through the split guard), then the pieces ----
st_c=0; chk="$(kn_rscript R/kn_d5t_score.R --check "${table}" "${chunks:-all}" 2> "${errf}")" || st_c=$?
{ echo "## chunks against the table (R/kn_d5t_score.R --check): stdout:"; echo "${chk}"; echo "## its stderr:"; cat "${errf}"; } >> "${slog}"
if [[ ${st_c} -ne 0 ]]; then echo "refused: the chunks are not chunks of the table (exit ${st_c}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; fi
chunks="$(echo "${chk}" | sed -n 's/^all //p')"
[[ "${chunks}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: no chunk list from the check" >&2; rm -f "${errf}"; exit 1; }
n_tasks="$(expand_list "${chunks}" | sort -u | wc -l | tr -d ' ')"
st_p=0; pieces="$(kn_rscript R/kn_run2_arrays.R "${chunks}" 2> "${errf}")" || st_p=$?
{ echo "## array pieces: stderr of R/kn_run2_arrays.R:"; cat "${errf}"; } >> "${slog}"
if [[ ${st_p} -ne 0 ]]; then echo "refused: the chunks could not be cut (exit ${st_p}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; fi
rm -f "${errf}"
[[ -n "${pieces}" ]] || { echo "refused: no array piece" >&2; exit 1; }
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
cpu_est="$(awk -v n="${n_tasks}" -v s="${spc}" 'BEGIN { printf "%.1f", n * s / 3600 }')"
{
  echo "## estimate: tasks ${n_tasks} (one data set each), memory ${mem}, time ${tl}, cpu_hours ${cpu_est} (${spc} s per chunk assumed)"
  echo "## pieces (offset, --array, tasks):"; echo "${pieces}"
} >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh   # the add-hours monitor in the user's HPC home (a tool, not data)
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn3_d5t_score_${stg}"
while IFS=$'\t' read -r offset alist n; do
  array=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" \
    --job-name="${name}" --output="${dest}/log/${name}_%A_%a.out" --error="${dest}/log/${name}_%A_%a.err" \
    --export=ALL,KN_TABLE="${table}",KN_ARRAY_OFFSET="${offset}",KN_MEM_TIER="${mem}",KN_FINAL_MEMORY="${final}",KN_CODE_HASH="${code_hash}",KN_SUPERSEDE="${supersede}" \
    "${KN_DIR}/hpc/d5t_array_task.sh")
  now_s="$(date --iso-8601=seconds)"
  printf '%s\t%s\tarray\t%s\tscore/karst\t%s\t%s\t%s\tmem %s\ttime %s\tcpu_hours %s\tcode_hash %s\ttable_sha256 %s\n' "${array}" "${now_s}" "${table}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${cpu_est}" "${code_hash}" "${table_sha}" | tee -a log/d5t_jobs.tsv >> "${slog}"
  if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${array}" 3) || [[ -z "${monitor}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\t%s\tof %s\n' "${now_s}" "${table}" "${array}" | tee -a log/d5t_jobs.tsv >> "${slog}"
    echo "!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted. Submit it by hand:" >&2
    echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${array} 3" >&2
    exit 3
  fi
  printf '%s\t%s\tmonitor\t%s\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${table}" "${array}" | tee -a log/d5t_jobs.tsv >> "${slog}"
done <<< "${pieces}"
cat "${slog}"
