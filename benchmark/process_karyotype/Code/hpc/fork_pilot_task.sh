#!/usr/bin/env bash
set -euo pipefail

project=${1:?Provide the absolute project path.}
phase=${2:?Provide fits, forecasts, or scores.}
manifest=${3:?Provide the task manifest.}
index=${SLURM_ARRAY_TASK_ID:?Provide the Slurm array index.}
line=$(sed -n "$((index + 2))p" "$manifest")
IFS=$'\t' read -r tissue experiment condition arm regime rate method beta task <<< "$line"
[[ -n "$tissue" && -n "$arm" && -n "$regime" ]]
runner="$project/Code/hpc/analysis_task.sh"

case "$phase" in
  fits)
    [[ -n "$task" && -n "$method" && -n "$rate" ]]
    alfak=dev
    if [[ "$method" == alfak_main ]]; then alfak=main; fi
    exec bash "$runner" "$project" Code/steps/run_fork_pilot_fit.R "$alfak" "$arm" "$regime" "$rate" "$method"
    ;;
  forecasts)
    [[ -n "$task" && -n "$method" && -n "$rate" ]]
    exec bash "$runner" "$project" Code/steps/run_fork_pilot_forecast.R dev "$arm" "$regime" "$rate" "$method"
    ;;
  scores)
    exec bash "$runner" "$project" Code/steps/score_fork_pilot.R dev "$arm" "$regime"
    ;;
  *) echo "Unrecognized phase: $phase" >&2; exit 2 ;;
esac
