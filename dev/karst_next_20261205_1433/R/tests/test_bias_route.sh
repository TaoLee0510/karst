#!/usr/bin/env bash
# Tests of the route scripts that need no container (After audit S6-A2): the timing script's folder rule (A2), the per-rate resource reports with the fair tier as a required input (A3, A4),
# kn_missing_bias.R --rate (A4), the C14 pick into the fresh root (M4) and the lock (M3). Scratch folders only; one R process at a time.
#   bash R/tests/test_bias_route.sh [SCRATCH_DIR]        (cwd: the study folder)
set -uo pipefail
study="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"; cd "${study}"
T="${1:-$(mktemp -d)}"; mkdir -p "${T}"; T="$(cd "${T}" && pwd -P)"
export KN_EXTRA_ALLOWED="${T}" RVSIM_LIB="${RVSIM_LIB:-${study}/build/lib_rvsim_kn_V4}"
npass=0; nfail=0
ok()  { echo "PASS $1"; npass=$((npass + 1)); }
bad() { echo "FAIL $1"; nfail=$((nfail + 1)); }
expect_fail() { local name="$1" pat="$2"; shift 2; local out; if out="$("$@" 2>&1)"; then bad "${name} (it succeeded)"; else if grep -q -- "${pat}" <<< "${out}"; then ok "${name}"; else bad "${name} (message: $(tail -1 <<< "${out}" | cut -c1-120))"; fi; fi; }
expect_ok() { local name="$1"; shift; if "$@" > "${T}/last.out" 2>&1; then ok "${name}"; else bad "${name} ($(tail -1 "${T}/last.out" | cut -c1-140))"; fi; }
R() { KN_OUT="${T}/out" Rscript "$@"; }
# ---- A2: the timing script's folder rule ---------------------------------------------------------------------------------------------------------------------------------------
mkdir -p "${T}/res/datasets_bias/development/abm_karst" "${T}/res/datasets_bias/sealed/abm_karst" "${T}/res3/dry_v4_datasets_bias/calibration/abm_karst" "${T}/res2/datasets_bias" "${T}/res4/datasets_bias/development/sealed"
dummy() { Rscript -e 'x <- list(row = data.frame(rate_id = commandArgs(TRUE)[2], bias_level = "s1", generator = "abm_karst"), seconds_process = 10, peak_memory_mb = 500); saveRDS(x, commandArgs(TRUE)[1])' "$1" "$2" > /dev/null; }
dummy "${T}/res/datasets_bias/development/abm_karst/dev.rds" lit1; dummy "${T}/res/datasets_bias/sealed/abm_karst/sealed.rds" lit4; dummy "${T}/res3/dry_v4_datasets_bias/calibration/abm_karst/dry.rds" lit4; dummy "${T}/res4/datasets_bias/development/sealed/x.rds" lit4
ln -s "${T}/res/datasets_bias/sealed" "${T}/res2/datasets_bias/development"
expect_fail "A2 the parent folder datasets_bias is refused (its sealed files would be listed)" "only a development folder" R R/kn_resources_bias.R --timing "${T}/t1.tsv" "${T}/res/datasets_bias"
expect_fail "A2 a sealed folder is refused" "only a development folder" R R/kn_resources_bias.R --timing "${T}/t2.tsv" "${T}/res/datasets_bias/sealed"
expect_fail "A2 a folder named development that is a link to the sealed folder is refused" "only a development folder" R R/kn_resources_bias.R --timing "${T}/t3.tsv" "${T}/res2/datasets_bias/development"
expect_fail "A2 a sealed folder below development: a listed file with /sealed/ in its path stops the script" "sealed file is never read" R R/kn_resources_bias.R --timing "${T}/t4.tsv" "${T}/res4/datasets_bias/development"
expect_ok "A2 the development folder is accepted" R R/kn_resources_bias.R --timing "${T}/t5.tsv" --source "test" "${T}/res/datasets_bias/development"
[[ "$(wc -l < "${T}/t5.tsv")" -eq 2 && "$(sed -n 2p "${T}/t5.tsv" | cut -f1)" == lit1 ]] && ok "A2 the timing file holds the development row only (the sealed dummy, rate lit4, is not in it)" || bad "A2 the timing file content"
expect_ok "A2 the dry split's folder is accepted" R R/kn_resources_bias.R --timing "${T}/t6.tsv" "${T}/res3/dry_v4_datasets_bias/calibration"
# ---- A3, A4: reports -----------------------------------------------------------------------------------------------------------------------------------------------------------------
DRY=design/tables/dry_v4/bias_timing_dry.tsv; TAB=design/tables/datasets_bias.tsv
expect_fail "A4 no --fair-tiers: no report" "fair-tiers is required" R R/kn_resources_bias.R ${TAB} ${DRY} 100 "test cores" --rows 50001-50008
expect_fail "A4 a rate in the rows without a fair tier: refused" "no tier for the rate" R R/kn_resources_bias.R ${TAB} ${DRY} 100 "test cores" --rows 50001-50008 --fair-tiers lit4=64G
expect_fail "A4 a fair tier that is not a tier: refused" "not a tier" R R/kn_resources_bias.R ${TAB} ${DRY} 100 "test cores" --rows 50001-50008 --fair-tiers all=7G
expect_fail "no timing source, no report" "no timing source" R R/kn_resources_bias.R ${TAB} "${T}/none.tsv" 100 "test cores" --rows 50001-50008 --fair-tiers all=64G
expect_ok "A3 the first report for the probe rows takes the dry timing kept in the study" R R/kn_resources_bias.R ${TAB} ${DRY} 100 "test: 100 cores" --rows 50001-50008 --fair-tiers lit1=16G
e="$(ls "${T}"/out/resources/datasets_bias_*_lit1.env | tail -1)"
grep -q '^KN_MEM=16G$' "${e}" && grep -q '^KN_ARRAY=50001-50008$' "${e}" && grep -q '^KN_RATE=lit1$' "${e}" && grep -q '^KN_TIMING_NOTE=NOT PRODUCTION TIMING: dry run, lit4, 115-day' "${e}" && ok "A3 the .env has KN_MEM (fair tier 16G over 2 x the measured peak), KN_ARRAY, KN_RATE and the note that the timing is a lit4 115-day dry timing, not production" || bad "A3 .env content: $(cat "${e}" | tr '\n' ' ' | cut -c1-300)"
grep -q 'NOTE: NOT PRODUCTION TIMING' "${T}/last.out" && grep -q '^timing_is_production.*FALSE' "${e%.env}.tsv" && ok "A3 the screen and the .tsv say it is not production" || bad "A3 screen/tsv note"
grep -q 'fallback_cells.*lit1 strength' "${e%.env}.tsv" && ok "A3 the classes without a measured task (lit1: the timing is lit4) are named as fallback cells" || bad "A3 fallback named"
# PM: the post-maintenance variant of the report (re-check S6-A2-R): same report, verdict ok at any time after 2026-12-11 09:30, maintenance end 09:30 in the report; two added lines against the original
rm -rf "${T}/out/resources"; expect_ok "PM the post-maintenance report runs for the probe rows" R R/kn_resources_bias_postmaint.R ${TAB} ${DRY} 100 "test: 100 cores" --rows 50001-50008 --fair-tiers lit1=16G
e="$(ls "${T}"/out/resources/datasets_bias_*_lit1.env | tail -1)"
grep -q '^KN_VERDICT=ok$' "${e}" && grep -q '^maintenance.*2026-12-08 12:00:00 to 2026-12-11 09:30:00' "${e%.env}.tsv" && ok "PM the report's verdict is ok and its maintenance window ends 2026-12-11 09:30:00" || bad "PM report: $(grep KN_VERDICT "${e}") / $(grep '^maintenance' "${e%.env}.tsv")"
rm -rf "${T}/out/resources"; R R/kn_resources_bias.R ${TAB} ${DRY} 100 "test: 100 cores" --rows 50001-50008 --fair-tiers lit1=16G > /dev/null 2>&1; e0="$(ls "${T}"/out/resources/datasets_bias_*_lit1.env | tail -1)"
grep -q '^maintenance.*2026-12-11 18:00:00' "${e0%.env}.tsv" && ok "PM the frozen report still shows the window ending at 18:00:00" || bad "PM frozen window"
# measured peak above the fair tier: 2 x 20,000 MB = 39 GB -> 64G; a larger fair tier wins
printf 'rate_id\tbias_kind\tgenerator\tseconds\tpeak_memory_mb\tsource\nlit1\tstrength\tabm_karst\t100\t20000\tmeasured\nlit1\tmiss\tabm_karst\t10\t300\tmeasured\n' > "${T}/big.tsv"
R R/kn_resources_bias.R ${TAB} "${T}/big.tsv" 100 "test" --rows 50001-50008 --fair-tiers lit1=8G > /dev/null 2>&1; e="$(ls "${T}"/out/resources/datasets_bias_*_lit1.env | tail -1)"
grep -q '^KN_MEM=64G$' "${e}" && ok "A4 2 x the measured bias peak (39 GB) beats a fair tier of 8G: 64G" || bad "A4 bias peak wins: $(grep KN_MEM "${e}")"
grep -q 'KN_TIMING_NOTE=measured' "${e}" && ok "A3 a production timing file carries no 'not production' note" || bad "A3 production note"
R R/kn_resources_bias.R ${TAB} "${T}/big.tsv" 100 "test" --rows 50001-50008 --fair-tiers lit1=128G > /dev/null 2>&1; e="$(ls "${T}"/out/resources/datasets_bias_*_lit1.env | tail -1)"
grep -q '^KN_MEM=128G$' "${e}" && ok "A4 a fair tier of 128G beats the measured 64G: 128G" || bad "A4 fair tier wins: $(grep KN_MEM "${e}")"
# two rates, per-rate reports
r4="$(awk -F'\t' 'NR == 1 { for (i = 1; i <= NF; i++) { if ($i == "rate_id") c = i; if ($i == "bias_task") t = i }; next } $c == "lit4" { print $t; exit }' ${TAB})"
rm -rf "${T}/out/resources"; R R/kn_resources_bias.R ${TAB} ${DRY} 100 "test" --rows "50001-50008,${r4}" --fair-tiers lit1=8G,lit4=32G > /dev/null 2>&1
n="$(ls "${T}"/out/resources/datasets_bias_*_lit?.env 2>/dev/null | wc -l | tr -d ' ')"; [[ "${n}" == 2 ]] && ok "A4 one report per rate (2 rates, 2 reports with KN_ARRAY each)" || bad "A4 per-rate reports: ${n}"
grep -q "^KN_ARRAY=${r4}$" "$(ls "${T}"/out/resources/datasets_bias_*_lit4.env)" && ok "A4 the lit4 report lists only the lit4 row" || bad "A4 lit4 list"
# the whole table: every row exactly once, every list at most 4,096 characters (the script stops otherwise)
rm -rf "${T}/out/resources"; expect_ok "A4 the whole table by rate: every one of 28,480 rows exactly once, lists within Slurm's limit" R R/kn_resources_bias.R ${TAB} ${DRY} 100 "test" --fair-tiers all=16G
ls "${T}"/out/resources/datasets_bias_*_*.env | wc -l | tr -d ' ' | xargs -I{} echo "     ({} per-rate/piece reports written)"
# ---- A4: kn_missing_bias.R --rate ------------------------------------------------------------------------------------------------------------------------------------------------------
nl1="$(awk -F'\t' 'NR == 1 { for (i = 1; i <= NF; i++) if ($i == "rate_id") c = i; next } $c == "lit1" { n++ } END { print n }' ${TAB})"
R R/kn_missing_bias.R ${TAB} --no-sacct --rate lit1 > "${T}/m.out" 2> "${T}/m.err"; grep -q "^${nl1} task(s) without a result" "${T}/m.err" && ok "A4 kn_missing_bias.R --rate lit1 lists only the ${nl1} rows of that rate" || bad "A4 missing --rate: $(cat "${T}/m.err" | tail -1)"
expect_fail "A4 --rate with an unknown rate stops" "no rate" R R/kn_missing_bias.R ${TAB} --no-sacct --rate lit9
# ---- M4: the C14 pick goes into the fresh root, not into the main results root ---------------------------------------------------------------------------------------------------------
mkdir -p "${T}/results_c14"; expect_ok "M4 the C14 pick writes into the fresh root" R R/kn_c14_bias.R pick "${T}/results_c14"
[[ -s "${T}/results_c14/c14_rows.tsv" && -s "${T}/results_c14/c14_array.txt" && ! -e "${T}/out/c14" ]] && ok "M4 c14_rows.tsv and c14_array.txt are in the fresh root; ${T##*/}/out/c14 does not exist" || bad "M4 files"
expect_fail "M4 the main results root is refused as the fresh root" "." R R/kn_c14_bias.R pick "${T}/out"
# ---- M3: the lock ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
L="${T}/lockout"; mkdir -p "${L}/datasets_bias/sealed/abm_karst" "${L}/datasets_bias/sealed/abm_alfak" "${L}/pair_check"; for i in 1 2 3; do echo x > "${L}/datasets_bias/sealed/abm_karst/f${i}.rds"; echo x > "${L}/datasets_bias/sealed/abm_alfak/g${i}.rds"; done
printf 'bias_task\tsplit\n1\tsealed\n2\tsealed\n3\tdevelopment\n4\tsealed\n' > "${T}/lock_table.tsv"
lk() { KN_LOCK_TEST_OUT="${L}" KN_LOCK_TEST_TABLE="${T}/lock_table.tsv" bash hpc/lock_sealed_bias.sh "$@"; }
expect_fail "M3 lock refused without the sealed pairing check's file" "is missing" lk lock
printf '2\t2\t2026-12-11\n' > "${L}/pair_check/sealed_pair_check_done.txt"; expect_fail "M3 lock refused when the pairing check compared fewer rows than the table has (2 of 3)" "has 3 sealed rows" lk lock
printf '3\t2\t2026-12-11\n' > "${L}/pair_check/sealed_pair_check_done.txt"; expect_fail "M3 lock refused when not every pair is equal (3 compared, 2 equal)" "has 3 sealed rows" lk lock
printf '3\t3\t2026-12-11\n' > "${L}/pair_check/sealed_pair_check_done.txt"; expect_ok "M3 lock accepted when 3 of 3 sealed rows are compared and equal" lk lock
f1="${L}/datasets_bias/sealed/abm_karst/f1.rds"
[[ ! -r "${f1}" && -e "${f1}" && -x "${L}/datasets_bias/sealed" && ! -r "${L}/datasets_bias/sealed" ]] && ok "M3 locked: a sealed file is not readable, still exists (test -e), the folders keep x" || bad "M3 locked state"
expect_fail "M3 a locked file cannot be read" "." cat "${f1}"
lk status | grep -q "top folder readable: no" && ok "M3 status says the top folder is locked" || bad "M3 status"
expect_ok "M3 unlock gives the read permission back" lk unlock
[[ -r "${f1}" && -r "${L}/datasets_bias/sealed/abm_alfak/g3.rds" && -r "${L}/datasets_bias/sealed" ]] && ok "M3 unlocked: files and folders readable again" || bad "M3 unlocked state"
echo; echo "${npass} passed, ${nfail} failed"; [[ ${nfail} -eq 0 ]]
