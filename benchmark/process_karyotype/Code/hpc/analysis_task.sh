#!/usr/bin/env bash
set -eo pipefail
project=$1
script=$2
alfak=$3
shift 3
source "$(dirname "$project")/review_2026_12/env/round_env.sh"
case "$alfak" in
  dev) libs="$KARST_LIB" ;;
  main) test -d "$ALFAK_MAIN_LIB/alfakR"; libs="$ALFAK_MAIN_LIB:$KARST_LIB" ;;
  *) echo 'Unknown alfak build' >&2; exit 2 ;;
esac
scratch=$(mktemp -d "${SLURM_TMPDIR:-/tmp}/process-analysis.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
apptainer exec --cleanenv --no-home --pwd "$project" \
  --bind "$project:$project" --bind "$ROUND_HOME:$ROUND_HOME:ro" \
  --bind "$RC_HOME:$RC_HOME:ro" --bind "$scratch:$scratch" \
  --env "ALFAK=$alfak" --env "ROUND_HOME=$ROUND_HOME" --env "RC_HOME=$RC_HOME" \
  --env "ROUND_LIBS=$libs" --env "EXTRA_LIB=$EXTRA_LIB" --env "TMPDIR=$scratch" \
  --env OMP_NUM_THREADS=1 --env OPENBLAS_NUM_THREADS=1 --env MKL_NUM_THREADS=1 \
  "$ROUND_SIF" /bin/bash -c '
    source /usr/local/lib/pancankfls-runtime-env.sh
    export R_LIBS_USER="$ROUND_LIBS:${R_LIBS_USER:-}${EXTRA_LIB:+:$EXTRA_LIB}"
    exec "$@"
  ' analysis "$ROUND_RSCRIPT" --vanilla "$script" "$project" "$@"
