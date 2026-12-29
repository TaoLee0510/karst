#!/usr/bin/env bash
# hpc/ua_s1_axis1_submit_Ver2.sh -- (second version: the scripts and code list of the fix round) submits the Slurm jobs of line UA, step 1.2s part B, from the login node (it only checks files and calls sbatch), as hpc/ua_s1_submit.sh. One add-hours monitor per array and job.
#   bash hpc/ua_s1_axis1_submit_Ver2.sh profile own|cpl --tag uN --label L --mem TIER [--list LIST] [--time HH:MM:SS] --estimate TEXT [--dry-run]
#   bash hpc/ua_s1_axis1_submit_Ver2.sh job tables|score       --label L --mem TIER [--time HH:MM:SS] --estimate TEXT [--dry-run] [-- ARGS...]
#     L: ua_s1_<date>. score: ARGS are --root results_hpc/ua/L --tag uN --gap-gate FILE --gap-tag uM [--missing-ok FILE] [--check-explained FILE]
# Order (spec 8.1): job tables; profile own; profile cpl; job score (only after the gap experiment's recomputation agrees). The score job runs before part A's score job.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/env.sh"
source "${here}/ua_s1_axis1_settings_Ver2.sh"
usage="usage: ua_s1_axis1_submit_Ver2.sh profile own|cpl --tag uN | job tables|score  --label L --mem TIER [--list LIST] [--time HH:MM:SS] --estimate TEXT [--dry-run] [-- ARGS]"
what="${1:?${usage}}"; shift
pop=""; mode=""; tag=""
case "${what}" in
  profile) pop="${1:?${usage}}"; shift; [[ "${pop}" == own || "${pop}" == cpl ]] || { echo "${usage}" >&2; exit 2; } ;;
  job) mode="${1:?${usage}}"; shift; [[ "${mode}" == tables || "${mode}" == score ]] || { echo "${usage}" >&2; exit 2; } ;;
  *) echo "${usage}" >&2; exit 2 ;;
esac
label=""; mem=""; list=""; tl="${ua_s1_time_default}"; estimate=""; dry=0; args=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;;
    --estimate) estimate="${2:?}"; shift 2 ;; --tag) tag="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; --) shift; args=("$@"); break ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${label}" =~ ${ua_s1_label_re} ]] || { echo "refused: --label must be ua_s1_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
tier_ok=0; for t in "${ua_s1_tiers[@]}"; do [[ "${mem}" != "${t}" ]] || tier_ok=1; done
[[ ${tier_ok} == 1 ]] || { echo "refused: --mem must be one of ${ua_s1_tiers[*]}" >&2; exit 1; }
[[ "${tl}" =~ ^([0-9]{2}):[0-5][0-9]:[0-5][0-9]$ ]] && (( 10#${tl:0:2} * 3600 + 10#${tl:3:2} * 60 + 10#${tl:6:2} <= 43200 )) || { echo "refused: --time is HH:MM:SS, at most 12:00:00" >&2; exit 1; }
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required (an estimate line is written before every sbatch)" >&2; exit 1; }
[[ -z "${list}" || "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --list must be a list of numbers (no throttle)" >&2; exit 1; }
[[ "${what}" != profile ]] || [[ "${tag}" =~ ^u[0-9]+$ ]] || { echo "refused: profile needs --tag uN" >&2; exit 1; }
for a in ${args[@]+"${args[@]}"}; do [[ "${a}" =~ ^[A-Za-z0-9_./=:-]+$ ]] || { echo "refused: an argument holds another character: ${a}" >&2; exit 1; }; done
cd "${KN_DIR}"
ua_s1_code_check || { echo "refused: the code differs from ${ua_s1_code_list} (or the list or its sha256 is missing or differs)" >&2; exit 1; }
ua_s1_print_list
for l in "${ua_s1_axis1_lib_own}" "${ua_s1_axis1_lib_cpl}"; do [[ -d "${KN_DIR}/${l}/karst" ]] || { echo "refused: ${l}/karst is missing" >&2; exit 1; }; done
root="results_hpc/ua/${label}"; tables="${root}/tables"
stamp="$(date +%Y%m%dT%H%M%S)"; logd="${ua_s1_logd}"
add_hours="$HOME"/submit_hourly_add_hours.sh
array_opt=(); n_tasks=1; table_name=""
if [[ "${what}" == profile ]]; then
  table_name="tasks_ua_axis1_${pop}.tsv"
  manifest="${tables}/ua_axis1_manifest.tsv"
  [[ -f "${tables}/${table_name}" && -f "${manifest}" ]] || { echo "refused: no table ${tables}/${table_name} or no manifest" >&2; exit 1; }
  mf_sha="$(awk -F'\t' -v b="${table_name}" '$1 == "output" && $2 == b { print $3 }' "${manifest}")"
  [[ -n "${mf_sha}" && "${mf_sha}" == "$(ua_s1_sha1 "${tables}/${table_name}")" ]] || { echo "refused: the table's sha256 is not the manifest's" >&2; exit 1; }
  n_max="$(awk -F'\t' -v b="${table_name}" '$1 == "tasks" && $2 == b { print $3 }' "${manifest}")"
  [[ "${n_max}" =~ ^[0-9]+$ ]] && (( n_max > 0 )) || { echo "refused: the manifest gives no task count of ${table_name}" >&2; exit 1; }
  [[ -n "${list}" ]] || list="1-${n_max}"
  n_tasks="$(ua_s1_expand "${list}" | sort -n -u | wc -l | tr -d ' ')"
  top="$(ua_s1_expand "${list}" | sort -n | tail -1)"
  (( top <= n_max )) || { echo "refused: the list goes past the table's ${n_max} tasks" >&2; exit 1; }
  array_opt=(--array="${list}")
  name="${ua_s1_prefix}_${pop}_${tag}"
else
  name="${ua_s1_prefix}_${mode}"
fi
# no two writers: refused while a job of the same name is in the queue in any state (one squeue call; a failing squeue refuses)
queued="$(squeue -h -u "$(id -un)" -t all --name="${name}" -o '%i %T')" || { echo "refused: squeue failed: it cannot be told whether ${name} is in the queue" >&2; exit 1; }
if [[ "${what}" == profile ]]; then
  [[ -z "${queued}" ]] || { echo "refused: a job named ${name} is in the queue (two writers of one record): $(printf '%s' "${queued}" | head -n 3 | tr '\n' ';')" >&2; exit 1; }
else
  if printf '%s\n' "${queued}" | grep -Eq ' (PENDING|RUNNING|CONFIGURING|COMPLETING|REQUEUED|SUSPENDED)$'; then echo "refused: a job named ${name} is waiting or running" >&2; exit 1; fi
fi
est_line="- ${stamp} ${name}: ${n_tasks} task(s)${table_name:+ (table ${table_name})}, memory ${mem}, wall time limit ${tl}; ${estimate}"
if [[ ${dry} == 1 ]]; then echo "dry run, nothing submitted: ${est_line#- }"; [[ ${#array_opt[@]} -eq 0 ]] || echo "  ${array_opt[*]}"; [[ ${#args[@]} -eq 0 ]] || echo "  args: ${args[*]}"; exit 0; fi
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
command -v sbatch >/dev/null 2>&1 || { echo "refused: sbatch is not on the path" >&2; exit 1; }
mkdir -p "${logd}/submissions" "${logd}/slurm"
echo "${est_line}" >> log/UA_hpc_estimates.md
export KN_UA_S1_KIND="${what}" KN_UA_S1_MODE="${mode}" KN_UA_S1_ARGS="${args[*]-}" KN_UA_S1_LABEL="${label}" KN_UA_S1_TABLE="${table_name:+${tables}/${table_name}}" KN_UA_S1_TAG="${tag}" KN_MEM_TIER="${mem}" KN_SUPERSEDE=""
script=hpc/ua_s1_axis1_array_task_Ver2.sh; out="${logd}/slurm/${name}_%A_%a"
if [[ "${what}" == job ]]; then script=hpc/ua_s1_axis1_job_Ver2.sh; out="${logd}/slurm/${name}_%j"; fi
job="$(sbatch --parsable --qos="${ua_s1_qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" ${array_opt[@]+"${array_opt[@]}"} \
  --job-name="${name}" --output="${KN_DIR}/${out}.out" --error="${KN_DIR}/${out}.err" --export=ALL "${KN_DIR}/${script}")"
[[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id: ${job}" >&2; exit 1; }
printf '%s\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tlabel %s\n' "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${name}" "${table_name:-job}" "${list:-1}" "${mem}" "${tl}" "${label}" | tee -a "${logd}/jobs.tsv" | tee "${logd}/submissions/${stamp}__${name}.txt"
mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="${KN_DIR}/${logd}/slurm/monitor_${job}_%j.out" \
  --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)" || { echo "the monitor of job ${job} could not be submitted: submit it by hand" >&2; exit 3; }
printf '%s\t%s\tmonitor of %s\n' "${mon}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" | tee -a "${logd}/jobs.tsv"
