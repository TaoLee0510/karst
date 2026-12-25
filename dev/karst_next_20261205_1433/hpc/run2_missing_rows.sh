#!/usr/bin/env bash
# Failed-row lists, tier reruns and the 5% stop rule of one stage-2 task table (step RUN-2). Run on the HPC login node.
#   bash hpc/run2_missing_rows.sh TABLE [--tasks LIST] [--label NAME]
# Copied in spirit from hpc/missing_rows.sh (sha256 30fc5545..., not edited). Takes the arrays of TABLE from log/run2_jobs.tsv
# (job id, offset, order of submission), asks sacct for their tasks (JobID, State, ReqMem, ExitCode; SLURM_BITSTR_LEN=0 so that
# range records are whole) and runs R/kn_run2_missing.R. Rows that are RUNNING, PENDING, requeued or NODE_FAIL are left alone
# (Slurm requeues NODE_FAIL itself; a second writer on one file is never started). Then rerun the listed OOM rows with
#   bash hpc/run2_submit.sh KIND TABLE --report R --plugins P --array <list> --mem <next tier> [--final at 1000G]
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh" || exit 1
table="${1:?TABLE}"; shift
kn_load_hpc; kn_verify_sif; cd "${KN_DIR}"
mkdir -p "${KN_OUT}/run2/usage"
state="${KN_OUT}/run2/usage/states_$$.txt"; jobs="${KN_OUT}/run2/usage/jobs_$$.txt"
awk -F'\t' -v t="${table}" '$3 == "array" && $4 == t { n++; print $1 "\t" $6 "\t" n }' log/run2_jobs.tsv > "${jobs}" 2>/dev/null || : > "${jobs}"
ids="$(cut -f1 "${jobs}" | paste -sd, -)"
if [[ -n "${ids}" ]]; then SLURM_BITSTR_LEN=0 sacct -j "${ids}" -P -n -X --format=JobID,State,ReqMem,ExitCode > "${state}"; else : > "${state}"; fi
kn_rscript R/kn_run2_missing.R "${table}" "${state}" "${jobs}" "$@"
rm -f "${state}" "${jobs}"
