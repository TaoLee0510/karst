#!/usr/bin/env bash
# S5b: the completeness check and the final score, one job (1 CPU). New file of S5b-R. Submit from the study folder on the HPC, after drec, join, method and truth (fair and bias) have all completed:
#   sbatch --qos=xxlarge --time=04:00:00 --mem=16G --cpus-per-task=1 --job-name=s5b_score --exclude="${KN_EXCLUDE}" start/hpc/s5b_score.sh
# Step 1 (auditor's condition): every expected development file exists. Expected: for each development two-time-point row of design/tables/datasets.tsv, a method file (<id>.tsv or <id>.empty.tsv)
# and a meta file (meta_<id>.tsv); for each such row of design/tables/datasets_bias.tsv a method file and a meta file, except the rows listed in a skipped_*.tsv of method_bias (data sets with no
# counts: level miss with status no_candidate, which have no truth either). Counts are written to ${KN_OUT}/start/completeness.tsv. A missing file stops the job before the score.
# Step 2: kn_start_s5.R score with the bias options, development split, out ${KN_OUT}/start/score.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
cd "${SLURM_SUBMIT_DIR}"
source hpc/env.sh || exit 1
kn_load_hpc; kn_verify_sif
O="${KN_OUT}/start"
chk() {  # TABLE TASKCOL METHODDIR TRUTHDIR LABEL
  awk -F'\t' -v col="$2" 'NR == 1 { for (i = 1; i <= NF; i++) h[$i] = i; ci = (col == "bias_task") ? h["bias_dataset_id"] : h["dataset_id"]; cs = h["split"]; cn = h["n_tp"]; next }
       $cs == "development" && $cn == 2 { print $ci }' "$1" | sort > "${O}/expected_$5.txt"
  ls "$3" | awk '/^skipped_/ { next } /\.empty\.tsv$/ { sub(/\.empty\.tsv$/, ""); print; next } /\.tsv$/ { sub(/\.tsv$/, ""); print }' | sort > "${O}/have_method_$5.txt"
  ls "$4" | awk '/^meta_.*\.tsv$/ { sub(/^meta_/, ""); sub(/\.tsv$/, ""); print }' | sort > "${O}/have_meta_$5.txt"
  : > "${O}/skipped_$5.txt"
  for f in "$3"/skipped_*.tsv; do [[ -e "$f" ]] && tail -n +2 "$f" | cut -f1 >> "${O}/skipped_$5.txt"; done
  sort -u "${O}/skipped_$5.txt" -o "${O}/skipped_$5.txt"
  local ne nm nt ns miss_m miss_t
  ne=$(wc -l < "${O}/expected_$5.txt"); nm=$(wc -l < "${O}/have_method_$5.txt"); nt=$(wc -l < "${O}/have_meta_$5.txt"); ns=$(wc -l < "${O}/skipped_$5.txt")
  miss_m=$(comm -23 "${O}/expected_$5.txt" <(sort -u "${O}/have_method_$5.txt" "${O}/skipped_$5.txt") | wc -l)
  miss_t=$(comm -23 "${O}/have_method_$5.txt" "${O}/have_meta_$5.txt" | wc -l)
  printf '%s\t%d\t%d\t%d\t%d\t%d\t%d\n' "$5" "${ne}" "${nm}" "${ns}" "${nt}" "${miss_m}" "${miss_t}" >> "${O}/completeness.tsv"
  [[ ${miss_m} -eq 0 && ${miss_t} -eq 0 ]]
}
printf 'set\texpected\tmethod_files\tskipped\tmeta_files\texpected_without_method_or_skip\tmethod_without_meta\n' > "${O}/completeness.tsv"
ok=0
chk design/tables/datasets.tsv dataset_task "${O}/method" "${O}/truth" fair || ok=1
chk design/tables/datasets_bias.tsv bias_task "${O}/method_bias" "${O}/truth_bias" bias || ok=1
cat "${O}/completeness.tsv"
[[ ${ok} -eq 0 ]] || { echo "refused: expected files are missing (see completeness.tsv and the lists in ${O})" >&2; exit 1; }
[[ -s "${O}/drec.tsv" ]] || { echo "refused: drec.tsv missing" >&2; exit 1; }
kn_rscript start/kn_start_s5.R score --datasets design/tables/datasets.tsv --method-dir "${O}/method" --truth-dir "${O}/truth" --drec "${O}/drec.tsv" --out "${O}/score" --split development \
  --bias-table design/tables/datasets_bias.tsv --bias-method-dir "${O}/method_bias" --bias-truth-dir "${O}/truth_bias"
echo "score finished $(date --iso-8601=seconds)"
