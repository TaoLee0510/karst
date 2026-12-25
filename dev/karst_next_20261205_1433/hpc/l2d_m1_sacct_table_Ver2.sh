#!/usr/bin/env bash
# L2D-M1 S4_fix (step M1.16, brief L2D_M1.S4_fix): Ver2 of hpc/l2d_m1_sacct_table.sh (unchanged). The only change (marked `# L2D-M1 S4_fix`): the label of a job line is matched as a whole tab-separated field ("\tlabel <label>\t"), so l2d_m1c_X no longer takes the jobs of l2d_m1c_Xb.
# L2D_M1.S2: the CPU-hour table of one stage-M1 label (design/D2d_RATE_M1_r2.md 8, Table C5), made from Slurm's sacct. READ ONLY: it asks sacct and reads the job list; it writes only the file given by --out.
# The scorer (R/kn_l2d_m1_score_Ver5.R, --sacct FILE) copies the TSV to table_c5_cpu_hours_<stage>.tsv and checks no column name; the names below are the ones S2 set (the scorer's header comment lists the
# content: per kind of task the number of tasks, CPU hours, CPU hours per task, longest wall time, MaxRSS and the number failed, monitors apart).
# Run on the HPC login node through a login shell (sacct, seconds, one core):
#   ssh <host> 'bash -lc "cd <study folder> && bash hpc/l2d_m1_sacct_table_Ver2.sh --label l2d_m1c_<date> --out OUT.tsv"'
# Options: --label l2d_m1p_<date>|l2d_m1c_<date> (required)   --out FILE (required; the only file written; refused if it exists)   --jobs FILE (default log/L2d_m1/jobs.tsv)
#          --with-unlabelled (also the job lines that name no label: the builds, gates and tables jobs; only those whose line date >= --since)   --since YYYY-MM-DD (for the unlabelled lines)
#          --extra-jobs ID[,ID...] (job ids that are not in the list, e.g. a probe run by hand; they count as kind "other")
# jobs.tsv forms (hpc/l2d_m1_submit_Ver2.sh, hpc/l2d_m1_job_submit_Ver3.sh, hpc/l2d_m1_score_submit_Ver6.sh); tab separated, no header:
#   array:   ID, time, array, table path (results_hpc/l2d/<label>/tables/<name>.tsv), offset, list, n, mem, time, code_hash, table_sha256
#   job:     ID, time, job, job name, script [, "stage S", "label L", "mem M", "time T"]    (build and gates jobs have 5 columns and no label; score jobs have the label)
#   monitor: ID, time, monitor, <table path>, "of <array id>", "time ..."   or   ID, time, monitor, "of <job id>", "time ..."   (a failed monitor has ID NONE)
# A job is of the label when its table path contains /<label>/ or its line holds "label <label>". A monitor is of the label when the job it watches is. The kind comes from the job name in sacct
# (kn2_l2d_m1_<kind>): populations, datasets, truths, fits, forecast_karst, forecast_ref_true_landscape, forecast_ref_neutral, gates (gates_*, gate8b), scoring (score), other (build, tables, probes, ...).
# Monitors (job name hourly_add_hours / submit_hourly_add_hours, or listed as monitor) are in their own row "monitors_add_hours" and are never added to a kind or to the row "TOTAL_kinds".
# Columns of the TSV: kind, tasks, completed, failed, failed_by_state, other_states, cpu_h_totalcpu, cpu_h_cputime, cpu_h_per_task_totalcpu, cpu_h_per_task_cputime, longest_wall_s, max_maxrss_gb.
#   tasks = allocation rows of sacct -X (one per array task and per single job; a requeued task is one row; a pending array row "id_[a-b]" counts as one); completed = state COMPLETED;
#   failed = every other state except NODE_FAIL, RUNNING, PENDING, REQUEUED, COMPLETING (the rule of hpc/l2d_m1_sacct.sh; NODE_FAIL is requeued by Slurm and is never counted as failed, see other_states);
#   failed_by_state = "STATE n;STATE n"; cpu_h_totalcpu = sum of TotalCPU (CPU time really used) / 3600; cpu_h_cputime = sum of CPUTimeRAW (allocated CPUs x elapsed, the "CPU-h" of hpc/l2d_m1_sacct.sh) / 3600;
#   longest_wall_s = largest ElapsedRaw; max_maxrss_gb = largest MaxRSS of the .batch steps / 1048576 (GB, binary).
source /etc/profile >/dev/null 2>&1 || true
set -euo pipefail
usage="usage: l2d_m1_sacct_table_Ver2.sh --label l2d_m1<p|c>_<date> --out FILE [--jobs FILE] [--with-unlabelled] [--since YYYY-MM-DD] [--extra-jobs ID,ID]"
label=""; out=""; jobs="log/L2d_m1/jobs.tsv"; unl=0; since=""; extra=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label) label="${2:?}"; shift 2 ;; --out) out="${2:?}"; shift 2 ;; --jobs) jobs="${2:?}"; shift 2 ;; --with-unlabelled) unl=1; shift ;;
    --since) since="${2:?}"; shift 2 ;; --extra-jobs) extra="${2:?}"; shift 2 ;; *) echo "unknown option $1 (${usage})" >&2; exit 2 ;;
  esac
done
[[ "${label}" =~ ^l2d_m1[pc]_[A-Za-z0-9_.-]+$ ]] || { echo "refused: --label must be l2d_m1<p|c>_<date> (${usage})" >&2; exit 1; }
[[ -n "${out}" ]] || { echo "refused: --out is required (${usage})" >&2; exit 1; }
[[ ! -e "${out}" ]] || { echo "refused: ${out} exists (nothing is overwritten)" >&2; exit 1; }
[[ -z "${since}" || "${since}" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || { echo "refused: --since must be YYYY-MM-DD" >&2; exit 1; }
[[ -z "${extra}" || "${extra}" =~ ^[0-9]+(,[0-9]+)*$ ]] || { echo "refused: --extra-jobs must be job ids separated by commas" >&2; exit 1; }
[[ -f "${jobs}" ]] || { echo "refused: the job list ${jobs} is missing" >&2; exit 1; }
command -v sacct >/dev/null 2>&1 || { echo "refused: sacct not found (run this on the HPC login node through bash -lc)" >&2; exit 1; }
if awk -F'\t' 'NR == 1 { for (i = 1; i <= NF; i++) if ($i == "split") f = 1 } END { exit !f }' "${jobs}"; then echo "refused: the job list has a column named split" >&2; exit 1; fi
# ---- the job ids of the label: id <TAB> role (job|monitor) <TAB> first day of the line ----
sel="$(awk -F'\t' -v label="${label}" -v unl="${unl}" -v since="${since}" '
  function labelled(s) { return s ~ /l2d_m1[a-z]_[A-Za-z0-9_.-]+/ }
  $1 !~ /^[0-9]+$/ { next }
  { day = substr($2, 1, 10) }
  $3 == "array" || $3 == "job" {
    if (index($0, "/" label "/") > 0 || index($0 "\t", "\tlabel " label "\t") > 0) { print $1 "\t" "job" "\t" day; own[$1] = 1 }
    else if (unl == 1 && !labelled($0) && (since == "" || day >= since)) { print $1 "\t" "job" "\t" day; own[$1] = 1 }
    next }
  $3 == "monitor" { mon[NR] = $0; monid[NR] = $1; monday[NR] = day; n = NR }
  END { for (i = 1; i <= n; i++) { nf0 = split(mon[i], f, "\t"); t = ""; for (k = 4; k <= nf0; k++) if (f[k] ~ /^of [0-9]+$/) t = substr(f[k], 4); if (t != "" && (t in own)) print monid[i] "\t" "monitor" "\t" monday[i] } }' "${jobs}" | sort -u -k1,1n)"
if [[ -n "${extra}" ]]; then for j in ${extra//,/ }; do sel+=$'\n'"${j}"$'\t'"job"$'\t'"-"; done; sel="$(printf '%s\n' "${sel}" | sed '/^$/d' | sort -u -k1,1n)"; fi
[[ -n "${sel}" ]] || { echo "refused: no job of ${label} in ${jobs}" >&2; exit 1; }
ids="$(printf '%s\n' "${sel}" | cut -f1 | paste -sd, -)"
start="$(printf '%s\n' "${sel}" | cut -f3 | grep -E '^[0-9]{4}-' | sort | head -1)"; start="${start:-2026-12-01}"
mon_ids="$(printf '%s\n' "${sel}" | awk -F'\t' '$2 == "monitor" { print $1 }' | paste -sd, -)"
extra_ids="${extra}"
# ---- sacct: allocation rows and steps in one call (MaxRSS is on the .batch steps) ----
raw="$(sacct -j "${ids}" -S "${start}" -n -P --format=JobID,JobName,State,ElapsedRaw,CPUTimeRAW,TotalCPU,MaxRSS 2>/dev/null)" || { echo "refused: sacct failed" >&2; exit 1; }
[[ -n "${raw}" ]] || { echo "refused: sacct returned no rows for ${ids}" >&2; exit 1; }
mkdir -p "$(dirname "${out}")"
printf '%s\n' "${raw}" | awk -F'|' -v mon_ids="${mon_ids}" -v extra_ids="${extra_ids}" '
  function secs(t,   d, a, n, s) {            # [D-]HH:MM:SS[.mmm] or MM:SS[.mmm]
    d = 0; if (t ~ /-/) { split(t, a, "-"); d = a[1] + 0; t = a[2] }
    n = split(t, a, ":"); s = a[n] + 0; if (n >= 2) s += 60 * a[n - 1]; if (n >= 3) s += 3600 * a[n - 2]; return s + 86400 * d }
  function rssgb(r,   u, v) { if (r == "") return 0; u = substr(r, length(r)); v = r + 0
    if (u == "K") return v / 1048576; if (u == "M") return v / 1024; if (u == "G") return v; if (u == "T") return v * 1024; return v / 1073741824 }
  function kindof(nm, id) {
    if (nm ~ /add_hours/ || (id in ismon)) return "monitors_add_hours"
    if (id in isextra) return "other"
    if (nm ~ /^kn2_l2d_m1_population/) return "populations"
    if (nm ~ /^kn2_l2d_m1_dataset/) return "datasets"
    if (nm ~ /^kn2_l2d_m1_truth/ && nm !~ /gates/) return "truths"
    if (nm ~ /^kn2_l2d_m1_fit/) return "fits"
    if (nm ~ /^kn2_l2d_m1_forecast_karst/) return "forecast_karst"
    if (nm ~ /^kn2_l2d_m1_forecast_ref_true_landscape/) return "forecast_ref_true_landscape"
    if (nm ~ /^kn2_l2d_m1_forecast_ref_neutral/) return "forecast_ref_neutral"
    if (nm ~ /^kn2_l2d_m1_gate/) return "gates"
    if (nm ~ /^kn2_l2d_m1_score/) return "scoring"
    return "other" }
  BEGIN { n = split(mon_ids, a, ","); for (i = 1; i <= n; i++) if (a[i] != "") ismon[a[i]] = 1
          n = split(extra_ids, a, ","); for (i = 1; i <= n; i++) if (a[i] != "") isextra[a[i]] = 1
          split("populations datasets truths fits forecast_karst forecast_ref_true_landscape forecast_ref_neutral gates scoring other monitors_add_hours", ord, " ") }
  {
    id = $1
    if (id ~ /\.batch$/) { base = id; sub(/\.batch$/, "", base); rss[base] = rssgb($7); next }
    if (id ~ /\./) next                        # .extern and other steps
    alloc[++na] = id; nm[id] = $2; st[id] = $3; el[id] = $4 + 0; ct[id] = $5 + 0; tc[id] = secs($6)
  }
  END {
    for (i = 1; i <= na; i++) { id = alloc[i]; pid = id; sub(/_.*/, "", pid); k = kindof(nm[id], pid)
      T[k]++; s = st[id]; sub(/ .*/, "", s)       # "CANCELLED by 123" -> CANCELLED
      if (s == "COMPLETED") C[k]++
      else if (s ~ /^(NODE_FAIL|RUNNING|PENDING|REQUEUED|COMPLETING)$/) { O[k, s]++; ostr[k] = 1 }
      else { F[k]++; FSN[k, s]++; fstr[k] = fstr[k] " " s }
      CPU[k] += tc[id]; CT[k] += ct[id]; if (el[id] > W[k]) W[k] = el[id]; if ((id in rss) && rss[id] > R[k]) R[k] = rss[id] }
    print "kind\ttasks\tcompleted\tfailed\tfailed_by_state\tother_states\tcpu_h_totalcpu\tcpu_h_cputime\tcpu_h_per_task_totalcpu\tcpu_h_per_task_cputime\tlongest_wall_s\tmax_maxrss_gb"
    for (j = 1; j <= 11; j++) { k = ord[j]; if (!(k in T)) continue
      fs = ""; nf = split(fstr[k], fl, " "); delete seen; for (q = 1; q <= nf; q++) if (!(fl[q] in seen)) { seen[fl[q]] = 1; fs = fs (fs == "" ? "" : ";") fl[q] " " FSN[k, fl[q]] }
      os = ""; split("NODE_FAIL RUNNING PENDING REQUEUED COMPLETING", ol, " "); for (q = 1; q <= 5; q++) if ((k, ol[q]) in O) os = os (os == "" ? "" : ";") ol[q] " " O[k, ol[q]]
      printf "%s\t%d\t%d\t%d\t%s\t%s\t%.3f\t%.3f\t%.4f\t%.4f\t%d\t%.2f\n", k, T[k], C[k] + 0, F[k] + 0, (fs == "" ? "-" : fs), (os == "" ? "-" : os), CPU[k] / 3600, CT[k] / 3600, CPU[k] / 3600 / T[k], CT[k] / 3600 / T[k], W[k], R[k]
      if (k != "monitors_add_hours") { TT += T[k]; TC += C[k]; TF += F[k]; TCPU += CPU[k]; TCT += CT[k]; if (W[k] > TW) TW = W[k]; if (R[k] > TR) TR = R[k] } }
    printf "TOTAL_kinds\t%d\t%d\t%d\t-\t-\t%.3f\t%.3f\t%.4f\t%.4f\t%d\t%.2f\n", TT, TC, TF, TCPU / 3600, TCT / 3600, (TT ? TCPU / 3600 / TT : 0), (TT ? TCT / 3600 / TT : 0), TW, TR
  }' > "${out}"
echo "wrote ${out} ($(wc -l < "${out}" | tr -d ' ') lines) for ${label}: $(printf '%s\n' "${sel}" | wc -l | tr -d ' ') job ids"
