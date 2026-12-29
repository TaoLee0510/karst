#!/usr/bin/env bash
# hpc/ua_2a2_zsheet_run.sh -- the job of R/kn_ua_2a2_zsheet_run.R (see there): the check sheet of branch 1, with the environment of hpc/ua_2a2_job_Ver2.sh. Written by main, 2026-12-26.
#   sbatch --qos=xxlarge --time=12:00:00 --mem=8G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --export=ALL hpc/ua_2a2_zsheet_run.sh ua_s2a2_<date>
#SBATCH --job-name=kn2_ua_2a2_zsheet_run
#SBATCH --output=log/UA_s2a2/slurm/kn2_ua_2a2_zsheet_run_%j.out
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ -n "${SLURM_JOB_ID:-}" ]] || { echo "refused: run through sbatch, not on a login node" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:?}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_2a2_settings_Ver2.sh" || exit 1
label="${1:?usage: ua_2a2_zsheet_run.sh ua_s2a2_<date>}"
[[ "${label}" =~ ${ua_2a2_label_re} ]] || { echo "refused: the label must be ua_s2a2_<date>" >&2; exit 1; }
unset KN_SUPERSEDE APPTAINERENV_KN_SUPERSEDE KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP KN_UA_S2A2_TEST APPTAINERENV_KN_UA_S2A2_TEST
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
ua_2a2_code_check || { echo "refused: the code differs from ${ua_2a2_code_list}" >&2; exit 1; }
ua_2a2_print_list
sha256sum R/kn_ua_2a2_zsheet_run.R hpc/ua_2a2_zsheet_run.sh
label_root="${KN_DIR}/results_hpc/ua/${label}"
export APPTAINERENV_R_LIBS="${KN_DIR}/${ua_2a2_lib_name}" APPTAINERENV_KN_UA_S2A2_OUT="${label_root}" APPTAINERENV_KN_UA_S2A_IN="${KN_DIR}/results_hpc/ua/${ua_2a2_read_label}"
bash scripts/kn_static_check.sh R/kn_ua_2a2_zsheet_run.R hpc/ua_2a2_zsheet_run.sh
kn_rscript R/kn_split_guard_check.R R/kn_ua_2a2_zsheet_run.R
kn_rscript R/kn_ua_2a2_zsheet_run.R --root "${label_root}"
