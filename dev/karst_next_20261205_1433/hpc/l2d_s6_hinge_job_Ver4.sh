#!/usr/bin/env bash
# Ver4 (briefs/L2D_6.0a_v4.md, fix round after audit 6.0b): runs R/kn_l2d_s6_hinge_Ver4.R; hpc/l2d_s6_hinge_job.sh, _Ver2.sh and _Ver3.sh are unchanged. Same job name, qos, logs and rules.
#SBATCH --job-name=kn2_l2d_s6r_hinge
#SBATCH --qos=xxlarge
#SBATCH --time=12:00:00
#SBATCH --mem=64G
#SBATCH --cpus-per-task=1
#SBATCH --output=log/L2d_s6/kn2_l2d_s6r_hinge_%j.out
#SBATCH --error=log/L2d_s6/kn2_l2d_s6r_hinge_%j.err
# Step 6.0 of stage 6 of line L2d (PLAN_L2d_AMENDMENT_3_r3.md 5.1): the re-reading of the stored stage-4 tables by hinge, ONE job, one CPU, no new fit.
# Runs R/kn_l2d_s6_hinge_Ver4.R in the image on a compute node; the login node only submits (login-node rule of 2026-12-13). Reads results_hpc/l2d/l2d_s4_20261219/tables (units, fits, base) and
# results_hpc/l2d/l2d_s3_20261218/tables/l2d_s3_select.tsv; writes only results_hpc/l2d/<label>/tables/ with <label> = l2d_s6r_<date> (the date of the job). A label is never overwritten.
# Submitted by hand by step 6.0c (after the audit 6.0b), from the study folder on RED, through a login shell, after an estimate line in log/L2D_hpc_estimates.md (about 0.2 CPU-h, one task, 64G) and with
# one add-hours monitor in qos small for 3 days (~/submit_hourly_add_hours.sh):
#   mkdir -p log/L2d_s6
#   sbatch --parsable --exclude="$KN_EXCLUDE" --export=ALL,KN_L2D_LABEL=l2d_s6r_<date> hpc/l2d_s6_hinge_job_Ver4.sh
# (`--exclude` lists the nodes of hpc/env.sh; the #SBATCH lines above fix name, qos, time, memory, CPU and the logs under log/L2d_s6/.) A task out of memory is rerun at the next tier by
# `--mem=128G` on the command line, never by editing this file. NODE_FAIL is requeued by Slurm and never resubmitted. Afterwards: sacct for CPU-h, wall time and the exit code.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-6 re-reading label is never overwritten)" >&2; exit 1; }
: "${KN_L2D_LABEL:?KN_L2D_LABEL (l2d_s6r_<date>) is required}"
[[ "${KN_L2D_LABEL}" =~ ^l2d_s6r_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${KN_L2D_LABEL} is not l2d_s6r_<date>" >&2; exit 1; }
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/env.sh" || exit 1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
s4="results_hpc/l2d/l2d_s4_20261219"; s3="results_hpc/l2d/l2d_s3_20261218/tables"; root="results_hpc/l2d/${KN_L2D_LABEL}"
[[ ! -e "${root}/tables" ]] || { echo "refused: ${root}/tables exists; a label is never overwritten" >&2; exit 1; }
export APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"
unset APPTAINERENV_R_LIBS             # no stage library: the script sources the study's own R files only
st2=0; out2="$(kn_rscript R/kn_split_guard_check.R R/kn_l2d_s6_hinge_Ver4.R 2>&1)" || st2=$?
echo "split-guard check: exit ${st2}"; echo "${out2}"
[[ ${st2} -eq 0 ]] || { echo "refused: the split-guard check failed" >&2; exit 1; }
echo "hinge job ${SLURM_JOB_ID:-local}: R/kn_l2d_s6_hinge_Ver4.R ${root} ($(date '+%Y-%m-%dT%H:%M:%S%z'), $(hostname))"
st=0; kn_rscript R/kn_l2d_s6_hinge_Ver4.R --l2d-root "${root}" --s4-dir "${s4}" --s3-dir "${s3}" || st=$?
echo "hinge job: exit ${st}"
exit "${st}"
