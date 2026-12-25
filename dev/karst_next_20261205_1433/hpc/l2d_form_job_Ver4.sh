#!/usr/bin/env bash
# One compute-node task of the L2d stage-3 jobs that are not fits (design/D2d_PLUGIN_r2.md 4, 5, 6, 9, 10). Submitted by hpc/l2d_form_job_submit_Ver4.sh (not by hand; never run on a login node: HPC
# login-node rule of 2026-12-13). Environment (--export=ALL): KN_L2D_JOB, KN_L2D_LABEL, KN_L2D_ARGS (extra arguments, space-separated, checked by the submitter and again here).
#   select_lists   R/kn_l2d_pilot_select_Ver3.R lists   (needs --s1-dir DIR --run2-root DIR; the sizing's chosen n is read from l2d_s3_size_rule.tsv)
#   select_tasks   R/kn_l2d_pilot_select_Ver3.R tasks   (needs --baseline TABLE)
#   size           R/kn_l2d_pilot_size.R           (needs --s1-dir DIR)
#   units          R/kn_l2d_pilot_score_Ver3.R units    one array task per part (--part = SLURM_ARRAY_TASK_ID; needs --s1-dir DIR --run2-root DIR --of N)
#   summary        R/kn_l2d_pilot_score_Ver3.R summary  ([--failed-final FILE])
#   chk_source chk_identity chk_compare chk_rebuild chk_rebuild_collect chk_modes chk_times chk_timing chk_gate   R/kn_l2d_form_checks_Ver3.R <mode> (chk_rebuild: array task = --index 1..90)
# Outputs: results_hpc/l2d/<label>/tables/. The study library lib_l2d_form is first in R_LIBS. Same container call as the other jobs (kn_rscript of hpc/env.sh); no retry.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L2D_JOB:?}"; : "${KN_L2D_LABEL:?}"; KN_L2D_ARGS="${KN_L2D_ARGS:-}"
[[ "${KN_L2D_LABEL}" =~ ^l2d_s3_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_s3_<date>" >&2; exit 1; }
re_args='^[A-Za-z0-9_./,+ -]*$'
[[ "${KN_L2D_ARGS}" =~ ${re_args} ]] || { echo "refused: KN_L2D_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
extra=(); read -r -a extra <<< "${KN_L2D_ARGS}"
for x in "${extra[@]:-}"; do [[ -z "${x}" || ( "${x}" != /* && "${x}" != *..* ) ]] || { echo "refused: the arguments must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
# no test switch can reach the container (audit remark 15): KN_L2D_TEST would waive the library-folder rule of the plug-in
unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
root="results_hpc/l2d/${KN_L2D_LABEL}"; tables="${root}/tables"; mkdir -p "${tables}"
export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_form"
common=(--l2d-root "${root}" --select-dir "${tables}" --out "${tables}")
case "${KN_L2D_JOB}" in
  select_lists) script=R/kn_l2d_pilot_select_Ver3.R; args=(lists ${extra[@]+"${extra[@]}"} --out "${tables}") ;;
  select_tasks) script=R/kn_l2d_pilot_select_Ver3.R; args=(tasks ${extra[@]+"${extra[@]}"} --out "${tables}") ;;
  size) script=R/kn_l2d_pilot_size.R; args=(${extra[@]+"${extra[@]}"} --out "${tables}") ;;
  units) t="${SLURM_ARRAY_TASK_ID:?an array task}"; [[ "${t}" =~ ^[0-9]+$ ]] || { echo "refused: array task ${t}" >&2; exit 1; }
         script=R/kn_l2d_pilot_score_Ver3.R; args=(units ${extra[@]+"${extra[@]}"} "${common[@]}" --part "${t}") ;;
  summary) script=R/kn_l2d_pilot_score_Ver3.R; args=(summary ${extra[@]+"${extra[@]}"} "${common[@]}") ;;
  chk_rebuild) t="${SLURM_ARRAY_TASK_ID:?an array task}"; [[ "${t}" =~ ^[0-9]+$ ]] || { echo "refused: array task ${t}" >&2; exit 1; }
         script=R/kn_l2d_form_checks_Ver3.R; args=(rebuild ${extra[@]+"${extra[@]}"} "${common[@]}" --index "${t}") ;;
  chk_source|chk_identity|chk_compare|chk_rebuild_collect|chk_modes|chk_times|chk_timing|chk_gate)
         script=R/kn_l2d_form_checks_Ver3.R; args=("${KN_L2D_JOB#chk_}" ${extra[@]+"${extra[@]}"} "${common[@]}") ;;
  *) echo "refused: KN_L2D_JOB ${KN_L2D_JOB}" >&2; exit 1 ;;
esac
echo "l2d job ${SLURM_JOB_ID:-local} (${KN_L2D_JOB}${SLURM_ARRAY_TASK_ID:+, task ${SLURM_ARRAY_TASK_ID}}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "l2d job: exit ${st}"
exit "${st}"
