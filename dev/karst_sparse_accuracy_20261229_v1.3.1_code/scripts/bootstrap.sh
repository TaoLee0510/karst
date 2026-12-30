#!/usr/bin/env bash
# bootstrap.sh --run DIR --base COMMIT --new | --run DIR --check     (plan 1.3, steps 1 and 2)
# Makes the run folder and its marker, exports the package at BASE by allowlist (Mac) or takes the copied export (RED), and records the digests of the protected
# files: the package sources of the checkout and the code of the old study. Writes only below the run.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/study.sh"
RUN="" BASE_ARG="" MODE=""
while [[ $# -gt 0 ]]; do case "$1" in --run) RUN="$2"; shift 2;; --base) BASE_ARG="$2"; shift 2;; --new) MODE=new; shift;; --check) MODE=check; shift;; *) echo "unknown argument: $1" >&2; exit 2;; esac; done
[[ -n "${RUN}" && -n "${MODE}" ]] || { echo "usage: bootstrap.sh --run DIR --base COMMIT --new | --run DIR --check" >&2; exit 2; }
[[ -z "${BASE_ARG}" || "${BASE_ARG}" == "${BASE}" ]] || { echo "refused: the baseline of this study is ${BASE} (amendment 1), not ${BASE_ARG}" >&2; exit 5; }
id="$(basename "${RUN}")"
[[ "${id}" =~ ^acc131_[a-z0-9]+$ ]] || { echo "refused: not a run id of this study: ${id}" >&2; exit 5; }
mkdir -p "${RESULTS}"
[[ "$(cd "$(dirname "${RUN}")" 2>/dev/null && pwd -P)" == "$(cd "${RESULTS}" && pwd -P)" ]] || { echo "refused: a run lies directly below ${RESULTS}" >&2; exit 5; }
RUN="$(cd "${RESULTS}" && pwd -P)/${id}"
allow=(DESCRIPTION NAMESPACE LICENSE NEWS.md README.md .Rbuildignore R src man tests vignettes)
protected() { # path and sha256, sorted by path
  { [[ -z "${ROOT}" ]] || (cd "${ROOT}" && git ls-files -z -- R src man DESCRIPTION NAMESPACE tests | while IFS= read -r -d '' f; do printf '%s\0' "${ROOT}/${f}"; done)
    find "${OLD}/R" "${OLD}/src" "${OLD}/landscape/code/sim" -type f \( -name '*.R' -o -name '*.py' -o -name '*.patch' -o -name '*.cpp' -o -name '*.h' \) -print0; } |
  acc_sha_lines | sed -E 's/^([0-9a-f]{64})  (.*)$/\2\t\1/' | LC_ALL=C sort -u; }
if [[ "${MODE}" == new ]]; then
  [[ ! -e "${RUN}" ]] || { echo "refused: the run exists already: ${RUN}" >&2; exit 5; }
  mkdir -p "${RUN}"/{manifest,checks,build/export,logs,attempts,train,truth,fits,maps,forecasts,scores,tables,figures,report,audit,tmp}
  tar="${RUN}/build/export/karst_${BASE:0:8}.tar"
  if [[ "${ACC_SITE}" == mac ]]; then
    git -C "${ROOT}" cat-file -e "${BASE}^{commit}"
    if git -C "${ROOT}" diff --quiet "${BASE}" -- R src DESCRIPTION NAMESPACE; then same=yes; else same=no; fi
    present=(); for f in "${allow[@]}"; do if git -C "${ROOT}" cat-file -e "${BASE}:${f}" 2>/dev/null; then present+=("${f}"); fi; done
    git -C "${ROOT}" archive --format=tar "${BASE}" -- "${present[@]}" > "${tar}"
    git -C "${ROOT}" status --short > "${RUN}/manifest/checkout_status.txt"
  else
    same=not_applicable; cp "${ACC_EXPORT_TAR:?on RED: ACC_EXPORT_TAR names the copied export}" "${tar}"
  fi
  tar_sha="$(acc_sha "${tar}")"
  [[ -z "${ACC_EXPORT_SHA256:-}" || "${ACC_EXPORT_SHA256}" == "${tar_sha}" ]] || { echo "refused: the export has another sha256" >&2; exit 1; }
  { printf 'path\tsha256\n'; protected; } > "${RUN}/manifest/protected.tsv"
  { printf 'item\tvalue\n'; printf 'run_id\t%s\nbase\t%s\nschema\tacc131\nsite\t%s\nexport_tar_sha256\t%s\ncheckout_equals_base\t%s\nprotected_files\t%s\ncreated_utc\t%s\n' \
      "${id}" "${BASE}" "${ACC_SITE}" "${tar_sha}" "${same}" "$(($(wc -l < "${RUN}/manifest/protected.tsv") - 1))" "$(date -u +%Y-%m-%dT%H:%M:%SZ)"; } > "${RUN}/manifest/RUN_MARKER.tsv"
  cat "${RUN}/manifest/RUN_MARKER.tsv"
else
  [[ -f "${RUN}/manifest/protected.tsv" ]] || { echo "no such run: ${RUN}" >&2; exit 3; }
  now="${RUN}/tmp/protected_now.$$.tsv"; { printf 'path\tsha256\n'; protected; } > "${now}"
  # a changed or vanished file is a defect; files that another line added are only listed
  if awk -F'\t' 'NR==FNR { if (FNR > 1) old[$1]=$2; next } FNR > 1 { new[$1]=$2 }
       END { for (p in old) { if (!(p in new)) { print "vanished\t" p; b=1 } else if (new[p] != old[p]) { print "changed\t" p; b=1 } } for (p in new) if (!(p in old)) print "added\t" p; exit b }' \
       "${RUN}/manifest/protected.tsv" "${now}"; then echo "protected files unchanged"; else echo "PROTECTED FILES CHANGED" >&2; exit 1; fi
fi
