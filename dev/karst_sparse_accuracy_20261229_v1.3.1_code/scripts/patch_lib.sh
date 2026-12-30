# scripts/patch_lib.sh -- sandboxes and the only code that applies a patch (plan 1.3, the hard boundary). Sourced after study.sh by build.sh and tests/T01.sh.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

acc_open_run() { # sets RUN, ACC_ID, ACC_TAR, ACC_TAR_SHA
  [[ -f "${1:-}/manifest/RUN_MARKER.tsv" ]] || { echo "no such run: ${1:-}" >&2; return 3; }
  RUN="$(cd "$1" && pwd -P)"; ACC_ID="$(basename "${RUN}")"
  [[ "$(awk -F'\t' '$1=="run_id"{print $2}' "${RUN}/manifest/RUN_MARKER.tsv")" == "${ACC_ID}" ]] || { echo "refused: the marker names another run" >&2; return 5; }
  ACC_TAR="${RUN}/build/export/karst_${BASE:0:8}.tar"; ACC_TAR_SHA="$(acc_sha "${ACC_TAR}")"
  [[ "$(awk -F'\t' '$1=="export_tar_sha256"{print $2}' "${RUN}/manifest/RUN_MARKER.tsv")" == "${ACC_TAR_SHA}" ]] || { echo "refused: the export changed since bootstrap" >&2; return 1; }
}
acc_sandbox() { # a new folder below the run with the sources of BASE in src/ and the private marker
  [[ "$1" == "${RUN}/build/"* || "$1" == "${RUN}/checks/"* ]] || { echo "refused: a sandbox lies below the run's build or checks folder" >&2; return 5; }
  [[ ! -e "$1" ]] || { echo "refused: it exists already: $1" >&2; return 5; }
  mkdir -p "$1/src"; printf '%s %s' "${ACC_ID}" "${ACC_TAR_SHA}" > "$1/ACC_SANDBOX"; tar -xf "${ACC_TAR}" -C "$1/src"
}
acc_apply() { # acc_apply SANDBOX PATCH SHA256 [--reverse]
  local copy patch="$2" want="$3" rev=("${@:4}")
  copy="$(cd "$1/src" 2>/dev/null && pwd -P)" || { echo "refused: no sandbox: $1" >&2; return 5; }
  [[ "${copy}" == "${RUN}/build/"* || "${copy}" == "${RUN}/checks/"* ]] || { echo "refused: ${copy} is not below the run's build or checks folder" >&2; return 5; }
  [[ "$(cat "${copy}/../ACC_SANDBOX" 2>/dev/null)" == "${ACC_ID} ${ACC_TAR_SHA}" ]] || { echo "refused: no marker of this run beside ${copy}" >&2; return 5; }
  [[ "${patch}" == /* && -f "${patch}" ]] || { echo "refused: a patch is named by its absolute path" >&2; return 5; }
  [[ "$(acc_sha "${patch}")" == "${want}" ]] || { echo "refused: the patch is not the registered one: ${patch}" >&2; return 5; }
  if grep -Eq '^(rename|copy) (from|to) |^(new|old|new file) mode 120000|^(\+\+\+|---) (/[^d]|.*\.\./)' "${patch}"; then echo "refused: a rename, a link or a path outside the package in ${patch}" >&2; return 5; fi
  if grep -E '^\+\+\+ ' "${patch}" | grep -Evq '^\+\+\+ (b/(R|src|tests|man)/|b/(DESCRIPTION|NAMESPACE)|/dev/null)'; then echo "refused: the patch changes a file outside the allowlist" >&2; return 5; fi
  ( cd "${copy}"; GIT_CEILING_DIRECTORIES="$(dirname "${copy}")"; export GIT_CEILING_DIRECTORIES
    if git rev-parse --show-toplevel >/dev/null 2>&1; then echo "refused: git finds a work tree from ${copy}" >&2; exit 5; fi
    git apply --check ${rev[@]+"${rev[@]}"} "${patch}" && git apply ${rev[@]+"${rev[@]}"} "${patch}" )
}
acc_apply_stack() { # SANDBOX BASE_TREE: the released patches in order, each with the registered tree before and after
  local prev="$2" ordinal file sha released before after; ACC_APPLIED=none
  while IFS=$'\t' read -r ordinal file sha released before after; do
    [[ "${ordinal}" == ordinal || "${released}" != yes ]] && continue
    [[ "${before}" == "${prev}" ]] || { echo "refused: ${file} expects another tree before it" >&2; return 5; }
    acc_apply "$1" "${CODE}/patches/${file}" "${sha}" || return
    prev="$(acc_tree_sha "$1/src" "$1/tree_${ordinal}.txt")"; [[ "${prev}" == "${after}" ]] || { echo "refused: ${file} leaves another tree than registered" >&2; return 1; }
    [[ "${ACC_APPLIED}" == none ]] && ACC_APPLIED="${file}" || ACC_APPLIED="${ACC_APPLIED};${file}"
  done < "${CODE}/config/patches.tsv"
}
