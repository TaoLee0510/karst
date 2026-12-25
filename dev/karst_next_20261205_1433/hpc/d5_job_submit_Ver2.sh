#!/usr/bin/env bash
# d5_job_submit_Ver2.sh -- Ver2 of hpc/d5_job_submit.sh (fix round 2, 2026-12-14; the old file is unchanged and stays on the HPC).
# Only change: the split-guard count compares "scanned" with the named R files minus those the checker skips by exact name
# (.KSG_CHECK_SKIP of R/kn_split_guard_check.R); the old rule refused every list that named R/kn_split_guard.R. The script
# names itself (this file) in its static-check list and usage.
# Submit one compute-node job of the L2 R work of step 2.6 (fix round 1 of step D6, log/D7.md F3; PLAN_Ver6 5 rule 8, 12, and
# the HPC login-node rule of 2026-12-13). It only submits: the R work runs on a compute node (hpc/d5_job.sh), never on a login
# node. Modelled on hpc/d4b_job_submit.sh (stage 2b).
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/d5_job_submit_Ver2.sh STEP [--mem TIER] [--dry-run] -- ARGS..."'
#     STEP   tables | calibration | modes (ARGS are the arguments of the R script, relative paths under KN_DIR, characters
#            [A-Za-z0-9_./,+-] only)
#       tables       R/kn_d5_make_tables.R;   ARGS: check | cal | modes | d8 [--out DIR]            (default memory 16G)
#       calibration  R/kn_d5_calibration.R;   ARGS: analyse [--table FILE] [--out DIR] [--partial] [--nd FILE]
#                                                  | freeze --table FILE --nd FILE                  (32G; L2 gate; the table
#                                                    against d5_tables_manifest_cal.tsv beside it)
#       modes        R/kn_d5_modes_analyse.R; ARGS: [--default FILE] [--forms FILE] [--out DIR] [--partial]   (32G; L2 gate;
#                                                    each table against its manifest)
#     --mem  memory tier (4G 8G 16G 32G 64G 128G 256G 512G 1000G); an OUT_OF_MEMORY job is resubmitted at the next tier
# One job (qos xxlarge, 12:00:00, one CPU) with one add-hours monitor (qos small, 3 days). Before it: refused when
# KN_D5_IDENTITY_JOB (or its APPTAINERENV_ / SINGULARITYENV_ form) is set (F6); for calibration and modes the L2 identity gate
# (hpc/d5_gate_check.sh exit 0); the input tables against their manifests; both static checks on the step's files (both exit
# 0, every R file scanned). Slurm output goes to DEST/log/ (DEST = <KN_OUT>/d5). The submission log
# log/d5_submissions/<time>__job_<step>.txt and log/d5_jobs.tsv hold the checks, the estimate and the job ids.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
for v in KN_D5_IDENTITY_JOB APPTAINERENV_KN_D5_IDENTITY_JOB SINGULARITYENV_KN_D5_IDENTITY_JOB; do
  [[ -z "${!v:-}" ]] || { echo "refused: ${v} is set in the environment; it would switch the L2 identity gate off (unset it)" >&2; exit 1; }
done
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
usage="usage: d5_job_submit_Ver2.sh STEP [--mem TIER] [--dry-run] -- ARGS..."
step="${1:?${usage}}"; shift
mem=""; dry=0
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in --mem) mem="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;; esac
done
[[ "${1:-}" == "--" ]] || { echo "refused: ARGS must follow -- (${usage})" >&2; exit 2; }
shift; args=("$@")
common=(R/kn_d5_lib.R R/kn_run2_lib.R R/kn_e2_lib.R R/kn_d2_lib.R R/kn_split_guard.R)
case "${step}" in
  tables) script=R/kn_d5_make_tables.R; dmem=16G; own=(R/kn_d5_make_tables.R R/kn_measures.R) ;;
  calibration) script=R/kn_d5_calibration.R; dmem=32G; own=(R/kn_d5_calibration.R R/kn_d5_analysis_lib.R R/kn_measures.R) ;;
  modes) script=R/kn_d5_modes_analyse.R; dmem=32G; own=(R/kn_d5_modes_analyse.R R/kn_d5_modes.R R/kn_d5_analysis_lib.R) ;;
  *) echo "refused: unknown step ${step} (tables, calibration, modes)" >&2; exit 1 ;;
esac
own+=("${common[@]}" hpc/d5_job.sh hpc/d5_job_submit_Ver2.sh)
[[ -n "${mem}" ]] || mem="${dmem}"
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
joined="${args[*]:-}"
[[ -n "${joined}" || "${step}" == modes ]] || { echo "refused: no ARGS for ${step}" >&2; exit 1; }
[[ -z "${joined}" || "${joined}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: ARGS hold a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in "${args[@]+"${args[@]}"}"; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
argval() { local i; for (( i = 0; i < ${#args[@]}; i++ )); do [[ "${args[$i]}" == "$1" ]] && { echo "${args[$((i + 1))]:-}"; return; }; done; echo ""; }
first="${args[0]:-}"
case "${step}" in
  tables) [[ "${first}" =~ ^(check|cal|modes|d8)$ ]] || { echo "refused: tables needs check, cal, modes or d8 first" >&2; exit 1; } ;;
  calibration) [[ "${first}" =~ ^(analyse|freeze)$ ]] || { echo "refused: calibration needs analyse or freeze first" >&2; exit 1; }
               if [[ "${first}" == freeze ]]; then
                 [[ -n "$(argval --table)" && -n "$(argval --nd)" ]] || { echo "refused: freeze needs --table FILE and --nd FILE (F4)" >&2; exit 1; }
                 printf '%s\n' "${args[@]}" | grep -qx -- --partial && { echo "refused: freeze takes no --partial" >&2; exit 1; }
               fi ;;
esac
source "${here}/env.sh"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
dest="${KN_OUT}/d5"
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/d5_submissions "${dest}/log"
slog="log/d5_submissions/${stamp}__job_${step}.txt"
echo "# d5_job_submit ${stamp}: step ${step} (${script}), args: ${joined:-none}, memory ${mem}" > "${slog}"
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
tdir=results/run2/tables
case "${step}" in
  calibration) t="$(argval --table)"; check_manifest "${t:-${tdir}/tasks_d5_cal.tsv}" d5_tables_manifest_cal.tsv ;;
  modes) t="$(argval --default)"; check_manifest "${t:-${tdir}/tasks_d5_modes_default.tsv}" d5_tables_manifest_modes.tsv
         t="$(argval --forms)"; t="${t:-${tdir}/tasks_d5_modes_forms.tsv}"; [[ ! -f "${t}" ]] || check_manifest "${t}" d5_tables_manifest_d8.tsv ;;
esac
# ---- the L2 identity gate for the two readers of L2 records ----
if [[ "${step}" == calibration || "${step}" == modes ]]; then
  st_g=0; gate_out="$(bash hpc/d5_gate_check.sh "${KN_DIR}/lib_d5_l2" 2>&1)" || st_g=$?
  { echo "## hpc/d5_gate_check.sh"; echo "${gate_out}"; echo "exit ${st_g}"; } >> "${slog}"
  if [[ ${st_g} -ne 0 ]]; then echo "refused: the L2 identity gate does not pass (exit ${st_g}); see ${slog}" >&2; echo "${gate_out}" >&2; exit 1; fi
fi
# ---- rule 8: both static checks on the step's files ----
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
# Ver2 (fix round 2): R/kn_split_guard_check.R skips its own guard files by exact base name (.KSG_CHECK_SKIP); they are not
# counted as files that must be scanned. The list is read from the checker itself (one line, `.KSG_CHECK_SKIP <- c(...)`).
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
echo "## estimate: 1 job, memory ${mem}, time 12:00:00, cpu_hours at most 12 (one CPU)" >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn3_d5_${step}"
export KN_D5_ARGS="${joined}"   # through ALL, not in the --export list: a task list holds commas, which --export would split
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${dest}/log/${name}_%j.out" --error="${dest}/log/${name}_%j.err" \
  --export=ALL,KN_D5_STEP="${step}" "${KN_DIR}/hpc/d5_job.sh")
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime 12:00:00\n' "${job}" "${now_s}" "${step}" "${joined}" "${mem}" | tee -a log/d5_jobs.tsv >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a log/d5_jobs.tsv >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a log/d5_jobs.tsv >> "${slog}"
cat "${slog}"
