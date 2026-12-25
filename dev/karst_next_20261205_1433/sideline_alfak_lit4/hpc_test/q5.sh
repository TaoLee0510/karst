SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
echo "done $(ls $SIDE/pilot_rate_lit/abm_alfak | grep -c 'rds.run.tsv$') running $(squeue -u 4482173 -h -o '%i %T' | grep ^24403584 | grep -c RUNNING) pending $(squeue -u 4482173 -h -o '%i %T' | grep ^24403584 | grep -c PENDING)"
