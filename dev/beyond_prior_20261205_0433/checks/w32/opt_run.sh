#!/bin/bash
# W3.2 checks 3 to 5 and the supplementary paths of check 2: every fit in its own R process, one at a time.
#
#   bash checks/w32/opt_run.sh          (from the study folder; after checks/w32/i1_run.sh)
#
# Check 3, each form set: timing (a) drv_L01_a_A3_T50_main, timing (b) drv_L10_b_A3_T50_main, a control
#   drv_L10_b_A0_d12_d23_main (no major unseen at t0); for K1a, the wide pool and K1d also the control
#   drv_L10_b_A0_d29_d79_main (two majors unseen at t0). K0c also once without the path (threshold 2).
# Check 4, combinations of the development runs, on timing (a): each P0 form with B7 and with B7b; each P1
#   form with A1; each P0 form with K1a and with the wide pool, both with K1d; K1a and the wide pool with
#   K1d on timing (b). A0s alone is in check 3.
# Check 5: the probes' fits and K1d (probes_check.R).
# Then the guards, the other code paths, and the summaries.
cd "$(dirname "$0")/../.." || exit 1
source checks/w32/run_lib.sh
a=drv_L01_a_A3_T50_main; b=drv_L10_b_A3_T50_main; c0=drv_L10_b_A0_d12_d23_main; cu=drv_L10_b_A0_d29_d79_main

run opt none "$cu" checks/w32/opt_fit.R none "$cu"
for v in K0a K0b K0c A0s; do for id in $c0 $a $b; do run opt "${v}__$id" checks/w32/opt_fit.R "$v" "$id"; done; done
run opt "K0cT2__$b" checks/w32/opt_fit.R K0cT2 "$b"
for v in K1a K1aw K1d; do for id in $c0 $a $b $cu; do run opt "${v}__$id" checks/w32/opt_fit.R "$v" "$id"; done; done
for v in K0a+B7 K0a+B7b K0b+B7 K0b+B7b K0c+B7 K0c+B7b K1a+A1 K1aw+A1 K1d+A1 \
         K0a+K1a+K1d K0a+K1aw+K1d K0b+K1a+K1d K0b+K1aw+K1d K0c+K1a+K1d K0c+K1aw+K1d K1a+K1d K1aw+K1d; do
  run opt "${v}__$a" checks/w32/opt_fit.R "$v" "$a"
done
for v in K1a+K1d K1aw+K1d K1a+A1+K1d; do run opt "${v}__$b" checks/w32/opt_fit.R "$v" "$b"; done
run guards all checks/w32/guards.R
run other_paths s3 checks/w32/other_paths.R s3
run other_paths helpers_bp checks/w32/other_paths.R helpers_bp
run other_paths helpers_s3 checks/w32/other_paths.R helpers_s3
run other_paths compare checks/w32/other_paths.R compare
run probes k1d checks/w32/probes_check.R k1d
while read -r label id; do run probes "${label}__$id" checks/w32/probes_check.R fit "$label" "$id"; done << 'LIST'
unset drv_L10_b_A3_T50_main
K0a_t5 drv_L10_b_A3_T50_main
K0a_t5 drv_L01_a_A3_T50_main
K0a_t5 drv_L10_b_A0_d12_d23_main
K0a_t5 drv_L01_b_A3_T50_main
K0a_t5 drv_L10_a_A0_d1440_d1445_main
K0b drv_L10_b_A3_T50_main
K0b drv_L01_a_A3_T50_main
A0_trend_start drv_L10_b_A3_T50_main
A0_trend_start drv_L01_a_A3_T50_main
K1a_majors drv_L01_a_A1_T85_main
K1a_majors drv_L07_a_A3_T15_main
K1a_wide drv_L01_a_A1_T85_main
K1a_wide drv_L07_a_A3_T15_main
K1a_wide drv_L10_b_A0_d12_d23_main
K1a_wide drv_L10_a_A0_d1440_d1445_main
LIST
run probes summary checks/w32/probes_check.R summary
echo "done $(date '+%Y-%m-%d %H:%M:%S')" >> "$out/logs/_opt_finished.txt"
