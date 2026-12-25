#!/usr/bin/env bash
# L2D-A4o fix1: Ver2 of l2d_a4o_fc_submit.sh (sha256 58c4f35c46e9052430a2e474582dad95c4bda5b54be491844b73f269da26dbc5), step L2D_A4_1.2a_fix after the audit log/L2D_A4_1.3a.md; every change against it is marked `L2D-A4o fix1` (one line, or a block).
# L2D-A4o change (begin; replaces lines 2-30 of the original)
# l2d_a4o_fc_submit_Ver2.sh -- one forecast array of stage 1 of amendment 4 (line L2d), and the forecasts' protocol hash files.   # L2D-A4o fix1
# A MARKED COPY of hpc/l2d_s6_fc_submit_Ver5.sh (sha256 f3af7ffe0b6c1f48f758d263b5eee92a066b2795db62c421821bee0868565f07). Every change is marked `L2D-A4o change` (one line, or a block between
# `L2D-A4o change (begin ...)` and `L2D-A4o change (end)`); every other line is the original's. Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 6.3, 8.4. The STEP units of the original is not used (part b).
#   bash hpc/l2d_a4o_fc_submit_Ver2.sh protocol --fc-label L --lib PATH [--set fc|fc_rerun]     writes <label folder>/protocol_sha256_<set>.txt (once)   # L2D-A4o fix1
#   bash hpc/l2d_a4o_fc_submit_Ver2.sh forecast TABLE --fc-label L --mem TIER --lib PATH [--list LIST] [--time HH:MM:SS] [--sec-per-task S] [--constraint FEATURE] [--final] --estimate TEXT [--dry-run]   # L2D-A4o fix1
#   TABLE   results_hpc/l2d/<L>/tables/tasks_l2d_a4o_fc_probe.tsv       the probe (one row per form and cell)                       gate: code, fits
#                                      tasks_l2d_a4o_fc_first.tsv       the pilot rows (2,304); needs a probe table with every row passing   gate: code, fits
#                                      tasks_l2d_a4o_fc_rest.tsv        the other rows (16,000)                                    gate: code, fits, fc
#                                      tasks_l2d_a4o_fc_alfak_dev.tsv / _alfak_main.tsv   the missing alfak rows                   gate: code, fits
#                                      tasks_l2d_a4o_fc_rerun.tsv       one more run on the stored kind of node                    gate: code, fits
#   --constraint: the kind of node of the one-more-run array (node rule of amendment 2.10: the stored side's kind; its features joined by &, one kind per array).   # L2D-A4o fix1
#   --lib   must name lib_alfak_dev_f93b2d2, the pinned engine library. --time at most 04:00:00 (default). One row per task, qos xlarge through hpc/qos_xlarge_v2/sbatch, one add-hours monitor per array and preparation job.
# A label is never overwritten. Job names kn2_l2d_a4o_fc_<probe|first|rest|alfak_dev|alfak_main|rerun>; log log/L2d_a4/fc_jobs.tsv.
# L2D-A4o change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-A4o change (begin; replaces lines 33-76 of the original)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/l2d_a4o_gate_Ver2.sh"   # L2D-A4o fix1
kind_of_table() { case "$1" in tasks_l2d_a4o_fc_probe.tsv|tasks_l2d_a4o_fc_first.tsv|tasks_l2d_a4o_fc_alfak_dev.tsv|tasks_l2d_a4o_fc_alfak_main.tsv|tasks_l2d_a4o_fc_rerun.tsv) echo fits ;; tasks_l2d_a4o_fc_rest.tsv) echo fc ;; *) echo "refused: $1 is not a forecast table of this step" >&2; return 1 ;; esac; }
# The gate-only mode: the test runs only the gate and exits with its status, before hpc/env.sh is sourced. It can only make this script stop earlier; under Slurm it is refused.
if [[ -n "${KN_L2D_A4O_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_A4O_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_A4O_GATE_ONLY}" == 1 ]]; then
    go_label=""; for ((go_i = 1; go_i < $#; go_i++)); do [[ "${!go_i}" == "--fc-label" ]] && { go_j=$((go_i + 1)); go_label="${!go_j}"; }; done
    go_kind="$(kind_of_table "$(basename "${2:-none}")")" || exit 1
    l2d_a4o_gate "$(cd "${here}/.." && pwd)" "${go_label}" "${go_kind}"; exit $?
  fi
fi
# L2D-A4o change (end)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
# L2D-A4o change (begin; replaces lines 78-90 of the original)
usage="usage: l2d_a4o_fc_submit_Ver2.sh forecast TABLE --fc-label l2d_a4own_<date> --mem TIER --lib PATH [--list LIST] [--time HH:MM:SS] [--sec-per-task S] [--constraint FEATURE] [--final] --estimate TEXT [--dry-run] | protocol --fc-label L --lib PATH [--set fc|fc_rerun]"   # L2D-A4o fix1
step="${1:?${usage}}"; shift
table=""; if [[ "${step}" == forecast ]]; then table="${1:?${usage}}"; shift; fi
mem=""; list=""; tl="04:00:00"; spt=""; final=""; dry=0; label=""; estimate=""; libs=(); plugins="R/kn_l2d_a4o_fc_plugins.R"; pset="fc"
utag=""; constraint=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --fc-label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;;
    --sec-per-task) spt="${2:?}"; shift 2 ;; --final) final=1; shift ;; --lib) libs+=("${2:?}"); shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --set) pset="${2:?}"; shift 2 ;; --constraint) constraint="${2:?}"; shift 2 ;;
    --dry-run) dry=1; shift ;; --supersede|--force) echo "refused: ${1} (a label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
# L2D-A4o change (end)
# L2D-A4o change (begin; replaces lines 91-95 of the original)
re_con='^([A-Za-z0-9_.:-]+(&[A-Za-z0-9_.:-]+)*)?$'; [[ "${constraint}" =~ ${re_con} ]] || { echo "refused: --constraint must be features [A-Za-z0-9_.:-] joined by &" >&2; exit 1; }   # L2D-A4o fix1
[[ "${step}" == forecast || "${step}" == protocol ]] || { echo "refused: STEP must be forecast or protocol" >&2; exit 1; }
# ---- protocol: the hash files of the forecasts (one for the set fc, one for the one-more-run table), each made once after its tables ----
if [[ "${step}" == protocol ]]; then
  l2d_a4o_label_ok "${label}" || { echo "refused: --fc-label must be l2d_a4own_<date>" >&2; exit 1; }
  [[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
  [[ "${pset}" == fc || "${pset}" == fc_rerun ]] || { echo "refused: --set must be fc or fc_rerun" >&2; exit 1; }
  [[ ${#libs[@]} -eq 1 && "$(basename "${libs[0]:-none}")" == lib_alfak_dev_f93b2d2 && "${libs[0]:-}" == /* ]] || { echo "refused: protocol needs --lib, the absolute path of lib_alfak_dev_f93b2d2" >&2; exit 1; }
  cd "${KN_DIR}"
  root="results_hpc/l2d/${label}"; t="${root}/tables"
  l2d_a4o_gate "${KN_DIR}" "${label}" fits || { echo "refused: the gate (fits) does not hold" >&2; exit 1; }
  files=(R/kn_boot_guard.R R/kn_guard.R R/kn_split_guard.R R/kn_split_guard_check.R R/kn_run2_lib.R R/kn_run2_arrays.R R/kn_e4_task_list.R R/kn_run2_truth_lib.R R/kn_e2_lib.R R/kn_e2_plugins.R R/kn_e2_forecast.R
         R/kn_l2d_a4o_fc_lib.R R/kn_l1e_fc_lib.R R/kn_l2d_a4o_fc_plugins.R R/kn_l2d_a4o_fc_task.R R/kn_l2d_a4o_fc_make_tasks_Ver2.R R/kn_l2d_a4o_fc_checks_Ver2.R R/kn_l2d_a4o_tasks.R   # L2D-A4o fix1
         hpc/env.sh hpc/study_path.sh hpc/qos_xlarge_v2/sbatch hpc/l2d_a4o_gate_Ver2.sh hpc/l2d_a4o_fc_submit_Ver2.sh hpc/l2d_a4o_fc_array_task_Ver2.sh hpc/l2d_a4o_fc_prep.sh hpc/l2d_a4o_fc_job_Ver2.sh hpc/l2d_a4o_fc_job_submit_Ver2.sh scripts/kn_static_check.sh   # L2D-A4o fix1
         "${libs[0]}/alfakR/DESCRIPTION" "${libs[0]}/alfakR/R/alfakR.rdb"
         lib_l2d_form3/karst/DESCRIPTION lib_l2d_form3/karst/R/karst.rdb lib_l2d_form3/karst/R/karst.rdx lib_l2d_form3/karst/libs/karst.so)
  if [[ "${pset}" == fc ]]; then
    for k in probe first rest; do files+=("${t}/tasks_l2d_a4o_fc_${k}.tsv"); done
    for k in alfak_dev alfak_main; do [[ ! -f "${t}/tasks_l2d_a4o_fc_${k}.tsv" ]] || files+=("${t}/tasks_l2d_a4o_fc_${k}.tsv"); done
  else files+=("${t}/tasks_l2d_a4o_fc_first.tsv" "${t}/tasks_l2d_a4o_fc_rerun.tsv"); fi
  l2d_a4o_protocol_make "${KN_DIR}" "${root}/protocol_sha256_${pset}.txt" "${files[@]}" || exit 1
  echo "protocol file ${root}/protocol_sha256_${pset}.txt: ${#files[@]} file(s), sha256 $(l2d_a4o_sha1 "${root}/protocol_sha256_${pset}.txt")"
  exit 0
fi
# L2D-A4o change (end)
tiers=(4G 8G 16G 32G 64G 128G 256G 512G 1000G); idx_of() { local i; for i in "${!tiers[@]}"; do [[ "${tiers[$i]}" == "$1" ]] && { echo "$i"; return; }; done; echo -1; }
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
[[ -n "${mem}" && "$(idx_of "${mem}")" -ge 0 ]] || { echo "refused: --mem must be a tier (${tiers[*]})" >&2; exit 1; }
# L2D-A4o change (begin; replaces lines 99-100 of the original)
l2d_a4o_label_ok "${label}" || { echo "refused: --fc-label must be l2d_a4own_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
# L2D-A4o change (end)
[[ "${list}" != *%* ]] || { echo "refused: a % throttle in --list (no throttle)" >&2; exit 1; }
[[ -z "${list}" || "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --list must be a list of numbers" >&2; exit 1; }
[[ -z "${final}" || "${mem}" == 1000G ]] || { echo "refused: --final only at the top tier 1000G" >&2; exit 1; }
# L2D-A4o change (begin; replaces lines 104-107 of the original)
l2d_a4o_time_ok "${tl}" || exit 1
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]]
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} ))
# L2D-A4o change (end)
# L2D-A4o change (begin; replaces lines 108-115 of the original)
for l in ${libs[@]+"${libs[@]}"}; do [[ "${l}" != *lib_l2d* ]] || { echo "refused: --lib ${l}: a stage library (lib_l2d_*) is not on the library path of a forecast task" >&2; exit 1; }; done
# every forecast task uses the pinned engine library lib_alfak_dev_f93b2d2 and no other
[[ ${#libs[@]} -eq 1 && "$(basename "${libs[0]:-none}")" == lib_alfak_dev_f93b2d2 && "${libs[0]:-}" == /* ]] || { echo "refused: every forecast task uses the pinned engine library: exactly one --lib, the absolute path of lib_alfak_dev_f93b2d2" >&2; exit 1; }
# L2D-A4o change (end)
[[ "${table}" != /* && "${table}" != *..* ]] || { echo "refused: paths must be relative to KN_DIR" >&2; exit 1; }   # L2D-FC change
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-A4o change (begin; replaces lines 119-127 of the original)
fc_out="${KN_DIR}/results_hpc/l2d/${label}"
gate_kind="$(kind_of_table "$(basename "${table}")")" || exit 1
l2d_a4o_gate "${KN_DIR}" "${label}" "${gate_kind}" || { echo "refused: the gate (${gate_kind}) does not hold" >&2; exit 1; }
tag="$(basename "${table}" .tsv)"; tag="${tag#tasks_l2d_a4o_fc_}"
case "${tag}" in alfak_dev|alfak_main) method="alfak-${tag#alfak_}" ;; *) method=karst ;; esac
[[ -n "${spt}" ]] || case "${method}" in alfak-dev) spt=311 ;; alfak-main) spt=247 ;; *) spt=95 ;; esac
[[ "${spt}" =~ ^[0-9]+$ ]] || { echo "refused: --sec-per-task must be a number" >&2; exit 1; }
# the first array of the forms waits for the probe: every row of the probe table passes
if [[ "${tag}" == first || "${tag}" == rest ]]; then
  probe="${fc_out}/tables/l2d_a4o_fc_probe.tsv"
  [[ -s "${probe}" ]] && awk -F'\t' 'NR == 1 { for (i = 1; i <= NF; i++) if ($i == "pass") c = i; if (!c) exit 1; next } { n++; if ($c != "TRUE") bad = 1 } END { if (n != 140 || bad) exit 1 }' "${probe}" || { echo "refused: ${probe} is missing, does not have 140 rows or has a row that does not pass: the probe comes before the array" >&2; exit 1; }   # L2D-A4o fix1
fi
# L2D-A4o change (end)
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
[[ "$(cd "$(dirname "${table}")" && pwd -P)" == "$(readlink -f "${fc_out}/tables")" ]] || { echo "refused: the table is not in ${fc_out}/tables" >&2; exit 1; }
# L2D-A4o change (begin; replaces lines 130-130 of the original)
manifest="$(dirname "${table}")/tasks_l2d_a4o_fc_manifest.tsv"
# L2D-A4o change (end)
[[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest} for the table" >&2; exit 1; }
[[ "$(awk -F'\t' '$1 == "provisional" { print $2 }' "${manifest}" | head -1)" == no ]] || { echo "refused: the table is PROVISIONAL (made without the presence table of --check-only)" >&2; exit 1; }
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" ]] || { echo "refused: the table $(basename "${table}") is not an output of ${manifest}" >&2; exit 1; }
[[ "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} differs from the manifest's ${mf_sha} (${manifest})" >&2; exit 1; }
# L2D-A4o change (begin; replaces lines 137-138 of the original)
protocol="${fc_out}/protocol_sha256_$([[ "${tag}" == rerun ]] && echo fc_rerun || echo fc).txt"
[[ -s "${protocol}" ]] || { echo "refused: ${protocol} is missing (hpc/l2d_a4o_fc_submit_Ver2.sh protocol)" >&2; exit 1; }   # L2D-A4o fix1
protocol_sha="$(l2d_a4o_sha1 "${protocol}")"
l2d_a4o_protocol_check "${KN_DIR}" "${protocol}" "${protocol_sha}" || exit 1
grep -qF -- "  ${table}" "${protocol}" || { echo "refused: the protocol file does not name ${table}" >&2; exit 1; }
# L2D-A4o change (end)
# L2D-A4o change (begin; replaces lines 139-139 of the original)
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_a4"; mkdir -p "${logd}/submissions" "${logd}/slurm" "${fc_out}"
# L2D-A4o change (end)
slog="${logd}/submissions/${stamp}__fc_${step}.txt"   # L2D-FC change
{ echo "# l2d_fc_submit ${stamp}: step ${step}, table ${table}, label ${label}, memory ${mem}, time ${tl}, constraint ${constraint:-none}, list ${list:-all}, plugins ${plugins}, libraries ${libs[*]:-none}, units tag ${utag:-none}"   # L2D-FC change   # L2D-FC fix S-4c   # L2D-A4o change
  echo "# table sha256 ${table_sha} = manifest ${manifest}"; } > "${slog}"
lib_path="$(IFS=:; echo "${libs[*]:-}")"; bind_ro="${KN_BIND_RO:-}"; extra_allowed="${KN_EXTRA_ALLOWED:-}"
for l in ${libs[@]+"${libs[@]}"}; do
  [[ -d "${l}" ]] || { echo "refused: --lib ${l} is not a folder" >&2; exit 1; }
  case "$(cd "${l}" && pwd -P)" in "$(pwd -P)"/*) ;; *) bind_ro="${bind_ro:+${bind_ro}:}${l}"; extra_allowed="${extra_allowed:+${extra_allowed}:}${l}" ;; esac
done
# L2D-A4o change (begin; replaces lines 148-149 of the original)
export KN_BIND_RO="${bind_ro}" KN_EXTRA_ALLOWED="${extra_allowed}" APPTAINERENV_R_LIBS="${lib_path}" APPTAINERENV_KN_RUN2_KIND=forecast APPTAINERENV_KN_RUN2_METHOD="${method}" \
       APPTAINERENV_KN_L2D_A4O_FC="${fc_out}" APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"   # the label folder is written, package E's run2 is read only
# L2D-A4o change (end)
# ---- the R helpers (code hash, split-guard check, task list, array pieces) run in ONE compute-node job; the login node runs none (HPC rule of 2026-12-13, audit R1) ----
# L2D-A4o change (begin; replaces lines 151-154 of the original)
own=(R/kn_l2d_a4o_fc_lib.R R/kn_l2d_a4o_fc_plugins.R R/kn_l2d_a4o_fc_task.R R/kn_l2d_a4o_fc_make_tasks_Ver2.R R/kn_l2d_a4o_fc_checks_Ver2.R R/kn_l2d_a4o_tasks.R R/kn_l1e_fc_lib.R R/kn_e4_task_list.R   # L2D-A4o fix1
     R/kn_run2_lib.R R/kn_run2_arrays.R hpc/l2d_a4o_gate_Ver2.sh hpc/l2d_a4o_fc_submit_Ver2.sh hpc/l2d_a4o_fc_prep.sh hpc/l2d_a4o_fc_array_task_Ver2.sh hpc/l2d_a4o_fc_job_submit_Ver2.sh hpc/l2d_a4o_fc_job_Ver2.sh)   # L2D-A4o fix1
# L2D-A4o change (end)
[[ "${step}" == forecast && ! -f "${plugins}" ]] && { echo "refused: the plug-in file is missing: ${plugins}" >&2; exit 1; }
prep_rel="${logd}/submissions/${stamp}__fc_prep"; prep="${KN_DIR}/${prep_rel}"; mkdir -p "${prep}"   # L2D-FC change: the prepare folder is under log/L2d_s6/submissions   # L2D-S6 change
# L2D-FC fix1 (begin; finding 9): the preparation job is an sbatch like the others. A dry run submits nothing, and a real submission writes an estimate line for it into log/L2D_hpc_estimates.md before the sbatch
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted, the preparation job (code hash, static checks, task list) included" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch, the preparation job's included)" >&2; exit 1; }
# L2D-A4o change (begin; replaces lines 160-160 of the original)
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }   # before the estimate line is written
wrap="${KN_DIR}/hpc/qos_xlarge_v2/sbatch"; [[ -x "${wrap}" ]] || { echo "refused: the sbatch wrapper ${wrap} is missing" >&2; exit 1; }
# L2D-A4o change (end)
# L2D-A4o change (begin; replaces lines 161-161 of the original)
echo "- ${stamp} kn2_l2d_a4o_fc_prep: 1 task (code hash, static checks, task list and array pieces of $(basename "${table}")), memory 4G, wall time limit 00:30:00, CPU hours at most 0.5; ${estimate}" >> log/L2D_hpc_estimates.md
# L2D-A4o change (end)
# L2D-FC fix1 (end)
# L2D-FC change (begin; Tao 2026-12-18: every Slurm job gets an add-hours monitor, the preparation job included)
# The preparation job is submitted without --wait, so that its id is known; its add-hours monitor (qos small, 3 days) is started at once and the script then waits for the job and reads its exit code from sacct.
st_w=0
# L2D-S6 change (begin; the preparation job of stage 6: its name and script)
# L2D-A4o change (begin; replaces lines 167-170 of the original)
prep_job=$("${wrap}" --parsable --qos=xlarge --time=00:30:00 --mem=4G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name=kn2_l2d_a4o_fc_prep \
  --output="${prep}/slurm.out" --error="${prep}/slurm.err" \
  --export=ALL,KN_PREP_STEP="${step}",KN_PREP_TABLE="${table}",KN_PREP_LIST="${list}",KN_PREP_METHOD="${method}",KN_PREP_PLUGINS="${plugins}",KN_PREP_DIR="${prep}",KN_PREP_OWN="${own[*]}",KN_PREP_CHECK="" \
  "${KN_DIR}/hpc/l2d_a4o_fc_prep.sh") || st_w=$?
# L2D-A4o change (end)
# L2D-S6 change (end)
[[ ${st_w} -eq 0 && "${prep_job}" =~ ^[0-9]+$ ]] || { echo "refused: the preparation job could not be submitted" >&2; exit 1; }
echo "${prep_job}" >> "${slog}"
printf '%s\t%s\tjob\tprep\t%s\tmem 4G\ttime 00:30:00\tlabel %s\n' "${prep_job}" "$(date --iso-8601=seconds)" "$(basename "${table}")" "${label}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC fix1 (finding 9): a `job` line, so that its sacct line is not missed
# L2D-A4o change (begin; replaces lines 175-175 of the original)
if ! prep_mon=$(l2d_a4o_monitor "${wrap}" "${add_hours}" "${prep_job}") || [[ -z "${prep_mon}" ]]; then
# L2D-A4o change (end)
  echo "!!!! WARNING: the add-hours monitor of the preparation job ${prep_job} was NOT submitted; nothing else is submitted. Submit it by hand if the job is still queued:" >&2
# L2D-A4o change (begin; replaces lines 177-177 of the original)
  echo "  ${wrap} --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${prep_job} 3" >&2
# L2D-A4o change (end)
  exit 3
fi
printf '%s\t%s\tmonitor\tof preparation job %s\ttime 3-00:00:00\n' "${prep_mon}" "$(date --iso-8601=seconds)" "${prep_job}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"
until [[ -z "$(squeue -h -j "${prep_job}" 2>/dev/null)" ]]; do sleep 15; done
# L2D-FC fix1 (begin; finding 9): a failing sacct no longer ends the script silently (set -e with a pipe); the refusal says what to do
st_s=""
for try in 1 2 3 4 5 6; do st_s="$(sacct -j "${prep_job}" -n -X -P --format=ExitCode 2>/dev/null | head -1 || true)"; [[ -n "${st_s}" ]] && break; sleep 10; done
[[ -n "${st_s}" ]] || { echo "refused: sacct gave no exit code for the preparation job ${prep_job} after six tries; read it by hand (sacct -j ${prep_job}) and submit again" >&2; exit 1; }
[[ "${st_s}" == "0:0" ]] || { echo "refused: the preparation job ${prep_job} ended with exit code ${st_s}; see ${prep}/slurm.err" >&2; exit 1; }
# L2D-FC fix1 (end)
# L2D-FC change (end)
[[ ${st_w} -eq 0 && -f "${prep}/prep.done" ]] || { echo "refused: the preparation job failed (exit ${st_w}); see ${prep}/slurm.err" >&2; exit 1; }
rd() { cat "${prep}/$1" 2>/dev/null || true; }
st_h="$(rd hash.exit)"; hash_out="$(rd hash.out)"
{ echo "## code hash; stdout:"; echo "${hash_out}"; echo "## its stderr:"; rd hash.err; } >> "${slog}"
if [[ "${st_h}" != 0 ]]; then echo "refused: could not compute the code hash (exit ${st_h}):" >&2; rd hash.err >&2; exit 1; fi
code_hash="$(echo "${hash_out}" | head -1)"
[[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: the first line of the code hash output is not a sha256" >&2; exit 1; }
if [[ "${step}" == units ]]; then
  [[ "$(echo "${hash_out}" | wc -l | tr -d ' ')" == 1 ]] || { echo "refused: the code hash output has more than one line" >&2; exit 1; }
else
  bad_line="$(echo "${hash_out}" | tail -n +2 | grep -Ev '^((runner|method) [0-9a-f]{64}|library ([0-9a-f]{64}|none|[^ ]+)|code_file [^ ]+)$' | head -1 || true)"
  [[ -z "${bad_line}" ]] || { echo "refused: an unexpected line in the code hash output: ${bad_line}" >&2; exit 1; }
fi
# ---- rule 8: both static checks (their output is read from the job) ----
st1="$(rd static.exit)"; st2="$(rd guard.exit)"; expected="$(rd guard.expected)"; out2="$(rd guard.out)"
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh:"; rd static.out; echo "exit ${st1}"; echo "## split-guard check R/kn_split_guard_check.R:"; echo "${out2}"; echo "exit ${st2}"; echo "## split-guard check scanned ${scanned:-?} R file(s); ${expected} must be scanned"; } >> "${slog}"
if [[ "${st1}" != 0 || "${st2}" != 0 ]]; then echo "refused: a static check did not exit 0 (kn_static_check ${st1}, kn_split_guard_check ${st2}); see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
if [[ "${scanned:-0}" -eq 0 || "${scanned:-0}" -lt "${expected:-1}" ]]; then echo "refused: the split-guard check scanned ${scanned:-0} R file(s), fewer than the ${expected} named; see ${slog}" >&2; exit 1; fi
# ---- the list and the pieces ----
[[ "$(rd list.exit)" == 0 ]] || { echo "refused: the task list of the table could not be read:" >&2; rd list.err >&2; exit 1; }
list="$(sed -n 's/^all //p' "${prep}/list.out")"
{ echo "## tasks of the table (through the split guard):"; rd list.out; echo "## array pieces: stderr of R/kn_run2_arrays.R:"; rd pieces.err; } >> "${slog}"
[[ "$(rd pieces.exit)" == 0 ]] || { echo "refused: the list does not fit the table or could not be cut:" >&2; rd pieces.err >&2; exit 1; }
pieces="$(rd pieces.out)"
[[ "${list}" =~ ^[0-9][0-9,-]*$ && -n "${pieces}" ]] || { echo "refused: no list or no array piece" >&2; exit 1; }
n_tasks="$(expand_list "${list}" | sort -u | wc -l | tr -d ' ')"
sum_n=0
while IFS= read -r line; do
  [[ "${line}" =~ ^([0-9]+)$'\t'([0-9][0-9,-]*)$'\t'([0-9]+)$ ]] || { echo "refused: a piece line is not <offset> TAB <list> TAB <count>: ${line}" >&2; exit 1; }
  pl="${BASH_REMATCH[2]}"; pn="${BASH_REMATCH[3]}"
  (( ${#pl} <= 4000 )) || { echo "refused: a piece's --array list is longer than 4,000 characters" >&2; exit 1; }
  [[ "$(expand_list "${pl}" | wc -l | tr -d ' ')" == "${pn}" ]] || { echo "refused: a piece's count does not match its list: ${line}" >&2; exit 1; }
  (( $(expand_list "${pl}" | sort -n | tail -1) <= 99999 )) || { echo "refused: a piece has an index above 99,999: ${line}" >&2; exit 1; }
  sum_n=$(( sum_n + pn ))
done <<< "${pieces}"
(( sum_n == n_tasks )) || { echo "refused: the pieces hold ${sum_n} tasks, not ${n_tasks}" >&2; exit 1; }
cpu_est="$(awk -v n="${n_tasks}" -v s="${spt}" 'BEGIN { printf "%.1f", n * s / 3600 }')"
# L2D-A4o change (begin; replaces lines 227-227 of the original)
est_line="- ${stamp} kn2_l2d_a4o_fc_${tag}: ${n_tasks} tasks (table $(basename "${table}"), method ${method}), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est} (${spt} s per task assumed); ${estimate:-no estimate text given: write one before a real submission}"
# L2D-A4o change (end)
{ echo "## estimate: tasks ${n_tasks} (step ${step}), memory ${mem}, time ${tl}, cpu_hours ${cpu_est} (${spt} s per task assumed)"
  echo "## pieces (offset, --array, tasks):"; echo "${pieces}"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }   # L2D-FC change
echo "${est_line}" >> log/L2D_hpc_estimates.md   # L2D-FC change
# L2D-A4o change (begin; replaces lines 233-233 of the original)
name="kn2_l2d_a4o_fc_${tag}"
# L2D-A4o change (end)
con=(); [[ -n "${constraint}" ]] && con=(--constraint="${constraint}")   # L2D-A4o change
while IFS=$'\t' read -r offset alist n; do
# L2D-FC change (begin; the sbatch call: stage-4 task script and log folder; KN_SUPERSEDE and KN_L2D_S4_GATE_ONLY exported empty)
# L2D-S6 change (begin; the sbatch call of stage 6: the stage-6 root, the gate-only switch exported empty, the array task script)
# L2D-A4o change (begin; replaces lines 237-240 of the original)
  array=$("${wrap}" --parsable --qos=xlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" ${con[@]+"${con[@]}"} \
    --job-name="${name}" --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" \
    --export=ALL,KN_L2D_FC_STEP="${step}",KN_L2D_A4O_FC="${fc_out}",KN_L2D_LABEL="${label}",KN_TABLE="${table}",KN_ARRAY_OFFSET="${offset}",KN_RUN2_KIND=forecast,KN_RUN2_METHOD="${method}",KN_RUN2_PLUGINS="${plugins}",KN_MEM_TIER="${mem}",KN_FINAL_MEMORY="${final}",KN_CODE_HASH="${code_hash}",KN_SUPERSEDE=,KN_L2D_A4O_GATE_ONLY=,KN_RUN2_LIBS="${lib_path}",KN_BIND_RO="${bind_ro}",KN_EXTRA_ALLOWED="${extra_allowed}",KN_PROTOCOL_SHA="${protocol_sha}" \
    "${KN_DIR}/hpc/l2d_a4o_fc_array_task_Ver2.sh")   # L2D-A4o fix1
# L2D-A4o change (end)
# L2D-S6 change (end)
# L2D-FC change (end)
  now_s="$(date --iso-8601=seconds)"
  printf '%s\t%s\tarray\t%s\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tcpu_hours %s\tcode_hash %s\ttable_sha256 %s\tlabel %s\n' "${array}" "${now_s}" "${table}" "${step}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${cpu_est}" "${code_hash}" "${table_sha}" "${label}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC change
# L2D-A4o change (begin; replaces lines 245-245 of the original)
  if ! monitor=$(l2d_a4o_monitor "${wrap}" "${add_hours}" "${array}") || [[ -z "${monitor}" ]]; then
# L2D-A4o change (end)
    printf 'NONE\t%s\tmonitor FAILED\t%s\tof %s\n' "${now_s}" "${table}" "${array}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC change
    echo "!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted. Submit it by hand:" >&2
# L2D-A4o change (begin; replaces lines 248-248 of the original)
    echo "  ${wrap} --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${array} 3" >&2
# L2D-A4o change (end)
    exit 3
  fi
  printf '%s\t%s\tmonitor\t%s\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${table}" "${array}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC change
done <<< "${pieces}"
cat "${slog}"
