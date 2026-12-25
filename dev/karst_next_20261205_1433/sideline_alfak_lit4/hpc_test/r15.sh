SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline; OLD=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433
source $SIDE/sl/sl_common.sh
export SL_BIND_RO="$OLD/results"
sl_rscript $SIDE/sl/sl_cmp_lit4.R < /dev/null 2>&1 | cut -c1-200
