#!/usr/bin/env bash
# SL4 step 3 (RATE_PILOT_AMENDMENT_2): the 42 ABM-alfak lit4 populations of pilot_rate_lit.tsv with patch B, the normal population task
# (its 25% and 50% timing runs included), one task each, results in SIDE/pilot_rate_lit/abm_alfak/. Run on the login node ONLY if every identity test was TRUE.
#   bash sl/sl_submit_lit4.sh [--dry]
# No add-hours monitor: tasks are expected to take minutes to well under 2 h. Stdout of the tasks goes to *.stdout_unread (it prints run statistics; nobody reads it).
SIDE=/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_sideline
unset KN_DIR; source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
export KN_OUT="${SIDE}"   # results in ${SIDE}/pilot_rate_lit/abm_alfak/ (hpc/env.sh of the B tree honours KN_OUT)
cd "${SIDE}/B"; source hpc/env.sh; kn_load_hpc; kn_verify_sif
table=design/tables/rate_pilot/pilot_rate_lit.tsv
rows="$(awk -F'\t' 'NR > 1 && $3 == "abm_alfak" && $12 == "lit4" { print $1 }' "${table}" | paste -sd, -)"
n="$(echo "${rows}" | tr ',' '\n' | wc -l)"; [[ "${n}" == 42 ]] || { echo "expected 42 rows, got ${n}" >&2; exit 1; }
[[ -d "${KN_LIB}/rvsim" && -f landscape/code/sim/abm_alfak/speed_B.patch ]] || { echo "patched library or patch missing" >&2; exit 1; }
[[ "$(sha256sum landscape/code/sim/abm_alfak/speed_B.patch | cut -c1-16)" == fd78f065b6e8d891 ]] || { echo "the patch is not speed_B.patch" >&2; exit 1; }
code_hash="$(kn_rscript R/kn_code_hash.R population | tail -1)"; [[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "no code hash" >&2; exit 1; }
echo "rows: ${rows}"; echo "code hash: ${code_hash}"
[[ "${1:-}" != --dry ]] || exit 0
mkdir -p log logs "${KN_OUT}"
job=$(sbatch --parsable --qos=xxlarge --time=12:00:00 --mem=16G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${rows}" --deadline=2026-12-08T11:00:00 \
  --job-name=sl_lit4 --output="${KN_DIR}/logs/sl_lit4_%A_%a.stdout_unread" --error="${KN_DIR}/logs/sl_lit4_%A_%a.err" \
  --export=ALL,KN_KIND=population,KN_TABLE="${table}",KN_REPLAY=0,KN_FINAL_MEMORY=,KN_CODE_HASH="${code_hash}",KN_SUPERSEDE= "${KN_DIR}/hpc/array_task.sh")
printf '%s\t%s\tarray\tpopulation\t%s\t42 abm_alfak lit4 rows\tmem 16G\ttime 12:00:00\tcode_hash %s\tpatch_sha256 %s\tlib_sources_md5 %s\n' "${job}" "$(date --iso-8601=seconds)" "${table}" "${code_hash}" \
  "$(sha256sum landscape/code/sim/abm_alfak/speed_B.patch | cut -d' ' -f1)" "$(kn_lib_md5)" | tee -a log/jobs.tsv
