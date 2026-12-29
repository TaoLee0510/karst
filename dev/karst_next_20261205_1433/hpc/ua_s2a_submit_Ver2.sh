#!/usr/bin/env bash
# hpc/ua_s2a_submit_Ver2.sh -- submits the Slurm jobs of line UA, step 2A.2 (design/D_UA_STAGE2A_r3.md 8), from the login node (it only checks files and calls sbatch), as hpc/ua_s1_submit_Ver2.sh.
# One add-hours monitor per array and job.
# Ver2 (fix round 2A.2F): until log/gate_ua_s2a_g1.txt starts with PASS (stop G1, spec 8 point 4), only what the timing batch needs is submitted: units, job zsheet, job score and every
# bundle or forecast table that is not a timing table are refused. New job mode det2 (the second DET implementation; needs no gate).
#   bash hpc/ua_s2a_submit_Ver2.sh bundle TABLE_NAME  --label L --mem TIER [--list LIST] [--time HH:MM:SS] --estimate TEXT [--dry-run]
#   bash hpc/ua_s2a_submit_Ver2.sh fc TABLE_NAME      --label L --mem TIER [--list LIST] [--time HH:MM:SS] --estimate TEXT [--dry-run]
#   bash hpc/ua_s2a_submit_Ver2.sh units --tag uN     --label L --mem TIER [--list LIST] [--time HH:MM:SS] --estimate TEXT [--dry-run]
#   bash hpc/ua_s2a_submit_Ver2.sh job MODE           --label L --mem TIER [--time HH:MM:SS] --estimate TEXT [--dry-run] [-- ARGS...]
#     TABLE_NAME: tasks_ua_s2a_bundle[_timing]_lib<i>.tsv or tasks_ua_s2a_fc[_timing]_<arm>_<engine>.tsv in results_hpc/ua/<label>/tables. L: ua_s2a_<date>
#     MODE: tables state detbuild v1 v2 det2 zsheet score
# Order (spec 8): job tables; job detbuild; job v1; bundle and fc arrays of the timing tables; job v2; job det2; stop G1. Main run: bundle, fc, units arrays; job zsheet; job score.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/env.sh"
source "${here}/ua_s2a_settings_Ver2.sh"
usage="usage: ua_s2a_submit_Ver2.sh bundle TABLE_NAME | fc TABLE_NAME | units --tag uN | job MODE  --label L --mem TIER [--list LIST] [--time HH:MM:SS] --estimate TEXT [--dry-run] [-- ARGS]"
what="${1:?${usage}}"; shift
table_name=""; mode=""; tag=""
case "${what}" in
  bundle|fc) table_name="${1:?${usage}}"; shift ;;
  units) table_name=tasks_ua_s2a_units.tsv ;;
  job) mode="${1:?${usage}}"; shift ;;
  *) echo "${usage}" >&2; exit 2 ;;
esac
label=""; mem=""; list=""; tl="${ua_s2a_time_default}"; estimate=""; dry=0; args=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;;
    --estimate) estimate="${2:?}"; shift 2 ;; --tag) tag="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; --) shift; args=("$@"); break ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${label}" =~ ${ua_s2a_label_re} ]] || { echo "refused: --label must be ua_s2a_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
tier_ok=0; for t in "${ua_s2a_tiers[@]}"; do [[ "${mem}" != "${t}" ]] || tier_ok=1; done
[[ ${tier_ok} == 1 ]] || { echo "refused: --mem must be one of ${ua_s2a_tiers[*]}" >&2; exit 1; }
[[ "${tl}" =~ ^([0-9]{2}):[0-5][0-9]:[0-5][0-9]$ ]] && (( 10#${tl:0:2} * 3600 + 10#${tl:3:2} * 60 + 10#${tl:6:2} <= 43200 )) || { echo "refused: --time is HH:MM:SS, at most 12:00:00" >&2; exit 1; }
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required (an estimate line is written before every sbatch)" >&2; exit 1; }
[[ -z "${list}" || "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --list must be a list of numbers (no throttle)" >&2; exit 1; }
[[ "${what}" != units ]] || [[ "${tag}" =~ ^u[0-9]+$ ]] || { echo "refused: units needs --tag uN" >&2; exit 1; }
[[ "${what}" != job || -z "${list}" ]] || { echo "refused: a single job takes no --list" >&2; exit 1; }
for a in ${args[@]+"${args[@]}"}; do [[ "${a}" =~ ^[A-Za-z0-9_./=:-]+$ ]] || { echo "refused: an argument holds another character: ${a}" >&2; exit 1; }; done
cd "${KN_DIR}"
ua_s2a_code_check || { echo "refused: the code differs from ${ua_s2a_code_list} (or the list or its sha256 is missing or differs)" >&2; exit 1; }
ua_s2a_print_list
[[ -d "${KN_DIR}/${ua_s2a_lib_name}/alfakR" ]] || { echo "refused: ${ua_s2a_lib_name} is missing" >&2; exit 1; }
# stop G1: without the gate only the timing batch (and what it needs: tables, detbuild, v1, v2, det2) is submitted
g1_needed=0
case "${what}" in
  units) g1_needed=1 ;;
  job) case "${mode}" in zsheet|score) g1_needed=1 ;; esac ;;
  bundle|fc) [[ "${table_name}" == tasks_ua_s2a_"${what}"_timing_* ]] || g1_needed=1 ;;
esac
if [[ ${g1_needed} == 1 ]] && ! ua_s2a_g1_ok; then echo "refused: ${ua_s2a_g1_gate} does not start with PASS (stop G1: only the timing batch runs before it)" >&2; exit 1; fi
root="results_hpc/ua/${label}"; tables="${root}/tables"
manifest="${tables}/ua_s2a_manifest.tsv"
stamp="$(date +%Y%m%dT%H%M%S)"; logd="${ua_s2a_logd}"
add_hours="$HOME"/submit_hourly_add_hours.sh
array_opt=(); n_tasks=1
if [[ "${what}" != job ]]; then
  case "${what}" in
    bundle) re='^tasks_ua_s2a_bundle(_timing)?_lib[0-9]+\.tsv$' ;;
    fc) re='^tasks_ua_s2a_fc(_timing)?_[A-Za-z0-9-]+_(abm5|abm20|det)\.tsv$' ;;
    units) re='^tasks_ua_s2a_units\.tsv$' ;;
  esac
  [[ "${table_name}" =~ ${re} && -f "${tables}/${table_name}" ]] || { echo "refused: no ${what} table ${tables}/${table_name}" >&2; exit 1; }
  [[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest}" >&2; exit 1; }
  table_sha="$(ua_s2a_sha1 "${tables}/${table_name}")"
  mf_sha="$(awk -F'\t' -v b="${table_name}" '$1 == "output" && $2 == b { print $3 }' "${manifest}")"
  [[ -n "${mf_sha}" && "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 is not the manifest's" >&2; exit 1; }
  n_rows="$(awk -F'\t' -v b="${table_name}" '$1 == "rows" && $2 == b { print $3 }' "${manifest}")"
  [[ "${n_rows}" =~ ^[0-9]+$ ]] || { echo "refused: the manifest gives no row count of ${table_name}" >&2; exit 1; }
  (( n_rows > 0 )) || { echo "refused: ${table_name} holds no task" >&2; exit 1; }
  [[ -n "${list}" ]] || list="1-${n_rows}"
  n_tasks="$(ua_s2a_expand "${list}" | sort -n -u | wc -l | tr -d ' ')"
  top="$(ua_s2a_expand "${list}" | sort -n | tail -1)"
  (( top <= n_rows )) || { echo "refused: the list goes past the table's ${n_rows} tasks" >&2; exit 1; }
  max_array="$(scontrol show config 2>/dev/null | awk '$1 == "MaxArraySize" { print $3 }')"
  [[ ! "${max_array}" =~ ^[0-9]+$ ]] || (( top < max_array )) || { echo "refused: task number ${top} is not below MaxArraySize ${max_array} (split the list and tell the lead)" >&2; exit 1; }
  array_opt=(--array="${list}")
  if [[ "${what}" != units ]]; then
    lib_table=""; [[ "${what}" != bundle ]] || lib_table="${table_name}"
    karst_lib="$(ua_s2a_karst_lib "${manifest}" "${lib_table}")"
    ua_s2a_lib_ok "${karst_lib}" || { echo "refused: the manifest names no usable karst library for ${table_name}: '${karst_lib}'" >&2; exit 1; }
  fi
  if [[ "${table_name}" =~ _det\.tsv$ ]]; then [[ -s build/ua_det/det_manifest.tsv ]] || { echo "refused: the DET library is not built (job detbuild)" >&2; exit 1; }; fi
fi
case "${what}" in
  bundle|fc) name="${ua_s2a_prefix}_${table_name#tasks_ua_s2a_}"; name="${name%.tsv}" ;;
  units) name="${ua_s2a_prefix}_units_${tag}" ;;
  job)
    case "${mode}" in tables|state|detbuild|v1|v2|det2|zsheet|score) ;; *) echo "refused: unknown mode ${mode}" >&2; exit 1 ;; esac
    name="${ua_s2a_prefix}_${mode}" ;;
esac
# no two writers: refused while a job of the same name is in the queue in any state (one squeue call; a failing squeue refuses)
queued="$(squeue -h -u "$(id -un)" -t all --name="${name}" -o '%i %T')" || { echo "refused: squeue failed: it cannot be told whether ${name} is in the queue" >&2; exit 1; }
if [[ "${what}" != job ]]; then
  [[ -z "${queued}" ]] || { echo "refused: a job named ${name} is in the queue (two writers of one record): $(printf '%s' "${queued}" | head -n 3 | tr '\n' ';')" >&2; exit 1; }
else
  if printf '%s\n' "${queued}" | grep -Eq ' (PENDING|RUNNING|CONFIGURING|COMPLETING|REQUEUED|SUSPENDED)$'; then echo "refused: a job named ${name} is waiting or running" >&2; exit 1; fi
fi
est_line="- ${stamp} ${name}: ${n_tasks} task(s)${table_name:+ (table ${table_name})}, 1 CPU, memory ${mem}, wall time limit ${tl}; ${estimate}"
# the options every job of this script is submitted with: the dry run shows the same ones
sbatch_opts=(--qos="${ua_s2a_qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}")
if [[ ${dry} == 1 ]]; then echo "dry run, nothing submitted: ${est_line#- }"; echo "  sbatch options: ${sbatch_opts[*]}"; [[ ${#array_opt[@]} -eq 0 ]] || echo "  ${array_opt[*]}"; [[ ${#args[@]} -eq 0 ]] || echo "  args: ${args[*]}"; exit 0; fi
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
command -v sbatch >/dev/null 2>&1 || { echo "refused: sbatch is not on the path" >&2; exit 1; }
mkdir -p "${logd}/submissions" "${logd}/slurm"
echo "${est_line}" >> log/UA_hpc_estimates.md
export KN_UA_S2A_KIND="${what}" KN_UA_S2A_MODE="${mode}" KN_UA_S2A_ARGS="${args[*]-}" KN_UA_S2A_LABEL="${label}" KN_UA_S2A_TABLE="${table_name:+${tables}/${table_name}}" KN_UA_S2A_TAG="${tag}" KN_MEM_TIER="${mem}" KN_SUPERSEDE=""
script=hpc/ua_s2a_array_task_Ver2.sh; out="${logd}/slurm/${name}_%A_%a"
if [[ "${what}" == job ]]; then script=hpc/ua_s2a_job_Ver2.sh; out="${logd}/slurm/${name}_%j"; fi
job="$(sbatch --parsable "${sbatch_opts[@]}" ${array_opt[@]+"${array_opt[@]}"} \
  --job-name="${name}" --output="${KN_DIR}/${out}.out" --error="${KN_DIR}/${out}.err" --export=ALL "${KN_DIR}/${script}")"
[[ "${job}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id: ${job}" >&2; exit 1; }
printf '%s\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tlabel %s\n' "${job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${name}" "${table_name:-job}" "${list:-1}" "${mem}" "${tl}" "${label}" | tee -a "${logd}/jobs.tsv" | tee "${logd}/submissions/${stamp}__${name}.txt"
mon="$(sbatch --parsable --qos=small --time=3-00:00:00 --job-name=add_hours --output="${KN_DIR}/${logd}/slurm/monitor_${job}_%j.out" \
  --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3)" || { echo "the monitor of job ${job} could not be submitted: submit it by hand" >&2; exit 3; }
printf '%s\t%s\tmonitor of %s\n' "${mon}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${job}" | tee -a "${logd}/jobs.tsv"
