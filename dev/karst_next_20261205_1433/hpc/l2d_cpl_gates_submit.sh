#!/bin/bash -l
# L2d, stage C, step C.3 (run in step C.7): submit the old-path gate and the law gate on RED (qos xxlarge).
#   KN_CPL_GATE_TASKS=<tasks table> [KN_CPL_LANDSCAPES_TASKS=<table of production landscapes>] hpc/l2d_cpl_gates_submit.sh
# KN_CPL_GATE_TASKS: the tab-separated task table of R/kn_l2d_cpl_gate_old.R (columns check, task_id, condition_id, landscape_id,
#   split, file), built through the split guard from the stored development landscapes and populations of the eight conditions
#   of design/D2d_COUPLING_r2.md 11.0. It is read only by the gate script, through the split guard.
# KN_CPL_LANDSCAPES_TASKS (optional): columns task_id, landscape_id, split, file; the law gate then also checks the table of each
#   listed production landscape (11.1, last row).
# KN_CPL_LIB_ROOT as for hpc/l2d_cpl_build.sh (the four lib_l2d_cpl_* folders must exist: run the build first).
# The results go to results_hpc/l2d/l2d_cpl_c7gates_<stamp>/ (never overwritten); the two verdict files to log/L2d_cpl/.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
KN_STUDY="$(cd "$HERE/.." && pwd)"; export KN_STUDY
LIB_ROOT="${KN_CPL_LIB_ROOT:-$KN_STUDY/build}"
TASKS="${KN_CPL_GATE_TASKS:-}"
if [ -z "$TASKS" ] || [ ! -f "$TASKS" ]; then echo "set KN_CPL_GATE_TASKS to the task table of the old-path gate" >&2; exit 2; fi
for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_ref_code lib_l2d_cpl_ref_rvsim; do
  if [ ! -d "$LIB_ROOT/$d" ]; then echo "missing $LIB_ROOT/$d: run hpc/l2d_cpl_build.sh first" >&2; exit 2; fi
done
LOGDIR="$KN_STUDY/log/L2d_cpl"; mkdir -p "$LOGDIR"
STAMP="$(date +%Y%m%d_%H%M%S)"
OUT="$KN_STUDY/results_hpc/l2d/l2d_cpl_c7gates_${STAMP}"
if [ -e "$OUT" ]; then echo "refusing to overwrite: $OUT exists" >&2; exit 2; fi
EST="$LOGDIR/estimate_gates_${STAMP}.txt"
cat > "$EST" <<EOT
estimate $STAMP (written before the submission)
job kn2_l2d_cpl_gates: 1 task, 1 core, 16 GB, qos xxlarge, time limit 06:00:00
content: old-path gate (fitness and parts of eight stored landscapes in two styles, two stored development populations re-run) and the law gate (seconds)
expected: 1 to 3 CPU-h (the two re-run populations dominate); upper bound 6 CPU-h
no array, no throttle; the add-hours monitor in qos small for 3 days
EOT
JOB="$(sbatch --parsable --job-name=kn2_l2d_cpl_gates --qos=xxlarge --time=06:00:00 --cpus-per-task=1 --mem=16G \
  --output="$LOGDIR/kn2_l2d_cpl_gates_%j.out" \
  --export=ALL,KN_STUDY="$KN_STUDY",KN_CPL_LIB_ROOT="$LIB_ROOT",KN_CPL_GATE_TASKS="$TASKS",KN_CPL_LANDSCAPES_TASKS="${KN_CPL_LANDSCAPES_TASKS:-}",KN_CPL_STAMP="$STAMP" \
  "$HERE/l2d_cpl_gates_job.sh")" || { echo "sbatch failed" >&2; exit 3; }
echo "submitted $JOB (kn2_l2d_cpl_gates); estimate in $EST; results in $OUT"
echo "job $JOB" >> "$EST"
USER_HOME="$(cd ~ && pwd)"
ADDH="${KN_ADD_HOURS_SCRIPT:-$USER_HOME/submit_hourly_add_hours.sh}"
if [ -x "$ADDH" ]; then "$ADDH" "$JOB" || echo "warning: the add-hours monitor did not start" >&2; else echo "warning: no add-hours monitor script at $ADDH" >&2; fi
