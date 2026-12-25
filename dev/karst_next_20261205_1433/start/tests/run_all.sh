#!/usr/bin/env bash
# run_all.sh -- every test of step S4, one after the other (one R process at a time). Writes the outputs next to this file as out_<name>.txt.
#   bash start/tests/run_all.sh          (about 2 minutes; no dry run: that is run_dry.R, see its header)
# The static check of the study (scripts/kn_static_check.sh) is run on the new files first.
set -u
HERE="$(cd "$(dirname "$0")" && pwd -P)"; STUDY="$(cd "$HERE/../.." && pwd -P)"; cd "$STUDY"
status=0
run() { name="$1"; shift; echo "== $name"; "$@" > "$HERE/out_${name}.txt" 2>&1; rc=$?; tail -3 "$HERE/out_${name}.txt"; [ $rc -eq 0 ] || { echo "FAILED: $name (status $rc)"; status=1; }; }
run kn_static_check_study bash scripts/kn_static_check.sh start/kn_start_lib.R start/kn_start_tables.R start/kn_drec.R start/kn_start_s5.R start/tests
run lib_static_check Rscript start/tests/kn_start_static_check.R
run test_kn_start_static_check Rscript start/tests/test_kn_start_static_check.R
run test_kn_start_lib Rscript start/tests/test_kn_start_lib.R
run test_kn_start_exact Rscript start/tests/test_kn_start_exact.R
run test_kn_drec Rscript start/tests/test_kn_drec.R
run test_kn_start_tables Rscript start/tests/test_kn_start_tables.R
run test_kn_start_s5 Rscript start/tests/test_kn_start_s5.R
exit $status
