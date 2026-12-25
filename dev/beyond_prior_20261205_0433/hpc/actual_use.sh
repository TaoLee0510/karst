#!/usr/bin/env bash
# After an array has ended: write what sacct says about it (Tao's rule of 2026-12-05 11:13: record the actual use).
# Run on the HPC login node.   bash hpc/actual_use.sh NAME JOBID [JOBID ...]
# Writes ${BP_DIR}/results/step1/actual/NAME.psv (sacct -P: one line per job and task, with State, Elapsed,
# TotalCPU, MaxRSS, ReqMem, NodeList) and appends nothing else. `Rscript R/bp_resources.R actual NAME` (on
# the Mac, after fetching the file) turns it into CPU-hours, wall time, failures and memory per array.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/env.sh"
NAME="${1:?usage: actual_use.sh NAME JOBID [JOBID ...]}"; shift
[[ "${NAME}" =~ ^[A-Za-z0-9_]+$ ]] || { echo "refused: NAME '${NAME}'" >&2; exit 2; }
[[ $# -gt 0 ]] || { echo "no job ids" >&2; exit 2; }
for j in "$@"; do [[ "${j}" =~ ^[0-9]+$ ]] || { echo "refused: job id '${j}'" >&2; exit 2; }; done
mkdir -p "${BP_DIR}/results/step1/actual"
out="${BP_DIR}/results/step1/actual/${NAME}.psv"
[[ ! -e "${out}" ]] || { echo "refused: ${out} exists (never overwritten)" >&2; exit 1; }
# Optional: BP_ARRAY=<array> BP_BATCH=<1> in the environment also writes NAME.missing.tsv: the rows of that table without a result file
# (tasks not started, stopped at the limit, out of memory, killed all leave none), with the share of the table (the stop rule "more than 5% of
# an array fail" is judged on this, not only on the sacct states).
ids=$(IFS=,; echo "$*")
sacct -j "${ids}" -P --format=JobID,JobName,Partition,QOS,State,ExitCode,Submit,Start,End,Elapsed,ElapsedRaw,TotalCPU,CPUTimeRAW,AllocCPUS,MaxRSS,ReqMem,NodeList > "${out}"
echo "wrote ${out} ($(wc -l < "${out}") lines)"
if [[ -n "${BP_ARRAY:-}" && -n "${BP_BATCH:-}" ]]; then
  table="${BP_DIR}/results/step1/tasks_${BP_ARRAY}_b${BP_BATCH}.tsv"
  total=$(( $(wc -l < "${table}") - 1 )); rows="$(bash "${here}/missing_rows.sh" "${BP_ARRAY}" "${BP_BATCH}")"
  n=0; if [[ -n "${rows}" ]]; then n=$(awk -v r="${rows}" 'BEGIN { m = split(r, p, ","); c = 0; for (i = 1; i <= m; i++) { if (p[i] ~ /-/) { split(p[i], ab, "-"); c += ab[2] - ab[1] + 1 } else c++ } print c }'); fi
  printf 'array\tbatch\ttable\ttasks\trows_without_result\tshare\trows\n%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${BP_ARRAY}" "${BP_BATCH}" "$(basename "${table}")" "${total}" "${n}" \
    "$(awk -v n="${n}" -v t="${total}" 'BEGIN { printf "%.4f", n / t }')" "${rows:-none}" > "${BP_DIR}/results/step1/actual/${NAME}.missing.tsv"
  echo "wrote ${BP_DIR}/results/step1/actual/${NAME}.missing.tsv (${n} of ${total} rows without a result)"
fi
