#!/bin/bash
# W1.4a B7b diagnostic: the fits, one R process at a time (exploratory, Mac, not a result).
#   bash checks/b7b_diag/run_all.sh        (from the study folder)
# Each line of out/runs.tsv: variant, data set, wall seconds, exit code, start time.
set -u
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 VECLIB_MAXIMUM_THREADS=1
d=checks/b7b_diag
mkdir -p $d/out/logs
[ -f $d/out/runs.tsv ] || printf 'variant\tdataset_id\twall_s\texit\tstarted\n' > $d/out/runs.tsv
ids="drv_L01_a_A1_T50_sparse drv_L14_b_A3_T50_sparse drv_L10_b_A3_T50_main drv_L13_a_A3_T50_main drv_L01_a_A3_T50_main drv_L12_b_A3_T85_main drv_L05_b_A3_T85_main drv_L01_a_A1_T85_main"
a0="drv_L14_b_A3_T50_sparse drv_L13_a_A3_T50_main drv_L12_b_A3_T85_main drv_L05_b_A3_T85_main drv_L01_a_A1_T85_main"
run() {
  local v=$1 id=$2
  [ -f $d/out/$v/$id.rds ] && { echo "exists: $v $id"; return; }
  local st=$(date '+%Y-%m-%d %H:%M:%S') s=$(date +%s)
  Rscript --vanilla $d/diag_fit.R $id $v > $d/out/logs/${v}__$id.log 2>&1
  local rc=$? e=$(date +%s)
  printf '%s\t%s\t%d\t%d\t%s\n' $v $id $((e-s)) $rc "$st" >> $d/out/runs.tsv
  echo "$v $id $((e-s)) s exit $rc"
}
for id in $ids; do run B7b $id; run B7b_sd3 $id; done
for id in $a0; do run A0 $id; done
# Added after the first 21 fits: B7 on three data sets with an absent favoured riser or many absent t1 cells.
for id in drv_L01_a_A1_T85_main drv_L05_b_A3_T85_main drv_L12_b_A3_T85_main; do run B7 $id; done
