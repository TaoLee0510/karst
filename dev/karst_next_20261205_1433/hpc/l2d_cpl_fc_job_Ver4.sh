#!/usr/bin/env bash
# L2D_C.F3 (begin; replaces lines 2-21 of the original; header)
# hpc/l2d_cpl_fc_job.sh -- one compute-node job of the forecast side of stage C of line L2d (step C.F3; design/D2d_COUPLING_FC_r4.md (sha256 729bae6a1673bcb300721c178d30c513ff9a2138d58ac6e8a445994955907ac2) 6, 7): the R script of its mode on the label folder.
# A MARKED COPY of hpc/l2d_s6_fc_job_Ver5.sh (stage 6's, sha256 7061b7a90dff67c91bfccc3e9e07f511b509d7ab1103290260d4dcbd01ad9163, the version in code_set_s6_v6.txt). Every change is marked `L2D_C.F3`; every other line is the original's.
# Submitted by hpc/l2d_cpl_fc_job_submit.sh (not by hand; never run on a login node: HPC login-node rule of 2026-12-13). Environment (--export=ALL): KN_L2D_FC_MODE, KN_L2D_FC_ARGS (the R script's arguments,
# space-separated, checked by the submitter and again here), KN_L2D_LABEL (l2d_cpl_<date>), KN_L2D_SLABEL (the score label, tables), KN_L2D_FC_OWN. Same container call as the other jobs (kn_rscript of hpc/env.sh); no retry.
#   make-tasks   R/kn_l2d_cpl_fc_make_tasks.R MODE --l2d-root <label folder> ARGS     (MODE check, ref_first, ref_main, probe, fc_first, fc_first_u4, fc_main, fc_main_u4 or units is the first argument; `probe` runs under lib_l2d_form3: it opens the fit records)
#   presence     R/kn_l2d_cpl_fc_score.R --presence --l2d-root ... ARGS
#   checks       R/kn_l2d_cpl_fc_score.R --checks --l2d-root ... ARGS
#   probe        R/kn_l2d_cpl_fc_score.R --probe --l2d-root ... ARGS                  (R_LIBS = lib_l2d_form3, so that the fit records are read as the fit side reads them)
#   classify     R/kn_l2d_cpl_fc_score.R --classify KIND --l2d-root ... ARGS          (the runner library's own classification of a forecast table; the usage files were written by the submitter)
#   refcheck     R/kn_l2d_cpl_fc_refcheck.R --l2d-root ... ARGS                       (C1 to C4 on the references; the PATCHED simulators are loaded: RVSIM_LIB = lib_l2d_cpl_rvsim, KN_CPL_CODE = lib_l2d_cpl_code)
#   tables       R/kn_l2d_cpl_fc_score.R --tables --l2d-root ... ARGS --score-label S
#   compare      R/kn_l2d_cpl_fc_score.R --compare DIR_A DIR_B
# Every mode except `probe` (and make-tasks probe) runs in package E's forecast environment: no stage library is on the library path. The test switch KN_L2D_CPLFC_GATE_ONLY is refused under Slurm and KN_SUPERSEDE is refused.
# L2D_C.F3 (end)
# L2D_C.F4_fix (begin; header of the fix round)
# hpc/l2d_cpl_fc_job_Ver3.sh: the fix round of step L2D_C.F4_fix on hpc/l2d_cpl_fc_job.sh (the first version stays). Changed: the Ver2 R scripts; three modes more: `protocol` and `axis` (R/kn_l2d_cpl_fc_make_tasks_Ver3.R: the protocol file from the one   # L2D_C.F4_fix2
# fixed list after the axis check, and the axis check alone; audit 5, 11) and `refcollect` (R/kn_l2d_cpl_fc_score_Ver3.R --refcheck-collect: the readings of C1 to C4 put together and the bound of the node rule; audit 7).   # L2D_C.F4_fix2
# L2D_C.F4_fix (end)
# L2D_C.F5r2 (begin; header of step C.F5r2: R2 judged by the size of the difference, Tao 2026-12-21, log/ruling_l2d_cpl_fc_R2.txt)
# hpc/l2d_cpl_fc_job_Ver4.sh: Ver4 of hpc/l2d_cpl_fc_job_Ver3.sh (Ver3 stays). Every changed line carries `L2D_C.F5r2`. Changed: every mode that ran R/kn_l2d_cpl_fc_score_Ver3.R runs R/kn_l2d_cpl_fc_score_Ver4.R; the new mode
# `protocol-again` runs hpc/l2d_cpl_fc_protocol_Ver4.sh (a shell script, not R: it writes the protocol file again from hpc/l2d_cpl_fc_protocol_list_Ver4.txt and keeps the first one). The make-tasks and refcheck scripts are the Ver3 files.
# L2D_C.F5r2 (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-FC change (begin; the switch and KN_SUPERSEDE are refused in a task)
[[ -z "${KN_L2D_CPLFC_GATE_ONLY:-}" || -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_CPLFC_GATE_ONLY is set under Slurm" >&2; exit 1; }   # L2D-S6 change   # L2D_C.F3
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-C label is never overwritten)" >&2; exit 1; }   # L2D-S6 change   # L2D_C.F3
# L2D-FC change (end)
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L2D_FC_MODE:?}"; : "${KN_L2D_FC_ARGS:?}"; : "${KN_L2D_LABEL:?}"   # L2D-FC change
[[ "${KN_L2D_FC_ARGS}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: KN_L2D_FC_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }   # L2D-FC change
[[ "${KN_L2D_LABEL}" =~ ^l2d_cpl_[A-Za-z0-9_.-]+$ && ( -z "${KN_L2D_SLABEL:-}" || "${KN_L2D_SLABEL}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ) ]] || { echo "refused: the label is not l2d_cpl_<date>, or the score label has a bad character or begins with a dot" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
args=(); read -r -a args <<< "${KN_L2D_FC_ARGS}"   # L2D-FC change
# L2D-FC fix1 (remark 13): the engine test switch of package E can never reach a task
unset KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP   # L2D-FC fix1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-FC change (begin; the label folder and the library of the mode)
root="results_hpc/l2d/${KN_L2D_LABEL}"
export APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"
unset APPTAINERENV_R_LIBS             # package E's forecast environment: no stage library, whatever the submitting shell had
# L2D-S6 change (begin; the probe jobs run under lib_l2d_form3, whose build hash is the constant of G1)
l2d_cpl_probe_job=0   # L2D_C.F3
# L2D_C.F3 (begin; replaces lines 44-44 of the original; the probe job)
if [[ "${KN_L2D_FC_MODE}" == probe || ( "${KN_L2D_FC_MODE}" == make-tasks && "${args[0]:-}" == probe ) ]]; then l2d_cpl_probe_job=1; fi
# L2D_C.F3 (end)
l2d_cpl_build_const="c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938"   # L2D-S6 build constant (G1): the full 64-digit build hash of lib_l2d_form3 (build_sha256 of its L2D_BUILD.tsv, pasted by the main session)   # L2D-S6 build constant filled   # L2D_C.F3
l2d_cpl_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }   # L2D_C.F3
if [[ "${l2d_cpl_probe_job}" == 1 ]]; then   # L2D_C.F3
  lib="${KN_DIR}/lib_l2d_form3/karst"
  for f in DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so; do [[ -f "${lib}/${f}" ]] || { echo "refused: the library file ${lib}/${f} is missing" >&2; exit 1; }; done
  bhash="$(cd "${lib}" && l2d_cpl_sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | l2d_cpl_sha | awk '{ print $1 }')"   # L2D_C.F3
  [[ "${#l2d_cpl_build_const}" -eq 64 && "${bhash}" == "${l2d_cpl_build_const}" ]] || { echo "refused: the build hash of lib_l2d_form3 (${bhash}) is not the constant of G1 (or the constant is not filled in)" >&2; exit 1; }   # L2D_C.F3
  export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_form3"
fi
# L2D-S6 change (end)
# L2D_C.F3 (begin; inserted before line 55 of the original; patched simulators for refcheck)
# L2D_C.F3: the references' checks (C1 to C4) evaluate the landscapes of stage C with the PATCHED simulators (RVSIM_LIB, KN_CPL_CODE), never through R_LIBS
if [[ "${KN_L2D_FC_MODE}" == refcheck ]]; then
  for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim; do [[ -d "${KN_DIR}/${d}" ]] || { echo "refused: ${KN_DIR}/${d} is missing (the patched simulators of stage C)" >&2; exit 1; }; done
  KN_LIB="${KN_DIR}/lib_l2d_cpl_rvsim"; export APPTAINERENV_KN_CPL_CODE="${KN_DIR}/lib_l2d_cpl_code"
fi
# L2D_C.F3 (end)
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
# L2D_C.F3 (begin; replaces lines 67-80 of the original; the modes of stage C)
# L2D_C.F3: the job list of stage C: make-tasks, presence, checks, probe, classify, refcheck, tables, compare
case "${KN_L2D_FC_MODE}" in
  make-tasks) script=R/kn_l2d_cpl_fc_make_tasks_Ver3.R; args=("${args[0]}" --l2d-root "${root}" "${args[@]:1}") ;;   # L2D_C.F4_fix: the Ver2 scripts in the whole list   # L2D_C.F4_fix2
  protocol|axis) script=R/kn_l2d_cpl_fc_make_tasks_Ver3.R; args=("${KN_L2D_FC_MODE}" --l2d-root "${root}" "${args[@]}") ;;   # L2D_C.F4_fix   # L2D_C.F4_fix2
  presence) script=R/kn_l2d_cpl_fc_score_Ver4.R; args=(--presence --l2d-root "${root}" "${args[@]}") ;;   # L2D_C.F4_fix   # L2D_C.F4_fix2   # L2D_C.F5r2
  checks) script=R/kn_l2d_cpl_fc_score_Ver4.R; args=(--checks --l2d-root "${root}" "${args[@]}") ;;   # L2D_C.F4_fix   # L2D_C.F4_fix2   # L2D_C.F5r2
  probe) script=R/kn_l2d_cpl_fc_score_Ver4.R; args=(--probe --l2d-root "${root}" "${args[@]}") ;;   # L2D_C.F4_fix   # L2D_C.F4_fix2   # L2D_C.F5r2
  classify) script=R/kn_l2d_cpl_fc_score_Ver4.R; args=(--classify "${args[0]}" --l2d-root "${root}" "${args[@]:1}") ;;   # L2D_C.F4_fix   # L2D_C.F4_fix2   # L2D_C.F5r2
  refcheck) script=R/kn_l2d_cpl_fc_refcheck_Ver3.R; args=(--l2d-root "${root}" "${args[@]}") ;;   # L2D_C.F4_fix   # L2D_C.F4_fix2
  refcollect) script=R/kn_l2d_cpl_fc_score_Ver4.R; args=(--refcheck-collect --l2d-root "${root}" "${args[@]}") ;;   # L2D_C.F4_fix   # L2D_C.F4_fix2   # L2D_C.F5r2
  seconds) script=R/kn_l2d_cpl_fc_score_Ver4.R; args=(--seconds --l2d-root "${root}" "${args[@]}") ;;   # L2D_C.F4_fix: the table of CPU seconds per form (remark 26)   # L2D_C.F4_fix2   # L2D_C.F5r2
  tables) script=R/kn_l2d_cpl_fc_score_Ver4.R; args=(--tables --l2d-root "${root}" "${args[@]}" --score-label "${KN_L2D_SLABEL:?}") ;;   # L2D_C.F4_fix   # L2D_C.F4_fix2   # L2D_C.F5r2
  compare) script=R/kn_l2d_cpl_fc_score_Ver4.R; args=(--compare "${args[@]}") ;;   # L2D_C.F4_fix   # L2D_C.F4_fix2   # L2D_C.F5r2
  protocol-again) script=hpc/l2d_cpl_fc_protocol_Ver4.sh; args=(--l2d-root "${root}" "${args[@]}") ;;   # L2D_C.F5r2
  *) echo "refused: KN_L2D_FC_MODE ${KN_L2D_FC_MODE}" >&2; exit 1 ;;
esac
# L2D_C.F3 (end)
echo "l2d_cpl_fc job ${SLURM_JOB_ID:-local} (${KN_L2D_FC_MODE}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
st=0   # L2D_C.F5r2 (begin; the protocol script is a shell script)
if [[ "${KN_L2D_FC_MODE}" == protocol-again ]]; then bash "${script}" "${args[@]}" || st=$?; else kn_rscript "${script}" "${args[@]}" || st=$?; fi
# L2D_C.F5r2 (end)
echo "l2d_cpl_fc job: exit ${st}"   # L2D-FC change   # L2D-S6 change   # L2D_C.F3
exit "${st}"
