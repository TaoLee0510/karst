#!/usr/bin/env bash
# L2D-A4c: a MARKED COPY of hpc/l2d_a4_score_job_submit_Ver2.sh (sha256 dac3c370...), stage 1's audited submitter of single jobs. Changed blocks are marked `L2D-A4c change`: three modes of part b, queue, time and
# monitor from part a's settings (qos xxlarge, real sbatch), the lists of rows files in the environment.
# hpc/l2d_a4c_units_job_submit.sh -- submit one of the single jobs of part b (L2D_A4_2.1b): the units table, stage C's rows files, or the unit states.
#   l2d_a4c_units_job_submit_Ver2.sh make-units-tasks --fc-label l2d_a4cpl_<date> [--mem 8G] [--time HH:MM:SS] --estimate TEXT [--dry-run]   # L2D-A4c fix1
#   l2d_a4c_units_job_submit_Ver2.sh rows --fc-label l2d_a4cpl_<date> --rows-tag rN [--mem 8G] [--time] --estimate TEXT [--dry-run] -- --fc-rows F ... --fit-rows F ...   # L2D-A4c fix1
#   l2d_a4c_units_job_submit_Ver2.sh states --fc-label l2d_a4own_<date>|l2d_a4cpl_<date> --units-tag uN --states-tag sN [--mem 16G] [--time] --estimate TEXT [--dry-run]   # L2D-A4c fix1
# The rows files are paths relative to the study folder.
# L2D-A4c fix1: Ver2 of hpc/l2d_a4c_units_job_submit.sh (which stays): the _Ver2 gate and files, the label pattern from the gate. Called as hpc/l2d_a4c_units_job_submit_Ver2.sh.   # L2D-A4c fix1
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"; source "${here}/l2d_a4c_units_gate_Ver2.sh"   # L2D-A4c fix1
usage="usage: l2d_a4c_units_job_submit_Ver2.sh make-units-tasks|rows|states --fc-label LABEL [--rows-tag rN] [--units-tag uN --states-tag sN] [--mem TIER] [--time HH:MM:SS] --estimate TEXT [--dry-run] [-- --fc-rows F ... --fit-rows F ...]"   # L2D-A4c fix1
mode="${1:?${usage}}"; shift
label=""; rtag=""; utag=""; stag=""; mem=""; tl="${l2d_a4c_time_default}"; dry=0; estimate=""; args=()   # L2D-A4c change
while [[ $# -gt 0 ]]; do
  case "$1" in
    --fc-label) label="${2:?}"; shift 2 ;; --rows-tag) rtag="${2:?}"; shift 2 ;; --units-tag) utag="${2:?}"; shift 2 ;; --states-tag) stag="${2:?}"; shift 2 ;;   # L2D-A4c change
    --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;   # L2D-A4c change
    --) shift; args=("$@"); break ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
case "${mode}" in make-units-tasks|rows|states) ;; *) echo "refused: MODE ${mode} (${usage})" >&2; exit 1 ;; esac   # L2D-A4c change
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
[[ -n "${mem}" ]] || { [[ "${mode}" == states ]] && mem=16G || mem=8G; }   # L2D-A4c change
l2d_a4cu_mem_ok "${mem}" || exit 1   # L2D-A4c change
l2d_a4cu_time_ok "${tl}" || exit 1   # L2D-A4c change
# L2D-A4c change (begin)
if [[ "${mode}" == states && "${label}" =~ ${l2d_a4cu_own_label_re} ]]; then :; else
  [[ "${label}" =~ ${l2d_a4cu_label_re} ]] || { echo "refused: --fc-label must be ${l2d_a4cu_label_word} (MODE states also takes l2d_a4own_<date>)" >&2; exit 1; }   # L2D-A4c fix1
fi
root="results_hpc/l2d/${label}"
fc_rows=(); fit_rows=()
case "${mode}" in
  rows) [[ "${rtag}" =~ ^r[0-9]+$ ]] || { echo "refused: MODE rows needs --rows-tag rN" >&2; exit 1; }
        [[ -z "${utag}${stag}" ]] || { echo "refused: MODE rows takes no units or states tag" >&2; exit 1; }
        (( ${#args[@]} > 0 && ${#args[@]} % 2 == 0 )) || { echo "refused: MODE rows needs --fc-rows F / --fit-rows F pairs after --" >&2; exit 1; }
        for (( i = 0; i < ${#args[@]}; i += 2 )); do
          v="${args[$((i + 1))]}"
          [[ "${v}" =~ ^[A-Za-z0-9_][A-Za-z0-9_./+-]*$ && "${v}" != *..* ]] || { echo "refused: a rows file must be a relative path without blanks or commas (${v})" >&2; exit 1; }
          case "${args[$i]}" in --fc-rows) fc_rows+=("${v}") ;; --fit-rows) fit_rows+=("${v}") ;; *) echo "refused: ${args[$i]} is not for ARGS" >&2; exit 1 ;; esac
        done ;;
  states) [[ "${utag}" =~ ^u[0-9]+$ && "${stag}" =~ ^s[0-9]+$ ]] || { echo "refused: MODE states needs --units-tag uN and --states-tag sN" >&2; exit 1; }
        [[ ${#args[@]} -eq 0 && -z "${rtag}" ]] || { echo "refused: MODE states takes no ARGS and no rows tag" >&2; exit 1; } ;;
  *) [[ ${#args[@]} -eq 0 && -z "${rtag}${utag}${stag}" ]] || { echo "refused: MODE make-units-tasks takes no ARGS and no tag" >&2; exit 1; } ;;
esac
# L2D-A4c change (end)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
fc_out="${KN_DIR}/${root}"
l2d_a4cu_gate "${KN_DIR}" "${label}" || exit 1   # L2D-A4c change
# L2D-A4c change (begin)
source_dir="results_hpc/l2d/${l2d_a4c_data_label}/tables"
case "${mode}" in
  make-units-tasks)
    [[ -f "${source_dir}/${l2d_a4cu_source_table}" && -f "${source_dir}/${l2d_a4cu_source_manifest}" ]] || { echo "refused: stage C's units table or its manifest is missing" >&2; exit 1; }
    [[ ! -e "${root}/tables/${l2d_a4cu_units_table}" && ! -e "${root}/tables/${l2d_a4cu_units_manifest}" ]] || { echo "refused: the units table exists (never overwritten)" >&2; exit 1; }
    files=("${l2d_a4cu_units_files[@]}"); what="units table" ;;
  rows)
    [[ -f "${root}/tables/${l2d_a4cu_units_table}" && -f "${root}/tables/${l2d_a4cu_units_manifest}" ]] || { echo "refused: the units table of the label is missing" >&2; exit 1; }
    for f in ${fc_rows[@]+"${fc_rows[@]}"} ${fit_rows[@]+"${fit_rows[@]}"}; do [[ -f "${f}" ]] || { echo "refused: the rows file is missing: ${f}" >&2; exit 1; }; done
    [[ ! -e "${root}/a4_rows_${rtag}" ]] || { echo "refused: ${root}/a4_rows_${rtag} exists (never overwritten)" >&2; exit 1; }
    files=("${l2d_a4cu_rows_files[@]}"); what="rows files, tag ${rtag}" ;;
  states)
    if [[ "${label}" =~ ${l2d_a4cu_own_label_re} ]]; then table="${root}/tables/tasks_l2d_a4o_units.tsv"; else table="${root}/tables/${l2d_a4cu_units_table}"; fi
    [[ -f "${table}" && -d "${root}/a4_units_${utag}" ]] || { echo "refused: the units table or the unit records of tag ${utag} are missing" >&2; exit 1; }
    [[ ! -e "${root}/unit_states/states_${stag}.tsv" && ! -e "${root}/unit_states/states_${stag}.txt" ]] || { echo "refused: the states tag ${stag} has files already (never overwritten)" >&2; exit 1; }
    files=("${l2d_a4cu_states_files[@]}"); what="unit states, units tag ${utag}, states tag ${stag}" ;;
esac
st1=0; out1="$(bash scripts/kn_static_check.sh "${files[@]}" hpc/l2d_a4c_units_job_submit_Ver2.sh hpc/l2d_a4c_units_job_Ver2.sh hpc/l2d_a4c_units_gate_Ver2.sh 2>&1)" || st1=$?   # L2D-A4c fix1
[[ ${st1} -eq 0 ]] || { echo "${out1}" >&2; echo "refused: the static check failed" >&2; exit 1; }
code_hash="$(l2d_a4cu_code_hash "${KN_DIR}" "${files[@]}")" || exit 1
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_a4"
name="${l2d_a4cu_job_prefix}_${mode//-/_}"
case "${mode}" in states) cpu=0.5 ;; *) cpu=0.2 ;; esac
est_line="- ${stamp} ${name}: 1 job (MODE ${mode}; ${what}), memory ${mem}, wall time limit ${tl}, one CPU, CPU hours about ${cpu}; ${estimate}"
echo "label ${label}; mode ${mode}; ${what}; memory ${mem}; time ${tl}; code hash ${code_hash}; fc rows ${fc_rows[*]:-none}; fit rows ${fit_rows[*]:-none}"
# L2D-A4c change (end)
if [[ ${dry} == 1 ]]; then echo "dry run: nothing submitted, nothing written"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission" >&2; exit 1; }
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
command -v sbatch >/dev/null 2>&1 || { echo "refused: sbatch is not on the path" >&2; exit 1; }   # L2D-A4c change
mkdir -p "${logd}/submissions" "${logd}/slurm"   # L2D-A4c change
slog="${logd}/submissions/${stamp}__a4c_${mode}.txt"   # L2D-A4c change
{ echo "# l2d_a4c_units_job_submit ${stamp}: MODE ${mode}, label ${label}, ${what}, memory ${mem}, time ${tl}"   # L2D-A4c change
  echo "# code hash ${code_hash}; fc rows ${fc_rows[*]:-none}; fit rows ${fit_rows[*]:-none}"; } > "${slog}"   # L2D-A4c change
echo "${est_line}" >> log/L2D_hpc_estimates.md
# L2D-A4c change (begin): every value in the environment (--export=ALL), with a digest the job compares
export KN_L2D_A4_MODE="${mode}" KN_L2D_LABEL="${label}" KN_CODE_HASH="${code_hash}" KN_L2D_A4_ROWS_TAG="${rtag}" KN_L2D_A4_UNITS_TAG="${utag}" KN_L2D_A4_STATES_TAG="${stag}" \
       KN_L2D_A4_FC_ROWS="${fc_rows[*]:-}" KN_L2D_A4_FIT_ROWS="${fit_rows[*]:-}" KN_SUPERSEDE=""
export KN_L2D_A4_ASKED_SHA="$(l2d_a4cu_sha_text "${mode}|${label}|${code_hash}|${rtag}|${utag}|${stag}|${KN_L2D_A4_FC_ROWS}|${KN_L2D_A4_FIT_ROWS}")"
job=$(sbatch --parsable --qos="${l2d_a4c_qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_a4c_units_job_Ver2.sh")   # L2D-A4c fix1
# L2D-A4c change (end)
[[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id" >&2; exit 1; }
now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime %s\tlabel %s\n' "${job}" "${now_s}" "${mode}" "${what}" "${mem}" "${tl}" "${label}" | tee -a "${logd}/score_jobs.tsv" >> "${slog}"   # L2D-A4c change
l2d_a4cu_monitor_logged "${add_hours}" "${job}" "${logd}/score_jobs.tsv" "${slog}" "${label}" || exit 3   # L2D-A4c change
cat "${slog}"
