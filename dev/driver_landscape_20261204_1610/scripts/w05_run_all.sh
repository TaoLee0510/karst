#!/bin/bash
# W0.5: every fit in its own process, one at a time, 30 min limit, peak memory from /usr/bin/time -l.
cd "$(dirname "$0")/.." || exit 1
mkdir -p results/pilot/logs
: > results/pilot/runs.tsv
printf 'dataset_id\tmethod\twall_s\tpeak_mb\texit\n' > results/pilot/runs.tsv
for id in $(cat results/pilot/datasets.txt); do
  for w in karst alfak; do
    log=results/pilot/logs/${id}__${w}.log
    s=$(date +%s)
    /usr/bin/time -l perl -e 'alarm 1800; exec @ARGV' Rscript scripts/w05_fit.R "$id" "$w" > "$log" 2>&1
    rc=$?
    e=$(date +%s)
    kb=$(grep "maximum resident set size" "$log" | awk '{print $1}')
    printf '%s\t%s\t%d\t%.0f\t%d\n' "$id" "$w" $((e-s)) "$(echo "${kb:-0}/1048576" | bc -l)" $rc >> results/pilot/runs.tsv
  done
done
