SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
source $SIDE/B/hpc/env.sh >/dev/null 2>&1
source $SIDE/sl/sl_common.sh
export SL_LIB=$SIDE/B/lib_rvsim_kn
sl_rscript $SIDE/sl/sl_compare.R 2>&1 | cut -c1-200
