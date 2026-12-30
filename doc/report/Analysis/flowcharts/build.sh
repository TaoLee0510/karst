#!/usr/bin/env bash
# The flowcharts of the explainer document: copies of doc/report/Comp/flowcharts/*.tex
# with the document's notation (f_v, d_ref, delta-hat, eta, v_max); the Comp
# originals are unchanged.   doc/report/Analysis/flowcharts/build.sh
set -euo pipefail
cd "$(dirname "$0")"
for chart in flow_overview flow_core flow_anchored flow_pairwise flow_state_space; do
  pdflatex -interaction=nonstopmode -halt-on-error "${chart}.tex" > /dev/null
  echo "built ${chart}.pdf"
done
rm -f ./*.aux ./*.log
