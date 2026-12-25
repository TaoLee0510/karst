#!/usr/bin/env bash
# Stages of the study (../PLAN.md). Each HPC submission needs Tao's go-ahead.
#   local:  bash hpc/submit.sh sync     copy R/, hpc/, PLAN.md to NF_DIR on the HPC
#   HPC:    bash hpc/submit.sh scan     step 1: one job, scan the records, draw the own sample (manifest.tsv)
#   HPC:    bash hpc/submit.sh array    step 2: the refit array over manifest.tsv, plus the add-hours monitor
#   HPC:    bash hpc/submit.sh step3    step 3: the array over step3_manifest.tsv, plus the add-hours monitor
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
stage="${1:?stage: sync | scan | array | step3}"

if [[ "${stage}" == sync ]]; then
  NF_DIR=/share/lab_crd/taoli/Project/karst_dev/nlminb_failed_20261205
  ssh 4482173@red.moffitt.org "mkdir -p ${NF_DIR}/logs"
  rsync -a "${here}/../R" "${here}/../hpc" "${here}/../PLAN.md" "4482173@red.moffitt.org:${NF_DIR}/"
  exit 0
fi

source "${here}/env.sh"
nf_load_hpc
cd "${NF_DIR}"
mkdir -p logs

if [[ "${stage}" == scan ]]; then
  job=$(sbatch --parsable --qos=xxlarge --time=02:00:00 --mem=8G --cpus-per-task=1 --exclude="${NF_EXCLUDE}" \
    --job-name=nf_scan --output="${NF_DIR}/logs/scan_%j.out" --error="${NF_DIR}/logs/scan_%j.err" \
    --wrap="source ${NF_DIR}/hpc/env.sh; nf_load_hpc; nf_rscript R/scan.R && nf_rscript R/sample_own.R")
  printf '%s\tscan\t1 job\t%s\n' "${job}" "$(date --iso-8601=seconds)" | tee -a jobs.tsv
  exit 0
fi

if [[ "${stage}" == array ]]; then
  [[ -f manifest.tsv ]] || { echo "manifest.tsv is missing: run the scan stage first" >&2; exit 1; }
  n=$(( $(wc -l < manifest.tsv) - 1 ))
  # One fit per task, no throttle, at most 12 h (the monitor extends).
  array=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${NF_MEM:-16G}" --cpus-per-task=1 \
    --exclude="${NF_EXCLUDE}" --array=1-"${n}" --job-name=nf_refit \
    --output="${NF_DIR}/logs/task_%A_%a.out" --error="${NF_DIR}/logs/task_%A_%a.err" \
    --export=ALL "${NF_DIR}/hpc/array_task.sh")
  monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 \
    --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ~/submit_hourly_add_hours.sh "${array}" 3)
  printf '%s\tarray\t%s tasks\t%s\n%s\tmonitor\tof %s\t%s\n' "${array}" "${n}" "$(date --iso-8601=seconds)" \
    "${monitor}" "${array}" "$(date --iso-8601=seconds)" | tee -a jobs.tsv
  exit 0
fi
if [[ "${stage}" == step3 ]]; then
  [[ -f step3_manifest.tsv ]] || { echo "step3_manifest.tsv is missing: run R/step3_manifest.R first" >&2; exit 1; }
  n=$(( $(wc -l < step3_manifest.tsv) - 1 ))
  array=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${NF_MEM:-16G}" --cpus-per-task=1 \
    --exclude="${NF_EXCLUDE}" --array=1-"${n}" --job-name=nf_step3 \
    --output="${NF_DIR}/logs/step3_%A_%a.out" --error="${NF_DIR}/logs/step3_%A_%a.err" \
    --export=ALL "${NF_DIR}/hpc/step3_task.sh")
  monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 \
    --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ~/submit_hourly_add_hours.sh "${array}" 3)
  printf '%s\tstep3\t%s tasks\t%s\n%s\tmonitor\tof %s\t%s\n' "${array}" "${n}" "$(date --iso-8601=seconds)" \
    "${monitor}" "${array}" "$(date --iso-8601=seconds)" | tee -a jobs.tsv
  exit 0
fi
echo "unknown stage ${stage}" >&2
exit 1
