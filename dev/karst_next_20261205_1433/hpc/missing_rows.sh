#!/usr/bin/env bash
# The --array list of rows without a result and not active in Slurm (R/kn_missing.R + sacct), for a rerun at the next memory tier.
#   bash hpc/missing_rows.sh KIND TABLE [RATE]   prints the list (RATE, for example lit4: only that rate's rows; version 4.1 runs one array per rate); then: bash hpc/submit.sh KIND TABLE --report R --array <list> --mem <next tier>
# Takes the array job ids of this table from log/jobs.tsv, asks sacct for their tasks' states, and leaves out every task that is
# RUNNING, PENDING, requeued or NODE_FAIL (Slurm requeues it; two writers on one file are never started).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh" || exit 1
kind="${1:?KIND}"; table="${2:?TABLE}"; rate_arg=(); [[ -z "${3:-}" ]] || rate_arg=(--rate "$3")
kn_load_hpc; kn_verify_sif; cd "${KN_DIR}"
# replay arrays are logged as kind <kind>_replay and are not listed here
jobs=$(awk -F'\t' -v k="${kind}" -v t="${table}" '$3 == "array" && $4 == k && $5 == t { print $1 }' log/jobs.tsv | paste -sd, -)
state="${KN_OUT}/usage/states_$$.txt"; mkdir -p "${KN_OUT}/usage"
# SLURM_BITSTR_LEN=0: sacct prints the whole task list of a pending record, not one cut at 64 characters and ended with "..." (audit C6-V4b F3); R/kn_missing.R stops on a range it cannot read
if [[ -n "${jobs}" ]]; then SLURM_BITSTR_LEN=0 sacct -j "${jobs}" -P -n -X --format=JobID,State > "${state}"; else : > "${state}"; fi
kn_rscript R/kn_missing.R "${kind}" "${table}" "${state}" ${rate_arg[@]+"${rate_arg[@]}"}
rm -f "${state}"
