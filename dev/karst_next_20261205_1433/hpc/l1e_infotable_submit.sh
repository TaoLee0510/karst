#!/usr/bin/env bash
# l1e_infotable_submit.sh -- submit the compute-node job of the toy's information table (design/D1e_FORM_P4_table.md r1; PLAN_OL1e step 2.3).
# It only submits: the R work runs on a compute node (hpc/l1e_infotable_job.sh), never on a login node. Built like hpc/l1e_job_submit_Ver3.sh.
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l1e_infotable_submit.sh [--mem TIER] [--dry-run] -- --stage1-label L --label NAME"'
#     --stage1-label  the stage-1 label folder <KN_OUT>/run2/l1e/L (it must hold iso, chr and ctx with l1e_datasets.tsv and l1e_edges.tsv.gz)
#     --label         output folder <KN_OUT>/run2/l1e_toy/NAME (must not exist; never overwritten)
#     --mem           memory tier (default 16G); an OUT_OF_MEMORY job is resubmitted by hand at the next tier (4G .. 1000G, hpc/env.sh)
#     --dry-run       the checks and the estimate only; nothing is submitted
# Before the job: the stage-1 files exist (names only, nothing is read), the label folder does not, both static checks on the job's files (both
# exit 0, every R file scanned that the checker does not skip by exact name). ONE job (qos xxlarge, 12:00:00, one CPU) and one add-hours monitor
# (qos small, 3 days). Slurm output: KN_DIR/log/l1e_infotable/. Submission log: log/l1e_infotable_submissions/<time>.txt; job ids: log/l1e_infotable_jobs.tsv.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l1e_infotable_submit.sh [--mem TIER] [--dry-run] -- --stage1-label L --label NAME"
mem="16G"; dry=0
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in --mem) mem="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;; esac
done
[[ "${1:-}" == "--" ]] || { echo "refused: ARGS must follow -- (${usage})" >&2; exit 2; }
shift; args=("$@")
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
joined="${args[*]:-}"
[[ -n "${joined}" && "${joined}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: ARGS empty or holding a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
declare -A val=()
for (( i = 0; i < ${#args[@]}; i++ )); do
  case "${args[$i]}" in
    --stage1-label|--label)
      k="${args[$i]}"; v="${args[$((i + 1))]:-}"; [[ -n "${v}" && "${v}" != --* ]] || { echo "refused: ${k} needs a value" >&2; exit 1; }; val["${k}"]="${v}"; i=$((i + 1)) ;;
    *) echo "refused: unknown argument ${args[$i]} (${usage})" >&2; exit 1 ;;
  esac
done
for k in --stage1-label --label; do [[ -n "${val[$k]:-}" ]] || { echo "refused: ${k} is required (${usage})" >&2; exit 1; }; [[ "${val[$k]}" =~ ^[A-Za-z0-9_.-]+$ ]] || { echo "refused: ${k} (letters, digits, _ . -)" >&2; exit 1; }; done
s1="${val[--stage1-label]}"; label="${val[--label]}"
own=(R/kn_l1e_infotable.R R/kn_l1e_lib_Ver3.R R/kn_measures.R R/kn_run2_lib.R R/kn_run2_truth_lib.R hpc/l1e_infotable_job.sh hpc/l1e_infotable_submit.sh)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
dest="${KN_OUT}/run2/l1e_toy"
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/l1e_infotable_submissions log/l1e_infotable
slog="log/l1e_infotable_submissions/${stamp}.txt"
echo "# l1e_infotable_submit ${stamp}: R/kn_l1e_infotable.R ${joined}, memory ${mem}" > "${slog}"
# ---- the inputs exist (names only; no table is opened) ----
for g in iso chr ctx; do
  for f in l1e_datasets.tsv l1e_edges.tsv.gz; do
    [[ -f "${KN_OUT}/run2/l1e/${s1}/${g}/${f}" ]] || { echo "refused: the stage-1 file is missing: run2/l1e/${s1}/${g}/${f}" >&2; exit 1; }
  done
done
echo "# stage-1 folder run2/l1e/${s1}: l1e_datasets.tsv and l1e_edges.tsv.gz of iso, chr and ctx are present" >> "${slog}"
[[ -f design/tables/datasets.tsv ]] || { echo "refused: design/tables/datasets.tsv (the design rows with t0 and cutoff_day, read through the guard for dt) is missing" >&2; exit 1; }
echo "# design table design/tables/datasets.tsv sha256 $(sha256sum design/tables/datasets.tsv | awk '{print $1}')" >> "${slog}"
[[ ! -e "${dest}/${label}" ]] || { echo "refused: ${dest}/${label} exists (never overwritten)" >&2; exit 1; }
# ---- rule 8: both static checks on the job's files ----
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
[[ -n "${skip_list}" ]] || { echo "refused: cannot read .KSG_CHECK_SKIP from R/kn_split_guard_check.R" >&2; exit 1; }
n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done
n_expected=$(( ${#r_paths[@]} - n_skip )); skip_flat="$(tr '\n' ' ' <<< "${skip_list}")"
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; echo "${out2}"; echo "exit ${st2}";
  echo "## split-guard check scanned ${scanned:-?} R file(s); ${#r_paths[@]} named, ${n_skip} of them on the checker's exact-name skip list (${skip_flat% }): ${n_expected} must be scanned"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
echo "## estimate: 1 job, 1 task, memory ${mem}, time limit 12:00:00; reads about 2,340 truth objects and 2 to 4 fit records of each data set (no fit, no table computation beyond the state rows); expected 0.5 to 2 h; cpu_hours at most 12 (one CPU)" >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_infotable"
export KN_KIT_ARGS="${joined}"      # through ALL, not in the --export list
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/log/l1e_infotable/${name}_%j.out" --error="${KN_DIR}/log/l1e_infotable/${name}_%j.err" \
  --export=ALL "${KN_DIR}/hpc/l1e_infotable_job.sh")
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\t%s\tmem %s\ttime 12:00:00\n' "${job}" "${now_s}" "${joined}" "${mem}" | tee -a log/l1e_infotable_jobs.tsv >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a log/l1e_infotable_jobs.tsv >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a log/l1e_infotable_jobs.tsv >> "${slog}"
cat "${slog}"
