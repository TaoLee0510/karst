#!/usr/bin/env bash
# hpc/ua_bal_second_job_Ver3.sh -- line UA, small reading D_UA_BAL: one job (or array task) of the second program R/kn_ua_bal_second_Ver3.R (agent UA_B.2).
# Submitted by hpc/ua_bal_submit.sh. Form of hpc/ua_m2_second_job_Ver4.sh. UB_PART = read | tables | compare; UB_CHUNKS for read.
#SBATCH --qos=xxlarge
#SBATCH --time=12:00:00
#SBATCH --cpus-per-task=1
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ -n "${SLURM_JOB_ID:-}" && -n "${UB_PART:-}" ]] || { echo "refused: submit with hpc/ua_bal_submit.sh" >&2; exit 2; }
cd "${SLURM_SUBMIT_DIR}"
source hpc/env.sh || exit 1
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
prog=R/kn_ua_bal_second_Ver3.R
with_lib() { local lib="$1"; shift; [[ -d "${KN_DIR}/${lib}/karst" ]] || { echo "refused: ${lib} holds no karst" >&2; return 1; }; ( export APPTAINERENV_R_LIBS="${KN_DIR}/${lib}:${KN_DIR}/lib_alfak_dev_f93b2d2"; kn_rscript "$@" ); }
case "${UB_PART}" in
  read) with_lib lib_d2_base "${prog}" read --pop own --chunk "${SLURM_ARRAY_TASK_ID:?}" --of "${UB_CHUNKS:?}"
        with_lib lib_l2d_form3 "${prog}" read --pop cpl --chunk "${SLURM_ARRAY_TASK_ID:?}" --of "${UB_CHUNKS:?}" ;;
  tables|compare) with_lib lib_d2_base "${prog}" "${UB_PART}" ;;
  *) echo "unknown part ${UB_PART}" >&2; exit 2 ;;
esac
