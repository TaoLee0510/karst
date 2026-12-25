SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
squeue -u 4482173 -h -o "%i %j %T %M %R" | grep sl_
cat $SIDE/sl/logs/info_*.out 2>/dev/null | cut -c1-250 | head -60
cat $SIDE/sl/logs/info_*.err 2>/dev/null | head -5
tail -c 600 $SIDE/B/logs/build_lib_24349805.out 2>/dev/null
