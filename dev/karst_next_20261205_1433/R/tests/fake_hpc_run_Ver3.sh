#!/usr/bin/env bash
# fake_hpc_run_Ver3.sh MS FAKE SCRIPT ARGS... -- runs a submitter or job script of the study folder MS (a mirror, see R/tests/kn_l2d_cpl_fc_mirror_Ver3.R) on the fake PATH of the shell tests (step L2D_C.F4_fix2): a FAKE sbatch
# that enforces the queue's time limit and Slurm's comma rule and writes every final line to FAKE/sbatch.log, and plays the preparation job; a fake squeue, sacct, apptainer, stat, date and sha256sum; the REAL queue wrapper first on the PATH.
# The submitter's output goes to stdout, its exit status is this script's. Nothing runs on a cluster. Used by R/tests/test_kn_l2d_cpl_fc_node_Ver3.R for the submission lines of the node rule.
set -u
MS="$1"; FAKE="$2"; shift 2
mkdir -p "${FAKE}/bin" "${FAKE}/hm"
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
ln -sf /opt/homebrew/bin/bash "${FAKE}/bin/bash"   # the scripts are written for bash 4 or later (declare -A); the Mac's /bin/bash is 3.2
chmod +x "${FAKE}"/bin/*; printf '#!/usr/bin/env bash\nexit 0\n' > "${FAKE}/hm/submit_hourly_add_hours.sh"; chmod +x "${FAKE}/hm/submit_hourly_add_hours.sh"

[[ -f "${MS}/sif.img" ]] || echo "sif" > "${MS}/sif.img"; mkdir -p "${MS}/log"; printf 'efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9\n7 8\n' > "${MS}/log/sif_verified.txt"
printf '#!/usr/bin/env bash\nexit 0\n' > "${FAKE}/hm/submit_hourly_add_hours.sh"; chmod +x "${FAKE}/hm/submit_hourly_add_hours.sh"
cd "${MS}" && env -i HOME="${FAKE}/hm" PATH="${MS}/hpc/qos_xlarge_v2:${FAKE}/bin:/usr/bin:/bin:/usr/sbin:/sbin" FAKE_DIR="${FAKE}" KN_HPC_STUDY_DIR="${MS}" KN_SIF="${MS}/sif.img" /opt/homebrew/bin/bash -c 'stat() { if [[ "$1" == -c ]]; then echo "7 8"; else command stat "$@"; fi; }; date() { if [[ "${1:-}" == --iso-8601=seconds ]]; then command date "+%Y-%m-%dT%H:%M:%S%z"; else command date "$@"; fi; }; sha256sum() { shasum -a 256 "$@"; }; export -f stat date sha256sum; exec bash "$@"' bash "$@" 2>&1
