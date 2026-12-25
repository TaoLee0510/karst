#!/usr/bin/env bash
# Test for scripts/kn_static_check.sh. Creates temp scripts only; never opens a sealed file.
set -u
HERE="$(cd "$(dirname "$0")" && pwd -P)"
CHK="$HERE/../kn_static_check.sh"
REG="$HERE/../../isolation/SEALED.tsv"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fails=0
t() { # name expected_status actual_status
  if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1 (expected exit $2, got $3)"; fails=$((fails+1)); fi
}
mkdir -p "$T/ok"
cat > "$T/ok/clean.R" <<'EOT'
x <- readRDS("/Users/4482173/Documents/GitHub/karst/R/sysdata.rda")
y <- read.csv("/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/cards/a.tsv")
z <- "dev/realdata_provenance_20261205/INVENTORY.md"
EOT
"$CHK" "$T/ok" >/dev/null; t "clean script passes" 0 $?

# one planted violation per sealed root of the register (literal form), one file each, one run
mkdir -p "$T/all"; n=0
while IFS=$'\t' read -r root rest; do
  n=$((n+1)); printf 'dat <- readRDS("%s/fit.rds")\n' "$root" > "$T/all/v$n.R"
done < <(awk -F"\t" 'NR>1 && $4!="allowed_simulation"{print $1"\t"}' "$REG")
out="$("$CHK" "$T/all" 2>&1)"; st=$?
t "planted violations: exit status 1" 1 $st
bad=0; i=0
while [ $i -lt $n ]; do i=$((i+1)); echo "$out" | grep -q "SEALED  $T/all/v$i.R:" || { bad=$((bad+1)); echo "  not caught: v$i"; }; done
t "planted literal violation caught for all $n sealed roots" 0 $bad

# other spellings of one Mac root
R="/Users/4482173/Documents/GitHub/ALFA-K/data"
for form in "~/Documents/GitHub/ALFA-K/data/processed/salehi/x.csv" "\$HOME/Documents/GitHub/ALFA-K/data/raw" "$R" "$R/../data/raw/x"; do
  d="$T/f$RANDOM"; mkdir -p "$d"; printf 'p <- "%s"\n' "$form" > "$d/a.R"
  "$CHK" "$d" >/dev/null 2>&1; t "spelling caught: $form" 1 $?
done
# repo-relative form
d="$T/rel"; mkdir -p "$d"; echo 'p <- "dev/realdata/B/report.md"' > "$d/a.R"
"$CHK" "$d" >/dev/null 2>&1; t "repo-relative sealed path caught" 1 $?
# symlink-resolved form: a temp register whose root is a symlink to a real dir; script uses the target
mkdir -p "$T/real_target" "$T/s"; ln -s "$T/real_target" "$T/link_root"
printf 'root\tmachine\tdata_set\tkind\tseen_before\tsource_of_entry\n%s\tmac\tt\tcounts\tnone\tt\n' "$T/link_root" > "$T/reg.tsv"
printf 'p <- "%s/f.rds"\n' "$(cd "$T/real_target" && pwd -P)" > "$T/s/a.R"
"$CHK" --sealed "$T/reg.tsv" --allowed "$T" "$T/s" >/dev/null 2>&1; t "resolved symlink target of a sealed root caught" 1 $?
# outside allowed root
d="$T/out"; mkdir -p "$d"; echo 'x <- readLines("/Users/4482173/Documents/some_other_place/f.txt")' > "$d/a.R"
"$CHK" "$d" >/dev/null 2>&1; t "path outside allowed roots caught" 1 $?
# the same path passes when allowed explicitly
"$CHK" --allowed /Users/4482173/Documents/some_other_place "$d" >/dev/null 2>&1; t "path passes when its root is allowed" 0 $?
# sibling folder with a common prefix of a sealed root is not a hit
d="$T/sib"; mkdir -p "$d"; echo 'p <- "/Users/4482173/Documents/GitHub/karst/dev/realdata_provenance_20261205/INVENTORY.md"' > "$d/a.R"
"$CHK" "$d" >/dev/null 2>&1; t "allowed sibling with sealed prefix not a hit" 0 $?
# rc image, libraries and code on the HPC clone are allowed; data and results of the clone are not
d="$T/rc"; mkdir -p "$d"
cat > "$d/a.R" <<'EOT'
lib <- "/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc/Code/env/lib/karst_50e5889"
sif <- "/share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4/Code/env/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif"
EOT
"$CHK" "$d" >/dev/null 2>&1; t "HPC rc library, image and code paths pass" 0 $?
for p in benchmark/benchmark_rc/Results/x benchmark/rc_1.1.4/data/pancan benchmark/rc_1.1.4/results_rc/y benchmark/benchmark_rc/Data/z benchmark/paper/results_6ae2a24; do
  echo "x <- \"/share/lab_crd/taoli/Project/karst/$p\"" > "$d/b.R"
  "$CHK" "$d/b.R" >/dev/null 2>&1; t "HPC clone data/results path caught: $p" 1 $?
done
# ---- holes found by A5 (A2-2) -----------------------------------------------------------
K=/Users/4482173/Documents/GitHub/karst
chk1() { # name expected_exit line
  d="$T/h$RANDOM$RANDOM"; mkdir -p "$d"; printf '%s\n' "$3" > "$d/a.R"; "$CHK" "$d" >/dev/null 2>&1; t "$1" "$2" $?; }
chk1 "allowed-root path climbing into dev/realdata caught" 1 "x <- \"$K/dev/driver_landscape_20261204_1610/../realdata/B/x.rds\""
chk1 "benchmark_rc/Code/../Results caught" 1 "x <- '$K/benchmark/benchmark_rc/Code/../Results/x'"
chk1 "HPC study folder ../results/realdata caught" 1 'x <- "/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433/../results/realdata/x"'
chk1 "lower case path (macOS) caught" 1 'x <- "/users/4482173/documents/github/alfa-k/data/x.rds"'
chk1 "/System/Volumes/Data alias caught" 1 "x <- \"/System/Volumes/Data$K/dev/realdata/B/x\""
chk1 "doubled slashes caught" 1 "x <- \"$K//dev//realdata/B/x\""
chk1 "simulation-study results folder is not allowed" 1 "x <- \"$K/dev/driver_landscape_20261204_1610/results/x.rds\""
chk1 "simulation-study R folder is allowed" 0 "x <- \"$K/dev/driver_landscape_20261204_1610/R/x.R\""
chk1 "outside path with .. resolving outside allowed caught" 1 "x <- \"$K/R/../../outside/x\""
chk1 "outside path with .. resolving inside allowed passes" 0 "x <- \"$K/benchmark/other/../../R/x.R\""
# relative paths against the file's own folder
mkdir -p "$T/rel2/code" "$T/rel2/sealedX"
printf 'root\tmachine\tdata_set\tkind\tseen_before\tsource_of_entry\tverified\n%s\tmac\tt\tcounts\tnone\tt\tyes\n' "$T/rel2/sealedX" > "$T/rel2/reg.tsv"
echo 'x <- readRDS("../sealedX/f.rds")' > "$T/rel2/code/a.R"
"$CHK" --sealed "$T/rel2/reg.tsv" --allowed "$T" "$T/rel2/code" >/dev/null 2>&1; t "../ relative path resolved against the file's folder caught" 1 $?
echo 'x <- readRDS("../other/f.rds")' > "$T/rel2/code/a.R"
"$CHK" --sealed "$T/rel2/reg.tsv" --allowed "$T" "$T/rel2/code" >/dev/null 2>&1; t "../ relative path to a non-sealed place inside allowed passes" 0 $?
echo 'x <- readRDS("../../../../outside/f.rds")' > "$T/rel2/code/a.R"
"$CHK" --sealed "$T/rel2/reg.tsv" --allowed "$T" "$T/rel2/code" >/dev/null 2>&1; t "../ relative path leaving the allowed roots caught" 1 $?
echo 'x <- "../realdata/B/x.rds"' > "$T/rel2/code/a.R"
"$CHK" "$T/rel2/code" >/dev/null 2>&1; t "../realdata/B relative form (outside allowed) caught" 1 $?
# skip list by exact path, not by file name
for nm in a4_make_ledger.py SEALED.tsv kn_static_check.sh; do
  d="$T/sk_$nm"; mkdir -p "$d"; echo "x <- \"$K/dev/realdata/B/x\"" > "$d/$nm"
  "$CHK" "$d" >/dev/null 2>&1; t "file named $nm elsewhere is scanned and caught" 1 $?
done
d="$T/sk_ex"; mkdir -p "$d"; echo "x <- \"$K/dev/realdata/B/x\"" > "$d/e.R"
"$CHK" --exclude "$d/e.R" "$d" >/dev/null 2>&1; t "--exclude by exact path skips the file" 0 $?
"$CHK" "$HERE/../../scripts/a4_make_ledger.py" >/dev/null 2>&1; t "the study's own a4_make_ledger.py is skipped by exact path" 0 $?

# carve-outs (kind allowed_simulation): the exception passes, its neighbours are caught
B=/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc
chk1 "exception path (truth folder) passes" 0 "x <- readRDS('$B/Results/review/data/sim/abm_karst/truth/abm_karst__G-w0p2__L002__r1.rds')"
chk1 "exception path (alfakR tarball) passes" 0 "tar <- \"$B/Data/software/alfakR_4ad82b0.tar.gz\""
chk1 "exception path (design table) passes" 0 "x <- read.delim(\"$B/Results/expansion/design/trajectories.tsv\")"
chk1 "neighbour of an exception caught: designs.tsv" 1 "x <- \"$B/Results/review/data/sim/design/designs.tsv\""
chk1 "neighbour of an exception caught: real data folder" 1 "x <- \"$B/Results/review/data/real/x\""
chk1 "neighbour of an exception caught: other tarball folder" 1 "x <- \"$B/Data/software/extra/ORDER\""
chk1 "exception spelled with .. is flagged (conservative: write the plain path)" 1 "x <- \"$B/Results/review/../review/data/sim/abm_karst/truth/x.rds\""
chk1 "climbing out of an exception caught" 1 "x <- \"$B/Results/review/data/sim/abm_karst/truth/../../real/x\""
# a sealed root named in an excluded file does not count; the register itself is skipped
"$CHK" "$REG" >/dev/null 2>&1; t "register file itself is skipped" 0 $?
echo; [ $fails -eq 0 ] && echo "ALL PASS" || echo "$fails FAILED"
exit $([ $fails -eq 0 ] && echo 0 || echo 1)
