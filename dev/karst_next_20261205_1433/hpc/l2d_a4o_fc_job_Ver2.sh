#!/usr/bin/env bash
# L2D-A4o fix1: Ver2 of l2d_a4o_fc_job.sh (sha256 7526dbc23886ac43f7d7e75147ee2aacd7d7d7828ad31abb5ae84e8d9e17e90b), step L2D_A4_1.2a_fix after the audit log/L2D_A4_1.3a.md; every change against it is marked `L2D-A4o fix1` (one line, or a block).
# L2D-A4o change (begin; replaces lines 2-21 of the original)
# l2d_a4o_fc_job_Ver2.sh -- one compute-node job of the forecast side of stage 1 of amendment 4 (line L2d): the forecast tables, the probe check, the per-forecast checks, the comparison with stage 6 and the classification.   # L2D-A4o fix1
# A MARKED COPY of hpc/l2d_s6_fc_job_Ver5.sh (sha256 7061b7a90dff67c91bfccc3e9e07f511b509d7ab1103290260d4dcbd01ad9163). Every change is marked `L2D-A4o change` (one line, or a block between
# `L2D-A4o change (begin ...)` and `L2D-A4o change (end)`); every other line is the original's. Specification: PLAN_L2d_AMENDMENT_4_r4.md (sha256 e94b702674d092046305d21fe17967eac7b1c42a19e748566e5eefcca1a073b5) 6.3, 8.4.
# Submitted by hpc/l2d_a4o_fc_job_submit_Ver2.sh (not by hand; never run on a login node). Environment (--export=ALL): KN_L2D_FC_MODE, KN_L2D_FC_ARGS (may be empty), KN_L2D_FC_OWN, KN_L2D_LABEL.   # L2D-A4o fix1
#   make-fc     R/kn_l2d_a4o_fc_make_tasks_Ver2.R fc      (--s1-dir DIR --missing FILE)   # L2D-A4o fix1
#   make-probe  R/kn_l2d_a4o_fc_make_tasks_Ver2.R probe   (--run2-root is added here: package E's run2 folder)          lib_l2d_form3   # L2D-A4o fix1
#   make-rerun  R/kn_l2d_a4o_fc_make_tasks_Ver2.R rerun   # L2D-A4o fix1
#   probe       R/kn_l2d_a4o_fc_checks_Ver2.R probe       (--tasks TABLE --states FILE --jobs FILE)                     lib_l2d_form3   # L2D-A4o fix1
#   perfc       R/kn_l2d_a4o_fc_checks_Ver2.R perfc                                                                    lib_l2d_form3   # L2D-A4o fix1
#   nodes       R/kn_l2d_a4o_fc_checks_Ver2.R nodes       (--s6-root DIR)   # L2D-A4o fix1
#   compare     R/kn_l2d_a4o_fc_checks_Ver2.R compare     (--s6-root DIR --node-kinds FILE)                             lib_l2d_form3   # L2D-A4o fix1
#   classify    R/kn_l2d_a4o_fc_checks_Ver2.R classify    (--tasks TABLE --states FILE --jobs FILE)   # L2D-A4o fix1
# The code gate is checked before the Rscript call; the modes that open fit records run under lib_l2d_form3, whose build hash the gate checks.
# L2D-A4o change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-A4o change (begin; replaces lines 24-27 of the original)
[[ -z "${KN_L2D_A4O_GATE_ONLY:-}" || -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_A4O_GATE_ONLY is set under Slurm" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a label is never overwritten)" >&2; exit 1; }
# L2D-A4o change (end)
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
# L2D-A4o change (begin; replaces lines 30-33 of the original)
: "${KN_L2D_FC_MODE:?}"; : "${KN_L2D_LABEL:?}"; KN_L2D_FC_ARGS="${KN_L2D_FC_ARGS:-}"
source "${kn_hpc}/hpc/l2d_a4o_gate_Ver2.sh" || exit 1   # L2D-A4o fix1
re_args='^[A-Za-z0-9_./,+ -]*$'
[[ "${KN_L2D_FC_ARGS}" =~ ${re_args} ]] || { echo "refused: KN_L2D_FC_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }
l2d_a4o_label_ok "${KN_L2D_LABEL}" || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_a4own_<date>" >&2; exit 1; }
args=(); read -r -a args <<< "${KN_L2D_FC_ARGS}"
for x in "${args[@]:-}"; do [[ -z "${x}" || ( "${x}" != /* && "${x}" != *..* ) ]] || { echo "refused: the arguments must be relative paths under KN_DIR (${x})" >&2; exit 1; }; done
# L2D-A4o change (end)
# L2D-FC fix1 (remark 13): the engine test switch of package E can never reach a task
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP   # L2D-FC fix1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-A4o change (begin; replaces lines 38-55 of the original)
root="results_hpc/l2d/${KN_L2D_LABEL}"
export APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"
unset APPTAINERENV_R_LIBS             # no stage library, whatever the submitting shell had
unset KN_L2D_TEST KN_L2D_TEST_SMALL APPTAINERENV_KN_L2D_TEST APPTAINERENV_KN_L2D_TEST_SMALL
# the code gate before the Rscript call
l2d_a4o_gate "${KN_DIR}" "${KN_L2D_LABEL}" code || { echo "refused: the code gate does not hold for job ${KN_L2D_FC_MODE}" >&2; exit 1; }
case "${KN_L2D_FC_MODE}" in make-probe|probe|perfc|compare) export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_form3" ;; esac
# L2D-A4o change (end)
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
# L2D-A4o change (begin; replaces lines 67-80 of the original)
case "${KN_L2D_FC_MODE}" in
  make-fc) script=R/kn_l2d_a4o_fc_make_tasks_Ver2.R; args=(fc --l2d-root "${root}" ${args[@]+"${args[@]}"}) ;;   # L2D-A4o fix1
  make-probe) script=R/kn_l2d_a4o_fc_make_tasks_Ver2.R; args=(probe --l2d-root "${root}" --run2-root "${KN_OUT}/run2" ${args[@]+"${args[@]}"}) ;;   # L2D-A4o fix1
  make-rerun) script=R/kn_l2d_a4o_fc_make_tasks_Ver2.R; args=(rerun --l2d-root "${root}" ${args[@]+"${args[@]}"}) ;;   # L2D-A4o fix1
  probe|perfc|nodes|compare|classify) script=R/kn_l2d_a4o_fc_checks_Ver2.R; args=("${KN_L2D_FC_MODE}" --l2d-root "${root}" ${args[@]+"${args[@]}"}) ;;   # L2D-A4o fix1
  *) echo "refused: KN_L2D_FC_MODE ${KN_L2D_FC_MODE}" >&2; exit 1 ;;
esac
# L2D-A4o change (end)
# L2D-A4o fix1 (begin; S1: the protocol file of the step, checked before R)
t="${root}/tables"
val_of() { local i; for ((i = 0; i < ${#args[@]}; i++)); do [[ "${args[$i]}" == "$1" ]] && { echo "${args[$((i + 1))]:-}"; return; }; done; }
need_protocol() { l2d_a4o_job_protocol "${KN_DIR}" "${KN_L2D_LABEL}" "$1" "${KN_PROTOCOL_SHA:-}" "${@:2}" || exit 1; }
case "${KN_L2D_FC_MODE}" in
  make-fc) need_protocol fits "${t}/tasks_l2d_a4o_first.tsv" "${t}/tasks_l2d_a4o_rest.tsv" ;;
  make-probe) need_protocol fits "${t}/tasks_l2d_a4o_first.tsv" "${t}/tasks_l2d_a4o_rest.tsv"
    for b in tasks_l2d_a4o_fc_first.tsv tasks_l2d_a4o_fc_rest.tsv; do
      mfs="$(awk -F'\t' -v b="${b}" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${t}/tasks_l2d_a4o_fc_manifest.tsv" | head -1)"
      [[ -n "${mfs}" && -f "${t}/${b}" && "${mfs}" == "$(l2d_a4o_sha1 "${t}/${b}")" ]] || { echo "refused: ${t}/${b} is not the table of the forecast manifest" >&2; exit 1; }
    done ;;
  make-rerun|nodes|compare) need_protocol fc "${t}/tasks_l2d_a4o_fc_first.tsv" ;;
  probe) need_protocol fc "$(val_of --tasks)" ;;
  perfc) ptabs=("${t}/tasks_l2d_a4o_fc_first.tsv" "${t}/tasks_l2d_a4o_fc_rest.tsv")
    for m in alfak_dev alfak_main; do [[ ! -f "${t}/tasks_l2d_a4o_fc_${m}.tsv" ]] || ptabs+=("${t}/tasks_l2d_a4o_fc_${m}.tsv"); done
    need_protocol fc "${ptabs[@]}" ;;
  classify) ctab="$(val_of --tasks)"; cset=fc; [[ "${ctab##*/}" != tasks_l2d_a4o_fc_rerun.tsv ]] || cset=fc_rerun
    need_protocol "${cset}" "${ctab}" ;;
esac
# L2D-A4o fix1 (end)
echo "l2d_a4o_fc job ${SLURM_JOB_ID:-local} (${KN_L2D_FC_MODE}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"   # L2D-A4o change
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "l2d_a4o_fc job: exit ${st}"   # L2D-A4o change
exit "${st}"
