#!/usr/bin/env bash
# Build the 16:9 KARST flowcharts (PDF) of the Comp report: redraws of
# doc/flowcharts/*.tex for this report only (the originals are unchanged).
#   doc/report/Comp/flowcharts/build.sh
# Each page is exactly 16:9 (\sixteennine in flowstyle.tex).
set -euo pipefail
cd "$(dirname "$0")"
for chart in flow_overview flow_core flow_anchored flow_pairwise flow_state_space; do
  pdflatex -interaction=nonstopmode -halt-on-error "${chart}.tex" > /dev/null
  echo "built ${chart}.pdf"
done
rm -f ./*.aux ./*.log
