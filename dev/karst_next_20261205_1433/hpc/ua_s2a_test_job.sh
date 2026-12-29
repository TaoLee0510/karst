#!/usr/bin/env bash
# hpc/ua_s2a_test_job.sh -- the test job of line UA, step 2A.2 part A: on a compute node, the DET build, the made-up tests, then checks (a) to (d), K0 again bit for bit and V1 at full engine
# size on one own and one coupled pilot data set (R/tests/test_ua_s2a_hpc.R). No score is made or printed. Submitted by the main session from the study folder on RED (never run on a login node):
#   mkdir -p log/UA_s2a
#   sbatch --export=ALL,KN_UA_S2A_TABLE=<bundle task table>,KN_UA_S2A_LABEL=ua_s2a_<date> hpc/ua_s2a_test_job.sh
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
: "${KN_UA_S2A_TABLE:?the bundle task table}" "${KN_UA_S2A_LABEL:?ua_s2a_<date>}"
[[ "${KN_UA_S2A_LABEL}" =~ ^ua_s2a_[0-9]{8}$ ]] || { echo "refused: the label must be ua_s2a_<date>" >&2; exit 1; }
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
for f in "${KN_UA_S2A_TABLE}" results_local/ua/code/code_set_ua_s2a_A.txt; do [[ -s "${f}" ]] || { echo "refused: absent: ${f}" >&2; exit 1; }; done
sha256sum --status -c results_local/ua/code/code_set_ua_s2a_A.txt || { echo "refused: the code differs from results_local/ua/code/code_set_ua_s2a_A.txt" >&2; exit 1; }
echo "code list sha256 $(sha256sum results_local/ua/code/code_set_ua_s2a_A.txt | awk '{ print $1 }')"
export APPTAINERENV_KN_UA_S2A_OUT="${KN_DIR}/results_hpc/ua/${KN_UA_S2A_LABEL}"
alfak="${KN_DIR}/lib_alfak_dev_f93b2d2"
[[ -d "${alfak}/alfakR" ]] || { echo "refused: ${alfak} has no alfakR" >&2; exit 1; }
libs=""
for d in "${KN_DIR}"/lib*; do [[ -f "${d}/karst/DESCRIPTION" ]] && libs="${libs:+${libs}:}${d}"; done
export APPTAINERENV_KN_UA_KARST_LIBS="${KN_UA_KARST_LIBS:-${libs}}"

st=0
declare -A karst_lib
for g in own cpl; do
  export APPTAINERENV_R_LIBS="${alfak}"
  out="$(kn_rscript R/tests/test_ua_s2a_hpc.R --lib "${g}" "${KN_UA_S2A_TABLE}")" || { echo "${out}"; echo "no karst library for group ${g}"; exit 1; }
  echo "${out}"
  karst_lib[$g]="$(printf '%s\n' "${out}" | awk '$1 == "KARST_LIB" { print $2 }')"
  [[ -n "${karst_lib[$g]}" ]] || { echo "no karst library for group ${g}" >&2; exit 1; }
done

export APPTAINERENV_R_LIBS="${alfak}:${karst_lib[own]}"
echo "## static check and split-guard check of the files of the code list"
files=(); r_files=()
while read -r _ f; do
  case "${f}" in R/kn_ua_s2a*|R/kn_ua_fit.R|R/kn_ua_f1c.R|R/kn_ua_det*.R|R/kn_ua_propagate.R|src/kn_ua_det.cpp|R/tests/*ua_s2a*|hpc/ua_s2a_*) files+=("${f}"); [[ "${f}" != *.R ]] || r_files+=("${f}") ;; esac
done < results_local/ua/code/code_set_ua_s2a_A.txt
bash scripts/kn_static_check.sh "${files[@]}" || st=1
kn_rscript R/kn_split_guard_check.R "${r_files[@]}" || st=1
echo "## the DET library (built once, loaded by hash)"
kn_rscript R/kn_ua_det.R --build
echo "## the made-up tests on this node"
kn_rscript R/tests/test_ua_s2a_core.R || st=1
for g in own cpl; do
  echo "## full engine size, group ${g}"
  export APPTAINERENV_R_LIBS="${alfak}:${karst_lib[$g]}"
  kn_rscript R/tests/test_ua_s2a_hpc.R --check "${g}" "${KN_UA_S2A_TABLE}" || st=1
done
echo "## V1 in full"
export APPTAINERENV_R_LIBS="${alfak}:${karst_lib[own]}"
if [[ -s "results_hpc/ua/${KN_UA_S2A_LABEL}/det_checks/V1/v1_summary.tsv" ]]; then echo "V1 is already written for this label"; else kn_rscript R/tests/test_ua_s2a_hpc.R --v1 || st=1; fi
exit "${st}"
