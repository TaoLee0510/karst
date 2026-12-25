#!/usr/bin/env bash
# trj_added_check.sh -- the compute-node job of step 7.2 (brief briefs/TRJ_7_2.md). Form of trj_local/step3_3b/est2_job.sh (not edited).
# Environment (--export=ALL from trj_added_check_submit.sh): KN_AC_OUT (relative, under trj_local/step7_2/), KN_AC_R (the R file to run).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:?}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_AC_OUT:?}"; : "${KN_AC_R:?}"
[[ "${KN_AC_OUT}" =~ ^trj_local/step7_2/[A-Za-z0-9_][A-Za-z0-9_.-]*$ ]] || { echo "refused: KN_AC_OUT" >&2; exit 1; }
[[ "${KN_AC_R}" =~ ^(R/kn_trj_added_check[A-Za-z0-9_]*|trj_local/step7_2/[A-Za-z0-9_]+)\.R$ ]] || { echo "refused: KN_AC_R" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
unset APPTAINERENV_KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_TRJ_TEST APPTAINERENV_KN_TRJ_NBOOT APPTAINERENV_KN_E2_LOAD_SIM APPTAINERENV_KN_RUN2_DATASETS \
      APPTAINERENV_KN_RUN2_POPULATIONS APPTAINERENV_KN_RUN2_NODES
export APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"
r_paths=("${KN_AC_R}" R/kn_split_guard.R R/kn_measures.R R/kn_boot_guard.R R/kn_guard.R)
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
[[ -n "${skip_list}" ]] || { echo "refused: cannot read .KSG_CHECK_SKIP from R/kn_split_guard_check.R" >&2; exit 1; }
n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done
n_expected=$(( ${#r_paths[@]} - n_skip ))
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
echo "split-guard check: exit ${st2}, scanned ${scanned:-?} R file(s), ${n_expected} must be scanned"; echo "${out2}"
if [[ ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: the split-guard check failed or scanned too few files" >&2; exit 1; fi
echo "recompute job ${SLURM_JOB_ID:-local}: ${KN_AC_R} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript "${KN_AC_R}" "${KN_AC_OUT}" || st=$?
echo "recompute job: exit ${st}"
exit "${st}"
