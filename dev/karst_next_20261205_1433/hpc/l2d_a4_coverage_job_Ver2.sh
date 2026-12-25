#!/usr/bin/env bash
# L2D_A4_1.1 fix1: Ver2 of hpc/l2d_a4_coverage_job.sh (unchanged; sha256 09b7d67aef5204cd1d9828959dcfb45c1eabe2065a09a2a68ea7b3c01fa919d1): it runs R/kn_l2d_a4_coverage_Ver2.R. Changed lines are marked.
# l2d_a4_coverage_job.sh -- line L2d, Amendment 4 step 1.1: one compute-node job that runs R/kn_l2d_a4_coverage_Ver2.R (reads records, writes counts; no engine, no score).   # L2D_A4_1.1 fix1
# One task, 1 CPU, qos xlarge through hpc/qos_xlarge_v2/sbatch, 4 hours at most, job name kn2_l2d_a4o_cov, its own add-hours monitor (qos small, 3 days).
#   Submit (login node; submits only, no R there):
#     ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_a4_coverage_job_Ver2.sh --submit l2d_a4own_<date> [--dry-run]"'   # L2D_A4_1.1 fix1
#   As a job (by the submit step, not by hand): KN_L2D_A4_LABEL names the label; OUT = results_hpc/l2d/<label>/coverage (never overwritten).
# Environment: package E's forecast environment, as stage 4's presence job (hpc/l2d_fc_job_Ver3.sh): the image, no stage library on the library path. The script
# reads records only and loads no alfakR; it takes the two alfak library folders' files from disk (lib_alfak_main_4ad82b0, lib_alfak_dev_f93b2d2).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
own=(R/kn_l2d_a4_coverage_Ver2.R hpc/l2d_a4_coverage_job_Ver2.sh)   # L2D_A4_1.1 fix1
name="kn2_l2d_a4o_cov"
label_re='^l2d_a4own_[0-9]{8}$'

if [[ "${1:-}" == "--submit" ]]; then
  label="${2:-}"; dry=0; [[ "${3:-}" == "--dry-run" ]] && dry=1
  [[ "${label}" =~ ${label_re} ]] || { echo "refused: the label must be l2d_a4own_<yyyymmdd>" >&2; exit 1; }
  kn_load_hpc; kn_verify_sif
  cd "${KN_DIR}"
  out="results_hpc/l2d/${label}/coverage"
  [[ ! -e "${out}/a4_cov_rows.tsv" ]] || { echo "refused: ${out} has its tables (never overwritten)" >&2; exit 1; }
  wrap="${KN_DIR}/hpc/qos_xlarge_v2/sbatch"
  add_hours="$HOME"/submit_hourly_add_hours.sh
  [[ -x "${wrap}" && -f "${add_hours}" ]] || { echo "refused: the sbatch wrapper or the add-hours monitor is missing" >&2; exit 1; }
  stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_a4"; mkdir -p "${logd}/submissions" "${logd}/slurm"
  slog="${logd}/submissions/${stamp}__cov.txt"
  { echo "# l2d_a4_coverage_job --submit ${stamp}: label ${label}"; sha256sum "${own[@]}"; bash scripts/kn_static_check.sh "${own[@]}"; } > "${slog}" 2>&1 || { echo "refused: the static check failed; see ${slog}" >&2; cat "${slog}" >&2; exit 1; }
  if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
  export KN_L2D_A4_LABEL="${label}"
  job=$("${wrap}" --parsable --qos=xlarge --time=04:00:00 --mem=16G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
    --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_a4_coverage_job_Ver2.sh")   # L2D_A4_1.1 fix1
  echo "job ${job} ${name} mem 16G time 04:00:00" >> "${slog}"
  if ! monitor=$("${wrap}" --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
    echo "monitor FAILED of ${job}" >> "${slog}"; cat "${slog}"
    echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted." >&2; exit 3
  fi
  echo "monitor ${monitor} of ${job}" >> "${slog}"; cat "${slog}"
  exit 0
fi

# ---- the job ----
: "${KN_L2D_A4_LABEL:?}"
[[ "${KN_L2D_A4_LABEL}" =~ ${label_re} ]] || { echo "refused: the label must be l2d_a4own_<yyyymmdd>" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
unset APPTAINERENV_R_LIBS                                  # no stage library, whatever the submitting shell had
export APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"
# the split-guard check of the job's R file (no R runs on a login node): it must scan the file and pass
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R R/kn_l2d_a4_coverage_Ver2.R 2>&1)" || st2=$?   # L2D_A4_1.1 fix1
echo "split-guard check: exit ${st2}"; echo "${out2}"
[[ ${st2} -eq 0 && "${out2}" == *"scanned 1 R file"* ]] || { echo "refused: the split-guard check failed or did not scan the file" >&2; exit 1; }
args=(--out "results_hpc/l2d/${KN_L2D_A4_LABEL}/coverage")
echo "l2d_a4 coverage job ${SLURM_JOB_ID:-local}: R/kn_l2d_a4_coverage_Ver2.R ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"   # L2D_A4_1.1 fix1
st=0; kn_rscript R/kn_l2d_a4_coverage_Ver2.R "${args[@]}" || st=$?   # L2D_A4_1.1 fix1
echo "l2d_a4 coverage job: exit ${st}"
exit "${st}"
