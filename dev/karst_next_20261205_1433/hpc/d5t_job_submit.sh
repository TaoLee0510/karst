#!/usr/bin/env bash
# Submit one compute-node job of D5-tab (step 2.6a of PLAN_Ver6 11.4; run in step 2.6 and 2.7; PLAN 5 rule 8, 12, and the HPC
# login-node rule of 2026-12-13). It only submits: the R work runs on a compute node (hpc/d5t_job.sh), never on a login node.
# Built like hpc/d4b_job_submit_Ver2.sh (with its fix round 2: the split-guard count leaves out the files the checker skips by
# exact name, read from .KSG_CHECK_SKIP of R/kn_split_guard_check.R).
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/d5t_job_submit.sh STEP [--mem TIER] [--dry-run] -- ARGS..."'
#     STEP   (ARGS are the R script's arguments, relative paths under KN_DIR, characters [A-Za-z0-9_./,+-] only)
#       d8_tasks     R/kn_d5_make_tables_Ver2.R   ARGS: d8 [--out DIR]                                     (16G)
#                    the D8 task tables; refused here unless design/D5_L2_calibration.tsv and design/D5_L2_ledger_tie.txt
#                    exist (the R script checks the tie itself and writes nothing when it does not hold)
#       score_table  R/kn_d5t_make_score_table.R  ARGS: --stage cal|d8|de8 --out DIR TABLE...                (16G)
#                    every TABLE against the manifest beside it (tasks_d5_cal.tsv: d5_tables_manifest_cal.tsv; tasks_d5_d8.tsv
#                    and tasks_d5_d8_ref.tsv: d5_tables_manifest_d8.tsv; tasks_run2_fit_*.tsv: run2_tables_manifest.tsv; any
#                    other (the DE8 tables): d5_tables_manifest_de8.tsv)
#       check        R/kn_d5t_check.R             ARGS: TABLE --label L                                     (32G; L2 gate)
#                    TABLE against d5t_score_tables_manifest_<stage>.tsv beside it
#       tables       R/kn_d5t_tables.R            ARGS: nd|d8|de8 TABLE CELLS --label L [--free-check DIR] [--modes DIR]
#                                                       [--d8 DIR] [--allow-missing] [--check-only]          (128G; L2 gate)
#                    TABLE against its manifest; for d8 and de8 the free check's verdict must read PASS (or INCOMPLETE with
#                    --allow-missing and no failure) before the job is submitted
#     --mem  memory tier (4G 8G 16G 32G 64G 128G 256G 512G 1000G); an OUT_OF_MEMORY job is resubmitted at the next tier
# One job (qos xxlarge, 12:00:00, one CPU) with one add-hours monitor (qos small, 3 days). Refused when a test hook is set
# (KN_D5T_ROOT, KN_D5_DESIGN_ROOT, KN_D5_IDENTITY_JOB, with their APPTAINERENV_ / SINGULARITYENV_ forms). Before the job: the
# input tables against their manifests; for check and tables the L2 identity gate (hpc/d5_gate_check.sh exit 0) and a --label
# whose output folder does not exist; both static checks on the step's files (both exit 0, every R file scanned). Slurm output
# goes to DEST/log/ (DEST = <KN_OUT>/run2/d5t). The submission log log/d5t_submissions/<time>__<step>.txt and log/d5t_jobs.tsv
# hold the checks, the estimate and the job ids.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
for v in KN_D5T_ROOT KN_D5_DESIGN_ROOT KN_D5_IDENTITY_JOB; do for p in "" APPTAINERENV_ SINGULARITYENV_; do
  n="${p}${v}"; [[ -z "${!n:-}" ]] || { echo "refused: ${n} is set (a test hook; unset it)" >&2; exit 1; }
done; done
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
usage="usage: d5t_job_submit.sh STEP [--mem TIER] [--dry-run] -- ARGS..."
step="${1:?${usage}}"; shift
mem=""; dry=0
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in --mem) mem="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;; esac
done
[[ "${1:-}" == "--" ]] || { echo "refused: ARGS must follow -- (${usage})" >&2; exit 2; }
shift; args=("$@")
lib=(R/kn_run2_lib.R R/kn_measures.R R/kn_split_guard.R R/kn_d5t_score_lib.R R/kn_d4b_score_lib.R R/kn_d4_score_lib.R R/kn_e2_lib.R R/kn_d2_lib.R)   # fix round 1, A14 c
case "${step}" in
  d8_tasks) script=R/kn_d5_make_tables_Ver2.R; dmem=16G; own=(R/kn_d5_make_tables_Ver2.R R/kn_d5t_tie_lib.R R/kn_d5_lib.R R/kn_run2_lib.R R/kn_measures.R R/kn_split_guard.R R/kn_e2_lib.R R/kn_d2_lib.R) ;;
  score_table) script=R/kn_d5t_make_score_table.R; dmem=16G; own=(R/kn_d5t_make_score_table.R R/kn_d5t_tie_lib.R R/kn_d5_lib.R "${lib[@]}") ;;
  check) script=R/kn_d5t_check.R; dmem=32G; own=(R/kn_d5t_check.R R/kn_d5_analysis_lib.R "${lib[@]}") ;;
  tables) script=R/kn_d5t_tables.R; dmem=128G; own=(R/kn_d5t_tables.R R/kn_d5t_table_lib.R R/kn_d5t_tie_lib.R R/kn_d5_analysis_lib.R R/kn_d5_lib.R
                                                    R/kn_d4b_table_lib.R R/kn_d4_table_lib.R "${lib[@]}") ;;
  *) echo "refused: unknown step ${step} (d8_tasks, score_table, check, tables)" >&2; exit 1 ;;
esac
own+=(hpc/d5t_job.sh hpc/d5t_job_submit.sh)
[[ -n "${mem}" ]] || mem="${dmem}"
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
joined="${args[*]:-}"
[[ -n "${joined}" ]] || { echo "refused: no ARGS for ${step}" >&2; exit 1; }
[[ "${joined}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: ARGS hold a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in "${args[@]}"; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
argval() { local i; for (( i = 0; i < ${#args[@]}; i++ )); do [[ "${args[$i]}" == "$1" ]] && { echo "${args[$((i + 1))]:-}"; return; }; done; echo ""; }
hasflag() { printf '%s\n' "${args[@]}" | grep -qx -- "$1"; }
positional() { local i out=(); for (( i = 0; i < ${#args[@]}; i++ )); do case "${args[$i]}" in --label|--out|--stage|--free-check|--modes|--d8) i=$((i + 1)) ;; --*) ;; *) out+=("${args[$i]}") ;; esac; done; echo "${out[@]+"${out[@]}"}"; }
source "${here}/env.sh"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
dest="${KN_OUT}/run2/d5t"
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/d5t_submissions "${dest}/log"
slog="log/d5t_submissions/${stamp}__${step}.txt"
echo "# d5t_job_submit ${stamp}: step ${step} (${script}), args: ${joined}, memory ${mem}" > "${slog}"
pos=(); pstr="$(positional)"; [[ -z "${pstr}" ]] || read -r -a pos <<< "${pstr}"
check_manifest() {   # TABLE MANIFEST_NAME
  local t="$1" m; m="$(dirname "$1")/$2"
  [[ -f "${t}" ]] || { echo "refused: the table is missing: ${t}" >&2; exit 1; }
  [[ -f "${m}" ]] || { echo "refused: no manifest ${m}" >&2; exit 1; }
  local ts ms; ts="$(sha256sum "${t}" | awk '{print $1}')"
  ms="$(awk -F'\t' -v b="$(basename "${t}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${m}" | head -1)"
  [[ -n "${ms}" && "${ms}" == "${ts}" ]] || { echo "refused: ${t} is not the manifest's output (sha256 ${ts}, manifest ${ms:-none})" >&2; exit 1; }
  echo "# table ${t} sha256 ${ts} = manifest ${m}" >> "${slog}"
}
stage_of_table() { sed -n 's/^tasks_d5t_score_\(cal\|d8\|de8\)\.tsv$/\1/p' <<< "$(basename "$1")"; }
case "${step}" in
  d8_tasks)
    [[ "${args[0]}" == d8 ]] || { echo "refused: d8_tasks runs the stage d8 only" >&2; exit 1; }
    for f in design/D5_L2_calibration.tsv design/D5_L2_ledger_tie.txt; do
      [[ -f "${f}" ]] || { echo "refused: ${f} is missing (the freeze, then the main session's ledger rows and tie come first)" >&2; exit 1; }
      echo "# ${f} sha256 $(sha256sum "${f}" | awk '{print $1}')" >> "${slog}"
    done ;;
  score_table)
    [[ "$(argval --stage)" =~ ^(cal|d8|de8)$ ]] || { echo "refused: score_table needs --stage cal|d8|de8" >&2; exit 1; }
    [[ -n "$(argval --out)" ]] || { echo "refused: score_table needs --out DIR" >&2; exit 1; }
    [[ ${#pos[@]} -ge 2 ]] || { echo "refused: score_table needs the fit tables" >&2; exit 1; }
    for t in "${pos[@]}"; do
      case "$(basename "${t}")" in
        tasks_d5_cal.tsv) check_manifest "${t}" d5_tables_manifest_cal.tsv ;;
        tasks_d5_d8.tsv|tasks_d5_d8_ref.tsv) check_manifest "${t}" d5_tables_manifest_d8.tsv ;;
        tasks_run2_fit_baseline.tsv|tasks_run2_fit_d4.tsv) check_manifest "${t}" run2_tables_manifest.tsv ;;
        *) check_manifest "${t}" d5_tables_manifest_de8.tsv ;;
      esac
    done ;;
  check|tables)
    t="$([[ "${step}" == check ]] && echo "${pos[0]:-}" || echo "${pos[1]:-}")"
    s="$(stage_of_table "${t}")"; [[ -n "${s}" ]] || { echo "refused: ${t} is not a D5-tab score table (tasks_d5t_score_<stage>.tsv)" >&2; exit 1; }
    check_manifest "${t}" "d5t_score_tables_manifest_${s}.tsv"
    if [[ "${step}" == tables ]]; then
      [[ "${pos[0]:-}" =~ ^(nd|d8|de8)$ ]] || { echo "refused: tables needs nd, d8 or de8 first" >&2; exit 1; }
      want="$(case "${pos[0]}" in nd) echo cal ;; *) echo "${pos[0]}" ;; esac)"
      [[ "${s}" == "${want}" ]] || { echo "refused: stage ${pos[0]} needs the score table of stage ${want}, not ${s}" >&2; exit 1; }
      [[ -f "${pos[2]:-}" ]] || { echo "refused: no truth cells file ${pos[2]:-}" >&2; exit 1; }
      if [[ "${pos[0]}" != nd ]] && ! hasflag --check-only; then
        fcd="$(argval --free-check)"
        [[ -n "${fcd}" && -f "${fcd}/free_check_verdict.txt" ]] || { echo "refused: tables ${pos[0]} needs --free-check DIR holding free_check_verdict.txt" >&2; exit 1; }
        [[ -n "$(argval --modes)" && -f "$(argval --modes)/d5_modes_verdict.tsv" ]] || { echo "refused: tables ${pos[0]} needs --modes DIR (R/kn_d5_modes_analyse.R)" >&2; exit 1; }
        [[ "${pos[0]}" != de8 || -n "$(argval --d8)" ]] || { echo "refused: tables de8 needs --d8 DIR" >&2; exit 1; }
        fv="$(head -1 "${fcd}/free_check_verdict.txt")"
        fz=1; for k in mismatch t1_differ t1_conflict; do [[ "$(sed -n "s/^${k}=//p" "${fcd}/free_check_verdict.txt")" == 0 ]] || fz=0; done
        echo "# free check ${fcd}/free_check_verdict.txt sha256 $(sha256sum "${fcd}/free_check_verdict.txt" | awk '{print $1}'): ${fv}" >> "${slog}"
        allow=0; if hasflag --allow-missing; then allow=1; fi
        fok=0; if [[ "${fv}" == PASS ]]; then fok=1; fi
        if [[ "${fv}" == INCOMPLETE && ${fz} == 1 && ${allow} == 1 ]]; then fok=1; fi
        [[ ${fok} == 1 ]] || { echo "refused: the free check reads ${fv}; the tables need PASS (or INCOMPLETE with --allow-missing and no failure)" >&2; exit 1; }
      fi
    fi
    label="$(argval --label)"
    [[ "${label}" =~ ^[A-Za-z0-9_.-]+$ ]] || { echo "refused: ${step} needs --label NAME (letters, digits, _ . -)" >&2; exit 1; }
    sub="$([[ "${step}" == check ]] && echo check || echo "tables_${pos[0]}")"
    [[ ! -e "${dest}/${sub}/${label}" ]] || { echo "refused: ${dest}/${sub}/${label} exists (never overwritten)" >&2; exit 1; }
    st_g=0; gate_out="$(bash hpc/d5_gate_check.sh "${KN_DIR}/lib_d5_l2" 2>&1)" || st_g=$?
    { echo "## hpc/d5_gate_check.sh"; echo "${gate_out}"; echo "exit ${st_g}"; } >> "${slog}"
    if [[ ${st_g} -ne 0 ]]; then echo "refused: the L2 identity gate does not pass (exit ${st_g}); see ${slog}" >&2; echo "${gate_out}" >&2; exit 1; fi ;;
esac
# ---- rule 8: both static checks on the step's files ----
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
echo "## estimate: 1 job, memory ${mem}, time 12:00:00, cpu_hours at most 12 (one CPU)" >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn3_d5t_${step}"
export KN_D5T_ARGS="${joined}"   # through ALL, not in the --export list: a list may hold commas, which --export would split
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${dest}/log/${name}_%j.out" --error="${dest}/log/${name}_%j.err" \
  --export=ALL,KN_D5T_STEP="${step}" "${KN_DIR}/hpc/d5t_job.sh")
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime 12:00:00\n' "${job}" "${now_s}" "${step}" "${joined}" "${mem}" | tee -a log/d5t_jobs.tsv >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a log/d5t_jobs.tsv >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a log/d5t_jobs.tsv >> "${slog}"
cat "${slog}"
