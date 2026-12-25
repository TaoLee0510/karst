#!/usr/bin/env bash
# L2D-A4n fix2: hpc/l2d_a4n_submit_Ver3.sh is a new version of hpc/l2d_a4n_submit_Ver2.sh (sha256 d7f908206858bb5c11d938ea2a917e9235291a2973deec0601f858f691616948), which is unchanged. Changed and new lines carry `L2D-A4n fix2`.
# L2D-A4n fix2: refuses when design/tables/t0_candidates.tsv exists; the _Ver3 gate and array task.
# L2D-A4n fix1: hpc/l2d_a4n_submit_Ver2.sh is a new version of hpc/l2d_a4n_submit.sh (sha256 1442266b8696d74226939ef58ac4189463b3a0e606c237e05093a525ecd4c6f7), which is unchanged. Changed and new lines carry `L2D-A4n fix1`.
# L2D-A4n fix1: the _Ver2 gate, array task and qualification. A time limit of zero is refused through the gate file (remark 1).
# hpc/l2d_a4n_submit.sh -- L2D-A4n change: marked copy of hpc/l2d_cpl_submit_Ver2.sh (sha256 fc1461f433c5bf85d0735a2442a9b737c215ba843295cbf9ea5b75a961727045), step L2D_A4_3.1a. The original is unchanged. Every changed line is marked `L2D-A4n change`.
# hpc/l2d_a4n_submit.sh -- one array of stage 3, part a, of Amendment 4 (line L2d, step L2D_A4_3.1a). The comments below are the original's; labels, names, gate and protocol are changed in the marked lines.   # L2D-A4n change
# Submit one array of stage C of line L2d (step C.4, code B; design/D2d_COUPLING_r2.md 12.2, 15.3 to 15.5; PLAN_L2d_AMENDMENT_3_r3.md 13; briefs/COMMON.md). In the form of hpc/l2d_m1_submit_Ver2.sh and of
# code A's hpc/l2d_cpl_gates_submit_Ver3.sh (neither is edited). Run on the HPC login node through a login shell; it only submits, the tasks run on compute nodes (login nodes: no multi-core work,   # L2D_C.6afix
# nothing longer than 15 minutes):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_a4n_submit_Ver3.sh KIND --label l2d_a4new_<yyyymmdd> --array LIST --mem TIER --estimate TEXT [--time HH:MM:SS] [--final] [--after JOBID] [--dry-run]"'   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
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
source "${here}/l2d_a4n_gate_Ver3.sh"   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
usage="usage: l2d_a4n_submit_Ver3.sh population|dataset|truth|qual --label ${l2d_a4n_label_word} --array LIST --mem TIER --estimate TEXT [--time HH:MM:SS] [--final] [--after JOBID] [--dry-run]"   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
kind="${1:?${usage}}"; shift
label=""; array_list=""; mem=""; tl=""; final=""; after=""; estimate=""; dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --array) array_list="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --final) final=1; shift ;;
    --after) after="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    --supersede|--force) echo "refused: ${1} is not an option of this stage (a label is never overwritten)" >&2; exit 1 ;;   # L2D-A4n change
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label of this stage is never overwritten)" >&2; exit 1; }   # L2D-A4n change
case "${kind}" in
  population) table_name="l2d_a4n_populations.tsv"; name="${l2d_a4n_job_prefix}_pop_arr"; sub="populations"; deft="02:00:00" ;;   # L2D-A4n change
  dataset)    table_name="l2d_a4n_datasets.tsv";    name="${l2d_a4n_job_prefix}_ds_arr";    sub="datasets";    deft="00:30:00" ;;   # L2D-A4n change
  truth)      table_name="l2d_a4n_datasets.tsv";    name="${l2d_a4n_job_prefix}_truth_arr"; sub="truths";      deft="00:30:00" ;;   # L2D-A4n change
  qual)       table_name="l2d_a4n_landscapes.tsv";  name="${l2d_a4n_job_prefix}_qual_arr";  sub="qual";        deft="02:00:00" ;;   # L2D-A4n change
  *) echo "refused: KIND ${kind} is not population, dataset, truth or qual (${usage})" >&2; exit 1 ;;
esac
[[ -n "${tl}" ]] || tl="${deft}"
l2d_a4n_label_ok "${label}" || { echo "refused: --label must be ${l2d_a4n_label_word} (${usage})" >&2; exit 1; }   # L2D-A4n change
[[ -n "${array_list}" && -n "${mem}" ]] || { echo "refused: --array and --mem are required (${usage})" >&2; exit 1; }
[[ "${array_list}" != *%* ]] || { echo "refused: a % throttle in --array (no throttle)" >&2; exit 1; }
[[ "${array_list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --array must be a list of task numbers like 1-30,61-90" >&2; exit 1; }
[[ -z "${after}" || "${after}" =~ ^[0-9]+$ ]] || { echo "refused: --after needs a job id" >&2; exit 1; }
l2d_a4n_mem_ok "${mem}" || exit 1   # L2D-A4n change
# L2D-A4n change: removed the loop over the tiers (l2d_a4n_mem_ok above)
[[ -z "${final}" || "${mem}" == 1000G ]] || { echo "refused: --final only at the top tier 1000G" >&2; exit 1; }
l2d_a4n_time_ok "${tl}" || exit 1   # L2D-A4n change
secs="$(l2d_a4n_secs "${tl}")"   # L2D-A4n change
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
n_tasks="$(expand_list "${array_list}" | sort -u | wc -l | tr -d ' ')"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
l2d_a4n_absent_ok "${KN_DIR}" || exit 1   # design/tables/t0_candidates.tsv must be ABSENT in this stage (brief L2D_A4_3.1a_fix2)   # L2D-A4n fix2
for d in "${l2d_a4n_libs[@]}"; do [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing (stage C's libraries, read only)" >&2; exit 1; }; done   # L2D-A4n change
table="results_hpc/l2d/${label}/tables/${table_name}"
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table} (hpc/l2d_a4n_job_submit_Ver3.sh tables)" >&2; exit 1; }   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
# the gate (not for --dry-run) and the data protocol of the label   # L2D-A4n change
proto="results_hpc/l2d/${label}/${l2d_a4n_protocol_name}"; proto_sha=""   # L2D-A4n change
[[ ${dry} == 1 ]] || l2d_a4n_gate "${KN_DIR}" "${label}" || exit 1   # L2D-A4n change
if [[ -f "${proto}" ]]; then proto_sha="$(l2d_a4n_sha1 "${proto}")"; l2d_a4n_job_protocol "${KN_DIR}" "${label}" "${proto_sha}" "${table}" || exit 1   # L2D-A4n change
else [[ ${dry} == 1 ]] || { echo "refused: the data protocol ${proto} is missing (the tables job makes it)" >&2; exit 1; }; fi   # L2D-A4n change
stamp="$(date +%Y%m%dT%H%M%S)"; logd="${l2d_a4n_logd}"; mkdir -p "${logd}/submissions" "${logd}/slurm" "results_hpc/l2d/${label}"   # L2D-A4n change
slog="${logd}/submissions/${stamp}__${kind}.txt"
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
{ echo "# l2d_a4n_submit ${stamp}: kind ${kind}, table ${table}, label ${label}, array ${array_list}, memory ${mem}, time ${tl}"; echo "# table sha256 ${table_sha}"; echo "# protocol sha256 ${proto_sha:-none}"; } > "${slog}"   # L2D-A4n change
manifest="results_hpc/l2d/${label}/tables/l2d_a4n_manifest.tsv"      # a plain table (no `split` column: it holds no id), so a text tool may read it   # L2D-A4n change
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
own=(R/kn_l2d_a4n_settings.R R/kn_l2d_a4n_task_common.R R/kn_l2d_a4n_tables.R R/kn_l2d_a4n_settings_Ver2.R R/kn_l2d_a4n_population_task.R R/kn_l2d_a4n_dataset_task.R R/kn_l2d_a4n_truth_task.R R/kn_l2d_a4n_qualify_Ver2.R R/kn_l2d_cpl_landscape.R   # L2D-A4n change   # L2D-A4n fix1
     hpc/l2d_a4n_settings.sh hpc/l2d_a4n_settings_Ver2.sh hpc/l2d_a4n_settings_Ver3.sh hpc/l2d_a4n_gate_Ver3.sh hpc/l2d_a4n_submit_Ver3.sh hpc/l2d_a4n_array_task_Ver3.sh hpc/l2d_a4n_job_submit_Ver3.sh hpc/l2d_a4n_job_Ver3.sh)   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
errf="${logd}/submissions/${stamp}__stderr.tmp"   # L2D-A4n change
l2d_a4n_static "${slog}" "${own[@]}" || { cat "${slog}" >&2; exit 1; }   # L2D-A4n change
# ---- the pieces ----
st_p=0; pieces="$(kn_rscript R/kn_run2_arrays.R "${array_list}" 2> "${errf}")" || st_p=$?
{ echo "## array pieces: stderr of R/kn_run2_arrays.R:"; cat "${errf}"; } >> "${slog}"
[[ ${st_p} -eq 0 ]] || { echo "refused: the tasks could not be cut into arrays (exit ${st_p}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; }
rm -f "${errf}"; [[ -n "${pieces}" ]] || { echo "refused: no array piece" >&2; exit 1; }
l2d_a4n_pieces_ok "${pieces}" "${n_tasks}" || exit 1   # L2D-A4n change
l2d_a4n_pieces_are "${pieces}" "${array_list}" || exit 1   # L2D-A4n change
cpu_est="at most $(( n_tasks * secs / 3600 )) (tasks x time limit)"
line="- ${stamp} ${name}: ${n_tasks} tasks (table ${table_name}, ${array_list}), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"
{ echo "## estimate: ${line#- }"; echo "## pieces (offset, --array, tasks):"; echo "${pieces}"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
while IFS=$'\t' read -r offset alist n; do
  export KN_A4N_KIND="${kind}" KN_TABLE="${table}" KN_ARRAY_OFFSET="${offset}" KN_MEM_TIER="${mem}" KN_FINAL_MEMORY="${final}" KN_SUPERSEDE="" KN_L2D_LABEL="${label}" KN_A4N_PROTOCOL_SHA="${proto_sha}"   # values travel in the environment (--export=ALL), never in --export   # L2D-A4n change
  array=$(sbatch --parsable --qos="${l2d_a4n_qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" ${dep[@]+"${dep[@]}"} --job-name="${name}" --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" --export=ALL "${KN_DIR}/hpc/l2d_a4n_array_task_Ver3.sh")   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
  now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
  printf '%s\t%s\tarray\t%s\t%s\t%s\t%s\tmem %s\ttime %s\ttable_sha256 %s\n' "${array}" "${now_s}" "${table}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${table_sha}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
  l2d_a4n_monitor_logged "${add_hours}" "${array}" "${logd}/jobs.tsv" "${slog}" "${table}" || exit 3   # L2D-A4n change
done <<< "${pieces}"
cat "${slog}"
