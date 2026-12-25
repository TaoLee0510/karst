#!/usr/bin/env bash
# L2D_4.15d: one read-only diagnosis job (R/kn_l2d_s4_diag415.R): four-way comparison of D_wide, ratio_high, the position table and Fig. 2d
# (scorer's functions vs 4.14's functions, full-precision vs 12-digit-rounded unit records). Writes only <root>/diag_415/. Submitted by hand:
#   sbatch --parsable --qos=xxlarge --time=12:00:00 --mem=64G --cpus-per-task=1 --exclude="$KN_EXCLUDE" --job-name=kn2_l2d_s4c_diag415 \
#     --output=<KN_DIR>/log/L2d_s4/slurm/kn2_l2d_s4c_diag415_%j.out --error=<same>_%j.err --export=ALL <KN_DIR>/hpc/l2d_s4_diag415_job.sh
# Same memory (64G), one CPU, qos and image as job 25518287 (kn2_l2d_fc_tables). Runs in the image; the login node only submits.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
root="results_hpc/l2d/l2d_s4_20261219"
export APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"
unset APPTAINERENV_R_LIBS             # as the forecast scoring job: no stage library
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R R/kn_l2d_s4_diag415.R 2>&1)" || st2=$?
echo "split-guard check: exit ${st2}"; echo "${out2}"
[[ ${st2} -eq 0 ]] || { echo "refused: the split-guard check failed" >&2; exit 1; }
echo "diag415 job ${SLURM_JOB_ID:-local}: R/kn_l2d_s4_diag415.R ${root} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript R/kn_l2d_s4_diag415.R "${root}" || st=$?
echo "diag415 job: exit ${st}"
exit "${st}"
