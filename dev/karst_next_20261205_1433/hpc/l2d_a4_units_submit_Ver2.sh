#!/usr/bin/env bash
# L2D-A4s fix1: Ver2 of hpc/l2d_a4_units_submit.sh (unchanged on disk): the second versions; --stored-units DIR (finding 2). Changed lines are marked `L2D-A4s fix1`.
# hpc/l2d_a4_units_submit_Ver2.sh -- submit the unit step of stage 1 of amendment 4 (line L2d), one row per task (step 1.2 part b, L2D_A4_1.2b).
# A marked copy of the units part of hpc/l2d_s6_fc_submit_Ver5.sh (sha256 f3af7ffe0b6c1f48f758d263b5eee92a066b2795db62c421821bee0868565f07), changed: no preparation job (the code hash is computed here without R, the
# static check of the shell runs here, the split-guard check runs in the make-units-tasks job and the score job); qos xlarge through hpc/qos_xlarge_v2/sbatch; at most 4 hours; chunks of 1,000 rows.
#   l2d_a4_units_submit_Ver2.sh TABLE --fc-label l2d_a4own_<date> --mem TIER --units-tag uN [--time HH:MM:SS] [--list LIST] --estimate TEXT [--dry-run]
# TABLE is results_hpc/l2d/<label>/tables/tasks_l2d_a4o_units.tsv. --list is only for tasks run again (the protocol file of the tag must then exist and hold).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"; source "${here}/l2d_a4_score_gate_Ver2.sh"   # L2D-A4s fix1
usage="usage: l2d_a4_units_submit_Ver2.sh TABLE --fc-label l2d_a4own_<date> --mem TIER --units-tag uN [--time HH:MM:SS] [--list LIST] [--stored-units DIR] --estimate TEXT [--dry-run]"
table="${1:?${usage}}"; shift
label=""; mem=""; tl="04:00:00"; list=""; utag=""; estimate=""; dry=0; chunk="${KN_L2D_A4_CHUNK:-1000}"
stored="results_hpc/l2d/l2d_s4_20261219/fc_units_u3"   # L2D-A4s fix1: stage 4's unit records of record
while [[ $# -gt 0 ]]; do
  case "$1" in
    --fc-label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --units-tag) utag="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;;
    --stored-units) stored="${2:?}"; shift 2 ;;   # L2D-A4s fix1
    --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; --supersede) echo "refused: --supersede (a label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
l2d_a4s_label_ok "${label}" || { echo "refused: --fc-label must be l2d_a4own_<date>" >&2; exit 1; }
[[ "${utag}" =~ ^u[0-9]+$ ]] || { echo "refused: --units-tag TAG (u followed by digits) is required" >&2; exit 1; }
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem must be a memory tier" >&2; exit 1 ;; esac
l2d_a4s_time_ok "${tl}" || exit 1
[[ -z "${list}" || "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --list must be a list of numbers (no % throttle)" >&2; exit 1; }
[[ "${chunk}" =~ ^[1-9][0-9]*$ ]] || { echo "refused: the chunk size must be a number" >&2; exit 1; }
[[ "${table}" != /* && "${table}" != *..* ]] || { echo "refused: the table path must be relative to KN_DIR" >&2; exit 1; }
# L2D-A4s fix1 (begin; finding 2): never fc_units/ (the first run)
stored="${stored%/}"
[[ "${stored}" != /* && "${stored}" != *..* && "${stored}" == results_hpc/l2d/* && "$(basename "${stored}")" != "fc_units" && "${stored}" =~ ^[A-Za-z0-9_./-]+$ ]] || { echo "refused: --stored-units must be a folder below results_hpc/l2d/ and is never fc_units/" >&2; exit 1; }
# L2D-A4s fix1 (end)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
root="results_hpc/l2d/${label}"; fc_out="${KN_DIR}/${root}"
l2d_a4s_gate "${KN_DIR}" "${label}" || exit 1
[[ "${table}" == "${root}/tables/tasks_l2d_a4o_units.tsv" ]] || { echo "refused: the table must be ${root}/tables/tasks_l2d_a4o_units.tsv" >&2; exit 1; }
manifest="${root}/tables/tasks_l2d_a4o_units_manifest.tsv"
[[ -d "${stored}" ]] || { echo "refused: the folder of the stored unit records does not exist: ${stored}" >&2; exit 1; }   # L2D-A4s fix1
[[ -f "${table}" && -f "${manifest}" ]] || { echo "refused: the units table or its manifest is missing" >&2; exit 1; }
table_sha="$(l2d_a4s_sha1 "${table}")"
mf_sha="$(awk -F'\t' '$1 == "output" { n = split($2, p, "/"); if (p[n] == "tasks_l2d_a4o_units.tsv") print $3 }' "${manifest}" | head -1)"
[[ "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 differs from its manifest (${manifest})" >&2; exit 1; }
n_rows="$(awk -F'\t' '$1 == "tasks" { print $2 }' "${manifest}" | head -1)"
[[ "${n_rows}" =~ ^[1-9][0-9]*$ ]] || { echo "refused: the manifest names no number of tasks" >&2; exit 1; }

expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
pieces=()
if [[ -n "${list}" ]]; then
  nums="$(expand_list "${list}" | sort -n -u)"
  [[ -n "${nums}" && "$(head -1 <<< "${nums}")" -ge 1 && "$(tail -1 <<< "${nums}")" -le "${n_rows}" ]] || { echo "refused: --list names a task outside 1-${n_rows}" >&2; exit 1; }
  (( ${#list} <= 4000 && $(tail -1 <<< "${nums}") <= 99999 )) || { echo "refused: --list is too long or has an index above 99,999" >&2; exit 1; }
  n_tasks="$(wc -l <<< "${nums}" | tr -d ' ')"; pieces+=("0 ${list}")
else
  n_tasks="${n_rows}"
  for (( off = 0; off < n_rows; off += chunk )); do
    top=$(( n_rows - off )); (( top > chunk )) && top="${chunk}"
    pieces+=("${off} 1-${top}")
  done
fi

prot_name="protocol_sha256_a4u_${utag}.txt"; prot="${fc_out}/${prot_name}"
if [[ -n "${list}" ]]; then
  [[ -f "${prot}" ]] || { echo "refused: --list runs tasks of an earlier submission again: ${root}/${prot_name} does not exist" >&2; exit 1; }
  l2d_a4s_protocol_check "${KN_DIR}" "${prot}" "$(l2d_a4s_sha1 "${prot}")" || exit 1
else
  [[ ! -e "${prot}" && ! -e "${fc_out}/a4_units_${utag}" ]] || { echo "refused: the tag ${utag} has a protocol file or unit records already; take a new tag" >&2; exit 1; }
fi
st1=0; out1="$(bash scripts/kn_static_check.sh "${l2d_a4s_units_files[@]}" hpc/l2d_a4_units_submit_Ver2.sh hpc/l2d_a4_units_array_task_Ver2.sh hpc/l2d_a4_score_gate_Ver2.sh 2>&1)" || st1=$?
[[ ${st1} -eq 0 ]] || { echo "${out1}" >&2; echo "refused: the static check failed" >&2; exit 1; }
code_hash="$(l2d_a4s_code_hash "${KN_DIR}" "${l2d_a4s_units_files[@]}")" || exit 1
cpu_est="$(awk -v n="${n_tasks}" 'BEGIN { printf "%.1f", n * 0.0076 }')"
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_a4"
est_line="- ${stamp} kn2_l2d_a4o_units: ${n_tasks} tasks (table tasks_l2d_a4o_units.tsv, tag ${utag}), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est} (0.0076 per data set, amendment 7); ${estimate}"
echo "label ${label}; tag ${utag}; tasks ${n_tasks} of ${n_rows}; memory ${mem}; time ${tl}; table sha256 ${table_sha}; code hash ${code_hash}"
printf 'piece %s\n' "${pieces[@]}"
if [[ ${dry} == 1 ]]; then echo "dry run: nothing submitted, nothing written"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission" >&2; exit 1; }
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
sbatch_w="${KN_DIR}/hpc/qos_xlarge_v2/sbatch"
mkdir -p "${logd}/submissions" "${logd}/slurm"
if [[ -z "${list}" ]]; then
  mapfile -t listed < <(l2d_a4s_list_paths "${KN_DIR}")
  l2d_a4s_protocol_make "${KN_DIR}" "${prot}" "${listed[@]}" "${l2d_a4s_code_list}" "${table}" "${manifest}" log/sif_verified.txt || exit 1
fi
prot_sha="$(l2d_a4s_sha1 "${prot}")"
slog="${logd}/submissions/${stamp}__units.txt"
{ echo "# l2d_a4_units_submit ${stamp}: label ${label}, tag ${utag}, memory ${mem}, time ${tl}, list ${list:-all}"; echo "# table sha256 ${table_sha}; protocol ${prot_name} sha256 ${prot_sha}; code hash ${code_hash}"; echo "# stored unit records (stage 4) ${stored}"; } > "${slog}"
echo "${est_line}" >> log/L2D_hpc_estimates.md
for piece in "${pieces[@]}"; do
  offset="${piece%% *}"; alist="${piece#* }"
  array=$("${sbatch_w}" --parsable --qos=xlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" --job-name=kn2_l2d_a4o_units \
    --output="${KN_DIR}/${logd}/slurm/kn2_l2d_a4o_units_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/kn2_l2d_a4o_units_%A_%a.err" \
    --export=ALL,KN_TABLE="${table}",KN_ARRAY_OFFSET="${offset}",KN_L2D_LABEL="${label}",KN_L2D_A4_OUT="${fc_out}",KN_L2D_A4_UNITS_TAG="${utag}",KN_L2D_A4_PROTOCOL="${prot_name}",KN_L2D_A4_PROTOCOL_SHA="${prot_sha}",KN_CODE_HASH="${code_hash}",KN_MEM_TIER="${mem}",KN_L2D_A4_STORED_UNITS="${stored}",KN_SUPERSEDE= \
    "${KN_DIR}/hpc/l2d_a4_units_array_task_Ver2.sh")
  [[ "${array}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id for the piece ${offset} ${alist}" >&2; exit 1; }
  now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
  printf '%s\t%s\tarray\tunits\t%s\t%s\tmem %s\ttime %s\tcode_hash %s\ttable_sha256 %s\tlabel %s\n' "${array}" "${now_s}" "${offset}" "${alist}" "${mem}" "${tl}" "${code_hash}" "${table_sha}" "${label}" | tee -a "${logd}/score_jobs.tsv" >> "${slog}"
  if ! monitor=$(l2d_a4s_monitor "${sbatch_w}" "${add_hours}" "${array}") || [[ -z "${monitor}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${array}" | tee -a "${logd}/score_jobs.tsv" >> "${slog}"
    echo "!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted. Submit it by hand:" >&2
    echo "  ${sbatch_w} --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${array} 3" >&2
    exit 3
  fi
  printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${array}" | tee -a "${logd}/score_jobs.tsv" >> "${slog}"
done
cat "${slog}"
