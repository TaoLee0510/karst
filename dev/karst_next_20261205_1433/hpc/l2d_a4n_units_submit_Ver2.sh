#!/usr/bin/env bash
# L2D-A4n fix1: Ver2 of hpc/l2d_a4n_units_submit.sh (which stays): the _Ver2 files of fix round 1 of step 3.1 part b are named; no other line is changed unless marked.   # L2D-A4n fix1
# L2D-A4n change (begin): new header; the original's header follows
# hpc/l2d_a4n_units_submit_Ver2.sh -- the unit array of the ten new base seeds (line L2d, Amendment 4, step 3.1, part b).   # L2D-A4n fix1
# A MARKED COPY of hpc/l2d_a4c_units_submit_Ver2.sh (sha256 10cc2f6b4e817dfaa509cc10f78234b403141ff538fdfda93ec6858cba8d684b).
# Changed lines stand between `L2D-A4n change (begin)` and `(end)`; every other line is the original's.
# L2D-A4n change (end)
# L2D-A4c: a MARKED COPY of hpc/l2d_a4_units_submit_Ver2.sh (sha256 5c47fa22...), stage 1's audited unit submitter. Changed blocks are marked `L2D-A4c change`: the coupling study's label, table and protocol; queue,
# time and monitor from part a's settings (qos xxlarge, real sbatch); no value inside --export; no --stored-units (the folder of the stored records is fixed by the settings).
# L2D-A4n change (begin)
# hpc/l2d_a4n_units_submit_Ver2.sh -- submit the unit step of the ten new base seeds, one row per task.   # L2D-A4n fix1
#   l2d_a4n_units_submit_Ver2.sh TABLE --fc-label l2d_a4new_<date> --mem TIER --units-tag uN [--time HH:MM:SS] [--list LIST] --estimate TEXT [--dry-run]   # L2D-A4c fix1   # L2D-A4n fix1
# TABLE is results_hpc/l2d/<label>/tables/tasks_l2d_a4n_units.tsv. Every forecast table of the label must have been classified. --list is only for tasks run again (the protocol file of the tag must then exist and hold).
# L2D-A4c fix1: Ver2 of hpc/l2d_a4c_units_submit.sh (which stays): sources the _Ver2 gate, runs the _Ver2 files, takes the label pattern from the gate. Called as hpc/l2d_a4n_units_submit_Ver2.sh.   # L2D-A4c fix1   # L2D-A4n fix1
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"; source "${here}/l2d_a4n_units_gate_Ver2.sh"   # L2D-A4c fix1   # L2D-A4n fix1
usage="usage: l2d_a4n_units_submit_Ver2.sh TABLE --fc-label ${l2d_a4nu_label_word} --mem TIER --units-tag uN [--time HH:MM:SS] [--list LIST] --estimate TEXT [--dry-run]"   # L2D-A4c fix1   # L2D-A4n fix1
table="${1:?${usage}}"; shift
label=""; mem=""; tl="${l2d_a4n_time_default}"; list=""; utag=""; estimate=""; dry=0; chunk="${KN_L2D_A4_CHUNK:-1000}"   # L2D-A4c change
# L2D-A4n change (end)
while [[ $# -gt 0 ]]; do
  case "$1" in
    --fc-label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --units-tag) utag="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;;
    --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; --supersede) echo "refused: --supersede (a label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
# L2D-A4n change (begin)
[[ "${label}" =~ ${l2d_a4nu_label_re} ]] || { echo "refused: --fc-label must be ${l2d_a4nu_label_word}" >&2; exit 1; }   # L2D-A4c fix1
[[ "${utag}" =~ ^u[0-9]+$ ]] || { echo "refused: --units-tag TAG (u followed by digits) is required" >&2; exit 1; }
l2d_a4nu_mem_ok "${mem}" || exit 1   # L2D-A4c change
l2d_a4nu_time_ok "${tl}" || exit 1   # L2D-A4c change
# L2D-A4n change (end)
[[ -z "${list}" || "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --list must be a list of numbers (no % throttle)" >&2; exit 1; }
[[ "${chunk}" =~ ^[1-9][0-9]*$ ]] || { echo "refused: the chunk size must be a number" >&2; exit 1; }
[[ "${table}" != /* && "${table}" != *..* ]] || { echo "refused: the table path must be relative to KN_DIR" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
root="results_hpc/l2d/${label}"; fc_out="${KN_DIR}/${root}"
# L2D-A4n change (begin)
l2d_a4nu_gate "${KN_DIR}" "${label}" || exit 1   # L2D-A4c change
[[ "${table}" == "${root}/tables/${l2d_a4nu_units_table}" ]] || { echo "refused: the table must be ${root}/tables/${l2d_a4nu_units_table}" >&2; exit 1; }   # L2D-A4c change
manifest="${root}/tables/${l2d_a4nu_units_manifest}"   # L2D-A4c change
source_dir="${root}/tables"; source_table="${source_dir}/${l2d_a4nu_source_table}"; source_manifest="${source_dir}/${l2d_a4nu_source_manifest}"   # L2D-A4c change
[[ -f "${table}" && -f "${manifest}" ]] || { echo "refused: the units table or its manifest is missing" >&2; exit 1; }
[[ -f "${source_table}" && -f "${source_manifest}" ]] || { echo "refused: the units source table or its manifest is missing: ${source_table}" >&2; exit 1; }
# unit records come after every forecast array (reruns included) ended and was classified: the newest classification of each table finished with PASS
for tg in T N forms formsu4 alfak_dev alfak_main; do
  l2d_a4nr_classified "${root}" "tasks_l2d_a4n_fc_${tg}" fc || exit 1
done   # L2D-A4c change
table_sha="$(l2d_a4nu_sha1 "${table}")"   # L2D-A4c change
mf_sha="$(awk -F'\t' -v t="${l2d_a4nu_units_table}" '$1 == "output" { n = split($2, p, "/"); if (p[n] == t) print $3 }' "${manifest}" | head -1)"   # L2D-A4c change
# L2D-A4n change (end)
[[ "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 differs from its manifest (${manifest})" >&2; exit 1; }
n_rows="$(awk -F'\t' '$1 == "tasks" { print $2 }' "${manifest}" | head -1)"
[[ "${n_rows}" =~ ^[1-9][0-9]*$ ]] || { echo "refused: the manifest names no number of tasks" >&2; exit 1; }

pieces=()
if [[ -n "${list}" ]]; then
# L2D-A4n change (begin)
  nums="$(l2d_a4nu_expand "${list}" | sort -n -u)"   # L2D-A4c change
# L2D-A4n change (end)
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
# L2D-A4n change (begin)
  l2d_a4nu_protocol_check "${KN_DIR}" "${prot}" "$(l2d_a4nu_sha1 "${prot}")" || exit 1   # L2D-A4c change
# L2D-A4n change (end)
else
  [[ ! -e "${prot}" && ! -e "${fc_out}/a4_units_${utag}" ]] || { echo "refused: the tag ${utag} has a protocol file or unit records already; take a new tag" >&2; exit 1; }
fi
# L2D-A4n change (begin)
st1=0; out1="$(bash scripts/kn_static_check.sh "${l2d_a4nu_units_files[@]}" hpc/l2d_a4n_units_submit_Ver2.sh hpc/l2d_a4n_units_array_task_Ver2.sh hpc/l2d_a4n_units_gate_Ver2.sh 2>&1)" || st1=$?   # L2D-A4c fix1   # L2D-A4n fix1
[[ ${st1} -eq 0 ]] || { echo "${out1}" >&2; echo "refused: the static check failed" >&2; exit 1; }
code_hash="$(l2d_a4nu_code_hash "${KN_DIR}" "${l2d_a4nu_units_files[@]}")" || exit 1   # L2D-A4c change
cpu_est="$(awk -v n="${n_tasks}" 'BEGIN { printf "%.1f", n * 0.0091 }')"   # L2D-A4c change
stamp="$(date +%Y%m%dT%H%M%S)"; logd="${l2d_a4n_logd}"
name="${l2d_a4nu_job_prefix}"   # L2D-A4c change
est_line="- ${stamp} ${name}: ${n_tasks} tasks (table ${l2d_a4nu_units_table}, tag ${utag}), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est} (0.0091 per data set, stage 1's units); ${estimate}"   # L2D-A4c change
# L2D-A4n change (end)
echo "label ${label}; tag ${utag}; tasks ${n_tasks} of ${n_rows}; memory ${mem}; time ${tl}; table sha256 ${table_sha}; code hash ${code_hash}"
printf 'piece %s\n' "${pieces[@]}"
if [[ ${dry} == 1 ]]; then echo "dry run: nothing submitted, nothing written"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission" >&2; exit 1; }
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
command -v sbatch >/dev/null 2>&1 || { echo "refused: sbatch is not on the path" >&2; exit 1; }   # L2D-A4c change
mkdir -p "${logd}/submissions" "${logd}/slurm"
if [[ -z "${list}" ]]; then
  # L2D-A4c change (begin)
# L2D-A4n change (begin)
  l2d_a4nu_protocol_make "${KN_DIR}" "${prot}" "${l2d_a4nu_units_files[@]}" "${l2d_a4nu_shell_files[@]}" scripts/kn_static_check.sh R/kn_split_guard_check.R "${l2d_a4nu_code_list}" \
    "${table}" "${manifest}" "${source_table}" "${source_manifest}" log/sif_verified.txt || exit 1   # L2D-A4c change
  # L2D-A4c change (end)
fi
prot_sha="$(l2d_a4nu_sha1 "${prot}")"   # L2D-A4c change
slog="${logd}/submissions/${stamp}__a4n_units.txt"   # L2D-A4c change
{ echo "# l2d_a4n_units_submit ${stamp}: label ${label}, tag ${utag}, memory ${mem}, time ${tl}, list ${list:-all}"; echo "# table sha256 ${table_sha}; protocol ${prot_name} sha256 ${prot_sha}; code hash ${code_hash}"; } > "${slog}"   # L2D-A4c change
printf '%s' "${l2d_a4nr_accept_notes}" >> "${slog}"   # L2D-A4n fix1: every accepted STOP is kept in the log
# L2D-A4n change (end)
echo "${est_line}" >> log/L2D_hpc_estimates.md
for piece in "${pieces[@]}"; do
  offset="${piece%% *}"; alist="${piece#* }"
  # L2D-A4c change (begin): every value goes through the environment (--export=ALL): sbatch cuts a value in --export at a comma, and only the first piece would run, without a warning. The task recomputes
  # the digest of what was asked for and compares, and checks that its own number is one of the asked list.
  export KN_TABLE="${table}" KN_ARRAY_OFFSET="${offset}" KN_L2D_LABEL="${label}" KN_L2D_A4_OUT="${fc_out}" KN_L2D_A4_UNITS_TAG="${utag}" KN_L2D_A4_PROTOCOL="${prot_name}" KN_L2D_A4_PROTOCOL_SHA="${prot_sha}" \
         KN_CODE_HASH="${code_hash}" KN_MEM_TIER="${mem}" KN_L2D_A4_ASKED="${alist}" KN_SUPERSEDE=""
# L2D-A4n change (begin)
  export KN_L2D_A4_ASKED_SHA="$(l2d_a4nu_sha_text "${table}|${offset}|${label}|${fc_out}|${utag}|${prot_name}|${prot_sha}|${code_hash}|${alist}")"
  array=$(sbatch --parsable --qos="${l2d_a4n_qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" --job-name="${name}" \
    --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" --export=ALL "${KN_DIR}/hpc/l2d_a4n_units_array_task_Ver2.sh")   # L2D-A4c fix1   # L2D-A4n fix1
# L2D-A4n change (end)
  # L2D-A4c change (end)
  [[ "${array}" =~ ^[0-9]+$ ]] || { echo "refused: sbatch gave no job id for the piece ${offset} ${alist}" >&2; exit 1; }
  now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
  printf '%s\t%s\tarray\tunits\t%s\t%s\tmem %s\ttime %s\tcode_hash %s\ttable_sha256 %s\tlabel %s\n' "${array}" "${now_s}" "${offset}" "${alist}" "${mem}" "${tl}" "${code_hash}" "${table_sha}" "${label}" | tee -a "${logd}/jobs.tsv" >> "${slog}"   # L2D-A4c change
# L2D-A4n change (begin)
  l2d_a4nu_monitor_logged "${add_hours}" "${array}" "${logd}/jobs.tsv" "${slog}" "${label}" || exit 3   # L2D-A4c change
# L2D-A4n change (end)
done
cat "${slog}"
