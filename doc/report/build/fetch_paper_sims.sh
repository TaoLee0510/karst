#!/usr/bin/env bash
# Copy the ALFA-K paper's simulations (the agent-based runs of Supp. Fig. 2 and
# the missegregation-rate runs of Supp. Fig. 3) from the HPC into
# data/paper_sims/{ABM,ABM_varyMisseg}/. build/truth_sims.R reads them for the
# page that compares them with KARST's own benchmark simulations. About 50 MB.
#
#   KARST_HPC=user@host bash build/fetch_paper_sims.sh      (from doc/report)
#
# KARST_PAPER_RAW is the paper's raw-data folder on the HPC. Files already
# present and equal are kept (rsync --checksum).
set -euo pipefail
cd "$(dirname "$0")/.."
host="${KARST_HPC:?set KARST_HPC=user@host}"
src="${KARST_PAPER_RAW:-/share/lab_crd/M010_ALFAK_2023/ALFA-K/data/raw}"
mkdir -p data/paper_sims
for set in ABM ABM_varyMisseg; do
  rsync -a --checksum "${host}:${src}/${set}/" "data/paper_sims/${set}/"
done
echo "ABM: $(ls data/paper_sims/ABM | wc -l) files; ABM_varyMisseg: $(ls data/paper_sims/ABM_varyMisseg | wc -l) files"
