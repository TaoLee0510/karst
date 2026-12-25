#!/usr/bin/env bash
# test_kn_l2d_cpl_fc_shell_Ver4.sh (the shell test of Ver3, run again for step L2D_C.F5r2: the job submitter and the job script are the Ver4 files; the array scripts and the list are the Ver3 ones) -- was test_kn_l2d_cpl_fc_shell_Ver3.sh -- the shell flow of stage C's forecast side, to the final `sbatch` line, with a FAKE sbatch, squeue, sacct, apptainer, stat, date and sha256sum (step L2D_C.F4_fix).
#   bash R/tests/test_kn_l2d_cpl_fc_shell_Ver4.sh        (needs no R; scratch results_local/l2d_cpl_fc_dev/shell4, removed by the caller)
# The fake sbatch enforces (1) the time limit of the queue: a job with qos xlarge asks for 04:00:00 at most, else it is refused as the real queue refuses it; (2) Slurm's comma rule: in an --export value a comma ends the value, and an item
# without `=` is the name of a variable of the submitting environment; it records every final line in $FAKE/sbatch.log. The REAL queue wrapper hpc/qos_xlarge_v2/sbatch stands first on the PATH, the fake behind it. The fake also plays the
# preparation job (it writes the files hpc/l2d_cpl_fc_prep*.sh would write, from the environment the job got by the comma rule) so that the submitter can go on to the array. Every finding that the flow shows is run against the FIRST
# version (it must fail there) and against the Ver2 file (it must pass): queue time (audit 4), the U4 gate in stage C's own form (3), a protocol file with one line (5), a list with commas (19), --constraint (7), the estimate lines (24).
set -u
STUDY="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
FAKE="${STUDY}/results_local/l2d_cpl_fc_dev/shell4"; rm -rf "${FAKE}"; mkdir -p "${FAKE}/bin" "${FAKE}/hm"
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
printf '#!/usr/bin/env bash\nexit 0\n' > "${FAKE}/bin/squeue"; printf '#!/usr/bin/env bash\necho "0:0"\n' > "${FAKE}/bin/sacct"; printf '#!/usr/bin/env bash\nexit 0\n' > "${FAKE}/bin/apptainer"
printf '#!/usr/bin/env bash\nif [[ "$1" == -c ]]; then echo "7 8"; else /usr/bin/stat "$@"; fi\n' > "${FAKE}/bin/stat"
cat > "${FAKE}/bin/date" <<'EOF'
#!/usr/bin/env bash
if [[ "${1:-}" == --iso-8601=seconds ]]; then /bin/date '+%Y-%m-%dT%H:%M:%S%z'; else /bin/date "$@"; fi
EOF
printf '#!/usr/bin/env bash\nshasum -a 256 "$@"\n' > "${FAKE}/bin/sha256sum"
ln -s /opt/homebrew/bin/bash "${FAKE}/bin/bash"   # the scripts are written for bash 4 or later (declare -A); the Mac's /bin/bash is 3.2
chmod +x "${FAKE}"/bin/*; printf '#!/usr/bin/env bash\nexit 0\n' > "${FAKE}/hm/submit_hourly_add_hours.sh"; chmod +x "${FAKE}/hm/submit_hourly_add_hours.sh"
# the real wrapper first, then the fakes
mkdir -p "${MS}/hpc/qos_xlarge_v2"
# ---- the fixture: a study folder with the real scripts, the files of the fixed list, dummy tables and gates
mkfix() {
  rm -rf "${MS}"; mkdir -p "${MS}"/{R,hpc/qos_xlarge_v2,scripts,isolation,log,design,"results_hpc/l2d/${LABEL}/tables",lib_l2d_cpl_code/sim/landscape,lib_l2d_cpl_rvsim/rvsim,lib_alfak_dev_f93b2d2/alfakR/R}
  cp "${STUDY}"/R/*.R "${MS}/R/"; cp "${STUDY}"/hpc/*.sh "${STUDY}/hpc/l2d_cpl_fc_protocol_list_Ver3.txt" "${MS}/hpc/"; cp "${STUDY}/hpc/qos_xlarge_v2/sbatch" "${MS}/hpc/qos_xlarge_v2/"; cp "${STUDY}"/scripts/*.sh "${STUDY}"/scripts/*.py "${MS}/scripts/" 2>/dev/null; cp "${STUDY}/isolation/SEALED.tsv" "${MS}/isolation/"
  cp "${STUDY}/design/D2d_COUPLING_FC_r4.md" "${MS}/design/"
  for f in BUILD.tsv sim/sim_api.R sim/landscape/kn_landscape.R sim/landscape/landscape.R; do echo "dummy $f" > "${MS}/lib_l2d_cpl_code/${f}"; done; echo "dummy" > "${MS}/lib_l2d_cpl_rvsim/rvsim/sources.tsv"; echo d > "${MS}/lib_alfak_dev_f93b2d2/alfakR/DESCRIPTION"; echo r > "${MS}/lib_alfak_dev_f93b2d2/alfakR/R/alfakR.rdb"
  echo "sif" > "${MS}/sif.img"; printf 'efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9\n7 8\n' > "${MS}/log/sif_verified.txt"
  local t="${MS}/results_hpc/l2d/${LABEL}/tables"
  for k in landscapes populations datasets manifest; do printf 'a\tb\n1\t2\n' > "${t}/l2d_cpl_${k}.tsv"; done
  for k in ref_first ref_main fc_first fc_main fc_first_u4 fc_main_u4 check probe units; do printf 'task\tx\tsplit\n1\ta\tdevelopment\n2\tb\tdevelopment\n3\tc\tdevelopment\n4\td\tdevelopment\n5\te\tdevelopment\n' > "${t}/tasks_l2d_cpl_fc_${k}.tsv"; done
  { printf 'role\tfile\tsha256\n'; for k in ref_first ref_main fc_first fc_main fc_first_u4 fc_main_u4 check probe units; do printf 'output\ttables/tasks_l2d_cpl_fc_%s.tsv\t%s\n' "$k" "$(shasum -a 256 "${t}/tasks_l2d_cpl_fc_${k}.tsv" | awk '{print $1}')"; done; printf 'provisional\tno\tNA\n'; } > "${t}/tasks_l2d_cpl_fc_manifest.tsv"
}
# the protocol file: from the fixed list (v2) or one line (the first version's check passes it)
write_protocol() {   # kind: full | one
  local pf="${MS}/results_hpc/l2d/${LABEL}/protocol_fc_sha256.txt"; rm -f "${pf}"
  if [[ "$1" == full ]]; then
    local line p opt
    while IFS= read -r line; do line="${line%%#*}"; line="$(echo "${line}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"; [[ -n "${line}" ]] || continue; opt=0; [[ "${line}" == \?* ]] && { opt=1; line="${line#\?}"; }; p="${line//@LABEL@/${LABEL}}"
      [[ -e "${MS}/${p}" ]] || { [[ ${opt} == 1 ]] && continue; echo "fixture: ${p} is missing" >&2; continue; }; printf '%s  %s\n' "$(shasum -a 256 "${MS}/${p}" | awk '{print $1}')" "${p}" >> "${pf}"; done < "${MS}/hpc/l2d_cpl_fc_protocol_list_Ver3.txt"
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
  OUT="$(cd "${MS}" && env -i HOME="${FAKE}/hm" PATH="${MS}/hpc/qos_xlarge_v2:${FAKE}/bin:/usr/bin:/bin:/usr/sbin:/sbin" FAKE_DIR="${FAKE}" KN_HPC_STUDY_DIR="${MS}" KN_SIF="${MS}/sif.img" /opt/homebrew/bin/bash -c 'stat() { if [[ "$1" == -c ]]; then echo "7 8"; else command stat "$@"; fi; }; date() { if [[ "${1:-}" == --iso-8601=seconds ]]; then command date "+%Y-%m-%dT%H:%M:%S%z"; else command date "$@"; fi; }; sha256sum() { shasum -a 256 "$@"; }; export -f stat date sha256sum; exec bash "$@"' bash "$@" 2>&1)"; RC=$?   # the scripts source /etc/profile, whose path_helper puts the system commands before the fakes: stat, date and sha256sum are exported functions, which come before any PATH lookup
}
last_sbatch() { tail -n "${1:-1}" "${FAKE}/sbatch.log"; }
TBL="results_hpc/l2d/${LABEL}/tables"
# ================================================================== the first version and Ver2, side by side
for V in first ver3; do
  if [[ "$V" == first ]]; then SUB=hpc/l2d_cpl_fc_submit.sh; JOB=hpc/l2d_cpl_fc_job_submit.sh; else SUB=hpc/l2d_cpl_fc_submit_Ver3.sh; JOB=hpc/l2d_cpl_fc_job_submit_Ver4.sh; fi
  echo "== ${V}: ${SUB}"
  mkfix; if [[ "$V" == first ]]; then write_protocol one; else write_protocol full; fi; gates c; : > "${FAKE}/sbatch.log"; rm -f "${FAKE}/ids"
  PINNED="lib_alfak_dev_f93b2d2"
  # ---- audit 4: the queue's time limit
  run "${SUB}" forecast "${TBL}/tasks_l2d_cpl_fc_ref_first.tsv" --fc-label "${LABEL}" --mem 8G --queue xlarge --lib "${PINNED}" --estimate "test"
  q4_sub=$RC; arr="$(grep 'array=' "${FAKE}/sbatch.log" | grep -v 'name=kn2_l2d_cpl_fc_prep' | grep -v 'add_hours' | tail -1)"
  if [[ "$V" == first ]]; then ok "$([[ ${q4_sub} != 0 ]] && echo 0 || echo 1)" "audit 4, the first version with --queue xlarge is refused by the queue (12:00:00 above the limit of xlarge): exit ${q4_sub}"
  else ok "$([[ ${q4_sub} == 0 && "${arr}" == *"qos=xlarge"*"time=04:00:00"* ]] && echo 0 || echo 1)" "audit 4, Ver2 with --queue xlarge: the array is submitted with qos xlarge and 04:00:00 (final line: ${arr:0:90})"; fi
  : > "${FAKE}/sbatch.log"; rm -f "${FAKE}/ids"
  run "${SUB}" forecast "${TBL}/tasks_l2d_cpl_fc_ref_first.tsv" --fc-label "${LABEL}" --mem 8G --queue xlarge --time 12:00:00 --lib "${PINNED}" --estimate "test"
  if [[ "$V" == ver3 ]]; then ok "$([[ ${RC} != 0 && "${OUT}" == *"above the limit of the queue"* ]] && echo 0 || echo 1)" "audit 4, Ver2 refuses --queue xlarge with --time 12:00:00 (the wrapper would not cut it)"; fi
  : > "${FAKE}/sbatch.log"; rm -f "${FAKE}/ids"
  run "${SUB}" forecast "${TBL}/tasks_l2d_cpl_fc_ref_first.tsv" --fc-label "${LABEL}" --mem 8G --lib "${PINNED}" --estimate "test"; arr="$(grep -v 'name=kn2_l2d_cpl_fc_prep' "${FAKE}/sbatch.log" | grep -v add_hours | tail -1)"
  ok "$([[ ${RC} == 0 && "${arr}" == *"qos=xlarge"*"time=04:00:00"* ]] && echo 0 || echo 1)" "${V}: without --queue (xxlarge) the wrapper first on the PATH rewrites qos to xlarge and the time to 04:00:00 (final line: ${arr:0:80})"
  # ---- audit 3: the U4 forms need the U4 gate in stage C's own form
  : > "${FAKE}/sbatch.log"; rm -f "${FAKE}/ids"
  run "${SUB}" forecast "${TBL}/tasks_l2d_cpl_fc_fc_first_u4.tsv" --fc-label "${LABEL}" --mem 4G --queue xlarge --time 04:00:00 --lib "${PINNED}" --estimate "test"
  if [[ "$V" == first ]]; then ok "$([[ ${RC} != 0 && "${OUT}" == *"is not label="* ]] && echo 0 || echo 1)" "audit 3, the first version reads stage C's U4 gate file as six lines and refuses it (\"line 2 ... is not label=\")"
  else ok "$([[ ${RC} == 0 ]] && echo 0 || echo 1)" "audit 3, Ver2 reads log/gate_l2d_cpl_u4modes.txt in stage C's own form (PASS, build_sha256=, label=): the U4 array is submitted"; fi
  # ---- audit 5b: a protocol file with ONE line
  if [[ "$V" == first ]]; then write_protocol one; else (cd "${MS}" && head -1 "results_hpc/l2d/${LABEL}/protocol_fc_sha256.txt" > "${FAKE}/one.txt"; cp "${FAKE}/one.txt" "results_hpc/l2d/${LABEL}/protocol_fc_sha256.txt"); fi
  gates c; : > "${FAKE}/sbatch.log"; rm -f "${FAKE}/ids"
  run "${SUB}" forecast "${TBL}/tasks_l2d_cpl_fc_ref_first.tsv" --fc-label "${LABEL}" --mem 8G --queue xlarge --time 04:00:00 --lib "${PINNED}" --estimate "test"
  if [[ "$V" == first ]]; then ok "$([[ ${RC} == 0 ]] && echo 0 || echo 1)" "audit 5b, the first version accepts a protocol file with one line (the defect, shown)"; else ok "$([[ ${RC} != 0 && "${OUT}" == *"lacks"* ]] && echo 0 || echo 1)" "audit 5b, Ver2 refuses a protocol file with one line: it lacks a name of the fixed list"; fi
  if [[ "$V" == ver3 ]]; then write_protocol full; gates c; fi
  # ---- audit 19: a list with commas
  : > "${FAKE}/sbatch.log"; rm -f "${FAKE}/ids"
  run "${SUB}" forecast "${TBL}/tasks_l2d_cpl_fc_ref_first.tsv" --fc-label "${LABEL}" --mem 8G --queue xlarge --lib "${PINNED}" --list 1,3,5 --estimate "test"; arr="$(grep 'array=' "${FAKE}/sbatch.log" | grep -v 'name=kn2_l2d_cpl_fc_prep' | grep -v add_hours | tail -1)"
  if [[ "$V" == first ]]; then ok "$([[ "${arr}" != *"array=1,3,5"* ]] && echo 0 || echo 1)" "audit 19, the first version: --list 1,3,5 inside --export gave an array that is not 1,3,5 (Slurm's comma rule; final line: $(echo "${arr}" | sed -n 's/.*\(array=[^[:space:]]*\).*/\1/p'))"
  else ok "$([[ "${arr}" == *"array=1,3,5"* ]] && echo 0 || echo 1)" "audit 19, Ver2: --list 1,3,5 reaches the array as 1,3,5 (the list goes through the exported environment)"; fi
  # ---- audit 7: --constraint (Ver2 only: the first version has no such option)
  if [[ "$V" == ver3 ]]; then
    : > "${FAKE}/sbatch.log"; rm -f "${FAKE}/ids"
    run "${SUB}" forecast "${TBL}/tasks_l2d_cpl_fc_check.tsv" --fc-label "${LABEL}" --mem 8G --queue xlarge --method ref_true_landscape --list 2,4 --constraint "xeon,avx512" --check-sub r2rerun --lib "${PINNED}" --estimate "test"; arr="$(grep 'array=' "${FAKE}/sbatch.log" | grep -v 'name=kn2_l2d_cpl_fc_prep' | grep -v add_hours | tail -1)"
    ok "$([[ ${RC} == 0 && "${arr}" == *"constraint=xeon&avx512"* && "${arr}" == *"array=2,4"* && "${arr}" == *"KN_L2D_CHECK_SUB=r2rerun"* ]] && echo 0 || echo 1)" "audit 7, a rerun of R2: the array carries --constraint (the kind of the stored side's node, a comma as AND) and the folder r2rerun"
    run "${SUB}" forecast "${TBL}/tasks_l2d_cpl_fc_check.tsv" --fc-label "${LABEL}" --mem 8G --queue xlarge --method ref_true_landscape --constraint unknown --lib "${PINNED}" --estimate "test"; ok "$([[ ${RC} != 0 && "${OUT}" == *"unknown"* ]] && echo 0 || echo 1)" "audit 7, a kind unknown is a stop"
    run "${SUB}" forecast "${TBL}/tasks_l2d_cpl_fc_ref_first.tsv" --fc-label "${LABEL}" --mem 8G --queue xlarge --check-sub r2rerun --lib "${PINNED}" --estimate "test"; ok "$([[ ${RC} != 0 && "${OUT}" == *"check table only"* ]] && echo 0 || echo 1)" "audit 7, --check-sub is for the check table only"
    est="$(tail -3 "${MS}/log/L2D_hpc_estimates.md")"; ok "$([[ "${est}" == *"wall time limit 04:00:00"* ]] && echo 0 || echo 1)" "audit 24, the estimate lines say the time the queue sets (04:00:00, not 12:00:00)"
  fi
  # ---- every kind of single job to the final sbatch line (job_submit): Ver2 modes
  if [[ "$V" == ver3 ]]; then
    : > "${FAKE}/sbatch.log"; rm -f "${FAKE}/ids"; U="${TBL}/tasks_l2d_cpl_fc_units.tsv"; mkdir -p "${MS}/results_hpc/l2d/${LABEL}/fc_units_u1" "${MS}/results_hpc/l2d/${LABEL}/prefit"; : > "${MS}/results_hpc/l2d/${LABEL}/prefit/p.tsv"; : > "${MS}/${TBL}/kinds.tsv"; : > "${MS}/${TBL}/rows.txt"
    mkdir -p "${MS}/log/L2d_cpl"; for k in ref_first ref_main fc_first fc_first_u4 fc_main fc_main_u4 probe check; do printf '9001\t2026\tarray\t%s/tasks_l2d_cpl_fc_%s.tsv\tforecast\t0\t1-5\t5\n' "${TBL}" "$k" >> "${MS}/log/L2d_cpl/fc_jobs.tsv"; done
    jm() { local mode="$1"; shift; run "${JOB}" "${mode}" --fc-label "${LABEL}" --queue xlarge --estimate "test" "$@"; local fin; fin="$(grep 'script=l2d_cpl_fc_job_Ver4.sh' "${FAKE}/sbatch.log" | tail -1)"; ok "$([[ ${RC} == 0 && "${fin}" == *"qos=xlarge"*"time=04:00:00"* ]] && echo 0 || echo 1)" "job_submit ${mode} $*: submitted with qos xlarge and 04:00:00 (final line ${fin:0:70})"; }
    for k in ref_first ref_main fc_first fc_first_u4 fc_main fc_main_u4 units; do mv "${MS}/${TBL}/tasks_l2d_cpl_fc_${k}.tsv" "${MS}/${TBL}/hold_${k}.tsv"; done
    jm make-tasks -- plan --datasets "${TBL}/l2d_cpl_datasets.tsv" --populations "${TBL}/l2d_cpl_populations.tsv"
    for k in ref_first ref_main fc_first fc_first_u4 fc_main fc_main_u4 units; do mv "${MS}/${TBL}/hold_${k}.tsv" "${MS}/${TBL}/tasks_l2d_cpl_fc_${k}.tsv"; done
    mv "${MS}/results_hpc/l2d/${LABEL}/protocol_fc_sha256.txt" "${FAKE}/protocol_hold.txt"; jm protocol -- --prefit-dir "results_hpc/l2d/${LABEL}/prefit"; mv "${FAKE}/protocol_hold.txt" "${MS}/results_hpc/l2d/${LABEL}/protocol_fc_sha256.txt"
    jm axis -- --prefit-dir "results_hpc/l2d/${LABEL}/prefit"
    jm presence -- --source-table "${TBL}/tasks_l2d_cpl_fc_check.tsv" --s1-dir "${TBL}"
    jm checks -- --tasks "${TBL}/tasks_l2d_cpl_fc_check.tsv"
    jm checks -- --tasks "${TBL}/tasks_l2d_cpl_fc_check.tsv" --tag kinds --node-kinds "${TBL}/kinds.tsv"
    jm probe -- --tasks "${TBL}/tasks_l2d_cpl_fc_probe.tsv"
    jm classify -- fc_first --tasks "${TBL}/tasks_l2d_cpl_fc_fc_first.tsv"
    jm refcheck --constraint "xeon,avx512" -- --units-table "${U}" --slot first --eval-only --rows-file "${TBL}/rows.txt"
    jm refcheck -- --units-table "${U}" --slot all --part 1 --of 2
    jm refcheck -- --units-table "${U}" --slot all --tag kinds --rows-file "${TBL}/rows.txt" --node-kinds "${TBL}/kinds.tsv"
    jm refcollect -- --units-table "${U}" --slot first
    jm seconds -- --tasks "${TBL}/tasks_l2d_cpl_fc_fc_first.tsv"
    jm tables --score-label S1 -- --units-table "${U}" --units-tag u1 --checks-dir "${TBL}" --refcheck-dir "${TBL}" --probe-table "${TBL}/tasks_l2d_cpl_fc_probe.tsv" --kept-dir "results_hpc/l2d/${LABEL}/prefit" --set-axis-file "results_hpc/l2d/${LABEL}/prefit/p.tsv"
    run "${JOB}" tables --fc-label "${LABEL}" --queue xlarge --estimate t --score-label S2 -- --units-table "${U}" --units-tag u1 --checks-file "${TBL}/rows.txt"; ok "$([[ ${RC} != 0 && "${OUT}" == *"unknown argument --checks-file"* ]] && echo 0 || echo 1)" "audit 6, --tables takes no checks file put together by hand: refused at the submitter"
    run "${JOB}" refcheck --fc-label "${LABEL}" --queue xlarge --constraint unknown --estimate t -- --units-table "${U}" --slot first; ok "$([[ ${RC} != 0 && "${OUT}" == *"unknown"* ]] && echo 0 || echo 1)" "audit 7, job_submit: --constraint unknown is a stop"
    : > "${FAKE}/sbatch.log"; run "${JOB}" compare --fc-label "${LABEL}" --queue xlarge --estimate t -- results_hpc/l2d/${LABEL}/tables results_hpc/l2d/${LABEL}/prefit; ok "$([[ ${RC} == 0 ]] && echo 0 || echo 1)" "job_submit compare: submitted"
    # the add-hours monitors: every submission is followed by one in qos small, threshold changed to 1 hour by the wrapper
    nmon="$(grep -c 'script=submit_hourly_add_hours.sh' "${FAKE}/sbatch.log")"; nj="$(grep -c 'script=l2d_cpl_fc_job_Ver4.sh' "${FAKE}/sbatch.log")"; ok "$([[ ${nmon} == ${nj} && ${nj} -ge 1 ]] && echo 0 || echo 1)" "every single job has its add-hours monitor (${nmon} monitors for ${nj} jobs in the last block)"
  fi
done
echo; echo "${pass} passed, ${fail} failed"; [[ ${fail} == 0 ]]
