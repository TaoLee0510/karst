#!/usr/bin/env bash
# One compute-node job of the independent recomputation (brief OL1E_F_7_recompute). Submit with
#   ssh <host> 'bash -lc "cd <study folder> && sbatch --qos=xxlarge --time=4:00:00 --mem=16G --cpus-per-task=1 --job-name=kn2_l1e_fc_recomp --output=log/l1e_fc/kn2_l1e_fc_recomp_%j.out --export=ALL,KN_RECOMP_MODE=--run hpc/l1e_fc_recompute.sh"'
# plus one add-hours monitor (qos small, 3 days). Never run on a login node.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
mode="${KN_RECOMP_MODE:?}"; [[ "${mode}" == --explore || "${mode}" == --run ]] || { echo "refused: mode ${mode}" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
fc="${KN_OUT}/run2/l1e_fc/l1e_fc_20261217b"
sdir="${fc}/score/score_20261217b"
odir="${fc}/score/recompute_20261217b"
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
if grep -qxF kn_l1e_fc_recompute.R <<< "${skip_list}"; then n_expected=0; else n_expected=1; fi
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R R/kn_l1e_fc_recompute.R 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
echo "split-guard check: exit ${st2}, scanned ${scanned:-?}, ${n_expected} must be scanned"; echo "${out2}"
if [[ ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: split-guard check" >&2; exit 1; fi
echo "recompute job ${SLURM_JOB_ID:-local} (${mode}) $(date '+%Y-%m-%dT%H:%M:%S%z') $(hostname)"
st=0; kn_rscript R/kn_l1e_fc_recompute.R "${mode}" --score-dir "${sdir}" --out-dir "${odir}" || st=$?
echo "recompute job: exit ${st}"
exit "${st}"
