#!/usr/bin/env bash
set -euo pipefail

project=${1:?Provide the absolute project path.}
manifest=${2:?Provide the X6 fit manifest.}
index=${SLURM_ARRAY_TASK_ID:?Provide the Slurm array index.}
line=$(sed -n "$((index + 2))p" "$manifest")
IFS=$'\t' read -r task method <<< "$line"
[[ -n "$task" ]]
case "$method" in
  karst|alfak_dev) build=dev ;;
  alfak_main) build=main ;;
  *) echo "Unrecognized method: $method" >&2; exit 2 ;;
esac

exec bash "$project/Code/hpc/analysis_task.sh" "$project" Code/steps/run_x6_fit.R "$build" "$task"
