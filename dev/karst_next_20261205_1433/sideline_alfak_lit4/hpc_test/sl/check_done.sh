#!/usr/bin/env bash
# success when no job whose name starts with the given prefix is queued or running
source /etc/profile >/dev/null 2>&1 || true
! squeue -u 4482173 -h -o "%j" | grep -q "^$1"
