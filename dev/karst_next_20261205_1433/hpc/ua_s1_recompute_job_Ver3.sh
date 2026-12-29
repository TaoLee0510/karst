#!/usr/bin/env bash
# hpc/ua_s1_recompute_job_Ver3.sh -- line UA, step 1.6s: submits and runs the second program R/kn_ua_s1_recompute_Ver3.R. One file for both.
# Version 3: program R/kn_ua_s1_recompute_Ver3.R and its code list. One task: agg again, the unchanged results of
# recompute_u1 (units) and of the two layers copied by hash, then the comparison. From the login node:
#   bash hpc/ua_s1_recompute_job_Ver3.sh aggcompare --estimate TEXT --pilot-sha SHA256 --names FILE --scorer DIR [--tag uN] [--dry-run]
# qos xxlarge, 12:00:00, 1 CPU, 32G; one add-hours monitor (qos small, 3 days).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
label=ua_s1_20261225
code_list=results_local/ua/code/code_set_ua_s1_recompute_v3.txt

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
  base="${KN_DIR}/results_hpc/ua/${label}"
  new="${KN_DIR}/${out}"
  kn_rscript R/kn_ua_s1_recompute_Ver3.R agg --out "${new}" --pilot-gate "${KN_DIR}/log/gate_ua_s1_pilot.txt" --pilot-sha "${KUR_PILOT_SHA}"
  for f in recompute_u1/u_p2.tsv recompute_u1/u_p4.tsv recompute_u1/counts.tsv recompute_u1/layer_items.tsv recompute_u2/layer_fc.tsv; do
    t="${new}/$(basename "${f}")"
    [[ ! -e "${t}" ]] || { echo "refused: ${t} exists" >&2; exit 1; }
    cp "${base}/${f}" "${t}"
    [[ "$(sha256sum "${base}/${f}" | awk '{print $1}')" == "$(sha256sum "${t}" | awk '{print $1}')" ]] || { echo "refused: the copy differs: ${f}" >&2; exit 1; }
    echo "copied ${f}"
  done
  kn_rscript R/kn_ua_s1_recompute_Ver3.R compare --mine "${new}" --out "${new}" --names "${KUR_NAMES}" --scorer "${KUR_SCORER}"
  echo "same as recompute_u1:"; for f in p2 p3 p4 p5 kh p6 p6_check p7 draw; do
    if cmp -s "${base}/recompute_u1/${f}.tsv" "${new}/${f}.tsv"; then echo "  ${f} same"; else echo "  ${f} differs"; fi
  done
  exit 0
fi

# ---- on the login node ----
what="${1:-}"; shift || true
case "${what}" in aggcompare) ;; *) echo "usage: ua_s1_recompute_job_Ver3.sh aggcompare --estimate TEXT ..." >&2; exit 2 ;; esac
estimate=""; names=""; scorer=""; pilot_sha=""; tag=u4; dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --estimate) estimate="${2:?}"; shift 2 ;; --names) names="${2:?}"; shift 2 ;;
    --scorer) scorer="${2:?}"; shift 2 ;; --pilot-sha) pilot_sha="${2:?}"; shift 2 ;; --tag) tag="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/env.sh"
cd "${KN_DIR}"
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required" >&2; exit 1; }
[[ "${tag}" =~ ^u[0-9]+$ ]] || { echo "refused: --tag uN" >&2; exit 1; }
[[ "${pilot_sha}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: --pilot-sha" >&2; exit 1; }
if true; then [[ -f "${names}" && -d "${scorer}" ]] || { echo "refused: compare needs --names FILE and --scorer DIR" >&2; exit 1; }
  names="$(cd "$(dirname "${names}")" && pwd)/$(basename "${names}")"; scorer="$(cd "${scorer}" && pwd)"; fi
kur_code_check || { echo "refused: the code differs from ${code_list}" >&2; exit 1; }
root="results_hpc/ua/${label}"
logs="${root}/recompute_${tag}_logs"
name="kn2_ua_s1_recompute_${what}"
queued="$(squeue -h -u "$(id -un)" --name="${name}" -o '%i %T')" || { echo "refused: squeue failed" >&2; exit 1; }
[[ -z "${queued}" ]] || { echo "refused: a job named ${name} is in the queue" >&2; exit 1; }
if [[ ${dry} == 1 ]]; then echo "dry run, nothing submitted: ${name} memory 32G, 12:00:00; ${estimate}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor is missing" >&2; exit 1; }
mkdir -p "${logs}"
echo "- $(date '+%Y-%m-%dT%H:%M:%S%z') ${name}: memory 32G, wall time limit 12:00:00; ${estimate}" >> "${logs}/estimate.txt"
export KUR_WHAT="${what}" KUR_TAG="${tag}" KUR_PILOT_SHA="${pilot_sha}" KUR_NAMES="${names}" KUR_SCORER="${scorer}" KN_SUPERSEDE=""
job="$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem=32G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" \
  --job-name="${name}" --output="${KN_DIR}/${logs}/%x_%j.out" --error="${KN_DIR}/${logs}/%x_%j.err" --export=ALL "${KN_DIR}/hpc/ua_s1_recompute_job_Ver3.sh")"
[[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id: ${job}" >&2; exit 1; }
printf '%s\t%s\t%s\n' "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${name}" | tee -a "${logs}/jobs.tsv"
mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="${KN_DIR}/${logs}/monitor_${job}_%j.out" \
  --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)" || { echo "the monitor of job ${job} could not be submitted: submit it by hand" >&2; exit 3; }
printf '%s\t%s\tmonitor of %s\n' "${mon}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" | tee -a "${logs}/jobs.tsv"
