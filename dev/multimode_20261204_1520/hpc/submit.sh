#!/usr/bin/env bash
# Stages of the main run (PLAN.md step 2). Each submission needs Tao's
# go-ahead first.
#   local:  bash hpc/submit.sh sync     copy R/, hpc/, PLAN.md to MM_DIR on the HPC
#   HPC:    bash hpc/submit.sh frame    one job: scan the paper round, draw the sample (manifest.tsv)
#   HPC:    bash hpc/submit.sh array    the array over manifest.tsv, plus the add-hours monitor
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
stage="${1:?stage: sync | frame | array}"

if [[ "${stage}" == sync ]]; then
  MM_DIR=/share/lab_crd/taoli/Project/karst_dev/multimode_20261204_1520
  ssh 4482173@red.moffitt.org "mkdir -p ${MM_DIR}/logs"
  rsync -a "${here}/../R" "${here}/../hpc" "${here}/../PLAN.md" "4482173@red.moffitt.org:${MM_DIR}/"
  exit 0
fi

source "${here}/env.sh"
mm_load_hpc
cd "${MM_DIR}"
mkdir -p logs

if [[ "${stage}" == frame ]]; then
  sbatch --parsable --qos=xxlarge --time=02:00:00 --mem=8G --cpus-per-task=1 --exclude="${MM_EXCLUDE}" \
    --job-name=mm_frame --output="${MM_DIR}/logs/frame_%j.out" --error="${MM_DIR}/logs/frame_%j.err" \
    --wrap="source ${MM_DIR}/hpc/env.sh; mm_load_hpc; mm_rscript R/scan_frame.R && mm_rscript R/sample.R"
  exit 0
fi

if [[ "${stage}" == array ]]; then
  [[ -f manifest.tsv ]] || { echo "manifest.tsv is missing: run the frame stage first" >&2; exit 1; }
  n=$(( $(wc -l < manifest.tsv) - 1 ))
  # One fit per task, no throttle, at most 12 h (the monitor extends).
  array=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${MM_MEM:-16G}" --cpus-per-task=1 \
    --exclude="${MM_EXCLUDE}" --array=1-"${n}" --job-name=mm_check \
    --output="${MM_DIR}/logs/task_%A_%a.out" --error="${MM_DIR}/logs/task_%A_%a.err" \
    --export=ALL "${MM_DIR}/hpc/array_task.sh")
  monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 \
    --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ~/submit_hourly_add_hours.sh "${array}" 3)
  printf '%s\tarray\t%s tasks\n%s\tmonitor\tof %s\n' "${array}" "${n}" "${monitor}" "${array}" | tee -a jobs.tsv
  exit 0
fi
echo "unknown stage ${stage}" >&2
exit 1
