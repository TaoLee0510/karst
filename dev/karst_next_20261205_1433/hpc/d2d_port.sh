#!/usr/bin/env bash
#SBATCH --job-name=kn_d2d_port
#SBATCH --output=logs/d2d_port_%j.out
#SBATCH --error=logs/d2d_port_%j.err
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
  [[ "$library_pin" == 8601093a7841bcf1dfe67d94de9500667df22014e296f6bb12f10136dca0e971 ]]
  : "${SLURM_JOB_ID:?submit via sbatch}" "${SLURM_SUBMIT_DIR:?submit from main study}"
  cd "$SLURM_SUBMIT_DIR"
  [[ "$(pwd -P)" == /share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_main ]]
  origin=""
  for attempt in 1 2 3 4 5; do
    origin="$(scontrol show job -o "$SLURM_JOB_ID" | tr ' ' '\n' | sed -n 's/^Command=//p')" || true
    [[ -f "$origin" ]] && break
    sleep 2
  done
  [[ "$origin" == "$(pwd -P)/hpc/d2d_port.sh" ]]
  source hpc/env.sh
  kn_load_hpc; kn_verify_sif
  kd=(sha256sum)
  run_R() { kn_rscript "$@"; }
fi
new=build/d2d/port/source.sha256
ext=build/d2d/extension/source.sha256
printf '%s  %s\n' 6a15716efef8b4602beab4d62e73e6cce55b75926d33b49824fbf41406b5f9a1 "$ext" | "${kd[@]}" -c -
"${kd[@]}" -c "$ext"
prior=log/OL1d_20261215/extension.NyBmVoAU
prior_sha=f76eebb229cd66b1261d61c889362579c2647ed51910d4bc20046af13690b09b
if [[ "$(uname -s)" == Linux ]]; then
  prior=log/OL1d_20261215/extension.AczkwBsO
  prior_sha=b26bdb7e08dc6f6a656e14f12ac241e6c7e2c39d302239c2fb5faece88088ad0
fi
printf '%s  %s\n' "$prior_sha" "$prior/evidence.sha256" | "${kd[@]}" -c -
"${kd[@]}" -c "$prior/evidence.sha256" >/dev/null
"${kd[@]}" -c "$prior/binary.sha256" >/dev/null
r1=build/d2d/validation/r1/test_release.sha256
old=build/d2d/validation/release.sha256
printf '%s  %s\n' "$pin" "$new" a5576c0c843d777af2bbf71bbe760a40afd19c397772ece97d48a177ab39228e "$r1" fe304a3cebd1823d0dbd288577c32143a0970c8897705f579d3df2b44785ed8a "$old" | "${kd[@]}" -c -
for file in "$new" "$r1" "$old" build/d2d/validation/inherited.sha256 build/d2d/validation/r1/model_inputs.sha256; do
  "${kd[@]}" -c "$file"
done
checks=("$new")
while read -r sum path; do checks+=("$path"); done < "$new"
bash scripts/kn_static_check.sh "${checks[@]}"
run_R R/kn_split_guard_check.R "${checks[@]}"
mkdir -p log/OL1d_20261215
out="$(mktemp -d log/OL1d_20261215/extension.XXXXXXXX)"
echo "PORT continuation evidence $out"
finalize() {
  local code="$1"
  printf 'exit\t%s\nprior_25443906\tHELD_42\nprospective_release\tREVIEW_REQUIRED\n' "$code" > "$out/status.tsv"
  # Raw R objects stay at the originating site.
  find "$out" -type f -name '*.rds' | LC_ALL=C sort | while read -r path; do "${kd[@]}" "$path"; done > "$out/binary.sha256"
  "${kd[@]}" -c "$out/binary.sha256" >/dev/null || [[ ! -s "$out/binary.sha256" ]]
  find "$out" -type f ! -name '*.rds' ! -name evidence.sha256 | LC_ALL=C sort | while read -r path; do "${kd[@]}" "$path"; done > "$out/evidence.sha256"
  "${kd[@]}" -c "$out/evidence.sha256" >/dev/null
  echo "Diagnostic exit $code. Independent numerical review required."
  exit "$code"
}
status=0
for phase in attribution; do
  rc=0
  run_R "R/tests/ol1d_port/$phase.R" c2 "$out" "$library_pin" > "$out/$phase.log" 2>&1 || rc=$?
  printf '%s\t%s\n' "$phase" "$rc" >> "$out/phases.tsv"
  if [[ "$rc" == 42 ]]; then status=42
  elif [[ "$rc" != 0 ]]; then tail -15 "$out/$phase.log"; finalize "$rc"
  fi
done
finalize "$status"
