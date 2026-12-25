#!/usr/bin/env bash
#SBATCH --job-name=kn_d2d_synth
#SBATCH --output=logs/d2d_synth_%j.out
#SBATCH --error=logs/d2d_synth_%j.err
# One reviewed synthetic-only job after the D2 and O-L1d builds. Pass the
# coordinator's independently verified SHA-256 of the test release manifest.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
[[ $# -eq 1 && "$1" =~ ^[0-9a-f]{64}$ ]]
: "${SLURM_JOB_ID:?Submit via sbatch}" "${SLURM_SUBMIT_DIR:?Submit from main study}"
cd "$SLURM_SUBMIT_DIR"
[[ "$(pwd -P)" == /share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_main ]]
origin=""
for attempt in 1 2 3 4 5; do
  origin="$(scontrol show job -o "$SLURM_JOB_ID" | tr ' ' '\n' | sed -n 's/^Command=//p')" || true
  [[ -f "$origin" ]] && break
  sleep 2
done
[[ "$origin" == "$(pwd -P)/hpc/d2d_validate.sh" ]]
source hpc/env.sh
kn_load_hpc
kn_verify_sif
source build/d2d/validate_synthetic.sh
d2d_validate "$1" kn_rscript
