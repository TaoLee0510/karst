#!/usr/bin/env bash
# wait_remote.sh 'remote shell test command' [max_minutes]  -- polls over ssh every 60 s until the test succeeds
t="$1"; max="${2:-120}"; i=0
while (( i < max )); do
  if ssh -o BatchMode=yes 4482173@red.moffitt.org "bash -l -c '$t'" >/dev/null 2>&1; then echo "condition met after $i min"; exit 0; fi
  sleep 60; i=$((i+1))
done
echo "timeout after $max min"; exit 1
