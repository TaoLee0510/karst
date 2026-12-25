#!/usr/bin/env bash
# Submit a single job of stage M1 of line L2d, the build or a group of gates (fix round L2D_M1.7_fix; audit L2D_M1.8 finding 7): the estimate line is appended to log/L2D_hpc_estimates.md
# BEFORE sbatch. Run on the HPC login node through a login shell; it only submits (the work runs on a compute node):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_m1_job_submit_Ver2.sh build rate|engine --patch-sha SHA [--export-tar TAR --export-sha SHA] [--clone DIR] --estimate TEXT [--dry-run]"'
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_m1_job_submit_Ver2.sh gates GROUP --table PATH [--m1-tables DIR] [--label l2d_m1p_<date>] [--blocks LIST] --mem TIER --estimate TEXT [--dry-run]"'
#   build  sbatch hpc/l2d_m1_build_Ver3.sh (mode rate: R/kn_l2d_rate.patch; mode engine: R/kn_l2d_m1_engine_Ver2.patch), 01:00:00, 16G, qos xxlarge, job name kn2_l2d_m1_build_<mode>
#   gates  sbatch hpc/l2d_m1_gates_job_Ver2.sh, GROUP one of maps rate engine sim truth judge8b summary, 12:00:00, qos xxlarge, job name kn2_l2d_m1_gates_<group>; --blocks (judge8b) is an explicit list
#          (1, or 2 alone for the rerun with new seeds, or 1,2,3,4 pooled); --label (truth) is the pilot label whose timing unit holds the three truth objects of base seed 165201
# One job, no array, so no add-hours monitor. The job name starts with kn2_l2d_.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_m1_job_submit_Ver2.sh build rate|engine --patch-sha SHA ... --estimate TEXT | gates GROUP --table PATH ... --mem TIER --estimate TEXT   [--dry-run]"
what="${1:?${usage}}"; arg="${2:?${usage}}"; shift 2
patch_sha=""; export_tar=""; export_sha=""; clone=""; table=""; m1_tables=""; label=""; blocks=""; mem=""; estimate=""; dry=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --patch-sha) patch_sha="${2:?}"; shift 2 ;; --export-tar) export_tar="${2:?}"; shift 2 ;; --export-sha) export_sha="${2:?}"; shift 2 ;; --clone) clone="${2:?}"; shift 2 ;;
    --table) table="${2:?}"; shift 2 ;; --m1-tables) m1_tables="${2:?}"; shift 2 ;; --label) label="${2:?}"; shift 2 ;; --blocks) blocks="${2:?}"; shift 2 ;;
    --mem) mem="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required (an estimate line is written before every sbatch)" >&2; exit 1; }
cd "${KN_DIR}"; mkdir -p log logs
stamp="$(date +%Y%m%dT%H%M%S)"
case "${what}" in
  build)
    [[ "${arg}" =~ ^(rate|engine)$ ]] || { echo "refused: build mode ${arg}" >&2; exit 1; }
    [[ "${patch_sha}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: --patch-sha must be a sha256" >&2; exit 1; }
    pf=$([[ "${arg}" == rate ]] && echo R/kn_l2d_rate.patch || echo R/kn_l2d_m1_engine_Ver2.patch)
    [[ "$(sha256sum "${pf}" | awk '{print $1}')" == "${patch_sha}" ]] || { echo "refused: the sha256 of ${pf} is not ${patch_sha}" >&2; exit 1; }
    ex="ALL,KN_M1_MODE=${arg},KN_L2D_PATCH_SHA256=${patch_sha}"
    [[ -z "${export_tar}" ]] || ex="${ex},KN_L2D_EXPORT_TAR=${export_tar}"; [[ -z "${export_sha}" ]] || ex="${ex},KN_L2D_EXPORT_SHA256=${export_sha}"; [[ -z "${clone}" ]] || ex="${ex},KN_L2D_CLONE=${clone}"
    name="kn2_l2d_m1_build_${arg}"; script="hpc/l2d_m1_build_Ver3.sh"; tl="01:00:00"; mm="16G"
    line="- ${stamp} ${name}: 1 task, memory ${mm}, wall time limit ${tl}, CPU hours at most 1; ${estimate}" ;;
  gates)
    [[ "${arg}" =~ ^(maps|rate|engine|sim|truth|judge8b|summary)$ ]] || { echo "refused: gate group ${arg}" >&2; exit 1; }
    [[ -n "${mem}" ]] || { echo "refused: --mem is required for gates" >&2; exit 1; }
    ex="ALL,KN_GATE_GROUP=${arg}"
    [[ -z "${table}" ]] || ex="${ex},KN_GATE_TABLE=${table}"; [[ -z "${m1_tables}" ]] || ex="${ex},KN_M1_TABLES=${m1_tables}"; [[ -z "${label}" ]] || ex="${ex},KN_L2D_LABEL=${label}"
    if [[ "${arg}" == judge8b ]]; then [[ "${blocks}" =~ ^[0-9]+(,[0-9]+)*$ ]] || { echo "refused: judge8b needs --blocks as an explicit list such as 1 or 2 or 1,2,3,4" >&2; exit 1; }; ex="${ex},KN_GATE_BLOCKS=${blocks}"; fi
    [[ "${label}" == "" || "${label}" =~ ^l2d_m1[pc]_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label ${label}" >&2; exit 1; }
    name="kn2_l2d_m1_gates_${arg}"; script="hpc/l2d_m1_gates_job_Ver2.sh"; tl="12:00:00"; mm="${mem}"
    line="- ${stamp} ${name}: 1 task, memory ${mm}, wall time limit ${tl}, CPU hours at most 12; ${estimate}" ;;
  *) echo "${usage}" >&2; exit 2 ;;
esac
kn_load_hpc
[[ -f "${script}" ]] || { echo "refused: ${script} is missing" >&2; exit 1; }
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted"; echo "${line}"; echo "sbatch --qos=xxlarge --time=${tl} --mem=${mm} --cpus-per-task=1 --job-name=${name} --export=${ex} ${script}"; exit 0; fi
echo "${line}" >> log/L2D_hpc_estimates.md                       # BEFORE sbatch
job=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mm}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name="${name}" --output="${KN_DIR}/logs/${name}_%j.out" --error="${KN_DIR}/logs/${name}_%j.err" --export="${ex}" "${KN_DIR}/${script}")
mkdir -p log/L2d_m1; printf '%s\t%s\tjob\t%s\t%s\n' "${job}" "$(date --iso-8601=seconds)" "${name}" "${script}" | tee -a log/L2d_m1/jobs.tsv
