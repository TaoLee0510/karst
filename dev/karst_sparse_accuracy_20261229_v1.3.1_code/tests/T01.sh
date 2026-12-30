#!/usr/bin/env bash
# T01 (sources): workspace, ordered patch application, refusals, reverse and fresh replay. The build, the DLL check and the disabled arm are T01.R.
# T01.sh [--run] RUN      writes RUN/checks/T01_<n>/ and RUN/checks/T01_sources.tsv; it never applies a patch outside the run.
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../scripts/study.sh"; source "${CODE}/scripts/patch_lib.sh"
[[ "${1:-}" != --run ]] || shift
acc_open_run "${1:?usage: T01.sh [--run] RUN}" || exit $?
out="${RUN}/checks/T01_sources.tsv"; [[ ! -e "${out}" ]] || { echo "done already: ${out}"; if grep -q FALSE "${out}"; then exit 1; fi; exit 0; }
printf 'test\tpass\tnote\n' > "${out}.part"; bad=0
say() { printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "${out}.part"; [[ "$2" == TRUE ]] || bad=1; }
refuse() { local name="$1" want="$2"; shift 2; local msg; msg="$("$@" 2>&1)"; local st=$?; if [[ ${st} -ne 0 && "${msg}" == *"${want}"* ]]; then say "${name}" TRUE "refused"; else say "${name}" FALSE "status ${st}: ${msg:0:120}"; fi; }
w="${RUN}/checks/T01"; mkdir -p "${w}"
# a harmless fixture patch, made against the sources of BASE: one comment line at the end of R/sparse-joint.R
acc_sandbox "${w}/make" && cp -R "${w}/make/src" "${w}/make/new" && printf '# T01 fixture line\n' >> "${w}/make/new/R/sparse-joint.R"
(cd "${w}/make" && diff -u src/R/sparse-joint.R new/R/sparse-joint.R | sed -e 's|^--- src/\([^[:space:]]*\).*|--- a/\1|' -e 's|^+++ new/\([^[:space:]]*\).*|+++ b/\1|') > "${w}/fixture.patch"
sha="$(acc_sha "${w}/fixture.patch")"
acc_sandbox "${w}/one"; base="$(acc_tree_sha "${w}/one/src" "${w}/one/t0.txt")"
acc_apply "${w}/one" "${w}/fixture.patch" "${sha}" && a="$(acc_tree_sha "${w}/one/src" "${w}/one/t1.txt")"
want="$(acc_tree_sha "${w}/make/new" "${w}/make/t.txt")"
[[ "${a:-}" == "${want}" && "${a}" != "${base}" ]] && say apply TRUE "${a:0:12}" || say apply FALSE "${a:-none}"
acc_sandbox "${w}/two"; acc_apply "${w}/two" "${w}/fixture.patch" "${sha}"; b="$(acc_tree_sha "${w}/two/src" "${w}/two/t1.txt")"
[[ "${b}" == "${a}" ]] && say fresh_replay TRUE "same tree" || say fresh_replay FALSE "${b:0:12}"
acc_apply "${w}/two" "${w}/fixture.patch" "${sha}" --reverse; c="$(acc_tree_sha "${w}/two/src" "${w}/two/t2.txt")"
[[ "${c}" == "${base}" ]] && say reverse_recovers_base TRUE "${base:0:12}" || say reverse_recovers_base FALSE "${c:0:12}"
# refusals: the checkout, a folder without a marker, a marker of another run, another hash, a relative path, a file outside the allowlist, a link, an existing sandbox
# on RED there is no checkout; the old study's folder, which also has a src/ and is mounted read only there, stands in for it
refuse wrong_directory "not below the run's build" acc_apply "${ROOT:-${OLD}}" "${w}/fixture.patch" "${sha}"
mkdir -p "${w}/bare" && cp -R "${w}/make/src" "${w}/bare/src"; refuse no_marker "no marker of this run" acc_apply "${w}/bare" "${w}/fixture.patch" "${sha}"
mkdir -p "${w}/other" && cp -R "${w}/make/src" "${w}/other/src" && printf 'acc131_other %s' "${ACC_TAR_SHA}" > "${w}/other/ACC_SANDBOX"; refuse other_run "no marker of this run" acc_apply "${w}/other" "${w}/fixture.patch" "${sha}"
refuse other_hash "not the registered one" acc_apply "${w}/two" "${w}/fixture.patch" 0000
refuse relative_path "absolute path" acc_apply "${w}/two" fixture.patch "${sha}"
printf -- '--- a/benchmark/x\n+++ b/benchmark/x\n@@ -0,0 +1 @@\n+x\n' > "${w}/outside.patch"; refuse outside_allowlist "outside the allowlist" acc_apply "${w}/two" "${w}/outside.patch" "$(acc_sha "${w}/outside.patch")"
printf -- '--- a/R/x\n+++ b/../../x\n@@ -0,0 +1 @@\n+x\n' > "${w}/dots.patch"; refuse path_traversal "outside the package" acc_apply "${w}/two" "${w}/dots.patch" "$(acc_sha "${w}/dots.patch")"
printf -- 'diff --git a/R/l b/R/l\nnew file mode 120000\n--- /dev/null\n+++ b/R/l\n@@ -0,0 +1 @@\n+/etc/hosts\n' > "${w}/link.patch"; refuse symlink "a link" acc_apply "${w}/two" "${w}/link.patch" "$(acc_sha "${w}/link.patch")"
refuse sandbox_reuse "exists already" acc_sandbox "${w}/two"
refuse sandbox_outside "below the run's build" acc_sandbox "${RESULTS}/elsewhere"
# a sandbox from which git finds the enclosing checkout must be impossible: GIT_CEILING_DIRECTORIES is in force
found="$(cd "${w}/two/src" && GIT_CEILING_DIRECTORIES="$(cd .. && pwd -P)" git rev-parse --show-toplevel 2>/dev/null || true)"; [[ -z "${found}" ]] && say git_finds_no_checkout TRUE "" || say git_finds_no_checkout FALSE "${found}"
mv "${out}.part" "${out}"; cat "${out}"; exit ${bad}
