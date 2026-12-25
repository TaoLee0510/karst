#!/usr/bin/env bash
# Submit the one compute-node job of L2-SIG (brief briefs/L2_SIG.md; an exploratory check after D8 of PLAN_Ver6 8.3, no fit;
# PLAN 5 rule 8 and the HPC login-node rule of 2026-12-13). It only submits: the R work runs on a compute node
# (hpc/l2sig_job.sh), never on a login node. Built like hpc/d5t_job_submit.sh (one step here), with its scanned-count rule: the
# split-guard check must scan every named R file that is not on the checker's exact-name skip list (.KSG_CHECK_SKIP of
# R/kn_split_guard_check.R).
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2sig_job_submit.sh [--mem TIER] [--dry-run] -- ARGS..."'
#     ARGS   the arguments of R/kn_l2sig.R: --label L --cal CAL_TABLE --d8 D8_TABLE (--b-null and --b-chr are refused: the
#            resampling sizes are fixed at the defaults 10000 / 2000, fix round 1 F6); tables as relative
#            paths under KN_DIR, characters [A-Za-z0-9_./,+-] only. CAL_TABLE must be tasks_d5_cal.tsv (checked against
#            d5_tables_manifest_cal.tsv beside it), D8_TABLE tasks_d5_d8.tsv (against d5_tables_manifest_d8.tsv).
#     --mem  memory tier (4G 8G 16G 32G 64G 128G 256G 512G 1000G; default 16G); an OUT_OF_MEMORY job is resubmitted by hand at
#            the next tier
# One job (qos xxlarge, 12:00:00, one CPU) with one add-hours monitor (qos small, 3 days). Refused when KN_RUN2_OUT is set (with
# its APPTAINERENV_ / SINGULARITYENV_ forms): the output then goes to <KN_OUT>/run2/l2sig/<label> = DEST/results/run2/l2sig/<label>,
# which must not exist. Before the job: both tables against their manifests; both static checks on the job's files (both exit 0,
# every R file scanned). Slurm output goes to <KN_OUT>/run2/l2sig/log/. The submission log log/l2sig_submissions/<time>.txt and
# log/l2sig_jobs.tsv hold the checks, the estimate and the job ids.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
for v in KN_RUN2_OUT; do for p in "" APPTAINERENV_ SINGULARITYENV_; do
  n="${p}${v}"; [[ -z "${!n:-}" ]] || { echo "refused: ${n} is set (unset it: the output goes under KN_OUT/run2)" >&2; exit 1; }
done; done
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
usage="usage: l2sig_job_submit.sh [--mem TIER] [--dry-run] -- --label L --cal CAL_TABLE --d8 D8_TABLE"
mem="16G"; dry=0
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in --mem) mem="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;; esac
done
[[ "${1:-}" == "--" ]] || { echo "refused: ARGS must follow -- (${usage})" >&2; exit 2; }
shift; args=("$@")
script=R/kn_l2sig.R
own=(R/kn_l2sig.R R/kn_l2sig_lib.R R/kn_run2_lib.R R/kn_measures.R R/kn_split_guard.R hpc/l2sig_job.sh hpc/l2sig_job_submit.sh)
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
joined="${args[*]:-}"
[[ -n "${joined}" ]] || { echo "refused: no ARGS (${usage})" >&2; exit 1; }
[[ "${joined}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: ARGS hold a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in "${args[@]}"; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
argval() { local i; for (( i = 0; i < ${#args[@]}; i++ )); do [[ "${args[$i]}" == "$1" ]] && { echo "${args[$((i + 1))]:-}"; return; }; done; echo ""; }
for (( i = 0; i < ${#args[@]}; i += 2 )); do
  case "${args[$i]}" in --label|--cal|--d8) [[ -n "${args[$((i + 1))]:-}" ]] || { echo "refused: ${args[$i]} needs a value" >&2; exit 1; } ;;
    --b-null|--b-chr) echo "refused: ${args[$i]} (the resampling sizes are fixed at the defaults; fix round 1 F6)" >&2; exit 1 ;;
    *) echo "refused: unknown argument ${args[$i]} (${usage})" >&2; exit 1 ;; esac
done
label="$(argval --label)"; cal="$(argval --cal)"; d8="$(argval --d8)"
[[ "${label}" =~ ^[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label NAME (letters, digits, _ . -)" >&2; exit 1; }
[[ "$(basename "${cal}")" == tasks_d5_cal.tsv ]] || { echo "refused: --cal must name tasks_d5_cal.tsv" >&2; exit 1; }
[[ "$(basename "${d8}")" == tasks_d5_d8.tsv ]] || { echo "refused: --d8 must name tasks_d5_d8.tsv" >&2; exit 1; }
source "${here}/env.sh"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
dest="${KN_OUT}/run2/l2sig"
[[ ! -e "${dest}/${label}" ]] || { echo "refused: ${dest}/${label} exists (never overwritten)" >&2; exit 1; }
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/l2sig_submissions "${dest}/log"
slog="log/l2sig_submissions/${stamp}.txt"
echo "# l2sig_job_submit ${stamp}: ${script}, args: ${joined}, memory ${mem}" > "${slog}"
check_manifest() {   # TABLE MANIFEST_NAME
  local t="$1" m; m="$(dirname "$1")/$2"
  [[ -f "${t}" ]] || { echo "refused: the table is missing: ${t}" >&2; exit 1; }
  [[ -f "${m}" ]] || { echo "refused: no manifest ${m}" >&2; exit 1; }
  local ts ms; ts="$(sha256sum "${t}" | awk '{print $1}')"
  ms="$(awk -F'\t' -v b="$(basename "${t}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${m}" | head -1)"
  [[ -n "${ms}" && "${ms}" == "${ts}" ]] || { echo "refused: ${t} is not the manifest's output (sha256 ${ts}, manifest ${ms:-none})" >&2; exit 1; }
  echo "# table ${t} sha256 ${ts} = manifest ${m}" >> "${slog}"
}
check_manifest "${cal}" d5_tables_manifest_cal.tsv
check_manifest "${d8}" d5_tables_manifest_d8.tsv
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
echo "## estimate: 1 job, 1 CPU, memory ${mem}; about 9,000 fit records and 720 truth records read once, then resampling; resampling with held-out folds and leave-one-base-out: expected under 4 h; time limit 12:00:00, cpu_hours at most 12" >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn3_l2sig"
export KN_L2SIG_ARGS="${joined}"   # through ALL, not in the --export list (a list may hold commas, which --export would split)
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${dest}/log/${name}_%j.out" --error="${dest}/log/${name}_%j.err" \
  --export=ALL "${KN_DIR}/hpc/l2sig_job.sh")
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\tl2sig\t%s\tmem %s\ttime 12:00:00\n' "${job}" "${now_s}" "${joined}" "${mem}" | tee -a log/l2sig_jobs.tsv >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a log/l2sig_jobs.tsv >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a log/l2sig_jobs.tsv >> "${slog}"
cat "${slog}"
