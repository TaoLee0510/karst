#!/usr/bin/env bash
# ua_s2b_submit_Ver2.sh -- made from hpc/ua_s2b_submit.sh (sha256 89f8a5a462b295c72f4fd5cadb2df8f6483e1bbd37cf48616596b1e876609a85) by UA_2B.1f (briefs/UA_2B.1f_fix.md). Changed: the _Ver2 scripts, settings and code list.
# hpc/ua_s2b_submit_Ver2.sh -- from hpc/ua_2a2_submit_Ver2.sh. Submits the Slurm jobs of line UA, stage 2B, from the login node (it only checks files and calls sbatch). One row per task, no
# throttle; one add-hours monitor per array and job (qos small, 3 days). First memory 8G; the next tiers only for tasks that ran out of memory.
#   bash hpc/ua_s2b_submit_Ver2.sh bundle|fc TABLE_NAME     --label L --mem TIER [--list LIST] [--time HH:MM:SS] --estimate TEXT [--dry-run]
#   bash hpc/ua_s2b_submit_Ver2.sh units TABLE_NAME --tag uN --label L --mem TIER [--list LIST] [--time HH:MM:SS] --estimate TEXT [--dry-run]
#   bash hpc/ua_s2b_submit_Ver2.sh job MODE                 --label L --mem TIER [--time HH:MM:SS] --estimate TEXT [--dry-run] [-- ARGS...]
#     MODE: tables-test tables-main chain-draw chain-compare check-old check-run score
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/env.sh"
source "${here}/ua_s2b_settings_Ver2.sh"
usage="usage: ua_s2b_submit_Ver2.sh bundle TABLE_NAME | fc TABLE_NAME | units TABLE_NAME --tag uN | job MODE  --label L --mem TIER [--list LIST] [--time HH:MM:SS] --estimate TEXT [--dry-run] [-- ARGS]"
what="${1:?${usage}}"; shift
table_name=""; mode=""; tag=""
case "${what}" in
  bundle|fc|units) table_name="${1:?${usage}}"; shift ;;
  job) mode="${1:?${usage}}"; shift ;;
  *) echo "${usage}" >&2; exit 2 ;;
esac
label=""; mem=""; list=""; tl="${ua_s2b_time_default}"; estimate=""; dry=0; args=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;;
    --estimate) estimate="${2:?}"; shift 2 ;; --tag) tag="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; --) shift; args=("$@"); break ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${label}" =~ ${ua_s2b_label_re} ]] || { echo "refused: --label must be ua_s2b_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
tier_ok=0; for t in "${ua_s2b_tiers[@]}"; do [[ "${mem}" != "${t}" ]] || tier_ok=1; done
[[ ${tier_ok} == 1 ]] || { echo "refused: --mem must be one of ${ua_s2b_tiers[*]}" >&2; exit 1; }
[[ "${tl}" =~ ^([0-9]{2}):[0-5][0-9]:[0-5][0-9]$ ]] && (( 10#${tl:0:2} * 3600 + 10#${tl:3:2} * 60 + 10#${tl:6:2} <= 43200 )) || { echo "refused: --time is HH:MM:SS, at most 12:00:00" >&2; exit 1; }
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required (an estimate line is written before every sbatch)" >&2; exit 1; }
[[ -z "${list}" || "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --list must be a list of numbers (no throttle)" >&2; exit 1; }
[[ "${what}" != units ]] || [[ "${tag}" =~ ^u[0-9]+$ ]] || { echo "refused: units needs --tag uN" >&2; exit 1; }
[[ "${what}" != job || -z "${list}" ]] || { echo "refused: a single job takes no --list" >&2; exit 1; }
for a in ${args[@]+"${args[@]}"}; do [[ "${a}" =~ ^[A-Za-z0-9_./=:-]+$ ]] || { echo "refused: an argument holds another character: ${a}" >&2; exit 1; }; done
cd "${KN_DIR}"
ua_s2b_code_check || { echo "refused: the code differs from ${ua_s2b_code_list} (or the list or its sha256 is missing or differs)" >&2; exit 1; }
ua_s2b_print_list
[[ -d "${KN_DIR}/${ua_s2b_lib_name}/alfakR" ]] || { echo "refused: ${ua_s2b_lib_name} is missing" >&2; exit 1; }
ua_s2b_gate_ok "${label}" || { echo "refused: the opening gate ${ua_s2b_gate} does not release the label ${label}" >&2; exit 1; }
root="results_hpc/ua/${label}"; tables="${root}/tables"
if [[ "${what}" != job ]]; then
  t_kind="$(ua_s2b_table_kind "${table_name}")" || { echo "refused: ${table_name} is not the name of a task table of this stage" >&2; exit 1; }
  [[ "${t_kind}" == "${what}" ]] || { echo "refused: ${table_name} is a ${t_kind} table, not a ${what} table" >&2; exit 1; }
else
  case "${mode}" in tables-test|tables-main|chain-draw|chain-compare|check-old|check-run|score) ;; *) echo "refused: unknown mode ${mode}" >&2; exit 1 ;; esac
fi
stamp="$(date +%Y%m%dT%H%M%S)"; logd="${ua_s2b_logd}"
add_hours="$HOME"/submit_hourly_add_hours.sh
array_opt=(); n_tasks=1
if [[ "${what}" != job ]]; then
  [[ -f "${tables}/${table_name}" ]] || { echo "refused: no table ${tables}/${table_name}" >&2; exit 1; }
  manifest="$(ua_s2b_manifest "${tables}")"
  [[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest}" >&2; exit 1; }
  table_sha="$(ua_s2b_sha1 "${tables}/${table_name}")"
  mf_sha="$(awk -F'\t' -v b="${table_name}" '$1 == "output" && $2 == b { print $3 }' "${manifest}")"
  [[ -n "${mf_sha}" && "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 is not the manifest's" >&2; exit 1; }
  n_rows="$(awk -F'\t' -v b="${table_name}" '$1 == "rows" && $2 == b { print $3 }' "${manifest}")"
  [[ "${n_rows}" =~ ^[0-9]+$ ]] || { echo "refused: the manifest gives no row count of ${table_name}" >&2; exit 1; }
  (( n_rows > 0 )) || { echo "refused: ${table_name} holds no task" >&2; exit 1; }
  [[ -n "${list}" ]] || list="1-${n_rows}"
  n_tasks="$(ua_s2b_expand "${list}" | sort -n -u | wc -l | tr -d ' ')"
  top="$(ua_s2b_expand "${list}" | sort -n | tail -1)"
  (( top <= n_rows )) || { echo "refused: the list goes past the table's ${n_rows} tasks" >&2; exit 1; }
  max_array="$(scontrol show config 2>/dev/null | awk '$1 == "MaxArraySize" { print $3 }')"
  [[ ! "${max_array}" =~ ^[0-9]+$ ]] || (( top < max_array )) || { echo "refused: task number ${top} is not below MaxArraySize ${max_array} (split the list and tell the lead)" >&2; exit 1; }
  array_opt=(--array="${list}")
  if [[ "${what}" != units ]]; then
    lib_table=""; [[ "${what}" != bundle ]] || lib_table="${table_name}"
    karst_lib="$(ua_s2b_karst_lib "${manifest}" "${lib_table}")"
    ua_s2b_lib_ok "${karst_lib}" || { echo "refused: the manifest names no usable karst library for ${table_name}: '${karst_lib}'" >&2; exit 1; }
  fi
fi
case "${what}" in
  bundle|fc) name="${ua_s2b_prefix}_${table_name#tasks_ua_s2b_}"; name="${name%.tsv}" ;;
  units) name="${table_name#tasks_ua_s2a2_}"; name="${ua_s2b_prefix}_${name%.tsv}_${tag}" ;;
  job) name="${ua_s2b_prefix}_${mode}" ;;
esac
# no two writers: refused while a job of the same name is in the queue (a failing squeue refuses)
names=("${name}")
queued=""
for n in "${names[@]}"; do
  q="$(squeue -h -u "$(id -un)" -t all --name="${n}" -o '%i %T')" || { echo "refused: squeue failed: it cannot be told whether ${n} is in the queue" >&2; exit 1; }
  [[ -z "${q}" ]] || queued+="${q}"$'\n'
done
queued="${queued%$'\n'}"
if [[ "${what}" != job ]]; then
  [[ -z "${queued}" ]] || { echo "refused: a job that writes the same records is in the queue (two writers of one record): $(printf '%s' "${queued}" | head -n 3 | tr '\n' ';')" >&2; exit 1; }
else
  if printf '%s\n' "${queued}" | grep -Eq ' (PENDING|RUNNING|CONFIGURING|COMPLETING|REQUEUED|SUSPENDED)$'; then echo "refused: a job named ${name} is waiting or running" >&2; exit 1; fi
fi
est_line="- ${stamp} ${name}: ${n_tasks} task(s)${table_name:+ (table ${table_name})}, 1 CPU, memory ${mem}, wall time limit ${tl}; ${estimate}"
# the options every job of this script is submitted with: the dry run shows the same ones
sbatch_opts=(--qos="${ua_s2b_qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}")
if [[ ${dry} == 1 ]]; then echo "dry run, nothing submitted: ${est_line#- }"; echo "  sbatch options: ${sbatch_opts[*]}"; [[ ${#array_opt[@]} -eq 0 ]] || echo "  ${array_opt[*]}"; [[ ${#args[@]} -eq 0 ]] || echo "  args: ${args[*]}"; exit 0; fi
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
command -v sbatch >/dev/null 2>&1 || { echo "refused: sbatch is not on the path" >&2; exit 1; }
mkdir -p "${logd}/submissions" "${logd}/slurm"
echo "${est_line}" >> log/UA_hpc_estimates.md
export KN_UA_S2B_KIND="${what}" KN_UA_S2B_MODE="${mode}" KN_UA_S2B_ARGS="${args[*]-}" KN_UA_S2B_LABEL="${label}" KN_UA_S2B_TABLE="${table_name:+${tables}/${table_name}}" KN_UA_S2B_TABLE_SHA="${table_sha:-}" KN_UA_S2B_TAG="${tag}" KN_MEM_TIER="${mem}" KN_SUPERSEDE=""
script=hpc/ua_s2b_array_task_Ver2.sh; out="${logd}/slurm/${name}_%A_%a"
if [[ "${what}" == job ]]; then script=hpc/ua_s2b_job_Ver2.sh; out="${logd}/slurm/${name}_%j"; fi
job="$(sbatch --parsable "${sbatch_opts[@]}" ${array_opt[@]+"${array_opt[@]}"} \
  --job-name="${name}" --output="${KN_DIR}/${out}.out" --error="${KN_DIR}/${out}.err" --export=ALL "${KN_DIR}/${script}")"
[[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id: ${job}" >&2; exit 1; }
# the qos the queue gives the job (it can differ from the one asked for): said, never changed here
got="$(squeue -h -j "${job}" -o '%q' 2>/dev/null | sort -u | head -n 1)" || got=""
[[ -n "${got}" ]] || got="$(scontrol show job "${job}" 2>/dev/null | awk -F'QOS=' 'NF > 1 { split($2, a, " "); print a[1]; exit }')" || got=""
if [[ "${got}" != "${ua_s2b_qos}" ]]; then echo "WARNING: job ${job} is in qos '${got:-unknown}', not '${ua_s2b_qos}'" >&2; fi
printf '%s\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tlabel %s\tqos %s\n' "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${name}" "${table_name:-job}" "${list:-1}" "${mem}" "${tl}" "${label}" "${got:-unknown}" | tee -a "${logd}/jobs.tsv" | tee "${logd}/submissions/${stamp}__${name}.txt"
mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="${KN_DIR}/${logd}/slurm/monitor_${job}_%j.out" \
  --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)" || { echo "the monitor of job ${job} could not be submitted: submit it by hand" >&2; exit 3; }
printf '%s\t%s\tmonitor of %s\n' "${mon}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" | tee -a "${logd}/jobs.tsv"
