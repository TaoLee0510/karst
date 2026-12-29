#!/usr/bin/env bash
# hpc/l2d_gap_submit_Ver2.sh -- Ver2 of hpc/l2d_gap_submit.sh (which stays). Differs: fc and units are refused while a job of the same name is in the queue in any state, or if squeue fails (audit S4); the code
# list and its sha256 are checked and the sha256 is printed (S5); the job modes are those of hpc/l2d_gap_job_Ver2.sh (no `test`, R5); the Ver2 array and job scripts are submitted.
#
# Submits the Slurm jobs of plan L2d-GAP from the login node (it only checks files and calls sbatch). One add-hours monitor per array and job.
#   bash hpc/l2d_gap_submit_Ver2.sh fc TABLE_NAME            --mem TIER [--list LIST | --list-file NAME] [--time HH:MM:SS] --estimate TEXT [--dry-run]
#   bash hpc/l2d_gap_submit_Ver2.sh units --tag uN           --mem TIER [--list LIST | --list-file NAME] [--time HH:MM:SS] --estimate TEXT [--dry-run]
#   bash hpc/l2d_gap_submit_Ver2.sh job MODE                 --mem TIER [--time HH:MM:SS] --estimate TEXT [--dry-run] [-- ARGS...]
#     TABLE_NAME, NAME: file names in results_hpc/l2d/<label>/tables. MODE: tables check state pilotcheck score. [--label l2d_gap_<date>]
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/env.sh"
source "${here}/l2d_gap_settings_Ver2.sh"
usage="usage: l2d_gap_submit_Ver2.sh fc TABLE_NAME | units --tag uN | job MODE  --mem TIER [--list LIST | --list-file NAME] [--time HH:MM:SS] --estimate TEXT [--label L] [--dry-run] [-- ARGS]"
what="${1:?${usage}}"; shift
table_name=""; mode=""; tag=""
case "${what}" in
  fc) table_name="${1:?${usage}}"; shift ;;
  units) table_name=tasks_l2d_gap_units.tsv ;;
  job) mode="${1:?${usage}}"; shift ;;
  *) echo "${usage}" >&2; exit 2 ;;
esac
label="${l2d_gap_label}"; mem=""; list=""; list_file=""; tl="${l2d_gap_time_default}"; estimate=""; dry=0; args=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;; --list-file) list_file="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;;
    --estimate) estimate="${2:?}"; shift 2 ;; --tag) tag="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; --) shift; args=("$@"); break ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${label}" =~ ${l2d_gap_label_re} ]] || { echo "refused: --label must be l2d_gap_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
tier_ok=0; for t in "${KN_TIERS[@]}"; do [[ "${mem}" != "${t}" ]] || tier_ok=1; done
[[ ${tier_ok} == 1 ]] || { echo "refused: --mem must be one of ${KN_TIERS[*]}" >&2; exit 1; }
[[ "${tl}" =~ ^([0-9]{2}):[0-5][0-9]:[0-5][0-9]$ ]] && (( 10#${tl:0:2} * 3600 + 10#${tl:3:2} * 60 + 10#${tl:6:2} <= 43200 )) || { echo "refused: --time is HH:MM:SS, at most 12:00:00" >&2; exit 1; }
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required (an estimate line is written before every sbatch)" >&2; exit 1; }
[[ -z "${list}" || "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --list must be a list of numbers (no throttle)" >&2; exit 1; }
[[ -z "${list}" || -z "${list_file}" ]] || { echo "refused: --list or --list-file, not both" >&2; exit 1; }
[[ "${what}" != units ]] || [[ "${tag}" =~ ^u[0-9]+$ ]] || { echo "refused: units needs --tag uN" >&2; exit 1; }
cd "${KN_DIR}"
l2d_gap_code_check || { echo "refused: the code differs from ${l2d_gap_code_list} (or the list or its sha256 is missing or differs)" >&2; exit 1; }
l2d_gap_print_list
[[ -d "${KN_DIR}/${l2d_gap_lib_name}/alfakR" ]] || { echo "refused: ${l2d_gap_lib_name} is missing" >&2; exit 1; }
root="results_hpc/l2d/${label}"; tables="${root}/tables"
stamp="$(date +%Y%m%dT%H%M%S)"; logd="${l2d_gap_logd}"
add_hours="$HOME"/submit_hourly_add_hours.sh
array_opt=(); n_tasks=1
if [[ "${what}" != job ]]; then
  [[ "${table_name}" =~ ^tasks_l2d_gap_[A-Za-z0-9_]+\.tsv$ && -f "${tables}/${table_name}" ]] || { echo "refused: no table ${tables}/${table_name}" >&2; exit 1; }
  manifest="${tables}/l2d_gap_manifest.tsv"
  [[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest}" >&2; exit 1; }
  table_sha="$(l2d_gap_sha1 "${tables}/${table_name}")"
  mf_sha="$(awk -F'\t' -v b="${table_name}" '$1 == "output" && $2 == b { print $3 }' "${manifest}")"
  [[ -n "${mf_sha}" && "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 is not the manifest's" >&2; exit 1; }
  n_rows="$(awk -F'\t' -v b="${table_name}" '$1 == "rows" && $2 == b { print $3 }' "${manifest}")"
  [[ "${n_rows}" =~ ^[0-9]+$ ]] || { echo "refused: the manifest gives no row count of ${table_name}" >&2; exit 1; }
  if [[ -n "${list_file}" ]]; then
    [[ "${list_file}" =~ ^[A-Za-z0-9_.-]+$ && -f "${tables}/${list_file}" ]] || { echo "refused: no list file ${tables}/${list_file}" >&2; exit 1; }
    list="$(tr -d ' \n' < "${tables}/${list_file}")"
    [[ "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: ${list_file} does not hold a list of numbers" >&2; exit 1; }
  fi
  [[ -n "${list}" ]] || list="1-${n_rows}"
  n_tasks="$(l2d_gap_expand "${list}" | sort -n -u | wc -l | tr -d ' ')"
  top="$(l2d_gap_expand "${list}" | sort -n | tail -1)"
  (( top <= n_rows )) || { echo "refused: the list goes past the table's ${n_rows} rows" >&2; exit 1; }
  max_array="$(scontrol show config 2>/dev/null | awk '$1 == "MaxArraySize" { print $3 }')"
  [[ ! "${max_array}" =~ ^[0-9]+$ ]] || (( top < max_array )) || { echo "refused: task number ${top} is not below MaxArraySize ${max_array} (split the list and tell the lead)" >&2; exit 1; }
  array_opt=(--array="${list}")
fi
# a remake row compares stored numbers with new ones: the nodes that made the stored records and the nodes of this partition must be one kind
if [[ "${table_name}" =~ _(Kre|Tre|Nre)\.tsv$ ]]; then
  kinds="$(bash "${here}/l2d_form_nodekinds.sh" "${tables}/l2d_gap_remake_nodes.txt" | awk -F'\t' 'NR > 1 { print $2 }' | sort -u)"
  here_kinds="$(sinfo -h -o '%f' | sort -u)"
  [[ "$(printf '%s\n' "${kinds}" "${here_kinds}" | sort -u | grep -c .)" == 1 && "${kinds}" != unknown ]] || { echo "refused: the node kinds differ (stored: ${kinds//$'\n'/ }; partition: ${here_kinds//$'\n'/ }): tell the lead" >&2; exit 1; }
fi
case "${what}" in
  fc) name="${l2d_gap_prefix}_fc_${table_name#tasks_l2d_gap_fc_}"; name="${name%.tsv}"; kind=fc ;;
  units) name="${l2d_gap_prefix}_units_${tag}"; kind=units ;;
  job)
    case "${mode}" in tables|check|state|pilotcheck|score) ;; *) echo "refused: unknown mode ${mode}" >&2; exit 1 ;; esac
    for a in ${args[@]+"${args[@]}"}; do [[ "${a}" =~ ^[A-Za-z0-9_./=:-]+$ ]] || { echo "refused: an argument holds another character: ${a}" >&2; exit 1; }; done
    name="${l2d_gap_prefix}_${mode}"; kind=job ;;
esac
# no two writers: an array of rows is refused while a job of the same name is in the queue in any state (one squeue call; a failing squeue refuses)
if [[ "${what}" != job ]]; then
  queued="$(squeue -h -u "$(id -un)" -t all --name="${name}" -o '%i %T')" || { echo "refused: squeue failed: it cannot be told whether ${name} is in the queue" >&2; exit 1; }
  [[ -z "${queued}" ]] || { echo "refused: a job named ${name} is in the queue (two writers of one record): $(printf '%s' "${queued}" | head -n 3 | tr '\n' ';')" >&2; exit 1; }
fi
est_line="- ${stamp} ${name}: ${n_tasks} task(s)${table_name:+ (table ${table_name})}, memory ${mem}, wall time limit ${tl}; ${estimate}"
if [[ ${dry} == 1 ]]; then echo "dry run, nothing submitted: ${est_line#- }"; [[ ${#array_opt[@]} -eq 0 ]] || echo "  ${array_opt[*]}"; [[ ${#args[@]} -eq 0 ]] || echo "  args: ${args[*]}"; exit 0; fi
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
command -v sbatch >/dev/null 2>&1 || { echo "refused: sbatch is not on the path" >&2; exit 1; }
mkdir -p "${logd}/submissions" "${logd}/slurm"
echo "${est_line}" >> log/L2D_hpc_estimates.md
export KN_GAP_KIND="${kind}" KN_GAP_MODE="${mode}" KN_GAP_ARGS="${args[*]-}" KN_L2D_LABEL="${label}" KN_GAP_TABLE="${table_name:+${tables}/${table_name}}" KN_L2D_GAP_TAG="${tag}" KN_MEM_TIER="${mem}" KN_SUPERSEDE=""
script=hpc/l2d_gap_array_task_Ver2.sh; out="${logd}/slurm/${name}_%A_%a"
if [[ "${what}" == job ]]; then script=hpc/l2d_gap_job_Ver2.sh; out="${logd}/slurm/${name}_%j"; fi
job="$(sbatch --parsable --qos="${l2d_gap_qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" ${array_opt[@]+"${array_opt[@]}"} \
  --job-name="${name}" --output="${KN_DIR}/${out}.out" --error="${KN_DIR}/${out}.err" --export=ALL "${KN_DIR}/${script}")"
[[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id: ${job}" >&2; exit 1; }
printf '%s\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tlabel %s\n' "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${name}" "${table_name:-job}" "${list:-1}" "${mem}" "${tl}" "${label}" | tee -a "${logd}/jobs.tsv" | tee "${logd}/submissions/${stamp}__${name}.txt"
mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="${KN_DIR}/${logd}/slurm/monitor_${job}_%j.out" \
  --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)" || { echo "the monitor of job ${job} could not be submitted: submit it by hand" >&2; exit 3; }
printf '%s\t%s\tmonitor of %s\n' "${mon}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" | tee -a "${logd}/jobs.tsv"
