#!/usr/bin/env bash
# S5b: block table for an array: whole populations, development split, two-time-point rows only, P populations per block.
#   bash start/hpc/s5b_blocks.sh TABLE TASKCOL P OUT.tsv      (TASKCOL: dataset_task | bias_task)
# OUT.tsv columns: idx, A, B (first and last row number of the block in TASKCOL), n_rows, n_pops. Reads only the design table (no result file).
set -euo pipefail
tab="$1"; col="$2"; P="$3"; out="$4"
awk -F'\t' -v col="${col}" -v P="${P}" 'BEGIN { OFS = "\t" }
  NR == 1 { for (i = 1; i <= NF; i++) h[$i] = i; ct = h[col]; cs = h["split"]; cn = h["n_tp"]; cp = h["population_task"]; next }
  $cs == "development" && $cn == 2 {
    if ($cp != lastp) { npop++; lastp = $cp }
    k = int((npop - 1) / P) + 1
    if (!(k in a) || $ct < a[k]) a[k] = $ct
    if (!(k in b) || $ct > b[k]) b[k] = $ct
    nr[k]++
    if (!(($cp) in seen)) { seen[$cp] = 1; np[k]++ }
  }
  END { print "idx", "A", "B", "n_rows", "n_pops"; for (k = 1; k in a; k++) print k, a[k], b[k], nr[k], np[k] }' "${tab}" > "${out}"
