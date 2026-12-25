#!/bin/bash
# W3.2: after checks/w32/opt_run.sh, the reruns (opt_rerun.sh), then check 2 (I1) again on the final build
# (i1_run.sh; round 1 is in out/round1/), then its comparison. One R process at a time throughout.
cd "$(dirname "$0")/../.." || exit 1
until [ -f checks/w32/out/logs/_opt_finished.txt ]; do sleep 15; done
bash checks/w32/opt_rerun.sh
md5 -q lib_s3/karst/libs/karst.so lib_s3/karst/R/karst.rdb > checks/w32/out/build_md5_final_i1.txt
bash checks/w32/i1_run.sh
Rscript --vanilla checks/w32/i1_compare.R > checks/w32/out/logs/i1_compare.log 2>&1
echo "done $(date '+%Y-%m-%d %H:%M:%S')" >> checks/w32/out/logs/_final_chain_finished.txt
