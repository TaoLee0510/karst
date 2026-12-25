#!/bin/bash
# W1.1: the last two runs. One R process at a time.
#   bash checks/w11/e2_run_last.sh        (from the study folder)
# 1. How exactly a rebuilt fit reproduces the model variance of the relative
#    fitness (checks/w11/rebuild_precision.R), for the fit that passed the
#    limit and for five others.
# 2. E2 on the timing (a) data set at the default cap (1,819 states, both
#    majors kept): check 3 at the plan's settings, and the time of a whole fit
#    at that size.
cd "$(dirname "$0")/../.." || exit 1
source checks/w11/run_lib.sh
a=drv_L01_a_A3_T50_main
run rebuild_precision six checks/w11/rebuild_precision.R A1+E2+cap1100 $a E2+cap1100 $a A1+B7 $a A1+F1 $a \
  E2 drv_L10_b_A0_d12_d23_main B8 drv_L10_b_A0_d12_d23_main
run opt_E2 $a checks/w11/opt_fit.R E2 $a
echo "done $(date '+%Y-%m-%d %H:%M:%S')" >> checks/w11/out/logs/_e2_last_finished.txt
