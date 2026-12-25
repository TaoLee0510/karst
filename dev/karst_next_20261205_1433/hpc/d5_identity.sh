#!/usr/bin/env bash
# The L2 identity check on the HPC image (step D6 of karst_next writes it, step 2.5 runs it; design/D5_L2.md 8.1 items 1 to 4,
# and the unit tests of note 6.1 that need no child process; stop rule "bit identity" of PLAN_Ver6 13).
#   (cd KN_DIR; sbatch --qos=xxlarge --time=04:00:00 --mem=16G --cpus-per-task=1 hpc/d5_identity.sh)
#   -- after hpc/d5_build.sh; one job, one R process at a time, nothing else submitted.
# Libraries: KN_DIR/lib_d5_l2 (hpc/d5_build.sh), KN_DIR/lib_d2_base and KN_DIR/lib_d2_oracle (stage 2's builds; their build
# hashes must be the ones log/gate_d2_identity.txt names with PASS: the base build is the karst library of the default fits,
# E3's ruling). Steps (each R process through kn_rscript; synthetic counts only, no population, data set or fit of the study):
#   item 1  R/kn_d2_identity.R fit on base, oracle and l2 (every option off; the six synthetic fits of stage 2), then its
#           compare (base the reference): fit object without seconds, as_alfak's landscape and bootstrap, prediction
#   item 2  R/kn_d5_identity.R oracle on oracle and l2 (driver_chromosomes = 3 alone; initial_prior_override alone), then
#           R/kn_d2_identity.R compare (oracle the reference)
#   items 3, 4  R/kn_d5_identity.R screen on l2
#   (f)     R/tests/test_kn_d5.R sections 1 to 6 (note 6.1) on l2, with KN_D5_IDENTITY_JOB=1 (the only exception to the gate)
# Writes results/d5_identity/<stamp>/ (the .rds files, the identity tables, the unit-test folder), the report
# log/d5_identity_<stamp>.txt and the gate log/gate_d5_identity.txt: line 1 PASS or FAIL, then the build hashes of the three
# libraries, their paths, the runner library hash of the base build, the sha256 of the stage-2 gate, of patches/ORDER_D5.tsv and
# of every L2 code file (build/d5/d5_build_common.sh D5_GATE_FILES), the time. Exit 0 only on PASS. The L2 plug-in refuses
# every task, and hpc/run2_submit.sh every array of it, unless the gate reads PASS for the loaded build and the current code files
# (R/kn_d5_lib.R kn_d5_identity; before a submission also hpc/d5_gate_check.sh).
# A FAIL is the stop rule "bit identity": stop and report to Tao. Memory: a job that Slurm kills (OUT_OF_MEMORY, TIMEOUT) leaves
# no gate; resubmit with more memory or time (it is not a FAIL of the stop rule).
#SBATCH --job-name=kn_d5_identity
#SBATCH --output=logs/d5_identity_%j.out
#SBATCH --error=logs/d5_identity_%j.err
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
source "${KN_DIR}/build/d5/d5_build_common.sh"
l2="${KN_DIR}/lib_d5_l2"; base="${KN_DIR}/lib_d2_base"; oracle="${KN_DIR}/lib_d2_oracle"; d2gate="${KN_DIR}/log/gate_d2_identity.txt"
d5_check_libraries "${l2}" "${base}" "${oracle}" "${d2gate}"
stamp="$(date '+%Y%m%dT%H%M%S')"
out="${KN_OUT}/d5_identity/${stamp}"; mkdir -p "${out}"
report="${KN_DIR}/log/d5_identity_${stamp}.txt"
run() { local lib="$1"; shift; ( export APPTAINERENV_R_LIBS="${lib}"; kn_rscript "$@" ); }
status=0
{
  echo "# d5_identity ${stamp}: image ${KN_SIF_SHA256}; job ${SLURM_JOB_ID:-none}; node $(hostname)"
  echo "# l2 ${l2} (build_sha256 $(d2_build_sha "${l2}")); base ${base} ($(d2_build_sha "${base}")); oracle ${oracle} ($(d2_build_sha "${oracle}"))"
  echo "## item 1: every option off, base = oracle = l2"
  run "${base}" R/kn_d2_identity.R fit "${out}/item1_base.rds" || status=1
  run "${oracle}" R/kn_d2_identity.R fit "${out}/item1_oracle.rds" || status=1
  run "${l2}" R/kn_d2_identity.R fit "${out}/item1_l2.rds" || status=1
  if [[ ${status} -eq 0 ]]; then kn_rscript R/kn_d2_identity.R compare "${out}/item1_base.rds" "${out}/item1_oracle.rds" "${out}/item1_l2.rds" --out "${out}/item1.tsv" || status=1; fi
  echo "## item 2: the oracle options unchanged, oracle = l2"
  run "${oracle}" R/kn_d5_identity.R oracle "${out}/item2_oracle.rds" || status=1
  run "${l2}" R/kn_d5_identity.R oracle "${out}/item2_l2.rds" || status=1
  if [[ ${status} -eq 0 ]]; then kn_rscript R/kn_d2_identity.R compare "${out}/item2_oracle.rds" "${out}/item2_l2.rds" --out "${out}/item2.tsv" || status=1; fi
  echo "## items 3 and 4: L2-S nothing moved = default; L2-S moved = driver_chromosomes"
  run "${l2}" R/kn_d5_identity.R screen "${out}/items34.tsv" || status=1
  echo "## (f) unit tests of note 6.1 (R/tests/test_kn_d5.R sections 1 to 6)"
  ( export APPTAINERENV_KN_D5_IDENTITY_JOB=1 APPTAINERENV_KN_D5_TEST_SECTIONS=1,2,3,4,5,6 APPTAINERENV_KN_D5_LIB_L2="${l2}" APPTAINERENV_KN_D5_TMP="${out}/tests"
    run "${l2}" R/tests/test_kn_d5.R ) || status=1
} > "${report}" 2>&1
verdict=FAIL
if [[ ${status} -eq 0 ]] && [[ "$(grep -c '^IDENTITY PASS' "${report}")" -eq 2 ]] && grep -q '^SCREEN PASS' "${report}" && grep -q '^D5 TESTS PASS' "${report}"; then verdict=PASS; fi
d5_write_gate "${KN_DIR}/log/gate_d5_identity.txt" "${verdict}" "${l2}" "${base}" "${oracle}" "${d2gate}" "${report}"
cat "${report}"
echo "d5_identity: ${verdict} (gate file log/gate_d5_identity.txt)"
[[ "${verdict}" == PASS ]]
