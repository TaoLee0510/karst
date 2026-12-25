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
  kn_rscript R/kn_n1_run.R "$@"
  exit
fi
mode=${1:?stage required}
release=${2:?reviewed release SHA required}
shift 2
files=(R/kn_n1_solver.R R/kn_n1_run.R hpc/n1.sh)
[[ "$release" =~ ^[0-9a-f]{64}$ && "$(sha256sum "${files[@]}" | sha256sum | cut -d' ' -f1)" == "$release" ]]
files+=(R/kn_d2d_warn_engine.R R/kn_d2d_warn_math.R R/kn_d2d_identity_lib.R R/kn_d2d_pilot_lib.R R/kn_d2d_index.R R/kn_d2d_sources.R R/kn_d2_lib.R
        R/kn_measures.R R/kn_run2_lib.R R/kn_d2d_modes_fresh.R)
for f in "${files[@]}"; do [[ -s "$f" ]]; done
bash scripts/kn_static_check.sh "${files[@]}"
kn_rscript R/kn_split_guard_check.R "${files[@]}"
if [[ "$mode" == checks ]]; then [[ $# == 0 ]]; exit; fi
base=results/run2/ol1d_20261214
dir="$base/n1_r1"
[[ -s "$base/pilot_initial/health.complete" && ! -e "$dir/all.complete" ]]
job_args=("$mode" "$release")
mem=16G
array=""
if [[ "$mode" == plan ]]; then
  [[ ! -e "$dir" && ! -L "$dir" ]]
else
  plan=${1:?reviewed N1 plan SHA required}
  shift
  [[ "$plan" =~ ^[0-9a-f]{64}$ && -s "$dir/plan.complete" && "$(sha256sum "$dir/plan.complete" | cut -d' ' -f1)" == "$plan" ]]
  job_args+=("$plan")
  case "$mode" in
    smoke) array=1; lo=1; hi=1 ;;
    anchor|review|remaining|collect)
      smoke=${1:?smoke receipt SHA required}
      shift
      [[ "$smoke" =~ ^[0-9a-f]{64}$ ]]
      job_args+=("$smoke")
      if [[ "$mode" == anchor ]]; then array=2-14; lo=2; hi=14; fi
      if [[ "$mode" == remaining || "$mode" == collect ]]; then
        gate=${1:?anchor receipt SHA required}
        shift
        [[ "$gate" =~ ^[0-9a-f]{64}$ && -s "$dir/anchor.complete" && "$(sha256sum "$dir/anchor.complete" | cut -d' ' -f1)" == "$gate" ]]
        job_args+=("$gate")
        if [[ "$mode" == remaining ]]; then array=15-372; lo=15; hi=372; fi
      fi ;;
    *) exit 2 ;;
  esac
  if [[ -n "$array" ]]; then
    mem=32G
    if [[ $# != 0 ]]; then
      [[ $# == 3 && "$1" == oom && "$2" =~ ^[1-9][0-9]*$ && "$3" =~ ^[1-9][0-9]{0,2}$ ]]
      array=$3
      [[ "$array" -ge "$lo" && "$array" -le "$hi" ]]
      row=$(sacct -nXP -j "${2}_$array" -o JobID,JobName%32,State,ReqMem)
      [[ "$row" == "${2}_$array|n1_$mode|OUT_OF_MEMORY|"* && "$row" != *$'\n'* ]]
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
      --job-name="n1_$mode" --output="$KN_DIR/logs/n1_${mode}_%A_%a.out" --error="$KN_DIR/logs/n1_${mode}_%A_%a.err")
if [[ -n "$array" ]]; then
  [[ -f "$add_hours" ]]
  opts+=(--array="$array")
fi
job=$(sbatch "${opts[@]}" "$KN_DIR/hpc/n1.sh" _job "${job_args[@]}")
echo "N1 $mode job $job array ${array:-none} memory $mem"
if [[ -n "$array" ]]; then
  monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "$add_hours" "$job" 3)
  echo "monitor $monitor for $job"
fi
