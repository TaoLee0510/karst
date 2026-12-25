#!/usr/bin/env bash
# s5a_run_method.sh -- runs start/kn_start_s5.R method on the adapted S5a data sets, one R process at a time.
#
# Why blocks: kn_start_s5.R method stops with an error on a data set with no karyotype in U
# (`z$beta_range <- ...` on the 0-row table of ks_backproject(); log/S5a.md section 3). The runner is frozen (never edited),
# so this wrapper runs it on the blocks of rows between those data sets and writes their `.empty.tsv` files itself, in the
# runner's own format (dataset_id, note = "no karyotype in U"). The empty data sets are found from the counts (adapt_checks.tsv,
# n_U = 0), which is what ks_backproject() tests (y0 = 0 and y1 >= 1).
#
#   bash start/s5a/s5a_run_method.sh            (from the study folder)
set -euo pipefail
cd "$(dirname "$0")/../.."
AD=results/s5a/adapted; OUT=results/s5a/method
mkdir -p "$OUT"
# task numbers of the empty data sets
EMPTY=$(awk -F'\t' 'NR==FNR{ if(FNR>1 && $5==0) e[$1]=1; next} FNR>1 && ($2 in e){print $1}' "$AD/adapt_checks.tsv" "$AD/datasets.tsv" | sort -n)
N=$(awk 'END{print NR-1}' "$AD/datasets.tsv")
start=1
for e in $EMPTY $((N + 1)); do
  if [ "$start" -le $((e - 1)) ]; then
    echo "block ${start}-$((e - 1))"
    Rscript start/kn_start_s5.R method --datasets "$AD/datasets.tsv" --data-root "$AD/data" --drec "$AD/drec.tsv" --out "$OUT" --rows "${start}-$((e - 1))"
  fi
  start=$((e + 1))
done
for e in $EMPTY; do
  id=$(awk -F'\t' -v t="$e" 'NR>1 && $1==t {print $2}' "$AD/datasets.tsv")
  printf 'dataset_id\tnote\n%s\tno karyotype in U\n' "$id" > "$OUT/${id}.empty.tsv"
  echo "empty: $e $id"
done
echo "method blocks done"
