SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
ls $SIDE/pilot_rate_lit/abm_alfak | grep -c 'rds$'; ls $SIDE/pilot_rate_lit/abm_alfak | grep -c 'run.tsv$'; ls $SIDE/pilot_rate_lit/abm_alfak | grep -c 'started\|died'
grep -L "patch_sha256" $SIDE/pilot_rate_lit/abm_alfak/*.run.tsv | wc -l
grep -h "^patch_sha256" $SIDE/pilot_rate_lit/abm_alfak/*.run.tsv | sort -u
grep -h "^cmp:row_md5" $SIDE/pilot_rate_lit/abm_alfak/*.run.tsv | sort -u | wc -l
ls $SIDE/B/results 2>/dev/null | head; cat $SIDE/B/log/jobs.tsv | cut -c1-120
# peak memory recorded in the run result is not read; sacct memory only
