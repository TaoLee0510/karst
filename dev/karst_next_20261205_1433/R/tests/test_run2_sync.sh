#!/usr/bin/env bash
# Test of hpc/run2_sync.sh with a mock ssh, rsync and squeue (step SYNC2-prep). Runs on the Mac; no real ssh, rsync, sbatch or HPC.
#   bash R/tests/test_run2_sync.sh          (about 1 minute; no R process)
# The study's files are copied into a temporary study folder; the "HPC" is another temporary folder. The mock ssh runs the remote command in a local
# shell (stdin passed on); the mock rsync strips the user@host: prefix and runs the real rsync on the two local folders (so --files-from, --checksum and
# --itemize-changes are really used); the mock squeue prints the file ${MOCK_DIR}/squeue.txt (or fails when ${MOCK_DIR}/squeue_fail exists).
set -uo pipefail
STUDY="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
T="$(mktemp -d)"; trap 'rm -rf "${T}"' EXIT
K="${T}/study"; B="${T}/bin"; D="${T}/hpc_study"; mkdir -p "${K}" "${B}" "${D}"
REAL_RSYNC="$(command -v rsync)"
cp -R "${STUDY}/R" "${STUDY}/hpc" "${STUDY}/patches" "${STUDY}/isolation" "${K}/"
mkdir -p "${K}/build/d2" "${K}/design/tables" "${K}/scripts" "${K}/log" "${K}/results/run2/tables"
cp -R "${STUDY}/build/d2/src_db9893c" "${K}/build/d2/"; cp "${STUDY}"/build/d2/{EXPORT.sha256,make_src_d2.sh,d2_build_common.sh} "${K}/build/d2/"
cp "${STUDY}"/design/{RECORD_SPEC,D1_MEASURES,E1_FORECAST_MEASURES}.md "${K}/design/"; cp "${STUDY}"/design/tables/{datasets,populations}.tsv "${K}/design/tables/"
cp "${STUDY}/scripts/kn_static_check.sh" "${K}/scripts/"
cp "${STUDY}"/design/tables/{datasets_bias,landscapes}.tsv "${K}/design/tables/"
# the stage-1 landscape code files (audit F2): only these ones, copied with their folders
for f in sim/sim_api.R sim/landscape/kn_landscape.R sim/landscape/landscape.R sim/landscape/landscape.h sim/landscape/landscape_eval.cpp sim/abm_karst/abm.cpp sim/abm_alfak/extensions.patch sim/abm_alfak/speed_B.patch expansion/families/params/nk.tsv expansion/families/params/subunit.tsv; do
  mkdir -p "${K}/landscape/code/$(dirname "${f}")"; cp "${STUDY}/landscape/code/${f}" "${K}/landscape/code/${f}"; done
# things that must never be copied
mkdir -p "${K}/build/d2/lib_d2_base" "${K}/build/d2/stages" "${K}/build/d2/src_d2"
echo x > "${K}/build/d2/lib_d2_base/f"; echo x > "${K}/build/d2/stages/f"; echo x > "${K}/build/d2/src_d2/f"
printf 'PASS\nlibrary_md5=mac\n' > "${K}/log/gate_d2_identity.txt"; echo x > "${K}/log/builds.tsv"; echo x > "${K}/results/run2/tables/tasks_run2_truth.tsv"
# stage 1 put these on the HPC (the prerequisites)
pre=(hpc/env.sh hpc/study_path.sh hpc/queue_check_remote.sh R/kn_boot_guard.R R/kn_guard.R R/kn_rules_v4.R design/tables/datasets.tsv design/tables/populations.tsv
     R/kn_task_common.R R/kn_tables_lib.R R/kn_tables_v4.R R/kn_build.R design/tables/datasets_bias.tsv design/tables/landscapes.tsv
     landscape/code/sim/sim_api.R landscape/code/sim/landscape/kn_landscape.R landscape/code/sim/landscape/landscape.R landscape/code/sim/landscape/landscape.h
     landscape/code/sim/landscape/landscape_eval.cpp landscape/code/sim/abm_karst/abm.cpp landscape/code/sim/abm_alfak/extensions.patch
     landscape/code/sim/abm_alfak/speed_B.patch landscape/code/expansion/families/params/nk.tsv landscape/code/expansion/families/params/subunit.tsv hpc/verify_sif.sh)
put_pre() { for f in "${pre[@]}"; do mkdir -p "${D}/$(dirname "${f}")"; cp "${K}/${f}" "${D}/${f}"; done; }
put_pre
cat > "${B}/ssh" <<'MOCK'
#!/usr/bin/env bash
# mock ssh HOST COMMAND: runs COMMAND in a local bash (stdin passed on)
echo "ssh $*" >> "${MOCK_DIR}/ssh_calls.txt"; shift; [[ "${MOCK_BANNER:-0}" == 1 ]] && echo "Welcome to the cluster. Notice: maintenance on Sunday."
# MOCK_SILENT_HASH=1: the hash step (`bash -s`) gives no answer at all; MOCK_DROP=PATH: that one path's line is dropped from the answer of the hash step
[[ "${MOCK_SILENT_HASH:-0}" == 1 && "$1" == "bash -s" ]] && { cat > /dev/null; exit 0; }
[[ -n "${MOCK_DROP:-}" && "$1" == "bash -s" ]] && { bash -c "$1" | grep -v "  ${MOCK_DROP}$"; exit 0; }
exec bash -c "$1"
MOCK
cat > "${B}/rsync" <<MOCK
#!/usr/bin/env bash
echo "rsync \$*" >> "\${MOCK_DIR}/rsync_calls.txt"
args=(); for a in "\$@"; do args+=("\${a#*@mockhost:}"); done
${REAL_RSYNC} "\${args[@]}" || exit \$?
if [[ "\${MOCK_RSYNC_CORRUPT:-0}" == 1 && -f "\${KN_HPC_STUDY_DIR}/R/kn_d2_lib.R" ]]; then printf 'x' >> "\${KN_HPC_STUDY_DIR}/R/kn_d2_lib.R"; fi
exit 0
MOCK
cat > "${B}/squeue" <<'MOCK'
#!/usr/bin/env bash
[[ -e "${MOCK_DIR}/squeue_fail" ]] && exit 1
cat "${MOCK_DIR}/squeue.txt" 2>/dev/null; exit 0
MOCK
chmod +x "${B}"/*
export PATH="${B}:${PATH}" MOCK_DIR="${T}" KN_HPC_HOST="tester@mockhost" KN_HPC_STUDY_DIR="${D}" KN_HPC_RESULTS_IN="${T}/old_study/results"
export B
ssh() { "${B}/ssh" "$@"; }; rsync() { "${B}/rsync" "$@"; }; squeue() { "${B}/squeue" "$@"; }; export -f ssh rsync squeue
: > "${T}/squeue.txt"
pass=0; fail=0
check() { if eval "$2"; then echo "PASS $1"; pass=$((pass + 1)); else echo "FAIL $1"; fail=$((fail + 1)); [[ -f "${T}/out.txt" ]] && sed "s/^/   | /" "${T}/out.txt" | tail -12; fi; }
run() { (cd "${K}" && bash hpc/run2_sync.sh "$@") > "${T}/out.txt" 2>&1; echo $?; }
nfiles() { find "${D}" -type f | wc -l | tr -d ' '; }
base_files="$(nfiles)"
# ---- DRY
check "DRY=1: exit 0, lists files with sha256, copies nothing, says so" '[[ "$(DRY=1 run)" == 0 ]] && grep -q "nothing copied" "${T}/out.txt" && grep -q "^[0-9a-f]\{64\}  R/kn_d2_lib.R$" "${T}/out.txt" && [[ "$(nfiles)" == "${base_files}" ]]'
dry_n="$(grep -c '^[0-9a-f]\{64\}  ' "${T}/out.txt")"
check "the sync list holds no log/ file at all (log/gate_d2_identity.txt and log/builds.tsv are not in it)" '! grep -q "^[0-9a-f]\{64\}  log/" "${T}/out.txt" && ! grep -q "gate_d2_identity" "${T}/out.txt"'
check "the list holds none of: Mac libraries, stages, src_d2, results, task tables" '! grep -qE "  (build/d2/(lib_d2|stages|src_d2)|results|build/lib_)" "${T}/out.txt" && ! grep -q "tasks_run2_" "${T}/out.txt"'
check "the list holds the stage-2 code, tests, hpc scripts, patches, export, designs, static check, register" \
  'for p in R/kn_run2_task.R R/kn_run2_make_tables.R R/kn_e2_fit.R R/kn_d2_oracle.R R/kn_measures.R R/kn_forecast_measures.R R/kn_split_guard.R R/kn_split_guard_check.R R/tests/test_kn_d2.R R/tests/test_kn_split_guard.R R/tests/test_run2_sync.sh R/tests/test_alfak_build_github.sh hpc/run2_submit.sh hpc/d2_build.sh hpc/d2_identity.sh hpc/alfak_build_github.sh patches/ORDER.tsv patches/d2/05_d2_OL1.patch build/d2/src_db9893c/DESCRIPTION build/d2/EXPORT.sha256 build/d2/make_src_d2.sh build/d2/d2_build_common.sh design/RECORD_SPEC.md design/D1_MEASURES.md design/E1_FORECAST_MEASURES.md scripts/kn_static_check.sh isolation/SEALED.tsv; do grep -q "  ${p}$" "${T}/out.txt" || { echo "missing in list: ${p}"; exit 1; }; done'
check "the D2 Ver3 hashes show in the list (kn_d2_lib dac1ef3a, kn_d2_fit fae37df4, test_kn_d2 a8c91d2b)" 'grep -q "^dac1ef3a[0-9a-f]*  R/kn_d2_lib.R$" "${T}/out.txt" && grep -q "^fae37df4[0-9a-f]*  R/kn_d2_fit.R$" "${T}/out.txt" && grep -q "^a8c91d2b[0-9a-f]*  R/tests/test_kn_d2.R$" "${T}/out.txt"'
# ---- refusals
check "a destination that is the old study folder is refused" '[[ "$(KN_HPC_STUDY_DIR="${T}/old_study" run)" == 1 ]] && grep -q "old study folder" "${T}/out.txt"'
printf 'kn_fit_karst|%s/results\n' "${D}" > "${T}/squeue.txt"; mkdir -p "${D}/results"
check "a kn_* job running from the destination: refused, nothing copied" '[[ "$(run)" == 1 ]] && grep -q "job(s) run from" "${T}/out.txt" && [[ "$(nfiles)" == "${base_files}" ]]'
mkdir -p "${T}/other_study"; printf 'kn_fit_karst|%s\nsomeone_job|%s\n' "${T}/other_study" "${D}" > "${T}/squeue.txt"
check "a kn_* job of another study folder, and a job not named kn_*, do not block (copy runs)" '[[ "$(run)" == 0 ]] && grep -q "^OK: " "${T}/out.txt"'
printf 'kn2_fit_karst|%s/results\n' "${D}" > "${T}/squeue.txt"; rm -rf "${D}"; mkdir -p "${D}/results"; put_pre; b0="$(nfiles)"
check "a kn2_* job (stage-2 array) running from the destination: refused, nothing copied (audit F4)" '[[ "$(run)" == 1 ]] && grep -q "kn_\*, kn2_\* or run2_\* job(s) run from" "${T}/out.txt" && [[ "$(nfiles)" == "${b0}" ]]'
printf 'run2_tables|%s\n' "${D}" > "${T}/squeue.txt"
check "a run2_* job (the table job) running from the destination: refused, nothing copied" '[[ "$(run)" == 1 ]] && grep -q "run2_\* job" "${T}/out.txt" && [[ "$(nfiles)" == "${b0}" ]]'
rm -rf "${D}"; mkdir -p "${D}" "${T}/other_study/sub"; put_pre
printf 'kn2_fit_karst|%s/sub\nrun2_tables|%s\n' "${T}/other_study" "${T}/other_study" > "${T}/squeue.txt"
check "a kn2_* job and a run2_* job of ANOTHER study folder do not block (R6): the copy runs" '[[ "$(run)" == 0 ]] && grep -q "^OK: " "${T}/out.txt"'
rm -rf "${D}"; mkdir -p "${D}"; put_pre; : > "${T}/squeue.txt"; touch "${T}/squeue_fail"
check "the queue cannot be read: refused, nothing copied" '[[ "$(run)" == 1 ]] && grep -q "refused" "${T}/out.txt" && [[ "$(nfiles)" == "${base_files}" ]]'
rm -f "${T}/squeue_fail"
cp "${K}/build/d2/EXPORT.sha256" "${T}/EXPORT.keep"; rm "${K}/build/d2/EXPORT.sha256"
check "a required file is missing: refused before anything is sent" '[[ "$(run)" == 1 ]] && grep -q "does not exist" "${T}/out.txt" && [[ "$(nfiles)" == "${base_files}" ]]'
cp "${T}/EXPORT.keep" "${K}/build/d2/EXPORT.sha256"
echo x > "${K}/hpc/run2_gate_x.sh"
check "a file of the globs that is a gate: refused (the list never holds a gate)" '[[ "$(run)" == 1 ]] && grep -q "never copied" "${T}/out.txt" && [[ "$(nfiles)" == "${base_files}" ]]'
rm "${K}/hpc/run2_gate_x.sh"
sed 's/^[0-9a-f]*  R\/kn_d2_lib.R$/0000000000000000000000000000000000000000000000000000000000000000  R\/kn_d2_lib.R/' <<< "$(DRY=1 run >/dev/null; grep '^[0-9a-f]\{64\}  ' "${T}/out.txt")" > "${T}/expect_bad.txt"
check "EXPECT with a hash that differs from the local file: refused, nothing copied" '[[ "$(EXPECT="${T}/expect_bad.txt" run)" == 1 ]] && grep -q "not exactly the EXPECT list" "${T}/out.txt" && [[ "$(nfiles)" == "${base_files}" ]]'
check "LIST_ONLY=1: prints the list, makes no ssh and no rsync call" 'n1=$(wc -l < "${T}/ssh_calls.txt"); r1=$(wc -l < "${T}/rsync_calls.txt"); [[ "$(LIST_ONLY=1 run)" == 0 ]] && [[ "$(grep -c "^[0-9a-f]\{64\}  " "${T}/out.txt")" == "${dry_n}" ]] && [[ "$(wc -l < "${T}/ssh_calls.txt")" == "${n1}" && "$(wc -l < "${T}/rsync_calls.txt")" == "${r1}" ]]'
LIST_ONLY=1 run >/dev/null; grep '^[0-9a-f]\{64\}  ' "${T}/out.txt" > "${T}/expect_full.txt"
grep -v '  R/kn_d2_oracle.R$' "${T}/expect_full.txt" > "${T}/expect_short.txt"
check "EXPECT that lacks a local file (the list holds a file not in EXPECT): refused, nothing copied (audit F6)" '[[ "$(EXPECT="${T}/expect_short.txt" run)" == 1 ]] && grep -q "not exactly the EXPECT list" "${T}/out.txt" && [[ "$(nfiles)" == "${base_files}" ]]'
: > "${T}/expect_empty.txt"
check "an empty EXPECT file: refused" '[[ "$(EXPECT="${T}/expect_empty.txt" run)" == 1 ]] && grep -q "is empty" "${T}/out.txt"'
(cat "${T}/expect_full.txt"; echo "0000000000000000000000000000000000000000000000000000000000000000  R/not_here.R") > "${T}/expect_more.txt"
check "EXPECT that names a file that is not local: refused" '[[ "$(EXPECT="${T}/expect_more.txt" run)" == 1 ]] && grep -q "not exactly the EXPECT list" "${T}/out.txt"'
DRY=1 run >/dev/null; grep '^[0-9a-f]\{64\}  ' "${T}/out.txt" > "${T}/expect_ok.txt"
# ---- a real copy
check "copy: exit 0, 'OK', every listed file now on the HPC side" '[[ "$(EXPECT="${T}/expect_ok.txt" run)" == 0 ]] && grep -q "^OK: ${dry_n} file(s), every sha256 equal on both sides" "${T}/out.txt" && grep -q "EXPECT: the local list of ${dry_n} file(s) equals the EXPECT list exactly" "${T}/out.txt"'
check "copy: the remote files equal the local ones (sha256 both sides)" 'while read -r h p; do [[ "$(shasum -a 256 "${D}/${p}" | cut -d" " -f1)" == "${h}" ]] || exit 1; done < "${T}/expect_ok.txt"'
check "copy: no log file, no gate, no Mac library, no table output on the HPC side (log/ and results/ hold nothing copied)" '[[ ! -e "${D}/log/gate_d2_identity.txt" && ! -e "${D}/log/builds.tsv" && ! -e "${D}/build/d2/lib_d2_base" && ! -e "${D}/build/d2/stages" && ! -e "${D}/build/d2/src_d2" && ! -e "${D}/results/run2" && -d "${D}/log" && -d "${D}/logs" && -d "${D}/results" && -z "$(find "${D}/log" "${D}/results" -type f)" ]]'
check "copy: the output shows both sides' hashes per file, and the record file is written on the Mac side" 'grep -q "same  R/kn_d2_lib.R$" "${T}/out.txt" && ! grep -q DIFFERENT "${T}/out.txt" && [[ -n "$(ls "${K}"/log/run2_sync/*.tsv 2>/dev/null)" ]]'
check "copy: the prerequisites of stage 1 were compared (read only)" 'grep -q "^PREREQ: 25 stage-1 file(s)" "${T}/out.txt"'
check "copy: nothing is deleted on the HPC (an extra file there stays)" 'echo keep > "${D}/extra_on_hpc.txt"; [[ "$(run)" == 0 && -f "${D}/extra_on_hpc.txt" ]]'
check "a second copy changes no file (rsync itemize shows no transfer line)" '[[ "$(run)" == 0 ]] && ! grep -q "^>f" "${T}/out.txt"'
# ---- hash mismatch after the copy
rm -rf "${D}"; mkdir -p "${D}"; put_pre
check "a copied file that differs on the HPC side: exit 1 and DIFFERENT shown" '[[ "$(MOCK_RSYNC_CORRUPT=1 run)" == 1 ]] && grep -q "DIFFERENT  R/kn_d2_lib.R$" "${T}/out.txt" && grep -q "differs on the HPC" "${T}/out.txt"'
rm -rf "${D}"; mkdir -p "${D}"; put_pre
check "a banner line on stdout of the login does not turn equal files into DIFFERENT (audit F7): exit 0" '[[ "$(MOCK_BANNER=1 run)" == 0 ]] && ! grep -q DIFFERENT "${T}/out.txt" && grep -q "^OK: " "${T}/out.txt"'
# ---- prerequisites
rm -rf "${D}"; mkdir -p "${D}"; put_pre; echo "# changed" >> "${D}/R/kn_guard.R"
check "a stage-1 file on the HPC that differs from the Mac's: exit 1 after the copy, named" '[[ "$(run)" == 1 ]] && grep -q "stage-1 files on the HPC differ" "${T}/out.txt" && grep -q "kn_guard.R" "${T}/out.txt"'
check "the same with SKIP_PREREQ=1: exit 0" '[[ "$(SKIP_PREREQ=1 run)" == 0 ]]'
rm -rf "${D}"; mkdir -p "${D}"
check "a missing prerequisite on the HPC: exit 1, MISSING shown" '[[ "$(run)" == 1 ]] && grep -q "MISSING" "${T}/out.txt"'
# ---- R2: pairing by path; no answer from the HPC
rm -rf "${D}"; mkdir -p "${D}"; put_pre
check "R2: one remote line dropped by the login filter: exit 1, exactly that one path is not 'same', the others stay paired with their own hash" \
  '[[ "$(MOCK_DROP=R/kn_d2_oracle.R run)" == 1 ]] && [[ "$(grep -c "  same  " "${T}/out.txt")" == "$((dry_n - 1))" ]] && grep -q "ABSENT  .*R/kn_d2_oracle.R$" "${T}/out.txt" && ! grep -q "DIFFERENT  R/kn_d2_lib.R$" "${T}/out.txt" && grep -q "differs on the HPC or is missing" "${T}/out.txt" && grep -q "kn_d2_oracle.R" "${K}"/log/run2_sync/*.tsv'
rm -rf "${D}"; mkdir -p "${D}"; put_pre
check "R2: no answer at all from the hash step: exit 1 and 'no answer from the HPC' (not 'differs')" '[[ "$(MOCK_SILENT_HASH=1 run)" == 1 ]] && grep -q "no answer from the HPC" "${T}/out.txt" && ! grep -q "differs on the HPC" "${T}/out.txt"'
# ---- add-only mode (fix round 2, ruling 12:25 on R4)
addf=(R/kn_d4_score_lib.R hpc/d4_array_task.sh R/kn_e4_lib.R)
for f in "${addf[@]}"; do [[ -f "${K}/${f}" ]] || { echo "test setup: ${f} is missing in the study"; exit 1; }; done
for f in "${addf[@]}"; do printf '%s  %s\n' "$(shasum -a 256 "${K}/${f}" | cut -d' ' -f1)" "${f}"; done > "${T}/add_list.txt"
rm -rf "${D}"; mkdir -p "${D}/results"; b0="$(nfiles)"; printf 'kn2_fit_karst|%s/results\nkn_fit_karst|%s\n' "${D}" "${D}" > "${T}/squeue.txt"; q0="$(grep -c squeue "${T}/ssh_calls.txt" 2>/dev/null || true)"
check "add-only: files absent on the HPC are copied while this study's arrays run (no queue refusal); exactly the 3 files, nothing else, same bytes" \
  '[[ "$(ADD_ONLY=1 EXPECT="${T}/add_list.txt" run)" == 0 ]] && grep -q "^ADD-ONLY: 3 file(s) to copy" "${T}/out.txt" && grep -q "^OK: 3 file(s), every sha256 equal on both sides" "${T}/out.txt" && [[ "$(nfiles)" == "$((b0 + 3))" ]] && while read -r h p; do [[ "$(shasum -a 256 "${D}/${p}" | cut -d" " -f1)" == "${h}" ]] || exit 1; done < "${T}/add_list.txt" && ! grep -q "run from" "${T}/out.txt" && [[ -n "$(ls "${K}"/log/run2_sync/*_add.tsv 2>/dev/null)" ]]'
r1="$(wc -l < "${T}/rsync_calls.txt")"
check "add-only: the rsync call has --ignore-existing and --no-perms, no --partial, no --delete (S1, S2)" 'l="$(grep "^rsync" "${T}/rsync_calls.txt" | tail -1)"; [[ "${l}" == *--ignore-existing* && "${l}" == *--no-perms* && "${l}" != *--partial* && "${l}" != *--delete* ]]'
check "add-only: a second run skips the equal files (0 to copy, 3 equal, no rsync call), exit 0" '[[ "$(ADD_ONLY=1 EXPECT="${T}/add_list.txt" run)" == 0 ]] && grep -q "^ADD-ONLY: 0 file(s) to copy (absent on the HPC), 3 equal there" "${T}/out.txt" && [[ "$(wc -l < "${T}/rsync_calls.txt")" == "${r1}" ]]'
check "full mode with the same running arrays is still refused, nothing copied" '[[ "$(run)" == 1 ]] && grep -q "job(s) run from" "${T}/out.txt" && [[ "$(nfiles)" == "$((b0 + 3))" ]]'
echo "# other bytes on the HPC" >> "${D}/R/kn_e4_lib.R"; k1="$(shasum -a 256 "${D}/R/kn_e4_lib.R" | cut -d' ' -f1)"; rm "${D}/hpc/d4_array_task.sh"; r2="$(wc -l < "${T}/rsync_calls.txt")"
check "add-only: a file that exists on the HPC with other bytes is refused and named; nothing copied (the absent file stays absent), the other file is not changed" \
  '[[ "$(ADD_ONLY=1 EXPECT="${T}/add_list.txt" run)" == 1 ]] && grep -q "other bytes" "${T}/out.txt" && grep -q "^R/kn_e4_lib.R$" "${T}/out.txt" && [[ ! -e "${D}/hpc/d4_array_task.sh" ]] && [[ "$(shasum -a 256 "${D}/R/kn_e4_lib.R" | cut -d" " -f1)" == "${k1}" ]] && [[ "$(wc -l < "${T}/rsync_calls.txt")" == "${r2}" ]]'
rm -rf "${D}"; mkdir -p "${D}"; b1="$(nfiles)"
check "add-only: no answer from the HPC: exit 1, nothing copied" '[[ "$(MOCK_SILENT_HASH=1 ADD_ONLY=1 EXPECT="${T}/add_list.txt" run)" == 1 ]] && grep -q "no answer from the HPC" "${T}/out.txt" && [[ "$(nfiles)" == "${b1}" ]]'
check "add-only without EXPECT: refused" '[[ "$(ADD_ONLY=1 run)" == 1 ]] && grep -q "needs EXPECT" "${T}/out.txt" && [[ "$(nfiles)" == "${b1}" ]]'
sed 's/^[0-9a-f]*  R\/kn_e4_lib.R$/0000000000000000000000000000000000000000000000000000000000000000  R\/kn_e4_lib.R/' "${T}/add_list.txt" > "${T}/add_bad.txt"
check "add-only: a local file that is not the one in the list (other hash): refused, nothing copied" '[[ "$(ADD_ONLY=1 EXPECT="${T}/add_bad.txt" run)" == 1 ]] && grep -q "not exactly the EXPECT list" "${T}/out.txt" && [[ "$(nfiles)" == "${b1}" ]]'
(cat "${T}/add_list.txt"; echo "0000000000000000000000000000000000000000000000000000000000000000  R/not_here.R") > "${T}/add_more.txt"
check "add-only: a path of the list that is not local: refused, nothing copied" '[[ "$(ADD_ONLY=1 EXPECT="${T}/add_more.txt" run)" == 1 ]] && grep -q "does not exist" "${T}/out.txt" && [[ "$(nfiles)" == "${b1}" ]]'
mkdir -p "${K}/results_local/d4"; echo x > "${K}/results_local/d4/t.tsv"; mkdir -p "${K}/log"; echo x > "${K}/log/gate_x.txt"
(cat "${T}/add_list.txt"; printf '%s  results_local/d4/t.tsv\n' "$(shasum -a 256 "${K}/results_local/d4/t.tsv" | cut -d' ' -f1)") > "${T}/add_res.txt"
(cat "${T}/add_list.txt"; printf '%s  log/gate_x.txt\n' "$(shasum -a 256 "${K}/log/gate_x.txt" | cut -d' ' -f1)") > "${T}/add_log.txt"
check "add-only: a result file or a log/gate file in the list: refused (never copied), nothing copied" '[[ "$(ADD_ONLY=1 EXPECT="${T}/add_res.txt" run)" == 1 && "$(ADD_ONLY=1 EXPECT="${T}/add_log.txt" run)" == 1 ]] && grep -q "never copied" "${T}/out.txt" && [[ "$(nfiles)" == "${b1}" ]]'
check "add-only: an unreadable queue does not matter (no queue call)" 'touch "${T}/squeue_fail"; r=$(ADD_ONLY=1 EXPECT="${T}/add_list.txt" run); rm -f "${T}/squeue_fail"; [[ "${r}" == 0 ]]'
: > "${T}/squeue.txt"
check "no real ssh or rsync was used: every ssh call went to the mock" '! grep -qi "red.moffitt" "${T}/ssh_calls.txt" && grep -q "mockhost" "${T}/ssh_calls.txt"'
echo "== ${pass} passed, ${fail} failed =="; [[ ${fail} == 0 ]]
