# scripts/study.sh -- the one place that names the folders of the study (sourced by every shell script). BASE is that of amendment 1.
BASE=db9893c1fbe507201d1d0c5adc1b0d039f932b31
ACC_NAME=karst_sparse_accuracy_20261229_v1.3.1
CODE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
RESULTS="$(dirname "${CODE}")/${ACC_NAME}_results"
ACC_RED_HOST=4482173@red.moffitt.org
ACC_RED_PARENT=/share/lab_crd/taoli/Project/karst_dev
if [[ "${CODE}" == "${ACC_RED_PARENT}"/* ]]; then
  ACC_SITE=red; ROOT=""; OLD="${ACC_RED_PARENT}/karst_next_20261205_1433_main"
else
  ACC_SITE=mac; ROOT="$(cd "${CODE}/../.." && pwd -P)"; OLD="${ROOT}/dev/karst_next_20261205_1433"
fi
export BASE CODE RESULTS OLD ROOT ACC_SITE ACC_NAME ACC_RED_HOST ACC_RED_PARENT
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1
acc_sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'; else shasum -a 256 "$1" | awk '{print $1}'; fi; }
acc_sha_lines() { if command -v sha256sum >/dev/null 2>&1; then xargs -0 sha256sum; else xargs -0 shasum -a 256; fi; }
# digest of a source tree: the sorted "<sha256>  <path>" lines of its files
acc_tree_sha() { (cd "$1" && find . -type f -print0 | acc_sha_lines | sed 's|  \./|  |' | LC_ALL=C sort -k2) > "${2:?acc_tree_sha needs a scratch file}"; acc_sha "$2"; }
