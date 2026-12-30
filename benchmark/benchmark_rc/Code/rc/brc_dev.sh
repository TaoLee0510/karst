#!/usr/bin/env bash
# benchmark_rc driver for rc part 4 (C1-C7, C8a): the missegregation-rate
# studies, full reruns (every task, not the freeze verification's samples)
# in RC_RESULTS with RC_UPSTREAM = RC_RESULTS (each study reads this run's own
# upstream results). Built from the freeze's batch-2 scripts
# (Code/rc/freeze/verify/batch2_run.sh, batch2_run_dev.sh, batch2_rerun.sh),
# with these changes (DECISIONS.md, 2026-12-03):
#   - every KARST library is 50e5889 (no karst_6ae2a24, karst_cd342db, karst_v4);
#   - C8a without v4-v6 (Tao); the phase-0 replays that n1 needs are made here
#     (dev/phase0/process_noise.R, replay kind);
#   - C5's x128/x256 fits (beta_salehi.R 128:256, decomp/tasks/fit_ext.tsv) are a step;
#   - the analyses' arguments in the order the scripts read them (OUT_DIR first,
#     the result folder last), not RUN.md's;
#   - C8a's v7 simulations come before C3, whose v7 fits read them;
#   - C4/C6/C7 read the fig2c chain (Code/rc/fig2c_chain), A2's rate grid and C3's
#     varyMisseg fits, so they come last.
# Each step is started by hand once the steps it reads have ended without
# failures (the scripts stop on a missing upstream fit). Steps and what they need:
#   c1_cells [DEP]                    A1 Salehi tables             salehi_cells.tsv only (review datasets)
#   c1_setup                          A1 fits                      C1 fig2d_truth
#   c1_fit SIMS                       c1_setup                     SIMS: pilot | rest
#   c1_rows STEP SIMS                 c1_fit (step 2) / A1 (step 1)
#   c1_analyse STEP                   c1_rows of every SIMS
#   c2_setup                          A1 fits                      C2 fig2d_misseg
#   c2_fit ARM SIMS                   c2_setup                     ARM: beta_fixed | beta_true
#   c2_rows ARM SIMS                  c2_fit
#   c2_analyse ARM                    c2_rows; A1 analysis (fig2d_noise.tsv)
#   dev_fits                          -                            C5/C8a fits and simulations
#   dev_retry SCRIPT TASKS MEM ROWS   -                            rerun rows of one dev array
#   dev_n1                            dev_fits (phase-0 replays)
#   dev_v3_sims                       dev_fits (v3 truth stage)    v3: landscape 1 truth, datasets, C2 grid
#   dev_v3_task DEP                   dev_v3_sims                  v3 analyses (dev_down's v3_task ran on no data)
#   dev_down                          dev_fits (x128/x256 included)
#   dev_eval                          dev_down, dev_n1             evaluations, one after the other
#   gate_step0                        -                            C3 dispersion gate
#   gate_inputs_check                 dev_fits (v7 sims)           step 0's stored subsets = this run's data
#   gate_tasks                        gate_step0, c2_setup, dev_fits (v7 sims)
#   gate_fits KIND [M]                gate_tasks                   KIND: v7 | pick | vm (M 2|4|8|16)
#   gate_analyse                      gate_fits, c2_setup
#   patch_fits                        c1, c2, gate vm, A2 rate grid, fig2c chain
#   patch_analyse                     patch_fits
# Run on the RED login node from benchmark_rc.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
export RC_RESULTS="${B}/Results/rc"
source "${B}/Code/rc/rc_env.sh"
export RC_UPSTREAM="${RC_RESULTS}"
unset KARST_LOCK KARST_LIB DEV_LIB   # the defaults are the one build, 50e5889
P4="${RC_RESULTS}/part4_rate_choice"
K="${RC_CODE}/env/lib/karst_50e5889"
SUB="${RC_CODE}/hpc/submit_rc.sh"; SUBA="${RC_CODE}/hpc/submit_rc_args.sh"
F2T="${RC_CODE}/paper/hpc/submit_fig2d_truth.sh"; F2M="${RC_CODE}/paper/hpc/submit_fig2d_misseg.sh"
GATE="${RC_CODE}/dev_repo/validation/sparse_joint/dispersion_gate"
D="${RC_CODE}/dev_repo/dev/realdata"
export DEV_RESULTS="${P4}/dev_results"
nrows() { echo $(( $(wc -l < "$1") - 1 )); }
dev() {   # [DEPEND=ids] dev SCRIPT TASK_FILE [MEM] : one dev array (every row), DEV_LIB = karst_50e5889
  JOB_NAME="brc_$(basename "$1" .R)" DEV_LIB=karst_50e5889 DEPEND="${DEPEND:-}" \
    bash "${RC_CODE}/dev_repo/dev/hpc/submit.sh" "$1" "$2" "${3:-16G}" 12:00:00 | tail -1; }
ev() {    # ev SCRIPT [DEPEND] : one evaluation job
  JOB_NAME="brc_$(basename "$1" .R)" DEV_LIB=karst_50e5889 DEPEND="${2:-}" \
    bash "${RC_CODE}/dev_repo/dev/hpc/submit_args.sh" "$1" 32G 08:00:00 | tail -1; }
analyse_job() {  # analyse_job NAME F2T_ROOT ARG [EXPORTS...] : fig2d_truth_analyse.R, as the freeze ran it
  local name=$1 root=$2 arg=$3; shift 3
  (cd "${RC_CODE}/paper" && env "$@" F2T_ROOT="${root}" F2T_BOOT=1000 F2T_CORES=4 CPUS=4 \
    SCRIPT_ARGS="scripts/fig2d_truth_analyse.R ${arg}" bash hpc/submit.sh script 1 32G 06:00:00 | awk '/Submitted/ {print $4}' | tail -1)
}

case "${1:?}" in
  ## C1 fig2d_truth --------------------------------------------------------------------
  c1_cells) DEPEND="${2:-}" bash "${F2T}" cells ;;   # salehi_cells.tsv alone, after DEP (A1's early Salehi tables)
  c1_setup) bash "${F2T}" setup ;;
  c1_fit) bash "${F2T}" fit "${2:?pilot|rest}" ;;
  c1_rows) bash "${F2T}" rows "${2:?step 1|2}" "${3:?pilot|rest}" "$(nrows "${P4}/fig2d_truth/tasks/sims_${3}.tsv")" ;;
  c1_analyse) j=$(analyse_job c1 "${P4}/fig2d_truth" "${2:?step 1|2}"); echo "c1_analyse_$2 ${j} monitor $(rc_monitor "${j}")" ;;

  ## C2 fig2d_misseg --------------------------------------------------------------------
  c2_setup) bash "${F2M}" setup ;;
  c2_fit) bash "${F2M}" fit "${2:?beta_fixed|beta_true}" "${3:?pilot|rest}" ;;
  c2_rows) bash "${F2M}" rows "${2:?arm}" "${3:?pilot|rest}" "$(nrows "${P4}/fig2d_misseg/tasks/sims_${2}_${3}.tsv")" ;;
  c2_analyse)
    j=$(analyse_job c2 "${P4}/fig2d_misseg" "${2:?beta_fixed|beta_true}" F2T_SOURCE=misseg \
      F2T_SALEHI_TSV="${RC_RESULTS}/part1_paper/round_6ae2a24/analysis/fig2d_noise/fig2d_noise.tsv")
    echo "c2_analyse_$2 ${j} monitor $(rc_monitor "${j}")" ;;

  ## C5: seed records of beta_salehi.R's alfak-format outputs ---------------------------
  c5_regen_alfak)   # [DEP] [IDS]: karst 1.1.4-rc2 (db9893c): the random state at beta_salehi.R's as_alfak() made
                    # again, outputs compared, karst_rng.Rds added (dev/realdata/beta/regen_alfak_salehi.R;
                    # DECISIONS.md 2026-12-04 12:52). IDS (task ids of beta_salehi.tsv, e.g. 13-33,37): only
                    # those, and not the 128:256 extension
    farm="${RC_RESULTS}/work/Code/dev_repo/dev/realdata/beta"
    [[ ! -d "${farm}" || -e "${farm}/regen_alfak_salehi.R" ]] \
      || ln -s "${RC_CODE}/dev_repo/dev/realdata/beta/regen_alfak_salehi.R" "${farm}/"
    JOB_NAME=brc_regen_alfak_salehi DEV_LIB=karst_db9893c DEPEND="${2:-}" bash "${RC_CODE}/dev_repo/dev/hpc/submit.sh" \
      dev/realdata/beta/regen_alfak_salehi.R "${D}/beta/tasks/beta_salehi.tsv" 16G 08:00:00 "${3:-}" | tail -1
    [[ -z "${3:-}" ]] || exit 0
    JOB_NAME=brc_regen_alfak_salehi_ext SCRIPT_EXTRA=128:256 DEV_LIB=karst_db9893c DEPEND="${2:-}" \
      bash "${RC_CODE}/dev_repo/dev/hpc/submit.sh" dev/realdata/beta/regen_alfak_salehi.R \
      "${D}/beta/decomp/tasks/fit_ext.tsv" 16G 08:00:00 | tail -1 ;;

  ## C5 real-data beta and C8a noise: fits and simulations -----------------------------
  dev_fits)
    (source "${RC_CODE}/dev_repo/dev/hpc/env.sh"; dev_link_inputs)
    dev dev/realdata/beta/beta_sim_fit.R "${D}/beta/tasks/beta_sim.tsv"
    dev dev/realdata/beta/beta_salehi.R "${D}/beta/tasks/beta_salehi.tsv"
    SCRIPT_EXTRA=128:256 dev dev/realdata/beta/beta_salehi.R "${D}/beta/decomp/tasks/fit_ext.tsv"
    dev dev/realdata/beta/beta_numbat.R "${D}/beta/tasks/beta_numbat.tsv"
    dev dev/phase0/process_noise.R "${RC_CODE}/dev_repo/dev/phase0/tasks/replay.tsv" 8G
    dev dev/realdata/noise/v2_task.R "${D}/noise/tasks/v2_sim.tsv"
    dev dev/realdata/noise/v3/sim_eset.R "${D}/noise/v3/tasks/truth.tsv"
    dev dev/realdata/noise/v7/sim_eset.R "${D}/noise/v7/tasks/sims_e.tsv"
    dev dev/realdata/noise/v7/sim_c2.R "${D}/noise/v7/tasks/sims_c2.tsv" ;;
  dev_retry)   # SCRIPT TASK_FILE MEM ARRAY: rerun the listed rows of one dev array (same task keys)
    JOB_NAME="brc_$(basename "${2:?script}" .R)_retry" DEV_LIB=karst_50e5889 \
      bash "${RC_CODE}/dev_repo/dev/hpc/submit.sh" "$2" "${3:?task file}" "${4:?memory}" 12:00:00 "${5:?array rows}" | tail -1 ;;
  dev_n1) dev dev/realdata/noise/n1_measure.R "${D}/noise/tasks/n1.tsv" ;;
  dev_v3_sims)   # C8a v3's simulations after dev_fits' truth stage (truth.tsv: landscapes 2-12): landscape 1's
    # truth (pilot_truth.tsv, as the original run made it), then every dataset (datasets.tsv, landscapes 1-12)
    # after it, and the C2 grid (c2.tsv, all 72 rows; pilot_c2.tsv's row is one of them). The rc freeze copied
    # these simulations from the frozen results; dev_fits ran only their truth stage (DECISIONS.md 2026-12-03 22:18)
    jt=$(dev dev/realdata/noise/v3/sim_eset.R "${D}/noise/v3/tasks/pilot_truth.tsv"); echo "v3 truth L01: ${jt}"
    jd=$(DEPEND=$(awk '{print $2}' <<< "${jt}") dev dev/realdata/noise/v3/sim_eset.R "${D}/noise/v3/tasks/datasets.tsv")
    echo "v3 datasets: ${jd}"
    jc=$(dev dev/realdata/noise/v3/sim_c2.R "${D}/noise/v3/tasks/c2.tsv"); echo "v3 c2: ${jc}" ;;
  dev_v3_task)   # DEPEND : v3_task.R (analysis.tsv) after dev_v3_sims' datasets and c2 arrays
    DEPEND="${2:?depend}" dev dev/realdata/noise/v3/v3_task.R "${D}/noise/v3/tasks/analysis.tsv" ;;
  dev_down)
    dev dev/realdata/beta/beta_horizon.R "${D}/beta/tasks/beta_horizon.tsv"
    dev dev/realdata/beta/decomp/decomp_horizon.R "${D}/beta/decomp/tasks/decomp.tsv"
    dev dev/realdata/beta/disp/disp_forecast.R "${D}/beta/disp/tasks/disp.tsv"
    dev dev/realdata/noise/v3/v3_task.R "${D}/noise/v3/tasks/analysis.tsv"
    dev dev/realdata/noise/v7/stats_task.R "${D}/noise/v7/tasks/stats.tsv" ;;
  dev_eval)   # [DEPEND] one after the other (afterok): disp_eval reads decomp_eval's evaluation, beta_summary beta_eval's;
              # the first waits for DEPEND (the dev_down and dev_n1 arrays, colon separated)
    j="${2:-}"
    # EVALS (space separated, relative to dev/realdata) runs a subset in the same order
    for e in ${EVALS:-beta/beta_eval.R beta/beta_summary.R beta/decomp/decomp_eval.R beta/disp/disp_eval.R noise/n23_eval.R \
             noise/v2_eval.R noise/v3/v3_eval.R noise/v7/calib_eval.R}; do
      out=$(ev "dev/realdata/${e}" "${j}"); echo "${out}"; j=$(awk '{print $2}' <<< "${out}")
    done ;;

  ## C3 dispersion gate ------------------------------------------------------------------
  gate_step0)
    S0="${RC_DATA}/dispersion_gate_step0"
    CPUS=4 bash "${SUBA}" gate_step0 dev_repo/validation/sparse_joint/dispersion_gate/step0_dispersion.R \
      "--paper-main=${RC_DATA}/paper/raw/ABM --paper-vm=${RC_DATA}/paper/raw/ABM_varyMisseg --v7-e=${S0}/v7_e --v7-c2=${S0}/v7_c2 --own=${S0}/own --out=${P4}/dispersion_gate/results/step0 --cores=4" ;;
  gate_inputs_check)   # step 0 reads stored subsets (Data/rc/dispersion_gate_step0): they must equal
                       # the v7 simulations C8a regenerates and the own benchmark's datasets
    S0="${RC_DATA}/dispersion_gate_step0"; V7="${DEV_RESULTS}/realdata/noise/v7/sims"
    OLD="/share/lab_crd/taoli/Project/karst_dev/results:/share/lab_crd/taoli/Project/alfak2_results_backup_2026-11-17/validation/sparse_joint"
    for x in "v7_e ${V7}/e/datasets" "v7_c2 ${V7}/c2/datasets" "own ${RC_DATA}/own_benchmark/datasets"; do
      read -r sub full <<< "${x}"
      MEM=16G TIME=04:00:00 bash "${SUBA}" "gate_inputs_${sub}" rc/compare_subset.R \
        "${S0}/${sub} ${full} ${RC_RESULTS}/../00_provenance/compare_step0_${sub}.tsv ${DEV_RESULTS} ${OLD}"
    done ;;
  gate_tasks)
    export GATE_RESULTS="${P4}/dispersion_gate/results"
    out=$(bash "${SUBA}" gate_mk_v7 dev_repo/validation/sparse_joint/dispersion_gate/task_generators/mk_v7_tasks.R "-"); echo "${out}"
    DEPEND=$(awk '{print $2}' <<< "${out}") bash "${SUBA}" gate_mk_pick dev_repo/validation/sparse_joint/dispersion_gate/task_generators/mk_pick_tasks.R "-"
    bash "${SUBA}" gate_mk_vm dev_repo/validation/sparse_joint/dispersion_gate/task_generators/mk_vm_tasks.R "${P4}/fig2d_misseg/tasks" ;;
  gate_fits)
    T="${P4}/dispersion_gate/results/step1/tasks"
    case "${2:?v7|pick|vm}" in
      v7) GATE_TASKS="${T}" bash "${GATE}/submit_gate.sh" v7 "1-$(nrows "${T}/fits_v7.tsv")" ;;
      pick) GATE_TASKS="${T}" bash "${GATE}/submit_gate.sh" pick "1-$(nrows "${T}/pick_v7.tsv")" ;;
      vm) m=${3:?2|4|8|16}; GATE_TASKS="${T}" bash "${GATE}/submit_gate.sh" vm "${m}" "1-$(nrows "$(printf '%s/fits_vm_x%02d.tsv' "${T}" "${m}")")" ;;
    esac ;;
  gate_analyse)
    G="${P4}/dispersion_gate/results"
    CPUS=4 bash "${SUBA}" gate_analyse dev_repo/validation/sparse_joint/dispersion_gate/step1_analyse.R \
      "--v7=${G}/step1/v7 --pick=${G}/step1/pick --vm=${G}/step1/vm --vm-x1=${G}/step1/vm_x1 --vm-raw=${RC_DATA}/paper/raw/ABM_varyMisseg --cells=${P4}/fig2d_misseg/salehi_cells.tsv --gate-results=${G} --out=${G}/step1/analysis" ;;

  ## C4 forecast_rate, C6 outside_domain, C7 marginal_pl ----------------------------------
  patch_fits)
    T4="${RC_CODE}/patch/forecast_rate/tasks"; T6="${RC_CODE}/patch/outside_domain/tasks"; T7="${RC_CODE}/patch/marginal_pl/tasks"
    KARST_LIB="${K}" bash "${SUB}" fr_sim patch/forecast_rate/scripts/sim_task.R "${T4}/sims.tsv" "${P4}/forecast_rate/out"
    KARST_LIB="${K}" bash "${SUB}" fr_alfak patch/forecast_rate/scripts/alfak_task.R "${T4}/sims.tsv" "${P4}/forecast_rate/out"
    # C4's Salehi windows are the ones the Fig. 2c chain selected (its task table, not the
    # rc freeze's 35 windows, kept in patch/forecast_rate/tasks/as_run/)
    FRS="${RC_RESULTS}/part1_paper/round_6ae2a24/analysis/fig2c_two_timepoints/shared_full_parent/fr_salehi_tasks.tsv"
    [[ -s "${FRS}" ]] || { echo "missing ${FRS}: run the Fig. 2c chain (Code/rc/fig2c_chain) first" >&2; exit 2; }
    KARST_LIB="${K}" bash "${SUB}" fr_salehi patch/forecast_rate/scripts/salehi_task.R "${FRS}" "${P4}/forecast_rate/out"
    KARST_LIB="${K}" bash "${SUB}" od_sim patch/outside_domain/scripts/sim_task.R "${T6}/sim_tasks.tsv" "${P4}/outside_domain/out"
    KARST_LIB="${K}" CPUS=3 bash "${SUBA}" od_step0 patch/outside_domain/scripts/step0_engine_check.R "3"
    KARST_LIB="${K}" bash "${SUB}" mp_own patch/marginal_pl/scripts/own_task.R "${T7}/own_dev.tsv" "${P4}/marginal_pl/out"
    KARST_LIB="${K}" CPUS=4 TIME=12:00:00 bash "${SUBA}" mp_paper patch/marginal_pl/scripts/paper_task.R "${T7}/sim_tasks.tsv ${P4}/marginal_pl/out"
    KARST_LIB="${K}" bash "${SUBA}" mp_salehi patch/marginal_pl/scripts/salehi_pl.R "-" ;;
  patch_analyse)
    KARST_LIB="${K}" CPUS=4 bash "${SUBA}" fr_analyse patch/forecast_rate/scripts/analyse.R \
      "${P4}/forecast_rate/out ${P4}/forecast_rate/results/final"
    KARST_LIB="${K}" CPUS=4 bash "${SUBA}" od_step1 patch/outside_domain/scripts/step1_analyse.R \
      "${P4}/outside_domain/out ${RC_CODE}/patch/outside_domain/tasks/sim_tasks.tsv ${P4}/outside_domain/results/step1"
    KARST_LIB="${K}" CPUS=4 bash "${SUBA}" mp_step01 patch/marginal_pl/scripts/step01_analyse.R \
      "${P4}/marginal_pl/out ${RC_CODE}/patch/marginal_pl/tasks/sim_tasks.tsv ${P4}/marginal_pl/results/step01" ;;
  *) echo "unknown step $1" >&2; exit 2 ;;
esac
