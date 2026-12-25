#!/bin/bash -l
# L2d, stage C, step C.3 (run in step C.7): the job body of hpc/l2d_cpl_gates_submit.sh (sbatch, qos xxlarge, job kn2_l2d_cpl_gates).
# The old-path gate in its modes (the reference library and the patched one run in separate processes), then the law gate.
# Exit 0 only if both verdicts are PASS; a failure of either is stop S-C2 for the main session. The verdict files are written to
# log/L2d_cpl/gate_old_path_<stamp>.txt and gate_law_<stamp>.txt, each with the hashes of its inputs.
set -u
: "${KN_STUDY:?KN_STUDY is not set}"
: "${KN_CPL_LIB_ROOT:?KN_CPL_LIB_ROOT is not set}"
: "${KN_CPL_GATE_TASKS:?KN_CPL_GATE_TASKS is not set}"
: "${KN_CPL_STAMP:?KN_CPL_STAMP is not set}"
cd "$KN_STUDY" || exit 3
# shellcheck disable=SC1091
source "$KN_STUDY/hpc/env.sh"
if ! type kn_rscript >/dev/null 2>&1; then echo "kn_rscript is not defined by hpc/env.sh" >&2; exit 3; fi
LOGDIR="$KN_STUDY/log/L2d_cpl"; mkdir -p "$LOGDIR"
OUT="$KN_STUDY/results_hpc/l2d/l2d_cpl_c7gates_${KN_CPL_STAMP}"
if [ -e "$OUT" ]; then echo "refusing to overwrite: $OUT exists" >&2; exit 2; fi
mkdir -p "$OUT"
REF_CODE="$KN_CPL_LIB_ROOT/lib_l2d_cpl_ref_code"; REF_LIB="$KN_CPL_LIB_ROOT/lib_l2d_cpl_ref_rvsim"
NEW_CODE="$KN_CPL_LIB_ROOT/lib_l2d_cpl_code";     NEW_LIB="$KN_CPL_LIB_ROOT/lib_l2d_cpl_rvsim"
G="R/kn_l2d_cpl_gate_old.R"
echo "start $(date '+%Y-%m-%d %H:%M:%S') on $(hostname)"
status=0
kn_rscript "$G" --mode values --side old --home "$REF_CODE" --lib "$REF_LIB" --tasks "$KN_CPL_GATE_TASKS" --out "$OUT/old_path" || status=1
kn_rscript "$G" --mode values --side new --home "$NEW_CODE" --lib "$NEW_LIB" --tasks "$KN_CPL_GATE_TASKS" --out "$OUT/old_path" || status=1
kn_rscript "$G" --mode population --home "$NEW_CODE" --lib "$NEW_LIB" --tasks "$KN_CPL_GATE_TASKS" --out "$OUT/old_path" || status=1
kn_rscript "$G" --mode compare --out "$OUT/old_path" --verdict "$LOGDIR/gate_old_path_${KN_CPL_STAMP}.txt" || status=1
if [ -n "${KN_CPL_LANDSCAPES_TASKS:-}" ]; then
  kn_rscript R/kn_l2d_cpl_gate_law.R --out "$OUT/law" --verdict "$LOGDIR/gate_law_${KN_CPL_STAMP}.txt" --landscapes "$KN_CPL_LANDSCAPES_TASKS" || status=1
else
  kn_rscript R/kn_l2d_cpl_gate_law.R --out "$OUT/law" --verdict "$LOGDIR/gate_law_${KN_CPL_STAMP}.txt" || status=1
fi
echo "verdicts: $(head -n 1 "$LOGDIR/gate_old_path_${KN_CPL_STAMP}.txt" 2>/dev/null) (old path), $(head -n 1 "$LOGDIR/gate_law_${KN_CPL_STAMP}.txt" 2>/dev/null) (law)"
echo "end $(date '+%Y-%m-%d %H:%M:%S'); exit $status"
exit $status
