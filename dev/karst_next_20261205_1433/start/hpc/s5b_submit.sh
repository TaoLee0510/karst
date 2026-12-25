#!/usr/bin/env bash
# S5b: submit one stage of the S5b pipeline (plain sbatch; the maintenance rules are void). Run on the HPC login node, from the study folder.
#   bash start/hpc/s5b_submit.sh STAGE [SET] [--mem 8G] [--after JOBID] [--blocks FILE] [--array LIST]
#   STAGE: drec | join | method | truth      SET: fair | bias (method, truth)
# Block tables are made once per kind in ${KN_OUT}/start/ by start/hpc/s5b_blocks.sh (populations per block: drec 16, method 12, truth 16).
# Every array: qos xxlarge, --time 12:00:00, no throttle, one block per task, add-hours monitor in qos small for 3 days (~/submit_hourly_add_hours.sh).
# --after JOBID: dependency afterok (a failed upstream task cancels the stage: nothing downstream runs on a partial input).
set -euo pipefail
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source hpc/env.sh; kn_load_hpc
stage="$1"; shift; set_="fair"; mem="8G"; after=""; blocks=""; arr=""
if [[ "${1:-}" == fair || "${1:-}" == bias ]]; then set_="$1"; shift; fi
while [[ $# -gt 0 ]]; do case "$1" in --mem) mem="$2"; shift 2;; --after) after="$2"; shift 2;; --blocks) blocks="$2"; shift 2;; --array) arr="$2"; shift 2;; *) echo "unknown $1" >&2; exit 2;; esac; done
O="${KN_OUT}/start"; mkdir -p "${O}" logs log
if [[ "${stage}" == join ]]; then
  dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
  id=$(sbatch --parsable --qos=xxlarge --time=01:00:00 --mem=2G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" ${dep[@]+"${dep[@]}"} --job-name=s5b_join \
       --output="${KN_DIR}/logs/s5b_join_%j.out" --error="${KN_DIR}/logs/s5b_join_%j.err" --export=ALL,S5B_STAGE=join start/hpc/s5b_task.sh)
  printf '%s\t%s\tjoin\tafter %s\n' "${id}" "$(date --iso-8601=seconds)" "${after:-none}" | tee -a log/s5b_jobs.tsv; exit 0
fi
if [[ -z "${blocks}" ]]; then
  case "${stage}:${set_}" in
    drec:*)       blocks="${O}/blocks_drec.tsv";        [[ -s "${blocks}" ]] || bash start/hpc/s5b_blocks.sh design/tables/datasets.tsv dataset_task 16 "${blocks}" ;;
    method:fair)  blocks="${O}/blocks_method_fair.tsv"; [[ -s "${blocks}" ]] || bash start/hpc/s5b_blocks.sh design/tables/datasets.tsv dataset_task 12 "${blocks}" ;;
    truth:fair)   blocks="${O}/blocks_truth_fair.tsv";  [[ -s "${blocks}" ]] || bash start/hpc/s5b_blocks.sh design/tables/datasets.tsv dataset_task 16 "${blocks}" ;;
    method:bias)  blocks="${O}/blocks_method_bias.tsv"; [[ -s "${blocks}" ]] || bash start/hpc/s5b_blocks.sh design/tables/datasets_bias.tsv bias_task 12 "${blocks}" ;;
    truth:bias)   blocks="${O}/blocks_truth_bias.tsv";  [[ -s "${blocks}" ]] || bash start/hpc/s5b_blocks.sh design/tables/datasets_bias.tsv bias_task 16 "${blocks}" ;;
  esac
fi
n=$(( $(wc -l < "${blocks}") - 1 )); [[ -n "${arr}" ]] || arr="1-${n}"
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
final=0; [[ "${mem}" == 1000G ]] && final=1
name="s5b_${stage}_${set_}"
array=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${arr}" ${dep[@]+"${dep[@]}"} --job-name="${name}" \
  --output="${KN_DIR}/logs/${name}_%A_%a.out" --error="${KN_DIR}/logs/${name}_%A_%a.err" \
  --export=ALL,S5B_STAGE="${stage}",S5B_SET="${set_}",S5B_BLOCKS="${blocks}",KN_FINAL_MEMORY="${final}" start/hpc/s5b_task.sh)
printf '%s\t%s\tarray\t%s\t%s\ttasks %s of %s\tmem %s\tafter %s\tblocks %s\n' "${array}" "$(date --iso-8601=seconds)" "${stage}" "${set_}" "${arr}" "${n}" "${mem}" "${after:-none}" "${blocks}" | tee -a log/s5b_jobs.tsv
mon=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ~/submit_hourly_add_hours.sh "${array}" 3)
printf '%s\t%s\tmonitor\tof %s\n' "${mon}" "$(date --iso-8601=seconds)" "${array}" | tee -a log/s5b_jobs.tsv
