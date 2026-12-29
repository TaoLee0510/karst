#!/usr/bin/env bash
# hpc/ua_2a2_test_job.sh -- the test job of line UA, step 2A.9 part A: on a compute node, the hash check of the code list, the static and split-guard checks, the made-up tests, then on one own and
# one coupled pilot data set K0m and F1b-m again bit for bit on both engines, one shrunk forecast, one with draws and one bundle at the default rate (R/tests/test_ua_2a2_hpc.R). No score is made
# or printed. The DET library of 2A-1 (build/ua_det) is loaded, never built again: a rebuild would change its sha256 and the remake of 10.6 (b) compares it.
# Submitted by the main session from the study folder on RED (never run on a login node). The label is one of its own, ua_s2a2_<another date than the run's>.
#
#   mkdir -p log/UA_s2a2
#   source hpc/env.sh
#   job=$(sbatch --parsable --exclude="${KN_EXCLUDE}" --export=ALL,KN_UA_S2A2_LABEL=ua_s2a2_<date> hpc/ua_2a2_test_job.sh)
#   sbatch --qos=small --time=3-00:00:00 --job-name=add_hours --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "$HOME"/submit_hourly_add_hours.sh "${job}" 3
#SBATCH --job-name=kn2_ua_2a2_test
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
source "${kn_hpc}/hpc/ua_s2a_settings_Ver2.sh" || exit 1
: "${KN_UA_S2A2_LABEL:?ua_s2a2_<date>}"
[[ "${KN_UA_S2A2_LABEL}" =~ ^ua_s2a2_[0-9]{8}$ ]] || { echo "refused: the label must be ua_s2a2_<date>" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
unset KN_SUPERSEDE KN_CODE_HASH APPTAINERENV_KN_SUPERSEDE APPTAINERENV_KN_CODE_HASH
export APPTAINERENV_KN_MEM_TIER=32G
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
code_list=results_local/ua/code/code_set_ua_2a2_A.txt
[[ -s "${code_list}" && -s "${code_list%.txt}.sha256" ]] || { echo "refused: the code list or its sha256 is absent" >&2; exit 1; }
[[ "$(awk '{ print $1 }' "${code_list%.txt}.sha256")" == "$(sha256sum "${code_list}" | awk '{ print $1 }')" ]] || { echo "refused: the code list differs from its sha256" >&2; exit 1; }
sha256sum --status -c "${code_list}" || { echo "refused: the code differs from ${code_list}" >&2; exit 1; }
echo "code list ${code_list} sha256 $(awk '{ print $1 }' "${code_list%.txt}.sha256")"
out="results_hpc/ua/${KN_UA_S2A2_LABEL}"
if compgen -G "${out}/tables/tasks_ua_s2a2_*" >/dev/null; then echo "refused: ${KN_UA_S2A2_LABEL} holds the tables of a run; the test job takes a label of its own" >&2; exit 1; fi
in="${KN_DIR}/results_hpc/ua/ua_s2a_20261225"
export APPTAINERENV_KN_UA_S2A_IN="${in}" APPTAINERENV_KN_UA_S2A2_OUT="${KN_DIR}/${out}"
alfak="${KN_DIR}/lib_alfak_dev_f93b2d2"
[[ -d "${alfak}/alfakR" ]] || { echo "refused: ${alfak} has no alfakR" >&2; exit 1; }
[[ -s "build/ua_det/det_manifest.tsv" ]] || { echo "refused: the DET library of 2A-1 is absent (build/ua_det)" >&2; exit 1; }
manifest="${in}/tables/ua_s2a_manifest.tsv"
[[ -s "${manifest}" ]] || { echo "refused: absent: ${manifest}" >&2; exit 1; }
det_lib="$(ua_s2a_karst_lib "${manifest}" "")"
ua_s2a_lib_ok "${det_lib}" || { echo "refused: no usable det_lib in ${manifest}" >&2; exit 1; }
libs=""
for d in "${KN_DIR}"/lib*; do [[ -f "${d}/karst/DESCRIPTION" ]] && libs="${libs:+${libs}:}${d}"; done
export APPTAINERENV_KN_UA_KARST_LIBS="${KN_UA_KARST_LIBS:-${libs}}"

st=0
echo "## static check and split-guard check"
files=(); r_files=()
for f in R/kn_ua_2a2_lib.R R/kn_ua_shrink.R R/kn_ua_2a2_propagate.R R/kn_ua_2a2_fit.R R/tests/kn_ua_2a2_test_lib.R R/tests/test_ua_2a2_core.R R/tests/test_ua_2a2_hpc.R; do r_files+=("${f}"); files+=("${f}"); done
files+=(hpc/ua_2a2_test_job.sh)
export APPTAINERENV_R_LIBS="${alfak}:${det_lib}"
bash scripts/kn_static_check.sh "${files[@]}" || st=1
kn_rscript R/kn_split_guard_check.R "${r_files[@]}" || st=1
echo "## the made-up tests on this node"
kn_rscript R/tests/test_ua_2a2_core.R || st=1
for g in own cpl; do
  echo "## full engine size, group ${g}: forecasts"
  export APPTAINERENV_R_LIBS="${alfak}:${det_lib}"
  kn_rscript R/tests/test_ua_2a2_hpc.R --fc "${g}" || st=1
  echo "## group ${g}: the bundle at the default rate"
  export APPTAINERENV_R_LIBS="${alfak}"
  if lib_out="$(kn_rscript R/tests/test_ua_2a2_hpc.R --lib "${g}")"; then
    echo "${lib_out}"
    fit_lib="$(printf '%s\n' "${lib_out}" | awk '$1 == "FIT_LIB" { print $2 }')"
    export APPTAINERENV_R_LIBS="${alfak}:${fit_lib}"
    kn_rscript R/tests/test_ua_2a2_hpc.R --fit "${g}" || st=1
  else
    echo "${lib_out}"; echo "no karst library for the default-rate fit of group ${g}"; st=1
  fi
done
exit "${st}"
