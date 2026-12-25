#!/usr/bin/env bash
# SL4 step 2b: array task: line SLURM_ARRAY_TASK_ID of sl/full_list.tsv (stem<TAB>id); patched library, stored results of the old folder bound read only
#SBATCH --job-name=sl_full
source /share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline/sl/sl_common.sh
line="$(sed -n "${SLURM_ARRAY_TASK_ID}p" "${SIDE}/sl/full_list.tsv")"; stem="$(echo "${line}" | cut -f1)"; id="$(echo "${line}" | cut -f2)"
export SL_LIB="${SIDE}/B/lib_rvsim_kn" SL_TREE="${SIDE}/B" SL_BIND_RO="${OLD}/results"
mkdir -p "${SIDE}/identity/full"
sl_rscript "${SIDE}/sl/sl_full.R" "${stem}" "${id}" > "${SIDE}/identity/full/${SLURM_ARRAY_TASK_ID}.tsv"
