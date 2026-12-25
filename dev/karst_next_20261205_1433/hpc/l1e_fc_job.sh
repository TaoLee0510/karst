#!/usr/bin/env bash
# One compute-node job of stage F (step F.3): the R script of its mode on the label folder. Submitted by hpc/l1e_fc_job_submit.sh (not by hand; never run on a login
# node: HPC login-node rule of 2026-12-13). Environment (--export=ALL): KN_L1E_FC_MODE (make-tasks, check-only, repro, tables, compare), KN_L1E_FC_ARGS (the R script's
# arguments, space-separated, checked by the submitter and again here), KN_L1E_FC_LABEL, KN_L1E_FC_SLABEL, KN_L1E_FC_OUT. Same container call as the other jobs
# (kn_rscript of hpc/env.sh); no retry.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L1E_FC_MODE:?}"; : "${KN_L1E_FC_ARGS:?}"; : "${KN_L1E_FC_LABEL:?}"; : "${KN_L1E_FC_OUT:?}"
[[ "${KN_L1E_FC_ARGS}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: KN_L1E_FC_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
[[ "${KN_L1E_FC_LABEL}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ && ( -z "${KN_L1E_FC_SLABEL:-}" || "${KN_L1E_FC_SLABEL}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ) ]] || { echo "refused: a label with a bad character or beginning with a dot" >&2; exit 1; }
[[ "${KN_L1E_FC_OUT}" == "${KN_OUT}/run2/l1e_fc/${KN_L1E_FC_LABEL}" ]] || { echo "refused: KN_L1E_FC_OUT is not ${KN_OUT}/run2/l1e_fc/" >&2; exit 1; }
[[ "${KN_SUPERSEDE:-}" != 1 ]] || { echo "refused: KN_SUPERSEDE=1 (a stage F label is never overwritten)" >&2; exit 1; }
args=(); read -r -a args <<< "${KN_L1E_FC_ARGS}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
export APPTAINERENV_KN_L1E_FC_OUT="${KN_L1E_FC_OUT}" APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"
# rule 8, the R half: the split-guard check of the job's files (the submitter ran the static check; no R runs on a login node). Stops before the mode if it fails or scans too few files.
IFS=' ' read -r -a own <<< "${KN_L1E_FC_OWN:?}"
r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
[[ -n "${skip_list}" ]] || { echo "refused: cannot read .KSG_CHECK_SKIP from R/kn_split_guard_check.R" >&2; exit 1; }
n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done
n_expected=$(( ${#r_paths[@]} - n_skip ))
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" 2>&1)" || st2=$?
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
echo "split-guard check: exit ${st2}, scanned ${scanned:-?} R file(s), ${n_expected} must be scanned"; echo "${out2}"
if [[ ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: the split-guard check failed or scanned too few files" >&2; exit 1; fi
case "${KN_L1E_FC_MODE}" in
  make-tasks) script=R/kn_l1e_fc_make_tasks.R; args+=(--label "${KN_L1E_FC_LABEL}") ;;
  check-only) script=R/kn_l1e_fc_score.R; args=(--check-only "${args[@]}") ;;
  repro) script=R/kn_l1e_fc_score.R; args=(--repro "${args[@]}" --score-label "${KN_L1E_FC_SLABEL:?}") ;;
  tables) script=R/kn_l1e_fc_score.R; args=(--tables "${args[@]}" --score-label "${KN_L1E_FC_SLABEL:?}") ;;
  compare) script=R/kn_l1e_fc_score.R; args=(--compare "${args[@]}") ;;
  *) echo "refused: KN_L1E_FC_MODE ${KN_L1E_FC_MODE}" >&2; exit 1 ;;
esac
echo "l1e_fc job ${SLURM_JOB_ID:-local} (${KN_L1E_FC_MODE}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "l1e_fc job: exit ${st}"
exit "${st}"
