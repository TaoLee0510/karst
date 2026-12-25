#!/bin/bash
cd /Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433
export RVSIM_LIB=$PWD/build/lib_rvsim_kn_V4
export KN_OUT=<SCRATCH>/bias_out
for t in 50002 50007 50011 50014; do echo "== bias task $t"; Rscript R/kn_dataset_bias_task.R design/tables/dry_v4/datasets_bias.tsv $t 2>&1 | tail -3; done
export KN_OUT=<SCRATCH>/mock_out
for t in 50004 50008 50012 50016; do echo "== mock miss task $t"; Rscript R/kn_dataset_bias_task.R design/tables/dry_v4/datasets_bias.tsv $t 2>&1 | tail -3; done
echo ALL_DONE
