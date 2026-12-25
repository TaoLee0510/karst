#!/usr/bin/env bash
# L2D_M1.16p (new): the prefix check of the core's task tables against the pilot's, as one sbatch job (reads tables only; no fits, no records).
#   (cd KN_DIR; sbatch --qos=xxlarge --time=00:30:00 --mem=8G --cpus-per-task=1 --job-name=kn2_l2d_m1_prefix hpc/l2d_m1_prefix_check_job.sh)
# Runs R/kn_l2d_m1_prefix_check.R through kn_rscript; the result TSV (counts and PASS/FAIL, no rows) goes to results_hpc/l2d/l2d_m1c_20261219/prefix_check/.
#SBATCH --job-name=kn2_l2d_m1_prefix
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "${kn_hpc}/hpc/l2d_m1_common.sh"
kn_m1_init
unset KN_L2D_TEST KN_L2D_TEST_GATE APPTAINERENV_KN_L2D_TEST KN_E2_TEST_ENGINE_POP APPTAINERENV_KN_E2_TEST_ENGINE_POP
pdir="results_hpc/l2d/l2d_m1p_20261218/tables"; cdir="results_hpc/l2d/l2d_m1c_20261219/tables"; out="results_hpc/l2d/l2d_m1c_20261219/prefix_check"
[[ -d "${pdir}" && -d "${cdir}" ]] || { echo "refused: a tables folder is missing" >&2; exit 1; }
[[ ! -e "${out}" ]] || { echo "refused: ${out} exists" >&2; exit 1; }
mkdir -p "${out}"
kn_m1_estimate "RECORD at start kn2_l2d_m1_prefix (job ${SLURM_JOB_ID:-none}): one R process reading the pilot and core task tables (about 12 MB), out ${out}"
SECONDS=0; st=0
kn_rscript R/kn_l2d_m1_prefix_check.R "${pdir}" "${cdir}" "${out}/prefix_check.tsv" || st=$?
kn_m1_actual "kn2_l2d_m1_prefix (job ${SLURM_JOB_ID:-none}): exit ${st} after ${SECONDS} s wall clock; Slurm's own figures: bash hpc/l2d_m1_sacct.sh ${SLURM_JOB_ID:-none}"
exit "${st}"
