#!/usr/bin/env bash
#SBATCH --job-name=kn_d2d_R1_synth
#SBATCH --output=logs/d2d_R1_synth_%j.out
#SBATCH --error=logs/d2d_R1_synth_%j.err
if [[ "$(uname -s)" == Linux ]]; then source /etc/profile > /dev/null 2>&1 || true; fi
set -euo pipefail
[[ $# -eq 2 && "$1" =~ ^[0-9a-f]{64}$ && "$2" =~ ^[0-9a-f]{64}$ ]]
pin="$1"; library_pin="$2"
if [[ "$(uname -s)" == Darwin ]]; then
  cd "$(dirname "$0")/.."
  kd=(shasum -a 256)
  [[ "$library_pin" == dae5498b36cca6f8434ed6a222b76d20a597ea4159043c5834d35c83d514b37e ]]
  export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1
  run_R() { Rscript --vanilla "$@"; }
else
  : "${SLURM_JOB_ID:?submit via sbatch}" "${SLURM_SUBMIT_DIR:?submit from main study}"
  cd "$SLURM_SUBMIT_DIR"
  [[ "$(pwd -P)" == /share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_main ]]
  origin=""
  for attempt in 1 2 3 4 5; do
    origin="$(scontrol show job -o "$SLURM_JOB_ID" | tr ' ' '\n' | sed -n 's/^Command=//p')" || true
    [[ -f "$origin" ]] && break
    sleep 2
  done
  [[ "$origin" == "$(pwd -P)/hpc/d2d_validate_R1.sh" ]]
  source hpc/env.sh
  kn_load_hpc; kn_verify_sif
  kd=(sha256sum)
  run_R() { kn_rscript "$@"; }
fi
new=build/d2d/validation/r1/test_release.sha256
old=build/d2d/validation/release.sha256
printf '%s  %s\n' "$pin" "$new" fe304a3cebd1823d0dbd288577c32143a0970c8897705f579d3df2b44785ed8a "$old" | "${kd[@]}" -c -
for file in "$new" "$old" build/d2d/validation/inherited.sha256 build/d2d/validation/r1/model_inputs.sha256; do
  "${kd[@]}" -c "$file"
done
checks=("$new")
while read -r sum path; do checks+=("$path"); done < "$new"
while read -r sum path; do checks+=("$path"); done < build/d2d/validation/r1/model_inputs.sha256
bash scripts/kn_static_check.sh "${checks[@]}"
run_R R/kn_split_guard_check.R "${checks[@]}"
mkdir -p log/OL1d_20261214
out="$(mktemp -d log/OL1d_20261214/r1_validation_run.XXXXXXXX)"
echo "R1 evidence: $out"
status=0
finish() {
  local msg="$1" code="$2"
  printf 'result\t%s\nexit\t%s\nprior_job\t25443705 FAILED_1:0\nprospective_release\tHELD\n' "$msg" "$code" > "$out/status.tsv"
  find "$out" -type f ! -name evidence.sha256 | LC_ALL=C sort | while IFS= read -r path; do "${kd[@]}" "$path"; done > "$out/evidence.sha256"
  "${kd[@]}" -c "$out/evidence.sha256" >/dev/null
  echo "R1 $msg, evidence $out"
  exit "$code"
}
for task in historical controls oracle off old_active new_active scalar c2 warning fit; do
  script="$task"
  case "$task" in oracle|off) script=identity ;; old_active|new_active) script=active ;; warning) script=fit ;; esac
  rc=0
  run_R "R/tests/ol1d_validation_R1/$script.R" "$task" "$out" "$library_pin" > "$out/$task.log" 2>&1 || rc=$?
  printf '%s\t%s\n' "$task" "$rc" >> "$out/phases.tsv"
  if [[ "$rc" == 42 ]]; then
    # Only a fully recorded numerical gate can return 42. Run other independent
    # synthetic phases, preserve the HOLD, and ultimately return 42.
    status=42
  elif [[ "$rc" != 0 ]]; then
    tail -15 "$out/$task.log"
    finish "HOLD_FATAL_$task" "$rc"
  fi
  case "$task" in
    off) cmp "$out/oracle_identity.tsv" "$out/off_identity.tsv" || finish HOLD_OFF_IDENTITY 1 ;;
    new_active) cmp "$out/old_active_identity.tsv" "$out/new_active_identity.tsv" || finish HOLD_ACTIVE_IDENTITY 1 ;;
  esac
done
if [[ "$status" == 42 ]]; then finish HOLD_NUMERICAL_REVIEW 42; fi
finish SYNTHETIC_CHECKS_PASS 0
