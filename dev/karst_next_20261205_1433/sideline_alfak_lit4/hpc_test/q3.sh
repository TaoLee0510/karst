SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
squeue -u 4482173 -h -o "%i %j %T %M" | grep sl_ | sort | uniq -c | head -50 | cut -c1-80
tail -n 2 $SIDE/sl/logs/identity_U_*.out $SIDE/sl/logs/identity_B_*.out 2>/dev/null | cut -c1-150
ls $SIDE/identity/full 2>/dev/null | wc -l
