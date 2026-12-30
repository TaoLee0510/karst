#!/usr/bin/env bash
set -euo pipefail

project=${1:?Provide the absolute project path.}
image=${2:?Provide the RED image path.}
script=${3:?Provide the project-relative R script.}
shift 3

variant=native
if [[ ${1:-} == --build ]]; then
  variant=${2:?Provide the build variant.}
  shift 2
fi
results="$project/Results/01_engine_qualification/native"
case "$variant" in
  native) ;;
  deletion-fix) results="$results/deletion_fix" ;;
  karyotype) results="$project/Results/01_engine_qualification/fork" ;;
  *) echo "Unknown build variant: $variant" >&2; exit 2 ;;
esac
lib="$project/env/lib/process-$variant"
if [[ "$variant" == karyotype && ${1:-} == --build-id ]]; then
  build_id=${2:?Provide the karyotype build identifier.}
  [[ "$build_id" =~ ^[a-zA-Z0-9_-]+$ ]] || { echo 'Invalid build identifier.' >&2; exit 2; }
  lib="$project/env/lib/process-karyotype-builds/$build_id"
  shift 2
fi
test -s "$lib/ProCESS/libs/ProCESS.so"

if [[ ${1:-} == --array ]]; then
  line=$(sed -n "$((SLURM_ARRAY_TASK_ID + 2))p" "$2")
  [[ -n "$line" ]] || { echo 'Missing array row.' >&2; exit 2; }
  IFS=$'\t' read -r -a fields <<< "$line"
  set -- "${fields[@]}"
fi

scratch=$(mktemp -d "${SLURM_TMPDIR:-/tmp}/process-karyotype-task.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
apptainer exec --cleanenv --no-home --bind "$scratch:$scratch" --bind "$project:$project" \
  --pwd "$project" --env "TMPDIR=$scratch" --env OMP_NUM_THREADS=1 \
  --env "NATIVE_JOB_ID=${SLURM_JOB_ID:-manual}" \
  --env "PROCESS_BUILD=$variant" --env "PROCESS_LIBRARY=$lib" --env "PROCESS_RESULTS=$results" \
  --env OPENBLAS_NUM_THREADS=1 --env MKL_NUM_THREADS=1 "$image" bash -c '
    set -eo pipefail
    source /usr/local/lib/pancankfls-runtime-env.sh
    export R_LIBS_USER="$PROCESS_LIBRARY${R_LIBS_USER:+:$R_LIBS_USER}"
    exec /app/eb/software/R/4.4.2-gfbf-2024a/bin/Rscript --vanilla "$@"
  ' native "$script" "$project" "$@"
