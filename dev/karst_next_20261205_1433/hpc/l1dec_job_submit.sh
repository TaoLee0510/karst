#!/usr/bin/env bash
# l1dec_job_submit.sh -- submit the one compute-node job of L1-DEC (briefs/L1_DEC.md). It only submits: the R work runs on a
# compute node (hpc/l1dec_job.sh), never on a login node. Built like hpc/d4b_job_submit_Ver2.sh (static checks first, the
# split-guard check's scanned count minus the checker's exact-name skip list).
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l1dec_job_submit.sh [--mem TIER] [--dry-run] -- OL1B_TABLE SCORE_TABLE TRUTH_CELLS --label NAME --gb1-cells FILE"'
#     OL1B_TABLE   tasks_d4b_fit_ol1b.tsv (checked against d4b_tasks_manifest.tsv beside it)
#     SCORE_TABLE  tasks_d4b_score.tsv (checked against d4b_score_tables_manifest.tsv beside it)
#     TRUTH_CELLS  truth_cells.tsv of R/kn_run2_truth_counts.R (must exist; its sha256 goes into the submission log)
#     --label      output folder name; <KN_OUT>/run2/l1dec/<label> must not exist (never overwritten)
#     --gb1-cells  gb1_cells.tsv of G-B1, REQUIRED (fix round 2, audit F3; must exist; its sha256 goes into the submission log):
#                  the job checks its iso, lit1-3 total-ratio cells against G-B1's item3 and item3_act cells
#     all paths relative to KN_DIR, characters [A-Za-z0-9_./,+-] only
#     --mem        memory tier (default 16G); an OUT_OF_MEMORY job is resubmitted by hand at the next tier
# Before the job: the two tables against their manifests; the cells file exists; the label folder does not; both static checks
# on the job's files (both exit 0, every R file scanned that the checker does not skip by exact name). One job (qos xxlarge,
# 12:00:00, one CPU) and one add-hours monitor (qos small, 3 days). Results: <KN_OUT>/run2/l1dec/<label>/ (KN_OUT =
# KN_DIR/results). Slurm output: KN_DIR/log/l1dec/. Submission log: log/l1dec_submissions/<time>.txt; job ids: log/l1dec_jobs.tsv.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l1dec_job_submit.sh [--mem TIER] [--dry-run] -- OL1B_TABLE SCORE_TABLE TRUTH_CELLS --label NAME --gb1-cells FILE"
mem="16G"; dry=0
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in --mem) mem="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;; esac
done
[[ "${1:-}" == "--" ]] || { echo "refused: ARGS must follow -- (${usage})" >&2; exit 2; }
shift; args=("$@")
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
joined="${args[*]:-}"
[[ -n "${joined}" && "${joined}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: ARGS empty or holding a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in "${args[@]}"; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
for x in "${args[@]}"; do [[ "${x}" != --check-only && "${x}" != --out ]] || { echo "refused: ${x} is not for the job (the output root is fixed)" >&2; exit 1; }; done
label=""; gb1=""; pos=()
for (( i = 0; i < ${#args[@]}; i++ )); do
  if [[ "${args[$i]}" == --label ]]; then label="${args[$((i + 1))]:-}"; i=$((i + 1)); elif [[ "${args[$i]}" == --gb1-cells ]]; then gb1="${args[$((i + 1))]:-}"; [[ -n "${gb1}" && "${gb1}" != --* ]] || { echo "refused: --gb1-cells needs FILE" >&2; exit 1; }; i=$((i + 1)); elif [[ "${args[$i]}" == --* ]]; then echo "refused: unknown option ${args[$i]}" >&2; exit 1; else pos+=("${args[$i]}"); fi
done
[[ ${#pos[@]} -eq 3 ]] || { echo "refused: three tables are needed (${usage})" >&2; exit 1; }
[[ "${label}" =~ ^[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label NAME (letters, digits, _ . -) is required" >&2; exit 1; }
[[ -n "${gb1}" ]] || { echo "refused: --gb1-cells FILE is required (the G-B1 check; audit F3)" >&2; exit 1; }
own=(R/kn_l1dec.R R/kn_l1dec_lib.R R/kn_measures.R R/kn_run2_lib.R R/kn_d4_score_lib.R R/kn_d4_table_lib.R R/kn_d4b_score_lib.R
     hpc/l1dec_job.sh hpc/l1dec_job_submit.sh)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
dest="${KN_OUT}/run2/l1dec"
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/l1dec_submissions log/l1dec
slog="log/l1dec_submissions/${stamp}.txt"
echo "# l1dec_job_submit ${stamp}: R/kn_l1dec.R ${joined}, memory ${mem}" > "${slog}"
# ---- the input tables against their manifests ----
check_manifest() {   # TABLE MANIFEST_NAME
  local t="$1" m; m="$(dirname "$1")/$2"
  [[ -f "${t}" ]] || { echo "refused: the table is missing: ${t}" >&2; exit 1; }
  [[ -f "${m}" ]] || { echo "refused: no manifest ${m}" >&2; exit 1; }
  local ts ms; ts="$(sha256sum "${t}" | awk '{print $1}')"
  ms="$(awk -F'\t' -v b="$(basename "${t}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${m}" | head -1)"
  [[ -n "${ms}" && "${ms}" == "${ts}" ]] || { echo "refused: ${t} is not the manifest's output (sha256 ${ts}, manifest ${ms:-none})" >&2; exit 1; }
  echo "# table ${t} sha256 ${ts} = manifest ${m}" >> "${slog}"
}
check_manifest "${pos[0]}" d4b_tasks_manifest.tsv
check_manifest "${pos[1]}" d4b_score_tables_manifest.tsv
[[ -f "${pos[2]}" ]] || { echo "refused: no truth cells file ${pos[2]}" >&2; exit 1; }
echo "# truth cells ${pos[2]} sha256 $(sha256sum "${pos[2]}" | awk '{print $1}')" >> "${slog}"
[[ -f "${gb1}" ]] || { echo "refused: no G-B1 cells file ${gb1}" >&2; exit 1; }
echo "# G-B1 cells ${gb1} sha256 $(sha256sum "${gb1}" | awk '{print $1}')" >> "${slog}"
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
echo "## estimate: 1 job, 1 task, memory ${mem}, time limit 12:00:00, about 2,340 data sets x 5 record reads, expected under 1 h; cpu_hours at most 12 (one CPU)" >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_l1dec"
export KN_L1DEC_ARGS="${joined}"   # through ALL, not in the --export list
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/log/l1dec/${name}_%j.out" --error="${KN_DIR}/log/l1dec/${name}_%j.err" \
  --export=ALL "${KN_DIR}/hpc/l1dec_job.sh")
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\t%s\tmem %s\ttime 12:00:00\n' "${job}" "${now_s}" "${joined}" "${mem}" | tee -a log/l1dec_jobs.tsv >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a log/l1dec_jobs.tsv >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a log/l1dec_jobs.tsv >> "${slog}"
cat "${slog}"
