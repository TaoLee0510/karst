#!/usr/bin/env bash
# d2b_identity_Ver2.sh (fix round 2 of step 1.3, 2026-12-14): hpc/d2b_identity.sh (sha256 f6e23e06..., kept unchanged: the HPC
# copy is add-only) with item (f) running R/tests/test_kn_d2b_Ver2.R in place of R/tests/test_kn_d2b.R (the one test of the
# library hash now independent of the job's environment). Nothing else differs. The gate file names the same four O-L1b files.
# The identity check of O-L1b on the HPC image (written by step 1.3, run by step 1.7 of PLAN_Ver6 11.4; design/D1b_OL1B.md
# 5.1 items (a) to (f); stop rule "bit identity" of PLAN 13). Route: no new patch, no new build; O-L1b is study R code
# (R/kn_d2b_*.R) over the unchanged stage-2 oracle build lib_d2_oracle.
#   (cd KN_DIR; KN_D2B_MEM_TIER=128G sbatch --qos=xxlarge --time=12:00:00 --mem=128G --cpus-per-task=1 hpc/d2b_identity_Ver2.sh)
#   -- after the sync of the audited code (step 1.7); one job, one R process at a time, nothing else submitted.
# Memory (fix round 1, F2; PLAN 12 fit ladder): start at 128G. An out-of-memory or a time-out is a RESOURCE failure, never a
# failure of the stop rule "bit identity": an R out-of-memory of a runner call (exit 4) makes the verdict RESOURCE (not PASS,
# not FAIL); a job that Slurm kills (sacct OUT_OF_MEMORY or TIMEOUT) leaves the verdict file at INCOMPLETE. Either way:
# resubmit at the next tier, 128G -> 256G -> 512G -> 1000G (--mem and KN_D2B_MEM_TIER together; a longer --time after a
# TIMEOUT). Only a DIFF line, a failed compare or a failed step other than a resource failure is a bit-identity FAIL.
# Gate of O-L1b (fix round 1, ruling 1): the O-L1b plug-in refuses every task unless log/gate_d2b_identity.txt reads PASS
# (R/kn_d2b_fit.R, kn_d2b_gate_require); this job sets KN_D2B_IDENTITY_JOB=1 for its own runner calls, the only exception.
# Steps (each in its own R process through kn_rscript; every runner installs both guards itself):
#   (a)  lib_d2_oracle's build hash = the oracle_build_sha256 of log/gate_d2_identity.txt, which reads PASS; the stage-2
#        identity test run again on the two stage-2 libraries (R/kn_d2_identity.R fit base, fit oracle, compare: IDENTITY
#        PASS). The gate file of stage 2 is NOT rewritten. In `compare` below each sampled stage-2 oracle record and each
#        new one must name that build hash too.
#   sample  R/kn_d2b_identity.R sample: the rule is in that file's header (cells, seeded order, first complete record)
#   (b)  the sampled stage-2 O-L1 rows rerun by the runner with KN_RUN2_PLUGINS=R/kn_d2b_plugins.R (the new code) into a
#        fresh results root; compared field by field with the stage-2 records
#   (c)  the same for the sampled B7b rows of chr, ctx, iso
#   (d)  the sampled E2 default rows of the oracle arm rerun by E2's plug-in on lib_d2_oracle (the oracle build with no
#        option); compared with the stage-2 E2 records
#   (e)  R/kn_d2b_identity.R direct: O-L1b with its list L = a direct residual_wide = L call, bit for bit (fit object, map)
#   (f)  the unit sections of R/tests/test_kn_d2b_Ver2.R that need no child process (KN_D2B_TEST_SECTIONS=1,2,3)
# Writes: results/d2b_identity/<stamp>/ (tables, run2/ with the new records, *.tsv), the report log/d2b_identity_<stamp>.txt
# and the verdict file log/gate_d2b_identity.txt (line 1 PASS or FAIL, then key=value lines). Exit 0 only on PASS.
# Reads (all through the runners' guards): the stage-2 task tables and records under results/run2/, the development data
# sets and populations, the node files. Writes nothing under results/run2/.
#SBATCH --job-name=kn_d2b_identity
#SBATCH --mem=128G
#SBATCH --output=logs/d2b_identity_%j.out
#SBATCH --error=logs/d2b_identity_%j.err
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
if [[ -n "${SLURM_JOB_ID:-}" ]]; then
  kn_cmd=""
  for kn_try in $(seq 1 "${KN_SCONTROL_TRIES:-5}"); do
    kn_cmd="$(scontrol show job "${SLURM_JOB_ID}" 2>/dev/null | tr ' ' '\n' | sed -n 's/^Command=//p' | head -1)" || true
    [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] && break
    echo "scontrol check ${kn_try}: Command=${kn_cmd:-none}; trying again in ${KN_SCONTROL_PAUSE:-10} s" >&2
    [[ "${kn_try}" -lt "${KN_SCONTROL_TRIES:-5}" ]] && sleep "${KN_SCONTROL_PAUSE:-10}"
  done
  [[ "${kn_cmd}" == /* && -f "${kn_cmd}" ]] || { echo "refused: the script this job was submitted from cannot be read from Slurm (Command=${kn_cmd:-none})" >&2; exit 1; }
  [[ "$(cd "$(dirname "${kn_cmd}")/.." && pwd -P)" == "$(cd "${kn_hpc}" && pwd -P)" ]] || { echo "refused: ${kn_cmd} was submitted from ${kn_hpc}, which is another study folder; cd to the folder of the script first" >&2; exit 1; }
fi
source "${kn_hpc}/hpc/env.sh" || exit 1
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"; mkdir -p log logs
export D2_STUDY="${KN_DIR}"
source "${KN_DIR}/build/d2/d2_build_common.sh"
base="${KN_DIR}/lib_d2_base"; oracle="${KN_DIR}/lib_d2_oracle"
for l in "${base}" "${oracle}"; do [[ -d "${l}/karst" ]] || { echo "missing library ${l} (hpc/d2_build.sh)" >&2; exit 1; }; done
stage2="${KN_OUT}/run2"                                   # the stage-2 results root (records, tables, node files): read only
[[ -d "${stage2}/tables" ]] || { echo "no stage-2 task tables under ${stage2}/tables" >&2; exit 1; }
stamp="$(date '+%Y%m%dT%H%M%S')"
out="${KN_OUT}/d2b_identity/${stamp}"; mkdir -p "${out}/tables" "${out}/run2"
report="${KN_DIR}/log/d2b_identity_${stamp}.txt"
gate="${KN_DIR}/log/gate_d2_identity.txt"
oracle_sha="$(d2_build_sha "${oracle}")"
oracle_e2="$(d2_library_hash_e2 "${oracle}")"          # the runner library hash E2's plug-in gives a fit on lib_d2_oracle (item d, F1)
tier="${KN_D2B_MEM_TIER:-128G}"
verdict_file="${KN_DIR}/log/gate_d2b_identity.txt"
# until this job ends the verdict file reads INCOMPLETE (a job killed by Slurm leaves no stale PASS)
printf 'INCOMPLETE\njob=%s\ntime=%s\n' "${SLURM_JOB_ID:-none}" "$(date '+%Y-%m-%dT%H:%M:%S%z')" > "${verdict_file}"
status=0
fails=()
resource=()
step() { echo; echo "## $*"; }
# one runner call per row of a sample table: run_rows TABLE PLUGINS
run_rows() {
  local table="$1" plugins="$2" n t
  [[ -f "${table}" ]] || { echo "no table ${table}"; return 1; }
  n=$(( $(wc -l < "${table}") - 1 ))
  local rc
  for t in $(seq 1 "${n}"); do
    rc=0
    ( export APPTAINERENV_R_LIBS="${oracle}" APPTAINERENV_KN_RUN2_KIND=fit APPTAINERENV_KN_RUN2_METHOD=karst APPTAINERENV_KN_RUN2_PLUGINS="${plugins}" \
             APPTAINERENV_KN_RUN2_OUT="${out}/run2" APPTAINERENV_KN_RUN2_NODES="${stage2}/truths/truth" APPTAINERENV_KN_RUN2_REQUIRE_NODES=1 \
             APPTAINERENV_KN_RUN2_DATASETS="${KN_OUT}/datasets" APPTAINERENV_KN_RUN2_POPULATIONS="${KN_OUT}/populations" APPTAINERENV_KN_MEM_TIER="${tier}" \
             APPTAINERENV_KN_D2B_IDENTITY_JOB=1
      kn_rscript R/kn_run2_task.R "${table}" "${t}" ) || rc=$?
    if [[ ${rc} -eq 4 ]]; then echo "RESOURCE task ${t} of $(basename "${table}"): R ran out of memory at ${tier} (exit 4)"; return 4; fi
    [[ ${rc} -eq 0 ]] || { echo "task ${t} of $(basename "${table}"): exit ${rc}"; return 1; }
  done
}
{
  echo "# d2b_identity ${stamp}: image ${KN_SIF_SHA256}; job ${SLURM_JOB_ID:-none}; node $(hostname)"
  echo "# lib_d2_oracle build_sha256 ${oracle_sha}; lib_d2_base build_sha256 $(d2_build_sha "${base}")"
  for f in R/kn_d2b_oracle.R R/kn_d2b_fit.R R/kn_d2b_plugins.R R/kn_d2b_identity.R R/kn_d2_lib.R R/kn_d2_oracle.R R/kn_d2_fit.R R/kn_d2_plugins.R R/kn_run2_task.R R/kn_run2_lib.R; do
    echo "# sha256 $(d2_sha "${f}")  ${f}"
  done

  step "(a) gate of stage 2 and the build hash"
  g_verdict="$(head -1 "${gate}" 2>/dev/null || echo none)"
  g_sha="$(sed -n 's/^oracle_build_sha256=//p' "${gate}" 2>/dev/null | head -1)"
  echo "gate ${gate}: ${g_verdict}, oracle_build_sha256 ${g_sha}"
  if [[ "${g_verdict}" == PASS && "${g_sha}" == "${oracle_sha}" ]]; then echo "SAME (a) gate PASS for the loaded oracle build"; else echo "DIFF (a) gate does not read PASS for ${oracle_sha}"; fails+=("a-gate"); fi
  step "(a) the stage-2 identity test again on the two stage-2 libraries (the gate is not rewritten)"
  ( export APPTAINERENV_R_LIBS="${base}"; kn_rscript R/kn_d2_identity.R fit "${out}/d2_base.rds" ) || fails+=("a-fit-base")
  ( export APPTAINERENV_R_LIBS="${oracle}"; kn_rscript R/kn_d2_identity.R fit "${out}/d2_oracle.rds" ) || fails+=("a-fit-oracle")
  kn_rscript R/kn_d2_identity.R compare "${out}/d2_base.rds" "${out}/d2_oracle.rds" --out "${out}/d2_identity.tsv" || fails+=("a-compare")

  step "sample (rule in R/kn_d2b_identity.R)"
  kn_rscript R/kn_d2b_identity.R sample "${out}/tables" --old "${stage2}" || fails+=("sample")
  cat "${out}/tables/sample_rule.tsv" 2>/dev/null || true

  step "(b) stage-2 O-L1 fits rerun with the new code (R/kn_d2b_plugins.R)"
  rr=0; run_rows "${out}/tables/tasks_d2b_id_b.tsv" R/kn_d2b_plugins.R || rr=$?; [[ ${rr} -eq 4 ]] && resource+=("b"); [[ ${rr} -ne 0 && ${rr} -ne 4 ]] && fails+=("b-run")
  kn_rscript R/kn_d2b_identity.R compare "${out}/tables/tasks_d2b_id_b.tsv" "${out}/run2" --old "${stage2}" --out "${out}/compare_b.tsv" || fails+=("b")
  step "(c) stage-2 B7b fits of chr, ctx, iso rerun with the new code"
  rr=0; run_rows "${out}/tables/tasks_d2b_id_c.tsv" R/kn_d2b_plugins.R || rr=$?; [[ ${rr} -eq 4 ]] && resource+=("c"); [[ ${rr} -ne 0 && ${rr} -ne 4 ]] && fails+=("c-run")
  kn_rscript R/kn_d2b_identity.R compare "${out}/tables/tasks_d2b_id_c.tsv" "${out}/run2" --old "${stage2}" --out "${out}/compare_c.tsv" || fails+=("c")
  step "(d) E2 default fits of the oracle arm rerun on the oracle build with no option (E2's plug-in on lib_d2_oracle)"
  rr=0; run_rows "${out}/tables/tasks_d2b_id_d.tsv" R/kn_e2_plugins.R || rr=$?; [[ ${rr} -eq 4 ]] && resource+=("d"); [[ ${rr} -ne 0 && ${rr} -ne 4 ]] && fails+=("d-run")
  echo "E2 library hash of lib_d2_oracle: ${oracle_e2}"
  kn_rscript R/kn_d2b_identity.R compare "${out}/tables/tasks_d2b_id_d.tsv" "${out}/run2" --old "${stage2}" --expect-library-e2 "${oracle_e2}" --out "${out}/compare_d.tsv" || fails+=("d")
  step "(e) O-L1b with list L = a direct residual_wide = L call"
  rr=0
  ( export APPTAINERENV_R_LIBS="${oracle}" APPTAINERENV_KN_RUN2_DATASETS="${KN_OUT}/datasets" APPTAINERENV_KN_RUN2_POPULATIONS="${KN_OUT}/populations" \
           APPTAINERENV_KN_D2B_IDENTITY_JOB=1
    kn_rscript R/kn_d2b_identity.R direct "${out}/tables/tasks_d2b_id_e.tsv" --out "${out}/direct_e.tsv" ) || rr=$?
  [[ ${rr} -eq 0 ]] || { if grep -qiE 'cannot allocate|memory exhausted|vector memory|bad_alloc|out of memory' "${report}"; then resource+=("e"); else fails+=("e"); fi; }
  step "(f) unit sections of R/tests/test_kn_d2b_Ver2.R (no child process)"
  ( export APPTAINERENV_KN_D2_LIB_ORACLE="${oracle}" APPTAINERENV_KN_D2_LIB_BASE="${base}" APPTAINERENV_KN_D2B_TEST_SECTIONS=1,2,3 \
           APPTAINERENV_KN_D2B_RVSIM_LIB="${KN_LIB}" APPTAINERENV_KN_D2_TMP="${out}/test_tmp"
    kn_rscript R/tests/test_kn_d2b_Ver2.R ) || fails+=("f")
  step "result"
  echo "failed steps: ${fails[*]:-none}"
  echo "resource failures (rerun at the next tier, not a bit-identity result): ${resource[*]:-none}"
} > "${report}" 2>&1 || status=1
verdict=FAIL
if [[ ${status} -eq 0 ]] && grep -q '^failed steps: none$' "${report}" && grep -q '^IDENTITY PASS' "${report}" && grep -q '^D2B DIRECT PASS' "${report}" \
   && [[ "$(grep -c '^D2B IDENTITY PASS' "${report}")" -eq 3 ]]; then verdict=PASS; fi
# a resource failure with no other failed step: RESOURCE (rerun at the next tier), never FAIL
if [[ ${verdict} != PASS ]] && grep -q '^failed steps: none$' "${report}" && ! grep -q '^resource failures .*: none$' "${report}"; then verdict=RESOURCE; fi
{
  printf '%s\n' "${verdict}"
  printf 'oracle_build_sha256=%s\n' "${oracle_sha}"
  printf 'oracle_library_hash_e2=%s\n' "${oracle_e2}"
  printf 'memory_tier=%s\n' "${tier}"
  printf 'stage2_gate_sha256=%s\n' "$(d2_sha "${gate}")"
  for f in R/kn_d2b_oracle.R R/kn_d2b_fit.R R/kn_d2b_plugins.R R/kn_d2b_identity.R; do printf '%s_sha256=%s\n' "$(basename "${f}" .R)" "$(d2_sha "${f}")"; done
  printf 'results=%s\n' "${out}"
  printf 'time=%s\n' "$(date '+%Y-%m-%dT%H:%M:%S%z')"
  printf 'host=%s\n' "$(hostname)"
  printf 'report=%s\n' "${report}"
} > "${verdict_file}"
cat "${report}"
echo "d2b_identity: ${verdict} (log/gate_d2b_identity.txt)"
[[ "${verdict}" == RESOURCE ]] && echo "RESOURCE: rerun at the next memory tier (128G -> 256G -> 512G -> 1000G); not a bit-identity failure"
[[ "${verdict}" == PASS ]]
