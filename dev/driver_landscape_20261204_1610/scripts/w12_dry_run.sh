#!/usr/bin/env bash
# W1.2 part B4: local dry run of the task runner, one process at a time.
#   bash scripts/w12_dry_run.sh
# For each fit type, 3 tasks chosen as G0 says (not at random): the two data sets with the most
# observed karyotypes (rows 1 and 2 of the task table: the L12 controls for the fits that run on
# controls) and the data set with the longest interval. Each task is run twice: the second run must
# exit 0 and leave the result file untouched. Time and peak memory from /usr/bin/time -l (the peak
# is of the whole Rscript process, in bytes on macOS). Output in results/step1/dryrun/ (the fits
# there; the real fits folder results/step1/fits is not touched).
cd "$(dirname "$0")/.." || exit 1
study="$(pwd)"
out="${study}/results/step1/dryrun"
mkdir -p "${out}/logs"
export DL_OUT="${out}"
runs="${out}/runs.tsv"
[ -f "${runs}" ] || printf 'fit_type\trow\tdataset_id\tobserved\tinterval\trun\twall_s\tpeak_mb\texit\tresult_sha256_before\tresult_sha256_after\n' > "${runs}"
sha() { [ -f "$1" ] && shasum -a 256 "$1" | cut -d' ' -f1 || echo none; }
for ft in karst_default karst_known alfak; do
  table="results/step1/tasks_${ft}.tsv"
  # rows 1 and 2, and the row with the longest interval (ties: the larger data set, i.e. the lower row)
  longest=$(awk -F'\t' 'NR==1{for(i=1;i<=NF;i++)c[$i]=i; next} {if($c["interval"]>m){m=$c["interval"];r=$c["row"]}} END{print r}' "${table}")
  for row in 1 2 "${longest}"; do
    id=$(awk -F'\t' -v r="${row}" 'NR==1{for(i=1;i<=NF;i++)c[$i]=i; next} $c["row"]==r{print $c["dataset_id"]}' "${table}")
    obs=$(awk -F'\t' -v r="${row}" 'NR==1{for(i=1;i<=NF;i++)c[$i]=i; next} $c["row"]==r{print $c["observed"]}' "${table}")
    iv=$(awk -F'\t' -v r="${row}" 'NR==1{for(i=1;i<=NF;i++)c[$i]=i; next} $c["row"]==r{print $c["interval"]}' "${table}")
    result="${out}/results/step1/fits/${ft}/${id}.rds"
    # a task already done in an earlier call of this script is not run again (its first run is on record)
    for run in 1 2; do
      if [ "${run}" = 1 ] && grep -q "^${ft}	${row}	${id}	.*	1	" "${runs}"; then continue; fi
      log="${out}/logs/${ft}__${id}__run${run}.log"
      before=$(sha "${result}")
      s=$(date +%s)
      /usr/bin/time -l perl -e 'alarm 3000; exec @ARGV' Rscript scripts/run_task.R "${row}" "${table}" > "${log}" 2>&1
      rc=$?
      e=$(date +%s)
      kb=$(grep "maximum resident set size" "${log}" | awk '{print $1}')
      after=$(sha "${result}")
      printf '%s\t%s\t%s\t%s\t%s\t%s\t%d\t%.0f\t%d\t%s\t%s\n' "${ft}" "${row}" "${id}" "${obs}" "${iv}" "${run}" $((e-s)) \
        "$(echo "${kb:-0}/1048576" | bc -l)" "${rc}" "${before}" "${after}" >> "${runs}"
    done
  done
done
