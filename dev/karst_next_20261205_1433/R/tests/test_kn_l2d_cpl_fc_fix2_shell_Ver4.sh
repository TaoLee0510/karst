#!/usr/bin/env bash
# test_kn_l2d_cpl_fc_fix2_shell_Ver4.sh (the shell test of Ver3, run again for step L2D_C.F5r2: the job submitter and the job script are the Ver4 files; the array scripts and the list are the Ver3 ones) -- was test_kn_l2d_cpl_fc_fix2_shell_Ver3.sh -- the shell cases of the second fix round (step L2D_C.F4_fix2): N3 (no --wait; the state script), S3 (--tables needs the kept lists and the set-level axis or says so), S4 (the protocol list names hpc/study_path.sh),
# R1 (two submissions in one second have two logs), R3 (the preparation job's wait is bounded). Every case is run against Ver2 (it must fail there) and against Ver3 (it must pass). Fake sbatch, squeue, sacct, apptainer, stat, date and sha256sum as in
# R/tests/test_kn_l2d_cpl_fc_shell_Ver3.sh; the fake squeue and sacct print what the test puts in $FAKE/squeue.out and $FAKE/sacct.out.
#   bash R/tests/test_kn_l2d_cpl_fc_fix2_shell_Ver4.sh      (needs no R; scratch results_local/l2d_cpl_fc_dev/shell42, removed by the caller)
set -u
STUDY="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
FAKE="${STUDY}/results_local/l2d_cpl_fc_dev/shell42"; rm -rf "${FAKE}"; mkdir -p "${FAKE}/bin" "${FAKE}/hm"
MS="${FAKE}/ms"; LABEL=l2d_cpl_20261221
pass=0; fail=0
OUT=""; RC=0
ok() { if [[ "$1" == 0 ]]; then pass=$((pass + 1)); echo "PASS $2"; else fail=$((fail + 1)); echo "FAIL $2"; echo "     (last exit ${RC}; last output: $(echo "${OUT}" | tail -4 | cut -c1-240 | tr '\n' '|'))"; fi; }
# ---- the fake commands
cat > "${FAKE}/bin/sbatch" <<'EOF'
#!/opt/homebrew/bin/bash
# fake sbatch: the queue's time limit, Slurm's comma rule, a log of every final line
log="${FAKE_DIR}/sbatch.log"; args=("$@"); qos=""; tim=""; export_v=""; script=""; array=""; cons=""; name=""
i=0; n=${#args[@]}
while (( i < n )); do a="${args[i]}"
  case "$a" in --qos=*) qos="${a#--qos=}" ;; --time=*) tim="${a#--time=}" ;; --export=*) export_v="${a#--export=}" ;; --array=*) array="${a#--array=}" ;; --constraint=*) cons="${a#--constraint=}" ;; --job-name=*) name="${a#--job-name=}" ;;
    --parsable|--mem=*|--cpus-per-task=*|--exclude=*|--output=*|--error=*) ;; -*) ;; *) script="$a"; break ;; esac
  i=$((i + 1)); done
secs() { local t="$1" d=0 h m s; if [[ "$t" =~ ^([0-9]+)-(.*)$ ]]; then d="${BASH_REMATCH[1]}"; t="${BASH_REMATCH[2]}"; fi; IFS=: read -r h m s <<< "$t"; echo $(( 10#${d}*86400 + 10#${h:-0}*3600 + 10#${m:-0}*60 + 10#${s:-0} )); }
limit=43200; [[ "$qos" == xlarge ]] && limit=14400; [[ "$qos" == small ]] && limit=259200
if [[ -n "$tim" ]] && (( $(secs "$tim") > limit )); then echo "sbatch: error: Job submit/allocate failed: Requested time limit is invalid (QOS ${qos} limit $(( limit / 3600 )) hours)" >&2; exit 1; fi
# Slurm's comma rule: the items of --export; an item with = sets a variable, an item without = names a variable of the submitting environment
declare -A ev=(); IFS=',' read -ra items <<< "$export_v"
for it in "${items[@]}"; do [[ -z "$it" ]] && continue; if [[ "$it" == *=* ]]; then ev["${it%%=*}"]="${it#*=}"; elif [[ "$it" == ALL ]]; then :; else ev["$it"]="${!it:-}"; fi; done
get() { if [[ -n "${ev[$1]+x}" ]]; then echo "${ev[$1]}"; else echo "${!1:-}"; fi; }
id=$(( 9000 + $(wc -l < "${FAKE_DIR}/ids" 2>/dev/null || echo 0) + 1 )); echo x >> "${FAKE_DIR}/ids"
printf '%s\tqos=%s\ttime=%s\tarray=%s\tconstraint=%s\tname=%s\tscript=%s\texport=%s\n' "$id" "$qos" "$tim" "$array" "$cons" "$name" "$(basename "${script:-none}")" "$export_v" >> "$log"
# the preparation job: write what hpc/l2d_cpl_fc_prep*.sh writes, from the environment of the job (the comma rule applied)
if [[ "$(basename "${script:-}")" == l2d_cpl_fc_prep*.sh ]]; then
  d="$(get KN_PREP_DIR)"; mkdir -p "$d"; lst="$(get KN_PREP_LIST)"; [[ -n "$lst" ]] || lst="1-5"
  { echo "$(printf 'a%.0s' {1..64})" | tr 'a' '1'; echo "runner $(printf '2%.0s' {1..64})"; echo "method $(printf '3%.0s' {1..64})"; echo "library none"; echo "code_file R/kn_l2d_cpl_fc_lib_Ver3.R"; } > "$d/hash.out"; echo 0 > "$d/hash.exit"; : > "$d/hash.err"
  echo 0 > "$d/static.exit"; echo "clean" > "$d/static.out"; echo 0 > "$d/guard.exit"; echo "kn_split_guard_check: scanned 7 R file(s); 5 read populations or data sets; 5 call the guard; 0 do not" > "$d/guard.out"; echo 7 > "$d/guard.expected"
  echo "all $lst" > "$d/list.out"; : > "$d/list.err"; echo 0 > "$d/list.exit"
  cnt=0; IFS=',' read -ra parts <<< "$lst"; for p in "${parts[@]}"; do if [[ "$p" == *-* ]]; then cnt=$(( cnt + ${p#*-} - ${p%-*} + 1 )); else cnt=$((cnt + 1)); fi; done
  printf '0\t%s\t%s\n' "$lst" "$cnt" > "$d/pieces.out"; : > "$d/pieces.err"; echo 0 > "$d/pieces.exit"; echo done > "$d/prep.done"
fi
echo "$id"
EOF
# the fake squeue prints $FAKE_DIR/squeue.out (empty when it does not exist); the fake sacct prints `0:0` when asked only for ExitCode (what the submitters read) and else $FAKE_DIR/sacct.out
printf '#!/usr/bin/env bash\n[[ -f "${FAKE_DIR}/squeue.out" ]] && cat "${FAKE_DIR}/squeue.out"\nexit 0\n' > "${FAKE}/bin/squeue"
printf '#!/usr/bin/env bash\nfor a in "$@"; do case "$a" in --format=ExitCode) echo "0:0"; exit 0 ;; esac; done\n[[ -f "${FAKE_DIR}/sacct.out" ]] && cat "${FAKE_DIR}/sacct.out"\nexit 0\n' > "${FAKE}/bin/sacct"
printf '#!/usr/bin/env bash\nexit 0\n' > "${FAKE}/bin/apptainer"
printf '#!/usr/bin/env bash\nif [[ "$1" == -c ]]; then echo "7 8"; else /usr/bin/stat "$@"; fi\n' > "${FAKE}/bin/stat"
cat > "${FAKE}/bin/date" <<'EOF'
#!/usr/bin/env bash
if [[ "${1:-}" == --iso-8601=seconds ]]; then /bin/date '+%Y-%m-%dT%H:%M:%S%z'; elif [[ -n "${FAKE_DATE_FIXED:-}" && "${1:-}" == +%Y%m%dT%H%M%S ]]; then echo "${FAKE_DATE_FIXED}"; else /bin/date "$@"; fi
EOF
printf '#!/usr/bin/env bash\nshasum -a 256 "$@"\n' > "${FAKE}/bin/sha256sum"
ln -s /opt/homebrew/bin/bash "${FAKE}/bin/bash"   # the scripts are written for bash 4 or later (declare -A); the Mac's /bin/bash is 3.2
chmod +x "${FAKE}"/bin/*; printf '#!/usr/bin/env bash\nexit 0\n' > "${FAKE}/hm/submit_hourly_add_hours.sh"; chmod +x "${FAKE}/hm/submit_hourly_add_hours.sh"
# the real wrapper first, then the fakes
mkdir -p "${MS}/hpc/qos_xlarge_v2"
# ---- the fixture: a study folder with the real scripts, the files of the fixed list, dummy tables and gates
mkfix() {
  rm -rf "${MS}"; mkdir -p "${MS}"/{R,hpc/qos_xlarge_v2,scripts,isolation,log,design,"results_hpc/l2d/${LABEL}/tables",lib_l2d_cpl_code/sim/landscape,lib_l2d_cpl_rvsim/rvsim,lib_alfak_dev_f93b2d2/alfakR/R}
  cp "${STUDY}"/R/*.R "${MS}/R/"; cp "${STUDY}"/hpc/*.sh "${STUDY}/hpc/l2d_cpl_fc_protocol_list_Ver3.txt" "${STUDY}/hpc/l2d_cpl_fc_protocol_list.txt" "${MS}/hpc/"; cp "${STUDY}/hpc/qos_xlarge_v2/sbatch" "${MS}/hpc/qos_xlarge_v2/"; cp "${STUDY}"/scripts/*.sh "${STUDY}"/scripts/*.py "${MS}/scripts/" 2>/dev/null; cp "${STUDY}/isolation/SEALED.tsv" "${MS}/isolation/"
  cp "${STUDY}/design/D2d_COUPLING_FC_r4.md" "${MS}/design/"
  for f in BUILD.tsv sim/sim_api.R sim/landscape/kn_landscape.R sim/landscape/landscape.R; do echo "dummy $f" > "${MS}/lib_l2d_cpl_code/${f}"; done; echo "dummy" > "${MS}/lib_l2d_cpl_rvsim/rvsim/sources.tsv"; echo d > "${MS}/lib_alfak_dev_f93b2d2/alfakR/DESCRIPTION"; echo r > "${MS}/lib_alfak_dev_f93b2d2/alfakR/R/alfakR.rdb"
  echo "sif" > "${MS}/sif.img"; printf 'efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9\n7 8\n' > "${MS}/log/sif_verified.txt"
  local t="${MS}/results_hpc/l2d/${LABEL}/tables"
  for k in landscapes populations datasets manifest; do printf 'a\tb\n1\t2\n' > "${t}/l2d_cpl_${k}.tsv"; done
  for k in ref_first ref_main fc_first fc_main fc_first_u4 fc_main_u4 check probe units; do printf 'task\tx\tsplit\n1\ta\tdevelopment\n2\tb\tdevelopment\n3\tc\tdevelopment\n4\td\tdevelopment\n5\te\tdevelopment\n' > "${t}/tasks_l2d_cpl_fc_${k}.tsv"; done
  { printf 'role\tfile\tsha256\n'; for k in ref_first ref_main fc_first fc_main fc_first_u4 fc_main_u4 check probe units; do printf 'output\ttables/tasks_l2d_cpl_fc_%s.tsv\t%s\n' "$k" "$(shasum -a 256 "${t}/tasks_l2d_cpl_fc_${k}.tsv" | awk '{print $1}')"; done; printf 'provisional\tno\tNA\n'; } > "${t}/tasks_l2d_cpl_fc_manifest.tsv"
}
# the protocol file: from the fixed list (v2) or one line (the first version's check passes it)
write_protocol() {   # kind: full | one ; $2: the list file (default the Ver3 list)
  local pf="${MS}/results_hpc/l2d/${LABEL}/protocol_fc_sha256.txt" lst="${2:-l2d_cpl_fc_protocol_list_Ver3.txt}"; rm -f "${pf}"
  if [[ "$1" == full ]]; then
    local line p opt
    while IFS= read -r line; do line="${line%%#*}"; line="$(echo "${line}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"; [[ -n "${line}" ]] || continue; opt=0; [[ "${line}" == \?* ]] && { opt=1; line="${line#\?}"; }; p="${line//@LABEL@/${LABEL}}"
      [[ -e "${MS}/${p}" ]] || { [[ ${opt} == 1 ]] && continue; echo "fixture: ${p} is missing" >&2; continue; }; printf '%s  %s\n' "$(shasum -a 256 "${MS}/${p}" | awk '{print $1}')" "${p}" >> "${pf}"; done < "${MS}/hpc/${lst}"
  else printf '%s  %s\n' "$(shasum -a 256 "${MS}/R/kn_l2d_cpl_fc_lib.R" | awk '{print $1}')" "R/kn_l2d_cpl_fc_lib.R" > "${pf}"; fi
}
hash1() { shasum -a 256 "$1" | awk '{print $1}'; }
gates() {   # write the six-line gates (fc_ref, fc) and stage C's own form (fits, u4modes); $1 = what to write for u4modes: c | six
  local code lib eng prot; code="$(hash1 "${MS}/lib_l2d_cpl_code/BUILD.tsv")"; lib="$(hash1 "${MS}/lib_l2d_cpl_rvsim/rvsim/sources.tsv")"; eng="$(hash1 "${MS}/lib_alfak_dev_f93b2d2/alfakR/DESCRIPTION");$(hash1 "${MS}/lib_alfak_dev_f93b2d2/alfakR/R/alfakR.rdb")"; prot="$(hash1 "${MS}/results_hpc/l2d/${LABEL}/protocol_fc_sha256.txt")"
  for g in gate_l2d_cpl_fc_ref gate_l2d_cpl_fc; do printf 'PASS\nlabel=%s\ncode_build=%s\nlibrary_build=%s\nengine_build=%s\nprotocol_sha256=%s\nwhat was read: a test\n' "${LABEL}" "${code}" "${lib}" "${eng}" "${prot}" > "${MS}/log/${g}.txt"; done
  local b=c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938
  printf 'PASS\nbuild_sha256=%s\nlabel=%s\n2026-12-21T00:00:00-0500\nwritten by the main session\nterms of going on: free text\nthis PASS line releases the fits only\n' "${b}" "${LABEL}" > "${MS}/log/gate_l2d_cpl_fits.txt"
  if [[ "$1" == c ]]; then printf 'PASS\nbuild_sha256=%s\nlabel=%s\n2026-12-21T00:00:00-0500\nwritten by the main session\nterms of going on: free text\nthis PASS line releases the fits only\n' "${b}" "${LABEL}" > "${MS}/log/gate_l2d_cpl_u4modes.txt"
  else printf 'PASS\nlabel=%s\ncode_build=%s\nlibrary_build=%s\nengine_build=%s\nprotocol_sha256=%s\nsix lines\n' "${LABEL}" "${code}" "${lib}" "${eng}" "${prot}" > "${MS}/log/gate_l2d_cpl_u4modes.txt"; fi
}
# run a script of the fixture on the fake PATH with the real queue wrapper first
run() {   # script args... ; the output of the last run is in $OUT, its status in $RC
  OUT="$(cd "${MS}" && env -i HOME="${FAKE}/hm" PATH="${MS}/hpc/qos_xlarge_v2:${FAKE}/bin:/usr/bin:/bin:/usr/sbin:/sbin" FAKE_DIR="${FAKE}" FAKE_DATE_FIXED="${FAKE_DATE_FIXED:-}" KN_L2D_CPLFC_PREP_WAIT_MAX="${KN_L2D_CPLFC_PREP_WAIT_MAX:-}" KN_L2D_CPLFC_PREP_SLEEP="${KN_L2D_CPLFC_PREP_SLEEP:-}" KN_L2D_STATE_TRIES=2 KN_L2D_STATE_SLEEP=0 KN_HPC_STUDY_DIR="${MS}" KN_SIF="${MS}/sif.img" /opt/homebrew/bin/bash -c 'stat() { if [[ "$1" == -c ]]; then echo "7 8"; else command stat "$@"; fi; }; date() { if [[ "${1:-}" == --iso-8601=seconds ]]; then command date "+%Y-%m-%dT%H:%M:%S%z"; elif [[ -n "${FAKE_DATE_FIXED:-}" && "${1:-}" == +%Y%m%dT%H%M%S ]]; then echo "${FAKE_DATE_FIXED}"; else command date "$@"; fi; }; sha256sum() { shasum -a 256 "$@"; }; export -f stat date sha256sum; exec bash "$@"' bash "$@" 2>&1)"; RC=$?   # the scripts source /etc/profile, whose path_helper puts the system commands before the fakes: stat, date and sha256sum are exported functions, which come before any PATH lookup
}
last_sbatch() { tail -n "${1:-1}" "${FAKE}/sbatch.log"; }
TBL="results_hpc/l2d/${LABEL}/tables"

# ---- state script cases: a helper that sets the fake squeue and sacct and runs the script
st() {   # $1 = squeue.out text ; $2 = sacct.out text ; ids...
  local q="$1" a="$2"; shift 2
  if [[ -n "${q}" ]]; then printf '%b' "${q}" > "${FAKE}/squeue.out"; else rm -f "${FAKE}/squeue.out"; fi
  if [[ -n "${a}" ]]; then printf '%b' "${a}" > "${FAKE}/sacct.out"; else rm -f "${FAKE}/sacct.out"; fi
  run hpc/l2d_cpl_fc_state.sh "$@"
}
mkfix; write_protocol full; gates c
echo "== N3: Ver2 has no state script; Ver3's"
ok "$([[ ! -e "${STUDY}/hpc/l2d_cpl_fc_state_Ver2.sh" ]] && echo 0 || echo 1)" "N3, Ver2 has no script that reads the state of a job in seconds (the commands waited with --wait)"
st "" "9001_1|COMPLETED|0:0\n9001_2|COMPLETED|0:0\n9001_3|COMPLETED|0:0\n" 9001;                                     ok "$([[ ${RC} == 0 && "${OUT}" == *"COMPLETED 0:0 (3 task row"* ]] && echo 0 || echo 1)" "state: every task COMPLETED 0:0: exit 0"
st "9001_3|RUNNING\n" "9001_1|COMPLETED|0:0\n9001_2|COMPLETED|0:0\n9001_3|RUNNING|0:0\n" 9001;                      ok "$([[ ${RC} == 3 && "${OUT}" == *"RUNNING or pending"* ]] && echo 0 || echo 1)" "state: one task running: exit 3"
st "" "9001_1|COMPLETED|0:0\n9001_[2-5]|PENDING|0:0\n" 9001;                                                         ok "$([[ ${RC} == 3 ]] && echo 0 || echo 1)" "state: a pending part of an array (9001_[2-5]) is pending: exit 3"
st "9001_2|PENDING\n" "9001_1|COMPLETED|0:0\n9001_2|NODE_FAIL|0:0\n" 9001;                                          ok "$([[ ${RC} == 3 ]] && echo 0 || echo 1)" "state: a task that Slurm has requeued after NODE_FAIL (sacct NODE_FAIL, squeue PENDING) counts as running: exit 3"
st "" "9001_1|COMPLETED|0:0\n9001_2|NODE_FAIL|0:0\n" 9001;                                                            ok "$([[ ${RC} == 3 ]] && echo 0 || echo 1)" "state: NODE_FAIL not yet in squeue is the moment between the failure and the requeue: exit 3, never a resubmission"
st "" "9001_1|COMPLETED|0:0\n9001_2|FAILED|1:0\n9001_3|COMPLETED|0:0\n" 9001;                                      ok "$([[ ${RC} == 1 && "${OUT}" == *"9001_2 FAILED 1:0"* ]] && echo 0 || echo 1)" "state: a FAILED task: exit 1 and the task is named with its exit code"
st "" "9001_1|CANCELLED by 123|0:0\n9001_2|COMPLETED|0:0\n" 9001;                                                     ok "$([[ ${RC} == 1 && "${OUT}" == *"9001_1 CANCELLED"* ]] && echo 0 || echo 1)" "state: CANCELLED (Slurm prints 0:0 for it): exit 1, named"
st "" "9001_1|TIMEOUT|0:0\n" 9001;                                                                                  ok "$([[ ${RC} == 1 && "${OUT}" == *"TIMEOUT"* ]] && echo 0 || echo 1)" "state: TIMEOUT (0:0): exit 1"
st "" "9001_1|OUT_OF_MEMORY|0:125\n" 9001;                                                                          ok "$([[ ${RC} == 1 && "${OUT}" == *"OUT_OF_MEMORY"* ]] && echo 0 || echo 1)" "state: OUT_OF_MEMORY: exit 1"
st "" "9001|COMPLETED|10:0\n" 9001;                                                                                 ok "$([[ ${RC} == 1 && "${OUT}" == *"COMPLETED with exit code 10:0"* ]] && echo 0 || echo 1)" "state: COMPLETED with exit code 10:0 (a script's own code, e.g. node kinds needed): exit 1, named"
st "" "9001_1|WEIRDSTATE|0:0\n" 9001;                                                                               ok "$([[ ${RC} == 1 && "${OUT}" == *"unknown state"* ]] && echo 0 || echo 1)" "state: a state this script does not know: exit 1"
st "" "" 9001;                                                                                                       ok "$([[ ${RC} == 1 && "${OUT}" == *"UNKNOWN"* ]] && echo 0 || echo 1)" "state: a job id that squeue and sacct do not know: exit 1 after the tries"
st "9001_3|RUNNING\n" "9001_1|FAILED|1:0\n9001_3|RUNNING|0:0\n" 9001;                                                ok "$([[ ${RC} == 1 && "${OUT}" == *"still pending or running"* ]] && echo 0 || echo 1)" "state: a failure is reported at once, also while another task still runs: exit 1"
st "" "9001|COMPLETED|0:0\n" 9001 x9;                                                                                ok "$([[ ${RC} == 2 ]] && echo 0 || echo 1)" "state: a job id that is not a number: exit 2 (usage)"
st "" "9001|COMPLETED|0:0\n" ;                                                                                       ok "$([[ ${RC} == 2 ]] && echo 0 || echo 1)" "state: no job id: exit 2 (usage)"
printf '9002|RUNNING\n' > "${FAKE}/squeue.out"; printf '9001|COMPLETED|0:0\n9002|RUNNING|0:0\n' > "${FAKE}/sacct.out"; run hpc/l2d_cpl_fc_state.sh 9001 9002; ok "$([[ ${RC} == 3 ]] && echo 0 || echo 1)" "state: two job ids, one completed and one running: exit 3 (the worst decides)"
rm -f "${FAKE}/squeue.out" "${FAKE}/sacct.out"
# ---- N3 against the submitters: Ver2 --wait is accepted and calls a CANCELLED job good (the fake sacct says 0:0 for it); Ver3 refuses it
echo "== N3: --wait"
for V in ver2 ver3; do
  if [[ "$V" == ver2 ]]; then SUB=hpc/l2d_cpl_fc_submit_Ver2.sh; JOB=hpc/l2d_cpl_fc_job_submit_Ver2.sh; LST=l2d_cpl_fc_protocol_list.txt; else SUB=hpc/l2d_cpl_fc_submit_Ver3.sh; JOB=hpc/l2d_cpl_fc_job_submit_Ver4.sh; LST=l2d_cpl_fc_protocol_list_Ver3.txt; fi
  mkfix; write_protocol full "${LST}"; gates c; : > "${FAKE}/sbatch.log"; rm -f "${FAKE}/ids"; U="${TBL}/tasks_l2d_cpl_fc_units.tsv"; mkdir -p "${MS}/results_hpc/l2d/${LABEL}/fc_units_u1" "${MS}/results_hpc/l2d/${LABEL}/prefit"; : > "${MS}/results_hpc/l2d/${LABEL}/prefit/p.tsv"
  run "${JOB}" seconds --fc-label "${LABEL}" --queue xlarge --estimate t --wait -- --tasks "${TBL}/tasks_l2d_cpl_fc_fc_first.tsv"
  if [[ "$V" == ver2 ]]; then ok "$([[ ${RC} == 0 && "${OUT}" == *"ended with exit code 0:0"* ]] && echo 0 || echo 1)" "N3, Ver2: --wait is accepted: the submitter waits on the login node and calls the job good on exit code 0:0 (a CANCELLED or TIMEOUT job has 0:0 as well)"
  else ok "$([[ ${RC} == 2 && "${OUT}" == *"--wait is not an option"* && "${OUT}" == *"hpc/l2d_cpl_fc_state.sh"* && ! -s "${FAKE}/sbatch.log" ]] && echo 0 || echo 1)" "N3, Ver3: --wait is refused with a message that names hpc/l2d_cpl_fc_state.sh; nothing was submitted"; fi
  run "${SUB}" forecast "${TBL}/tasks_l2d_cpl_fc_ref_first.tsv" --fc-label "${LABEL}" --mem 8G --queue xlarge --lib lib_alfak_dev_f93b2d2 --wait --estimate t
  if [[ "$V" == ver2 ]]; then ok "$([[ ${RC} == 2 && "${OUT}" == *"unknown option --wait"* ]] && echo 0 || echo 1)" "N3, Ver2 array submitter: --wait is an unknown option (no word about why)"
  else ok "$([[ ${RC} == 2 && "${OUT}" == *"--wait is not an option"* && "${OUT}" == *"hpc/l2d_cpl_fc_state.sh"* ]] && echo 0 || echo 1)" "N3, Ver3 array submitter: --wait is refused with a message that names hpc/l2d_cpl_fc_state.sh"; fi
done
# ---- S3 and S4 and R1 and R3
echo "== S3: --tables and the kept lists"
for V in ver2 ver3; do
  if [[ "$V" == ver2 ]]; then SUB=hpc/l2d_cpl_fc_submit_Ver2.sh; JOB=hpc/l2d_cpl_fc_job_submit_Ver2.sh; LST=l2d_cpl_fc_protocol_list.txt; else SUB=hpc/l2d_cpl_fc_submit_Ver3.sh; JOB=hpc/l2d_cpl_fc_job_submit_Ver4.sh; LST=l2d_cpl_fc_protocol_list_Ver3.txt; fi
  mkfix; write_protocol full "${LST}"; gates c; : > "${FAKE}/sbatch.log"; rm -f "${FAKE}/ids"; U="${TBL}/tasks_l2d_cpl_fc_units.tsv"; mkdir -p "${MS}/results_hpc/l2d/${LABEL}/fc_units_u1" "${MS}/results_hpc/l2d/${LABEL}/prefit"; : > "${MS}/results_hpc/l2d/${LABEL}/prefit/p.tsv"; : > "${MS}/${TBL}/probe_t.tsv"
  PR="results_hpc/l2d/${LABEL}/prefit"
  run "${JOB}" tables --fc-label "${LABEL}" --queue xlarge --estimate t --score-label S1 -- --units-table "${U}" --units-tag u1 --checks-dir "${TBL}" --refcheck-dir "${TBL}" --probe-table "${TBL}/probe_t.tsv"
  if [[ "$V" == ver2 ]]; then ok "$([[ ${RC} == 0 ]] && echo 0 || echo 1)" "S3, Ver2: MODE tables is submitted without --kept-dir and --set-axis-file (the kept split and the trend against the set level are left out silently)"
  else ok "$([[ ${RC} == 1 && "${OUT}" == *"needs --kept-dir"* ]] && echo 0 || echo 1)" "S3, Ver3: MODE tables without --kept-dir is refused (it names --without-kept)"; fi
  run "${JOB}" tables --fc-label "${LABEL}" --queue xlarge --estimate t --score-label S2 -- --units-table "${U}" --units-tag u1 --kept-dir "${PR}" --probe-table "${TBL}/probe_t.tsv"
  if [[ "$V" == ver3 ]]; then ok "$([[ ${RC} == 1 && "${OUT}" == *"needs --set-axis-file"* ]] && echo 0 || echo 1)" "S3, Ver3: --kept-dir without --set-axis-file is refused (it names --without-set-axis)"; fi
  run "${JOB}" tables --fc-label "${LABEL}" --queue xlarge --estimate t --score-label S3 -- --units-table "${U}" --units-tag u1 --without-kept --without-set-axis --probe-table "${TBL}/probe_t.tsv"
  if [[ "$V" == ver2 ]]; then ok "$([[ ${RC} == 1 && "${OUT}" == *"unknown argument --without-kept"* ]] && echo 0 || echo 1)" "S3, Ver2: --without-kept is no argument"
  else ok "$([[ ${RC} == 0 ]] && echo 0 || echo 1)" "S3, Ver3: --without-kept --without-set-axis say in the call that the two are left out: submitted"; fi
  if [[ "$V" == ver3 ]]; then
    run "${JOB}" tables --fc-label "${LABEL}" --queue xlarge --estimate t --score-label S4 -- --units-table "${U}" --units-tag u1 --kept-dir "${PR}" --without-kept --set-axis-file "${PR}/p.tsv"
    ok "$([[ ${RC} == 1 && "${OUT}" == *"same input twice"* ]] && echo 0 || echo 1)" "S3, Ver3: --kept-dir and --without-kept together are refused"
  fi
done
echo "== S4: the protocol list and hpc/study_path.sh"
ok "$(grep -qx 'hpc/study_path.sh' "${STUDY}/hpc/l2d_cpl_fc_protocol_list_Ver3.txt" && ! grep -q 'study_path' "${STUDY}/hpc/l2d_cpl_fc_protocol_list.txt" && echo 0 || echo 1)" "S4: hpc/study_path.sh (sourced by hpc/env.sh) is on the Ver3 list and was not on the Ver2 list"
for V in ver2 ver3; do
  if [[ "$V" == ver2 ]]; then SUB=hpc/l2d_cpl_fc_submit_Ver2.sh; LST=l2d_cpl_fc_protocol_list.txt; else SUB=hpc/l2d_cpl_fc_submit_Ver3.sh; LST=l2d_cpl_fc_protocol_list_Ver3.txt; fi
  mkfix; write_protocol full "${LST}"; grep -v ' hpc/study_path.sh$' "${MS}/results_hpc/l2d/${LABEL}/protocol_fc_sha256.txt" > "${FAKE}/pf.txt"; cp "${FAKE}/pf.txt" "${MS}/results_hpc/l2d/${LABEL}/protocol_fc_sha256.txt"; gates c; : > "${FAKE}/sbatch.log"; rm -f "${FAKE}/ids"
  run "${SUB}" forecast "${TBL}/tasks_l2d_cpl_fc_ref_first.tsv" --fc-label "${LABEL}" --mem 8G --queue xlarge --lib lib_alfak_dev_f93b2d2 --estimate t
  if [[ "$V" == ver2 ]]; then ok "$([[ ${RC} == 0 ]] && echo 0 || echo 1)" "S4, Ver2: a protocol file without hpc/study_path.sh is accepted (the file that decides the study folder was never compared)"
  else ok "$([[ ${RC} != 0 && "${OUT}" == *"lacks hpc/study_path.sh"* ]] && echo 0 || echo 1)" "S4, Ver3: a protocol file without hpc/study_path.sh is refused: it lacks a name of the fixed list"; fi
done
echo "== R1: the log name of a submission"
for V in ver2 ver3; do
  if [[ "$V" == ver2 ]]; then JOB=hpc/l2d_cpl_fc_job_submit_Ver2.sh; LST=l2d_cpl_fc_protocol_list.txt; else JOB=hpc/l2d_cpl_fc_job_submit_Ver4.sh; LST=l2d_cpl_fc_protocol_list_Ver3.txt; fi
  mkfix; write_protocol full "${LST}"; gates c; rm -rf "${MS}/log/L2d_cpl/submissions"
  export FAKE_DATE_FIXED=20261221T120000
  for i in 1 2 3; do run "${JOB}" seconds --fc-label "${LABEL}" --queue xlarge --dry-run -- --tasks "${TBL}/tasks_l2d_cpl_fc_fc_first.tsv"; done
  unset FAKE_DATE_FIXED
  n="$(ls "${MS}/log/L2d_cpl/submissions" 2>/dev/null | grep -c '__fc_job.txt$')"
  if [[ "$V" == ver2 ]]; then ok "$([[ ${n} == 1 ]] && echo 0 || echo 1)" "R1, Ver2: three submissions within one second share ONE log file (${n}): the first is overwritten"
  else ok "$([[ ${n} == 3 ]] && echo 0 || echo 1)" "R1, Ver3: three submissions within one second have three log files (${n})"; fi
done
echo "== R3: the wait for the preparation job"
for V in ver2 ver3; do
  if [[ "$V" == ver2 ]]; then SUB=hpc/l2d_cpl_fc_submit_Ver2.sh; LST=l2d_cpl_fc_protocol_list.txt; else SUB=hpc/l2d_cpl_fc_submit_Ver3.sh; LST=l2d_cpl_fc_protocol_list_Ver3.txt; fi
  mkfix; write_protocol full "${LST}"; gates c; : > "${FAKE}/sbatch.log"; rm -f "${FAKE}/ids"; printf '9001|RUNNING\n' > "${FAKE}/squeue.out"
  export KN_L2D_CPLFC_PREP_WAIT_MAX=2 KN_L2D_CPLFC_PREP_SLEEP=1
  OUT="$(cd "${MS}" && env -i HOME="${FAKE}/hm" PATH="${MS}/hpc/qos_xlarge_v2:${FAKE}/bin:/usr/bin:/bin:/usr/sbin:/sbin" FAKE_DIR="${FAKE}" KN_L2D_CPLFC_PREP_WAIT_MAX=2 KN_L2D_CPLFC_PREP_SLEEP=1 KN_HPC_STUDY_DIR="${MS}" KN_SIF="${MS}/sif.img" /opt/homebrew/bin/bash -c 'stat() { if [[ "$1" == -c ]]; then echo "7 8"; else command stat "$@"; fi; }; date() { if [[ "${1:-}" == --iso-8601=seconds ]]; then command date "+%Y-%m-%dT%H:%M:%S%z"; else command date "$@"; fi; }; sha256sum() { shasum -a 256 "$@"; }; export -f stat date sha256sum; exec perl -e "alarm 20; exec @ARGV" bash "$@"' -- "${SUB}" forecast "${TBL}/tasks_l2d_cpl_fc_ref_first.tsv" --fc-label "${LABEL}" --mem 8G --queue xlarge --lib lib_alfak_dev_f93b2d2 --estimate t 2>&1)"; RC=$?
  unset KN_L2D_CPLFC_PREP_WAIT_MAX KN_L2D_CPLFC_PREP_SLEEP; rm -f "${FAKE}/squeue.out"
  if [[ "$V" == ver2 ]]; then ok "$([[ ${RC} == 142 || ${RC} == 124 || ${RC} == 137 ]] && echo 0 || echo 1)" "R3, Ver2: with a preparation job that never leaves squeue the submitter waits until it is killed (exit ${RC}, killed after 20 s)"
  else ok "$([[ ${RC} == 4 && "${OUT}" == *"stopped waiting"* && "${OUT}" == *"hpc/l2d_cpl_fc_state.sh"* ]] && echo 0 || echo 1)" "R3, Ver3: the wait ends after the bound (2 s here): exit 4, the message names the job and the state script"; fi
done
echo; echo "${pass} passed, ${fail} failed"; [[ ${fail} == 0 ]]
