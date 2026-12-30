#!/usr/bin/env bash
# Create the workspaces of benchmark_rc (relative links, so the same layout
# works on RED and on the Mac). Idempotent; never touches existing results.
#   bash Code/env/setup_workspaces.sh
#
#   Results/review/        ROUND_HOME of the review round's code:
#     lib sim wp1_ledger ... wp7_report hpc -> Code/review/<folder>
#     env/{round_env.sh, build_alfak_main.sh, check_alfak_main.R} -> Code/review/env
#     env/src -> Data/software; env/lib -> Code/env/lib
#     .rc_view/{Code -> Code/rc, data -> Data/rc, results_rc -> Results/rc}
#     expansion -> Code/expansion (part E)
#   Code/rc/env/lib/{karst_50e5889, extra_r} -> Code/env/lib/...
#     (the only KARST build: a script that asks for another library fails)
set -euo pipefail
BENCH_HOME="${BENCH_HOME:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
cd "${BENCH_HOME}"
mkdir -p Results/00_provenance Results/rc Results/review Results/expansion Results/report Code/env/lib Data/software
link() {  # TARGET LINK
  if [[ -L "$2" ]]; then [[ "$(readlink "$2")" == "$1" ]] || { echo "link $2 points elsewhere" >&2; exit 1; }
  elif [[ -e "$2" ]]; then echo "$2 exists and is not a link" >&2; exit 1
  else ln -s "$1" "$2"; fi
}
for d in lib sim wp1_ledger wp2_realdata wp3_curtis wp4_robustness wp5_rate wp6_uncertainty wp7_report hpc; do
  link "../../Code/review/${d}" "Results/review/${d}"
done
# part E's code, run through the review round's submitter (Code/expansion/brc_expansion.sh);
# all of its outputs (design tables included) in Results/expansion
link "../../Code/expansion" "Results/review/expansion"
mkdir -p Results/review/env Results/review/.rc_view
for f in round_env.sh build_alfak_main.sh check_alfak_main.R; do link "../../../Code/review/env/${f}" "Results/review/env/${f}"; done
link "../../../Data/software" "Results/review/env/src"
link "../../../Code/env/lib" "Results/review/env/lib"
link "../../../Code/rc" "Results/review/.rc_view/Code"
link "../../../Data/rc" "Results/review/.rc_view/data"
link "../../rc" "Results/review/.rc_view/results_rc"
# Curtis pilot count tables (regenerated on the workstation; RED only)
mkdir -p Results/review/data/real
link "../../../../Data/real/curtis" "Results/review/data/real/curtis"
mkdir -p Code/rc/env/lib
link "../../../env/lib/karst_50e5889" "Code/rc/env/lib/karst_50e5889"
link "../../../env/lib/extra_r" "Code/rc/env/lib/extra_r"
echo "workspaces ready under ${BENCH_HOME}"
