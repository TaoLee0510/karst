#!/usr/bin/env bash
# l2d_s6_fc_job_Ver5.sh, step 6.13fix (L2D_6.13fix, 2026-12-20): Ver5 of l2d_s6_fc_job_Ver4.sh (unchanged); the names of the R scripts that follow the fix of the unit step for data sets planned in one arm only (kn_l2d_s6_fc_units_Ver4.R, kn_l2d_s6_fc_score_Ver4.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D_6.13fix`. L2D_6.13fix
# l2d_s6_fc_job_Ver4.sh, step 6.12fix (L2D_6.4, 2026-12-20): Ver4 of l2d_s6_fc_job_Ver3.sh (unchanged); the names of the R scripts of defects 1 and 2 (kn_l2d_s6_export_Ver3.R, kn_l2d_s6_fc_units_Ver3.R, kn_l2d_s6_fc_score_Ver3.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D-S6 fix3`. L2D-S6 fix3
# Ver3 of l2d_s6_fc_job_Ver2.sh (sha256 c1717356344dc07921ecf5b22b203f23462941d4ba0c120aaf8395f620aafb4f), step 6.6b (L2D_6.6b, 2026-12-20): the build constant of G1 filled in with the 64 digits of build_sha256 of lib_l2d_form3 (c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938, from results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv, sha256 9d282e8ec3f4b8f204386c62ae620784ef97ea91f0202a2da71a9976224c4a4b, job 25565512); every reference to another stage-6 file names that file's latest version; no other change.   # L2D-S6 build constant filled   # L2D-S6 names
# Ver2 of hpc/l2d_s6_fc_job.sh: the fix round of L2D_6.4 after audit 6.5 (log/L2D_6.5.md, briefs/L2D_6.5_fixB.md); hpc/l2d_s6_fc_job.sh is unchanged. Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: the names of the Ver2 files.   # L2D-S6 fix1
# L2D-S6 change (begin; replaces lines 2-15 of the original: the header)
# hpc/l2d_s6_fc_job_Ver5.sh -- one compute-node job of the forecast side of stage 6 of line L2d (step 6.4, code B; design/D2d_U3U4_r2.md (sha256 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) 15.2, 15.3): the R script of its mode on the label folder. A MARKED COPY of   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
# hpc/l2d_fc_job_Ver3.sh (stage 4's, sha256 e69e87bba3976ef5357761bae4131afa89ebc52c0427af7002ebc517a66da2dd, the version in force). Every change is marked `L2D-S6 change`; every other line is the original's.
# Submitted by hpc/l2d_s6_fc_job_submit_Ver5.sh (not by hand; never run on a login node: HPC login-node rule of 2026-12-13). Environment (--export=ALL): KN_L2D_FC_MODE, KN_L2D_FC_ARGS (the R script's arguments,   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
# space-separated, checked by the submitter and again here), KN_L2D_LABEL (l2d_s6_<date>), KN_L2D_SLABEL (the score label, tables and dscores), KN_L2D_FC_OWN. Same container call as the other jobs (kn_rscript of hpc/env.sh); no retry.
#   make-tasks   R/kn_l2d_s6_fc_make_tasks_Ver2.R MODE --l2d-root <label folder> ARGS     (MODE repro, fc, probe, xbprobe, u0, units or xb is the first argument; `probe` and `xbprobe` run under lib_l2d_form3: they open the fit and export records)   # L2D-S6 fix1
#   presence     R/kn_l2d_s6_fc_score_Ver4.R --presence --l2d-root ... ARGS   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   repro        R/kn_l2d_s6_fc_score_Ver4.R --repro --l2d-root ... ARGS   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   probe        R/kn_l2d_s6_fc_score_Ver4.R --probe --l2d-root ... ARGS                  (R_LIBS = lib_l2d_form3, so that the fit records are read as the fit side reads them)   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   xbprobe      R/kn_l2d_s6_fc_score_Ver4.R --xbprobe --l2d-root ... ARGS                (the same, for the records the export task wrote)   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   classify     R/kn_l2d_s6_fc_score_Ver4.R --classify KIND --l2d-root ... ARGS          (the runner library's own classification of a forecast table; the usage files were written by the submitter)   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   tables       R/kn_l2d_s6_fc_score_Ver4.R --tables --l2d-root ... ARGS --score-label S   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   dscores      R/kn_l2d_s6_fc_score_Ver4.R --dscores-xb --l2d-root ... ARGS --score-label S   (package D at distance 2, the -xb prediction beside the fit's)   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   compare      R/kn_l2d_s6_fc_score_Ver4.R --compare DIR_A DIR_B   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
# Every mode except `probe` and `xbprobe` (and make-tasks probe and xbprobe) runs in package E's forecast environment: no stage library is on the library path. The test switch KN_L2D_S6_GATE_ONLY is refused under Slurm and KN_SUPERSEDE is refused.
# L2D-S6 change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-FC change (begin; the switch and KN_SUPERSEDE are refused in a task)
[[ -z "${KN_L2D_S6_GATE_ONLY:-}" || -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_S6_GATE_ONLY is set under Slurm" >&2; exit 1; }   # L2D-S6 change
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-6 label is never overwritten)" >&2; exit 1; }   # L2D-S6 change
# L2D-FC change (end)
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${KN_L2D_FC_MODE:?}"; : "${KN_L2D_FC_ARGS:?}"; : "${KN_L2D_LABEL:?}"   # L2D-FC change
[[ "${KN_L2D_FC_ARGS}" =~ ^[A-Za-z0-9_./,+\ -]+$ ]] || { echo "refused: KN_L2D_FC_ARGS holds a character outside [A-Za-z0-9_./,+ -]" >&2; exit 1; }   # L2D-FC change
[[ "${KN_L2D_LABEL}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ && ( -z "${KN_L2D_SLABEL:-}" || "${KN_L2D_SLABEL}" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]*$ ) ]] || { echo "refused: the label is not l2d_s6_<date>, or the score label has a bad character or begins with a dot" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change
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
l2d_s6_probe_job=0
if [[ "${KN_L2D_FC_MODE}" == probe || "${KN_L2D_FC_MODE}" == xbprobe || ( "${KN_L2D_FC_MODE}" == make-tasks && ( "${args[0]:-}" == probe || "${args[0]:-}" == xbprobe ) ) ]]; then l2d_s6_probe_job=1; fi
l2d_s6_build_const="c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938"   # L2D-S6 build constant (G1): the full 64-digit build hash of lib_l2d_form3 (build_sha256 of its L2D_BUILD.tsv, pasted by the main session)   # L2D-S6 build constant filled
l2d_s6_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
if [[ "${l2d_s6_probe_job}" == 1 ]]; then
  lib="${KN_DIR}/lib_l2d_form3/karst"
  for f in DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so; do [[ -f "${lib}/${f}" ]] || { echo "refused: the library file ${lib}/${f} is missing" >&2; exit 1; }; done
  bhash="$(cd "${lib}" && l2d_s6_sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | l2d_s6_sha | awk '{ print $1 }')"
  [[ "${#l2d_s6_build_const}" -eq 64 && "${bhash}" == "${l2d_s6_build_const}" ]] || { echo "refused: the build hash of lib_l2d_form3 (${bhash}) is not the constant of G1 (or the constant is not filled in)" >&2; exit 1; }
  export APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_form3"
fi
# L2D-S6 change (end)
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
# L2D-S6 change (begin; the job list of stage 6: make-tasks, presence, repro, probe, xbprobe, classify, tables, dscores, compare)
case "${KN_L2D_FC_MODE}" in
  make-tasks) script=R/kn_l2d_s6_fc_make_tasks_Ver2.R; args=("${args[0]}" --l2d-root "${root}" "${args[@]:1}") ;;   # L2D-S6 change   # L2D-S6 fix1
  presence) script=R/kn_l2d_s6_fc_score_Ver4.R; args=(--presence --l2d-root "${root}" "${args[@]}") ;;   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
  repro) script=R/kn_l2d_s6_fc_score_Ver4.R; args=(--repro --l2d-root "${root}" "${args[@]}") ;;   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
  probe) script=R/kn_l2d_s6_fc_score_Ver4.R; args=(--probe --l2d-root "${root}" "${args[@]}") ;;   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
  xbprobe) script=R/kn_l2d_s6_fc_score_Ver4.R; args=(--xbprobe --l2d-root "${root}" "${args[@]}") ;;   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
  classify) script=R/kn_l2d_s6_fc_score_Ver4.R; args=(--classify "${args[0]}" --l2d-root "${root}" "${args[@]:1}") ;;   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
  tables) script=R/kn_l2d_s6_fc_score_Ver4.R; args=(--tables --l2d-root "${root}" "${args[@]}" --score-label "${KN_L2D_SLABEL:?}") ;;   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
  dscores) script=R/kn_l2d_s6_fc_score_Ver4.R; args=(--dscores-xb --l2d-root "${root}" "${args[@]}" --score-label "${KN_L2D_SLABEL:?}") ;;   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
  compare) script=R/kn_l2d_s6_fc_score_Ver4.R; args=(--compare "${args[@]}") ;;   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
  *) echo "refused: KN_L2D_FC_MODE ${KN_L2D_FC_MODE}" >&2; exit 1 ;;
esac
# L2D-S6 change (end)
echo "l2d_s6_fc job ${SLURM_JOB_ID:-local} (${KN_L2D_FC_MODE}): ${script} ${args[*]} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"   # L2D-FC change   # L2D-S6 change
st=0; kn_rscript "${script}" "${args[@]}" || st=$?
echo "l2d_s6_fc job: exit ${st}"   # L2D-FC change   # L2D-S6 change
exit "${st}"
