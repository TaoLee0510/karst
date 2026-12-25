#!/bin/bash
# W3.2: after final_chain.sh (check 2 again), the last check-3 readings: K0c's path fits against lib_bp and
# their rebuild numbers in lib_s3; K1d's "rest of the fit" in the combinations; the option summary again.
cd "$(dirname "$0")/../.." || exit 1
until [ -f checks/w32/out/logs/_final_chain_finished.txt ]; do sleep 15; done
source checks/w32/run_lib.sh
a=drv_L01_a_A3_T50_main; b=drv_L10_b_A3_T50_main
for s in S1 S2 S3; do run k0c_known_bp "K0c__${a}__$s" checks/w32/k0c_known_bp.R K0c "$a" "$s"; done
for s in S2 S3; do run k0c_known_bp "K0c__${b}__$s" checks/w32/k0c_known_bp.R K0c "$b" "$s"; done
run path_rebuild all checks/w32/path_rebuild.R
for v in K1a+K1d K1aw+K1d K0a+K1a+K1d K0c+K1aw+K1d K1d+A1; do run k1d_rest "${v}__$a" checks/w32/k1d_rest.R "$v" "$a"; done
run k1d_rest "K1a+A1+K1d__$b" checks/w32/k1d_rest.R K1a+A1+K1d "$b"
run opt_summary final checks/w32/opt_summary.R
echo "done $(date '+%Y-%m-%d %H:%M:%S')" >> checks/w32/out/logs/_final_extra_finished.txt
