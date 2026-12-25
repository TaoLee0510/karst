SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
squeue -u 4482173 -h -o "%i %j %T %M %R" | grep sl_
ls -la $SIDE/U/logs $SIDE/B/logs; tail -5 $SIDE/U/logs/build_lib_*.out; ls $SIDE/U/lib_rvsim_kn 2>&1 | head
