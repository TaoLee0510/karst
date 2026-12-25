D=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433
ls $D; echo ---; ls $D/results; echo ---
ls $D/results/pilot_rate_lit | head; ls $D/results/pilot_rate_lit/abm_alfak | head -200 | sed -n '1,200p'
echo ---; ls $D/results/pilot_rate_probe/*
echo ---; squeue -u 4482173 -h -o "%j" | sort | uniq -c | sort -rn | head
