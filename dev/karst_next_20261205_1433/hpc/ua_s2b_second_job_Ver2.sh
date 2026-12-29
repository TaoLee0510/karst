#!/usr/bin/env bash
# Ver2 (rulings of main, briefs/UA_2B.1b_answers.md, point 4): from hpc/ua_s2b_second_job.sh (sha256 9bc7aa58c0671459f2e01e71532813c692760356adb47e92986da6841f265379).
# hpc/ua_s2b_second_job_Ver2.sh -- line UA, stage 2B: submits and runs R/kn_ua_s2b_second_Ver2.R (from hpc/ua_2a2_second_job_Ver2.sh,
# sha256 338fdf43f2158a61ea7016fdc9b64f712e00e8fc616d036d2855f6bd4bbd3237). One file for both sides.
# From the login node, in the study folder:
#   bash hpc/ua_s2b_second_job_Ver2.sh tests --estimate TEXT [--dry-run]     made-up records only
#   bash hpc/ua_s2b_second_job_Ver2.sh a5    --estimate TEXT [--dry-run]     check A5: pilot tables (new and old key words), pilot unit
#                                                                       records, comparison with ua_s2b_20260101/a5_new
#   bash hpc/ua_s2b_second_job_Ver2.sh run   --label ua_s2b_YYYYMMDD [--tag u1] --estimate TEXT [--dry-run]   check B5 (needs the gate)
#   bash hpc/ua_s2b_second_job_Ver2.sh a5compare|compare [--label L] --estimate TEXT                          the comparison alone
# qos xxlarge, 1 CPU, 12:00:00, 8G; each job with its own add-hours monitor in qos small for 3 days.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
code_list=results_local/ua/code/code_set_ua_s2b_second_Ver2.txt
prog=R/kn_ua_s2b_second_Ver2.R

code_check() {
  [[ -s "${code_list}" && -s "${code_list%.txt}.sha256" ]] || return 1
  [[ "$(sha256sum "${code_list}" | awk '{print $1}')" == "$(awk 'NR == 1 {print $1}' "${code_list%.txt}.sha256")" ]] || return 1
  sha256sum --quiet -c "${code_list}"
}

if [[ -n "${U3_WHAT:-}" && -n "${SLURM_JOB_ID:-}" ]]; then
  # ---- on the compute node ----
  cd "${SLURM_SUBMIT_DIR}"
  source hpc/env.sh || exit 1
  [[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set" >&2; exit 1; }
  kn_load_hpc; kn_verify_sif
  cd "${KN_DIR}"
  code_check || { echo "refused: the code differs from ${code_list}" >&2; exit 1; }
  case "${U3_WHAT}" in
    tests)
      kn_rscript R/tests/test_ua_s2b_second_Ver2.R
      kn_rscript "${prog}" setup ;;
    a5)
      kn_rscript "${prog}" tables --pilot
      kn_rscript "${prog}" tables --pilot --words old
      kn_rscript "${prog}" units --pilot
      kn_rscript "${prog}" compare --pilot ;;
    a5compare) kn_rscript "${prog}" compare --pilot ;;
    run)
      kn_rscript "${prog}" tables --label "${U3_LABEL}" --tag "${U3_TAG}"
      kn_rscript "${prog}" units --label "${U3_LABEL}" --tag "${U3_TAG}"
      kn_rscript "${prog}" compare --label "${U3_LABEL}" --tag "${U3_TAG}" ;;
    compare) kn_rscript "${prog}" compare --label "${U3_LABEL}" --tag "${U3_TAG}" ;;
  esac
  exit 0
fi

# ---- on the login node ----
what="${1:-}"; shift || true
case "${what}" in tests|a5|a5compare|run|compare) ;; *) echo "usage: ua_s2b_second_job_Ver2.sh tests|a5|a5compare|run|compare --estimate TEXT [--label L] [--tag u1] [--dry-run]" >&2; exit 2 ;; esac
estimate=""; dry=0; label=""; tag="u1"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --estimate) estimate="${2:?}"; shift 2 ;; --label) label="${2:?}"; shift 2 ;; --tag) tag="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/env.sh"
cd "${KN_DIR}"
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required" >&2; exit 1; }
code_check || { echo "refused: the code differs from ${code_list}" >&2; exit 1; }
case "${what}" in
  run|compare) [[ -n "${label}" ]] || { echo "refused: --label is required" >&2; exit 1; }; root="results_hpc/ua/${label}" ;;
  *) label=""; root="results_hpc/ua/ua_s2b_20260101" ;;
esac
logs="${root}/second_logs"
n="kn2_ua_2b_second_${what}"
queued="$(squeue -h -u "$(id -un)" -o '%j' | grep -Ec '^kn2_ua_2b_second_' || true)"
[[ "${queued}" == 0 ]] || { echo "refused: a job of the second program is in the queue" >&2; exit 1; }
if [[ ${dry} == 1 ]]; then echo "dry run, nothing submitted: ${what} ${label}; ${estimate}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor is missing" >&2; exit 1; }
mkdir -p "${logs}"
echo "- $(date '+%Y-%m-%dT%H:%M:%S%z') ${what}: wall time limit 12:00:00; ${estimate}" >> "${logs}/estimate.txt"
export U3_WHAT="${what}" U3_LABEL="${label}" U3_TAG="${tag}" KN_SUPERSEDE=""
job="$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem=8G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" \
  --job-name="${n}" --output="${KN_DIR}/${logs}/%x_%A.out" --error="${KN_DIR}/${logs}/%x_%A.err" --export=ALL "${KN_DIR}/hpc/ua_s2b_second_job_Ver2.sh")"
[[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id: ${job}" >&2; exit 1; }
printf '%s\t%s\t%s\n' "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${n}" | tee -a "${logs}/jobs.tsv"
mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="${KN_DIR}/${logs}/monitor_${job}_%j.out" \
  --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)" || { echo "the monitor of job ${job} could not be submitted: submit it by hand" >&2; exit 3; }
printf '%s\t%s\tmonitor of %s\n' "${mon}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" | tee -a "${logs}/jobs.tsv"
