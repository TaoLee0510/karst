#!/usr/bin/env bash
# hpc/ua_s1_test_job_Ver3.sh -- (third version, main session 2026-12-25: test files corrected for the compute node; the parts run as separate jobs; the test files' own list is checked too) (the suite of the fix round) the test job of line UA, step 1.2s part A: the Mac suite on a compute node, then the three equalities at full engine size on one own and one coupled pilot data set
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
sha256sum --status -c results_local/ua/code/code_set_ua_s1_T.txt || { echo "refused: a test file differs from its list" >&2; exit 1; }
# KN_UA_S1_ARGS = PART TABLES_DIR; PART: suite, or the pilot set of the equalities at full engine size
read -r part tables <<< "${KN_UA_S1_ARGS}"
case "${part}" in
  suite) ua_s1_checks; echo "## the made-up suite on this node"; kn_rscript R/tests/test_ua_s1_Ver3.R ;;
  pilot_own_pool3|pilot_cpl_old15) echo "## the equalities at full engine size"; kn_rscript R/tests/test_ua_s1_hpc_Ver2.R --tables "${tables}" --set "${part}" ;;
  *) echo "unknown part ${part}" >&2; exit 1 ;;
esac
