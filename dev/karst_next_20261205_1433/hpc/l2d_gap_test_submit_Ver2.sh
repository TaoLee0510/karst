#!/usr/bin/env bash
# hpc/l2d_gap_test_submit_Ver2.sh -- Ver2 of hpc/l2d_gap_test_submit.sh (which stays). Differs: it submits hpc/l2d_gap_test_job_Ver2.sh (one data set per job, production wrappers, code list v3 with its sha256).
#
# Submits one test job of plan L2d-GAP and its add-hours monitor, from the login node.
#   bash hpc/l2d_gap_test_submit_Ver2.sh NAME --mem TIER --estimate TEXT [--dry-run] -- SRC_TABLES ID LABEL SMALL_LABEL [build]
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/env.sh"
source "${here}/l2d_gap_settings_Ver2.sh"
usage="usage: l2d_gap_test_submit_Ver2.sh NAME --mem TIER --estimate TEXT [--dry-run] -- ARGS"
name_part="${1:?${usage}}"; shift
mem=""; estimate=""; dry=0; args=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --mem) mem="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; --) shift; args=("$@"); break ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${name_part}" =~ ^[A-Za-z0-9_]+$ ]] || { echo "refused: NAME holds another character" >&2; exit 1; }
tier_ok=0; for t in "${KN_TIERS[@]}"; do [[ "${mem}" != "${t}" ]] || tier_ok=1; done
[[ ${tier_ok} == 1 ]] || { echo "refused: --mem must be one of ${KN_TIERS[*]}" >&2; exit 1; }
[[ -n "${estimate}" && ${#args[@]} -gt 0 ]] || { echo "refused: --estimate and the arguments after -- are required" >&2; exit 1; }
for a in "${args[@]}"; do [[ "${a}" =~ ^[A-Za-z0-9_./=:-]+$ ]] || { echo "refused: an argument holds another character: ${a}" >&2; exit 1; }; done
cd "${KN_DIR}"
l2d_gap_code_check || { echo "refused: the code differs from ${l2d_gap_code_list}" >&2; exit 1; }
l2d_gap_print_list
stamp="$(date +%Y%m%dT%H%M%S)"; logd="${l2d_gap_logd}"; name="${l2d_gap_prefix}_test_${name_part}"
add_hours="$HOME"/submit_hourly_add_hours.sh
est_line="- ${stamp} ${name}: 1 task, memory ${mem}, wall time limit ${l2d_gap_time_default}; ${estimate}"
if [[ ${dry} == 1 ]]; then echo "dry run, nothing submitted: ${est_line#- }"; echo "  args: ${args[*]}"; exit 0; fi
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
mkdir -p "${logd}/submissions" "${logd}/slurm"
echo "${est_line}" >> log/L2D_hpc_estimates.md
export KN_GAP_ARGS="${args[*]}"
job="$(sbatch --parsable --qos="${l2d_gap_qos}" --time="${l2d_gap_time_default}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_gap_test_job_Ver2.sh")"
[[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id: ${job}" >&2; exit 1; }
printf '%s\t%s\t%s\t%s\tmem %s\n' "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${name}" "${args[*]}" "${mem}" | tee -a "${logd}/jobs.tsv" | tee "${logd}/submissions/${stamp}__${name}.txt"
mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="${KN_DIR}/${logd}/slurm/monitor_${job}_%j.out" \
  --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)" || { echo "the monitor of job ${job} could not be submitted: submit it by hand" >&2; exit 3; }
printf '%s\t%s\tmonitor of %s\n' "${mon}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" | tee -a "${logd}/jobs.tsv"
