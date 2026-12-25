#!/usr/bin/env bash
# trj_job.sh -- one compute-node job of line TRJ (step 2.3): the R script of its mode on the label folder. Submitted by hpc/trj_job_submit.sh (not by hand;
# never run on a login node: HPC rule of 2026-12-13). Built on hpc/l1e_fc_job.sh (not edited). Environment (--export=ALL): KN_TRJ_MODE (make-tasks,
# check-only, repro, score), KN_TRJ_ARGS (the R script's arguments, space-separated, checked by the submitter and again here), KN_TRJ_LABEL, KN_TRJ_SLABEL,
# KN_TRJ_OUT, KN_TRJ_OWN. Same container call as the other jobs (kn_rscript of hpc/env.sh); no retry.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_TRJ_MODE:?}"; : "${KN_TRJ_ARGS:?}"; : "${KN_TRJ_LABEL:?}"; : "${KN_TRJ_OUT:?}"
[[ "${KN_TRJ_ARGS}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: KN_TRJ_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
[[ "${KN_TRJ_ARGS}" != *..* ]] || { echo "refused: KN_TRJ_ARGS holds .." >&2; exit 1; }
[[ "${KN_TRJ_LABEL}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ && ( -z "${KN_TRJ_SLABEL:-}" || "${KN_TRJ_SLABEL}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ) ]] || { echo "refused: a label with a bad character or beginning with a dot" >&2; exit 1; }
[[ "${KN_TRJ_OUT}" == "${KN_OUT}/run2/trj/${KN_TRJ_LABEL}" ]] || { echo "refused: KN_TRJ_OUT is not ${KN_OUT}/run2/trj/<label>" >&2; exit 1; }
[[ "${KN_SUPERSEDE:-}" != 1 ]] || { echo "refused: KN_SUPERSEDE=1 (a TRJ label is never overwritten)" >&2; exit 1; }
args=(); read -r -a args <<< "${KN_TRJ_ARGS}"
for x in "${args[@]}"; do case "${x}" in /*|--label|--out|--score-label|--check-only|--repro|--tables|--code-hash|--supersede) echo "refused: ${x} in KN_TRJ_ARGS" >&2; exit 1 ;; esac; done
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# the test-only and root variables never reach the container (audit 2.6, finding 16); this script sets none of them itself
unset APPTAINERENV_KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_TRJ_TEST APPTAINERENV_KN_TRJ_NBOOT APPTAINERENV_KN_E2_LOAD_SIM APPTAINERENV_KN_RUN2_DATASETS \
      APPTAINERENV_KN_RUN2_POPULATIONS APPTAINERENV_KN_RUN2_NODES
export APPTAINERENV_KN_TRJ_OUT="${KN_TRJ_OUT}" APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"
# rule 8, the R half again: the split-guard check of the job's files (the submitter's preparation job ran both checks). Stops before the mode if it fails or scans too few files.
IFS=' ' read -r -a own <<< "${KN_TRJ_OWN:?}"
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
[[ -n "${skip_list}" ]] || { echo "refused: cannot read .KSG_CHECK_SKIP from R/kn_split_guard_check.R" >&2; exit 1; }
n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done
n_expected=$(( ${#r_paths[@]} - n_skip ))
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
echo "split-guard check: exit ${st2}, scanned ${scanned:-?} R file(s), ${n_expected} must be scanned"; echo "${out2}"
if [[ ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: the split-guard check failed or scanned too few files" >&2; exit 1; fi
case "${KN_TRJ_MODE}" in
  make-tasks) script=R/kn_trj_make_tasks.R; args+=(--label "${KN_TRJ_LABEL}") ;;
  check-only) script=R/kn_trj_score.R; args=(--check-only --label "${KN_TRJ_LABEL}" "${args[@]}") ;;
  repro) script=R/kn_trj_score.R; args=(--repro --label "${KN_TRJ_LABEL}" --score-label "${KN_TRJ_SLABEL:?}" "${args[@]}") ;;
  score) script=R/kn_trj_score.R; args=(--tables --label "${KN_TRJ_LABEL}" --score-label "${KN_TRJ_SLABEL:?}" "${args[@]}") ;;
  *) echo "refused: KN_TRJ_MODE ${KN_TRJ_MODE}" >&2; exit 1 ;;
esac
echo "trj job ${SLURM_JOB_ID:-local} (${KN_TRJ_MODE}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "trj job: exit ${st}"
exit "${st}"
