#!/usr/bin/env bash
# Step 12.3: SHA-256 of every output file of this run (local run folder; the private
# library, the build copy and the read-only snapshot are excluded; snapshot hashes are
# in manifest/code_sha256.tsv).
#   bash scripts/s12_output_hashes.sh     -> manifest/output_sha256.tsv
set -euo pipefail
cd "$(dirname "$0")/.."
out=manifest/output_sha256.tsv
find . -type f ! -path './lib/*' ! -path './build/*' ! -path './snapshot/*' ! -name '.DS_Store' ! -path "./$out" | sed 's#^\./##' | sort | while read -r f; do
  printf '%s\t%s\t%s\n' "$f" "$(shasum -a 256 "$f" | cut -d' ' -f1)" "$(stat -f %z "$f")"
done | awk 'BEGIN{print "file\tsha256\tbytes"}{print}' > "$out"
echo "$(($(wc -l < "$out") - 1)) files hashed"
