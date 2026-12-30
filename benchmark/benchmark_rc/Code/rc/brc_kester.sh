#!/usr/bin/env bash
# benchmark_rc driver for rc part 3, D (Kester), following Code/rc/RUN.md:
# every KARST library is 50e5889; a fit's seeds come from its identity
# (kester_task.R); every array gets the add-hours monitor and a replay gate.
#
#   bash Code/rc/brc_kester.sh setup                 inputs and task table (kester/setup.R)
#   bash Code/rc/brc_kester.sh gate_pre              tasks 1-2 twice, into replay roots (after setup)
#   bash Code/rc/brc_kester.sh gate_pre_compare
#   bash Code/rc/brc_kester.sh fits [MEM]            every task (default 16G, 12 h)
#   bash Code/rc/brc_kester.sh regen_alfak [MEM]     seed records of the alfak-format outputs (karst 1.1.4-rc2)
#   bash Code/rc/brc_kester.sh retry MEM IDS         rerun tasks (out of memory: same seeds at more memory)
#   bash Code/rc/brc_kester.sh gate_post MEM [N]     replay random tasks (at least 2%) into a fresh root
#   bash Code/rc/brc_kester.sh gate_post_compare
#   bash Code/rc/brc_kester.sh score [DEPEND]        scores (strict), summary and the ALFA-K diagnostics
# Run on the RED login node from benchmark_rc.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
B="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
export RC_RESULTS="${B}/Results/rc"
source "${B}/Code/rc/rc_env.sh"
K="${RC_RESULTS}/part3_kester"
REPLAY="${B}/Results/00_provenance/replay/rc_kester"
ONE="${RC_CODE}/rc/tasks/one.tsv"
pick_rows() {  # TABLE N -> N row ids (at least 2% of the rows), a fixed draw per table
  local rows floor n=$2; rows=$(( $(wc -l < "$1") - 1 )); floor=$(( (rows * 2 + 99) / 100 ))
  (( n >= floor )) || n=${floor}
  shuf -i "1-${rows}" -n "${n}" --random-source=<(yes "$(basename "$1")") | sort -n | paste -sd, -
}
fresh_root() { [[ ! -e "$1" ]] || { echo "replay root exists: $1 (move it aside first)" >&2; exit 2; }; }
SUB="${RC_CODE}/hpc/submit_rc.sh"
case "${1:?}" in
  setup) TIME=02:00:00 bash "${SUB}" kester_setup kester/setup.R "${ONE}" "${K}" ;;
  gate_pre)
    [[ -s "${K}/tasks.tsv" ]] || { echo "run setup first" >&2; exit 2; }
    fresh_root "${REPLAY}/pre"
    for rep in a b; do
      mkdir -p "${REPLAY}/pre/${rep}"; ln -sfn "${K}/inputs" "${REPLAY}/pre/${rep}/inputs"
      TIME=12:00:00 bash "${SUB}" "kester_gate_${rep}" kester/kester_task.R "${K}/tasks.tsv" "${REPLAY}/pre/${rep}" 1-2
    done ;;
  gate_pre_compare)
    CONTAINER_PWD="${B}/Results/00_provenance" RC_TASK_KEY="gate_compare|rc_kester_pre" KARST_LIB="${RC_CODE}/env/lib/karst_50e5889" \
      rc_container_rscript "${B}/Code/common/gate_compare.R" "${REPLAY}/pre/a/fits" "${REPLAY}/pre/b/fits" "${REPLAY}/pre/compare.tsv" ;;
  gate_post)   # MEM [N]: replay random tasks (at least 2%) into a fresh root
    root="${REPLAY}/post"; fresh_root "${root}"; ids=$(pick_rows "${K}/tasks.tsv" "${3:-1}")
    mkdir -p "${root}"; ln -sfn "${K}/inputs" "${root}/inputs"; printf '%s\n%s\n' "${K}/tasks.tsv" "${ids}" > "${root}.tasks"
    MEM="${2:?mem}" TIME=12:00:00 bash "${SUB}" kester_gate_post kester/kester_task.R "${K}/tasks.tsv" "${root}" "${ids}" ;;
  gate_post_compare)   # every replayed task must leave all its minobs folders, equal to production
    n=$(awk -F'\t' -v ids="$(sed -n 2p "${REPLAY}/post.tasks")" 'BEGIN {k = split(ids, a, ","); for (i = 1; i <= k; i++) w[a[i]] = 1}
      NR == 1 {for (i = 1; i <= NF; i++) if ($i == "minobs") c = i; next} (NR - 1) in w {t += split($c, m, ",")} END {print t}' "${K}/tasks.tsv")
    CONTAINER_PWD="${B}/Results/00_provenance" RC_TASK_KEY="gate_compare|rc_kester_post" KARST_LIB="${RC_CODE}/env/lib/karst_50e5889" \
      rc_container_rscript "${B}/Code/common/gate_compare.R" "${K}/fits" "${REPLAY}/post/fits" "${REPLAY}/post/compare.tsv" b_only "${n}" ;;
  fits) MEM="${2:-16G}" TIME=12:00:00 bash "${SUB}" kester_fit kester/kester_task.R "${K}/tasks.tsv" "${K}" ;;
  regen_alfak)   # [MEM]: seed records of Kester's alfak-format outputs (kester/regen_alfak.R, karst 1.1.4-rc2
                 # db9893c; DECISIONS.md 2026-12-04 12:52), one task per row
    farm="${RC_RESULTS}/work/Code/kester"
    [[ ! -d "${farm}" || -e "${farm}/regen_alfak.R" ]] || ln -s "${RC_CODE}/kester/regen_alfak.R" "${farm}/"
    KARST_LIB="${RC_CODE}/env/lib/karst_db9893c" MEM="${2:-16G}" TIME=08:00:00 \
      bash "${SUB}" kester_regen_alfak kester/regen_alfak.R "${K}/tasks.tsv" "${K}" ;;
  retry) MEM="${2:?mem}" TIME=12:00:00 bash "${SUB}" "kester_retry_${3:?ids}" kester/kester_task.R "${K}/tasks.tsv" "${K}" "$3" ;;
  score)
    out=$(DEPEND="${2:-}" CPUS=16 OR_CORES=16 MEM=64G TIME=12:00:00 bash "${SUB}" kester_score kester/kester_score.R "${ONE}" "${K}")
    echo "${out}"; j=$(awk '{print $2}' <<< "${out}")
    DEPEND="${j}" MEM=16G TIME=04:00:00 bash "${SUB}" kester_summary kester/kester_summary.R "${ONE}" "${K}"
    DEPEND="${j}" MEM=16G TIME=04:00:00 bash "${SUB}" kester_diag kester/diag_alfak.R "${ONE}" "${K}" ;;
  *) echo "unknown step $1" >&2; exit 2 ;;
esac
