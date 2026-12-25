#!/usr/bin/env bash
# Step 09 (RED, one job after the last lock): verify every prediction lock with sha256sum -c,
# list files under the read-only roots modified after the start of this run, and hash the code
# folder (compared locally with this run's scripts).
#   sbatch ... hpc/single.sh is not needed: run with  sbatch --wrap "bash code/scripts/s09_red_checks.sh"
# Output RUN_RESULTS/qa/{lock_verify.txt, red_readonly_check.txt, red_code_sha256.txt}
set -uo pipefail
source "${RUN_CODE:-/share/lab_crd/taoli/Project/karst_dev/p1_fixed_propagation_20261123_143418/code}/hpc/env.sh"
load_hpc_environment
Q="${RUN_RESULTS}/qa"; mkdir -p "$Q"
{
  bad=0; n=0
  for l in "${RUN_RESULTS}"/locks/lock_*.sha256; do
    k=$(wc -l < "$l"); n=$((n + k))
    f=$(cd "${RUN_RESULTS}" && sha256sum -c --quiet "$l" 2>&1 | wc -l); bad=$((bad + f))
    echo "$(basename "$l"): $k files, $f failures"
  done
  w=$(find "${RUN_RESULTS}/predictions" -type f -name '*.rds' -perm /222 | wc -l)
  echo "writable prediction files: $w"
  if [[ $bad -eq 0 && $w -eq 0 ]]; then echo "ALL OK $n files at $(date --iso-8601=seconds)"; else echo "FAILED $bad of $n"; fi
} > "$Q/lock_verify.txt"
{
  any=0
  for r in "${OLD_RO}" "${TTR_RO}" "${FD_RO}"; do
    c=$(find "$r" -type f -newermt '2026-11-23 14:34:18' 2>/dev/null | wc -l); echo "$r: $c files newer than 2026-11-23 14:34:18"
    [[ $c -gt 0 ]] && any=1 && find "$r" -type f -newermt '2026-11-23 14:34:18' | head -5
  done
  [[ $any -eq 0 ]] && echo "none"
} > "$Q/red_readonly_check.txt"
(cd "${RUN_CODE}" && find scripts hpc manifest/config.json manifest/protocol.md tasks -type f | sort | xargs sha256sum) > "$Q/red_code_sha256.txt"
cat "$Q/lock_verify.txt" "$Q/red_readonly_check.txt"
