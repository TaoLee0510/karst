#!/usr/bin/env bash
# L2D-A4n fix1: Ver2 of hpc/l2d_a4n_units_job_submit.sh (which stays): the _Ver2 files of fix round 1 of step 3.1 part b are named; no other line is changed unless marked.   # L2D-A4n fix1
# L2D-A4n change (begin): new header; the original's header follows
# hpc/l2d_a4n_units_job_submit_Ver2.sh -- submits the units table or the state count of the ten new base seeds (line L2d, Amendment 4).   # L2D-A4n fix1
# A MARKED COPY of hpc/l2d_a4c_units_job_submit_Ver2.sh (sha256 00d54b241238052ef4ee977020b94c1f888032fcbcf16e4ec08adf8b90692dba).
# Changed lines stand between `L2D-A4n change (begin)` and `(end)`; every other line is the original's.
# L2D-A4n change (end)
# L2D-A4c: a MARKED COPY of hpc/l2d_a4_score_job_submit_Ver2.sh (sha256 dac3c370...), stage 1's audited submitter of single jobs. Changed blocks are marked `L2D-A4c change`: three modes of part b, queue, time and
# monitor from part a's settings (qos xxlarge, real sbatch), the lists of rows files in the environment.
# L2D-A4n change (begin)
# hpc/l2d_a4n_units_job_submit_Ver2.sh -- submit one single job of the unit step of the ten new base seeds: the units table or the unit states.   # L2D-A4n fix1
#   l2d_a4n_units_job_submit_Ver2.sh make-units-tasks --fc-label l2d_a4new_<date> [--mem 8G] [--time HH:MM:SS] --estimate TEXT [--dry-run]   # L2D-A4n fix1
#   l2d_a4n_units_job_submit_Ver2.sh states --fc-label l2d_a4new_<date> --units-tag uN --states-tag sN [--mem 16G] [--time] --estimate TEXT [--dry-run]   # L2D-A4n fix1
# L2D-A4c fix1: Ver2 of hpc/l2d_a4c_units_job_submit.sh (which stays): the _Ver2 gate and files, the label pattern from the gate. Called as hpc/l2d_a4n_units_job_submit_Ver2.sh.   # L2D-A4c fix1   # L2D-A4n fix1
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"; source "${here}/l2d_a4n_units_gate_Ver2.sh"   # L2D-A4c fix1   # L2D-A4n fix1
usage="usage: l2d_a4n_units_job_submit_Ver2.sh make-units-tasks|states --fc-label LABEL [--units-tag uN --states-tag sN] [--mem TIER] [--time HH:MM:SS] --estimate TEXT [--dry-run]"   # L2D-A4c fix1   # L2D-A4n fix1
mode="${1:?${usage}}"; shift
label=""; utag=""; stag=""; mem=""; tl="${l2d_a4n_time_default}"; dry=0; estimate=""   # L2D-A4c change
while [[ $# -gt 0 ]]; do
  case "$1" in
    --fc-label) label="${2:?}"; shift 2 ;; --units-tag) utag="${2:?}"; shift 2 ;; --states-tag) stag="${2:?}"; shift 2 ;;   # L2D-A4c change
    --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;   # L2D-A4c change
# L2D-A4n change (end)
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
# L2D-A4n change (begin)
case "${mode}" in make-units-tasks|states) ;; *) echo "refused: MODE ${mode} (${usage})" >&2; exit 1 ;; esac   # L2D-A4c change
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
[[ -n "${mem}" ]] || { [[ "${mode}" == states ]] && mem=16G || mem=8G; }   # L2D-A4c change
l2d_a4nu_mem_ok "${mem}" || exit 1   # L2D-A4c change
l2d_a4nu_time_ok "${tl}" || exit 1   # L2D-A4c change
# L2D-A4c change (begin)
[[ "${label}" =~ ${l2d_a4nu_label_re} ]] || { echo "refused: --fc-label must be ${l2d_a4nu_label_word}" >&2; exit 1; }
root="results_hpc/l2d/${label}"
case "${mode}" in
  states) [[ "${utag}" =~ ^u[0-9]+$ && "${stag}" =~ ^s[0-9]+$ ]] || { echo "refused: MODE states needs --units-tag uN and --states-tag sN" >&2; exit 1; } ;;
  *) [[ -z "${utag}${stag}" ]] || { echo "refused: MODE make-units-tasks takes no tag" >&2; exit 1; } ;;
# L2D-A4n change (end)
esac
# L2D-A4c change (end)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
fc_out="${KN_DIR}/${root}"
# L2D-A4n change (begin)
l2d_a4nu_gate "${KN_DIR}" "${label}" || exit 1   # L2D-A4c change
# L2D-A4c change (begin)
source_dir="${root}/tables"
case "${mode}" in
  make-units-tasks)
    [[ -f "${source_dir}/${l2d_a4nu_source_table}" && -f "${source_dir}/${l2d_a4nu_source_manifest}" ]] || { echo "refused: the units source table or its manifest is missing" >&2; exit 1; }
    [[ ! -e "${root}/tables/${l2d_a4nu_units_manifest}" ]] || { echo "refused: the units table and its manifest exist (never overwritten)" >&2; exit 1; }
    files=("${l2d_a4nu_units_files[@]}"); what="units table" ;;
  states)
    table="${root}/tables/${l2d_a4nu_units_table}"
    [[ -f "${table}" && -d "${root}/a4_units_${utag}" ]] || { echo "refused: the units table or the unit records of tag ${utag} are missing" >&2; exit 1; }
    [[ ! -e "${root}/unit_states/states_${stag}.tsv" && ! -e "${root}/unit_states/states_${stag}.txt" ]] || { echo "refused: the states tag ${stag} has files already (never overwritten)" >&2; exit 1; }
    files=("${l2d_a4nu_states_files[@]}"); what="unit states, units tag ${utag}, states tag ${stag}" ;;
esac
st1=0; out1="$(bash scripts/kn_static_check.sh "${files[@]}" hpc/l2d_a4n_units_job_submit_Ver2.sh hpc/l2d_a4n_units_job_Ver2.sh hpc/l2d_a4n_units_gate_Ver2.sh 2>&1)" || st1=$?   # L2D-A4c fix1   # L2D-A4n fix1
[[ ${st1} -eq 0 ]] || { echo "${out1}" >&2; echo "refused: the static check failed" >&2; exit 1; }
code_hash="$(l2d_a4nu_code_hash "${KN_DIR}" "${files[@]}")" || exit 1
stamp="$(date +%Y%m%dT%H%M%S)"; logd="${l2d_a4n_logd}"
name="${l2d_a4nu_job_prefix}_${mode//-/_}"
case "${mode}" in states) cpu=0.5 ;; *) cpu=0.2 ;; esac
est_line="- ${stamp} ${name}: 1 job (MODE ${mode}; ${what}), memory ${mem}, wall time limit ${tl}, one CPU, CPU hours about ${cpu}; ${estimate}"
echo "label ${label}; mode ${mode}; ${what}; memory ${mem}; time ${tl}; code hash ${code_hash}"
# L2D-A4n change (end)
# L2D-A4c change (end)
if [[ ${dry} == 1 ]]; then echo "dry run: nothing submitted, nothing written"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission" >&2; exit 1; }
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
command -v sbatch >/dev/null 2>&1 || { echo "refused: sbatch is not on the path" >&2; exit 1; }   # L2D-A4c change
mkdir -p "${logd}/submissions" "${logd}/slurm"   # L2D-A4c change
# L2D-A4n change (begin)
slog="${logd}/submissions/${stamp}__a4n_${mode}.txt"   # L2D-A4c change
{ echo "# l2d_a4n_units_job_submit ${stamp}: MODE ${mode}, label ${label}, ${what}, memory ${mem}, time ${tl}"   # L2D-A4c change
  echo "# code hash ${code_hash}"; } > "${slog}"   # L2D-A4c change
echo "${est_line}" >> log/L2D_hpc_estimates.md
# L2D-A4c change (begin): every value in the environment (--export=ALL), with a digest the job compares
export KN_L2D_A4_MODE="${mode}" KN_L2D_LABEL="${label}" KN_CODE_HASH="${code_hash}" KN_L2D_A4_UNITS_TAG="${utag}" KN_L2D_A4_STATES_TAG="${stag}" KN_SUPERSEDE=""
export KN_L2D_A4_ASKED_SHA="$(l2d_a4nu_sha_text "${mode}|${label}|${code_hash}|${utag}|${stag}")"
job=$(sbatch --parsable --qos="${l2d_a4n_qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_a4n_units_job_Ver2.sh")   # L2D-A4c fix1   # L2D-A4n fix1
# L2D-A4n change (end)
# L2D-A4c change (end)
[[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id" >&2; exit 1; }
now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime %s\tlabel %s\n' "${job}" "${now_s}" "${mode}" "${what}" "${mem}" "${tl}" "${label}" | tee -a "${logd}/score_jobs.tsv" >> "${slog}"   # L2D-A4c change
# L2D-A4n change (begin)
l2d_a4nu_monitor_logged "${add_hours}" "${job}" "${logd}/score_jobs.tsv" "${slog}" "${label}" || exit 3   # L2D-A4c change
# L2D-A4n change (end)
cat "${slog}"
