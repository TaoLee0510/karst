#!/usr/bin/env bash
# Submit one table job of step E4 (R/kn_e4_tables.R; PLAN_Ver5 5 rule 8, 12). Run on the HPC login node through a login shell:
#   bash hpc/e4_job_submit.sh STEP LABEL --table TABLE [--att-table ATT] [--cells CELLS] [--map MAPLABEL] [--mem TIER]
#                             [--missing-final REASON] [--dry-run]
#     STEP   check | map | cause (see the header of R/kn_e4_tables.R); LABEL the output folder <KN_OUT>/run2/e4_tables/LABEL
#            (map and cause: refused when it exists; check: an existing folder only when LABEL begins with check_, F14)
#     --missing-final REASON  (map, cause) the missing runs are final failures (F4); REASON = letters, digits and _ . : / -
#            (for example the summary file of hpc/e4_missing_rows.sh); written into the job's outputs
#     --mem  default 128G for map and cause (PLAN 12: a table job that pools every score starts at 128G), 16G for check
# Each score table is compared with its manifest (<table stem>.manifest.tsv). One job (qos xxlarge, 12:00:00, one CPU) with one
# add-hours monitor (qos small, 3 days). Before it: both static checks on the table step's files. Logs: log/e4_submissions/,
# log/e4_jobs.tsv. Copied in form from hpc/d4_tables_submit.sh (not edited).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: e4_job_submit.sh check|map|cause LABEL --table TABLE [--att-table ATT] [--cells CELLS] [--map MAPLABEL] [--mem TIER] [--missing-final REASON] [--dry-run]"
step="${1:?${usage}}"; label="${2:?${usage}}"; shift 2
table=""; att=""; cells=""; maplabel=""; mem=""; dry=0; mfinal=""
while [[ $# -gt 0 ]]; do
  case "$1" in --table) table="${2:?}"; shift 2 ;; --att-table) att="${2:?}"; shift 2 ;; --cells) cells="${2:?}"; shift 2 ;;
    --map) maplabel="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --missing-final) mfinal="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; *) echo "unknown option $1" >&2; exit 2 ;; esac
done
case "${step}" in check|map|cause) ;; *) echo "refused: STEP must be check, map or cause" >&2; exit 1 ;; esac
[[ -n "${table}" ]] || { echo "refused: --table is required" >&2; exit 1; }
[[ "${step}" == check || -n "${cells}" ]] || { echo "refused: --cells is required for ${step}" >&2; exit 1; }
[[ "${step}" != cause || ( -n "${att}" && -n "${maplabel}" ) ]] || { echo "refused: cause needs --att-table and --map" >&2; exit 1; }
[[ -n "${mem}" ]] || mem="$([[ "${step}" == check ]] && echo 16G || echo 128G)"
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
[[ "${label}" =~ ^[A-Za-z0-9_.-]+$ ]] || { echo "refused: LABEL may hold only letters, digits, _ . -" >&2; exit 1; }
[[ -z "${mfinal}" || "${step}" != check ]] || { echo "refused: --missing-final is for map and cause" >&2; exit 1; }
[[ -z "${mfinal}" || "${mfinal}" =~ ^[A-Za-z0-9_.:/-]+$ ]] || { echo "refused: the --missing-final reason may hold only letters, digits and _ . : / -" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
[[ "${step}" == check || ! -e "${KN_OUT}/run2/e4_tables/${label}" ]] || { echo "refused: ${KN_OUT}/run2/e4_tables/${label} exists (a table is never overwritten)" >&2; exit 1; }
[[ "${step}" != check || "${label}" == check_* || ! -e "${KN_OUT}/run2/e4_tables/${label}" ]] || { echo "refused: check into the existing folder ${label}, whose label does not begin with check_ (F14)" >&2; exit 1; }
[[ "${step}" != cause || -f "${KN_OUT}/run2/e4_tables/${maplabel}/deficit_groups.tsv" ]] || { echo "refused: no deficit_groups.tsv under the map label ${maplabel}" >&2; exit 1; }
[[ -z "${cells}" || -f "${cells}" ]] || { echo "refused: the cells file is missing" >&2; exit 1; }
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/e4_submissions logs
slog="log/e4_submissions/${stamp}__job_${step}.txt"
echo "# e4_job_submit ${stamp}: step ${step}, label ${label}, memory ${mem}, cells ${cells:-none}, map ${maplabel:-none}, missing-final ${mfinal:-no}" > "${slog}"
for t in "${table}" ${att:+"${att}"}; do
  [[ -f "${t}" ]] || { echo "refused: the table is missing: ${t}" >&2; exit 1; }
  mf="${t%.tsv}.manifest.tsv"; [[ -f "${mf}" ]] || { echo "refused: no manifest ${mf}" >&2; exit 1; }
  sha="$(sha256sum "${t}" | awk '{print $1}')"
  msha="$(awk -F'\t' -v b="$(basename "${t}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${mf}" | head -1)"
  [[ -n "${msha}" && "${msha}" == "${sha}" ]] || { echo "refused: ${t} is not the manifest's output (sha256 ${sha}, manifest ${msha:-none})" >&2; exit 1; }
  echo "# table ${t} sha256 ${sha} = manifest ${mf}" >> "${slog}"
done
[[ -z "${cells}" ]] || echo "# cells ${cells} sha256 $(sha256sum "${cells}" | awk '{print $1}')" >> "${slog}"
own=(R/kn_e4_tables.R R/kn_e4_lib.R R/kn_forecast_measures.R R/kn_measures.R R/kn_run2_lib.R hpc/e4_job_submit.sh hpc/e4_job.sh)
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
name="kn2_e4_${step}"
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/logs/${name}_%j.out" --error="${KN_DIR}/logs/${name}_%j.err" \
  --export=ALL,KN_E4_JOB_STEP="${step}",KN_E4_LABEL="${label}",KN_TABLE="${table}",KN_E4_ATT="${att}",KN_E4_CELLS="${cells}",KN_E4_MAP="${maplabel}",KN_E4_MISSING_FINAL="${mfinal}" "${KN_DIR}/hpc/e4_job.sh")
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\t%s\t%s/%s\tmem %s\ttime 12:00:00\n' "${job}" "${now_s}" "${table}" "${step}" "${label}" "${mem}" | tee -a log/e4_jobs.tsv >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a log/e4_jobs.tsv >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted." >&2; exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a log/e4_jobs.tsv >> "${slog}"
cat "${slog}"
