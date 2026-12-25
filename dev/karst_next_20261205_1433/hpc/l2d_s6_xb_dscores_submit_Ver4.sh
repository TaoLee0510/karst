#!/usr/bin/env bash
# l2d_s6_xb_dscores_submit_Ver4.sh, step 6.12fix (L2D_6.4, 2026-12-20): Ver4 of l2d_s6_xb_dscores_submit_Ver3.sh (unchanged); the names of the R scripts of defects 1 and 2 (kn_l2d_s6_export_Ver3.R, kn_l2d_s6_fc_units_Ver3.R, kn_l2d_s6_fc_score_Ver3.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D-S6 fix3`. L2D-S6 fix3
# Ver3 of l2d_s6_xb_dscores_submit_Ver2.sh, step 6.6c (L2D_6.4, 2026-12-20): the launcher is R/kn_l2d_s6_xb_dscores_Ver2.R (the fix of its --out check) and the two scripts name each other by their Ver3 names; nothing else is changed. L2D-S6 fix2
# Ver2 of l2d_s6_xb_dscores_submit.sh (sha256 6e3f3367da15e1800df5ab5b90e547a39d71e17f6db3781c9eb9dfc2a3723c7f), step 6.6b (L2D_6.6b, 2026-12-20): the build constant of G1 filled in with the 64 digits of build_sha256 of lib_l2d_form3 (c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938, from results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv, sha256 9d282e8ec3f4b8f204386c62ae620784ef97ea91f0202a2da71a9976224c4a4b, job 25565512); every reference to another stage-6 file names that file's latest version; no other change.   # L2D-S6 build constant filled   # L2D-S6 names
# hpc/l2d_s6_xb_dscores_submit_Ver4.sh -- submit the run of package D's scores of the `-xb` records (stage 6 of line L2d, the fix round of step 6.4 after audit 6.5, M2; design/D2d_U3U4_r2.md (sha256 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) 15.3).   # L2D-S6 names L2D-S6 fix2   # L2D-S6 fix3
# A NEW script (no copy). Run on the HPC login node through a login shell; it only submits, the R work runs on compute nodes (HPC login-node rule of 2026-12-13):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_s6_xb_dscores_submit_Ver4.sh --fc-label l2d_s6_<date> --of N --mem TIER --s1-dir D --run2-root D --s3-dir D --s4-root D [--hng-list F] --estimate TEXT [--time HH:MM:SS] [--dry-run]"'   # L2D-S6 names L2D-S6 fix2   # L2D-S6 fix3
# One array of N tasks (one part each; job name kn2_l2d_s6_xb_dscores; qos xxlarge, one CPU, no throttle) and, after it (--dependency=afterok), one collect job (the same job name), each with its own add-hours monitor
# (qos small, 3 days). The tasks run R/kn_l2d_s6_xb_dscores_Ver2.R through hpc/l2d_s6_xb_dscores_job_Ver4.sh. Outputs under results_hpc/l2d/<label>/xb_dscores/ only; the third protocol hash file protocol_xb_sha256.txt must exist.   # L2D-S6 names L2D-S6 fix2   # L2D-S6 fix3
# Refusals: a label that is not l2d_s6_<date>; the xb gate (the library constant of G1 and log/gate_l2d_s6_fc.txt, log/gate_l2d_s6_checks.txt, log/gate_l2d_s6_xb.txt, each PASS for the build and the label); --supersede and a
# non-empty KN_SUPERSEDE; a % throttle; a time limit above 12:00:00; an absolute path or a .. in a folder; a folder that does not exist; the parts folder of an earlier run (a run is never overwritten); no estimate.
# Log files: log/L2d_s6/submissions/<time>__xb_dscores.txt, log/L2d_s6/fc_jobs.tsv, Slurm output log/L2d_s6/slurm/. The estimate line goes to log/L2D_hpc_estimates.md before sbatch.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# The forecast gate of stage 6 (design/D2d_U3U4_r2.md 15.2, 15.3; the gate function of code A, hpc/l2d_s6_submit_Ver4.sh, with the forecast kinds): the same text in hpc/l2d_s6_fc_submit_Ver4.sh and hpc/l2d_s6_fc_array_task_Ver4.sh (the audit compares the two texts).   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3
#   l2d_s6_fc_gate_check STUDY_FOLDER LABEL TABLE_FILE_NAME   returns 0 when the gate holds, else prints `refused: ...` to stderr and returns 1.
# The kind of the table is its file name (tasks_l2d_s6_fc_<repro|probe|xbprobe|units|fc|u0|xb>.tsv); the table is never read; any other name is refused. The gate files are always <study folder>/log/...; no environment variable names another file.
# <B> is computed here from the four files of lib_l2d_form3 at every call (never taken from the caller): the sha256 of the four lines `<sha256>  <path>` sorted by path in the C locale. Every kind: <B> equals the constant of G1 (until the main
# session has filled it in, every check refuses). Kinds fc and u0: log/gate_l2d_s6_fc.txt has at least three lines, line 1 (trimmed) is PASS, line 2 is build_sha256=<B>, line 3 is label=<LABEL>. Kind xb: log/gate_l2d_s6_fc.txt, log/gate_l2d_s6_checks.txt and   # L2D-S6 fix1
# log/gate_l2d_s6_xb.txt, each so. The kinds repro, probe, xbprobe and units need no gate beyond G1 (the first three are the checks the gates wait for, and a unit task runs no engine).
l2d_s6_build_const="c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938"   # L2D-S6 build constant (G1): the full 64-digit build hash of lib_l2d_form3 (build_sha256 of its L2D_BUILD.tsv, pasted by the main session)   # L2D-S6 build constant filled
l2d_s6_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
l2d_s6_line() { awk -v n="$2" 'NR == n { print; exit }' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }
l2d_s6_gate_file() {   # file build label
  [[ -f "$1" && "$(awk 'END { print NR }' "$1")" -ge 3 ]] || { echo "refused: $1 is missing or has fewer than three lines" >&2; return 1; }
  [[ "$(l2d_s6_line "$1" 1)" == "PASS" ]] || { echo "refused: line 1 of $1 is not PASS" >&2; return 1; }
  [[ "$(l2d_s6_line "$1" 2)" == "build_sha256=$2" ]] || { echo "refused: line 2 of $1 does not name build $2" >&2; return 1; }
  [[ "$(l2d_s6_line "$1" 3)" == "label=$3" ]] || { echo "refused: line 3 of $1 is not label=$3" >&2; return 1; }
  return 0
}
l2d_s6_fc_gate_check() {
  local study="$1" label="$2" table="$3" lib kind b f
  [[ "${label}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: the label ${label} is not l2d_s6_<date>" >&2; return 1; }
  case "${table}" in
    tasks_l2d_s6_fc_repro.tsv) kind=repro ;; tasks_l2d_s6_fc_probe.tsv) kind=probe ;; tasks_l2d_s6_fc_xbprobe.tsv) kind=xbprobe ;; tasks_l2d_s6_fc_units.tsv) kind=units ;;
    tasks_l2d_s6_fc_fc.tsv) kind=fc ;; tasks_l2d_s6_fc_u0.tsv) kind=u0 ;; tasks_l2d_s6_fc_xb.tsv) kind=xb ;;
    *) echo "refused: the table ${table} is not one of tasks_l2d_s6_fc_repro.tsv, tasks_l2d_s6_fc_probe.tsv, tasks_l2d_s6_fc_xbprobe.tsv, tasks_l2d_s6_fc_units.tsv, tasks_l2d_s6_fc_fc.tsv, tasks_l2d_s6_fc_u0.tsv, tasks_l2d_s6_fc_xb.tsv" >&2; return 1 ;;
  esac
  lib="${study}/lib_l2d_form3/karst"
  for f in DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so; do [[ -f "${lib}/${f}" ]] || { echo "refused: the library file ${lib}/${f} is missing" >&2; return 1; }; done
  b="$(cd "${lib}" && l2d_s6_sha DESCRIPTION R/karst.rdb R/karst.rdx libs/karst.so | LC_ALL=C sort -k2 | l2d_s6_sha | awk '{ print $1 }')"
  [[ "${#l2d_s6_build_const}" -eq 64 && "${b}" == "${l2d_s6_build_const}" ]] || { echo "refused: the build hash of lib_l2d_form3 (${b}) is not the constant of G1 (or the constant is not filled in)" >&2; return 1; }
  if [[ "${kind}" == fc || "${kind}" == u0 || "${kind}" == xb ]]; then l2d_s6_gate_file "${study}/log/gate_l2d_s6_fc.txt" "${b}" "${label}" || return 1; fi   # L2D-S6 fix1
  if [[ "${kind}" == xb ]]; then l2d_s6_gate_file "${study}/log/gate_l2d_s6_checks.txt" "${b}" "${label}" || return 1; l2d_s6_gate_file "${study}/log/gate_l2d_s6_xb.txt" "${b}" "${label}" || return 1; fi
  return 0
}

if [[ -n "${KN_L2D_S6_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_S6_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_S6_GATE_ONLY}" == 1 ]]; then
    go_label=""; for ((go_i = 1; go_i < $#; go_i++)); do [[ "${!go_i}" == "--fc-label" ]] && { go_j=$((go_i + 1)); go_label="${!go_j}"; }; done
    l2d_s6_fc_gate_check "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" "${go_label}" tasks_l2d_s6_fc_xb.tsv; exit $?
  fi
fi
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_s6_xb_dscores_submit_Ver4.sh --fc-label l2d_s6_<date> --of N --mem TIER --s1-dir D --run2-root D --s3-dir D --s4-root D [--hng-list F] --estimate TEXT [--time HH:MM:SS] [--dry-run]"   # L2D-S6 names L2D-S6 fix2   # L2D-S6 fix3
label=""; of=""; mem=""; tl="12:00:00"; estimate=""; dry=0; s1=""; run2=""; s3=""; s4=""; hng=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --fc-label) label="${2:?}"; shift 2 ;; --of) of="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;; --dry-run) dry=1; shift ;;
    --s1-dir) s1="${2:?}"; shift 2 ;; --run2-root) run2="${2:?}"; shift 2 ;; --s3-dir) s3="${2:?}"; shift 2 ;; --s4-root) s4="${2:?}"; shift 2 ;; --hng-list) hng="${2:?}"; shift 2 ;;
    --supersede|--force) echo "refused: $1 (a stage-6 label is never overwritten)" >&2; exit 1 ;;
    *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
tiers=(4G 8G 16G 32G 64G 128G 256G 512G 1000G)
[[ "${label}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --fc-label must be l2d_s6_<date>" >&2; exit 1; }
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-6 label is never overwritten)" >&2; exit 1; }
[[ "${of}" =~ ^[0-9]+$ && "${of}" -ge 1 && "${of}" -le 99999 ]] || { echo "refused: --of must be a number of parts (1 to 99999)" >&2; exit 1; }
ok_mem=0; for t in "${tiers[@]}"; do [[ "${t}" == "${mem}" ]] && ok_mem=1; done; [[ ${ok_mem} == 1 ]] || { echo "refused: --mem must be a tier (${tiers[*]})" >&2; exit 1; }
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} ))
(( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
for d in "${s1}" "${run2}" "${s3}" "${s4}"; do [[ -n "${d}" ]] || { echo "refused: --s1-dir, --run2-root, --s3-dir and --s4-root are required (${usage})" >&2; exit 1; }; done
for d in "${s1}" "${run2}" "${s3}" "${s4}" "${hng}"; do [[ "${d}" =~ ^[A-Za-z0-9_./,+-]*$ && "${d}" != /* && "${d}" != *..* && "${d}" != *%* ]] || { echo "refused: a path must be relative to KN_DIR, with no .. and only [A-Za-z0-9_./,+-] (${d})" >&2; exit 1; }; done
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
l2d_s6_fc_gate_check "${KN_DIR}" "${label}" tasks_l2d_s6_fc_xb.tsv || { echo "refused: the gate of the xb forecasts does not hold (design/D2d_U3U4_r2.md 15.3)" >&2; exit 1; }
for d in "${s1}" "${run2}" "${s3}" "${s4}"; do [[ -d "${d}" ]] || { echo "refused: the folder ${d} does not exist" >&2; exit 1; }; done
[[ -z "${hng}" || -f "${hng}" ]] || { echo "refused: the hng list ${hng} does not exist" >&2; exit 1; }
fc_out="${KN_DIR}/results_hpc/l2d/${label}"
[[ -f "${fc_out}/protocol_xb_sha256.txt" ]] || { echo "refused: the protocol file ${fc_out}/protocol_xb_sha256.txt does not exist (U 15.3)" >&2; exit 1; }
[[ ! -e "${fc_out}/xb_dscores/parts" ]] || { echo "refused: ${fc_out}/xb_dscores/parts exists (a run is never overwritten)" >&2; exit 1; }
own=(R/kn_l2d_s6_xb_dscores_Ver2.R R/kn_l2d_s6_score_Ver2.R R/kn_l2d_s6_checks_Ver2.R hpc/l2d_s6_xb_dscores_submit_Ver4.sh hpc/l2d_s6_xb_dscores_job_Ver4.sh)   # L2D-S6 names L2D-S6 fix2   # L2D-S6 fix3
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_s6"; mkdir -p "${logd}/submissions" "${logd}/slurm" "${fc_out}"
slog="${logd}/submissions/${stamp}__xb_dscores.txt"
echo "# l2d_s6_xb_dscores_submit ${stamp}: label ${label}, parts ${of}, memory ${mem}, time ${tl}, s1 ${s1}, run2 ${run2}, s3 ${s3}, s4 ${s4}, hng ${hng:-none}" > "${slog}"
st1=0; out1="$(bash scripts/kn_static_check.sh "${own[@]}" 2>&1)" || st1=$?
{ echo "## scripts/kn_static_check.sh ${own[*]}"; echo "${out1}"; echo "exit ${st1}"; echo "## split-guard check: runs in no job of this script (the launcher calls the guard itself)"; } >> "${slog}"
if [[ ${st1} -ne 0 ]]; then echo "refused: the static check failed; see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
cpu_est="$(awk -v n="${of}" 'BEGIN { printf "%.1f", n * 1.0 }')"
est_line="- ${stamp} kn2_l2d_s6_xb_dscores: ${of} tasks (one part each) and one collect job, memory ${mem}, wall time limit ${tl}, CPU hours at most ${cpu_est} + 1 (about 1 CPU-h per part assumed, as code A's score parts); ${estimate:-no estimate text given: write one before a real submission}"
echo "## estimate: ${est_line#- }" >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }
echo "${est_line}" >> log/L2D_hpc_estimates.md
args="--s1-dir ${s1} --run2-root ${run2} --s3-dir ${s3} --s4-root ${s4} --of ${of}${hng:+ --hng-list ${hng}}"
name="kn2_l2d_s6_xb_dscores"
export KN_L2D_LABEL="${label}" KN_L2D_ARGS="${args}" KN_SUPERSEDE="" KN_L2D_S6_GATE_ONLY="" KN_L2D_XB_JOB=units
array=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="1-${of}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" --export=ALL "${KN_DIR}/hpc/l2d_s6_xb_dscores_job_Ver4.sh")   # L2D-S6 names L2D-S6 fix2   # L2D-S6 fix3
now_s="$(date --iso-8601=seconds)"
printf '%s\t%s\tarray\txb_dscores\tunits\t1-%s\tmem %s\ttime %s\tlabel %s\n' "${array}" "${now_s}" "${of}" "${mem}" "${tl}" "${label}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"
mon_fail() { echo "!!!! WARNING: the add-hours monitor of job $1 was NOT submitted. Submit it by hand:" >&2; echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} $1 3" >&2; exit 3; }
monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${array}" 3) && [[ -n "${monitor}" ]] || mon_fail "${array}"
printf '%s\t%s\tmonitor\txb_dscores\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${array}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"
export KN_L2D_XB_JOB=collect
coll=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --dependency="afterok:${array}" --job-name="${name}" \
  --output="${KN_DIR}/${logd}/slurm/${name}_%j.out" --error="${KN_DIR}/${logd}/slurm/${name}_%j.err" --export=ALL "${KN_DIR}/hpc/l2d_s6_xb_dscores_job_Ver4.sh")   # L2D-S6 names L2D-S6 fix2   # L2D-S6 fix3
printf '%s\t%s\tjob\txb_dscores\tcollect\tafterok:%s\tmem %s\ttime %s\tlabel %s\n' "${coll}" "${now_s}" "${array}" "${mem}" "${tl}" "${label}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"
monitor2=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${coll}" 3) && [[ -n "${monitor2}" ]] || mon_fail "${coll}"
printf '%s\t%s\tmonitor\txb_dscores\tof %s\ttime 3-00:00:00\n' "${monitor2}" "${now_s}" "${coll}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"
cat "${slog}"
