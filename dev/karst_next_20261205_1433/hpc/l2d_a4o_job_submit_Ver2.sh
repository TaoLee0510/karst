#!/usr/bin/env bash
# L2D-A4o fix1: Ver2 of l2d_a4o_job_submit.sh (sha256 f6df43f54833f830f335ce9bf84ce3ceb140fd229bb91a0c61b381e946403c9c), step L2D_A4_1.2a_fix after the audit log/L2D_A4_1.3a.md; every change against it is marked `L2D-A4o fix1` (one line, or a block).
# L2D-A4o change (begin; replaces lines 2-20 of the original)
# l2d_a4o_job_submit_Ver2.sh -- submits one job of stage 1 of amendment 4 (line L2d) that is not an array (hpc/l2d_a4o_job_Ver2.sh runs it on a compute node; the login node only submits).   # L2D-A4o fix1
# A MARKED COPY of hpc/l2d_s6_job_submit_Ver4.sh (sha256 e41f1850ff9ffab61bef147e77631bbec715da6739c677479ba9e667534e38c2). Every change is marked `L2D-A4o change` (one line, or a block between
# `L2D-A4o change (begin ...)` and `L2D-A4o change (end)`); every other line is the original's.
#   bash hpc/l2d_a4o_job_submit_Ver2.sh --job JOB --label l2d_a4own_<date> --mem TIER --estimate TEXT [--time HH:MM:SS] [--after JOBID] [--dry-run] -- ARGS   # L2D-A4o fix1
#   JOB    tasks | alfak | nodes | carryover | classify      (ARGS as hpc/l2d_a4o_job_Ver2.sh lists them; relative paths)   # L2D-A4o fix1
#   classify: ARGS is the fit table (results_hpc/l2d/<label>/tables/tasks_l2d_a4o_<first|rest|alfak_dev|alfak_main>.tsv) alone; this script writes the states and jobs files from log/L2d_a4/jobs.tsv and sacct into <label folder>/usage/.
# --time at most 04:00:00 (default). qos xlarge through hpc/qos_xlarge_v2/sbatch, one add-hours monitor, an estimate line in log/L2D_hpc_estimates.md before sbatch. Both static checks first. Nothing existing is overwritten. Job name kn2_l2d_a4o_<JOB>.
# L2D-A4o change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-A4o change (begin; replaces lines 23-64 of the original)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/l2d_a4o_gate_Ver2.sh"   # L2D-A4o fix1
# The gate-only mode: the test runs only the gate and exits with its status, before hpc/env.sh is sourced. It can only make this script stop earlier; under Slurm it is refused.
if [[ -n "${KN_L2D_A4O_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_A4O_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_A4O_GATE_ONLY}" == 1 ]]; then
    go_label=""; for ((go_i = 1; go_i < $#; go_i++)); do [[ "${!go_i}" == "--label" ]] && { go_j=$((go_i + 1)); go_label="${!go_j}"; }; done
    l2d_a4o_gate "$(cd "${here}/.." && pwd)" "${go_label}" code; exit $?
  fi
fi
# L2D-A4o change (end)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
# L2D-A4o change (begin; replaces lines 66-74 of the original)
usage="usage: l2d_a4o_job_submit_Ver2.sh --job JOB --label l2d_a4own_<date> --mem TIER --estimate TEXT [--time HH:MM:SS] [--after JOBID] [--dry-run] -- ARGS"   # L2D-A4o fix1
job_kind=""; label=""; mem=""; tl="04:00:00"; constraint=""; after=""; estimate=""; dry=0; array_list=""
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in
    --job) job_kind="${2:?}"; shift 2 ;; --label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;;
    --constraint) constraint="${2:?}"; shift 2 ;; --supersede|--force) echo "refused: ${1} is not an option of this step (a label is never overwritten)" >&2; exit 1 ;; --after) after="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
# L2D-A4o change (end)
[[ "${1:-}" == "--" ]] && shift
args=("$@")
# L2D-A4o change (begin; replaces lines 77-79 of the original)
case "${job_kind}" in tasks|alfak|nodes|carryover|classify) ;; *) echo "refused: --job ${job_kind:-<none>} (${usage})" >&2; exit 2 ;; esac
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
l2d_a4o_label_ok "${label}" || { echo "refused: --label must be l2d_a4own_<date> (${usage})" >&2; exit 1; }
# L2D-A4o change (end)
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem:-<none>} is not a tier" >&2; exit 1 ;; esac
# L2D-A4o change (begin; replaces lines 81-82 of the original)
l2d_a4o_time_ok "${tl}" || exit 1
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]]
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} ))
# L2D-A4o change (end)
[[ -z "${after}" || "${after}" =~ ^[0-9]+$ ]] || { echo "refused: --after needs a job id" >&2; exit 1; }
re_con='^[A-Za-z0-9_.|&-]*$'; [[ "${constraint}" =~ ${re_con} ]] || { echo "refused: --constraint holds a character outside [A-Za-z0-9_.|&-]" >&2; exit 1; }
[[ "${array_list}" != *%* ]] || { echo "refused: a % throttle in --array (no throttle)" >&2; exit 1; }
# L2D-A4o change (begin; replaces lines 86-88 of the original)
[[ -z "${array_list}" ]] || { echo "refused: this step has no job array" >&2; exit 1; }
# L2D-A4o change (end)
joined="${args[*]:-}"
re_args='^[A-Za-z0-9_./,+ -]*$'; [[ "${joined}" =~ ${re_args} ]] || { echo "refused: ARGS hold a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in ${args[@]+"${args[@]}"}; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
for x in ${args[@]+"${args[@]}"}; do case "${x}" in --out|--l2d-root|--part|--index|--supersede|--force) echo "refused: ${x} is fixed or refused by the job script" >&2; exit 1 ;; esac; done   # L2D-S6 change
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
n_tasks=1; [[ -n "${array_list}" ]] && n_tasks="$(expand_list "${array_list}" | sort -u | wc -l | tr -d ' ')"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-A4o change (begin; replaces lines 97-100 of the original)
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_a4"; mkdir -p "${logd}/submissions" "${logd}/slurm" "results_hpc/l2d/${label}/tables"
slog="${logd}/submissions/${stamp}__${job_kind}.txt"
echo "# l2d_a4o_job_submit ${stamp}: --job ${job_kind} --label ${label} ${joined}, memory ${mem}, time ${tl}, constraint ${constraint:-none}" > "${slog}"
# L2D-A4o change (end)
# L2D-A4o change (begin; replaces lines 101-112 of the original)
# job `classify`: the two text files of the table (one array line of jobs.tsv per row: <array job id> TAB <offset> TAB <order>; the states of those arrays from sacct, a query of seconds)
if [[ "${job_kind}" == classify ]]; then
  mtab="${args[0]:-}"; case "${mtab}" in "results_hpc/l2d/${label}/tables/tasks_l2d_a4o_first.tsv"|"results_hpc/l2d/${label}/tables/tasks_l2d_a4o_rest.tsv"|"results_hpc/l2d/${label}/tables/tasks_l2d_a4o_alfak_dev.tsv"|"results_hpc/l2d/${label}/tables/tasks_l2d_a4o_alfak_main.tsv") ;; *) echo "refused: job classify needs the fit table results_hpc/l2d/${label}/tables/tasks_l2d_a4o_<first|rest|alfak_dev|alfak_main>.tsv" >&2; exit 1 ;; esac
  [[ ${#args[@]} -eq 1 ]] || { echo "refused: job classify takes the table alone" >&2; exit 1; }
  mdir="results_hpc/l2d/${label}/usage"; mkdir -p "${mdir}"; mstem="$(basename "${mtab}" .tsv)__${stamp}"
  awk -F'\t' -v t="${mtab}" '$3 == "array" && $4 == t { n++; printf "%s\t%s\t%d\n", $1, $5, n }' "${logd}/jobs.tsv" > "${mdir}/${mstem}__jobs.txt"
  [[ -s "${mdir}/${mstem}__jobs.txt" ]] || { echo "refused: no array of ${mtab} in ${logd}/jobs.tsv" >&2; exit 1; }
  SLURM_BITSTR_LEN=0 sacct -P -n -X -j "$(cut -f1 "${mdir}/${mstem}__jobs.txt" | paste -sd, -)" --format=JobID,State,ReqMem,ExitCode > "${mdir}/${mstem}__states.txt"
  args=(--tasks "${mtab}" --states "${mdir}/${mstem}__states.txt" --jobs "${mdir}/${mstem}__jobs.txt"); joined="${args[*]}"
  echo "# job classify arguments: ${joined}" >> "${slog}"
fi
# nothing that exists is overwritten (the R scripts refuse too where they write once)
tdir="results_hpc/l2d/${label}/tables"
case "${job_kind}" in
  tasks) for f in tasks_l2d_a4o_first.tsv tasks_l2d_a4o_rest.tsv run2_tables_manifest.tsv; do [[ ! -e "${tdir}/${f}" ]] || { echo "refused: ${tdir}/${f} exists (never overwritten)" >&2; exit 1; }; done ;;
  alfak) for f in tasks_l2d_a4o_alfak_dev.tsv tasks_l2d_a4o_alfak_main.tsv run2_alfak_manifest.tsv; do [[ ! -e "${tdir}/${f}" ]] || { echo "refused: ${tdir}/${f} exists (never overwritten)" >&2; exit 1; }; done ;;
  nodes) [[ ! -e "${tdir}/l2d_a4o_carry_nodes.tsv" ]] || { echo "refused: ${tdir}/l2d_a4o_carry_nodes.tsv exists (never overwritten)" >&2; exit 1; } ;;
  carryover) [[ ! -e "${tdir}/l2d_a4o_carryover.tsv" ]] || { echo "refused: ${tdir}/l2d_a4o_carryover.tsv exists (never overwritten)" >&2; exit 1; } ;;
esac
# L2D-A4o change (end)
# L2D-A4o change (begin; replaces lines 113-117 of the original)
own=(R/kn_l2d_a4o_plugins_Ver2.R R/kn_l2d_a4o_checks_Ver2.R R/kn_l2d_a4o_tasks.R R/kn_run2_lib.R R/kn_measures.R hpc/l2d_a4o_gate_Ver2.sh hpc/l2d_a4o_job_Ver2.sh hpc/l2d_a4o_job_submit_Ver2.sh)   # L2D-A4o fix1
# L2D-A4o change (end)
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done; n_expected=$(( ${#r_paths[@]} - n_skip ))
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; echo "${out2}"; echo "exit ${st2}"; echo "## scanned ${scanned:-?} R file(s); ${n_expected} must be scanned"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
# L2D-A4o change (begin; replaces lines 126-131 of the original)
# the code gate at submission
l2d_a4o_gate "${KN_DIR}" "${label}" code || { echo "refused: the code gate does not hold for job ${job_kind}" >&2; exit 1; }
# L2D-A4o change (end)
# L2D-A4o fix1 (begin; S1: the jobs after the protocol file of the fits carry its sha256)
export KN_PROTOCOL_SHA=""
case "${job_kind}" in nodes|carryover|classify)
  pf="results_hpc/l2d/${label}/protocol_sha256_fits.txt"
  [[ -s "${pf}" ]] || { echo "refused: ${pf} is missing (hpc/l2d_a4o_submit_Ver2.sh protocol --label ${label})" >&2; exit 1; }
  KN_PROTOCOL_SHA="$(l2d_a4o_sha1 "${pf}")"; echo "# protocol ${pf} sha256 ${KN_PROTOCOL_SHA}" >> "${slog}" ;;
esac
# L2D-A4o fix1 (end)
cpu_est="at most $(( n_tasks * secs / 3600 )) (tasks x time limit)"
# L2D-A4o change (begin; replaces lines 133-133 of the original)
line="- ${stamp} kn2_l2d_a4o_${job_kind}: ${n_tasks} task(s), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"
# L2D-A4o change (end)
{ echo "## estimate: ${line#- }"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
# L2D-A4o change (begin; replaces lines 139-139 of the original)
name="kn2_l2d_a4o_${job_kind}"; wrap="${KN_DIR}/hpc/qos_xlarge_v2/sbatch"; [[ -x "${wrap}" ]] || { echo "refused: the sbatch wrapper ${wrap} is missing" >&2; exit 1; }
# L2D-A4o change (end)
# L2D-A4o change (begin; replaces lines 140-142 of the original)
export KN_L2D_JOB="${job_kind}" KN_L2D_LABEL="${label}" KN_L2D_ARGS="${joined}" KN_L2D_A4O_GATE_ONLY="" KN_SUPERSEDE=""          # through ALL, not in the --export list; the test switch and KN_SUPERSEDE reach no task
# L2D-A4o change (end)
arr=(); [[ -n "${array_list}" ]] && arr=(--array="${array_list}")
con=(); [[ -n "${constraint}" ]] && con=(--constraint="${constraint}")
dep=(); [[ -n "${after}" ]] && dep=(--dependency="afterok:${after}")
# L2D-A4o change (begin; replaces lines 146-149 of the original)
job=$("${wrap}" --parsable --qos=xlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" ${arr[@]+"${arr[@]}"} ${con[@]+"${con[@]}"} ${dep[@]+"${dep[@]}"} \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_a4o_job_Ver2.sh")   # L2D-A4o fix1
# L2D-A4o change (end)
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime %s\n' "${job}" "${now_s}" "${job_kind}" "${joined}" "${mem}" "${tl}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
# L2D-A4o change (begin; replaces lines 152-157 of the original)
if ! monitor=$(l2d_a4o_monitor "${wrap}" "${add_hours}" "${job}") || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  ${wrap} --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
# L2D-A4o change (end)
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
cat "${slog}"
