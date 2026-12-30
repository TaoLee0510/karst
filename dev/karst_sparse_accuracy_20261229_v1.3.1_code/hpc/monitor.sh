#!/usr/bin/env bash
# hpc/monitor.sh --run DIR --stage S [--reconcile]       on the login node: squeue and sacct of this stage's own jobs only (logs/jobs.tsv). --reconcile: also store the sacct table, close attempts
# that the scheduler ended, and print planned = successes + scientific failures + technical failures + unexecuted. Never cancels or submits anything.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
RUN="" STAGE="" REC=0
while [[ $# -gt 0 ]]; do case "$1" in --run) RUN="$2"; shift 2;; --stage) STAGE="$2"; shift 2;; --reconcile) REC=1; shift;; *) echo "unknown argument: $1" >&2; exit 2;; esac; done
source "$(dirname "${BASH_SOURCE[0]}")/red_env.sh"; kn_load_hpc
jobs="$(awk -F'\t' -v s="${STAGE}" '$1==s{print $3}' "${RUN}/logs/jobs.tsv" 2>/dev/null | paste -sd, -)"; [[ -n "${jobs}" ]] || { echo "no job of this stage" >&2; exit 3; }
echo "queue: $(squeue -h -r -j "${jobs}" -o '%T' 2>/dev/null | sort | uniq -c | xargs || true)"
f="${RUN}/logs/sacct_${STAGE}.txt"; sacct -j "${jobs}" --parsable2 --format=JobID,JobIDRaw,State,ExitCode,Elapsed,TotalCPU,AllocCPUS,MaxRSS > "${f}"
awk -F'|' 'NR>1 && $2 !~ /[.]/ {sub(/ .*/,"",$3); n[$3]++; split($5,d,"-"); t=(length(d)>1)?d[2]:$5; split(t,h,":"); s+=((length(d)>1)?d[1]*86400:0)+h[1]*3600+h[2]*60+h[3]} END {for (k in n) printf "%s=%d ",k,n[k]; printf "core_hours=%.2f\n",s/3600}' "${f}"
[[ ${REC} -eq 0 ]] || acc_rscript "${CODE}/scripts/run.R" --run "${RUN}" reconcile --stage "${STAGE}" --sacct "${f}"
