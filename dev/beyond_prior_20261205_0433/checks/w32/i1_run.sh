#!/bin/bash
# W3.2 check 2 (I1 local), every step-3 option unset: every fit in its own R process, one at a time.
#
#   bash checks/w32/i1_run.sh          (from the study folder)
#
# Part 1 (unset): lib_s3 on the 10 pilot data sets of the driver study and G0's third example
#   (drv_L01_a_A1_T50_main); the lib_bp references are W1.1's saved fits
#   (checks/w11/out/i1/bp_unset, lib_bp karst.so md5 9a8b6ddb..., unchanged since); three of them
#   are fitted again with lib_bp here, to show that they repeat.
# Part 2 (driver): lib_s3 with `driver_chromosomes` on W1.1's 10 driver data sets; references
#   checks/w11/out/i1/bp_driver.
# Part 3 (b7b): lib_bp and lib_s3 with the step-1 B7b frame on 10 TB-D data sets (4 with HPC code 1
#   under B7b@A0).
# Part 4 (defaults): lib_s3 with every step-3 argument given at its default, on 3 data sets.
# The comparisons are made afterwards by checks/w32/i1_compare.R.
cd "$(dirname "$0")/../.." || exit 1
source checks/w32/run_lib.sh

pilot="drv_L10_b_A0_d12_d23_main drv_L01_a_A0_d1440_d1451_main drv_L01_a_A3_T50_main drv_L10_b_A3_T50_main \
       drv_L01_b_A0_d19_d33_main drv_L07_a_A0_d1440_d1441_main drv_L07_a_A3_T15_main drv_L01_b_A3_T50_main \
       drv_L10_a_A0_d1440_d1445_main drv_L10_a_A3_T50_main drv_L01_a_A1_T50_main"
drivers="drv_L03_b_A3_T50_main drv_L05_b_A3_T50_main drv_L12_b_A2_T15_main drv_L13_b_A5_T15_main drv_L02_a_A3_T15_main \
         drv_L01_a_A3_T50_main drv_L10_b_A3_T50_main drv_L07_a_A3_T15_main drv_L01_b_A3_T50_main drv_L10_a_A3_T50_main"
b7b="drv_L01_a_A3_T50_main drv_L01_a_A1_T50_sparse drv_L01_a_A1_T85_main drv_L14_b_A3_T50_main drv_L10_b_A3_T50_main \
     drv_L02_b_A2_T50_sparse drv_L01_b_A3_T50_main drv_L07_b_A3_T15_main drv_L10_b_A0_d12_d23_main drv_L01_b_A0_d19_d33_main"
bp_again="drv_L10_b_A0_d12_d23_main drv_L01_a_A3_T50_main drv_L10_b_A3_T50_main"
defaults="drv_L10_b_A0_d12_d23_main drv_L01_a_A3_T50_main drv_L10_b_A3_T50_main"

for id in $pilot; do run i1_s3_unset "$id" checks/w32/i1_fit.R s3 unset "$id"; done
for id in $bp_again; do run i1_bp_unset "$id" checks/w32/i1_fit.R bp unset "$id"; done
for id in $drivers; do run i1_s3_driver "$id" checks/w32/i1_fit.R s3 driver "$id"; done
for id in $b7b; do
  run i1_bp_b7b "$id" checks/w32/i1_fit.R bp b7b "$id"
  run i1_s3_b7b "$id" checks/w32/i1_fit.R s3 b7b "$id"
done
for id in $defaults; do run i1_s3_defaults "$id" checks/w32/i1_fit.R s3 defaults "$id"; done
echo "done $(date '+%Y-%m-%d %H:%M:%S')" >> "$out/logs/_i1_finished.txt"
