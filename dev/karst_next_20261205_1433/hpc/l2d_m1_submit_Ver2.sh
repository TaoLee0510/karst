#!/usr/bin/env bash
# Submit one array of stage M1 of line L2d (step M1.7; design/D2d_RATE_M1_r2.md 6, 9, briefs/COMMON.md). Run on the HPC login node through a login shell; it only submits, the tasks run on compute
# nodes (login nodes: no multi-core work, nothing longer than 15 minutes):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_m1_submit_Ver2.sh KIND TABLE --label l2d_m1<p|c>_<date> --array LIST --mem TIER --estimate TEXT [options]"'
#   KIND      population | dataset | truth | fit | forecast-karst | forecast-ref_true_landscape | forecast-ref_neutral | gate8b
#   TABLE     a task table under results_hpc/l2d/<label>/tables/ (relative to KN_DIR): l2d_m1_populations.tsv (population), l2d_m1_datasets.tsv (dataset, truth), l2d_m1_fits.tsv, l2d_m1_forecasts.tsv,
#             for gate8b any stage-2 development table (the gate table; a task is one map, engine and block of 200 replicates: task = (block - 1) * 9 + engine index * 3 + map). A table has the `split` column and is read only through kn_split_guard_start.
#   --label   the one label of a round (the pilot and its timing unit share l2d_m1p_<date>: the timing unit is the rows with stage = timing of the pilot table; core l2d_m1c_<date>; gate 8b l2d_m1g_gates); results go to results_hpc/l2d/<label>/
#   --array   task numbers of the table (the `task` column; `dataset_task` for datasets and truths), e.g. 1-3 or 1-30,61-90; no % throttle
#   --mem     memory tier, one of 4G .. 1000G (a rerun after an out-of-memory goes on Tao's ladder 128G, 256G, 512G, 1000G; hpc/env.sh KN_TIERS)
#   --time    HH:MM:SS at most 12:00:00 (default 12:00:00)    --final  only at 1000G: a killed task records a failed row    --supersede    --after JOBID    --dry-run
#   --estimate TEXT  the estimate line (tasks, memory, wall time, CPU hours, how it was made); appended to log/L2D_hpc_estimates.md before sbatch. Required for a real submission.
# Per task: qos xxlarge, one CPU, one population / data set / truth object / fit / forecast run (one row per task); job name kn2_l2d_m1_<kind>; one add-hours monitor (qos small, 3 days; the account's
# submit_hourly_add_hours.sh script in the home folder) per array piece. NODE_FAIL tasks are requeued by Slurm: never resubmitted (check `sacct -D`). A fit array first makes the node files the runner reads
# (results_hpc/l2d/<label>/nodes_by_rate/<rate>/<data set>__nodes.tsv, links to the truth task's files). Submission log: log/L2d_m1/submissions/<time>__<kind>.txt; log/L2d_m1/jobs.tsv.
# The order of a round: populations; data sets and truth objects; fits; forecasts (design note section 9). Gates first (hpc/l2d_m1_gates_job_Ver2.sh).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_m1_submit_Ver2.sh KIND TABLE --label l2d_m1<p|c>_<date> --array LIST --mem TIER --estimate TEXT [--nodes-expected N] [--time HH:MM:SS] [--final] [--supersede] [--after JOBID] [--dry-run]"
kind="${1:?${usage}}"; table="${2:?${usage}}"; shift 2
label=""; array_list=""; mem=""; tl="12:00:00"; final=""; supersede=""; after=""; estimate=""; dry=0; nodes_expected=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --array) array_list="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --final) final=1; shift ;; --supersede) supersede=1; shift ;;
    --after) after="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --nodes-expected) nodes_expected="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
re_kind='^(population|dataset|truth|fit|forecast-karst|forecast-ref_true_landscape|forecast-ref_neutral|gate8b)$'
[[ "${kind}" =~ ${re_kind} ]] || { echo "refused: KIND ${kind} (${usage})" >&2; exit 1; }
[[ "${label}" =~ ^l2d_m1[pc]_[A-Za-z0-9_.-]+$ ]] || [[ "${label}" == l2d_m1g_gates ]] || { echo "refused: --label must be l2d_m1<p|c>_<date> (${usage})" >&2; exit 1; }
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
if [[ "${kind}" == gate8b ]]; then   # the gate table is a stage-2 development table (relative to KN_DIR); the label is l2d_m1g_gates (work folder results_hpc/l2d/l2d_m1g_gates/gates)
  [[ "${label}" == l2d_m1g_gates ]] || { echo "refused: gate8b uses the label l2d_m1g_gates" >&2; exit 1; }
else
  case "${table}" in "results_hpc/l2d/${label}/tables/"*.tsv) ;; *) echo "refused: the table must be results_hpc/l2d/${label}/tables/<name>.tsv (relative to KN_DIR)" >&2; exit 1 ;; esac
fi
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_m1"; mkdir -p "${logd}/submissions" "${logd}/slurm" logs "results_hpc/l2d/${label}"
slog="${logd}/submissions/${stamp}__${kind}.txt"
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
{ echo "# l2d_m1_submit ${stamp}: kind ${kind}, table ${table}, label ${label}, array ${array_list}, memory ${mem}, time ${tl}"; echo "# table sha256 ${table_sha}"; } > "${slog}"
manifest="$(dirname "${table}")/l2d_m1_manifest.tsv"      # a plain table (no `split` column since kn_l2d_m1_tables_Ver2.R: it holds no id), so a text tool may read it
if [[ -f "${manifest}" ]]; then
  mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" 'NR > 1 && $1 == b { print $3 }' "${manifest}" | head -1)"
  [[ -z "${mf_sha}" || "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} is not the manifest's ${mf_sha}" >&2; exit 1; }
  echo "# manifest ${manifest}: ${mf_sha:-no row for this table}" >> "${slog}"
fi
# ---- what runs: the script, the method, the code hash ----
errf="${logd}/submissions/${stamp}__stderr.tmp"; code_hash=""; arrays_args=(); method=""; name="kn2_l2d_m1_${kind//-/_}"
case "${kind}" in
  population|dataset|truth) task_script="R/kn_l2d_m1_${kind}_task.R"; plug=""; lib="" ;;
  fit) method=karst; plug=R/kn_l2d_rate_plugins_Ver2.R; lib="${KN_DIR}/lib_l2d_rate"; arrays_args=("${table}" fit karst) ;;
  forecast-*) method="${kind#forecast-}"; plug=R/kn_l2d_m1_engine_Ver2.R; lib="${KN_DIR}/lib_l2d_engine"; arrays_args=("${table}" forecast "${method}") ;;
  gate8b) task_script=""; plug=""; lib="${KN_DIR}/lib_l2d_engine" ;;
esac
if [[ -n "${plug}" ]]; then
  [[ -d "${lib}" ]] || { echo "refused: ${lib} is not built (hpc/l2d_m1_build_Ver2.sh)" >&2; exit 1; }
  rk="${kind%%-*}"
  export APPTAINERENV_R_LIBS="${lib}" APPTAINERENV_KN_RUN2_KIND="${rk}" APPTAINERENV_KN_RUN2_METHOD="${method}"
  st_h=0; hash_out="$(kn_rscript R/kn_run2_code_hash.R "${rk}" "${method}" "${plug}" 2> "${errf}")" || st_h=$?
  { echo "## code hash (R_LIBS=${lib}); stdout:"; echo "${hash_out}"; echo "## its stderr:"; cat "${errf}"; } >> "${slog}"
  [[ ${st_h} -eq 0 ]] || { echo "refused: could not compute the code hash (exit ${st_h}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; }
  code_hash="$(echo "${hash_out}" | head -1)"; [[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: the first line of the code hash output is not a sha256: ${code_hash}" >&2; rm -f "${errf}"; exit 1; }
  unset APPTAINERENV_R_LIBS APPTAINERENV_KN_RUN2_KIND APPTAINERENV_KN_RUN2_METHOD
fi
# ---- both static checks on the files this array runs ----
own=(R/kn_l2d_m1_tables_Ver2.R R/kn_l2d_m1_population_task_Ver2.R R/kn_l2d_m1_dataset_task_Ver2.R R/kn_l2d_m1_truth_task_Ver2.R R/kn_l2d_m1_engine_Ver2.R R/kn_l2d_m1_gates_Ver2.R R/kn_l2d_m1_score_Ver2.R R/kn_l2d_rate_plugins_Ver2.R R/kn_run2_task.R R/kn_run2_lib.R R/kn_run2_arrays.R
     hpc/l2d_m1_common.sh hpc/l2d_m1_build_Ver2.sh hpc/l2d_m1_array_task_Ver2.sh hpc/l2d_m1_submit_Ver2.sh hpc/l2d_m1_gates_job_Ver2.sh hpc/l2d_m1_job_submit_Ver2.sh hpc/l2d_m1_sacct.sh)
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R && -f "${p}" ]] && r_paths+=("${p}"); done
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
{ echo "## scripts/kn_static_check.sh"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R"; echo "${out2}"; echo "exit ${st2}"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 ]]; then echo "refused: a static check failed; see ${slog}" >&2; cat "${slog}" >&2; rm -f "${errf}"; exit 1; fi
# ---- the tasks against the table, and the pieces ----
st_p=0
if [[ ${#arrays_args[@]} -gt 0 ]]; then pieces="$(kn_rscript R/kn_run2_arrays.R "${array_list}" "${arrays_args[@]}" 2> "${errf}")" || st_p=$?
else pieces="$(kn_rscript R/kn_run2_arrays.R "${array_list}" 2> "${errf}")" || st_p=$?; fi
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
line="- ${stamp} ${name}: ${n_tasks} tasks (table $(basename "${table}"), ${array_list}), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"
{ echo "## estimate: ${line#- }"; echo "## pieces (offset, --array, tasks):"; echo "${pieces}"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
# a fit array reads node files under nodes_by_rate/<rate>/ (R/kn_run2_task.R): links to the truth task's files <truths>/<generator>/<data set>__nodes.tsv, by the rate id in the file name.
# A truth task that is not finished gives no link and its fits would stop with input missing (audit remark 17): --nodes-expected N (the number of data sets of the array) is required and
# the submission is refused when fewer than N links exist. Only file names are read here, no table.
if [[ "${kind}" == fit ]]; then
  [[ "${nodes_expected}" =~ ^[0-9]+$ ]] || { echo "refused: a fit array needs --nodes-expected N (the number of data sets of its rows)" >&2; exit 1; }
  for r in r1 lit2; do
    mkdir -p "results_hpc/l2d/${label}/nodes_by_rate/${r}"
    find "results_hpc/l2d/${label}/truths" -name "*__${r}__*__nodes.tsv" 2>/dev/null | while read -r f; do ln -sfn "$(cd "$(dirname "${f}")" && pwd -P)/$(basename "${f}")" "results_hpc/l2d/${label}/nodes_by_rate/${r}/$(basename "${f}")"; done
  done
  n_links="$(find "results_hpc/l2d/${label}/nodes_by_rate" -type l -name '*__nodes.tsv' 2>/dev/null | wc -l | tr -d ' ')"
  (( n_links >= nodes_expected )) || { echo "refused: ${n_links} node links exist, ${nodes_expected} expected: the truth tasks are not all finished" >&2; exit 1; }
  echo "## node links: ${n_links} (expected at least ${nodes_expected})" >> "${slog}"
fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
task_kind="${kind%%-*}"; [[ "${kind}" == gate8b ]] && task_kind=gate8b
while IFS=$'\t' read -r offset alist n; do
  array=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" ${dep[@]+"${dep[@]}"} \
    --job-name="${name}" --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" \
    --export=ALL,KN_M1_KIND="${task_kind}",KN_M1_METHOD="${method}",KN_TABLE="${table}",KN_ARRAY_OFFSET="${offset}",KN_MEM_TIER="${mem}",KN_FINAL_MEMORY="${final}",KN_CODE_HASH="${code_hash}",KN_SUPERSEDE="${supersede}",KN_L2D_LABEL="${label}" \
    "${KN_DIR}/hpc/l2d_m1_array_task_Ver2.sh")
  now_s="$(date --iso-8601=seconds)"
  printf '%s\t%s\tarray\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tcode_hash %s\ttable_sha256 %s\n' "${array}" "${now_s}" "${table}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${code_hash:-none}" "${table_sha}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
  if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${array}" 3) || [[ -z "${monitor}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\t%s\tof %s\n' "${now_s}" "${table}" "${array}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
    echo "!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted. Submit it by hand:" >&2
    echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${array} 3" >&2
    exit 3
  fi
  printf '%s\t%s\tmonitor\t%s\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${table}" "${array}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
done <<< "${pieces}"
cat "${slog}"
