#!/usr/bin/env bash
# The simulated HPC (M8): the new hpc/ scripts run on the Mac against a COPY of the study with fake sbatch, scontrol, sacct, apptainer (it runs Rscript --vanilla with the APPTAINERENV_*
# variables as plain variables), and a date fixed at 2026-12-11 19:00 (after the maintenance). It tests the refusals and the happy paths of hpc/submit_bias.sh, the array script's guards, the
# completeness script, the replay pick, the C14 prepare, the pair-check wrapper and the lock. It proves nothing about Slurm, Apptainer or the real queue (checks left for the HPC).
#   bash R/tests/test_bias_hpcsim.sh SIMDIR [--runs]       SIMDIR: a new or empty scratch folder outside the study (the script never deletes anything). --runs also runs two real tasks
#                                                          through array_task_bias.sh (a bias row, the C14 fair row).
set -uo pipefail
study="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
H="${1:?SIMDIR}"; runs="${2:-}"; mkdir -p "${H}"; H="$(cd "${H}" && pwd -P)"
[[ "${H}" != "${study}"* ]] || { echo "SIMDIR must lie outside the study" >&2; exit 2; }
[[ -z "$(ls -A "${H}")" ]] || { echo "SIMDIR must be empty (the script deletes nothing): ${H}" >&2; exit 2; }
mkdir -p "${H}/bin" "${H}/study"
( cd "${study}" && rsync -a --relative R hpc design cards landscape/code isolation/SEALED.tsv --exclude out_bias --exclude .DS_Store "${H}/study/" )
cat > "${H}/bin/sbatch" <<EOT
#!/bin/bash
n=\$(cat ${H}/jobid 2>/dev/null || echo 1000); n=\$((n+1)); echo \$n > ${H}/jobid; echo "JOB \$n: \$*" >> ${H}/sbatch.log; echo \$n
EOT
cat > "${H}/bin/scontrol" <<'EOT'
#!/bin/bash
echo "ReservationName=2026Q4Maintenance StartTime=2026-12-08T12:00:00 EndTime=2026-12-11T18:00:00 Flags=MAINT,IGNORE_JOBS,SPEC_NODES,ALL_NODES"
EOT
cat > "${H}/bin/sacct" <<EOT
#!/bin/bash
cat ${H}/sacct_out.txt 2>/dev/null
EOT
cat > "${H}/bin/sha256sum" <<'EOT'
#!/bin/bash
exec shasum -a 256 "$@"
EOT
cat > "${H}/bin/apptainer" <<'EOT'
#!/bin/bash
for v in $(env | grep '^APPTAINERENV_' | cut -d= -f1); do export "${v#APPTAINERENV_}=${!v}"; done
while [[ $# -gt 0 && "$1" != rscript ]]; do shift; done; shift
exec /usr/local/bin/Rscript --vanilla "$@"
EOT
chmod +x "${H}/bin/"*; touch "${H}/dummy.sif"
cat > "${H}/env_sim.sh" <<EOT
export PATH=${H}/bin:\$PATH KN_HPC_STUDY_DIR=${H}/study KN_DIR=${H}/study KN_SIF=${H}/dummy.sif
unset KN_OUT RVSIM_LIB KN_STUDY KN_EXTRA_ALLOWED KN_BIND_RO KN_CODE_HASH KN_SUPERSEDE
date() { local a; for a in "\$@"; do [[ "\$a" == -d || "\$a" == --date* ]] && { /opt/homebrew/bin/gdate "\$@"; return; }; done; /opt/homebrew/bin/gdate -d "\${SIM_NOW:-2026-12-11 19:00:00}" "\$@"; }
stat() { /opt/homebrew/bin/gstat "\$@"; }
export -f date stat
EOT
S="${H}/study"; mkdir -p "${S}/log" "${S}/results/replay" "${S}/logs"
ln -sfn "${study}/build/lib_rvsim_kn_V4" "${S}/lib_rvsim_kn"; echo PASS > "${S}/results/replay/populations_verdict.txt"
printf 'efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9\n%s\n' "$(/opt/homebrew/bin/gstat -c '%s %Y' "${H}/dummy.sif")" > "${S}/log/sif_verified.txt"
ph=ba31a2c2229cfdb1d4c200ac92096634dcc2dcc87a4436867984c0c23dd29b1c; dh=d352b427e8958e4b1c03374bf2be40df60d147fa19da75adc8bf80e56d7b23eb
printf '1\t2026-12-07T10:00:00-05:00\tarray\tpopulation\tdesign/tables/populations.tsv\t1-3560 of 3560 tasks\tmem 64G\ttime 12:00:00\texpected_end x\tcpu_hours 1\tcode_hash %s\treport r\n' "${ph}" > "${S}/log/jobs.tsv"
printf '2\t2026-12-07T10:00:00-05:00\tarray\tdataset\tdesign/tables/datasets.tsv\t1-39160 of 39160 tasks\tmem 64G\ttime 12:00:00\texpected_end x\tcpu_hours 1\tcode_hash %s\treport r\n' "${dh}" >> "${S}/log/jobs.tsv"
printf 'KN_MEM=16G\nKN_TIME=12:00:00\nKN_EXPECTED_END=2026-12-12 05:00:00\nKN_VERDICT=ok\nKN_CPU_HOURS=1234.5\nKN_TASKS=28480\nKN_RATE=lit1\nKN_ARRAY=50001-78480\nKN_TIMING_NOTE=NOT PRODUCTION TIMING: dry\n' > "${H}/report.env"
run() { ( source "${H}/env_sim.sh"; cd "${S}"; "$@" ); }
npass=0; nfail=0
ok()  { echo "PASS $1"; npass=$((npass + 1)); }
bad() { echo "FAIL $1"; nfail=$((nfail + 1)); }
refuse() { local name="$1" pat="$2"; shift 2; local out; if out="$(run "$@" 2>&1)"; then bad "${name} (it was accepted)"; elif grep -q -- "${pat}" <<< "${out}"; then ok "${name}"; else bad "${name} (message: $(tail -1 <<< "${out}" | cut -c1-120))"; fi; }
accept() { local name="$1"; shift; if run "$@" > "${H}/last.out" 2>&1; then ok "${name}"; else bad "${name} ($(tail -1 "${H}/last.out" | cut -c1-140))"; fi; }
T=design/tables/datasets_bias.tsv; SB="bash hpc/submit_bias.sh"
accept "submit: a full array is accepted" ${SB} ${T} --report "${H}/report.env"
grep -q -- '--array=50001-78480 --job-name=kn_dataset_bias ' "${H}/sbatch.log" && grep -q -- '--qos=xxlarge --time=12:00:00 --mem=16G' "${H}/sbatch.log" && ok "submit: array 50001-78480, name kn_dataset_bias, qos xxlarge, 12:00:00, the report's tier" || bad "submit: sbatch arguments"
grep -q 'KN_EXTRA_ALLOWED=,KN_BIND_RO=,KN_SUPERSEDE=' "${H}/sbatch.log" && grep -q 'KN_BIAS_LIB_SHA256=[0-9a-f]\{64\}' "${H}/sbatch.log" && ok "M1 submit: KN_EXTRA_ALLOWED, KN_BIND_RO, KN_SUPERSEDE and KN_OUT_OVERRIDE are exported empty; the library hash is exported" || bad "M1 export"
grep -q 'qos=small --time=3-00:00:00' "${H}/sbatch.log" && ok "submit: the add-hours monitor in qos small for 3 days" || bad "submit: monitor"
grep -q "NOT PRODUCTION TIMING" "${H}/last.out" && ok "A3 submit prints the report's timing note" || bad "A3 note on submit"
refuse "submit: another table" "this script submits" ${SB} design/tables/datasets.tsv --report "${H}/report.env"
refuse "submit: no report" "is required" ${SB} ${T}
sed 's/KN_VERDICT=ok/KN_VERDICT=not_ok/' "${H}/report.env" > "${H}/r_notok.env"; refuse "submit: verdict not ok" "verdict is not ok" ${SB} ${T} --report "${H}/r_notok.env"
refuse "submit: --mem without --array" "only with --array" ${SB} ${T} --report "${H}/report.env" --mem 64G
refuse "submit: --mem below the report's tier" "below the report's tier" ${SB} ${T} --report "${H}/report.env" --array 50001-50010 --mem 8G
grep -v '^KN_RATE=' "${H}/report.env" > "${H}/r_norate.env"
refuse "submit: --array outside the report's list (a report without KN_RATE)" "outside the report's list" ${SB} ${T} --report "${H}/r_norate.env" --array 50001-90000
refuse "C1 submit: --array with rows beyond the table (a report with KN_RATE)" "another rate" ${SB} ${T} --report "${H}/report.env" --array 50001-90000
# C1 (re-check S6-A2-R): a rate cut into two pieces; a rerun or the replay may span the pieces of its rate, never another rate
l1="$(awk -F'\t' 'NR == 1 { for (i = 1; i <= NF; i++) { if ($i == "rate_id") c = i; if ($i == "bias_task") t = i }; next } $c == "lit1" { print $t }' "${study}/${T}")"
l4="$(awk -F'\t' 'NR == 1 { for (i = 1; i <= NF; i++) { if ($i == "rate_id") c = i; if ($i == "bias_task") t = i }; next } $c == "lit4" { print $t }' "${study}/${T}")"
p1a="$(sed -n 1p <<< "${l1}")"; p1b="$(sed -n 2p <<< "${l1}")"; p2a="$(tail -2 <<< "${l1}" | head -1)"; p2b="$(tail -1 <<< "${l1}")"; q4="$(sed -n 1p <<< "${l4}")"
sed "s/^KN_ARRAY=.*/KN_ARRAY=${p1a}-${p1b}/" "${H}/report.env" > "${H}/r_piece1.env"; sed "s/^KN_ARRAY=.*/KN_ARRAY=${p2a}-${p2b}/" "${H}/report.env" > "${H}/r_piece2.env"
accept "C1 submit: piece 1 of a rate, its own list by default" ${SB} ${T} --report "${H}/r_piece1.env"
grep -q -- "--array=${p1a}-${p1b} " "${H}/sbatch.log" && ok "C1 submit: the default array is the report's KN_ARRAY (piece 1)" || bad "C1 default array"
accept "C1 submit: a rerun list that holds rows of both pieces (every row of the rate) is accepted with the piece-1 report" ${SB} ${T} --report "${H}/r_piece1.env" --array "${p1a},${p2a}-${p2b}" --mem 32G
grep -q -- "--array=${p1a},${p2a}-${p2b} " "${H}/sbatch.log" && ok "C1 submit: that list is the array of the job" || bad "C1 list in sbatch"
accept "C1 submit: a list of piece 2 with the piece-1 report (the replay case)" ${SB} ${T} --report "${H}/r_piece1.env" --array "${p2a}-${p2b}"
refuse "C1 submit: a row of another rate (lit4) is refused" "another rate than the report's lit1" ${SB} ${T} --report "${H}/r_piece1.env" --array "${q4}"
refuse "C1 submit: a list with one row of another rate among rows of the rate is refused" "another rate than the report's lit1" ${SB} ${T} --report "${H}/r_piece2.env" --array "${p1a},${q4}"
sed 's/^KN_RATE=.*/KN_RATE=lit9/' "${H}/report.env" > "${H}/r_badrate.env"; refuse "C1 submit: a report whose rate has no row in the table is refused" "no row of the report's rate" ${SB} ${T} --report "${H}/r_badrate.env" --array "${p1a}"
# post-maintenance variants (re-check S6-A2-R, Tao 2026-12-11): the fixed clock is moved to 12:00, inside the frozen window that ends at 18:00; the original refuses, the variant submits
d_sub="$(diff "${study}/hpc/submit_bias.sh" "${study}/hpc/submit_bias_postmaint.sh" | grep -c '^[<>]')"; d_sub_ok="$(diff "${study}/hpc/submit_bias.sh" "${study}/hpc/submit_bias_postmaint.sh" | grep -c '^> KN_MAINT_END="2026-12-11 09:30:00"$')"
[[ "${d_sub}" == 2 && "${d_sub_ok}" == 1 ]] && ok "PM hpc/submit_bias_postmaint.sh differs from submit_bias.sh by two added lines only (a comment and KN_MAINT_END=2026-12-11 09:30:00)" || bad "PM submit diff (${d_sub} lines)"
d_res="$(diff "${study}/R/kn_resources_bias.R" "${study}/R/kn_resources_bias_postmaint.R" | grep -c '^[<>]')"; d_res_ok="$(diff "${study}/R/kn_resources_bias.R" "${study}/R/kn_resources_bias_postmaint.R" | grep -c '^> KT\$maintenance\[2\] <- "2026-12-11 09:30:00"$')"
[[ "${d_res}" == 2 && "${d_res_ok}" == 1 ]] && ok "PM R/kn_resources_bias_postmaint.R differs from kn_resources_bias.R by two added lines only (a comment and KT\$maintenance[2])" || bad "PM resources diff (${d_res} lines)"
SIM_NOW="2026-12-11 12:00:00" refuse "PM the frozen bias submit refuses at 12:00 (inside its maintenance window, which ends at 18:00)" "inside the maintenance window" ${SB} ${T} --report "${H}/report.env"
SIM_NOW="2026-12-11 12:00:00" accept "PM the post-maintenance submit accepts at 12:00" bash hpc/submit_bias_postmaint.sh ${T} --report "${H}/report.env"
grep -q 'kn_dataset_bias ' "${H}/sbatch.log" && ok "PM the variant submitted an array with the same job name" || bad "PM job name"
SIM_NOW="2026-12-11 12:00:00" refuse "PM the variant keeps every other refusal (a % throttle)" "throttle" bash hpc/submit_bias_postmaint.sh ${T} --report "${H}/report.env" --array 50001-50010%5
SIM_NOW="2026-12-11 12:00:00" refuse "PM the variant keeps the C1 rate rule" "another rate than the report's lit1" bash hpc/submit_bias_postmaint.sh ${T} --report "${H}/r_piece1.env" --array "${q4}"
SIM_NOW="2026-12-11 09:00:00" refuse "PM the variant refuses before its own maintenance end (09:30)" "inside the maintenance window" bash hpc/submit_bias_postmaint.sh ${T} --report "${H}/report.env"
refuse "submit: a % throttle" "throttle" ${SB} ${T} --report "${H}/report.env" --array 50001-50010%5
refuse "submit: --final below 1000G" "only at the top tier" ${SB} ${T} --report "${H}/report.env" --array 50001-50010 --final
accept "submit: a rerun at the next tier" ${SB} ${T} --report "${H}/report.env" --array 50001-50010 --mem 32G
accept "submit: 1000G with --final" ${SB} ${T} --report "${H}/report.env" --array 50001 --mem 1000G --final
grep -q 'KN_FINAL_MEMORY=1' "${H}/sbatch.log" && ok "submit: --final exports KN_FINAL_MEMORY=1" || bad "submit: final"
sed 's/KN_EXPECTED_END=.*/KN_EXPECTED_END=2026-12-10 05:00:00/' "${H}/report.env" > "${H}/r_stale.env"; refuse "submit: a stale report" "not in the future" ${SB} ${T} --report "${H}/r_stale.env"
echo "# x" >> "${S}/R/kn_bias_lib.R"; refuse "submit: a bias file that differs from manifest_bias.tsv" "manifest does not verify" ${SB} ${T} --report "${H}/report.env"; cp "${study}/R/kn_bias_lib.R" "${S}/R/kn_bias_lib.R"
echo "# x" >> "${S}/R/kn_population_task.R"; refuse "submit: an existing file changed (the population code hash)" "an existing file changed" ${SB} ${T} --report "${H}/report.env"; cp "${study}/R/kn_population_task.R" "${S}/R/kn_population_task.R"
printf '3\t2026-12-07T11:00:00-05:00\tarray\tpopulation\tdesign/tables/pilot_populations.tsv\t1-3 of 3 tasks\tmem 4G\ttime 12:00:00\texpected_end x\tcpu_hours 1\tcode_hash 0000000000000000000000000000000000000000000000000000000000000000\treport r\n' >> "${S}/log/jobs.tsv"
accept "M2 submit: a later array of ANOTHER table (the pilot) with another hash does not block it" ${SB} ${T} --report "${H}/report.env"
mv "${S}/results/replay/populations_verdict.txt" "${H}/pv.txt"; refuse "submit: no replay verdict of the populations" "not PASS" ${SB} ${T} --report "${H}/report.env"; mv "${H}/pv.txt" "${S}/results/replay/populations_verdict.txt"
mkdir -p "${S}/results/dry_v4_populations" "${S}/results_c14"; ln -sfn "${S}/results/dry_v4_populations" "${S}/results_c14/populations"
accept "submit --c14: the fair table into the fresh root" ${SB} design/tables/datasets.tsv --report "${H}/report.env" --c14 "${S}/results_c14" --array 2,5
grep -q 'job-name=kn_dataset_bias_c14' "${H}/sbatch.log" && grep -q "KN_OUT_OVERRIDE=${S}/results_c14,KN_EXTRA_ALLOWED=${S}/results,KN_BIND_RO=${S}/results" "${H}/sbatch.log" && ok "submit --c14: KN_OUT_OVERRIDE, KN_EXTRA_ALLOWED and KN_BIND_RO (the main root, read only) are exported" || bad "submit --c14 export"
refuse "submit --c14: without a root that links the population folder" "must be a folder" ${SB} design/tables/datasets.tsv --report "${H}/report.env" --c14 "${S}/nonexistent" --array 2
refuse "array_task_bias.sh: KN_OUT_OVERRIDE is for C14 only" "for the C14 check only" env KN_KIND=dataset_bias KN_TABLE=${T} SLURM_ARRAY_TASK_ID=50001 KN_OUT_OVERRIDE=/x bash hpc/array_task_bias.sh
refuse "array_task_bias.sh: no replay in the C14 check" "no replay" env KN_KIND=dataset_c14 KN_TABLE=design/tables/datasets.tsv SLURM_ARRAY_TASK_ID=2 KN_REPLAY=1 bash hpc/array_task_bias.sh
refuse "array_task_bias.sh: an unknown kind" "unknown KN_KIND" env KN_KIND=population KN_TABLE=${T} SLURM_ARRAY_TASK_ID=1 bash hpc/array_task_bias.sh
printf '1001_[50001-60000]|PENDING\n1001_60001|RUNNING\n1001_60002|NODE_FAIL\n1001_60003|COMPLETED\n' > "${H}/sacct_out.txt"
printf '1001\t2026-12-11T19:00:00-05:00\tarray\tdataset_bias\tdesign/tables/datasets_bias.tsv\t50001-78480 of 28480 tasks\tmem 16G\n' >> "${S}/log/jobs.tsv"
out="$(run bash hpc/missing_rows_bias.sh 2>&1)"; tail -1 <<< "${out}" | grep -q '^60003-78480$' && ok "missing_rows_bias.sh: pending, running and NODE_FAIL tasks are left out (60003-78480 remain)" || bad "missing_rows: $(tail -1 <<< "${out}")"
out="$(run bash hpc/missing_rows_bias.sh lit1 2>&1)"; grep -q 'without a result' <<< "${out}" && ok "A4 missing_rows_bias.sh RATE passes --rate on" || bad "A4 missing_rows RATE"
printf '1001_[50001-6000...|PENDING\n' > "${H}/sacct_out.txt"; refuse "missing_rows_bias.sh: a cut range stops" "cannot read the task range" bash hpc/missing_rows_bias.sh
accept "replay_gate_bias.sh pick: 100 development rows" bash hpc/replay_gate_bias.sh pick
awk -F'\t' 'NR > 1 { n++; if ($NF != "development") b++ } END { exit !(n == 100 && b == 0) }' "${S}/results/replay/datasets_bias_rows.tsv" && ok "replay pick: 100 rows, all development" || bad "replay pick rows"
mv "${S}/results_c14" "${H}/results_c14_old"; accept "c14_bias.sh prepare: the fresh root, the link and the pick inside it" bash hpc/c14_bias.sh prepare
[[ -s "${S}/results_c14/c14_array.txt" && -L "${S}/results_c14/populations" && ! -e "${S}/results/c14" ]] && ok "M4 c14_array.txt is in results_c14; nothing is written into the main results root" || bad "M4 prepare files"
accept "pair_check_bias.sh sealed: prints the two integers (no results yet: 0 and 0) and writes the done file" bash hpc/pair_check_bias.sh sealed
tail -1 "${H}/last.out" | grep -q $'^0\t0$' && [[ -s "${S}/results/pair_check/sealed_pair_check_done.txt" ]] && ok "M3 the wrapper wrote sealed_pair_check_done.txt" || bad "M3 done file ($(tail -1 "${H}/last.out"))"
mkdir -p "${S}/results/datasets_bias/sealed/abm_karst"; refuse "M3 lock_sealed_bias.sh lock: refused, the pairing check compared 0 of 15,680 sealed rows" "has 15680 sealed rows" bash hpc/lock_sealed_bias.sh lock
if [[ "${runs}" == "--runs" ]]; then
  cp -R "${study}/log/C5b_V4_work/out/dry_v4final/dry_v4_populations/." "${S}/results/dry_v4_populations/"
  ch="$(run bash -c 'source hpc/env.sh; kn_rscript R/kn_code_hash_bias.R code' | tail -1)"; lh="$(run bash -c 'source hpc/env.sh; kn_rscript R/kn_code_hash_bias.R lib' | tail -1)"
  accept "array_task_bias.sh runs a bias row through kn_rscript" env KN_CODE_HASH="${ch}" KN_BIAS_LIB_SHA256="${lh}" KN_KIND=dataset_bias KN_TABLE=design/tables/dry_v4/datasets_bias.tsv SLURM_ARRAY_TASK_ID=50003 bash hpc/array_task_bias.sh
  refuse "array_task_bias.sh: a wrong library hash stops the task" "differs from the array" env KN_CODE_HASH="${ch}" KN_BIAS_LIB_SHA256=0000 KN_KIND=dataset_bias KN_TABLE=design/tables/dry_v4/datasets_bias.tsv SLURM_ARRAY_TASK_ID=50004 KN_RETRY_WINDOW=0 bash hpc/array_task_bias.sh
  ln -sfn "${S}/results/dry_v4_populations" "${S}/results_c14/dry_v4_populations"
  dh2="$(run bash -c 'source hpc/env.sh; kn_rscript R/kn_code_hash.R dataset' | tail -1)"
  accept "array_task_bias.sh runs the FAIR task of C14 into the fresh root" env KN_CODE_HASH="${dh2}" KN_KIND=dataset_c14 KN_TABLE=design/tables/dry_v4/datasets.tsv SLURM_ARRAY_TASK_ID=2 KN_OUT_OVERRIDE="${S}/results_c14" KN_EXTRA_ALLOWED="${S}/results" KN_BIND_RO="${S}/results" bash hpc/array_task_bias.sh
  [[ -s "${S}/results_c14/dry_v4_datasets/abm_karst/abm_karst__MG-J4-P2-s__S160501__lit4__T2-i1-d2.rds" ]] && ok "the C14 file is in the fresh root" || bad "C14 file"
fi
echo; echo "${npass} passed, ${nfail} failed"; [[ ${nfail} -eq 0 ]]
