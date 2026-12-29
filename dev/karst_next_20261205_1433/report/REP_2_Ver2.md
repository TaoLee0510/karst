# REP-2: stage-2 report of KARST-next (packages D and E, development half)

Author: claude-opus-5-5 (Opus 5.5, high), 2026-12-13. Brief: `briefs/REP_2.md`. Log: `log/REP_2.md`.
I ran none of the arrays or tables. Every number below names its file; the short names are listed with
their sha256 in section 9. Table files were read only through `kn_split_guard_start` (none of them has
a `split` column; `log/REP_2_work/rd.R`). A number check (Fable 5.2 high) follows, then gate G-B.

Short names: **D4/** = `results_hpc/d4_tables/main_1/`; **E4/** = `results_hpc/e4_tables/map_1/`;
**W/** = `log/REP_2_work/` (my extraction scripts and their outputs).

## 1. Summary

- **What stage 2 asked** (PLAN_Ver5 11.3): which level of the prior has a ceiling worth developing
  (package D), and where KARST forecasts worse than alfak, and why (package E). On the development
  half only; no default changed, no sealed file fitted.
- **Package D answer:** L1 and L2 go on by the R-large route (L1 in group iso, L2 in group chr).
  L3 and L4 close; L4 closes on both routes (`D4/level_rule_verdict.tsv`). My check of the cells
  agrees with the verdict (section 3).
- **Package E answer:** deficit groups: **none**. In all 12 default-arm groups and on both deciding
  measures, KARST minus the better alfak build is above 0; the interval is above 0 in 23 of 24 cells
  (`E4/map.tsv`, `E4/deficit_groups.tsv` header only). This holds **on the units where both gave a
  forecast** (32% to 94% of the planned units; section 4).
- **Attribution:** closed, not run. No deficit group exists; Tao chose "b" (log/MAIN.md 2026-12-13 15:29).
- **Stop rules:** none triggered; the stage-2 stop of PLAN 13 does not apply because L1 and L2 pass
  (section 6).
- **Fit health:** every planned fit, forecast and score exists; 0 final failures; the 5% rule reads
  0.00% in every array. Recorded method errors are outcomes, not failures; they are large for alfak
  (alfak-main 43% at r1, 59% at lit3; both builds 98% to 100% at lit4) and for KARST at lit3 and lit4
  (17% and 32% of fits; section 2).
- **G-B must decide** (PLAN 11.3, "Stops" item 3): which levels go on (the tables say L1 and L2);
  what happens to causes (none exists; no cause without a candidate either); the arms of the later
  criteria (8.4, 9.4; V2); whether stage 3 starts. Also: the eight findings of this report (section 8
  table at the end), above all R2-1 (L1's gain sits on unobserved-end edges and costs accuracy on
  observed karyotypes), R2-2 (the L4 oracle worsens its own RMSE measure) and R2-6 (no ledger rows
  for D1's thresholds).

## 2. Fit and forecast health, by level and arm (lit4 included)

### 2.1 Fits, all 11 designs (the arrays of phase 2.3)

Planned = records in every row (0 missing, 0 final failure, 0 OOM, 0 NODE_FAIL; 5% rule 0.00% per
fit in every group). "Recorded" = fits that ended with a recorded method error (status "error"; an
outcome, DESIGN 16.3; not counted by the 5% rule).

| Method | Arm | r1 | lit1 | lit2 | lit3 | lit4 | Source |
|---|---|---|---|---|---|---|---|
| KARST default | default | 4,180 / 0 (both arms) | 3,597 / 0 | 3,245 / 5 (0.2%) | 3,322 / 571 (17.2%) | 3,256 / 1,045 (32.1%) | RUN2_PARTB1 step 2; RUN2_PARTB2 step 2 |
| KARST default | oracle | (= r1 above) | 3,597 / 0 | 3,245 / 5 | 3,322 / 571 (17.2%) | 3,256 / 1,050 (32.2%) | RUN2_PARTB2 addendum A |
| KARST oracle variants (D4, two time points) | oracle | 30,780 / 7 (0.02%) | 26,793 / 4 (0.01%) | 24,129 / 31 (0.13%) | 24,732 / 3,594 (14.5%) | not run (PLAN 8.2) | RUN2_PARTB2 addenda B, C |
| alfak-dev | each arm | 4,180 / 405 (9.7%) | 3,597 / 265 (7.4%) | 3,245 / 149 (4.6%) | 3,322 / 1,095 (33.0%) | 3,256 / 3,180 (97.7%) | RUN2_PARTB1 step 2 |
| alfak-main | each arm | 4,180 / 1,814 (43.4%) | 3,597 / 1,094 (30.4%) | 3,245 / 693 (21.4%) | 3,322 / 1,949 (58.7%) | 3,256 / 3,242 (99.6%) | RUN2_PARTB1 step 2 |

Cells read "planned / recorded errors (share)". The alfak counts are per arm and equal in both arms
(RUN2_PARTB1: 25,553 errors and 40,667 ok over 66,220 fits, which these per-arm numbers reproduce).
Messages: KARST "A timepoint has no cell inside the model domain" (PFIT item 1); alfak "no frequent
karyotypes detected for minobs = 10", "Regression matrix ... colinear", alfak-main also "non-numeric
matrix extent" and "subscript out of bounds" (RUN2_PARTB1); oracle variants "No candidate history ...
could be used" (RUN2_PARTB2 B).

**The two-time-point subset that package D scores** (`D4/health.tsv`; KARST only; 131,814 fits, 0
missing, `D4/missing_shares.tsv` largest share 0.0000, `D4/checks.txt`):

| Level | Arm | Default fits: planned / errors (share) | Share of convergence code 1 among ok | Oracle variants: errors per variant |
|---|---|---|---|---|
| lit1 | default / oracle | 2,943 / 0 | 26.0% / 30.1% | 0 to 2 (O-L1+B7b 2, O-L2+B7b 2) |
| lit2 | default / oracle | 2,655 / 3 (0.1%) | 13.2% / 25.9% | 0 to 4 |
| lit3 | default / oracle | 2,718 / 390 (14.3%) | 8.8% / 10.7% | 390 (14.3%) in every variant except O-L1 pair 381, O-L2 pair 51 of 180 (28.3%) |
| lit4 | default / oracle | 2,664 / 760 (28.5%) | 54.7% / 28.2% | not run |
| r1 | both | 3,420 / 0 | 28.2% | 0 to 4 (O-L2+B7b 4 of 180) |

At lit3 the oracle variants fail on as many data sets as the default (the same count, 390; the files give counts, not
the data set ids), which suggests the errors follow the data, not the option. Oracle-variant convergence code 1: 2.1% to 31.9% of ok fits.
Rebuild gradient (D3-T F8): 48 fits with convergence 0 and a gradient above 1e-6, 43 above 1e-3,
largest 14.3 (O-all+B7b, r1), of 106,434 oracle fits (W/11_health.out). Identity: one default library
hash (cdae8c41…), every oracle gate PASS with that reference (`D4/checks.txt`). 828 of 131,814 rows lie
in consequence-4 cells (`D4/checks.txt`).

### 2.2 Forecasts and references

All 41 forecast arrays (141,680 runs) COMPLETED 0:0; 0 failed, 0 OOM, 0 missing; 35,590 recorded
outcomes, not counted (RUN2_PARTB3). Score arrays: D4 14,450 tasks and E4 17,650 tasks COMPLETED 0:0,
0 missing, 0 defects (D4_TABLES, E4_MAP_TABLES).

Forecast units (data set x horizon) with status "ok", by method, arm and level
(`E4/status_counts_baseline.tsv`, W/09_arms.tsv; planned units r1 12,540, lit1 10,791, lit2 9,735,
lit3 9,966, lit4 9,768):

| Method | r1 (both) | lit1 | lit2 | lit3 | lit4 |
|---|---|---|---|---|---|
| KARST (default = oracle arm) | 99.7% | 98.1% | 96.3% | 60.2% | 2.2% |
| alfak-dev (default = oracle) | 90.0% | 90.8% | 93.5% | 58.2% | 2.3% |
| alfak-main (default = oracle) | 56.6% | 68.2% | 77.4% | 39.6% | 0.4% |
| no change, ref_neutral, ref_true_landscape | 99.7% | 98.1% | 98.8% | 98.3% | 99.0% |

The unit counts are equal in the two arms for every method. KARST at lit4: most units read "fit has
no map" (16,878 units over all levels and arms carry that outcome) or "fit failed".

**Reference errors** (log/MAIN.md 2026-12-13 03:19, S5; carry row S5): two messages only.
(a) "ABM simulation did not record requested ABM step(s)": ref_neutral oracle lit4 21,
ref_true_landscape lit4 11. (b) "Karyotype labels have inconsistent dimensions.": ref_neutral r1 11,
ref_true_landscape r1 11, and 1 each at lit1. Recorded outcomes, not failures. A failed true-landscape
run leaves no target record, so its data set is out for every method: 23 data sets, 69 units per
method (E4a_2 section 5; F5).

### 2.3 Memory tiers and time

No task in any stage-2 array ended OUT_OF_MEMORY, so no task climbed the ladder; every task ran at its
starting tier (hpc_actual.md, phase 2.3 sections). Starting tiers came from the pilot (PFIT, "Suggested
starting tiers"); KARST forecasts ran at 4G (RUN2_PARTB2). Peaks (sacct MaxRSS): KARST fits lit4 27.3
GB, lit3 8.0 GB on the 8G tier (carry row RUN2-PARTB2; no OOM), alfak fits 4.0 GB, oracle fits 3.9 GB,
forecasts 0.6 to 3.3 GB. The tier of the KARST lit4 fit arrays is not stated in the files I read
(finding R2-8). CPU-hours: fits 521.3 + 535.5 + 611.4 + 309.1 + 1,430.5; forecasts 10,242.4; D4 scores
108.0; E4 scores 163.6 (hpc_actual.md; E4_MAP_TABLES).

### 2.4 Notes

- **Oracle convergence 1 in 26 of 87** (carry row P-fit; PFIT "D2 items"): a pilot count. In the full
  arrays the share among ok oracle fits is 2.1% to 31.9% (`D4/health.tsv`), comparable to the default
  fits (8.8% to 30.1% at lit1-3, r1). KARST default at lit4 has 54.7% (default arm).
- **Unaudited scripts** (carry row P-fit): `results/run2/usage/` on the HPC holds the pilot's helper
  scripts (PFIT "Files"); they were not audited and feed no table of this report. Keep or delete is for
  Tao.
- **Record versions** (D3-T F16, "REP-2 says it once"): D1's note names RECORD_SPEC 640dba17…, the file
  in force is 217c67fe…; score records say `measures_version` "D1_MEASURES Ver2" (the code's rule
  version), note in force Ver3 (`D4/checks.txt`).

## 3. Ceilings (package D)

**Rule** (PLAN_Ver5 8.2; D1 note 7.3). Oracle arm, KARST, lit1-3 pooled, judged groups only.
R-large route: item 1 = O-Lk against default, median gain in R-large (all large edges; D1 10.1) at
least 0.10 with the 95% interval above 0; item 2 = O-Lk+B7b against B7b alone, median at least 0.05.
L4 RMSE route: rmse1 = O-L4 against default, g = 1 − RMSE_d1(O-L4)/RMSE_d1(default), median at least
g* = 0.05 with interval above 0; rmse2 = the crossed pair, median at least 0.025 (V15). A criterion
needs 10 base landscapes and 20 data sets with a paired value (D1 6).

**Deciding cells** (`D4/level_rule_cells.tsv`, rate set lit1-3, `decides` TRUE; W/02_level.out).
"planned / used / err" = planned pairs, data sets with a paired value, pairs lost to a recorded error.

| Level | Group | Item | Median | 95% interval | Threshold | Status | Data sets planned / used / err | Base landscapes |
|---|---|---|---|---|---|---|---|---|
| L1 | iso | item1 | 0.145 | 0.115, 0.193 | 0.10 | pass | 540 / 527 / 5 | 23 |
| L1 | iso | item2 (B7b) | 0.087 | 0.058, 0.138 | 0.05 | pass | 540 / 527 / 5 | 23 |
| L1 | chr | item1 | 0.041 | 0.026, 0.078 | 0.10 | fail | 540 / 485 / 51 | 23 |
| L1 | chr | item2 | −0.010 | −0.581, 0.028 | 0.05 | fail | 540 / 484 / 52 | 23 |
| L1 | ctx | item1 | 0.054 | 0.034, 0.065 | 0.10 | fail | 540 / 466 / 62 | 23 |
| L1 | ctx | item2 | 0.018 | −0.023, 0.055 | 0.05 | fail | 540 / 465 / 63 | 23 |
| L1 | patchy | item1 | 0.041 | 0.037, 0.049 | 0.10 | fail | 2,448 / 2,273 / 129 | 101 |
| L1 | patchy | item2 | 0.033 | 0.025, 0.047 | 0.05 | fail | 2,448 / 2,272 / 130 | 101 |
| L2 | chr | item1 | 0.120 | 0.048, 0.199 | 0.10 | pass | 540 / 485 / 51 | 23 |
| L2 | chr | item2 (B7b) | 0.469 | 0.111, 0.697 | 0.05 | pass | 540 / 480 / 56 | 23 |
| L3 | patchy | item1 | 0.073 | 0.053, 0.091 | 0.10 | fail | 2,448 / 2,273 / 129 | 101 |
| L3 | patchy | item2 | 0.034 | 0.003, 0.049 | 0.05 | fail | 2,448 / 2,273 / 129 | 101 |
| L4 | chr | item1 / item2 | 0.074 / 0.079 | 0.024, 0.137 / 0.047, 0.200 | 0.10 / 0.05 | fail / pass | 540 / 485 / 51 | 23 |
| L4 | ctx | item1 / item2 | 0.058 / 0.058 | 0.019, 0.096 / 0.017, 0.094 | 0.10 / 0.05 | fail / pass | 540 / 466 / 62 | 23 |
| L4 | iso | item1 / item2 | 0.012 / −0.020 | −0.010, 0.036 / −0.035, −0.000 | 0.10 / 0.05 | fail / fail | 540 / 527 / 5 | 23 |
| L4 | patchy | item1 / item2 | 0.030 / 0.016 | 0.009, 0.056 / 0.005, 0.032 | 0.10 / 0.05 | fail / fail | 2,448 / 2,273 / 129 | 101 |
| L4 | chr | rmse1 / rmse2 | −0.068 / −0.129 | −0.150, −0.043 / −0.225, −0.085 | 0.05 / 0.025 | fail / fail | 540 / 489 / 51 | 23 |
| L4 | ctx | rmse1 / rmse2 | −0.116 / −0.078 | −0.205, −0.055 / −0.185, −0.042 | 0.05 / 0.025 | fail / fail | 540 / 478 / 62 | 23 |
| L4 | iso | rmse1 / rmse2 | −0.156 / −0.078 | −0.243, −0.092 / −0.167, 0.000 | 0.05 / 0.025 | fail / fail | 540 / 535 / 5 | 23 |
| L4 | patchy | rmse1 / rmse2 | −0.074 / −0.070 | −0.117, −0.036 / −0.112, −0.032 | 0.05 / 0.025 | fail / fail | 2,448 / 2,319 / 129 | 101 |

Smallest numbers: every deciding cell has 23 or 101 base landscapes and 465 or more data sets, above
D1's 10 and 20. No deciding cell is "not evaluable" (`D4/level_rule_verdict.tsv`: 0 groups not
evaluable). Missing pairs: 0 (`n_missing` 0 everywhere). The recorded errors thin the driver cells by
1% (iso) to 12% (ctx) and the patchy cells by 5%.

**Verdicts** (`D4/level_rule_verdict.tsv`; checked against the cells above):
- **L1 goes on** (R-large route passes in iso; fails in chr, ctx, patchy). Agrees with the cells.
- **L2 goes on** (passes in chr, its only group). Agrees.
- **L3 closes** (patchy item1 0.073 < 0.10). Agrees.
- **L4 closes** (R-large item1 below 0.10 in all four groups; RMSE rmse1 below 0 in all four). Agrees.
- No disagreement between the tables and the verdict. `beside_rlarge_would_pass` and
  `beside_rmse_would_pass` are empty: in the groups shown beside, single items pass (L3 ctx item1
  0.101; L4 flat rmse2 0.043) but no route passes both items.

**V15** (the crossing condition rmse2 of L4's second route). PLAN_Ver5 8.2 and the brief call it
"proposed, not decided"; D1 note section 2 records it as "adopted by Tao 2026-12-11 23:04" (finding
R2-7). Either way it changes no verdict: rmse1 already fails in every judged group, so L4's RMSE route
fails with or without rmse2.

**Beside, deciding nothing.**
- **Single rate levels** (W/03_level_by_rate.out). In the driver groups each level has 7 or 8 base
  landscapes ("few", not evaluable). L1 iso item1 is 0.161, 0.149, 0.131 at lit1, lit2, lit3; item2
  0.133, 0.121, −0.018. L2 chr item1 0.136, 0.380, 0.063. L3 patchy item1 0.111 (lit1, passes), 0.082,
  −0.027 (lit3, interval below 0).
- **r1** (control rate; arm "both"): L1 iso passes (0.106 / 0.082); L2 chr passes (0.216 / 1.144); L3
  patchy passes (0.108 / 0.073); L4 chr R-large passes (0.222 / 0.142). L4 RMSE fails at r1 too
  (`D4/level_rule_cells.tsv`, rate set r1). So at r1, where the default rate is the true rate, L3 and L4
  (R-large) would pass; at lit1-3 they do not.
- **lit4**: no oracle variant was run (PLAN 8.2). The default fits at lit4 are tabled in
  `D4/default_levels.tsv` (e.g. R-large of the default in patchy: lit1 0.130, lit2 −0.015, lit3 −0.404,
  lit4 0.479, oracle-arm default at lit4 0.235; 34 base landscapes).
- **Other measures of the same oracle pairs** (`D4/ceiling.tsv`, lit1-3, against default; W/04_ceiling.out).
  L1 in iso: R-large over edges with both ends observed −0.196 (−0.252, −0.171), over edges with one
  end unobserved +0.183 (0.130, 0.233); RMSE gain at distance 0 −0.300 (−0.512, −0.186); Spearman at
  distance 0 −0.097 (−0.138, −0.035). L2 in chr: R-large obs +0.018 (0.000, 0.121), unobs +0.108
  (0.030, 0.197), RMSE d0 −0.001, d1 −0.002 (intervals include 0). O-L4 lowers RMSE at distance 1 in
  none of the four judged groups (g −0.068 to −0.156, intervals below 0). See findings R2-1, R2-2.
- **L4 strata** (`D4/ceiling_strata.tsv`; W/05_strata.out). The stratum `l4_gap` is the **O-L4 fit's
  residual gap** (measured after the option; carry row D3-T N1), not the default's starting gap. Where
  only one karyotype is listed (`l4_listed` 1, no truth used) the gain is 0 (6 to 27 base landscapes).
  With 2 or more listed, rmse1 is −0.070 (chr), −0.116 (ctx), −0.181 (iso), −0.075 (patchy), all with
  intervals below 0; it is most negative in the strata where the O-L4 fit's residual gap is 0.05 or more.

## 4. Deficit map (package E)

Rule (E1 note 8.2): default arm; KARST minus the better alfak build, chosen by two-fold cross-fitting
over base landscapes (E1 8.1; `E4/comparator_choice.tsv`); per base landscape the mean of paired unit
differences, median over base landscapes with a 10,000-resample interval (log score); Fig. 2d = mean
over horizons of the difference of the two rank correlations. Positive = KARST better. A group is a
deficit group when an interval lies below 0. For "lit34" every verdict uses lit3 only.

**Deficit groups: none** (`E4/deficit_groups.tsv` header only). The result reads: **no deficit on the
units where both gave a forecast.**

Default arm (`E4/map.tsv`; the columns beside from W/08_beside_cells.tsv, built from
`E4/status_counts_baseline.tsv`, `E4/comparator_choice.tsv`, `E4/beside.tsv`). "Paired" = units in the
cell of planned units; "base" = base landscapes used of planned; "ok" = share of planned units with
status ok for KARST / alfak-dev / alfak-main; "MNC" = KARST minus comparator on the log score with a
missing forecast scored as no change (every planned unit; beside, decides nothing).

| Group | Log score: est (95% CI) | Fig. 2d: est (95% CI) | Paired LS / 2d of planned | Base used / planned (LS; 2d) | ok K / dev / main | Comparator fold 1, 2 (LS; 2d) | MNC log score (CI), units |
|---|---|---|---|---|---|---|---|
| controls r1 | 0.009 (−0.036, 0.370) | 0.597 (0.443, 0.749) | 807 / 1,332 of 1,980 | 44 / 45; 44 / 45 | 100% / 92% / 41% | main, main; main, dev | 0.298 (0.267, 0.365), 1,980 |
| patchy r1 | 0.467 (0.250, 0.589) | 0.257 (0.154, 0.365) | 2,838 / 3,498 of 4,620 | 45 / 45 | 99.6% / 89% / 61% | main, main; main, dev | 0.466 (0.354, 0.550), 4,602 |
| driver r1 | 1.309 (1.045, 1.579) | 0.310 (0.230, 0.382) | 2,097 / 2,076 of 2,640 | 30 / 30 | 99.7% / 88% / 70% | dev, main; main, dev | 1.155 (0.994, 1.401), 2,631 |
| other r1 | 0.256 (0.124, 0.470) | 0.095 (0.026, 0.170) | 1,609 / 1,609 of 3,300 | 67 / 75 | 99.7% / 92% / 49% | main, main; main, main | 0.258 (0.166, 0.345), 3,289 |
| controls lit12 | 0.720 (0.484, 0.980) | 0.229 (0.167, 0.286) | 2,079 / 2,079 of 2,673 | 62 / 62 | 99.4% / 93% / 68% | dev, main; dev, main | 0.658 (0.480, 0.842), 2,673 |
| patchy lit12 | 0.966 (0.858, 1.200) | 0.208 (0.171, 0.246) | 6,609 / 6,609 of 7,029 | 77 / 77 | 99.3% / 94% / 77% | dev, dev; dev, dev | 0.959 (0.799, 1.191), 7,029 |
| driver lit12 | 1.145 (0.891, 1.563) | 0.281 (0.210, 0.352) | 3,675 / 3,462 of 3,960 | 15 / 15 | 97.7% / 93% / 80% | dev, dev; dev, main | 1.127 (0.795, 1.401), 3,957 |
| other lit12 | 1.285 (1.054, 1.551) | 0.325 (0.208, 0.445) | 6,145 / 5,383 of 6,864 | 39 / 39 | 94.0% / 90% / 65% | dev, dev; dev, main | 1.194 (1.038, 1.452), 6,550 |
| controls lit34 | 0.203 (0.114, 0.448) | 0.168 (0.069, 0.271) | 735 / 636 of 1,287 | 23 / 28; 20 / 28 | 60.4% / 57% / 40% | dev, dev; dev, main | 0.057 (0.020, 0.246), 1,287 |
| patchy lit34 | 0.185 (0.076, 0.362) | 0.083 (0.047, 0.119) | 2,073 / 1,851 of 3,531 | 34 / 36 | 60.1% / 60% / 40% | dev, dev; dev, main | 0.083 (0.030, 0.227), 3,531 |
| driver lit34 | 1.158 (0.583, 1.807) | 0.118 (0.058, 0.154) | 768 / 627 of 1,980 | 8 / 8 | 44.5% / 43% / 32% | dev, main; main, main | 0.377 (0.146, 0.843), 1,980 |
| other lit34 | 0.345 (0.173, 0.967) | 0.181 (0.089, 0.285) | 1,746 / 1,746 of 3,168 | 18 / 18 | 70.2% / 67% / 44% | dev, main; dev, main | 0.262 (0.079, 0.842), 3,003 |

- Paired units are 32% to 94% of the planned units. The one interval that includes 0 (controls r1,
  log score) rests on 807 of 1,980 units because alfak-main, ok on 41%, is the comparator in both folds
  (E4a-2 F2). Scored with missing forecasts as no change, every one of the 12 groups has its interval
  above 0 (column MNC), so leaving units out does not hide a loss on the log score.
- Every group meets E1's smallest numbers (at least 6 base landscapes; driver lit34 has 8).
- **KARST minus each build separately** (`E4/beside.tsv`, W/10_beside.out): against alfak-dev every
  estimate and interval is above 0 on both measures; against alfak-main the estimate is above 0 in all
  24 cells and two intervals include 0 (controls r1 log score 0.009 (−0.038, 0.361); patchy r1 Fig. 2d
  0.079 (−0.001, 0.157)).
- **The three exact win metrics** ("beats the parent", KARST minus comparator; `E4/beside.tsv`): overlap
  0.067 (controls r1, interval includes 0) to 0.395; cosine 0.199 to 0.395 (all above 0); Euclidean
  0.018 (controls lit34, interval from 0.000) to 0.406. Per carry row E4a-2 F1 (Tao "b"), no Wasserstein
  win share of any method and no "X − no change" Wasserstein-win row is quoted.
- **References** (beside, `E4/beside.tsv`): KARST minus the true landscape (the ceiling) is below 0 on
  the log score in all 12 groups (−0.30 to −1.55). KARST minus "neutral" is below 0 on the log score in
  11 of 12 groups (−0.05 to −0.65; driver r1 −0.020 (−0.177, 0.026)) and above 0 on Fig. 2d in all 12
  (0.23 to 1.22). KARST minus "no change" on the log score is above 0 in r1 and lit12 and includes 0 in
  three lit34 groups. See finding R2-4.
- **Comparator choice:** alfak-dev is the comparator in most lit12 and lit34 folds; alfak-main in most
  r1 log-score folds (`E4/map.tsv` columns comparator_fold1/2).

**Oracle arm, beside** (`E4/map.tsv`, arm oracle; r1 groups are the same runs and are not repeated):
every estimate and interval above 0 in all 16 cells; e.g. patchy lit12 log score 0.864 (0.658, 1.129),
Fig. 2d 0.282 (0.236, 0.331); driver lit34 1.067 (0.857, 1.510), 0.199 (0.119, 0.285). Its MNC rows are
above 0 too (patchy lit34 0.127 (0.007, 0.285)). Paired units 32% to 94% of planned.

**lit4 beside, per set** (`E4/map_lit4_beside.tsv`): **3 of 4 sets are not evaluable at lit4**
(controls: 27 units on 3 base landscapes; patchy and driver: 0 paired units). "Other": log score 0.612
(−0.122, 0.864), Fig. 2d 0.379 (0.101, 0.704), 171 units, 8 base landscapes (default arm); oracle arm
0.113 (−0.755, 2.049) on 39 units, 6 base landscapes, and 0.480 (0.279, 0.721). The cause is the lit4
fit health of section 2.2 (KARST 2.2%, alfak-dev 2.3%, alfak-main 0.4% of units ok).

W1 failures: 0 in every group and arm (`E4/w1_failures.tsv`). The E4a-2 audit reproduced all 24
default-arm cells and 4 oracle cells to 5e-15 (log/E4a_2.md 3-4); its verdict is PASS once F1 was
settled by Tao's "b" (log/MAIN.md 17:3x).

## 5. Attribution

Closed. No deficit group exists, so E4-att was not run: no attribution fit, forecast, table or cause
rule exists (Tao "b", log/MAIN.md 2026-12-13 15:29; log/E4a_2.md "Not audited").

PLAN_Ver5 9.1: "If the simulations show no deficit, the conclusion is that they lack what makes KARST
trail. Their range is then widened at the design level only (rate, depth, mixing, families), never
fitted to a real outcome, and Tao decides whether to go on." Tao's "b" closed package E's attribution
with "no deficit on the simulations" and did not widen the range now; MAIN 15:29 records that the range
"may be taken up after G-B".

Left for Tao: whether to widen the design range at the design level (which of rate, depth, mixing,
families), and whether package E goes on. Because no deficit group exists, there is no cause, and no
"cause without a candidate" (PLAN 9.2) to decide.

## 6. Stop rules (PLAN_Ver5 13), stage 2

| Rule | State | Evidence |
|---|---|---|
| isolation | not triggered in the logs I read | no forbidden read reported by PFIT, RUN2_PARTB1-3, D4_RUN, E4_MAP_RUN, D4_TABLES, E4_MAP_TABLES, E4a_2, MAIN entries read |
| split guard | not triggered | static checks clean, guard check 0 unguarded (RUN2_PARTB3 L6a/L6b; D4_RUN step 3; E4_MAP_RUN step 3); no `kn_sealed_split_read` in any log read |
| memory index | not triggered | every start check read "no" (the logs above, MAIN S5/S6/S7, this report's log) |
| bit identity | not triggered | D2 identity gate PASS (PFIT); one default library hash, every oracle gate PASS (`D4/checks.txt`) |
| generator | passed at G-A | not re-run in stage 2 |
| runs (5% per fit) | not triggered | 0.00% in every fit, forecast and score group (section 2) |
| pilot (V17) | not triggered | pilot KARST default errors: lit3 6 of 44, lit4 14 of 44; none above half (PFIT) |
| **stage 2** ("no level passes and no deficit group has a cause that goes on") | **not triggered** | L1 and L2 pass (section 3); package E has no deficit group and so no cause (sections 4, 5). The rule needs both halves; the first fails |
| ill-posed | none declared; two readings for G-B | R2-2 (an L4 oracle that worsens its own RMSE measure) and E4a-2 F2 (paired units only) |
| models | for G-B | PLAN 11.3 names Opus 5.5 high for D4-tab (run) and E4-map; their HPC table jobs were run by Sonnet 5.5 runners (first lines of D4_TABLES.md, E4_MAP_TABLES.md) on audited scripts, and the E4-map write-up by the Opus main session (E4_MAP.md). Finding R2-5 |
| seal | not applicable | at confirmation only |

## 7. Limitations

- **W1 precision** (E4a-2 F3): Wasserstein values reproduce to about 6.5e-8 only; the effect on Fig. 2d
  is at most 7e-5 (smallest lower interval end in the map 0.026). Log score and the three exact win
  metrics reproduce to 3e-13.
- **Forecast-map row test silent** (E4a-2 F4): the test "an alfak forecast map holds table rows only"
  never fires on these runs (no `source` column); the property held in 57 sampled maps.
- **A failed true-landscape reference drops the data set for every method** (E4a-2 F5): 23 data sets,
  69 units per method (lit4 11, r1 11, lit1 1).
- **Recorded errors thin cells.** Package E: paired units 32% to 59% of planned in the lit34 groups and
  41% to 79% in r1 (alfak-main ok 41% to 70%). Package D: 1% to 12% of pairs lost to recorded errors in the pooled judged
  cells; at lit3 alone 28% (chr) and 33% (ctx). At lit4 the forecast map is not evaluable in 3 of 4
  sets.
- **Comparator by fold** follows ok shares as well as accuracy: where alfak-main is ok on fewer units,
  it is compared on fewer units.
- **Heavy tails in R-large** (finding R2-3): crossed gains at single levels reach intervals of
  (−83.1, 0.018) and (0.002, 3,189); the pooled medians decide and stay stable.
- **Single-level driver cells** have 7 or 8 base landscapes and decide nothing.
- **The oracle arm's KARST and alfak units have the same ok counts as the default arm**; the files give counts
  only, so equal units are likely but not shown (section 2.2).

## 8. Carry rows (`log/STAGE2_CARRY.md`) and findings

| Carry row | Status |
|---|---|
| D3 F19 (ledger rows for D1 note section 2) | addressed here: **none of the 18 choices of D1 note section 2 has a ledger row.** `isolation/LEDGER.tsv` (233 rows) has rows from packages A4, A4b, A6, C5a, C5a-R only; no row names D1_MEASURES, kn_measures or E1. Missing: large-step threshold θ; call rule θ_p; 5 edges for an edge statistic; 5 called edges for precision; 5 + 5 edges for the AUC; 5 karyotypes per whole-landscape statistic; 5 edges per scorer edge score; 5 base landscapes to show (flag below 10); 10 base landscapes and 20 data sets per criterion; R-large item 1 (0.10, interval above 0); item 2 (0.05 against B7b alone); g* = 0.05; crossing g*/2 = 0.025; bootstrap (10,000, percentile, seed rule); per-landscape mean; dominant-component class; patches stratum; condition groups. Not edited (finding R2-6) |
| D3-T re-check 1 N1 | addressed in section 3 ("O-L4 fit's residual gap") |
| P-fit (usage scripts; oracle convergence 26/87) | addressed in 2.4; deleting `results/run2/usage/` is for Tao |
| RUN2-PARTB1 (alfak errors) | addressed in 2.1; outcomes, not failures |
| RUN2-PARTB2 (KARST errors; lit3 8.0 GB on 8G) | addressed in 2.1, 2.3 |
| RUN2-PARTB2 C (d4 oracle lit3 3,594 errors) | addressed in 2.1, 3 |
| RUN2-PARTB3 (35,590 forecast outcomes) | addressed in 2.2 |
| S5 (reference errors read) | addressed in 2.2 |
| S5 (deficit groups none; Tao "b") | addressed in 4, 5 |
| E4a-2 F2 (paired units, wording, lit4) | addressed in 4 |
| E4a-2 F1 (exact win metrics only) | addressed in 4 |
| E4a-2 F3-F5 | addressed in 7 |
| E4a-2 work folder (594 MB) | not addressed to REP-2; for Tao (keep or delete) |

**Findings of this report** (for G-B; none changes a verdict of a table):

| Id | Severity | What |
|---|---|---|
| R2-1 | Medium | L1 passes in iso on R-large (all), but the gain is on edges with an unobserved end (+0.183); on edges with both ends observed O-L1 loses (−0.196), RMSE at distance 0 rises (g −0.300) and Spearman at distance 0 falls (−0.097), all with intervals away from 0 (`D4/ceiling.tsv`). The rule as written passes; G-B should weigh the cost on observed karyotypes before L1 goes on (no-harm criteria of 8.4) |
| R2-2 | Medium | O-L4 raises the RMSE at distance 1 in all four judged groups (g −0.068 to −0.156, intervals below 0), and in most groups shown beside. L4's RMSE route therefore closes on an oracle that worsens its own measure; whether O-L4 as built is a ceiling for that measure is open. R-large item 1 also fails, so the verdict "L4 closes" does not depend on it |
| R2-3 | Low | Crossed R-large gains are heavy-tailed at single levels (intervals up to 3,189 at lit3; to −83 at lit2). Item 2 has no interval condition; L2's pooled item 2 (0.469, interval 0.111 to 0.697) is still above 0.05 |
| R2-4 | Medium | Beside the map: on the log score the neutral reference beats KARST in 11 of 12 default-arm groups (intervals below 0) and the true landscape beats it in all 12; KARST beats neutral on Fig. 2d in all 12. "No deficit against alfak" is not "KARST forecasts the log score better than a neutral model". Relevant to PLAN 9.1's reading of "no deficit" |
| R2-5 | Low | The HPC table runs of D4-tab (run) and E4-map were made by Sonnet 5.5 runners, not the Opus 5.5 high that PLAN 11.3 names (the scripts were audited; the E4-map write-up is Opus). G-B decides whether this is the "models" stop rule |
| R2-6 | Medium | No ledger row for any of the 18 choices of D1 note section 2 (and none for E1's thresholds). LEDGER_FORMAT 1: "A choice without a row is not made". The level rule's thresholds rest on these choices |
| R2-7 | Low | V15's status differs between documents: "proposed, not decided" (PLAN_Ver5 8.2; brief) against "adopted by Tao 2026-12-11 23:04" (D1 note section 2; COMMON "V1-V17 as recommended"). It changes no verdict |
| R2-8 | Low | The memory tier of the KARST lit4 fit arrays (peak 27.3 GB) is not stated in the files on my list; no OOM occurred |

## 9. Files cited (sha256, first 8 hex)

| sha256 | File (STUDY-relative) |
|---|---|
| 3262bb47 | PLAN_Ver5.md |
| b83639d8 | briefs/REP_2.md |
| ef64a2e7 | briefs/COMMON.md |
| bfa1b764 | design/D1_MEASURES.md |
| 73ca67c7 | design/E1_FORECAST_MEASURES.md |
| 46a9161a | log/PFIT.md |
| 9a653636 | log/RUN2_PARTB1.md |
| c5359a4b | log/RUN2_PARTB2.md |
| fbb96c39 | log/RUN2_PARTB3.md |
| 5c59dcf6 | log/D4_RUN.md |
| db653366 | log/E4_MAP_RUN.md |
| ed501f4e | log/hpc_actual.md |
| 084d474b | log/D4_TAB.md |
| 9ed1ed3c | log/D4_TABLES.md |
| f3d25f66 | log/D3_T.md |
| e838dad6 | log/E4_MAP.md |
| a356f327 | log/E4_MAP_TABLES.md |
| 2e9682be | log/E4a_2.md |
| 7287e77e | log/MAIN.md (state at reading) |
| 41e133b4 | log/STAGE2_CARRY.md |
| 9153f11d | isolation/LEDGER.tsv |
| f37777fe | isolation/LEDGER_FORMAT.md |
| f6ab049b | results_hpc/d4_tables/main_1/health.tsv |
| 4004e0dc | results_hpc/d4_tables/main_1/checks.txt |
| 49277742 | results_hpc/d4_tables/main_1/missing_shares.tsv |
| 92c102c5 | results_hpc/d4_tables/main_1/level_rule_cells.tsv |
| 625e4bd1 | results_hpc/d4_tables/main_1/level_rule_verdict.tsv |
| aebb59f7 | results_hpc/d4_tables/main_1/ceiling.tsv |
| c9581461 | results_hpc/d4_tables/main_1/ceiling_strata.tsv |
| 81f09c65 | results_hpc/d4_tables/main_1/default_levels.tsv |
| a91c5cdc | results_hpc/d4_tables/main_1/manifest.tsv (all 13 listed outputs equal on the Mac) |
| a93966c2 | results_hpc/e4_tables/map_1/map.tsv |
| 1282fdc1 | results_hpc/e4_tables/map_1/map_lit4_beside.tsv |
| dc83d429 | results_hpc/e4_tables/map_1/deficit_groups.tsv |
| a24a7ee7 | results_hpc/e4_tables/map_1/beside.tsv |
| b92117dc | results_hpc/e4_tables/map_1/comparator_choice.tsv |
| 67cd21e7 | results_hpc/e4_tables/map_1/status_counts_baseline.tsv |
| 0e3adfbc | results_hpc/e4_tables/map_1/w1_failures.tsv |
| 182f0ba0 | results_hpc/e4_tables/map_1/e4_tables_manifest.tsv (all 15 listed outputs equal on the Mac) |
| 0d727ac8 | log/REP_2_work/rd.R (guarded reader) |
| b83e8f0b | log/REP_2_work/02_level.R |
| c7aef4ac | log/REP_2_work/03_level_by_rate.R |
| 8299e414 | log/REP_2_work/04_ceiling.R |
| d094b1d0 | log/REP_2_work/05_strata.R |
| 1aa66496 | log/REP_2_work/06_map.R |
| 35ff950e | log/REP_2_work/08_beside_cells.R |
| 6dcfc2ea | log/REP_2_work/08_beside_cells.tsv |
| 5e36d402 | log/REP_2_work/09_arms.R |
| b46808b6 | log/REP_2_work/09_arms.tsv |
| 059294e4 | log/REP_2_work/10_beside.R |
| 966e2e67 | log/REP_2_work/11_health.R |

Outputs of the work scripts (`*.out`) are in `log/REP_2_work/`. No figure was made.
