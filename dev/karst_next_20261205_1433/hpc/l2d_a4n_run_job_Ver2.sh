#!/usr/bin/env bash
# L2D-A4n fix1: Ver2 of hpc/l2d_a4n_run_job.sh (which stays): the _Ver2 files of fix round 1 of step 3.1 part b are named; no other line is changed unless marked.   # L2D-A4n fix1
# L2D-A4n change (begin): new header; the original's header follows
# hpc/l2d_a4n_run_job_Ver2.sh -- one compute-node job of part b of step 3.1 (line L2d, Amendment 4) that is not an array: tables, classifications, start check, reference check, per-forecast check.   # L2D-A4n fix1
# A MARKED COPY of hpc/l2d_a4c_job_Ver2.sh (sha256 861335db5de4939d9c9a4a807bc8283d36fb9677551ba5e767be8e1e42c683c1).
# Changed lines stand between `L2D-A4n change (begin)` and `(end)`; every other line is the original's.
# L2D-A4n change (end)
# hpc/l2d_a4c_job.sh -- one compute-node job of stage 2 of amendment 4 (line L2d) that is not an array: tables, node lists, checks, classifications, the timing summary.
# Follows hpc/l2d_a4o_job_Ver2.sh (sha256 bebf2b41...); the forecast-side jobs of hpc/l2d_a4o_fc_job_Ver2.sh (674e1f43...) are merged into it. Full hashes: log/L2D_A4_2.1a.md.
# L2D-A4c fix1 (begin)
# L2D-A4n change (begin)
# Submitted by hpc/l2d_a4n_run_job_submit_Ver2.sh (not by hand; never run on a login node). Environment (--export=ALL): KN_L2D_JOB KN_L2D_LABEL KN_PROTOCOL_SHA KN_L2D_TABLE KN_L2D_ROWS_FILE KN_L2D_NODE_KINDS KN_L2D_STATES KN_L2D_JOBS.   # L2D-A4n fix1
# L2D-A4c fix1 (end)
# Every path the R script gets is made here from the label and the settings; only the table, the rows file, the node-kinds file and the two sacct files come from the submitter. lib_l2d_form3 is R_LIBS.
# L2D-A4n change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
# L2D-A4c fix1 (begin)
# L2D-A4n change (begin)
source "${kn_hpc}/hpc/l2d_a4n_run_gate_Ver2.sh" || exit 1   # L2D-A4n fix1
# L2D-A4c fix1 (end)
: "${KN_L2D_JOB:?}" "${KN_L2D_LABEL:?}"
l2d_a4n_label_ok "${KN_L2D_LABEL}" || { echo "refused: the label ${KN_L2D_LABEL} is not ${l2d_a4n_label_word}" >&2; exit 1; }
# L2D-A4n change (end)
unset KN_L2D_TEST KN_L2D_TEST_GATE KN_L2D_TEST_SMALL APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST_SMALL
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
label="${KN_L2D_LABEL}"; root="results_hpc/l2d/${label}"; t="${root}/tables"; mkdir -p "${t}"
# L2D-A4n change (begin)
re_rel='^[A-Za-z0-9_./-]*$'
for x in "${KN_L2D_TABLE:-}" "${KN_L2D_ROWS_FILE:-}" "${KN_L2D_NODE_KINDS:-}" "${KN_L2D_STATES:-}" "${KN_L2D_JOBS:-}"; do
# L2D-A4n change (end)
  [[ "${x}" =~ ${re_rel} && "${x}" != /* && "${x}" != *..* ]] || { echo "refused: a path that is not a relative path under KN_DIR: ${x}" >&2; exit 1; }
done
export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_form3"
# L2D-A4n change (begin)
l2d_a4nr_gate "${KN_DIR}" "${label}" || { echo "refused: the fits gate does not hold for job ${KN_L2D_JOB}" >&2; exit 1; }
proto() { l2d_a4nr_job_protocol "${KN_DIR}" "${label}" "${KN_PROTOCOL_SHA:-}" "$@" || exit 1; }
sacct_args() { [[ -n "${KN_L2D_STATES:-}" && -n "${KN_L2D_JOBS:-}" && -n "${KN_L2D_TABLE:-}" ]] || { echo "refused: the job ${KN_L2D_JOB} needs a table and its sacct files" >&2; exit 1; }; }
rows_arg() { [[ -n "${KN_L2D_ROWS_FILE:-}" ]] || { echo "refused: the job ${KN_L2D_JOB} needs a rows file" >&2; exit 1; }; }
kinds_arg() { [[ -n "${KN_L2D_NODE_KINDS:-}" ]] || { echo "refused: the job ${KN_L2D_JOB} needs the node-kinds file" >&2; exit 1; }; }
L=(--l2d-root "${root}"); units="${t}/tasks_l2d_a4n_units_source.tsv"; checks=R/kn_l2d_a4n_checks_Ver2.R; rc=R/kn_l2d_a4n_refcheck_Ver2.R   # L2D-A4n fix1
case "${KN_L2D_JOB}" in
  tables) script=R/kn_l2d_a4n_fit_tables_Ver2.R; args=(tables "${L[@]}") ;;   # L2D-A4n fix1
  fit_classify) sacct_args; proto "${KN_L2D_TABLE}"; script="${checks}"; args=(fit_classify "${L[@]}" --tasks "${KN_L2D_TABLE}" --states "${KN_L2D_STATES}" --jobs "${KN_L2D_JOBS}") ;;
  start_check) proto "${t}/tasks_l2d_a4n_fit_modes_forms.tsv" "${t}/tasks_l2d_a4n_fit_first_forms.tsv"; script="${checks}"; args=(start_check "${L[@]}") ;;
  fc_classify) sacct_args; proto "${KN_L2D_TABLE}"; script="${checks}"; args=(fc_classify "${L[@]}" --tasks "${KN_L2D_TABLE}" --states "${KN_L2D_STATES}" --jobs "${KN_L2D_JOBS}") ;;
  perfc) proto "${t}/tasks_l2d_a4n_fc_forms.tsv" "${t}/tasks_l2d_a4n_fc_formsu4.tsv"; script="${checks}"; args=(perfc "${L[@]}") ;;
  refcheck) proto "${units}"; script="${rc}"; args=("${L[@]}"); [[ -z "${KN_L2D_NODE_KINDS:-}" ]] || args+=(--node-kinds "${KN_L2D_NODE_KINDS}") ;;
  refcheck_kinds) proto "${units}"; rows_arg; kinds_arg; script="${rc}"; args=("${L[@]}" --tag kinds --rows-file "${KN_L2D_ROWS_FILE}" --node-kinds "${KN_L2D_NODE_KINDS}") ;;
  refcheck_eval) proto "${units}"; rows_arg; script="${rc}"; args=("${L[@]}" --eval-only --rows-file "${KN_L2D_ROWS_FILE}")
    for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim; do [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing (the patched simulators of stage C)" >&2; exit 1; }; done
    KN_LIB="${KN_DIR}/lib_l2d_cpl_rvsim"                  # kn_rscript passes it as RVSIM_LIB
    export APPTAINERENV_KN_CPL_CODE="${KN_DIR}/lib_l2d_cpl_code" ;;
  refcheck_second) proto "${units}"; rows_arg; kinds_arg; script="${rc}"; args=("${L[@]}" --tag second --rows-file "${KN_L2D_ROWS_FILE}" --node-kinds "${KN_L2D_NODE_KINDS}") ;;
  refcheck_collect) proto "${units}"; script="${rc}"; args=("${L[@]}" --collect) ;;
  records) sacct_args; proto "${KN_L2D_TABLE}"   # L2D-A4n fix1 (begin): the records of the listed tasks, a reading aid
    [[ "${KN_L2D_LIST:-}" =~ ^[0-9]+(-[0-9]+)?(,[0-9]+(-[0-9]+)?)*$ ]] || { echo "refused: records needs a task list" >&2; exit 1; }
    script="${checks}"; args=(records "${L[@]}" --tasks "${KN_L2D_TABLE}" --list "${KN_L2D_LIST}" --states "${KN_L2D_STATES}" --jobs "${KN_L2D_JOBS}") ;;   # L2D-A4n fix1 (end)
# L2D-A4n change (end)
  *) echo "refused: KN_L2D_JOB ${KN_L2D_JOB}" >&2; exit 1 ;;
esac
echo "l2d job ${SLURM_JOB_ID:-local} (${KN_L2D_JOB}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
# L2D-A4c fix1 (end)
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "l2d job: exit ${st}"
exit "${st}"
