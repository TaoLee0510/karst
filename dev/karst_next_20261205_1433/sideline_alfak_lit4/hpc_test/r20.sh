SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
cd $SIDE/identity/full; for f in $(ls | sort -n); do cat $f; echo; done | grep -v '^$'
