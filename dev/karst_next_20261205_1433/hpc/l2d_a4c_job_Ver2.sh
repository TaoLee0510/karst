#!/usr/bin/env bash
# hpc/l2d_a4c_job.sh -- one compute-node job of stage 2 of amendment 4 (line L2d) that is not an array: tables, node lists, checks, classifications, the timing summary.
# Follows hpc/l2d_a4o_job_Ver2.sh (sha256 bebf2b41...); the forecast-side jobs of hpc/l2d_a4o_fc_job_Ver2.sh (674e1f43...) are merged into it. Full hashes: log/L2D_A4_2.1a.md.
# L2D-A4c fix1 (begin)
# Submitted by hpc/l2d_a4c_job_submit_Ver2.sh (not by hand; never run on a login node). Environment (--export=ALL): KN_L2D_JOB KN_L2D_LABEL KN_PROTOCOL_SHA KN_L2D_TABLE KN_L2D_SCOPE KN_L2D_NODE_KINDS KN_L2D_STATES KN_L2D_JOBS.
# L2D-A4c fix1 (end)
# Every path the R script gets is made here from the label and the settings; only the table, the scope, the node-kinds file and the two sacct files come from the submitter. lib_l2d_form3 is R_LIBS.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
# L2D-A4c fix1 (begin)
source "${kn_hpc}/hpc/l2d_a4c_gate_Ver2.sh" || exit 1
# L2D-A4c fix1 (end)
: "${KN_L2D_JOB:?}" "${KN_L2D_LABEL:?}"
l2d_a4c_label_ok "${KN_L2D_LABEL}" || { echo "refused: the label ${KN_L2D_LABEL} is not ${l2d_a4c_label_word}" >&2; exit 1; }
unset KN_L2D_TEST KN_L2D_TEST_GATE KN_L2D_TEST_SMALL APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST_SMALL
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
label="${KN_L2D_LABEL}"; root="results_hpc/l2d/${label}"; t="${root}/tables"; mkdir -p "${t}"
stagec="results_hpc/l2d/${l2d_a4c_data_label}"; s3="results_hpc/l2d/${l2d_a4c_s3_label}"; run2="results/run2"
re_rel='^[A-Za-z0-9_./-]*$'
for x in "${KN_L2D_TABLE:-}" "${KN_L2D_NODE_KINDS:-}" "${KN_L2D_STATES:-}" "${KN_L2D_JOBS:-}"; do
  [[ "${x}" =~ ${re_rel} && "${x}" != /* && "${x}" != *..* ]] || { echo "refused: a path that is not a relative path under KN_DIR: ${x}" >&2; exit 1; }
done
export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_form3"
l2d_a4c_gate "${KN_DIR}" "${label}" code || { echo "refused: the code gate does not hold for job ${KN_L2D_JOB}" >&2; exit 1; }
chk_fit_tabs=("${t}/tasks_l2d_a4c_fit_check_u1.tsv" "${t}/tasks_l2d_a4c_fit_check_alfak_dev.tsv" "${t}/tasks_l2d_a4c_fit_check_alfak_main.tsv")
chk_fc_tabs=("${t}/tasks_l2d_a4c_fc_check_alfak_dev.tsv" "${t}/tasks_l2d_a4c_fc_check_alfak_main.tsv" "${t}/tasks_l2d_a4c_fc_check_neutral.tsv")
# the protocol set of a forecast table
set_of() { case "$(basename "$1")" in tasks_l2d_a4c_fc_probe.tsv) echo fc_probe ;; tasks_l2d_a4c_fc_rerun_*.tsv) echo fc_rerun ;; tasks_l2d_a4c_fc_*.tsv) echo fc ;; *) echo "refused: $1 is not a forecast table" >&2; return 1 ;; esac; }
proto() { local set="$1"; shift; l2d_a4c_job_protocol "${KN_DIR}" "${label}" "${set}" "${KN_PROTOCOL_SHA:-}" "$@" || exit 1; }
sacct_args() { [[ -n "${KN_L2D_STATES:-}" && -n "${KN_L2D_JOBS:-}" && -n "${KN_L2D_TABLE:-}" ]] || { echo "refused: the job ${KN_L2D_JOB} needs a table and its sacct files" >&2; exit 1; }; }
L=(--l2d-root "${root}")
# L2D-A4c fix1 (begin)
case "${KN_L2D_JOB}" in
  fit_tables) script=R/kn_l2d_a4c_tasks.R; args=(fit "${L[@]}" --stagec-root "${stagec}" --s3-root "${s3}") ;;
  fc_tables) script=R/kn_l2d_a4c_fc_make_tasks.R; args=(fc "${L[@]}" --stagec-root "${stagec}") ;;
  probe_table) proto fits "${t}/tasks_l2d_a4c_fit_timing_u1.tsv"; script=R/kn_l2d_a4c_fc_make_tasks.R; args=(probe "${L[@]}" --stagec-root "${stagec}") ;;
  rerun_tables) script=R/kn_l2d_a4c_fc_make_tasks.R; args=(rerun "${L[@]}") ;;
  fit_nodes) proto fits "${chk_fit_tabs[@]}"; script=R/kn_l2d_a4c_checks_Ver2.R; args=(nodes "${L[@]}" --s3-root "${s3}" --run2-root "${run2}") ;;
  fit_check) proto fits "${chk_fit_tabs[@]}"; [[ -n "${KN_L2D_NODE_KINDS:-}" ]] || { echo "refused: fit_check needs the node-kinds file" >&2; exit 1; }
    script=R/kn_l2d_a4c_checks_Ver2.R; args=(checkfit "${L[@]}" --s3-root "${s3}" --run2-root "${run2}" --node-kinds "${KN_L2D_NODE_KINDS}") ;;
  fit_classify) sacct_args; proto fits "${KN_L2D_TABLE}"; script=R/kn_l2d_a4c_checks_Ver2.R; args=(classify "${L[@]}" --tasks "${KN_L2D_TABLE}" --states "${KN_L2D_STATES}" --jobs "${KN_L2D_JOBS}") ;;
  fc_nodes) proto fc "${chk_fc_tabs[@]}"; script=R/kn_l2d_a4c_fc_checks_Ver2.R; args=(nodes "${L[@]}" --run2-root "${run2}") ;;
  fc_check) proto fc "${chk_fc_tabs[@]}"; [[ -n "${KN_L2D_NODE_KINDS:-}" ]] || { echo "refused: fc_check needs the node-kinds file" >&2; exit 1; }
    script=R/kn_l2d_a4c_fc_checks_Ver2.R; args=(checkfc "${L[@]}" --run2-root "${run2}" --node-kinds "${KN_L2D_NODE_KINDS}") ;;
  fc_classify) sacct_args; s="$(set_of "${KN_L2D_TABLE}")" || exit 1; proto "${s}" "${KN_L2D_TABLE}"
    script=R/kn_l2d_a4c_fc_checks_Ver2.R; args=(classify "${L[@]}" --tasks "${KN_L2D_TABLE}" --states "${KN_L2D_STATES}" --jobs "${KN_L2D_JOBS}" --stagec-root "${stagec}" --run2-root "${run2}") ;;
  probe_check) sacct_args; proto fc_probe "${t}/tasks_l2d_a4c_fc_probe.tsv"; script=R/kn_l2d_a4c_fc_checks_Ver2.R; args=(probe "${L[@]}" --stagec-root "${stagec}" --states "${KN_L2D_STATES}" --jobs "${KN_L2D_JOBS}") ;;
  perfc) [[ "${KN_L2D_SCOPE:-}" == timing || "${KN_L2D_SCOPE:-}" == all ]] || { echo "refused: perfc needs the scope timing or all" >&2; exit 1; }
    proto fc "${t}/tasks_l2d_a4c_fc_timing_u1.tsv" "${t}/tasks_l2d_a4c_fc_main_forms.tsv"; script=R/kn_l2d_a4c_fc_checks_Ver2.R; args=(perfc "${L[@]}" --stagec-root "${stagec}" --scope "${KN_L2D_SCOPE}") ;;
  timing) proto fc "${t}/tasks_l2d_a4c_fc_timing_u1.tsv"; script=R/kn_l2d_a4c_fc_checks_Ver2.R; args=(timing "${L[@]}"); if [[ -n "${KN_L2D_STATES:-}" && -n "${KN_L2D_JOBS:-}" ]]; then args+=(--sacct "${KN_L2D_STATES}" --jobs "${KN_L2D_JOBS}"); fi ;;
  *) echo "refused: KN_L2D_JOB ${KN_L2D_JOB}" >&2; exit 1 ;;
esac
echo "l2d job ${SLURM_JOB_ID:-local} (${KN_L2D_JOB}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
# L2D-A4c fix1 (end)
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "l2d job: exit ${st}"
exit "${st}"
