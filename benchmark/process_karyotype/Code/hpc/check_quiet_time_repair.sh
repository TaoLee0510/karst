#!/usr/bin/env bash
set -euo pipefail

project=${1:?Provide the absolute project path.}
image=${2:?Provide the RED image path.}
tissue=${3:?Provide the tissue ID.}
runner="$project/Code/hpc/native_task.sh"
check=Code/engines/fork/check_quiet_time_repair.R
bash "$runner" "$project" "$image" "$check" --build karyotype --build-id p2-event-tree "$tissue" reference
bash "$runner" "$project" "$image" "$check" --build karyotype --build-id p4-quiet-time "$tissue" candidate
bash "$runner" "$project" "$image" Code/engines/fork/check_reproducibility.R \
    --build karyotype --build-id p4-quiet-time v6 p4-quiet-time
