#!/usr/bin/env bash
# SL4 step 2a: one library per job: sbatch --export=ALL,TAG=U|B sl_run_identity.sh
#SBATCH --job-name=sl_identity
source /share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline/sl/sl_common.sh
: "${TAG:?}"
export SL_LIB="${SIDE}/${TAG}/lib_rvsim_kn"
sl_rscript "${SIDE}/sl/sl_identity.R" "${TAG}"
