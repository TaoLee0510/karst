#!/usr/bin/env bash
# Ver2 of hpc/l2d_cpl_submit.sh (which is unchanged), fix round L2D_C.6afix of audit L2D_C.6a (changed lines carry `L2D_C.6afix`): the measure kernel's folder is required (finding 5), the other Ver2 file names.   # L2D_C.6afix
# Submit one array of stage C of line L2d (step C.4, code B; design/D2d_COUPLING_r2.md 12.2, 15.3 to 15.5; PLAN_L2d_AMENDMENT_3_r3.md 13; briefs/COMMON.md). In the form of hpc/l2d_m1_submit_Ver2.sh and of
# code A's hpc/l2d_cpl_gates_submit_Ver3.sh (neither is edited). Run on the HPC login node through a login shell; it only submits, the tasks run on compute nodes (login nodes: no multi-core work,   # L2D_C.6afix
# nothing longer than 15 minutes):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_cpl_submit_Ver2.sh KIND --label l2d_cpl_<date> --array LIST --mem TIER --estimate TEXT [--time HH:MM:SS] [--final] [--after JOBID] [--dry-run]"'   # L2D_C.6afix
#   KIND   population | dataset | truth | qual      (the table is the one of the label: results_hpc/l2d/<label>/tables/ l2d_cpl_populations.tsv, l2d_cpl_datasets.tsv (dataset, truth),
#          l2d_cpl_landscapes.tsv (qual); made by hpc/l2d_cpl_job_submit_Ver2.sh tables and checked against its manifest)   # L2D_C.6afix
#   --label  the one label of a round; results go to results_hpc/l2d/<label>/{populations,datasets,truths,qual}/. A label is never overwritten and nothing is superseded.
#   --array  task numbers of the table (the `task` column; `dataset_task` for data sets and truths), e.g. 1-22 or 1-30,61-90; no % throttle
#   --mem    memory tier, one of 4G .. 1000G (hpc/env.sh KN_TIERS; a rerun after an out-of-memory goes on Tao's ladder 128G, 256G, 512G, 1000G)
#   --time   HH:MM:SS at most 12:00:00 (default: population 02:00:00, dataset 00:30:00, truth 00:30:00, qual 02:00:00)     --final only at 1000G: a killed task records a failed row
#   --estimate TEXT  the estimate line (tasks, memory, wall time, CPU hours, how it was made); appended to log/L2D_hpc_estimates.md before sbatch. Required for a real submission.
#   --supersede and --force are refused (and KN_SUPERSEDE in the environment): a label is never overwritten, the stage-C results are never replaced under the same label.
# Per task: qos xxlarge, one CPU, one population / data set / truth object / landscape qualification (one row per task); job names kn2_l2d_cpl_pop_arr, kn2_l2d_cpl_ds_arr, kn2_l2d_cpl_truth_arr,
# kn2_l2d_cpl_qual_arr; one add-hours monitor (qos small, 3 days; the account's submit_hourly_add_hours.sh in the home folder) per array piece, exactly as COMMON gives it. NODE_FAIL tasks are
# requeued by Slurm: never resubmitted (check `sacct -D`). Submission log: log/L2d_cpl/submissions/<time>__<kind>.txt; log/L2d_cpl/jobs.tsv.
# The order of a round: tables (hpc/l2d_cpl_job_submit_Ver2.sh tables); qualification of the landscapes (qual array, then hpc/l2d_cpl_job_submit_Ver2.sh qualsum); populations; data sets and truth objects.   # L2D_C.6afix
# Suggested --estimate texts (Mac, one process, 2026-12-20: ABM-Karst or ABM-alfak from 5e4 cells to day 210 takes 3 to 4 s; the HPC and the container start ten times slower; qualification of one
# landscape: see log/L2D_C.4.md): "220 populations, 1 CPU each, about 0.1 CPU-h each, 22 CPU-h at most, 8G".
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_cpl_submit_Ver2.sh KIND --label l2d_cpl_<date> --array LIST --mem TIER --estimate TEXT [--time HH:MM:SS] [--final] [--after JOBID] [--dry-run]"   # L2D_C.6afix
kind="${1:?${usage}}"; shift
label=""; array_list=""; mem=""; tl=""; final=""; after=""; estimate=""; dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --array) array_list="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --final) final=1; shift ;;
    --after) after="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    --supersede|--force) echo "refused: ${1} is not an option of stage C (a label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-C label is never overwritten)" >&2; exit 1; }
case "${kind}" in
  population) table_name="l2d_cpl_populations.tsv"; name="kn2_l2d_cpl_pop_arr"; sub="populations"; deft="02:00:00" ;;
  dataset)    table_name="l2d_cpl_datasets.tsv";    name="kn2_l2d_cpl_ds_arr";    sub="datasets";    deft="00:30:00" ;;
  truth)      table_name="l2d_cpl_datasets.tsv";    name="kn2_l2d_cpl_truth_arr"; sub="truths";      deft="00:30:00" ;;
  qual)       table_name="l2d_cpl_landscapes.tsv";  name="kn2_l2d_cpl_qual_arr";  sub="qual";        deft="02:00:00" ;;
  *) echo "refused: KIND ${kind} is not population, dataset, truth or qual (${usage})" >&2; exit 1 ;;
esac
[[ -n "${tl}" ]] || tl="${deft}"
[[ "${label}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label must be l2d_cpl_<date> (${usage})" >&2; exit 1; }
[[ -n "${array_list}" && -n "${mem}" ]] || { echo "refused: --array and --mem are required (${usage})" >&2; exit 1; }
[[ "${array_list}" != *%* ]] || { echo "refused: a % throttle in --array (no throttle)" >&2; exit 1; }
[[ "${array_list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --array must be a list of task numbers like 1-30,61-90" >&2; exit 1; }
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
for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_measure; do [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing: run hpc/l2d_cpl_build_Ver3.sh first" >&2; exit 1; }; done   # L2D_C.6afix
table="results_hpc/l2d/${label}/tables/${table_name}"
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table} (hpc/l2d_cpl_job_submit_Ver2.sh tables)" >&2; exit 1; }   # L2D_C.6afix
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_cpl"; mkdir -p "${logd}/submissions" "${logd}/slurm" "results_hpc/l2d/${label}"
slog="${logd}/submissions/${stamp}__${kind}.txt"
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
{ echo "# l2d_cpl_submit ${stamp}: kind ${kind}, table ${table}, label ${label}, array ${array_list}, memory ${mem}, time ${tl}"; echo "# table sha256 ${table_sha}"; } > "${slog}"
manifest="results_hpc/l2d/${label}/tables/l2d_cpl_manifest.tsv"      # a plain table (no `split` column: it holds no id), so a text tool may read it
[[ -f "${manifest}" ]] || { echo "refused: the manifest ${manifest} is missing" >&2; exit 1; }
mf_sha="$(awk -F'\t' -v b="${table_name}" 'NR > 1 && $1 == b { print $3 }' "${manifest}" | head -1)"
mf_rows="$(awk -F'\t' -v b="${table_name}" 'NR > 1 && $1 == b { print $2 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" && "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} is not the manifest's ${mf_sha:-none}" >&2; exit 1; }
max_task="$(expand_list "${array_list}" | sort -n | tail -1)"
(( max_task <= mf_rows )) || { echo "refused: task ${max_task} is beyond the ${mf_rows} rows of ${table_name}" >&2; exit 1; }
echo "# manifest ${manifest}: ${mf_sha}, ${mf_rows} rows" >> "${slog}"
# the output folder of the kind; an existing result is not touched (a task whose result exists is skipped by its record; a differing one stops the task)
mkdir -p "results_hpc/l2d/${label}/${sub}"
# ---- both static checks on the files this array runs ----
own=(R/kn_l2d_cpl_task_common_Ver2.R R/kn_l2d_cpl_tables_Ver2.R R/kn_l2d_cpl_population_task_Ver2.R R/kn_l2d_cpl_dataset_task_Ver2.R R/kn_l2d_cpl_truth_task_Ver2.R R/kn_l2d_cpl_qualify_Ver2.R R/kn_l2d_cpl_landscape.R   # L2D_C.6afix
     hpc/l2d_cpl_submit_Ver2.sh hpc/l2d_cpl_array_task_Ver2.sh hpc/l2d_cpl_job_submit_Ver2.sh hpc/l2d_cpl_job_Ver2.sh)   # L2D_C.6afix
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
errf="${logd}/submissions/${stamp}__stderr.tmp"
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R"; echo "${out2}"; echo "exit ${st2}"; echo "## scanned ${scanned:-?} R file(s); ${#r_paths[@]} given"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${#r_paths[@]} ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
# ---- the pieces ----
st_p=0; pieces="$(kn_rscript R/kn_run2_arrays.R "${array_list}" 2> "${errf}")" || st_p=$?
{ echo "## array pieces: stderr of R/kn_run2_arrays.R:"; cat "${errf}"; } >> "${slog}"
[[ ${st_p} -eq 0 ]] || { echo "refused: the tasks could not be cut into arrays (exit ${st_p}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; }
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
line="- ${stamp} ${name}: ${n_tasks} tasks (table ${table_name}, ${array_list}), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"
{ echo "## estimate: ${line#- }"; echo "## pieces (offset, --array, tasks):"; echo "${pieces}"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
while IFS=$'\t' read -r offset alist n; do
  array=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" ${dep[@]+"${dep[@]}"} \
    --job-name="${name}" --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" \
    --export=ALL,KN_CPL_KIND="${kind}",KN_TABLE="${table}",KN_ARRAY_OFFSET="${offset}",KN_MEM_TIER="${mem}",KN_FINAL_MEMORY="${final}",KN_SUPERSEDE="",KN_L2D_LABEL="${label}" \
    "${KN_DIR}/hpc/l2d_cpl_array_task_Ver2.sh")   # L2D_C.6afix
  now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
  printf '%s\t%s\tarray\t%s\t%s\t%s\t%s\tmem %s\ttime %s\ttable_sha256 %s\n' "${array}" "${now_s}" "${table}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${table_sha}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
  if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${array}" 3) || [[ -z "${monitor}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\t%s\tof %s\n' "${now_s}" "${table}" "${array}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
    echo "!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted. Submit it by hand:" >&2
    echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${array} 3" >&2
    exit 3
  fi
  printf '%s\t%s\tmonitor\t%s\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${table}" "${array}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
done <<< "${pieces}"
cat "${slog}"
