#!/usr/bin/env bash
# The record of actual use of an array (PLAN.md 12): CPU-hours, wall time, failures from sacct, and the TIMEOUT check.
#   bash hpc/sacct_report.sh ARRAY_JOB_ID [LABEL]     (LABEL: pilot, population, dataset, ...)
# Writes ${KN_OUT}/usage/<array>.tsv (one row per task: state, elapsed s, CPU s, MaxRSS) and appends one summary row to
# ${KN_DIR}/log/usage.tsv. Any TIMEOUT or other non-COMPLETED state is printed and makes the exit status 1 (NODE_FAIL is only
# reported: Slurm requeues it, it is never resubmitted by hand). SACCT_INPUT=<file> reads sacct's -P output from a file (tests).
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh" || exit 1   # env.sh refuses a KN_DIR that is not this folder: stop
job="${1:?ARRAY_JOB_ID}"; label="${2:-array}"
mkdir -p "${KN_OUT}/usage" "${KN_DIR}/log"
fmt="JobID,State,ElapsedRaw,CPUTimeRAW,MaxRSS,NodeList"
if [[ -n "${SACCT_INPUT:-}" ]]; then raw="$(cat "${SACCT_INPUT}")"; else raw="$(sacct -j "${job}" -P -n --format="${fmt}")"; fi
tsv="${KN_OUT}/usage/${job}.tsv"
{ printf 'jobid\tstate\telapsed_s\tcpu_s\tmaxrss\tnode\n'; printf '%s\n' "${raw}" | tr '|' '\t'; } > "${tsv}"
# tasks = lines whose JobID is <job>_<n> without a step suffix; MaxRSS comes from the .batch step of the same task
summary="$(printf '%s\n' "${raw}" | awk -F'|' -v job="${job}" '
  $1 ~ "^" job "_[0-9]+$" { n++; st[$2]++; el += $3; cpu += $4; if ($3 > mx) mx = $3 }
  $1 ~ "^" job "_[0-9]+\\.batch$" { r = $5; gsub(/K/, "", r); if (r + 0 > rss) rss = r + 0 }
  END { printf "tasks=%d cpu_hours=%.2f wall_hours_sum=%.2f longest_hours=%.2f max_rss_gb=%.2f", n, cpu/3600, el/3600, mx/3600, rss/1048576;
        for (s in st) printf " %s=%d", s, st[s]; printf "\n" }')"
pend=$(printf '%s\n' "${raw}" | awk -F'|' -v job="${job}" '$1 ~ "^" job "_\\[" { n++ } END { print n+0 }')
if [[ "${pend}" -gt 0 ]]; then echo "WARNING: ${pend} range record(s) of tasks that have not started (PENDING): the counts are incomplete; run this after the array has ended" >&2; summary="${summary} pending_range_records=${pend}"; fi
echo "array ${job} (${label}): ${summary}"
printf '%s\t%s\t%s\t%s\n' "$(date --iso-8601=seconds)" "${job}" "${label}" "${summary}" >> "${KN_DIR}/log/usage.tsv"
bad="$(printf '%s\n' "${raw}" | awk -F'|' -v job="${job}" '$1 ~ "^" job "_[0-9]+$" && $2 != "COMPLETED" { print $1, $2 }')"
if [[ -n "${bad}" ]]; then echo "NOT COMPLETED:"; printf '%s\n' "${bad}" | head -50; printf '%s\n' "${bad}" | grep -q TIMEOUT && echo "TIMEOUT present: raise the time limit (the add-hours monitor failed or ended early)"; exit 1; fi
