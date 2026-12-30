# scripts/acc_env.sh -- source it with RUN set: the environment that R/boot.R asks for. Sourced by the dispatcher, the tests and the HPC worker.
source "$(dirname "${BASH_SOURCE[0]}")/study.sh"
[[ -f "${RUN:?RUN names the run folder}/manifest/RUN_MARKER.tsv" ]] || { echo "no such run: ${RUN}" >&2; return 3 2>/dev/null || exit 3; }
RUN="$(cd "${RUN}" && pwd -P)"; export RUN
export KN_STUDY="${OLD}"
if [[ "${ACC_SITE}" == red ]]; then export RVSIM_LIB="${RVSIM_LIB:-${OLD}/lib_rvsim_kn}"; else export RVSIM_LIB="${RVSIM_LIB:-${OLD}/build/lib_rvsim_kn}"; fi
# On the Mac the registered single files of the repository (config/refs.tsv, root ROOT) may be read too: the landscape register is made from them.
if [[ "${ACC_SITE}" == mac && -z "${ACC_EXTRA_READ:-}" ]]; then ACC_EXTRA_READ="$(awk -F'\t' -v r="${ROOT}/" '$1 == "ROOT" { printf "%s%s%s", s, r, $2; s = ":" }' "${CODE}/config/refs.tsv")"; export ACC_EXTRA_READ; fi
