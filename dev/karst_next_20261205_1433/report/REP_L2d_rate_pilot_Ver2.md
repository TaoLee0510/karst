# L2d, stage M1: pilot report (a missegregation rate per chromosome)

Author: agent `L2D_M1.14` (claude-opus-5-5), 2026-12-19. **Version 2**, after the number check (`log/L2D_M1.14_check.md`);
version 1 is `report/REP_L2d_rate_pilot.md` (sha256 7450fa74…), kept unchanged. Changes are listed at the end. Step M1.14 of `PLAN_L2d_AMENDMENT_1_r2.md` (section 4.6).
The author did not write the design note, the code, the runs or the re-computation. This report reads their outputs.
Simulations only, development base seeds only, no real data. The production package is not changed.

**Three cautions** (amendment section 2; note section 0).
1. No weight rule was expected to win. Every outcome row below is as legitimate as any other; none is a failure.
2. The simulations hold no general asymmetry between loss and gain. They can show what a rule costs, not that a direction helps.
3. Which weight rule is true is a question of biology. A row describes the simulator, not cells.

## 0. Codes used in this report

| Code | Plain meaning |
|---|---|
| pilot | The first, smaller run of stage M1 reported here: one condition, one simulator, one mean rate, 15 base seeds |
| core | The larger run that may follow on Tao's word at S-M1: two conditions, two simulators, two mean rates, the same 15 base seeds |
| founder | The diploid karyotype every simulated population starts from (5e4 cells) |
| major | A karyotype that a fit treats as a main, frequent state; the fitted steps are measured from it |
| one-step neighbour | A karyotype that differs from a major by one copy of one chromosome (a gain or a loss) |
| no map | A fit that ended but could export no fitness table for the forecast engine, because no karyotype was frequent enough ("no frequent karyotypes detected for minobs = 10"); its read-outs are kept, it has no forecast |
| T2, T6, T9 | Rate-note items for Tao: T2, the input rate is the plain mean of the 22 per-chromosome rates; T6, whether and in what order stage M1 runs (pilot first, core only on Tao's word); T9, KARST's default rule stays W-uni |
| G-L2d-2b | Tao's gate after stage M1: whether a rate per chromosome is offered as an input, with which rules, and the default |
| route E-b | The forecast engine used here: today's alfakR engine (commit f93b2d2) with one sampler extended to a rate per chromosome, built as a study library |
| Q1 | Question 1: when the fit assumes a higher missegregation rate for chromosome c, do the fitted fitness steps to c's one-step neighbours move as the rate note derived? |
| Q2 | Question 2: where does a wrong rate land in the fitted landscape: curvature coefficients, dosage coefficients, or the fitted scales? |
| Q3 | Question 3: does fitting (and forecasting) under the true rule give better forecasts than equal rates, when the truth is not equal rates? |
| Q4 | Question 4: what does fitting under a wrong rule cost, compared with equal rates? |
| W-uni | Weight rule "uniform": all 22 autosomes missegregate at the same rate (what KARST does today). Id `wuni` |
| W-lin(3) | Rate linear in chromosome length, the longest autosome 3 times the shortest. Id `wlin3` |
| W-len | Rate proportional to chromosome length (GRCh38 assembled lengths). Id `wlen` |
| W-lin(1/3) | The reverse of W-lin(3) (shortest chromosome 3 times the longest): the "wrong rule" on the W-lin(3) truth. Id `wlin3rev` |
| W-lin(1/ρ) | The reverse of W-len, ρ = 5.3298 (longest / shortest autosome, gate 9): the "wrong rule" on the W-len truth. Id `wlenrev` |
| rule weights | All rules have plain mean 1 over the 22 autosomes, so the one input rate is the mean rate (item T2) |
| lit2 | Mean rate 0.00049 per copy and division |
| r1 | Mean rate 5e-5 per copy and division (not in the pilot) |
| ABM-Karst / ABM-alfak | The study's two agent-based simulators that make the true populations. The pilot uses ABM-Karst only |
| G-w0p8 | The landscape condition: a smooth Gaussian random field at wavelength 0.8, with no chromosome event |
| MD-G0p8-chr-x1p3 | The proposed second condition of the core: the same landscape plus a driver on one chromosome, fitness multiplier 1.3 |
| cell | One true rule × one mean rate × one simulator × one condition, the nine observation designs pooled. The pilot has three cells, named by their true rule |
| design T2-iA-dB | A two-time-point observation design: interval i1/i2/i3 = 11/26/70 days, depth d1/d2/d3 = 65/220/640 cells |
| base seed | One of the 15 development landscapes 165201 to 165215; the unit of resampling |
| s_b | The mean of the paired differences of one base seed (over its data sets for Q1/Q2, over its forecast units for Q3/Q4) |
| n_base | The number of base seeds with at least one evaluable unit (15 is all) |
| median, interval | The median of s_b over base seeds, and its 95% percentile bootstrap interval [lo, hi] (10,000 resamples of base seeds) |
| m1, m2, m3 | The margins of the reading rule: m1 = 0.001 per day per unit of ln w (Q1, Q2-curv, Q2-dos), m2 = 0.10 on the log of a fitted scale (Q2-scale), m3 = 0.01 nat per cell of the log score (Q3, Q4) |
| UP | Median above +m and lo above 0 |
| DOWN | Median below −m and hi below 0 |
| NONE | "No material difference": lo at least −m and hi at most +m |
| UNCLEAR | "Too little to tell": none of the three |
| A1 | The Q1 statistic: minus the slope of the change in the symmetric step (mean of the gain-neighbour and loss-neighbour steps) on the centred ln w, per day per unit of ln w. The rate note predicts A1 > 0 |
| Aq | The Q2-curv statistic: the same slope taken on the curvature coefficients |
| Q2-dos | The slope of the dosage coefficients, net of the efflux term 2β(w_A − w_B), which follows from the rate and weights alone |
| Q2-share | Median Aq / median A1: the part of the movement that sits in the curvature coefficients (reference 0.5) |
| Q2-scale | ln(fitted scale under another rule) − ln(fitted scale under the reference rule), for the curvature and the residual scale |
| LS | Log score per cell of a forecast against the true population (nat per cell; higher is better) |
| LS(a, b) | LS of the forecast from a fit under rule a, run by the engine under rule b |
| crossing | A forecast whose engine runs at another rule than its fit |
| references | Forecasts of the true landscape and of a neutral (flat) landscape, both run at the true rule; plus "no change" (the last training time point carried forward) |
| U0 | KARST's default trend prior, used in every fit of stage M1 |
| C1 to C5 | The comparison tables of note section 8 (C1 per cell, C2 by design, C3 fit rule × engine rule, C4 references, C5 gates, counts and CPU) |
| X(k) | The k-th smallest of the 15 base-seed values s_b |
| S-M0, S-M1 | Tao's stops: S-M0 approved the note (sha256 efaa61a2…); S-M1 is this report: core or not |
| T5 | Rate-note item 5: reuse of existing stored populations in the core |
| fail row | The first test of every statistic: more than 5% of a cell's data sets with one fit of the pair in error where the other succeeded |
| CPU-h | CPU-hours, from Slurm's sacct on the HPC (RED) |

Sources. `O<n>` = `results_hpc/l2d/l2d_m1p_20261218/score_pilot_v4/outcome_rows_pilot.tsv`, row n (columns `word`, `median`,
`lo`, `hi`, `n_base`; sha256 da364945…). Other tables of that folder are named by file. `FU` = the follow-up of
`log/L2D_M1.13e.md` and `results_local/l2d_m1_recompute/fu_exact_limit_words.tsv`. `M1.11` = `log/L2D_M1.11.md`. Numbers
marked "(this report)" were computed by me from the named tables with `results_local/l2d_m1_report/look2.R`, `look3.R`,
`price.R`.

## 1. The outcome rows

All rows: ABM-Karst, lit2, G-w0p8, 15 base seeds; n_base = 15 in every row that has a word. The `fail` row fired
nowhere (`table_c1_pilot.tsv`, `share_error_where_other_ok` = 0 in all nine rows). Words are those of the frozen rule
(note 7.1) under the scorer's draw. Two words depend on that draw; they are marked † and treated in section 3.

### 1.1 In plain words

**True rule W-uni** (the truth has equal rates; the compared fits assume W-len or W-lin(3)).
- Q1. Fitting under W-len moves the fitted steps with the assumed weight, in the derived direction: UP, A1 median 0.0101
  [0.0081, 0.0117] (O1). The movement is larger with 640 cells than with 65 cells: UP, 0.0225 [0.0168, 0.0243] (O2).
- Q2. The curvature coefficients take the movement: UP, 0.0103 [0.0087, 0.0125] (O3); share 1.027 [0.996, 1.089],
  "mostly in curvature" (O5). Dosage net of the efflux term: UNCLEAR, 0.00013 [−0.0011, 0.0008] (O4). A W-len fit
  inflates the curvature scale: UP, 0.486 [0.441, 0.549] (O11); so does a W-lin(3) fit: UP, 0.232 [0.109, 0.351] (O13).
  Residual scale: NONE for W-len, −0.076 [−0.091, −0.007] (O12) †; NONE for W-lin(3), −0.024 [−0.070, 0.021] (O14).
- Q3. Not read on this truth: the true-rule fit and the W-uni fit are the same fit (note 7.1, "not by construction" 1).
- Q4. Both non-uniform rules cost against W-uni when the truth is uniform: W-lin(3) DOWN, −0.0125 [−0.0192, −0.0009]
  (O15); W-len DOWN, −0.0382 [−0.0748, −0.0036] (O16).

**True rule W-lin(3)** (compared: the true-rule fit W-lin(3), the W-uni fit, the wrong fit W-lin(1/3)).
- Q1. UP, 0.00465 [0.00334, 0.00559] (O17); more with deeper draws: UP, 0.00812 [0.00539, 0.01073] (O18).
- Q2. Curvature: UP, 0.00481 [0.00297, 0.00552] (O19); share 1.036 [0.896, 1.088], "mostly in curvature" (O21).
  Dosage net of efflux: UNCLEAR, −0.00072 [−0.00256, 0.00050] (O20). Curvature scale, W-uni fit against the true fit:
  UNCLEAR, 0.092 [0.003, 0.203] (O27); W-lin(1/3) fit against the true fit: UP, 0.451 [0.318, 0.487] (O29). Residual
  scale: UNCLEAR for W-uni, 0.026 [−0.034, 0.104] (O28); UNCLEAR for W-lin(1/3), 0.004 [−0.050, 0.127] (O30).
- Q3. The true rule gives no material difference from W-uni: NONE, 0.0030 [−0.0049, 0.0097] (O31) †. Engines: no
  material difference between them for a uniform fit (Q3-cancel NONE, −0.00014 [−0.0047, 0.0036], O32).
- Q4. The wrong rule W-lin(1/3) costs: DOWN, −0.0293 [−0.0339, −0.0172] (O33).

**True rule W-len** (compared: W-len, W-uni, the wrong fit W-lin(1/ρ)).
- Q1. UP, 0.00576 [0.00371, 0.00692] (O34); more with deeper draws: UP, 0.0112 [0.0086, 0.0138] (O35).
- Q2. Curvature: UP, 0.00584 [0.00375, 0.00791] (O36); share 1.014 [0.970, 1.044], "mostly in curvature" (O38).
  Dosage net of efflux: UNCLEAR, −0.00139 [−0.00339, 0.00053] (O37). Curvature scale: UP for the W-uni fit, 0.193
  [0.157, 0.475] (O44), and UP for W-lin(1/ρ), 0.762 [0.440, 0.892] (O46). Residual scale: NONE for W-uni, −0.0006
  [−0.053, 0.059] (O45); UNCLEAR for W-lin(1/ρ), −0.09996 [−0.200, −0.013] (O47).
- Q3. Too little to tell: UNCLEAR, 0.0102 [−0.0028, 0.0195] (O48). Engines: NONE, 0.0013 [−0.0058, 0.0055] (O49).
- Q4. The wrong rule W-lin(1/ρ) costs: DOWN, −0.1195 [−0.1562, −0.0667] (O50).

### 1.2 The same rows as one table

| Question | Statistic and pair | W-uni cell | W-lin(3) cell | W-len cell |
|---|---|---|---|---|
| Q1 | Q1-move (A1), rule read vs W-uni | UP 0.0101 [0.0081, 0.0117] (W-len) | UP 0.00465 [0.00334, 0.00559] | UP 0.00576 [0.00371, 0.00692] |
| Q1 | Q1-depth (640 − 65 cells) | UP 0.0225 [0.0168, 0.0243] | UP 0.00812 [0.00539, 0.01073] | UP 0.0112 [0.0086, 0.0138] |
| Q2 | Q2-curv (Aq) | UP 0.0103 [0.0087, 0.0125] | UP 0.00481 [0.00297, 0.00552] | UP 0.00584 [0.00375, 0.00791] |
| Q2 | Q2-dos (net of efflux) | UNCLEAR 0.00013 [−0.00111, 0.00077] | UNCLEAR −0.00072 [−0.00256, 0.00050] | UNCLEAR −0.00139 [−0.00339, 0.00053] |
| Q2 | Q2-share (vs 0.5) | mostly in curvature 1.027 [0.996, 1.089] | mostly in curvature 1.036 [0.896, 1.088] | mostly in curvature 1.014 [0.970, 1.044] |
| Q2 | Q2-scale curvature, uniform vs true (W-uni cell: W-len and W-lin(3) vs W-uni) | UP 0.486 [0.441, 0.549]; UP 0.232 [0.109, 0.351] | UNCLEAR 0.092 [0.003, 0.203] | UP 0.193 [0.157, 0.475] |
| Q2 | Q2-scale curvature, reversed vs true | — | UP 0.451 [0.318, 0.487] | UP 0.762 [0.440, 0.892] |
| Q2 | Q2-scale residual, uniform vs true (W-uni cell: W-len and W-lin(3) vs W-uni) | NONE† −0.076 [−0.091, −0.007]; NONE −0.024 [−0.070, 0.021] | UNCLEAR 0.026 [−0.034, 0.104] | NONE −0.0006 [−0.053, 0.059] |
| Q2 | Q2-scale residual, reversed vs true | — | UNCLEAR 0.004 [−0.050, 0.127] | UNCLEAR −0.09996 [−0.200, −0.013] |
| Q3 | Q3-gain LS(true,true) − LS(uni,uni) | not read | NONE† 0.0030 [−0.0049, 0.0097] | UNCLEAR 0.0102 [−0.0028, 0.0195] |
| Q3 | Q3-cancel LS(uni,uni) − LS(uni,true) | not read | NONE −0.00014 [−0.0047, 0.0036] | NONE 0.0013 [−0.0058, 0.0055] |
| Q4 | Q4-cost LS(wrong,wrong) − LS(uni,uni) | DOWN −0.0125 [−0.0192, −0.0009] (W-lin(3)); DOWN −0.0382 [−0.0748, −0.0036] (W-len) | DOWN −0.0293 [−0.0339, −0.0172] (W-lin(1/3)) | DOWN −0.1195 [−0.1562, −0.0667] (W-lin(1/ρ)) |

Rows O1–O50 in order. Fifteen rows are "table only" by the note (the other rule pairs of Q1/Q2, O6–O10, O22–O26,
O39–O43): twelve carry a median and no word and are shown in section 2; the three Q2-share rows among them (O10, O26,
O43) carry no median, because Q2-share is read only for the pair read in Q1. Units behind Q3/Q4: 363 (W-uni cell), 357
(W-lin(3)), 378 (W-len) data set × horizon units (`q34_unit_differences_pilot.tsv`).

Size against the references, shown beside and deciding nothing (this report: median over base seeds of the paired
difference divided by the median over base seeds of LS(true landscape) − LS(neutral) on the same units, `forecast_units_pilot.tsv`):
the reference gap is 0.397 (W-uni), 0.291 (W-lin(3)), 0.349 (W-len) nat per cell. As a share of it: Q4 W-lin(3) on
W-uni −3%, Q4 W-len on W-uni −10%, Q3-gain W-lin(3) +1%, Q3-cancel W-lin(3) 0%, Q4 W-lin(1/3) −10%, Q3-gain W-len
+3%, Q3-cancel W-len +0.4%, Q4 W-lin(1/ρ) −34%.

By horizon (this report, mean of the unit differences of `q34_unit_differences_pilot.tsv` at 11 / 26 / 70 days): for
three of the four Q4 rows the cost of a wrong rule grows with the horizon (W-lin(1/ρ) on W-len: −0.037 / −0.089 /
−0.189; W-len on W-uni: −0.023 / −0.037 / −0.069; W-lin(1/3) on W-lin(3): −0.017 / −0.028 / −0.050); for W-lin(3) on
W-uni (O15) it does not: −0.0107 / −0.0164 / −0.0064. Q3-gain stays flat (W-lin(3): 0.0035 / 0.0037 /
0.0036; W-len: 0.0059 / 0.0078 / 0.0073).

## 2. The comparison Tao asked for (amendment 4.1; note section 8)

For each true rule: the fit under the true rule, under W-uni and under a wrong rule, side by side.

### Table C1, per cell, designs pooled (`table_c1_pilot.tsv`; paired rows from `outcome_rows_pilot.tsv`; "beside" columns this report from `pair_tables_by_data_set_pilot.tsv` and `level_by_fit_pilot.tsv`)

| True rule | Fit | Fits: attempted / ok / no map / error | RMS(fitted − true step), all / sym / anti (per day, median over fits) | Slope of sym. error on ln(w_fit/w_true) (median, beside) | LS own engine (mean; units) |
|---|---|---|---|---|---|
| W-uni | W-uni (true = uniform) | 135 / 134 / 8 / 1 | 0.0382 / 0.0222 / 0.0296 | — | −11.030 (363) |
| W-uni | W-lin(3) (wrong) | 135 / 134 / 8 / 1 | 0.0378 / 0.0211 / 0.0295 | −0.0060 | −11.042 (363) |
| W-uni | W-len (wrong) | 135 / 134 / 8 / 1 | 0.0389 / 0.0240 / 0.0298 | −0.0062 | −11.073 (363) |
| W-lin(3) | W-lin(3) (true) | 135 / 135 / 13 / 0 | 0.0405 / 0.0246 / 0.0296 | — | −11.359 (357) |
| W-lin(3) | W-uni | 135 / 135 / 13 / 0 | 0.0410 / 0.0262 / 0.0297 | −0.0017 | −11.363 (357) |
| W-lin(3) | W-lin(1/3) (wrong) | 135 / 135 / 13 / 0 | 0.0427 / 0.0276 / 0.0301 | −0.0047 | −11.394 (357) |
| W-len | W-len (true) | 135 / 135 / 8 / 0 | 0.0379 / 0.0231 / 0.0281 | — | −11.051 (378) |
| W-len | W-uni | 135 / 135 / 8 / 0 | 0.0407 / 0.0256 / 0.0284 | −0.0025 | −11.058 (378) |
| W-len | W-lin(1/ρ) (wrong) | 135 / 135 / 8 / 0 | 0.0458 / 0.0313 / 0.0290 | −0.0057 | −11.163 (378) |

Paired differences from the W-uni fit (rows with a word in section 1; medians of s_b, this report for the "beside" ones):

| True rule | Pair | A1 | Aq | Dosage raw (beside) | Efflux term (beside) | Dosage net | Δln curv. scale | Δln resid. scale | Δln dosage scale (beside) |
|---|---|---|---|---|---|---|---|---|---|
| W-uni | W-len − W-uni | 0.0101 UP | 0.0103 UP | 0.00100 | 0.00088 | 0.00013 UNCLEAR | +0.486 UP | −0.076 NONE† | +0.041 |
| W-uni | W-lin(3) − W-uni | 0.0063 (table) | 0.0061 (table) | 0.00061 | 0.00095 | −0.00034 (table) | +0.232 UP | −0.024 NONE | +0.025 |
| W-lin(3) | W-lin(3) − W-uni | 0.00465 UP | 0.00481 UP | 0.00023 | 0.00095 | −0.00072 UNCLEAR | −0.092 (= −O27) | −0.026 (= −O28) | +0.009 |
| W-lin(3) | W-lin(1/3) − W-uni | 0.0144 (table) | 0.0148 (table) | 0.00111 | 0.00084 | 0.00026 (table) | +0.373 | −0.016 | +0.013 |
| W-len | W-len − W-uni | 0.00576 UP | 0.00584 UP | −0.00052 | 0.00088 | −0.00139 UNCLEAR | −0.193 (= −O44) | +0.0006 (= −O45) | +0.038 |
| W-len | W-lin(1/ρ) − W-uni | 0.0151 (table) | 0.0164 (table) | −0.00008 | 0.00074 | −0.00082 (table) | +0.472 | −0.148 | +0.059 |

LS differences from the W-uni fit are the Q3-gain and Q4-cost rows of section 1. "(table)" = a median of O6–O9,
O22–O25, O39–O42 (no word by the note). For the reversed rules, A1 is computed against W-uni with ln w differences
of the opposite sign and larger size; a positive A1 there again means movement in the derived direction.
Not available: the medians of the fitted scales themselves (note 8 asks for them; the scorer writes only their log
differences). Fits without a map (87) still enter C1's read-outs; their read-outs are intact (`level_counts_pilot.tsv`).

### Table C2, by design (no rows; `table_c2_pilot.tsv` for counts; A1 this report, median of the data-set values of the read pair)

| Cell | i1-d1 | i1-d2 | i1-d3 | i2-d1 | i2-d2 | i2-d3 | i3-d1 | i3-d2 | i3-d3 |
|---|---|---|---|---|---|---|---|---|---|
| A1, W-uni cell (W-len vs W-uni) | 0.0014 | 0.0024 | 0.0339 | 0.0015 | 0.0020 | 0.0272 | 0.0010 | 0.0019 | 0.0188 |
| A1, W-lin(3) cell | 0.0011 | 0.0021 | 0.0099 | 0.0011 | 0.0019 | 0.0059 | 0.0010 | 0.0012 | 0.0089 |
| A1, W-len cell | 0.0010 | 0.0025 | 0.0136 | 0.0010 | 0.0020 | 0.0158 | 0.0008 | 0.0013 | 0.0078 |
| Fits without a map (all cells, of 135) | 18 | 0 | 0 | 30 | 0 | 0 | 36 | 3 | 0 |

The movement sits almost entirely in the 640-cell designs; at 65 and 220 cells A1 is near the margin m1 = 0.001.
Fits without a map are a feature of the 65-cell designs (`fit_status_pilot.tsv`, `no_map` by `design_id`).

### Table C3, fit rule × engine rule on the non-uniform truths (`table_c3_pilot.tsv`, `ls_mean`, nat per cell)

| True rule (units) | LS(true, true) | LS(true, uni) | LS(uni, true) | LS(uni, uni) | LS(wrong, wrong) |
|---|---|---|---|---|---|
| W-lin(3) (357) | −11.359 | −11.362 | −11.363 | −11.363 | −11.394 |
| W-len (378) | −11.051 | −11.054 | −11.059 | −11.058 | −11.163 |

The engine's rule changes the mean LS by at most 0.003 nat per cell for a given fit; the fit's rule changes it more.

### Table C4, references (`table_c4_pilot.tsv`, 405 units each, mean LS) beside the fits (C1)

| True rule | True landscape | Neutral | No change | KARST fits, own engine (C1) |
|---|---|---|---|---|
| W-uni | −10.012 | −10.387 | −11.660 | −11.030 to −11.073 |
| W-lin(3) | −10.381 | −10.728 | −11.922 | −11.359 to −11.394 |
| W-len | −9.950 | −10.317 | −11.598 | −11.051 to −11.163 |

The KARST means are over the 357–378 evaluable units, the references over all 405; the paired shares in section 1.2
are on the same units.

### Table C5, gates, counts and CPU-h: section 6 below.

## 3. The two draw-dependent words (a limit, and a question for Tao)

The frozen rule (note 7.1) takes the 2.5% and 97.5% percentiles of 10,000 bootstrap medians. A median of 15
base-seed values can only take the 15 values themselves, so the interval ends are order statistics. Exactly,
P(bootstrap median ≤ X(4)) = 0.02545 and P(≤ X(11)) = 0.97455 (`1 − pbinom(7, 15, k/15)`; checked by this report). Both
lie within 0.0005 of the cut points, so with 10,000 resamples (Monte Carlo SD about 0.0016) the lower end falls on X(4)
or X(5) and the upper end on X(11) or X(12) by chance. The limit of infinitely many resamples is [X(4), X(12)].

The re-computation (`log/L2D_M1.13e.md`, follow-up) reproduced all 35 bootstrap intervals exactly from the recorded
settings (`bootstrap_settings_pilot.tsv`). At the exact limit, 30 of 32 non-share rows keep their word; two change:

| Row | Statistic | Under the frozen rule (scorer's draw) | At the exact limit [X(4), X(12)] |
|---|---|---|---|
| O12 | W-uni cell, Q2-scale residual, W-len vs W-uni | NONE, [−0.0911, −0.0066] (lo between X(4) and X(5), see below) | UNCLEAR, [−0.1287, −0.0066] (lo below −m2 = −0.10) |
| O31 | W-lin(3) cell, Q3-gain | NONE, [−0.0049, 0.0097] (hi = X(11)) | UNCLEAR, [−0.0049, 0.0104] (hi above m3 = 0.01) |

The interval ends are type-7 quantiles. For O31 the scorer's upper end is exactly X(11), and for O28 (below) exactly
X(12). For O12 the scorer's lower end, −0.09109, is not one of the 15 values: it is an interpolation 97.5% of the way
from X(4) = −0.12872 to X(5) = −0.09013, because the 2.5% point of the 10,000 draws fell just past the last draw at X(4).

Both readings are reported. The frozen rule gives NONE; the same rule with an unlimited draw gives UNCLEAR. Neither is
preferred here. Other words that sit near a boundary but do not change under either reading: O47 (median −0.09996
against −m2 = −0.10; UNCLEAR either way), O48 (median 0.01018 against m3 = 0.01, lo below 0; UNCLEAR either way), O4,
O20 and O37 (Q2-dos: O4 lo −0.00111 near −m1; O20 hi 0.00050 and O37 hi 0.00053, just above 0; UNCLEAR either way), O28 (hi 0.1039 = X(12) in both).

**For Tao.** (a) Which word stands for O12 and O31 in the pilot: the frozen rule's (NONE) or the limit's (UNCLEAR)?
(b) For the core: keep the rule as approved at S-M0, or change it before any core array to the exact order-statistic
interval [X(4), X(12)] (for 15 base seeds), or to many more resamples with the quantile rule stated. A change touches
an [S-M0] item and needs Tao's approval.

## 4. What drives each number

- **The simulator.** ABM-Karst draws each copy of chromosome c with error rate β·w_c; under W-len chromosome 1 errs
  about 1.9 times as often as under equal rates (amendment 4.3, weight 1.905). The populations, data sets and truth objects follow from it. The true
  rule fixes which neighbours of the founder are fed, and how fast.
- **The rule's weights.** A fit under weights w assumes that a neighbour of c is fed in proportion to w_c. If it
  assumes too high a rate for c, it explains the observed neighbour counts with a lower fitness of those neighbours
  (Q1's derived direction). The reversed rules differ most from the truth; their fits move most (A1 against W-uni
  0.0144 and 0.0151 per unit of ln w, O22, O39) and cost most (O33, O50).
- **The fit.** KARST with U0 routes the movement mostly into the curvature coefficients (share about 1, O5, O21, O38)
  and through them into the fitted curvature scale (O11, O13, O29, O44, O46). Dosage, net of the arithmetic efflux term,
  shows no clear movement (UNCLEAR in all three cells). Fits use the population's own mean rate (0.00049), so only the
  rule differs between the fits of a data set.
- **The draws.** Movement is large only at 640 cells (table C2): deeper draws see more neighbour cells. At 65 cells
  some fits have no map (87 fits, all at 65 or 220 cells), and their forecast units drop out.
- **The engine.** Forecasts run the patched alfakR engine (route E-b, gates 7 and 8) with a per-chromosome sampler.
  For a given fit, changing the engine's rule moves LS by at most 0.003 nat per cell (C3); Q3-cancel is NONE in both
  cells.
- **The reading rule.** Words depend on the margins m1, m2, m3 (judgements approved at S-M0), on the count floor (10
  base seeds) and, for O12 and O31, on the bootstrap draw (section 3).

## 5. What the pilot can and cannot show

Can: for one condition (G-w0p8, no events), one simulator (ABM-Karst), one mean rate (0.00049) and young populations
(first time point at day 30 or 60), how KARST's fitted landscape and its forecasts respond to the assumed weight rule,
paired on the same data and seeds, read on 15 base seeds.

Cannot, or not yet:
- Anything at the rate 5e-5, under chromosome events, or with ABM-alfak: not run.
- Which rule is true in cells (caution 3); any loss/gain asymmetry (caution 2).
- Older populations, or majors far from the founder. The note expected "one major at the centre" and asked the report
  to count the majors and their distance from the founder (note 1.1). The scorer's tables hold no count of majors.
  The pair tables' column `n_pairs` has median 344 per data set (range 39 to 652; this report, `look3.R`, `look4.R`).
  If it counts the (major, chromosome) pairs behind A1, as I read it, most data sets hold several majors, not one
  (344 / 22 is about 16). Its definition is not in my read list and is not checked; it is a question for the core's scorer.
- Which reading of the anchor of m1 holds (note O-9: the level of the fitted birth rate). The plug-in records the
  intercept, but the scorer's tables do not carry it. Open.
- Q3 and Q4 are read on 15 base seeds of one cell each: "so far" (note 7.6).

The plan's cautions apply: the pilot rows describe the simulator; none decides whether a rate per chromosome is offered
(gate G-L2d-2b) or the default (T9).

## 6. Gates, counts, defects, re-computation (table C5)

### 6.1 Gates (`results_hpc/l2d/l2d_m1_gates/*.txt`, line 1 and named fields; note sha256 efaa61a2… in every file)

| # | Gate | Verdict | Key value |
|---|---|---|---|
| 1 | Kernel identity: 22 ones in the rate library equals the unpatched package bit for bit | PASS | domain 252 karyotypes; libraries e44b2275 (patched), 6a1f30b0 (base) |
| 2 | Kernel law against a brute-force product | PASS | worst relative difference 2.4e-15, 36 edges |
| 3 | Round trip of the weights; the guard stops a mismatched rule | PASS | |
| 4 | Generator law (chi-square against closed form) | PASS | p = 0.28, 0.086 (ABM-Karst W-uni, W-len), 0.244, 0.821 (ABM-alfak); judged by the coder's closed form (Tao's decision of 2026-12-18) |
| 5 | Population task, old path reproduces stored populations | PASS | two populations of base seed 165201 at r1 |
| 6 | Truth object | PASS (gates script Ver3, after the timing unit's truth objects) | 13,034 nodes |
| 7 | Engine, old path: draw for draw equal to today's engine | PASS | engine library 986b526e |
| 8a | One division against the closed form, new sampler | PASS | 198 cases, smallest p 0.0019, none repeated, joint largest z 2.69 |
| 8b | Whole forecasts at weights 1 against today's engine | PASS | largest z 2.79 of 189 comparisons, sensitivity share 1 (note section 6 asks at least 0.95), all replicates alive |
| 9 | Length table | PASS | GRCh38.p14 assembly report, ρ = 5.3298, weights computed twice, differences 0 |

Builds (`results_hpc/l2d/l2d_m1_build/*.tsv`): rate library = karst db9893c1 + patch 31883ae6; engine library =
alfakR f93b2d2 + patch 710d8805; both with their unpatched twins, one image (efadf216…) and one set of compiler flags.
Gate 6 first failed in 5 s (`EXPR must be a length 1 vector`): the gates script read the truth task's record as the
truth object. Fixed in the gates script Ver3 (`log/L2D_M1.7_fix3.md`: its new gate-6 test 13 passed, the Ver2 suite 163 passed;
the re-check `log/L2D_M1.7_fix3_recheck.md` ran the test again, 13 passed), then PASS. Gates used about 27 CPU-h:
26.7 CPU-h for the gate arrays plus single jobs each under 0.3 CPU-h (`log/L2D_M1.9b.md`, section sacct); gate 6 then
ran in 5 s (M1.11).

### 6.2 Counts (planned, run, failed, not evaluable)

| Kind | Planned | Run | Ended ok | Failed, by cause |
|---|---|---|---|---|
| Populations | 45 | 45 | 45 | 0 |
| Data sets | 405 | 405 | 405 | first array of the timing unit 27/27 failed (a table missing on RED: `observation_designs.tsv`); copied and rerun, all ok (M1.11) |
| Truth objects | 405 | 405 | 405, all valid (`fit_status_pilot.tsv`, `truth_valid` TRUE for all 405 data sets of each true rule; `truth_counts_pilot.tsv` shows 402 in the W-uni cell because it looks up truths only for fits that ended ok) | first array 27/27 failed as a consequence; rerun ok |
| Fits | 1,215 | 1,215 | 1,212 (87 of them without a map) | 3: one data set (`…S165204__lit2__wuni__T2-i3-d1`, 70 days, 65 cells) under all three rules: "a time point has no cell inside the model domain" (`fit_status_pilot.tsv`) |
| Forecast runs | 2,565 | 2,565 (all Slurm tasks completed) | | 0 task failures |
| Forecast units (run × horizon) | 7,695 | 7,695 | 7,194 ok | 9 (fit ended in error), 387 (fit has no map), 105 (no start cell on the map) (`table_c5_pilot.tsv`) |

Not evaluable, by reason (`unit_reasons_pilot.tsv`): KARST units evaluable 1,089 (W-uni truth), 1,785 (W-lin(3)), 1,890
(W-len); not evaluable for "fit has no map" 72 / 195 / 120, "no start cell" 45 / 45 / 15, "fit ended in error" 9 / 0 / 0.
All 405 units of each reference are evaluable. Pairs used for Q1/Q2: 134 data sets (W-uni cell) and 135 (other cells)
per pair, 8 to 13 of them with a no-map fit (`pair_counts_pilot.tsv`). Level tables: 1,212 fits used (`level_counts_pilot.tsv`).
Cross-check of the scorer's true fitness against the truth nodes: largest difference 0 over 405 data sets
(`crosscheck_true_fitness_pilot.tsv`; threshold 1e-12).

### 6.3 CPU-h by kind (sacct, M1.11; CPU-h per task = total / tasks)

| Kind | Tasks | CPU-h, timing unit + other 14 | Per task | Longest task |
|---|---|---|---|---|
| Populations | 45 | 0.01 + 0.27 = 0.28 | 0.0062 | 58 s |
| Data sets | 405 | 0.04 + 2.73 = 2.77 | 0.0068 | 62 s |
| Truth objects | 405 | 0.11 + 2.00 = 2.11 | 0.0052 | 42 s |
| Fits | 1,215 | 2.90 + 47.15 = 50.05 | 0.041 | 632 s |
| Forecasts, KARST engine (own 1,215 + crossings 540) | 1,755 | 17.27 + 246.66 = 263.93 | 0.150 | 1,969 s |
| Forecasts, true-landscape reference | 405 | 10.60 + 171.10 = 181.70 | 0.449 | 2,037 s |
| Forecasts, neutral reference | 405 | 9.72 + 157.74 = 167.46 | 0.413 | 1,983 s |
| **Pilot runs** | | **668.3** (forecasts 92%) | | |

Besides: failed first arrays 0.62 CPU-h, a kind-classifying probe 1.28, gates about 27 (M1.9b), scoring jobs 240, 321 and
295 CPU-s (`log/L2D_M1.13b.md`). The timing unit cost 40.7 CPU-h against the 494 estimated before it; the other 14
cost 627.7 against an estimate of 570 to 670.

### 6.4 The scorer's defects and fixes

1. Scorer Ver2 read the truth flags `truth_valid` and `scored_fit` at the top level of the truth record; they live
   under `$truth`. Every unit read as "truth not valid", every n_base was 0 and every word "too little to tell"
   (`log/L2D_M1.13c.md`). Its test used an invented flat record. Ver3 reads `rec$truth` with exact indexing, counts
   every reason, stops when a cell has no evaluable data set, and its test uses the real record shape (190 passed: `log/L2D_M1.13d.md`, again in `log/L2D_M1.13d_recheck.md`);
   first contact with real records also fixed the level table, the cross-check and the forecast-unit reasons
   (`log/L2D_M1.13d.md`). A first Ver2 job also failed to load `karst` (library path), fixed in the job script.
2. Ver3 wrote no per-unit forecast table, so Q3/Q4 could not be recomputed. Ver4 adds four output tables only
   (`forecast_units`, `per_base_seed_sb`, `bootstrap_settings`, `q34_unit_differences`); its outcome rows are byte-equal
   to Ver3's (`cmp`, `log/L2D_M1.13b.md`). This report reads Ver4.

The first two score runs are kept aside on RED. A known limit (Tao, S-M0): the run records hold an absolute library path.

### 6.5 Re-computation (`log/L2D_M1.13e.md` and its follow-up)

Independent code reproduced every count, every median (largest difference 5.8e-15), tables C1 and C2, the count tables,
the per-unit Q3/Q4 differences (within 1e-13) and all 35 bootstrap intervals exactly from the recorded settings. 48 of
50 words are reproduced under the scorer's draw; the two draw-dependent words of section 3 change at the exact limit.
Verdict there: "reproduced except draw-dependent words (rows 12 and 31)".

## 7. For stop S-M1

### 7.1 The measured price of the core

Basis: the pilot's CPU-h per task by kind (section 6.3), times the core's remaining counts (amendment 4.4; note section 9):
195 populations, 1,755 data sets, 1,755 truth objects, 5,265 fits, 11,115 forecast runs (5,265 own engine + 2,340
crossings = 7,605 on the KARST engine; 1,755 true-landscape and 1,755 neutral references). `price.R` (this report).

| Kind | Core tasks | Per task (pilot) | CPU-h |
|---|---|---|---|
| Populations | 195 | 0.0062 | 1.2 |
| Data sets | 1,755 | 0.0068 | 12.0 |
| Truth objects | 1,755 | 0.0052 | 9.1 |
| Fits | 5,265 | 0.041 | 216.9 |
| Forecasts, KARST engine | 7,605 | 0.150 | 1,143.7 |
| Forecasts, true-landscape reference | 1,755 | 0.449 | 787.4 |
| Forecasts, neutral reference | 1,755 | 0.413 | 725.7 |
| **Core, remaining** | | | **about 2,900 CPU-h** (2,896) |

Every count is 195 / 45 = 4.3333 times the pilot's, so the price is 4.3333 × 668.3 = 2,896 CPU-h. Assumptions: (i) a task costs the
same at 5e-5 as at 0.00049, under the event condition as under G-w0p8, and for ABM-alfak as for ABM-Karst; none of these
is measured. (ii) The 40 landscape × simulator units are 30 ABM-Karst and 10 ABM-alfak; ABM-alfak populations and their
forecasts may cost differently. (iii) No gate is rerun (same builds). Not included: scoring (a few CPU-h), add-hours
monitors, reruns at higher memory tiers. An upper bound, if every task cost as much as the slowest pilot task of its
kind: about 7,100 CPU-h. The amendment's planning figure was 5,846 CPU-h (range 1,751 to 19,678) at an assumed 1 CPU-h
per fit and population. Forecasts are 92% of the price; the two reference forecasts alone are 52%.

### 7.2 T5, reuse of existing populations

Stored populations on these base seeds (note 1.1): ABM-Karst at r1 on all 15, at lit2 on 3; ABM-alfak at r1 on slots
1 to 5 and at lit2 on slot 2; under `MD-G0p8-chr-x1p3` at r1: 15 ABM-Karst, 5 ABM-alfak. They were made by the old path
(one scalar rate, no rule in their id or seed key). They could stand only for W-uni truths.

What the pilot shows: (a) cost is not a reason either way. A population costs 0.006 CPU-h; all 195 new ones cost about
1.2 CPU-h, and with their data sets and truth objects about 22 CPU-h, under 1% of the core. Forecasts, which must run in
any case on the per-chromosome engine, are 92%. (b) Gate 5 shows that the new population task, called without a rule,
reproduces stored populations bit for bit; so a reused population is a faithful old-path population. (c) The amendment
(4.1) made the W-uni truths through the same per-chromosome path as the other truths, "so that the truths differ in the
rule alone"; reuse would give up that for the reused W-uni truths. What reuse could add is pairing with results of
earlier stages on the same populations; the pilot says nothing about that. Decision: Tao's.

### 7.3 The core's second condition

The note proposes `MD-G0p8-chr-x1p3` (the G-w0p8 landscape with a driver on one chromosome, multiplier 1.3). Reasons
(note 1.2): it shares the 15 base seeds with G-w0p8, so the event is read beside its own background; it has stored
populations at r1 (15 ABM-Karst, 5 ABM-alfak), so T5 can be decided alike for both conditions; `MD-G0p8-chr-x2` has
none at r1; the smaller multiplier is expected (not shown) to leave more days with a valid truth. Consequence: the core
has 15 independent base seeds, not 40. The pilot holds no event and shows nothing about either choice.

### 7.4 What the core would add, and what it would not

Adds: the rate 5e-5 (ten times lower; the efflux term of Q2-dos is ten times smaller; how Q1 to Q4 change with the rate
the pilot cannot show); a condition with a chromosome event; ABM-alfak (5 base seeds per condition, below the floor of 10:
tables only, no outcome rows, note 7.1 point 5); Q3 and Q4 as core rows rather than "so far". Readable cells: 12
(3 true rules × 2 rates × 2 conditions, ABM-Karst). The three pilot cells are a subset of the core and would be read
again with the same data.

Does not add: which rule is true; any loss/gain asymmetry; older populations or majors off the centre by design;
independent landscapes beyond the same 15 base seeds.

## 8. Questions for Tao at S-M1

1. Core or not (T6).
2. T5: reuse existing populations for W-uni truths, or none (section 7.2).
3. Second condition: `MD-G0p8-chr-x1p3` (proposed) or `MD-G0p8-chr-x2` (section 7.3).
4. O12 and O31: which word stands in the pilot, and whether the interval rule changes for the core (section 3).
5. Outputs the note asked for that the scorer does not write: the medians of the fitted scales (C1), the count of
   majors and their distance from the founder (note 1.1), the fitted intercept (O-9), and CPU-h in C5 (taken here from
   the run log). Add them to the core's scorer, or not.

## Changes from the first version

Number check `log/L2D_M1.14_check.md`; brief `briefs/L2D_M1.14_fix.md`. No table value, word, interval or price changed.
1. Section 1.2: fifteen table-only rows (twelve with a median, the three Q2-share rows without), not twelve.
2. Section 6.2: truth validity cited from `fit_status_pilot.tsv` (405 valid per true rule), with why `truth_counts_pilot.tsv` shows 402 in the W-uni cell.
3. Section 3: O12's frozen lower end is a type-7 interpolation 97.5% of the way from X(4) to X(5), not X(5); O31 and O28 are exact order statistics.
4. Section 3: O37's upper end stated as 0.00053 (O20's as 0.00050), not "within 0.0005 of 0".
5. Section 7.1: the factor written exactly, 195 / 45 = 4.3333 × 668.3 = 2,896 CPU-h.
6. Section 1.2: costs grow with the horizon for three of four Q4 rows; O15 does not (−0.0107 / −0.0164 / −0.0064).
7. Sources: gates CPU-h "about 27" from `log/L2D_M1.9b.md` (26.7 plus single jobs under 0.3 each) in place of 27.1; gate 8b's 0.95 from note section 6; gate 4 by the coder's closed form as Tao's decision of 2026-12-18; test counts from `log/L2D_M1.7_fix3.md`, `log/L2D_M1.7_fix3_recheck.md`, `log/L2D_M1.13d.md`, `log/L2D_M1.13d_recheck.md`; the stored-population list stays cited to note section 1.1.
8. Section 0: plain glosses added for pilot, core, founder, major, one-step neighbour, no map, T2, T6, T9, G-L2d-2b and route E-b; "one-copy neighbours" became "one-step neighbours".
