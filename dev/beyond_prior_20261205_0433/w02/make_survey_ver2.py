# W0.2: builds the text of SURVEY_Ver2.md from SURVEY.md by exact replacements (each old text must occur once).
# Usage: python3 w02/make_survey_ver2.py "<date and time>" <output file>.  SURVEY.md is only read.
import sys
stamp, out = sys.argv[1], sys.argv[2]
s = open("SURVEY.md", encoding="utf-8").read()
R = []
def rep(old, new):
    R.append((old, new))

# ---- header, changes section, status
rep("""`PLAN.md` in this folder.

**Status of the evidence.** Everything here is a hypothesis with pilot support, not a result.

- The new numbers come from quick pilot scripts of the main session (`pilot/code/`, outputs in
  `pilot/out/`). Nobody has audited them.
""", """`PLAN.md` in this folder.

**Version 2**, """ + stamp + """, written by work package W0.2 (model claude-fable-5-2). Version 1 is
`SURVEY.md`, kept unchanged. This version corrects the pilot's numbers and sentences after the
independent recomputation W0.1 (`log/W0.1.md`, tables in `w01/tables/`). Everything else is the text of
version 1. The plan in force is `PLAN_Ver3.md`.

## Changes from version 1

Every changed number is from `log/W0.1.md` or from a table in `w01/tables/`, named in the last column.
W0.1 reproduced every pilot number of version 1 with the pilot's own aggregation; the changes below are
about scope, ranges, aggregation and platform.

| # | Where | Version 1 | Version 2 | Source |
|---|---|---|---|---|
| 1 | Sections 0 (P1), 4.2, 4.3, 5 (P1): timing (a) against timing (b) at the majors | "0.64–0.77 … and 0.85–0.97 when it does not (×1.3 and ×2)": timing (b) at ×1.1 (0.60) was left out | The gap is firm only at ×2. Landscape-paired difference in major-level recovery, driver named, timing (a) minus timing (b): −0.36 [−0.42, −0.16] at ×2 (14 landscapes), −0.19 [−0.32, +0.24] at ×1.3 (13), +0.10 [−0.07, +0.40] at ×1.1 (9) | `gate_i.tsv`; log section 4 |
| 2 | Section 4.2, weights; section 0 (P3) | 0.02–0.04, 0.36–0.86, 0.12–0.44, 0.04–0.25: ranges over all six timing × effect cells, also the ×1.1 cells that the table does not show; P3 "4–25% of the weight" | Over the three columns shown: 0.04, 0.62–0.86, 0.12–0.21, 0.04–0.23. P3: 4–23% at ×1.3 and ×2 | `T2_recovery_by_class.tsv`, column `weight` |
| 3 | Sections 0 (P1), 3.2, 4.3, 4.5: aggregation | Recovery and inflation were landscape medians; the counted / expected cells and the numbers by time point and by history were medians over data sets; the text did not say which | The aggregation is stated for each number, and landscape medians are used: expected cells 14.4 / 9.2 / 19.1 / 7.9 / 7.6 / 7.7 (was 13.4 / 9.9 / 19.4 / 8.0 / 7.6 / 7.6); by time point 0.52 / 0.71 / 0.78 (was 0.53 / 0.73 / 0.79); by history 0.56 and 0.77 (was 0.63 and 0.78); section 0, expected cells with the driver named 7–16 (was 8–16) | `T3_class_level.tsv`, `T3b_by_timepoint.tsv`, `T3c_by_history.tsv`; log section 3 |
| 4 | Section 4.6, 14-day control | "Default 0.74 / 1.17 / 1.03 (history 14)", not marked as a Mac refit | That row is the Mac refit. The stored HPC fit chose history 30 and scores 0.99 / 1.39 / 1.23; both rows are shown | `T46_controls.tsv`, `T46_controls_stored.tsv` |
| 5 | Section 4.4, hard case, default fit | 0.47 / 61.6 / 0.22, not marked as the stored HPC fit | The HPC value is kept and marked; a Mac refit gives 0.43 / 67.1 / 0.21 | `T4_refits_stored.tsv`, `T4_refits.tsv` |
| 6 | Section 4.4, `drv_L05_a_A3_T50_main` | 0.71–0.85 | 0.71–0.80; W0.1's extra refits without the later-frequency centring give 1.04–1.60 | `T4_refits.tsv` |
| 7 | Section 4.1, ceiling of M1 | 1.03–1.09 and 0.82–1.05, with the sparse-depth cells included and not named | Main depth: 1.03–1.08 in timing (a), 0.82–1.01 in timing (b); the ranges with sparse depth are named beside them | `T1_ceiling.tsv`; log section 3 |
| 8 | Sections 0, 4.4 (title, "Scope"), 5 (P1): the initial-state prior against the chromosome prior | Stated from the hard case without its scope | One hand-picked data set. On `drv_L01_a_A3_T50_main` the chromosome prior moves the majors about as much (0.74 → 0.96); without the later-frequency centring the fit overshoots where no favoured cell was counted at the first time point (1.37–1.39, 1.04–1.60); in timing (b) the initial-state settings barely move the majors (0.87–1.09) | `T4_refits.tsv`, `T4_refits_stored.tsv`; log section 4 |
| 9 | Sections 4.4 (start), 7: platform | "Where the stored HPC fit used history = interval, the Mac refit reproduces it" | All 7 driver-known fits are reproduced; 5 of the 9 default fits are not (all 5 with convergence code 1 on the Mac), and 2 of them chose a different history. New limit: Mac pilot refits of default fits are not mixed with HPC fits | `T4_refits.tsv`, `T46_controls.tsv` (`max_abs_diff_stored`, `history`, `convergence`); log sections 3 and 6 |
| 10 | Section 7 | — | New limit: real-data records in the ranking; real data are test data only (Tao, 2026-12-05) | `PLAN_Ver3.md` |
| 11 | Rounding, 0.01 each: section 4.3 (b ×1.1, default), section 4.4 (hard case, driver known, history = interval, all pairs), sections 0 (P5) and 4.5 (trend step, driver named) | 0.59; 0.63; 0.22–0.57 | 0.58; 0.62; 0.22–0.56. Version 1 rounded values that were already rounded | log section 3; `T3_class_level.tsv`, `T4_refits.tsv`, `T45_trend_step_at_ref.tsv` |
| 12 | Section 4.5, true rate of the reference majors in timing (b) | "about 0.45 per day" | 0.45 at ×2, 0.55–0.56 at ×1.1 and ×1.3 | `T45_trend_step_at_ref.tsv`, column `true_ref_rate` |

Not changed: the numbers that come from the driver study. W0.2 compared all 26 with that study's formal
tables and none differs (`log/W0.2.md`).

**Status of the evidence.** Everything here is a hypothesis with pilot support, not a result.

- The new numbers come from quick pilot scripts of the main session (`pilot/code/`, outputs in
  `pilot/out/`). Nobody had audited them when version 1 was written. W0.1 has since recomputed them
  with its own code (`log/W0.1.md`); this version carries its corrections.
""")

# ---- section 0
rep("With the driver named, KARST's fitted rate difference between favoured and reference majors is 0.64–0.77 of the truth when selection changes at the first time point, and 0.85–0.97 when it does not (×1.3 and ×2). The fit explains the rise partly by more initial cells than were counted (median 8–16 expected against 1.5–3 counted). On one hard data set, reasonable settings of the initial-state prior move the recovery from 0.47 to 1.7",
    "With the driver named, KARST's fitted rate difference between favoured and reference majors is 0.64–0.77 of the truth when selection changes at the first time point (×1.1 to ×2). When it does not, it is 0.85–0.97 at ×1.3 and ×2, and 0.60 at ×1.1 (landscape medians). The gap between the two timings is firm only at ×2: the landscape-paired difference is −0.36 [−0.42, −0.16] at ×2, −0.19 [−0.32, +0.24] at ×1.3 and +0.10 [−0.07, +0.40] at ×1.1. The fit explains the rise partly by more initial cells than were counted (changed selection, driver named: landscape medians of 7–16 expected against 1.5–3 counted). On one hand-picked hard data set, reasonable settings of the initial-state prior move the recovery from 0.47 to 1.7; other data sets behave differently (section 4.4, \"Scope\")")
rep("They carry 4–25% of the weight here and a median of 42%",
    "They carry 4–23% of the weight at ×1.3 and ×2 (25% in timing (a) at ×1.1) and a median of 42%")
rep("the trend's step in log birth rate is then 0.22–0.57 of the true log effect although",
    "the trend's step in log birth rate is then 0.22–0.56 of the true log effect although")
rep("""right across the pilot data sets. This is why the plan starts with an attribution study and does not
propose a new default.
""", """right across the pilot data sets. This is why the plan starts with an attribution study and does not
propose a new default.

**Scope of the main finding (version 2, from W0.1).**

- That selection changed at the first time point lowers the recovery at the majors is firm only at
  ×2 (P1 in the table above; section 4.3).
- That the initial-state prior moves the answer more than the chromosome prior rests on one
  hand-picked data set (section 4.4).
  - On `drv_L01_a_A3_T50_main` the chromosome prior moves the majors about as much (0.74 → 0.96).
  - Without the later-frequency centring the fit overshoots where no favoured cell was counted at the
    first time point (1.37–1.39 on that data set, 1.04–1.60 on `drv_L05_a_A3_T50_main`).
  - In timing (b) the initial-state settings barely move the majors (0.87–1.09).
""")

# ---- section 3.2
rep("""  median of 1.5–4.5 cells at the first time point, and none in 23–36% of the data sets when selection
  changes at the first time point (`pilot/out/T3_class_level.tsv`, `T3d_zero_share.tsv`). The estimate for the karyotypes that matter most rests on the weakest
""", """  median of 1.5–4.5 cells at the first time point (landscape medians per timing and effect; the
  medians over data sets are the same), and none in 23–36% of the data sets (a share of data sets) when
  selection changes at the first time point (`pilot/out/T3_class_level.tsv`, `T3d_zero_share.tsv`;
  recomputed in `w01/tables/T3_class_level.tsv` and `t3_per_dataset.tsv`). The estimate for the karyotypes that matter most rests on the weakest
""")

# ---- section 4.1
rep("""- A prediction equal to the true driver part alone scores 1.03–1.09 in timing (a) and 0.82–1.05 in
  timing (b) (`T1_ceiling_and_driver_part.tsv`, `code/diag1.R`).
""", """- A prediction equal to the true driver part alone scores 1.03–1.08 in timing (a) and 0.82–1.01 in
  timing (b) at main depth (landscape medians per effect; `w01/tables/T1_ceiling.tsv`). With the
  sparse-depth T50 cells, which version 1 included without naming them, the ranges are 1.03–1.09 and
  0.82–1.05 (`T1_ceiling_and_driver_part.tsv`, `code/diag1.R`).
""")

# ---- section 4.2
rep("| Both ends majors | 0.02–0.04 | 0.54 / 0.63 |", "| Both ends majors | 0.04 | 0.54 / 0.63 |")
rep("| In the domain, one end not a major | 0.36–0.86 |", "| In the domain, one end not a major | 0.62–0.86 |")
rep("| An end unseen and outside the domain | 0.12–0.44 |", "| An end unseen and outside the domain | 0.12–0.21 |")
rep("""| An end observed outside the domain | 0.04–0.25 | 0.27 / 0.35 | 0.22 / 0.30 | 0.46 / 0.46 |

Three losses add up: at the majors themselves in timing (a) (P1), from majors to their neighbours
(P2), and at observed karyotypes outside the domain (P3).
""", """| An end observed outside the domain | 0.04–0.23 | 0.27 / 0.35 | 0.22 / 0.30 | 0.46 / 0.46 |

The weights are ranges over the three columns shown (`w01/tables/T2_recovery_by_class.tsv`). Version 1
gave the ranges over all six timing × effect cells, also ×1.1: 0.02–0.04, 0.36–0.86, 0.12–0.44 and
0.04–0.25.

Three losses add up: at the majors themselves in timing (a) (P1; against timing (b) this is firm only
at ×2, section 4.3), from majors to their neighbours (P2), and at observed karyotypes outside the
domain (P3).
""")

# ---- section 4.3
rep("""(counted + 0.5)) for the favoured class at the first time point.

| Timing | Effect | Recovery: default / known | Inflation: default / known | Counted / expected cells (default) |
|---|---|---|---|---|
| a | ×1.1 | 0.71 / 0.77 | 1.19 / 1.06 | 3 / 13.4 |
| a | ×1.3 | 0.69 / 0.73 | 1.35 / 1.03 | 2 / 9.9 |
| a | ×2 | 0.62 / 0.64 | 1.77 / 1.31 | 1.5 / 19.4 |
| b | ×1.1 | 0.59 / 0.60 | 0.62 / 0.48 | 4.5 / 8.0 |
| b | ×1.3 | 0.77 / 0.85 | 0.42 / 0.20 | 4 / 7.6 |
| b | ×2 | 0.89 / 0.97 | 0.34 / 0.04 | 4 / 7.6 |

- In timing (a) the recovery is lowest early in the sweep: 0.53 at T15, 0.73 at T50, 0.79 at T85
  (default).
- In timing (a) the fit chose a history longer than the interval in 48% of the data sets (default).
  Recovery is 0.63 there and 0.78 where the history equals the interval.
""", """(counted + 0.5)) for the favoured class at the first time point.

**Aggregation.** Every number of this section is a landscape median: the mean over a landscape's data
sets, then the median over landscapes. The one exception is the 48% below, a share of data sets. In
version 1 the counted / expected column and the numbers by time point and by history were medians over
data sets; those values are named beside the new ones (`w01/tables/T3_class_level.tsv`,
`T3b_by_timepoint.tsv`, `T3c_by_history.tsv`).

| Timing | Effect | Recovery: default / known | Inflation: default / known | Counted / expected cells (default) |
|---|---|---|---|---|
| a | ×1.1 | 0.71 / 0.77 | 1.19 / 1.06 | 3 / 14.4 |
| a | ×1.3 | 0.69 / 0.73 | 1.35 / 1.03 | 2 / 9.2 |
| a | ×2 | 0.62 / 0.64 | 1.77 / 1.31 | 1.5 / 19.1 |
| b | ×1.1 | 0.58 / 0.60 | 0.62 / 0.48 | 4.5 / 7.9 |
| b | ×1.3 | 0.77 / 0.85 | 0.42 / 0.20 | 4 / 7.6 |
| b | ×2 | 0.89 / 0.97 | 0.34 / 0.04 | 4 / 7.7 |

Expected cells as medians over data sets (version 1): 13.4, 9.9, 19.4, 8.0, 7.6, 7.6; the counted cells
are the same under both aggregations.

- **Timing (a) against timing (b).** The recovery in timing (a) is clearly below timing (b) only at
  ×2. With the driver known, the landscape-paired difference, timing (a) minus timing (b), is
  −0.36 [−0.42, −0.16] at ×2 (14 landscapes), −0.19 [−0.32, +0.24] at ×1.3 (13 landscapes; the interval
  includes 0) and +0.10 [−0.07, +0.40] at ×1.1 (9 landscapes; timing (a) recovers more)
  (`w01/tables/gate_i.tsv`). The inflation is above 0 in timing (a) at every effect.
- In timing (a) the recovery is lowest early in the sweep: 0.52 at T15, 0.71 at T50, 0.78 at T85
  (default; medians over data sets: 0.53, 0.73, 0.79).
- In timing (a) the fit chose a history longer than the interval in 48% of the data sets (default).
  Recovery is 0.56 there and 0.77 where the history equals the interval (13 and 14 landscapes;
  medians over data sets: 0.63 and 0.78).
""")

# ---- section 4.4
rep("""### 4.4 Refits: the initial-state prior moves the answer more than the dosage prior

Seven driver data sets, refitted on the Mac (`T4_refits.tsv`; `code/mech1.R`, `mech2.R`,
`stored_rows.R`). Where the stored HPC fit used history = interval, the Mac refit reproduces it.
""", """### 4.4 Refits: on one hard data set the initial-state prior moves the answer more than the dosage prior

Seven driver data sets, refitted on the Mac (`T4_refits.tsv`; `code/mech1.R`, `mech2.R`,
`stored_rows.R`). The rows "Default" and "Driver known" are the stored HPC fits; every other setting is
a Mac refit.

**Mac refits against the stored HPC fits** (W0.1; `w01/tables/T4_refits.tsv`, `T46_controls.tsv`,
column `max_abs_diff_stored`: the largest difference in relative fitness over the scored karyotypes):

- All 7 driver-known fits are reproduced (at most 1.5e-5).
- Of the 9 default fits (7 driver data sets and the 2 controls of section 4.6), 4 are reproduced (at
  most 1e-7) and 5 are not (0.003 to 0.076). All 5 Mac refits have convergence code 1; so have 3 of
  the 5 stored fits.
- Two of the 5 chose a different history: `drv_L01_a_A1_T50_main` (1000 on the HPC, 300 on the Mac)
  and the 14-day control (30 and 14).
- Two of the 5 change a number of this survey: the hard case below and the 14-day control.
""")
rep("| Default (history 30) | 0.47 | 61.6 | 0.22 |", "| Default (history 30; stored HPC fit) | 0.47 | 61.6 | 0.22 |")
rep("| Driver known (history 30) | 0.53 | 53.9 | 0.32 |\n| Driver known, history = interval | 0.76 | 26.6 | 0.63 |",
    "| Driver known (history 30; stored HPC fit) | 0.53 | 53.9 | 0.32 |\n| Driver known, history = interval | 0.76 | 26.6 | 0.62 |")
rep("""| Default prior, free, no centring, level 1e-7 | 1.25 | 3.6 | 0.99 |

""", """| Default prior, free, no centring, level 1e-7 | 1.25 | 3.6 | 0.99 |

A Mac refit of the default fit chooses the same history and gives 0.43 / 67.1 / 0.21. Both fits have
convergence code 1 and end at different points. The table keeps the HPC value. The Mac refit of the
driver-known fit reproduces the stored one (largest difference 4e-6).

""")
rep("- `drv_L05_a_A3_T50_main`: 0.71–0.85 in every variant.\n",
    """- `drv_L05_a_A3_T50_main`: 0.71–0.80 in every variant the pilot ran (stored fits, history =
  interval, free). No favoured cell was counted at the first time point. W0.1's extra refits without
  the later-frequency centring overshoot here too: 1.04–1.60.
""")
rep("""  in two data sets (0.93 and 0.97 over all pairs) and gives 0.80 in a third. The machinery works when
  its assumptions hold.
""", """  in two data sets (0.93 and 0.97 over all pairs) and gives 0.80 in a third. The machinery works when
  its assumptions hold.

**Scope (version 2, from W0.1).** The title of this section holds for the hard case, one data set
chosen by hand.

- **Hard case.** The chromosome prior alone (default → driver known, history 30) moves the major-level
  recovery from 0.47 to 0.53 (from 0.43 with the Mac refit of the default): +0.06 to +0.10. The
  initial-state settings with the driver known move it from 0.53 to 0.76–1.71: +0.23 to +1.18.
- **`drv_L01_a_A3_T50_main`.** The chromosome prior moves the majors about as much: 0.74 → 0.96
  (stored fits, history = interval).
- **No favoured cell counted at the first time point.** Removing the later-frequency centring
  overshoots: 1.37–1.39 on `drv_L01_a_A3_T50_main`, 1.04–1.60 on `drv_L05_a_A3_T50_main`.
- **Timing (b).** The initial-state settings barely move the majors (0.87–1.09 on the two data sets);
  on `drv_L10_b_A3_T50_main` the chromosome prior moves all pairs (0.06 → 0.93).
""")

# ---- section 4.5
rep("""- **Trend step.** The trend's step for the driver chromosome is 0.15–0.37 of the true log effect by
  default and 0.22–0.57 with the driver named (`T3_class_level.tsv`, column `rec_g`).
- **Level.** Part of that is the level. The fitted rate of the reference majors is 1.03–1.13 times
  the truth in timing (a) and 1.8–2.05 times in timing (b); the benchmark gives `birth_rate = 1` while
  the true rates are about 0.9 and 0.45 per day. A given rate difference then needs a smaller step
  in log birth rate.
""", """- **Trend step.** The trend's step for the driver chromosome is 0.15–0.37 of the true log effect by
  default and 0.22–0.56 with the driver named (landscape medians; `T3_class_level.tsv`, column
  `rec_g`; `w01/tables/T45_trend_step_at_ref.tsv`).
- **Level.** Part of that is the level. The fitted rate of the reference majors is 1.03–1.13 times
  the truth in timing (a) and 1.8–2.05 times in timing (b) (landscape medians); the benchmark gives
  `birth_rate = 1` while the true rates are about 0.9 per day in timing (a) and, in timing (b), 0.45
  at ×2 and 0.55–0.56 at ×1.1 and ×1.3 (`w01/tables/T45_trend_step_at_ref.tsv`). A given rate
  difference then needs a smaller step in log birth rate.
""")

# ---- section 4.6
rep("""relative to predicting zero at distance 0 / 1 / 2 from the observed karyotypes.

| Setting | `drv_L10_a_A0_d1440_d1445_main` (5 days) | `drv_L01_b_A0_d19_d33_main` (14 days) |
|---|---|---|
| Default | 3.29 / 4.69 / 4.52 (history 30) | 0.74 / 1.17 / 1.03 (history 14) |
| Default, no later-frequency centring | the same | the same |
| History = interval | 17.7 / 33.6 / 35.3 | the same as default |
""", """relative to predicting zero at distance 0 / 1 / 2 from the observed karyotypes. Every row is a Mac
refit except the one marked "stored HPC fit" (`w01/tables/T46_controls.tsv`,
`T46_controls_stored.tsv`).

| Setting | `drv_L10_a_A0_d1440_d1445_main` (5 days) | `drv_L01_b_A0_d19_d33_main` (14 days) |
|---|---|---|
| Default, stored HPC fit | 3.29 / 4.69 / 4.52 (history 30) | 0.99 / 1.39 / 1.23 (history 30) |
| Default, Mac refit | 3.29 / 4.69 / 4.52 (history 30) | 0.74 / 1.17 / 1.03 (history 14) |
| Default, no later-frequency centring | the same as the Mac default | the same as the Mac default |
| History = interval | 17.7 / 33.6 / 35.3 | the same as the Mac default |
""")
rep("""- Two data sets prove nothing; they show that the test set must hold stationary data at short
  intervals.
""", """- On the 14-day control the two platforms chose different histories for the default fit: 30 on the
  HPC, 14 on the Mac (both fits have convergence code 1). The stored HPC fit is no better than
  predicting zero at any distance (0.99 / 1.39 / 1.23). The variants of this control are Mac refits
  and are compared with the Mac default only. Nothing in this survey rests on the default fit of the
  14-day control; the statements about the 5-day control hold for its stored HPC fit, which the Mac
  refit reproduces.
- Two data sets prove nothing; they show that the test set must hold stationary data at short
  intervals.
""")

# ---- section 5
rep("""- **Against:** "auto" and R7 failed; the 5-day control; the overshoot when the level is set low.
""", """- **Against:** "auto" and R7 failed; the 5-day control; the overshoot when the level is set low, and
  without the later-frequency centring where no favoured cell was counted at the first time point.
- **Scope (version 2):** against timing (b), the loss at the majors is firm only at ×2 (section 4.3);
  the comparison with the chromosome prior rests on one hand-picked data set (section 4.4).
""")

# ---- section 7
rep("""- The pilot scripts are unaudited and were written in one session.
""", """- The pilot scripts are unaudited and were written in one session. (Version 2: W0.1 recomputed their
  numbers with its own code; it found no code error that changes a number of this survey.)
- Mac refits of default (balance) fits are not interchangeable with HPC fits: 5 of the 9 refitted
  default fits differ between the Mac and the HPC, all with convergence code 1 on the Mac, and 2 chose
  a different history (section 4.4). Mac pilot refits of default fits are not mixed with HPC fits.
- The ranking of places in section 0 cited earlier real-data records (for example the Salehi
  out-of-domain share for P3). Under Tao's rule of 2026-12-05 real data are test data only, and the plan
  in force (`PLAN_Ver3.md`) makes every choice on simulations.
""")

for old, new in R:
    n = s.count(old)
    assert n == 1, (n, old[:70])
    s = s.replace(old, new)
s = s.replace("# Where KARST can gain beyond the landscape prior: survey\n", "# Where KARST can gain beyond the landscape prior: survey (version 2)\n", 1)
open(out, "w", encoding="utf-8").write(s)
print("replacements:", len(R), " characters:", len(s))
