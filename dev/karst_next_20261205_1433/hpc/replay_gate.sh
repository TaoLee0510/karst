#!/usr/bin/env bash
# The replay gate (C7), three steps, each by hand after the production array has finished:
#   bash hpc/replay_gate.sh pick TABLE        picks >= 2% of the populations (R/kn_replay.R), prints the --array list
#   bash hpc/submit.sh population TABLE --report R.env --replay --array <list>
#   sbatch --qos=small --time=00:30:00 --mem=8G --wrap "bash hpc/replay_gate.sh compare TABLE"
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
mode="${1:?pick|compare}"; table="${2:?TABLE}"
kn_load_hpc; kn_verify_sif; cd "${KN_DIR}"
kn_rscript R/kn_replay.R "${mode}" "${table}"
# compare writes ${KN_OUT}/replay/<stem>_verdict.txt (PASS/FAIL); hpc/submit.sh reads it before it accepts a data-set array
