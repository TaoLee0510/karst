#!/usr/bin/env bash
# Copy the rc freeze's inputs (rc_1.1.4/data: no results) into Data/rc and
# check every file against the sha256 in rc_1.1.4/MANIFEST.tsv. Run as a
# Slurm job:  sbatch [resources] Code/env/copy_rc_data.sh
# Writes Results/00_provenance/data_rc_check.tsv (path, bytes, sha256,
# expected, ok) and stops with an error if any file differs or is missing.
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
source "${BENCH_HOME:?}/Code/env/env.sh"
SRC=/share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4
mkdir -p "${BENCH_HOME}/Data/rc" "${BENCH_HOME}/Results/00_provenance"
rsync -a "${SRC}/data/" "${BENCH_HOME}/Data/rc/"
out="${BENCH_HOME}/Results/00_provenance/data_rc_check.tsv"
awk -F '\t' 'NR > 1 && $1 ~ /^data\// {print $1 "\t" $3}' "${SRC}/MANIFEST.tsv" > "${out}.expected"
printf 'path\tsha256\texpected\tok\n' > "${out}"
bad=0
while IFS=$'\t' read -r path expected; do
  f="${BENCH_HOME}/Data/rc/${path#data/}"
  if [[ -f "${f}" ]]; then got=$(sha256sum "${f}" | cut -c1-64); else got=missing; fi
  ok=yes; [[ "${got}" == "${expected}" ]] || { ok=no; bad=$((bad + 1)); }
  printf '%s\t%s\t%s\t%s\n' "${path}" "${got}" "${expected}" "${ok}" >> "${out}"
done < "${out}.expected"
rm -f "${out}.expected"
n=$(( $(wc -l < "${out}") - 1 ))
echo "checked ${n} files, ${bad} differ or are missing"
[[ ${bad} -eq 0 ]]
