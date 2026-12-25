#!/usr/bin/env bash
# O-L1c. One explicit release at a time. Estimates and sacct reconciliation
# belong in the runner log outside this script. Always launch from STUDY.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source hpc/env.sh
cd "$KN_DIR"
kn_load_hpc
kn_verify_sif
base=results/run2/ol1c_20261214
lib="$KN_DIR/lib_d2_oracle"
export APPTAINERENV_R_LIBS="$lib"
if [[ "$1" == _job ]]; then
  : "${SLURM_JOB_ID:?compute job only}"
  kn_rscript R/kn_d2c.R "${2:?}"
  exit
fi
mode=${1:?stage required}
shift
files=(R/kn_d2c.R R/kn_d2c_lib.R R/kn_d2c_plugins.R R/tests/test_kn_d2c.R
       R/kn_d2b_plugins.R R/kn_d2b_fit.R R/kn_d2b_oracle.R R/kn_d2_plugins.R R/kn_d2_lib.R
       R/kn_d2_fit.R R/kn_d2_oracle.R R/kn_e2_lib.R R/kn_e2_fit.R R/kn_measures.R
       R/kn_run2_lib.R R/kn_run2_code_hash.R R/kn_run2_truth_lib.R R/kn_run2_task.R R/kn_d4_score_lib.R
       R/kn_d4b_score_lib.R R/kn_l1dec_lib.R)
for f in "${files[@]}"; do [[ -s "$f" ]]; done
bash scripts/kn_static_check.sh "${files[@]}" hpc/d2c.sh hpc/run2_submit.sh hpc/run2_array_task.sh
kn_rscript R/kn_split_guard_check.R "${files[@]}"
if [[ "$mode" == checks ]]; then exit 0; fi

need_pass() {
  local f="$base/$1.pass"
  [[ -s "$f" && "$(head -1 "$f")" == PASS && "$(sed -n '2p' "$f")" == "$(sha256sum "$base/manifest.tsv" | cut -d' ' -f1)" ]]
}
if [[ "$mode" == pilot || "$mode" == remaining ]]; then
  need_pass identity
  export APPTAINERENV_KN_RUN2_KIND=fit APPTAINERENV_KN_RUN2_METHOD=karst
  hash_output=$(kn_rscript R/kn_run2_code_hash.R fit karst R/kn_d2c_plugins.R)
  current=$(printf '%s\n' "$hash_output" | sed -n '1p')
  [[ "$current" =~ ^[0-9a-f]{64}$ && "$current" == "$(sed -n '3p' "$base/identity.pass")" ]] ||
    { echo "D2c fit code differs from the identity release" >&2; exit 1; }
  echo "Identity fit hash verified $current"
  args=(fit "$base/tasks.tsv" --plugins R/kn_d2c_plugins.R --lib "$lib" --manifest "$base/manifest.tsv")
  if [[ "$mode" == pilot ]]; then
    args+=(--pilot --method karst --max-tasks 24)
  else
    need_pass pilot
    rate=${1:?rate required}
    shift
    case "$rate" in r1|lit1|lit2|lit3) ;; *) exit 2 ;; esac
    args+=(--report "$base/$rate.env")
  fi
  if [[ "${1:-}" == --oom ]]; then
    index=${2:?one OOM task required}
    tier=${3:?next tier required}
    shift 3
    [[ "$index" =~ ^[1-9][0-9]{0,2}$ ]]
    if [[ "$mode" == pilot ]]; then (( index <= 24 )); else (( index >= 25 && index <= 544 )); fi
    case "$tier" in 128G|256G|512G|1000G) ;; *) exit 2 ;; esac
    args+=(--array "$index" --mem "$tier")
    if [[ "$tier" == 1000G ]]; then args+=(--final); fi
  elif [[ "$mode" == pilot ]]; then
    args+=(--mem 16G --array 1-24)
  fi
  if [[ $# -gt 0 ]]; then [[ $# == 1 && "$1" == --dry-run ]]; args+=(--dry-run); fi
  export KN_RETRY_WINDOW=0
  exec bash hpc/run2_submit.sh "${args[@]}"
fi
array=""
mem=8G
case "$mode" in
  plan) [[ ! -e "$base" ]] ;;
  preflight) array=1-900; mem=16G; [[ -s "$base/plan_manifest.tsv" ]] ;;
  freeze) [[ ! -e "$base/manifest.tsv" ]] ;;
  identity) array=1-128; mem=16G; [[ -s "$base/manifest.tsv" ]] ;;
  compare) [[ ! -e "$base/identity.pass" ]] ;;
  pilot_check) need_pass identity; mem=16G ;;
  production_check) need_pass pilot; mem=16G ;;
  score) need_pass production; array=1-900; mem=16G ;;
  collect) need_pass production; mem=128G ;;
  *) exit 2 ;;
esac
if [[ "$mode" == preflight || "$mode" == score ]]; then
  case "${1:?specify 1 or 2-900}" in
    1|2-900) array="$1"; shift ;;
    *) exit 2 ;;
  esac
fi
[[ $# == 0 ]]
mkdir -p logs
add_hours="$HOME"/submit_hourly_add_hours.sh
args=(--parsable --qos=xxlarge --time=12:00:00 --mem="$mem" --cpus-per-task=1 --exclude="$KN_EXCLUDE"
      --job-name="d2c_$mode" --output="$KN_DIR/logs/d2c_${mode}_%A_%a.out" --error="$KN_DIR/logs/d2c_${mode}_%A_%a.err")
if [[ -n "$array" ]]; then
  [[ -f "$add_hours" ]]
  args+=(--array="$array")
fi
job=$(sbatch "${args[@]}" "$KN_DIR/hpc/d2c.sh" _job "$mode")
echo "D2c stage $mode job $job array ${array:-none} memory $mem"
if [[ -n "$array" ]]; then
  monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "$add_hours" "$job" 3)
  echo "monitor $monitor for $job"
fi
