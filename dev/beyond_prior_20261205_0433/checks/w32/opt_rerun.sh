#!/bin/bash
# W3.2: the option fits run again after checks/w32/opt_run.sh, with the corrected check scripts (log, incident
# of 04:52 and the corrections after it): the "none" fit (its call was mistyped in opt_run.sh), K0b, K0c and
# A0s (identity checks that need the default fit and the data put back first), K1d on the two controls
# (printing of an empty table; the identity with the "none" fit); and K0c's returned fit against lib_bp.
cd "$(dirname "$0")/../.." || exit 1
source checks/w32/run_lib.sh
a=drv_L01_a_A3_T50_main; b=drv_L10_b_A3_T50_main; c0=drv_L10_b_A0_d12_d23_main; cu=drv_L10_b_A0_d29_d79_main
run opt "none__$cu" checks/w32/opt_fit.R none "$cu"
for v in K0b K0c A0s; do for id in $c0 $a $b; do run opt "${v}__$id" checks/w32/opt_fit.R "$v" "$id"; done; done
for id in $c0 $cu; do run opt "K1d__$id" checks/w32/opt_fit.R K1d "$id"; done
# K0b's density check with its other options in the problem compared with (corrected 05:01)
for v in K0b+B7 K0b+B7b; do run opt "${v}__$a" checks/w32/opt_fit.R "$v" "$a"; done
run k0c_known_bp "K0cT2__$b" checks/w32/k0c_known_bp.R K0cT2 "$b"
for s in S1 S2 S3; do run k0c_known_bp "K0c__${a}__$s" checks/w32/k0c_known_bp.R K0c "$a" "$s"; done
# K1d's "rest of the fit unchanged" against a direct fit with the other options (corrected 05:09)
for v in K1a+K1d K1aw+K1d K0a+K1a+K1d K0c+K1aw+K1d; do run opt "${v}__$a" checks/w32/opt_fit.R "$v" "$a"; done
run opt "K1a+A1+K1d__$b" checks/w32/opt_fit.R K1a+A1+K1d "$b"
run a1_rebuild_bp all checks/w32/a1_rebuild_bp.R
run opt_summary all checks/w32/opt_summary.R
echo "done $(date '+%Y-%m-%d %H:%M:%S')" >> "$out/logs/_opt_rerun_finished.txt"
