#!/usr/bin/env bash
# The resource reports of the bias array, run on the HPC (BIAS_ARM.md 6.4). Per-rate reports <KN_OUT>/resources/datasets_bias_<time>_<rate>[_pK].{tsv,env}; hpc/submit_bias.sh reads one .env (--report).
#   bash hpc/resources_bias.sh timing OUT.tsv [--source "TEXT"] DIR [DIR ...]
#       timing file from FINISHED bias result files: only <results>/datasets_bias/development or <results>/dry_v4_datasets_bias/calibration is accepted (a parent or sealed folder is refused)
#   bash hpc/resources_bias.sh report TIMING CORES "CORES_SOURCE" --fair-tiers lit1=16G,lit2=16G,lit3=32G,lit4=64G,r1=16G [--rows LIST] [--margin H]
#       the reports for design/tables/datasets_bias.tsv. --fair-tiers is REQUIRED (the fair data-set task's tier per rate; known after the fair data-set probe; "all=64G" for one tier); no timing, no report.
#       --rows LIST = the probe rows only (task numbers). The first report, for the probe, takes the dry timing kept in the study: design/tables/dry_v4/bias_timing_dry.tsv (lit4, 115-day dry
#       populations on the Mac, NOT production timing: the report says so); after the probe, make the timing file from ${KN_OUT}/datasets_bias/development and report again for the other rows.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
mode="${1:?timing|report}"; shift
kn_load_hpc; kn_verify_sif; cd "${KN_DIR}"
case "${mode}" in
  timing) kn_rscript R/kn_resources_bias.R --timing "$@" ;;
  report) kn_rscript R/kn_resources_bias.R design/tables/datasets_bias.tsv "$@" ;;
  *) echo "usage: resources_bias.sh timing OUT.tsv [--source TEXT] DIR... | report TIMING CORES CORES_SOURCE --fair-tiers SPEC [--rows LIST] [--margin H]" >&2; exit 2 ;;
esac
