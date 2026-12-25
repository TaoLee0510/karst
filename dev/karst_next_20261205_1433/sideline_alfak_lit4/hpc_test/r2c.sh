SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
grep -n "STUDY_DIR=" $SIDE/B/hpc/study_path.sh $SIDE/U/hpc/study_path.sh; ls $SIDE/B/landscape/code/sim/abm_alfak/; env | grep KN_; squeue -u 4482173 -h -o "%i %j %T" | grep sl_
