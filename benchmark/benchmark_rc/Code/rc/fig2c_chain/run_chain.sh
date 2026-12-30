#!/usr/bin/env bash
# Driver of the Fig. 2c two-time-point chain of benchmark_rc (README.md in this
# folder). Run on the RED login node; every step is a Slurm job through
# Code/rc/hpc/submit_rc.sh (arrays) or submit_rc_args.sh (single jobs), which
# run the script in the image (rc_job.sh -> rc_container_rscript), add the
# add-hours monitor and record the job in RC_RESULTS/logs/jobs.tsv.
#
#   bash Code/rc/fig2c_chain/run_chain.sh STEP|GROUP [STEP|GROUP ...]
#   bash Code/rc/fig2c_chain/run_chain.sh status    which steps are complete
#   bash Code/rc/fig2c_chain/run_chain.sh check     static check (Code/common/check_rng.R) in the image
#
# Steps, in order (prerequisites in brackets):
#   audit [A1 tables]  support [audit]  alfak_windows_score [audit support]
#   alfak_windows_plot [alfak_windows_score]  link_c7 [alfak_windows_score]
#   nfp_forecast [alfak_windows_score]  nfp_abm ARRAY [nfp_forecast]  nfp_collect [nfp_abm]
#   nfp_score [nfp_collect]  nfp_plot [nfp_score]
#   sfp_build []  sfp_prepare ARRAY [alfak_windows_score, A4]  sfp_simulate ARRAY [sfp_prepare sfp_build]
#   sfp_verify [sfp_prepare]  sfp_score [sfp_simulate sfp_verify nfp_score]  sfp_plot [sfp_score]
# Groups: select     = audit support alfak_windows_score alfak_windows_plot link_c7
#         downstream = nfp_forecast nfp_abm nfp_collect nfp_score nfp_plot
#                      sfp_build sfp_prepare sfp_simulate sfp_verify sfp_score sfp_plot
#         all        = select + downstream (only once select is complete)
#
# Steps given together are submitted in order with afterok dependencies; a
# prerequisite not given must be complete already (status/<step>.done.tsv, or
# for an array every output of its task table). Array sizes come from the
# task tables that alfak_windows_score writes (window, window x policy x seed,
# window x seed), so `downstream` can be submitted only after `select` has
# finished. A1 (tables of round 6ae2a24) must be complete before `audit`, A4
# (align_karst) before `sfp_prepare`, unless DEPEND names their job ids
# (colon separated; added to every step submitted). Resources: CPUS_<step>,
# MEM_<step>, TIME_<step> override the defaults below (TIME at most 12:00:00,
# qos xxlarge; the monitor adds hours).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
CHAIN=fig2c_chain
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/rc_env.sh"
CODE="${RC_CODE}/${CHAIN}"
ROOT="${RC_RESULTS}/part1_paper/round_6ae2a24/analysis/fig2c_two_timepoints"
ROUND="${RC_UPSTREAM}/part1_paper/round_6ae2a24"
STATUS="${ROOT}/status"
TASKS="${ROOT}/alfak_windows/tasks"
REG="${RC_HOME}/Results/00_provenance/jobs.tsv"

ORDER=(audit support alfak_windows_score alfak_windows_plot link_c7 nfp_forecast nfp_abm nfp_collect nfp_score nfp_plot
       sfp_build sfp_prepare sfp_simulate sfp_verify sfp_score sfp_plot)
SELECT=(audit support alfak_windows_score alfak_windows_plot link_c7)
DOWNSTREAM=(nfp_forecast nfp_abm nfp_collect nfp_score nfp_plot sfp_build sfp_prepare sfp_simulate sfp_verify sfp_score sfp_plot)
declare -A SCRIPT=(
  [audit]=audit/build_audit.R [support]=alfak_windows/read_support.R
  [alfak_windows_score]=alfak_windows/score.R [alfak_windows_plot]=alfak_windows/plot.R [link_c7]=link_c7/link_c7.R
  [nfp_forecast]=native_full_population/forecast.R [nfp_abm]=native_full_population/abm_one.R
  [nfp_collect]=native_full_population/collect_abm.R [nfp_score]=native_full_population/score.R
  [nfp_plot]=native_full_population/plot.R
  [sfp_build]=shared_full_parent/build.R [sfp_prepare]=shared_full_parent/prepare.R
  [sfp_simulate]=shared_full_parent/simulate.R [sfp_verify]=shared_full_parent/verify_stock.R
  [sfp_score]=shared_full_parent/score.R [sfp_plot]=shared_full_parent/plot.R)
declare -A DEPS=(
  [audit]="" [support]="audit" [alfak_windows_score]="audit support" [alfak_windows_plot]="alfak_windows_score"
  [link_c7]="alfak_windows_score"
  [nfp_forecast]="alfak_windows_score" [nfp_abm]="nfp_forecast" [nfp_collect]="nfp_abm" [nfp_score]="nfp_collect"
  [nfp_plot]="nfp_score"
  [sfp_build]="" [sfp_prepare]="alfak_windows_score" [sfp_simulate]="sfp_prepare sfp_build"
  [sfp_verify]="sfp_prepare" [sfp_score]="sfp_simulate sfp_verify nfp_score" [sfp_plot]="sfp_score")
# CPUS MEM TIME per step (no timing pilot yet; the old chain recorded none)
declare -A RES=(
  [audit]="1 32G 04:00:00" [support]="1 8G 01:00:00" [alfak_windows_score]="1 32G 02:00:00"
  [alfak_windows_plot]="1 4G 00:30:00" [link_c7]="1 4G 00:30:00"
  [nfp_forecast]="1 32G 08:00:00" [nfp_abm]="1 16G 12:00:00" [nfp_collect]="1 16G 01:00:00"
  [nfp_score]="1 16G 02:00:00" [nfp_plot]="1 4G 00:30:00"
  [sfp_build]="1 4G 01:00:00" [sfp_prepare]="1 32G 08:00:00" [sfp_simulate]="1 32G 12:00:00"
  [sfp_verify]="1 32G 12:00:00" [sfp_score]="1 32G 04:00:00" [sfp_plot]="1 4G 00:30:00")
declare -A TABLE=([nfp_abm]="${TASKS}/nfp_abm.tsv" [sfp_prepare]="${TASKS}/sfp_windows.tsv"
                  [sfp_simulate]="${TASKS}/sfp_sim.tsv")
declare -A OUT=([nfp_abm]="${ROOT}/native_full_population/abm_reps" [sfp_prepare]="${ROOT}/shared_full_parent/maps"
                [sfp_simulate]="${ROOT}/shared_full_parent/reps")
declare -A JOB=()

die() { echo "run_chain: $*" >&2; exit 2; }
rows() { echo $(( $(wc -l < "$1") - 1 )); }
count() { find "$1" -maxdepth 1 -type f -name "$2" 2>/dev/null | wc -l; }
step_complete() {
  case "$1" in
    nfp_abm|sfp_simulate)
      [[ -s "${TABLE[$1]}" ]] && (( $(count "${OUT[$1]}" 'rep_*.rds') == $(rows "${TABLE[$1]}") )) ;;
    sfp_prepare)
      [[ -s "${TABLE[$1]}" ]] && (( $(count "${OUT[$1]}" 'map_*.rds') == $(rows "${TABLE[$1]}") )) &&
        (( $(count "${ROOT}/shared_full_parent/window_audits" 'window_*.rds') == $(rows "${TABLE[$1]}") )) ;;
    *) [[ -f "${STATUS}/$1.done.tsv" ]] ;;
  esac
}

# The image runs a script from a mirror of Code/rc under RC_RESULTS/work/Code
# (rc_container_rscript), built once. Add this folder's files to a mirror
# built before the folder existed (links only added, never removed).
farm_sync() {
  local farm="${RC_RESULTS}/work/Code" d f t
  mkdir -p "${RC_RESULTS}/work"
  ( flock 9
    [[ -e "${farm}/.built" ]] || exit 0
    while IFS= read -r d; do mkdir -p "${farm}/${CHAIN}${d#"${CODE}"}"; done < <(find "${CODE}" -type d)
    while IFS= read -r f; do
      t="${farm}/${CHAIN}${f#"${CODE}"}"
      [[ -e "${t}" || -L "${t}" ]] || ln -s "${f}" "${t}"
    done < <(find "${CODE}" -type f)
  ) 9> "${RC_RESULTS}/work/.lock"
}

record() {  # JOB MONITOR STEP TASK_FILE CPUS MEM TIME
  [[ -f "${REG}" ]] || printf 'job\tmonitor\tname\tscript\ttask_file\talfak\tcpus\tmem\ttime\tsubmitted\n' > "${REG}"
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "$2" "f2c_$3" "${CHAIN}/${SCRIPT[$3]}" "$4" dev "$5" "$6" "$7" \
    "$(date --iso-8601=seconds)" >> "${REG}"
}

submit() {  # STEP
  local s=$1 p dep="" res cpus mem time v line job mon
  for p in ${DEPS[$s]}; do [[ -z "${JOB[$p]:-}" ]] || dep="${dep:+${dep}:}${JOB[$p]}"; done
  [[ -z "${DEPEND:-}" ]] || dep="${dep:+${dep}:}${DEPEND}"
  read -r cpus mem time <<< "${RES[$s]}"
  v="CPUS_${s}"; cpus="${!v:-${cpus}}"
  v="MEM_${s}"; mem="${!v:-${mem}}"
  v="TIME_${s}"; time="${!v:-${time}}"
  if [[ -n "${TABLE[$s]:-}" ]]; then
    line=$(DEPEND="${dep}" CPUS="${cpus}" MEM="${mem}" TIME="${time}" \
      bash "${RC_CODE}/hpc/submit_rc.sh" "f2c_${s}" "${CHAIN}/${SCRIPT[$s]}" "${TABLE[$s]}" "${OUT[$s]}" | tail -n 1)
  else
    line=$(DEPEND="${dep}" CPUS="${cpus}" MEM="${mem}" TIME="${time}" \
      bash "${RC_CODE}/hpc/submit_rc_args.sh" "f2c_${s}" "${CHAIN}/${SCRIPT[$s]}" "-" | tail -n 1)
  fi
  read -r _ job _ mon <<< "${line}"
  [[ "${job}" =~ ^[0-9]+$ ]] || die "submission of ${s} failed: ${line}"
  JOB[$s]=${job}
  record "${job}" "${mon}" "${s}" "${TABLE[$s]:-}" "${cpus}" "${mem}" "${time}"
  echo "${s}: job ${job} (monitor ${mon})${dep:+, after ${dep}}"
}

[[ $# -gt 0 ]] || die "give steps or groups (see the header of this file)"
case "$1" in
  status)
    for s in "${ORDER[@]}"; do
      if step_complete "${s}"; then echo "${s}: complete"; else echo "${s}: not complete"; fi
    done
    exit 0 ;;
  check)
    KARST_LIB="${KARST_LIB:-${RC_CODE}/env/lib/karst_50e5889}" CONTAINER_PWD="${RC_HOME}/Results/00_provenance" \
      RC_TASK_KEY="check_rng|fig2c_chain" rc_container_rscript "${RC_HOME}/Code/common/check_rng.R" "${RC_HOME}"
    exit $? ;;
esac

[[ -z "${RC_TASK_KEY:-}" ]] || die "RC_TASK_KEY is set in this shell; unset it (every array task would get one seed)"
declare -A WANT=()
for a in "$@"; do
  case "${a}" in
    select) for s in "${SELECT[@]}"; do WANT[$s]=1; done ;;
    downstream) for s in "${DOWNSTREAM[@]}"; do WANT[$s]=1; done ;;
    all) for s in "${ORDER[@]}"; do WANT[$s]=1; done ;;
    *) [[ -n "${SCRIPT[$a]:-}" ]] || die "unknown step ${a}"; WANT[$a]=1 ;;
  esac
done
STEPS=()
for s in "${ORDER[@]}"; do [[ -z "${WANT[$s]:-}" ]] || STEPS+=("${s}"); done

# Check everything before submitting anything.
for s in "${STEPS[@]}"; do
  [[ -f "${CODE}/${SCRIPT[$s]}" ]] || die "missing script ${CODE}/${SCRIPT[$s]}"
  for p in ${DEPS[$s]}; do
    [[ -n "${WANT[$p]:-}" ]] || step_complete "${p}" || die "${s} needs ${p}: neither given here nor complete"
  done
  if [[ -n "${TABLE[$s]:-}" ]]; then
    [[ -f "${STATUS}/alfak_windows_score.done.tsv" && -s "${TABLE[$s]}" ]] ||
      die "${s} is sized from ${TABLE[$s]}, written by alfak_windows_score: submit 'select', wait for it, then '${s}'"
    (( $(rows "${TABLE[$s]}") > 0 )) || die "${TABLE[$s]} has no task"
  fi
  if [[ -z "${DEPEND:-}" ]]; then
    case "${s}" in
      audit) for f in salehi_scores.Rds salehi_inputs.Rds ksets.Rds salehi_reference.Rds; do
               [[ -f "${ROUND}/tables/${f}" ]] || die "A1 is not complete: ${ROUND}/tables/${f} (or set DEPEND)"
             done ;;
      sfp_prepare) [[ -d "${ROUND}/align_karst/fits/salehi" ]] ||
                     die "A4 (align_karst) is not complete: ${ROUND}/align_karst/fits/salehi (or set DEPEND)" ;;
    esac
  fi
done
farm_sync
mkdir -p "${ROOT}"
for s in "${STEPS[@]}"; do submit "${s}"; done
