# REP-2b: addendum to REP-2. The corrected L1 ceiling O-L1b and rule G-B1 (Ver2)

Author: claude-opus-5-5 (Opus 5.5, high), 2026-12-14. Brief: `briefs/REP_2b.md` (step 1.11 of PLAN_Ver6 11.4).
Log: `log/REP_2b.md`. I ran none of the arrays or tables. A number check (Fable 5.2 high, step 1.12) follows, then
gate G-B1 (1.13). Simulated development data only; no real data was read.

**Ver2** (2026-12-14, after the number check of step 1.12, `log/REP_2b_numcheck.md`: PASS WITH CHANGES, 0 number
differences). Changes: the hash of `log/hpc_actual.md` (section 6); the error messages quoted as recorded (section 1);
the two bootstrap intervals of the same cells named (section 3); the base-landscape counts of the both-ends-observed
cells (sections 2, 3, 5 and Figure 1, redrawn as `_Ver2`); descriptive words replaced by numbers; sources named for
statements not taken from a table. No number changed. `report/REP_2b.md` (7005a01c) is kept unchanged.

Short names: **GB/** = `results_hpc/d4b_tables/gb1/` (the G-B1 tables of step 1.10); **D4/** =
`results_hpc/d4_tables/main_1/` (stage 2; only L1 / O-L1 rows used); **W/** = `report/REP_2b_fig/` (my read
scripts and their plain-text extracts). Every table file was read through `kn_split_guard_start` and, where it has
a `split` column (`GB/stats.tsv`, `D4/stats.rds`), through `kn_dev_rows` (`W/rep2b_read.R`, `W/rep2b_extract.R`).
"Line" means the line of the file, header = line 1. "Base" = base landscapes. Form as REP-2 (`report/REP_2_Ver2.md`).

**Verdict in force (reading B):** G-B1 does not pass. No group passes: chr and ctx fail all three items; iso passes
item 1 but fails item 2 (0.049 < 0.05), item 3 (1.295 > 1.02) and `item3_act` (1.472 > 1.02); patchy is not
evaluable (`GB/gb1_verdict.tsv` lines 2-6; `GB/checks.txt` line 17). Reading A gives the same: no group passes.

## 1. What was run

**Code versions** (sha256, first 8; the Mac copies equal the hashes named in `GB/manifest.tsv` and `log/D2b.md`).
- O-L1b plug-in, D2b Ver2 (study R code over the unchanged stage-2 oracle build; no new package patch, D1b 5.1):
  `R/kn_d2b_oracle.R` 97ea43d6, `R/kn_d2b_fit.R` 48a5dc87, `R/kn_d2b_plugins.R` 0048a8ac, `R/kn_d2b_identity.R`
  5a466cc6 (`log/D2b.md`, fix round 2). Method hash of every O-L1b record: 26146605 (`GB/checks.txt` line 9).
- Oracle build 60a7f35f (all 7,020 oracle records: O-L1b, O-L1b+B7b, B7b); reference library of the 2,340 reused
  default fits cdae8c41 (`GB/checks.txt` lines 2, 8, 9).
- Score and table code: `R/kn_d4b_score_lib.R` 59b6aee9, `R/kn_d4b_table_lib.R` d658ca0a, `R/kn_d4b_tables.R`
  77ec75c7, `R/kn_measures.R` 2fc57685, `R/kn_split_guard.R` 5920eea7 (`GB/manifest.tsv` lines 6-13). Score code hash
  f1c6916a on every score record; table code hash f6f7e25f (`GB/manifest.tsv` lines 31-32; `GB/checks.txt` line 13).

**Identity gate: PASS, at the second run.** The first HPC identity job (25402606) ended FAILED with script verdict
FAIL. Items (a) to (e) were all SAME (3,469 SAME, 0 DIFF; direct 42/42). Item (f), the unit tests, had 35 passed and
1 failed. `log/D2b.md` (fix round 2) records the cause as a defect of the test, not of O-L1b: the test asserted that no gate file exists, but inside the
job the gate file exists, because the job writes `INCOMPLETE` into it at its start (`log/D2b.md`, fix round 2). The
fix added `R/tests/test_kn_d2b_Ver2.R` (fa50166a) and `hpc/d2b_identity_Ver2.sh` (f333268d); the four gate-hashed
files did not change. The rerun (25403069) COMPLETED: 3,469 SAME, 0 DIFF, (f) 36 passed, 0 failed; gate PASS
(`log/hpc_actual.md` lines 266 and 281; hash in section 6). The gate file named by the tables has sha256 3f9490ea and reads PASS; the
stage-2 gate abcc5adf reads PASS too (`GB/checks.txt` line 1).

**Counts.** 2,340 data sets (chr, ctx, iso; lit1 to lit3 and r1) × 2 new variants = **4,680 O-L1b fits**, all
COMPLETED, 0 failed, no OOM, no rerun, 102.5 CPU-h (`log/hpc_actual.md` line 286). With the reused default and B7b
fits, **9,360 fits were scored**; 0 fit missing, 0 score missing (`GB/checks.txt` line 3; `GB/missing.tsv` 0 rows;
`GB/missing_shares.tsv`: every share 0). Every score equals its record, fit and truth are unchanged (line 5); truth
valid for 9,360 rows (line 14).

**Free identity check (D1b 5.2): PASS** over the 4,680 O-L1b fits: **1,092 not acting**, each identical to its
reused partner fit (`O-L1b` = `default`, `O-L1b+B7b` = `B7b`), and **3,588 acting** (`GB/checks.txt` line 6). So
1,794 data sets of 2,340 have a large event step in their domain (O-L1b acts), and 546 do not. `acts`, `n_wide` and
the frame hash agree between the two variants in all 2,340 data sets (line 12). `mark_kind` equals `mark_expected` in
all 2,340 O-L1b records (`W/04_wide.out` line 2).

**Fit health.** Recorded method errors (an outcome, not a failure; D1 7.2) by group and rate level, of the planned
fits (`W/03_health.out`, from `GB/stats.tsv` status; totals agree with `GB/health.tsv` lines 2-17):

| Group | Rate | Fits per variant | default | B7b | O-L1b | O-L1b+B7b |
|---|---|---|---|---|---|---|
| chr | lit1 | 198 | 0 | 0 | 0 | 7 (3.5%) |
| chr | lit2 | 162 | 0 | 0 | 0 | 11 (6.8%) |
| chr | lit3 | 180 | 51 (28.3%) | 51 | 51 | 51 |
| chr | r1 | 180 | 0 | 0 | 0 | 5 (2.8%) |
| ctx | lit1 | 198 | 0 | 0 | 0 | 8 (4.0%) |
| ctx | lit2 | 162 | 2 (1.2%) | 2 | 2 | 11 (6.8%) |
| ctx | lit3 | 180 | 60 (33.3%) | 60 | 60 | 60 |
| ctx | r1 | 180 | 0 | 0 | 0 | 7 (3.9%) |
| iso | lit1 | 198 | 0 | 0 | 0 | 0 |
| iso | lit2 | 162 | 0 | 0 | 0 | 0 |
| iso | lit3 | 180 | 5 (2.8%) | 5 | 5 | 5 |
| iso | r1 | 360 | 0 | 0 | 0 | 0 |
| **all** | | 2,340 | 118 | 118 | 118 | 165 |

- O-L1b alone has the same errors as the default, in the same data sets (lit3: 116 of 116; `W/03_health.out`). They
  begin "A timepoint has no cell inside the model domain." (lit2 2, lit3 116 in every variant; recorded text).
- O-L1b+B7b has **47 errors more than B7b alone**, all in acting fits whose B7b fit is "ok": lit1 15, lit2 20, r1 12,
  all in chr and ctx. Their recorded messages: "No candidate history (…) could be used: the posterior mode at the fitted scales
  could not be found at any." (35) and "No candidate history (…) has a finite marginal likelihood: the scale
  optimisation failed at each." (12) (`W/03_health.out`, last two tables).
- Share of convergence code 1 among "ok" fits, O-L1b against default: lit1 0.268 / 0.350, lit2 0.211 / 0.225, lit3
  0.125 / 0.123, r1 0.240 / 0.326; O-L1b+B7b against B7b: 0.166 / 0.172, 0.192 / 0.122, 0.158 / 0.120, 0.097 / 0.113
  (`GB/health.tsv` lines 2-17, column `share_code1`).
- Rebuild gradient above 1e-3 (`n_grad_above_1e3`): O-L1b+B7b 8 (lit1), 6 (lit2), 2 (r1), largest 10.2, 29.3 and 3.09;
  B7b 2 at lit3; O-L1b 0 everywhere (`GB/health.tsv` lines 5, 9, 11, 17).
- The 5% rule (missing fits per rate level × arm × variant): largest share 0.0000 (`GB/checks.txt` line 4).

## 2. Rule G-B1, per group

Rule (PLAN_Ver6 8.2; D1b 4.3). Oracle arm, KARST, main populations, lit1-3 pooled. In one group all of:
item 1, O-L1b against default, median R-large (all) gain ≥ 0.10 with ci_low > 0; item 2, O-L1b+B7b against B7b,
median ≥ 0.05; item 3, O-L1b against default, median ratio RMSE_d0(a)/RMSE_d0(b) ≤ 1.02 (interval shown, no
condition). Reading B (in force, Tao 2026-12-13 21:2x) adds `item3_act` (item 3 over acting pairs only). A criterion
needs 10 base landscapes and 20 data sets. Non-acting pairs stay in the all-pairs cells (counted in the last
number of column 7).

Cells (`GB/gb1_cells.tsv`, rate set lit1-3; `Line` = its line; column 7 = pairs planned / data sets with a paired value
/ pairs lost to a recorded error / non-acting pairs among them):

| Group | Item | Median | 95% interval | Threshold | Status | Planned / used / err / not acting | Base | Line |
|---|---|---|---|---|---|---|---|---|
| chr | item1 | -0.027 | (-0.373, 0.001) | 0.1 | fail | 540 / 485 / 51 / 71 | 23 | 5 |
| chr | item2 | -2.606 | (-50.543, -0.134) | 0.05 | fail | 540 / 467 / 69 / 71 | 23 | 10 |
| chr | item3 | 1.060 | (1.030, 1.114) | 1.02 | fail | 540 / 489 / 51 / 75 | 23 | 15 |
| chr | item1_act | -0.036 | (-0.444, 0.005) | 0.1 | fail | 457 / 414 / 43 / 0 | 23 | 25 |
| chr | item2_act | -2.606 | (-50.543, -0.066) | 0.05 | fail | 457 / 396 / 61 / 0 | 23 | 26 |
| chr | item3_act | 1.069 | (1.038, 1.114) | 1.02 | fail | 457 / 414 / 43 / 0 | 23 | 27 |
| chr | item3x | 1.196 | (1.080, 2.029) | 1.02 | fail | 540 / 471 / 69 / 75 | 23 | 20 |
| ctx | item1 | -0.016 | (-0.210, 0.013) | 0.1 | fail | 540 / 466 / 62 / 63 | 23 | 28 |
| ctx | item2 | -0.673 | (-2.408, -0.146) | 0.05 | fail | 540 / 449 / 79 / 63 | 23 | 33 |
| ctx | item3 | 1.051 | (1.036, 1.074) | 1.02 | fail | 540 / 477 / 62 / 74 | 23 | 38 |
| ctx | item1_act | -0.016 | (-0.139, 0.022) | 0.1 | fail | 462 / 403 / 59 / 0 | 23 | 48 |
| ctx | item2_act | -1.321 | (-3.664, -0.026) | 0.05 | fail | 462 / 386 / 76 / 0 | 23 | 49 |
| ctx | item3_act | 1.058 | (1.051, 1.074) | 1.02 | fail | 462 / 403 / 59 / 0 | 23 | 50 |
| ctx | item3x | 1.196 | (1.055, 1.487) | 1.02 | fail | 540 / 460 / 79 / 74 | 23 | 43 |
| iso | item1 | 0.126 | (0.059, 0.174) | 0.1 | pass | 540 / 527 / 5 / 91 | 23 | 51 |
| iso | item2 | 0.049 | (0.000, 0.096) | 0.05 | fail | 540 / 527 / 5 / 91 | 23 | 56 |
| iso | item3 | 1.295 | (1.012, 1.796) | 1.02 | fail | 540 / 528 / 5 / 97 | 23 | 61 |
| iso | item1_act | 0.195 | (0.119, 0.249) | 0.1 | pass | 438 / 436 / 2 / 0 | 21 | 71 |
| iso | item2_act | 0.077 | (0.010, 0.128) | 0.05 | pass | 438 / 436 / 2 / 0 | 21 | 72 |
| iso | item3_act | 1.472 | (1.059, 1.931) | 1.02 | fail | 438 / 431 / 2 / 0 | 21 | 73 |
| iso | item3x | 1.104 | (0.995, 1.535) | 1.02 | fail | 540 / 528 / 5 / 97 | 23 | 66 |

`item1_act`, `item2_act` and `item3x` decide nothing (`decides` FALSE); `item3_act` decides under reading B only
(`GB/gb1_cells_A.tsv` and `GB/gb1_cells_B.tsv` differ only in `decides` of lines 27, 50, 73). The deciding cells of
reading A have 23 base landscapes and 449 or more data sets (`GB/gb1_verdict.tsv`, `n_base_min`, `n_datasets_min`);
the `item3_act` cells have 23, 23, 21 base landscapes and 414, 403, 431 data sets (chr, ctx, iso). All are above 10 and 20. The bootstrap check of item 3 holds: |1 − median(g) − median(ratio)| ≤ 2.2e-16 over 33 cells
(`GB/checks.txt` line 16).

**Readings side by side** (`GB/gb1_verdict.tsv` lines 2-6):

| Group | Mark | item1 | item2 | item3 | Reading A | item3_act | Reading B (in force) |
|---|---|---|---|---|---|---|---|
| patchy | none | not evaluable | not evaluable | not evaluable | not passed | not evaluable | not passed |
| chr | chromosome | fail (−0.027) | fail (−2.606) | fail (1.060) | fail | fail (1.069) | fail |
| ctx | context | fail (−0.016) | fail (−0.673) | fail (1.051) | fail | fail (1.058) | fail |
| iso | isolated | pass (0.126) | fail (0.049) | fail (1.295) | fail | fail (1.472) | fail |
| any | | | | | **FALSE** | | **FALSE** |

`groups_passed_A` and `groups_passed_B` are empty; `n_groups_not_evaluable` 1; `largest_missing_share` 0 (line 6).
The verdict in force: **G-B1 does not pass under reading B; no group of L1 passes any reading.**

Beside, single rate levels and r1 (median, line of `GB/gb1_cells.tsv`). Each single lit level has 7 or 8 base
landscapes in these cells ("few", not evaluable); r1 has 15 (chr, ctx) or 30 (iso) and decides nothing:

| Group | Item | lit1 | lit2 | lit3 | r1 |
|---|---|---|---|---|---|
| chr | item1 | -0.009 (L6) | -0.500 (L7) | -0.016 (L8) | 0.000 (L9) |
| chr | item2 | -1.982 (L11) | -427.215 (L12) | -0.092 (L13) | -0.441 (L14) |
| chr | item3 | 1.063 (L16) | 1.049 (L17) | 1.079 (L18) | 1.102 (L19) |
| ctx | item1 | -0.026 (L29) | -0.076 (L30) | 0.005 (L31) | 0.000 (L32) |
| ctx | item2 | -0.550 (L34) | -16.237 (L35) | -0.038 (L36) | -0.314 (L37) |
| ctx | item3 | 1.067 (L39) | 1.044 (L40) | 1.051 (L41) | 1.114 (L42) |
| iso | item1 | 0.214 (L52) | 0.174 (L53) | 0.035 (L54) | 0.026 (L55) |
| iso | item2 | 0.126 (L57) | 0.049 (L58) | -0.119 (L59) | 0.031 (L60) |
| iso | item3 | 1.313 (L62) | 1.828 (L63) | 1.005 (L64) | 1.000 (L65) |

Item-2 cells of chr and ctx: chr lit2 median −427.215 (line 12), ctx lit2 −16.237 (line 35); chr lit1-3 interval
−50.543 to −0.134 (line 10), ctx lit1-3 −2.408 to −0.146 (line 33). At r1, iso item 3 reads "pass" (1.000, line 65).

## 3. O-L1b against the default, beside O-L1 (stage 2)

Same pairs, same unit, same bootstrap as D1. Item-1 pairs: a = O-L1b (or O-L1) against the reused default fit.
R-large: difference a − b, by edge set (all large edges; both ends observed; one end unobserved). RMSE: g = 1 −
RMSE(a)/RMSE(b), so g < 0 means a has the larger error; Spearman and coverage: difference a − b. O-L1b from
`GB/gb1_ceiling.tsv`, O-L1 from `D4/ceiling.tsv` (rows `level` L1, `comparison` item1/item2). The O-L1 values are the
stage-2 cells unchanged (iso R-large all 0.145, obs −0.196, unobs 0.183, RMSE d0 −0.300 as REP-2 section 3). The
R-large (all) cells of `GB/gb1_ceiling.tsv` have the same median, base landscapes and data sets as items 1 and 2;
their intervals come from other bootstrap keys (`GB/checks.txt` line 18) and differ. Examples: chr item 2 (−50.543,
−0.134) in `GB/gb1_cells.tsv` line 10 against (−33.750, −0.050) in `GB/gb1_ceiling.tsv` line 458; ctx item 1 (−0.210,
0.013) in `GB/gb1_cells.tsv` line 28 against (−0.141, 0.020) in `GB/gb1_ceiling.tsv` line 482; ctx item 2 (−2.408,
−0.146) line 33 against (−2.946, −0.146) line 506. **The deciding intervals are those of `GB/gb1_cells.tsv`**
(section 2); the tables below use `GB/gb1_ceiling.tsv`, so that every measure has the same bootstrap.

**lit1-3 pooled, item-1 pairs:**

| Measure | Group | O-L1b median (interval) | base / data sets | line | O-L1 median (interval) | line |
|---|---|---|---|---|---|---|
| r_large_all | chr | -0.027 (-0.373, 0.005) | 23 / 485 | 434 | 0.041 (0.026, 0.078) | 7514 |
| r_large_all | ctx | -0.016 (-0.141, 0.020) | 23 / 466 | 482 | 0.054 (0.034, 0.065) | 7778 |
| r_large_all | iso | 0.126 (0.059, 0.174) | 23 / 527 | 530 | 0.145 (0.115, 0.193) | 7994 |
| r_large_obs | chr | 0.016 (0.001, 0.076) | 22 / 161 | 435 | -0.021 (-0.058, 0.022) | 7515 |
| r_large_obs | ctx | 0.035 (-0.001, 0.115) | 20 / 196 | 483 | -0.036 (-0.086, 0.028) | 7779 |
| r_large_obs | iso | 0.359 (0.242, 0.577) | 21 / 369 | 531 | -0.196 (-0.252, -0.171) | 7995 |
| r_large_unobs | chr | -0.027 (-0.375, 0.001) | 23 / 484 | 436 | 0.044 (0.023, 0.066) | 7516 |
| r_large_unobs | ctx | -0.016 (-0.140, 0.013) | 23 / 466 | 484 | 0.055 (0.034, 0.066) | 7780 |
| r_large_unobs | iso | 0.102 (0.045, 0.147) | 23 / 527 | 532 | 0.183 (0.130, 0.233) | 7996 |
| rmse_d0 | chr | -0.060 (-0.114, -0.030) | 23 / 489 | 447 | -0.037 (-0.064, -0.026) | 7527 |
| rmse_d0 | ctx | -0.051 (-0.068, -0.036) | 23 / 477 | 495 | -0.039 (-0.058, -0.025) | 7791 |
| rmse_d0 | iso | -0.295 (-0.828, -0.012) | 23 / 528 | 543 | -0.300 (-0.512, -0.186) | 8007 |
| rmse_d1 | chr | -0.312 (-1.048, -0.088) | 23 / 489 | 448 | -0.052 (-0.072, -0.016) | 7528 |
| rmse_d1 | ctx | -0.263 (-0.606, -0.066) | 23 / 478 | 496 | -0.033 (-0.114, -0.024) | 7792 |
| rmse_d1 | iso | -0.425 (-0.596, -0.238) | 23 / 535 | 544 | -0.032 (-0.091, 0.005) | 8008 |
| rmse_d2 | chr | -0.318 (-1.131, -0.095) | 23 / 489 | 449 | -0.045 (-0.078, -0.025) | 7529 |
| rmse_d2 | ctx | -0.227 (-0.835, -0.071) | 23 / 478 | 497 | -0.048 (-0.137, -0.027) | 7793 |
| rmse_d2 | iso | -0.338 (-0.449, -0.222) | 23 / 535 | 545 | -0.011 (-0.080, 0.006) | 8009 |
| spearman_d0 | chr | -0.047 (-0.054, -0.036) | 23 / 489 | 450 | -0.049 (-0.069, -0.015) | 7530 |
| spearman_d0 | ctx | -0.033 (-0.058, -0.023) | 23 / 477 | 498 | -0.028 (-0.051, -0.020) | 7794 |
| spearman_d0 | iso | -0.014 (-0.041, 0.002) | 23 / 528 | 546 | -0.097 (-0.138, -0.035) | 8010 |
| spearman_d1 | chr | -0.097 (-0.194, -0.061) | 23 / 489 | 451 | -0.012 (-0.096, -0.002) | 7531 |
| spearman_d1 | ctx | -0.117 (-0.153, -0.065) | 23 / 478 | 499 | -0.019 (-0.059, -0.001) | 7795 |
| spearman_d1 | iso | -0.013 (-0.022, 0.008) | 23 / 535 | 547 | -0.026 (-0.055, 0.003) | 8011 |
| spearman_d2 | chr | -0.077 (-0.187, -0.049) | 23 / 489 | 452 | -0.021 (-0.068, -0.009) | 7532 |
| spearman_d2 | ctx | -0.101 (-0.130, -0.045) | 23 / 478 | 500 | -0.029 (-0.055, -0.015) | 7796 |
| spearman_d2 | iso | -0.007 (-0.019, 0.005) | 23 / 535 | 548 | -0.043 (-0.052, -0.002) | 8012 |
| coverage95_d0 | chr | 0.057 (0.022, 0.117) | 23 / 489 | 453 | 0.009 (-0.001, 0.021) | 7533 |
| coverage95_d0 | ctx | 0.047 (0.028, 0.089) | 23 / 477 | 501 | 0.016 (0.001, 0.035) | 7797 |
| coverage95_d0 | iso | 0.019 (0.012, 0.036) | 23 / 528 | 549 | -0.073 (-0.111, -0.028) | 8013 |
| coverage95_d1 | chr | 0.013 (0.001, 0.047) | 23 / 489 | 454 | 0.006 (0.000, 0.012) | 7534 |
| coverage95_d1 | ctx | 0.046 (0.011, 0.078) | 23 / 478 | 502 | 0.007 (-0.000, 0.017) | 7798 |
| coverage95_d1 | iso | 0.000 (-0.000, 0.002) | 23 / 535 | 550 | 0.000 (-0.004, 0.004) | 8014 |
| coverage95_d2 | chr | 0.037 (0.002, 0.089) | 23 / 489 | 455 | 0.007 (0.000, 0.009) | 7535 |
| coverage95_d2 | ctx | 0.049 (0.013, 0.119) | 23 / 478 | 503 | 0.003 (-0.000, 0.008) | 7799 |
| coverage95_d2 | iso | 0.000 (-0.000, 0.000) | 23 / 535 | 551 | -0.000 (-0.001, 0.001) | 8015 |

**lit1-3 pooled, crossed pairs (a+B7b against B7b alone), R-large and RMSE:**

| Measure | Group | O-L1b+B7b median (interval) | base / data sets | line | O-L1+B7b median (interval) | line |
|---|---|---|---|---|---|---|
| r_large_all | chr | -2.606 (-33.750, -0.050) | 23 / 467 | 458 | -0.010 (-0.581, 0.028) | 7538 |
| r_large_all | ctx | -0.673 (-2.946, -0.146) | 23 / 449 | 506 | 0.018 (-0.023, 0.055) | 7802 |
| r_large_all | iso | 0.049 (0.000, 0.096) | 23 / 527 | 554 | 0.087 (0.058, 0.138) | 8018 |
| r_large_obs | chr | -0.023 (-0.152, 0.000) | 22 / 153 | 459 | -0.008 (-0.017, 0.057) | 7539 |
| r_large_obs | ctx | -0.029 (-0.118, 0.010) | 20 / 182 | 507 | 0.003 (-0.014, 0.060) | 7803 |
| r_large_obs | iso | 0.311 (0.129, 0.369) | 21 / 369 | 555 | -0.153 (-0.183, -0.107) | 8019 |
| r_large_unobs | chr | -2.620 (-34.833, -0.135) | 23 / 466 | 460 | -0.012 (-0.587, 0.024) | 7540 |
| r_large_unobs | ctx | -0.674 (-2.422, -0.146) | 23 / 449 | 508 | 0.021 (-0.023, 0.057) | 7804 |
| r_large_unobs | iso | 0.004 (-0.055, 0.061) | 23 / 527 | 556 | 0.121 (0.060, 0.176) | 8020 |
| rmse_d0 | chr | -0.196 (-0.800, -0.080) | 23 / 471 | 471 | -0.055 (-0.101, -0.026) | 7551 |
| rmse_d0 | ctx | -0.196 (-0.487, -0.104) | 23 / 460 | 519 | -0.052 (-0.167, -0.031) | 7815 |
| rmse_d0 | iso | -0.104 (-0.568, 0.005) | 23 / 528 | 567 | -0.314 (-0.434, -0.202) | 8031 |
| rmse_d1 | chr | -30.785 (-288.218, -1.516) | 23 / 471 | 472 | -0.046 (-2.644, -0.007) | 7552 |
| rmse_d1 | ctx | -4.627 (-13.105, -1.406) | 23 / 461 | 520 | -0.060 (-0.322, -0.014) | 7816 |
| rmse_d1 | iso | -0.158 (-0.664, -0.073) | 23 / 535 | 568 | -0.091 (-0.232, -0.049) | 8032 |
| rmse_d2 | chr | -93.729 (-2651.912, -2.327) | 23 / 471 | 473 | -0.082 (-5.400, -0.006) | 7553 |
| rmse_d2 | ctx | -5.397 (-16.998, -2.415) | 23 / 461 | 521 | -0.069 (-0.514, -0.027) | 7817 |
| rmse_d2 | iso | -0.201 (-0.433, -0.082) | 23 / 535 | 569 | -0.116 (-0.227, -0.055) | 8033 |

**By rate level** (medians only, O-L1b / O-L1; item-1 pairs). Intervals, base landscapes, data sets and the line of
every cell are in `W/05_compact.out`. Single lit levels have 7 or 8 base landscapes in 11 of the 12 measures; R-large
over edges with both ends observed has fewer: lit1 7 (chr), 5 (ctx), 6 (iso); lit2 7, 7, 7; lit3 8, 8, 8; r1 12, 4, 14.
All single-level cells are "few"; r1 is shown beside, never pooled. Figure 1 shows the R-large and RMSE rows with
intervals (`W/fig1_OL1b_vs_OL1_Ver2.pdf`, `.png`).

chr:

| Measure | lit1 | lit2 | lit3 | r1 (beside) |
|---|---|---|---|---|
| r_large_all | -0.009 / 0.058 | -0.500 / 0.039 | -0.016 / 0.021 | 0.000 / 0.124 |
| r_large_obs | 0.074 / -0.066 | 0.001 / 0.007 | 0.002 / -0.015 | 0.148 / 0.149 |
| r_large_unobs | -0.012 / 0.061 | -0.506 / 0.044 | -0.017 / 0.021 | 0.000 / 0.120 |
| rmse_d0 | -0.063 / -0.074 | -0.049 / -0.030 | -0.079 / -0.029 | -0.102 / -0.057 |
| rmse_d1 | -0.240 / -0.048 | -1.947 / -0.022 | -0.183 / -0.065 | -0.328 / -0.097 |
| rmse_d2 | -0.304 / -0.047 | -2.247 / -0.028 | -0.141 / -0.068 | -0.159 / -0.081 |
| spearman_d0 | -0.045 / -0.069 | -0.053 / -0.032 | -0.040 / -0.024 | -0.063 / -0.056 |
| spearman_d1 | -0.084 / -0.003 | -0.237 / -0.016 | -0.080 / -0.010 | -0.192 / -0.068 |
| spearman_d2 | -0.071 / -0.013 | -0.193 / -0.027 | -0.071 / -0.005 | -0.167 / -0.068 |
| coverage95_d0 | -0.003 / 0.001 | 0.073 / 0.008 | 0.172 / 0.035 | 0.000 / 0.005 |
| coverage95_d1 | 0.003 / 0.007 | 0.085 / 0.013 | 0.003 / 0.003 | 0.000 / 0.000 |
| coverage95_d2 | 0.004 / 0.008 | 0.108 / 0.007 | 0.005 / 0.001 | 0.000 / 0.004 |
| base landscapes (R-large all) | 8 | 7 | 8 | 15 |

ctx (r1 both-ends-observed: 4 base landscapes, below 5, not shown; `GB/gb1_ceiling.tsv` line 627):

| Measure | lit1 | lit2 | lit3 | r1 (beside) |
|---|---|---|---|---|
| r_large_all | -0.026 / 0.059 | -0.076 / 0.065 | 0.005 / -0.004 | 0.000 / 0.046 |
| r_large_obs | 0.026 / 0.072 | 0.061 / -0.078 | 0.035 / -0.016 | NA / NA |
| r_large_unobs | -0.027 / 0.062 | -0.076 / 0.065 | 0.003 / 0.001 | 0.000 / 0.046 |
| rmse_d0 | -0.067 / -0.038 | -0.044 / -0.049 | -0.051 / -0.024 | -0.114 / -0.046 |
| rmse_d1 | -0.429 / -0.026 | -0.439 / -0.038 | -0.099 / -0.079 | -0.147 / 0.000 |
| rmse_d2 | -0.705 / -0.044 | -0.582 / -0.048 | -0.090 / -0.082 | -0.133 / -0.003 |
| spearman_d0 | -0.034 / -0.027 | -0.064 / -0.065 | -0.015 / -0.021 | -0.088 / -0.046 |
| spearman_d1 | -0.117 / -0.002 | -0.133 / -0.029 | -0.083 / -0.023 | -0.192 / 0.011 |
| spearman_d2 | -0.091 / -0.021 | -0.113 / -0.048 | -0.073 / -0.015 | -0.164 / -0.006 |
| coverage95_d0 | 0.004 / 0.001 | 0.047 / 0.016 | 0.117 / 0.054 | 0.000 / 0.006 |
| coverage95_d1 | 0.056 / 0.010 | 0.100 / 0.020 | 0.011 / 0.000 | 0.045 / 0.021 |
| coverage95_d2 | 0.058 / 0.002 | 0.145 / 0.012 | 0.017 / 0.001 | 0.038 / 0.001 |
| base landscapes (R-large all) | 8 | 7 | 8 | 15 |

iso:

| Measure | lit1 | lit2 | lit3 | r1 (beside) |
|---|---|---|---|---|
| r_large_all | 0.214 / 0.161 | 0.174 / 0.149 | 0.035 / 0.131 | 0.026 / 0.106 |
| r_large_obs | 0.694 / -0.224 | 0.427 / -0.166 | 0.165 / -0.195 | 0.530 / -0.174 |
| r_large_unobs | 0.207 / 0.200 | 0.133 / 0.202 | 0.015 / 0.162 | 0.026 / 0.106 |
| rmse_d0 | -0.313 / -0.145 | -0.828 / -0.512 | -0.005 / -0.320 | 0.000 / -0.058 |
| rmse_d1 | -0.263 / 0.000 | -0.566 / -0.001 | -0.347 / -0.083 | 0.000 / 0.005 |
| rmse_d2 | -0.222 / -0.006 | -0.384 / 0.006 | -0.338 / -0.071 | 0.000 / -0.019 |
| spearman_d0 | 0.013 / -0.045 | -0.086 / -0.147 | -0.027 / -0.104 | 0.000 / -0.027 |
| spearman_d1 | 0.010 / 0.001 | -0.017 / -0.026 | -0.020 / -0.060 | 0.000 / -0.006 |
| spearman_d2 | 0.010 / -0.010 | -0.007 / -0.022 | -0.019 / -0.058 | 0.000 / -0.028 |
| coverage95_d0 | 0.037 / -0.020 | 0.014 / -0.094 | 0.016 / -0.092 | 0.000 / -0.006 |
| coverage95_d1 | 0.002 / 0.003 | 0.000 / -0.004 | -0.000 / 0.000 | 0.000 / 0.006 |
| coverage95_d2 | 0.000 / 0.000 | -0.000 / -0.002 | 0.000 / -0.000 | 0.000 / 0.000 |
| base landscapes (R-large all) | 8 | 7 | 8 | 30 |

What the tables show, without interpretation:
- **iso.** R-large over edges with both ends observed: O-L1b +0.359 (0.242, 0.577), O-L1 −0.196. Over edges with one
  end unobserved: O-L1b +0.102, O-L1 +0.183. RMSE at distance 0: g −0.295 for O-L1b, −0.300 for O-L1. RMSE at
  distances 1 and 2: O-L1b g −0.425 and −0.338; O-L1 −0.032 and −0.011. Spearman at distance 0: O-L1b −0.014
  (−0.041, 0.002), O-L1 −0.097. Coverage at distance 0: O-L1b +0.019, O-L1 −0.073.
- **chr, ctx.** R-large (all) gain of O-L1b is below 0 (−0.027, −0.016). Deciding intervals (`GB/gb1_cells.tsv` lines
  5, 28): (−0.373, 0.001) and (−0.210, 0.013); the table above (`GB/gb1_ceiling.tsv`) gives (−0.373, 0.005) and
  (−0.141, 0.020). O-L1 was +0.041 and +0.054. Over edges with both ends observed O-L1b is +0.016 and +0.035 (161 and 196 data sets).
  RMSE g of O-L1b is below 0 at every distance (d0 −0.060 and −0.051; d1 −0.312 and −0.263; d2 −0.318 and −0.227),
  with intervals below 0; Spearman difference is below 0 at every distance (−0.117 to −0.033); coverage difference is
  above 0 (+0.013 to +0.057).
- **Crossed (with B7b).** In chr and ctx: R-large all −2.606 and −0.673; RMSE g at distance 2 −93.729 and −5.397. In iso R-large all is +0.049, obs +0.311, unobs +0.004.
- **By level, iso.** The R-large (all) gain is 0.214, 0.174, 0.035 at lit1, lit2, lit3; the distance-0 RMSE g is −0.313,
  −0.828, −0.005 at lit1, lit2, lit3. At r1 every O-L1b median of iso except R-large is 0.000.

## 4. States widened per fit

From the O-L1b records of `GB/stats.tsv` (variant `O-L1b`; `O-L1b+B7b` has the same frame, `GB/checks.txt` line 12),
my medians and counts (`W/04_wide.out`); medians in brackets are over acting fits only. O-L1 beside: median `n_wide`
and `n_wide_driver` of the stage-2 O-L1 records (`D4/stats.rds`, variant O-L1, same 2,340 data sets).
Cross-check: share acting and the medians of `n_wide`, `n_wide/n_states`, `n_wide_observed`, `n_marked` per group at each
single level (lit1, lit2, lit3, r1) equal `GB/gb1_acts.tsv` lines 2-13.

| Group | Rate | Fits | Acting (share) | n_wide median (acting) | q90 / max | n_wide = n_wide_marked | n_wide / n_states median (acting) | n_wide_observed median (acting) | n_marked median | reference widened | O-L1 n_wide median (of them driver) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| chr | lit1-3 | 540 | 457 (0.846) | 5 (7) | 32.2 / 130 | 540 of 540 | 0.0233 (0.0240) | 5 (7) | 204 | 320 | 24.5 (12) |
| chr | lit1 | 198 | 145 (0.732) | 5 (10) | 28 / 58 | 198 of 198 | 0.0167 (0.0240) | 4.5 (9) | 211 | 70 | 25 (14.5) |
| chr | lit2 | 162 | 144 (0.889) | 9 (12) | 26 / 94 | 162 of 162 | 0.0241 (0.0244) | 8.5 (12) | 370.5 | 111 | 36 (25) |
| chr | lit3 | 180 | 168 (0.933) | 3 (3.5) | 97.1 / 130 | 180 of 180 | 0.0233 (0.0233) | 3 (3) | 114.5 | 139 | 8 (4) |
| chr | r1 | 180 | 131 (0.728) | 9 (13) | 31.1 / 51 | 180 of 180 | 0.0304 (0.0476) | 4 (7) | 127 | 48 | 20 (13) |
| ctx | lit1-3 | 540 | 462 (0.856) | 5.5 (8) | 42 / 172 | 540 of 540 | 0.0247 (0.0263) | 5 (7) | 156.5 | 327 | 33.5 (8) |
| ctx | lit1 | 198 | 131 (0.662) | 4 (11) | 35.3 / 59 | 198 of 198 | 0.0119 (0.0267) | 3.5 (10) | 178 | 75 | 28 (7) |
| ctx | lit2 | 162 | 156 (0.963) | 20 (20) | 53.9 / 93 | 162 of 162 | 0.0311 (0.0317) | 17.5 (19) | 391.5 | 121 | 93 (17) |
| ctx | lit3 | 180 | 175 (0.972) | 3 (3) | 31.8 / 172 | 180 of 180 | 0.0243 (0.0244) | 2 (3) | 71 | 131 | 17 (2) |
| ctx | r1 | 180 | 130 (0.722) | 4 (6) | 15 / 26 | 180 of 180 | 0.0195 (0.0244) | 3 (6) | 141.5 | 95 | 19.5 (7) |
| iso | lit1-3 | 540 | 438 (0.811) | 2 (2) | 7 / 15 | 540 of 540 | 0.0100 (0.0118) | 1 (2) | 2 | 311 | 53 (1) |
| iso | lit1 | 198 | 124 (0.626) | 1 (1) | 3 / 9 | 198 of 198 | 0.0037 (0.0079) | 0 (1) | 1 | 68 | 32.5 (0) |
| iso | lit2 | 162 | 153 (0.944) | 2 (2) | 5 / 15 | 162 of 162 | 0.0115 (0.0116) | 2 (2) | 3 | 102 | 85 (2) |
| iso | lit3 | 180 | 161 (0.894) | 4 (4) | 9 / 14 | 180 of 180 | 0.0158 (0.0172) | 3 (3) | 4 | 141 | 111.5 (3) |
| iso | r1 | 360 | 176 (0.489) | 0 (1) | 2 / 6 | 360 of 360 | 0.0000 (0.0105) | 0 (1) | 1 | 97 | 19 (0) |
- `n_wide_marked` = `n_wide` in all 4,680 O-L1b and O-L1b+B7b records (`W/04_wide.out` line 3): every widened state
  carries the mark.
- Share acting, lit1-3: chr 0.846, ctx 0.856, iso 0.811. At r1: 0.728, 0.722, 0.489.
- O-L1b widens a median of 5 (chr), 5.5 (ctx) and 2 (iso) states per fit at lit1-3, about 1% to 2.5% of the domain;
  O-L1 widened 24.5, 33.5 and 53. 90% quantile and maximum: chr 32.2 and 130, ctx 42 and 172, iso 7 and 15.
- The reference state is widened in 1,198 of the 1,794 acting fits (chr 368, ctx 422, iso 408 of 588, 592, 614
  acting fits, r1 included) and in no non-acting fit (`W/04_wide.out`; D1b 1.3 allows it: the reference state is
  widened when it is the marked end of a large event step).
- In iso, widened states with multiplier below 1 exist (`n_wide_down` summed: 380 at lit1-3); in chr and ctx all
  widened states have multiplier above 1 (`W/04_wide.out`, columns `n_up`, `n_down`).
- `n_observed` per fit is not in the tables. The ratio `n_wide_observed / n_nodes_d0` (scored karyotypes at distance
  0, acting fits) has median 0.058 (chr), 0.081 (ctx), 0.024 (iso) at lit1-3 (`W/04_wide.out`, `med_wide_obs_per_d0`).

## 5. Limits

- The tables are simulated development data, oracle arm, main populations at lit1 to lit3, with r1 beside. They say
  nothing about lit4 (no O-L1b fit; D1b 4.1), the patchy group (no mark; not evaluable), the default arm, or real data.
- O-L1b is an oracle: it is given the generator's multiplier field (D1b 1.1). Its cells are not cells of a candidate
  prior.
- Single lit levels have 7 or 8 base landscapes, and 5 to 8 in the both-ends-observed R-large cells: below
  D1's 10, so those cells are "few" and decide nothing. The
  pooled cells mix three levels whose medians differ (section 3).
- Recorded method errors remove pairs: up to 12.8% (chr) and 14.6% (ctx) of the item-2 pairs at lit1-3, 0.9% in iso.
  The 47 extra errors of O-L1b+B7b are all in acting chr and ctx fits, so every pair the crossed cells of chr and ctx lose
  beyond the default's errors is an acting pair. The tables do not say what those fits would have scored.
- R-large differences of chr and ctx: crossed intervals reach −50.543 (chr lit1-3, `GB/gb1_cells.tsv` line 10);
  single-level medians reach −427.215 (chr lit2 item 2, line 12). The median over base landscapes is the statistic of record; the tables do not give the per-data-set spread
  beyond the intervals.
- `n_observed` per fit is not recorded in the tables; section 4 uses scored karyotypes at distance 0 instead.
- No interpretation and no recommendation on L1 are given here. The decision belongs to gate G-B1 (step 1.13) and Tao.

## 6. Files cited (sha256, first 8)

| File | sha256 |
|---|---|
| `GB/gb1_verdict.tsv` | ffd0833f |
| `GB/gb1_cells.tsv` (= `gb1_cells_B.tsv`) | ec79ddfa |
| `GB/gb1_cells_A.tsv` | 2f4616cd |
| `GB/gb1_ceiling.tsv` | 074eaec8 |
| `GB/gb1_acts.tsv` | a7327c25 |
| `GB/health.tsv` | 560bb3a8 |
| `GB/stats.tsv` | adff186c |
| `GB/checks.txt` | 3dcf0e39 |
| `GB/manifest.tsv` | 5484a74d |
| `GB/missing.tsv`, `GB/missing_shares.tsv`, `GB/rerun_chunks.tsv` | 7c9459f2, 2005eb95, e948bcb1 |
| `D4/ceiling.tsv` | aebb59f7 |
| `D4/stats.rds` | c082bfdd |
| `log/hpc_actual.md` (lines 266, 281, 286 cited) | af0fa48f when Ver1 was written (lines 1-291); 8f9fbb3d at Ver2 (293 lines; lines 1-291 not re-hashed, lines 266, 281, 286 read again and unchanged) |
| `log/D2b.md`, `log/D4b_TAB.md` | 6b7bdcf4, 43e37394 |
| `design/D1b_OL1B.md`, `design/D1_MEASURES.md` | 4fc848b0, bfa1b764 |
| `report/REP_2_Ver2.md` | 3fd6b0c5 |
