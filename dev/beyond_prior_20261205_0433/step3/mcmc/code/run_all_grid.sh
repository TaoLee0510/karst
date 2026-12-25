#!/bin/zsh
# All grids in sequence (one R process). Skips finished grids.
cd /Users/4482173/Documents/GitHub/karst/dev/beyond_prior_20261205_0433/step3/mcmc
for id in drv_L07_b_A3_T15_main drv_L02_a_A3_T50_main drv_L08_b_A3_T50_main drv_L06_b_A0_d17_d41_main drv_L12_b_A2_T50_main drv_L06_a_A0_d1440_d1448_main drv_L06_a_A2_T15_main; do
for model in default K0a; do
  [ -f draws/grid__${model}__${id}.rds ] && continue
  echo "$(date '+%F %T') start grid $id $model"
  Rscript code/runs.R grid $id $model > logs/grid__${model}__${id}.log 2>&1 || echo "$(date '+%F %T') FAILED grid $id $model"
  echo "$(date '+%F %T') end grid $id $model"
done; done
echo "$(date '+%F %T') ALL GRIDS DONE"
