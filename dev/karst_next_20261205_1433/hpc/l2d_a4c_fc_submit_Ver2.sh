#!/usr/bin/env bash
# hpc/l2d_a4c_fc_submit.sh -- one forecast array of stage 2 of amendment 4 (line L2d), and the forecasts' protocol hash files.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 6.3, 8.4.
# Follows hpc/l2d_a4o_fc_submit_Ver2.sh (sha256 424f075b...); the references' patched simulators follow hpc/l2d_cpl_fc_array_task_Ver3.sh (2ff0556f...). Full hashes: log/L2D_A4_2.1a.md.
# L2D-A4c fix1 (begin)
# Second version (fix round L2D_A4_2.1a_fix): the row list and every other value go through the environment, never inside --export (M1); what comes back is compared with what was asked for;
# a preparation job that neither squeue nor sacct shows yet is reported as such, with the command that goes on (remark 1).
#   bash hpc/l2d_a4c_fc_submit_Ver2.sh protocol --label L --lib <dir>/lib_alfak_dev_f93b2d2 [--set fc|fc_probe|fc_rerun]        writes <label folder>/protocol_sha256_<set>.txt (once)
#   bash hpc/l2d_a4c_fc_submit_Ver2.sh TABLE --label L --mem TIER --lib <dir>/lib_alfak_dev_f93b2d2 [--list LIST] [--time HH:MM:SS] [--sec-per-task S] [--constraint FEATURE] [--final] --estimate TEXT [--dry-run]
#       [--prep-job ID --prep-dir DIR]  go on after a wait that reached its limit (the script prints the whole command)
# L2D-A4c fix1 (end)
#   TABLE  results_hpc/l2d/<L>/tables/tasks_l2d_a4c_fc_<tag>.tsv
#     check_alfak_dev check_alfak_main check_neutral       gate: code                                     protocol set fc
#     rerun_check_...                                      gate: code                                     protocol set fc_rerun (--constraint: the stored side's kind of node)
#     timing_u1 timing_alfak_dev timing_alfak_main timing_neutral   gate: code, checks                    protocol set fc
#     probe                                                gate: code, checks, stage C's U4 gate          protocol set fc_probe
#     main_forms                                           gate: code, checks, main, U4; a probe table    protocol set fc
#     main_alfak_dev main_alfak_main main_neutral          gate: code, checks, main                       protocol set fc
# --time at most 12:00:00 (default). One row per task, qos xxlarge through sbatch (the settings), one add-hours monitor per array and preparation job. Job names kn2_l2d_a4c_fc_<tag>. The code hash, the static checks,
# the task list and the array pieces are made in one compute-node job (hpc/l2d_a4c_fc_prep.sh). The login node waits for that job l2d_a4c_prep_wait_s seconds at most; then no array is
# submitted, the job and its monitor stay, and the script exits with code 4 and prints the command that goes on. That command submits no second preparation job; it is refused unless the preparation
# was made for the same label, table (path and sha256), method, row list, library and code list. One preparation serves one array submission.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-A4c fix1 (begin)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/l2d_a4c_gate_Ver2.sh"
usage="usage: l2d_a4c_fc_submit_Ver2.sh TABLE|protocol --label ${l2d_a4c_label_word} --lib <dir>/lib_alfak_dev_f93b2d2 [--mem TIER] [--list LIST] [--time HH:MM:SS] [--sec-per-task S] [--constraint FEATURE] [--final] [--set SET] --estimate TEXT [--dry-run]"
# L2D-A4c fix1 (end)
table="${1:?${usage}}"; shift
orig=("$@")
label=""; mem=""; tl="${l2d_a4c_time_default}"; list=""; spt=""; constraint=""; final=""; estimate=""; dry=0; pset=fc; libs=(); prep_id=""; prep_given=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --lib) libs+=("${2:?}"); shift 2 ;;
    --sec-per-task) spt="${2:?}"; shift 2 ;; --constraint) constraint="${2:?}"; shift 2 ;; --final) final=1; shift ;; --set) pset="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;;
    --prep-job) prep_id="${2:?}"; shift 2 ;; --prep-dir) prep_given="${2:?}"; shift 2 ;;
    --dry-run) dry=1; shift ;; --supersede|--force) echo "refused: ${1} (a label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
l2d_a4c_label_ok "${label}" || { echo "refused: --label must be ${l2d_a4c_label_word} (${usage})" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
# every forecast task uses the pinned engine library and no other
[[ ${#libs[@]} -eq 1 && "$(basename "${libs[0]:-none}")" == lib_alfak_dev_f93b2d2 && "${libs[0]:-}" == /* && -d "${libs[0]:-none}/alfakR" ]] || { echo "refused: exactly one --lib, the absolute path of lib_alfak_dev_f93b2d2" >&2; exit 1; }
lib="${libs[0]}"
root="results_hpc/l2d/${label}"; t="${root}/tables"
# ---- protocol: the hash files of the forecasts, each made once after its tables ----
if [[ "${table}" == protocol ]]; then
  [[ "${pset}" == fc || "${pset}" == fc_probe || "${pset}" == fc_rerun ]] || { echo "refused: --set must be fc, fc_probe or fc_rerun" >&2; exit 1; }
  source "${here}/env.sh"; cd "${KN_DIR}"
  l2d_a4c_gate "${KN_DIR}" "${label}" code || { echo "refused: the code gate does not hold" >&2; exit 1; }
  l2d_a4c_stagec_unchanged "${KN_DIR}" "${t}/run2_tables_manifest.tsv" || exit 1
# L2D-A4c fix1 (begin)
  files=(R/kn_boot_guard.R R/kn_guard.R R/kn_split_guard.R R/kn_split_guard_check.R R/kn_run2_lib.R R/kn_run2_arrays.R R/kn_e4_task_list.R R/kn_run2_truth_lib.R R/kn_e2_lib.R R/kn_e2_forecast.R R/kn_l1e_fc_lib.R
         R/kn_l2d_a4o_fc_lib.R R/kn_l2d_a4o_checks_Ver2.R R/kn_l2d_a4o_fc_checks_Ver2.R R/kn_l2d_a4c_settings.R R/kn_l2d_a4c_settings_Ver2.R R/kn_l2d_a4c_tasks.R R/kn_l2d_a4c_checks_Ver2.R R/kn_l2d_a4c_fc_lib.R R/kn_l2d_a4c_fc_plugins.R R/kn_l2d_a4c_fc_task.R
         R/kn_l2d_a4c_fc_make_tasks.R R/kn_l2d_a4c_fc_checks_Ver2.R
         hpc/env.sh hpc/study_path.sh hpc/l2d_a4c_settings.sh hpc/l2d_a4c_settings_Ver2.sh hpc/l2d_a4c_gate_Ver2.sh hpc/l2d_a4c_fc_submit_Ver2.sh hpc/l2d_a4c_fc_array_task_Ver2.sh hpc/l2d_a4c_fc_prep.sh hpc/l2d_a4c_job_Ver2.sh hpc/l2d_a4c_job_submit_Ver2.sh
         hpc/l2d_form_nodekinds.sh scripts/kn_static_check.sh
         lib_l2d_cpl_code/BUILD.tsv lib_l2d_cpl_code/sim/sim_api.R lib_l2d_cpl_code/sim/landscape/kn_landscape.R lib_l2d_cpl_code/sim/landscape/landscape.R lib_l2d_cpl_rvsim/rvsim/sources.tsv
         lib_l2d_form3/karst/DESCRIPTION lib_l2d_form3/karst/R/karst.rdb lib_l2d_form3/karst/R/karst.rdx lib_l2d_form3/karst/libs/karst.so
         "${lib}/alfakR/DESCRIPTION" "${lib}/alfakR/R/alfakR.rdb")
# L2D-A4c fix1 (end)
  while read -r p; do files+=("${p}"); done < <(l2d_a4c_stagec_files)
  checks="${t}/tasks_l2d_a4c_fc_check_alfak_dev.tsv ${t}/tasks_l2d_a4c_fc_check_alfak_main.tsv ${t}/tasks_l2d_a4c_fc_check_neutral.tsv"
  case "${pset}" in
    fc) files+=("${t}/tasks_l2d_a4c_fc_manifest.tsv" ${checks})
      for k in timing_u1 timing_alfak_dev timing_alfak_main timing_neutral main_forms main_alfak_dev main_alfak_main main_neutral; do files+=("${t}/tasks_l2d_a4c_fc_${k}.tsv"); done ;;
    fc_probe) files+=("${t}/tasks_l2d_a4c_fc_manifest_probe.tsv" "${t}/tasks_l2d_a4c_fc_probe.tsv") ;;
    fc_rerun) files+=("${t}/tasks_l2d_a4c_fc_manifest_rerun.tsv" ${checks}); found=0
      for k in rerun_check_alfak_dev rerun_check_alfak_main rerun_check_neutral; do [[ ! -f "${t}/tasks_l2d_a4c_fc_${k}.tsv" ]] || { files+=("${t}/tasks_l2d_a4c_fc_${k}.tsv"); found=1; }; done
      [[ ${found} == 1 ]] || { echo "refused: there is no rerun table" >&2; exit 1; } ;;
  esac
  l2d_a4c_protocol_make "${KN_DIR}" "${root}/protocol_sha256_${pset}.txt" "${files[@]}" || exit 1
  echo "protocol file ${root}/protocol_sha256_${pset}.txt: ${#files[@]} file(s), sha256 $(l2d_a4c_sha1 "${root}/protocol_sha256_${pset}.txt")"
  exit 0
fi
# ---- one forecast array ----
case "${table}" in "${t}/tasks_l2d_a4c_fc_"*.tsv) ;; *) echo "refused: the table must be ${t}/tasks_l2d_a4c_fc_<tag>.tsv (relative to KN_DIR)" >&2; exit 1 ;; esac
tag="$(basename "${table}" .tsv)"; tag="${tag#tasks_l2d_a4c_fc_}"
l2d_a4c_fc_spec "${tag}" || exit 1
l2d_a4c_mem_ok "${mem}" || exit 1
[[ "${list}" != *%* ]] || { echo "refused: a % throttle in --list (no throttle)" >&2; exit 1; }
[[ -z "${list}" || "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --list must be a list of numbers" >&2; exit 1; }
[[ -z "${final}" || "${mem}" == 1000G ]] || { echo "refused: --final only at the top tier 1000G" >&2; exit 1; }
[[ ( -z "${prep_id}" && -z "${prep_given}" ) || ( -n "${prep_id}" && -n "${prep_given}" ) ]] || { echo "refused: --prep-job and --prep-dir go together" >&2; exit 1; }
if [[ -n "${prep_id}" ]]; then
  re_prep='^log/L2d_a4/submissions/[0-9]{8}T[0-9]{6}__a4c_fc_prep_[0-9]+$'
  [[ "${prep_id}" =~ ^[0-9]+$ && "${prep_given}" =~ ${re_prep} ]] || { echo "refused: --prep-job must be a job id and --prep-dir the folder log/L2d_a4/submissions/<stamp>__a4c_fc_prep_<n> of that job" >&2; exit 1; }
fi
re_con='^([A-Za-z0-9_.:-]+(&[A-Za-z0-9_.:-]+)*)?$'; [[ "${constraint}" =~ ${re_con} ]] || { echo "refused: --constraint must be features [A-Za-z0-9_.:-] joined by &" >&2; exit 1; }
l2d_a4c_time_ok "${tl}" || exit 1
[[ -n "${spt}" ]] || case "${tag}" in *alfak_dev) spt="${l2d_a4c_sec_alfak_dev}" ;; *alfak_main) spt="${l2d_a4c_sec_alfak_main}" ;; *neutral) spt="${l2d_a4c_sec_neutral}" ;; *) spt="${l2d_a4c_sec_forms}" ;; esac
[[ "${spt}" =~ ^[0-9]+$ ]] || { echo "refused: --sec-per-task must be a number" >&2; exit 1; }
source "${here}/env.sh"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
l2d_a4c_gate "${KN_DIR}" "${label}" "${fc_gate}" ${fc_u4} || { echo "refused: the gate (${fc_gate}${fc_u4:+ and U4}) does not hold" >&2; exit 1; }
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
# the probe comes before the main array of the forms: every row of the probe table passes
if [[ "${tag}" == main_forms ]]; then
  probe="${t}/l2d_a4c_fc_probe.tsv"
  [[ -s "${probe}" ]] && awk -F'\t' -v want="${l2d_a4c_probe_rows}" 'NR == 1 { for (i = 1; i <= NF; i++) if ($i == "pass") c = i; if (!c) exit 1; next } { n++; if ($c != "TRUE") bad = 1 } END { if (n != want || bad) exit 1 }' "${probe}" || { echo "refused: ${probe} is missing, does not have ${l2d_a4c_probe_rows} rows or has a row that does not pass: the probe comes before the array" >&2; exit 1; }
fi
case "${fc_set}" in fc) manifest="${t}/tasks_l2d_a4c_fc_manifest.tsv" ;; fc_probe) manifest="${t}/tasks_l2d_a4c_fc_manifest_probe.tsv" ;; fc_rerun) manifest="${t}/tasks_l2d_a4c_fc_manifest_rerun.tsv" ;; esac
[[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest} for the table" >&2; exit 1; }
table_sha="$(l2d_a4c_sha1 "${table}")"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" && "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} is not the manifest's (${mf_sha:-none}; ${manifest})" >&2; exit 1; }
protocol="${root}/protocol_sha256_${fc_set}.txt"
# L2D-A4c fix1 (begin)
[[ -s "${protocol}" ]] || { echo "refused: ${protocol} is missing (bash hpc/l2d_a4c_fc_submit_Ver2.sh protocol)" >&2; exit 1; }
# L2D-A4c fix1 (end)
protocol_sha="$(l2d_a4c_sha1 "${protocol}")"
l2d_a4c_job_protocol "${KN_DIR}" "${label}" "${fc_set}" "${protocol_sha}" "${table}" || exit 1
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_a4"; mkdir -p "${logd}/submissions" "${logd}/slurm"
slog="${logd}/submissions/${stamp}__a4c_fc_${tag}.txt"
{ echo "# l2d_a4c_fc_submit ${stamp}: table ${table}, label ${label}, method ${fc_method}, memory ${mem}, time ${tl}, constraint ${constraint:-none}, list ${list:-all}, library ${lib}"; echo "# table sha256 ${table_sha} = manifest ${manifest}"; } > "${slog}"
bind_ro="${KN_BIND_RO:-}"; extra_allowed="${KN_EXTRA_ALLOWED:-}"
case "$(cd "${lib}" && pwd -P)" in "$(pwd -P)"/*) ;; *) bind_ro="${bind_ro:+${bind_ro}:}${lib}"; extra_allowed="${extra_allowed:+${extra_allowed}:}${lib}" ;; esac
export KN_BIND_RO="${bind_ro}" KN_EXTRA_ALLOWED="${extra_allowed}" APPTAINERENV_R_LIBS="${lib}"
# L2D-A4c fix1 (begin)
own=(R/kn_l2d_a4c_settings.R R/kn_l2d_a4c_settings_Ver2.R R/kn_l2d_a4c_fc_lib.R R/kn_l2d_a4c_fc_plugins.R R/kn_l2d_a4c_fc_task.R R/kn_l2d_a4c_fc_make_tasks.R R/kn_l2d_a4c_fc_checks_Ver2.R R/kn_l2d_a4c_tasks.R R/kn_l2d_a4c_checks_Ver2.R R/kn_l2d_a4o_fc_lib.R R/kn_l1e_fc_lib.R R/kn_e4_task_list.R
     R/kn_run2_lib.R R/kn_run2_arrays.R hpc/l2d_a4c_gate_Ver2.sh hpc/l2d_a4c_settings.sh hpc/l2d_a4c_settings_Ver2.sh hpc/l2d_a4c_fc_submit_Ver2.sh hpc/l2d_a4c_fc_prep.sh hpc/l2d_a4c_fc_array_task_Ver2.sh)
# L2D-A4c fix1 (end)
# what a preparation is made for: a second call goes on only with the same values
list_given="${list:-all}"
# L2D-A4c fix1 (begin)
code_list_sha="$(l2d_a4c_sha1 "${KN_DIR}/${l2d_a4c_code_list_run}")"
# L2D-A4c fix1 (end)
want_request() {   # job id
  printf '%s\t%s\n' job "$1" label "${label}" table "${table}" table_sha256 "${table_sha}" method "${fc_method}" list "${list_given}" library "${lib}" code_list_sha256 "${code_list_sha}"
}
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted, the preparation job (code hash, static checks, task list) included" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch, the preparation job's included)" >&2; exit 1; }
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
command -v sbatch >/dev/null 2>&1 || { echo "refused: sbatch is not on the path" >&2; exit 1; }
if [[ -z "${prep_id}" ]]; then
  prep="${logd}/submissions/${stamp}__a4c_fc_prep_$$"
  mkdir "${prep}" || { echo "refused: ${prep} cannot be made" >&2; exit 1; }
  echo "- ${stamp} ${l2d_a4c_job_prefix}_fc_prep: 1 task (code hash, static checks, task list and array pieces of $(basename "${table}")), memory 4G, wall time limit 00:30:00, CPU hours at most 0.5; ${estimate}" >> log/L2D_hpc_estimates.md
# L2D-A4c fix1 (begin)
  # M1: sbatch cuts a value at a comma inside --export: the list (and every other value) goes through the environment
  export KN_PREP_TABLE="${table}" KN_PREP_LIST="${list}" KN_PREP_METHOD="${fc_method}" KN_PREP_DIR="${KN_DIR}/${prep}" KN_PREP_OWN="${own[*]}"
  prep_job=$(sbatch --parsable --qos="${l2d_a4c_qos}" --time="${l2d_a4c_prep_time}" --mem=4G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${l2d_a4c_job_prefix}_fc_prep" \
    --output="${KN_DIR}/${prep}/slurm.out" --error="${KN_DIR}/${prep}/slurm.err" \
    --export=ALL \
    "${KN_DIR}/hpc/l2d_a4c_fc_prep.sh") || { echo "refused: the preparation job could not be submitted" >&2; exit 1; }
# L2D-A4c fix1 (end)
  [[ "${prep_job}" =~ ^[0-9]+$ ]] || { echo "refused: the preparation job could not be submitted" >&2; exit 1; }
  want_request "${prep_job}" > "${prep}/request.tsv"
  printf '%s\t%s\tjob\tprep\t%s\tmem 4G\ttime 00:30:00\tlabel %s\n' "${prep_job}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "$(basename "${table}")" "${label}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"
  l2d_a4c_monitor_logged "${add_hours}" "${prep_job}" "${logd}/fc_jobs.tsv" "${slog}" "${label}" || exit 3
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
wrc=0; l2d_a4c_wait_job "${prep_job}" "${l2d_a4c_prep_wait_s}" || wrc=$?
if (( wrc != 0 )); then
  why="has not ended"; (( wrc != 2 )) || why="is not shown by the queue or by the accounting (it may not be registered yet)"
  go="bash hpc/l2d_a4c_fc_submit_Ver2.sh $(printf '%q' "${table}")"; skip=0
  for a in ${orig[@]+"${orig[@]}"}; do
    if [[ ${skip} == 1 ]]; then skip=0; continue; fi
    if [[ "${a}" == --prep-job || "${a}" == --prep-dir ]]; then skip=1; continue; fi
    go+=" $(printf '%q' "${a}")"
  done
  go+=" --prep-job ${prep_job} --prep-dir ${prep}"
  echo "not submitted: the preparation job ${prep_job} ${why} after ${l2d_a4c_prep_wait_s} s; no array was submitted; to go on: ${go}" | tee -a "${slog}"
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
n_tasks="$(l2d_a4c_expand "${list}" | sort -u | wc -l | tr -d ' ')"
n_asked="$(l2d_a4c_expand "${asked}" | sort -n -u | wc -l | tr -d ' ')"
[[ "${n_tasks}" == "${n_asked}" ]] || { echo "refused: ${n_tasks} task(s) came back, ${n_asked} were asked for" >&2; exit 1; }
l2d_a4c_pieces_ok "${pieces}" "${n_tasks}" || exit 1
l2d_a4c_pieces_are "${pieces}" "${asked}" || exit 1
# L2D-A4c fix1 (end)
cpu_est="$(awk -v n="${n_tasks}" -v s="${spt}" 'BEGIN { printf "%.1f", n * s / 3600 }')"
est_line="- ${stamp} ${l2d_a4c_job_prefix}_fc_${tag}: ${n_tasks} tasks (table $(basename "${table}"), method ${fc_method}), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est} (${spt} s per task assumed); ${estimate}"
{ echo "## estimate: ${est_line#- }"; echo "## pieces (offset, --array, tasks):"; echo "${pieces}"; } >> "${slog}"
echo "${est_line}" >> log/L2D_hpc_estimates.md
# the preparation is used up here, before the first array: a second submission from it is refused
mkdir "${prep}/submitted" 2>/dev/null || { echo "refused: the array of the preparation in ${prep} was already submitted (one preparation serves one array submission)" >&2; exit 1; }
name="${l2d_a4c_job_prefix}_fc_${tag}"
con=(); [[ -n "${constraint}" ]] && con=(--constraint="${constraint}")
# L2D-A4c fix1 (begin)
while IFS=$'\t' read -r offset alist n; do
  export KN_L2D_LABEL="${label}" KN_TABLE="${table}" KN_ARRAY_OFFSET="${offset}" KN_RUN2_METHOD="${fc_method}" KN_MEM_TIER="${mem}" KN_FINAL_MEMORY="${final}" KN_CODE_HASH="${code_hash}" KN_SUPERSEDE= KN_RUN2_LIBS="${lib}" KN_BIND_RO="${bind_ro}" KN_EXTRA_ALLOWED="${extra_allowed}" KN_PROTOCOL_SHA="${protocol_sha}"
  array=$(sbatch --parsable --qos="${l2d_a4c_qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" ${con[@]+"${con[@]}"} \
    --job-name="${name}" --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" \
    --export=ALL \
    "${KN_DIR}/hpc/l2d_a4c_fc_array_task_Ver2.sh")
  printf '%s\t%s\tarray\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tcpu_hours %s\tcode_hash %s\ttable_sha256 %s\tlabel %s\n' "${array}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${table}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${cpu_est}" "${code_hash}" "${table_sha}" "${label}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"
  l2d_a4c_monitor_logged "${add_hours}" "${array}" "${logd}/fc_jobs.tsv" "${slog}" "${label}" || exit 3
done <<< "${pieces}"
# L2D-A4c fix1 (end)
cat "${slog}"
