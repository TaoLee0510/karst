#!/usr/bin/env bash
# trj_levels_tp.sh -- the compute-node job of step 6.1 part A (brief briefs/TRJ_6_1.md). Form of trj_local/step3_3b/est2_job.sh (not edited).
# Environment (--export=ALL from trj_levels_tp_submit.sh): KN_LV_OUT (relative, under trj_local/step6_1/), KN_LV_R (the R file to run).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:?}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_LV_OUT:?}"; : "${KN_LV_R:?}"
[[ "${KN_LV_OUT}" =~ ^trj_local/step6_1/[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: KN_LV_OUT" >&2; exit 1; }
[[ "${KN_LV_R}" =~ ^(R/kn_trj_levels_tp|trj_local/step6_1/[A-Za-z0-9_]+)\.R$ ]] || { echo "refused: KN_LV_R" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
unset APPTAINERENV_KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_TRJ_TEST APPTAINERENV_KN_TRJ_NBOOT APPTAINERENV_KN_E2_LOAD_SIM APPTAINERENV_KN_RUN2_DATASETS \
      APPTAINERENV_KN_RUN2_POPULATIONS APPTAINERENV_KN_RUN2_NODES
export APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"
r_paths=("${KN_LV_R}" R/kn_trj_score_lib.R R/kn_trj_lib.R R/kn_forecast_measures.R R/kn_measures.R R/kn_e2_lib.R R/kn_run2_lib.R R/kn_split_guard.R R/kn_guard.R R/kn_boot_guard.R)
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
[[ -n "${skip_list}" ]] || { echo "refused: cannot read .KSG_CHECK_SKIP from R/kn_split_guard_check.R" >&2; exit 1; }
n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done
n_expected=$(( ${#r_paths[@]} - n_skip ))
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
echo "split-guard check: exit ${st2}, scanned ${scanned:-?} R file(s), ${n_expected} must be scanned"; echo "${out2}"
if [[ ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: the split-guard check failed or scanned too few files" >&2; exit 1; fi
echo "levels job ${SLURM_JOB_ID:-local}: ${KN_LV_R} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript "${KN_LV_R}" "${KN_LV_OUT}" || st=$?
echo "levels job: exit ${st}"
exit "${st}"
