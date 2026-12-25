#!/bin/bash
# Full 510-day runs with patch B (instrumented; same draws as unpatched), one at a time.
cd "$(dirname "$0")/.."
while pgrep -f "file=code/60_identity.R" >/dev/null; do sleep 3; done
for r in lit2 lit3 lit4; do for l in N-flat G-w0p2 G-w0p8 MG-cont-P4-g; do
  /usr/bin/time -l Rscript code/40_profile.R kprofB lib_gcc $l $r 510 2> out/time_$l.$r.txt; grep maximum out/time_$l.$r.txt; done; done
