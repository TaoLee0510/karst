#!/usr/bin/env bash
# hpc/ua_2a2_submit_Ver2.sh -- from hpc/ua_2a2_submit.sh (sha256 d9faf8a2fe6030a339d6928a7f276fa7ee9097351a733f17e744f7461942894b), by step 2A.9f (briefs/UA_2A.9f_fix.md). Changed: a timing table and its
# full table (and the 50-draw table of all data sets) write the same records, so squeue is asked for each of these job names (M3); the sha256 of the table goes to the array task (R3); it
# sources the _Ver2 settings and runs the _Ver2 array task and job.
# Submits the Slurm jobs of line UA, stage 2A-2 (design/D_UA_STAGE2A2_r4.md 10.7, 11.1), from the login node (it only checks files and calls sbatch), from
# hpc/ua_s2a_submit_Ver2.sh. One row per task; one add-hours monitor per array and job. The qos stands on the sbatch command line (the login shell sets SBATCH_QOS, which beats a line in a job
# file) and is read back from the queue after the submission. Tables and jobs of the 20-run part and of 50 runs are refused until log/gate_ua_s2a2_runs20.txt starts with PASS.
#   bash hpc/ua_2a2_submit_Ver2.sh bundle TABLE_NAME  --label L --mem TIER [--list LIST] [--time HH:MM:SS] --estimate TEXT [--dry-run]
#   bash hpc/ua_2a2_submit_Ver2.sh fc TABLE_NAME      --label L --mem TIER [--list LIST] [--time HH:MM:SS] --estimate TEXT [--dry-run]
#   bash hpc/ua_2a2_submit_Ver2.sh units TABLE_NAME --tag uN --label L --mem TIER [--list LIST] [--time HH:MM:SS] --estimate TEXT [--dry-run]
#   bash hpc/ua_2a2_submit_Ver2.sh job MODE           --label L --mem TIER [--time HH:MM:SS] --estimate TEXT [--dry-run] [-- ARGS...]
#     TABLE_NAME: a task table of results_hpc/ua/<label>/tables. L: ua_s2a2_<date>. MODE: tables-main tables-default tables-draws50 tables-runs20 zsheet score
#     ARGS: tables-default: --score DIR [--config-gate FILE]; tables-draws50, -runs20: --score DIR; score: --tag uN --set main|draws50|runs20|default --step-guardrails own|r3 [--outcomes FILE] [--tao-decision FILE]
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/env.sh"
source "${here}/ua_2a2_settings_Ver2.sh"
usage="usage: ua_2a2_submit_Ver2.sh bundle TABLE_NAME | fc TABLE_NAME | units TABLE_NAME --tag uN | job MODE  --label L --mem TIER [--list LIST] [--time HH:MM:SS] --estimate TEXT [--dry-run] [-- ARGS]"
what="${1:?${usage}}"; shift
table_name=""; mode=""; tag=""
case "${what}" in
  bundle|fc|units) table_name="${1:?${usage}}"; shift ;;
  job) mode="${1:?${usage}}"; shift ;;
  *) echo "${usage}" >&2; exit 2 ;;
esac
label=""; mem=""; list=""; tl="${ua_2a2_time_default}"; estimate=""; dry=0; args=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;;
    --estimate) estimate="${2:?}"; shift 2 ;; --tag) tag="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; --) shift; args=("$@"); break ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${label}" =~ ${ua_2a2_label_re} ]] || { echo "refused: --label must be ua_s2a2_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
tier_ok=0; for t in "${ua_2a2_tiers[@]}"; do [[ "${mem}" != "${t}" ]] || tier_ok=1; done
[[ ${tier_ok} == 1 ]] || { echo "refused: --mem must be one of ${ua_2a2_tiers[*]}" >&2; exit 1; }
[[ "${tl}" =~ ^([0-9]{2}):[0-5][0-9]:[0-5][0-9]$ ]] && (( 10#${tl:0:2} * 3600 + 10#${tl:3:2} * 60 + 10#${tl:6:2} <= 43200 )) || { echo "refused: --time is HH:MM:SS, at most 12:00:00" >&2; exit 1; }
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required (an estimate line is written before every sbatch)" >&2; exit 1; }
[[ -z "${list}" || "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --list must be a list of numbers (no throttle)" >&2; exit 1; }
[[ "${what}" != units ]] || [[ "${tag}" =~ ^u[0-9]+$ ]] || { echo "refused: units needs --tag uN" >&2; exit 1; }
[[ "${what}" != job || -z "${list}" ]] || { echo "refused: a single job takes no --list" >&2; exit 1; }
for a in ${args[@]+"${args[@]}"}; do [[ "${a}" =~ ^[A-Za-z0-9_./=:-]+$ ]] || { echo "refused: an argument holds another character: ${a}" >&2; exit 1; }; done
cd "${KN_DIR}"
ua_2a2_code_check || { echo "refused: the code differs from ${ua_2a2_code_list} (or the list or its sha256 is missing or differs)" >&2; exit 1; }
ua_2a2_print_list
[[ -d "${KN_DIR}/${ua_2a2_lib_name}/alfakR" ]] || { echo "refused: ${ua_2a2_lib_name} is missing" >&2; exit 1; }
root="results_hpc/ua/${label}"; tables="${root}/tables"
[[ -d "results_hpc/ua/${ua_2a2_read_label}" ]] || { echo "refused: the read root of 2A-1 is absent" >&2; exit 1; }
# the release of the 20-run part (and of 50 runs)
release=0; t_mode=""; t_engine="-"; t_kind=""
if [[ "${what}" != job ]]; then
  info="$(ua_2a2_table_info "${table_name}")" || { echo "refused: ${table_name} is not the name of a task table of this stage" >&2; exit 1; }
  read -r t_kind t_mode t_engine <<< "${info}"
  [[ "${t_kind}" == "${what}" ]] || { echo "refused: ${table_name} is a ${t_kind} table, not a ${what} table" >&2; exit 1; }
  ! ua_2a2_needs_release "${t_mode}" "${t_engine}" || release=1
else
  case "${mode}" in tables-main|tables-default|tables-draws50|tables-runs20|zsheet|score) ;; *) echo "refused: unknown mode ${mode}" >&2; exit 1 ;; esac
  [[ "${mode}" != tables-runs20 ]] || release=1
  if [[ "${mode}" == score ]]; then
    for ((i = 0; i < ${#args[@]}; i++)); do [[ "${args[i]}" != --set || "${args[i+1]:-}" != runs20 ]] || release=1; done
  fi
fi
if [[ ${release} == 1 ]] && ! ua_2a2_runs20_ok; then echo "refused: the 20-run part and 50 runs are not released (${ua_2a2_runs20_gate} does not start with PASS)" >&2; exit 1; fi
stamp="$(date +%Y%m%dT%H%M%S)"; logd="${ua_2a2_logd}"
add_hours="$HOME"/submit_hourly_add_hours.sh
array_opt=(); n_tasks=1
if [[ "${what}" != job ]]; then
  [[ -f "${tables}/${table_name}" ]] || { echo "refused: no table ${tables}/${table_name}" >&2; exit 1; }
  manifest="$(ua_2a2_manifest "${tables}" "${t_mode}")"
  [[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest}" >&2; exit 1; }
  table_sha="$(ua_2a2_sha1 "${tables}/${table_name}")"
  mf_sha="$(awk -F'\t' -v b="${table_name}" '$1 == "output" && $2 == b { print $3 }' "${manifest}")"
  [[ -n "${mf_sha}" && "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 is not the manifest's" >&2; exit 1; }
  n_rows="$(awk -F'\t' -v b="${table_name}" '$1 == "rows" && $2 == b { print $3 }' "${manifest}")"
  [[ "${n_rows}" =~ ^[0-9]+$ ]] || { echo "refused: the manifest gives no row count of ${table_name}" >&2; exit 1; }
  (( n_rows > 0 )) || { echo "refused: ${table_name} holds no task" >&2; exit 1; }
  [[ -n "${list}" ]] || list="1-${n_rows}"
  n_tasks="$(ua_2a2_expand "${list}" | sort -n -u | wc -l | tr -d ' ')"
  top="$(ua_2a2_expand "${list}" | sort -n | tail -1)"
  (( top <= n_rows )) || { echo "refused: the list goes past the table's ${n_rows} tasks" >&2; exit 1; }
  max_array="$(scontrol show config 2>/dev/null | awk '$1 == "MaxArraySize" { print $3 }')"
  [[ ! "${max_array}" =~ ^[0-9]+$ ]] || (( top < max_array )) || { echo "refused: task number ${top} is not below MaxArraySize ${max_array} (split the list and tell the lead)" >&2; exit 1; }
  array_opt=(--array="${list}")
  if [[ "${what}" != units ]]; then
    lib_table=""; [[ "${what}" != bundle ]] || lib_table="${table_name}"
    karst_lib="$(ua_2a2_karst_lib "${manifest}" "${lib_table}")"
    ua_2a2_lib_ok "${karst_lib}" || { echo "refused: the manifest names no usable karst library for ${table_name}: '${karst_lib}'" >&2; exit 1; }
  fi
  if [[ "${t_engine}" == det ]]; then [[ -s build/ua_det/det_manifest.tsv ]] || { echo "refused: the DET library of 2A-1 is absent (build/ua_det; it is never built again)" >&2; exit 1; }; fi
fi
case "${what}" in
  bundle|fc) name="${ua_2a2_prefix}_${table_name#tasks_ua_s2a2_}"; name="${name%.tsv}" ;;
  units) name="${ua_2a2_prefix}_${table_name#tasks_ua_s2a2_}"; name="${name%.tsv}_${tag}" ;;
  job) name="${ua_2a2_prefix}_${mode}" ;;
esac
# no two writers: refused while a job that writes the same records is in the queue in any state (one squeue call a name; a failing squeue refuses). A timing table holds rows of its full table,
# and the 50-draw table of all data sets (fc50) holds the rows of the 50-draw table of the main run (M3).
names=("${name}")
if [[ "${what}" == bundle || "${what}" == fc ]]; then
  core="${table_name#tasks_ua_s2a2_}"; core="${core%.tsv}"; core="${core#timing_}"; core="${core/#fc50_/fc_}"
  names=("${ua_2a2_prefix}_${core}" "${ua_2a2_prefix}_timing_${core}")
  [[ "${core}" != fc_* ]] || names+=("${ua_2a2_prefix}_fc50_${core#fc_}")
fi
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
sbatch_opts=(--qos="${ua_2a2_qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}")
if [[ ${dry} == 1 ]]; then echo "dry run, nothing submitted: ${est_line#- }"; echo "  sbatch options: ${sbatch_opts[*]}"; [[ ${#array_opt[@]} -eq 0 ]] || echo "  ${array_opt[*]}"; [[ ${#args[@]} -eq 0 ]] || echo "  args: ${args[*]}"; exit 0; fi
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
command -v sbatch >/dev/null 2>&1 || { echo "refused: sbatch is not on the path" >&2; exit 1; }
mkdir -p "${logd}/submissions" "${logd}/slurm"
echo "${est_line}" >> log/UA_hpc_estimates.md
export KN_UA_S2A2_KIND="${what}" KN_UA_S2A2_MODE="${mode}" KN_UA_S2A2_ARGS="${args[*]-}" KN_UA_S2A2_LABEL="${label}" KN_UA_S2A2_TABLE="${table_name:+${tables}/${table_name}}" KN_UA_S2A2_TABLE_SHA="${table_sha:-}" KN_UA_S2A2_TAG="${tag}" KN_MEM_TIER="${mem}" KN_SUPERSEDE=""
script=hpc/ua_2a2_array_task_Ver2.sh; out="${logd}/slurm/${name}_%A_%a"
if [[ "${what}" == job ]]; then script=hpc/ua_2a2_job_Ver2.sh; out="${logd}/slurm/${name}_%j"; fi
job="$(sbatch --parsable "${sbatch_opts[@]}" ${array_opt[@]+"${array_opt[@]}"} \
  --job-name="${name}" --output="${KN_DIR}/${out}.out" --error="${KN_DIR}/${out}.err" --export=ALL "${KN_DIR}/${script}")"
[[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id: ${job}" >&2; exit 1; }
# the qos the queue gives the job (it can differ from the one asked for): said, never changed here
got="$(squeue -h -j "${job}" -o '%q' 2>/dev/null | sort -u | head -n 1)" || got=""
[[ -n "${got}" ]] || got="$(scontrol show job "${job}" 2>/dev/null | awk -F'QOS=' 'NF > 1 { split($2, a, " "); print a[1]; exit }')" || got=""
if [[ "${got}" != "${ua_2a2_qos}" ]]; then echo "WARNING: job ${job} is in qos '${got:-unknown}', not '${ua_2a2_qos}'" >&2; fi
printf '%s\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tlabel %s\tqos %s\n' "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${name}" "${table_name:-job}" "${list:-1}" "${mem}" "${tl}" "${label}" "${got:-unknown}" | tee -a "${logd}/jobs.tsv" | tee "${logd}/submissions/${stamp}__${name}.txt"
mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="${KN_DIR}/${logd}/slurm/monitor_${job}_%j.out" \
  --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)" || { echo "the monitor of job ${job} could not be submitted: submit it by hand" >&2; exit 3; }
printf '%s\t%s\tmonitor of %s\n' "${mon}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" | tee -a "${logd}/jobs.tsv"
