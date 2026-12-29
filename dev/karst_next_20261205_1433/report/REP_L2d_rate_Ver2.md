# L2d, stage M1: report of the core (a missegregation rate per chromosome, with `W-uni` kept beside)

Author: agent `L2D_M1.17` (claude-opus-5-5), 2026-12-20. Step M1.17 of `PLAN_L2d_AMENDMENT_1_r2.md` (section 4.6). Version 2:
corrections by agent `L2D_M1.17_fix` (claude-sonnet-5-5), 2026-12-20, after the number check `log/L2D_M1.17_check.md`. Version 1
(`report/REP_L2d_rate.md`, sha256 f1876adea26b4380efaadbde1d5eacd64c835e823b0e33b5845c355326dc1801) is kept unchanged.
The author did not write the design note, the code, the scorer, the runs or the re-computation; this report reads their outputs.
Simulations only, development base seeds only, no real data. The production package is not changed.

**Changes from Ver1** (no reading, word, count or verdict changed; no new analysis):
1. Last-digit rounding: 13 cells of the outcome tables (R52, R201, R205, R218, R236, R238, R286, R79, R261, R294, R265, R283,
   R316), R27 in section 3, 14 values of table C1 and 1 value of table C2 are now the table value rounded once to the
   printed digits. R205's lower end reads 0.516 in section 1.2 and in section 3 (Ver1: 0.517 and 0.5165).
2. Gates (7.1, 7.5): the verdicts of gate 6b and gate 8b at 5e-5 are now given from `log/l2d_m1_gate6b.txt` and
   `log/l2d_m1_gate8b_r1.txt` (both PASS), in place of "not in my read list". The two files were copied from the HPC (RED) by
   the main session on 2026-12-20 with equal sha256 (the sha256 are in `log/l2d_m1c_gates_summary.tsv`).
3. Sources added to statements that had none: fit array job id 25522448 and the release time 2026-12-19 23:53 (7.3), and
   rho = 5.3298 (section 1).
4. Glosses moved to first use: Q2-share, n_base, major, neutral / true landscape / no change, no map, gates 7, 8a, 8b.

Sources. `R<n>` = row n (data rows counted from 1) of `results_hpc/l2d/l2d_m1c_20261219/score_core/outcome_rows_core.tsv`,
columns `word` (or `row` for Q2-share: the share of the movement of the fitted steps that lands in the curvature coefficients, section 1.1),
`median`, `lo`, `hi`, `n_base` (the number of base seeds with an evaluable unit; a base seed is one of the 15 development landscapes, section 1). Other tables of that folder (OUT) are named by file and
column. Numbers marked "(this report)" were computed by me from OUT with `results_local/l2d_m1c_report/look3.R` and `look4.R`
(outputs `look3_out.txt`, `look4_out.txt`, `look4_near_bound.tsv` in the same folder). Every table was read in R after
`source("R/kn_split_guard.R"); kn_split_guard_start()`; none has a `split` column.

## 1. The outcome rows (read this first)

**Codes in this section.** Q1 to Q4 are the four questions of stage M1 (below). A **weight rule** says how the 22 autosomes'
missegregation rates relate, all with the same plain mean (the input rate): **`W-uni`** equal rates (what KARST does today);
**`W-lin(3)`** rate linear in chromosome length, the longest autosome 3 times the shortest; **`W-len`** rate proportional to
length; **`W-lin(1/3)`** and **`W-lin(1/ρ)`** the reversed forms (ρ = 5.3298, longest over shortest autosome; source: `report/REP_L2d_rate_pilot_Ver2.md`, section 0 and gate 9 in 6.1: GRCh38.p14 assembly report, weights computed twice, differences 0), used only as the
"wrong rule" fits. A **cell** is one true rule × one mean rate × one simulator × one landscape condition, the nine observation
designs pooled. Mean rates: **0.00049** (rate id `lit2`) and **5e-5** (rate id `r1`) per copy and division. Conditions:
**G** = `G-w0p8`, a smooth random fitness landscape with no chromosome event; **MD** = `MD-G0p8-chr-x1p3`, the same landscape
with a driver on one chromosome (fitness × 1.3). **ABM-Karst** and **ABM-alfak** are the study's two agent-based simulators that
make the true populations. **s_b** is the mean paired difference of one base seed (one of the 15 development landscapes
165201-165215); the **median** is over base seeds and **n_base** counts base seeds with an evaluable unit (15 = all). The
**interval** is the exact order-statistic interval of the median, [X(4), X(12)] of the 15 sorted s_b (coverage 0.9648; Tao's
core decision 4); for Q2-share it is a 10,000-resample bootstrap (decision 6). Margins: **m1** = 0.001 per day per unit of
ln w (Q1, Q2-curv, Q2-dos), **m2** = 0.10 on the log of a fitted scale (Q2-scale), **m3** = 0.01 nat per cell of the log score
(Q3, Q4). Words of the frozen rule (note 7.1): **UP** = median above +m and lower end above 0; **DOWN** = median below −m and
upper end below 0; **NONE** ("no material difference") = interval inside [−m, +m]; **UNCLEAR** ("too little to tell") = none
of these. The `fail` row (a fit failing under one rule where the other succeeds in more than 5% of data sets) fired nowhere;
the count floor (10 base seeds) cut no ABM-Karst cell. The 12 ABM-Karst cells carry the 140 words; the 12 ABM-alfak cells have
5 base seeds each and are tables only, with no word (note 7.1 point 5).

### 1.1 In plain words, question by question (ABM-Karst, 12 cells)

- **Q1, do the fitted steps move with the assumed weight?** (A1 = minus the slope of the change in the symmetric step, the
  mean of the gain and the loss neighbour's step, on the centred ln w; the rate note predicts A1 > 0.) **Q1-move: UP in 12 of
  12 cells**: the steps move with the weight, in the derived direction. **Q1-depth (A1 at 640 cells minus at 65 cells): UP in
  12 of 12**: more movement with deeper draws. Medians 0.0019 to 0.0124; at 0.00049 about 2 to 5 times those at 5e-5.
- **Q2, where does the error land?** **Q2-curv** (the same slope on the curvature coefficients, Aq): **UP in 11, UNCLEAR in 1**
  (`W-uni` · 5e-5 · G, median 0.00095, just below m1). **Q2-dos** (dosage coefficients, net of the efflux term 2β(w_A − w_B)
  that follows from the rate and the weights alone): **UNCLEAR in 12 of 12**. **Q2-share** (median Aq over median A1, against
  0.5): **"mostly in curvature" in 9, "too little to tell" in 3** (all three at 5e-5). **Q2-scale**, 48 rows: curvature scale
  UP 12, NONE 5, UNCLEAR 7; residual scale NONE 9, UNCLEAR 15; no DOWN.
- **Q3, does the true rule give better forecasts than `W-uni`?** (non-uniform truths, 8 cells; LS = log score per cell.)
  **Q3-gain, LS(true, true) − LS(uni, uni): UNCLEAR in 7, NONE in 1** (`W-lin(3)` · 0.00049 · MD); UP or DOWN in none.
  **Q3-cancel, LS(uni, uni) − LS(uni, true): NONE in 4** (all four at 0.00049), **UNCLEAR in 4** (all four at 5e-5).
- **Q4, what does a wrong rule cost against `W-uni`?** 16 rows. **Q4-cost, LS(wrong, wrong) − LS(uni, uni): DOWN in 12**
  ("the wrong rule costs"), **UNCLEAR in 4**; UP or NONE in none. At 0.00049: DOWN 8 of 8. At 5e-5: DOWN 4 of 8.

**Three cautions** (amendment section 2; note section 0).
1. No weight rule was expected to win. Every outcome row is as legitimate as any other; none is a failure of the stage.
2. The simulations hold no general asymmetry between loss and gain. They can show what a rule costs, not that a direction helps.
3. Which weight rule is true is a question of biology. A row describes the simulator, not cells. **No row decides which rule
   is true.**

### 1.2 Q1 and Q2 rows (median [lo, hi]; n_base = 15 in every row)

| True rule · rate · condition | Pair read | Q1-move | Q1-depth | Q2-curv | Q2-dos | Q2-share |
|---|---|---|---|---|---|---|
| W-uni · 0.00049 · G | W-len vs W-uni | UP 0.0101 [0.0080, 0.0117] R1 | UP 0.0225 [0.0168, 0.0254] R2 | UP 0.0103 [0.0087, 0.0125] R3 | UNCLEAR 0.00013 [−0.00111, 0.00137] R4 | curvature 1.027 [0.996, 1.089] R5 |
| W-lin(3) · 0.00049 · G | W-lin(3) vs W-uni | UP 0.00465 [0.00327, 0.00617] R17 | UP 0.00812 [0.00539, 0.0144] R18 | UP 0.00481 [0.00297, 0.00607] R19 | UNCLEAR −0.00072 [−0.00302, 0.00050] R20 | curvature 1.036 [0.896, 1.088] R21 |
| W-len · 0.00049 · G | W-len vs W-uni | UP 0.00576 [0.00371, 0.00759] R34 | UP 0.0112 [0.0086, 0.0159] R35 | UP 0.00584 [0.00375, 0.00791] R36 | UNCLEAR −0.00139 [−0.00339, 0.00167] R37 | curvature 1.014 [0.970, 1.044] R38 |
| W-uni · 5e-5 · G | W-len vs W-uni | UP 0.00197 [0.00135, 0.00250] R51 | UP 0.00211 [0.00153, 0.00427] R52 | UNCLEAR 0.00095 [0.00077, 0.00203] R53 | UNCLEAR −0.00062 [−0.00222, 0.00131] R54 | too little 0.480 [0.432, 0.957] R55 |
| W-lin(3) · 5e-5 · G | W-lin(3) vs W-uni | UP 0.00215 [0.00144, 0.00278] R67 | UP 0.00253 [0.00165, 0.00360] R68 | UP 0.00123 [0.00077, 0.00180] R69 | UNCLEAR −0.00072 [−0.00196, −0.00011] R70 | too little 0.572 [0.448, 0.777] R71 |
| W-len · 5e-5 · G | W-len vs W-uni | UP 0.00191 [0.00178, 0.00337] R84 | UP 0.00307 [0.00233, 0.00499] R85 | UP 0.00151 [0.00109, 0.00247] R86 | UNCLEAR −0.00061 [−0.00206, 0.00028] R87 | curvature 0.791 [0.593, 0.823] R88 |
| W-uni · 5e-5 · MD | W-len vs W-uni | UP 0.00299 [0.00220, 0.00511] R201 | UP 0.00535 [0.00269, 0.00881] R202 | UP 0.00214 [0.00138, 0.00436] R203 | UNCLEAR 0.00018 [−0.00186, 0.00138] R204 | curvature 0.716 [0.516, 0.859] R205 |
| W-lin(3) · 5e-5 · MD | W-lin(3) vs W-uni | UP 0.00287 [0.00182, 0.00428] R217 | UP 0.00364 [0.00108, 0.00735] R218 | UP 0.00225 [0.00075, 0.00307] R219 | UNCLEAR −0.00030 [−0.00215, 0.00158] R220 | too little 0.783 [0.319, 0.987] R221 |
| W-len · 5e-5 · MD | W-len vs W-uni | UP 0.00285 [0.00197, 0.00494] R234 | UP 0.00462 [0.00201, 0.00824] R235 | UP 0.00208 [0.00145, 0.00339] R236 | UNCLEAR −0.00074 [−0.00115, 0.00084] R237 | curvature 0.729 [0.570, 0.773] R238 |
| W-uni · 0.00049 · MD | W-len vs W-uni | UP 0.0124 [0.0101, 0.0148] R251 | UP 0.0270 [0.0207, 0.0321] R252 | UP 0.0130 [0.0103, 0.0157] R253 | UNCLEAR −0.00099 [−0.00303, 0.00078] R254 | curvature 1.048 [1.000, 1.090] R255 |
| W-lin(3) · 0.00049 · MD | W-lin(3) vs W-uni | UP 0.00720 [0.00278, 0.00982] R267 | UP 0.0163 [0.0040, 0.0227] R268 | UP 0.00748 [0.00303, 0.00972] R269 | UNCLEAR −0.00038 [−0.00285, 0.00052] R270 | curvature 1.039 [0.966, 1.092] R271 |
| W-len · 0.00049 · MD | W-len vs W-uni | UP 0.00576 [0.00502, 0.00768] R284 | UP 0.0104 [0.0052, 0.0188] R285 | UP 0.00578 [0.00472, 0.00750] R286 | UNCLEAR −0.00151 [−0.00313, 0.00072] R287 | curvature 1.004 [0.939, 1.081] R288 |

"curvature" = "mostly in curvature"; "too little" = "too little to tell" (Q2-share's words, note 7.3).

### 1.3 Q2-scale rows (ln of a fitted scale under one fit minus under the other; m2 = 0.10)

On the `W-uni` truth the two non-uniform fits are compared with the `W-uni` fit; on a non-uniform truth the `W-uni` fit and the
reversed-rule fit are compared with the true-rule fit (note 7.3).

| True rule · rate · condition | Curvature, fit 1 | Residual, fit 1 | Curvature, fit 2 | Residual, fit 2 |
|---|---|---|---|---|
| W-uni · 0.00049 · G (1 = W-len, 2 = W-lin(3), vs W-uni) | UP 0.486 [0.369, 0.630] R11 | UNCLEAR −0.076 [−0.129, −0.007] R12 | UP 0.232 [0.109, 0.351] R13 | NONE −0.024 [−0.073, 0.022] R14 |
| W-lin(3) · 0.00049 · G (1 = W-uni, 2 = W-lin(1/3), vs W-lin(3)) | UNCLEAR 0.092 [0.003, 0.203] R27 | UNCLEAR 0.026 [−0.034, 0.104] R28 | UP 0.451 [0.312, 0.596] R29 | UNCLEAR 0.004 [−0.068, 0.127] R30 |
| W-len · 0.00049 · G (1 = W-uni, 2 = W-lin(1/ρ), vs W-len) | UP 0.193 [0.141, 0.475] R44 | NONE −0.0006 [−0.053, 0.059] R45 | UP 0.762 [0.440, 0.892] R46 | UNCLEAR −0.09996 [−0.200, 0.005] R47 |
| W-uni · 5e-5 · G | NONE 0.057 [0.001, 0.096] R61 | UNCLEAR −0.006 [−0.102, 0.068] R62 | NONE 0.030 [−0.005, 0.055] R63 | NONE −0.056 [−0.095, 0.011] R64 |
| W-lin(3) · 5e-5 · G | NONE 0.007 [−0.031, 0.086] R77 | NONE −0.001 [−0.080, 0.076] R78 | UP 0.177 [0.062, 0.287] R79 | UNCLEAR 0.017 [−0.124, 0.136] R80 |
| W-len · 5e-5 · G | UNCLEAR 0.092 [0.013, 0.233] R94 | UNCLEAR −0.052 [−0.123, 0.084] R95 | UP 0.340 [0.228, 0.611] R96 | UNCLEAR 0.013 [−0.060, 0.146] R97 |
| W-uni · 5e-5 · MD | UNCLEAR 0.091 [0.003, 0.273] R211 | UNCLEAR 0.072 [−0.044, 0.163] R212 | UNCLEAR 0.066 [−0.052, 0.185] R213 | NONE −0.013 [−0.040, 0.028] R214 |
| W-lin(3) · 5e-5 · MD | NONE −0.019 [−0.078, 0.042] R227 | NONE −0.020 [−0.094, 0.022] R228 | UNCLEAR 0.022 [−0.066, 0.230] R229 | UNCLEAR −0.018 [−0.152, 0.142] R230 |
| W-len · 5e-5 · MD | NONE 0.042 [−0.012, 0.092] R244 | UNCLEAR −0.020 [−0.1005, 0.054] R245 | UP 0.311 [0.182, 0.403] R246 | UNCLEAR −0.103 [−0.136, 0.199] R247 |
| W-uni · 0.00049 · MD | UP 0.519 [0.372, 0.646] R261 | NONE −0.024 [−0.098, 0.032] R262 | UP 0.295 [0.207, 0.332] R263 | UNCLEAR −0.034 [−0.104, 0.002] R264 |
| W-lin(3) · 0.00049 · MD | UNCLEAR 0.054 [0.017, 0.132] R277 | NONE 0.005 [−0.076, 0.036] R278 | UP 0.444 [0.243, 0.510] R279 | UNCLEAR −0.059 [−0.153, 0.095] R280 |
| W-len · 0.00049 · MD | UNCLEAR 0.214 [−0.034, 0.383] R294 | NONE 0.015 [−0.035, 0.071] R295 | UP 0.903 [0.583, 0.996] R296 | UNCLEAR −0.056 [−0.110, 0.010] R297 |

In words: a non-uniform fit on the uniform truth inflates the curvature scale at 0.00049 (4 UP) and not at 5e-5 (2 NONE,
2 UNCLEAR). The reversed rule inflates it against the true rule in 7 of 8 cells (UNCLEAR at `W-lin(3)` · 5e-5 · MD). The `W-uni`
fit against the true-rule fit: UP once (`W-len` · 0.00049 · G), NONE 3, UNCLEAR 4. The residual scale is never UP or DOWN.

### 1.4 Q3 and Q4 rows (nat per cell; m3 = 0.01)

| True rule · rate · condition | Q3-gain LS(true,true) − LS(uni,uni) | Q3-cancel LS(uni,uni) − LS(uni,true) | Q4-cost LS(wrong,wrong) − LS(uni,uni) |
|---|---|---|---|
| W-uni · 0.00049 · G | not read (same fit) | not read | W-lin(3): DOWN −0.0125 [−0.0192, −0.0009] R15; W-len: DOWN −0.0382 [−0.0748, −0.0036] R16 |
| W-lin(3) · 0.00049 · G | UNCLEAR 0.0030 [−0.0049, 0.0104] R31 | NONE −0.0001 [−0.0047, 0.0036] R32 | W-lin(1/3): DOWN −0.0293 [−0.0370, −0.0142] R33 |
| W-len · 0.00049 · G | UNCLEAR 0.0102 [−0.0028, 0.0195] R48 | NONE 0.0013 [−0.0058, 0.0077] R49 | W-lin(1/ρ): DOWN −0.1195 [−0.1562, −0.0637] R50 |
| W-uni · 5e-5 · G | not read | not read | W-lin(3): UNCLEAR −0.0011 [−0.0172, 0.0665] R65; W-len: UNCLEAR −0.0098 [−0.0398, 0.0732] R66 |
| W-lin(3) · 5e-5 · G | UNCLEAR 0.0027 [−0.0088, 0.0275] R81 | UNCLEAR 0.0054 [−0.0053, 0.0163] R82 | DOWN −0.0471 [−0.0676, −0.0012] R83 |
| W-len · 5e-5 · G | UNCLEAR 0.0017 [−0.0097, 0.0354] R98 | UNCLEAR 0.0024 [−0.0108, 0.0269] R99 | DOWN −0.0485 [−0.0945, −0.0144] R100 |
| W-uni · 5e-5 · MD | not read | not read | W-lin(3): UNCLEAR −0.0178 [−0.0885, 0.0019] R215; W-len: DOWN −0.0264 [−0.0917, −0.0039] R216 |
| W-lin(3) · 5e-5 · MD | UNCLEAR 0.0015 [−0.0378, 0.0150] R231 | UNCLEAR 0.0128 [−0.0002, 0.0349] R232 | UNCLEAR −0.0133 [−0.0406, 0.0078] R233 |
| W-len · 5e-5 · MD | UNCLEAR 0.0319 [−0.0100, 0.0781] R248 | UNCLEAR −0.0004 [−0.0155, 0.0220] R249 | DOWN −0.0653 [−0.1528, −0.0314] R250 |
| W-uni · 0.00049 · MD | not read | not read | W-lin(3): DOWN −0.0122 [−0.0185, −0.0047] R265; W-len: DOWN −0.0336 [−0.0570, −0.0119] R266 |
| W-lin(3) · 0.00049 · MD | NONE 0.0003 [−0.0040, 0.0019] R281 | NONE 0.0019 [−0.0012, 0.0053] R282 | DOWN −0.0233 [−0.0504, −0.0117] R283 |
| W-len · 0.00049 · MD | UNCLEAR 0.0038 [−0.0032, 0.0206] R298 | NONE −0.0014 [−0.0032, 0.0030] R299 | DOWN −0.0487 [−0.1216, −0.0286] R300 |

Q3 is not read on the `W-uni` truth: there the true-rule fit and the `W-uni` fit are one fit (note 7.1, "not by construction" 1).

**Size against the references** (the references are forecasts made with the simulator's true fitness landscape ("true landscape"),
with a flat landscape in which all karyotypes have equal fitness ("neutral"), and by carrying the last training time point forward
unchanged ("no change"); shown beside, deciding nothing; this report, `look4_out.txt`: median over base seeds of the
paired difference over the median over base seeds of LS(true landscape) − LS(neutral) on the same units, `forecast_units_core.tsv`).
The reference gap is 0.29 to 0.42 nat per cell at 0.00049 and 0.93 to 1.62 at 5e-5. Q3-gain medians are 0.1% to 2.9% of it.
Q4-cost medians are −0.1% to −34% of it (largest: `W-lin(1/ρ)` on `W-len` · 0.00049 · G, −34%; then −14%, `W-len` · 0.00049 · MD).

**By horizon** (this report, mean of the unit differences of `q34_unit_differences_core.tsv` at 11 / 26 / 70 days). Every Q4
row with a reversed rule grows in cost with the horizon (for example `W-lin(1/ρ)` on `W-len` · 0.00049 · G: −0.037 / −0.089 /
−0.189). On the `W-uni` truth at 5e-5 · G the 70-day mean is positive (W-lin(3) +0.039, W-len +0.023), which is why those two
rows have wide upper ends. Q3-gain means rise with the horizon at 5e-5 (`W-len` · 5e-5 · MD: 0.002 / 0.020 / 0.120) except
`W-lin(3)` · 5e-5 · MD (−0.001 / −0.017 / −0.016).

## 2. The comparison Tao asked for (amendment 4.1; note section 8): true rule, `W-uni` and a wrong rule side by side

Tao asked (2026-12-17) for a rate that differs by chromosome and for a `W-uni` result kept beside it. `W-uni` is in every table
twice: as a truth (populations made with 22 equal rates through the same per-chromosome path) and as a fit rule on every truth.
Every fit is given the population's own mean rate, so only the rule differs between the three fits of a data set.

### Table C1, ABM-Karst, per cell and fit (`table_c1_core.tsv`)

Columns: fits attempted / ok / without a map (a fit that ended but exported no fitness table for the engine, because no karyotype
was frequent enough, so it has no forecast) / ended in error; RMS of fitted minus true step (all, symmetric part,
antisymmetric part; median over fits, per day; `median_rms_*`); fitted scales, median over fits (`median_scale_*`);
fitted intercept, median (`median_intercept`); mean LS with the fit's own engine and its units (`ls_own_engine`,
`n_forecast_units`). "true" marks the fit under the true rule; on the `W-uni` truth it is also the uniform fit.

| Cell | Fit | Fits | RMS all / sym / anti | Scales dosage / curvature / residual | Intercept | LS own (units) |
|---|---|---|---|---|---|---|
| W-uni · 0.00049 · G | W-uni (true) | 135 / 134 / 8 / 1 | 0.0382 / 0.0222 / 0.0296 | 0.0347 / 0.00624 / 0.00618 | 0.0118 | −11.030 (363) |
| | W-lin(3) (wrong) | 135 / 134 / 8 / 1 | 0.0378 / 0.0211 / 0.0295 | 0.0345 / 0.00731 / 0.00597 | 0.0132 | −11.042 (363) |
| | W-len (wrong) | 135 / 134 / 8 / 1 | 0.0389 / 0.0240 / 0.0298 | 0.0367 / 0.00832 / 0.00586 | 0.0140 | −11.073 (363) |
| W-lin(3) · 0.00049 · G | W-lin(3) (true) | 135 / 135 / 13 / 0 | 0.0405 / 0.0246 / 0.0296 | 0.0321 / 0.00663 / 0.00629 | 0.0100 | −11.359 (357) |
| | W-uni | 135 / 135 / 13 / 0 | 0.0410 / 0.0262 / 0.0297 | 0.0319 / 0.00692 / 0.00653 | 0.0091 | −11.363 (357) |
| | W-lin(1/3) (wrong) | 135 / 135 / 13 / 0 | 0.0427 / 0.0276 / 0.0301 | 0.0330 / 0.00885 / 0.00645 | 0.0112 | −11.394 (357) |
| W-len · 0.00049 · G | W-len (true) | 135 / 135 / 8 / 0 | 0.0379 / 0.0231 / 0.0281 | 0.0344 / 0.00643 / 0.00615 | 0.0102 | −11.051 (378) |
| | W-uni | 135 / 135 / 8 / 0 | 0.0407 / 0.0256 / 0.0284 | 0.0328 / 0.00739 / 0.00619 | 0.0103 | −11.058 (378) |
| | W-lin(1/ρ) (wrong) | 135 / 135 / 8 / 0 | 0.0458 / 0.0313 / 0.0290 | 0.0340 / 0.01114 / 0.00569 | 0.0126 | −11.163 (378) |
| W-uni · 5e-5 · G | W-uni (true) | 135 / 135 / 0 / 0 | 0.0476 / 0.0307 / 0.0343 | 0.0280 / 0.00730 / 0.01027 | 0.0225 | −4.370 (405) |
| | W-lin(3) (wrong) | 135 / 135 / 0 / 0 | 0.0464 / 0.0302 / 0.0343 | 0.0304 / 0.00736 / 0.00983 | 0.0225 | −4.354 (405) |
| | W-len (wrong) | 135 / 135 / 0 / 0 | 0.0471 / 0.0299 / 0.0344 | 0.0303 / 0.00767 / 0.01005 | 0.0232 | −4.363 (405) |
| W-lin(3) · 5e-5 · G | W-lin(3) (true) | 135 / 135 / 0 / 0 | 0.0428 / 0.0270 / 0.0330 | 0.0282 / 0.00722 / 0.01054 | 0.0227 | −4.241 (405) |
| | W-uni | 135 / 135 / 0 / 0 | 0.0434 / 0.0260 / 0.0337 | 0.0267 / 0.00727 / 0.01025 | 0.0223 | −4.249 (405) |
| | W-lin(1/3) (wrong) | 135 / 135 / 0 / 0 | 0.0455 / 0.0276 / 0.0341 | 0.0266 / 0.00776 / 0.01161 | 0.0238 | −4.297 (405) |
| W-len · 5e-5 · G | W-len (true) | 135 / 135 / 0 / 0 | 0.0465 / 0.0268 / 0.0341 | 0.0264 / 0.00741 / 0.01183 | 0.0224 | −4.155 (405) |
| | W-uni | 135 / 135 / 0 / 0 | 0.0482 / 0.0278 / 0.0359 | 0.0269 / 0.00798 / 0.01154 | 0.0221 | −4.172 (405) |
| | W-lin(1/ρ) (wrong) | 135 / 135 / 0 / 0 | 0.0492 / 0.0297 / 0.0371 | 0.0254 / 0.00925 / 0.01190 | 0.0233 | −4.250 (405) |
| W-uni · 5e-5 · MD | W-uni (true) | 135 / 135 / 0 / 0 | 0.0543 / 0.0318 / 0.0402 | 0.0388 / 0.00790 / 0.00980 | 0.0263 | −5.035 (405) |
| | W-lin(3) (wrong) | 135 / 135 / 0 / 0 | 0.0527 / 0.0301 / 0.0415 | 0.0378 / 0.00831 / 0.00990 | 0.0260 | −5.068 (405) |
| | W-len (wrong) | 135 / 135 / 0 / 0 | 0.0534 / 0.0298 / 0.0412 | 0.0395 / 0.00850 / 0.01061 | 0.0276 | −5.078 (405) |
| W-lin(3) · 5e-5 · MD | W-lin(3) (true) | 135 / 135 / 0 / 0 | 0.0546 / 0.0310 / 0.0427 | 0.0350 / 0.00824 / 0.01101 | 0.0287 | −5.433 (405) |
| | W-uni | 135 / 135 / 0 / 0 | 0.0561 / 0.0311 / 0.0427 | 0.0351 / 0.00804 / 0.01104 | 0.0283 | −5.422 (405) |
| | W-lin(1/3) (wrong) | 135 / 135 / 0 / 0 | 0.0550 / 0.0320 / 0.0434 | 0.0351 / 0.00854 / 0.01197 | 0.0291 | −5.441 (405) |
| W-len · 5e-5 · MD | W-len (true) | 135 / 135 / 0 / 0 | 0.0548 / 0.0320 / 0.0435 | 0.0373 / 0.00830 / 0.01087 | 0.0277 | −4.906 (405) |
| | W-uni | 135 / 135 / 0 / 0 | 0.0567 / 0.0333 / 0.0426 | 0.0369 / 0.00844 / 0.01112 | 0.0267 | −4.953 (405) |
| | W-lin(1/ρ) (wrong) | 135 / 135 / 0 / 0 | 0.0568 / 0.0357 / 0.0436 | 0.0368 / 0.00934 / 0.01149 | 0.0291 | −5.052 (405) |
| W-uni · 0.00049 · MD | W-uni (true) | 135 / 132 / 9 / 3 | 0.0507 / 0.0291 / 0.0387 | 0.0361 / 0.00701 / 0.00626 | 0.0155 | −11.306 (345) |
| | W-lin(3) (wrong) | 135 / 132 / 9 / 3 | 0.0507 / 0.0291 / 0.0391 | 0.0385 / 0.00848 / 0.00626 | 0.0170 | −11.318 (345) |
| | W-len (wrong) | 135 / 132 / 9 / 3 | 0.0516 / 0.0311 / 0.0391 | 0.0392 / 0.01009 / 0.00622 | 0.0201 | −11.349 (345) |
| W-lin(3) · 0.00049 · MD | W-lin(3) (true) | 135 / 132 / 8 / 3 | 0.0493 / 0.0293 / 0.0378 | 0.0362 / 0.00730 / 0.00594 | 0.0141 | −11.633 (339) |
| | W-uni | 135 / 132 / 8 / 3 | 0.0497 / 0.0293 / 0.0374 | 0.0381 / 0.00728 / 0.00610 | 0.0147 | −11.637 (339) |
| | W-lin(1/3) (wrong) | 135 / 132 / 8 / 3 | 0.0511 / 0.0312 / 0.0379 | 0.0387 / 0.00853 / 0.00608 | 0.0149 | −11.673 (339) |
| W-len · 0.00049 · MD | W-len (true) | 135 / 134 / 10 / 1 | 0.0505 / 0.0280 / 0.0382 | 0.0366 / 0.00679 / 0.00628 | 0.0151 | −11.411 (345) |
| | W-uni | 135 / 134 / 10 / 1 | 0.0517 / 0.0297 / 0.0385 | 0.0380 / 0.00800 / 0.00637 | 0.0138 | −11.425 (345) |
| | W-lin(1/ρ) (wrong) | 135 / 134 / 10 / 1 | 0.0543 / 0.0346 / 0.0388 | 0.0409 / 0.01283 / 0.00603 | 0.0181 | −11.508 (345) |

Shown beside, no row: on the 8 non-uniform truths the symmetric RMS of the true-rule fit is below that of the `W-uni` fit in 7
and above it in 1 (`W-lin(3)` · 5e-5 · G, 0.0270 against 0.0260); the reversed-rule fit has the largest symmetric RMS in all 8.
The paired differences with interval and word are the rows of section 1. `share_error_where_other_ok` is 0 in all 72 rows of C1
(a data set whose fit fails, fails under all three rules). C1 has one share column; the note's text speaks of two shares
(`log/L2D_M1.16x.md` section 4); the column is the error share where another rule's fit of the data set is ok.

### Table C1, ABM-alfak (5 base seeds per cell: tables only, no word; `table_c1_core.tsv`, `outcome_rows_core.tsv` medians)

The RMS columns of ABM-alfak cells use the ABM-alfak form of the true net rate, open point O-6 of the note (core decisions
item 10: to be read before ABM-alfak level tables are reported). My read list does not show O-6 closed, so they are **not
reported here**. Fits: 405 of 405 ok in each ABM-alfak rate × condition except `lit2` · MD (402 ok, one data set failed under
all three rules). LS own engine of the three fits (true / uniform / wrong) and three medians of s_b over 5 base seeds:

| Cell | LS own: true / W-uni / wrong (or W-uni / W-lin(3) / W-len) | Q1-move median (read pair) | Q3-gain median | Q4-cost median |
|---|---|---|---|---|
| W-uni · 5e-5 · G | −5.346 / −5.353 / −5.386 | 0.0023 R101 | — | −0.0106 (W-lin(3)) R115; −0.0430 (W-len) R116 |
| W-lin(3) · 5e-5 · G | −4.181 / −4.179 / −4.236 | 0.0021 R117 | −0.0046 R131 | −0.0153 R133 |
| W-len · 5e-5 · G | −4.393 / −4.433 / −4.546 | 0.0019 R134 | −0.0072 R148 | −0.0213 R150 |
| W-uni · 0.00049 · G | −11.478 / −11.492 / −11.523 | 0.0090 R151 | — | −0.0147 R165; −0.0300 R166 |
| W-lin(3) · 0.00049 · G | −10.897 / −10.899 / −10.935 | 0.0041 R167 | 0.0084 R181 | −0.0329 R183 |
| W-len · 0.00049 · G | −10.839 / −10.847 / −10.959 | 0.0083 R184 | 0.0099 R198 | −0.0841 R200 |
| W-uni · 5e-5 · MD | −5.846 / −5.842 / −5.861 | 0.0034 R301 | — | −0.0028 R315; −0.0105 R316 |
| W-lin(3) · 5e-5 · MD | −5.318 / −5.332 / −5.366 | 0.0034 R317 | 0.0205 R331 | −0.0152 R333 |
| W-len · 5e-5 · MD | −5.521 / −5.546 / −5.570 | 0.0027 R334 | 0.0180 R348 | −0.0477 R350 |
| W-uni · 0.00049 · MD | −11.741 / −11.755 / −11.759 | 0.0098 R351 | — | −0.0030 R365; −0.0090 R366 |
| W-lin(3) · 0.00049 · MD | −10.748 / −10.739 / −10.793 | 0.0063 R367 | −0.0006 R381 | −0.0216 R383 |
| W-len · 0.00049 · MD | −11.505 / −11.520 / −11.559 | 0.0063 R384 | 0.0257 R398 | −0.0260 R400 |

For the W-uni rows the LS triple is W-uni / W-lin(3) / W-len. Nothing in this table is a finding: 5 base seeds per cell.

### Table C2, by design (ABM-Karst; this report, `look4_out.txt`, median over data sets of A1 of the read pair, `pair_tables_by_data_set_core.tsv`)

Design T2-iA-dB: interval i1/i2/i3 = 11/26/70 days, depth d1/d2/d3 = 65/220/640 cells.

| Cell | i1-d1 | i1-d2 | i1-d3 | i2-d1 | i2-d2 | i2-d3 | i3-d1 | i3-d2 | i3-d3 |
|---|---|---|---|---|---|---|---|---|---|
| W-uni · 0.00049 · G | 0.0014 | 0.0024 | 0.0339 | 0.0015 | 0.0020 | 0.0272 | 0.0010 | 0.0019 | 0.0188 |
| W-lin(3) · 0.00049 · G | 0.0011 | 0.0021 | 0.0099 | 0.0011 | 0.0019 | 0.0059 | 0.0010 | 0.0012 | 0.0089 |
| W-len · 0.00049 · G | 0.0010 | 0.0025 | 0.0136 | 0.0010 | 0.0020 | 0.0158 | 0.0008 | 0.0013 | 0.0078 |
| W-uni · 5e-5 · G | 0.0005 | 0.0011 | 0.0023 | 0.0007 | 0.0012 | 0.0024 | 0.0006 | 0.0009 | 0.0041 |
| W-lin(3) · 5e-5 · G | 0.0008 | 0.0012 | 0.0029 | 0.0009 | 0.0016 | 0.0029 | 0.0007 | 0.0010 | 0.0023 |
| W-len · 5e-5 · G | 0.0006 | 0.0013 | 0.0026 | 0.0009 | 0.0016 | 0.0030 | 0.0006 | 0.0012 | 0.0028 |
| W-uni · 5e-5 · MD | 0.0006 | 0.0016 | 0.0035 | 0.0012 | 0.0014 | 0.0073 | 0.0007 | 0.0035 | 0.0072 |
| W-lin(3) · 5e-5 · MD | 0.0008 | 0.0016 | 0.0033 | 0.0010 | 0.0018 | 0.0034 | 0.0007 | 0.0019 | 0.0065 |
| W-len · 5e-5 · MD | 0.0009 | 0.0017 | 0.0024 | 0.0014 | 0.0016 | 0.0046 | 0.0006 | 0.0015 | 0.0063 |
| W-uni · 0.00049 · MD | 0.0013 | 0.0063 | 0.0451 | 0.0014 | 0.0077 | 0.0257 | 0.0004 | 0.0011 | 0.0146 |
| W-lin(3) · 0.00049 · MD | 0.0012 | 0.0032 | 0.0200 | 0.0010 | 0.0025 | 0.0192 | 0.0007 | 0.0014 | 0.0124 |
| W-len · 0.00049 · MD | 0.0011 | 0.0024 | 0.0094 | 0.0011 | 0.0024 | 0.0197 | 0.0008 | 0.0019 | 0.0104 |

The movement is largest at 640 cells in every cell; at 65 cells A1 lies near m1 = 0.001. Fits without a map
(`fit_status_core.tsv`, `no_map`) occur only at 65 and 220 cells: ABM-Karst 36 / 60 / 69 at i1-d1 / i2-d1 / i3-d1 and 3 at
i3-d2; ABM-alfak 18 / 15 / 27 and 3 (this report, `look3_out.txt`). Counts by design: `table_c2_core.tsv`.

### Table C3, fit rule × engine rule on the non-uniform truths (ABM-Karst; `table_c3_core.tsv`, `ls_mean`, nat per cell)

| Cell (units) | LS(true, true) | LS(true, uni) | LS(uni, true) | LS(uni, uni) | LS(wrong, wrong) |
|---|---|---|---|---|---|
| W-lin(3) · 0.00049 · G (357) | −11.359 | −11.362 | −11.363 | −11.363 | −11.394 |
| W-len · 0.00049 · G (378) | −11.051 | −11.054 | −11.059 | −11.058 | −11.163 |
| W-lin(3) · 5e-5 · G (405) | −4.241 | −4.236 | −4.253 | −4.249 | −4.297 |
| W-len · 5e-5 · G (405) | −4.155 | −4.148 | −4.180 | −4.172 | −4.250 |
| W-lin(3) · 5e-5 · MD (405) | −5.433 | −5.422 | −5.432 | −5.422 | −5.441 |
| W-len · 5e-5 · MD (405) | −4.906 | −4.907 | −4.955 | −4.953 | −5.052 |
| W-lin(3) · 0.00049 · MD (339) | −11.633 | −11.633 | −11.640 | −11.637 | −11.673 |
| W-len · 0.00049 · MD (345) | −11.411 | −11.423 | −11.425 | −11.425 | −11.508 |

For a given fit, the engine's rule changes the mean LS by at most 0.012 nat per cell (this report, from the table); the fit's
rule changes it more where the fit is the reversed rule. These are means over units; the rows of section 1 are medians over base
seeds of per-base-seed means.

### Table C4, references at the true rule (ABM-Karst; `table_c4_core.tsv`, `ls_mean`; 405 units each)

| Cell | True landscape | Neutral | No change | KARST fits, own engine (C1) |
|---|---|---|---|---|
| W-uni · 0.00049 · G | −10.012 | −10.387 | −11.660 | −11.030 to −11.073 |
| W-lin(3) · 0.00049 · G | −10.381 | −10.728 | −11.922 | −11.359 to −11.394 |
| W-len · 0.00049 · G | −9.950 | −10.317 | −11.598 | −11.051 to −11.163 |
| W-uni · 5e-5 · G | −3.143 | −4.227 | −5.092 | −4.354 to −4.370 |
| W-lin(3) · 5e-5 · G | −3.254 | −4.156 | −4.962 | −4.241 to −4.297 |
| W-len · 5e-5 · G | −3.090 | −4.167 | −4.963 | −4.155 to −4.250 |
| W-uni · 5e-5 · MD | −3.694 | −4.927 | −5.822 | −5.035 to −5.078 |
| W-lin(3) · 5e-5 · MD | −3.834 | −5.306 | −6.242 | −5.422 to −5.441 |
| W-len · 5e-5 · MD | −3.339 | −4.794 | −5.678 | −4.906 to −5.052 |
| W-uni · 0.00049 · MD | −10.399 | −10.757 | −11.947 | −11.306 to −11.349 |
| W-lin(3) · 0.00049 · MD | −10.550 | −10.932 | −12.031 | −11.633 to −11.673 |
| W-len · 0.00049 · MD | −10.418 | −10.805 | −11.930 | −11.411 to −11.508 |

Columns: "True landscape", "Neutral" and "No change" are the three references of section 1.4; "KARST fits" is the range of the three fits' own-engine LS in C1.
The KARST means are over the evaluable units of each fit (339 to 405), the references over all 405 units. In all 12 cells the
KARST fits lie between "no change" and the neutral reference or near the neutral one; the true landscape is above all.

### Table C5: gates, counts and CPU-h: section 7.

## 3. Words near a bound (both readings)

With the exact interval no word depends on a random draw except the 12 Q2-share words. A word is "near a bound" here when the
median or an interval end that decides it lies within 10% of the margin from the bound (m1: 0.0001; m2: 0.01; m3: 0.001; for
Q2-share 0.05 of the reference 0.5). 19 rows meet this (this report, `look4_near_bound.tsv`, column `rel` < 0.10; the full list
sorted by distance is there). For each: the word as given, and the word it would have if the deciding value lay on the other
side of its bound.

| Row | Cell · statistic | Word given | Deciding value vs bound | Other reading |
|---|---|---|---|---|
| R245 | W-len · 5e-5 · MD, Q2-scale residual, W-uni vs W-len | UNCLEAR | lo −0.1005 vs −0.10 | NONE |
| R232 | W-lin(3) · 5e-5 · MD, Q3-cancel | UNCLEAR | lo −0.0002 vs 0 (median 0.0128 > m3) | UP ("errors cancel in part") |
| R262 | W-uni · 0.00049 · MD, Q2-scale residual, W-len vs W-uni | NONE | lo −0.0979 vs −0.10 | UNCLEAR |
| R62 | W-uni · 5e-5 · G, Q2-scale residual, W-len vs W-uni | UNCLEAR | lo −0.1024 vs −0.10 | NONE |
| R205 | W-uni · 5e-5 · MD, Q2-share | mostly in curvature | lo 0.516 vs 0.5 (bootstrap) | too little to tell |
| R28 | W-lin(3) · 0.00049 · G, Q2-scale residual, W-uni vs W-lin(3) | UNCLEAR | hi 0.1039 vs 0.10 | NONE |
| R31 | W-lin(3) · 0.00049 · G, Q3-gain | UNCLEAR | hi 0.0104 vs 0.01 | NONE |
| R61 | W-uni · 5e-5 · G, Q2-scale curvature, W-len vs W-uni | NONE | hi 0.0960 vs 0.10 | UNCLEAR |
| R264 | W-uni · 0.00049 · MD, Q2-scale residual, W-lin(3) vs W-uni | UNCLEAR | lo −0.1043 vs −0.10 | NONE |
| R64 | W-uni · 5e-5 · G, Q2-scale residual, W-lin(3) vs W-uni | NONE | lo −0.0953 vs −0.10 | UNCLEAR |
| R47 | W-len · 0.00049 · G, Q2-scale residual, W-lin(1/ρ) vs W-len | UNCLEAR | hi 0.0048 vs 0 (median −0.09996 vs −0.10 too) | DOWN only if both cross |
| R53 | W-uni · 5e-5 · G, Q2-curv | UNCLEAR | median 0.00095 vs 0.001 | UP |
| R228 | W-lin(3) · 5e-5 · MD, Q2-scale residual, W-uni vs W-lin(3) | NONE | lo −0.0938 vs −0.10 | UNCLEAR |
| R244 | W-len · 5e-5 · MD, Q2-scale curvature, W-uni vs W-len | NONE | hi 0.0924 vs 0.10 | UNCLEAR |
| R27 | W-lin(3) · 0.00049 · G, Q2-scale curvature, W-uni vs W-lin(3) | UNCLEAR | median 0.0923 vs 0.10 | UP |
| R94 | W-len · 5e-5 · G, Q2-scale curvature, W-uni vs W-len | UNCLEAR | median 0.0918 vs 0.10 | UP |
| R15 | W-uni · 0.00049 · G, Q4-cost W-lin(3) | DOWN | hi −0.0009 vs 0 | UNCLEAR |
| R211 | W-uni · 5e-5 · MD, Q2-scale curvature, W-len vs W-uni | UNCLEAR | median 0.0910 vs 0.10 | UP |
| R297 | W-len · 0.00049 · MD, Q2-scale residual, W-lin(1/ρ) vs W-len | UNCLEAR | lo −0.1098 vs −0.10 | NONE |

Two further rows the main session named or the pilot discussed:
- **R248** (`W-len` · 5e-5 · MD, Q3-gain): lo −0.01001 lies on −m3 = −0.01. **The bound does not decide the word.** NONE would
  also need hi ≤ 0.01 (hi is 0.078), UP would need lo > 0. UNCLEAR under either reading of that end.
- **R12** (pilot O12) and **R31** (pilot O31): section 4.

Near a bound by a wider measure (10% to 25% of the margin): 16 more rows, in `look4_near_bound.tsv` (among them three Q2-share
words, R71, R55, R238, and the Q4-cost DOWN of R83, hi −0.0012). The re-computation used another measure and listed 26 rows
(`log/L2D_M1.16x.md` section 3); it agrees on every word.

## 4. Pilot against core

The pilot's three cells (ABM-Karst · 0.00049 · G, 15 base seeds) are the first rows of the core and are read again from the same
records (`log/L2D_M1.16p.md`: 70 of 70 checks pass, pilot rows equal the core's first rows column for column). **The core has no
more base seeds per cell than the pilot: the same 15.** So in the pilot cells nothing can change by more data; a word changes
only through the interval. The medians are the same values (for example O1 0.0101 and R1 0.01005; O47 and R47 −0.09996).

| Pilot row → core row | Pilot word (bootstrap) | Core word (exact) | Reason |
|---|---|---|---|
| O12 → R12, W-uni cell, Q2-scale residual, W-len vs W-uni | NONE, [−0.091, −0.007] | UNCLEAR, [−0.129, −0.007] | exact interval: lo is X(4) = −0.1287, below −m2 |
| O31 → R31, W-lin(3) cell, Q3-gain | NONE, [−0.0049, 0.0097] | UNCLEAR, [−0.0049, 0.0104] | exact interval: hi is X(12) = 0.0104, above m3 |
| the other 33 word rows of the pilot (O1-O5, O11, O13-O21, O27-O30, O32-O38, O44-O50) | as in the pilot report 1.2 | the same word | confirmed; intervals are now [X(4), X(12)] |

Both changes are those the pilot report (section 3) found at the exact limit; Tao fixed the exact interval for the core (core
decisions item 4); the pilot's own words stand by the frozen rule there. The scorer's pilot run with the bootstrap reproduces
the pilot's outcome rows byte for byte, and with the exact rule changes exactly rows 12 and 31 (`log/L2D_M1.16.md`, section 3).
Q2-share keeps the bootstrap: the pilot's three words stand ("mostly in curvature", R5, R21, R38).

**What the core adds** (105 word rows in 9 new ABM-Karst cells, and 12 ABM-alfak cells as tables), by the two new factors:

| Question | Pilot (0.00049 · G) | Added: 0.00049 · MD (second condition) | Added: 5e-5 · G and 5e-5 · MD (second rate) |
|---|---|---|---|
| Q1-move, Q1-depth | UP 6/6 | UP 6/6 | UP 12/12, medians about 2 to 5 times smaller |
| Q2-curv | UP 3/3 | UP 3/3 | UP 5/6, UNCLEAR 1 (R53, near bound) |
| Q2-dos | UNCLEAR 3/3 | UNCLEAR 3/3 | UNCLEAR 6/6 |
| Q2-share | mostly in curvature 3/3 (about 1.0) | mostly in curvature 3/3 (about 1.0) | mostly in curvature 3, too little to tell 3 (0.48 to 0.79) |
| Q2-scale, curvature | UP 5, UNCLEAR 1 | UP 4, UNCLEAR 2 | UP 3, NONE 5, UNCLEAR 4 |
| Q2-scale, residual | NONE 2, UNCLEAR 4 (pilot: NONE 3†, UNCLEAR 3) | NONE 3, UNCLEAR 3 | NONE 4, UNCLEAR 8 |
| Q3-gain | UNCLEAR 2 (pilot: NONE† 1, UNCLEAR 1) | NONE 1, UNCLEAR 1 | UNCLEAR 4 |
| Q3-cancel | NONE 2 | NONE 2 | UNCLEAR 4 |
| Q4-cost | DOWN 4 | DOWN 4 | DOWN 4, UNCLEAR 4 |

† = the two words that changed with the exact interval. Reasons for what is added: the second condition (an event on one
chromosome) and the lower rate (ten times fewer errors per division, so fewer neighbour cells and a ten times smaller efflux
term). In the pilot cells, the only reason for a change is the interval rule.

## 5. What drives each number

- **The simulator.** ABM-Karst draws each copy of chromosome c with error rate β·w_c (β the mean rate, w_c the rule's weight).
  The true rule decides which neighbours of a major (a karyotype a fit treats as a main state) are fed and how fast. At 5e-5 a population makes ten times fewer errors than
  at 0.00049; neighbour counts are smaller, fits see fewer majors (median 6 to 8 per data set, against 16 to 17.5 at 0.00049;
  `fit_readouts_core.tsv`, `n_majors`, this report) and no fit is without a map.
- **The rule's weights.** A fit under weights w assumes a neighbour of c is fed in proportion to w_c. Too high an assumed rate
  for c is explained by a lower fitness of c's neighbours: the derived direction of Q1 (UP everywhere). The reversed rules are
  furthest from the truth; their fits move most (A1 against `W-uni` 0.0028 to 0.0169, table-only rows R22, R39, R72, R89, R222,
  R239, R272, R289) and cost most in forecasts (Q4 rows R33, R50, R83, R100, R233, R250, R283, R300).
- **The fit.** KARST with the default trend prior `U0` puts the movement mostly into the curvature coefficients at 0.00049
  (share about 1.0) and about half to four fifths of it at 5e-5 (share 0.48 to 0.79), and through them into the fitted curvature
  scale (Q2-scale UP 12). Dosage net of the efflux term shows no clear movement (UNCLEAR 12 of 12). Every fit has the population's
  own mean rate, so only the rule differs.
- **The draws.** Movement is large only at 640 cells (C2). Fits without a map (231 of 6,453 ok fits) are a feature of 65-cell
  designs; the 27 fits in error are all at 70 days and 65 cells (section 7).
- **The engine.** Forecasts run the patched forecast engine (route E-b: today's alfakR engine, commit f93b2d2, with one sampler
  extended to a rate per chromosome; gate 7 checks the old path of the engine, gates 8a and 8b the engine law, 7.1). For a given fit, the engine's rule moves the mean LS by at most 0.012 nat
  per cell (C3); Q3-cancel is NONE at 0.00049 and UNCLEAR at 5e-5.
- **The reading rule.** The words depend on the margins m1, m2, m3 (judgements approved at S-M0), the count floor (10 base
  seeds) and the exact interval (core decisions items 4 and 7). The interval [X(4), X(12)] of 15 values has coverage 0.9648.

## 6. What the core can and cannot show

Can: for one smooth landscape condition and one with an event on one chromosome, two mean rates and young populations (first
time point at day 30 or 60), how KARST's fitted landscape and forecasts respond to the assumed weight rule, paired on the same
data and seeds, read on 15 base seeds per cell (ABM-Karst).

Cannot:
- **Which rule is true** (caution 3). Every row describes the simulator. A DOWN of Q4 says that a fit under a rule that is not
  the simulator's costs against `W-uni`; it says nothing about which rule cells follow.
- Any loss/gain asymmetry (caution 2).
- Anything about ABM-alfak beyond tables: 5 base seeds per cell, below the floor. Its level tables wait for O-6.
- Independence across cells. The 12 ABM-Karst cells share the same 15 base seeds; both conditions of a base seed share the
  population seed key (core decisions item 8). Cells are correlated; the core has 15 independent base seeds, not 180.
- "One major at the centre." The note expected the founder to be the one major of most data sets (note 1.1). It is not: the
  median is 10 majors per data set, 30 of 2,151 data sets have one major, and the median distance of a data set's majors from
  the founder (summed absolute copy-number difference from diploid) is 1 to 4 (ABM-Karst 1 to 3), up to 12 (`majors_founder_distance_core.tsv`,
  `fit_readouts_core.tsv`; this report). The rate note's size predictions for Q1 were made for one major at the centre; the
  observed A1 medians (0.0019 to 0.0124) lie inside its range (0.0006 to 0.014, note 7.2), but the case differs.
- **O-9** (which reading of m1's anchor holds). The fitted intercept has median 0.0136 at 0.00049 and 0.0252 at 5e-5 (ABM-Karst,
  `fit_readouts_core.tsv`, `intercept`; range −0.076 to 0.165). If the intercept is the log birth rate at the centre in the fit's
  units (as `log/L2D_M1.16r.md` (e) describes the coefficient; I did not check this in code), the fitted birth rate is about
  1.01 to 1.03 per day, which is the first reading of note 7.2. The margin m1 is the same under both readings.
- Older populations, majors far from the founder by design, other landscape conditions, real cells.

## 7. Gates, counts, run record, re-computation, CPU-h (table C5)

### 7.1 Gates

- The pilot's ten gates (kernel identity, kernel law, round trip of the weights, generator law, old path of the population task,
  truth object, old path of the engine, engine law 8a and 8b, length table) passed and stand for the core: same builds
  (`log/L2D_M1.16r.md` (d); pilot report 6.1).
- Gate 6b (truth-object check for the core's new cells): **PASS**, 7 s (`log/L2D_M1.16.md`, part C; verdict file
  `log/l2d_m1_gate6b.txt`, 2026-12-19 13:05 EST). The file gives its coverage as: 21 truth objects (7 cells × 3 rules; cells
  ABM-Karst G · 5e-5, ABM-Karst MD · 5e-5, ABM-Karst MD · 0.00049, and ABM-alfak G and MD at both rates), base seed 165201,
  design T2-i2-d3, 81,415 nodes checked; `covers_abm_alfak`, `covers_r1` (rate 5e-5) and `covers_event` all TRUE.
- Gate 8b at 5e-5 (core decisions item 9; job 25518924; compares the old and the new simulation engine): **PASS**
  (`log/l2d_m1_gate8b_r1.txt`, 2026-12-19 20:15 EST). It applied the first test of the rule, block 1 alone, with 200 replicates
  per engine, engine rate 5e-5, three ABM-Karst · 5e-5 · G data sets (base seeds 165201 to 165203, design T2-i2-d3); 189
  comparisons, none without spread; largest absolute z 2.787 (by map 2.787, 2.722, 2.646).
- The two verdict files above were copied from the HPC (RED) by the main session on 2026-12-20 with equal sha256 (the sha256 are
  in `log/l2d_m1c_gates_summary.tsv`: gate 6b 6f17fe8d…, gate 8b 2c6aece7…).
- Prefix check (the pilot's rows are the first rows of the core's tables; ids and seeds of the new rows): 70 of 70 PASS
  (`log/L2D_M1.16p.md`).
- Cross-check of the scorer's true fitness against the truth nodes: largest difference 0 over 2,160 data sets
  (`crosscheck_true_fitness_core.tsv`).
- Pilot reproduction under the core's scorer: bootstrap byte-equal; exact rule changes rows 12 and 31 only (`log/L2D_M1.16.md`).

### 7.2 Counts (planned, run, failed, not evaluable)

| Kind | Planned (core) | From the pilot (read) | New, run | New, completed | Ended ok | Failed, by cause |
|---|---|---|---|---|---|---|
| Populations | 240 | 45 | 195 | 195 | | 0 |
| Data sets | 2,160 | 405 | 1,755 | 1,755 | | 0 |
| Truth objects | 2,160 | 405 | 1,755 | 1,755 | 2,160 valid (`fit_status_core.tsv`, `truth_valid`) | 0 |
| Fits | 6,480 | 1,215 | 5,265 | 5,265 | 6,453 (231 without a map) | 27 fits = 9 data sets × 3 rules, all "a time point has no cell inside the model domain", all at 70 days and 65 cells, rate 0.00049: ABM-Karst G 1 data set (the pilot's), ABM-Karst MD 7, ABM-alfak MD 1 |
| Forecast runs | 13,680 | 2,565 | 11,115 | 11,115 | | 0 task failures |

Sources: `table_c5_cpu_hours_core.tsv` (tasks, completed, failed), `fit_status_core.tsv`, `level_counts_core.tsv`,
`log/L2D_M1.16.md`. Forecast units (run × horizon): 41,040; evaluable 39,333; not evaluable 1,707: fit has no map 993, no start
cell on the map 609, fit ended in error 105 (`table_c5_core.tsv`, `unit_reasons_core.tsv`). By true rule, KARST units evaluable
10,275 (`W-len`), 10,050 (`W-lin(3)`), 6,048 (`W-uni`); all 6,480 reference units evaluable. Pairs used for Q1/Q2: 135 data
sets per pair in every 5e-5 cell; 134 to 135 at 0.00049 · G and 132 to 134 at 0.00049 · MD (`pair_counts_core.tsv`). The `fail`
row fired in no cell (`share_error_where_other_ok` = 0 everywhere). No ABM-Karst cell is below the count floor.

### 7.3 Run record (`log/L2D_M1.16.md`, `log/L2D_M1.16p.md`; the fit array job id and the release time are facts given by the main session in the
author's brief `briefs/L2D_M1.17.md`, "Facts you are given")

- Core tables built by job 25518721 (240 / 2,160 / 6,480 / 13,680 rows); `observation_designs.tsv` copied first.
- ABM-alfak timing (3 populations, job 25518727), then populations (25518731), data sets (25518934), truths (25518936): all completed.
- Fit array 25522448: 5,265 fits COMPLETED. 11 forecast arrays: 11,115 tasks COMPLETED, 0 failed. NODE_FAIL attempts: 8 in
  25530838 and 4 in 25532594, requeued by Slurm, none resubmitted. One held task (25532594_4960,
  "user_env_retrieval_failed_requeued_held") was released by the main session with `scontrol release` on 2026-12-19 23:53; same
  task, no resubmission; it completed.
- Score job 25557566: COMPLETED, 0.51 CPU-h, 4,635 files read from the pilot's folder as a second root; 6,480 fits, 41,040
  forecast units, 400 outcome rows, interval rule exact.

### 7.4 Re-computation (`log/L2D_M1.16x.md`; outputs in `results_local/l2d_m1c_recompute/`)

Verdict **reproduced**: every count equal; every s_b, median and exact interval end within 1.6e-14; all 140 words and the 260
table-only rows agree (`words_side_by_side.tsv`: 0 differ); C1 to C4 within 6.6e-14; C5 counts equal; the rank rule equals core
decisions item 7. Not reproducible by nature: the 12 Q2-share bootstrap intervals (seeded stream of the scorer); point ratios and
words agree, the largest end gap is 0.0058 (lo of `W-lin(3)` · 5e-5 · G, 0.4421 against 0.4479; R71 "too little to tell" under
both). Word tally, scorer and re-computation alike: UP 47, DOWN 12, NONE 19, UNCLEAR 50, "mostly in curvature" 9, "too little
to tell" 3.

### 7.5 CPU-h (`table_c5_cpu_hours_core.tsv`; `cpu_h_cputime` = sacct CPUTimeRAW, `cpu_h_totalcpu` = TotalCPU)

| Kind | Tasks | CPU-h (CPUTimeRAW) | Per task | Longest task | Estimate (`log/L2D_M1.16r.md` (f)) |
|---|---|---|---|---|---|
| Populations | 195 | 2.15 | 0.0110 | 146 s | 1.2 (ABM-alfak not measured then) |
| Data sets | 1,755 | 12.46 | 0.0071 | 57 s | 12.0 |
| Truth objects | 1,755 | 12.33 | 0.0070 | 99 s | 9.1 |
| Fits | 5,265 | 157.25 | 0.0299 | 620 s | 216.9 |
| Forecasts, KARST engine | 7,605 | 1,166.81 | 0.1534 | 2,549 s | 1,143.7 |
| Forecasts, true-landscape reference | 1,755 | 823.57 | 0.4693 | 3,022 s | 787.4 |
| Forecasts, neutral reference | 1,755 | 731.37 | 0.4167 | 2,609 s | 725.7 |
| **Tasks of the core** | 20,085 | **2,905.94** (TotalCPU 2,803.39) | | | **2,896** (upper bound about 7,100; with extras 2,950 to 3,100) |

Measured against the estimate: +0.3% on the tasks. Besides the tasks: add-hours monitors 40.04 CPU-h of allocation (16 jobs;
TotalCPU 0.002), score job 0.51, tables job 275 CPU-s, pilot reproduction scoring 340 + 445 CPU-s, prefix check 2 CPU-s,
gate 6b 7 s. Known total about 2,947 CPU-h. Gate 8b at 5e-5 (estimated about 13 CPU-h) passed (7.1); its actual CPU-h is not in the files this report reads and is not in the 2,947. Maximum memory
per task 1.18 GB. Forecasts are 94% of the tasks' CPU-h (this report: 2,721.75 / 2,905.94), and 92.4% of the known total of about 2,947.

## 8. For gate G-L2d-2b

The gate note is `log/G-L2d-2b.md`. Tao decides (amendment 4.7): (a) whether a rate per chromosome is offered as an input, and
with which named rules; (b) item T9, the default (`W-uni` stays unless Tao decides otherwise); (c) whether rate and trend form
are ever combined. No row of this report decides which rule is true.

## Appendix: codes

| Code | Plain meaning |
|---|---|
| Q1 | Do the fitted fitness steps to a chromosome's one-step neighbours move with the assumed weight as the rate note derived? |
| Q2 | Where does a rate error land: curvature coefficients, dosage coefficients, or the fitted scales? |
| Q3 | Does the true rule give better forecasts than equal rates, and how much cancels between a fit and an engine at the same rule? |
| Q4 | What does fitting under a wrong rule cost against equal rates? |
| A1, Aq | Q1's and Q2-curv's slope statistics, per day per unit of ln w; positive = the derived direction |
| efflux term | 2β(w_A − w_B): the part of the dosage change that follows from the rate and weights alone; Q2-dos is read net of it |
| LS, LS(a, b) | Log score per cell of a forecast against the true population (nat per cell; higher is better); fit under rule a, engine under rule b |
| crossing | A forecast whose engine runs at another rule than its fit |
| references | Forecasts of the true landscape and of a neutral (flat) landscape, both at the true rule; "no change" carries the last training time point forward |
| major, founder | A karyotype a fit treats as a main state; the diploid karyotype every population starts from (5e4 cells) |
| no map | A fit that ended but exported no fitness table for the engine (no karyotype frequent enough); its read-outs are kept, it has no forecast |
| U0, U1, U2 | KARST's default trend prior (used in every fit here); the two study trend forms of stage 3 (U1 equal scales, U2 separate sides) |
| T1 to T9 | The rate note's items for Tao: T1 length table, T2 the input rate is the plain mean, T3 the rule set, T5 reuse of stored populations, T6 order of pilot and core, T7 engine route, T9 the package default |
| S-M0, S-M1 | Tao's stops: approval of the note's thresholds (sha256 efaa61a2…); reading of the pilot report (core: yes) |
| G-L2d-2a, G-L2d-2b | Tao's gates after stage 3 (trend forms) and after stage M1 (this report) |
| route E-b | The engine of this stage: today's alfakR engine (f93b2d2) with one sampler extended to a rate per chromosome |
| X(k) | The k-th smallest of the 15 base-seed values s_b |
| O-6, O-9 | Open points of the note: the ABM-alfak form of the true net rate; which reading of m1's anchor holds |
| fail row | First test of every statistic: more than 5% of a cell's data sets with one fit of the pair in error where the other succeeded |
| NODE_FAIL | A Slurm task lost to a node failure; Slurm requeues it itself; never resubmitted |
| CPU-h | CPU-hours from Slurm's sacct on the HPC |
| R<n>, O<n> | Row n of the core's and of the pilot's outcome-row table |
