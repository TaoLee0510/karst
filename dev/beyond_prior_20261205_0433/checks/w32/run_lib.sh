#!/bin/bash
# Helper of the W3.2 check runners: one R process at a time, one thread, with its wall time, peak
# memory and exit code written to checks/w32/out/runs.tsv (as checks/w11/run_lib.sh).
#
#   source checks/w32/run_lib.sh       (from the study folder)
#   run <step> <label> <script> <args...>
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 VECLIB_MAXIMUM_THREADS=1
out=checks/w32/out
mkdir -p "$out/logs"
runs="$out/runs.tsv"
[ -f "$runs" ] || printf 'step\tlabel\twall_s\tpeak_mb\texit\tstarted\n' > "$runs"

run() {
  local step=$1 label=$2 script=$3
  shift 3
  local log="$out/logs/${step}__${label}.log"
  local started s e rc kb
  started=$(date '+%Y-%m-%d %H:%M:%S')
  s=$(date +%s)
  /usr/bin/time -l perl -e 'alarm 7200; exec @ARGV' Rscript --vanilla "$script" "$@" < /dev/null > "$log" 2>&1
  rc=$?
  e=$(date +%s)
  kb=$(grep "maximum resident set size" "$log" | awk '{print $1}')
  printf '%s\t%s\t%d\t%.0f\t%d\t%s\n' "$step" "$label" $((e-s)) "$(echo "${kb:-0}/1048576" | bc -l)" $rc "$started" >> "$runs"
  return 0
}
