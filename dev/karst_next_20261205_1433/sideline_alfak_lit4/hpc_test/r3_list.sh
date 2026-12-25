D=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433/results
for s in pilot_rate_lit pilot_rate_probe; do ls $D/$s/abm_alfak | grep -E 'rds$' | grep -E 'lit[123]\.rds$' | sed "s/^abm_alfak__//; s/\.rds$//; s/^/$s /"; done | grep -v "MF-S\|MF-T\|MX-" | awk '{printf "%s ", $2} END{print ""}' | fold -w 200
ls $D/pilot_rate_lit/abm_alfak | grep -c 'lit4.rds$'; ls $D/pilot_rate_probe/abm_alfak | grep -c 'lit4.rds$'
ls $D/pilot_rate_lit/abm_alfak | grep 'lit4.rds$' | head
