#!/usr/bin/env bash
# hpc/ua_m2_second_job.sh -- line UA, module M2: one job (or one array task) of the second program R/kn_ua_m2_second_Ver2.R on a compute node.
# Submitted by hpc/ua_m2_second_submit_Ver2.sh only. Form of hpc/ua_s2b_second_job_Ver5.sh (sha256 3f77ee935009b987a2cb87c9c2ae1420d663b56e444ed7b61eb7b33221e6e814).
#SBATCH --qos=xxlarge
#SBATCH --time=12:00:00
#SBATCH --cpus-per-task=1
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
code_list=results_local/ua/code/code_set_ua_m2_second_Ver2.txt
prog=R/kn_ua_m2_second_Ver2.R
[[ -n "${SLURM_JOB_ID:-}" && -n "${UM_PART:-}" ]] || { echo "refused: submit with hpc/ua_m2_second_submit_Ver2.sh" >&2; exit 2; }
cd "${SLURM_SUBMIT_DIR}"
source hpc/env.sh || exit 1
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set" >&2; exit 1; }
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
[[ "$(sha256sum "${code_list}" | awk '{print $1}')" == "$(awk 'NR == 1 {print $1}' "${code_list%.txt}.sha256")" ]] || { echo "refused: the code list differs from its sha256" >&2; exit 1; }
sha256sum --quiet -c "${code_list}" || { echo "refused: the code differs from ${code_list}" >&2; exit 1; }
# the karst library of the stored default fits of a population (as hpc/ua_s1_axis1_settings.sh); the program checks its build id against every record
with_lib() { local lib="$1"; shift; [[ -d "${KN_DIR}/${lib}/karst" ]] || { echo "refused: ${lib} holds no karst" >&2; return 1; }; ( export APPTAINERENV_R_LIBS="${KN_DIR}/${lib}"; kn_rscript "$@" ); }
case "${UM_PART}" in
  tests) with_lib lib_d2_base R/tests/test_ua_m2_second_Ver2.R; with_lib lib_l2d_form3 R/tests/test_ua_m2_second_Ver2.R; kn_rscript R/tests/test_ua_m2_second_chain_Ver2.R ;;
  map) with_lib lib_d2_base "${prog}" majors --label "${UM_LABEL}" --pop own --chunk "${SLURM_ARRAY_TASK_ID:?}" --of "${UM_CHUNKS:?}"
       with_lib lib_l2d_form3 "${prog}" majors --label "${UM_LABEL}" --pop cpl --chunk "${SLURM_ARRAY_TASK_ID:?}" --of "${UM_CHUNKS:?}"
       kn_rscript "${prog}" map --label "${UM_LABEL}" --chunk "${SLURM_ARRAY_TASK_ID:?}" --of "${UM_CHUNKS:?}" ;;
  units|tables|compare) kn_rscript "${prog}" "${UM_PART}" --label "${UM_LABEL}" ;;
  *) echo "unknown part ${UM_PART}" >&2; exit 2 ;;
esac
