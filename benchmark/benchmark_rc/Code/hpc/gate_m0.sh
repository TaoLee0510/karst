#!/usr/bin/env bash
# M0 replay gate: every method fitted twice, in separate jobs (other nodes),
# on one Salehi trajectory, then compared (Code/common/gate_compare.R).
#   bash Code/hpc/gate_m0.sh submit     # 10 fits (5 methods x 2 replicas)
#   bash Code/hpc/gate_m0.sh compare    # after they finish
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
export BENCH_HOME="${BENCH_HOME:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
source "${BENCH_HOME}/Code/env/env.sh"
export ROUND_HOME="${BENCH_HOME}/Results/review" RC_HOME="${BENCH_HOME}/Results/review/.rc_view"
export BENCH_PASS_ENV="ROUND_HOME RC_HOME"
G="${BENCH_HOME}/Results/00_provenance/replay/m0"
TRAJ=SA609_X8_l_4_d1_1_d2_1
case "${1:?submit|compare}" in
  submit)
    for rep in a b; do
      for m in karst:ends karst_pairwise:all karst_state_space:all alfak_dev:ends alfak_main:ends; do
        IFS=: read -r method design <<< "${m}"
        alfak=dev; [[ "${method}" != alfak_main ]] || alfak=main
        ALFAK=${alfak} NO_MONITOR=1 MEM=8G TIME=02:00:00 BENCH_ARGS="${method} ${TRAJ} ${design} 10 ${G}/${rep}" \
          bash "${BENCH_HOME}/Code/hpc/submit.sh" "gate_m0_${method}_${rep}" Code/common/gate_fit.R
      done
    done ;;
  compare)
    CONTAINER_PWD="${BENCH_HOME}" RC_TASK_KEY="gate_compare|m0" bench_rscript "${BENCH_HOME}/Code/common/gate_compare.R" \
      "${G}/a" "${G}/b" "${G}/compare.tsv" ;;
esac
