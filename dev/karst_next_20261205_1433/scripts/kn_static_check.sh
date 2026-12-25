#!/usr/bin/env bash
# kn_static_check.sh -- static check of code for real-data roots (package A2). Run before every launch.
#
# usage: kn_static_check.sh [--sealed FILE] [--allowed ROOT]... [--exclude PATH]... PATH...
#   PATH      files or folders to scan (text files only; .git is skipped)
#   --sealed  register (default: <study>/isolation/SEALED.tsv)
#   --allowed extra allowed root (default list in this file)
#   --exclude one file to skip, by exact path (relative paths are taken from the current folder)
# Always skipped, by exact path: the register, this script, scripts/a4_make_ledger.py and the two test
# scripts of this folder (they hold citations or planted strings, not reads).
#
# What it finds, in every line of every scanned file:
#  (1) any sealed root, as a path string in any spelling: absolute, ~/ or $HOME/, relative to the
#      file's folder, to the study folder or to the karst repo, with "." and ".." resolved,
#      symlinks resolved when the path exists, the macOS /System/Volumes/Data alias removed, upper
#      and lower case treated as equal on macOS; and, as a second pass, a sealed root as a plain
#      substring of a line;
#  (2) any absolute path string (/Users, /share, /mnt, /home, /Volumes, ~/) and any "../" relative
#      path that, after resolving, is not under an allowed root.
# Exit 0 = clean, 1 = violations, 2 = usage or setup error.
# Limits: it finds path strings, not paths built at run time from pieces (paste, file.path with
# variables); the run-time guard (R/kn_guard.R, strict = TRUE) is the second layer. Run it on code,
# not on steward/ (which names real-data paths by design):
#   scripts/kn_static_check.sh R scripts <your code folders>
set -u
HERE="$(cd "$(dirname "$0")" && pwd -P)"
STUDY="$(cd "$HERE/.." && pwd -P)"
REPO="/Users/4482173/Documents/GitHub/karst"
SEALED="$STUDY/isolation/SEALED.tsv"
ALLOWED=(
  "$STUDY"
  "$REPO/R" "$REPO/src" "$REPO/inst" "$REPO/tests" "$REPO/DESCRIPTION" "$REPO/NEWS.md"
  "$REPO/benchmark/benchmark_rc/Code" "$REPO/benchmark/benchmark_rc/PLAN.md"
  "$REPO/benchmark/benchmark_rc/PLAN_E.md" "$REPO/benchmark/benchmark_rc/DECISIONS.md"
  # simulation-study code and plans only (COMMON: "code and plans")
  "$REPO/dev/driver_landscape_20261204_1610/R" "$REPO/dev/driver_landscape_20261204_1610/src"
  "$REPO/dev/driver_landscape_20261204_1610/scripts" "$REPO/dev/driver_landscape_20261204_1610/hpc"
  "$REPO/dev/driver_landscape_20261204_1610/patches" "$REPO/dev/driver_landscape_20261204_1610/build"
  "$REPO/dev/driver_landscape_20261204_1610/lib_alfak" "$REPO/dev/driver_landscape_20261204_1610/lib_base"
  "$REPO/dev/driver_landscape_20261204_1610/lib_known"
  "$REPO/dev/driver_landscape_20261204_1610/PLAN.md" "$REPO/dev/driver_landscape_20261204_1610/PLAN_Ver2.md"
  "$REPO/dev/beyond_prior_20261205_0433/R" "$REPO/dev/beyond_prior_20261205_0433/scripts"
  "$REPO/dev/beyond_prior_20261205_0433/hpc" "$REPO/dev/beyond_prior_20261205_0433/patches"
  "$REPO/dev/beyond_prior_20261205_0433/build" "$REPO/dev/beyond_prior_20261205_0433/lib_bp"
  "$REPO/dev/beyond_prior_20261205_0433/w01" "$REPO/dev/beyond_prior_20261205_0433/w02"
  "$REPO/dev/beyond_prior_20261205_0433/w03"
  "$REPO/dev/beyond_prior_20261205_0433/PLAN.md" "$REPO/dev/beyond_prior_20261205_0433/PLAN_Ver2.md"
  "$REPO/dev/beyond_prior_20261205_0433/PLAN_Ver3.md" "$REPO/dev/beyond_prior_20261205_0433/PLAN_Ver4.md"
  "$REPO/dev/multimode_20261204_1520/R" "$REPO/dev/multimode_20261204_1520/hpc"
  "$REPO/dev/multimode_20261204_1520/lib"
  "$REPO/dev/realdata_provenance_20261205/REPORT.md" "$REPO/dev/realdata_provenance_20261205/INVENTORY.md"
  "/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433"
  "/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_main"   # the main line's own folder (SL1, 2026-12-06)
  # read-only rc image, libraries and code on the HPC clone (ruling of the main session)
  "/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc/Code"
  "/share/lab_crd/taoli/Project/karst/benchmark/rc_1.1.4/Code/env"
)
EXCLUDES=("$STUDY/isolation/SEALED.tsv" "$STUDY/scripts/kn_static_check.sh" "$STUDY/scripts/a4_make_ledger.py"
          "$STUDY/scripts/tests/test_static_check.sh" "$STUDY/R/tests/test_kn_guard.R")
PATHS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --sealed) SEALED="$2"; shift 2;;
    --allowed) ALLOWED+=("$2"); shift 2;;
    --exclude) EXCLUDES+=("$2"); shift 2;;
    -h|--help) sed -n 2,26p "$0"; exit 0;;
    --*) echo "unknown option $1" >&2; exit 2;;
    *) PATHS+=("$1"); shift;;
  esac
done
[ ${#PATHS[@]} -gt 0 ] || { echo "no PATH given" >&2; exit 2; }
[ -f "$SEALED" ] || { echo "register not found: $SEALED" >&2; exit 2; }
for p in "${PATHS[@]}"; do [ -e "$p" ] || { echo "not found: $p" >&2; exit 2; }; done

export KN_STUDY="$STUDY" KN_REPO="$REPO" KN_SEALED="$SEALED"
KN_ALLOWED="$(printf '%s\n' "${ALLOWED[@]}")"; export KN_ALLOWED
KN_EXCLUDES="$(printf '%s\n' "${EXCLUDES[@]}")"; export KN_EXCLUDES

exec perl -e '
use strict; use warnings; use Cwd qw(abs_path getcwd); use File::Find;
my ($study,$repo,$sealed)=@ENV{qw(KN_STUDY KN_REPO KN_SEALED)};
my $home=$ENV{HOME}; my $ci = ($^O eq "darwin" || $^O eq "MSWin32");
sub lc_if { my $x=shift; $ci ? lc($x) : $x }
sub strip_alias { my $p=shift; $p =~ s{^/System/Volumes/Data(?=/|$)}{}; $p }
# lexical normalisation: resolve ".", ".." and doubled slashes
sub lex { my $p=shift; my @o; for my $c (split m{/+}, $p) { next if $c eq "" || $c eq "."; if ($c eq "..") { pop @o; next } push @o,$c } "/".join("/",@o) }
sub resolve { my $p=lex(strip_alias(shift)); if (-e $p) { my $r=abs_path($p); $p=strip_alias($r) if defined $r } $p }
sub under { my ($p,$roots)=@_; my $q=lc_if($p); for my $r (@$roots) { my $s=lc_if($r); return $r if $q eq $s || index($q,"$s/")==0 } return undef }
my (@sealed,@sealed_raw,@exc,@exc_raw);
open(my $fh,"<",$sealed) or die; <$fh>;
while (<$fh>) { chomp; my ($r,$m,$d,$kind)=split /\t/; next unless defined $r && length $r; $r =~ s{/+$}{};
  if (defined $kind && $kind eq "allowed_simulation") { push @exc_raw,$r; push @exc, lex(strip_alias($r)); next }
  push @sealed_raw,$r; push @sealed, lex(strip_alias($r)); my $x=resolve($r); push @sealed,$x if $x ne lex($r) }
my %seen; @sealed = grep { !$seen{lc_if($_)}++ } @sealed;
my @allowed; for my $a (split /\n/, $ENV{KN_ALLOWED}) { next unless length $a; $a =~ s{/+$}{}; push @allowed, lex($a); my $x=resolve($a); push @allowed,$x }
# carve-outs (kind allowed_simulation) are not sealed and count as allowed
push @allowed, @exc;
my %ex; for my $e (split /\n/, $ENV{KN_EXCLUDES}) { next unless length $e; $ex{lc_if(resolve($e =~ m{^/} ? $e : getcwd()."/$e"))}=1 }
# substring patterns for the second pass (root followed by end, "/" or a non-name character)
my @pats; for my $r (@sealed_raw,@sealed) { my @f=($r); push @f, "~".substr($r,length $home), "\$HOME".substr($r,length $home), "\${HOME}".substr($r,length $home) if index($r,"$home/")==0;
  push @f, substr($r,length($repo)+1) if index($r,"$repo/")==0 && substr($r,length($repo)+1)=~m{/};
  push @pats, map { my $e=quotemeta($_); $ci ? qr{(?<![A-Za-z0-9_./-])$e(?:\z|/|[^A-Za-z0-9_.-])}i : qr{(?<![A-Za-z0-9_./-])$e(?:\z|/|[^A-Za-z0-9_.-])} } @f }
my @exre = map { quotemeta($_) } (@exc_raw,@exc);
my @files;
for my $p (@ARGV) { if (-d $p) { find({ no_chdir=>1, wanted=>sub { return if $File::Find::name =~ m{/\.git(/|$)}; push @files,$File::Find::name if -f $_ } }, $p) } else { push @files,$p } }
my ($n,$scanned,%out)=(0,0);
for my $f (sort @files) {
  my $abs = abs_path($f) // $f; next if $ex{lc_if(strip_alias($abs))} || $ex{lc_if(resolve($abs))};
  next if -B $f; $scanned++;
  my $dir = abs_path(($f =~ m{^(.*)/[^/]*$})[0] // ".") // ".";
  open(my $in,"<",$f) or next; my $ln=0;
  while (my $line=<$in>) { $ln++;
    my $masked=$line; for my $e (@exre) { $masked =~ s{$e(?=\z|/|[^A-Za-z0-9_.-])[^\s\x22\x27`),;<>|{}\[\(]*}{EXC}g }
    for my $re (@pats) { if ($masked =~ $re) { $out{"SEALED  $f:$ln:".($line =~ s/^\s+|\s+$//gr)}=1; last } }
    while ($line =~ m{((?:~|\$HOME|\$\{HOME\}|\.{1,2}|[A-Za-z0-9_@+-][A-Za-z0-9_.@+-]*)?(?:/+[^\]\s"\x27`),;<>|{}\[\(]*)+)}g) {
      my $tok=$1; $tok =~ s{[.:]+$}{}; next unless $tok =~ m{/};
      my @cand; my $abs_like=0;
      if ($tok =~ m{^(?:~|\$HOME|\$\{HOME\})/}) { (my $t=$tok) =~ s{^(?:~|\$HOME|\$\{HOME\})}{$home}; @cand=($t); $abs_like=1 }
      elsif ($tok =~ m{^/}) { @cand=($tok); $abs_like=1 }
      else { @cand=("$dir/$tok","$study/$tok","$repo/$tok") }
      my $rel_up = ($tok =~ m{^\.\./});
      my $outside_reported=0;
      for my $c (@cand) { my $p=resolve($c);
        if (under($p,\@sealed) && !under($p,\@exc)) { $out{"SEALED  $f:$ln:$tok -> $p"}=1; $outside_reported=1; last } }
      next if $outside_reported;
      if (($abs_like && $tok =~ m{^(?:~|\$HOME|\$\{HOME\}|/(?:Users|share|mnt|home|Volumes)/)}) || $rel_up) {
        my $p=resolve($cand[0]);
        $out{"OUTSIDE $f:$ln:$tok".($p ne $tok ? " -> $p" : "")}=1 unless under($p,\@allowed);
      }
    }
  }
}
my @res = sort keys %out;
if (@res) { print "kn_static_check: VIOLATIONS\n", map("$_\n",@res); printf "kn_static_check: %d finding(s) in %d file(s) scanned\n", scalar(@res),$scanned; exit 1 }
printf "kn_static_check: clean (%d file(s) scanned, %d sealed roots)\n",$scanned,scalar(@sealed_raw); exit 0;
' "${PATHS[@]}"
