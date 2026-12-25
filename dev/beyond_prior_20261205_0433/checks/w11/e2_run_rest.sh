#!/bin/bash
# W1.1: the rest of the E2 work after its cost was seen (the first chain,
# e2_run_all.sh, was stopped after the control's E2 fit: a two-step fit of
# 1,819 states or more takes hours on this Mac). One R process at a time.
#
#   bash checks/w11/e2_run_rest.sh        (from the study folder)
#
# 1. The parts of one fit, timed (probe), at 991, 1,819 and 2,716 states: the
#    three data sets of check 3 with the default cap.
# 2. Check 3 of E2 on the timing (a) and the timing (b) data set with
#    `max_states = 1100`: the cap then leaves one major and about 1,000
#    states, which a fit can do in the time available here. It also shows the
#    cap at work. Check 4: A1 with E2 the same way, and E2 with E3 on the
#    control.
# 3. Small ones: E3 with the free initial state; the two all-at-once
#    combinations again (their check script was corrected); check 2 on one
#    more data set, G0's third example for condition C3.
cd "$(dirname "$0")/../.." || exit 1
source checks/w11/run_lib.sh
control=drv_L10_b_A0_d12_d23_main
timing_a=drv_L01_a_A3_T50_main
timing_b=drv_L10_b_A3_T50_main

for id in $control $timing_a $timing_b; do
  bash checks/w11/e2_cost_run.sh probe "$id" 5000 1200 12
done

run "opt_E3+free" "$timing_a" checks/w11/opt_fit.R E3+free "$timing_a"
run "opt_A1+B4+B7+B8+C1+E3+F1" "$timing_a" checks/w11/opt_fit.R A1+B4+B7+B8+C1+E3+F1 "$timing_a"
run "opt_B4+B7+B8+C2+E3+F1" "$control" checks/w11/opt_fit.R B4+B7+B8+C2+E3+F1 "$control"
run i1_base_unset drv_L01_a_A1_T50_main checks/w11/i1_fit.R base unset drv_L01_a_A1_T50_main
run i1_bp_unset drv_L01_a_A1_T50_main checks/w11/i1_fit.R bp unset drv_L01_a_A1_T50_main

run "opt_E2+cap1100" "$timing_a" checks/w11/opt_fit.R E2+cap1100 "$timing_a"
run "opt_E2+cap1100" "$timing_b" checks/w11/opt_fit.R E2+cap1100 "$timing_b"
run "opt_A1+E2+cap1100" "$timing_a" checks/w11/opt_fit.R A1+E2+cap1100 "$timing_a"
run "opt_E2+E3" "$control" checks/w11/opt_fit.R E2+E3 "$control"
echo "done $(date '+%Y-%m-%d %H:%M:%S')" >> checks/w11/out/logs/_e2_rest_finished.txt
