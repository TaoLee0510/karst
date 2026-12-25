#!/usr/bin/env bash
# One compute-node job of brief L2D_4.13s: R/kn_l2d_fc_itemS_diag.R (read-only diagnosis of stop S-4c, item S). New file; the settings
# (container call, library environment, split-guard check) are those of hpc/l2d_fc_job_Ver2.sh mode `tables`. Never run on a login node.
# Submit: sbatch --parsable --qos=xxlarge --time=12:00:00 --mem=64G --cpus-per-task=1 --job-name=kn2_l2d_s4c_diag --export=ALL hpc/l2d_fc_itemS_diag_job.sh
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
root="results_hpc/l2d/l2d_s4_20261219"; T="${root}/tables"
export APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"
unset APPTAINERENV_R_LIBS
unset APPTAINERENV_KN_E2_TEST_ENGINE_POP KN_E2_TEST_ENGINE_POP
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R R/kn_l2d_fc_itemS_diag.R 2>&1)" || st2=$?
echo "split-guard check: exit ${st2}"; echo "${out2}"
[[ ${st2} -eq 0 ]] || { echo "refused: the split-guard check failed" >&2; exit 1; }
echo "itemS diag job ${SLURM_JOB_ID:-local} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0
kn_rscript R/kn_l2d_fc_itemS_diag.R --l2d-root "${root}" --units-table "${T}/tasks_l2d_s4_fc_units.tsv" --truth-cells results/qualification/truth_invalid_cells.tsv --out "${root}/diag_itemS" || st=$?
echo "itemS diag job: exit ${st}"
exit "${st}"
