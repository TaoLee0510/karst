#!/usr/bin/env bash
# hpc/ua_s1_recompute_job.sh -- line UA, step 1.6s: submits and runs the second program R/kn_ua_s1_recompute.R. One file for both.
# From the login node (it checks files and calls sbatch only):
#   bash hpc/ua_s1_recompute_job.sh all     --estimate TEXT --pilot-sha SHA256 [--dry-run]          # array: 1 agg, 2 layerfc, 3 layeritem
#   bash hpc/ua_s1_recompute_job.sh compare --estimate TEXT --names FILE --scorer DIR [--dry-run]   # part B
#   Further: [--tag uN]  (output folder recompute_uN; default u1; files are never overwritten)
# qos xxlarge, 12:00:00, 1 CPU, 32G per task; one add-hours monitor (qos small, 3 days) per submission.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
label=ua_s1_20261225
code_list=results_local/ua/code/code_set_ua_s1_recompute.txt

kur_code_check() {
  [[ -s "${code_list}" && -s "${code_list%.txt}.sha256" ]] || return 1
  [[ "$(sha256sum "${code_list}" | awk '{print $1}')" == "$(awk 'NR == 1 {print $1}' "${code_list%.txt}.sha256")" ]] || return 1
  sha256sum --quiet -c "${code_list}"
}

if [[ -n "${KUR_WHAT:-}" && -n "${SLURM_JOB_ID:-}" ]]; then
  # ---- on the compute node ----
  cd "${SLURM_SUBMIT_DIR}"
  source hpc/env.sh || exit 1
  [[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set" >&2; exit 1; }
  kn_load_hpc; kn_verify_sif
  cd "${KN_DIR}"
  kur_code_check || { echo "refused: the code differs from ${code_list}" >&2; exit 1; }
  out="results_hpc/ua/${label}/recompute_${KUR_TAG}"
  case "${KUR_WHAT}" in
    all)
      case "${SLURM_ARRAY_TASK_ID}" in
        1) kn_rscript R/kn_ua_s1_recompute.R agg --out "${KN_DIR}/${out}" --pilot-gate "${KN_DIR}/log/gate_ua_s1_pilot.txt" --pilot-sha "${KUR_PILOT_SHA}" ;;
        2) kn_rscript R/kn_ua_s1_recompute.R layerfc --out "${KN_DIR}/${out}" ;;
        3) kn_rscript R/kn_ua_s1_recompute.R layeritem --out "${KN_DIR}/${out}" ;;
      esac ;;
    compare) kn_rscript R/kn_ua_s1_recompute.R compare --out "${KN_DIR}/${out}" --names "${KUR_NAMES}" --scorer "${KUR_SCORER}" ;;
  esac
  exit 0
fi

# ---- on the login node ----
what="${1:-}"; shift || true
case "${what}" in all|compare) ;; *) echo "usage: ua_s1_recompute_job.sh all|compare --estimate TEXT ..." >&2; exit 2 ;; esac
estimate=""; pilot_sha=""; names=""; scorer=""; tag=u1; dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --estimate) estimate="${2:?}"; shift 2 ;; --pilot-sha) pilot_sha="${2:?}"; shift 2 ;; --names) names="${2:?}"; shift 2 ;;
    --scorer) scorer="${2:?}"; shift 2 ;; --tag) tag="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/env.sh"
cd "${KN_DIR}"
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required" >&2; exit 1; }
[[ "${tag}" =~ ^u[0-9]+$ ]] || { echo "refused: --tag uN" >&2; exit 1; }
if [[ "${what}" == all ]]; then [[ "${pilot_sha}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: all needs --pilot-sha" >&2; exit 1; }
else [[ -f "${names}" && -d "${scorer}" ]] || { echo "refused: compare needs --names FILE and --scorer DIR" >&2; exit 1; }
  names="$(cd "$(dirname "${names}")" && pwd)/$(basename "${names}")"; scorer="$(cd "${scorer}" && pwd)"; fi
kur_code_check || { echo "refused: the code differs from ${code_list}" >&2; exit 1; }
root="results_hpc/ua/${label}"
logs="${root}/recompute_${tag}_logs"
name="kn2_ua_s1_recompute_${what}"
queued="$(squeue -h -u "$(id -un)" --name="${name}" -o '%i %T')" || { echo "refused: squeue failed" >&2; exit 1; }
[[ -z "${queued}" ]] || { echo "refused: a job named ${name} is in the queue" >&2; exit 1; }
array_opt=(); [[ "${what}" != all ]] || array_opt=(--array=1-3)
if [[ ${dry} == 1 ]]; then echo "dry run, nothing submitted: ${name} ${array_opt[*]:-} memory 32G, 12:00:00; ${estimate}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor is missing" >&2; exit 1; }
mkdir -p "${logs}"
echo "- $(date '+%Y-%m-%dT%H:%M:%S%z') ${name}: memory 32G, wall time limit 12:00:00; ${estimate}" >> "${logs}/estimate.txt"
export KUR_WHAT="${what}" KUR_TAG="${tag}" KUR_PILOT_SHA="${pilot_sha}" KUR_NAMES="${names}" KUR_SCORER="${scorer}" KN_SUPERSEDE=""
job="$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem=32G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" ${array_opt[@]+"${array_opt[@]}"} \
  --job-name="${name}" --output="${KN_DIR}/${logs}/%x_%j_%a.out" --error="${KN_DIR}/${logs}/%x_%j_%a.err" --export=ALL "${KN_DIR}/hpc/ua_s1_recompute_job.sh")"
[[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id: ${job}" >&2; exit 1; }
printf '%s\t%s\t%s\n' "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${name}" | tee -a "${logs}/jobs.tsv"
mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="${KN_DIR}/${logs}/monitor_${job}_%j.out" \
  --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)" || { echo "the monitor of job ${job} could not be submitted: submit it by hand" >&2; exit 3; }
printf '%s\t%s\tmonitor of %s\n' "${mon}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" | tee -a "${logs}/jobs.tsv"
