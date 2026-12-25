#!/usr/bin/env bash
# Stages of the fix evaluation (../PLAN.md). Each HPC submission was approved by Tao (2026-12-05).
#   local:  bash hpc/submit.sh sync           copy R/, hpc/, src_patch/, patch/, PLAN.md to FX_DIR
#   HPC:    bash hpc/submit.sh build          build the patched karst into FX_DIR/lib, then write the task tables
#   HPC:    bash hpc/submit.sh array NAME     the array over manifest_NAME.tsv into results_NAME/, plus the monitor
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
stage="${1:?stage: sync | build | array NAME}"

if [[ "${stage}" == sync ]]; then
  FX_DIR=/share/lab_crd/taoli/Project/karst_dev/nlminb_fix_20261205
  ssh 4482173@red.moffitt.org "mkdir -p ${FX_DIR}/logs"
  rsync -a "${here}/../R" "${here}/../hpc" "${here}/../src_patch" "${here}/../patch" "${here}/../PLAN.md" \
    "4482173@red.moffitt.org:${FX_DIR}/"
  exit 0
fi

source "${here}/env.sh"
fx_load_hpc
cd "${FX_DIR}"
mkdir -p logs

if [[ "${stage}" == build ]]; then
  job=$(sbatch --parsable --qos=xxlarge --time=02:00:00 --mem=8G --cpus-per-task=1 --exclude="${FX_EXCLUDE}" \
    --job-name=fx_build --output="${FX_DIR}/logs/build_%j.out" --error="${FX_DIR}/logs/build_%j.err" \
    --wrap="bash ${FX_DIR}/hpc/build.sh && source ${FX_DIR}/hpc/env.sh && fx_load_hpc && cd ${FX_DIR} && fx_rscript R/make_manifests.R")
  printf '%s\tbuild\t1 job\t%s\n' "${job}" "$(date --iso-8601=seconds)" | tee -a jobs.tsv
  exit 0
fi

if [[ "${stage}" == array ]]; then
  name="${2:?array NAME: pilot | own | paper}"
  manifest="${FX_DIR}/manifest_${name}.tsv"
  [[ -f "${manifest}" ]] || { echo "${manifest} is missing: run the build stage first" >&2; exit 1; }
  n=$(( $(wc -l < "${manifest}") - 1 ))
  # One fit per task, no throttle, at most 12 h (the monitor extends).
  array=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${FX_MEM:-16G}" --cpus-per-task=1 \
    --exclude="${FX_EXCLUDE}" --array="${FX_ARRAY:-1-${n}}" --job-name="fx_${name}" \
    --output="${FX_DIR}/logs/${name}_%A_%a.out" --error="${FX_DIR}/logs/${name}_%A_%a.err" \
    --export=ALL,FX_MANIFEST="${manifest}",FX_OUT="${FX_DIR}/results_${name}" "${FX_DIR}/hpc/array_task.sh")
  monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 \
    --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ~/submit_hourly_add_hours.sh "${array}" 3)
  printf '%s\t%s\t%s tasks\t%s\n%s\tmonitor\tof %s\t%s\n' "${array}" "${name}" "${n}" "$(date --iso-8601=seconds)" \
    "${monitor}" "${array}" "$(date --iso-8601=seconds)" | tee -a jobs.tsv
  exit 0
fi
if [[ "${stage}" == summary ]]; then
  job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem=32G --cpus-per-task=8 --exclude="${FX_EXCLUDE}" \
    --export=ALL,SKIP_SCORE="${SKIP_SCORE:-0}",SHADOWS="${SHADOWS:-O A B}" \
    --job-name=fx_summary --output="${FX_DIR}/logs/summary_%j.out" --error="${FX_DIR}/logs/summary_%j.err" \
    "${FX_DIR}/hpc/summary.sh")
  monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 \
    --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ~/submit_hourly_add_hours.sh "${job}" 3)
  printf '%s\tsummary\t1 job\t%s\n%s\tmonitor\tof %s\t%s\n' "${job}" "$(date --iso-8601=seconds)" \
    "${monitor}" "${job}" "$(date --iso-8601=seconds)" | tee -a jobs.tsv
  exit 0
fi
echo "unknown stage ${stage}" >&2
exit 1
