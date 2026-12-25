sacct -X -n -P -j 24403584 -o JobID,State,ElapsedRaw,TotalCPU,ExitCode | sort -t'|' -k3 -n | awk -F'|' '{print $1, $2, $3, $5}' | tail -8
