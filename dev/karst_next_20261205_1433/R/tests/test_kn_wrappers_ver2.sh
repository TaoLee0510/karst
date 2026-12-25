#!/usr/bin/env bash
# Test of fix round 2 (2026-12-14): hpc/d4b_job_submit_Ver2.sh and hpc/d5_job_submit_Ver2.sh count the split-guard check's
# "scanned" against the named R files minus those R/kn_split_guard_check.R skips by exact name (.KSG_CHECK_SKIP). Runs on the
# Mac with the mock set-up of R/tests/test_kn_d4b_submit.sh (temporary study folder, mock apptainer; no sbatch is reached:
# every call is a dry run or stops at the refusal). Reads no data.
#   bash R/tests/test_kn_wrappers_ver2.sh
set -uo pipefail
STUDY="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
K="${T}/study"; B="${T}/bin"; H="${T}/home"
mkdir -p "${K}/R" "${K}/hpc" "${K}/scripts" "${K}/isolation" "${K}/log" "${K}/design/tables" "${B}" "${H}"
cp "${STUDY}"/R/kn_d4_*.R "${STUDY}"/R/kn_d4b_*.R "${STUDY}"/R/kn_d5_*.R "${STUDY}"/R/kn_run2_lib.R "${STUDY}"/R/kn_e2_lib.R "${STUDY}"/R/kn_d2_lib.R \
   "${STUDY}"/R/kn_split_guard.R "${STUDY}"/R/kn_split_guard_check.R "${STUDY}"/R/kn_guard.R "${STUDY}"/R/kn_boot_guard.R "${STUDY}"/R/kn_measures.R "${K}/R/"
cp "${STUDY}"/hpc/env.sh "${STUDY}"/hpc/study_path.sh "${STUDY}"/hpc/d4b_job.sh "${STUDY}"/hpc/d5_job.sh "${STUDY}"/hpc/d5_job_submit.sh \
   "${STUDY}"/hpc/d4b_job_submit_Ver2.sh "${STUDY}"/hpc/d5_job_submit_Ver2.sh "${K}/hpc/"
cp "${STUDY}"/scripts/kn_static_check.sh "${K}/scripts/"; cp "${STUDY}"/isolation/SEALED.tsv "${K}/isolation/"
cp "${STUDY}"/design/tables/{populations,datasets,datasets_bias,landscapes}.tsv "${K}/design/tables/"
echo "dummy image" > "${T}/image.sif"
printf '%s\n%s\n' efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9 "$(gstat -c '%s %Y' "${T}/image.sif")" > "${K}/log/sif_verified.txt"
cat > "${B}/sbatch" <<'EOF'
#!/usr/bin/env bash
echo "$*" >> "${MOCK_DIR}/sbatch_calls.txt"; echo 9999
EOF
cat > "${B}/apptainer" <<'EOF'
#!/usr/bin/env bash
pwd_dir="."; while [[ $# -gt 0 && "$1" != /bin/bash ]]; do [[ "$1" == --pwd ]] && pwd_dir="$2"; shift; done
shift 4
for v in $(env | sed -n 's/^APPTAINERENV_\([A-Za-z0-9_]*\)=.*/\1/p'); do export "${v}=$(printenv "APPTAINERENV_${v}")"; done
cd "${pwd_dir}" && exec Rscript --vanilla "$@"
EOF
chmod +x "${B}"/*
export PATH="${B}:${PATH}" MOCK_DIR="${T}" HOME="${H}" KN_DIR="${K}" KN_SIF="${T}/image.sif"
stat() { gstat "$@"; }; date() { gdate "$@"; }; export -f stat date
pass=0; fail=0
check() { if eval "$2"; then echo "PASS $1"; pass=$((pass + 1)); else echo "FAIL $1"; fail=$((fail + 1)); [[ -f "${T}/out.txt" ]] && sed "s/^/   | /" "${T}/out.txt" | tail -6; fi; }
X() { local s="$1"; shift; (cd "${K}" && bash "hpc/${s}" "$@") > "${T}/out.txt" 2>&1; echo $?; }

# the d5 tables step names R/kn_split_guard.R (7 R files; the checker scans 6)
check "old d5_job_submit.sh: the tables step (names R/kn_split_guard.R) is refused although both checks exit 0 (the defect)" \
  '[[ "$(X d5_job_submit.sh tables --dry-run -- check)" == 1 ]] && grep -q "scanned 6 R file(s); 7 named" "${T}/out.txt"'
check "d5_job_submit_Ver2.sh: the same dry run passes: 7 named, 1 on the skip list, 6 must be scanned, 6 scanned" \
  '[[ "$(X d5_job_submit_Ver2.sh tables --dry-run -- check)" == 0 ]] && grep -q "scanned 6 R file(s); 7 named, 1 of them on the checker.s exact-name skip list (kn_split_guard.R kn_split_guard_check.R test_kn_split_guard.R): 6 must be scanned" "${T}/out.txt" && grep -q "dry run: nothing submitted" "${T}/out.txt"'
check "d4b_job_submit_Ver2.sh tasks: dry run passes (4 named, none skipped, 4 scanned)" \
  '[[ "$(X d4b_job_submit_Ver2.sh tasks --dry-run --)" == 0 ]] && grep -q "scanned 4 R file(s); 4 named, 0 of them on the checker.s exact-name skip list .*: 4 must be scanned" "${T}/out.txt"'
sed 's#^own+=(R/kn_measures.R #own+=(R/kn_split_guard.R R/kn_measures.R #' "${K}/hpc/d4b_job_submit_Ver2.sh" > "${K}/hpc/d4b_named_guard.sh"
check "d4b Ver2 logic with a list that names R/kn_split_guard.R (a copy with that file added to its list): dry run passes, 5 named, 1 skipped" \
  'grep -q "^own+=(R/kn_split_guard.R R/kn_measures.R" "${K}/hpc/d4b_named_guard.sh" && [[ "$(X d4b_named_guard.sh tasks --dry-run --)" == 0 ]] && grep -q "scanned 4 R file(s); 5 named, 1 of them on the checker.s exact-name skip list .*: 4 must be scanned" "${T}/out.txt"'
# a named file that truly is not scanned: a checker that reports one file fewer (the real skip line kept); both Ver2 refuse
cp "${K}/R/kn_split_guard_check.R" "${T}/checker.bak"
{ grep '^\.KSG_CHECK_SKIP <- c(' "${T}/checker.bak"; echo 'cat("kn_split_guard_check: scanned 3 R file(s); 0 read populations or data sets; 0 call the guard; 0 do not\n")'; } > "${K}/R/kn_split_guard_check.R"
check "d4b Ver2: a named R file not scanned (3 of 4) is still refused" '[[ "$(X d4b_job_submit_Ver2.sh tasks --dry-run --)" == 1 ]] && grep -q "scanned too few files" "${T}/out.txt"'
sed -i '' 's/scanned 3 R file/scanned 5 R file/' "${K}/R/kn_split_guard_check.R"
check "d5 Ver2: a named R file not scanned (5 of 6) is still refused" '[[ "$(X d5_job_submit_Ver2.sh tables --dry-run -- check)" == 1 ]] && grep -q "scanned too few files" "${T}/out.txt"'
echo 'cat("kn_split_guard_check: scanned 9 R file(s)\n")' > "${K}/R/kn_split_guard_check.R"
check "Ver2: refused when the skip list cannot be read from the checker" '[[ "$(X d4b_job_submit_Ver2.sh tasks --dry-run --)" == 1 ]] && grep -q "cannot read .KSG_CHECK_SKIP" "${T}/out.txt"'
cp "${T}/checker.bak" "${K}/R/kn_split_guard_check.R"
check "no sbatch was called" '[[ ! -f "${T}/sbatch_calls.txt" ]]'
echo "${pass} passed, ${fail} failed"
[[ ${fail} == 0 ]]
