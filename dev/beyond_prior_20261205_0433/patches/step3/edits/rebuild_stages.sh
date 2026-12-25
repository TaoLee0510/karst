#!/bin/bash
# How the step-3 patch files of W3.2 were made (a record; build/make_src_s3.sh
# is what builds the source from them).
#
#   bash patches/step3/edits/rebuild_stages.sh <stages_dir>     (from the study folder)
#
# Stage 00_bp is the source of the step-1 build, made afresh by
# build/make_src_bp.sh (export of karst db9893c + driver_known.patch + the
# nine step-1 patches). Each later stage is the stage before it with the exact,
# unique string replacements of patches/step3/edits/e<stage>.py (rep.py refuses
# an edit whose old text does not occur exactly once). The patch of a stage is
# the diff against the stage before it, with paths a/ and b/ and without file
# times, written to patches/step3/<stage>.patch (apply with `patch -p1` from
# the package folder). <stages_dir> is replaced.
set -euo pipefail
study="$(cd "$(dirname "$0")/../../.." && pwd)"
stages="${1:?give a folder for the stages}"
edits="$study/patches/step3/edits"
names=(00_bp 01_K0a_coefficient_prior 02_K0b_coefficient_scales 03_K0c_driver_screen 04_A0s_scale_search \
       05_K1a_initial_pool 06_K1a_wide_pool 07_K1d_unseen_range)
rm -rf "$stages"
mkdir -p "$stages"
bash "$study/build/make_src_bp.sh" "$study/build/src_db9893c" "$stages/00_bp" > /dev/null
cd "$stages"
for i in 1 2 3 4 5 6 7; do
  prev=${names[$((i-1))]}; cur=${names[$i]}
  cp -R "$prev" "$cur"
  python3 "$edits/rep.py" "$cur" "$edits/e${cur}.py" > /dev/null
  rm -f a b; ln -s "$prev" a; ln -s "$cur" b
  diff -ruN -x '*.o' -x '*.so' -x '.DS_Store' a/ b/ | LC_ALL=C sed -E $'s/^((---|\\+\\+\\+) [ab]\\/[^\t]*)\t.*$/\\1/' \
    > "$study/patches/step3/$cur.patch" || true
  rm -f a b
  echo "$cur: $(grep -c '^[+-][^+-]' "$study/patches/step3/$cur.patch") changed lines"
done
