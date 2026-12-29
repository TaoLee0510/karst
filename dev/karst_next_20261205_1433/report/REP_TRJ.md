# REP_TRJ: does the KARST default fit a relatively correct landscape, and how does it differ from alfak?

Line TRJ, step 6.2. Simulated development data only. Plan `PLAN_TRJ.md`, amendment 1, design note `design/DT_TRJ.md`.
Sources: **cells** = `results_hpc/trj/trj_20261219_main/trj_cells.tsv`; **levels**, **position**, **combined**, **counts**, **fig2d**, **identity** = `trj_levels.tsv`, `trj_position.tsv`, `trj_combined.tsv`, `trj_counts.tsv`, `trj_fig2d.tsv`, `trj_identity_summary.tsv` in the same folder; **levels_tp** = `results_hpc/trj/trj_20261219_main_sup/trj_levels_tp.tsv`; **beside** = `results_hpc/trj/trj_20261219_main_sup2/trj_cells_beside.tsv`. Unless a line says otherwise: `arm = default`, `generator = all`, `points = pooled`, the 7 landscape types and 5 rate levels.

## 1. Answer

**(a) KARST against alfak**
- **Landscape: KARST has the smaller fitness error, but not always the better direction.** Its relative RMSE is better in 208 of 264 evaluable cells, unclear in 56 and worse in none. Its sign accuracy is better in 79 of 132 cells and worse in 17, all at the higher rates (lit2 to lit4).
- **Forecast: it depends on the measure.** KARST's forecasts are more like the later data: cosine similarity better in 97 of 135 cells and worse in none, log score better in 83 and worse in 2. They do not follow the change since the start better: change correlation better in 15 cells, unclear in 100, worse in 20.

**(b) KARST by itself**
- **Landscape: better than assuming no fitness differences at low rates only.** At the rates lit1 (1.1e-4) and r1 (5e-5) it passes all three reference points (below) in 18 of 18 and 7 of 18 cells. At lit2 (4.9e-4) it passes in 12 of 12 when the input spans time points 1 to 4, and in 0 of 6 with time points 1 and 2 alone. At lit3 (2.2e-3) and lit4 (1e-2) it passes in none.
- **Forecast: it does not show that the fitted differences help.** Against the forecast of a flat landscape (no fitness differences) KARST is better in 0 of 72 cells on the log score (37 worse) and in 0 on the change correlation (32 worse); only the cosine similarity is better (42 better, 6 worse). It often beats "no change" up to lit2. The true landscape's forecast is better on the log score in all 72.

A cell is one landscape type at one rate, for one input case (and one alfak build). Case A = input time points 1, 2; B = 1 to 4; C = 1 and 4. Cells `better / unclear / worse` for KARST, of 35 per column (the rest are not evaluable):

| Measure | alfak-dev, A | alfak-dev, B | alfak-dev, C | alfak-main, A | alfak-main, B | alfak-main, C |
|---|---|---|---|---|---|---|
| change correlation | 7 / 14 / 4 | 0 / 18 / 6 | 0 / 18 / 5 | 8 / 11 / 0 | 0 / 18 / 4 | 0 / 21 / 1 |
| cosine similarity | 19 / 6 / 0 | 17 / 7 / 0 | 21 / 2 / 0 | 11 / 8 / 0 | 11 / 11 / 0 | 18 / 4 / 0 |
| log score | 20 / 5 / 0 | 12 / 12 / 0 | 15 / 8 / 0 | 14 / 5 / 0 | 6 / 14 / 2 | 16 / 6 / 0 |
| relative RMSE, distance 0 | 21 / 3 / 0 | 17 / 6 / 0 | 20 / 2 / 0 | 12 / 7 / 0 | 11 / 11 / 0 | 19 / 3 / 0 |
| relative RMSE, distance 1 | 21 / 3 / 0 | 19 / 4 / 0 | 22 / 0 / 0 | 11 / 8 / 0 | 16 / 6 / 0 | 19 / 3 / 0 |
| sign accuracy | 14 / 5 / 5 | 16 / 6 / 1 | 17 / 5 / 0 | 5 / 7 / 7 | 11 / 8 / 3 | 16 / 5 / 1 |

Source: cells, `role = main`, column `label`; (b): levels (`K`, `support = record`) and cells (`R-N:K`, `R-NC:K`, `R-T:K`). All 1,260 main cells: 482 better, 280 unclear, 39 worse, 459 not evaluable.

**Reference points.** No threshold for "relatively correct" was fixed before the results were seen. The three used here are a relative RMSE below 1 at distance 0 and at distance 1 (better than predicting no differences) and a sign accuracy above 0.5: a low bar. "Passes", "below" and "above" mean the whole 95% interval of the level, not only the median.

**What stands behind the counts**
- **Change correlation.** Pooled over the types (rows beside the main reading), KARST is worse than alfak-dev at r1 and lit1 in all three cases, and than alfak-main there in case B. It is better than both only in case A at lit2 and lit3 (section 3.1).
- **By landscape type** (cosine similarity, cells better). Firm: driver landscapes 24 of 24, patchy mixtures 22 of 24, five families 22 of 25. Open: single-wavelength controls 9 of 19, global mixtures 11 of 22, variants 6 of 18; these have only 8 to 21 populations per cell.
- **By case.** The forecasts are closest in case B: against alfak-main 17 of 66 trajectory cells are better, 43 unclear, 6 worse. There KARST's state-space method is ahead of its default on the change correlation (section 5).
- **High rates.** At lit3 KARST can be scored on 217, 172 and 147 of 302 populations (A, B, C); its sign accuracy is below 0.5 in 9 of 18 cells. At lit4 all three methods fail: of 296 populations KARST can be run forward on 4, 9 and 2, alfak-dev on 4, 10 and 2, alfak-main on 0. KARST's relative RMSE at distance 1 is above 1 there in all 13 cells.

**The limits that matter most**
1. **The rate.** In the default arm every method uses 5e-5, which is 2.2 to 200 times too low at lit1 to lit4. In the oracle arm (generating rate) KARST's sign accuracy is above 0.5 in every evaluable cell. But its relative RMSE is below 1 in fewer cells (47 instead of 68 of 134), and its change correlation is lower in 44 of 51 cells while alfak's is mostly higher (section 8).
2. **The populations.** Only populations where both methods gave a result are compared. In case A KARST can be scored on 1,222 of 1,600, alfak-dev on 1,114, alfak-main on 757 (section 9).
3. **The change correlation at lit3 and lit4** is not a clean measure: the flat landscape mostly scores above the true one. At r1 and lit1 this does not happen, and 16 of the 20 cells where KARST is worse are there (3 of them on the flat landscape itself).
4. **The counts** add up cells of very different size. They are not tests, and nothing is corrected for multiplicity. Earlier lines have used these data.

## 2. Question, data, methods, measures

**Question (Tao).** With its default prior and default settings, does KARST fit a karyotype landscape that is relatively correct, and how does it differ from alfak-dev and alfak-main? Analysis 1 runs the fitted landscape forward and compares it with later time points. Analysis 2 compares the fitted landscape with the true fitness.

**Data.** 1,600 simulated development populations on 300 base landscapes, 61 conditions, two simulators. Each has 8 time points, 26 days apart, with 220 cells (plan 3.1, 3.2). **Forecast.** One engine (alfak-dev's `predict_evo`) for every method, 5 replicates, started from the cells of the last input time point. So the methods differ only in the fitted landscape.

| Code | Plain meaning |
|---|---|
| tp1 to tp8 | time points 1 to 8 of a population |
| case A / B / C | input tp1, tp2 / tp1 to tp4 / tp1 and tp4. Scored on tp3 to tp8 (A) or tp5 to tp8 (B, C) |
| r1, lit1, lit2, lit3, lit4 | generating missegregation rate: 5e-5, 1.1e-4, 4.9e-4, 2.2e-3, 1e-2 (source: `beta_levels` in `R/kn_run2_lib.R`) |
| default arm / oracle arm | the fit and the forecast use 5e-5 / the population's own rate. At r1 both are the same runs |
| M-G controls, global, patchy, variants | random-field landscapes: one wavelength; components mixed the same everywhere; mixed in patches; variants of one mix |
| M-F / M-D / N-flat | five families of landscapes / a driver layer on a background / no fitness differences |
| KARST default | KARST 1.1.4 rc2; in case B with the `anchored` series method. `pairwise` and `state-space` are the other two series methods (case B only) |
| flat landscape / true landscape / no change | reference forecasts: no fitness differences / the true fitness at the generating rate / the start repeated |
| change correlation (`change_cor`) | correlation of the forecast change with the observed change since the start |
| cosine similarity (`cosine_pred`) | similarity of forecast and observed karyotype frequencies |
| log score (`log_score`) | log score of the forecast against the whole true population |
| relative RMSE (`rmse_rel_zero_d0`, `_d1`) | RMSE of the fitness, divided by the RMSE of predicting no differences. Below 1 is better than that. d0 = observed karyotypes, d1 = one step away |
| sign accuracy (`sign_acc_01`) | share of karyotype pairs one copy apart with the right sign of the fitness difference |
| D | paired difference, KARST minus the other: mean per base landscape, then the median over base landscapes, with a 95% bootstrap interval. **Positive = KARST better**, also for the RMSE |
| B / W / U / - | better (interval above 0), worse (below 0), unclear, not evaluable (fewer than 6 base landscapes) |

"Unclear" means that the interval contains 0. It does not mean that the methods are equal.

## 3. Analysis 1: the fitted landscape run forward

### 3.1 Change correlation
| Type | Rate | dev, A | dev, B | dev, C | main, A | main, B | main, C |
|---|---|---|---|---|---|---|---|
| M-G controls | r1 | U 0.0306 [-0.00639, 0.14] | U -0.138 [-0.417, 0.0352] | U -0.0806 [-0.278, 0.026] | B 0.0675 [0.00099, 0.0996] | U -0.0865 [-0.236, 0.0965] | U -0.0528 [-0.208, 0.279] |
| M-G controls | lit1 | U 0.0181 [-0.0784, 0.0781] | U -0.0196 [-0.106, 0.198] | U 0.0516 [-0.228, 0.303] | B 0.0732 [0.0309, 0.172] | U -0.0269 [-0.189, 0.158] | U 0.0401 [-0.254, 0.304] |
| M-G controls | lit2 | B 0.134 [0.0204, 0.202] | U -0.0567 [-0.112, 0.0372] | U -0.202 [-0.225, 0.0932] | B 0.127 [0.0341, 0.204] | U 0.0147 [-0.105, 0.168] | U -0.159 [-0.318, 0.285] |
| M-G controls | lit3 | U 0.06 [-0.00865, 0.237] | - | - | - | - | - |
| M-G global | r1 | U -0.591 [-1.1, 0.306] | **W** -0.0514 [-0.579, -0.00481] | U -0.0076 [-0.743, 0.269] | - | **W** -0.0332 [-0.378, -0.00161] | U -0.0175 [-1.56, 0.122] |
| M-G global | lit1 | **W** -0.0717 [-0.712, -0.0109] | U -0.241 [-0.702, 0.0596] | U -0.222 [-0.824, 0.132] | - | U -0.116 [-0.407, 0.108] | U -0.0884 [-0.707, 0.266] |
| M-G global | lit2 | U 0.181 [-0.0123, 0.293] | U -0.0869 [-0.226, 0.171] | U -0.0749 [-1.18, 0.128] | B 0.11 [0.0108, 0.365] | U -0.0389 [-0.261, 0.107] | U -0.0461 [-0.527, 0.1] |
| M-G global | lit3 | B 0.0508 [0.000712, 0.155] | U 0.000161 [-0.0443, 0.0225] | U -0.117 [-0.243, 0.0371] | U 0.055 [-0.015, 0.212] | U -0.0142 [-0.0397, 0.0236] | U -0.0855 [-0.17, 0.495] |
| M-G patchy | r1 | U -0.0446 [-0.271, 0.0175] | **W** -0.125 [-0.188, -0.0127] | **W** -0.0667 [-0.322, -0.0107] | U -0.0574 [-0.121, 0.0215] | **W** -0.0428 [-0.106, -0.00615] | U -0.0727 [-0.242, 0.0476] |
| M-G patchy | lit1 | U -0.0449 [-0.0909, 0.0383] | U -0.0463 [-0.226, 0.0619] | U -0.17 [-0.361, 0.0955] | U -0.0173 [-0.0573, 0.0897] | U -0.0802 [-0.207, 0.0187] | U -0.105 [-0.432, 0.0629] |
| M-G patchy | lit2 | B 0.107 [0.0472, 0.134] | **W** -0.114 [-0.177, -0.0108] | U -0.172 [-0.242, 0.0282] | B 0.117 [0.074, 0.148] | U -0.0218 [-0.154, 0.0727] | U -0.182 [-0.264, 0.0686] |
| M-G patchy | lit3 | B 0.0545 [0.0128, 0.109] | **W** -0.134 [-0.237, -0.0338] | U -0.0916 [-0.456, 0.0184] | B 0.0803 [0.00544, 0.12] | U -0.0373 [-0.219, 0.00654] | U -0.105 [-0.288, 0.0436] |
| M-G variants | r1 | U -0.0772 [-0.86, 0.028] | U 0.0435 [-0.137, 0.24] | **W** -0.308 [-0.528, -0.0283] | - | U -0.0444 [-0.197, 0.168] | U -0.114 [-0.487, 0.0348] |
| M-G variants | lit1 | U -0.0459 [-0.213, 0.0245] | U -0.393 [-0.804, 0.0498] | **W** -0.633 [-0.958, -0.0433] | U -0.0812 [-0.31, 0.0351] | U -0.228 [-0.756, 0.0104] | U -0.454 [-0.872, 0.0184] |
| M-G variants | lit2 | U 0.0243 [-0.115, 0.17] | U -0.0717 [-0.25, 0.422] | U -0.00192 [-0.292, 0.32] | U 0.107 [-0.022, 0.17] | U -0.0858 [-0.266, 0.304] | U 0.0252 [-0.254, 0.246] |
| M-G variants | lit3 | U 0.00506 [-0.00846, 0.0302] | - | - | - | - | - |
| M-F | r1 | **W** -0.202 [-0.434, -0.0557] | **W** -0.0813 [-0.218, -0.026] | U -0.0491 [-0.158, 0.0101] | U -0.00489 [-0.137, 0.0681] | **W** -0.0376 [-0.105, -0.00808] | U -0.0569 [-0.136, 0.0298] |
| M-F | lit1 | **W** -0.291 [-0.486, -0.0358] | U -0.0499 [-0.126, 0.00253] | U 0.018 [-0.0874, 0.203] | U -0.0616 [-0.177, 0.09] | **W** -0.0923 [-0.13, -0.0172] | U 0.0322 [-0.14, 0.134] |
| M-F | lit2 | B 0.0992 [0.00491, 0.151] | U 0.00317 [-0.128, 0.124] | U -0.0407 [-0.152, 0.157] | B 0.0947 [0.035, 0.16] | U 0.00473 [-0.118, 0.137] | U -0.0263 [-0.159, 0.206] |
| M-F | lit3 | U 0.0562 [-0.0168, 0.105] | U 0.00318 [-0.0233, 0.044] | U 0.00107 [-0.0586, 0.0508] | U 0.0566 [-0.0203, 0.172] | U 0.0341 [-0.0501, 0.0674] | U -0.0383 [-0.294, 0.0576] |
| M-F | lit4 | - | U 0.0122 [-0.0571, 0.0361] | - | - | - | - |
| M-D | r1 | U 0.0279 [-0.173, 0.106] | U 0.0352 [-0.11, 0.2] | U 0.018 [-0.316, 0.253] | U -0.00559 [-0.189, 0.0641] | U 0.0546 [-0.103, 0.214] | U 0.00355 [-0.23, 0.293] |
| M-D | lit1 | B 0.0823 [0.0153, 0.261] | U -0.0753 [-0.173, 0.176] | U -0.192 [-0.613, 0.189] | U 0.137 [-0.0553, 0.349] | U -0.0261 [-0.0929, 0.0499] | U -0.189 [-0.603, 0.0231] |
| M-D | lit2 | B 0.0402 [0.022, 0.149] | U -0.0446 [-0.316, 0.00325] | U -0.0405 [-0.436, 0.0425] | B 0.0889 [0.00672, 0.199] | U -0.0824 [-0.302, 0.0335] | U -0.0799 [-0.433, 0.144] |
| M-D | lit3 | U 0.0621 [-0.0407, 0.17] | U -0.307 [-0.4, 0.0967] | **W** -0.385 [-0.524, -0.08] | U 0.148 [-0.0651, 0.193] | U -0.0141 [-0.472, 0.428] | **W** -0.377 [-0.98, -0.0518] |
| N-flat | r1 | **W** -1.58 [-1.6, -1.46] | **W** -1.4 [-1.59, -1.05] | **W** -1.45 [-1.64, -1.33] | - | - | - |

Source: cells, `role = main`, `measure = change_cor`, columns `label`, `D`, `D_low`, `D_high`. Figure 2: ![change correlation](TRJ_fig/fig2_change_cor.png)

- 15 cells better, 100 unclear, 20 worse. All 15 "better" cells are in case A (12 of them at lit2 and lit3).
- **Pooled over the six types other than `N-flat`** (role `beside`; the main reading stays the cells by type). `*` = the label becomes unclear when the off-map start is held fixed:

| Rate | dev, A | dev, B | dev, C | main, A | main, B | main, C |
|---|---|---|---|---|---|---|
| r1 | **W** -0.107 [-0.233, -0.019] | **W** -0.0804 [-0.125, -0.0201] | **W** -0.0528 [-0.134, -0.0189] | U -0.0285 [-0.0768, 0.0215] | **W** -0.0374 [-0.0752, -0.00845] | U -0.0569 [-0.116, 0.027] |
| lit1 | **W** -0.059 [-0.0909, -0.00218] | **W** -0.104 [-0.167, -0.024] | **W** -0.163 [-0.246, -0.0312] | U -0.0203 [-0.0573, 0.0574] | **W** -0.0829 [-0.129, -0.0279] | U -0.107 [-0.248, 0.0245] |
| lit2 | B 0.098 [0.0463, 0.131] | U -0.0537 [-0.109, 0.00944] | U -0.134 [-0.196, 0.0317] | B 0.113 [0.0682, 0.148] | U 0.00164 [-0.0749, 0.0546] | U -0.126 [-0.184, 0.0195] |
| lit3 | B 0.0538 [0.016, 0.077] | **W*** -0.0382 [-0.145, -0.00125] | U -0.0913 [-0.254, 0.00107] | B 0.0823 [0.0184, 0.12] | U -0.0195 [-0.116, 0.0236] | U -0.132 [-0.211, 0.0117] |
| lit1-3 | B 0.0338 [0.016, 0.06] | **W*** -0.0554 [-0.107, -0.0252] | **W** -0.134 [-0.187, -0.0428] | B 0.0712 [0.0334, 0.0994] | **W*** -0.0399 [-0.0807, -0.0129] | **W*** -0.121 [-0.174, -0.0176] |

Source: cells, family `M`, `type = all but N-flat`, `measure = change_cor`, column `label_onmap`. At lit4 only alfak-dev, case B is evaluable (unclear). In the same rows KARST is better on the cosine similarity in every evaluable cell, and on the log score in every one except case B at r1 (unclear against both builds).

- **Coverage.** The map is the set of karyotypes a fit gives a value for. A member whose map holds less of the start can score higher without more skill (note 8.2, limit 5). `change_cor_onmap` holds the off-map start fixed. Its label differs from the main label in 9 of 135 evaluable cells: 6 go from unclear to better, 3 from worse to unclear. All nine shifts favour KARST. By the rule of the note, these differences are read as coverage of the parent, not as forecast skill. The other 17 "worse" labels stay worse. In all nine cells the median paired difference of the start share is itself 0, so the table shows the shift but not how large the coverage gap is.
- **What the measure rewards.** At lit3 the flat landscape has a higher change correlation than the true landscape for all six types in every case (18 of 18 cells), and at lit4 in 16 of 18; at r1 and lit1 in none (levels, members `N` and `T`, medians, same populations; cases B and C share these reference runs, and `N-flat` is left out). So at high rates a high change correlation is not evidence for a good landscape. This weakens the 3 better and the 3 worse cells at lit3 alike. It does not touch the losses at r1 and lit1. A likely reason, not shown by a row, is the sampling noise of the 220 starting cells, which is part of the observed change.
- **`N-flat` at r1.** KARST is worse than alfak-dev in all three cases (D = -1.58, -1.4, -1.45), and better on the other two primaries. On this landscape the population hardly moves: "no change" has cosine similarity 0.999 (levels, case A). The change correlation looks only at the direction of this small change and ignores its size. KARST gets the direction wrong (level -0.848, case A) but stays close to the data (cosine similarity 0.998). alfak-dev gets the direction right (0.686) but moves the population far away (cosine similarity 0.0314).

### 3.2 Cosine similarity
| Type | Rate | dev, A | dev, B | dev, C | main, A | main, B | main, C |
|---|---|---|---|---|---|---|---|
| M-G controls | r1 | B 0.303 [0.14, 0.361] | U 0.0953 [-0.000882, 0.163] | B 0.211 [0.0633, 0.377] | B 0.214 [0.0768, 0.306] | U 0.0323 [-0.0365, 0.146] | U 0.177 [-0.0117, 0.335] |
| M-G controls | lit1 | U 0.0513 [-0.0398, 0.201] | B 0.207 [0.0709, 0.306] | B 0.191 [0.0983, 0.423] | U 0.059 [-0.0114, 0.107] | U 0.0853 [-0.00513, 0.154] | B 0.237 [0.0439, 0.607] |
| M-G controls | lit2 | B 0.0837 [0.0144, 0.301] | U 0.0284 [-0.00294, 0.157] | B 0.0275 [0.0116, 0.241] | U 0.173 [-0.00203, 0.305] | U 0.0383 [-0.000341, 0.137] | B 0.0296 [0.0109, 0.371] |
| M-G controls | lit3 | U 0.00435 [0, 0.0408] | - | - | - | - | - |
| M-G global | r1 | B 0.56 [0.317, 0.672] | U 0.00702 [-0.0133, 0.0258] | B 0.336 [0.079, 0.595] | - | U 0.00239 [-0.0125, 0.011] | B 0.271 [0.139, 0.681] |
| M-G global | lit1 | B 0.347 [0.00421, 0.966] | U 0.000149 [-0.00564, 0.405] | B 0.194 [0.0182, 0.436] | - | U 0.00165 [-0.066, 0.0421] | U 0.000816 [-0.00368, 0.108] |
| M-G global | lit2 | B 0.137 [0.00555, 0.186] | B 0.0561 [0.00749, 0.159] | B 0.173 [0.0474, 0.397] | U 0.0472 [-0.042, 0.112] | B 0.024 [0.00617, 0.19] | B 0.359 [0.0166, 0.505] |
| M-G global | lit3 | B 0.0514 [0.00103, 0.168] | U 0.00282 [-0.00121, 0.102] | U 0.0185 [-0.0229, 0.118] | U 0.0488 [-0.0238, 0.0966] | U 0.00513 [-0.00392, 0.154] | U 0.0477 [-0.0347, 0.431] |
| M-G patchy | r1 | B 0.159 [0.0683, 0.235] | B 0.0475 [0.00654, 0.071] | B 0.184 [0.093, 0.275] | B 0.0673 [0.00629, 0.158] | U 0.00884 [-0.00237, 0.0598] | B 0.121 [0.0864, 0.244] |
| M-G patchy | lit1 | B 0.155 [0.0948, 0.237] | B 0.0896 [0.0177, 0.183] | B 0.201 [0.103, 0.33] | B 0.0843 [0.0474, 0.171] | B 0.0458 [0.00125, 0.0884] | B 0.207 [0.159, 0.287] |
| M-G patchy | lit2 | B 0.0847 [0.0624, 0.111] | B 0.136 [0.0808, 0.218] | B 0.193 [0.0955, 0.259] | B 0.101 [0.0683, 0.138] | B 0.128 [0.0698, 0.206] | B 0.175 [0.116, 0.276] |
| M-G patchy | lit3 | U 0.00454 [0, 0.0519] | B 0.125 [0.0119, 0.311] | B 0.0475 [0.0068, 0.428] | B 0.037 [0.00816, 0.103] | B 0.165 [0.0165, 0.374] | B 0.0859 [0.00681, 0.406] |
| M-G variants | r1 | B 0.165 [0.15, 0.454] | B 0.0864 [0.00529, 0.293] | U 0.0306 [-0.0828, 0.0978] | - | U 0.00382 [-0.0163, 0.18] | U 0.0479 [-0.178, 0.224] |
| M-G variants | lit1 | U 0.0945 [-0.157, 0.269] | U 0.0345 [-0.014, 0.118] | B 0.18 [0.0272, 0.246] | U 0.00263 [-0.183, 0.149] | U -0.00737 [-0.0647, 0.132] | B 0.124 [0.0282, 0.179] |
| M-G variants | lit2 | U 0.0128 [-0.000954, 0.156] | U 0.14 [-0.0223, 0.285] | B 0.151 [0.04, 0.313] | U 0.0203 [-0.0143, 0.177] | U 0.00824 [-0.0303, 0.294] | B 0.27 [0.0176, 0.362] |
| M-G variants | lit3 | U 0.00359 [0, 0.0225] | - | - | - | - | - |
| M-F | r1 | B 0.287 [0.156, 0.445] | B 0.0161 [0.00268, 0.0709] | B 0.0539 [0.0122, 0.217] | U 0.029 [-0.0025, 0.139] | U 0.00871 [-0.00461, 0.0209] | B 0.078 [0.00999, 0.211] |
| M-F | lit1 | B 0.253 [0.134, 0.409] | B 0.119 [0.0446, 0.189] | B 0.301 [0.241, 0.404] | U 0.122 [-0.00194, 0.141] | B 0.0491 [0.0124, 0.12] | B 0.213 [0.16, 0.326] |
| M-F | lit2 | B 0.161 [0.0901, 0.24] | B 0.15 [0.0919, 0.242] | B 0.27 [0.172, 0.356] | B 0.0821 [0.0347, 0.179] | B 0.0784 [0.0575, 0.159] | B 0.212 [0.104, 0.36] |
| M-F | lit3 | B 0.14 [0.0391, 0.232] | B 0.0952 [0.0254, 0.157] | B 0.103 [0.00405, 0.177] | B 0.177 [0.0315, 0.257] | B 0.0563 [0.000138, 0.269] | B 0.181 [0.093, 0.322] |
| M-F | lit4 | - | B 0.156 [0.0952, 0.372] | - | - | - | - |
| M-D | r1 | B 0.205 [0.11, 0.292] | B 0.155 [0.0815, 0.258] | B 0.1 [0.0493, 0.166] | B 0.108 [0.0583, 0.253] | B 0.0713 [0.028, 0.152] | B 0.203 [0.112, 0.243] |
| M-D | lit1 | B 0.214 [0.123, 0.258] | B 0.232 [0.204, 0.379] | B 0.211 [0.0621, 0.286] | B 0.161 [0.0823, 0.317] | B 0.151 [0.132, 0.281] | B 0.28 [0.178, 0.379] |
| M-D | lit2 | B 0.127 [0.0167, 0.167] | B 0.176 [0.0623, 0.277] | B 0.123 [0.0735, 0.221] | B 0.107 [0.0525, 0.147] | B 0.196 [0.0589, 0.255] | B 0.201 [0.104, 0.256] |
| M-D | lit3 | B 0.185 [0.0183, 0.325] | B 0.253 [0.0762, 0.35] | B 0.271 [0.0489, 0.54] | B 0.149 [0.0713, 0.337] | B 0.18 [0.000536, 0.457] | B 0.188 [0.0562, 0.287] |
| N-flat | r1 | B 0.967 [0.932, 0.981] | B 0.723 [0.565, 0.749] | B 0.763 [0.728, 0.794] | - | - | - |

Source: cells, `role = main`, `measure = cosine_pred`. Figure: ![cosine similarity](TRJ_fig/fig2_cosine_pred.png)

97 cells better, 38 unclear, none worse.

### 3.3 Log score
| Type | Rate | dev, A | dev, B | dev, C | main, A | main, B | main, C |
|---|---|---|---|---|---|---|---|
| M-G controls | r1 | B 1.83 [0.806, 3.05] | U -0.126 [-0.876, 1.19] | U 0.993 [-0.0853, 3.54] | B 0.799 [0.254, 1.79] | U -0.454 [-0.972, 0.805] | B 0.958 [0.295, 2.94] |
| M-G controls | lit1 | U 0.573 [-0.0508, 0.848] | B 1.12 [0.134, 1.81] | B 1.38 [0.197, 3.06] | U 0.155 [-0.321, 1.5] | U 0.0745 [-0.042, 0.77] | B 1.37 [0.655, 4.07] |
| M-G controls | lit2 | B 0.558 [0.0117, 3.28] | U 0.00981 [-0.0114, 1.09] | U 0.000102 [-0.156, 0.514] | B 0.656 [0.00724, 4.18] | U 0.0934 [-0.00534, 0.671] | U 0.472 [-0.0657, 1.94] |
| M-G controls | lit3 | B 0.0959 [7.14e-05, 0.261] | - | - | - | - | - |
| M-G global | r1 | B 4.59 [3.38, 5.72] | U -0.26 [-0.62, 0.0344] | B 1.39 [0.573, 3.71] | - | **W** -0.28 [-0.832, -0.00988] | B 0.951 [0.276, 8.14] |
| M-G global | lit1 | U 3.26 [-0.688, 9.05] | U -0.025 [-0.234, 1.83] | U 0.626 [-0.145, 3.24] | - | U -0.0728 [-0.34, 0.0758] | U -0.0576 [-0.152, 0.929] |
| M-G global | lit2 | U 0.277 [-0.0283, 1.22] | U 0.147 [-0.0315, 0.539] | B 0.611 [0.308, 2.14] | B 0.262 [0.021, 0.541] | B 0.101 [0.0247, 0.596] | B 1.43 [0.282, 3.23] |
| M-G global | lit3 | B 0.143 [0.0125, 0.507] | U 0.00021 [-0.00459, 0.0765] | U 0.000165 [-0.169, 0.0716] | U 0.0259 [-0.0217, 0.394] | U 0.0166 [-0.00143, 0.106] | U 0.062 [-0.167, 1.93] |
| M-G patchy | r1 | B 0.906 [0.356, 1.45] | U 0.0391 [-0.215, 0.382] | B 1.27 [0.547, 2.04] | U 0.365 [-0.0499, 1.14] | U -0.0545 [-0.175, 0.0789] | B 1.1 [0.425, 1.73] |
| M-G patchy | lit1 | B 1.1 [0.695, 2.21] | B 0.163 [0.025, 1.55] | B 1.37 [0.497, 2.9] | B 0.701 [0.355, 1.18] | U 0.158 [-0.0148, 0.717] | B 1.58 [0.687, 2.9] |
| M-G patchy | lit2 | B 0.878 [0.415, 1.17] | B 0.575 [0.287, 1.22] | B 0.972 [0.599, 1.4] | B 1.02 [0.363, 1.73] | B 0.527 [0.235, 0.956] | B 0.982 [0.528, 2.3] |
| M-G patchy | lit3 | B 0.00239 [2.54e-06, 0.305] | B 0.167 [0.0149, 0.896] | U -0.000109 [-0.0482, 1.75] | B 0.181 [0.0299, 0.54] | U 0.233 [-8.84e-05, 1.21] | B 0.19 [0.00295, 1.75] |
| M-G variants | r1 | B 0.972 [0.281, 3.41] | U 1.18 [-0.0401, 4.08] | U -0.0148 [-0.454, 1.35] | - | U -0.00238 [-0.277, 1.56] | U -0.074 [-0.583, 0.399] |
| M-G variants | lit1 | U 0.104 [-1.15, 1.67] | U -0.0631 [-1.46, 0.439] | U 0.654 [-0.0163, 2.46] | U -0.0298 [-2.3, 0.951] | U -0.0476 [-1.55, 0.365] | U 0.349 [-0.0139, 0.965] |
| M-G variants | lit2 | U 0.0883 [-0.0157, 2.28] | U 0.162 [-0.605, 0.858] | B 0.652 [0.00224, 1.7] | B 0.171 [0.00903, 2.44] | U 0.286 [-0.548, 1.16] | B 2.53 [0.015, 2.55] |
| M-G variants | lit3 | B 0.00834 [3.51e-05, 0.019] | - | - | - | - | - |
| M-F | r1 | B 2.22 [0.748, 3.71] | U -0.0284 [-0.182, 0.053] | U 0.0944 [-0.119, 1.07] | U 0.311 [-0.0192, 1.05] | **W** -0.142 [-0.23, -0.0149] | U 0.263 [-0.193, 0.927] |
| M-F | lit1 | B 2.27 [1.43, 3.57] | B 0.584 [0.0725, 1.27] | B 1.71 [1.2, 2.96] | B 0.794 [0.282, 2.23] | U 0.101 [-0.00511, 0.579] | B 1.81 [0.802, 2.52] |
| M-F | lit2 | B 1.3 [0.666, 1.99] | B 0.345 [0.225, 1] | B 1.26 [0.609, 2.42] | B 0.721 [0.282, 1.76] | B 0.222 [0.157, 1.08] | B 1.37 [0.306, 2.59] |
| M-F | lit3 | B 0.643 [0.229, 1.28] | B 0.185 [0.0697, 0.712] | B 0.152 [0.00168, 0.486] | B 0.93 [0.123, 1.44] | B 0.135 [0.00606, 1.15] | B 0.592 [0.137, 1.71] |
| M-F | lit4 | - | B 1.24 [0.565, 1.76] | - | - | - | - |
| M-D | r1 | B 1.51 [0.635, 2.28] | B 1.09 [0.271, 2.43] | B 0.97 [0.39, 1.82] | B 0.911 [0.281, 2.4] | U 0.525 [-0.0876, 1.2] | B 1.88 [0.538, 3.18] |
| M-D | lit1 | B 1.6 [1.01, 2.07] | B 2.02 [1.29, 3.06] | B 1.24 [0.665, 2.75] | B 1.69 [1.04, 2.49] | B 1.28 [0.825, 2.58] | B 2.27 [1.44, 3.71] |
| M-D | lit2 | B 0.967 [0.335, 2.37] | B 1.77 [0.138, 2.03] | B 1.38 [0.529, 1.63] | B 1.11 [0.565, 1.29] | B 1.9 [0.0928, 2.08] | B 1.77 [1.04, 2.59] |
| M-D | lit3 | B 1.66 [0.311, 3.82] | U 1.9 [-0.0235, 2.88] | B 2.8 [0.5, 3.65] | B 1.25 [0.512, 4.8] | U 1.08 [-0.0315, 3.16] | B 0.847 [0.454, 3.77] |
| N-flat | r1 | B 8.62 [8.49, 8.89] | B 4.92 [2.22, 5.8] | B 6.12 [4.73, 6.87] | - | - | - |

Source: cells, `role = main`, `measure = log_score`. Figure: ![log score](TRJ_fig/fig2_log_score.png)

83 cells better, 50 unclear, 2 worse. D divided by the headroom (the true landscape minus the alfak build) ranges from -1.21 to 0.960 against alfak-dev and from -1.03 to 0.640 against alfak-main (cells, column `ratio`). So in no cell does KARST close the whole gap.

### 3.4 Against the references
Entries are cells `better / unclear / worse` for the first member of the pair.

| Pair | Measure | KARST, A | KARST, B | KARST, C | alfak-dev, A | alfak-dev, B | alfak-dev, C | alfak-main, A | alfak-main, B | alfak-main, C |
|---|---|---|---|---|---|---|---|---|---|---|
| method - no change | change correlation | 21 / 3 / 1 | 15 / 8 / 1 | 11 / 11 / 1 | 21 / 4 / 0 | 22 / 2 / 0 | 20 / 3 / 0 | 17 / 2 / 0 | 19 / 3 / 0 | 17 / 5 / 0 |
| method - no change | cosine similarity | 12 / 11 / 2 | 16 / 6 / 2 | 14 / 7 / 2 | 0 / 12 / 13 | 3 / 12 / 9 | 0 / 9 / 14 | 1 / 12 / 6 | 5 / 11 / 6 | 0 / 10 / 12 |
| method - no change | log score | 16 / 7 / 2 | 17 / 7 / 0 | 13 / 9 / 1 | 0 / 11 / 14 | 5 / 12 / 7 | 0 / 14 / 9 | 0 / 13 / 6 | 8 / 10 / 4 | 0 / 13 / 9 |
| method - flat landscape | change correlation | 0 / 7 / 18 | 0 / 17 / 7 | 0 / 16 / 7 | 0 / 5 / 20 | 3 / 15 / 6 | 0 / 11 / 12 | 0 / 2 / 17 | 2 / 16 / 4 | 1 / 13 / 8 |
| method - flat landscape | cosine similarity | 12 / 11 / 2 | 16 / 6 / 2 | 14 / 7 / 2 | 0 / 12 / 13 | 3 / 12 / 9 | 0 / 9 / 14 | 1 / 12 / 6 | 5 / 11 / 6 | 0 / 10 / 12 |
| method - flat landscape | log score | 0 / 13 / 12 | 0 / 16 / 8 | 0 / 6 / 17 | 0 / 2 / 23 | 1 / 7 / 16 | 0 / 2 / 21 | 0 / 2 / 17 | 2 / 8 / 12 | 0 / 2 / 20 |
| true landscape - method | change correlation | 24 / 1 / 0 | 24 / 0 / 0 | 23 / 0 / 0 | 24 / 1 / 0 | 24 / 0 / 0 | 23 / 0 / 0 | 19 / 0 / 0 | 22 / 0 / 0 | 21 / 1 / 0 |
| true landscape - method | cosine similarity | 24 / 1 / 0 | 24 / 0 / 0 | 23 / 0 / 0 | 25 / 0 / 0 | 24 / 0 / 0 | 23 / 0 / 0 | 19 / 0 / 0 | 22 / 0 / 0 | 22 / 0 / 0 |
| true landscape - method | log score | 25 / 0 / 0 | 24 / 0 / 0 | 23 / 0 / 0 | 25 / 0 / 0 | 24 / 0 / 0 | 23 / 0 / 0 | 19 / 0 / 0 | 22 / 0 / 0 | 22 / 0 / 0 |

Source: cells, family `R`, pairs `R-NC:*`, `R-N:*`, `R-T:*`.

- KARST beats "no change" on cosine similarity and the log score in many cells; both alfak builds are more often worse than "no change" than better on these two (summed over the cases). No method often beats the flat landscape on the log score: KARST in 0 cells (35 unclear, 37 worse), alfak-dev in 1 (60 worse of 72), alfak-main in 2 (49 worse of 63).
- **Two results are one:** the flat landscape and "no change" give almost the same cosine similarity (KARST's two D differ by at most 0.0036), so beating both on it is not two findings. In no cell is KARST better than the flat landscape on two of the three primaries.
- A possible reason, not tested: KARST's forecast covers less of the true population than the flat one in all 53 cells where both rest on the same number of populations (levels, `coverage`).
- **The gap to the true landscape also holds the rate.** In the default arm the true-landscape forecast runs at the generating rate and KARST at 5e-5. Where the rates are equal the gap stands: the true landscape is better on all three primaries in 21 of 21 cells at r1 and in 51 of 51 in the oracle arm.
- By rate, KARST against "no change" on cosine similarity: 17 of 21 cells better at r1, 15 of 18 at lit1, 9 of 18 at lit2, **0 of 14 at lit3** (3 worse) (cells, `R-NC:K`). Against the flat landscape the log score is worse in 14 of 14 at lit3.

**Position** on the log score (0 = flat landscape, 1 = true landscape). In the default arm KARST ranges from -0.804 to 0.0297 (A), -0.541 to 0.251 (B) and -0.995 to -0.017 (C), over 19, 22 and 22 cells. Its interval is never above 0, and it is below 0 in 8, 6 and 14 cells. alfak is above 0 in two cells of case B at r1: M-G global (alfak-dev 0.546 [0.346, 0.804], alfak-main 0.577 [0.342, 0.816]) and M-F (0.155 [0.084, 0.314], 0.128 [0.0426, 0.285]). Source: position, `points = pooled`, columns `pos`, `pos_low`, `pos_high`. ![position, case B](TRJ_fig/fig4_caseB.png)

### 3.5 Over the trajectory points
- KARST's lead on cosine similarity narrows with time. In case A against alfak-main it is better in 14 of 19 cells at tp3 and in 3 of 19 at tp8; against alfak-dev in 19 of 25 and 11 of 25. In case C it narrows less (alfak-main: 18 of 22 at tp5, 14 of 22 at tp8).
- The log score in case A follows the same course (alfak-main: 15 of 19 at tp3, 7 of 19 at tp8). In cases B and C the counts change little. The change correlation in case B gets worse against alfak-dev: 6 cells worse at tp5, 10 at tp8.
- All methods lose similarity with time. Example, M-G patchy, case B, lit1, median cosine similarity of KARST: 0.947, 0.807, 0.549, 0.337 at tp5 to tp8; true landscape 0.989, 0.933, 0.766, 0.715.

Source: cells, `role = beside`, family `M`, `points = tp3` to `tp8`; levels_tp, `measure = cosine_pred`. ![course, case B](TRJ_fig/fig1_cosine_pred_caseB.png)

**Reading figures 1 and 3.** Each line is taken over the populations where that member can be scored. At lit3 and lit4 these differ. For M-D at lit3 in case B the figure shows KARST above the true landscape (pooled cosine similarity 0.559 against 0.31), but KARST rests on 23 populations and the true landscape on 60 (levels, `n_units`). On the same populations the true landscape is better: D = 0.24 [0.0103, 0.315] (cells, `R-T:K`). A gap between two lines is not a paired comparison.

### 3.6 Measures beside
Cells `better / unclear / worse` for KARST (35 per column). For distances, angle and `ratio` the sign is already turned, so better means a smaller distance or a ratio nearer 1. Target (ii) = the 220 cells of the day, (iii) = the whole true population; the others use the 640-cell draw (i).

| Measure | dev, A | dev, B | dev, C | main, A | main, B | main, C |
|---|---|---|---|---|---|---|
| frequency correlation, Pearson | 20 / 5 / 0 | 17 / 7 / 0 | 21 / 2 / 0 | 11 / 8 / 0 | 11 / 11 / 0 | 18 / 4 / 0 |
| frequency correlation, Spearman | 10 / 12 / 3 | 15 / 9 / 0 | 15 / 8 / 0 | 4 / 15 / 0 | 9 / 11 / 2 | 10 / 12 / 0 |
| overlap | 18 / 7 / 0 | 17 / 7 / 0 | 20 / 3 / 0 | 15 / 4 / 0 | 12 / 10 / 0 | 17 / 5 / 0 |
| Euclidean distance | 19 / 6 / 0 | 18 / 6 / 0 | 21 / 2 / 0 | 14 / 5 / 0 | 14 / 8 / 0 | 19 / 3 / 0 |
| Wasserstein distance | 20 / 5 / 0 | 19 / 5 / 0 | 21 / 2 / 0 | 15 / 4 / 0 | 14 / 8 / 0 | 20 / 2 / 0 |
| angle of the change of the mean karyotype | 11 / 14 / 0 | 6 / 18 / 0 | 11 / 12 / 0 | 9 / 10 / 0 | 4 / 17 / 1 | 9 / 13 / 0 |
| distance moved, forecast / observed (`ratio`) | 1 / 18 / 6 | 3 / 14 / 7 | 3 / 13 / 7 | 0 / 14 / 5 | 0 / 15 / 7 | 0 / 12 / 10 |
| win against "no change", cosine | 14 / 11 / 0 | 12 / 12 / 0 | 14 / 9 / 0 | 8 / 11 / 0 | 7 / 15 / 0 | 16 / 6 / 0 |
| win, overlap | 14 / 11 / 0 | 8 / 16 / 0 | 11 / 12 / 0 | 8 / 11 / 0 | 5 / 17 / 0 | 12 / 10 / 0 |
| win, Euclidean | 12 / 13 / 0 | 9 / 15 / 0 | 11 / 12 / 0 | 9 / 10 / 0 | 6 / 16 / 0 | 12 / 10 / 0 |
| win, Wasserstein | 14 / 11 / 0 | 10 / 14 / 0 | 14 / 9 / 0 | 11 / 8 / 0 | 8 / 14 / 0 | 13 / 9 / 0 |
| change correlation, target (ii) | 8 / 13 / 4 | 0 / 20 / 4 | 0 / 18 / 5 | 8 / 11 / 0 | 0 / 19 / 3 | 0 / 21 / 1 |
| change correlation, target (iii) | 6 / 16 / 3 | 0 / 20 / 4 | 0 / 18 / 5 | 7 / 12 / 0 | 0 / 19 / 3 | 0 / 21 / 1 |
| cosine similarity, target (ii) | 20 / 5 / 0 | 17 / 7 / 0 | 21 / 2 / 0 | 13 / 6 / 0 | 10 / 12 / 0 | 18 / 4 / 0 |
| cosine similarity, target (iii) | 23 / 2 / 0 | 18 / 6 / 0 | 21 / 2 / 0 | 11 / 8 / 0 | 11 / 11 / 0 | 18 / 4 / 0 |
| log score on the 220 cells, target (ii) | 17 / 8 / 0 | 12 / 12 / 0 | 14 / 9 / 0 | 12 / 7 / 0 | 8 / 12 / 2 | 16 / 6 / 0 |

Source: beside, `analysis = 1`, column `label`; the agreement counts below join it with cells by pair, case, type and rate (135 evaluable cells).

- **They side with the cosine similarity.** Same label as the cosine similarity: Pearson frequency correlation 130 of 135 cells, overlap 123, Euclidean and Wasserstein distance 113 each, never the opposite label. Against the change correlation these four have the opposite label in 15 to 17 cells. In the 20 cells where KARST is worse on the change correlation, they are better in 15 to 17 and worse in none.
- **This is not further evidence.** All these measures compare the same forecast with the same target. The Pearson frequency correlation even differs from the cosine similarity only by a term 1/N (N = number of karyotypes).
- **Spearman frequency correlation:** weaker, 63 better, 67 unclear, 5 worse; against the whole true population 14 are worse (lit2 and lit3).
- **Angle:** 50 better, 84 unclear, 1 worse. The mean karyotype moves in a better direction with KARST in more cells than the change correlation (15 better, 20 worse) suggests.
- **Distance moved (`ratio`) contradicts the lead:** 7 better, 86 unclear, 42 worse (17 of the 42 at r1). So in these cells the distance alfak's forecast moves is nearer to the observed one. Whether KARST moves too little or too far stays open: note 6.5 promises the plain median of `ratio` per member, but no table holds it. The **Fig. 2d rank correlation**, which asks only whether populations that moved further are also forecast to move further, is better in 42 of 79 cells and worse in none (fig2d, target (i), `pooled`).
- **Wins against "no change":** 258 better, 282 unclear, none worse over the four measures.
- **Other targets:** with (ii) or (iii) each primary keeps its label in 125 to 130 of 135 cells and is never reversed.
- **The two simulators** (cells, `generator`; includes the pooled lit1-3 rows): KARST is worse on the cosine similarity in no cell of either, and on the log score in 1 (`abm_karst`) and 2 (`abm_alfak`).

## 4. Analysis 2: the fitted landscape against the truth

### 4.1 Paired differences
**Relative RMSE.** First line of each entry: observed karyotypes (distance 0). Second line: one step away (distance 1).

| Type | Rate | dev, A | dev, B | dev, C | main, A | main, B | main, C |
|---|---|---|---|---|---|---|---|
| M-G controls | r1 | B 0.584 [0.156, 1.68]<br>B 0.943 [0.314, 1.45] | U 0.0294 [-0.0781, 0.225]<br>B 0.264 [0.0467, 0.418] | B 1.01 [0.277, 3.28]<br>B 0.975 [0.571, 3.1] | B 0.319 [0.059, 0.922]<br>U 0.228 [-0.158, 0.494] | U -0.124 [-0.209, 0.0223]<br>U -0.0408 [-0.169, 0.0152] | U 0.241 [-0.0321, 1.05]<br>U 0.386 [-0.0656, 0.722] |
| M-G controls | lit1 | B 0.432 [0.277, 0.648]<br>B 0.583 [0.438, 0.903] | B 0.293 [0.0953, 0.413]<br>B 0.432 [0.282, 0.526] | B 0.508 [0.145, 0.845]<br>B 0.573 [0.401, 0.949] | B 0.318 [0.115, 0.362]<br>B 0.311 [0.0958, 0.371] | B 0.221 [0.037, 0.264]<br>B 0.211 [0.086, 0.395] | B 0.508 [0.299, 1.73]<br>B 0.468 [0.00862, 1.12] |
| M-G controls | lit2 | U 0.257 [-0.228, 1.39]<br>B 0.164 [0.0524, 0.778] | U 0.141 [-0.135, 0.328]<br>B 0.217 [0.151, 0.564] | B 0.249 [0.085, 152]<br>B 0.431 [0.217, 137] | U 0.342 [-0.128, 0.737]<br>U 0.185 [-0.25, 0.775] | U 0.0254 [-0.166, 0.192]<br>B 0.125 [0.0372, 0.194] | B 0.959 [0.0971, 533]<br>B 1.06 [0.164, 411] |
| M-G controls | lit3 | B 0.0576 [0.012, 0.55]<br>U -0.116 [-3.35, 0.119] | - | - | - | - | - |
| M-G global | r1 | B 3.05 [2.04, 4.13]<br>B 1.15 [0.978, 1.75] | U 0.131 [-0.0719, 0.335]<br>B 0.476 [0.246, 0.515] | U 0.904 [-0.423, 6.65]<br>B 1 [0.193, 5.89] | - | U 0.0414 [-0.135, 0.253]<br>B 0.352 [0.161, 0.493] | U 0.396 [-0.648, 41.9]<br>U 0.467 [-0.0383, 39] |
| M-G global | lit1 | B 1.34 [0.315, 3.53]<br>B 0.837 [0.512, 1.88] | B 0.474 [0.351, 0.566]<br>B 0.594 [0.494, 0.618] | B 0.546 [0.457, 1.62]<br>B 0.668 [0.56, 1.25] | - | B 0.418 [0.31, 0.448]<br>B 0.477 [0.431, 0.551] | B 0.426 [0.259, 0.569]<br>B 0.553 [0.421, 0.563] |
| M-G global | lit2 | B 0.112 [0.0367, 0.243]<br>B 0.0739 [0.0425, 0.25] | B 0.264 [0.196, 0.314]<br>B 0.301 [0.237, 0.405] | B 0.438 [0.352, 0.835]<br>B 0.454 [0.367, 0.772] | U 0.0161 [-0.111, 0.147]<br>U -0.0523 [-0.171, 0.0457] | U 0.152 [-0.0637, 0.235]<br>U 0.14 [-0.0408, 0.235] | B 0.312 [0.237, 1.86]<br>B 0.267 [0.154, 1.36] |
| M-G global | lit3 | B 0.92 [0.0822, 6.04]<br>B 0.575 [0.0806, 3.3] | B 0.0717 [0.0517, 0.196]<br>U 0.014 [-0.0869, 0.178] | B 3.57 [1.08, 437]<br>B 2.55 [0.709, 342] | U -0.0482 [-0.152, 0.689]<br>U -0.0377 [-0.147, 0.213] | U -0.0191 [-0.0517, 0.0673]<br>U -0.0189 [-0.0502, 0.0833] | B 28.6 [0.225, 1.37e+03]<br>B 19.7 [0.137, 1.23e+03] |
| M-G patchy | r1 | B 0.684 [0.406, 1.11]<br>B 0.639 [0.503, 0.928] | B 0.0653 [0.0312, 0.21]<br>B 0.379 [0.313, 0.444] | B 0.844 [0.296, 1.6]<br>B 0.629 [0.491, 1.57] | B 0.195 [0.0478, 0.4]<br>B 0.349 [0.213, 0.435] | U 0.0131 [-0.0687, 0.121]<br>B 0.277 [0.194, 0.321] | B 0.252 [0.139, 0.756]<br>B 0.465 [0.297, 0.819] |
| M-G patchy | lit1 | B 0.682 [0.536, 0.799]<br>B 0.674 [0.614, 0.983] | B 0.347 [0.246, 0.417]<br>B 0.525 [0.427, 0.568] | B 1.11 [0.759, 1.54]<br>B 0.936 [0.728, 1.53] | B 0.436 [0.289, 0.55]<br>B 0.402 [0.348, 0.473] | B 0.197 [0.0754, 0.287]<br>B 0.297 [0.236, 0.386] | B 1.32 [0.693, 2.75]<br>B 1.06 [0.649, 2.65] |
| M-G patchy | lit2 | B 0.37 [0.265, 0.626]<br>B 0.397 [0.223, 0.448] | B 0.139 [0.126, 0.212]<br>B 0.282 [0.216, 0.358] | B 1.4 [0.48, 38.3]<br>B 1.54 [0.543, 30.3] | B 0.313 [0.135, 0.562]<br>B 0.124 [0.0583, 0.291] | U 0.026 [-0.0272, 0.132]<br>B 0.115 [0.041, 0.182] | B 37 [0.511, 612]<br>B 28.5 [0.436, 427] |
| M-G patchy | lit3 | B 0.845 [0.433, 5.02]<br>B 0.4 [0.00179, 2.98] | B 0.0942 [0.0527, 4.83]<br>B 0.249 [0.0909, 3.59] | B 1.07 [0.0981, 200]<br>B 0.632 [0.153, 156] | B 1.18 [0.0486, 27.6]<br>B 0.767 [0.0294, 15.7] | B 0.0943 [0.02, 3.75]<br>B 0.0881 [0.0291, 2.25] | B 4.41 [0.229, 441]<br>B 2.74 [0.165, 353] |
| M-G variants | r1 | B 0.618 [0.135, 4.78]<br>B 0.857 [0.26, 1.7] | B 0.323 [0.17, 1.14]<br>B 0.509 [0.346, 0.787] | U 0.206 [-0.121, 0.812]<br>B 0.49 [0.201, 0.858] | - | B 0.202 [0.0631, 0.321]<br>B 0.323 [0.158, 0.456] | U 0.0802 [-0.185, 0.385]<br>B 0.405 [0.167, 0.549] |
| M-G variants | lit1 | U 0.337 [-0.185, 2.12]<br>B 0.634 [0.142, 1.42] | B 0.345 [0.188, 0.385]<br>B 0.458 [0.385, 0.627] | B 0.544 [0.163, 3.53]<br>B 0.807 [0.426, 3.4] | U 0.151 [-0.11, 0.704]<br>B 0.353 [0.0951, 0.615] | B 0.234 [0.16, 0.294]<br>B 0.327 [0.297, 0.418] | B 0.362 [0.264, 3.28]<br>B 0.511 [0.31, 2.62] |
| M-G variants | lit2 | U 0.328 [-0.00437, 1.39]<br>B 0.275 [0.0296, 1.15] | U 0.111 [-0.152, 0.238]<br>B 0.281 [0.199, 0.396] | B 0.44 [0.104, 3.09]<br>B 0.495 [0.324, 2.96] | U 0.446 [-0.00951, 3.04]<br>U 0.19 [-0.042, 1.83] | U -0.00223 [-0.0716, 0.224]<br>B 0.163 [0.0447, 0.352] | B 0.482 [0.228, 4.18]<br>B 0.499 [0.269, 2.75] |
| M-G variants | lit3 | B 2.58 [0.278, 4.45]<br>U 1.92 [-0.178, 3.13] | - | - | - | - | - |
| M-F | r1 | B 1.85 [0.972, 3.12]<br>B 1.06 [0.773, 1.48] | B 0.157 [0.0672, 0.248]<br>B 0.313 [0.214, 0.443] | B 0.676 [0.3, 1.03]<br>B 0.654 [0.417, 0.927] | B 0.304 [0.096, 0.673]<br>B 0.368 [0.127, 0.487] | U 0.00959 [-0.128, 0.137]<br>U 0.218 [-0.018, 0.301] | B 0.344 [0.126, 0.712]<br>B 0.312 [0.207, 0.453] |
| M-F | lit1 | B 2.69 [1.02, 5.49]<br>B 1.62 [1.07, 2.5] | B 0.47 [0.346, 0.639]<br>B 0.586 [0.543, 0.714] | B 1.43 [0.902, 3.87]<br>B 1.22 [0.972, 2.04] | B 0.479 [0.372, 0.747]<br>B 0.438 [0.347, 0.603] | B 0.398 [0.158, 0.47]<br>B 0.426 [0.346, 0.553] | B 1.03 [0.612, 146]<br>B 0.938 [0.661, 50.4] |
| M-F | lit2 | B 0.607 [0.312, 1.86]<br>B 0.507 [0.202, 0.758] | B 0.271 [0.235, 0.317]<br>B 0.4 [0.301, 0.416] | B 1.59 [0.533, 40.3]<br>B 0.78 [0.377, 37.3] | U 0.335 [-0.109, 3.32]<br>U 0.0734 [-0.0917, 2.55] | B 0.135 [0.0834, 0.376]<br>B 0.212 [0.14, 0.273] | B 6.73 [0.321, 41]<br>B 6 [0.248, 47.5] |
| M-F | lit3 | B 2.43 [0.217, 6.08]<br>B 1.5 [0.0955, 3.79] | B 0.121 [0.0262, 0.318]<br>U -0.0338 [-0.131, 0.195] | B 2.68 [1.84, 96.5]<br>B 1.73 [0.744, 75.2] | U 0.204 [-0.00107, 21.8]<br>U 0.0845 [-0.0528, 20.7] | U -0.0598 [-0.0904, 9.18]<br>U -0.0911 [-0.167, 6.77] | B 5.29 [0.0475, 228]<br>U 3.48 [-0.0256, 158] |
| M-F | lit4 | - | U 0.0563 [-0.0517, 0.389]<br>U -0.0304 [-0.2, 0.0652] | - | - | - | - |
| M-D | r1 | B 1.63 [0.795, 3.71]<br>B 1.15 [0.644, 2.48] | B 0.489 [0.194, 1.07]<br>B 0.594 [0.379, 1.08] | B 1.88 [0.456, 28.3]<br>B 1.54 [0.69, 25.4] | B 0.739 [0.282, 4.24]<br>B 0.37 [0.232, 4.05] | B 0.337 [0.0852, 0.833]<br>B 0.34 [0.151, 0.908] | B 24.5 [0.605, 272]<br>B 16.3 [0.716, 202] |
| M-D | lit1 | B 4.87 [0.537, 12.1]<br>B 4.54 [0.516, 12] | B 1.57 [0.578, 13.3]<br>B 1.31 [0.605, 13.1] | B 31.2 [4.21, 220]<br>B 23.9 [5.37, 167] | B 5.57 [0.292, 21]<br>B 4.45 [0.311, 19.1] | B 1.44 [0.274, 11.1]<br>B 1.21 [0.2, 10.8] | B 91.2 [6.33, 358]<br>B 82.6 [8.78, 261] |
| M-D | lit2 | B 14.1 [0.786, 25.6]<br>B 8.48 [0.51, 22.8] | B 5.33 [0.396, 16.6]<br>B 5.2 [0.364, 15.7] | B 340 [197, 417]<br>B 301 [211, 421] | B 16.5 [1.28, 18.7]<br>B 13.2 [0.484, 20.4] | B 10.4 [0.491, 19.7]<br>B 7.72 [0.287, 23.3] | B 536 [275, 689]<br>B 341 [275, 603] |
| M-D | lit3 | B 10.4 [0.148, 47.7]<br>U 10.5 [-0.725, 41.1] | U 0.12 [-0.0456, 19.5]<br>U 0.083 [-0.032, 17.6] | B 90.1 [0.221, 200]<br>B 86.8 [0.113, 204] | B 8.92 [0.0442, 346]<br>U 9.82 [-0.0145, 264] | U 0.16 [-0.0162, 11.2]<br>U 0.0674 [-0.0639, 10.2] | B 197 [0.35, 698]<br>B 191 [0.377, 654] |

Source: cells, `role = main`, `measure = rmse_rel_zero_d0`, `rmse_rel_zero_d1`, supports `dev` and `main`. ![distance 0](TRJ_fig/fig2_rmse_rel_zero_d0.png) ![distance 1](TRJ_fig/fig2_rmse_rel_zero_d1.png)

**Sign accuracy**

| Type | Rate | dev, A | dev, B | dev, C | main, A | main, B | main, C |
|---|---|---|---|---|---|---|---|
| M-G controls | r1 | B 0.145 [0.0449, 0.211] | B 0.127 [0.101, 0.255] | B 0.106 [0.0321, 0.184] | U 0.0196 [-0.0734, 0.0685] | U -0.0192 [-0.0574, 0.0359] | U 0.00456 [-0.0322, 0.0476] |
| M-G controls | lit1 | B 0.171 [0.124, 0.248] | B 0.249 [0.175, 0.303] | B 0.201 [0.155, 0.27] | U 0.0747 [-0.000251, 0.107] | B 0.0495 [0.0265, 0.0853] | B 0.104 [0.0563, 0.113] |
| M-G controls | lit2 | U -0.0402 [-0.06, 0.149] | U 0.126 [-0.0619, 0.291] | U 0.135 [-0.0645, 0.207] | U -0.122 [-0.198, 0.0679] | U -0.0038 [-0.0491, 0.106] | B 0.117 [0.00734, 0.168] |
| M-G controls | lit3 | U -0.0366 [-0.264, 0.00929] | - | - | - | - | - |
| M-G global | r1 | B 0.205 [0.162, 0.265] | B 0.365 [0.273, 0.379] | B 0.299 [0.241, 0.362] | - | B 0.216 [0.141, 0.277] | B 0.113 [0.0422, 0.17] |
| M-G global | lit1 | B 0.304 [0.244, 0.443] | B 0.362 [0.27, 0.444] | B 0.354 [0.302, 0.453] | - | B 0.228 [0.189, 0.274] | B 0.192 [0.182, 0.217] |
| M-G global | lit2 | U 0.0878 [-0.00226, 0.286] | B 0.274 [0.208, 0.32] | B 0.183 [0.0916, 0.353] | U -0.0813 [-0.238, 0.024] | U 0.149 [-0.0698, 0.197] | B 0.148 [0.0549, 0.203] |
| M-G global | lit3 | **W** -0.163 [-0.226, -0.0246] | U -0.0411 [-0.0944, 0.0488] | U -0.157 [-0.251, 0.0269] | **W** -0.283 [-0.322, -0.168] | **W** -0.0949 [-0.119, -0.0336] | U -0.0784 [-0.3, 0.0358] |
| M-G patchy | r1 | B 0.192 [0.123, 0.222] | B 0.218 [0.185, 0.239] | B 0.184 [0.159, 0.212] | B 0.0397 [0.0117, 0.0706] | B 0.0704 [0.0537, 0.0882] | B 0.063 [0.0193, 0.0916] |
| M-G patchy | lit1 | B 0.203 [0.161, 0.26] | B 0.243 [0.203, 0.28] | B 0.198 [0.158, 0.253] | B 0.0742 [0.042, 0.0857] | B 0.0828 [0.053, 0.112] | B 0.103 [0.0806, 0.132] |
| M-G patchy | lit2 | B 0.0317 [0.0167, 0.0621] | B 0.164 [0.134, 0.213] | B 0.133 [0.0876, 0.164] | **W** -0.113 [-0.147, -0.0677] | B 0.0279 [0.00504, 0.0536] | B 0.0921 [0.0489, 0.12] |
| M-G patchy | lit3 | **W** -0.192 [-0.234, -0.157] | U -0.0248 [-0.17, 0.129] | U -0.0344 [-0.188, 0.0668] | **W** -0.267 [-0.281, -0.22] | U -0.0592 [-0.0974, 0.000858] | **W** -0.036 [-0.107, -0.00141] |
| M-G variants | r1 | B 0.158 [0.028, 0.26] | B 0.281 [0.227, 0.303] | B 0.182 [0.144, 0.256] | - | B 0.0687 [0.0364, 0.132] | B 0.0824 [0.0292, 0.136] |
| M-G variants | lit1 | B 0.208 [0.136, 0.264] | B 0.272 [0.194, 0.297] | B 0.26 [0.18, 0.268] | B 0.0803 [0.0189, 0.133] | B 0.107 [0.0835, 0.151] | B 0.136 [0.0903, 0.158] |
| M-G variants | lit2 | B 0.0587 [0.00914, 0.216] | B 0.138 [0.0905, 0.318] | B 0.157 [0.00743, 0.281] | U -0.0387 [-0.138, 0.144] | B 0.0689 [0.0239, 0.144] | B 0.121 [0.0722, 0.221] |
| M-G variants | lit3 | **W** -0.167 [-0.237, -0.0829] | - | - | - | - | - |
| M-F | r1 | B 0.307 [0.27, 0.342] | B 0.381 [0.322, 0.444] | B 0.324 [0.239, 0.382] | B 0.141 [0.0383, 0.274] | B 0.201 [0.122, 0.265] | B 0.14 [0.0921, 0.226] |
| M-F | lit1 | B 0.39 [0.334, 0.424] | B 0.458 [0.38, 0.483] | B 0.392 [0.363, 0.483] | B 0.196 [0.104, 0.208] | B 0.212 [0.18, 0.38] | B 0.236 [0.18, 0.361] |
| M-F | lit2 | U 0.0451 [-0.0256, 0.0925] | B 0.344 [0.264, 0.424] | B 0.295 [0.187, 0.362] | **W** -0.133 [-0.208, -0.0437] | U 0.086 [-0.00987, 0.202] | B 0.131 [0.0639, 0.178] |
| M-F | lit3 | **W** -0.191 [-0.344, -0.121] | U -0.0922 [-0.211, 0.0948] | U -0.103 [-0.299, 0.0735] | **W** -0.236 [-0.298, -0.173] | **W** -0.146 [-0.21, -0.119] | U -0.071 [-0.221, 0.0216] |
| M-F | lit4 | - | **W** -0.306 [-0.371, -0.273] | - | - | - | - |
| M-D | r1 | B 0.146 [0.0813, 0.172] | B 0.167 [0.0823, 0.222] | B 0.13 [0.0998, 0.191] | U 0.0215 [-0.00503, 0.0693] | U 0.0288 [-0.0208, 0.0649] | U 0.0515 [-0.0194, 0.0796] |
| M-D | lit1 | B 0.201 [0.118, 0.261] | B 0.232 [0.163, 0.262] | B 0.172 [0.0429, 0.248] | U 0.0978 [-0.00559, 0.12] | U 0.0769 [-0.0161, 0.119] | B 0.107 [0.0127, 0.16] |
| M-D | lit2 | U -0.0537 [-0.071, 0.0186] | U 0.0291 [-0.0254, 0.0766] | U 0.0207 [-0.0408, 0.0428] | **W** -0.136 [-0.186, -0.0406] | **W** -0.0115 [-0.0527, -0.00316] | B 0.0247 [0.0072, 0.0376] |
| M-D | lit3 | **W** -0.135 [-0.228, -0.103] | U 0.0527 [-0.0236, 0.0944] | B 0.0649 [0.00378, 0.163] | **W** -0.136 [-0.245, -0.076] | U 0.0189 [-0.0179, 0.0446] | U 0.0603 [-0.0387, 0.0835] |

Source: as above, `measure = sign_acc_01`. ![sign accuracy](TRJ_fig/fig2_sign_acc_01.png)

- Relative RMSE: 100 (d0) and 108 (d1) of 132 evaluable cells better, 32 and 24 unclear, none worse. Some differences are very large (up to 536, M-D in case C). There the relative RMSE of alfak reaches the hundreds (levels, case C, lit2: alfak-dev 341, alfak-main 562), while KARST's is 0.882. Such a D says that alfak's values are far off, not that KARST's are very good.
- Sign accuracy: 79 better, 36 unclear, 17 worse. At r1 and lit1 60 of 69 cells are better and none is worse. At lit3 1 of 26 is better and 12 are worse.

### 4.2 KARST by itself
Median level; `v` = interval below the reference value, `^` = interval above it. The reference is 1 for the relative RMSE (d0, d1; lower is better) and 0.5 for sign accuracy (higher is better).

| Type | Rate | d0, A | d0, B | d0, C | d1, A | d1, B | d1, C | sign, A | sign, B | sign, C |
|---|---|---|---|---|---|---|---|---|---|---|
| M-G controls | r1 | 0.703 v | 0.651 v | 0.684 v | 0.971 | 0.795 v | 0.829 v | 0.743 ^ | 0.751 ^ | 0.751 ^ |
| M-G controls | lit1 | 0.728 v | 0.626 v | 0.671 v | 0.686 v | 0.619 v | 0.673 v | 0.742 ^ | 0.763 ^ | 0.764 ^ |
| M-G controls | lit2 | 0.914 v | 0.813 v | 0.819 v | 1.03 | 0.742 v | 0.82 v | 0.539 ^ | 0.653 ^ | 0.656 ^ |
| M-G controls | lit3 | 1.04 | 0.989 | 0.988 | 2.51 ^ | 1.21 | 1.13 | 0.354 v | 0.61 | 0.603 |
| M-G controls | lit4 | 1 | 1.29 ^ | 1 | 3 ^ | 1.38 ^ | 1.37 ^ | 0.577 | 0.613 ^ | 0.624 ^ |
| M-G global | r1 | 0.992 | 0.771 | 1.03 | 0.671 v | 0.633 v | 0.704 v | 0.77 ^ | 0.767 ^ | 0.767 ^ |
| M-G global | lit1 | 0.728 v | 0.597 v | 0.616 v | 0.606 v | 0.537 v | 0.539 v | 0.775 ^ | 0.779 ^ | 0.779 ^ |
| M-G global | lit2 | 0.991 | 0.822 v | 0.817 v | 1.07 | 0.802 v | 0.825 v | 0.519 | 0.72 ^ | 0.721 ^ |
| M-G global | lit3 | 1.1 ^ | 1.03 | 1.02 | 1.22 ^ | 1.16 ^ | 1.19 ^ | 0.321 v | 0.384 v | 0.374 v |
| M-G global | lit4 | 1.02 ^ | - | - | 6.6 ^ | - | - | 0.585 | - | - |
| M-G patchy | r1 | 0.893 | 0.762 v | 0.836 v | 0.85 | 0.781 v | 0.822 v | 0.696 ^ | 0.701 ^ | 0.707 ^ |
| M-G patchy | lit1 | 0.777 v | 0.676 v | 0.734 v | 0.763 v | 0.691 v | 0.743 v | 0.711 ^ | 0.719 ^ | 0.721 ^ |
| M-G patchy | lit2 | 0.938 v | 0.828 v | 0.854 v | 1.04 | 0.829 v | 0.865 v | 0.5 | 0.65 ^ | 0.649 ^ |
| M-G patchy | lit3 | 1.02 | 0.969 v | 0.962 v | 1.42 ^ | 0.955 v | 0.947 v | 0.335 v | 0.477 | 0.469 |
| M-G patchy | lit4 | 0.982 | 2.01 ^ | 0.965 v | 1.98 ^ | 1.45 ^ | 1.85 ^ | 0.643 ^ | 0.633 ^ | 0.656 ^ |
| M-G variants | r1 | 0.923 | 0.771 v | 0.826 | 0.858 | 0.744 | 0.801 | 0.705 ^ | 0.71 ^ | 0.71 ^ |
| M-G variants | lit1 | 0.788 v | 0.718 v | 0.787 v | 0.787 v | 0.698 v | 0.738 v | 0.687 ^ | 0.702 ^ | 0.708 ^ |
| M-G variants | lit2 | 0.968 | 0.831 v | 0.82 v | 0.989 | 0.81 v | 0.841 v | 0.584 | 0.648 ^ | 0.638 ^ |
| M-G variants | lit3 | 1.02 | 0.944 | 0.954 v | 1.39 ^ | 0.941 | 0.955 | 0.358 v | 0.388 | 0.374 |
| M-F | r1 | 1.16 | 0.864 v | 0.882 | 1.02 | 0.884 | 0.962 | 0.865 ^ | 0.857 ^ | 0.845 ^ |
| M-F | lit1 | 0.665 v | 0.61 v | 0.67 v | 0.626 v | 0.581 v | 0.637 v | 0.876 ^ | 0.875 ^ | 0.887 ^ |
| M-F | lit2 | 1.03 | 0.87 v | 0.854 v | 1.17 ^ | 0.856 v | 0.875 v | 0.489 | 0.734 ^ | 0.736 ^ |
| M-F | lit3 | 1.12 ^ | 1.05 ^ | 1.06 | 1.36 ^ | 1.23 ^ | 1.25 ^ | 0.249 v | 0.321 v | 0.298 |
| M-F | lit4 | 1.07 ^ | 2.6 ^ | 1.03 | 3.55 ^ | 1.95 ^ | 2.64 ^ | 0.504 | 0.541 | 0.536 |
| M-D | r1 | 0.755 v | 0.666 v | 0.731 v | 0.79 v | 0.716 v | 0.709 v | 0.696 ^ | 0.692 ^ | 0.704 ^ |
| M-D | lit1 | 0.704 v | 0.676 v | 0.742 v | 0.726 v | 0.633 v | 0.678 v | 0.708 ^ | 0.709 ^ | 0.719 ^ |
| M-D | lit2 | 0.912 | 0.85 v | 0.882 v | 0.996 | 0.827 v | 0.855 v | 0.479 | 0.57 ^ | 0.564 ^ |
| M-D | lit3 | 1.04 | 0.971 | 0.977 | 1.45 ^ | 0.964 | 0.956 | 0.382 v | 0.548 ^ | 0.547 ^ |
| M-D | lit4 | 0.985 | 2.49 ^ | 0.972 | 2.23 ^ | 1.77 ^ | 2.33 ^ | 0.645 ^ | 0.634 ^ | 0.65 ^ |

Source: levels, `analysis = 2`, `member = K`, `support = record`, columns `median`, `low`, `high`. ![relative RMSE levels](TRJ_fig/fig3_rmse_rel_zero_d0_d1.png) ![sign accuracy levels](TRJ_fig/fig3_sign_acc_01.png)

- **alfak by itself.** At lit1 to lit3 the relative RMSE (both distances) is below 1 in 67 of 108 cells for KARST, 0 of 108 for alfak-dev and 6 of 94 for alfak-main. So part of KARST's lead is that alfak does not beat "no differences". The other side: alfak-main's sign accuracy is above 0.5 in 18 of 18 cells at lit2 and 9 of 12 at lit3, KARST's in 13 of 18 and 2 of 18.
- **Case A against B and C** is confounded: the span of the input and the last input day change together. On the common nodes KARST at lit2 is better in B and in C than in A on sign accuracy and at distance 1, in 6 of 6 types each (cells, `C-BA:K`, `C-CA:K`, `confounded = TRUE`).
- Levels are on each method's own nodes (`record`), the D of section 4.1 on the pair's common nodes.
- The best medians are about 0.54 to 0.6: the typical error is still more than half of that of predicting no differences.
- 0.5 is a simple mark, not a tested chance level. A predicted difference of exactly 0 counts as a wrong sign (note 7.4). Counting it as 1/2 changes one paired label (unclear to better) and none of the 17 worse ones (beside, `sign_acc_01_half`), so exact zeros do not explain where KARST is worse. The share of exact zeros that note 7.4 asks for (`zero_share_01`) is not in the tables.

### 4.3 How much of the landscape is compared
The main comparison uses karyotypes where both methods have a value.
Against **alfak-dev** this is all of the node table (median support share 1 at both distances in every evaluable cell).
- Against **alfak-main** it is less as the rate rises. Distance 1: 0.745 to 0.940 at r1, 0.682 to 0.931 at lit1, 0.300 to 0.623 at lit2, 0.117 to 0.292 at lit3. Distance 0: 0.381 to 0.747 at lit3. So the alfak-main columns answer a narrower question.

Source: cells, `role = main`, `support_share_d0`, `support_share_d1`.

**On the whole node table instead** (`label_record`; a missing value counts as 0, alfak-main with its reconstruction): against alfak-dev 1 of 207 evaluable labels changes; against alfak-main 13 of 189 change. Two unclear RMSE cells against alfak-main become worse there. The picture does not change.

### 4.4 Landscape measures beside
Cells `better / unclear / worse` for KARST. d0, d1, d2 = distance 0, 1, 2. "Edge" = pairs one copy apart. "Large-step slope" = how much of a large true fitness step is recovered (nearer 1 is better).

| Measure | dev, A | dev, B | dev, C | main, A | main, B | main, C |
|---|---|---|---|---|---|---|
| Pearson, d0 | 11 / 12 / 1 | 10 / 13 / 0 | 15 / 7 / 0 | 9 / 9 / 1 | 8 / 13 / 1 | 14 / 8 / 0 |
| Pearson, d1 | 12 / 12 / 0 | 9 / 12 / 2 | 14 / 8 / 0 | 10 / 8 / 1 | 5 / 16 / 1 | 12 / 10 / 0 |
| Pearson, d2 | 12 / 12 / 0 | 8 / 13 / 2 | 13 / 9 / 0 | 4 / 15 / 0 | 2 / 19 / 1 | 9 / 12 / 0 |
| Spearman, d0 | 13 / 11 / 0 | 8 / 12 / 3 | 14 / 8 / 0 | 8 / 10 / 1 | 2 / 16 / 4 | 12 / 10 / 0 |
| Spearman, d1 | 14 / 9 / 1 | 9 / 13 / 1 | 13 / 9 / 0 | 9 / 9 / 1 | 3 / 19 / 0 | 14 / 8 / 0 |
| Spearman, d2 | 13 / 11 / 0 | 10 / 12 / 1 | 16 / 6 / 0 | 8 / 11 / 0 | 1 / 21 / 0 | 7 / 14 / 0 |
| plain RMSE, d0 | 22 / 3 / 0 | 18 / 6 / 0 | 20 / 3 / 0 | 12 / 7 / 0 | 11 / 11 / 0 | 19 / 3 / 0 |
| plain RMSE, d1 | 21 / 4 / 0 | 20 / 4 / 0 | 23 / 0 / 0 | 11 / 8 / 0 | 16 / 6 / 0 | 19 / 3 / 0 |
| plain RMSE, d2 | 21 / 4 / 0 | 20 / 4 / 0 | 23 / 0 / 0 | 11 / 8 / 0 | 15 / 7 / 0 | 19 / 2 / 0 |
| relative RMSE, d2 | 20 / 4 / 0 | 19 / 4 / 0 | 22 / 0 / 0 | 10 / 9 / 0 | 15 / 7 / 0 | 19 / 2 / 0 |
| edge RMSE, d0 | 19 / 5 / 0 | 19 / 4 / 0 | 20 / 2 / 0 | 14 / 5 / 0 | 13 / 8 / 1 | 20 / 2 / 0 |
| edge RMSE, d1 | 16 / 8 / 0 | 19 / 4 / 0 | 22 / 0 / 0 | 12 / 7 / 0 | 14 / 7 / 1 | 21 / 1 / 0 |
| edge RMSE, d2 | 20 / 4 / 0 | 21 / 2 / 0 | 22 / 0 / 0 | 13 / 5 / 0 | 16 / 5 / 0 | 20 / 1 / 0 |
| edge sign accuracy, d0 | 12 / 11 / 1 | 17 / 6 / 0 | 14 / 8 / 0 | 4 / 10 / 5 | 14 / 8 / 0 | 14 / 7 / 1 |
| edge sign accuracy, d1 | 14 / 5 / 5 | 16 / 6 / 1 | 16 / 6 / 0 | 6 / 6 / 7 | 11 / 7 / 4 | 14 / 7 / 1 |
| edge sign accuracy, d2 | 13 / 6 / 5 | 19 / 3 / 1 | 19 / 2 / 1 | 8 / 6 / 4 | 16 / 5 / 0 | 16 / 5 / 0 |
| large-step slope, all | 10 / 9 / 5 | 17 / 3 / 2 | 16 / 6 / 0 | 7 / 8 / 4 | 11 / 8 / 3 | 9 / 13 / 0 |
| large-step slope, observed | 1 / 7 / 0 | 8 / 6 / 0 | 5 / 4 / 0 | 1 / 3 / 1 | 1 / 12 / 0 | 4 / 4 / 0 |
| large-step slope, unobserved | 10 / 9 / 5 | 16 / 4 / 2 | 17 / 5 / 0 | 7 / 8 / 4 | 11 / 8 / 3 | 10 / 12 / 0 |
| large-step slope, event | 2 / 2 / 0 | 3 / 1 / 0 | 3 / 1 / 0 | 1 / 3 / 0 | 1 / 3 / 0 | 3 / 1 / 0 |
| sign accuracy, exact zeros count 1/2 | 14 / 5 / 5 | 17 / 5 / 1 | 17 / 5 / 0 | 5 / 7 / 7 | 11 / 8 / 3 | 16 / 5 / 1 |

Source: beside, `analysis = 2`, supports `dev` and `main`, column `label`.

- **Error measures agree with the relative RMSE,** which is no further evidence: the plain and the relative RMSE have the same numerator. Plain RMSE, relative RMSE at distance 2 and edge RMSE: 102 to 112 cells better per measure, at most 1 worse. For alfak-main the distance 2 values are extrapolations (section 10).
- **Correlations are less clear.** Pearson and Spearman: 48 to 67 better, 62 to 80 unclear, 1 to 8 worse. So KARST's lead is more in the size of the values than in their order. How well KARST by itself orders the karyotypes is a gap: the tables hold only paired differences of these correlations. Spearman at distance 0 is worse in 8 cells (3 at lit2, 5 at lit3).
- **Direction and large steps fail at the higher rates, as sign accuracy does.** The large-step slope is better in 60 of 69 cells at r1 and lit1 and worse in none; at lit3 it is better in none and worse in 9 of 26. Edge sign accuracy at distance 1 has 18 worse cells: 4 at lit2, 13 at lit3, 1 at lit4.
- **`N-flat`** has no fitness differences, so only the plain RMSE is read. At r1 KARST is nearer to flat than alfak-dev in every case, for example at distance 0: D = 0.367 [0.313, 0.386] (A), 0.13 [0.0833, 0.146] (B), 0.27 [0.222, 0.326] (C). alfak-main can be scored on at most 1 of the 20 populations there.

## 5. The three KARST series methods in case B
| Measure | pairwise - anchored | state-space - anchored | pairwise - alfak-dev | state-space - alfak-dev | pairwise - alfak-main | state-space - alfak-main |
|---|---|---|---|---|---|---|
| change correlation | 1 / 17 / 6 | 13 / 11 / 0 | 0 / 14 / 10 | 0 / 22 / 2 | 0 / 14 / 8 | 2 / 19 / 1 |
| cosine similarity | 2 / 20 / 2 | 4 / 19 / 1 | 18 / 6 / 0 | 20 / 4 / 0 | 10 / 12 / 0 | 12 / 10 / 0 |
| log score | 2 / 19 / 3 | 3 / 21 / 0 | 13 / 11 / 0 | 13 / 11 / 0 | 6 / 14 / 2 | 9 / 12 / 1 |
| relative RMSE, distance 0 | 6 / 21 / 1 | 13 / 13 / 2 | 20 / 5 / 0 | 21 / 4 / 0 | 12 / 9 / 1 | 13 / 9 / 0 |
| relative RMSE, distance 1 | 3 / 24 / 1 | 8 / 19 / 1 | 22 / 3 / 0 | 20 / 5 / 0 | 16 / 5 / 1 | 17 / 4 / 1 |
| sign accuracy | 11 / 17 / 0 | 10 / 18 / 0 | 16 / 8 / 1 | 18 / 6 / 1 | 13 / 7 / 2 | 13 / 7 / 2 |

Source: cells, family `S`, case B, supports `all`, `dev`, `main`. Entries `better / unclear / worse` for the first member. ![series methods](TRJ_fig/fig1s_change_cor.png)

- **State-space against anchored (the default):** better on the change correlation in 13 of 24 cells, none worse. On the landscape it is better in 13 (d0), 8 (d1) and 10 (sign) of 28 cells, worse in 2, 1 and 0. The gains are small: at lit1 and lit2 D is 0.019 to 0.053 for d0 where it is better.
- In the **oracle arm** state-space is also ahead: change correlation 13 better, 4 unclear, 0 worse; log score 11, 6, 0 (17 cells).
- **Failures at lit3 in case B:** the default fit fails for 76 populations, pairwise and state-space for 28 each. So node values exist for 221 against 268 populations. For forecasts the number is nearly the same (172 against 173), because more of the other two fits have no usable map (counts, `kind = unit`; levels, `rmse_rel_zero_d0`).
- **Pairwise against anchored:** mixed on the trajectory (change correlation 1 better, 6 worse). Better on sign accuracy in 11 of 28 cells, none worse.
- **Against alfak** both read much like the default. State-space removes most of the cells where the change correlation is worse: 2 against alfak-dev and 1 against alfak-main, where the default has 6 and 4.

## 6. The cases against each other
Scored on tp5 to tp8 and on the karyotypes common to all three cases. Entries `better / unclear / worse` for the first case.

| Pair | Measure | KARST | alfak-dev | alfak-main |
|---|---|---|---|---|
| B - C | change correlation | 21 / 2 / 0 | 11 / 12 / 0 | 10 / 12 / 0 |
| B - C | cosine similarity | 18 / 5 / 0 | 11 / 12 / 0 | 12 / 10 / 0 |
| B - C | log score | 22 / 1 / 0 | 12 / 11 / 0 | 13 / 9 / 0 |
| B - C | relative RMSE, distance 0 | 13 / 12 / 2 | 14 / 9 / 1 | 19 / 0 / 0 |
| B - C | relative RMSE, distance 1 | 8 / 19 / 0 | 14 / 8 / 1 | 15 / 3 / 0 |
| B - C | sign accuracy | 2 / 24 / 1 | 0 / 15 / 9 | 1 / 18 / 0 |
| B - A (confounded) | change correlation | 3 / 17 / 3 | 3 / 19 / 1 | 1 / 18 / 0 |
| B - A (confounded) | cosine similarity | 22 / 1 / 0 | 23 / 0 / 0 | 19 / 0 / 0 |
| B - A (confounded) | log score | 21 / 2 / 0 | 22 / 1 / 0 | 18 / 1 / 0 |
| B - A (confounded) | relative RMSE, distance 0 | 13 / 12 / 2 | 14 / 10 / 0 | 9 / 10 / 0 |
| B - A (confounded) | relative RMSE, distance 1 | 16 / 11 / 0 | 10 / 13 / 0 | 6 / 11 / 1 |
| B - A (confounded) | sign accuracy | 13 / 14 / 0 | 0 / 20 / 4 | 1 / 13 / 5 |
| C - A (confounded) | change correlation | 2 / 12 / 9 | 0 / 20 / 3 | 0 / 13 / 6 |
| C - A (confounded) | cosine similarity | 22 / 1 / 0 | 21 / 2 / 0 | 16 / 3 / 0 |
| C - A (confounded) | log score | 20 / 3 / 0 | 21 / 2 / 0 | 16 / 3 / 0 |
| C - A (confounded) | relative RMSE, distance 0 | 7 / 17 / 3 | 1 / 20 / 3 | 0 / 9 / 10 |
| C - A (confounded) | relative RMSE, distance 1 | 13 / 14 / 0 | 2 / 18 / 3 | 0 / 10 / 8 |
| C - A (confounded) | sign accuracy | 13 / 14 / 0 | 2 / 21 / 1 | 0 / 14 / 5 |

Source: cells, family `C`, `points = tp5-8` or `support = common:*`, columns `label`, `confounded`.

- **B against C is the clean contrast:** same start, same horizons; only the two middle time points differ. For KARST they help the forecast: better in 21, 18 and 22 of 23 cells on the three primaries. For its landscape they help at distance 0 in 13 of 27 cells (2 worse), at distance 1 in 8, on sign accuracy in 2.
- **B against A and C against A are confounded** (`confounded = TRUE`): the input and the horizon change together. A starts at tp2 and reaches tp5 to tp8 after 78 to 156 days; B and C start at tp4 and need 26 to 104. The large gains on cosine similarity and the log score cannot be assigned to better input.

## 7. The combined table
Each row of the combined table (type x rate x case x build) has one summary per analysis: `better` if at least one of its three primaries is better and none is worse, `worse` the other way round, `mixed` if both occur.

| Arm | Against | Case | both better | both worse | opposite | other, evaluable | not evaluable |
|---|---|---|---|---|---|---|---|
| default | alfak-dev | A | 13 | 0 | 0 | 12 | 10 |
| default | alfak-dev | B | 10 | 0 | 2 | 12 | 11 |
| default | alfak-dev | C | 17 | 0 | 1 | 5 | 12 |
| default | alfak-main | A | 7 | 0 | 2 | 10 | 16 |
| default | alfak-main | B | 6 | 0 | 4 | 12 | 13 |
| default | alfak-main | C | 16 | 0 | 0 | 6 | 13 |
| oracle | alfak-dev | A | 7 | 0 | 5 | 6 | 10 |
| oracle | alfak-dev | B | 4 | 0 | 4 | 9 | 11 |
| oracle | alfak-dev | C | 5 | 0 | 1 | 10 | 12 |
| oracle | alfak-main | A | 7 | 0 | 4 | 4 | 13 |
| oracle | alfak-main | B | 2 | 0 | 2 | 12 | 12 |
| oracle | alfak-main | C | 4 | 0 | 1 | 11 | 12 |

Source: combined, columns `summary_1`, `summary_2`, `agree`. The table's own value `other` is split here into evaluable rows and rows where analysis 1 is not evaluable. ![combined table](TRJ_fig/fig5_default.png)

- In the default arm 135 of 210 rows are evaluable. In 69 KARST is better in both analyses; in none is it worse in both.
- 9 rows are opposite. In 5 the trajectory is worse and the landscape better (all at r1). In 4 the trajectory is better and the landscape worse (M-F, at lit2 to lit4).
- **Beside the 69:** in 62 of them the change correlation is unclear. In 15 rows the trajectory is mixed, always because the change correlation is worse. In the oracle arm 29 of 98 evaluable rows are better in both, and 42 are mixed on the trajectory, again always for that reason.
- **Sizes differ:** 49% of the main cells with at most 25 populations are better (196 of 399) and 73% of those with more than 50 (254 of 348).
- **What it allows one to say:** in about half of the evaluable rows both readings point to KARST. **What it does not allow:** a test of "better overall". A summary counts labels, no interval belongs to it, and the three primaries of an analysis are not independent.

## 8. What the oracle arm changes
In the oracle arm every fit and forecast uses the population's own rate. There is no r1 row, so the fair comparison is with the default arm at lit1 to lit4.

Cells at lit1 to lit4 (28 per column), `better / unclear / worse`: oracle arm, and in brackets the default arm.

| Measure | alfak-dev, A | alfak-dev, B | alfak-dev, C | alfak-main, A | alfak-main, B | alfak-main, C |
|---|---|---|---|---|---|---|
| change correlation | 0 / 8 / 10 (7 / 9 / 2) | 0 / 7 / 10 (0 / 15 / 2) | 0 / 6 / 10 (0 / 14 / 2) | 0 / 7 / 8 (7 / 8 / 0) | 0 / 6 / 10 (0 / 15 / 1) | 0 / 6 / 10 (0 / 15 / 1) |
| cosine similarity | 11 / 7 / 0 (12 / 6 / 0) | 10 / 7 / 0 (12 / 5 / 0) | 14 / 2 / 0 (15 / 1 / 0) | 11 / 4 / 0 (8 / 7 / 0) | 10 / 6 / 0 (10 / 6 / 0) | 14 / 2 / 0 (14 / 2 / 0) |
| log score | 12 / 6 / 0 (13 / 5 / 0) | 7 / 9 / 1 (10 / 7 / 0) | 10 / 6 / 0 (11 / 5 / 0) | 8 / 7 / 0 (12 / 3 / 0) | 6 / 9 / 1 (6 / 10 / 0) | 12 / 3 / 1 (12 / 4 / 0) |
| relative RMSE, distance 0 | 13 / 5 / 0 (15 / 3 / 0) | 13 / 4 / 0 (13 / 4 / 0) | 13 / 3 / 0 (16 / 0 / 0) | 10 / 5 / 0 (8 / 7 / 0) | 11 / 5 / 0 (9 / 7 / 0) | 14 / 2 / 0 (16 / 0 / 0) |
| relative RMSE, distance 1 | 12 / 6 / 0 (15 / 3 / 0) | 12 / 5 / 0 (13 / 4 / 0) | 14 / 2 / 0 (16 / 0 / 0) | 13 / 2 / 0 (8 / 7 / 0) | 12 / 4 / 0 (12 / 4 / 0) | 16 / 0 / 0 (15 / 1 / 0) |
| sign accuracy | 18 / 0 / 0 (8 / 5 / 5) | 16 / 1 / 0 (10 / 6 / 1) | 16 / 0 / 0 (11 / 5 / 0) | 15 / 0 / 0 (3 / 5 / 7) | 13 / 3 / 0 (7 / 6 / 3) | 14 / 2 / 0 (12 / 3 / 1) |

Source: cells, family `M`, `arm = oracle` or `default`, `rate_set` lit1 to lit4. Figures: ![oracle, sign accuracy](TRJ_fig/fig2o_sign_acc_01.png) ![oracle, change correlation](TRJ_fig/fig2o_change_cor.png)

- **Sign accuracy:** KARST is no longer worse in any cell (17 worse in the default arm). It is better in 92 of 98 evaluable cells. By itself it is above 0.5 in all 67 cells, with medians 0.667 to 0.873 at lit3 (default arm: 0.249 to 0.61) (levels, `arm = oracle`). Every cell holds the same number of populations in both arms, but no paired difference between the arms was computed. So this and the points below describe levels and counts.
- **Change correlation:** KARST becomes worse than alfak in 58 of 98 evaluable cells and better in none (default arm, lit only: 14 better, 8 worse). With the off-map start held fixed (`label_onmap`) 53 of 98 are still worse; 7 labels differ, which is read as coverage. The levels show which side moves: KARST's own change correlation is lower than in the default arm in 44 of 51 cells (15 of 18 at lit1, 18 of 18 at lit2, 11 of 14 at lit3). alfak-dev's is higher in 47 of 51, alfak-main's in 42 of 47 (levels, `median`). Why KARST's falls is not shown.
- **Relative RMSE:** still never worse than alfak. KARST's own values are below 1 in fewer cells: 27 of 67 at distance 0 (default arm 36) and 20 of 67 at distance 1 (32). Cells above 1 also become fewer: 5 (from 9) and 6 (from 24).
- **Log score level of KARST:** lower in 11 of 18 cells at lit1 and 12 of 18 at lit2, higher in 13 of 14 at lit3.
- **References:** on the cosine similarity KARST beats the flat landscape in 37 of 51 cells (default arm: 25 of 51); on the change correlation in none (28 worse; default 21). On the log score KARST beats the flat landscape in 1 (M-D, lit3, case B: D = 1.06 [0.129, 1.51]) and is worse in 26. The true landscape is still better in all 51 (cells, `R-N:K`, `R-T:K`).
- In short: in the oracle arm KARST's sign accuracy is higher at lit2 and lit3 and it is ahead of the flat landscape on the cosine similarity in more cells. Its change correlation is lower, and its forecast stays far from that of the true landscape.

## 9. Numerical health and procedure
**Fits by rate, default arm.** KARST: `ok / no map / recorded error`. alfak: `ok / recorded error`.

| Rate | KARST, A | KARST, B (3 series methods) | KARST, C | alfak-dev, A | alfak-dev, B | alfak-dev, C | alfak-main, A | alfak-main, B | alfak-main, C |
|---|---|---|---|---|---|---|---|---|---|
| r1 | 380 / 0 / 0 | 1140 / 0 / 0 | 380 / 0 / 0 | 330 / 50 | 361 / 19 | 345 / 35 | 177 / 203 | 315 / 65 | 280 / 100 |
| lit1 | 327 / 0 / 0 | 981 / 0 / 0 | 327 / 0 / 0 | 288 / 39 | 324 / 3 | 317 / 10 | 210 / 117 | 300 / 27 | 283 / 44 |
| lit2 | 294 / 1 / 0 | 882 / 3 / 0 | 294 / 1 / 0 | 290 / 5 | 294 / 1 | 289 / 6 | 266 / 29 | 291 / 4 | 260 / 35 |
| lit3 | 222 / 59 / 21 | 627 / 135 / 144 | 180 / 42 / 80 | 209 / 93 | 226 / 76 | 215 / 87 | 104 / 198 | 158 / 144 | 109 / 193 |
| lit4 | 4 / 163 / 129 | 27 / 468 / 393 | 2 / 155 / 139 | 4 / 292 | 10 / 286 | 2 / 294 | 0 / 296 | 0 / 296 | 0 / 296 |

Source: counts, `kind = fit`, arms `default` and `both`. "No map": the fit ended, but gives no landscape that can be run forward.

- **Fits:** 31,020 in all: 16,920 reused from package E and 14,100 new. 20,940 are ok, 8,026 are recorded errors, 2,054 have no map (counts). Of the reused fits 4,887 (29%) are recorded errors (`log/TRJ_MAIN.md`, 2026-12-19 01:47). Errors are counted as outcomes and are not missing data.
- **Refits** of case B for the node values: 8,460; none differs from its stored fit (`checks.txt`). **Forecasts:** 39,860, all completed.
- **Which member is lost** (cells, `role = main`, `cosine_pred`, summed over the 35 cells):

| Pair, case | Populations planned | Evaluable | Only KARST lost | Only alfak lost | Both lost | Not scored |
|---|---|---|---|---|---|---|
| alfak-dev, A / B / C | 1600 each | 1114 / 1158 / 1097 | 0 / 3 / 1 | 108 / 24 / 50 | 370 / 407 / 444 | 8 each |
| alfak-main, A / B / C | 1600 each | 757 / 1057 / 927 | 0 / 0 / 0 | 465 / 125 / 220 | 370 / 410 / 445 | 8 each |

- **The loss is uneven.** Against alfak-main in case A the share of populations kept is 0.34 for M-F at r1, 0.27 for M-D and 0.33 for M-F at lit3, but 0.85 to 1 at lit2. The tables do not show which side this favours.
- At r1 and lit1 only alfak is lost: KARST has a map for every population there. At lit3 and lit4 KARST fits are lost too: at lit4 KARST has a usable map for 4 of 296 populations in case A.
- **Analysis 2 does not show which member was lost.** `n_lost_first` and `n_lost_second` are 0 in every main cell; every loss is booked under `n_lost_both`. Reason: on the pair's common nodes neither member has a value when one fit is missing. The table of fits above shows the failed fits by method. A KARST fit with "no map" is not a loss here: it has node values, only no forecast.
- **Cells not evaluable:** 459 of 1,260. In analysis 1, 75 of 210 per measure: lit4 in 41 of 42 (only M-F, case B, alfak-dev has a value, on 9 of 96 populations and 7 base landscapes); `N-flat` in 27 of 30; lit3 in the M-G controls and variants except case A against alfak-dev; and, against alfak-main in case A, M-G global at r1 and lit1 and M-G variants at r1. In analysis 2, 78 per measure (`N-flat` in all 30).
- **Checks:** item R (reproduction) 2,075 rows, 0 failed; all identity rows with a pass rule pass. The forecast value at +26 days equals package E's record in all 16,651 pairs compared (identity, `I1`, information only).
- **Item R and pilot:** the item R sample has 25 populations and the pilot 55; 5 type x rate cells had too few eligible ones. The first item R run failed: its forecasts used another install of the same forecast code, with another build id, while all compared values were equal. Ruling TRJ-41 set one common library for every forecast, and a full rerun passed.
- **Recomputation (step 5.1):** separate code recomputed the 1,260 main cells and the 378 combined rows: equal (largest difference 3.7e-11). It did not cover levels, position, Fig. 2d or the cells beside, and so not the tables of sections 3.6 and 4.4. Those are a selection of already scored cells (12,600 rows, 60 measures); its checks passed (`cells_beside_checks.txt`). Its counts of lost units were brought into line after differences had been seen. Note 8.3 leaves two readings open: that lost units are counted among truth-valid data sets, and that "no target record" counts as not scored. No estimate or label depends on them.
- **Supplementary levels:** the values at single trajectory points (figure 1) come from levels_tp. Step 6.1 added this table because the mirrored table lacks them. The definition is the same, and the code reproduces the 3,264 pooled levels (largest difference 7.5e-11).
- **Compute:** 6,455.2 CPU-hours for steps 3.1 to 4.3, of which 6,110.7 in the full run (estimate 5,801.5). No array task failed (`log/TRJ_hpc_actual.md`, "Step 4.4 summary").

## 10. Limits
- One forecast engine for all methods, and it is alfak-dev's own. The tables cannot show whether this helps one method. The comparison is of the fitted landscapes. Where the engine is not the simulator of the population, the true-landscape reference is a ceiling in name only.
- Default arm: 5e-5 is 2.2 to 200 times below the generating rate at lit1 to lit4, for every method. The true-landscape reference runs at the generating rate, so its gap to a method in the default arm holds the wrong rate too (section 3.4).
- Cases A and B or C differ in input and horizon together; only B against C is a clean contrast (section 6).
- Complete cases: a cell holds the populations where both members gave a result. Where alfak fails often (alfak-main, case A) the result speaks for the remaining populations only.
- Levels in figures 1 and 3 can rest on different populations (section 3.5). Many cells, no correction for multiplicity, descriptive intervals. 222 of the 801 evaluable cells rest on 6 to 8 base landscapes, among them all M-D cells at lit1 to lit3.
- Development data only, reused by earlier lines. The types kept for the sealed half (families T and S, M-X) are not covered.
- Analysis 1:
  - The sampling noise of the start (220 cells) is part of the observed change and does not weigh on every member alike (section 3.1).
  - Some late time points are not scored because the simulated truth is no longer valid. This touches few populations: at most 5 per point at lit2 and lit3 and 2 at lit4, plus 1 at lit4 without a target record (counts, `not scored`, `no target record`).
  - No Wasserstein-based measure exists against the whole true population.
  - B and C are scored on case B's karyotype set, and share its flat- and true-landscape runs. C's fits did not see tp2 and tp3.
  - The forecast at a day can depend on the list of reporting days. At +26 days no difference was found (section 9).
  - The 640-cell target of a trajectory day was rebuilt from the stored population and checked against the stored cells (identity, `R5`). Truth validity is the population's first invalid day. The cell labels of packages D and E are not applied.
- Analysis 2:
  - Fitness is compared per day after one centring; no unit conversion is applied to any method.
  - Losses are booked as "both", so the cells do not say which method failed (section 9).
  - The main comparison covers karyotypes where both members have a value; for alfak-main they shrink with the rate (section 4.3). Note 7.3 says that alfak-main has no value at distance 2. That does not describe this build (4ad82b0, `R/ALFA-K.R`, `fitKrig`, lines 594-637): its table also holds karyotypes two steps from the frequent ones, with kriging predictions, which are extrapolations. The scoring followed the note's rule: a value is alfak-main's own when it is a row of its table. So the distance 2 cells against alfak-main (62 evaluable for the plain RMSE, section 4.4) compare KARST with these extrapolations. The main reading uses distances 0 and 1 only.
  - The node tables follow the observed karyotypes of each case. Between cases only the common table is comparable, and it can be small. Case B's node values come from refits (section 9).
  - B minus C of an alfak build also carries the noise of two fits with separate seeds.
