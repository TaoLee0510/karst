SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline; OLD=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433/results/pilot_rate_lit/abm_alfak
f=abm_alfak__G-w0p2__S160501__lit4.rds.run.tsv.started
cut -c1-150 $SIDE/pilot_rate_lit/abm_alfak/$f | grep -v "cmp:code_file"
echo ---; grep "row_md5" $OLD/$f
