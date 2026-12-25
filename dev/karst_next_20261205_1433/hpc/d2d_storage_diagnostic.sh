#!/usr/bin/env bash
#SBATCH --job-name=kn_d2d_storage
#SBATCH --output=logs/d2d_storage_%j.out
#SBATCH --error=logs/d2d_storage_%j.err
# Single-core collection only, using the previously approved model and fixtures.
if [[ "$(uname -s)" == Linux ]]; then source /etc/profile > /dev/null 2>&1 || true; fi
set -euo pipefail
[[ $# -eq 1 && "$1" =~ ^[0-9a-f]{64}$ ]]
pin="$1"
if [[ "$(uname -s)" == Darwin ]]; then
  cd "$(dirname "$0")/.."
  kd=(shasum -a 256)
  export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1
  diag_r() { Rscript --vanilla "$@"; }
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
  [[ "$origin" == "$(pwd -P)/hpc/d2d_storage_diagnostic.sh" ]]
  source hpc/env.sh
  kn_load_hpc
  kn_verify_sif
  kd=(sha256sum)
  diag_r() { kn_rscript "$@"; }
fi
manifest=build/d2d/validation/storage_diagnostic.sha256
prior=build/d2d/validation/release.sha256
printf '%s  %s\n' "$pin" "$manifest" | "${kd[@]}" -c -
printf '%s  %s\n' fe304a3cebd1823d0dbd288577c32143a0970c8897705f579d3df2b44785ed8a "$prior" | "${kd[@]}" -c -
"${kd[@]}" -c "$manifest"
"${kd[@]}" -c "$prior"
"${kd[@]}" -c build/d2d/validation/inherited.sha256
checks=(R/tests/ol1d_storage_diagnostic.R hpc/d2d_storage_diagnostic.sh
        build/d2d/STORAGE_DIAGNOSTIC.md "$manifest")
bash scripts/kn_static_check.sh "${checks[@]}"
diag_r R/kn_split_guard_check.R "${checks[@]}"
mkdir -p log/OL1d_20261214
output="$(mktemp -d log/OL1d_20261214/storage_diagnostic.XXXXXXXX)"
echo "Diagnostic evidence: $output"
status=0
diag_r R/tests/ol1d_storage_diagnostic.R fit "$output" > "$output/runtime.log" 2>&1 || status=$?
printf 'diagnostic_exit\t%s\noriginal_validation_job\t25443705\noriginal_validation_status\tFAILED_1:0\nrelease_status\tHELD\n' "$status" > "$output/status.tsv"
"${kd[@]}" "$output"/*.tsv "$output/runtime.log" > "$output/evidence.sha256"
"${kd[@]}" -c "$output/evidence.sha256"
tail -8 "$output/runtime.log"
exit "$status"
