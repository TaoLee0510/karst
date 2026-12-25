#!/bin/bash
# W1.1 check 2 (I1 local): every fit in its own R process, one at a time.
#
#   bash checks/w11/i1_run.sh          (from the study folder)
#
# Part 1, all options unset: lib_bp on the 10 pilot data sets of the driver
#   study. Their lib_base fits are the ones the driver study's gate I1 saved
#   on this Mac on 2026-12-04 (DRV/checks/out/w11/base_unset); three of them
#   are fitted again here with lib_base, to show that those fits repeat.
# Part 2, `driver_chromosomes` set: lib_bp on 10 driver data sets. For the 5
#   pilot driver data sets the lib_known fits are the saved ones
#   (DRV/checks/out/w11/known_set); for 5 more data sets, whose stored HPC
#   "driver known" fits have convergence code 1, lib_known is fitted here.
# The comparisons are made afterwards by checks/w11/i1_compare.R.
cd "$(dirname "$0")/../.." || exit 1
source checks/w11/run_lib.sh

pilot="drv_L10_b_A0_d12_d23_main drv_L01_a_A0_d1440_d1451_main drv_L01_a_A3_T50_main drv_L10_b_A3_T50_main \
       drv_L01_b_A0_d19_d33_main drv_L07_a_A0_d1440_d1441_main drv_L07_a_A3_T15_main drv_L01_b_A3_T50_main \
       drv_L10_a_A0_d1440_d1445_main drv_L10_a_A3_T50_main"
pilot_drivers="drv_L01_a_A3_T50_main drv_L10_b_A3_T50_main drv_L07_a_A3_T15_main drv_L01_b_A3_T50_main drv_L10_a_A3_T50_main"
extra_drivers="drv_L03_b_A3_T50_main drv_L05_b_A3_T50_main drv_L12_b_A2_T15_main drv_L13_b_A5_T15_main drv_L02_a_A3_T15_main"
base_again="drv_L10_b_A0_d12_d23_main drv_L01_a_A3_T50_main drv_L10_b_A3_T50_main"

for id in $extra_drivers; do
  run i1_known_driver "$id" checks/w11/i1_fit.R known driver "$id"
  run i1_bp_driver "$id" checks/w11/i1_fit.R bp driver "$id"
done
for id in $base_again; do
  run i1_base_unset "$id" checks/w11/i1_fit.R base unset "$id"
done
for id in $pilot; do
  [ -f "$out/i1/bp_unset/$id.rds" ] || run i1_bp_unset "$id" checks/w11/i1_fit.R bp unset "$id"
  case " $pilot_drivers " in *" $id "*)
    run i1_bp_driver "$id" checks/w11/i1_fit.R bp driver "$id"
  ;; esac
done
echo "done $(date '+%Y-%m-%d %H:%M:%S')" >> "$out/logs/_i1_finished.txt"
