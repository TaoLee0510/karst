#!/usr/bin/env bash
# l2d_a4n_fake_sbatch.sh -- the shell scripts hpc/l2d_a4n_*.sh (line L2d, amendment 4, stage 3 part a, step L2D_A4_3.1a) run end to end against a FAKE sbatch, on the Mac, in a fixture folder.
# A new test in the style of R/tests/l2d_a4c_fake_sbatch_Ver2.sh. It runs NO R (so it needs no R lock).
#   bash R/tests/l2d_a4n_fake_sbatch.sh [FIXTURE_DIR]      (default: <tmp>/l2d_a4n_fake_e2e; nothing is written into the study)
# What is real: the hpc/l2d_a4n_*.sh scripts and scripts/kn_static_check.sh. What is faked: sbatch (records its arguments and runs the job script at once), the add-hours monitor, hpc/env.sh
#   (kn_rscript records every R call and writes made-up outputs for the tables script and the count of the split-guard check; the real split-guard check runs in the R tests), the libraries, the tables.
# Exit 0 when every check below holds, 1 otherwise.
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fx="${1:-${TMPDIR:-/tmp}/l2d_a4n_fake_e2e}"; rm -rf "${fx}"; mkdir -p "${fx}/log" "${fx}/bin" "${fx}/userhome"
fx="$(cd "${fx}" && pwd -P)"
sha() { shasum -a 256 "$@"; }
sha1() { sha "$1" | awk '{ print $1 }'; }
fails=0; n_ok=0
ok() { if eval "$1"; then echo "PASS $2"; n_ok=$((n_ok + 1)); else echo "FAIL $2"; fails=$((fails + 1)); fi; }
files=(R/kn_l2d_a4n_settings.R R/kn_l2d_a4n_task_common.R R/kn_l2d_a4n_tables.R R/kn_l2d_a4n_population_task.R R/kn_l2d_a4n_dataset_task.R R/kn_l2d_a4n_truth_task.R R/kn_l2d_a4n_qualify.R
       R/kn_l2d_a4n_complete.R R/kn_l2d_a4n_count_gate.R R/kn_l2d_cpl_landscape.R R/kn_split_guard_check.R scripts/kn_static_check.sh
       hpc/l2d_a4n_settings.sh hpc/l2d_a4n_gate.sh hpc/l2d_a4n_submit.sh hpc/l2d_a4n_array_task.sh hpc/l2d_a4n_job_submit.sh hpc/l2d_a4n_job.sh)
for p in "${files[@]}"; do mkdir -p "${fx}/$(dirname "${p}")"; cp -p "${here}/${p}" "${fx}/${p}" || exit 1; done
mkdir -p "${fx}/isolation" "${fx}/design/tables"; cp "${here}/isolation/SEALED.tsv" "${fx}/isolation/SEALED.tsv"
for f in observation_designs.tsv t0_active_set_v4.tsv t0_candidates.tsv populations.tsv datasets.tsv datasets_bias.tsv landscapes.tsv; do echo "made up ${f}" > "${fx}/design/tables/${f}"; done
for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_measure; do mkdir -p "${fx}/${d}"; echo "made up ${d}" > "${fx}/${d}/BUILD.tsv"; done
mkdir -p "${fx}/results_hpc/l2d/l2d_cpl_20261220/tables"; echo "made up stage C" > "${fx}/results_hpc/l2d/l2d_cpl_20261220/tables/l2d_cpl_landscapes.tsv"
# ---- the fake environment
cat > "${fx}/hpc/env.sh" <<'EOF'
KN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"; KN_OUT="${KN_DIR}/results"; KN_EXCLUDE=none
kn_load_hpc() { :; }; kn_verify_sif() { :; }
kn_rscript() {
  echo "kn_rscript $* | CPL=${APPTAINERENV_KN_CPL_CODE:-} POP=${APPTAINERENV_KN_L2D_CPL_POPULATIONS:-} DS=${APPTAINERENV_KN_L2D_CPL_DATASETS:-} TRUTH=${APPTAINERENV_KN_L2D_CPL_TRUTH:-} QUAL=${APPTAINERENV_KN_L2D_CPL_QUAL:-} KNLIB=${KN_LIB:-} OFFSET=${APPTAINERENV_KN_ARRAY_OFFSET:-} TIER=${APPTAINERENV_KN_MEM_TIER:-}" >> "${KN_DIR}/rscript_calls.txt"
  [[ ! -f "${KN_DIR}/r_fails" || "$1" != R/kn_l2d_a4n_* ]] || return "$(cat "${KN_DIR}/r_fails")"   # only the stage's own scripts fail, not the submission's checks
  case "$1" in
    R/kn_split_guard_check.R) shift; echo "kn_split_guard_check: scanned $# R file(s)" ;;
    R/kn_run2_arrays.R) if [[ -f "${KN_DIR}/other_pieces" ]]; then printf '0\t1,2\t2\n'; else printf '0\t%s\t%s\n' "$2" "$(local IFS=,; for p in $2; do if [[ "$p" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "$p"; fi; done | wc -l | tr -d ' ')"; fi ;;
    R/kn_l2d_a4n_tables.R)
      mkdir -p "${KN_DIR}/$2"
      if [[ "${3:-}" == --seeds-only ]]; then echo seeds > "${KN_DIR}/$2/l2d_a4n_seed_check.tsv"; return 0; fi
      for f in l2d_a4n_landscapes.tsv l2d_a4n_populations.tsv l2d_a4n_record_days.tsv l2d_a4n_datasets.tsv l2d_a4n_seed_check.tsv l2d_a4n_selection.tsv observation_designs.tsv; do echo "made up ${f}" > "${KN_DIR}/$2/${f}"; done
      { printf 'table\trows\tsha256\n'; for f in l2d_a4n_landscapes.tsv:100 l2d_a4n_populations.tsv:100 l2d_a4n_datasets.tsv:900; do printf '%s\t%s\t%s\n' "${f%:*}" "${f#*:}" "$(shasum -a 256 "${KN_DIR}/$2/${f%:*}" | awk '{ print $1 }')"; done; } > "${KN_DIR}/$2/l2d_a4n_manifest.tsv" ;;
    *) : ;;
  esac
}
EOF
cat > "${fx}/bin/sbatch" <<'EOF'
#!/usr/bin/env bash
fxd="$(cd "$(dirname "$0")/.." && pwd -P)"; n=$(( $(cat "${fxd}/jobid.txt" 2>/dev/null || echo 1000) + 1 )); echo "${n}" > "${fxd}/jobid.txt"
echo "sbatch $*" >> "${fxd}/sbatch_calls.txt"
exp=""; script=""; array=""; name=""
for a in "$@"; do case "$a" in --export=*) exp="${a#--export=}" ;; --array=*) array="${a#--array=}" ;; --job-name=*) name="${a#--job-name=}" ;; --*) ;; *) [[ -z "$script" ]] && script="$a" ;; esac; done
if [[ "$script" == */submit_hourly_add_hours.sh ]]; then [[ -f "${fxd}/monitor_fails" ]] && exit 1; echo "${n}"; exit 0; fi
export -p | grep -E "^declare -x (KN_A4N|KN_TABLE|KN_ARRAY|KN_MEM|KN_FINAL|KN_L2D|KN_SUPERSEDE)" > "${fxd}/jobexport_${n}" || true
( cd "${fxd}"; export SLURM_SUBMIT_DIR="${fxd}" SLURM_JOB_ID="${n}"; [[ -n "${array}" ]] && export SLURM_ARRAY_TASK_ID=1 SLURM_ARRAY_JOB_ID="${n}"
  "${BASH_BIN}" "${script}" > "${fxd}/job_${n}_${name}.out" 2> "${fxd}/job_${n}_${name}.err"; echo "$?" > "${fxd}/job_${n}_${name}.exit" )
echo "${n}"
EOF
printf '#!/usr/bin/env bash\nshasum -a 256 "$@"\n' > "${fx}/bin/sha256sum"; chmod +x "${fx}/bin/"*
printf '#!/usr/bin/env bash\n:\n' > "${fx}/userhome/submit_hourly_add_hours.sh"
export PATH="${fx}/bin:${PATH}" HOME="${fx}/userhome" BASH_BIN="${BASH}"
unset KN_SUPERSEDE SLURM_JOB_ID SLURM_SUBMIT_DIR
cd "${fx}"
lab=l2d_a4new_20261224; rd="results_hpc/l2d/${lab}"; t="${rd}/tables"; P="${rd}/protocol_sha256_data.txt"
list=results_local/l2d_a4_dev/code_set_a4n_data_v1.txt; gatef=log/gate_l2d_a4_new_data.txt
mkdir -p "$(dirname "${list}")"
relist() { local p; for p in "${files[@]}" hpc/env.sh; do printf '%s  %s\n' "$(sha1 "${p}")" "${p}"; done > "${list}"; }
gate() { printf 'PASS\nlabel=%s\ncode_list_sha256=%s\n' "${1:-${lab}}" "$(sha1 "${list}")" > "${gatef}"; }
relist
calls() { rm -f sbatch_calls.txt rscript_calls.txt job_*; }
run() { local s="$1"; shift; out="$("${BASH}" "hpc/${s}" "$@" 2>&1)"; st=$?; }
J() { calls; run l2d_a4n_job_submit.sh "$@"; }
A() { calls; run l2d_a4n_submit.sh "$@"; }
jx() { cat job_*_"$1".exit 2>/dev/null || echo none; }
jo() { cat job_*_"$1".out job_*_"$1".err 2>/dev/null; }
refused() { ok '[[ ${st} -ne 0 && "${out}" == *"'"$1"'"* && ! -s sbatch_calls.txt ]]' "$2 (exit ${st})"; [[ ${st} -ne 0 && "${out}" == *"$1"* ]] || echo "${out}" | tail -5; }
jb=(--label "${lab}" --estimate fake)
ab=(--label "${lab}" --array 1-3 --mem 8G --estimate fake)

echo "== A. the seed check needs no gate"
J seeds "${jb[@]}"
ok '[[ ${st} -eq 0 && $(jx kn2_l2d_a4n_seeds) == 0 && -f ${rd}/seed_check/l2d_a4n_seed_check.tsv ]]' "A1 seeds runs without a gate and without a protocol file"
[[ ${st} -eq 0 ]] || echo "${out}" | tail -8
ok 'grep -q "^kn_rscript R/kn_l2d_a4n_tables.R ${rd}/seed_check --seeds-only " rscript_calls.txt' "A2 its R call"
ok 'grep -q -- "--parsable --qos=xxlarge --time=03:00:00 --mem=16G .*--job-name=kn2_l2d_a4n_seeds .*--export=ALL " sbatch_calls.txt' "A3 qos xxlarge, --export=ALL"
ok '[[ $(grep -c -- "--qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE .*submit_hourly_add_hours.sh [0-9]* 3" sbatch_calls.txt) == 1 ]]' "A4 one add-hours monitor, qos small, 3 days"
J seeds "${jb[@]}"; refused "exists" "A5 an existing seed check is refused"

echo "== B. the gate"
rm -rf "${rd}"
J tables "${jb[@]}"; refused "is missing or has fewer than three lines" "B1 no gate file: no tables job"
gate l2d_a4new_20261225; J tables "${jb[@]}"; refused "line 2 of" "B2 a gate for another label"
gate; sed -i.bak '1s/PASS/FAIL/' "${gatef}"; J tables "${jb[@]}"; refused "line 1 of" "B3 a gate that does not say PASS"
printf 'PASS\nlabel=%s\ncode_list_sha256=%064d\n' "${lab}" 1 > "${gatef}"; J tables "${jb[@]}"; refused "line 3 of" "B4 a gate for another code list"
gate; cp R/kn_l2d_a4n_tables.R keep.R; echo "# changed" >> R/kn_l2d_a4n_tables.R; J tables "${jb[@]}"; refused "differs from the audited sha256" "B5 a file of the code list changed"
cp keep.R R/kn_l2d_a4n_tables.R
mv "${list}" list.keep; : > "${list}"; J tables "${jb[@]}"; refused "missing or empty" "B6 an empty code list"; mv list.keep "${list}"
J tables "${jb[@]}" --dry-run; ok '[[ ${st} -eq 0 && ! -s sbatch_calls.txt && "${out}" == *"dry run"* ]]' "B7 --dry-run with the gate: nothing submitted"
rm "${gatef}"; J tables "${jb[@]}" --dry-run; ok '[[ ${st} -eq 0 && ! -s sbatch_calls.txt ]]' "B8 --dry-run needs no gate"; gate

echo "== C. refusals"
for l in l2d_cpl_20261220 l2d_a4cpl_20261223 l2d_20261217b l2d_s3_20261218 l2d_a4new_2026122 l2d_a4new_20261224x; do
  J seeds --label "${l}" --estimate fake; refused "--label must be" "C1 the label ${l} is refused (job)"
  A population --label "${l}" --array 1-3 --mem 8G --estimate fake; refused "--label must be" "C2 the label ${l} is refused (array)"
done
J tables "${jb[@]}" --time 12:00:01; refused "above 12:00:00" "C3 12:00:01 (job)"
A population "${ab[@]}" --time 13:00:00; refused "above 12:00:00" "C4 13 hours (array)"
export KN_SUPERSEDE=1
J tables "${jb[@]}"; refused "KN_SUPERSEDE" "C5 KN_SUPERSEDE (job)"
A population "${ab[@]}"; refused "KN_SUPERSEDE" "C6 KN_SUPERSEDE (array)"
unset KN_SUPERSEDE
J tables "${jb[@]}" --supersede; refused "not an option" "C7 --supersede"
A population --label "${lab}" --array 1-3%2 --mem 8G --estimate fake; refused "throttle" "C8 a throttle"
J tables --label "${lab}"; refused "--estimate TEXT is required" "C9 no estimate"
J tables "${jb[@]}" --mem 7G; refused "not a tier" "C10 a memory that is no tier"
A population "${ab[@]}"; refused "the task table is missing" "C11 no array before the tables job"

echo "== D. the tables job makes the protocol file"
J tables "${jb[@]}"
ok '[[ ${st} -eq 0 && $(jx kn2_l2d_a4n_tables) == 0 && -s ${P} ]]' "D1 the tables job runs and makes the protocol file"
[[ $(jx kn2_l2d_a4n_tables) == 0 ]] || jo kn2_l2d_a4n_tables | tail -8
for p in "${list}" hpc/l2d_a4n_job.sh R/kn_l2d_a4n_tables.R design/tables/observation_designs.tsv isolation/SEALED.tsv results_hpc/l2d/l2d_cpl_20261220/tables/l2d_cpl_landscapes.tsv "${t}/l2d_a4n_datasets.tsv" "${t}/l2d_a4n_landscapes.tsv" lib_l2d_cpl_rvsim/BUILD.tsv lib_l2d_cpl_code/BUILD.tsv lib_l2d_cpl_measure/BUILD.tsv; do
  ok 'grep -qF "  ${p}" "${P}"' "D2 the protocol file names ${p}"
done
ok '! grep -q "L2D_hpc\|jobs.tsv" "${P}" && grep -q "kn2_l2d_a4n_tables" log/L2D_hpc_estimates.md' "D3 the estimate line is written before the submission"
J tables "${jb[@]}"; refused "exists" "D4 the tables are never overwritten"

echo "== E. arrays"
A population "${ab[@]}" --dry-run; ok '[[ ${st} -eq 0 && ! -s sbatch_calls.txt ]]' "E1 --dry-run of an array"
A population --label "${lab}" --array 1-101 --mem 8G --estimate fake; refused "beyond the 100 rows" "E2 a task beyond the manifest's rows"
for k in "population pop populations populations" "dataset ds datasets datasets" "truth truth datasets truths" "qual qual landscapes qual"; do
  read -r kind short tab sub <<< "${k}"
  A "${kind}" "${ab[@]}"
  ok '[[ ${st} -eq 0 && $(jx kn2_l2d_a4n_${short}_arr) == 0 && $(grep -c -- "--qos=small" sbatch_calls.txt) == 1 ]]' "E3 ${kind}: submitted, one monitor, the task exits 0"
  [[ ${st} -eq 0 && $(jx kn2_l2d_a4n_${short}_arr) == 0 ]] || { echo "${out}" | tail -5; jo kn2_l2d_a4n_${short}_arr | tail -5; }
  ok 'grep -q -- "--qos=xxlarge --time=.* --mem=8G .*--array=1-3 .*--job-name=kn2_l2d_a4n_${short}_arr .*--export=ALL " sbatch_calls.txt && ! grep -q -- "--export=ALL,KN" sbatch_calls.txt' "E4 ${kind}: xxlarge; no value in --export"
  script="R/kn_l2d_a4n_${kind}_task.R ${t}/l2d_a4n_${tab}.tsv 1"; [[ "${kind}" == qual ]] && script="R/kn_l2d_a4n_qualify.R task ${t}/l2d_a4n_${tab}.tsv 1"
  ok 'grep -q "kn_rscript ${script} | CPL=${fx}/lib_l2d_cpl_code POP=${fx}/${rd}/populations DS=${fx}/${rd}/datasets TRUTH=${fx}/${rd}/truths QUAL=${fx}/${rd}/qual KNLIB=${fx}/lib_l2d_cpl_rvsim OFFSET=0 TIER=8G" rscript_calls.txt' "E5 ${kind}: its R call and roots"
done
touch other_pieces; A population "${ab[@]}"; refused "pieces" "E6 array pieces that are not the tasks asked for"; rm other_pieces
echo 4 > r_fails; A population --label "${lab}" --array 1 --mem 1000G --estimate fake --final; ok '[[ $(jx kn2_l2d_a4n_pop_arr) == 4 && -s ${rd}/failed/final_memory_failed.tsv ]]' "E7 out of memory at the top tier with --final: a failed row, the exit code kept"; rm r_fails
A population "${ab[@]}" --final; refused "--final only" "E8 --final below 1000G"
touch monitor_fails; A population "${ab[@]}"; ok '[[ ${st} -eq 3 && "${out}" == *"monitor"*"NOT submitted"* ]]' "E9 a failed monitor: exit 3 with the command to submit it"; rm monitor_fails

echo "== F. the single jobs after the arrays"
mv "${rd}/qual" qual.keep; J qualsum "${jb[@]}"; refused "is missing (run the tables job and the qual array first)" "F0 no qualsum without the qual results folder"; mv qual.keep "${rd}/qual"
J qualsum "${jb[@]}"; ok '[[ ${st} -eq 0 && $(jx kn2_l2d_a4n_qualsum) == 0 ]]' "F1 qualsum"; [[ $(jx kn2_l2d_a4n_qualsum) == 0 ]] || { echo "${out}" | tail -5; jo kn2_l2d_a4n_qualsum | tail -5; }
ok 'grep -q "kn_rscript R/kn_l2d_a4n_qualify.R summary ${t}/l2d_a4n_landscapes.tsv --root ${rd}/qual --out ${rd}/qual_summary --verdict log/L2d_a4/gate_qual_${lab}.txt " rscript_calls.txt' "F2 its R call"
J countgate "${jb[@]}"; refused "completeness verdict" "F3 no count gate before a PASS of the completeness check"
J complete "${jb[@]}"; ok '[[ ${st} -eq 0 && $(jx kn2_l2d_a4n_complete) == 0 ]] && grep -q "kn_rscript R/kn_l2d_a4n_complete.R ${rd} " rscript_calls.txt' "F4 complete"
mkdir -p "${rd}/checks"; echo FAIL > "${rd}/checks/completeness_verdict.txt"
J countgate "${jb[@]}"; refused "completeness verdict" "F5 a FAIL of the completeness check"
J countgate "${jb[@]}" --after 5; ok '[[ $(jx kn2_l2d_a4n_countgate) != 0 ]] && ! grep -q "^kn_rscript R/kn_l2d_a4n_count_gate.R" rscript_calls.txt 2>/dev/null' "F6 with --after the job itself still refuses a FAIL"
echo PASS > "${rd}/checks/completeness_verdict.txt"
J countgate "${jb[@]}"; ok '[[ ${st} -eq 0 && $(jx kn2_l2d_a4n_countgate) == 0 ]] && grep -q "kn_rscript R/kn_l2d_a4n_count_gate.R ${rd} " rscript_calls.txt' "F7 count gate"
echo 1 > r_fails; J countgate "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_countgate) == 1 ]]' "F8 a stop of the R script is exit 1 of the job"; rm r_fails
J complete "${jb[@]}"; refused "exists" "F9 an existing completeness output is refused"
mkdir -p "${rd}/count_gate"; J countgate "${jb[@]}"; refused "exists" "F10 an existing count gate output is refused"

echo "== G. the protocol file and the gate in jobs and tasks"
cp "${t}/l2d_a4n_datasets.tsv" keep.tsv; echo changed >> "${t}/l2d_a4n_datasets.tsv"
A population "${ab[@]}"; refused "missing or changed" "G1 a table changed after the protocol file (array)"
J qualsum "${jb[@]}"; refused "missing or changed" "G2 the same (job)"
cp keep.tsv "${t}/l2d_a4n_datasets.tsv"
cp lib_l2d_cpl_rvsim/BUILD.tsv keep.lib; echo changed >> lib_l2d_cpl_rvsim/BUILD.tsv; A population "${ab[@]}"; refused "missing or changed" "G3 a library file changed"; cp keep.lib lib_l2d_cpl_rvsim/BUILD.tsv
mv "${P}" P.keep; A population "${ab[@]}"; refused "is missing (the tables job makes it)" "G4 no protocol file"; mv P.keep "${P}"
# the task itself: the job script run directly, as Slurm would
task() { ( cd "${fx}"; export SLURM_SUBMIT_DIR="${fx}" SLURM_JOB_ID=9 SLURM_ARRAY_TASK_ID=1 KN_A4N_KIND=population KN_TABLE="${t}/l2d_a4n_populations.tsv" KN_L2D_LABEL="${lab}" KN_A4N_PROTOCOL_SHA="${1}" KN_ARRAY_OFFSET=0; "${BASH}" hpc/l2d_a4n_array_task.sh 2>&1 ); }
rm -f rscript_calls.txt; out="$(task "$(sha1 "${P}")")"; st=$?; ok '[[ ${st} -eq 0 ]] && grep -q population_task rscript_calls.txt' "G5 a task with the right protocol sha256 runs"
rm -f rscript_calls.txt; out="$(task "$(printf '%064d' 1)")"; st=$?; ok '[[ ${st} -ne 0 && "${out}" == *"is not the protocol file of this submission"* && ! -f rscript_calls.txt ]]' "G6 a task with another protocol sha256 stops before R"
rm "${gatef}"; out="$(task "$(sha1 "${P}")")"; st=$?; ok '[[ ${st} -ne 0 && "${out}" == *"refused"* && ! -f rscript_calls.txt ]]' "G7 a task without the gate stops before R"; gate
echo "# changed" >> R/kn_l2d_a4n_population_task.R; out="$(task "$(sha1 "${P}")")"; st=$?; ok '[[ ${st} -ne 0 && "${out}" == *"differs from the audited sha256"* && ! -f rscript_calls.txt ]]' "G8 a task with a changed code file stops before R"
echo
echo "l2d_a4n_fake_sbatch: ${n_ok} passed, ${fails} failed"
[[ ${fails} -eq 0 ]]
