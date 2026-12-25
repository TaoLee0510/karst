#!/usr/bin/env bash
# The scorer of stage M1 of line L2d as one sbatch job (step M1.13, brief L2D_M1.13a; Amendment 1: "scoring by sbatch"). The compute-node script. It is submitted by
# hpc/l2d_m1_score_submit.sh (which writes the estimate line BEFORE sbatch, starts the add-hours monitor and records the job); by hand only after writing the estimate line:
#   (cd KN_DIR; sbatch --qos=xxlarge --time=<HH:MM:SS> --mem=<tier> --cpus-per-task=1 --job-name=kn2_l2d_m1_score --export=ALL,KN_SCORE_FITS=<fits table, relative to KN_DIR>,KN_SCORE_STAGE=timing|pilot|core,KN_SCORE_LABEL=l2d_m1p_<date>|l2d_m1c_<date>[,KN_SCORE_SACCT=<file>] hpc/l2d_m1_score_job.sh)
# What it runs: ONE R process, `R/kn_l2d_m1_score_Ver2.R --fits TABLE --stage STAGE --label LABEL --out results_hpc/l2d/LABEL/score_STAGE [--sacct FILE]`, through kn_rscript (the image, working
# folder KN_DIR, only KN_DIR bound). The scorer reads the task tables beside --fits (each through kn_split_guard_start), the fit and forecast records of the runner under
# results_hpc/l2d/LABEL/run2, the truth objects under .../truths and the populations under .../populations (--label sets all three); it fits nothing.
# Library on R_LIBS: NONE, the image's own libraries (APPTAINERENV_R_LIBS empty), as the judge steps of the gates job run (hpc/l2d_m1_gates_job_Ver3.sh: `gates "" ...`). Why: the scorer only reads
# records (readRDS of lists) and computes; it calls loadNamespace("karst") but never kn_l2d_rate_assert_library() (that check is made by the fit plug-in, R/kn_l2d_rate_plugins_Ver2.R, at a fit
# or an as_alfak call), and the weights it needs come from the frozen table (design/tables/l2d_m1_weights.tsv) through the plug-in file's pure-R functions. The simulator code that the level
# tables need (rv_landscape_parts) is the study's rvsim library, which kn_rscript sets (RVSIM_LIB). Nothing of lib_l2d_rate, lib_l2d_rate_base or lib_l2d_engine is needed, so a missing or
# rebuilt study library cannot change a score.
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
[[ "${stage}" =~ ^(timing|pilot|core)$ ]] || { echo "refused: stage ${stage}" >&2; exit 1; }
if [[ "${stage}" == core ]]; then [[ "${label}" =~ ^l2d_m1c_[A-Za-z0-9_.-]+$ ]] || { echo "refused: stage core needs a label l2d_m1c_<date> (${label})" >&2; exit 1; }
else [[ "${label}" =~ ^l2d_m1p_[A-Za-z0-9_.-]+$ ]] || { echo "refused: stage ${stage} needs a label l2d_m1p_<date> (${label})" >&2; exit 1; }; fi
re_path='^[A-Za-z0-9_./+-]+$'
[[ "${fits}" =~ ${re_path} && "${fits}" != /* && "${fits}" != *..* ]] || { echo "refused: KN_SCORE_FITS must be a relative path of [A-Za-z0-9_./+-] without .. (${fits})" >&2; exit 1; }
[[ -z "${sacct_file}" || ( "${sacct_file}" =~ ${re_path} && "${sacct_file}" != /* && "${sacct_file}" != *..* ) ]] || { echo "refused: KN_SCORE_SACCT must be a relative path (${sacct_file})" >&2; exit 1; }
[[ -f "${fits}" ]] || { echo "refused: the fits table ${fits} is missing" >&2; exit 1; }
[[ -f R/kn_l2d_m1_score_Ver2.R ]] || { echo "refused: R/kn_l2d_m1_score_Ver2.R is missing" >&2; exit 1; }
[[ -z "${sacct_file}" || -f "${sacct_file}" ]] || { echo "refused: the sacct file ${sacct_file} is missing" >&2; exit 1; }
out="results_hpc/l2d/${label}/score_${stage}"; mkdir -p "${out}"
kn_m1_estimate "RECORD at start (the estimate was written before sbatch by hpc/l2d_m1_score_submit.sh) kn2_l2d_m1_score (job ${SLURM_JOB_ID:-none}): stage ${stage}, label ${label}, memory ${SLURM_MEM_PER_NODE:-unknown} MB (as submitted), 1 task, one R process, no fits (a read of stored records and 10,000 bootstrap resamples per row); out ${out}"
args=(--fits "${fits}" --stage "${stage}" --label "${label}" --out "${out}")
[[ -z "${sacct_file}" ]] || args+=(--sacct "${sacct_file}")
SECONDS=0; st=0
echo "== score ${args[*]} (R_LIBS=image)"
APPTAINERENV_R_LIBS="" kn_rscript R/kn_l2d_m1_score_Ver2.R "${args[@]}" || st=$?
kn_m1_actual "kn2_l2d_m1_score (job ${SLURM_JOB_ID:-none}): stage ${stage}, label ${label}: exit ${st} after ${SECONDS} s wall clock inside the job, CPU hours about $(awk -v s="${SECONDS}" 'BEGIN { printf "%.2f", s / 3600 }') (one core); Slurm's own figures: bash hpc/l2d_m1_sacct.sh ${SLURM_JOB_ID:-none}"
exit "${st}"
