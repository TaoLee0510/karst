sacct -X -n -P -j 24403584 -o JobID,State,ElapsedRaw,TotalCPU,ExitCode,AllocCPUS
echo ---MEM
sacct -n -P -j 24403584 -o JobID,MaxRSS | awk -F'|' '$2!="" && $1 ~ /batch/ {print $1"|"$2}'
echo ---ORIG
sacct -X -n -P -j 24123855,23730334 -o JobID,JobName,State,ElapsedRaw,Timelimit
