#!/bin/bash
# W1.1, for the ruling on E2: runs checks/w11/e2_cost.R in one R process and
# watches it. The process is stopped when it passes its time limit or when its
# resident memory passes its memory limit.
#
#   bash checks/w11/e2_cost_run.sh <mode> <dataset_id> <max_states> <limit_seconds> <limit_gb>
#
# Writes out/e2_cost/<mode>__<dataset_id>__<max_states>.log (the R output), .progress.tsv
# (every 15 s: seconds since the start, resident memory in MB, lines of the
# log, iteration-0 lines of nlminb's trace = candidate histories started) and
# one line in out/e2_cost/runs.tsv: wall time, largest resident memory seen by
# the watch, the peak that /usr/bin/time reports, the exit code and why it
# ended.
cd "$(dirname "$0")/../.." || exit 1
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 VECLIB_MAXIMUM_THREADS=1
mode=$1; id=$2; max_states=$3; limit_s=$4; limit_gb=$5
out=checks/w11/out/e2_cost
mkdir -p "$out"
log="$out/${mode}__${id}__${max_states}.log"
progress="$out/${mode}__${id}__${max_states}.progress.tsv"
pidfile="$out/${mode}__${id}__${max_states}.pid"
rm -f "$pidfile" "$log" "$progress"
runs="$out/runs.tsv"
[ -f "$runs" ] || printf 'mode\tdataset_id\tmax_states\twall_s\twatch_peak_mb\ttime_peak_mb\texit\tended\tstarted\n' > "$runs"
limit_kb=$((limit_gb * 1024 * 1024))
started=$(date '+%Y-%m-%d %H:%M:%S')
s=$(date +%s)
/usr/bin/time -l Rscript --vanilla checks/w11/e2_cost.R "$mode" "$id" "$max_states" > "$log" 2>&1 &
timepid=$!
printf 'seconds\trss_mb\tlog_lines\tcandidates_started\n' > "$progress"
ended="finished"
peak_kb=0
ticks=0
while kill -0 "$timepid" 2>/dev/null; do
  sleep 5
  ticks=$((ticks + 1))
  now=$(($(date +%s) - s))
  rss=0
  if [ -f "$pidfile" ]; then
    pid=$(cat "$pidfile")
    rss=$(ps -o rss= -p "$pid" 2>/dev/null | tr -d ' ')
    rss=${rss:-0}
  fi
  [ "$rss" -gt "$peak_kb" ] && peak_kb=$rss
  if [ $((ticks % 3)) -eq 0 ]; then
    # nlminb's trace: "  0:     123.456: -4.60517 ..." at the start of each search.
    printf '%d\t%d\t%d\t%d\n' "$now" $((rss / 1024)) "$(wc -l < "$log" | tr -d ' ')" \
      "$(grep -c '^ *0: ' "$log")" >> "$progress"
  fi
  if [ "$rss" -gt "$limit_kb" ]; then ended="stopped: memory above ${limit_gb} GB"; fi
  if [ "$now" -gt "$limit_s" ]; then ended="stopped: time above ${limit_s} s"; fi
  if [ "$ended" != "finished" ]; then
    [ -f "$pidfile" ] && kill -TERM "$(cat "$pidfile")" 2>/dev/null
    sleep 3
    [ -f "$pidfile" ] && kill -KILL "$(cat "$pidfile")" 2>/dev/null
    break
  fi
done
wait "$timepid"
rc=$?
e=$(date +%s)
kb=$(grep "maximum resident set size" "$log" | awk '{print $1}')
printf '%s\t%s\t%s\t%d\t%d\t%.0f\t%d\t%s\t%s\n' "$mode" "$id" "$max_states" $((e - s)) $((peak_kb / 1024)) \
  "$(echo "${kb:-0}/1048576" | bc -l)" "$rc" "$ended" "$started" >> "$runs"
echo "$mode $id: $ended after $((e - s)) s; largest resident memory seen $((peak_kb / 1024)) MB"
