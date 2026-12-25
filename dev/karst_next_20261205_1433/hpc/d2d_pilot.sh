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
  kn_rscript R/kn_d2d_pilot.R "$@"
  exit
fi
mode=${1:?stage required}
release=${2:?reviewed release SHA required}
shift 2
files=(R/kn_d2d_pilot_lib.R R/kn_d2d_pilot.R R/tests/test_kn_d2d_pilot.R hpc/d2d_pilot.sh)
[[ "$release" =~ ^[0-9a-f]{64}$ && "$(sha256sum "${files[@]}" | sha256sum | cut -d' ' -f1)" == "$release" ]]
files+=(R/kn_d2d_identity_lib.R R/tests/ol1d_validation/toy.R R/kn_d2d_index.R R/kn_d2d_sources.R R/tests/test_kn_d2d_preflight.R R/kn_d2c_lib.R
       R/kn_d2b_oracle.R R/kn_d2_lib.R R/kn_d2_oracle.R R/kn_d2_fit.R R/kn_e2_lib.R R/kn_e2_fit.R
       R/kn_measures.R R/kn_run2_lib.R R/kn_run2_truth_lib.R R/kn_l1dec_lib.R)
for f in "${files[@]}"; do [[ -s "$f" ]]; done
bash scripts/kn_static_check.sh "${files[@]}"
kn_rscript R/kn_split_guard_check.R "${files[@]}"
if [[ "$mode" == checks ]]; then [[ $# == 0 ]]; exit; fi
base=results/run2/ol1d_20261214
dir="$base/pilot_initial"
identity=${1:?reviewed R2a gate SHA required}
shift
[[ "$identity" == 6e7a06cce2fa771ec235783f8a3672d7467db5d4704fd2109c5c1899c06e5ae9 && -s "$base/identity/identity.pass" && ! -e "$dir/health.complete" ]]
job_args=("$mode" "$release" "$identity")
mem=16G
array=""
if [[ "$mode" == plan ]]; then
  [[ ! -e "$dir" && ! -L "$dir" ]]
else
  plan=${1:?reviewed pilot plan SHA required}
  shift
  [[ "$plan" =~ ^[0-9a-f]{64}$ && -s "$dir/plan.rds" ]]
  job_args+=("$plan")
  case "$mode" in
    smoke|smoke_health) [[ ! -e "$dir/smoke.complete" ]] ;;
    remaining|health)
      mark=${1:?reviewed smoke completion SHA required}
      shift
      [[ "$mark" =~ ^[0-9a-f]{64}$ && -s "$dir/smoke.complete" ]]
      job_args+=("$mark") ;;
    *) exit 2 ;;
  esac
  if [[ "$mode" == smoke || "$mode" == remaining ]]; then
    mem=32G
    if [[ "$mode" == smoke ]]; then array=1-6; else array=7-372; fi
    if [[ $# != 0 ]]; then
      [[ $# == 3 && "$1" == oom && "$2" =~ ^[1-9][0-9]*$ && "$3" =~ ^[1-9][0-9]{0,2}$ ]]
      array=$3
      if [[ "$mode" == smoke ]]; then [[ "$array" -le 6 ]]; else [[ "$array" -ge 7 && "$array" -le 372 ]]; fi
      row=$(sacct -nXP -j "${2}_$array" -o JobID,JobName%32,State,ReqMem)
      [[ "$row" == "${2}_$array|d2d_p_$mode|OUT_OF_MEMORY|"* && "$row" != *$'\n'* ]]
      case "${row##*|}" in
        32G|32768M) mem=128G ;;
        128G|131072M) mem=256G ;;
        256G|262144M) mem=512G ;;
        512G|524288M) mem=1000G ;;
        *) exit 2 ;;
      esac
      shift 3
    fi
    job_args+=("$mem")
  fi
fi
[[ $# == 0 ]]
mkdir -p logs
add_hours="$HOME"/submit_hourly_add_hours.sh
opts=(--parsable --qos=xxlarge --time=12:00:00 --mem="$mem" --cpus-per-task=1 --exclude="$KN_EXCLUDE"
      --job-name="d2d_p_$mode" --output="$KN_DIR/logs/d2d_p_${mode}_%A_%a.out" --error="$KN_DIR/logs/d2d_p_${mode}_%A_%a.err")
if [[ -n "$array" ]]; then
  [[ -f "$add_hours" ]]
  opts+=(--array="$array")
fi
job=$(sbatch "${opts[@]}" "$KN_DIR/hpc/d2d_pilot.sh" _job "${job_args[@]}")
echo "D2d R2b $mode job $job array ${array:-none} memory $mem"
if [[ -n "$array" ]]; then
  monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "$add_hours" "$job" 3)
  echo "monitor $monitor for $job"
fi
