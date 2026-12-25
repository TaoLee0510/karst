#!/usr/bin/env bash
# Submit one L2d fit array (stage 3 of line L2d; design/D2d_PLUGIN_r2.md 3.1, 3.2, 10). Run on the HPC login node through a login shell; it only submits, the fits run on compute nodes:
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_form_submit_Ver2.sh TABLE --label l2d_s3_<date> --nodes DIR --array LIST --mem TIER [options]"'
#   TABLE        a task table of R/kn_l2d_pilot_select.R tasks: results_hpc/l2d/<label>/tables/tasks_l2d_{check,modes,pilot}.tsv (relative to KN_DIR), with run2_tables_manifest.tsv beside it
#   --label      l2d_s3_<date>: the one label of stage 3 (the date of the first array); fits go to results_hpc/l2d/<label>/fits/karst/<rate_id>/, never to the stage-2 folder
#   --nodes      stage 2's node folder (truth objects' node files; KN_RUN2_NODES), read only
#   --array      task numbers of the table (not Slurm indices), e.g. 1-90 or 1-30,61-90; no % throttle
#   --mem        memory tier, one of 4G .. 1000G; a rerun after an out-of-memory goes on Tao's ladder 128G, 256G, 512G, 1000G (hpc/env.sh KN_TIERS)
#   --time       HH:MM:SS at most 12:00:00 (default 12:00:00)
#   --constraint a Slurm feature (the kind of node an identity task needs: note 4.1, item 7), passed to sbatch --constraint
#   --final      only at 1000G: a killed task records a failed row (below 1000G nothing is recorded as failed)
#   --supersede  a result that no longer matches is renamed .superseded.<time> and rerun
#   --after JOBID  the array starts after JOBID ended with exit 0 (sbatch --dependency=afterok)
#   --estimate TEXT  the line of the estimate (tasks, memory, wall time, CPU hours, how it was made); it is appended to log/L2D_hpc_estimates.md before sbatch
#   --dry-run    everything except sbatch
# Per task: qos xxlarge, one CPU, one fit; one add-hours monitor (qos small, 3 days) per array. Job name kn2_l2d_fit_<check|modes|pilot>. Based on hpc/run2_submit.sh (not edited): the table against
# its manifest, the array's code hash (R/kn_run2_code_hash.R, under the study library's R_LIBS), both static checks (kn_static_check.sh and the split-guard check, which must have scanned
# every file named), the task numbers against the table, the cut into arrays below 100,000 indices and 4,000 characters. The submission log is log/L2d_s3/submissions/<time>__<tag>.txt;
# log/L2d_s3/jobs.tsv holds one line per array and monitor. Nothing is submitted by this file's author: step 3.7 (RED) runs it after the audit.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_form_submit_Ver2.sh TABLE --label l2d_s3_<date> --nodes DIR --array LIST --mem TIER [--time HH:MM:SS] [--constraint FEATURE] [--final] [--supersede] [--after JOBID] [--estimate TEXT] [--dry-run]"
table="${1:?${usage}}"; shift
label=""; nodes=""; array_list=""; mem=""; tl="12:00:00"; constraint=""; final=""; supersede=""; after=""; estimate=""; dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --nodes) nodes="${2:?}"; shift 2 ;; --array) array_list="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;;
    --constraint) constraint="${2:?}"; shift 2 ;; --final) final=1; shift ;; --supersede) supersede=1; shift ;; --after) after="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;;
    --dry-run) dry=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${label}" =~ ^l2d_s3_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label must be l2d_s3_<date> (${usage})" >&2; exit 1; }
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
case "${table}" in "results_hpc/l2d/${label}/tables/tasks_l2d_"*.tsv) ;; *) echo "refused: the table must be results_hpc/l2d/${label}/tables/tasks_l2d_<check|modes|pilot>.tsv (relative to KN_DIR)" >&2; exit 1 ;; esac
tag="$(basename "${table}" .tsv)"; tag="${tag#tasks_l2d_}"; [[ "${tag}" =~ ^(check|modes|pilot)$ ]] || { echo "refused: the table's tag ${tag} is not check, modes or pilot" >&2; exit 1; }
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
[[ -d "${KN_DIR}/lib_l2d_form/karst" ]] || { echo "refused: lib_l2d_form is not built (hpc/l2d_form_build_Ver2.sh)" >&2; exit 1; }
[[ -d "${nodes}" ]] || { echo "refused: the node folder ${nodes} is not a folder" >&2; exit 1; }
nodes_abs="$(cd "${nodes}" && pwd -P)"
# ---- the table against its manifest ----
manifest="$(dirname "${table}")/run2_tables_manifest.tsv"; [[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest}" >&2; exit 1; }
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" && "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} is not the manifest's (${mf_sha:-none}; ${manifest})" >&2; exit 1; }
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_s3"; mkdir -p "${logd}/submissions" "${logd}/slurm" logs "results_hpc/l2d/${label}"
slog="${logd}/submissions/${stamp}__${tag}.txt"
{ echo "# l2d_form_submit ${stamp}: table ${table}, label ${label}, array ${array_list}, memory ${mem}, time ${tl}, constraint ${constraint:-none}, nodes ${nodes_abs}"; echo "# table sha256 ${table_sha} = manifest ${manifest}"; } > "${slog}"
# ---- code hash (under the study library, as the tasks) ----
export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_form" APPTAINERENV_KN_RUN2_KIND="fit" APPTAINERENV_KN_RUN2_METHOD="karst"
errf="${logd}/submissions/${stamp}__stderr.tmp"
st_h=0; hash_out="$(kn_rscript R/kn_run2_code_hash.R fit karst R/kn_l2d_form_plugins_Ver2.R 2> "${errf}")" || st_h=$?
{ echo "## code hash (R_LIBS=${KN_DIR}/lib_l2d_form); stdout:"; echo "${hash_out}"; echo "## its stderr:"; cat "${errf}"; } >> "${slog}"
[[ ${st_h} -eq 0 ]] || { echo "refused: could not compute the code hash (exit ${st_h}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; }
code_hash="$(echo "${hash_out}" | head -1)"; [[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: the first line of the code hash output is not a sha256: ${code_hash}" >&2; rm -f "${errf}"; exit 1; }
bad_line="$(echo "${hash_out}" | tail -n +2 | grep -Ev '^((runner|method) [0-9a-f]{64}|library ([0-9a-f]{64}|none|[^ ]+)|code_file [^ ]+)$' | head -1 || true)"
[[ -z "${bad_line}" ]] || { echo "refused: an unexpected line in the code hash output: ${bad_line}" >&2; rm -f "${errf}"; exit 1; }
code_files=(); while read -r t f; do [[ "${t}" == code_file ]] && code_files+=("${f}"); done <<< "${hash_out}"
# ---- both static checks on the runner's files, the plug-in, its code files and the L2d files ----
own=(R/kn_run2_lib.R R/kn_run2_task.R R/kn_run2_code_hash.R R/kn_run2_arrays.R R/kn_measures.R R/kn_l2d_form_plugins_Ver2.R R/kn_l2d_form_checks_Ver2.R R/kn_l2d_pilot_select.R R/kn_l2d_pilot_size.R R/kn_l2d_pilot_score_Ver2.R
     hpc/l2d_form_array_task_Ver2.sh hpc/l2d_form_submit_Ver2.sh hpc/l2d_form_job_Ver2.sh hpc/l2d_form_job_submit_Ver2.sh hpc/l2d_form_build_Ver2.sh)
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
line="- ${stamp} kn2_l2d_fit_${tag}: ${n_tasks} tasks (table $(basename "${table}"), ${array_list}), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"
{ echo "## estimate: ${line#- }"; echo "## pieces (offset, --array, tasks):"; echo "${pieces}"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_l2d_fit_${tag}"
con=(); [[ -n "${constraint}" ]] && con=(--constraint="${constraint}")
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
while IFS=$'\t' read -r offset alist n; do
  array=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" ${con[@]+"${con[@]}"} ${dep[@]+"${dep[@]}"} \
    --job-name="${name}" --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" \
    --export=ALL,KN_TABLE="${table}",KN_ARRAY_OFFSET="${offset}",KN_MEM_TIER="${mem}",KN_FINAL_MEMORY="${final}",KN_CODE_HASH="${code_hash}",KN_SUPERSEDE="${supersede}",KN_L2D_LABEL="${label}",KN_L2D_NODES="${nodes_abs}" \
    "${KN_DIR}/hpc/l2d_form_array_task_Ver2.sh")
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
