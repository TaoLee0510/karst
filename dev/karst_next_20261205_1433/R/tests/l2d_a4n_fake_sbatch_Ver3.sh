#!/usr/bin/env bash
# L2D-A4n fix2: R/tests/l2d_a4n_fake_sbatch_Ver3.sh is a new version of R/tests/l2d_a4n_fake_sbatch_Ver2.sh (sha256 3f4ad8b8d156096886f9e2991ce752253dfc9c9d93cb2b53d31e1a0c875e03fb), which is unchanged. Changed and new lines carry `L2D-A4n fix2`.
# L2D-A4n fix2: no made-up t0_candidates.tsv (the fixture holds exactly the design files that exist); section I; the fake knows R/kn_l2d_a4n_t0_source.R and a failing image check.
# L2D-A4n fix1: R/tests/l2d_a4n_fake_sbatch_Ver2.sh is a new version of R/tests/l2d_a4n_fake_sbatch.sh (sha256 64b2579fc4780d7b9605b31c76242fc132aa9e1bfd5ba45a8bff68e72234ecd1), which is unchanged.
# l2d_a4n_fake_sbatch.sh -- the shell scripts hpc/l2d_a4n_*.sh (line L2d, amendment 4, stage 3 part a, step L2D_A4_3.1a) run end to end against a FAKE sbatch, on the Mac, in a fixture folder.
# A new test in the style of R/tests/l2d_a4c_fake_sbatch_Ver2.sh. It runs NO R (so it needs no R lock).
#   [VER=""] bash R/tests/l2d_a4n_fake_sbatch_Ver3.sh [FIXTURE_DIR]   (default: <tmp>/l2d_a4n_fake_e2e; nothing is written into the study)   # L2D-A4n fix1   # L2D-A4n fix2
#   VER="" runs the first version of the shell scripts, to show that the new checks fail on it (default VER=_Ver3; VER=_Ver2 runs the first fix round)   # L2D-A4n fix1   # L2D-A4n fix2
# What is real: the hpc/l2d_a4n_*.sh scripts and scripts/kn_static_check.sh. What is faked: sbatch (records its arguments and runs the job script at once), the add-hours monitor, hpc/env.sh
#   (kn_rscript records every R call and writes made-up outputs for the tables script and the count of the split-guard check; the real split-guard check runs in the R tests), the libraries, the tables.
# Exit 0 when every check below holds, 1 otherwise.
set -u
V="${VER-_Ver3}"   # the suffix of the scripts under test   # L2D-A4n fix1   # L2D-A4n fix2
RV="${V/_Ver3/_Ver2}"   # the suffix of the R scripts of the fix round: unchanged in the second one   # L2D-A4n fix2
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
files+=(R/kn_l2d_a4n_settings_Ver2.R R/kn_l2d_a4n_qualify_Ver2.R R/kn_l2d_a4n_complete_Ver2.R R/kn_l2d_a4n_count_gate_Ver2.R   # L2D-A4n fix1
        hpc/l2d_a4n_settings_Ver2.sh hpc/l2d_a4n_gate_Ver2.sh hpc/l2d_a4n_submit_Ver2.sh hpc/l2d_a4n_array_task_Ver2.sh hpc/l2d_a4n_job_submit_Ver2.sh hpc/l2d_a4n_job_Ver2.sh)   # L2D-A4n fix1
files+=(R/kn_l2d_a4n_t0_source.R hpc/l2d_a4n_settings_Ver3.sh hpc/l2d_a4n_gate_Ver3.sh hpc/l2d_a4n_submit_Ver3.sh hpc/l2d_a4n_array_task_Ver3.sh hpc/l2d_a4n_job_submit_Ver3.sh hpc/l2d_a4n_job_Ver3.sh)   # L2D-A4n fix2
nd=8; second=2; [[ "${V}" != _Ver3 ]] || { nd=7; second=4; }   # design files of the protocol list; the number of the second complete job's attempt (from _Ver3 on the shell claims one too)   # L2D-A4n fix2
for p in "${files[@]}"; do mkdir -p "${fx}/$(dirname "${p}")"; cp -p "${here}/${p}" "${fx}/${p}" || exit 1; done
mkdir -p "${fx}/isolation" "${fx}/design/tables"; cp "${here}/isolation/SEALED.tsv" "${fx}/isolation/SEALED.tsv"
for f in observation_designs.tsv t0_active_set_v4.tsv populations.tsv datasets.tsv datasets_bias.tsv landscapes.tsv; do echo "made up ${f}" > "${fx}/design/tables/${f}"; done   # L2D-A4n fix2
for d in lib_l2d_cpl_code lib_l2d_cpl_rvsim lib_l2d_cpl_measure; do mkdir -p "${fx}/${d}"; echo "made up ${d}" > "${fx}/${d}/BUILD.tsv"; done
mkdir -p "${fx}/results_hpc/l2d/l2d_cpl_20261220/tables"; echo "made up stage C" > "${fx}/results_hpc/l2d/l2d_cpl_20261220/tables/l2d_cpl_landscapes.tsv"
# ---- the fake environment
cat > "${fx}/hpc/env.sh" <<'EOF'
KN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"; KN_OUT="${KN_DIR}/results"; KN_EXCLUDE=none
kn_load_hpc() { :; }; kn_verify_sif() { [[ ! -f "${KN_DIR}/sif_fails" ]]; }   # L2D-A4n fix2
kn_rscript() {
  echo "kn_rscript $* | CPL=${APPTAINERENV_KN_CPL_CODE:-} POP=${APPTAINERENV_KN_L2D_CPL_POPULATIONS:-} DS=${APPTAINERENV_KN_L2D_CPL_DATASETS:-} TRUTH=${APPTAINERENV_KN_L2D_CPL_TRUTH:-} QUAL=${APPTAINERENV_KN_L2D_CPL_QUAL:-} KNLIB=${KN_LIB:-} OFFSET=${APPTAINERENV_KN_ARRAY_OFFSET:-} TIER=${APPTAINERENV_KN_MEM_TIER:-}" >> "${KN_DIR}/rscript_calls.txt"
  [[ ! -f "${KN_DIR}/r_says" || "$1" != R/kn_l2d_a4n_* || "$1" == R/kn_l2d_a4n_t0_source.R ]] || cat "${KN_DIR}/r_says" >&2   # L2D-A4n fix1   # L2D-A4n fix2
  [[ ! -f "${KN_DIR}/r_fails" || "$1" != R/kn_l2d_a4n_* || "$1" == R/kn_l2d_a4n_t0_source.R ]] || return "$(cat "${KN_DIR}/r_fails")"   # only the stage's own scripts fail, not the submission's checks   # L2D-A4n fix2
  case "$1" in
    R/kn_split_guard_check.R) shift; echo "kn_split_guard_check: scanned $# R file(s)" ;;
    R/kn_run2_arrays.R) if [[ -f "${KN_DIR}/other_pieces" ]]; then printf '0\t1,2\t2\n'; else printf '0\t%s\t%s\n' "$2" "$(local IFS=,; for p in $2; do if [[ "$p" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "$p"; fi; done | wc -l | tr -d ' ')"; fi ;;
    R/kn_l2d_a4n_t0_source.R) [[ ! -f "${KN_DIR}/t0_fails" ]] || { echo "refused: made up" >&2; return 1; }; echo "t0 candidates of the design reader: built-in constants (fake)" ;;   # L2D-A4n fix2
    R/kn_l2d_a4n_tables.R)
      mkdir -p "${KN_DIR}/$2"
      if [[ "${3:-}" == --seeds-only ]]; then echo seeds > "${KN_DIR}/$2/l2d_a4n_seed_check.tsv"; return 0; fi
      for f in l2d_a4n_landscapes.tsv l2d_a4n_populations.tsv l2d_a4n_record_days.tsv l2d_a4n_datasets.tsv l2d_a4n_seed_check.tsv l2d_a4n_selection.tsv observation_designs.tsv; do echo "made up ${f}" > "${KN_DIR}/$2/${f}"; done
      { printf 'table\trows\tsha256\n'; for f in l2d_a4n_landscapes.tsv:100 l2d_a4n_populations.tsv:100 l2d_a4n_datasets.tsv:900; do printf '%s\t%s\t%s\n' "${f%:*}" "${f#*:}" "$(shasum -a 256 "${KN_DIR}/$2/${f%:*}" | awk '{ print $1 }')"; done; } > "${KN_DIR}/$2/l2d_a4n_manifest.tsv" ;;
    R/kn_l2d_a4n_complete_Ver2.R) n=1; while [[ -e "${KN_DIR}/$2/checks/attempt_00${n}" ]]; do n=$((n + 1)); done   # L2D-A4n fix1
      mkdir -p "${KN_DIR}/$2/checks/attempt_00${n}"; printf 'PASS\nstage main\n' > "${KN_DIR}/$2/checks/attempt_00${n}/completeness_verdict.txt" ;;   # L2D-A4n fix1
    R/kn_l2d_a4n_complete.R) [[ ! -e "${KN_DIR}/$2/checks" ]] || return 1; mkdir -p "${KN_DIR}/$2/checks"; echo PASS > "${KN_DIR}/$2/checks/completeness_verdict.txt" ;;   # L2D-A4n fix1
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
[[ -z "${V}" ]] || list="results_local/l2d_a4_dev/code_set_a4n_data_v${V#_Ver}.txt"   # L2D-A4n fix1   # L2D-A4n fix2
mkdir -p "$(dirname "${list}")"
relist() { local p; for p in "${files[@]}" hpc/env.sh; do printf '%s  %s\n' "$(sha1 "${p}")" "${p}"; done > "${list}"; }
gate() { printf 'PASS\nlabel=%s\ncode_list_sha256=%s\n' "${1:-${lab}}" "$(sha1 "${list}")" > "${gatef}"; }
relist
calls() { rm -f sbatch_calls.txt rscript_calls.txt job_*; }
run() { local s="$1"; shift; out="$("${BASH}" "hpc/${s%.sh}${V}.sh" "$@" 2>&1)"; st=$?; }   # L2D-A4n fix1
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
for p in "${list}" "hpc/l2d_a4n_job${V}.sh" R/kn_l2d_a4n_tables.R design/tables/observation_designs.tsv isolation/SEALED.tsv results_hpc/l2d/l2d_cpl_20261220/tables/l2d_cpl_landscapes.tsv "${t}/l2d_a4n_datasets.tsv" "${t}/l2d_a4n_landscapes.tsv" lib_l2d_cpl_rvsim/BUILD.tsv lib_l2d_cpl_code/BUILD.tsv lib_l2d_cpl_measure/BUILD.tsv; do   # L2D-A4n fix1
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
  script="R/kn_l2d_a4n_${kind}_task.R ${t}/l2d_a4n_${tab}.tsv 1"; [[ "${kind}" == qual ]] && script="R/kn_l2d_a4n_qualify${RV}.R task ${t}/l2d_a4n_${tab}.tsv 1"   # L2D-A4n fix1   # L2D-A4n fix2
  ok 'grep -q "kn_rscript ${script} | CPL=${fx}/lib_l2d_cpl_code POP=${fx}/${rd}/populations DS=${fx}/${rd}/datasets TRUTH=${fx}/${rd}/truths QUAL=${fx}/${rd}/qual KNLIB=${fx}/lib_l2d_cpl_rvsim OFFSET=0 TIER=8G" rscript_calls.txt' "E5 ${kind}: its R call and roots"
done
touch other_pieces; A population "${ab[@]}"; refused "pieces" "E6 array pieces that are not the tasks asked for"; rm other_pieces
echo 4 > r_fails; A population --label "${lab}" --array 1 --mem 1000G --estimate fake --final; ok '[[ $(jx kn2_l2d_a4n_pop_arr) == 4 && -s ${rd}/failed/final_memory_failed.tsv ]]' "E7 out of memory at the top tier with --final: a failed row, the exit code kept"; rm r_fails
A population "${ab[@]}" --final; refused "--final only" "E8 --final below 1000G"
touch monitor_fails; A population "${ab[@]}"; ok '[[ ${st} -eq 3 && "${out}" == *"monitor"*"NOT submitted"* ]]' "E9 a failed monitor: exit 3 with the command to submit it"; rm monitor_fails

echo "== F. the single jobs after the arrays"
last() { cat job_*_"$1".out 2>/dev/null | tail -n 1; }   # L2D-A4n fix1
att() { mkdir -p "${rd}/checks/attempt_00$1"; printf '%s\nstage %s\n' "$2" "${3:-main}" > "${rd}/checks/attempt_00$1/completeness_verdict.txt"   # L2D-A4n fix1
        [[ -n "${V}" ]] || { mkdir -p "${rd}/checks"; echo "$2" > "${rd}/checks/completeness_verdict.txt"; }; }   # the first version reads the flat file   # L2D-A4n fix1
mv "${rd}/qual" qual.keep; J qualsum "${jb[@]}"; refused "is missing (run the tables job and the qual array first)" "F0 no qualsum without the qual results folder"; mv qual.keep "${rd}/qual"
J qualsum "${jb[@]}"; ok '[[ ${st} -eq 0 && $(jx kn2_l2d_a4n_qualsum) == 0 ]]' "F1 qualsum"; [[ $(jx kn2_l2d_a4n_qualsum) == 0 ]] || { echo "${out}" | tail -5; jo kn2_l2d_a4n_qualsum | tail -5; }
ok 'grep -q "kn_rscript R/kn_l2d_a4n_qualify${RV}.R summary ${t}/l2d_a4n_landscapes.tsv --root ${rd}/qual --out ${rd}/qual_summary --verdict log/L2d_a4/gate_qual_${lab}.txt " rscript_calls.txt' "F2 its R call"   # L2D-A4n fix1   # L2D-A4n fix2
J countgate "${jb[@]}"; refused "completeness verdict" "F3 no count gate before a PASS of the completeness check"   # L2D-A4n fix1
J complete "${jb[@]}"; ok '[[ ${st} -eq 0 && $(jx kn2_l2d_a4n_complete) == 0 ]] && grep -q "kn_rscript R/kn_l2d_a4n_complete${RV}.R ${rd} " rscript_calls.txt' "F4 complete"   # L2D-A4n fix1   # L2D-A4n fix2
J complete "${jb[@]}"; ok '[[ ${st} -eq 0 && $(jx kn2_l2d_a4n_complete) == 0 && -d ${rd}/checks/attempt_00${second} ]]' "F4b completeness can be repeated: a second attempt is submitted and runs"   # L2D-A4n fix1   # L2D-A4n fix2
rm -rf "${rd}/checks"; att 1 FAIL   # L2D-A4n fix1
J countgate "${jb[@]}"; refused "completeness verdict" "F5 a FAIL of the completeness check"   # L2D-A4n fix1
J countgate "${jb[@]}" --after 5; ok '[[ $(jx kn2_l2d_a4n_countgate) == 1 ]] && ! grep -q "^kn_rscript R/kn_l2d_a4n_count_gate" rscript_calls.txt 2>/dev/null' "F6 with --after the job itself still refuses a FAIL"   # L2D-A4n fix1
rm -rf "${rd}/checks"; att 1 PASS; att 2 FAIL   # L2D-A4n fix1
J countgate "${jb[@]}"; refused "completeness verdict" "F6b an older PASS followed by a FAIL is refused"   # L2D-A4n fix1
rm -rf "${rd}/checks"; att 1 PASS; mkdir -p "${rd}/checks/attempt_002"   # L2D-A4n fix1
J countgate "${jb[@]}"; refused "completeness verdict" "F6c a newer attempt without a verdict is refused"   # L2D-A4n fix1
rm -rf "${rd}/checks"; att 1 PASS first   # L2D-A4n fix1
J countgate "${jb[@]}"; refused "completeness verdict" "F6d a PASS of the first stage only is refused"   # L2D-A4n fix1
rm -rf "${rd}/checks"; att 1 FAIL; att 2 PASS   # L2D-A4n fix1
J countgate "${jb[@]}"; ok '[[ ${st} -eq 0 && $(jx kn2_l2d_a4n_countgate) == 0 ]] && grep -q "kn_rscript R/kn_l2d_a4n_count_gate${RV}.R ${rd} " rscript_calls.txt' "F7 count gate after a FAIL and then a PASS"   # L2D-A4n fix1   # L2D-A4n fix2
ok '[[ "$(last kn2_l2d_a4n_countgate)" == "l2d a4n job: exit 0 (countgate: done, no gate missed)" ]]' "F7b the last line says so"   # L2D-A4n fix1
echo 20 > r_fails; J countgate "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_countgate) == 20 && "$(last kn2_l2d_a4n_countgate)" == *"exit 20: MISSED GATE (countgate)"* ]]' "F8 a missed count gate is exit 20 and the last line names it"   # L2D-A4n fix1
echo 1 > r_fails; J countgate "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_countgate) == 1 && "$(last kn2_l2d_a4n_countgate)" == *"exit 1: CRASH or refusal (countgate, R exit 1)"* ]]' "F9 a crash is exit 1 and the last line names it"   # L2D-A4n fix1
echo 137 > r_fails; J complete "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_complete) == 1 && "$(last kn2_l2d_a4n_complete)" == *"R exit 137"* ]]' "F9b a killed R is exit 1, its status named"; rm r_fails   # L2D-A4n fix1
rm -rf "${rd}/checks"; att 1 PASS; mkdir -p "${rd}/count_gate"; J countgate "${jb[@]}"; refused "exists" "F10 an existing count gate output is refused"   # L2D-A4n fix1
for z in 00:00:00 0:00:00; do   # L2D-A4n fix1
  J complete "${jb[@]}" --time "${z}"; refused "zero as no limit" "F11 a time limit of ${z} is refused (job)"   # L2D-A4n fix1
  A population "${ab[@]}" --time "${z}"; refused "zero as no limit" "F12 a time limit of ${z} is refused (array)"   # L2D-A4n fix1
done   # L2D-A4n fix1

echo "== G. the protocol file and the gate in jobs and tasks"
cp "${t}/l2d_a4n_datasets.tsv" keep.tsv; echo changed >> "${t}/l2d_a4n_datasets.tsv"
A population "${ab[@]}"; refused "missing or changed" "G1 a table changed after the protocol file (array)"
J qualsum "${jb[@]}"; refused "missing or changed" "G2 the same (job)"
cp keep.tsv "${t}/l2d_a4n_datasets.tsv"
cp lib_l2d_cpl_rvsim/BUILD.tsv keep.lib; echo changed >> lib_l2d_cpl_rvsim/BUILD.tsv; A population "${ab[@]}"; refused "missing or changed" "G3 a library file changed"; cp keep.lib lib_l2d_cpl_rvsim/BUILD.tsv
mv "${P}" P.keep; A population "${ab[@]}"; refused "is missing (the tables job makes it)" "G4 no protocol file"; mv P.keep "${P}"
# the task itself: the job script run directly, as Slurm would
task() { ( cd "${fx}"; export SLURM_SUBMIT_DIR="${fx}" SLURM_JOB_ID=9 SLURM_ARRAY_TASK_ID=1 KN_A4N_KIND=population KN_TABLE="${t}/l2d_a4n_populations.tsv" KN_L2D_LABEL="${lab}" KN_A4N_PROTOCOL_SHA="${1}" KN_ARRAY_OFFSET=0; "${BASH}" "hpc/l2d_a4n_array_task${V}.sh" 2>&1 ); }   # L2D-A4n fix1
rm -f rscript_calls.txt; out="$(task "$(sha1 "${P}")")"; st=$?; ok '[[ ${st} -eq 0 ]] && grep -q population_task rscript_calls.txt' "G5 a task with the right protocol sha256 runs"
rm -f rscript_calls.txt; out="$(task "$(printf '%064d' 1)")"; st=$?; ok '[[ ${st} -ne 0 && "${out}" == *"is not the protocol file of this submission"* && ! -f rscript_calls.txt ]]' "G6 a task with another protocol sha256 stops before R"
rm "${gatef}"; out="$(task "$(sha1 "${P}")")"; st=$?; ok '[[ ${st} -ne 0 && "${out}" == *"refused"* && ! -f rscript_calls.txt ]]' "G7 a task without the gate stops before R"; gate
echo "# changed" >> R/kn_l2d_a4n_population_task.R; out="$(task "$(sha1 "${P}")")"; st=$?; ok '[[ ${st} -ne 0 && "${out}" == *"differs from the audited sha256"* && ! -f rscript_calls.txt ]]' "G8 a task with a changed code file stops before R"
echo "== H. the tables job: restart, the protocol list, the seed stops"   # L2D-A4n fix1
cp keep.R R/kn_l2d_a4n_population_task.R 2>/dev/null; cp "${here}/R/kn_l2d_a4n_population_task.R" R/kn_l2d_a4n_population_task.R; relist; gate   # L2D-A4n fix1
tj() { ( cd "${fx}"; export SLURM_SUBMIT_DIR="${fx}" SLURM_JOB_ID=77 SLURM_RESTART_COUNT="${1:-0}" KN_A4N_JOB="${2:-tables}" KN_L2D_LABEL="${lab}" KN_A4N_PROTOCOL_SHA=""; "${BASH}" "hpc/l2d_a4n_job${V}.sh" 2>jerr.txt ); }   # L2D-A4n fix1
fresh() { rm -rf "${rd}" rscript_calls.txt; }   # L2D-A4n fix1
fresh; J seeds "${jb[@]}"; J tables "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_tables) == 0 && -s ${P} && -f ${rd}/seed_check/l2d_a4n_seed_check.tsv ]]' "H1 the seed_check folder of an earlier seeds job does not hinder the tables job"   # L2D-A4n fix1
n_want=$(( $(wc -l < "${list}") + 1 + nd + 1 + 8 + 3 )); ok '[[ $(wc -l < "${P}" | tr -d " ") == "${n_want}" ]] && jo kn2_l2d_a4n_tables | grep -q "files (expected ${n_want})"' "H2 the protocol file holds the counted number of files (${n_want})"   # L2D-A4n fix1   # L2D-A4n fix2
rm -f rscript_calls.txt; out="$(tj 1)"; st=$?; ok '[[ ${st} -eq 1 && "$(cat jerr.txt)" == *"Restart count of this job: 1. The main session must look at:"* && "$(cat jerr.txt)" == *"l2d_a4n_manifest.tsv"* && "$(cat jerr.txt)" == *"sacct -D"* && ! -f rscript_calls.txt ]]' "H3 a restarted tables job is refused and says what to look at"   # L2D-A4n fix1
ok '[[ "$(echo "${out}" | tail -n 1)" == *"exit 1: CRASH or refusal"* ]]' "H4 its last line says it is not a missed gate"   # L2D-A4n fix1
# a library sub-folder that cannot be listed   # L2D-A4n fix1
fresh; mkdir -p lib_l2d_cpl_rvsim/sub; echo x > lib_l2d_cpl_rvsim/sub/f; J tables "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_tables) == 0 && -s ${P} ]] && grep -qF "lib_l2d_cpl_rvsim/sub/f" "${P}"' "H5 with the sub-folder readable the protocol file names its file"   # L2D-A4n fix1
fresh; chmod 000 lib_l2d_cpl_rvsim/sub; J tables "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_tables) == 1 && ! -e ${P} && ! -e ${rd}/tables ]] && ! grep -q "^kn_rscript R/kn_l2d_a4n_tables.R" rscript_calls.txt 2>/dev/null' "H6 an unreadable library sub-folder stops the job: no protocol file, nothing written"; chmod 755 lib_l2d_cpl_rvsim/sub   # L2D-A4n fix1
fresh; chmod 000 lib_l2d_cpl_rvsim/sub/f; J tables "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_tables) == 1 && ! -e ${P} && ! -e ${rd}/tables ]]' "H7 an unreadable library file stops the job: no protocol file, nothing written"; chmod 644 lib_l2d_cpl_rvsim/sub/f; rm -rf lib_l2d_cpl_rvsim/sub   # L2D-A4n fix1
fresh; mv lib_l2d_cpl_measure/BUILD.tsv keep.measure; J tables "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_tables) == 1 && ! -e ${P} && ! -e ${rd}/tables ]]' "H8 a library folder without a file stops the job"; mv keep.measure lib_l2d_cpl_measure/BUILD.tsv   # L2D-A4n fix1
# a list cut short although every command succeeded   # L2D-A4n fix1
cp "hpc/l2d_a4n_gate${V}.sh" keep.gate; printf 'eval "whole_$(declare -f l2d_a4n_protocol_files)"\nl2d_a4n_protocol_files() { whole_l2d_a4n_protocol_files "$@" | sed \$d; }\n' >> "hpc/l2d_a4n_gate${V}.sh"; relist; gate   # L2D-A4n fix1
fresh; J tables "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_tables) == 1 && ! -e ${P} ]] && jo kn2_l2d_a4n_tables | grep -q "no protocol file is written"' "H9 a protocol list one file short is refused by the count: no protocol file"   # L2D-A4n fix1
cp keep.gate "hpc/l2d_a4n_gate${V}.sh"; relist; gate   # L2D-A4n fix1
# exit 20 for a stop S-A4-1 of seeds or tables, exit 1 for anything else   # L2D-A4n fix1
for k in seeds tables; do   # L2D-A4n fix1
  fresh; echo "Error: STOP S-A4-1: made up" > r_says; echo 1 > r_fails; J "${k}" "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_${k}) == 20 && "$(last kn2_l2d_a4n_${k})" == *"MISSED GATE (${k})"* ]]' "H10 ${k}: a stop S-A4-1 is exit 20"   # L2D-A4n fix1
  fresh; echo "Error: something else" > r_says; J "${k}" "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_${k}) == 1 && "$(last kn2_l2d_a4n_${k})" == *"CRASH or refusal (${k}"* && ! -e ${P} ]]' "H11 ${k}: any other failure is exit 1"   # L2D-A4n fix1
done; rm r_says r_fails   # L2D-A4n fix1
fresh; J seeds "${jb[@]}"; J tables "${jb[@]}"; echo 20 > r_fails; mkdir -p "${rd}/qual"; J qualsum "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_qualsum) == 20 && "$(last kn2_l2d_a4n_qualsum)" == *"MISSED GATE (qualsum)"* ]]' "H12 a missed qualification gate is exit 20"; rm r_fails   # L2D-A4n fix1
J tables "${jb[@]}" --dry-run; ok '[[ ${st} -ne 0 ]]' "H13 the submitter still refuses a second tables job"   # L2D-A4n fix1
echo "== I. the second fix round: a design file of the protocol list that does not exist; the file that must be absent"   # L2D-A4n fix2
# the fixture against the REAL study: every design file of the new list exists there, the file that must be absent does not (the first round's test made such a file up and hid the defect)   # L2D-A4n fix2
dt="$(source "${here}/hpc/l2d_a4n_settings_Ver3.sh"; printf '%s\n' "${l2d_a4n_design_tables_v3[@]}")"   # L2D-A4n fix2
ok 'n=0; for p in ${dt}; do [[ -f "${here}/${p}" ]] && n=$((n + 1)); done; [[ ${n} -eq 7 && $(wc -w <<< "${dt}") -eq 7 ]]' "I1 all 7 design files of the new list exist in the real study"   # L2D-A4n fix2
ok '[[ ! -e "${here}/design/tables/t0_candidates.tsv" && ! -e "${fx}/design/tables/t0_candidates.tsv" ]]' "I2 t0_candidates.tsv is neither in the real study nor in the fixture"   # L2D-A4n fix2
ok '[[ "$(ls "${fx}/design/tables" | LC_ALL=C sort)" == "$(printf "%s\n" ${dt} | sed -n "s|^design/tables/||p" | LC_ALL=C sort)" ]]' "I3 the fixture holds exactly the design files of the list"   # L2D-A4n fix2
fresh; J seeds "${jb[@]}"; J tables "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_tables) == 0 && -s ${P} ]] && ! grep -q t0_candidates "${P}"' "I4 without the file the tables job runs; the protocol file does not name it"   # L2D-A4n fix2
a="$(grep -n "^kn_rscript R/kn_l2d_a4n_t0_source.R " rscript_calls.txt | cut -d: -f1)"; b="$(grep -n "^kn_rscript R/kn_l2d_a4n_tables.R " rscript_calls.txt | cut -d: -f1)"   # L2D-A4n fix2
ok '[[ -n "${a}" && -n "${b}" && ${a} -lt ${b} ]] && jo kn2_l2d_a4n_tables | grep -q "t0 candidates of the design reader"' "I5 the tables job prints the source of the candidates before the tables are made"   # L2D-A4n fix2
fresh; touch t0_fails; J tables "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_tables) == 1 && ! -e ${P} && ! -e ${rd}/tables ]] && ! grep -q "^kn_rscript R/kn_l2d_a4n_tables.R" rscript_calls.txt' "I6 candidates that are not confirmed as built in stop the tables job: nothing written"; rm t0_fails   # L2D-A4n fix2
# every job kind and every array kind WITH the file: first the state in which each would be submitted and run   # L2D-A4n fix2
fresh; J seeds "${jb[@]}"; J tables "${jb[@]}"; mkdir -p "${rd}/qual" "${rd}/populations" "${rd}/datasets" "${rd}/truths"; att 1 PASS   # L2D-A4n fix2
task_k() { ( cd "${fx}"; export SLURM_SUBMIT_DIR="${fx}" SLURM_JOB_ID=9 SLURM_ARRAY_TASK_ID=1 KN_A4N_KIND="$1" KN_TABLE="${t}/l2d_a4n_$2.tsv" KN_L2D_LABEL="${lab}" KN_A4N_PROTOCOL_SHA="$(sha1 "${P}")" KN_ARRAY_OFFSET=0; "${BASH}" "hpc/l2d_a4n_array_task${V}.sh" 2>&1 ); }   # L2D-A4n fix2
kinds=("population populations" "dataset datasets" "truth datasets" "qual landscapes")   # L2D-A4n fix2
for k in "${kinds[@]}"; do read -r kind tab <<< "${k}"; rm -f rscript_calls.txt; out="$(task_k "${kind}" "${tab}")"; st=$?; ok '[[ ${st} -eq 0 && -s rscript_calls.txt ]]' "I7 control, without the file: the ${kind} task runs"; done   # L2D-A4n fix2
echo "made up" > design/tables/t0_candidates.tsv   # L2D-A4n fix2
for k in seeds tables qualsum complete countgate; do   # L2D-A4n fix2
  J "${k}" "${jb[@]}"; refused "design/tables/t0_candidates.tsv exists" "I8 ${k}: the submitter refuses with the file present"   # L2D-A4n fix2
done   # L2D-A4n fix2
for k in "${kinds[@]}"; do read -r kind tab <<< "${k}"   # L2D-A4n fix2
  A "${kind}" "${ab[@]}"; refused "design/tables/t0_candidates.tsv exists" "I9 ${kind}: the array submitter refuses"   # L2D-A4n fix2
  rm -f rscript_calls.txt; out="$(task_k "${kind}" "${tab}")"; st=$?; ok '[[ ${st} -eq 1 && "${out}" == *"design/tables/t0_candidates.tsv exists"* && "${out}" == *"the first day would change against stage C"* && ! -f rscript_calls.txt ]]' "I10 ${kind}: the array task refuses before R"   # L2D-A4n fix2
done   # L2D-A4n fix2
for k in qualsum complete countgate seeds tables; do   # L2D-A4n fix2
  [[ "${k}" != seeds ]] || fresh   # L2D-A4n fix2
  rm -f rscript_calls.txt jerr.txt; out="$(tj 0 "${k}")"; st=$?; ok '[[ ${st} -eq 1 && "$(cat jerr.txt)" == *"design/tables/t0_candidates.tsv exists"* && "$(cat jerr.txt)" == *"the first day would change against stage C"* && ! -f rscript_calls.txt ]]' "I11 ${k}: the job refuses before R"   # L2D-A4n fix2
done   # L2D-A4n fix2
ok '[[ ! -e ${rd}/seed_check && ! -e ${rd}/tables && ! -e ${P} ]]' "I12 the refused seeds and tables jobs wrote no result"   # L2D-A4n fix2
rm design/tables/t0_candidates.tsv; ln -s "${fx}/nowhere" design/tables/t0_candidates.tsv; J tables "${jb[@]}"; refused "design/tables/t0_candidates.tsv exists" "I13 a dangling link of that name counts as present"; rm design/tables/t0_candidates.tsv   # L2D-A4n fix2
# F2 of the re-check: a completeness job that dies before R starts must not leave an older PASS as the newest attempt   # L2D-A4n fix2
fresh; J seeds "${jb[@]}"; J tables "${jb[@]}"; mkdir -p "${rd}/qual" "${rd}/populations" "${rd}/datasets" "${rd}/truths"; att 1 PASS   # L2D-A4n fix2
touch sif_fails; rm -f rscript_calls.txt; out="$(tj 0 complete)"; st=$?; rm sif_fails   # L2D-A4n fix2
ok '[[ ${st} -ne 0 && ! -f rscript_calls.txt && -d ${rd}/checks/attempt_002 && ! -e ${rd}/checks/attempt_002/completeness_verdict.txt ]]' "I14 a complete job that dies at the image check has claimed the next attempt, without a verdict"   # L2D-A4n fix2
J countgate "${jb[@]}"; refused "completeness verdict" "I15 the count gate then refuses the older PASS"   # L2D-A4n fix2
J complete "${jb[@]}"; J countgate "${jb[@]}"; ok '[[ $(jx kn2_l2d_a4n_countgate) == 0 ]]' "I16 after a complete job that reaches R the count gate runs again"   # L2D-A4n fix2
echo
echo "l2d_a4n_fake_sbatch: ${n_ok} passed, ${fails} failed"
[[ ${fails} -eq 0 ]]
