SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
squeue -u 4482173 -h -o "%i %j %T %M %R" | grep sl_
cat $SIDE/sl/logs/info_*.out 2>/dev/null | head -60
tail -3 $SIDE/sl/logs/identity_U_*.out 2>/dev/null
ls $SIDE/B/lib_rvsim_kn 2>&1 | head -2
