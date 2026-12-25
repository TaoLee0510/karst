#!/usr/bin/env bash
# l1e_job_submit_Ver3.sh -- submit the compute-node jobs of the D1e large-step profile (design/D1e_PROFILE.md; step 1.4 of PLAN_OL1e). It only
# submits: the R work runs on compute nodes (hpc/l1e_job_Ver3.sh), never on a login node. Built like hpc/l1dec_job_submit.sh (static checks
# first, the split-guard check's scanned count minus the checker's exact-name skip list).
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l1e_job_submit_Ver3.sh [--mem TIER] [--dry-run] [--check-only] -- --baseline T --d4 T --ol1b T --truth-cells F --label NAME [--ol1c-map F] [--ol1c-scores F]"'
#     --baseline   tasks_run2_fit_baseline.tsv  (checked against run2_tables_manifest.tsv beside it)
#     --d4         tasks_run2_fit_d4.tsv        (same manifest)
#     --ol1b       tasks_d4b_fit_ol1b.tsv       (checked against d4b_tasks_manifest.tsv beside it)
#     --truth-cells truth_cells.tsv of R/kn_run2_truth_counts.R (must exist; its sha256 goes into the submission log)
#     --ol1c-map   the frozen D1c mapping (<run2>/ol1c_20261214/mapping.tsv, checked against manifest.tsv beside it): REQUIRED for a run
#     --ol1c-scores <run2>/ol1c_20261214/scores.rds (checked against scores_manifest.tsv beside it): REQUIRED for a run
#     --label      output folder name; <KN_OUT>/run2/l1e/<label>/<group> must not exist (never overwritten)
#     all paths relative to KN_DIR, characters [A-Za-z0-9_./,+-] only; --group, --out, --sample, --datasets, --targets are not accepted
#     --check-only submits ONE job that runs R/kn_l1e_Ver3.R --check-only (counts, presence of every planned record, dt, scales, U3-U5 facts of
#                  note 12.2) and writes nothing but the Slurm log; without it ONE ARRAY of three tasks (1 iso, 2 chr, 3 ctx) is submitted
#     --mem        memory tier (default 16G); an OUT_OF_MEMORY task is resubmitted by hand at the next tier
# Before the job: the tables against their manifests; the truth cells file exists; the label folders do not; both static checks on the job's
# files (both exit 0, every R file scanned that the checker does not skip by exact name). qos xxlarge, 12:00:00 per task, one CPU each, and one
# add-hours monitor (qos small, 3 days). Results: <KN_OUT>/run2/l1e/<label>/<group>/ (KN_OUT = KN_DIR/results). Slurm output: KN_DIR/log/l1e/.
# Submission log: log/l1e_submissions/<time>.txt; job ids: log/l1e_jobs.tsv.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l1e_job_submit_Ver3.sh [--mem TIER] [--dry-run] [--check-only] -- --baseline T --d4 T --ol1b T --truth-cells F --label NAME [--ol1c-map F] [--ol1c-scores F]"
mem="16G"; dry=0; check=0
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in --mem) mem="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; --check-only) check=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;; esac
done
[[ "${1:-}" == "--" ]] || { echo "refused: ARGS must follow -- (${usage})" >&2; exit 2; }
shift; args=("$@")
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
joined="${args[*]:-}"
[[ -n "${joined}" && "${joined}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: ARGS empty or holding a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in "${args[@]}"; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
for x in "${args[@]}"; do case "${x}" in --check-only|--out|--group|--sample|--datasets|--targets) echo "refused: ${x} is not for the job (the group is the array index; the output root is fixed; the targets are the note's)" >&2; exit 1 ;; esac; done
declare -A val=(); label=""
for (( i = 0; i < ${#args[@]}; i++ )); do
  case "${args[$i]}" in
    --baseline|--d4|--ol1b|--truth-cells|--ol1c-map|--ol1c-scores|--label)
      k="${args[$i]}"; v="${args[$((i + 1))]:-}"; [[ -n "${v}" && "${v}" != --* ]] || { echo "refused: ${k} needs a value" >&2; exit 1; }; val["${k}"]="${v}"; i=$((i + 1)) ;;
    *) echo "refused: unknown argument ${args[$i]} (${usage})" >&2; exit 1 ;;
  esac
done
for k in --baseline --d4 --ol1b --truth-cells --label; do [[ -n "${val[$k]:-}" ]] || { echo "refused: ${k} is required (${usage})" >&2; exit 1; }; done
if [[ ${check} == 0 ]]; then for k in --ol1c-map --ol1c-scores; do [[ -n "${val[$k]:-}" ]] || { echo "refused: ${k} is required for a run (the O-L1c cross-check and its stored scores)" >&2; exit 1; }; done; fi
label="${val[--label]}"; [[ "${label}" =~ ^[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label NAME (letters, digits, _ . -)" >&2; exit 1; }
own=(R/kn_l1e_Ver3.R R/kn_l1e_lib_Ver3.R R/kn_measures.R R/kn_run2_lib.R R/kn_d4_score_lib.R R/kn_d4_table_lib.R R/kn_d4b_score_lib.R
     hpc/l1e_job_Ver3.sh hpc/l1e_job_submit_Ver3.sh)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
dest="${KN_OUT}/run2/l1e"
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/l1e_submissions log/l1e
slog="log/l1e_submissions/${stamp}.txt"
echo "# l1e_job_submit ${stamp}: R/kn_l1e_Ver3.R ${joined}$([[ ${check} == 1 ]] && echo ' (check only)'), memory ${mem}" > "${slog}"
# ---- the input tables against their manifests ----
check_manifest() {   # TABLE MANIFEST_NAME
  local t="$1" m; m="$(dirname "$1")/$2"
  [[ -f "${t}" ]] || { echo "refused: the file is missing: ${t}" >&2; exit 1; }
  [[ -f "${m}" ]] || { echo "refused: no manifest ${m}" >&2; exit 1; }
  local ts ms; ts="$(sha256sum "${t}" | awk '{print $1}')"
  ms="$(awk -F'\t' -v b="$(basename "${t}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${m}" | head -1)"
  [[ -n "${ms}" && "${ms}" == "${ts}" ]] || { echo "refused: ${t} is not the manifest's output (sha256 ${ts}, manifest ${ms:-none})" >&2; exit 1; }
  echo "# file ${t} sha256 ${ts} = manifest ${m}" >> "${slog}"
}
check_manifest "${val[--baseline]}" run2_tables_manifest.tsv
check_manifest "${val[--d4]}" run2_tables_manifest.tsv
check_manifest "${val[--ol1b]}" d4b_tasks_manifest.tsv
[[ -n "${val[--ol1c-map]:-}" ]] && check_manifest "${val[--ol1c-map]}" manifest.tsv
[[ -n "${val[--ol1c-scores]:-}" ]] && check_manifest "${val[--ol1c-scores]}" scores_manifest.tsv
[[ -f "${val[--truth-cells]}" ]] || { echo "refused: no truth cells file ${val[--truth-cells]}" >&2; exit 1; }
echo "# truth cells ${val[--truth-cells]} sha256 $(sha256sum "${val[--truth-cells]}" | awk '{print $1}')" >> "${slog}"
[[ -f design/tables/datasets.tsv ]] || { echo "refused: design/tables/datasets.tsv (the design rows with t0 and cutoff_day, read through the guard for dt) is missing" >&2; exit 1; }
echo "# design table design/tables/datasets.tsv sha256 $(sha256sum design/tables/datasets.tsv | awk '{print $1}')" >> "${slog}"
if [[ ${check} == 0 ]]; then
  for g in iso chr ctx; do [[ ! -e "${dest}/${label}/${g}" ]] || { echo "refused: ${dest}/${label}/${g} exists (never overwritten)" >&2; exit 1; }; done
fi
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
if [[ ${check} == 1 ]]; then
  echo "## estimate: 1 job (--check-only), 1 task, memory ${mem}, time limit 12:00:00, run records of about 20,000 planned rows and a sample of the contents, expected under 1 h; cpu_hours at most 12 (one CPU)" >> "${slog}"
else
  echo "## estimate: 1 array of 3 tasks (iso 900, chr 720, ctx 720 data sets), memory ${mem} each, time limit 12:00:00 each, about 13 record reads per data set and the cells of the note, expected 1 to 4 h per task; cpu_hours at most 36 (3 x 12 x one CPU)" >> "${slog}"
fi
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_l1e"
export KN_L1E_ARGS="${joined}" KN_L1E_MODE="$([[ ${check} == 1 ]] && echo check || echo run)"   # through ALL, not in the --export list
arr=(); [[ ${check} == 1 ]] || arr=(--array=1-3)
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" ${arr[@]+"${arr[@]}"} \
  --output="${KN_DIR}/log/l1e/${name}_%A_%a.out" --error="${KN_DIR}/log/l1e/${name}_%A_%a.err" \
  --export=ALL "${KN_DIR}/hpc/l1e_job_Ver3.sh")
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\t%s\tmem %s\ttime 12:00:00\t%s\n' "${job}" "${now_s}" "${joined}" "${mem}" "${KN_L1E_MODE}" | tee -a log/l1e_jobs.tsv >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a log/l1e_jobs.tsv >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a log/l1e_jobs.tsv >> "${slog}"
cat "${slog}"
