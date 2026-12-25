#!/usr/bin/env bash
# L2D-A4n fix2: hpc/l2d_a4n_job_submit_Ver3.sh is a new version of hpc/l2d_a4n_job_submit_Ver2.sh (sha256 1dd2d75cd2ff3983cbbd6a1a57ac0ada495c844a0d21b784c934695af8c3b312), which is unchanged. Changed and new lines carry `L2D-A4n fix2`.
# L2D-A4n fix2: refuses when design/tables/t0_candidates.tsv exists; the _Ver3 gate and job; R/kn_l2d_a4n_t0_source.R in the static checks.
# L2D-A4n fix1: hpc/l2d_a4n_job_submit_Ver2.sh is a new version of hpc/l2d_a4n_job_submit.sh (sha256 a4f0c106ee45c6b798b9d121a9feeff2c0ba1a30ddbcfe63b5c802e9863d91bd), which is unchanged. Changed and new lines carry `L2D-A4n fix1`.
# L2D-A4n fix1: a repeated complete job is accepted and countgate reads the newest attempt (M1); the _Ver2 gate, job and R scripts.
# hpc/l2d_a4n_job_submit.sh -- L2D-A4n change: marked copy of hpc/l2d_cpl_job_submit_Ver3.sh (sha256 af11798cb12fc5931334f1e6b1ecf2d4e9be9dab7cfde8140a052078b304ea99), step L2D_A4_3.1a. The original is unchanged. Every changed line is marked `L2D-A4n change`.
# hpc/l2d_a4n_job_submit.sh -- one single job of stage 3, part a, of Amendment 4 (line L2d, step L2D_A4_3.1a). It only submits; the work runs on a compute node (hpc/l2d_a4n_job.sh).   # L2D-A4n change
# Run on the HPC login node through a login shell:   # L2D-A4n change
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_a4n_job_submit_Ver3.sh KIND --label l2d_a4new_<yyyymmdd> --estimate TEXT [--mem TIER] [--time HH:MM:SS] [--after JOBID] [--dry-run]"'   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
#   KIND   seeds      the seed check of the block alone, into results_hpc/l2d/<label>/seed_check/ (no gate, no protocol file)   # L2D-A4n change
#          tables     the old-landscape check, the seed check, the truth-only selection, the landscape records, the tables and the manifest into results_hpc/l2d/<label>/tables/; then the data protocol file of the label   # L2D-A4n change
#          qualsum    the landscape gates over the results of the qual array: verdict file log/L2d_a4/gate_qual_<label>.txt (line 1 PASS or FAIL)   # L2D-A4n change
#          complete   the rows of the three tables against the files: results_hpc/l2d/<label>/checks/attempt_NNN/ (may be repeated; before part b's link step)   # L2D-A4n change   # L2D-A4n fix1
#          countgate  the count gate: results_hpc/l2d/<label>/count_gate/ (needs the NEWEST completeness attempt to be PASS)   # L2D-A4n change   # L2D-A4n fix1
# Every KIND but seeds needs the gate file of the main session (not for --dry-run). A label is never overwritten. Logs: log/L2d_a4/. Needs stage C's three lib_l2d_cpl_* folders (read only).   # L2D-A4n change
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
source "${here}/l2d_a4n_gate_Ver3.sh"   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
usage="usage: l2d_a4n_job_submit_Ver3.sh seeds|tables|qualsum|complete|countgate --label ${l2d_a4n_label_word} --estimate TEXT [--mem TIER] [--time HH:MM:SS] [--after JOBID] [--dry-run]"   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
kind="${1:?${usage}}"; shift
label=""; mem="16G"; tl="03:00:00"; estimate=""; dry=0; after=""   # L2D-A4n change
while [[ $# -gt 0 ]]; do   # L2D-A4n change
  case "$1" in   # L2D-A4n change
    --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;   # L2D-A4n change
    --after) after="${2:?}"; shift 2 ;;   # L2D-A4n change
    --supersede|--force) echo "refused: ${1} is not an option of this stage (a label is never overwritten)" >&2; exit 1 ;;   # L2D-A4n change
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label of this stage is never overwritten)" >&2; exit 1; }   # L2D-A4n change
case "${kind}" in seeds|tables|qualsum|complete|countgate) name="${l2d_a4n_job_prefix}_${kind}" ;; *) echo "refused: KIND ${kind} (${usage})" >&2; exit 1 ;; esac   # L2D-A4n change
l2d_a4n_label_ok "${label}" || { echo "refused: --label must be ${l2d_a4n_label_word} (${usage})" >&2; exit 1; }   # L2D-A4n change
# removed: the checks of the block, stage and card options (none of them is an option here)   # L2D-A4n change
[[ -z "${after}" || "${after}" =~ ^[0-9]+$ ]] || { echo "refused: --after needs a job id" >&2; exit 1; }
l2d_a4n_mem_ok "${mem}" || exit 1   # L2D-A4n change
l2d_a4n_time_ok "${tl}" || exit 1   # L2D-A4n change
secs="$(l2d_a4n_secs "${tl}")"   # L2D-A4n change
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
l2d_a4n_absent_ok "${KN_DIR}" || exit 1   # design/tables/t0_candidates.tsv must be ABSENT in this stage (brief L2D_A4_3.1a_fix2)   # L2D-A4n fix2
for d in "${l2d_a4n_libs[@]}"; do [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing (stage C's libraries, read only)" >&2; exit 1; }; done   # L2D-A4n change
logd="${l2d_a4n_logd}"; rd="results_hpc/l2d/${label}"   # L2D-A4n change
case "${kind}" in   # L2D-A4n change
  seeds)   [[ ! -e "${rd}/seed_check" && ! -e "${rd}/tables" ]] || { echo "refused: ${rd}/seed_check or ${rd}/tables exists (a label is never overwritten)" >&2; exit 1; } ;;   # L2D-A4n change
  tables)  [[ ! -e "${rd}/tables" && ! -e "${rd}/${l2d_a4n_protocol_name}" ]] || { echo "refused: ${rd}/tables or its protocol file exists (a label is never overwritten)" >&2; exit 1; } ;;   # L2D-A4n change
  qualsum) [[ -f "${rd}/tables/l2d_a4n_landscapes.tsv" && -d "${rd}/qual" ]] || { echo "refused: ${rd}/tables/l2d_a4n_landscapes.tsv or ${rd}/qual is missing (run the tables job and the qual array first)" >&2; exit 1; }   # L2D-A4n change
           [[ ! -e "${rd}/qual_summary" && ! -e "${logd}/gate_qual_${label}.txt" ]] || { echo "refused: the summary or its verdict file exists (a label is never overwritten)" >&2; exit 1; } ;;   # L2D-A4n change
  complete) [[ -f "${rd}/tables/l2d_a4n_datasets.tsv" && -d "${rd}/populations" && -d "${rd}/datasets" && -d "${rd}/truths" ]] || { echo "refused: ${rd}: the data set table, populations/, datasets/ or truths/ is missing" >&2; exit 1; } ;;   # L2D-A4n change   # L2D-A4n fix1
  countgate) [[ -n "${after}" ]] || l2d_a4n_completeness_pass "${rd}" || exit 1   # L2D-A4n change   # L2D-A4n fix1
           [[ ! -e "${rd}/count_gate" ]] || { echo "refused: ${rd}/count_gate exists (a label is never overwritten)" >&2; exit 1; } ;;   # L2D-A4n change
esac   # L2D-A4n change
# the gate (not for the seed check and not for --dry-run) and the data protocol of the label   # L2D-A4n change
[[ "${kind}" == seeds || ${dry} == 1 ]] || l2d_a4n_gate "${KN_DIR}" "${label}" || exit 1   # L2D-A4n change
proto="${rd}/${l2d_a4n_protocol_name}"; proto_sha=""   # L2D-A4n change
if [[ "${kind}" != seeds && "${kind}" != tables ]]; then   # L2D-A4n change
  if [[ -f "${proto}" ]]; then proto_sha="$(l2d_a4n_sha1 "${proto}")"; l2d_a4n_job_protocol "${KN_DIR}" "${label}" "${proto_sha}" "${rd}/tables/l2d_a4n_datasets.tsv" || exit 1   # L2D-A4n change
  else [[ ${dry} == 1 ]] || { echo "refused: the data protocol ${proto} is missing (the tables job makes it)" >&2; exit 1; }; fi   # L2D-A4n change
fi   # L2D-A4n change
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p "${logd}/submissions" "${logd}/slurm"
slog="${logd}/submissions/${stamp}__${kind}.txt"
echo "# l2d_a4n_job_submit ${stamp}: kind ${kind}, label ${label}, memory ${mem}, time ${tl}, tasks 1, protocol sha256 ${proto_sha:-none}" > "${slog}"   # L2D-A4n change
own=(R/kn_l2d_a4n_settings.R R/kn_l2d_a4n_task_common.R R/kn_l2d_a4n_tables.R R/kn_l2d_a4n_settings_Ver2.R R/kn_l2d_a4n_qualify_Ver2.R R/kn_l2d_a4n_complete_Ver2.R R/kn_l2d_a4n_count_gate_Ver2.R R/kn_l2d_cpl_landscape.R R/kn_l2d_a4n_t0_source.R   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
     hpc/l2d_a4n_settings.sh hpc/l2d_a4n_settings_Ver2.sh hpc/l2d_a4n_settings_Ver3.sh hpc/l2d_a4n_gate_Ver3.sh hpc/l2d_a4n_job_submit_Ver3.sh hpc/l2d_a4n_job_Ver3.sh)   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
l2d_a4n_static "${slog}" "${own[@]}" || { cat "${slog}" >&2; exit 1; }   # L2D-A4n change
cpu_est="at most $(( secs / 3600 )) (tasks x time limit)"
line="- ${stamp} ${name}: 1 task(s), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"
{ echo "## estimate: ${line#- }"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
export KN_A4N_JOB="${kind}" KN_L2D_LABEL="${label}" KN_A4N_PROTOCOL_SHA="${proto_sha}" KN_SUPERSEDE=""   # values travel in the environment (--export=ALL), never in --export; KN_SUPERSEDE reaches no task   # L2D-A4n change
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
job=$(sbatch --parsable --qos="${l2d_a4n_qos}" --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" ${dep[@]+"${dep[@]}"} --job-name="${name}" --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_a4n_job_Ver3.sh")   # L2D-A4n change   # L2D-A4n fix1   # L2D-A4n fix2
now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime %s\n' "${job}" "${now_s}" "${kind}" "${label}" "${mem}" "${tl}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
l2d_a4n_monitor_logged "${add_hours}" "${job}" "${logd}/jobs.tsv" "${slog}" "${kind}" || exit 3   # L2D-A4n change
cat "${slog}"
