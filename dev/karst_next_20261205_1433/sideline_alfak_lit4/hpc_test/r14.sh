sacct -X -n -P -j 24349318,24349805,24352486,24358878,24359960,24359961,24372825 -o JobID,JobName,State,Elapsed,ElapsedRaw,TotalCPU,MaxRSS,AllocCPUS,ExitCode
echo ---
sacct -n -P -j 24349318,24349805,24352486,24358878,24359960,24359961,24372825 -o JobID,State,MaxRSS | awk -F'|' '$3!=""' | sort -t'|' -k3 -n | tail -3
