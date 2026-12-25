#!/usr/bin/env bash
# L2D-FC fix S-4c (Ver3 of hpc/l2d_fc_job_Ver2.sh, which is unchanged; log/L2D_4.13f.md): every mode that runs the score script runs R/kn_l2d_fc_score_Ver3.R (its --tables mode takes --units-tag); make-tasks stays R/kn_l2d_fc_make_tasks_Ver2.R; the file names in the header comments point at the Ver3 files. Nothing else differs.
# L2D-FC change (begin; the header)
# One compute-node job of the forecast side of stage 4 of line L2d (step 4.4, code B; design/D2d_STAGE4_r2.md 8.2, 9.3, 9.7): the R script of its mode on the label folder. Marked copy of hpc/l1e_fc_job.sh (not edited).
# Submitted by hpc/l2d_fc_job_submit_Ver3.sh (not by hand; never run on a login node: HPC login-node rule of 2026-12-13). Environment (--export=ALL): KN_L2D_FC_MODE, KN_L2D_FC_ARGS (the R script's arguments,
# space-separated, checked by the submitter and again here), KN_L2D_LABEL (l2d_s4_<date>), KN_L2D_SLABEL (the score label, tables), KN_L2D_FC_OWN. Same container call as the other jobs (kn_rscript of hpc/env.sh); no retry.
#   make-tasks   R/kn_l2d_fc_make_tasks_Ver2.R MODE --l2d-root <label folder> ARGS     (MODE repro, u2, probe, u0 or units is the first argument; `probe` runs under lib_l2d_form: it opens the U2 fit records)
#   presence     R/kn_l2d_fc_score_Ver3.R --presence --l2d-root ... ARGS
#   repro        R/kn_l2d_fc_score_Ver3.R --repro --l2d-root ... ARGS
#   probe        R/kn_l2d_fc_score_Ver3.R --probe --l2d-root ... ARGS                  (R_LIBS = lib_l2d_form, so that the fit records are read as the fit side reads them)
#   classify     R/kn_l2d_fc_score_Ver3.R --classify KIND --l2d-root ... ARGS          (the runner library's own classification of a forecast table; the usage files were written by the submitter)
#   tables       R/kn_l2d_fc_score_Ver3.R --tables --l2d-root ... ARGS --score-label S
#   compare      R/kn_l2d_fc_score_Ver3.R --compare DIR_A DIR_B
# Every mode except `probe` (and make-tasks probe) runs in package E's forecast environment: no stage library is on the library path. The test switch KN_L2D_S4_GATE_ONLY is refused under Slurm and KN_SUPERSEDE is refused.
# L2D-FC change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-FC change (begin; the switch and KN_SUPERSEDE are refused in a task)
[[ -z "${KN_L2D_S4_GATE_ONLY:-}" || -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_S4_GATE_ONLY is set under Slurm" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-4 label is never overwritten)" >&2; exit 1; }
# L2D-FC change (end)
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L2D_FC_MODE:?}"; : "${KN_L2D_FC_ARGS:?}"; : "${KN_L2D_LABEL:?}"   # L2D-FC change
[[ "${KN_L2D_FC_ARGS}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: KN_L2D_FC_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }   # L2D-FC change
[[ "${KN_L2D_LABEL}" =~ ^l2d_s4_[A-Za-z0-9_.-]+$ && ( -z "${KN_L2D_SLABEL:-}" || "${KN_L2D_SLABEL}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ) ]] || { echo "refused: the label is not l2d_s4_<date>, or the score label has a bad character or begins with a dot" >&2; exit 1; }   # L2D-FC change
args=(); read -r -a args <<< "${KN_L2D_FC_ARGS}"   # L2D-FC change
# L2D-FC fix1 (remark 13): the engine test switch of package E can never reach a task
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP   # L2D-FC fix1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-FC change (begin; the label folder and the library of the mode)
root="results_hpc/l2d/${KN_L2D_LABEL}"
export APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"
unset APPTAINERENV_R_LIBS             # package E's forecast environment: no stage library, whatever the submitting shell had
if [[ "${KN_L2D_FC_MODE}" == probe || ( "${KN_L2D_FC_MODE}" == make-tasks && "${args[0]:-}" == probe ) ]]; then export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_form"; fi
# L2D-FC change (end)
# rule 8, the R half: the split-guard check of the job's files (the submitter ran the static check; no R runs on a login node). Stops before the mode if it fails or scans too few files.
IFS=' ' read -r -a own <<< "${KN_L2D_FC_OWN:?}"   # L2D-FC change
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
[[ -n "${skip_list}" ]] || { echo "refused: cannot read .KSG_CHECK_SKIP from R/kn_split_guard_check.R" >&2; exit 1; }
n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done
n_expected=$(( ${#r_paths[@]} - n_skip ))
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
echo "split-guard check: exit ${st2}, scanned ${scanned:-?} R file(s), ${n_expected} must be scanned"; echo "${out2}"
if [[ ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: the split-guard check failed or scanned too few files" >&2; exit 1; fi
# L2D-FC change (begin; the job list of 8.2: make-tasks, presence, repro, probe, classify, tables, compare)
case "${KN_L2D_FC_MODE}" in
  make-tasks) script=R/kn_l2d_fc_make_tasks_Ver2.R; args=("${args[0]}" --l2d-root "${root}" "${args[@]:1}") ;;
  presence) script=R/kn_l2d_fc_score_Ver3.R; args=(--presence --l2d-root "${root}" "${args[@]}") ;;   # L2D-FC fix S-4c: script is the Ver3 score script (all six lines)
  repro) script=R/kn_l2d_fc_score_Ver3.R; args=(--repro --l2d-root "${root}" "${args[@]}") ;;   # L2D-FC fix S-4c
  probe) script=R/kn_l2d_fc_score_Ver3.R; args=(--probe --l2d-root "${root}" "${args[@]}") ;;   # L2D-FC fix S-4c
  classify) script=R/kn_l2d_fc_score_Ver3.R; args=(--classify "${args[0]}" --l2d-root "${root}" "${args[@]:1}") ;;   # L2D-FC fix S-4c
  tables) script=R/kn_l2d_fc_score_Ver3.R; args=(--tables --l2d-root "${root}" "${args[@]}" --score-label "${KN_L2D_SLABEL:?}") ;;   # L2D-FC fix S-4c
  compare) script=R/kn_l2d_fc_score_Ver3.R; args=(--compare "${args[@]}") ;;   # L2D-FC fix S-4c
  *) echo "refused: KN_L2D_FC_MODE ${KN_L2D_FC_MODE}" >&2; exit 1 ;;
esac
# L2D-FC change (end)
echo "l2d_fc job ${SLURM_JOB_ID:-local} (${KN_L2D_FC_MODE}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"   # L2D-FC change
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "l2d_fc job: exit ${st}"   # L2D-FC change
exit "${st}"
