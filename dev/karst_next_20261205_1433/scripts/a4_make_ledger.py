import csv, re, subprocess, sys

REPO = "/Users/4482173/Documents/GitHub/karst"
OUT = "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/isolation/LEDGER.tsv"
CHECK_OUT = "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/isolation/LEDGER_check_db9893c.txt"

def show(path):
    return subprocess.run(["git", "-C", REPO, "show", "db9893c:" + path], capture_output=True, text=True, check=True).stdout.split("\n")

files = {p: show(p) for p in ["R/sparse-joint.R", "R/sparse-joint-convergence.R", "R/sparse-joint-rates.R",
                              "R/alfak-compat.R", "src/sparse_joint_model.h"]}
SJ, CV, RT, AC, MH = "R/sparse-joint.R", "R/sparse-joint-convergence.R", "R/sparse-joint-rates.R", "R/alfak-compat.R", "src/sparse_joint_model.h"
RD = " [RD]"  # location also holds real-data results (per the audit text); a developer does not open it

# Each row: id, choice, value, [(file, line, regex that must match that line)], class, evidence_now, kind, location, origin, strength, set_in
# The first location is the file_line of the ledger; the others are extra checks.
rows = []
def add(i, choice, value, locs, cls, ev, kind, where, origin="", strength="", set_in=""):
    rows.append(dict(id=i, choice=choice, value=value, locs=locs, cls=cls, ev=ev, kind=kind, where=where,
                     origin=origin, strength=strength, set_in=set_in))

RDNOTE = "The original evidence also included real data (inadmissible)."

add(1, "dt", "1", [(SJ, 990, r"^\s*dt = 1,")], "C", "Unit convention.", "convention", "audit row 1", "", "", "494d603 (2026-11-10)")
add(2, "beta (missegregation rate per copy per division)", "5e-5", [(SJ, 991, r"beta = 0\.00005,"), (AC, 639, r"pm = 0\.00005")], "R",
    "Origin: alfakR pm = 0.00005 and the ALFA-K paper's simulations. Kept after: beta-auto failed step 2 on e1-e3 sims; no short-interval rule passed on e1-e4 sims; drift term not separable from selection; noise v2-v7 and the dispersion-gate step 1 failed on sims; own-benchmark beta grid: x1 best; Tao closed the beta-from-data line 2026-11-20. " + RDNOTE + " Strength minor: simulations alone reject every alternative.",
    "simulation; convention", "validation/sparse_joint/beta_choice/README.md" + RD + "; benchmark/rc_1.1.4/REPORT.md" + RD + "; alfakR R/ALFA-K.R:318 (audit)", "C", "minor", "alfak2 5dde771 (2026-04-28); sparse joint 494d603 (2026-11-10)")
add(3, "birth_rate", "1 (division per unit of dt)", [(SJ, 992, r"birth_rate = 1,")], "C",
    "Unit convention; simulation checks of the rate (dev bench divides 0.9/day; rate_sensitivity table; design record 'The two rates').", "convention; simulation",
    "benchmark/sparse_two_timepoint; validation/sparse_joint/README.md (design record)", "", "", "494d603")
add(4, "birth_rate_log_sd (intercept prior SD)", "0.05", [(SJ, 993, r"birth_rate_log_sd = 0\.05,")], "S",
    "Design record 'Baseline birth rate supplied': free under a wide prior the baseline settled at 3-16/day against a true 0.9 on the dev bench.", "simulation",
    "validation/sparse_joint/README.md (design record)", "", "", "494d603")
add(5, "major_frequency", "0.01", [(SJ, 994, r"major_frequency = 0\.01,")], "S",
    "Design record 'Majors need a share and a count' (dev bench, 50-cell and 500/700-cell scenarios).", "simulation",
    "validation/sparse_joint/README.md (design record)", "", "", "494d603")
add(6, "major_count", "3", [(SJ, 995, r"major_count = 3,")], "S", "Same as row 5.", "simulation",
    "validation/sparse_joint/README.md (design record)", "", "", "494d603")
add(7, "max_states", "5000", [(SJ, 996, r"max_states = 5000,")], "C", "Computational bound (alfak2 max_nodes = 5000).", "mathematics", "audit row 7", "", "", "494d603")
add(8, "min_cn", "1", [(SJ, 997, r"min_cn = 1,")], "C", "Nullisomy lethal, as in alfakR / ALFA-K.", "convention", "audit row 8", "", "", "494d603")
add(9, "max_cn", "NULL (largest observed + 1)", [(SJ, 998, r"max_cn = NULL,"), (SJ, 1096, r"max_cn <- max\(observed_cn\) \+ 1L")], "C",
    "Mathematical choice.", "mathematics", "audit row 9", "", "", "494d603")
add(10, "shell_power", "0.85", [(SJ, 999, r"shell_power = 0\.85,"), (SJ, 170, r"\^shell_power")], "U",
    "No record of how 0.85 was chosen; never varied in any study found. The design record gives a dev-bench table (mean fitness falls almost linearly with distance) but not the choice.", "none recorded",
    "validation/sparse_joint/README.md (design record)", "", "", "494d603")
add(11, "shell_sd", "0.5", [(SJ, 1000, r"shell_sd = 0\.5,"), (MH, 77, r"coef_group\(k\) == 4")], "U", "No record.", "none recorded", "", "", "", "494d603")
add(12, "initial_frequency (mean log, sd)", "mean log(1e-5), sd 3", [(SJ, 1001, r"initial_frequency = c\(mean = log\(1e-5\), sd = 3\),")], "U",
    "Design record 'Priors on the frequency scale' argues for a frequency scale (dev bench), not for these numbers.", "none recorded",
    "validation/sparse_joint/README.md (design record)", "", "", "494d603")
add(13, "initial_state", "\"balance\"", [(SJ, 1002, r'initial_state = c\("balance", "free", "auto"\),')], "R",
    "Adopted after dev-bench development and held-out landscapes; 'auto' made default then reverted 2026-11-16 on paper ABM / missegregation sims (landscape r 0.58 vs 0.75, worse in 93%); corrected auto rule stopped, failed on the sims it was chosen on. " + RDNOTE + " Strength minor: the ABM regression alone decided.",
    "simulation", "validation/sparse_joint/cloud_level/rule/README.md" + RD, "S", "minor", "a58c572 (2026-11-11); auto 49aed09, reverted 64814c7 (2026-11-16)")
add(14, "auto_level", "1", [(SJ, 1003, r"auto_level = 1,"), (SJ, 1068, r'level > auto_level')], "R",
    "Rule confirmed on new sims (dev2, short2, diverse2; seed bases 101000-103000) with the threshold fixed before those fits. " + RDNOTE + " Strength contributing (default of an opt-in option); the audit's open point on the order of events is not confirmed in the repository.",
    "simulation", "validation/sparse_joint/cloud_level/README.md" + RD, "", "contributing", "49aed09 (2026-11-16)")
add(15, "history (NULL -> candidates)", "the interval, plus each of 30, 100, 300, 1000, 3000 divisions (divided by birth_rate) that is longer than it",
    [(SJ, 1004, r"history = NULL,"), (SJ, 467, r"c\(30, 100, 300, 1000, 3000\) / birth_rate")], "S",
    "short_interval/ study on the own simulator (seed bases 93000, held-out 94000) and dev-bench held-out; a free choice below the interval cost up to 26% RMSE on the dev bench; history as an outer parameter unreliable; 'history = recorded population age' rejected on sims.", "simulation",
    "validation/sparse_joint/short_interval/", "", "", "97726a6 (2026-11-13)")
add(16, "history choice rule", "single candidate with the lowest objective at the posterior mode (rule B), among finite objectives",
    [(CV, 441, r"sparse_joint_choose_candidate <- function"), (CV, 448, r"which\.min\(value\[pool\]\)")], "R",
    "Rule B chosen on 168 dev-bench and 377 paper ABM / missegregation fits (history_choice). " + RDNOTE + " Strength deciding, for one alternative: real data (inadmissible) were among the evidence on this alternative (averaging over the history candidates), which was never tested on simulations (open; candidate K1c of the beyond-the-prior study).",
    "simulation", "validation/sparse_joint/history_choice/", "S (rule); alternative untested", "deciding (for the alternative)", "marginal likelihood 97726a6; rule B cd342db (2026-11-19)")
add(17, "balance_sd", "1", [(SJ, 1005, r"balance_sd = 1,")], "S",
    "Design record: 0.3, 0.5 and 1 within 0.003 RMSE on the dev bench; tighter values moved the baseline to 1.2x.", "simulation",
    "validation/sparse_joint/README.md (design record)", "", "", "06609a1 (2026-11-11)")
add(18, "balance_level", "\"fixed\"", [(SJ, 1006, r'balance_level = c\("fixed", "free"\),')], "S",
    "cloud_level: a free level cost 18-24% RMSE on the dev-bench core (criterion 1 failed on sims). The rejection rests on criterion 1; real data were a confirmation arm and did not decide.", "simulation",
    "validation/sparse_joint/cloud_level/README.md" + RD, "", "", "'free' option added 49aed09 (2026-11-16)")
add(19, "balance_level_sd", "3", [(SJ, 1007, r"balance_level_sd = 3,")], "U", "No record.", "none recorded", "", "", "", "49aed09")
add(20, "calibration floor, deficit", "0.009, 0.6", [(SJ, 362, r"floor = 0\.009, deficit = 0\.6"), (SJ, 1008, r"calibration = sparse_joint_default_calibration,")], "R",
    "Gaussian-likelihood fit on 96 dev-bench datasets (0.0088, 0.617); refit in short_interval barely differs; sdcal stopped on v7 sims. " + RDNOTE + " Strength minor: the simulation criteria of the interval-form study failed on their own.",
    "simulation", "validation/sparse_joint/calibration_fit.R; validation/sparse_joint/short_interval/", "S", "minor", "06609a1 (2026-11-11)")
add(21, "calibration deficit_unobserved", "1.1", [(SJ, 362, r"deficit_unobserved = 1\.1\)")], "R",
    "unobserved_bias: smallest value keeping every simulated non-stress regime >= 0.90; confirmed once on 84 new sims (seed base 96000). " + RDNOTE + " Strength minor.",
    "simulation", "validation/sparse_joint/unobserved_bias/", "S", "minor", "ef84165 (2026-11-13)")
add(22, "series", "\"anchored\"", [(SJ, 1012, r'series = c\("anchored", "pairwise", "state_space"\),')], "R",
    "Only 'anchored' passed the e1/e3 gates on sims; series = 'auto' removed after its held-out check. " + RDNOTE + " Strength minor: the pre-set rule rejected 'auto' on one failure, and the audit says a simulation test (missegregation sims, 8 passages) fails on its own.",
    "simulation", "validation/sparse_joint/series_methods/README.md" + RD, "S", "minor", "51d1320 (2026-11-14)")
add(23, "intermediate", "\"majors\"", [(SJ, 1013, r'intermediate = c\("majors", "all"\),')], "S",
    "multi_timepoint: 288 simulated passaged cultures, 21/24 settings within 3% of ends; 'all' lost 1.31-1.44x at 200-cell bottlenecks.", "simulation",
    "validation/sparse_joint/multi_timepoint/", "", "", "712171f (2026-11-14)")
add(24, "intermediate_weight", "NULL (1 / max(1, dispersion) from a first fit)", [(SJ, 1014, r"intermediate_weight = NULL\) \{"), (SJ, 1174, r"if \(is\.null\(intermediate_weight\)\)")], "S",
    "Same study as row 23.", "simulation", "validation/sparse_joint/multi_timepoint/", "", "", "712171f")
add(25, "control, inner_control", "eval.max 200, iter.max 100; maxit 200, tol 1e-10", [(SJ, 1009, r"control = list\(eval\.max = 200, iter\.max = 100\),"), (SJ, 1010, r"inner_control = list\(maxit = 200, tol = 1e-10\),")], "C",
    "Numerical settings.", "mathematics", "audit row 25", "", "", "494d603")
add(26, "scale prior (dosage, curvature, interaction, residual)", "log sigma ~ N(log 0.01, 1.5^2)", [(SJ, 595, r"log_scale_prior_mean = rep\(log\(0\.01\), 4L\),"), (SJ, 596, r"log_scale_prior_sd = rep\(1\.5, 4L\),")], "S",
    "Stated rationale '1% per copy step, wide enough for 0.05-20%'; alternatives (lower centre, exponential prior, nested trend) rejected on sims (short_interval). The origin of the exact centre and SD is not recorded (audit: 'Facts not settled' 1).", "simulation",
    "validation/sparse_joint/short_interval/; audit row 26 (method tex, not opened)", "U", "", "494d603")
add(27, "scale bounds", "[log 1e-4, log 0.5]", [(CV, 330, r"lower = log\(1e-4\), upper = log\(0\.5\)")], "U", "No record.", "none recorded", "", "", "", "494d603")
add(28, "prior SD of a karyotype seen at the first time point", "10", [(SJ, 194, r"sd = ifelse\(seen_first, 10, initial_frequency\[\[2L\]\]\)")], "C",
    "'Essentially free' (mathematical).", "mathematics", "audit row 28", "", "", "494d603")
add(29, "karyotype seen only later: prior centre and SD", "its frequency at the earliest time point it was seen, scaled to the depth at t0; SD = initial_frequency sd (3)",
    [(SJ, 186, r"mean <- rep\(log\(depth\[\[1L\]\]\) \+ initial_frequency\[\[1L\]\], length\(y0\)\)"), (SJ, 194, r"initial_frequency\[\[2L\]\]")], "C",
    "Design argument (design record 'Priors on the frequency scale'). The SD shares row 12's unrecorded value.", "mathematics",
    "validation/sparse_joint/README.md (design record)", "", "", "494d603 (multi-column form 712171f)")
add(30, "model domain", "majors + one-step neighbours; observed karyotypes outside it left out of the likelihood and predicted at the observed level",
    [(SJ, 64, r"^sparse_joint_domain <- function"), (SJ, 71, r"labels <- union\(major_labels, format_karyotypes\(one_step_neighbours\(major, min_cn, max_cn\)\)\)")], "R",
    "Design record 'Decisions' (dev bench forward_study; every observed karyotype as a major was worse on sims). " + RDNOTE + " Strength deciding, for one alternative: real data (inadmissible) were among the evidence on this alternative (a larger domain); no simulation result for the larger-domain variants was found and their definitions are not in the repository.",
    "simulation", "validation/sparse_joint/README.md (design record); validation/sparse_joint/cloud_level/README.md" + RD, "S", "deciding (for the alternative)", "494d603")
add(31, "trend design", "intercept + per-chromosome dosage + curvature + shell term", [(SJ, 168, r"^sparse_joint_design <- function"), (SJ, 170, r"cbind\(1, dx, dx\^2,")], "S",
    "Design record; trend-shrinkage alternatives rejected on sims (short_interval); lattice-correlated residual screened on sims (lattice_residual).", "simulation",
    "validation/sparse_joint/short_interval/; validation/sparse_joint/lattice_residual/", "", "", "494d603")
add(32, "observation model", "Poisson at every time point", [(MH, 146, r"dpois\(y0\(i\)"), (MH, 147, r"dpois\(y1\(i\)")], "R",
    "No recorded choice at introduction. Challengers failed on sims: O (NB1) stopped on a criterion shown unreasonable on an e1 sim; drift-aware NB1 failed in the dev autorun; noise v4 NB term failed on C2/e4 sims. " + RDNOTE + " Strength minor.",
    "simulation", "dev autorun, simulation part (path as in the audit, not opened)", "U", "minor", "494d603")
add(33, "convergence check tolerances; karst.convergence_restarts and karst.choose_accepted off", "eigen 2e-3, objective 1e-3, gradient 0.05, step 1e-3; both options FALSE",
    [(CV, 49, r"sparse_joint_convergence_tolerance <- c\(eigen = 2e-3, objective = 1e-3, gradient = 0\.05, step = 1e-3\)"), (CV, 365, r'karst\.convergence_restarts", FALSE'), (CV, 444, r'karst\.choose_accepted", FALSE')], "S",
    "convergence/: thresholds from 420 dev-bench candidate fits; restarts raised acceptance 73% -> 77% at 2.2x time (sims).", "simulation",
    "validation/sparse_joint/convergence/", "", "", "712171f; 50415cf / cd342db")
add(34, "fit_sparse_joint_rates() defaults", "n_rates = 3, point = \"lowest\"", [(RT, 67, r"n_rates = 3L,"), (RT, 68, r'point = c\("lowest", "centre"\)')], "S",
    "Dev-bench rate sweeps (design record 'The two rates'); beta_range coverage on e4 sims.", "simulation",
    "validation/sparse_joint/README.md (design record)", "", "", "06609a1 / 6db7871 (2026-11-11); beta_range d37a908")
# as_alfak / alfak_compat
add(35, "as_alfak minobs", "20", [(AC, 384, r"minobs = 20,")], "C", "alfakR alfak() default.", "convention", "alfakR R/ALFA-K.R:314 (audit)", "", "", "a58c572 (2026-11-11)")
add(36, "as_alfak nboot", "45", [(AC, 384, r"nboot = 45,")], "C", "alfakR default.", "convention", "alfakR", "", "", "a58c572")
add(37, "as_alfak n0, nb", "1e5, 1e7", [(AC, 384, r"n0 = 1e5, nb = 1e7,")], "C", "alfakR defaults.", "convention", "alfakR", "", "", "a58c572")
add(38, "as_alfak correct_efflux", "FALSE", [(AC, 384, r"correct_efflux = FALSE,")], "C", "alfakR default.", "convention", "alfakR", "", "", "a58c572 (formula fixed 42d13a9)")
add(39, "as_alfak xval", "TRUE", [(AC, 385, r"xval = TRUE,")], "C", "alfakR behaviour.", "convention", "alfakR", "", "", "a58c572")
add(40, "as_alfak xval_target", "\"model\"", [(AC, 385, r'xval_target = c\("model", "own"\)')], "C",
    "Design; the default was left alone on purpose (decision D3a, 1.1.4 rc).", "convention", "NEWS.md (1.1.4)", "", "", "'model' since a58c572; 'own' added 50e5889 (2026-11-26)")
add(41, "as_alfak xval_resample, xval_seed", "TRUE, 1", [(AC, 386, r"xval_resample = TRUE, xval_seed = 1L")], "C",
    "Mimic alfak's one bootstrap draw.", "convention", "NEWS.md (1.1.4)", "", "", "50e5889")
add(42, "as_alfak seed", "NULL", [(AC, 386, r"seed = NULL\)")], "C", "Reproducibility; NULL = old behaviour.", "convention", "NEWS.md (1.1.4 rc 2)", "", "", "db9893c (2026-12-04)")
add(43, "as_alfak first_time, landscape_data_output", "0, FALSE", [(AC, 385, r"landscape_data_output = FALSE, first_time = 0,")], "C",
    "alfakR time axis and default.", "convention", "alfakR", "", "", "1b949d3, a58c572")
add(44, "alfak_compat pm", "5e-5", [(AC, 639, r"pm = 0\.00005")], "C", "alfakR pm default (same value as row 2).", "convention", "alfakR R/ALFA-K.R:318", "", "", "a58c572")

assert len(rows) == 44 and [r["id"] for r in rows] == list(range(1, 45))
for r in rows:
    r["status"] = "inherited-ok" if r["cls"] in ("C", "S") else "open"

# every location under a sealed root must carry [RD] (LEDGER_FORMAT 4.4 rule 5)
SEALED = "/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433/isolation/SEALED.tsv"
roots = [l.split("\t")[0].rstrip("/") for l in open(SEALED).read().split("\n")[1:] if l.strip()]
roots = [r for r in roots if r.startswith(REPO + "/")]
def sealed(loc):
    path = loc.split(" ")[0].split("(")[0].rstrip(";").rstrip("/")
    absolute = REPO + "/" + path
    return any(absolute == r or absolute.startswith(r + "/") for r in roots)
def tag_location(loc):
    """Put [RD] after the path of a location under a sealed root (once)."""
    loc = loc.strip()
    if sealed(loc.replace(" [RD]", "")):
        loc = loc.replace(" [RD]", "")
        parts = loc.split(" ", 1)
        loc = parts[0] + " [RD]" + ((" " + parts[1]) if len(parts) > 1 else "")
    return loc
for r in rows:
    r["where"] = "; ".join(tag_location(x) for x in r["where"].split(";"))

# verify every location against db9893c
lines_out = []
bad = 0
for r in rows:
    for (f, ln, rx) in r["locs"]:
        text = files[f][ln - 1] if ln - 1 < len(files[f]) else ""
        ok = re.search(rx, text) is not None
        bad += (not ok)
        lines_out.append("%s\t%s:%d\t%s\t%s" % (r["id"], f, ln, "OK" if ok else "FAIL", text.strip()[:110]))
open(CHECK_OUT, "w").write("id\tfile:line\tresult\tline at db9893c\n" + "\n".join(lines_out) + "\n")

cols = ["id", "choice", "value", "file_line", "audit_class", "evidence_now", "evidence_kind", "evidence_location", "status",
        "origin_class", "r_strength", "set_in", "package", "date", "gate", "supersedes", "note"]
ORDER = ["simulation", "simulation_earlier", "card", "mathematics", "literature", "convention"]
def kinds(k):
    if k.strip() == "none recorded":
        return "none"
    parts = ["simulation_earlier" if x.strip() == "simulation" else x.strip() for x in k.split(";")]
    return "; ".join(sorted(set(parts), key=ORDER.index))
DEVBENCH = {4, 5, 6, 15, 17, 20, 21, 33, 34}
def note(r):
    n = []
    if r["id"] in DEVBENCH:
        n.append("test bed (dev bench) was designed to resemble real data (audit, Decisions item 1)")
    if r["id"] in (16, 30):
        n.append("strength 'deciding' is for the alternative (averaging over histories; a larger domain), not for the current value; neither alternative was tested on simulations")
    if r["id"] == 2:
        n.append("external value; no estimate of beta from counts (PLAN section 3)")
    return "; ".join(n) if n else "NA"
def na(x):
    x = x.strip()
    return x if x else "NA"
with open(OUT, "w", newline="") as fh:
    w = csv.writer(fh, delimiter="\t", lineterminator="\n", quoting=csv.QUOTE_NONE, quotechar=None)
    w.writerow(cols)
    for r in rows:
        f, ln, _ = r["locs"][0]
        origin = na(r["origin"]).split(" ")[0]
        origin = origin if origin in ("C", "S", "U") else "NA"
        strength = na(r["strength"]).split(" ")[0]
        w.writerow([r["id"], r["choice"], r["value"], "%s:%d" % (f, ln), r["cls"], r["ev"], kinds(r["kind"]),
                    na(r["where"]), r["status"], origin, strength, na(r["set_in"]), "A4", "2026-12-05", "NA", "NA", note(r)])

# ---- study rows (id 45 onward): choices of RULES.md section 6 and the main-session rulings ----
RULES_ = "isolation/RULES.md"
PMC = "https://pmc.ncbi.nlm.nih.gov/articles/PMC8396073/"
study = []
def srow(i, choice, value, file_line, ev, kind, where, set_in, note_="NA", pkg="A4", supersedes="NA", date="2026-12-05"):
    study.append([str(i), choice, value, file_line, "NA", ev, kind, where, "kept-as-inherited" if i == 74 else ("superseded" if i in SUPERSEDED else "proposed"), "NA", "NA", set_in, pkg, date, "NA", supersedes, note_])
S6 = "(chosen by A1; entered by A4)"
SUPERSEDED = {73, 80, 85, 86, 87, 90, 95}  # replaced by rows 92-97 (DESIGN v3)
srow(45, "Salehi summary: minimum cells of a time point", "100", RULES_ + " section 6.6",
     "A share written to 0.01 needs n >= 100; the standard error of a share is at most 0.05 at n = 100; entropy bias grows as n falls (Miller-Madow); consistent with PLAN.md section 6 (B4).",
     "mathematics", RULES_ + " section 6.6", RULES_ + " section 6.6 " + S6)
srow(46, "Salehi summary: cells bins", "100-199, 200-499, 500-999, 1000-1999, 2000-4999, 5000 and more", RULES_ + " section 6.7",
     "Cells are written as a bin, not as a number, so that no row can be matched to a published cell count; the bins were fixed before any data were read.",
     "mathematics", RULES_ + " sections 6.7 and 6.10 point 3", RULES_ + " section 6.7 " + S6)
srow(47, "Salehi summary: rule that merges bins", "while a bin with at least one row has fewer than 5, merge the lowest such bin with the next higher bin that has a row, else the next lower one", RULES_ + " section 6.7",
     "Keeps every written bin at 5 rows or more, so that a bin leaves at least 5 candidates for a row.", "mathematics", RULES_ + " sections 6.7 and 6.10 point 3", RULES_ + " section 6.7 " + S6)
srow(48, "Salehi summary: minimum group size", "5 rows per (system type, cells bin)", RULES_ + " section 6.7",
     "A bin of at least 5 rows gives a chance of at most 1/5 to name the time point of a row, and 1/20 to name both rows of a pair.",
     "mathematics", RULES_ + " section 6.10 point 3", RULES_ + " section 6.7 " + S6)
srow(49, "Salehi summary: rounding", "every share and ratio rounded to 0.01, written with two decimals", RULES_ + " section 6.7",
     "Two synthetic checks (random compositions, no real data) showed that a share at two decimals does not fix n; at three decimals it does.",
     "mathematics", RULES_ + " section 6.10 point 3; log/A1.md", RULES_ + " section 6.7 " + S6)
srow(50, "Salehi summary: ratios written in place of counts", "karyotypes_per_cell = K / n; evenness = ln(effective number) / ln(K), 1 when K = 1", RULES_ + " section 6.7",
     "Counts K and the effective number would give n back; the two ratios leave a wide consistent range of n (synthetic checks).",
     "mathematics", RULES_ + " sections 6.7 and 6.10 point 3", RULES_ + " section 6.7 " + S6)
srow(51, "Salehi summary: diversity index", "effective number of karyotypes = Hill number of order 1, exp(-sum p ln p), natural logarithm, no bias correction", RULES_ + " section 6.5",
     "Order 0 is the number of karyotypes and order infinity is the inverse of the largest share, so order 1 adds the third distinct summary.",
     "mathematics", RULES_ + " section 6.5, note 5", RULES_ + " section 6.5 " + S6)
srow(52, "Salehi summary: step classes from the modal karyotype", "d = sum over 22 autosomes of |k_j - m_j|; classes {0}, {1}, {2}, {3}, {4}, {5 or more}; ties of the mode averaged", RULES_ + " section 6.5, statistic 6",
     "KARST's model domain is the majors and their one-step neighbours and its scores use distances 0, 1 and 2; finer classes far out would add columns without use; averaging keeps the statistic invariant under relabelling.",
     "mathematics", RULES_ + " sections 6.4 and 6.5, note 6", RULES_ + " section 6.5 " + S6)
srow(53, "Salehi summary: ploidy classes", "by S = sum of copy numbers over 22 autosomes: <= 32; 33-54; 55-76; 77-98; >= 99 (mean copy number below 1.5; 1.5 to below 2.5; 2.5 to below 3.5; 3.5 to below 4.5; 4.5 or more)", RULES_ + " section 6.5, statistic 7",
     "Nearest whole ploidy, a half counted upward; S/22 uses each chromosome once, so no chromosome identity enters.", "mathematics", RULES_ + " section 6.5, note 7", RULES_ + " section 6.5 " + S6)
srow(54, "Salehi summary: row order", "rows sorted by all columns as written, then permuted once with set.seed(982459981); rows <- rows[sample.int(nrow(rows)), ]", RULES_ + " section 6.7",
     "The sort first makes the final order a function of the set of rows alone; without it the public seed and the script's read order would restore the original order.",
     "mathematics", RULES_ + " sections 6.7 and 6.10 point 2", RULES_ + " section 6.7 " + S6)
srow(55, "Salehi summary: seed", "982459981 = first 8 hexadecimal digits of SHA-256 of the key kn_salehi_summary (3a8f264d) as an integer modulo 2147483647",
     RULES_ + " section 6.7",
     "Seed convention of rc_seed_of() in benchmark/benchmark_rc/Code/common/repro.R; checked by A4: SHA-256 of kn_salehi_summary starts with 3a8f264d = 982459981 (< 2147483647).",
     "mathematics", RULES_ + " section 6.7; benchmark/benchmark_rc/Code/common/repro.R:25-29", RULES_ + " section 6.7 " + S6,
     "follows the benchmark_rc convention; no data enter the key")
srow(56, "Salehi summary: system types", "PDX or cell_line for each included line, taken from the paper's description with a quote in the script header, not inferred from the data", RULES_ + " section 6.7",
     "The paper states the system type of each line.", "literature", PMC + " (the quote is in steward/salehi_summary.R header)", "log/MAIN.md 2026-12-05 (main session) with " + RULES_ + " section 6.7")
srow(57, "Salehi summary: base line without a published system type", "any base line SA<digits> that the paper gives no system type for is excluded (today SA000 and SA001); its files are hashed for the manifest, counted and never opened", "log/MAIN.md",
     "The paper gives no system type for such a line, and the system type may not be inferred from the data.", "literature", PMC, "log/MAIN.md 2026-12-05 (main session ruling, general rule after A5 R2-2)",
     "supersedes the narrower wording that named SA000 only; same row")
srow(58, "Salehi summary: what a time point is", "one set of cells of one lineage at one passage, counted once however many trajectories contain it; same identifier, or identical counts over identical karyotypes", RULES_ + " section 6.4",
     "Definition; avoids counting a time point twice (the overlap of trajectories) without writing any identifier.", "mathematics", RULES_ + " section 6.4", RULES_ + " section 6.4 " + S6)
srow(59, "Salehi summary: karyotype and missing values", "integer copy-number vector over the 22 autosomes as provided; no call, rounding or imputation; a cell with a missing or non-integer entry on any autosome is left out", RULES_ + " section 6.4",
     "Input karyotypes are taken as correct (PLAN.md section 3); an invented value would be a copy-number call.", "mathematics", RULES_ + " section 6.4", RULES_ + " section 6.4 " + S6)
srow(60, "Salehi summary: whitelist of statistics", "cells, distinct karyotypes, share of the largest clone, share of karyotypes seen once, effective number, steps from the modal karyotype, share of cells by ploidy class", RULES_ + " section 6.2",
     "Each is a statistic within one time point, invariant when chromosomes are permuted or karyotypes relabelled; nothing across time points.", "mathematics", RULES_ + " sections 6.2 and 6.4; PLAN.md section 14, D2", RULES_ + " section 6.2 " + S6,
     "decision D2 of Tao (PLAN.md section 14), confirmed 2026-12-05")
srow(61, "Salehi interval table: pooled", "one table, not split by system type, line or lineage", "steward/salehi_intervals.tsv; " + RULES_ + " section 6.8",
     "Pooling leaves no key that links a row of the interval table to a row of the summary; a split by system type would need its own count rule.", "mathematics", RULES_ + " sections 6.8 and 6.10 point 4", "log/MAIN.md 2026-12-05 (A3-1: back to pooled) with " + RULES_ + " section 6.8")
srow(62, "Salehi interval table: bins in passages", "1, 2, 3, 4, 5-9, 10 and more", RULES_ + " section 6.8",
     "Fixed before any data were read; not fitted to Salehi.", "mathematics", RULES_ + " section 6.8", RULES_ + " section 6.8 " + S6)
srow(63, "Salehi interval table: bins in days", "1-6, 7-13, 14-29, 30-59, 60-119, 120-239, 240 and more", RULES_ + " section 6.8",
     "A doubling series from one week, fixed before any data were read; not fitted to Salehi.", "mathematics", RULES_ + " section 6.8", RULES_ + " section 6.8 " + S6)
srow(64, "Salehi interval table: what is counted", "one interval per pair of consecutive time points of one lineage, each pair once; taken before the cell filter; days and passages kept as two separate distributions; days are whole days, a half rounded upward", RULES_ + " section 6.8",
     "Before the cell filter the table does not depend on the cell counts; separate distributions never give the joint one.", "mathematics", RULES_ + " sections 6.8 and 6.10 point 4", RULES_ + " section 6.8 " + S6)
srow(65, "Cards: cells per time point of a non-Salehi source", "minimum, median and maximum per data set (no list per time point)", "cards/SCHEMA.md; " + RULES_ + " section 7",
     "A card gives ranges per arm, never a list of values per time point (RULES section 7).", "mathematics", RULES_ + " section 7", "log/MAIN.md 2026-12-05 (A1-1 ruling)")
srow(66, "Modes check (D8): data basis", "this study's simulated fits only", "PLAN.md section 8.3, D8",
     "A share computed over real and simulated fits together mixes in real data; the multi-mode check of the earlier study is background only.", "mathematics", "log/MAIN.md 2026-12-05 (A1 ruling 4); PLAN.md section 2", "log/MAIN.md 2026-12-05 (main session ruling)")


# ---- rows 67-91: design/DESIGN.md section 13 (C5a, version 2); DESIGN.md row numbers 1-25 become ids 67-91 ----
C5A = [
    (67, 'Condition matrix', '75 conditions (5 + 3 + 18 + 3 + 28 + 12 + 6) with the levels of section 2', 'section 2', 'The sets and counts of the plan, made exact; levels from the definition note.', 'mathematics', 'PLAN.md 7.3; landscape/DEFINITION.md sections 1, 2, 6', None),
    (68, 'Strengths of the A, E, P, T components', 'first level at strength 1.6, second level at 0.4', 'section 2.5', 'The existing levels have equal founder SD (definition note); two strengths give a factor 3.9. Truth-only prototype: 0 rejected draws in 140 mixtures.', 'simulation; mathematics', 'landscape/DEFINITION.md 13 point 4; landscape/proto/out/p05_levels.tsv; design/proto/out/c5a_levels.tsv, c5a_mixtures.tsv', None),
    (69, 'M-F pure levels', "the mixture's own components (same seed and constructor)", 'section 2.5', 'A control that differs from the mixture only by the gate, the amplitudes and the height field.', 'mathematics', 'this row', None),
    (70, 'M-X pairs', 'all six pairs of G:0.4, T:12@0.4, K:k4, S:shared; patch 4, gradual', 'section 2.7', 'All pairs of four fixed specifications, so none is picked. Truth-only prototype: 0 rejected draws in 60.', 'simulation; mathematics', 'design/DESIGN.md section 2.7; design/proto/out/c5a_mixtures.tsv', None),
    (71, 'Pairing blocks', '28 blocks; conditions share a base seed only where section 3.1 says', 'section 3.1', 'Shared keys mean shared draws (definition note); pairing only where the shared draws make a real pairing.', 'mathematics', 'landscape/DEFINITION.md 10; design/DESIGN.md section 3.1', None),
    (72, 'Split', 'replicates 1-15 development, 16-30 sealed; T, S, M-X sealed only', 'section 3.2', 'Decisions D5 and D9 of the plan.', 'mathematics', 'PLAN.md 14 (D5, D9)', None),
    (73, 'ABM-alfak base landscapes', 'the five lowest replicates of each half of every block', 'section 3.3', 'D9 (5 and 5), on the same base seeds as ABM-Karst so that the generators are compared on the same landscapes.', 'mathematics', 'PLAN.md 14 (D9)', None),
    (74, 'Simulator settings', '5e4 diploid founders; steps of 0.1 day; thinning to 1% above 2e6 cells; no passage records', 'section 3.3', 'Settings of the copied simulators, kept as inherited, not re-derived.', 'convention', 'benchmark/benchmark_rc/Code/review/sim/README.md (unit and software convention)', 'inherited, not a new choice (main session ruling, D1): status kept-as-inherited with the marker kind convention (LEDGER_FORMAT 4.2); the study-row check accepts a kept-as-inherited row with a 4.2 marker (C6 m7)'),
    (75, 'Qualification reads development landscapes only', 'Q1-Q5 on the 15 development base landscapes per condition', 'section 3.4', "A sealed item is read only at confirmation (plan, section 3). Main session's ruling 7.", 'mathematics', 'PLAN.md 3; design/DESIGN.md section 14b', None),
    (76, 'Conditions with the extra rates', 'x4 and x16 on 23 conditions by the fractions of section 4', 'section 4', 'Balanced fractions fixed before any population exists; every landscape group and every factor level has all three rates.', 'mathematics', 'PLAN.md 7.3; design/DESIGN.md section 4', None),
    (77, 'Base seeds', '165000 + 100 x (block - 1) + replicate; 720 in use; 7 replaced by reserves', 'section 6.1; design/seed_check/out/base_seeds.tsv', "0 collisions in the register's six checks; 0 hits and 0 duplicates among landscape-building seeds after the replacements.", 'mathematics', 'design/seed_check/out/register_check.tsv, derived_check.tsv, replaced_reasons.tsv', None),
    (78, 'Seed keys', 't0, pop, obs, obs_sub, pilot_obs, fit, fc, boot; common random numbers within a block', 'section 6.2', 'Identity keys without a path (plan, section 3).', 'mathematics', 'PLAN.md 3; design/DESIGN.md section 6.2', None),
    (79, 'Interval rule', 'quartiles of the interval in estimated divisions when at least 10 tier-1 data sets give them (x 1.5416 days), else in days over PDX, organoid, cell line', 'section 7.2', "Card quartiles; the founder's division time follows from the simulators' rate formula. Main session's ruling 3.", 'card; mathematics', 'cards/DESIGN_RANGES.tsv (rows of section 7.7); landscape/DEFINITION.md 7', None),
    (80, 'Depths of the two-time-point observation grid (cells per time point)', 'lower quartile, median and upper quartile of the verified tier-1 cards, two significant digits', 'section 7.3', 'Quartiles of cells_per_timepoint_qc over the verified cards; the cells bins of the Salehi summary as a second source, as a range only.', 'card', 'cards/DESIGN_RANGES.tsv; cards/salehi_timepoint_summary.tsv columns cells_lo, cells_hi', 'design/DESIGN.md section 7.3 replaces the invented example pointer design/OBSERVATION.md of LEDGER_FORMAT section 7'),
    (81, 'Series designs', '4 and 8 time points spaced by the median interval, at the median depth; nested with T2-i2-d2', 'section 7.1', "A card's interval is the time between consecutive time points.", 'card; mathematics', 'cards/DESIGN_RANGES.tsv; design/DESIGN.md section 7.1', None),
    (82, 'Shortest interval of criterion N-b', 'the three designs at I_1', 'section 7.5', 'The lower quartile of the card intervals.', 'card', 'cards/DESIGN_RANGES.tsv', None),
    (83, 'Forecast horizons', "I_1, I_2, I_3 after each design's last training day", 'section 7.5', 'The card range of the time to the next time point.', 'card', 'cards/DESIGN_RANGES.tsv', None),
    (84, 'Placeholder intervals and depths', '180, 360, 1080 days; 50, 200, 500 cells; dry runs only', 'section 7.6', 'A dry run needs some numbers and its result supports no choice; the values are replaced by rows 79 and 93 before any population is simulated (row 93 supersedes 80).', 'mathematics', 'design/DESIGN.md section 7.6', 'inherited from the own benchmark; test bed matched to real data (inadmissible)'),
    (85, 'Day of the first time point', 'per base seed, the first active day of a seeded permutation of 30, 60, 120, 240, 480, 960, 1440, 1920, 2400; starting set 60-1440', 'section 8.1; design/seed_check/out/t0_draw.tsv', "The age of a line at its first time point is unknown, so it is drawn. Main session's ruling 1.", 'mathematics', 'design/DESIGN.md sections 8.1 and 14b', None),
    (86, 'Span check of the simulated first time points', '5% and 95% quantiles of the simulated statistics against the 10% and 90% quantiles of columns 4-13 of the Salehi summary, by system type and cells bin; ploidy columns reported', 'section 8.2', 'The summary sets the range that the simulated time points should cover (RULES.md 4 and 6.9); no model is scored.', 'card', 'cards/salehi_timepoint_summary.tsv (column quantiles by system type)', None),
    (87, 'Widening rule', 'add day 30 (earlier) or the next of 1920, 2400 (later, if the runaway rule allows); else label and report', 'section 8.3', 'Fixed before any population exists; changes only the candidate days.', 'mathematics', 'design/DESIGN.md section 8.3', None),
    (88, 'Record days', 'every 30 days to END, the design days and the target days of the base seed', 'section 9', 'What the designs, the forecasts and the informative rule need.', 'mathematics', 'design/DESIGN.md section 9', None),
    (89, 'Reference design of rule Q4', 'T2-i2-d2 (last training day T0 + I_2)', 'section 9', 'The median design of the grid.', 'mathematics', 'design/DESIGN.md section 9; landscape/DEFINITION.md 9.7', None),
    (90, 'Pilot set', '14 conditions, 18 condition-rate cells, base seeds 160501-160510, both generators', 'section 10', "Covers the extremes of cost and of fitness; calibration seeds only. Main session's ruling 6 for rows 79 and 80.", 'mathematics', 'design/DESIGN.md section 10; design/seed_check/out/register_check.tsv', None),
    (91, 'Runaway rule', 'truth-invalid when f x 0.1 exceeds 1 among karyotypes at 1%; median speed ratio at most 2; limits 10% (pilot) and 20% (production)', 'section 11', "The first bound is the simulators' division rule; 2, 10% and 20% are conventions fixed before any population exists.", 'mathematics', 'landscape/DEFINITION.md 7; design/DESIGN.md section 11', None),
]
for (i, ch, val, fl, ev, kind, where, note_) in C5A:
    path_line = "design/DESIGN.md " + fl.split("; ")[0] + ("; " + fl.split("; ")[1] if "; " in fl else "")
    srow(i, ch, val, path_line, ev, kind, where, "design/DESIGN.md Version 2", note_ or "NA", pkg="C5a")


# ---- rows 92-102: design/DESIGN.md version 3, section 13 (rows 7, 14, 19, 20, 21, 24 changed: old ids 73, 80, 85, 86, 87, 90 superseded; rows 26-30 new). DESIGN row 8 unchanged here: id 74 kept as set. ----
V3 = [
    (92, 73, 'ABM-alfak base landscapes', 'the first five slots of each half of every block (slots 1-5 and 16-20); a reserve takes the slot of the replicate it replaces', 'section 3.3; design/seed_check/out/base_seeds.tsv column abm_alfak', 'D9 (5 and 5), on the same base seeds as ABM-Karst so that the generators are compared on the same landscapes.', 'mathematics', 'PLAN.md 14 (D9); design/DESIGN.md section 14c (m1)'),
    (93, 80, 'Depths of the two-time-point observation grid (cells per time point)', 'lower quartile, median and upper quartile of the verified tier-1 cards, two significant digits; before-QC counts included and flagged', 'section 7.3', 'Quartiles of cells_per_timepoint_qc over the verified cards; the cells bins of the Salehi summary as a second source, pooled, as a range only.', 'card', 'cards/DESIGN_RANGES.tsv; cards/salehi_timepoint_summary.tsv columns cells_lo, cells_hi'),
    (94, 85, 'Day of the first time point', 'per base seed, the first active day of a seeded permutation of the doubling series 30, 60, 120, 240, 480, 960, 1920, 3840; starting set 60-1920; day 1440 not used', 'section 8.1; design/seed_check/out/t0_draw.tsv', 'The age of a line at its first time point is unknown, so it is drawn; a doubling series has equal steps on the log scale. Rulings 1 and M1.', 'mathematics', 'design/DESIGN.md sections 8.1, 14b and 14c'),
    (95, 86, 'Span check of the simulated time points', '5% and 95% quantiles of the simulated bag (every training time point of the two-time-point designs, three depths, pooled) against the 10% and 90% quantiles of columns 4-13 of the Salehi summary, pooled over all rows; ploidy columns reported', 'section 8.2', 'The summary sets the range that the simulated time points should cover (RULES.md 4 and 6.9), used as one unordered bag; no model is scored. Rulings M2 and on 6.9.', 'card', 'cards/salehi_timepoint_summary.tsv (column quantiles over all rows)'),
    (96, 87, 'Widening rule', 'if a judged column is not spanned, add day 30 and day 3840, each if the runaway rule allows; ends still not reached are labelled not reachable by age and reported', 'section 8.3', 'Fixed before any population exists; changes only the candidate days. Ruling m2.', 'mathematics', 'design/DESIGN.md section 8.3'),
    (97, 90, 'Pilot set', '14 conditions, 18 condition-rate cells, base seeds 160501-160510, both generators; run again with T + I_a added once the intervals are known', 'section 10', 'Covers the extremes of cost and of fitness; calibration seeds only. Rulings 6 and m4.', 'mathematics', 'design/DESIGN.md section 10; design/seed_check/out/register_check.tsv'),
    (98, None, 'Truth-invalid condition x design cells', 'removed from the scored set for every configuration, the default included, before stage 2; list made from the development half by generator and rate; label and count reported', 'section 11, consequence 4', 'A broken truth is a property of the simulation that no configuration can change; fixed before any fit. Ruling M3.', 'mathematics', 'design/DESIGN.md sections 11 and 14c'),
    (99, None, 'Storage of the matched-strength scale c', 'recomputed at run time, or stored as hexadecimal text or RDS; never decimal text', 'section 2.4', 'Decimal text of 17 digits does not always give the double back (definition note). Ruling M4.', 'simulation; mathematics', 'landscape/DEFINITION.md 13b point 1; landscape/proto/out/p10_stored_doubles.tsv'),
    (100, None, 'Nesting of the depths', 'D_1 inside D_2 inside D_3: D_2 a subsample of the D_3 draw, D_1 a subsample of the D_2 cells', 'section 7.4', 'Depth comparisons are paired only if the smaller sample is part of the larger. Ruling m6.', 'mathematics', 'design/DESIGN.md section 7.4'),
    (101, None, 'Value of a data set in the design ranges', 'its median; the midpoint of minimum and maximum when the median is not_reported; before-QC counts included and flagged; the open top cells bin of the Salehi summary with its lower edge', 'sections 7.2, 7.3, 7.7', 'A convention for incomplete card fields, fixed before the cards are summarised. Ruling m3.', 'mathematics', 'cards/SCHEMA.md 4.3, 4.4; design/DESIGN.md section 14c'),
    (102, None, 'Attempts above 9', 'the builder stops and the case goes to the main session; nothing is replaced without a ruling', 'section 6.3', 'The seed check covers attempts 0-9 only. Ruling m5.', 'mathematics', 'design/DESIGN.md section 6.3; design/seed_check/out/derived_check.tsv'),
]
for (i, sup, ch, val, fl, ev, kind, where) in V3:
    path_line = "design/DESIGN.md " + fl.split("; ")[0] + ("; " + fl.split("; ")[1] if "; " in fl else "")
    srow(i, ch, val, path_line, ev, kind, where, "design/DESIGN.md Version 3", ("replaces row %d (DESIGN v3 changed it)" % sup) if sup else "NA", pkg="C5a", supersedes=str(sup) if sup else "NA")


# ---- rows 103-105: design/DESIGN.md version 3.1, section 13 (row 20 changed: id 95 superseded; rows 31, 32 new) ----
V31 = [
    (103, 95, 'Span check of the simulated time points', '5% and 95% quantiles of the simulated bag (every training time point of the two-time-point designs; all three depths pooled, but only depths of at least 100 cells for karyotypes_per_cell, singleton_karyotype_share and evenness) against the 10% and 90% quantiles of columns 4-13 of the Salehi summary, pooled over all rows; ploidy columns reported', 'section 8.2', 'The summary sets the range that the simulated time points should cover (RULES.md 4 and 6.9), used as one unordered bag; no model is scored. Rulings M2 and on 6.9.', 'card', 'cards/salehi_timepoint_summary.tsv (column quantiles over all rows)'),
    (104, None, 'Rounding of the interval and depth quartiles', "half up, floor(x + 0.5): whole days for intervals; two significant digits for depths; R's round-half-to-even is not used", 'section 7.2 (Rounding); section 7.3', 'A fixed, platform-independent convention; half-to-even would move a value ending in .5 by one day or one unit in either direction. Section 14d, 1.', 'mathematics', 'design/DESIGN.md sections 7.2 and 14d'),
    (105, None, 'Depths that enter the span check', 'karyotypes_per_cell, singleton_karyotype_share and evenness: simulated time points at depths of at least 100 cells only; largest_clone_share and the step shares: all depths; smaller depths reported beside', 'section 8.2 (Depth)', 'The three columns depend on the number of cells, and the Salehi summary holds no time point below 100 cells (RULES.md 6.6). Section 14d, 2.', 'card; mathematics', 'isolation/RULES.md 6.6; cards/salehi_timepoint_summary.tsv (column cells_lo); design/DESIGN.md section 14d'),
]
for (i, sup, ch, val, fl, ev, kind, where) in V31:
    path_line = "design/DESIGN.md " + fl.split("; ")[0] + ("; " + fl.split("; ")[1] if "; " in fl else "")
    srow(i, ch, val, path_line, ev, kind, where, "design/DESIGN.md Version 3.1", ("replaces row %d (DESIGN v3.1 changed it)" % sup) if sup else "NA", pkg="C5a", supersedes=str(sup) if sup else "NA")


# ---- rows 106-118: design/RATE_PILOT.md version 1.1, section 7 (package C5a-R) ----
RP = [
    (106, 'Unit of the generating rate in both ABMs', 'beta of ABM-Karst (beta) and ABM-alfak (p_missegregation) = the literature rate per chromosome copy per division, unchanged', 'section 1.4', 'Both ABMs let each of the N copies of a dividing cell missegregate independently with probability beta, +-1 to the daughters; the sources define the rate per copy and division.', 'mathematics; literature', 'landscape/code/sim/abm_karst/abm.cpp lines 91-104, 207-261; landscape/code/env/src_public/abm_core.cpp lines 119-189, 397-426; landscape/code/sim/sim_api.R lines 151, 168; cards/DESIGN_RANGES.md 4.1', 'ABM-alfak keeps its extra loss of a share beta of divisions (inherited)'),
    (107, 'Source range of the literature rates', '0.00011 to 0.01 per copy per division (cancer cell lines, whole row)', 'section 2.1', 'Lowest and highest source value of the human cancer cell-line row; the whole row is used, not cut towards high CIN.', 'card', 'cards/DESIGN_RANGES.tsv line 76 (missegregation_rate, cell_line_cancer)', None),
    (108, 'Rate levels of the pilot', 'lit1 0.00011, lit2 0.00049, lit3 0.0022, lit4 0.01', 'section 2.2', 'Four levels equally spaced on the log scale between the two ends of the source range, rounded half up to two significant digits; step about x4.5.', 'card; mathematics', 'cards/DESIGN_RANGES.tsv line 76; design/RATE_PILOT.md section 2.3; design/DESIGN.md 7.2 (rounding)', 'fixed before any population at these rates; no span table or r4/r16 result was read'),
    (109, 'Role of the non-cancer range', 'lower reference only, no level; lit1 and lit2 lie inside it, lit3 and lit4 above it', 'section 2.4', 'The brief names it as a lower reference; r1 = 5e-5 lies below every non-zero human value.', 'card', 'cards/DESIGN_RANGES.tsv line 77; cards/DESIGN_RANGES.md 4.5', None),
    (110, 'Rate sources not used for the levels', 'overlaps_test_data lines 93-94, patient line 80, mouse lines 78, 95, 96 of cards/DESIGN_RANGES.tsv', 'section 2.5', 'overlaps_test_data sources are listed only (RULES_Ver2 4); the others are not human cell lines.', 'card', 'cards/DESIGN_RANGES.tsv lines 78-96; isolation/RULES_Ver2.md 4', 'lines 93-94: overlaps test data'),
    (111, 'Literature-rate pilot set', '14 pilot conditions x 4 levels x (10 ABM-Karst + 3 ABM-alfak) = 728 populations; seeds 160501-160510; record days of pilot_ext up to 510; end day 510; active days 30, 60, 120, 240', 'section 3.1', "The existing pilot's conditions and calibration seeds; END(240) = 492 with the frozen intervals, grid to the next multiple of 30.", 'mathematics', 'design/RATE_PILOT.md section 3.1; design/tables/record_days_pilot.tsv; design/tables/observation_designs.tsv; design/tables/t0_active_set.tsv', None),
    (112, 'Seed keys of the literature levels', 'pop|S|generator|lit1..lit4 (52 new keys); pilot_obs as before; collision check before freezing', 'section 3.2', 'Identity keys without a path (PLAN.md 3); same key form as DESIGN.md 6.2.', 'mathematics', 'design/RATE_PILOT.md section 3.2; design/DESIGN.md 6.2, 6.3', None),
    (113, 'Reference bag at r1', 'the r1 populations of pilot_populations_ext, not run again', 'section 3.3', 'Same conditions, seeds and landscapes; snapshots on shared days are identical (snapshot check PASS).', 'simulation', 'log/C7.md phase 3c; results_hpc/pilot', None),
    (114, 'Runaway rule at each literature level', 'DESIGN.md 11 parts 1 and 2 per level (Part 2 at the level, not at 5e-5); A_lit = days passing at all four levels; A_lit must hold at least 2 days, else outcome C', 'section 4.2', 'T0 is shared by all rates of a base seed, so a day must hold for the whole range; no level is dropped.', 'mathematics', 'design/RATE_PILOT.md section 4.2; design/DESIGN.md 8.1, 11', None),
    (115, 'Extinction limit of the rate pilot', 'a deciding population died out when it has no cells or no record at any bag record day (T, T+I_1, T+I_2, T+I_3) of any T in A_lit; a level fails validity if more than 10% of its 120 deciding populations died out', 'section 4.2', 'A convention, the same 10% as Part 1 of the runaway rule; fixed before any run.', 'mathematics', 'design/RATE_PILOT.md section 4.2', None),
    (116, 'Decision rule of the rate pilot', 'A adopt: validity passes, E_miss not empty, pooled literature bag spans all 10 judged columns and its median lies inside the card range in each; B keep: validity passes, E_miss not empty and n_new = 0; C back to Tao: every other result (including E_miss empty)', 'section 4.4', 'Judges the range as a whole on one pooled bag; per-level results reported only; the summary used as column quantiles over all rows.', 'card; mathematics', 'cards/salehi_timepoint_summary.tsv (column quantiles over all rows, RULES_Ver2 6.9); design/DESIGN.md 8.2; design/RATE_PILOT.md section 4', 'fixed before any run; the r1 result of the pre-check was known when it was written (log/C7.md)'),
    (117, 'Production form if adopted', 'one level per base seed by a seeded permutation (key rate|S), shared by all its conditions, generators and designs', 'section 4.6', 'Keeps the pairing and the population count, as the T0 draw does.', 'mathematics', 'design/RATE_PILOT.md section 4.6; design/DESIGN.md 3.1, 8.1', 'not yet a choice: to be fixed only in DESIGN.md v4 with Tao, after outcome A (the source table gives status open, which LEDGER_FORMAT reserves for audit rows; entered as proposed)'),
    (118, 'Truth-invalid populations in the bags', 'time points of a T from a population truth-invalid by END(T) are left out of every bag (per level, pooled, r1); counts reported', 'section 4.1', 'A broken truth is not a simulated time point the design would score (DESIGN.md 11, consequence 3); the same rule for r1 and every level. Main-session ruling R2.', 'mathematics', 'design/RATE_PILOT.md section 4.1; design/DESIGN.md 11', None),
]
for (i, ch, val, fl, ev, kind, where, note_) in RP:
    srow(i, ch, val, "design/RATE_PILOT.md " + fl, ev, kind, where, "design/RATE_PILOT.md Version 1.1", note_ or "NA", pkg="C5a-R", date="2026-12-06")

violations = []
all_locs = [(r["id"], r["where"]) for r in rows] + [(int(x[0]), x[7]) for x in study]
for rid, where in all_locs:
    for loc in [x.strip() for x in where.split(";")]:
        if sealed(loc.replace(" [RD]", "")) and "[RD]" not in loc:
            violations.append((rid, loc))
with open(OUT, "a", newline="") as fh:
    w = csv.writer(fh, delimiter="\t", lineterminator="\n", quoting=csv.QUOTE_NONE, quotechar=None)
    for x in study:
        w.writerow(x)
print("sealed-location violations:", violations)
assert not violations
# study-row check (LEDGER_FORMAT 4.4 rule 3, extended): admissible kinds only, except a kept-as-inherited row with a 4.2 marker
ADM = {"simulation", "card", "mathematics", "literature"}
MARK = {"simulation_earlier", "convention", "none"}
for x in study:
    ks = set(x[6].split("; "))
    ok = ks <= ADM or (x[8] == "kept-as-inherited" and ks <= (ADM | MARK) and "none" not in ks)
    assert ok, x[0]

from collections import Counter
print(Counter(r["cls"] for r in rows), "failed checks:", bad, "of", len(lines_out))
