#!/usr/bin/env bash
# hpc/l2d_gap_test_job_Ver2.sh -- Ver2 of hpc/l2d_gap_test_job.sh (which stays). Differs: it tests the Ver2 production steps on one real data set at full engine size THROUGH the production wrappers
# (hpc/l2d_gap_array_task_Ver2.sh for the forecasts and units, hpc/l2d_gap_job_Ver2.sh for state and pilot check) in test labels of its own, with R/tests/test_l2d_gap_hpc_Ver3.R; no score is made.
# Submitted by hpc/l2d_gap_test_submit_Ver2.sh. Environment (--export=ALL): KN_GAP_ARGS = SRC_TABLES ID LABEL SMALL_LABEL [build], words separated by blanks. The code is checked against code list v3.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
source "${kn_hpc}/hpc/l2d_gap_settings_Ver2.sh" || exit 1
: "${KN_GAP_ARGS:?}"
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
l2d_gap_code_check || { echo "refused: the code differs from ${l2d_gap_code_list}" >&2; exit 1; }
l2d_gap_print_list
export APPTAINERENV_R_LIBS="${KN_DIR}/${l2d_gap_lib_name}"
read -r src id label small build <<< "${KN_GAP_ARGS}"
[[ "${label}" =~ ^l2d_gap_199901[0-9]{2}$ && "${small}" =~ ^l2d_gap_199901[0-9]{2}$ && "${label}" != "${small}" ]] || { echo "refused: two different test labels l2d_gap_199901DD are needed" >&2; exit 1; }
files=(); r_files=()
while read -r _ f; do
  case "${f}" in R/kn_l2d_gap_*|R/tests/*l2d_gap*|hpc/l2d_gap_*) files+=("${f}"); [[ "${f}" != *.R ]] || r_files+=("${f}") ;; esac
done < "${l2d_gap_code_list}"
echo "## static check (${#files[@]} files)"; bash scripts/kn_static_check.sh "${files[@]}"
echo "## split-guard check (${#r_files[@]} R files)"; kn_rscript R/kn_split_guard_check.R "${r_files[@]}"
st=0
kn_rscript R/tests/test_l2d_gap_hpc_Ver3.R prepare --tables "${src}" --id "${id}" --label "${label}"
troot="results_hpc/l2d/${label}"
# the forecasts and then the units, each as the array task wrapper runs one row
for m in Tstart Tmap Nmap Kfill Kre Tre Nre; do
  echo "## forecast ${m} through the array wrapper"
  KN_GAP_KIND=fc KN_GAP_TABLE="${troot}/tables/tasks_l2d_gap_fc_${m}.tsv" KN_L2D_LABEL="${label}" KN_MEM_TIER=8G SLURM_ARRAY_TASK_ID=1 bash hpc/l2d_gap_array_task_Ver2.sh || { echo "forecast ${m} failed"; st=1; }
done
echo "## units through the array wrapper"
KN_GAP_KIND=units KN_GAP_TABLE="${troot}/tables/tasks_l2d_gap_units.tsv" KN_L2D_LABEL="${label}" KN_MEM_TIER=8G KN_L2D_GAP_TAG=u1 SLURM_ARRAY_TASK_ID=1 bash hpc/l2d_gap_array_task_Ver2.sh || { echo "units failed"; st=1; }
echo "## state through the job wrapper"
KN_GAP_MODE=state KN_GAP_ARGS="--tables ${troot}/tables --root ${troot}" KN_L2D_LABEL="${label}" bash hpc/l2d_gap_job_Ver2.sh || { echo "state failed"; st=1; }
echo "## pilot check through the job wrapper"
KN_GAP_MODE=pilotcheck KN_GAP_ARGS="--tables ${troot}/tables --root ${troot} --out ${troot}/pilot_check.tsv" KN_L2D_LABEL="${label}" bash hpc/l2d_gap_job_Ver2.sh || { echo "pilot check failed"; st=1; }
kn_rscript R/tests/test_l2d_gap_hpc_Ver3.R verify --label "${label}" --id "${id}" || st=1
kn_rscript R/tests/test_l2d_gap_hpc_Ver3.R small --label "${label}" --id "${id}" --small-label "${small}" || st=1
if [[ "${build:-}" == build ]]; then
  echo "## the Ver2 builder on the stored unit records, compared with the tables built before"
  kn_rscript R/kn_l2d_gap_tables_Ver2.R make --out "${troot}/made" || st=1
  kn_rscript R/tests/test_l2d_gap_hpc_Ver3.R samemade --tables "${src}" --made "${troot}/made" || st=1
  echo "## the Mac suites on this node"
  kn_rscript R/tests/test_l2d_gap_Ver2.R || st=1
  kn_rscript R/tests/test_l2d_gap_pick.R || st=1
fi
exit "${st}"
