#!/bin/bash -l
# L2d, stage C, step C.3: submit the build of the patched simulators and landscape library on RED (qos xxlarge).
#   hpc/l2d_cpl_build.sh            (run from a login shell; submits and returns: nothing heavy runs here)
# Builds, in folders of their own (never overwritten; the script stops if one exists):
#   $KN_CPL_LIB_ROOT/lib_l2d_cpl_code        the study's landscape code copied and patched (R/kn_l2d_cpl_landscape.patch)
#   $KN_CPL_LIB_ROOT/lib_l2d_cpl_rvsim       the installed library built from it
#   $KN_CPL_LIB_ROOT/lib_l2d_cpl_ref_code    the same copy WITHOUT the patch (the reference side of the old-path gate)
#   $KN_CPL_LIB_ROOT/lib_l2d_cpl_ref_rvsim   the library built from it
# KN_CPL_LIB_ROOT defaults to <study>/build. The study's own libraries and landscape code are never touched.
# Job name kn2_l2d_cpl_build; the add-hours monitor goes in qos small for 3 days (the job itself is short).
# The estimate is written before the submission (login nodes: submit and query only).
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
KN_STUDY="$(cd "$HERE/.." && pwd)"; export KN_STUDY
LIB_ROOT="${KN_CPL_LIB_ROOT:-$KN_STUDY/build}"
for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim; do
  if [ -e "$LIB_ROOT/$d" ]; then echo "refusing to overwrite: $LIB_ROOT/$d exists" >&2; exit 2; fi
done
LOGDIR="$KN_STUDY/log/L2d_cpl"; mkdir -p "$LOGDIR"
STAMP="$(date +%Y%m%d_%H%M%S)"
EST="$LOGDIR/estimate_build_${STAMP}.txt"
if [ -e "$EST" ]; then echo "refusing to overwrite: $EST exists" >&2; exit 2; fi
cat > "$EST" <<EOT
estimate $STAMP (written before the submission)
job kn2_l2d_cpl_build: 1 task, 2 cores, 8 GB, qos xxlarge, time limit 02:00:00
expected: two builds of rvsim (the patched and the reference), about 5 to 15 minutes each; about 0.5 CPU-h
upper bound: 4 CPU-h (2 cores x 2 h)
no array, no throttle; the add-hours monitor in qos small for 3 days
EOT
JOB="$(sbatch --parsable --job-name=kn2_l2d_cpl_build --qos=xxlarge --time=02:00:00 --cpus-per-task=2 --mem=8G \
  --output="$LOGDIR/kn2_l2d_cpl_build_%j.out" --export=ALL,KN_STUDY="$KN_STUDY",KN_CPL_LIB_ROOT="$LIB_ROOT" "$HERE/l2d_cpl_build_job.sh")" || { echo "sbatch failed" >&2; exit 3; }
echo "submitted $JOB (kn2_l2d_cpl_build); estimate in $EST"
echo "job $JOB" >> "$EST"
# the add-hours monitor of the project (qos small, 3 days); the file lives in the user's home folder
USER_HOME="$(cd ~ && pwd)"
ADDH="${KN_ADD_HOURS_SCRIPT:-$USER_HOME/submit_hourly_add_hours.sh}"
if [ -x "$ADDH" ]; then "$ADDH" "$JOB" || echo "warning: the add-hours monitor did not start" >&2; else echo "warning: no add-hours monitor script at $ADDH" >&2; fi
