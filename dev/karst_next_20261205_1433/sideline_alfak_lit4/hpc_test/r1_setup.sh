SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
cp -a $SIDE/U $SIDE/B
ls $SIDE/U $SIDE/B
cp /share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433/log/sif_verified.txt $SIDE/U/log/ && cp $SIDE/U/log/sif_verified.txt $SIDE/B/log/
cat $SIDE/U/log/sif_verified.txt
stat -c '%s %Y' /share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4/Code/env/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif
