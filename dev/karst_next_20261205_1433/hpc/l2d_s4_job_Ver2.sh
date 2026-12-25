#!/usr/bin/env bash
# Ver2 (fix round of L2D_4.3 after the audit log/L2D_4.5.md; the audited hpc/l2d_s4_job.sh is unchanged): it names R/kn_l2d_s4_checks_Ver2.R, R/kn_l2d_s4_score_Ver2.R and the Ver2 scripts of this folder. Every changed line is marked `L2D-S4 fix1`.
# L2D-S4 change (begin; the header)
# L2D-S4 fix1 (begin)
# One compute-node task of the stage-4 L2d jobs that are not fits (design/D2d_STAGE4_r2.md 3.3). Marked copy of hpc/l2d_form_job_Ver4.sh. Submitted by hpc/l2d_s4_job_submit_Ver2.sh (not by hand; never run on a login node: HPC
# L2D-S4 fix1 (end)
# login-node rule of 2026-12-13). Environment (--export=ALL): KN_L2D_JOB, KN_L2D_LABEL, KN_L2D_ARGS (extra arguments, space-separated, checked by the submitter and again here).
#   frame          R/kn_l2d_s4_tasks.R frame          (needs --s1-dir DIR --s3-dir DIR)
# L2D-S4 fix1 (begin)
#   stored         R/kn_l2d_s4_checks_Ver2.R stored        (needs --run2-root DIR --s1-dir DIR --s3-dir DIR)
# L2D-S4 fix1 (end)
#   identity_set   R/kn_l2d_s4_tasks.R identity_set   (needs --s1-dir DIR --s3-dir DIR --baseline TABLE)
#   tasks          R/kn_l2d_s4_tasks.R tasks          (needs --s1-dir DIR --s3-dir DIR --baseline TABLE)
# L2D-S4 fix1 (begin)
#   chk_identity   R/kn_l2d_s4_checks_Ver2.R identity      (needs --run2-root DIR --node-kinds FILE --stored-submit FILE)
#   chk_carry      R/kn_l2d_s4_checks_Ver2.R carry         (needs --run2-root DIR --s1-dir DIR --s3-dir DIR --s3-root DIR [--node-kinds FILE])
#   timing         R/kn_l2d_s4_checks_Ver2.R timing        (needs --run2-root DIR)
# L2D-S4 fix1 (end)
#   missing        R/kn_run2_missing.R TABLE STATE_FILE JOBS_FILE, with KN_RUN2_OUT = results_hpc/l2d/<label> (the runner's own script, not edited)
# L2D-S4 fix1 (begin)
#   health         R/kn_l2d_s4_checks_Ver2.R health        (needs --run2-root DIR [--failed-dir DIR] [--scope first|all])
#   units          R/kn_l2d_s4_score_Ver2.R units          one array task per part (--part = SLURM_ARRAY_TASK_ID; needs --s1-dir DIR --run2-root DIR --s3-dir DIR --of N)
#   summary        R/kn_l2d_s4_score_Ver2.R summary        ([--s3-dir DIR] [--s1-dir DIR] [--failed-dir DIR] [--of N])
# L2D-S4 fix1 (end)
#   recompute      R/kn_l2d_s4_recompute.R            (written by another agent in step 4.14)
# Outputs: results_hpc/l2d/<label>/tables/ (recompute: results_hpc/l2d/<label>/recompute/). The study library lib_l2d_form is first in R_LIBS. Same container call as the other jobs (kn_rscript of hpc/env.sh); no retry.
# L2D-S4 change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-S4 change (begin; the switch and KN_SUPERSEDE are refused in a task)
# the gate-only test mode of the fit scripts is never valid in a task (3.1, r2)
[[ -z "${KN_L2D_S4_GATE_ONLY:-}" || -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_S4_GATE_ONLY is set under Slurm" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-4 label is never overwritten)" >&2; exit 1; }
# L2D-S4 change (end)
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L2D_JOB:?}"; : "${KN_L2D_LABEL:?}"; KN_L2D_ARGS="${KN_L2D_ARGS:-}"
[[ "${KN_L2D_LABEL}" =~ ^l2d_s4_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_s4_<date>" >&2; exit 1; }   # L2D-S4 change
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
common=(--l2d-root "${root}" --out "${tables}")   # L2D-S4 change
# L2D-S4 change (begin; the job list of 3.3)
case "${KN_L2D_JOB}" in
  frame|identity_set|tasks) script=R/kn_l2d_s4_tasks.R; args=("${KN_L2D_JOB}" ${extra[@]+"${extra[@]}"} "${common[@]}") ;;
# L2D-S4 fix1 (begin)
  stored|timing|health) script=R/kn_l2d_s4_checks_Ver2.R; args=("${KN_L2D_JOB}" ${extra[@]+"${extra[@]}"} "${common[@]}") ;;
  chk_identity|chk_carry) script=R/kn_l2d_s4_checks_Ver2.R; args=("${KN_L2D_JOB#chk_}" ${extra[@]+"${extra[@]}"} "${common[@]}") ;;
# L2D-S4 fix1 (end)
  missing) script=R/kn_run2_missing.R; export APPTAINERENV_KN_RUN2_OUT="${KN_DIR}/${root}"; args=(${extra[@]+"${extra[@]}"}) ;;
  units) t="${SLURM_ARRAY_TASK_ID:?an array task}"; [[ "${t}" =~ ^[0-9]+$ ]] || { echo "refused: array task ${t}" >&2; exit 1; }
# L2D-S4 fix1 (begin)
         script=R/kn_l2d_s4_score_Ver2.R; args=(units ${extra[@]+"${extra[@]}"} "${common[@]}" --part "${t}") ;;
  summary) script=R/kn_l2d_s4_score_Ver2.R; args=(summary ${extra[@]+"${extra[@]}"} "${common[@]}") ;;
# L2D-S4 fix1 (end)
  recompute) script=R/kn_l2d_s4_recompute.R; args=(${extra[@]+"${extra[@]}"} --l2d-root "${root}" --out "${root}/recompute") ;;
  *) echo "refused: KN_L2D_JOB ${KN_L2D_JOB}" >&2; exit 1 ;;
esac
# L2D-S4 change (end)
echo "l2d job ${SLURM_JOB_ID:-local} (${KN_L2D_JOB}${SLURM_ARRAY_TASK_ID:+, task ${SLURM_ARRAY_TASK_ID}}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "l2d job: exit ${st}"
exit "${st}"
