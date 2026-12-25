#!/usr/bin/env bash
# Ver3 of l2d_cpl_build_Ver2.sh (which is unchanged), fix round L2D_C.6afix of audit L2D_C.6a (changed lines carry `L2D_C.6afix`): the fifth folder lib_l2d_cpl_measure (the measure kernel, built once), a complete build is kept and not rebuilt, a partial folder is refused with its name.   # L2D_C.6afix
# Ver2 of l2d_cpl_build.sh (which is unchanged), fix round of step C.3 (L2D_C.3_fix): follows the form of hpc/l2d_s6_job_submit_Ver3.sh.
# Submit the build of the patched simulators and landscape library of stage C on the HPC (job kn2_l2d_cpl_build, qos xxlarge, one task).
# Run on the HPC login node through a login shell; it only submits, the build runs on a compute node (hpc/l2d_cpl_build_job_Ver2.sh):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_cpl_build_Ver3.sh --estimate TEXT [--mem TIER] [--time HH:MM:SS] [--dry-run]"'   # L2D_C.6afix
# Builds, in folders of their own under KN_DIR that are never overwritten (a complete build is kept; a partial one is refused):   # L2D_C.6afix
#   lib_l2d_cpl_code       the study's landscape code copied and patched (R/kn_l2d_cpl_landscape.patch)
#   lib_l2d_cpl_rvsim      the library built from it
#   lib_l2d_cpl_ref_code   the same copy WITHOUT the patch (the reference side of the old-path gate)
#   lib_l2d_cpl_ref_rvsim  the library built from it
#   lib_l2d_cpl_measure    the measure kernel of 2.2 (R/kn_l2d_cpl_measure.cpp) as the package cplmeasure, compiled once; the tables job and the qualification tasks load it   # L2D_C.6afix
# As s6's submitter: env.sh and the study-folder check (env.sh stops when KN_DIR is not the folder of these scripts), kn_load_hpc and kn_verify_sif,
# the static check of its own files (scripts/kn_static_check.sh and R/kn_split_guard_check.R) written to the submission log, --supersede and --force
# refused, KN_SUPERSEDE refused, the memory tier and the 12 h limit checked, an estimate line appended to log/L2D_hpc_estimates.md before sbatch, the
# add-hours monitor as COMMON gives it. Differences: no label (the library folders are the unit and are never overwritten), no gate files, one task.
# Suggested --estimate text (measured on the Mac, 2026-12-20: one build of rvsim 9 s, two builds 18 s; ten times that for the HPC and the container
# start still under 10 minutes, so about 0.2 CPU-h; memory: the compile of the largest source needs about 2 GB, 8G is the next tier that leaves room):
#   "2 builds of rvsim, expected 0.2 CPU-h, 8G"
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
l2d_cpl_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_cpl_build_Ver3.sh --estimate TEXT [--mem TIER] [--time HH:MM:SS] [--dry-run]"   # L2D_C.6afix
mem="8G"; tl="01:00:00"; estimate=""; dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    --supersede|--force) echo "refused: ${1} is not an option of stage C (a library folder is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a library folder of stage C is never overwritten)" >&2; exit 1; }
case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} )); (( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# state of one build: complete (the code folder holds BUILD.tsv, written last), absent, or partial (a build that did not finish)   # L2D_C.6afix
l2d_cpl_state() { local c="$1" l="${2:-}"; if [[ -f "${KN_DIR}/${c}/BUILD.tsv" && ( -z "${l}" || -d "${KN_DIR}/${l}/rvsim" ) ]]; then echo complete; elif [[ ! -e "${KN_DIR}/${c}" && ( -z "${l}" || ! -e "${KN_DIR}/${l}" ) ]]; then echo absent; else echo partial; fi; }   # L2D_C.6afix
s_ref="$(l2d_cpl_state lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim)"; s_new="$(l2d_cpl_state lib_l2d_cpl_code lib_l2d_cpl_rvsim)"; s_meas="$(l2d_cpl_state lib_l2d_cpl_measure)"   # L2D_C.6afix
if [[ "${s_ref}" == partial || "${s_new}" == partial || "${s_meas}" == partial ]]; then echo "refused: a partial folder of a failed or killed build exists (reference ${s_ref}, patched ${s_new}, measure ${s_meas}); remove it by hand (rm -r on the lib_l2d_cpl_* folders that have no BUILD.tsv) and submit again" >&2; exit 1; fi   # L2D_C.6afix
[[ "${s_ref}" == absent || "${s_new}" == absent || "${s_meas}" == absent ]] || { echo "refused: every build of stage C exists already (never overwritten)" >&2; exit 1; }   # L2D_C.6afix
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_cpl"; mkdir -p "${logd}/submissions" "${logd}/slurm"
slog="${logd}/submissions/${stamp}__build.txt"
echo "# l2d_cpl_build_Ver3 ${stamp}: memory ${mem}, time ${tl}, tasks 1; reference ${s_ref}, patched ${s_new}, measure ${s_meas}" > "${slog}"   # L2D_C.6afix
own=(R/kn_l2d_cpl_landscape.patch R/kn_l2d_cpl_patch_lib.R R/kn_l2d_cpl_build_Ver2.R R/kn_l2d_cpl_measure.cpp hpc/l2d_cpl_build_Ver3.sh hpc/l2d_cpl_build_job_Ver3.sh)   # L2D_C.6afix
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done; n_expected=$(( ${#r_paths[@]} - n_skip ))
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]}"; echo "${out2}"; echo "exit ${st2}"; echo "## scanned ${scanned:-?} R file(s); ${n_expected} must be scanned"; } >> "${slog}"
if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
cpu_est="at most $(( secs / 3600 )) (tasks x time limit)"
line="- ${stamp} kn2_l2d_cpl_build: 1 task(s), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est}; ${estimate:-no estimate text given: write one before a real submission}"
{ echo "## estimate: ${line#- }"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
echo "${line}" >> log/L2D_hpc_estimates.md
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
name="kn2_l2d_cpl_build"
job=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_cpl_build_job_Ver3.sh")   # L2D_C.6afix
now_s="$(date '+%Y-%m-%dT%H:%M:%S%z')"
printf '%s\t%s\tjob\tbuild\tmem %s\ttime %s\n' "${job}" "${now_s}" "${mem}" "${tl}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
  printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
  echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${job}" | tee -a "${logd}/jobs.tsv" >> "${slog}"
cat "${slog}"
