#!/usr/bin/env bash
# d4b_job_submit_Ver2.sh -- Ver2 of hpc/d4b_job_submit.sh (fix round 2, 2026-12-14; the old file is unchanged and stays on the HPC).
# Only change: the split-guard count compares "scanned" with the named R files minus those the checker skips by exact name
# (.KSG_CHECK_SKIP of R/kn_split_guard_check.R); the old rule refused every list that named R/kn_split_guard.R. The script
# names itself (this file) in its static-check list and usage.
# Submit one compute-node job of D4b-tab (step 1.5 of PLAN_Ver6 11.4; run in 1.7, 1.8, 1.10; PLAN 5 rule 8, 12). It only
# submits: the R work runs on a compute node (hpc/d4b_job.sh), never on a login node. Modelled on hpc/d4_tables_submit.sh.
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/d4b_job_submit_Ver2.sh STEP [--mem TIER] [--dry-run] -- ARGS..."'
#     STEP   tasks | score_table | free_check | tables (the R script of hpc/d4b_job.sh; ARGS are its arguments, relative
#            paths under KN_DIR, characters [A-Za-z0-9_./,+-] only)
#       tasks        ARGS: [--out DIR] [--check-only]                    (default memory 16G)
#       score_table  ARGS: --out DIR OL1B_TABLE BASELINE_TABLE D4_TABLE  (16G; OL1B_TABLE against d4b_tasks_manifest.tsv beside it)
#       free_check   ARGS: TABLE --label L [--tasks LIST]                (32G; TABLE against d4b_tasks_manifest.tsv; O-L1b gate)
#       tables       ARGS: TABLE CELLS --label L --free-check DIR [--allow-missing] [--check-only]   (128G as stage 2's table
#                    job; TABLE against d4b_score_tables_manifest.tsv; O-L1b gate; DIR = a free check over all rows whose
#                    verdict reads PASS, or INCOMPLETE with --allow-missing and no difference: A3 of log/D4b_A.md)
# Fix round 1 (log/D4b_A.md): A2 `tasks --` with no ARGS works (the maker's default --out); A3 the free-check verdict above.
#     --mem  memory tier (4G 8G 16G 32G 64G 128G 256G 512G 1000G); an OUT_OF_MEMORY job is resubmitted at the next tier
# One job (qos xxlarge, 12:00:00, one CPU) with one add-hours monitor (qos small, 3 days). Before it: the input table against
# its manifest; for free_check and tables the O-L1b identity gate (hpc/d2b_gate_check.sh exit 0) and a --label whose output
# folder does not exist; both static checks on the step's files (both exit 0, every R file scanned). Slurm output goes to
# DEST/log/ (DEST = <KN_OUT>/run2/d4b). The submission log log/d4b_submissions/<time>__<step>.txt and log/d4b_jobs.tsv hold the
# checks, the estimate and the job ids.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: d4b_job_submit_Ver2.sh STEP [--mem TIER] [--dry-run] -- ARGS..."
step="${1:?${usage}}"; shift
mem=""; dry=0
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in --mem) mem="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;; esac
done
[[ "${1:-}" == "--" ]] || { echo "refused: ARGS must follow -- (${usage})" >&2; exit 2; }
shift; args=("$@")
case "${step}" in
  tasks) script=R/kn_d4b_make_tasks.R; dmem=16G; own=(R/kn_d4b_make_tasks.R R/kn_d4b_tasks_lib.R) ;;
  score_table) script=R/kn_d4b_make_score_table.R; dmem=16G; own=(R/kn_d4b_make_score_table.R R/kn_d4b_score_lib.R R/kn_d4_score_lib.R) ;;
  free_check) script=R/kn_d4b_free_check.R; dmem=32G; own=(R/kn_d4b_free_check.R) ;;
  tables) script=R/kn_d4b_tables.R; dmem=128G; own=(R/kn_d4b_tables.R R/kn_d4b_table_lib.R R/kn_d4b_score_lib.R R/kn_d4_table_lib.R R/kn_d4_score_lib.R) ;;
  *) echo "refused: unknown step ${step} (tasks, score_table, free_check, tables)" >&2; exit 1 ;;
esac
own+=(R/kn_measures.R R/kn_run2_lib.R hpc/d4b_job.sh hpc/d4b_job_submit_Ver2.sh)
[[ -n "${mem}" ]] || mem="${dmem}"
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
joined="${args[*]:-}"
[[ -n "${joined}" || "${step}" == tasks ]] || { echo "refused: no ARGS for ${step}" >&2; exit 1; }
[[ -z "${joined}" || "${joined}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: ARGS hold a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in "${args[@]+"${args[@]}"}"; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
argval() { local i; for (( i = 0; i < ${#args[@]}; i++ )); do [[ "${args[$i]}" == "$1" ]] && { echo "${args[$((i + 1))]:-}"; return; }; done; echo ""; }
positional() { local i out=(); for (( i = 0; i < ${#args[@]}; i++ )); do case "${args[$i]}" in --label|--out|--tasks|--free-check) i=$((i + 1)) ;; --*) ;; *) out+=("${args[$i]}") ;; esac; done; echo "${out[@]+"${out[@]}"}"; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
dest="${KN_OUT}/run2/d4b"
stamp="$(date +%Y%m%dT%H%M%S)"; mkdir -p log/d4b_submissions "${dest}/log"
slog="log/d4b_submissions/${stamp}__${step}.txt"
echo "# d4b_job_submit ${stamp}: step ${step} (${script}), args: ${joined:-none}, memory ${mem}" > "${slog}"
# ---- the input table against its manifest ----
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
case "${step}" in
  score_table) [[ ${#pos[@]} -eq 3 ]] || { echo "refused: score_table needs OL1B_TABLE BASELINE_TABLE D4_TABLE" >&2; exit 1; }
               check_manifest "${pos[0]}" d4b_tasks_manifest.tsv; check_manifest "${pos[1]}" run2_tables_manifest.tsv; check_manifest "${pos[2]}" run2_tables_manifest.tsv ;;
  free_check)  [[ ${#pos[@]} -eq 1 ]] || { echo "refused: free_check needs one TABLE" >&2; exit 1; }
               check_manifest "${pos[0]}" d4b_tasks_manifest.tsv ;;
  tables)      [[ ${#pos[@]} -eq 2 ]] || { echo "refused: tables needs TABLE CELLS" >&2; exit 1; }
               check_manifest "${pos[0]}" d4b_score_tables_manifest.tsv; [[ -f "${pos[1]}" ]] || { echo "refused: no cells file ${pos[1]}" >&2; exit 1; } ;;
esac
# ---- a label whose folder does not exist (never overwritten) ----
if [[ "${step}" == free_check || "${step}" == tables ]]; then
  label="$(argval --label)"
  [[ "${label}" =~ ^[A-Za-z0-9_.-]+$ ]] || { echo "refused: ${step} needs --label NAME (letters, digits, _ . -)" >&2; exit 1; }
  sub="$([[ "${step}" == tables ]] && echo tables || echo free_check)"
  [[ ! -e "${dest}/${sub}/${label}" ]] || { echo "refused: ${dest}/${sub}/${label} exists (never overwritten)" >&2; exit 1; }
  # ---- A3: the tables need a free check of note 5.2 over all rows that found no difference ----
  if [[ "${step}" == tables ]] && ! printf '%s\n' "${args[@]}" | grep -qx -- --check-only; then
    fcd="$(argval --free-check)"
    [[ -n "${fcd}" && -f "${fcd}/free_check_verdict.txt" ]] || { echo "refused: tables needs --free-check DIR holding free_check_verdict.txt" >&2; exit 1; }
    fv="$(head -1 "${fcd}/free_check_verdict.txt")"; ft="$(sed -n 's/^tasks=//p' "${fcd}/free_check_verdict.txt")"
    fz=1; for k in mismatch acts_unknown not_comparable acts_differ; do [[ "$(sed -n "s/^${k}=//p" "${fcd}/free_check_verdict.txt")" == 0 ]] || fz=0; done
    allow=0; printf '%s\n' "${args[@]}" | grep -qx -- --allow-missing && allow=1
    { echo "# free check ${fcd}/free_check_verdict.txt sha256 $(sha256sum "${fcd}/free_check_verdict.txt" | awk '{print $1}'): ${fv}, tasks=${ft}"; } >> "${slog}"
    [[ "${ft}" == all && ( "${fv}" == PASS || ( "${fv}" == INCOMPLETE && ${allow} == 1 && ${fz} == 1 ) ) ]] || { echo "refused: the free check reads ${fv} (tasks=${ft}); the tables need PASS over all rows (A3)" >&2; exit 1; }
  fi
  # ---- the O-L1b identity gate (ruling 1 of log/D2b_A.md) ----
  st_g=0; gate_out="$(bash hpc/d2b_gate_check.sh 2>&1)" || st_g=$?
  { echo "## hpc/d2b_gate_check.sh"; echo "${gate_out}"; echo "exit ${st_g}"; } >> "${slog}"
  if [[ ${st_g} -ne 0 ]]; then echo "refused: the O-L1b identity gate does not pass (exit ${st_g}); see ${slog}" >&2; echo "${gate_out}" >&2; exit 1; fi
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
name="kn2_d4b_${step}"
export KN_D4B_ARGS="${joined}"   # through ALL, not in the --export list: a task list holds commas, which --export would split
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${dest}/log/${name}_%j.out" --error="${dest}/log/${name}_%j.err" \
  --export=ALL,KN_D4B_STEP="${step}" "${KN_DIR}/hpc/d4b_job.sh")
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime 12:00:00\n' "${job}" "${now_s}" "${step}" "${joined}" "${mem}" | tee -a log/d4b_jobs.tsv >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a log/d4b_jobs.tsv >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a log/d4b_jobs.tsv >> "${slog}"
cat "${slog}"
