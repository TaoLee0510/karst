#!/usr/bin/env bash
# L2D-M1 S3 (step M1.16, brief L2D_M1.S3): Ver4 of hpc/l2d_m1_job_submit_Ver3.sh (unchanged). Changes (marked `L2D-M1 S3`): the job script it submits (hpc/l2d_m1_gates_job_Ver4.sh) and its own name; the gate groups are the core's new ones
# (g6b, compute8br1, judge8br1, coresummary); the label check for l2d_m1c_*; both static checks run (the lists below) before anything is written; one add-hours monitor per submission (qos small, 3 days; the rule for every job, Tao 2026-12-17/18);
# `compute8br1` is an array (--array). No `tables` mode: 16r (a) calls it optional (the tables job of the pilot was submitted by hand with a hand-written estimate line), so none is added here. The `build` mode is as in Ver3 (it refuses to overwrite a built library).
# Submit a single job of stage M1 of line L2d, the build or a gate group of the core (audit L2D_M1.8 finding 7): the estimate line is appended to log/L2D_hpc_estimates.md BEFORE sbatch. Run on the HPC login node through a login shell; it only submits
# (the work runs on a compute node):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_m1_job_submit_Ver4.sh build rate|engine --patch-sha SHA [--export-tar TAR --export-sha SHA] [--clone DIR] --estimate TEXT [--dry-run]"'
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_m1_job_submit_Ver4.sh gates GROUP [--table PATH] [--m1-tables DIR] [--label l2d_m1c_<date>] [--blocks LIST] [--array LIST] [--cells LIST] [--pilot-dir DIR] [--pilot-summary FILE] --mem TIER --estimate TEXT [--dry-run]"'
#   build  as in Ver3: sbatch hpc/l2d_m1_build_Ver3.sh (mode rate: R/kn_l2d_rate.patch; mode engine: R/kn_l2d_m1_engine_Ver2.patch), 01:00:00, 16G, qos xxlarge, job name kn2_l2d_m1_build_<mode>
#   gates  sbatch hpc/l2d_m1_gates_job_Ver4.sh, GROUP one of g6b compute8br1 judge8br1 coresummary, 12:00:00, qos xxlarge, job name kn2_l2d_m1_gates_<group>
#          g6b          --label l2d_m1c_<date> --m1-tables results_hpc/l2d/<label>/tables [--cells generator:condition:rate,...]; run after the core's first populations, data sets and truth objects exist
#          compute8br1  --table (a stage-2 development table) --array LIST (task = (block - 1) * 9 + engine index * 3 + map; 1-9 is block 1); one array, one monitor
#          judge8br1    --table --blocks LIST (an explicit list: 1, or 2 alone for the rerun with new seeds, or 1,2,3,4 pooled)
#          coresummary  [--pilot-dir results_hpc/l2d/l2d_m1_gates] [--pilot-summary FILE]; writes log/l2d_m1c_gates_summary.tsv
# The job name starts with kn2_l2d_. Every real submission writes its estimate line first, then submits the job, then its add-hours monitor; both are recorded in log/L2d_m1/jobs.tsv.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_m1_job_submit_Ver4.sh build rate|engine --patch-sha SHA ... --estimate TEXT | gates GROUP [--table PATH] [--m1-tables DIR] [--label l2d_m1c_<date>] [--blocks LIST] [--array LIST] [--cells LIST] [--pilot-dir DIR] [--pilot-summary FILE] --mem TIER --estimate TEXT   [--dry-run]"   # L2D-M1 S3
what="${1:?${usage}}"; arg="${2:?${usage}}"; shift 2
patch_sha=""; export_tar=""; export_sha=""; clone=""; table=""; m1_tables=""; label=""; blocks=""; mem=""; estimate=""; dry=0
array_list=""; cells=""; pilot_dir=""; pilot_summary=""   # L2D-M1 S3
while [[ $# -gt 0 ]]; do
  case "$1" in
    --patch-sha) patch_sha="${2:?}"; shift 2 ;; --export-tar) export_tar="${2:?}"; shift 2 ;; --export-sha) export_sha="${2:?}"; shift 2 ;; --clone) clone="${2:?}"; shift 2 ;;
    --table) table="${2:?}"; shift 2 ;; --m1-tables) m1_tables="${2:?}"; shift 2 ;; --label) label="${2:?}"; shift 2 ;; --blocks) blocks="${2:?}"; shift 2 ;;
    --array) array_list="${2:?}"; shift 2 ;; --cells) cells="${2:?}"; shift 2 ;; --pilot-dir) pilot_dir="${2:?}"; shift 2 ;; --pilot-summary) pilot_summary="${2:?}"; shift 2 ;;   # L2D-M1 S3
    --mem) mem="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required (an estimate line is written before every sbatch)" >&2; exit 1; }
cd "${KN_DIR}"; mkdir -p log logs
stamp="$(date +%Y%m%dT%H%M%S)"
array_args=(); monitor=0; slog=""   # L2D-M1 S3
re_path='^[A-Za-z0-9_./+-]+$'   # L2D-M1 S3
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
    [[ "${arg}" =~ ^(g6b|compute8br1|judge8br1|coresummary)$ ]] || { echo "refused: gate group ${arg} (the core's groups are g6b, compute8br1, judge8br1, coresummary; the pilot's stand)" >&2; exit 1; }   # L2D-M1 S3
    [[ -n "${mem}" ]] || { echo "refused: --mem is required for gates" >&2; exit 1; }
    case "${mem}" in 4G|8G|16G|32G|64G|128G|256G|512G|1000G) ;; *) echo "refused: --mem ${mem} is not a tier" >&2; exit 1 ;; esac   # L2D-M1 S3
    ex="ALL,KN_GATE_GROUP=${arg}"
    [[ -z "${table}" ]] || ex="${ex},KN_GATE_TABLE=${table}"; [[ -z "${m1_tables}" ]] || ex="${ex},KN_M1_TABLES=${m1_tables}"; [[ -z "${label}" ]] || ex="${ex},KN_L2D_LABEL=${label}"
    [[ "${label}" == "" || "${label}" =~ ^l2d_m1c_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label ${label} (the core's gates take the core's label l2d_m1c_<date>)" >&2; exit 1; }   # L2D-M1 S3: l2d_m1c_*
    n_tasks=1
    case "${arg}" in   # L2D-M1 S3
      g6b)
        [[ -n "${label}" ]] || { echo "refused: g6b needs --label l2d_m1c_<date>" >&2; exit 1; }
        [[ "${m1_tables}" == "results_hpc/l2d/${label}/tables" ]] || { echo "refused: g6b needs --m1-tables results_hpc/l2d/${label}/tables" >&2; exit 1; }
        [[ -f "${m1_tables}/l2d_m1_datasets.tsv" ]] || { echo "refused: ${m1_tables}/l2d_m1_datasets.tsv is missing" >&2; exit 1; }
        [[ -z "${cells}" || "${cells}" =~ ^[a-z_]+:[A-Za-z0-9_.-]+:[A-Za-z0-9]+(,[a-z_]+:[A-Za-z0-9_.-]+:[A-Za-z0-9]+)*$ ]] || { echo "refused: --cells must be generator:condition:rate[,...] (${cells})" >&2; exit 1; }
        [[ -z "${cells}" ]] || ex="${ex},KN_G6B_CELLS=${cells}" ;;
      compute8br1)
        [[ -n "${table}" && -f "${table}" ]] || { echo "refused: compute8br1 needs --table (a stage-2 development table that exists)" >&2; exit 1; }
        [[ "${array_list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: compute8br1 needs --array LIST of task numbers like 1-9 (no % throttle)" >&2; exit 1; }
        n_tasks="$( (IFS=,; for p in ${array_list}; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done) | sort -u | wc -l | tr -d ' ')"
        array_args=(--array="${array_list}") ;;
      judge8br1)
        [[ -n "${table}" && -f "${table}" ]] || { echo "refused: judge8br1 needs --table (a stage-2 development table that exists)" >&2; exit 1; }
        [[ "${blocks}" =~ ^[0-9]+(,[0-9]+)*$ ]] || { echo "refused: judge8br1 needs --blocks as an explicit list such as 1 or 2 or 1,2,3,4" >&2; exit 1; }
        ex="${ex},KN_GATE_BLOCKS=${blocks}" ;;
      coresummary)
        [[ -z "${pilot_dir}" || ( "${pilot_dir}" =~ ${re_path} && "${pilot_dir}" != /* && "${pilot_dir}" != *..* ) ]] || { echo "refused: --pilot-dir must be a relative path of [A-Za-z0-9_./+-] without .." >&2; exit 1; }
        [[ -z "${pilot_summary}" || ( "${pilot_summary}" =~ ${re_path} && "${pilot_summary}" != /* && "${pilot_summary}" != *..* && -f "${pilot_summary}" ) ]] || { echo "refused: --pilot-summary must be an existing relative file path" >&2; exit 1; }
        [[ -z "${pilot_dir}" ]] || ex="${ex},KN_PILOT_VERDICTS=${pilot_dir}"; [[ -z "${pilot_summary}" ]] || ex="${ex},KN_PILOT_SUMMARY=${pilot_summary}" ;;
    esac
    name="kn2_l2d_m1_gates_${arg}"; script="hpc/l2d_m1_gates_job_Ver4.sh"; tl="12:00:00"; mm="${mem}"; monitor=1   # L2D-M1 S3
    line="- ${stamp} ${name}: ${n_tasks} task(s), memory ${mm}, wall time limit ${tl}, CPU hours at most $(( n_tasks * 12 )); ${estimate}" ;;
  *) echo "${usage}" >&2; exit 2 ;;
esac
kn_load_hpc
[[ -f "${script}" ]] || { echo "refused: ${script} is missing" >&2; exit 1; }
if [[ "${what}" == gates ]]; then   # L2D-M1 S3: both static checks on the files the job runs (as hpc/l2d_m1_score_submit_Ver6.sh does); the two exact-path exclusions are Tao's of 2026-12-19, the same two libraries
  logd="log/L2d_m1"; mkdir -p "${logd}/submissions" "${logd}/slurm"; slog="${logd}/submissions/${stamp}__gates_${arg}.txt"
  echo "# l2d_m1_job_submit_Ver4 ${stamp}: gates ${arg}, memory ${mem}, label ${label:-none}, array ${array_list:-none}" > "${slog}"
  own=(R/kn_l2d_m1_gates_Ver4.R R/kn_l2d_m1_engine_Ver2.R R/kn_l2d_rate_plugins_Ver2.R R/kn_task_common.R R/kn_boot_guard.R R/kn_guard.R R/kn_tables_lib.R R/kn_tables_v4.R R/kn_build.R R/kn_split_guard.R
       R/kn_run2_lib.R R/kn_run2_truth_lib.R R/kn_l2d_m1_tables_Ver2.R R/kn_measures.R hpc/l2d_m1_common.sh hpc/l2d_m1_gates_job_Ver4.sh hpc/l2d_m1_job_submit_Ver4.sh)
  r_paths=(); for p in "${own[@]}"; do [[ "${p}" == *.R ]] && r_paths+=("${p}"); done
  excl=(R/kn_tables_lib.R R/kn_tables_v4.R); ex_args=(); for p in "${excl[@]}"; do ex_args+=(--exclude "${p}"); done
  skip_list="$(sed -n 's/^\.KSG_CHECK_SKIP <- c(\(.*\))$/\1/p' R/kn_split_guard_check.R | grep -o '"[^"]*"' | tr -d '"')" || true
  n_skip=0; for p in "${r_paths[@]}"; do if grep -qxF -- "$(basename "${p}")" <<< "${skip_list}"; then n_skip=$((n_skip + 1)); fi; done; n_expected=$(( ${#r_paths[@]} - n_skip - ${#excl[@]} ))
  st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
  st2=0; out2="$(kn_rscript R/kn_split_guard_check.R "${r_paths[@]}" "${ex_args[@]}" 2>&1)" || st2=$?
  scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
  { echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## Rscript R/kn_split_guard_check.R ${r_paths[*]} ${ex_args[*]}"; echo "${out2}"; echo "exit ${st2}"; echo "## scanned ${scanned:-?} R file(s); ${n_expected} must be scanned"; } >> "${slog}"
  if [[ ${st1} -ne 0 || ${st2} -ne 0 || "${scanned:-0}" -lt ${n_expected} ]]; then echo "refused: a static check failed or scanned too few files; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
  echo "## estimate: ${line#- }" >> "${slog}"
  add_hours="$HOME"/submit_hourly_add_hours.sh
  [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
fi
if [[ ${dry} == 1 ]]; then
  echo "## dry run: nothing submitted"; echo "${line}"
  echo "sbatch --qos=xxlarge --time=${tl} --mem=${mm} --cpus-per-task=1 ${array_args[*]-} --job-name=${name} --export=${ex} ${script}"
  if [[ ${monitor} == 1 ]]; then echo "## would then run: sbatch --qos=small --time=3-00:00:00 (the add-hours monitor, threshold 3)"; fi
  exit 0
fi
echo "${line}" >> log/L2D_hpc_estimates.md                       # BEFORE sbatch
job=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mm}" --cpus-per-task=1 ${array_args[@]+"${array_args[@]}"} --exclude="${KN_EXCLUDE}" --job-name="${name}" --output="${KN_DIR}/logs/${name}_%j.out" --error="${KN_DIR}/logs/${name}_%j.err" --export="${ex}" "${KN_DIR}/${script}")   # L2D-M1 S3: the array option
mkdir -p log/L2d_m1; now_s="$(date --iso-8601=seconds)"; printf '%s\t%s\tjob\t%s\t%s\n' "${job}" "${now_s}" "${name}" "${script}" | tee -a log/L2d_m1/jobs.tsv
if [[ ${monitor} == 1 ]]; then   # L2D-M1 S3: the add-hours monitor of the job (qos small, 3 days)
  if ! mon=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${job}" 3) || [[ -z "${mon}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\tof %s\n' "${now_s}" "${job}" | tee -a log/L2d_m1/jobs.tsv
    echo "!!!! WARNING: the add-hours monitor of job ${job} was NOT submitted. Submit it by hand:" >&2
    echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${job} 3" >&2
    exit 3
  fi
  printf '%s\t%s\tmonitor\tof %s\ttime 3-00:00:00\n' "${mon}" "${now_s}" "${job}" | tee -a log/L2d_m1/jobs.tsv
fi
