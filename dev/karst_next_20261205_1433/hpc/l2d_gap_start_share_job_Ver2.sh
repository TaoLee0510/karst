#!/usr/bin/env bash
# l2d_gap_start_share_job_Ver2.sh -- plan L2d-GAP, step 0.1 addition: one compute-node job that runs R/kn_l2d_gap_start_share_Ver2.R (reads records, writes counts; no engine, no score, no fit).
# The first version (hpc/l2d_gap_start_share_job.sh) stays. One task, 1 CPU, 16G, qos xxlarge, 12 h at most, job name kn2_l2d_gap_share2, its own add-hours monitor (qos small, 3 days).
#   Submit (login node; submits only, no R there):
#     ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_gap_start_share_job_Ver2.sh --submit [--dry-run]"'
#   Output: results_hpc/l2d/l2d_gap_20261224/start_share_v2 (never overwritten).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
own=(R/kn_l2d_gap_start_share_Ver2.R hpc/l2d_gap_start_share_job_Ver2.sh R/kn_l2d_gap_start_share.R)
name="kn2_l2d_gap_share2"
out="results_hpc/l2d/l2d_gap_20261224/start_share_v2"

if [[ "${1:-}" == "--submit" ]]; then
  dry=0; [[ "${2:-}" == "--dry-run" ]] && dry=1
  kn_load_hpc; kn_verify_sif
  cd "${KN_DIR}"
  [[ ! -e "${out}/gap_counts.tsv" ]] || { echo "refused: ${out} has its tables (never overwritten)" >&2; exit 1; }
  add_hours="$HOME"/submit_hourly_add_hours.sh
  [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor is missing" >&2; exit 1; }
  stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_gap_share"; mkdir -p "${logd}/submissions" "${logd}/slurm"
  slog="${logd}/submissions/${stamp}__share_v2.txt"
  { echo "# l2d_gap_start_share_job_Ver2 --submit ${stamp}"; sha256sum "${own[@]}"; bash scripts/kn_static_check.sh "${own[@]}"; } > "${slog}" 2>&1 || { echo "refused: the static check failed; see ${slog}" >&2; cat "${slog}" >&2; exit 1; }
  if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
  job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem=16G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" \
    --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_gap_start_share_job_Ver2.sh")
  echo "job ${job} ${name} mem 16G time 12:00:00" >> "${slog}"
  if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${monitor}" ]]; then
    echo "monitor FAILED of ${job}" >> "${slog}"; cat "${slog}"
    echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted." >&2; exit 3
  fi
  echo "monitor ${monitor} of ${job}" >> "${slog}"; cat "${slog}"
  exit 0
fi

# ---- the job ----
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
unset APPTAINERENV_R_LIBS                                  # no stage library, whatever the submitting shell had
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R R/kn_l2d_gap_start_share_Ver2.R 2>&1)" || st2=$?
echo "split-guard check: exit ${st2}"; echo "${out2}"
[[ ${st2} -eq 0 && "${out2}" == *"scanned 1 R file"* ]] || { echo "refused: the split-guard check failed or did not scan the file" >&2; exit 1; }
echo "l2d_gap share v2 job ${SLURM_JOB_ID:-local}: R/kn_l2d_gap_start_share_Ver2.R --out ${out} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
sha256sum "${own[@]}"
st=0; kn_rscript R/kn_l2d_gap_start_share_Ver2.R --out "${out}" || st=$?
echo "l2d_gap share v2 job: exit ${st}"
exit "${st}"
