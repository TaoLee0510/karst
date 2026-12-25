#!/usr/bin/env bash
# The --array list(s) of bias rows without a result and not active in Slurm (R/kn_missing_bias.R + sacct), for a rerun at the next memory tier. A new file: hpc/missing_rows.sh is not edited.
#   bash hpc/missing_rows_bias.sh [RATE]      prints the list (one piece of at most 4,000 characters per line); RATE (lit1 to lit4, r1) lists only that rate's rows, as the arrays and the reports are per rate; then:
#   bash hpc/submit_bias.sh design/tables/datasets_bias.tsv --report <that rate's R.env> --array <list> --mem <next tier>      (--final only at 1000G)
# Takes the array job ids of this table from log/jobs.tsv (kind dataset_bias), asks sacct for their tasks' states, and leaves out every task that is RUNNING, PENDING, requeued or
# NODE_FAIL (Slurm requeues it; two writers on one file are never started). No result file is opened (check X3). After the array ends, check sacct for TIMEOUT as well.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/env.sh" || exit 1
table=design/tables/datasets_bias.tsv
kn_load_hpc; kn_verify_sif; cd "${KN_DIR}"
# replay and C14 arrays are logged as dataset_bias_replay and dataset_bias_c14 and are not listed here
jobs=$(awk -F'\t' -v t="${table}" '$3 == "array" && $4 == "dataset_bias" && $5 == t { print $1 }' log/jobs.tsv | paste -sd, -)
state="${KN_OUT}/usage/states_bias_$$.txt"; mkdir -p "${KN_OUT}/usage"
# SLURM_BITSTR_LEN=0: sacct prints the whole task list of a pending record, not one cut at 64 characters; R/kn_missing_bias.R stops on a range it cannot read
if [[ -n "${jobs}" ]]; then SLURM_BITSTR_LEN=0 sacct -j "${jobs}" -P -n -X --format=JobID,State > "${state}"; else : > "${state}"; fi
rate_arg=(); [[ -z "${1:-}" ]] || rate_arg=(--rate "$1")
kn_rscript R/kn_missing_bias.R "${table}" "${state}" ${rate_arg[@]+"${rate_arg[@]}"}
rm -f "${state}"
