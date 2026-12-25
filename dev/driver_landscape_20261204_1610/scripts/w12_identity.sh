#!/usr/bin/env bash
# W1.2 B4: identity of the runner's predictions with the pilot's (see w12_identity.R). One process at a time.
cd "$(dirname "$0")/.." || exit 1
Rscript scripts/w12_identity.R prepare || exit 1
export DL_OUT="$(pwd)/results/step1/identity"
for ft in karst_default alfak; do
  /usr/bin/time -l Rscript scripts/run_task.R 1 "results/step1/identity/tasks_${ft}.tsv" > "results/step1/identity/run_${ft}.log" 2>&1
  echo "${ft} exit $?"
done
Rscript scripts/w12_identity.R compare
