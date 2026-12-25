#!/usr/bin/env bash
# R1 preflight only. Run from the main study, one command per release.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source hpc/env.sh
cd "$KN_DIR"
[[ "$KN_DIR" == "$KN_HPC_STUDY_DIR" && "${KN_DIR##*/}" == karst_next_20261205_1433_main ]]
kn_load_hpc
kn_verify_sif
export APPTAINERENV_R_LIBS="$KN_DIR/lib_d2_oracle"
if [[ "${1:-}" == _job ]]; then
  : "${SLURM_JOB_ID:?compute job only}"
  kn_rscript R/kn_d2d_preflight.R "${2:?}"
  exit
fi
mode=${1:?stage required}
shift
files=(R/kn_d2d_preflight.R R/kn_d2d_index.R R/kn_d2d_sources.R R/tests/test_kn_d2d_preflight.R
       R/kn_d2c_plugins.R R/kn_d2c_lib.R R/kn_d2b_plugins.R R/kn_d2b_fit.R R/kn_d2b_oracle.R
       R/kn_d2_plugins.R R/kn_d2_lib.R R/kn_d2_fit.R R/kn_d2_oracle.R R/kn_e2_lib.R R/kn_e2_fit.R
       R/kn_measures.R R/kn_run2_lib.R R/kn_run2_truth_lib.R R/kn_d4_score_lib.R R/kn_d4_table_lib.R R/kn_l1dec_lib.R)
for f in "${files[@]}"; do [[ -s "$f" ]]; done
bash scripts/kn_static_check.sh "${files[@]}" hpc/d2d_preflight.sh
kn_rscript R/kn_split_guard_check.R "${files[@]}"
base=results/run2/ol1d_20261214
mem=16G
array=""
case "$mode" in
  checks) exit 0 ;;
  plan) [[ ! -e "$base" && ! -L "$base" ]] ;;
  preflight)
    [[ -s "$base/plan_manifest.tsv" && ! -e "$base/manifest.tsv" ]]
    case "${1:?supply smoke or remaining}" in
      smoke) array=1,901,1918; shift ;;
      remaining) array=2-900,902-1917,1919-2160; shift ;;
      *) exit 2 ;;
    esac
    mem=32G ;;
  freeze) [[ -s "$base/plan_manifest.tsv" && ! -e "$base/manifest.tsv" ]]; mem=128G ;;
  *) exit 2 ;;
esac
[[ $# == 0 ]]
mkdir -p logs
add_hours="$HOME"/submit_hourly_add_hours.sh
args=(--parsable --qos=xxlarge --time=12:00:00 --mem="$mem" --cpus-per-task=1 --exclude="$KN_EXCLUDE"
      --job-name="d2d_$mode" --output="$KN_DIR/logs/d2d_${mode}_%A_%a.out" --error="$KN_DIR/logs/d2d_${mode}_%A_%a.err")
if [[ -n "$array" ]]; then
  [[ -f "$add_hours" ]]
  args+=(--array="$array")
fi
job=$(sbatch "${args[@]}" "$KN_DIR/hpc/d2d_preflight.sh" _job "$mode")
echo "D2d R1 $mode job $job array ${array:-none} memory $mem"
if [[ -n "$array" ]]; then
  monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "$add_hours" "$job" 3)
  echo "monitor $monitor for $job"
fi
