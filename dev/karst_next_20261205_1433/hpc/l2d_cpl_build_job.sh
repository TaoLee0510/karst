#!/bin/bash -l
# L2d, stage C, step C.3: the job body of hpc/l2d_cpl_build.sh (sbatch, qos xxlarge, job name kn2_l2d_cpl_build).
# Needs KN_STUDY and KN_CPL_LIB_ROOT in the environment (the submit script exports both). Runs R through kn_rscript (hpc/env.sh).
set -u
: "${KN_STUDY:?KN_STUDY is not set}"
: "${KN_CPL_LIB_ROOT:?KN_CPL_LIB_ROOT is not set}"
cd "$KN_STUDY" || exit 3
# shellcheck disable=SC1091
source "$KN_STUDY/hpc/env.sh"
if ! type kn_rscript >/dev/null 2>&1; then echo "kn_rscript is not defined by hpc/env.sh" >&2; exit 3; fi
LOGDIR="$KN_STUDY/log/L2d_cpl"; mkdir -p "$LOGDIR"
for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim; do
  if [ -e "$KN_CPL_LIB_ROOT/$d" ]; then echo "refusing to overwrite: $KN_CPL_LIB_ROOT/$d exists" >&2; exit 2; fi
done
echo "start $(date '+%Y-%m-%d %H:%M:%S') on $(hostname)"
kn_rscript R/kn_l2d_cpl_build.R --reference "$KN_CPL_LIB_ROOT/lib_l2d_cpl_ref_code" "$KN_CPL_LIB_ROOT/lib_l2d_cpl_ref_rvsim" || { echo "reference build failed" >&2; exit 4; }
kn_rscript R/kn_l2d_cpl_build.R "$KN_CPL_LIB_ROOT/lib_l2d_cpl_code" "$KN_CPL_LIB_ROOT/lib_l2d_cpl_rvsim" || { echo "patched build failed" >&2; exit 5; }
DONE="$LOGDIR/build_done_${SLURM_JOB_ID:-local}.txt"
{
  echo "build finished $(date '+%Y-%m-%d %H:%M:%S')"
  for d in lib_l2d_cpl_code lib_l2d_cpl_ref_code; do sha256sum "$KN_CPL_LIB_ROOT/$d/BUILD.tsv" "$KN_CPL_LIB_ROOT/$d/SOURCES_ORIGINAL.tsv"; done
  sha256sum "$KN_CPL_LIB_ROOT/lib_l2d_cpl_code/SOURCES_PATCHED.tsv" R/kn_l2d_cpl_landscape.patch
  sha256sum "$KN_CPL_LIB_ROOT/lib_l2d_cpl_rvsim/rvsim/sources.tsv" "$KN_CPL_LIB_ROOT/lib_l2d_cpl_ref_rvsim/rvsim/sources.tsv"
} > "$DONE"
cat "$DONE"
echo "end $(date '+%Y-%m-%d %H:%M:%S')"
