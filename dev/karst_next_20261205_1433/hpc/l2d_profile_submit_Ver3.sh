#!/usr/bin/env bash
# l2d_profile_submit_Ver3.sh -- submit the compute-node jobs of the L2d stage-1 profile (design/D2d_PROFILE_r4.md; PLAN_L2d step 1.3). It only submits: the R work runs on
# compute nodes (hpc/l2d_profile_job_Ver3.sh), never on a login node. Built like hpc/l1e_job_submit_Ver3.sh (static checks first, the split-guard check's scanned count minus the
# checker's exact-name skip list). Nothing is submitted by this file's author: step 1.5 (RED) runs it after the code audit.
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_profile_submit_Ver3.sh --mode MODE [--mem TIER] [--dry-run] [--after JOBID] -- ARGS"'
#   --mode check      ONE job (--mode check of R/kn_l2d_profile_Ver3.R): the counts of 8.0 for every planned data set (before the full run)
#   --mode run        ONE ARRAY of five tasks (1 iso, 2 chr, 3 ctx, 4 bg-G, 5 bg-MG): the units, levels, per-data-set measures and the checks of 8.2 and 8.3 of each group
#   --mode assemble   ONE job: bases, cells, outcome rows, M6, M7, counts (reads the five group folders)
#   --mode join       ONE job: 8.1, the steps of the units against O-L1e's edge tables (--l1e-label, default l1e_20261217b)
#   ARGS (all paths relative to KN_DIR, characters [A-Za-z0-9_./,+-] only):
#     check, run:  --baseline T --d4 T --ol1b T --truth-cells F --label NAME [--datasets F] (check also: [--l1e-label L] [--l1e-dir D])
#     assemble:    --label NAME [--no-strata]
#     join:        --label NAME [--l1e-label L] [--l1e-dir D]
#   --after JOBID     the job starts after JOBID ended with exit 0 (sbatch --dependency=afterok)
#   --mem             memory tier (default 16G; join 32G, which reads O-L1e's edge tables, key columns only); an OUT_OF_MEMORY task is resubmitted by hand at the next tier
# Before the job: the task tables against their manifests (check, run); the label folder does not exist (never overwritten); both static checks on the job's files (both exit 0,
# every R file scanned that the checker does not skip by exact name). qos xxlarge, 06:00:00 per task, one CPU each, and one add-hours monitor (qos small, 3 days) with every
# submission. Results: <KN_DIR>/results_hpc/l2d/<label>/<part>/ (check, iso, chr, ctx, bg-G, bg-MG, summary, join). Slurm output: KN_DIR/log/L2d_<date>/slurm/.
# Version 2 (fix round of the audit log/L2D_1.4.md, finding 5): Slurm output, submission log and job ids go under log/L2d_<date>/ (slurm/, submissions/, jobs.tsv), the plan's own name
# for L2d (PLAN_L2d section 2); <date> is the date of the label (l2d_<date>), else today.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_profile_submit_Ver3.sh --mode check|run|assemble|join [--mem TIER] [--dry-run] [--after JOBID] -- ARGS"
mode=""; mem=""; dry=0; after=""
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in
    --mode) mode="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; --after) after="${2:?}"; shift 2 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${1:-}" == "--" ]] || { echo "refused: ARGS must follow -- (${usage})" >&2; exit 2; }
shift; args=("$@")
case "${mode}" in check|run|assemble|join) ;; *) echo "refused: --mode ${mode:-<none>} (${usage})" >&2; exit 2 ;; esac
[[ -n "${mem}" ]] || { [[ "${mode}" == join ]] && mem="32G" || mem="16G"; }
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
[[ -z "${after}" || "${after}" =~ ^[0-9]+$ ]] || { echo "refused: --after needs a job id" >&2; exit 1; }
joined="${args[*]:-}"
[[ -n "${joined}" && "${joined}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: ARGS empty or holding a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in "${args[@]}"; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
for x in "${args[@]}"; do case "${x}" in --mode|--group|--out) echo "refused: ${x} is not for the job (the mode is --mode of this script; the group is the array index; the output root is fixed)" >&2; exit 1 ;; esac; done
declare -A val=(); label=""
for (( i = 0; i < ${#args[@]}; i++ )); do
  case "${args[$i]}" in
    --baseline|--d4|--ol1b|--truth-cells|--datasets|--label|--l1e-label|--l1e-dir)
      k="${args[$i]}"; v="${args[$((i + 1))]:-}"; [[ -n "${v}" && "${v}" != --* ]] || { echo "refused: ${k} needs a value" >&2; exit 1; }; val["${k}"]="${v}"; i=$((i + 1)) ;;
    --no-strata) val["--no-strata"]="1" ;;
    *) echo "refused: unknown argument ${args[$i]} (${usage})" >&2; exit 1 ;;
  esac
done
allowed_for() { case "$1" in
  check) echo "--baseline --d4 --ol1b --truth-cells --label --datasets --l1e-label --l1e-dir" ;;
  run) echo "--baseline --d4 --ol1b --truth-cells --label --datasets" ;;
  assemble) echo "--label --no-strata" ;;
  join) echo "--label --l1e-label --l1e-dir" ;; esac; }
for k in "${!val[@]}"; do [[ " $(allowed_for "${mode}") " == *" ${k} "* ]] || { echo "refused: ${k} is not an argument of --mode ${mode}" >&2; exit 1; }; done
[[ -n "${val[--label]:-}" ]] || { echo "refused: --label is required (${usage})" >&2; exit 1; }
label="${val[--label]}"; [[ "${label}" =~ ^l2d_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label NAME must be l2d_<date> (letters, digits, _ . -)" >&2; exit 1; }
if [[ "${mode}" == check || "${mode}" == run ]]; then
  for k in --baseline --d4 --ol1b --truth-cells; do [[ -n "${val[$k]:-}" ]] || { echo "refused: ${k} is required for --mode ${mode}" >&2; exit 1; }; done
fi
if [[ "${mode}" == join ]]; then : ; fi
own=(R/kn_l2d_profile_Ver3.R R/kn_l2d_lib_Ver3.R R/kn_l1e_lib_Ver3.R R/kn_measures.R R/kn_run2_lib.R R/kn_d4_score_lib.R R/kn_d4_table_lib.R R/kn_d4b_score_lib.R
     hpc/l2d_profile_job_Ver3.sh hpc/l2d_profile_submit_Ver3.sh)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
dest="${KN_DIR}/results_hpc/l2d"
stamp="$(date +%Y%m%dT%H%M%S)"
ldate="$(date +%Y%m%d)"; [[ "${label}" =~ ^l2d_([0-9]{8}) ]] && ldate="${BASH_REMATCH[1]}"
logd="log/L2d_${ldate}"; mkdir -p "${logd}/submissions" "${logd}/slurm"
slog="${logd}/submissions/${stamp}.txt"
echo "# l2d_profile_submit ${stamp}: --mode ${mode} ${joined}$([[ -n "${after}" ]] && echo " (after ${after})"), memory ${mem}" > "${slog}"
# ---- the input tables against their manifests (check, run) ----
check_manifest() {   # TABLE MANIFEST_NAME
  local t="$1" m; m="$(dirname "$1")/$2"
  [[ -f "${t}" ]] || { echo "refused: the file is missing: ${t}" >&2; exit 1; }
  [[ -f "${m}" ]] || { echo "refused: no manifest ${m}" >&2; exit 1; }
  local ts ms; ts="$(sha256sum "${t}" | awk '{print $1}')"
  ms="$(awk -F'\t' -v b="$(basename "${t}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${m}" | head -1)"
  [[ -n "${ms}" && "${ms}" == "${ts}" ]] || { echo "refused: ${t} is not the manifest's output (sha256 ${ts}, manifest ${ms:-none})" >&2; exit 1; }
  echo "# file ${t} sha256 ${ts} = manifest ${m}" >> "${slog}"
}
if [[ "${mode}" == check || "${mode}" == run ]]; then
  check_manifest "${val[--baseline]}" run2_tables_manifest.tsv
  check_manifest "${val[--d4]}" run2_tables_manifest.tsv
  check_manifest "${val[--ol1b]}" d4b_tasks_manifest.tsv
  [[ -f "${val[--truth-cells]}" ]] || { echo "refused: no truth cells file ${val[--truth-cells]}" >&2; exit 1; }
  echo "# truth cells ${val[--truth-cells]} sha256 $(sha256sum "${val[--truth-cells]}" | awk '{print $1}')" >> "${slog}"
  d="${val[--datasets]:-design/tables/datasets.tsv}"
  [[ -f "${d}" ]] || { echo "refused: ${d} (the design rows with t0 and cutoff_day, read through the guard for dt) is missing" >&2; exit 1; }
  echo "# design table ${d} sha256 $(sha256sum "${d}" | awk '{print $1}')" >> "${slog}"
fi
# ---- never overwritten ----
case "${mode}" in
  check) parts=(check) ;; run) parts=(iso chr ctx bg-G bg-MG) ;; assemble) parts=(summary) ;; join) parts=(join) ;;
esac
for p in "${parts[@]}"; do [[ ! -e "${dest}/${label}/${p}" ]] || { echo "refused: ${dest}/${label}/${p} exists (never overwritten)" >&2; exit 1; }; done
if [[ "${mode}" == assemble || "${mode}" == join ]] && [[ -z "${after}" ]]; then
  for g in iso chr ctx bg-G bg-MG; do [[ -d "${dest}/${label}/${g}" ]] || echo "# note: the group folder ${dest}/${label}/${g} does not exist (yet)" >> "${slog}"; done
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
case "${mode}" in
  check) echo "## estimate: 1 job (--mode check), 1 task, memory ${mem}, time limit 06:00:00, one record read per planned data set (truth, default fit records, target, up to 4 plug-in records) for about 3,000 data sets; expected 1 to 2 h; cpu_hours at most 6 (expected 0.5 to 2)" >> "${slog}" ;;
  run) echo "## estimate: 1 array of 5 tasks (iso, chr, ctx, bg-G, bg-MG), memory ${mem} each, time limit 06:00:00 each, at most 8 record reads per data set; expected below 2 h per task; cpu_hours expected 15, range 8 to 30 (D2d_PROFILE_r4 section 10); at most 30 (5 x 6 x one CPU)" >> "${slog}" ;;
  assemble) echo "## estimate: 1 job (--mode assemble), 1 task, memory ${mem}, time limit 06:00:00; about 77,500 cell rows with 10,000 resamples each plus the base rows; expected 1 to 3 h; cpu_hours expected 2, at most 6" >> "${slog}" ;;
  join) echo "## estimate: 1 job (--mode join), 1 task, memory ${mem}, time limit 06:00:00; the key columns of l1e_edges and l1e_edge_pred (written with a MaxRSS of 9.56 GB by O-L1e's run) and the edge table of each group; expected under 1 h; cpu_hours expected 1, at most 6" >> "${slog}" ;;
esac
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_l2d_${mode}"
export KN_L2D_ARGS="${joined}" KN_L2D_MODE="${mode}"   # through ALL, not in the --export list
arr=(); [[ "${mode}" == run ]] && arr=(--array=1-5)
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
job=$(sbatch --parsable --qos=xxlarge --time=06:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" ${arr[@]+"${arr[@]}"} ${dep[@]+"${dep[@]}"} \
  --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" \
  --export=ALL "${KN_DIR}/hpc/l2d_profile_job_Ver3.sh")
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\t%s\tmem %s\ttime 06:00:00\t%s\n' "${job}" "${now_s}" "${joined}" "${mem}" "${KN_L2D_MODE}" | tee -a ${logd}/jobs.tsv >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a ${logd}/jobs.tsv >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a ${logd}/jobs.tsv >> "${slog}"
cat "${slog}"
