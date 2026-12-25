#!/usr/bin/env bash
# The identity check of the D2 builds on the image (step D2 of karst_next; PLAN_Ver5 8.2 D2, 11.3 phase 2.2; stop rule "bit identity" of 13):
# with every option off, a fit of lib_d2_oracle is bit-identical to lib_d2_base, and to the karst library the default fits load.
#   (cd KN_DIR; KN_D2_REF_LIB=<the karst library E2-fit loads> sbatch --qos=xxlarge --time=02:00:00 --mem=16G --cpus-per-task=1 hpc/d2_identity.sh)
#   -- after hpc/d2_build.sh base and oracle
# KN_D2_REF_LIB is REQUIRED (version 2, D3 F2): the karst library the default fits (E2-fit) load. Every oracle fit is paired with a
# default fit of that library, so the identity must hold against it. E3 ruled that it is this study's own build of karst db9893c,
# the D2 base build, one path for every KARST array: give that path (normally KN_DIR/lib_d2_base). The script refuses a library that
# is not a base build of this study's export. When it is lib_d2_base itself, two libraries are fitted; when it is another
# base build, three (it is bound read only if it lies outside KN_DIR).
# Runs R/kn_d2_identity.R `fit` once per library (its own R process), then `compare`. Synthetic counts only (the data sets of RUN-2's
# dry run, made in the script); no population, data set or fit of the study is read. Six KARST fits per library.
# Writes results/d2_identity/<stamp>/{base,oracle[,ref]}.rds and identity.tsv, the report log/d2_identity_<stamp>.txt, and the gate
# file log/gate_d2_identity.txt: line 1 PASS or FAIL, then the build hashes of the two libraries, the reference library with its
# build hash and its runner library hash (the `cmp:library_hash` of E2's karst fit records), the time. Exit 0 only on PASS.
# The oracle plug-in refuses every fit, and hpc/run2_submit.sh every array of it, unless this file reads PASS for exactly the
# oracle library that is loaded (R/kn_d2_lib.R, kn_d2_identity; D3 F3).
# Version 1 (reference library optional): log/D2_work/Ver1/hpc/d2_identity.sh (sha256 48740b58...).
#SBATCH --job-name=kn_d2_identity
#SBATCH --output=logs/d2_identity_%j.out
#SBATCH --error=logs/d2_identity_%j.err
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
base="${KN_DIR}/lib_d2_base"; oracle="${KN_DIR}/lib_d2_oracle"; ref="${KN_D2_REF_LIB:-}"
for l in "${base}" "${oracle}"; do [[ -d "${l}/karst" ]] || { echo "missing library ${l} (hpc/d2_build.sh)" >&2; exit 1; }; done
d2_check_reference "${ref}" || exit 1
same=no; [[ "$(cd "${ref}" && pwd -P)" == "$(cd "${base}" && pwd -P)" ]] && same=yes
stamp="$(date '+%Y%m%dT%H%M%S')"
out="${KN_OUT}/d2_identity/${stamp}"; mkdir -p "${out}"
report="${KN_DIR}/log/d2_identity_${stamp}.txt"
fit() {   # fit LIB OUT.rds [read-only bind]
  ( export APPTAINERENV_R_LIBS="$1"; if [[ -n "${3:-}" ]]; then export KN_BIND_RO="${3}${KN_BIND_RO:+:${KN_BIND_RO}}"; fi
    kn_rscript R/kn_d2_identity.R fit "$2" )
}
status=0
files=("${out}/base.rds" "${out}/oracle.rds")
{
  echo "# d2_identity ${stamp}: image ${KN_SIF_SHA256}; job ${SLURM_JOB_ID:-none}; node $(hostname)"
  echo "## base ${base} (build_sha256 $(d2_build_sha "${base}"))"; fit "${base}" "${out}/base.rds" || status=1
  echo "## oracle ${oracle} (build_sha256 $(d2_build_sha "${oracle}"))"; fit "${oracle}" "${out}/oracle.rds" || status=1
  echo "## reference library (the karst library of the default fits): ${ref} (build_sha256 $(d2_build_sha "${ref}"); runner library hash $(d2_library_hash_e2 "${ref}"))"
  if [[ "${same}" == yes ]]; then echo "it is the base build itself: no third fit"
  else bind=""; case "$(cd "${ref}" && pwd -P)" in "$(cd "${KN_DIR}" && pwd -P)"/*) ;; *) bind="${ref}" ;; esac
       fit "${ref}" "${out}/ref.rds" "${bind}" || status=1; files+=("${out}/ref.rds"); fi
  echo "## compare"
} > "${report}" 2>&1
if [[ ${status} -eq 0 ]]; then kn_rscript R/kn_d2_identity.R compare "${files[@]}" --out "${out}/identity.tsv" >> "${report}" 2>&1 || status=$?; fi
verdict=FAIL
if [[ ${status} -eq 0 ]] && grep -q '^IDENTITY PASS' "${report}"; then verdict=PASS; fi
d2_write_gate "${KN_DIR}/log/gate_d2_identity.txt" "${verdict}" "${oracle}" "${base}" "${ref}" "${same}" "${report}"
cat "${report}"
echo "d2_identity: ${verdict} (gate file log/gate_d2_identity.txt)"
[[ "${verdict}" == PASS ]]
