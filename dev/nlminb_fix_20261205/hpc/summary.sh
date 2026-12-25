#!/usr/bin/env bash
# Summary step (PLAN.md Evaluation 3), one job: R/score.R, then the round's own
# summary (Code/rc/own/doc/report/build/own_benchmark_summary.R) on
#   shadow_O (links to the round only; must give the round's own_summary.json),
#   shadow_A and shadow_B (failed fits replaced by R/shadow.R).
# Rerun 2026-12-05 after 23548123 stopped in R/shadow.R B: SKIP_SCORE=1 SHADOWS=B.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source /share/lab_crd/taoli/Project/karst_dev/nlminb_fix_20261205/hpc/env.sh
fx_load_hpc
cd "${FX_DIR}"
ROUND="${BRC}/Results/rc/part2_own/round_6ae2a24"
# SKIP_SCORE=1: report/ and substituted/ are already there; SHADOWS: which shadows to (re)build.
[[ "${SKIP_SCORE:-0}" == 1 ]] || fx_rscript R/score.R results_own
for v in ${SHADOWS:-O A B}; do
  rm -rf "shadow_${v}"
  cp -as "${ROUND}" "shadow_${v}"
  [[ "${v}" == O ]] || fx_rscript R/shadow.R "${v}" results_own
done
for v in O A B; do
  apptainer exec --cleanenv \
    --pwd "${BRC}/Code/rc/own/doc/report" \
    --bind "${FX_DIR}:${FX_DIR}" --bind "${BRC}:${BRC}:ro" \
    --env "STT_DATA_DIR=${BRC}/Data/rc/own_benchmark" --env "OWN_CORES=${SLURM_CPUS_PER_TASK:-8}" \
    --env "FX_LIB=${FX_BASE_LIB}" \
    "${FX_SIF}" /bin/bash -c '
      [ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
      export R_LIBS_USER="${FX_LIB}:${R_LIBS_USER:-}"
      exec '"${FX_R}"'/Rscript --vanilla build/own_benchmark_summary.R "$@"' rscript \
      "${FX_DIR}/shadow_${v}" "${FX_DIR}/report/own_summary_${v}.json" round_6ae2a24
done
echo "SUMMARY_STATUS	DONE"
