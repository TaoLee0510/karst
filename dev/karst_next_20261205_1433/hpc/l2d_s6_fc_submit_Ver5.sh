#!/usr/bin/env bash
# l2d_s6_fc_submit_Ver5.sh, step 6.13fix (L2D_6.13fix, 2026-12-20): Ver5 of l2d_s6_fc_submit_Ver4.sh (unchanged); the names of the R scripts that follow the fix of the unit step for data sets planned in one arm only (kn_l2d_s6_fc_units_Ver4.R, kn_l2d_s6_fc_score_Ver4.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D_6.13fix`. L2D_6.13fix
# l2d_s6_fc_submit_Ver4.sh, step 6.12fix (L2D_6.4, 2026-12-20): Ver4 of l2d_s6_fc_submit_Ver3.sh (unchanged); the names of the R scripts of defects 1 and 2 (kn_l2d_s6_export_Ver3.R, kn_l2d_s6_fc_units_Ver3.R, kn_l2d_s6_fc_score_Ver3.R) and of the scripts renamed with them; nothing else is changed (the build constant is the one of step 6.6b). Every changed line is marked `L2D-S6 fix3`. L2D-S6 fix3
# Ver3 of l2d_s6_fc_submit_Ver2.sh (sha256 d7ed1bb6bafcfbfaa9731dc50cb04924408413264bfa71c01c7deb1c84d51c76), step 6.6b (L2D_6.6b, 2026-12-20): the build constant of G1 filled in with the 64 digits of build_sha256 of lib_l2d_form3 (c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938, from results_hpc/l2d/l2d_s6_build/L2D_BUILD.tsv, sha256 9d282e8ec3f4b8f204386c62ae620784ef97ea91f0202a2da71a9976224c4a4b, job 25565512); every reference to another stage-6 file names that file's latest version; no other change.   # L2D-S6 build constant filled   # L2D-S6 names
# Ver2 of hpc/l2d_s6_fc_submit.sh: the fix round of L2D_6.4 after audit 6.5 (log/L2D_6.5.md, briefs/L2D_6.5_fixB.md); hpc/l2d_s6_fc_submit.sh is unchanged. Every changed line is marked `L2D-S6 fix1`; the marks of Ver1 (`L2D-S6 change`) stay. Changes: S5 (the xb table needs the fc gate beside the checks gate and the export gate); the names of the Ver2 files.   # L2D-S6 fix1
# L2D-S6 change (begin; replaces lines 2-25 of the original: the header)
# hpc/l2d_s6_fc_submit_Ver5.sh -- submit an array of the forecast side of stage 6 of line L2d (step 6.4, code B; design/D2d_U3U4_r2.md (sha256 083f41fe2e9c026d210a9c741d7444028872b622a2863ffdbf9e3ca7a4fdcb27) 15.2, 15.3). A MARKED COPY of hpc/l2d_fc_submit_Ver3.sh (stage 4's, sha256   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
# 2bfc526805d69b9e89b60bcb1daba98e0a6b63eebd575e8e096f57afbbf8fd2e, the version in force). Every change is marked `L2D-S6 change`; every other line is the original's. Run on the HPC login node through a login shell; it only submits, the R work
# runs on compute nodes (HPC login-node rule of 2026-12-13):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_s6_fc_submit_Ver5.sh STEP TABLE --fc-label l2d_s6_<date> --mem TIER --estimate TEXT --lib <path of lib_alfak_dev_f93b2d2> [options]"'   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
#   STEP forecast  TABLE = results_hpc/l2d/<label>/tables/tasks_l2d_s6_fc_<repro|probe|xbprobe|fc|u0|xb>.tsv (relative to KN_DIR); one task = one forecast row: R/kn_l2d_s6_fc_task.R (the marked copy of the runner that reads package E's folder
#                  run2/ and writes under results_hpc/l2d/<label>/ only) with the plug-in R/kn_l2d_s6_fc_plugins.R. EVERY forecast task uses the pinned engine library: --lib must name lib_alfak_dev_f93b2d2 (U 15.2)
#   STEP units     TABLE = tasks_l2d_s6_fc_units.tsv; one task = one data set: R/kn_l2d_s6_fc_units_Ver4.R   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
#   --fc-label L      the one stage-6 label l2d_s6_<date>: the label folder is <KN_DIR>/results_hpc/l2d/L (the table's own folder: <that>/tables/<TABLE>); nothing is ever written below run2/
#   --mem TIER        memory tier of every task (4G ... 1000G); a rerun after running out of memory takes the next tier of the whole ladder
#   --list LIST       task numbers, e.g. "1-500,700"; default: all of the table (its development rows, counted through the split guard: R/kn_e4_task_list.R)
#   --time HH:MM:SS   time limit (default 12:00:00; at most 12:00:00)
#   --sec-per-task S  seconds per task for the CPU-hour estimate line (default 95: stage 4's 0.0262 CPU-h per forecast run; item R measures it)
#   --final           only at 1000G: a task killed for memory is written to <label folder>/failed/l2d_s6_fc_final_memory_failed.tsv
#   --lib PATH        an R library of the tasks and of the code hash (the image's alfakR f93b2d2 is the engine; for STEP forecast it must be lib_alfak_dev_f93b2d2); a stage library (lib_l2d_*) is refused: the forecast environment is package E's
#   --estimate TEXT   the estimate line (tasks, memory, wall time, CPU hours, how it was made); appended to log/L2D_hpc_estimates.md before sbatch (required for a real submission)
#   --dry-run         the refusals, the gate and the table against its manifest; NO sbatch of any kind, the preparation job included, so the code hash, the static checks and the task list are not made
# Refusals: a label that is not l2d_s6_<date>; the library constant of G1 not filled in or not the library's; the forecast gate (log/gate_l2d_s6_fc.txt: PASS, the build, the label) for the tables fc and u0, and the checks and export gates
# (log/gate_l2d_s6_checks.txt, log/gate_l2d_s6_xb.txt) for the table xb; a provisional table; a table whose sha256 differs from its manifest; --supersede and a non-empty KN_SUPERSEDE (a label is never overwritten); a % throttle; a time limit
# above 12:00:00; a table of another name or outside <label folder>/tables; a step that does not fit the table; a forecast step without the pinned engine library; a units step without both protocol hash files.
# No R runs on the login node: the code hash, the split-guard check, the task list and the array pieces run in one short compute-node job (hpc/l2d_s6_fc_prep_Ver4.sh, submitted with its own add-hours monitor and waited for). Order: refusals; the gate;   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
# the table against its manifest; the code hash; both static checks (exit 0, every R file named scanned); the list through the split guard; the pieces cut below 100,000 indices and 4,000 characters; each array (qos xxlarge, one task per row
# or data set, no throttle) with its own add-hours monitor (qos small, 3 days). Log files: log/L2d_s6/submissions/<time>__fc_<step>.txt, log/L2d_s6/fc_jobs.tsv, Slurm output log/L2d_s6/slurm/. Estimate lines go to
# log/L2D_hpc_estimates.md, sacct lines (hpc/l2d_form_sacct.sh, used as it is) to log/L2D_hpc_actual.md.
# L2D-S6 change (end)
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
# L2D-S6 change (begin; replaces lines 28-60 of the original: the forecast gate of stage 6 and the gate-only mode)

# The forecast gate of stage 6 (design/D2d_U3U4_r2.md 15.2, 15.3; the gate function of code A, hpc/l2d_s6_submit_Ver4.sh, with the forecast kinds): the same text in hpc/l2d_s6_fc_submit_Ver5.sh and hpc/l2d_s6_fc_array_task_Ver5.sh (the audit compares the two texts).   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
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

# The gate-only mode (3.1): the test runs only the gate function and exits with its status, before hpc/env.sh is sourced. It can only make this script stop earlier; under Slurm it is refused.
if [[ -n "${KN_L2D_S6_GATE_ONLY:-}" ]]; then
  [[ -z "${SLURM_JOB_ID:-}" ]] || { echo "refused: KN_L2D_S6_GATE_ONLY is set under Slurm" >&2; exit 1; }
  if [[ "${KN_L2D_S6_GATE_ONLY}" == 1 ]]; then
    go_label=""; for ((go_i = 1; go_i < $#; go_i++)); do [[ "${!go_i}" == "--fc-label" ]] && { go_j=$((go_i + 1)); go_label="${!go_j}"; }; done
    l2d_s6_fc_gate_check "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" "${go_label}" "$(basename "${2:-none}")"; exit $?
  fi
fi
# L2D-S6 change (end)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "${here}/env.sh"
usage="usage: l2d_s6_fc_submit_Ver5.sh forecast|units TABLE --fc-label l2d_s6_<date> --mem TIER [--list LIST] [--time HH:MM:SS] [--sec-per-task S] [--final] [--lib PATH]... [--estimate TEXT] [--dry-run] [--units-tag TAG: required for units]"   # L2D-FC change   # L2D-FC fix S-4c   # L2D-S6 change   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
step="${1:?${usage}}"; table="${2:?${usage}}"; shift 2
mem=""; list=""; tl="12:00:00"; spt=95; final=""; dry=0; label=""; estimate=""; libs=(); plugins="R/kn_l2d_s6_fc_plugins.R"   # L2D-FC change: --sec-per-task 125, no --map, the stage-4 plug-in   # L2D-S6 change
utag=""   # L2D-FC fix S-4c: the unit-folder tag
while [[ $# -gt 0 ]]; do
  case "$1" in
    --fc-label) label="${2:?}"; shift 2 ;; --mem) mem="${2:?}"; shift 2 ;; --list) list="${2:?}"; shift 2 ;; --time) tl="${2:?}"; shift 2 ;;
    --sec-per-task) spt="${2:?}"; shift 2 ;; --final) final=1; shift ;; --lib) libs+=("${2:?}"); shift 2 ;; --estimate) estimate="${2:?}"; shift 2 ;;   # L2D-FC change
    --dry-run) dry=1; shift ;; --supersede) echo "refused: --supersede (a stage-4 label is never overwritten)" >&2; exit 1 ;;   # L2D-FC change
    --units-tag) utag="${2:?}"; shift 2 ;;   # L2D-FC fix S-4c
    *) echo "unknown option $1" >&2; exit 2 ;;
  esac
done
[[ "${step}" == forecast || "${step}" == units ]] || { echo "refused: STEP must be forecast or units" >&2; exit 1; }
# L2D-FC fix S-4c (begin): the unit-folder tag belongs to STEP units and to nothing else
if [[ "${step}" == units ]]; then [[ "${utag}" =~ ^u[0-9]+$ ]] || { echo "refused: STEP units needs --units-tag TAG (u followed by digits, e.g. u3): the unit records go to <label folder>/fc_units_<TAG>/" >&2; exit 1; }
else [[ -z "${utag}" ]] || { echo "refused: --units-tag is only for STEP units" >&2; exit 1; }; fi
# L2D-FC fix S-4c (end)
tiers=(4G 8G 16G 32G 64G 128G 256G 512G 1000G); idx_of() { local i; for i in "${!tiers[@]}"; do [[ "${tiers[$i]}" == "$1" ]] && { echo "$i"; return; }; done; echo -1; }
expand_list() { local IFS=,; local p; for p in $1; do if [[ "${p}" == *-* ]]; then seq "${p%-*}" "${p#*-}"; else echo "${p}"; fi; done; }
[[ -n "${mem}" && "$(idx_of "${mem}")" -ge 0 ]] || { echo "refused: --mem must be a tier (${tiers[*]})" >&2; exit 1; }
[[ "${label}" =~ ^l2d_s6_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --fc-label must be l2d_s6_<date>" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change
[[ -z "${KN_SUPERSEDE:-}" ]] || { echo "refused: KN_SUPERSEDE is set (a stage-6 label is never overwritten)" >&2; exit 1; }   # L2D-FC change   # L2D-S6 change
[[ "${list}" != *%* ]] || { echo "refused: a % throttle in --list (no throttle)" >&2; exit 1; }
[[ -z "${list}" || "${list}" =~ ^[0-9][0-9,-]*$ ]] || { echo "refused: --list must be a list of numbers" >&2; exit 1; }
[[ -z "${final}" || "${mem}" == 1000G ]] || { echo "refused: --final only at the top tier 1000G" >&2; exit 1; }
[[ "${spt}" =~ ^[0-9]+$ ]] || { echo "refused: --sec-per-task must be a number" >&2; exit 1; }
[[ "${tl}" =~ ^([0-9]{1,2}):([0-9]{2}):([0-9]{2})$ ]] || { echo "refused: the time limit must be HH:MM:SS" >&2; exit 1; }
secs=$(( 10#${BASH_REMATCH[1]} * 3600 + 10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]} ))
(( secs <= 43200 )) || { echo "refused: time limit ${tl} is above 12:00:00" >&2; exit 1; }
[[ "${step}" == forecast || ${#libs[@]} -eq 0 ]] || { echo "refused: --lib only for step forecast" >&2; exit 1; }
for l in ${libs[@]+"${libs[@]}"}; do [[ "${l}" != *lib_l2d* ]] || { echo "refused: --lib ${l}: a stage library (lib_l2d_*) is not on the library path of a forecast task (N 8.2)" >&2; exit 1; }; done   # L2D-FC change
# L2D-S6 change (begin; U 15.2): every forecast task uses the pinned engine library lib_alfak_dev_f93b2d2, named in the briefs of steps 6.12 and 6.13
if [[ "${step}" == forecast ]]; then
  pinned=0; for l in ${libs[@]+"${libs[@]}"}; do if [[ "$(basename "${l}")" == lib_alfak_dev_f93b2d2 ]]; then pinned=1; fi; done
  [[ ${pinned} == 1 ]] || { echo "refused: every forecast task uses the pinned engine library: --lib PATH must name lib_alfak_dev_f93b2d2 (U 15.2)" >&2; exit 1; }
fi
# L2D-S6 change (end)
[[ "${table}" != /* && "${table}" != *..* ]] || { echo "refused: paths must be relative to KN_DIR" >&2; exit 1; }   # L2D-FC change
kn_load_hpc; kn_verify_sif
cd "${KN_DIR}"
# L2D-FC change (begin; the label folder, the gate before anything is computed, the table name and the step)
fc_out="${KN_DIR}/results_hpc/l2d/${label}"
l2d_s6_fc_gate_check "${KN_DIR}" "${label}" "$(basename "${table}")" || { echo "refused: the forecast gate of stage 6 does not hold (design/D2d_U3U4_r2.md 15.2, 15.3)" >&2; exit 1; }   # L2D-S6 change
case "$(basename "${table}")" in
  tasks_l2d_s6_fc_units.tsv) [[ "${step}" == units ]] || { echo "refused: the units table is run by STEP units" >&2; exit 1; } ;;   # L2D-S6 change
  *) [[ "${step}" == forecast ]] || { echo "refused: ${table} is run by STEP forecast" >&2; exit 1; } ;;
esac
tag="$(basename "${table}" .tsv)"; tag="${tag#tasks_l2d_s6_fc_}"   # L2D-S6 change
# L2D-FC change (end)
[[ -f "${table}" ]] || { echo "refused: the task table is missing: ${table}" >&2; exit 1; }
[[ "$(cd "$(dirname "${table}")" && pwd -P)" == "$(readlink -f "${fc_out}/tables")" ]] || { echo "refused: the table is not in ${fc_out}/tables" >&2; exit 1; }
manifest="$(dirname "${table}")/tasks_l2d_s6_fc_manifest.tsv"   # L2D-FC change   # L2D-S6 change
[[ -f "${manifest}" ]] || { echo "refused: no manifest ${manifest} for the table" >&2; exit 1; }
[[ "$(awk -F'\t' '$1 == "provisional" { print $2 }' "${manifest}" | head -1)" == no ]] || { echo "refused: the table is PROVISIONAL (made without the presence table of --check-only)" >&2; exit 1; }
table_sha="$(sha256sum "${table}" | awk '{print $1}')"
mf_sha="$(awk -F'\t' -v b="$(basename "${table}")" '$1 == "output" { n = split($2, p, "/"); if (p[n] == b) print $3 }' "${manifest}" | head -1)"
[[ -n "${mf_sha}" ]] || { echo "refused: the table $(basename "${table}") is not an output of ${manifest}" >&2; exit 1; }
[[ "${mf_sha}" == "${table_sha}" ]] || { echo "refused: the table's sha256 ${table_sha} differs from the manifest's ${mf_sha} (${manifest})" >&2; exit 1; }
[[ "${step}" != units || -f "${fc_out}/protocol_sha256_${utag}.txt" ]] || { echo "refused: the protocol file ${fc_out}/protocol_sha256_${utag}.txt does not exist (a unit task does not start without it, N 12)" >&2; exit 1; }   # L2D-FC fix S-4c
[[ "${step}" != units || -f "${fc_out}/protocol_xb_sha256.txt" ]] || { echo "refused: the protocol file ${fc_out}/protocol_xb_sha256.txt does not exist (a unit task does not start without it, U 15.3)" >&2; exit 1; }   # L2D-S6 change
stamp="$(date +%Y%m%dT%H%M%S)"; logd="log/L2d_s6"; mkdir -p "${logd}/submissions" "${logd}/slurm" "${fc_out}"   # L2D-FC change: the original's bare mkdir of two top-level folders is dropped   # L2D-S6 change
slog="${logd}/submissions/${stamp}__fc_${step}.txt"   # L2D-FC change
{ echo "# l2d_fc_submit ${stamp}: step ${step}, table ${table}, label ${label}, memory ${mem}, time ${tl}, list ${list:-all}, plugins ${plugins}, libraries ${libs[*]:-none}, units tag ${utag:-none}"   # L2D-FC change   # L2D-FC fix S-4c
  echo "# table sha256 ${table_sha} = manifest ${manifest}"; } > "${slog}"
lib_path="$(IFS=:; echo "${libs[*]:-}")"; bind_ro="${KN_BIND_RO:-}"; extra_allowed="${KN_EXTRA_ALLOWED:-}"
for l in ${libs[@]+"${libs[@]}"}; do
  [[ -d "${l}" ]] || { echo "refused: --lib ${l} is not a folder" >&2; exit 1; }
  case "$(cd "${l}" && pwd -P)" in "$(pwd -P)"/*) ;; *) bind_ro="${bind_ro:+${bind_ro}:}${l}"; extra_allowed="${extra_allowed:+${extra_allowed}:}${l}" ;; esac
done
export KN_BIND_RO="${bind_ro}" KN_EXTRA_ALLOWED="${extra_allowed}" APPTAINERENV_R_LIBS="${lib_path}" APPTAINERENV_KN_RUN2_KIND=forecast APPTAINERENV_KN_RUN2_METHOD=karst \
       APPTAINERENV_KN_L2D_S6_OUT="${fc_out}" APPTAINERENV_KN_RUN2_OUT="${KN_OUT}/run2"   # L2D-FC change: the stage-6 root is written, package E's run2 is read only   # L2D-S6 change
# ---- the R helpers (code hash, split-guard check, task list, array pieces) run in ONE compute-node job; the login node runs none (HPC rule of 2026-12-13, audit R1) ----
# L2D-S6 change (begin; the own list of the static checks names the stage-6 files)
own=(R/kn_l2d_s6_fc_lib.R R/kn_l2d_s6_fc_plugins.R R/kn_l2d_s6_fc_task.R R/kn_l2d_s6_fc_make_tasks_Ver2.R R/kn_l2d_s6_fc_units_Ver4.R R/kn_l2d_s6_fc_score_Ver4.R R/kn_l1e_fc_lib.R R/kn_e4_task_list.R   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
     R/kn_forecast_measures.R R/kn_measures.R R/kn_run2_lib.R R/kn_run2_arrays.R hpc/l2d_s6_fc_submit_Ver5.sh hpc/l2d_s6_fc_prep_Ver4.sh hpc/l2d_s6_fc_array_task_Ver5.sh hpc/l2d_s6_fc_job_submit_Ver5.sh hpc/l2d_s6_fc_job_Ver5.sh)   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
# L2D-S6 change (end)
[[ "${step}" == forecast && ! -f "${plugins}" ]] && { echo "refused: the plug-in file is missing: ${plugins}" >&2; exit 1; }
prep_rel="${logd}/submissions/${stamp}__fc_prep"; prep="${KN_DIR}/${prep_rel}"; mkdir -p "${prep}"   # L2D-FC change: the prepare folder is under log/L2d_s6/submissions   # L2D-S6 change
# L2D-FC fix1 (begin; finding 9): the preparation job is an sbatch like the others. A dry run submits nothing, and a real submission writes an estimate line for it into log/L2D_hpc_estimates.md before the sbatch
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted, the preparation job (code hash, static checks, task list) included" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch, the preparation job's included)" >&2; exit 1; }
add_hours="$HOME"/submit_hourly_add_hours.sh; [[ -f "${add_hours}" ]] || { echo "refused: the add-hours monitor ${add_hours} is missing" >&2; exit 1; }   # before the estimate line is written
echo "- ${stamp} kn2_l2d_s6_fc_prep: 1 task (code hash, static checks, task list and array pieces of $(basename "${table}")), memory 4G, wall time limit 00:30:00, CPU hours at most 0.5; ${estimate}" >> log/L2D_hpc_estimates.md   # L2D-S6 change
# L2D-FC fix1 (end)
# L2D-FC change (begin; Tao 2026-12-18: every Slurm job gets an add-hours monitor, the preparation job included)
# The preparation job is submitted without --wait, so that its id is known; its add-hours monitor (qos small, 3 days) is started at once and the script then waits for the job and reads its exit code from sacct.
st_w=0
# L2D-S6 change (begin; the preparation job of stage 6: its name and script)
prep_job=$(sbatch --parsable --qos=xxlarge --time=00:30:00 --mem=4G --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --job-name=kn2_l2d_s6_fc_prep \
  --output="${prep}/slurm.out" --error="${prep}/slurm.err" \
  --export=ALL,KN_PREP_STEP="${step}",KN_PREP_TABLE="${table}",KN_PREP_LIST="${list}",KN_PREP_PLUGINS="${plugins}",KN_PREP_DIR="${prep}",KN_PREP_OWN="${own[*]}",KN_PREP_CHECK="" \
  "${KN_DIR}/hpc/l2d_s6_fc_prep_Ver4.sh") || st_w=$?   # L2D-S6 fix1   # L2D-S6 fix3   # L2D_6.13fix
# L2D-S6 change (end)
[[ ${st_w} -eq 0 && "${prep_job}" =~ ^[0-9]+$ ]] || { echo "refused: the preparation job could not be submitted" >&2; exit 1; }
echo "${prep_job}" >> "${slog}"
printf '%s\t%s\tjob\tprep\t%s\tmem 4G\ttime 00:30:00\tlabel %s\n' "${prep_job}" "$(date --iso-8601=seconds)" "$(basename "${table}")" "${label}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC fix1 (finding 9): a `job` line, so that its sacct line is not missed
if ! prep_mon=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${prep_job}" 3) || [[ -z "${prep_mon}" ]]; then
  echo "!!!! WARNING: the add-hours monitor of the preparation job ${prep_job} was NOT submitted; nothing else is submitted. Submit it by hand if the job is still queued:" >&2
  echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${prep_job} 3" >&2
  exit 3
fi
printf '%s\t%s\tmonitor\tof preparation job %s\ttime 3-00:00:00\n' "${prep_mon}" "$(date --iso-8601=seconds)" "${prep_job}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"
until [[ -z "$(squeue -h -j "${prep_job}" 2>/dev/null)" ]]; do sleep 15; done
# L2D-FC fix1 (begin; finding 9): a failing sacct no longer ends the script silently (set -e with a pipe); the refusal says what to do
st_s=""
for try in 1 2 3 4 5 6; do st_s="$(sacct -j "${prep_job}" -n -X -P --format=ExitCode 2>/dev/null | head -1 || true)"; [[ -n "${st_s}" ]] && break; sleep 10; done
[[ -n "${st_s}" ]] || { echo "refused: sacct gave no exit code for the preparation job ${prep_job} after six tries; read it by hand (sacct -j ${prep_job}) and submit again" >&2; exit 1; }
[[ "${st_s}" == "0:0" ]] || { echo "refused: the preparation job ${prep_job} ended with exit code ${st_s}; see ${prep}/slurm.err" >&2; exit 1; }
# L2D-FC fix1 (end)
# L2D-FC change (end)
[[ ${st_w} -eq 0 && -f "${prep}/prep.done" ]] || { echo "refused: the preparation job failed (exit ${st_w}); see ${prep}/slurm.err" >&2; exit 1; }
rd() { cat "${prep}/$1" 2>/dev/null || true; }
st_h="$(rd hash.exit)"; hash_out="$(rd hash.out)"
{ echo "## code hash; stdout:"; echo "${hash_out}"; echo "## its stderr:"; rd hash.err; } >> "${slog}"
if [[ "${st_h}" != 0 ]]; then echo "refused: could not compute the code hash (exit ${st_h}):" >&2; rd hash.err >&2; exit 1; fi
code_hash="$(echo "${hash_out}" | head -1)"
[[ "${code_hash}" =~ ^[0-9a-f]{64}$ ]] || { echo "refused: the first line of the code hash output is not a sha256" >&2; exit 1; }
if [[ "${step}" == units ]]; then
  [[ "$(echo "${hash_out}" | wc -l | tr -d ' ')" == 1 ]] || { echo "refused: the code hash output has more than one line" >&2; exit 1; }
else
  bad_line="$(echo "${hash_out}" | tail -n +2 | grep -Ev '^((runner|method) [0-9a-f]{64}|library ([0-9a-f]{64}|none|[^ ]+)|code_file [^ ]+)$' | head -1 || true)"
  [[ -z "${bad_line}" ]] || { echo "refused: an unexpected line in the code hash output: ${bad_line}" >&2; exit 1; }
fi
# ---- rule 8: both static checks (their output is read from the job) ----
st1="$(rd static.exit)"; st2="$(rd guard.exit)"; expected="$(rd guard.expected)"; out2="$(rd guard.out)"
scanned="$(echo "${out2}" | sed -n 's/.*scanned \([0-9][0-9]*\) R file.*/\1/p' | head -1)"
{ echo "## scripts/kn_static_check.sh:"; rd static.out; echo "exit ${st1}"; echo "## split-guard check R/kn_split_guard_check.R:"; echo "${out2}"; echo "exit ${st2}"; echo "## split-guard check scanned ${scanned:-?} R file(s); ${expected} must be scanned"; } >> "${slog}"
if [[ "${st1}" != 0 || "${st2}" != 0 ]]; then echo "refused: a static check did not exit 0 (kn_static_check ${st1}, kn_split_guard_check ${st2}); see ${slog}" >&2; cat "${slog}" >&2; exit 1; fi
if [[ "${scanned:-0}" -eq 0 || "${scanned:-0}" -lt "${expected:-1}" ]]; then echo "refused: the split-guard check scanned ${scanned:-0} R file(s), fewer than the ${expected} named; see ${slog}" >&2; exit 1; fi
# ---- the list and the pieces ----
[[ "$(rd list.exit)" == 0 ]] || { echo "refused: the task list of the table could not be read:" >&2; rd list.err >&2; exit 1; }
list="$(sed -n 's/^all //p' "${prep}/list.out")"
{ echo "## tasks of the table (through the split guard):"; rd list.out; echo "## array pieces: stderr of R/kn_run2_arrays.R:"; rd pieces.err; } >> "${slog}"
[[ "$(rd pieces.exit)" == 0 ]] || { echo "refused: the list does not fit the table or could not be cut:" >&2; rd pieces.err >&2; exit 1; }
pieces="$(rd pieces.out)"
[[ "${list}" =~ ^[0-9][0-9,-]*$ && -n "${pieces}" ]] || { echo "refused: no list or no array piece" >&2; exit 1; }
n_tasks="$(expand_list "${list}" | sort -u | wc -l | tr -d ' ')"
sum_n=0
while IFS= read -r line; do
  [[ "${line}" =~ ^([0-9]+)$'\t'([0-9][0-9,-]*)$'\t'([0-9]+)$ ]] || { echo "refused: a piece line is not <offset> TAB <list> TAB <count>: ${line}" >&2; exit 1; }
  pl="${BASH_REMATCH[2]}"; pn="${BASH_REMATCH[3]}"
  (( ${#pl} <= 4000 )) || { echo "refused: a piece's --array list is longer than 4,000 characters" >&2; exit 1; }
  [[ "$(expand_list "${pl}" | wc -l | tr -d ' ')" == "${pn}" ]] || { echo "refused: a piece's count does not match its list: ${line}" >&2; exit 1; }
  (( $(expand_list "${pl}" | sort -n | tail -1) <= 99999 )) || { echo "refused: a piece has an index above 99,999: ${line}" >&2; exit 1; }
  sum_n=$(( sum_n + pn ))
done <<< "${pieces}"
(( sum_n == n_tasks )) || { echo "refused: the pieces hold ${sum_n} tasks, not ${n_tasks}" >&2; exit 1; }
cpu_est="$(awk -v n="${n_tasks}" -v s="${spt}" 'BEGIN { printf "%.1f", n * s / 3600 }')"
est_line="- ${stamp} kn2_l2d_s6_fc_${tag}: ${n_tasks} tasks (table $(basename "${table}"), step ${step}), memory ${mem}, wall time limit ${tl}, CPU hours ${cpu_est} (${spt} s per task assumed); ${estimate:-no estimate text given: write one before a real submission}"   # L2D-FC change   # L2D-S6 change
{ echo "## estimate: tasks ${n_tasks} (step ${step}), memory ${mem}, time ${tl}, cpu_hours ${cpu_est} (${spt} s per task assumed)"
  echo "## pieces (offset, --array, tasks):"; echo "${pieces}"; } >> "${slog}"
if [[ ${dry} == 1 ]]; then echo "## dry run: nothing submitted" >> "${slog}"; cat "${slog}"; exit 0; fi
[[ -n "${estimate}" ]] || { echo "refused: --estimate TEXT is required for a real submission (an estimate line is written before every sbatch)" >&2; exit 1; }   # L2D-FC change
echo "${est_line}" >> log/L2D_hpc_estimates.md   # L2D-FC change
name="kn2_l2d_s6_fc_${tag}"   # L2D-FC change: kn2_l2d_s6_fc_<repro|probe|xbprobe|fc|u0|units|xb>   # L2D-S6 change
while IFS=$'\t' read -r offset alist n; do
# L2D-FC change (begin; the sbatch call: stage-4 task script and log folder; KN_SUPERSEDE and KN_L2D_S4_GATE_ONLY exported empty)
# L2D-S6 change (begin; the sbatch call of stage 6: the stage-6 root, the gate-only switch exported empty, the array task script)
  array=$(sbatch --parsable --qos=xxlarge --time="${tl}" --mem="${mem}" --cpus-per-task=1 --exclude="${KN_EXCLUDE}" --array="${alist}" \
    --job-name="${name}" --output="${KN_DIR}/${logd}/slurm/${name}_%A_%a.out" --error="${KN_DIR}/${logd}/slurm/${name}_%A_%a.err" \
    --export=ALL,KN_L2D_FC_STEP="${step}",KN_L2D_S6_OUT="${fc_out}",KN_L2D_LABEL="${label}",KN_L2D_UNITS_TAG="${utag}",KN_TABLE="${table}",KN_ARRAY_OFFSET="${offset}",KN_RUN2_KIND="$([[ ${step} == forecast ]] && echo forecast || echo units)",KN_RUN2_METHOD=karst,KN_RUN2_PLUGINS="${plugins}",KN_MEM_TIER="${mem}",KN_FINAL_MEMORY="${final}",KN_CODE_HASH="${code_hash}",KN_SUPERSEDE=,KN_L2D_S6_GATE_ONLY=,KN_RUN2_LIBS="${lib_path}",KN_BIND_RO="${bind_ro}",KN_EXTRA_ALLOWED="${extra_allowed}" \
    "${KN_DIR}/hpc/l2d_s6_fc_array_task_Ver5.sh")   # L2D-S6 fix1   # L2D-S6 names   # L2D-S6 fix3   # L2D_6.13fix
# L2D-S6 change (end)
# L2D-FC change (end)
  now_s="$(date --iso-8601=seconds)"
  printf '%s\t%s\tarray\t%s\t%s\t%s\t%s\t%s\tmem %s\ttime %s\tcpu_hours %s\tcode_hash %s\ttable_sha256 %s\tlabel %s\n' "${array}" "${now_s}" "${table}" "${step}" "${offset}" "${alist}" "${n}" "${mem}" "${tl}" "${cpu_est}" "${code_hash}" "${table_sha}" "${label}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC change
  if ! monitor=$(sbatch --parsable --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE "${add_hours}" "${array}" 3) || [[ -z "${monitor}" ]]; then
    printf 'NONE\t%s\tmonitor FAILED\t%s\tof %s\n' "${now_s}" "${table}" "${array}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC change
    echo "!!!! WARNING: the add-hours monitor of array ${array} was NOT submitted. Submit it by hand:" >&2
    echo "  sbatch --qos=small --time=3-00:00:00 --export=ALL,THRESHOLD_HOURS=3,DRY_RUN=FALSE,AUTO_CONFIRM=TRUE ${add_hours} ${array} 3" >&2
    exit 3
  fi
  printf '%s\t%s\tmonitor\t%s\tof %s\ttime 3-00:00:00\n' "${monitor}" "${now_s}" "${table}" "${array}" | tee -a "${logd}/fc_jobs.tsv" >> "${slog}"   # L2D-FC change
done <<< "${pieces}"
cat "${slog}"
