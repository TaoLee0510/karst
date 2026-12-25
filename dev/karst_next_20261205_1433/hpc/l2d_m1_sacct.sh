#!/usr/bin/env bash
# The sacct line of a stage-M1 job (design/D2d_RATE_M1_r2.md 8, Table C5): CPU hours, wall clock, memory and the number of failed tasks, appended to log/L2D_hpc_actual.md.
# Run on the HPC login node through a login shell; it only asks Slurm (sacct, seconds):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_m1_sacct.sh JOBID [JOBID...]"'
# Per job id: tasks, states, the sum of CPU time (CPU hours), the longest elapsed time, the largest MaxRSS and the number of tasks that did not complete. NODE_FAIL tasks are requeued
# by Slurm itself and are never resubmitted: they are shown and not counted as failed. The job name tells the kind of task (kn2_l2d_m1_<kind>_...), so the lines give CPU hours by kind.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ $# -ge 1 ]] || { echo "usage: l2d_m1_sacct.sh JOBID [JOBID...]" >&2; exit 2; }
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; cd "${here}/.."
mkdir -p log
for j in "$@"; do
  [[ "${j}" =~ ^[0-9]+$ ]] || { echo "refused: ${j} is not a job id" >&2; exit 1; }
  rows="$(sacct -j "${j}" -X -n -P --format=JobID,JobName,State,ElapsedRaw,CPUTimeRAW,ReqMem,ExitCode 2>/dev/null)" || true
  rss="$(sacct -j "${j}" -n -P --format=MaxRSS 2>/dev/null | sed 's/K$//' | awk -F'|' 'NF && $1 + 0 > m { m = $1 + 0 } END { printf "%.1f", m / 1048576 }')" || true
  [[ -n "${rows}" ]] || { echo "no sacct rows for ${j}" >&2; continue; }
  line="$(echo "${rows}" | awk -F'|' -v j="${j}" -v rss="${rss:-0}" -v d="$(date +%Y%m%dT%H%M%S)" '
     { n++; st[$3]++; cpu += $5; if ($4 > el) el = $4; name = $2; if ($3 !~ /^(COMPLETED|NODE_FAIL|RUNNING|PENDING|REQUEUED)/) bad++ }
     END { s = ""; for (k in st) s = s (s == "" ? "" : ", ") k " " st[k];
           printf "- %s job %s (%s): %d task(s), states %s; CPU hours %.2f; longest wall clock %.0f s; largest MaxRSS %s GB; failed %d", d, j, name, n, s, cpu / 3600, el, rss, bad + 0 }')"
  echo "${line}" | tee -a log/L2D_hpc_actual.md
done
