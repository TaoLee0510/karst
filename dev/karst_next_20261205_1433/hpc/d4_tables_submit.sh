#!/usr/bin/env bash
# Submit the table job of package D (step D4-tab; PLAN_Ver5 5 rule 8, 12). Run on the HPC login node through a login shell:
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/d4_tables_submit.sh TABLE CELLS LABEL [--mem TIER] [--check-only] [--dry-run]"'
#     TABLE   tasks_d4_score.tsv relative to KN_DIR (compared with d4_score_tables_manifest.tsv beside it, as hpc/d4_submit.sh)
#     CELLS   truth_cells.tsv of R/kn_run2_truth_counts.R (consequence 4), relative to KN_DIR
#     LABEL   name of the output folder (<KN_OUT>/run2/d4_tables/LABEL); refused when it exists, in both modes (D3-T F3)
#     --mem   memory tier (default 128G: PLAN 12, "a table job that pools every score starts at 128G")
#     --check-only   only the completeness check (missing scores, rerun chunks); default memory then 16G
#     --allow-missing  the missing fits are final failures (D3-T F2): tables even above 5% missing in a group; logged
# One job (not an array): qos xxlarge, 12:00:00, one CPU, with one add-hours monitor (qos small, 3 days), as every array. Before
# it: the table against its manifest and both static checks on the table step's files (both exit 0, every R file scanned).
# The submission log log/d4_submissions/<time>__tables.txt and log/d4_jobs.tsv hold the checks, the estimate and the job ids.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: d4_tables_submit.sh TABLE CELLS LABEL [--mem TIER] [--check-only] [--allow-missing] [--dry-run]"
table="${1:?${usage}}"; cells="${2:?${usage}}"; label="${3:?${usage}}"; shift 3
mem=""; mode=""; dry=0; allow=""
while [[ $# -gt 0 ]]; do
  case "$1" in --mem) mem="${2:?}"; shift 2 ;; --check-only) mode="--check-only"; shift ;; --allow-missing) allow="--allow-missing"; shift ;; --dry-run) dry=1; shift ;; *) echo "unknown option $1" >&2; exit 2 ;; esac
done
[[ -n "${mem}" ]] || mem="$([[ -n "${mode}" ]] && echo 16G || echo 128G)"
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
[[ "${label}" =~ ^[A-Za-z0-9_.-]+$ ]] || { echo "refused: LABEL may hold only letters, digits, _ . -" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
[[ -f "${table}" && -f "${cells}" ]] || { echo "refused: the task table or the cells file is missing" >&2; exit 1; }
[[ ! -e "${KN_OUT}/run2/d4_tables/${label}" ]] || { echo "refused: ${KN_OUT}/run2/d4_tables/${label} exists (a table or a check is never overwritten)" >&2; exit 1; }
manifest="$(dirname "${table}")/d4_score_tables_manifest.tsv"
[[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest}" >&2; exit 1; }
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" && "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table is not the manifest's output (sha256 ${table_sha}, manifest ${mf_sha:-none})" >&2; exit 1; }
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/d4_submissions logs
slog="log/d4_submissions/${stamp}__tables.txt"
{ echo "# d4_tables_submit ${stamp}: table ${table} (sha256 ${table_sha}), cells ${cells} (sha256 $(sha256sum "${cells}" | awk '{print $1}')), label ${label}, mode ${mode:-tables}, memory ${mem}, missing fits: ${allow:-must be at most 5% per group}"; } > "${slog}"
own=(R/kn_d4_tables.R R/kn_d4_table_lib.R R/kn_d4_score_lib.R R/kn_measures.R R/kn_run2_lib.R hpc/d4_tables_submit.sh hpc/d4_tables_job.sh)
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; echo "${out2}"; echo "exit ${st2}";
  echo "## split-guard check scanned ${scanned:-?} R file(s); ${#r_paths[@]} named"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${#r_paths[@]} ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
echo "## estimate: 1 job, memory ${mem}, time 12:00:00, cpu_hours at most 12 (one CPU)" >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_d4_tables"
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/logs/${name}_%j.out" --error="${KN_DIR}/logs/${name}_%j.err" \
  --export=ALL,KN_TABLE="${table}",KN_CELLS="${cells}",KN_LABEL="${label}",KN_TABLES_MODE="${mode}",KN_TABLES_ALLOW="${allow}" "${KN_DIR}/hpc/d4_tables_job.sh")
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\t%s\ttables/%s\tmem %s\ttime 12:00:00\ttable_sha256 %s\n' "${job}" "${now_s}" "${table}" "${label}" "${mem}" "${table_sha}" | tee -a log/d4_jobs.tsv >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a log/d4_jobs.tsv >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a log/d4_jobs.tsv >> "${slog}"
cat "${slog}"
