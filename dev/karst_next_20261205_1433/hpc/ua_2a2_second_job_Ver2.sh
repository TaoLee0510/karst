#!/usr/bin/env bash
# hpc/ua_2a2_second_job_Ver2.sh -- line UA, step 2A.12s: submits and runs R/kn_ua_2a2_second_Ver2.R. One file for both.
# Original: hpc/ua_2a2_second_job.sh. Added: `one WHAT` (one part again), narrower queue check, list and program Ver2.
# From the login node, in the study folder:
#   bash hpc/ua_2a2_second_job_Ver2.sh tests   --estimate TEXT [--dry-run]    made-up records only
#   bash hpc/ua_2a2_second_job_Ver2.sh run     --estimate TEXT [--dry-run]    part B, scoring main: sheet, 8 table parts, 8 signal parts,
#                                                                        12 layer parts, then cross and draw, then compare
#   bash hpc/ua_2a2_second_job_Ver2.sh one WHAT [--array LIST] [--mem SIZE] --estimate TEXT   one part again (WHAT: sheet,
#                                  tables, signal, layer, cross, draw, compare, dtables, dcross, dcompare)
#   bash hpc/ua_2a2_second_job_Ver2.sh default --estimate TEXT [--dry-run]    the scoring default: 8 table parts, cross, compare
# qos xxlarge, 1 CPU, at most 12:00:00, 8G (layer: 32G), all on the sbatch command line; each job with its own add-hours
# monitor in qos small for 3 days.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
label=ua_s2a2_20261226
code_list=results_local/ua/code/code_set_ua_2a2_second_Ver2.txt
sets=(pilot_own_pool3 pilot_cpl_old15 pilot_bg-G pilot_bg-MG)
engines=(abm5 det)
n_layer=12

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
  prog=R/kn_ua_2a2_second_Ver2.R
  i="${SLURM_ARRAY_TASK_ID:-0}"
  case "${U3_WHAT}" in
    tests)
      rc=0
      for p in 1 2 3; do kn_rscript R/tests/test_ua_2a2_second_Ver2.R "${p}" || rc=1; done
      kn_rscript "${prog}" setup || rc=1
      exit ${rc} ;;
    sheet) kn_rscript "${prog}" sheet ;;
    tables|signal) kn_rscript "${prog}" "${U3_WHAT}" --set "${sets[$(( i / 2 ))]}" --engine "${engines[$(( i % 2 ))]}" ;;
    layer) kn_rscript "${prog}" layer --chunk "$(( i + 1 ))" --of "${n_layer}" ;;
    cross|draw|compare) kn_rscript "${prog}" "${U3_WHAT}" ;;
    dtables) kn_rscript "${prog}" tables --set "${sets[$(( i / 2 ))]}" --engine "${engines[$(( i % 2 ))]}" --scoring default ;;
    dcross) kn_rscript "${prog}" cross --scoring default ;;
    dcompare) kn_rscript "${prog}" compare --scoring default ;;
  esac
  exit 0
fi

# ---- on the login node ----
what="${1:-}"; shift || true
one=""; array=""; mem=""
if [[ "${what}" == one ]]; then one="${1:-}"; shift || true
  case "${one}" in sheet|tables|signal|layer|cross|draw|compare|dtables|dcross|dcompare) ;; *) echo "unknown part: ${one}" >&2; exit 2 ;; esac
fi
case "${what}" in tests|run|default|one) ;; *) echo "usage: ua_2a2_second_job_Ver2.sh tests|run|default|one --estimate TEXT [--dry-run]" >&2; exit 2 ;; esac
estimate=""; dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; --array) array="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/env.sh"
cd "${KN_DIR}"
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required" >&2; exit 1; }
code_check || { echo "refused: the code differs from ${code_list}" >&2; exit 1; }
root="results_hpc/ua/${label}"
logs="${root}/second_logs"
case "${what}" in
  tests) names='tests' ;;
  run) names='sheet|tables|signal|layer|cross|draw|compare' ;;
  default) names='dtables|dcross|dcompare' ;;
  one) names="${one}" ;;
esac
queued="$(squeue -h -u "$(id -un)" -o '%j' | grep -Ec "^kn2_ua_2a2_second_(${names})\$" || true)"
[[ "${queued}" == 0 ]] || { echo "refused: a job of these parts is in the queue" >&2; exit 1; }
if [[ "${what}" == run ]] && compgen -G "${root}/second_u1/*/*.tsv" >/dev/null; then echo "refused: ${root}/second_u1 holds tables" >&2; exit 1; fi
if [[ "${what}" == default ]] && compgen -G "${root}/second_u1_default/*/*.tsv" >/dev/null; then echo "refused: ${root}/second_u1_default holds tables" >&2; exit 1; fi
if [[ ${dry} == 1 ]]; then echo "dry run, nothing submitted: ${what} ${one} ${array} ${mem}; ${estimate}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor is missing" >&2; exit 1; }
mkdir -p "${logs}"
echo "- $(date '+%Y-%m-%dT%H:%M:%S%z') ${what}: wall time limit 12:00:00; ${estimate}" >> "${logs}/estimate.txt"

submit() {   # $1 what, $2 memory, further arguments to sbatch
  local w="$1" mem="$2" n job mon qos; shift 2
  n="kn2_ua_2a2_second_${w}"
  export U3_WHAT="${w}" KN_SUPERSEDE=""
  job="$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" "$@" \
    --job-name="${n}" --output="${KN_DIR}/${logs}/%x_%A_%a.out" --error="${KN_DIR}/${logs}/%x_%A_%a.err" --export=ALL "${KN_DIR}/hpc/ua_2a2_second_job_Ver2.sh")"
  [[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id: ${job}" >&2; exit 1; }
  qos="$(squeue -h -j "${job}" -o '%q' | head -n 1 || true)"
  [[ -z "${qos}" || "${qos}" == xxlarge ]] || echo "NOTE: job ${job} has qos ${qos}, not xxlarge" >&2
  printf '%s\t%s\t%s\t%s\n' "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${n}" "${qos}" | tee -a "${logs}/jobs.tsv"
  mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="${KN_DIR}/${logs}/monitor_${job}_%j.out" \
    --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)" || { echo "the monitor of job ${job} could not be submitted: submit it by hand" >&2; exit 3; }
  printf '%s\t%s\tmonitor of %s\n' "${mon}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" | tee -a "${logs}/jobs.tsv"
  last_job="${job}"
}

case "${what}" in
  tests) submit tests 8G ;;
  run)
    submit sheet 8G; sheet_job="${last_job}"
    submit tables 8G --array=0-7; t="${last_job}"
    submit signal 8G --array=0-7; s="${last_job}"
    submit layer 32G --array="0-$(( n_layer - 1 ))"; l="${last_job}"
    submit cross 8G --dependency="afterok:${sheet_job}"; c="${last_job}"
    submit draw 8G --dependency="afterok:${sheet_job}"; d="${last_job}"
    submit compare 8G --dependency="afterok:${t}:${s}:${l}:${c}:${d}" ;;
  one)
    if [[ -z "${mem}" ]]; then if [[ "${one}" == layer ]]; then mem=32G; else mem=8G; fi; fi
    if [[ -n "${array}" ]]; then submit "${one}" "${mem}" --array="${array}"; else
      case "${one}" in tables|signal|layer|dtables) echo "refused: ${one} needs --array" >&2; exit 1 ;; esac
      submit "${one}" "${mem}"; fi ;;
  default)
    submit dtables 8G --array=0-7; t="${last_job}"
    submit dcross 8G; c="${last_job}"
    submit dcompare 8G --dependency="afterok:${t}:${c}" ;;
esac
