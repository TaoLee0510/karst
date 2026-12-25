#!/bin/bash
# W1.1 checks 3, 4 and 5 and the supplementary checks: every step in its own R
# process, one at a time, cheapest first.
#
#   bash checks/w11/opt_run.sh [part ...]      (from the study folder)
#
#   parts: other guards check5 check3 check4 e2      (default: all, in this order)
#
# Needs the fits of check 2 (checks/w11/i1_run.sh). The tables are made
# afterwards by checks/w11/opt_compare.R, i1_compare.R and check5.R compare.
cd "$(dirname "$0")/../.." || exit 1
source checks/w11/run_lib.sh
parts="${*:-other guards check5 check3 check4 e2}"

control=drv_L10_b_A0_d12_d23_main     # a control, 45 states by default
timing_a=drv_L01_a_A3_T50_main        # timing a, x2, 86 states; code 1 by default
timing_b=drv_L10_b_A3_T50_main        # timing b, x2, 129 states; code 1 by default

for part in $parts; do
  case $part in
  other)
    run other_paths bp checks/w11/other_paths.R bp
    run other_paths helpers_base checks/w11/other_paths.R helpers_base
    run other_paths helpers_bp checks/w11/other_paths.R helpers_bp
    run other_paths compare checks/w11/other_paths.R compare
    ;;
  guards)
    run guards all checks/w11/guards.R
    ;;
  check5)
    for v in known_hint_nc def_hint_nc known_free_nc; do
      run check5 "$v" checks/w11/check5.R fit "$v"
    done
    run check5 compare checks/w11/check5.R compare
    ;;
  check3)
    # Each option set, on a control and one data set per timing.
    for v in B4 B7 B8 C1 C2 E3 F1; do
      for id in $control $timing_a $timing_b; do
        run "opt_$v" "$id" checks/w11/opt_fit.R "$v" "$id"
      done
    done
    # B4 also under the free initial state.
    for id in $control $timing_a $timing_b; do
      run "opt_B4+free" "$id" checks/w11/opt_fit.R B4+free "$id"
    done
    ;;
  check4)
    # The combinations the plan runs, on one data set (timing a): X1, X2, X3
    # (without E1, a prediction rule outside this build), and every variant
    # with driver_chromosomes (A1). E2 with A1 is in part e2.
    for v in A1+B7 A1+B7+C1 A1+B7+C1+D1 A1+B4 A1+B8 A1+C1 A1+C2 A1+E3 A1+F1; do
      run "opt_$v" "$timing_a" checks/w11/opt_fit.R "$v" "$timing_a"
    done
    # Every option that can be combined, at once (C2 and C1 exclude each other).
    run "opt_A1+B4+B7+B8+C1+E3+F1" "$timing_a" checks/w11/opt_fit.R A1+B4+B7+B8+C1+E3+F1 "$timing_a"
    run "opt_B4+B7+B8+C2+E3+F1" "$control" checks/w11/opt_fit.R B4+B7+B8+C2+E3+F1 "$control"
    ;;
  e2)
    # The two-step domain: far larger, so last.
    for id in $control $timing_a $timing_b; do
      run opt_E2 "$id" checks/w11/opt_fit.R E2 "$id"
    done
    run "opt_A1+E2" "$timing_a" checks/w11/opt_fit.R A1+E2 "$timing_a"
    run "opt_E2+E3" "$control" checks/w11/opt_fit.R E2+E3 "$control"
    ;;
  *) echo "unknown part $part" >&2; exit 1 ;;
  esac
done
echo "done ($parts) $(date '+%Y-%m-%d %H:%M:%S')" >> "$out/logs/_opt_finished.txt"
