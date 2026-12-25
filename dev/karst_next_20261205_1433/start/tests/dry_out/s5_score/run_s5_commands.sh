#!/bin/bash
cd /Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433
export KN_OUT=<SCRATCH>/s5 RVSIM_LIB=$PWD/build/lib_rvsim_kn_V4 KN_EXTRA_ALLOWED=<SCRATCH>/bias_out:<SCRATCH>/mock_out
mkdir -p $KN_OUT
R="Rscript start/kn_start_s5.R"
DR=<SCRATCH>/bias_out/dry_out/drec.tsv
FT=design/tables/dry_v4/datasets.tsv; BT=design/tables/dry_v4/datasets_bias.tsv
for r in 2-5 13-16; do $R method --datasets $FT --data-root /Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/log/C5b_V4_work/out/dry_v4final/dry_v4_datasets --drec $DR --out $KN_OUT/method --rows $r --split calibration; done
for root in <SCRATCH>/bias_out <SCRATCH>/mock_out; do $R method --datasets $BT --data-root $root/dry_v4_datasets_bias --drec $DR --out $KN_OUT/method_bias --rows 50001-50016 --split calibration; done
for r in 2-5 13-16; do $R truth --datasets $FT --data-root /Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/log/C5b_V4_work/out/dry_v4final/dry_v4_datasets --pop-root /Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/log/C5b_V4_work/out/dry_v4final/dry_v4_populations --method-dir $KN_OUT/method --out $KN_OUT/truth --rows $r --split calibration; done
$R truth --datasets $BT --data-root <SCRATCH>/bias_out/dry_v4_datasets_bias --pop-root /Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/log/C5b_V4_work/out/dry_v4final/dry_v4_populations --method-dir $KN_OUT/method_bias --out $KN_OUT/truth_bias --rows 50001-50016 --split calibration
$R truth --datasets $BT --data-root <SCRATCH>/mock_out/dry_v4_datasets_bias --pop-root <SCRATCH>/mock_out/dry_v4_populations --method-dir $KN_OUT/method_bias --out $KN_OUT/truth_bias --rows 50001-50016 --split calibration
$R score --datasets $FT --method-dir $KN_OUT/method --truth-dir $KN_OUT/truth --drec $DR --out $KN_OUT/score --split calibration --bias-table $BT --bias-method-dir $KN_OUT/method_bias --bias-truth-dir $KN_OUT/truth_bias
echo S5_DONE
