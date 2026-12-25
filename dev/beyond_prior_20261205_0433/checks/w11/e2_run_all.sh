#!/bin/bash
# W1.1: everything about the two-step domain (E2), one R process at a time.
#
#   bash checks/w11/e2_run_all.sh        (from the study folder)
#
# 1. The parts of one fit of the hard case without the cap (about 20,251
#    states), timed one by one (probe; at most 20 minutes, 12 GB), and the same
#    with the cap at 5,000 (4,965 states).
# 2. One whole fit of the hard case without the cap (max_states 25,000): at
#    most 60 minutes and 12 GB (the coordinator's limits).
# 3. Checks 3 and 4 of E2 (checks/w11/opt_run.sh e2): three data sets with
#    991, 1,819 and 2,716 states, and two combinations.
# 4. E3 with the free initial state ("observed_free" of the records), once.
# 5. One whole fit of the hard case with the cap at 5,000 (the same limits).
cd "$(dirname "$0")/../.." || exit 1
hard=drv_L10_a_A3_T50_main
# 0. Supplementary to check 2 (not about E2; short): the argument variants of
#    the plan with every study option unset, against W0.1's lib_known refits.
source checks/w11/run_lib.sh
for v in def_hint def_free known_hint known_free known_hint_bsd3; do
  run argvar "$v" checks/w11/argvar.R fit "$v"
done
run argvar compare checks/w11/argvar.R compare
bash checks/w11/e2_cost_run.sh probe "$hard" 25000 1200 12
bash checks/w11/e2_cost_run.sh probe "$hard" 5000 1200 12
bash checks/w11/e2_cost_run.sh fit "$hard" 25000 3600 12
bash checks/w11/opt_run.sh e2
run "opt_E3+free" drv_L01_a_A3_T50_main checks/w11/opt_fit.R E3+free drv_L01_a_A3_T50_main
bash checks/w11/e2_cost_run.sh fit "$hard" 5000 3600 12
echo "done $(date '+%Y-%m-%d %H:%M:%S')" >> checks/w11/out/logs/_e2_all_finished.txt
