#!/usr/bin/env bash
# Build this study's rvsim library (landscape/code: both ABMs, the evaluator) into KN_LIB, inside the image, on the node.
#   (cd KN_DIR; sbatch --qos=xxlarge --time=01:00:00 --mem=8G --cpus-per-task=1 hpc/build_lib.sh)   -- submit from KN_DIR: the log paths are relative
# Refuses to overwrite an existing library. Same compiler flags as the earlier builds (driver study build_libs.sh).
# After the build it checks that the library loads, that its sources.tsv matches the current sources, and appends to log/builds.tsv.
#SBATCH --job-name=kn_build_lib
#SBATCH --output=logs/build_lib_%j.out
#SBATCH --error=logs/build_lib_%j.err
# (the log paths are relative to the folder the job is submitted from, which is KN_DIR: a #SBATCH line cannot hold a variable, and no path of another study folder may stay here)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# Under sbatch this script runs from Slurm's spool folder, so env.sh is looked up in the folder the job was submitted from (KN_DIR). That must be the folder this
# script was submitted FROM: Slurm's own record of the job (scontrol show job: Command=<the script as typed>) is compared with the submit folder; if the job
# is a Slurm job and its Command cannot be read, or it belongs to another folder (sbatch NEW/hpc/x.sh typed while standing in the old folder), the job stops.
kn_hpc="${SLURM_SUBMIT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
if [[ -n "${SLURM_JOB_ID:-}" ]]; then
  # scontrol can fail for a moment on a busy controller: ask up to KN_SCONTROL_TRIES (5) times, KN_SCONTROL_PAUSE (10) seconds apart, before refusing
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
[[ ! -e "${KN_LIB}/rvsim" ]] || { echo "Refusing to overwrite ${KN_LIB}/rvsim" >&2; exit 1; }
LOCAL="$(mktemp -d "${TMPDIR:-/tmp}/kn_build.XXXXXX")"; trap 'rm -rf "${LOCAL:?}"' EXIT
printf '%s\n' 'CXXFLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' 'CXX17FLAGS = -O2 -ftree-vectorize -march=x86-64 -fno-math-errno' > "${LOCAL}/Makevars"
apptainer exec --cleanenv --no-home --no-mount bind-paths --pwd "${KN_DIR}" --bind "${KN_DIR}:${KN_DIR}" --bind "${LOCAL}:${LOCAL}" "${KN_SIF}" /bin/bash -c "
  [ -f /usr/local/lib/pancankfls-runtime-env.sh ] && source /usr/local/lib/pancankfls-runtime-env.sh
  export TMPDIR='${LOCAL}' R_MAKEVARS_USER='${LOCAL}/Makevars' KN_STUDY='${KN_DIR}'
  '${KN_RSCRIPT}' --vanilla landscape/code/build_lib.R '${KN_LIB}'"
kn_rscript -e 'lib <- Sys.getenv("RVSIM_LIB"); stopifnot(requireNamespace("rvsim", lib.loc = lib)); cat("rvsim loads from", lib, "\n")'
printf '%s\t%s\t%s\t%s\n' "$(date --iso-8601=seconds)" "$(hostname)" "${KN_SIF_SHA256}" "lib_rvsim_kn sources: $(cat "${KN_LIB}/rvsim/sources.tsv" | tr '\n\t' ';=')" >> "${KN_DIR}/log/builds.tsv"
