#!/usr/bin/env bash
set -euo pipefail
umask 077

round=${1:?provide the RED round directory}
freeze=${2:?provide the read-only frozen release directory}
software=${round}/Data/software
image_name=cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif
image_sha=efadf2160799b8948a2514ffb6d62fa48de974c399b7cd3987809ece0f53a1e9
alfak_src_sha=f62deb74bf6d1555c0bc81ba189f9db146036b3222172c7fe8311e71c4d124a5
destination=${software}/runtime_efadf216
test -d "${software}"
test ! -e "${destination}"
test ! -L "${destination}"

stage=$(mktemp -d "${software}/.runtime_efadf216.XXXXXXXX")
trap 'printf "Runtime staging retained at %s\n" "${stage}" >&2' ERR
mkdir "${stage}/lib" "${stage}/source"
cp --reflink=auto "${freeze}/Code/env/${image_name}" "${stage}/runtime.sif"
cp -a "${freeze}/Code/env/lib/karst_50e5889" "${freeze}/Code/env/lib/extra_r" "${stage}/lib/"
cp -a "${round}/env/lib/alfak_main_4ad82b0" "${round}/env/lib/rvsim" "${stage}/lib/"
cp -a "${round}/env/src/alfakR_4ad82b0.tar.gz" "${stage}/source/"
cp -a "${freeze}/Code/env/locks/karst_50e5889.lock" "${stage}/source/"
(
  cd "${stage}"
  printf '%s  %s\n' "${image_sha}" runtime.sif \
    "${alfak_src_sha}" source/alfakR_4ad82b0.tar.gz | sha256sum --check --strict
  find lib source -type l -print -quit | if read -r link; then
    printf 'Unexpected symlink in runtime input: %s\n' "${link}" >&2
    exit 1
  fi
  {
    printf '%s  runtime.sif\n' "${image_sha}"
    find lib source -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum
  } > SHA256SUMS
)
mv -T --no-clobber "${stage}" "${destination}"
test ! -e "${stage}"
printf 'Staged and verified runtime at %s\n' "${destination}"
