#!/bin/sh
# Download one URL into its own new subfolder of sources/ and print its sha256.
# Usage: fetch.sh <url> <subfolder> <filename>
# Downloads are data only; nothing downloaded is executed.
set -eu
url="$1"; sub="$2"; name="$3"
base="$(cd "$(dirname "$0")/.." && pwd)/sources"
mkdir -p "$base/$sub"
out="$base/$sub/$name"
curl -sS -L --max-time 120 --max-filesize 60000000 \
  -A "Mozilla/5.0 (compatible; generic-data-inventory/1.0)" \
  -o "$out" -w "%{http_code} %{size_download} %{content_type}\n" "$url"
shasum -a 256 "$out"
