#!/usr/bin/env bash
# L2D-M1 S4_fix (step M1.16, brief L2D_M1.S4_fix): Ver6 of hpc/l2d_m1_score_job_Ver5.sh (unchanged). Changes (marked `# L2D-M1 S4_fix`): the scorer it runs is R/kn_l2d_m1_score_Ver6.R; an existing output folder is always refused (no overwrite, tagged or not); a non-default --interval (KN_SCORE_INTERVAL) needs KN_SCORE_OUT_TAG; stage core refuses interval bootstrap. Its submitter is hpc/l2d_m1_score_submit_Ver7.sh.
# L2D-M1 S1 (step M1.16, brief L2D_M1.S1): Ver5 of hpc/l2d_m1_score_job_Ver4.sh (unchanged). The scorer it runs is R/kn_l2d_m1_score_Ver6.R; three optional settings pass through (KN_SCORE_ALSO_LABEL, KN_SCORE_INTERVAL, KN_SCORE_OUT_TAG: the tag makes the output folder score_<stage>_<tag> and refuses an existing folder, for the reproduction runs); the names of this file and of its submitter in the comments follow. Nothing else differs.
# L2D-M1 score fix2 (step M1.13d, brief L2D_M1.13d): Ver3 of hpc/l2d_m1_score_job_Ver2.sh (unchanged). The only change is the name of the scorer it runs: R/kn_l2d_m1_score_Ver4.R (truth flags read from rec$truth, counts and STOPs); the names of this file and of its submitter in the comments follow (Ver3, submit Ver4). Nothing else differs.
# L2D-M1 score fix3 (step M1.13d): Ver4 of hpc/l2d_m1_score_job_Ver3.sh (unchanged). The only change is the name of the scorer it runs, R/kn_l2d_m1_score_Ver4.R (adds the per-unit and per-base-seed tables and the bootstrap settings), and the names of this file and its submitter in the comments.
# The scorer of stage M1 of line L2d as one sbatch job (step M1.13, brief L2D_M1.13a; Amendment 1: "scoring by sbatch"). The compute-node script. It is submitted by
# hpc/l2d_m1_score_submit_Ver7.sh (which writes the estimate line BEFORE sbatch, starts the add-hours monitor and records the job); by hand only after writing the estimate line:
#   (cd KN_DIR; sbatch --qos=xxlarge --time=<HH:MM:SS> --mem=<tier> --cpus-per-task=1 --job-name=kn2_l2d_m1_score --export=ALL,KN_SCORE_FITS=<fits table, relative to KN_DIR>,KN_SCORE_STAGE=timing|pilot|core,KN_SCORE_LABEL=l2d_m1p_<date>|l2d_m1c_<date>[,KN_SCORE_SACCT=<file>][,KN_SCORE_ALSO_LABEL=l2d_m1p_<date>][,KN_SCORE_INTERVAL=auto|bootstrap|exact][,KN_SCORE_OUT_TAG=<tag>] hpc/l2d_m1_score_job_Ver6.sh)
# What it runs: ONE R process, `R/kn_l2d_m1_score_Ver6.R --fits TABLE --stage STAGE --label LABEL --out results_hpc/l2d/LABEL/score_STAGE[_TAG] [--also-label PILOT_LABEL] [--interval auto|bootstrap|exact] [--sacct FILE]`, through kn_rscript (the image, working
# folder KN_DIR, only KN_DIR bound). The scorer reads the task tables beside --fits (each through kn_split_guard_start), the fit and forecast records of the runner under
# results_hpc/l2d/LABEL/run2, the truth objects under .../truths and the populations under .../populations (--label sets all three); it fits nothing.
# L2D-M1 score fix1 (begin): Ver2 of hpc/l2d_m1_score_job.sh (unchanged), found on RED: job 25502545 stopped in 3 s, `Error in loadNamespace("karst"): there is no package called 'karst'`. The image holds no karst;
# Ver1 ran with the image's libraries only (R_LIBS empty), which was wrong: the scorer's setup does loadNamespace("karst") (R/kn_l2d_m1_score_Ver4.R, section 8) and must find a karst on R_LIBS.
# Library on R_LIBS now: ${KN_DIR}/lib_l2d_rate, the rate library (karst at db9893c1 plus R/kn_l2d_rate.patch, marker kn_l2d_rate_patch). Why this one and not lib_l2d_rate_base (unpatched karst), from the code:
#  - the scorer itself only loads the namespace and reads records; it calls kn_l2d_rate_weights and kn_l2d_beta_chr of the plug-in file, neither of which checks the library. Nothing it sources calls
#    kn_l2d_rate_assert_library() at source time or in the scorer's path (that check sits in kn_l2d_rate_guard and in the plug-in's fit and as_alfak calls, which the scorer does not call); so either karst would load;
#  - the rate library is the one the fits were made with (the plug-in header: the plug-in and its guard stop on any other karst), so the stored fit records and the kernel_sha256 the scorer compares (check B4) belong to it;
#    if a later version of the scorer calls the guard, the rate library passes and the base one stops (class kn_l2d_rate_mismatch).
# The simulator code the level tables need (rv_landscape_parts) is the study's rvsim library, which kn_rscript sets (RVSIM_LIB), not R_LIBS. lib_l2d_engine is not needed. The job refuses before R starts if the library folder is missing.
# L2D-M1 score fix1 (end)
# Exit status: the scorer's (0 = done; any other = the R process stopped, for example on a C5 or B4 STOP, which is a result and is not retried here). The Slurm output of the job is under
# log/L2d_m1/slurm/ (set by the submitter). Results: results_hpc/l2d/LABEL/score_STAGE/ (a second run into the same folder overwrites its tables: pass a new label or move the folder first).
#SBATCH --job-name=kn2_l2d_m1_score
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/l2d_m1_common.sh"
kn_m1_init
unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
fits="${KN_SCORE_FITS:?KN_SCORE_FITS (the fits table, relative to the study folder) must be set}"
stage="${KN_SCORE_STAGE:?KN_SCORE_STAGE must be timing, pilot or core}"
label="${KN_SCORE_LABEL:?KN_SCORE_LABEL must be l2d_m1p_<date> or l2d_m1c_<date>}"
sacct_file="${KN_SCORE_SACCT:-}"
also_label="${KN_SCORE_ALSO_LABEL:-}"; interval="${KN_SCORE_INTERVAL:-}"; out_tag="${KN_SCORE_OUT_TAG:-}"   # L2D-M1 S1
[[ "${stage}" =~ ^(timing|pilot|core)$ ]] || { echo "refused: stage ${stage}" >&2; exit 1; }
if [[ "${stage}" == core ]]; then [[ "${label}" =~ ^l2d_m1c_[A-Za-z0-9_.-]+$ ]] || { echo "refused: stage core needs a label l2d_m1c_<date> (${label})" >&2; exit 1; }
else [[ "${label}" =~ ^l2d_m1p_[A-Za-z0-9_.-]+$ ]] || { echo "refused: stage ${stage} needs a label l2d_m1p_<date> (${label})" >&2; exit 1; }; fi
re_path='^[A-Za-z0-9_./+-]+$'
[[ "${fits}" =~ ${re_path} && "${fits}" != /* && "${fits}" != *..* ]] || { echo "refused: KN_SCORE_FITS must be a relative path of [A-Za-z0-9_./+-] without .. (${fits})" >&2; exit 1; }
[[ -z "${sacct_file}" || ( "${sacct_file}" =~ ${re_path} && "${sacct_file}" != /* && "${sacct_file}" != *..* ) ]] || { echo "refused: KN_SCORE_SACCT must be a relative path (${sacct_file})" >&2; exit 1; }
[[ -f "${fits}" ]] || { echo "refused: the fits table ${fits} is missing" >&2; exit 1; }
[[ -d "${KN_DIR}/lib_l2d_rate/karst" ]] || { echo "refused: ${KN_DIR}/lib_l2d_rate/karst is missing (the rate library, hpc/l2d_m1_build_Ver3.sh)" >&2; exit 1; }   # L2D-M1 score fix1
[[ -f R/kn_l2d_m1_score_Ver6.R ]] || { echo "refused: R/kn_l2d_m1_score_Ver6.R is missing" >&2; exit 1; }
# L2D-M1 S1: the three new settings; each is checked here, before R starts (the scorer checks again)
[[ -z "${also_label}" || "${also_label}" =~ ^l2d_m1p_[A-Za-z0-9_.-]+$ ]] || { echo "refused: KN_SCORE_ALSO_LABEL must be a pilot label l2d_m1p_<date> (${also_label})" >&2; exit 1; }
[[ -z "${also_label}" || "${also_label}" != "${label}" ]] || { echo "refused: KN_SCORE_ALSO_LABEL must differ from KN_SCORE_LABEL" >&2; exit 1; }
[[ -z "${also_label}" || -d "results_hpc/l2d/${also_label}" ]] || { echo "refused: the folder results_hpc/l2d/${also_label} (the second label) is missing" >&2; exit 1; }
[[ -z "${interval}" || "${interval}" =~ ^(auto|bootstrap|exact)$ ]] || { echo "refused: KN_SCORE_INTERVAL must be auto, bootstrap or exact (${interval})" >&2; exit 1; }
[[ -z "${out_tag}" || "${out_tag}" =~ ^[A-Za-z0-9_.-]+$ ]] || { echo "refused: KN_SCORE_OUT_TAG must be [A-Za-z0-9_.-] (${out_tag})" >&2; exit 1; }
[[ -z "${sacct_file}" || -f "${sacct_file}" ]] || { echo "refused: the sacct file ${sacct_file} is missing" >&2; exit 1; }
out="results_hpc/l2d/${label}/score_${stage}${out_tag:+_${out_tag}}"   # L2D-M1 S1: a tag gives another output folder (the reproduction runs); an existing tagged folder is never reused
[[ ! -e "${out}" ]] || { echo "refused: the output folder ${out} exists (no run overwrites an output folder)" >&2; exit 1; }   # L2D-M1 S4_fix: tagged or not
[[ "${stage}" != core || "${interval}" != bootstrap ]] || { echo "refused: stage core does not take KN_SCORE_INTERVAL=bootstrap (core note item 4)" >&2; exit 1; }   # L2D-M1 S4_fix
case "${stage}" in core) idef=exact ;; *) idef=bootstrap ;; esac   # L2D-M1 S4_fix: the stage default of the scorer
[[ -z "${interval}" || "${interval}" == auto || "${interval}" == "${idef}" || -n "${out_tag}" ]] || { echo "refused: KN_SCORE_INTERVAL=${interval} is not the default of stage ${stage} (${idef}); it needs KN_SCORE_OUT_TAG" >&2; exit 1; }   # L2D-M1 S4_fix
mkdir -p "${out}"
kn_m1_estimate "RECORD at start (the estimate was written before sbatch by hpc/l2d_m1_score_submit.sh) kn2_l2d_m1_score (job ${SLURM_JOB_ID:-none}): stage ${stage}, label ${label}, memory ${SLURM_MEM_PER_NODE:-unknown} MB (as submitted), 1 task, one R process, no fits (a read of stored records; bootstrap resamples only for the rows that use them); interval ${interval:-auto}; second label ${also_label:-none}; out ${out}"
args=(--fits "${fits}" --stage "${stage}" --label "${label}" --out "${out}")
[[ -z "${sacct_file}" ]] || args+=(--sacct "${sacct_file}")
[[ -z "${also_label}" ]] || args+=(--also-label "${also_label}")   # L2D-M1 S1
[[ -z "${interval}" ]] || args+=(--interval "${interval}")   # L2D-M1 S1
SECONDS=0; st=0
echo "== score ${args[*]} (R_LIBS=${KN_DIR}/lib_l2d_rate)"   # L2D-M1 score fix1
APPTAINERENV_R_LIBS="${KN_DIR}/lib_l2d_rate" kn_rscript R/kn_l2d_m1_score_Ver6.R "${args[@]}" || st=$?   # L2D-M1 score fix1
kn_m1_actual "kn2_l2d_m1_score (job ${SLURM_JOB_ID:-none}): stage ${stage}, label ${label}: exit ${st} after ${SECONDS} s wall clock inside the job, CPU hours about $(awk -v s="${SECONDS}" 'BEGIN { printf "%.2f", s / 3600 }') (one core); Slurm's own figures: bash hpc/l2d_m1_sacct.sh ${SLURM_JOB_ID:-none}"
exit "${st}"
