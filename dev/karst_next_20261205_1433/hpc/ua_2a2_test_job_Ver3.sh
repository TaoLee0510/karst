#!/usr/bin/env bash
# hpc/ua_2a2_test_job_Ver3.sh -- from hpc/ua_2a2_test_job_Ver2.sh (sha256 45f2f6d09c3f58c3275fd76eb870925a867201a2bbecacfb055b3fc8f40ba401), by step 2A.9f. Changed: it runs the files in force (the
# _Ver2 settings, library and tables file, R/tests/test_ua_2a2_hpc_Ver3.R). Everything else is the original's; its header follows.
# hpc/ua_2a2_test_job_Ver2.sh -- from hpc/ua_2a2_test_job.sh (part A, sha256 c90760d5281bf0f9e76a581f7052f3a9e63e71d247e95bae421781d8ce61a2ff), by step 2A.9 part B. Changed: it runs only the bundle at the
# default rate for the coupled group (R/tests/test_ua_2a2_hpc_Ver3.R --lib cpl, --fit cpl); the code list is the one of parts A and B; the label is the job's argument. No score is made or printed.
# Submitted by the main session from the study folder on RED (never run on a login node). The label is one of its own, ua_s2a2_<another date than the run's and than the first test job's>.
#
#   mkdir -p log/UA_s2a2
#   source hpc/env.sh
#   job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem=32G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --export=ALL hpc/ua_2a2_test_job_Ver3.sh ua_s2a2_<date>)
#   sbatch --qos=small --time=3-00:00:00 --job-name=add_hours --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "$HOME"/submit_hourly_add_hours.sh "${job}" 3
#SBATCH --job-name=kn2_ua_2a2_test2
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=32G
#SBATCH --qos=xxlarge
#SBATCH --time=12:00:00
#SBATCH --output=log/UA_s2a2/test_%j.out
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ -n "${SLURM_JOB_ID:-}" ]] || { echo "refused: run through sbatch, not on a login node" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:?}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_2a2_settings_Ver2.sh" || exit 1
label="${1:?usage: ua_2a2_test_job_Ver3.sh ua_s2a2_<date>}"
[[ "${label}" =~ ${ua_2a2_label_re} ]] || { echo "refused: the label must be ua_s2a2_<date>" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
unset KN_SUPERSEDE KN_CODE_HASH APPTAINERENV_KN_SUPERSEDE APPTAINERENV_KN_CODE_HASH
export APPTAINERENV_KN_MEM_TIER=32G
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
ua_2a2_code_check || { echo "refused: the code differs from ${ua_2a2_code_list}" >&2; exit 1; }
ua_2a2_print_list
out="results_hpc/ua/${label}"
if compgen -G "${out}/tables/tasks_ua_s2a2_*" >/dev/null; then echo "refused: ${label} holds the tables of a run; the test job takes a label of its own" >&2; exit 1; fi
in="${KN_DIR}/results_hpc/ua/${ua_2a2_read_label}"
export APPTAINERENV_KN_UA_S2A_IN="${in}" APPTAINERENV_KN_UA_S2A2_OUT="${KN_DIR}/${out}"
alfak="${KN_DIR}/${ua_2a2_lib_name}"
[[ -d "${alfak}/alfakR" ]] || { echo "refused: ${alfak} has no alfakR" >&2; exit 1; }
libs=""
for d in "${KN_DIR}"/lib*; do [[ -f "${d}/karst/DESCRIPTION" ]] && libs="${libs:+${libs}:}${d}"; done
export APPTAINERENV_KN_UA_KARST_LIBS="${KN_UA_KARST_LIBS:-${libs}}"
export APPTAINERENV_R_LIBS="${alfak}"

st=0
echo "## static check and split-guard check"
bash scripts/kn_static_check.sh R/tests/test_ua_2a2_hpc_Ver3.R hpc/ua_2a2_test_job_Ver3.sh R/kn_ua_2a2_b_lib_Ver2.R R/kn_ua_2a2_tables_Ver2.R || st=1
kn_rscript R/kn_split_guard_check.R R/tests/test_ua_2a2_hpc_Ver3.R R/kn_ua_2a2_b_lib_Ver2.R R/kn_ua_2a2_tables_Ver2.R || st=1
echo "## group cpl: the bundle at the default rate"
if lib_out="$(kn_rscript R/tests/test_ua_2a2_hpc_Ver3.R --lib cpl)"; then
  echo "${lib_out}"
  fit_lib="$(printf '%s\n' "${lib_out}" | awk '$1 == "FIT_LIB" { print $2 }')"
  export APPTAINERENV_R_LIBS="${alfak}:${fit_lib}"
  kn_rscript R/tests/test_ua_2a2_hpc_Ver3.R --fit cpl || st=1
else
  echo "${lib_out}"; echo "no karst library for the default-rate fit of group cpl"; st=1
fi
exit "${st}"
