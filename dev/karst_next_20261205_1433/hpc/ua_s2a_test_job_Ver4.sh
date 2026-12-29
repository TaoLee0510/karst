#!/usr/bin/env bash
# hpc/ua_s2a_test_job_Ver4.sh -- (fourth version: Ver3 with test_ua_s2a_core_Ver3.R and its own list _T_Ver2; third version, main session 2026-12-25, finding M1 of log/UA_2A.3_recheck.md: one bundle table per group, because the tables step writes one per karst library;
# the parts run as separate jobs; the files outside the code list have their own list results_local/ua/code/code_set_ua_s2a_T_Ver2.txt) the test job of line UA, step 2A.2: on a compute node, the DET build, the made-up tests, then checks (a) to (d), K0 again bit for bit and V1 at full engine
# size on one own and one coupled pilot data set (R/tests/test_ua_s2a_hpc_Ver2.R). No score is made or printed. Submitted by the main session from the study folder on RED (never run on a
# login node).
#
# LABEL (finding S2 of log/UA_2A.3_audit_A.md): the test job runs under a label of its own, ua_s2a_<another date than the run's>; its K0 rows have other columns than the run's, so the run
# would stop on its records. A label that already holds the tables of a run is refused. V1 is run once more under the run's label: bash hpc/ua_s2a_submit_Ver2.sh job v1 --label <run label> ...
# The bundle task tables are tables of the run's label (job tables first): own = the one whose manifest row "lib" names lib_d2_base, cpl = lib_l2d_form3; --lib finds the library by the build.
# KN_UA_S2A_PART: suite (static checks, made-up tests), own or cpl (full engine size on one data set of the group), v1 (V1 in full). ALL FOUR must pass.
#
#   mkdir -p log/UA_s2a
#   source hpc/env.sh
#   job=$(sbatch --parsable --exclude="${KN_EXCLUDE}" --export=ALL,KN_UA_S2A_PART=<part>,KN_UA_S2A_TABLE_OWN=<table>,KN_UA_S2A_TABLE_CPL=<table>,KN_UA_S2A_LABEL=ua_s2a_<another date> hpc/ua_s2a_test_job_Ver4.sh)
#   sbatch --qos=small --time=3-00:00:00 --job-name=add_hours --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "$HOME"/submit_hourly_add_hours.sh "${job}" 3
#SBATCH --job-name=kn2_ua_s2a_test
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=32G
#SBATCH --qos=xxlarge
#SBATCH --time=12:00:00
#SBATCH --output=log/UA_s2a/test_%j.out
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ -n "${SLURM_JOB_ID:-}" ]] || { echo "refused: run through sbatch, not on a login node" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:?}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/ua_s2a_settings_Ver2.sh" || exit 1
: "${KN_UA_S2A_TABLE_OWN:?the bundle task table of the own data sets}" "${KN_UA_S2A_TABLE_CPL:?the bundle task table of the coupled data sets}" "${KN_UA_S2A_LABEL:?ua_s2a_<date>}" "${KN_UA_S2A_PART:?suite, own, cpl or v1}"
[[ "${KN_UA_S2A_PART}" =~ ^(suite|own|cpl|v1)$ ]] || { echo "refused: the part must be suite, own, cpl or v1" >&2; exit 1; }
[[ "${KN_UA_S2A_LABEL}" =~ ^ua_s2a_[0-9]{8}$ ]] || { echo "refused: the label must be ua_s2a_<date>" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
# --export=ALL carries the login shell's settings: the test calls the task functions directly, past the scripts' refusal of KN_SUPERSEDE, which would replace records
unset KN_SUPERSEDE KN_CODE_HASH APPTAINERENV_KN_SUPERSEDE APPTAINERENV_KN_CODE_HASH
export APPTAINERENV_KN_MEM_TIER=32G
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
declare -A tab=([own]="${KN_UA_S2A_TABLE_OWN}" [cpl]="${KN_UA_S2A_TABLE_CPL}")
for g in own cpl; do [[ -s "${tab[$g]}" ]] || { echo "refused: absent: ${tab[$g]}" >&2; exit 1; }; done
ua_s2a_code_check || { echo "refused: the code differs from ${ua_s2a_code_list}" >&2; exit 1; }
ua_s2a_print_list
sha256sum --status -c results_local/ua/code/code_set_ua_s2a_T_Ver2.txt || { echo "refused: a test file differs from its list" >&2; exit 1; }
[[ ! -e "results_hpc/ua/${KN_UA_S2A_LABEL}/tables/ua_s2a_manifest.tsv" ]] || { echo "refused: ${KN_UA_S2A_LABEL} holds the tables of a run; the test job takes a label of its own" >&2; exit 1; }
export APPTAINERENV_KN_UA_S2A_OUT="${KN_DIR}/results_hpc/ua/${KN_UA_S2A_LABEL}"
alfak="${KN_DIR}/lib_alfak_dev_f93b2d2"
[[ -d "${alfak}/alfakR" ]] || { echo "refused: ${alfak} has no alfakR" >&2; exit 1; }
libs=""
for d in "${KN_DIR}"/lib*; do [[ -f "${d}/karst/DESCRIPTION" ]] && libs="${libs:+${libs}:}${d}"; done
export APPTAINERENV_KN_UA_KARST_LIBS="${KN_UA_KARST_LIBS:-${libs}}"

st=0
part="${KN_UA_S2A_PART}"
g=own; [[ "${part}" != cpl ]] || g=cpl
export APPTAINERENV_R_LIBS="${alfak}"
out="$(kn_rscript R/tests/test_ua_s2a_hpc_Ver2.R --lib "${g}" "${tab[$g]}")" || { echo "${out}"; echo "no karst library for group ${g}"; exit 1; }
echo "${out}"
karst_lib="$(printf '%s\n' "${out}" | awk '$1 == "KARST_LIB" { print $2 }')"
[[ -n "${karst_lib}" ]] || { echo "no karst library for group ${g}" >&2; exit 1; }
export APPTAINERENV_R_LIBS="${alfak}:${karst_lib}"
# the DET library was built by "job detbuild" of the run (one build, loaded by hash); a missing one is refused, so that the four parts never build at the same time
[[ -s build/ua_det/det_manifest.tsv ]] || { echo "refused: the DET library is not built (job detbuild first)" >&2; exit 1; }
kn_rscript R/kn_ua_det.R --build

case "${part}" in
  suite)
    ua_s2a_checks || st=1
    echo "## the made-up tests on this node"
    kn_rscript R/tests/test_ua_s2a_core_Ver3.R || st=1
    kn_rscript R/tests/test_ua_s2a_det2_lost.R || st=1 ;;
  own|cpl)
    echo "## full engine size, group ${part}"
    kn_rscript R/tests/test_ua_s2a_hpc_Ver2.R --check "${part}" "${tab[$part]}" || st=1 ;;
  v1)
    echo "## V1 in full"
    v1="results_hpc/ua/${KN_UA_S2A_LABEL}/det_checks/V1/v1_summary.tsv"
    if [[ -s "${v1}" ]]; then
      # finding S3: a written V1 is read, not taken for a success
      echo "V1 is already written for this label"; ua_s2a_v1_passed "${v1}" || { echo "the written V1 summary does not pass" >&2; st=1; }
    else
      kn_rscript R/tests/test_ua_s2a_hpc_Ver2.R --v1 || st=1
    fi ;;
esac
echo "part ${part}: exit ${st}"
exit "${st}"
