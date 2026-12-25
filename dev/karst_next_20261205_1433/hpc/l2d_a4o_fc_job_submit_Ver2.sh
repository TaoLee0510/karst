#!/usr/bin/env bash
# L2D-A4o fix1: Ver2 of l2d_a4o_fc_job_submit.sh (sha256 d0f527ee57b28d37b6cf319033147bccdf6ff616ffcb0175842d20c770531494), step L2D_A4_1.2a_fix after the audit log/L2D_A4_1.3a.md; every change against it is marked `L2D-A4o fix1` (one line, or a block).
# L2D-A4o change (begin; replaces lines 2-26 of the original)
# l2d_a4o_fc_job_submit_Ver2.sh -- submits one job of the forecast side of stage 1 of amendment 4 (line L2d) (hpc/l2d_a4o_fc_job_Ver2.sh runs it on a compute node; the login node only submits).   # L2D-A4o fix1
# A MARKED COPY of hpc/l2d_s6_fc_job_submit_Ver5.sh (sha256 e0a401b4bcc529e2ff92f361841f48bafb993bd67b0f9aef5d9ebb524ec415cf). Every change is marked `L2D-A4o change` (one line, or a block between
# `L2D-A4o change (begin ...)` and `L2D-A4o change (end)`); every other line is the original's. Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 6.3, 8.4.
#   bash hpc/l2d_a4o_fc_job_submit_Ver2.sh MODE --fc-label l2d_a4own_<date> [--mem TIER] [--time HH:MM:SS] --estimate TEXT [--dry-run] -- ARGS   # L2D-A4o fix1
#   MODE  make-fc (--s1-dir DIR --missing FILE) | make-probe | make-rerun | probe (--tasks T) | perfc | nodes (--s6-root DIR) | compare (--s6-root DIR --node-kinds FILE) | classify (--tasks T)
#   all paths relative to KN_DIR, characters [A-Za-z0-9_./,+-] only. probe and classify: this script writes the states and jobs files of the table into <label folder>/usage/ from log/L2d_a4/fc_jobs.tsv and sacct.
# --time at most 04:00:00 (default). qos xlarge through hpc/qos_xlarge_v2/sbatch, one add-hours monitor, an estimate line in log/L2D_hpc_estimates.md before sbatch. Nothing existing is overwritten. Job name kn2_l2d_a4o_fc_<MODE>.
# L2D-A4o change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
# L2D-A4o change (begin; added after line 29 of the original)
source "${here}/l2d_a4o_gate_Ver2.sh"   # L2D-A4o fix1
# L2D-A4o change (end)
# L2D-A4o change (begin; replaces lines 30-36 of the original)
usage="usage: l2d_a4o_fc_job_submit_Ver2.sh make-fc|make-probe|make-rerun|probe|perfc|nodes|compare|classify --fc-label l2d_a4own_<date> [--mem TIER] [--time HH:MM:SS] --estimate TEXT [--dry-run] -- ARGS"   # L2D-A4o fix1
mode="${1:?${usage}}"; shift
label=""; mem=""; dry=0; estimate=""; tl="04:00:00"
while [[ $# -gt 0 && "$1" != "--" ]]; do
  case "$1" in --fc-label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    --supersede|--force) echo "refused: ${1} (a label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;; esac
done
# L2D-A4o change (end)
[[ "${1:-}" == "--" ]] || { echo "refused: ARGS must follow -- (${usage})" >&2; exit 2; }
shift; args=("$@")
# L2D-A4o change (begin; replaces lines 39-40 of the original)
case "${mode}" in make-fc|make-probe|make-rerun|probe|perfc|nodes|compare|classify) ;; *) echo "refused: MODE ${mode} (${usage})" >&2; exit 1 ;; esac
[[ -n "${mem}" ]] || mem=16G
# L2D-A4o change (end)
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
# L2D-A4o change (begin; replaces lines 42-86 of the original)
l2d_a4o_label_ok "${label}" || { echo "refused: --fc-label must be l2d_a4own_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
l2d_a4o_time_ok "${tl}" || exit 1
joined="${args[*]:-}"
[[ "${joined}" =~ ^[A-Za-z0-9_./,+\ -]*$ ]] || { echo "refused: ARGS holding a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
for x in ${args[@]+"${args[@]}"}; do [[ "${x}" != /* && "${x}" != *..* ]] || { echo "refused: ARGS must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
# the ARGS of each mode
case "${mode}" in
  make-fc) allowed=(--s1-dir --missing); need=(--s1-dir --missing) ;;
  make-probe|make-rerun|perfc) allowed=(); need=() ;;
  probe|classify) allowed=(--tasks); need=(--tasks) ;;
  nodes) allowed=(--s6-root); need=(--s6-root) ;;
  compare) allowed=(--s6-root --node-kinds); need=(--s6-root --node-kinds) ;;
esac
declare -A val=()
for (( i = 0; i < ${#args[@]}; i++ )); do
  ok=0; for k in ${allowed[@]+"${allowed[@]}"}; do [[ "${args[$i]}" == "${k}" ]] && ok=1; done
  [[ ${ok} == 1 ]] || { echo "refused: unknown argument ${args[$i]} for MODE ${mode}" >&2; exit 1; }
  v="${args[$((i + 1))]:-}"; [[ -n "${v}" && "${v}" != --* ]] || { echo "refused: ${args[$i]} needs a value" >&2; exit 1; }
  val["${args[$i]}"]="${v}"; i=$((i + 1))
done
for k in ${need[@]+"${need[@]}"}; do [[ -n "${val[$k]:-}" ]] || { echo "refused: ${k} is required for MODE ${mode}" >&2; exit 1; }; done
# L2D-A4o change (end)
# L2D-A4o change (begin; replaces lines 87-90 of the original)
own=(R/kn_l2d_a4o_fc_lib.R R/kn_l2d_a4o_fc_plugins.R R/kn_l2d_a4o_fc_task.R R/kn_l2d_a4o_fc_make_tasks_Ver2.R R/kn_l2d_a4o_fc_checks_Ver2.R R/kn_l2d_a4o_tasks.R R/kn_l1e_fc_lib.R R/kn_run2_lib.R   # L2D-A4o fix1
     hpc/l2d_a4o_gate_Ver2.sh hpc/l2d_a4o_fc_job_submit_Ver2.sh hpc/l2d_a4o_fc_job_Ver2.sh)   # L2D-A4o fix1
# L2D-A4o change (end)
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
fc_out="${KN_DIR}/results_hpc/l2d/${label}"   # L2D-FC change
# L2D-A4o change (begin; replaces lines 94-96 of the original)
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_a4"; mkdir -p "${logd}/submissions" "${logd}/slurm" "${fc_out}"
slog="${logd}/submissions/${stamp}__fc_job.txt"
echo "# l2d_a4o_fc_job_submit ${stamp}: MODE ${mode}, label ${label}, ARGS ${joined}, memory ${mem}, time ${tl}" > "${slog}"
l2d_a4o_gate "${KN_DIR}" "${label}" code || { echo "refused: the code gate does not hold for job ${mode}" >&2; exit 1; }
# L2D-A4o change (end)
# L2D-A4o change (begin; replaces lines 97-107 of the original)
sfx=""; [[ -d "${fc_out}/rerun/forecasts" ]] && sfx="_after_rerun"
case "${mode}" in
  # nothing that exists is overwritten
  make-fc) for f in first rest alfak_dev alfak_main; do [[ ! -e "${fc_out}/tables/tasks_l2d_a4o_fc_${f}.tsv" ]] || { echo "refused: ${fc_out}/tables/tasks_l2d_a4o_fc_${f}.tsv exists (never overwritten)" >&2; exit 1; }; done ;;
  make-probe) [[ ! -e "${fc_out}/tables/tasks_l2d_a4o_fc_probe.tsv" ]] || { echo "refused: the probe task table exists (never overwritten)" >&2; exit 1; } ;;
  make-rerun) [[ ! -e "${fc_out}/tables/tasks_l2d_a4o_fc_rerun.tsv" ]] || { echo "refused: the one-more-run table exists (never overwritten)" >&2; exit 1; } ;;
  probe) [[ ! -e "${fc_out}/tables/l2d_a4o_fc_probe.tsv" ]] || { echo "refused: the probe table exists (never overwritten)" >&2; exit 1; } ;;
  perfc) [[ ! -e "${fc_out}/tables/l2d_a4o_fc_perfc.tsv" ]] || { echo "refused: the per-forecast table exists (never overwritten)" >&2; exit 1; } ;;
  nodes) [[ ! -e "${fc_out}/tables/l2d_a4o_fc_compare_nodes${sfx}.tsv" ]] || { echo "refused: the node list exists (never overwritten)" >&2; exit 1; } ;;
  compare) [[ ! -e "${fc_out}/tables/l2d_a4o_fc_compare${sfx}.tsv" ]] || { echo "refused: the comparison table exists (never overwritten)" >&2; exit 1; } ;;
esac
# L2D-A4o change (end)
# L2D-FC change: a value may be a folder (--s1-dir, --s3-dir, --e4-tables-dir); a file's sha256 is logged
# L2D-A4o change (begin; replaces lines 109-110 of the original)
for k in ${!val[@]}; do [[ -e "${val[$k]}" ]] || { echo "refused: the file or folder is missing: ${val[$k]}" >&2; exit 1; }; if [[ -f "${val[$k]}" ]]; then echo "# ${k} ${val[$k]} sha256 $(l2d_a4o_sha1 "${val[$k]}")" >> "${slog}"; else echo "# ${k} ${val[$k]} (folder)" >> "${slog}"; fi; done
# L2D-A4o change (end)
# ---- rule 8: both static checks. No R runs on the login node (HPC rule of 2026-12-13): scripts/kn_static_check.sh (perl) runs here; the split-guard check (R) runs as the first step
# L2D-A4o change (begin; replaces lines 112-112 of the original)
# of the compute-node job (hpc/l2d_a4o_fc_job_Ver2.sh), which stops before its mode if the check fails or scans too few files.   # L2D-A4o fix1
# L2D-A4o change (end)
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
# L2D-A4o change (begin; replaces lines 114-114 of the original)
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## split-guard check R/kn_split_guard_check.R: runs in the job (hpc/l2d_a4o_fc_job_Ver2.sh), not here"; } >> "${slog}"   # L2D-A4o fix1
# L2D-A4o change (end)
if [[ ${st1} -ne 0 ]]; then echo "refused: the static check failed; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
# L2D-A4o fix1 (begin; S1: the job carries the sha256 of the protocol file that it must check)
case "${mode}" in
  make-fc|make-probe) pset=fits ;;
  classify) pset=fc; [[ "${val[--tasks]##*/}" != tasks_l2d_a4o_fc_rerun.tsv ]] || pset=fc_rerun ;;
  *) pset=fc ;;
esac
pf="results_hpc/l2d/${label}/protocol_sha256_${pset}.txt"
[[ -s "${pf}" ]] || { echo "refused: ${pf} is missing (the protocol command of the ${pset} set comes first)" >&2; exit 1; }
export KN_PROTOCOL_SHA="$(l2d_a4o_sha1 "${pf}")"; echo "# protocol ${pf} sha256 ${KN_PROTOCOL_SHA}" >> "${slog}"
# L2D-A4o fix1 (end)
# L2D-A4o change (begin; replaces lines 116-116 of the original)
est_line="- ${stamp} kn2_l2d_a4o_fc_${mode}: 1 job (MODE ${mode}), memory ${mem}, wall time limit ${tl}, one CPU, CPU hours at most 4; ${estimate:-no estimate text given: write one before a real submission}"
# L2D-A4o change (end)
echo "## estimate: ${est_line#- }" >> "${slog}"   # L2D-FC change
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }   # L2D-FC change
echo "${est_line}" >> log/L2D_hpc_estimates.md   # L2D-FC change
# L2D-FC change (begin; probe and classify: the two usage files of the table, written from fc_jobs.tsv and sacct, a query of seconds)
# L2D-A4o change (begin; replaces lines 122-131 of the original)
if [[ "${mode}" == probe || "${mode}" == classify ]]; then
  mtab="${val[--tasks]}"
  case "${mtab}" in "results_hpc/l2d/${label}/tables/tasks_l2d_a4o_fc_"*.tsv) ;; *) echo "refused: --tasks must be results_hpc/l2d/${label}/tables/tasks_l2d_a4o_fc_<kind>.tsv" >&2; exit 1 ;; esac
  mdir="results_hpc/l2d/${label}/usage"; mkdir -p "${mdir}"; mstem="$(basename "${mtab}" .tsv)__${stamp}"
  awk -F'\t' -v t="${mtab}" '$3 == "array" && $4 == t { n++; printf "%s\t%s\t%d\n", $1, $6, n }' "${logd}/fc_jobs.tsv" > "${mdir}/${mstem}__jobs.txt"
  [[ -s "${mdir}/${mstem}__jobs.txt" ]] || { echo "refused: no array of ${mtab} in ${logd}/fc_jobs.tsv" >&2; exit 1; }
  SLURM_BITSTR_LEN=0 sacct -P -n -X -j "$(cut -f1 "${mdir}/${mstem}__jobs.txt" | paste -sd, -)" --format=JobID,State,ReqMem,ExitCode > "${mdir}/${mstem}__states.txt"
  args+=(--states "${mdir}/${mstem}__states.txt" --jobs "${mdir}/${mstem}__jobs.txt"); joined="${args[*]}"
  echo "# usage files: ${mdir}/${mstem}__states.txt ${mdir}/${mstem}__jobs.txt" >> "${slog}"
fi
# L2D-A4o change (end)
# L2D-FC change (end)
add_hours="$HOME"/submit_hourly_add_hours.sh
[[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
# L2D-A4o change (begin; replaces lines 135-136 of the original)
name="kn2_l2d_a4o_fc_${mode}"; wrap="${KN_DIR}/hpc/qos_xlarge_v2/sbatch"; [[ -x "${wrap}" ]] || { echo "refused: the sbatch wrapper ${wrap} is missing" >&2; exit 1; }
export KN_L2D_FC_OWN="${own[*]}" KN_L2D_FC_ARGS="${joined}" KN_L2D_FC_MODE="${mode}" KN_L2D_LABEL="${label}" KN_L2D_A4O_GATE_ONLY="" KN_SUPERSEDE=""          # through ALL, not in the --export list; the test switch and KN_SUPERSEDE reach no task
# L2D-A4o change (end)
# L2D-S6 change (begin; the sbatch call of stage 6: the job script)
# L2D-A4o change (begin; replaces lines 138-139 of the original)
job=$("${wrap}" --parsable --qos=xlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_a4o_fc_job_Ver2.sh")   # L2D-A4o fix1
# L2D-A4o change (end)
# L2D-S6 change (end)
now_s="$(date --iso-8601=seconds)"
# L2D-A4o change (begin; replaces lines 142-148 of the original)
printf '%s\t%s\tjob\t%s\t%s\tmem %s\ttime %s\tlabel %s\n' "${job}" "${now_s}" "${mode}" "${joined}" "${mem}" "${tl}" "${label}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"
if ! monitor=$(l2d_a4o_monitor "${wrap}" "${add_hours}" "${job}") || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  ${wrap} --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
# L2D-A4o change (end)
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC change
cat "${slog}"
