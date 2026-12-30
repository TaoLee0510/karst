#!/usr/bin/env bash
# benchmark_rc driver for rc part 2, B1 (the own benchmark's held-out round),
# following Code/rc/RUN.md with these changes: every KARST library is
# 50e5889; ALFA-K is fitted here on held-out L01-L15 too (the rc tables left
# them out because the old round copied alfak2-era fits:
# Code/rc/own/tasks/*_L01_L15.tsv); every fit's seeds come from its identity
# (stt_run_method); every array gets the add-hours monitor and a replay gate.
#
#   bash Code/rc/brc_own.sh gate_pre            rows 1-2 of karst_main and alfak_main, twice, into replay roots
#   bash Code/rc/brc_own.sh gate_pre_compare
#   bash Code/rc/brc_own.sh fits                every main and far table (memory as RUN.md)
#   bash Code/rc/brc_own.sh retry TABLE MODE MEM IDS   rerun rows of a table (MODE dev | far)
#   bash Code/rc/brc_own.sh gate_post TABLE MODE MEM [N]  replay random rows (at least 2%) into a fresh root
#   bash Code/rc/brc_own.sh gate_post_compare NAME      every replayed fit file against production (POST=post_l01_l12
#                                               for the next step's roots)
#   bash Code/rc/brc_own.sh gate_post_l01_l12 TABLE MODE MEM  replay >= 2% (>= 1) of the refitted L01-L12 rows
#   bash Code/rc/brc_own.sh zero                the null predictor (run.R --stage=fit --methods=zero)
#   bash Code/rc/brc_own.sh grid_fits           B2: the rate grid's fits (x2-x64, KARST and ALFA-K minobs 10)
#   bash Code/rc/brc_own.sh score DEPEND        run.R --stage=score and the far sweep's scores, after DEPEND (the
#                                               fit arrays and the zero job); strict: every fit of the tables and
#                                               the null predictor on every scoreboard dataset must exist
#   bash Code/rc/brc_own.sh rng_tables          seed tables of the ALFA-K fits (B1, B2, review WP5 L2)
#   bash Code/rc/brc_own.sh grid_score DEPEND   B2: own_score, own_direction, own_grid_summary, own_grid_diag (afterok chain)
#   bash Code/rc/brc_own.sh regen               regenerate the 500 held-out landscapes' truth, datasets and nodes
#                                               (add_landscapes.R, one landscape per task) into part2_own/regen
#   bash Code/rc/brc_own.sh regen_compare       the stored inputs (Data/rc/own_benchmark datasets, nodes) against
#                                               the regenerated ones (plan M1); a difference stops (PLAN section 8)
# Run on the RED login node from benchmark_rc.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
export RC_RESULTS="${B}/Results/rc"
cd "${B}/Code/rc/paper"
source hpc/env.sh
load_hpc_environment
T="${RC_CODE}/own/tasks"
ROUND="${RC_RESULTS}/part2_own/round_6ae2a24"
export STT_DATA_DIR="${RC_DATA}/own_benchmark"
export STT_OUTPUT_DIR="${STT_OUTPUT_DIR:-${ROUND}}" BENCH_RESULTS="${BENCH_RESULTS:-${ROUND}}"
REG="${B}/Results/00_provenance/jobs.tsv"
REPLAY="${B}/Results/00_provenance/replay/rc_own"
record() {  # JOB NAME TASK_FILE MEM TIME [SCRIPT]
  local m; m=$(rc_monitor "$1")
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "${m}" "$2" "${6:-own/benchmark/sparse_two_timepoint/run_task.R}" "$3" dev 1 "$4" "$5" \
    "$(date --iso-8601=seconds)" >> "${REG}"
  echo "$2 job $1 monitor ${m}"
}
submit() {  # MODE TABLE MEM [ARRAY] -> job id
  bash hpc/submit.sh "$1" "$2" "$3" 12:00:00 ${4:+"$4"} | awk '/^Submitted batch job/ {print $4}'
}
# table, mode, memory (RUN.md: 16G; ALFA-K minobs 5 on the unbalanced designs 64G)
TABLES="karst_main dev 16G
alfak_main dev 16G
alfak5_main dev 16G
alfak5_main_big dev 64G
karst_far far 16G
alfak_far far 16G
alfak5_far far 16G
alfak5_far_big far 64G
alfak_main_L01_L15 dev 16G
alfak5_main_L01_L15 dev 16G
alfak5_main_big_L01_L15 dev 64G
alfak_far_L01_L15 far 16G
alfak5_far_L01_L15 far 16G
alfak5_far_big_L01_L15 far 64G"
MAIN_TABLES=$(for t in karst_main alfak_main alfak5_main alfak5_main_big alfak_main_L01_L15 alfak5_main_L01_L15 \
  alfak5_main_big_L01_L15; do printf '%s:' "${T}/${t}.tsv"; done | sed 's/:$//')

pick_rows() {  # TABLE N -> N row ids (at least 2% of the rows), a fixed draw per table
  local rows floor n=$2; rows=$(( $(wc -l < "$1") - 1 )); floor=$(( (rows * 2 + 99) / 100 ))
  (( n >= floor )) || n=${floor}
  shuf -i "1-${rows}" -n "${n}" --random-source=<(yes "$(basename "$1")") | sort -n | paste -sd, -
}
fresh_root() { [[ ! -e "$1" ]] || { echo "replay root exists: $1 (move it aside first)" >&2; exit 2; }; }
case "${1:?}" in
  gate_pre)
    fresh_root "${REPLAY}/pre"
    for t in karst_main alfak_main; do for rep in a b; do
      j=$(STT_OUTPUT_DIR="${REPLAY}/pre/${rep}" BENCH_RESULTS="${REPLAY}/pre/${rep}" BENCH_LOGS="${REPLAY}/logs" \
        submit dev "${T}/${t}.tsv" 16G 1-2)
      echo "${t} ${rep} ${j}"
    done; done ;;
  gate_pre_compare)
    CONTAINER_PWD="${B}/Results/00_provenance" RC_TASK_KEY="gate_compare|rc_own_pre" rc_container_rscript \
      "${B}/Code/common/gate_compare.R" "${REPLAY}/pre/a/fits" "${REPLAY}/pre/b/fits" "${REPLAY}/pre/compare.tsv" ;;
  fits)
    while read -r t mode mem; do
      j=$(submit "${mode}" "${T}/${t}.tsv" "${mem}")
      record "${j}" "own_${t}" "${T}/${t}.tsv" "${mem}" 12:00:00 \
        "$([[ ${mode} == far ]] && echo own/validation/sparse_joint/far_distance.R || echo own/benchmark/sparse_two_timepoint/run_task.R)"
    done <<< "${TABLES}" ;;
  gate_post)   # TABLE MODE MEM [N]: replay random rows (at least 2%) of a finished table into a fresh root
    t=$(realpath "${2:?table}"); mode=${3:?dev|far}; name=$(basename "${t}" .tsv); root="${REPLAY}/post/${name}"
    fresh_root "${root}"; ids=$(pick_rows "${t}" "${5:-1}"); mkdir -p "${REPLAY}/post"
    printf '%s\n%s\n%s\n' "${t}" "${ids}" "${mode}" > "${root}.tasks"
    j=$(STT_OUTPUT_DIR="${root}" BENCH_RESULTS="${root}" BENCH_LOGS="${REPLAY}/logs" submit "${mode}" "${t}" "${4:?mem}" "${ids}")
    echo "${name}: replay of rows ${ids} as job ${j}" ;;
  gate_post_l01_l12)   # TABLE MODE MEM: replay at least 2% (at least 1) of the table's refitted heldout_L01-L12 rows
    # (a fixed draw per table) into a fresh root under post_l01_l12; the earlier post replays of L01-L12 rows ran on
    # the superseded alfak2-era data (DECISIONS.md 2026-12-03 22:20). Compare: POST=post_l01_l12 gate_post_compare NAME
    t=$(realpath "${2:?table}"); mode=${3:?dev|far}; name=$(basename "${t}" .tsv); root="${REPLAY}/post_l01_l12/${name}"
    fresh_root "${root}"; mkdir -p "${REPLAY}/post_l01_l12"
    rows=$(awk -F'\t' 'NR==1{for(i=1;i<=NF;i++) if($i=="dataset_id") c=i; next} $c ~ /^heldout_L(0[1-9]|1[0-2])_/ {print NR-1}' "${t}")
    total=$(wc -l <<< "${rows}"); n=$(( (total * 2 + 99) / 100 )); (( n >= 1 )) || n=1
    ids=$(shuf -n "${n}" --random-source=<(yes "${name}_l01_l12") <<< "${rows}" | sort -n | paste -sd, -)
    printf '%s\n%s\n%s\n' "${t}" "${ids}" "${mode}" > "${root}.tasks"
    j=$(STT_OUTPUT_DIR="${root}" BENCH_RESULTS="${root}" BENCH_LOGS="${REPLAY}/logs" submit "${mode}" "${t}" "${4:?mem}" "${ids}")
    echo "${name}: replay of L01-L12 rows ${ids} (${n} of ${total}) as job ${j}" ;;
  gate_post_compare)   # [POST=post_l01_l12] NAME: every replayed fit file against production; one file per replayed row
    root="${REPLAY}/${POST:-post}/${2:?name}"; mode=$(sed -n 3p "${root}.tasks"); n=$(sed -n 2p "${root}.tasks" | tr ',' '\n' | wc -l)
    sub=fits; [[ ${mode} == far ]] && sub=sweeps/far/fits
    CONTAINER_PWD="${B}/Results/00_provenance" RC_TASK_KEY="gate_compare|rc_own_${POST:-post}|$2" rc_container_rscript \
      "${B}/Code/common/gate_compare.R" "${ROUND}/${sub}" "${root}/${sub}" "${root}/compare.tsv" b_files "${n}" ;;
  retry)
    j=$(submit "${3:?mode}" "$(realpath "${2:?table}")" "${4:?mem}" "${5:?ids}")
    record "${j}" "retry_own_$(basename "$2" .tsv)_${5}" "$2" "$4" 12:00:00 ;;
  zero)
    j=$(CONTAINER_PWD="${RC_CODE}/own" CPUS=4 SCRIPT_ARGS="benchmark/sparse_two_timepoint/run.R --stage=fit --split=heldout --unseal-heldout --methods=zero --workers=4" \
      bash hpc/submit.sh script 1 32G 12:00:00 | awk '/^Submitted batch job/ {print $4}')
    record "${j}" own_zero "" 32G 12:00:00 ;;
  score)
    dep=${2:?job ids of the fit arrays and the zero job, colon separated}
    j=$(DEPEND="${dep}" STT_EXPECTED_TABLES="${MAIN_TABLES}" CONTAINER_PWD="${RC_CODE}/own" CPUS=8 \
      SCRIPT_ARGS="benchmark/sparse_two_timepoint/run.R --stage=score --split=heldout --unseal-heldout --workers=8" \
      bash hpc/submit.sh script 1 64G 12:00:00 | awk '/^Submitted batch job/ {print $4}')
    record "${j}" own_score "" 64G 12:00:00
    j=$(DEPEND="${dep}" CONTAINER_PWD="${RC_CODE}/own" CPUS=8 \
      SCRIPT_ARGS="validation/sparse_joint/far_distance.R --split=heldout --workers=8" \
      bash hpc/submit.sh script 1 64G 12:00:00 | awk '/^Submitted batch job/ {print $4}')
    record "${j}" own_far_score "" 64G 12:00:00 ;;
  grid_fits)   # B2: KARST default and ALFA-K minobs 10 at 5e-5 x 2..64 (x1 is B1's round)
    for M in 2 4 8 16 32 64; do for t in karst_sparse_joint_balance alfak_minobs10; do
      TIME=12:00:00 MEM=16G bash "${RC_CODE}/hpc/submit_rc.sh" "own_${t}_x${M}" rc/own_task.R \
        "${RC_CODE}/rc/tasks/own_${t}_x${M}.tsv" "${RC_RESULTS}/part2_own/rate_grid"
    done; done ;;
  rng_tables)   # seed tables of the ALFA-K fits, which keep only their predictions (rc/own_rng_table.R;
                 # DECISIONS.md 2026-12-04 12:52): alfak_rng_seeds.tsv beside each fits folder of B1 (main, far)
                 # and B2 (x2-x64); review WP5 L2's folders (Results/review/work/own_rate_low) with RC_RESULTS there
    for d in "${ROUND}/fits" "${ROUND}/sweeps/far/fits" \
             $(for M in 02 04 08 16 32 64; do echo "${RC_RESULTS}/part2_own/rate_grid/x${M}/fits"; done); do
      RC_PASS_ENV="STT_DATA_DIR" MEM=8G TIME=04:00:00 bash "${RC_CODE}/hpc/submit_rc_args.sh" \
        "own_rng_table_$(basename "$(dirname "${d}")")" rc/own_rng_table.R "${d} $(dirname "${d}")/alfak_rng_seeds.tsv"
    done
    W="${B}/Results/review/work/own_rate_low"
    for l in x1_2 x1_4; do
      RC_RESULTS="${W}" RC_PASS_ENV="STT_DATA_DIR" MEM=8G TIME=04:00:00 bash "${RC_CODE}/hpc/submit_rc_args.sh" \
        "own_rng_table_l2_${l}" rc/own_rng_table.R "${W}/${l}/fits ${W}/${l}/alfak_rng_seeds.tsv"
    done ;;
  grid_score)   # B2, after DEPEND (B1's x1 fits and the grid fits): score, direction, summary, diag, one after the other
    j="${2:?job ids, colon separated}"; R="${RC_RESULTS}/part2_own/rate_grid"
    for st in "own_score rc/own_score.R 16 64G" "own_direction rc/own_direction.R 16 64G" \
              "own_summary rc/own_grid_summary.R 1 32G" "own_diag rc/own_grid_diag.R 1 32G"; do
      read -r n sc c m <<< "${st}"
      out=$(DEPEND="${j}" CPUS="${c}" OR_CORES="${c}" MEM="${m}" TIME=12:00:00 bash "${RC_CODE}/hpc/submit_rc.sh" "${n}" "${sc}" "${RC_CODE}/rc/tasks/one.tsv" "${R}")
      echo "${out}"; j=$(awk '{for (i = 1; i <= NF; i++) if ($i ~ /^[0-9]+$/) {print $i; exit}}' <<< "${out}")
    done ;;
  regen)   # a fresh output folder, no STT_DATA_DIR: generation writes there and reads nothing stored
    R="${RC_RESULTS}/part2_own/regen"; mkdir -p "${R}"
    ids=$(printf 'heldout_L%02d,' $(seq 1 500) | sed 's/,$//')
    j=$(env -u STT_DATA_DIR STT_OUTPUT_DIR="${R}" BENCH_RESULTS="${R}" CONTAINER_PWD="${RC_CODE}/own" \
      SCRIPT_ARGS="benchmark/sparse_two_timepoint/add_landscapes.R --split=heldout --unseal-heldout --landscapes=${ids}" \
      bash hpc/submit.sh script 500 16G 12:00:00 | awk '/^Submitted batch job/ {print $4}')
    record "${j}" own_regen "" 16G 12:00:00 ;;
  l01_l12_inputs)   # Tao 2026-12-03: held-out L01-L12 use the regenerated datasets (swapped into Data/rc/own_benchmark,
                    # originals in Data/rc/own_benchmark_alfak2era_L01_L12); their index rows and far nodes are made
                    # again (rc/own_l01_l12_inputs.R) into Results/rc/part2_own/l01_l12_inputs, then installed by hand
    S="${RC_RESULTS}/part2_own/l01_l12_inputs"; [[ ! -e "${S}" ]] || { echo "${S} exists" >&2; exit 2; }
    mkdir -p "${S}/index"; cp -p "${RC_DATA}/own_benchmark_alfak2era_L01_L12/dataset_index_heldout.csv" "${S}/index/"
    ln -s "${RC_DATA}/own_benchmark/datasets" "${S}/index/datasets"
    ids=$(printf 'heldout_L%02d,' $(seq 1 13) | sed 's/,$//')
    CONTAINER_PWD="${RC_CODE}/own" RC_TASK_KEY="own_l01_l12_index_rows" RC_PASS_ENV="STT_DATA_DIR STT_OUTPUT_DIR" STT_DATA_DIR="${S}/index" STT_OUTPUT_DIR="${S}/index" \
      rc_container_rscript benchmark/sparse_two_timepoint/add_landscapes.R --split=heldout --unseal-heldout --index-only \
      "--landscapes=${ids}" | tail -2
    CONTAINER_PWD="${RC_CODE}/own" RC_TASK_KEY="own_l01_l12_index" RC_PASS_ENV="STT_DATA_DIR" STT_DATA_DIR="${RC_DATA}/own_benchmark" \
      rc_container_rscript "${RC_CODE}/rc/own_l01_l12_inputs.R" index "${S}/index"
    CONTAINER_PWD="${RC_CODE}/own" RC_TASK_KEY="own_l01_l12_far" RC_PASS_ENV="STT_DATA_DIR" STT_DATA_DIR="${RC_DATA}/own_benchmark" \
      rc_container_rscript "${RC_CODE}/rc/own_l01_l12_inputs.R" far "${S}/far_nodes" ;;
  regen_compare)
    R="${RC_RESULTS}/part2_own/regen"
    for s in ${2:-datasets nodes}; do   # [KIND...]: datasets, nodes or both (a difference ends the step)
      CONTAINER_PWD="${B}/Results/00_provenance" RC_TASK_KEY="compare|own_regen_${s}" rc_container_rscript \
        "${B}/Code/common/compare_subset.R" "${RC_DATA}/own_benchmark/${s}" "${R}/${s}" \
        "${B}/Results/00_provenance/compare_own_regen_${s}.tsv" "${R}"
    done ;;
  *) echo "unknown step $1" >&2; exit 2 ;;
esac
