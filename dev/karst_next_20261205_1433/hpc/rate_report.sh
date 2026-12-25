#!/usr/bin/env bash
# Run a literature-rate pilot report on the HPC (login node or a job), from KN_DIR, reading the results of the OLD study folder read only.
#   bash hpc/rate_report.sh main [report options]   R/kn_rate_pilot_report.R   output ${KN_OUT}/pilot/pilot_rate_lit
#   bash hpc/rate_report.sh side [report options]   R/kn_sideline_lit4_report.R output ${KN_OUT}/pilot/sideline_alfak_lit4
#   KN_SIDE_STEM=<results folder> KN_PATCH_SHA256=<hash> bash hpc/rate_report.sh merged [report options]
#                                                   R/kn_rate_pilot_report.R --merged (design/RATE_PILOT_AMENDMENT_2.md, off by default): the 42 ABM-alfak lit4 rows
#                                                   come from ${KN_HPC_SIDE_RESULTS_IN}/${KN_SIDE_STEM}, a second read-only input root; output ${KN_OUT}/pilot/pilot_rate_lit_merged
# Input: KN_HPC_RESULTS_IN (hpc/study_path.sh; KN_RESULTS_IN overrides it). It is bound read only into the container (apptainer --bind ...:ro) and is the only
# extra read root of the run (KN_EXTRA_ALLOWED, the run-time guard of R/kn_guard.R): the report cannot write there, and the scripts stop if --out is under it.
# The library (lib_rvsim_kn) is not used by a report: it reads result files only. The image's record log/sif_verified.txt is needed (sbatch hpc/verify_sif.sh in KN_DIR once).
# Results are read one file per forked process (R/kn_pilot_lib.R kn_by_file), as many in parallel as the job has CPUs.
# Never run by a package. A report is run only after the reviewer's word (see log/SL1.md).
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
which="${1:-}"; [[ "${which}" == main || "${which}" == side || "${which}" == merged ]] || { echo "usage: bash hpc/rate_report.sh main|side|merged [report options]" >&2; exit 2; }
shift
IN="${KN_RESULTS_IN:-${KN_HPC_RESULTS_IN}}"
[[ -d "${IN}" ]] || { echo "refused: the input results folder does not exist: ${IN}" >&2; exit 1; }
real_in="$(cd "${IN}" && pwd -P)"; real_out="$(cd "${KN_OUT}" 2>/dev/null && pwd -P || echo "${KN_OUT}")"
[[ "${real_in}" != "${real_out}" ]] || { echo "refused: the input folder is this study's own results folder (KN_OUT); the main line reads the old folder's results" >&2; exit 1; }
if [[ "${which}" == merged ]]; then
  [[ -n "${KN_SIDE_STEM:-}" ]] || { echo "refused: the merged mode needs KN_SIDE_STEM (the results folder of the side line)" >&2; exit 1; }
  [[ -n "${KN_PATCH_SHA256:-}" ]] || { echo "refused: the merged mode needs KN_PATCH_SHA256 (the patch hash of the fast simulator)" >&2; exit 1; }
  SIDE_ROOT="${KN_SIDE_RESULTS_IN:-${KN_HPC_SIDE_RESULTS_IN}}"
  [[ -d "${SIDE_ROOT}/${KN_SIDE_STEM}" ]] || { echo "refused: the side-line results folder does not exist: ${SIDE_ROOT}/${KN_SIDE_STEM}" >&2; exit 1; }
  real_side="$(cd "${SIDE_ROOT}/${KN_SIDE_STEM}" && pwd -P)"
  [[ "${real_side}" != "${real_in}" && "${real_side}" != "${real_out}" ]] || { echo "refused: the side-line folder must be neither the first input folder nor this study's own results" >&2; exit 1; }
  real_side_root="$(cd "${SIDE_ROOT}" && pwd -P)"
fi
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"; mkdir -p "${KN_OUT}/pilot"
export KN_BIND_RO="${real_in}" KN_EXTRA_ALLOWED="${real_in}"
[[ "${which}" != merged ]] || { export KN_BIND_RO="${real_in}:${real_side}" KN_EXTRA_ALLOWED="${real_in}:${real_side}"; }   # the second root: read only too (only the results folder, not the side line's code)
# one forked worker per result file, as many at a time as this job has CPUs (KN_REPORT_CORES, else SLURM_CPUS_PER_TASK, else 1; the report's --cores overrides it)
export APPTAINERENV_KN_REPORT_CORES="${KN_REPORT_CORES:-${SLURM_CPUS_PER_TASK:-1}}"
case "${which}" in
  main) kn_rscript R/kn_rate_pilot_report.R --in-root "${real_in}" "$@" ;;
  side) kn_rscript R/kn_sideline_lit4_report.R --in-root "${real_in}" "$@" ;;
  merged) kn_rscript R/kn_rate_pilot_report.R --merged --in-root "${real_in}" --side-root "${real_side_root}" --side-stem "${KN_SIDE_STEM}" --patch-sha256 "${KN_PATCH_SHA256}" "$@" ;;
esac
