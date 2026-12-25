#!/usr/bin/env bash
# One task of a C8 phase-2 array (development half only). Submitted by hand with sbatch from the study folder (see log/C8.md "Phase 2").
#   C8_KIND=pop    task id = c8_task of results/qualification/tasks_populations.tsv   -> scripts/c8/c8_population_task.R --row ID
#   C8_KIND=flags  task id = chunk number (500 data sets per chunk)                    -> scripts/c8/c8_dataset_flags.R --rows a-b
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:?}"
source "${kn_hpc}/hpc/env.sh" || exit 1
: "${C8_KIND:?}" "${SLURM_ARRAY_TASK_ID:?}"
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
id="${SLURM_ARRAY_TASK_ID}"
case "${C8_KIND}" in
  pop)   kn_rscript scripts/c8/c8_population_task.R --pop-root "${KN_OUT}/populations" --row "${id}" --out "${KN_OUT}/qualification" --cores 1 ;;
  flags) a=$(( (id - 1) * 500 + 1 )); b=$(( id * 500 )); (( b > 17600 )) && b=17600
         kn_rscript scripts/c8/c8_dataset_flags.R --ds-root "${KN_OUT}/datasets" --rows "${a}-${b}" --out "${KN_OUT}/qualification" --chunk 500 ;;
  *) echo "unknown C8_KIND" >&2; exit 2 ;;
esac
