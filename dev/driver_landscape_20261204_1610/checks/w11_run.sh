#!/bin/bash
# W1.1 gates I1, I2 and I3: every fit and every objective evaluation in its own
# R process, one at a time (one thread), cheapest data sets first.
#
#   bash checks/w11_run.sh
#
# Per data set: base_unset (lib_base: study wrapper, then the benchmark's own
# wrapper), known_unset (lib_known, option unset) and, for a driver data set,
# known_set (lib_known, option set) and the objective of both builds at the
# same points. Logs in checks/out/w11/logs, one line per process in
# checks/out/w11/runs.tsv. The comparisons are made afterwards by
# checks/w11_compare.R.
cd "$(dirname "$0")/.." || exit 1
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1 VECLIB_MAXIMUM_THREADS=1
out=checks/out/w11
mkdir -p "$out/logs"
runs="$out/runs.tsv"
printf 'step\tdataset_id\twall_s\tpeak_mb\texit\tstarted\n' > "$runs"

run() {  # run <step> <dataset_id> <script> <args...>
  local step=$1 id=$2 script=$3
  shift 3
  local log="$out/logs/${step}__${id}.log"
  local started s e rc kb
  started=$(date '+%Y-%m-%d %H:%M:%S')
  s=$(date +%s)
  /usr/bin/time -l perl -e 'alarm 5400; exec @ARGV' Rscript --vanilla "$script" "$@" > "$log" 2>&1
  rc=$?
  e=$(date +%s)
  kb=$(grep "maximum resident set size" "$log" | awk '{print $1}')
  printf '%s\t%s\t%d\t%.0f\t%d\t%s\n' "$step" "$id" $((e-s)) "$(echo "${kb:-0}/1048576" | bc -l)" $rc "$started" >> "$runs"
}

drivers="drv_L01_a_A3_T50_main drv_L10_b_A3_T50_main drv_L07_a_A3_T15_main drv_L01_b_A3_T50_main drv_L10_a_A3_T50_main"
for id in drv_L10_b_A0_d12_d23_main drv_L01_a_A0_d1440_d1451_main drv_L01_a_A3_T50_main drv_L10_b_A3_T50_main \
          drv_L01_b_A0_d19_d33_main drv_L07_a_A0_d1440_d1441_main drv_L07_a_A3_T15_main drv_L01_b_A3_T50_main \
          drv_L10_a_A0_d1440_d1445_main drv_L10_a_A3_T50_main; do
  run base_unset "$id" checks/w11_fit.R base_unset "$id"
  run known_unset "$id" checks/w11_fit.R known_unset "$id"
  case " $drivers " in *" $id "*)
    run known_set "$id" checks/w11_fit.R known_set "$id"
    run objective_base "$id" checks/w11_objective.R lib_base "$id"
    run objective_known "$id" checks/w11_objective.R lib_known "$id"
  ;; esac
done
echo "done $(date '+%Y-%m-%d %H:%M:%S')" >> "$out/logs/_finished.txt"
