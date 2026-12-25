SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
squeue -u 4482173 -h -o "%i %T %M" | grep "^24403584" | awk '{c[$2]++} END{for(k in c) print k, c[k]}'
ls -la $SIDE/B/logs/sl_lit4_*.err 2>/dev/null | awk '$5>0' | head -5
cat $(ls $SIDE/B/logs/sl_lit4_*.err 2>/dev/null | head -3) 2>/dev/null | head -10
ls $SIDE/pilot_rate_lit/abm_alfak 2>/dev/null | head -3
