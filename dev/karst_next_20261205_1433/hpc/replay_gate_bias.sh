#!/usr/bin/env bash
# The replay of the bias arm, check C12, three steps, each by hand after the bias array has finished (BIAS_ARM.md 6.4, 9 point 5). It picks DEVELOPMENT rows only.
#   bash hpc/replay_gate_bias.sh pick                      picks 100 development rows (R/kn_replay_bias.R), prints the --array list
#   bash hpc/submit_bias.sh design/tables/datasets_bias.tsv --report R.env --replay --array <list>
#   sbatch --qos=small --time=00:30:00 --mem=8G --wrap "bash hpc/replay_gate_bias.sh compare"
# compare writes ${KN_OUT}/replay/datasets_bias_verdict.txt (PASS or FAIL: ...). A new file: hpc/replay_gate.sh is not edited.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
mode="${1:?pick|compare}"
kn_load_hpc; kn_verify_sif; cd "${KN_DIR}"
kn_rscript R/kn_replay_bias.R "${mode}" design/tables/datasets_bias.tsv --split development
