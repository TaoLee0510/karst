#!/usr/bin/env bash
# RED main study only. One explicit command per stage and per approved OOM retry.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source hpc/env.sh
cd "$KN_DIR"
[[ "$KN_DIR" == "$KN_HPC_STUDY_DIR" && "${KN_DIR##*/}" == karst_next_20261205_1433_main ]]
kn_load_hpc
kn_verify_sif
if [[ "${1:-}" == _job ]]; then
  : "${SLURM_JOB_ID:?compute job only}"
  shift
  kn_rscript R/kn_d2d_identity.R "$@"
  exit
fi
mode=${1:?stage required}
release=${2:?reviewed release SHA required}
shift 2
files=(R/kn_d2d_identity_lib.R R/kn_d2d_identity.R R/tests/test_kn_d2d_identity.R hpc/d2d_identity.sh)
[[ "$release" =~ ^[0-9a-f]{64}$ && "$(sha256sum "${files[@]}" | sha256sum | cut -d' ' -f1)" == "$release" ]]
files+=(R/kn_d2d_index.R R/kn_d2d_sources.R R/tests/test_kn_d2d_preflight.R R/kn_d2c_lib.R
       R/kn_d2b_oracle.R R/kn_d2_lib.R R/kn_d2_oracle.R R/kn_d2_fit.R R/kn_e2_lib.R R/kn_e2_fit.R
       R/kn_measures.R R/kn_run2_lib.R R/kn_run2_truth_lib.R R/kn_l1dec_lib.R)
for f in "${files[@]}"; do [[ -s "$f" ]]; done
bash scripts/kn_static_check.sh "${files[@]}"
kn_rscript R/kn_split_guard_check.R "${files[@]}"
if [[ "$mode" == checks ]]; then [[ $# == 0 ]]; exit; fi
base=results/run2/ol1d_20261214
dir="$base/identity"
[[ -d "$dir" && ! -L "$dir" && ! -e "$dir/identity.pass" ]]
freeze=${1:?reviewed R1 manifest SHA required}
shift
[[ "$freeze" =~ ^[0-9a-f]{64}$ ]]
[[ -s "$base/manifest.tsv" ]]
job_args=("$mode" "$release" "$freeze")
mem=16G
array=""
if [[ "$mode" == plan ]]; then
  [[ ! -e "$dir/identity_plan.rds" ]]
else
  plan=${1:?reviewed identity plan SHA required}
  shift
  [[ "$plan" =~ ^[0-9a-f]{64}$ ]]
  [[ -s "$dir/identity_plan.rds" ]]
  job_args+=("$plan")
  if [[ "$mode" == run ]]; then
    mem=32G
    case "${1:?supply smoke, remaining or oom}" in
      smoke) array=1,21,22,38,58,78,79,95 ;;
      remaining) array=2-20,23-37,39-57,59-77,80-94,96-114 ;;
      oom)
        shift
        [[ $# == 2 && "$1" =~ ^[1-9][0-9]*$ && "$2" =~ ^[1-9][0-9]{0,2}$ && "$2" -le 114 ]]
        array=$2
        row=$(sacct -nXP -j "${1}_$array" -o JobID,JobName%32,State,ReqMem)
        [[ "$row" == "${1}_$array|d2d_id_run|OUT_OF_MEMORY|"* && "$row" != *$'\n'* ]]
        case "${row##*|}" in
          32G|32768M) mem=128G ;;
          128G|131072M) mem=256G ;;
          256G|262144M) mem=512G ;;
          512G|524288M) mem=1000G ;;
          *) exit 2 ;;
        esac
        shift ;;
      *) exit 2 ;;
    esac
    shift
    job_args+=("$mem")
  else
    [[ "$mode" == compare ]]
  fi
fi
[[ $# == 0 ]]
mkdir -p logs
add_hours="$HOME"/submit_hourly_add_hours.sh
opts=(--parsable --qos=xxlarge --time=12:00:00 --mem="$mem" --cpus-per-task=1 --exclude="$KN_EXCLUDE"
      --job-name="d2d_id_$mode" --output="$KN_DIR/logs/d2d_id_${mode}_%A_%a.out" --error="$KN_DIR/logs/d2d_id_${mode}_%A_%a.err")
if [[ -n "$array" ]]; then
  [[ -f "$add_hours" ]]
  opts+=(--array="$array")
fi
job=$(sbatch "${opts[@]}" "$KN_DIR/hpc/d2d_identity.sh" _job "${job_args[@]}")
echo "D2d R2a $mode job $job array ${array:-none} memory $mem"
if [[ -n "$array" ]]; then
  monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "$add_hours" "$job" 3)
  echo "monitor $monitor for $job"
fi
