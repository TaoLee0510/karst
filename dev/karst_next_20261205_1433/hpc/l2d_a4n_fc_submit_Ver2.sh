#!/usr/bin/env bash
# L2D-A4n fix1: Ver2 of hpc/l2d_a4n_fc_submit.sh (which stays): the _Ver2 files of fix round 1 of step 3.1 part b are named; no other line is changed unless marked.   # L2D-A4n fix1
# L2D-A4n change (begin): new header; the original's header follows
# hpc/l2d_a4n_fc_submit_Ver2.sh -- one forecast array of part b of step 3.1 (line L2d, Amendment 4; ten new base seeds).   # L2D-A4n fix1
# A MARKED COPY of hpc/l2d_a4c_fc_submit_Ver2.sh (sha256 e617cf4cd837be27711fd03602a137a8b08020909b059694f526c746f5103e76).
# Changed lines stand between `L2D-A4n change (begin)` and `(end)`; every other line is the original's.
# L2D-A4n change (end)
# hpc/l2d_a4c_fc_submit.sh -- one forecast array of stage 2 of amendment 4 (line L2d), and the forecasts' protocol hash files.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 6.3, 8.4.
# Follows hpc/l2d_a4o_fc_submit_Ver2.sh (sha256 424f075b...); the references' patched simulators follow hpc/l2d_cpl_fc_array_task_Ver3.sh (2ff0556f...). Full hashes: log/L2D_A4_2.1a.md.
# L2D-A4c fix1 (begin)
# Second version (fix round L2D_A4_2.1a_fix): the row list and every other value go through the environment, never inside --export (M1); what comes back is compared with what was asked for;
# a preparation job that neither squeue nor sacct shows yet is reported as such, with the command that goes on (remark 1).
# L2D-A4n change (begin)
#   bash hpc/l2d_a4n_fc_submit_Ver2.sh TABLE --label L --mem TIER --lib <dir>/lib_alfak_dev_f93b2d2 [--list LIST] [--time HH:MM:SS] [--sec-per-task S] [--constraint FEATURE] [--final] --estimate TEXT [--dry-run]   # L2D-A4n fix1
#       [--prep-job ID --prep-dir DIR]  go on after a wait that reached its limit (the script prints the whole command)
# L2D-A4c fix1 (end)
#   TABLE  results_hpc/l2d/<L>/tables/tasks_l2d_a4n_fc_<tag>.tsv     the protocol file is the run's one file (made by hpc/l2d_a4n_fit_submit_Ver2.sh protocol)   # L2D-A4n fix1
#     T                                   gate: fits
#     N                                   gate: fits; the newest classification of T's table finished with PASS
#     forms alfak_dev alfak_main          gate: fits
#     formsu4                             gates: fits and U4
# --time at most 12:00:00 (default). One row per task, qos xxlarge through sbatch (the settings), one add-hours monitor per array and preparation job. Job names kn2_l2d_a4n_fc_<tag>. The code hash, the static checks,
# the task list and the array pieces are made in one compute-node job (hpc/l2d_a4n_fc_prep.sh). The login node waits for that job l2d_a4nr_prep_wait_s seconds at most; then no array is
# L2D-A4n change (end)
# submitted, the job and its monitor stay, and the script exits with code 4 and prints the command that goes on. That command submits no second preparation job; it is refused unless the preparation
# was made for the same label, table (path and sha256), method, row list, library and code list. One preparation serves one array submission.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-A4c fix1 (begin)
# L2D-A4n change (begin)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/l2d_a4n_run_gate_Ver2.sh"   # L2D-A4n fix1
usage="usage: l2d_a4n_fc_submit_Ver2.sh TABLE --label ${l2d_a4n_label_word} --lib <dir>/lib_alfak_dev_f93b2d2 [--mem TIER] [--list LIST] [--time HH:MM:SS] [--sec-per-task S] [--constraint FEATURE] [--final] --estimate TEXT [--dry-run]"   # L2D-A4n fix1
# L2D-A4n change (end)
# L2D-A4c fix1 (end)
table="${1:?${usage}}"; shift
orig=("$@")
# L2D-A4n change (begin)
label=""; mem=""; tl="${l2d_a4n_time_default}"; list=""; spt=""; constraint=""; final=""; estimate=""; dry=0; libs=(); prep_id=""; prep_given=""
# L2D-A4n change (end)
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --lib) libs+=("${2:?}"); shift 2 ;;
# L2D-A4n change (begin)
    --sec-per-task) spt="${2:?}"; shift 2 ;; --constraint) constraint="${2:?}"; shift 2 ;; --final) final=1; shift ;; --estimate) estimate="${2:?}"; shift 2 ;;
# L2D-A4n change (end)
    --prep-job) prep_id="${2:?}"; shift 2 ;; --prep-dir) prep_given="${2:?}"; shift 2 ;;
    --dry-run) dry=1; shift ;; --supersede|--force) echo "refused: ${1} (a label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
# L2D-A4n change (begin)
l2d_a4n_label_ok "${label}" || { echo "refused: --label must be ${l2d_a4n_label_word} (${usage})" >&2; exit 1; }
# L2D-A4n change (end)
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
# every forecast task uses the pinned engine library and no other
[[ ${#libs[@]} -eq 1 && "$(basename "${libs[0]:-none}")" == lib_alfak_dev_f93b2d2 && "${libs[0]:-}" == /* && -d "${libs[0]:-none}/alfakR" ]] || { echo "refused: exactly one --lib, the absolute path of lib_alfak_dev_f93b2d2" >&2; exit 1; }
lib="${libs[0]}"
root="results_hpc/l2d/${label}"; t="${root}/tables"
# L2D-A4n change (begin)
# ---- one forecast array ----
case "${table}" in "${t}/tasks_l2d_a4n_fc_"*.tsv) ;; *) echo "refused: the table must be ${t}/tasks_l2d_a4n_fc_<tag>.tsv (relative to KN_DIR)" >&2; exit 1 ;; esac
tag="$(basename "${table}" .tsv)"; tag="${tag#tasks_l2d_a4n_fc_}"
l2d_a4nr_fc_spec "${tag}" || exit 1
l2d_a4n_mem_ok "${mem}" || exit 1
# L2D-A4n change (end)
[[ "${list}" != *%* ]] || { echo "refused: a % throttle in --list (no throttle)" >&2; exit 1; }
[[ -z "${list}" || "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --list must be a list of numbers" >&2; exit 1; }
[[ -z "${final}" || "${mem}" == 1000G ]] || { echo "refused: --final only at the top tier 1000G" >&2; exit 1; }
[[ ( -z "${prep_id}" && -z "${prep_given}" ) || ( -n "${prep_id}" && -n "${prep_given}" ) ]] || { echo "refused: --prep-job and --prep-dir go together" >&2; exit 1; }
if [[ -n "${prep_id}" ]]; then
# L2D-A4n change (begin)
  re_prep='^log/L2d_a4/submissions/[0-9]{8}T[0-9]{6}__a4n_fc_prep_[0-9]+$'
  [[ "${prep_id}" =~ ^[0-9]+$ && "${prep_given}" =~ ${re_prep} ]] || { echo "refused: --prep-job must be a job id and --prep-dir the folder log/L2d_a4/submissions/<stamp>__a4n_fc_prep_<n> of that job" >&2; exit 1; }
fi
re_con='^([A-Za-z0-9_.:-]+(&[A-Za-z0-9_.:-]+)*)?$'; [[ "${constraint}" =~ ${re_con} ]] || { echo "refused: --constraint must be features [A-Za-z0-9_.:-] joined by &" >&2; exit 1; }
l2d_a4n_time_ok "${tl}" || exit 1
[[ -n "${spt}" ]] || case "${tag}" in alfak_dev) spt="${l2d_a4nr_sec_alfak_dev}" ;; alfak_main) spt="${l2d_a4nr_sec_alfak_main}" ;; N) spt="${l2d_a4nr_sec_neutral}" ;; T) spt="${l2d_a4nr_sec_T}" ;; *) spt="${l2d_a4nr_sec_forms}" ;; esac
# L2D-A4n change (end)
[[ "${spt}" =~ ^[0-9]+$ ]] || { echo "refused: --sec-per-task must be a number" >&2; exit 1; }
source "${here}/env.sh"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-A4n change (begin)
l2d_a4nr_gate "${KN_DIR}" "${label}" ${fc_u4} || { echo "refused: the gate (fits${fc_u4:+ and U4}) does not hold" >&2; exit 1; }
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
# N comes after T's target records: T's table has been classified
if [[ "${tag}" == N ]]; then
  l2d_a4nr_classified "${root}" tasks_l2d_a4n_fc_T fc || { echo "refused: N is submitted after T's table has been classified and passed" >&2; exit 1; }
fi
manifest="${t}/tasks_l2d_a4n_fc_manifest.tsv"
[[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest} for the table" >&2; exit 1; }
table_sha="$(l2d_a4n_sha1 "${table}")"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" && "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} is not the manifest's (${mf_sha:-none}; ${manifest})" >&2; exit 1; }
protocol="${root}/${l2d_a4nr_protocol_name}"
# L2D-A4c fix1 (begin)
[[ -s "${protocol}" ]] || { echo "refused: ${protocol} is missing (bash hpc/l2d_a4n_fit_submit_Ver2.sh protocol)" >&2; exit 1; }   # L2D-A4n fix1
# L2D-A4c fix1 (end)
protocol_sha="$(l2d_a4n_sha1 "${protocol}")"
l2d_a4nr_job_protocol "${KN_DIR}" "${label}" "${protocol_sha}" "${table}" || exit 1
stamp="$(date +%Y%m%dT%H%M%S)"; logd="${l2d_a4n_logd}"; mkdir -p "${logd}/submissions" "${logd}/slurm"
slog="${logd}/submissions/${stamp}__a4n_fc_${tag}.txt"
{ echo "# l2d_a4n_fc_submit ${stamp}: table ${table}, label ${label}, method ${fc_method}, memory ${mem}, time ${tl}, constraint ${constraint:-none}, list ${list:-all}, library ${lib}"; echo "# table sha256 ${table_sha} = manifest ${manifest}"; } > "${slog}"
printf '%s' "${l2d_a4nr_accept_notes}" >> "${slog}"   # L2D-A4n fix1: an accepted STOP of T is kept in the log
# L2D-A4n change (end)
bind_ro="${KN_BIND_RO:-}"; extra_allowed="${KN_EXTRA_ALLOWED:-}"
case "$(cd "${lib}" && pwd -P)" in "$(pwd -P)"/*) ;; *) bind_ro="${bind_ro:+${bind_ro}:}${lib}"; extra_allowed="${extra_allowed:+${extra_allowed}:}${lib}" ;; esac
export KN_BIND_RO="${bind_ro}" KN_EXTRA_ALLOWED="${extra_allowed}" APPTAINERENV_R_LIBS="${lib}"
# L2D-A4c fix1 (begin)
# L2D-A4n change (begin)
own=()
while read -r p; do [[ "${p}" == R/tests/* ]] || own+=("${p}"); done < <(awk '{ sub(/^[0-9a-f]+  /, ""); print }' "${l2d_a4nr_code_list}")   # test files are not run by a job
# L2D-A4n change (end)
# L2D-A4c fix1 (end)
# what a preparation is made for: a second call goes on only with the same values
list_given="${list:-all}"
# L2D-A4c fix1 (begin)
# L2D-A4n change (begin)
code_list_sha="$(l2d_a4n_sha1 "${KN_DIR}/${l2d_a4nr_code_list}")"
# L2D-A4n change (end)
# L2D-A4c fix1 (end)
want_request() {   # job id
  printf '%s\t%s\n' job "$1" label "${label}" table "${table}" table_sha256 "${table_sha}" method "${fc_method}" list "${list_given}" library "${lib}" code_list_sha256 "${code_list_sha}"
}
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted, the preparation job (code hash, static checks, task list) included" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch, the preparation job's included)" >&2; exit 1; }
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
command -v sbatch >/dev/null 2>&1 || { echo "refused: sbatch is not on the path" >&2; exit 1; }
if [[ -z "${prep_id}" ]]; then
# L2D-A4n change (begin)
  prep="${logd}/submissions/${stamp}__a4n_fc_prep_$$"
  mkdir "${prep}" || { echo "refused: ${prep} cannot be made" >&2; exit 1; }
  echo "- ${stamp} ${l2d_a4n_job_prefix}_fc_prep: 1 task (code hash, static checks, task list and array pieces of $(basename "${table}")), memory 4G, wall time limit 00:30:00, CPU hours at most 0.5; ${estimate}" >> log/L2D_hpc_estimates.md
# L2D-A4n change (end)
# L2D-A4c fix1 (begin)
  # M1: sbatch cuts a value at a comma inside --export: the list (and every other value) goes through the environment
  export KN_PREP_TABLE="${table}" KN_PREP_LIST="${list}" KN_PREP_METHOD="${fc_method}" KN_PREP_DIR="${KN_DIR}/${prep}" KN_PREP_OWN="${own[*]}"
# L2D-A4n change (begin)
  prep_job=$(sbatch --parsable --qos="${l2d_a4n_qos}" --time="${l2d_a4nr_prep_time}" --mem=4G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${l2d_a4n_job_prefix}_fc_prep" \
    --output="${KN_DIR}/${prep}/slurm.out" --error="${KN_DIR}/${prep}/slurm.err" \
    --export=ALL \
    "${KN_DIR}/hpc/l2d_a4n_fc_prep.sh") || { echo "refused: the preparation job could not be submitted" >&2; exit 1; }
# L2D-A4n change (end)
# L2D-A4c fix1 (end)
  [[ "${prep_job}" =~ ^[0-9]+$ ]] || { echo "refused: the preparation job could not be submitted" >&2; exit 1; }
  want_request "${prep_job}" > "${prep}/request.tsv"
  printf '%s\t%s\tjob\tprep\t%s\tmem 4G\ttime 00:30:00\tlabel %s\n' "${prep_job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "$(basename "${table}")" "${label}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"
# L2D-A4n change (begin)
  l2d_a4n_monitor_logged "${add_hours}" "${prep_job}" "${logd}/fc_jobs.tsv" "${slog}" "${label}" || exit 3
# L2D-A4n change (end)
else
  # go on with a preparation submitted by an earlier call: nothing is submitted for it again
  prep="${prep_given}"; prep_job="${prep_id}"
  [[ -s "${prep}/request.tsv" ]] || { echo "refused: ${prep} holds no record of a preparation job (request.tsv)" >&2; exit 1; }
  [[ ! -e "${prep}/submitted" ]] || { echo "refused: the array of the preparation in ${prep} was already submitted (one preparation serves one array submission)" >&2; exit 1; }
  differ="$(awk -F'\t' 'NR == FNR { had[$1] = $2; n++; next } { seen++; if (!($1 in had) || had[$1] != $2) printf "%s ", $1 } END { if (seen != n) printf "number-of-entries " }' "${prep}/request.tsv" <(want_request "${prep_job}"))"
  [[ -z "${differ}" ]] || { echo "refused: the preparation in ${prep} was made for other values: ${differ}" >&2; exit 1; }
  echo "## goes on with the preparation job ${prep_job} (${prep})" >> "${slog}"
fi
# L2D-A4c fix1 (begin)
# L2D-A4n change (begin)
wrc=0; l2d_a4nr_wait_job "${prep_job}" "${l2d_a4nr_prep_wait_s}" || wrc=$?
if (( wrc != 0 )); then
  why="has not ended"; (( wrc != 2 )) || why="is not shown by the queue or by the accounting (it may not be registered yet)"
  go="bash hpc/l2d_a4n_fc_submit_Ver2.sh $(printf '%q' "${table}")"; skip=0   # L2D-A4n fix1
# L2D-A4n change (end)
  for a in ${orig[@]+"${orig[@]}"}; do
    if [[ ${skip} == 1 ]]; then skip=0; continue; fi
    if [[ "${a}" == --prep-job || "${a}" == --prep-dir ]]; then skip=1; continue; fi
    go+=" $(printf '%q' "${a}")"
  done
  go+=" --prep-job ${prep_job} --prep-dir ${prep}"
# L2D-A4n change (begin)
  echo "not submitted: the preparation job ${prep_job} ${why} after ${l2d_a4nr_prep_wait_s} s; no array was submitted; to go on: ${go}" | tee -a "${slog}"
# L2D-A4n change (end)
  exit 4
fi
# L2D-A4c fix1 (end)
st_s=""
for try in 1 2 3 4 5 6; do st_s="$(sacct -j "${prep_job}" -n -X -P --format=ExitCode 2>/dev/null | head -1 || true)"; [[ -n "${st_s}" ]] && break; sleep 10; done
[[ -n "${st_s}" ]] || { echo "refused: sacct gave no exit code for the preparation job ${prep_job}; read it by hand (sacct -j ${prep_job}) and submit again" >&2; exit 1; }
[[ "${st_s}" == "0:0" && -f "${prep}/prep.done" ]] || { echo "refused: the preparation job ${prep_job} ended with exit code ${st_s}; see ${prep}/slurm.err" >&2; exit 1; }
rd() { cat "${prep}/$1" 2>/dev/null || true; }
hash_out="$(rd hash.out)"
{ echo "## code hash; stdout:"; echo "${hash_out}"; echo "## its stderr:"; rd hash.err; } >> "${slog}"
[[ "$(rd hash.exit)" == 0 ]] || { echo "refused: could not compute the code hash:" >&2; rd hash.err >&2; exit 1; }
code_hash="$(echo "${hash_out}" | head -1)"; [[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: the first line of the code hash output is not a sha256" >&2; exit 1; }
bad_line="$(echo "${hash_out}" | tail -n +2 | grep -Ev '^((runner|method) [0-9a-f]{64}|library ([0-9a-f]{64}|none|[^ ]+)|code_file [^ ]+)$' | head -1 || true)"
[[ -z "${bad_line}" ]] || { echo "refused: an unexpected line in the code hash output: ${bad_line}" >&2; exit 1; }
out2="$(rd guard.out)"; expected="$(rd guard.expected)"; scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh:"; rd static.out; echo "exit $(rd static.exit)"; echo "## split-guard check:"; echo "${out2}"; echo "exit $(rd guard.exit)"; echo "## scanned ${scanned:-?} R file(s); ${expected} must be scanned"; } >> "${slog}"
if [[ "$(rd static.exit)" != 0 || "$(rd guard.exit)" != 0 || "${scanned:-0}" -lt "${expected:-1}" || "${scanned:-0}" -lt 1 ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; exit 1; fi
[[ "$(rd list.exit)" == 0 ]] || { echo "refused: the task list of the table could not be read:" >&2; rd list.err >&2; exit 1; }
# L2D-A4c fix1 (begin)
list="$(sed -n 's/^all //p' "${prep}/list.out")"
[[ "$(rd pieces.exit)" == 0 ]] || { echo "refused: the list does not fit the table or could not be cut:" >&2; rd pieces.err >&2; exit 1; }
pieces="$(rd pieces.out)"
[[ "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: no list" >&2; exit 1; }
if [[ "${list_given}" != all ]]; then
  [[ "${list}" == "${list_given}" ]] || { echo "refused: the list that came back from the preparation job (${list}) is not the list asked for (${list_given})" >&2; exit 1; }
  asked="${list_given}"
else
  # without --list: every task of the table. Its count comes from kn_e4_task_list.R (through the split guard; no plain count of a task table) and its task numbers are 1..n
  n_rows="$(sed -n 's/^n_rows //p' "${prep}/list.out")"
  [[ "${n_rows}" =~ ^[0-9]+$ ]] || { echo "refused: the preparation job gave no row count of the table" >&2; exit 1; }
  asked="1-${n_rows}"
fi
# L2D-A4n change (begin)
n_tasks="$(l2d_a4n_expand "${list}" | sort -u | wc -l | tr -d ' ')"
n_asked="$(l2d_a4n_expand "${asked}" | sort -n -u | wc -l | tr -d ' ')"
[[ "${n_tasks}" == "${n_asked}" ]] || { echo "refused: ${n_tasks} task(s) came back, ${n_asked} were asked for" >&2; exit 1; }
l2d_a4n_pieces_ok "${pieces}" "${n_tasks}" || exit 1
l2d_a4n_pieces_are "${pieces}" "${asked}" || exit 1
# L2D-A4c fix1 (end)
cpu_est="$(awk -v n="${n_tasks}" -v s="${spt}" 'BEGIN { printf "%.1f", n * s / 3600 }')"
est_line="- ${stamp} ${l2d_a4n_job_prefix}_fc_${tag}: ${n_tasks} tasks (table $(basename "${table}"), method ${fc_method}), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est} (${spt} s per task assumed); ${estimate}"
# L2D-A4n change (end)
{ echo "## estimate: ${est_line#- }"; echo "## pieces (offset, --array, tasks):"; echo "${pieces}"; } >> "${slog}"
echo "${est_line}" >> log/L2D_hpc_estimates.md
# the preparation is used up here, before the first array: a second submission from it is refused
mkdir "${prep}/submitted" 2>/dev/null || { echo "refused: the array of the preparation in ${prep} was already submitted (one preparation serves one array submission)" >&2; exit 1; }
# L2D-A4n change (begin)
name="${l2d_a4n_job_prefix}_fc_${tag}"
# L2D-A4n change (end)
con=(); [[ -n "${constraint}" ]] && con=(--constraint="${constraint}")
# L2D-A4c fix1 (begin)
while IFS=$'\t' read -r offset alist n; do
  export KN_L2D_LABEL="${label}" KN_TABLE="${table}" KN_ARRAY_OFFSET="${offset}" KN_RUN2_METHOD="${fc_method}" KN_MEM_TIER="${mem}" KN_FINAL_MEMORY="${final}" KN_CODE_HASH="${code_hash}" KN_SUPERSEDE= KN_RUN2_LIBS="${lib}" KN_BIND_RO="${bind_ro}" KN_EXTRA_ALLOWED="${extra_allowed}" KN_PROTOCOL_SHA="${protocol_sha}"
# L2D-A4n change (begin)
  array=$(sbatch --parsable --qos="${l2d_a4n_qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" ${con[@]+"${con[@]}"} \
    --job-name="${name}" --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" \
    --export=ALL \
    "${KN_DIR}/hpc/l2d_a4n_fc_array_task_Ver2.sh")   # L2D-A4n fix1
  printf '%s\t%s\tarray\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tcpu_hours %s\tcode_hash %s\ttable_sha256 %s\tlabel %s\n' "${array}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${table}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${cpu_est}" "${code_hash}" "${table_sha}" "${label}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"
  l2d_a4n_monitor_logged "${add_hours}" "${array}" "${logd}/fc_jobs.tsv" "${slog}" "${label}" || exit 3
# L2D-A4n change (end)
done <<< "${pieces}"
# L2D-A4c fix1 (end)
cat "${slog}"
