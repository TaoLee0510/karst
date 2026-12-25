#!/usr/bin/env bash
# L2D-A4n fix1: Ver2 of hpc/l2d_a4n_fit_submit.sh (which stays): the _Ver2 files of fix round 1 of step 3.1 part b are named; no other line is changed unless marked.   # L2D-A4n fix1
# L2D-A4n change (begin): new header; the original's header follows
# hpc/l2d_a4n_fit_submit_Ver2.sh -- one fit array of part b of step 3.1 (line L2d, Amendment 4; ten new base seeds), and the protocol hash file of the run.   # L2D-A4n fix1
# A MARKED COPY of hpc/l2d_a4c_submit_Ver2.sh (sha256 0e062d67ad5cff3440c4e01d5f9487f08c6abbe6e8aacca77039a85e48b6e2d3).
# Changed lines stand between `L2D-A4n change (begin)` and `(end)`; every other line is the original's.
# L2D-A4n change (end)
# hpc/l2d_a4c_submit.sh -- one fit array of stage 2 of amendment 4 (line L2d), and the fits' protocol hash file.
# Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 6.3, 8.4.
# Follows hpc/l2d_a4o_submit_Ver2.sh (sha256 2032aaab...); what every table is, where it reads and writes and which gate it needs are stage 2's. Full hashes: log/L2D_A4_2.1a.md.
# L2D-A4c fix1 (begin)
# Second version (fix round L2D_A4_2.1a_fix): the values of a task go through the environment (M1); the pieces are compared with the list asked for.
# L2D-A4n change (begin)
#   bash hpc/l2d_a4n_fit_submit_Ver2.sh protocol --label L --lib <dir>/lib_alfak_main_4ad82b0 --lib <dir>/lib_alfak_dev_f93b2d2   writes <label folder>/protocol_sha256_run.txt (once, after the tables job)   # L2D-A4n fix1
#   bash hpc/l2d_a4n_fit_submit_Ver2.sh TABLE --label L --array LIST --mem TIER [--lib PATH] [--time HH:MM:SS] [--constraint FEATURE] [--final] [--after JOBID] --estimate TEXT [--dry-run]   # L2D-A4n fix1
#   TABLE  results_hpc/l2d/<L>/tables/tasks_l2d_a4n_fit_<kind>_<member>.tsv    kind: first, modes, main (gate: fits), mainu4 (gates: fits and U4); member: forms, u1, alfak_dev, alfak_main
# forms and u1 run on lib_l2d_form3 (no --lib). alfak_main needs --lib lib_alfak_main_4ad82b0. alfak_dev takes the image's alfakR (or --lib lib_alfak_dev_f93b2d2); for both alfak the runner's library hash must be package E's.
# --time at most 12:00:00 (default). One row per task, qos xxlarge through sbatch (the settings), one add-hours monitor per array. A label is never overwritten. Job names kn2_l2d_a4n_fit_<kind>_<member>.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/l2d_a4n_run_gate_Ver2.sh"   # L2D-A4c fix1   # L2D-A4n fix1
usage="usage: l2d_a4n_fit_submit_Ver2.sh TABLE|protocol --label ${l2d_a4n_label_word} --array LIST --mem TIER [--lib PATH] [--time HH:MM:SS] [--constraint FEATURE] [--final] [--after JOBID] --estimate TEXT [--dry-run]"   # L2D-A4c fix1   # L2D-A4n fix1
table="${1:?${usage}}"; shift
label=""; array_list=""; mem=""; tl="${l2d_a4n_time_default}"; constraint=""; final=""; after=""; estimate=""; dry=0; libs=()
# L2D-A4n change (end)
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --array) array_list="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --lib) libs+=("${2:?}"); shift 2 ;;
    --constraint) constraint="${2:?}"; shift 2 ;; --final) final=1; shift ;; --supersede|--force) echo "refused: ${1} is not an option of this step (a label is never overwritten)" >&2; exit 1 ;; --after) after="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;;
    --dry-run) dry=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
# L2D-A4n change (begin)
l2d_a4n_label_ok "${label}" || { echo "refused: --label must be ${l2d_a4n_label_word} (${usage})" >&2; exit 1; }
# L2D-A4n change (end)
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
for l in ${libs[@]+"${libs[@]}"}; do
  [[ "${l}" == /* && -d "${l}/alfakR" ]] || { echo "refused: --lib ${l} is not an absolute path of a library folder that holds alfakR" >&2; exit 1; }
  case "$(basename "${l}")" in lib_alfak_dev_f93b2d2|lib_alfak_main_4ad82b0) ;; *) echo "refused: --lib ${l}: only lib_alfak_dev_f93b2d2 or lib_alfak_main_4ad82b0" >&2; exit 1 ;; esac
done
if [[ "${table}" != protocol ]]; then
  [[ -n "${array_list}" && -n "${mem}" ]] || { echo "refused: --array and --mem are required (${usage})" >&2; exit 1; }
  [[ "${array_list}" != *%* ]] || { echo "refused: a % throttle in --array (no throttle)" >&2; exit 1; }
  [[ "${array_list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --array must be a list of task numbers like 1-30,61-90" >&2; exit 1; }
  re_con='^[A-Za-z0-9_.|&-]*$'; [[ "${constraint}" =~ ${re_con} ]] || { echo "refused: --constraint holds a character outside [A-Za-z0-9_.|&-]" >&2; exit 1; }
  [[ -z "${after}" || "${after}" =~ ^[0-9]+$ ]] || { echo "refused: --after needs a job id" >&2; exit 1; }
# L2D-A4n change (begin)
  l2d_a4n_mem_ok "${mem}" || exit 1
  [[ -z "${final}" || "${mem}" == 1000G ]] || { echo "refused: --final only at the top tier 1000G" >&2; exit 1; }
  l2d_a4n_time_ok "${tl}" || exit 1
# L2D-A4n change (end)
fi
source "${here}/env.sh"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
root="results_hpc/l2d/${label}"; t="${root}/tables"
# L2D-A4n change (begin)
fit_tags="first_forms first_u1 first_alfak_dev first_alfak_main modes_forms main_forms main_u1 main_alfak_dev main_alfak_main mainu4_forms"; fc_tags="T N forms formsu4 alfak_dev alfak_main"
# ---- protocol: the run's hash file (fits, forecasts, jobs), made once per label after the tables job ----
if [[ "${table}" == protocol ]]; then
  l2d_a4nr_gate "${KN_DIR}" "${label}" || { echo "refused: the fits gate does not hold" >&2; exit 1; }
  files=()
  while read -r p; do files+=("${p}"); done < <(awk '{ sub(/^[0-9a-f]+  /, ""); print }' "${l2d_a4nr_code_list}")
  [[ ${#files[@]} -gt 0 ]] || { echo "refused: the code list ${l2d_a4nr_code_list} names no file" >&2; exit 1; }
  files+=("${l2d_a4nr_code_list}" lib_l2d_form3/karst/DESCRIPTION lib_l2d_form3/karst/R/karst.rdb lib_l2d_form3/karst/R/karst.rdx lib_l2d_form3/karst/libs/karst.so
          lib_l2d_cpl_code/BUILD.tsv lib_l2d_cpl_code/sim/sim_api.R lib_l2d_cpl_code/sim/landscape/kn_landscape.R lib_l2d_cpl_code/sim/landscape/landscape.R lib_l2d_cpl_rvsim/rvsim/sources.tsv "${l2d_a4nr_s6_gate}")
  for k in ${fit_tags}; do files+=("${t}/tasks_l2d_a4n_fit_${k}.tsv"); done
  for k in ${fc_tags}; do files+=("${t}/tasks_l2d_a4n_fc_${k}.tsv"); done
  for k in l2d_a4n_unusable.tsv l2d_a4n_modes_refused.tsv tasks_l2d_a4n_units_source.tsv tasks_l2d_a4n_manifest.tsv tasks_l2d_a4n_fc_manifest.tsv l2d_a4n_datasets.tsv l2d_a4n_populations.tsv; do files+=("${t}/${k}"); done   # L2D-A4n fix1
  have_main=0; have_dev=0
  for l in ${libs[@]+"${libs[@]}"}; do files+=("${l}/alfakR/DESCRIPTION" "${l}/alfakR/R/alfakR.rdb")
    case "$(basename "${l}")" in lib_alfak_main_4ad82b0) have_main=1 ;; lib_alfak_dev_f93b2d2) have_dev=1 ;; esac; done
  [[ ${have_main} == 1 && ${have_dev} == 1 ]] || { echo "refused: protocol needs two --lib, the absolute paths of lib_alfak_main_4ad82b0 and lib_alfak_dev_f93b2d2" >&2; exit 1; }
  l2d_a4n_protocol_make "${KN_DIR}" "${root}/${l2d_a4nr_protocol_name}" "${files[@]}" || exit 1
  echo "protocol file ${root}/${l2d_a4nr_protocol_name}: ${#files[@]} file(s), sha256 $(l2d_a4n_sha1 "${root}/${l2d_a4nr_protocol_name}")"
# L2D-A4n change (end)
  exit 0
fi
# ---- one fit array ----
# L2D-A4n change (begin)
case "${table}" in "${t}/tasks_l2d_a4n_fit_"*.tsv) ;; *) echo "refused: the table must be ${t}/tasks_l2d_a4n_fit_<kind>_<member>.tsv (relative to KN_DIR)" >&2; exit 1 ;; esac
tag="$(basename "${table}" .tsv)"; tag="${tag#tasks_l2d_a4n_fit_}"
l2d_a4nr_fit_spec "${tag}" || exit 1
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
want_lib=""
member="${fit_member}"; method="${fit_method}"; plugins="${fit_plugins}"
case "${member}" in
  forms|u1) lib="${KN_DIR}/lib_l2d_form3"
    [[ ${#libs[@]} -eq 0 ]] || { echo "refused: --lib is only for the alfak tables" >&2; exit 1; }
    [[ -d "${lib}/karst" ]] || { echo "refused: lib_l2d_form3 is not built" >&2; exit 1; } ;;
  alfak_dev) want_lib="${l2d_a4nr_libhash_alfak_dev}"; lib=""
    [[ ${#libs[@]} -le 1 ]] || { echo "refused: at most one --lib" >&2; exit 1; }
    if [[ ${#libs[@]} -eq 1 ]]; then [[ "$(basename "${libs[0]}")" == lib_alfak_dev_f93b2d2 ]] || { echo "refused: the library of alfak-dev is lib_alfak_dev_f93b2d2" >&2; exit 1; }; lib="${libs[0]}"; fi ;;
  alfak_main) want_lib="${l2d_a4nr_libhash_alfak_main}"
    [[ ${#libs[@]} -eq 1 && "$(basename "${libs[0]:-none}")" == lib_alfak_main_4ad82b0 ]] || { echo "refused: ${table} needs exactly one --lib, lib_alfak_main_4ad82b0" >&2; exit 1; }
    lib="${libs[0]}" ;;
# L2D-A4n change (end)
esac
bind_ro="${KN_BIND_RO:-}"; extra_allowed="${KN_EXTRA_ALLOWED:-}"
if [[ -n "${lib}" ]]; then case "$(cd "${lib}" && pwd -P)" in "$(pwd -P)"/*) ;; *) bind_ro="${bind_ro:+${bind_ro}:}${lib}"; extra_allowed="${extra_allowed:+${extra_allowed}:}${lib}" ;; esac; fi
export KN_BIND_RO="${bind_ro}" KN_EXTRA_ALLOWED="${extra_allowed}"
# L2D-A4n change (begin)
manifest="${t}/tasks_l2d_a4n_manifest.tsv"; [[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest}" >&2; exit 1; }
table_sha="$(l2d_a4n_sha1 "${table}")"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" && "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} is not the manifest's (${mf_sha:-none}; ${manifest})" >&2; exit 1; }
l2d_a4nr_gate "${KN_DIR}" "${label}" ${fit_u4} || { echo "refused: the gate (fits${fit_u4:+ and U4}) does not hold" >&2; exit 1; }
protocol="${root}/${l2d_a4nr_protocol_name}"
[[ -s "${protocol}" ]] || { echo "refused: ${protocol} is missing (bash hpc/l2d_a4n_fit_submit_Ver2.sh protocol)" >&2; exit 1; }   # L2D-A4c fix1   # L2D-A4n fix1
protocol_sha="$(l2d_a4n_sha1 "${protocol}")"
l2d_a4nr_job_protocol "${KN_DIR}" "${label}" "${protocol_sha}" "${table}" || exit 1
stamp="$(date +%Y%m%dT%H%M%S)"; logd="${l2d_a4n_logd}"; mkdir -p "${logd}/submissions" "${logd}/slurm"
slog="${logd}/submissions/${stamp}__a4n_fit_${tag}.txt"
{ echo "# l2d_a4n_fit_submit ${stamp}: table ${table}, label ${label}, method ${method}, library ${lib:-the image}, array ${array_list}, memory ${mem}, time ${tl}, constraint ${constraint:-none}"; echo "# table sha256 ${table_sha} = manifest ${manifest}"; } > "${slog}"
# L2D-A4n change (end)
# code hash (under the library of the table, as the tasks); for alfak the library line must be package E's
export APPTAINERENV_R_LIBS="${lib}" APPTAINERENV_KN_RUN2_KIND="fit" APPTAINERENV_KN_RUN2_METHOD="${method}"
errf="${logd}/submissions/${stamp}__stderr.tmp"
st_h=0; hash_out="$(kn_rscript R/kn_run2_code_hash.R fit "${method}" "${plugins}" 2> "${errf}")" || st_h=$?
{ echo "## code hash (R_LIBS=${lib}); stdout:"; echo "${hash_out}"; echo "## its stderr:"; cat "${errf}"; } >> "${slog}"
[[ ${st_h} -eq 0 ]] || { echo "refused: could not compute the code hash (exit ${st_h}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; }
code_hash="$(echo "${hash_out}" | head -1)"; [[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: the first line of the code hash output is not a sha256: ${code_hash}" >&2; rm -f "${errf}"; exit 1; }
bad_line="$(echo "${hash_out}" | tail -n +2 | grep -Ev '^((runner|method) [0-9a-f]{64}|library ([0-9a-f]{64}|none|[^ ]+)|code_file [^ ]+)$' | head -1 || true)"
[[ -z "${bad_line}" ]] || { echo "refused: an unexpected line in the code hash output: ${bad_line}" >&2; rm -f "${errf}"; exit 1; }
if [[ -n "${want_lib}" ]]; then
  got_lib="$(echo "${hash_out}" | awk '$1 == "library" { print $2; exit }')"
  echo "## library hash of ${method}: ${got_lib}; package E's: ${want_lib}" >> "${slog}"
  [[ "${got_lib}" == "${want_lib}" ]] || { echo "refused: the library hash of ${method} (${got_lib}) is not package E's (${want_lib}): no row runs" >&2; rm -f "${errf}"; exit 1; }
fi
# L2D-A4c fix1 (begin)
# L2D-A4n change (begin)
paths=()
while read -r p; do [[ "${p}" == R/tests/* ]] || paths+=("${p}"); done < <(awk '{ sub(/^[0-9a-f]+  /, ""); print }' "${l2d_a4nr_code_list}")   # test files are not run by a job
# L2D-A4c fix1 (end)
while read -r tg f; do if [[ "${tg}" == code_file ]]; then case " ${paths[*]} " in *" ${f} "*) ;; *) paths+=("${f}") ;; esac; fi; done <<< "${hash_out}"
l2d_a4n_static "${slog}" "${paths[@]}" || { rm -f "${errf}"; exit 1; }
# L2D-A4n change (end)
# the tasks against the table, and the pieces
st_p=0; pieces="$(kn_rscript R/kn_run2_arrays.R "${array_list}" "${table}" fit "${method}" 2> "${errf}")" || st_p=$?
{ echo "## array pieces: stderr of R/kn_run2_arrays.R:"; cat "${errf}"; } >> "${slog}"
[[ ${st_p} -eq 0 ]] || { echo "refused: the tasks do not fit the table or could not be cut (exit ${st_p}):" >&2; cat "${errf}" >&2; rm -f "${errf}"; exit 1; }
rm -f "${errf}"
# L2D-A4n change (begin)
n_tasks="$(l2d_a4n_expand "${array_list}" | sort -u | wc -l | tr -d ' ')"
l2d_a4n_pieces_ok "${pieces}" "${n_tasks}" || exit 1
l2d_a4n_pieces_are "${pieces}" "${array_list}" || exit 1   # L2D-A4c fix1
line="- ${stamp} ${l2d_a4n_job_prefix}_fit_${tag}: ${n_tasks} tasks (table $(basename "${table}"), ${array_list}), memory ${mem}, wall time limit ${tl}, CPU hours at most $(( n_tasks * $(l2d_a4n_secs "${tl}") / 3600 )) (tasks x time limit); ${estimate:-no estimate text given: write one before a real submission}"
# L2D-A4n change (end)
{ echo "## estimate: ${line#- }"; echo "## pieces (offset, --array, tasks):"; echo "${pieces}"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
command -v sbatch >/dev/null 2>&1 || { echo "refused: sbatch is not on the path" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
# L2D-A4n change (begin)
name="${l2d_a4n_job_prefix}_fit_${tag}"
# L2D-A4n change (end)
con=(); [[ -n "${constraint}" ]] && con=(--constraint="${constraint}")
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
# L2D-A4c fix1 (begin)
# M1: a value with a comma is cut by sbatch inside --export, so no value stands there: all go through the environment (--export=ALL)
while IFS=$'\t' read -r offset alist n; do
  export KN_TABLE="${table}" KN_ARRAY_OFFSET="${offset}" KN_MEM_TIER="${mem}" KN_FINAL_MEMORY="${final}" KN_CODE_HASH="${code_hash}" KN_SUPERSEDE= KN_L2D_LABEL="${label}" KN_L2D_LIB="${lib}" KN_PROTOCOL_SHA="${protocol_sha}" KN_BIND_RO="${bind_ro}" KN_EXTRA_ALLOWED="${extra_allowed}"
# L2D-A4n change (begin)
  array=$(sbatch --parsable --qos="${l2d_a4n_qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" ${con[@]+"${con[@]}"} ${dep[@]+"${dep[@]}"} \
    --job-name="${name}" --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" \
    --export=ALL \
    "${KN_DIR}/hpc/l2d_a4n_fit_array_task_Ver2.sh")   # L2D-A4n fix1
  printf '%s\t%s\tarray\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tconstraint %s\tcode_hash %s\ttable_sha256 %s\tlabel %s\n' "${array}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${table}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${constraint:-none}" "${code_hash}" "${table_sha}" "${label}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
  l2d_a4n_monitor_logged "${add_hours}" "${array}" "${logd}/jobs.tsv" "${slog}" "${label}" || exit 3
# L2D-A4n change (end)
# L2D-A4c fix1 (end)
done <<< "${pieces}"
cat "${slog}"
