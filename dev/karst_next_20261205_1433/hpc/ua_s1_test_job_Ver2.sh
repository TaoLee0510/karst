#!/usr/bin/env bash
# hpc/ua_s1_test_job_Ver2.sh -- (the suite of the fix round) the test job of line UA, step 1.2s part A: the Mac suite on a compute node, then the three equalities at full engine size on one own and one coupled pilot data set
# (R/tests/test_ua_s1_hpc.R). Submitted by hpc/ua_s1_submit_Ver2.sh test (--export=ALL): KN_UA_S1_ARGS = TABLES_DIR (the tables of the label), KN_UA_S1_LABEL. No score is made or printed.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_s1_settings_Ver2.sh" || exit 1
: "${KN_UA_S1_ARGS:?}" "${KN_UA_S1_LABEL:?}"
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
ua_s1_code_check || { echo "refused: the code differs from ${ua_s1_code_list}" >&2; exit 1; }
ua_s1_print_list
export APPTAINERENV_R_LIBS="${KN_DIR}/${ua_s1_lib_name}"
ua_s1_checks
read -r tables <<< "${KN_UA_S1_ARGS}"
st=0
echo "## the made-up suite on this node"
kn_rscript R/tests/test_ua_s1_Ver2.R || st=1
echo "## the equalities at full engine size"
kn_rscript R/tests/test_ua_s1_hpc.R --tables "${tables}" || st=1
exit "${st}"
