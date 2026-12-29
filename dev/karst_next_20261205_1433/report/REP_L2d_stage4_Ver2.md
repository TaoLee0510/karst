# L2d stage 4 | `U2` against the default `U0` on all of stage 1's data sets, with forecasts (label `l2d_s4_20261219`), Ver2

Version 2 of `report/REP_L2d_stage4.md` (sha256 2b7eebcc…, kept unchanged), after the number check
`log/L2D_5.1_check.md`, which found no wrong number. The changes are listed at the end; none changes a number, word
or row of the main reading.

Line L2d, step 5.1. Author: agent `L2D_5.1` (claude-opus-5-5), 2026-12-19. The author did not write the note, the code,
the scoring or the re-computation. Every number names its file and column. Abbreviations for folders:
**TAB** = `results_hpc/l2d/l2d_s4_20261219/tables/` (fits and checks), **FC** =
`results_hpc/l2d/l2d_s4_20261219/fc_score/s413c/` (forecasts), **RC** = `results_local/l2d_s4_recompute/`
(the re-computation), **DG** = `results_hpc/l2d/l2d_s4_20261219/diag_415/`. Numbers marked "(this report)" were
computed by this report's own scripts in `results_local/l2d_s4_report/` from those tables; they are not in the
scorer's tables and were not re-computed independently. Frozen rules: `PLAN_L2d_AMENDMENT_2_r2.md` ("the
amendment", ea1f7294…) and `design/D2d_STAGE4_r2.md` ("the note", 9e2ca13a…).

**Three cautions (amendment section 2).**

1. No form is expected to win. Every row of the reading rules (`fail`, `open`, `cost`, `help`, `mixed`, `none`) is
   as legitimate a result as any other; none is a failure of the stage.
2. The simulations hold no general asymmetry between chromosome loss and gain. They can show what `U2` (the trend
   form tested here, which unties the gain and the loss side of a chromosome at one reference karyotype; section 1)
   costs in the simulator. They cannot show that `U2` helps, and they cannot show whether it helps on real data. Tao's reason for
   `U2` is biological.
3. Whether a rule is true is a question of biology. A row describes the simulator.

## 1. Key to every code (read first)

Every code of the report, in plain words. The outcome follows this key.

| Code | Plain meaning |
|---|---|
| `U0` | the package's default trend: per chromosome one dosage coefficient and one curvature coefficient, two fitted prior scales; data at one side of a chromosome inform the other side through them |
| `U2` | per chromosome one coefficient for copies above a reference karyotype and one for copies below it, independent priors, one scale; it uncouples the two sides only at its reference (the dominant karyotype, most cells over both time points) |
| `U1` | stage 3's other form (one shared scale); it does not go on and is not in stage 4 |
| stored `U0` fit | the stage-2 default fit of the same data set and arm; never run again except in the identity check |
| arm: oracle, default, both | the fit and the forecast get the population's own rate (oracle) or 5e-5 (default); `both`: a data set whose own rate is 5e-5 (rate set r1), so one fit serves both arms |
| lit1, lit2, lit3; r1 | generating missegregation rates 1.1e-4, 4.9e-4, 2.2e-3 from the literature; r1 = 5e-5, never pooled with lit1 to lit3 |
| `iso`, `chr`, `ctx` | stage 1's development groups: landscapes without events (`iso`), with chromosome events (`chr`), with context events (`ctx`) |
| `bg-G`, `bg-MG` | the two background conditions of stage 1 (`G-w0p8`, `MG-J3-P4-g`) |
| `pool3`, `all5` | `iso` + `chr` + `ctx` pooled per base; the five groups pooled per base |
| base | one simulated base landscape (`base_id`). Each base belongs to one rate set: the cells lit1, lit2, lit3 have 8, 7 and 8 bases, which sum to the main cell's 23 |
| unit, side, informed side | unit = one data set, one major karyotype (a karyotype with many cells), one chromosome, with both one-step neighbours (one copy more, one copy less); a side is one neighbour; an informed side ("side with data") has at least one cell |
| one-sided unit | a unit with exactly one informed side; the other side is the "side without data"; classes `both`, `gain_only`, `loss_only`, `none` |
| pair set (`pair`) | units with a value under `U0` and `U2`; `pair_lev`: its one-sided units whose major has a level (the set of M4) |
| raw, net | fitted step as stored; with the kernel term taken out |
| Cu, Ci | RMSE of `U2` over RMSE of `U0` at sides without data (Cu) and with data (Ci); per base, median over bases, 95% interval from 10,000 resamples of whole bases |
| θ, wrongly low | the data set's large-step threshold; a side is wrongly low when fitted step − true step ≤ −θ |
| M4 to M7 | stage 1's measures. M4: the fit against "level only" (the median fitted step of the major's neighbours without data) at the side without data, A0/A1. M5: wrong-way shares there. M6: event chromosomes at the founder. M7: karyotypes without cells at the fit that reach 1% later |
| A0, A1, msU, cross | RMSE at the side without data of the fit (A0) and of "level only" (A1); msU = mean square of the fit's departure from its level there; cross = mean product of that departure and the true departure from the level; A0² = A1² + msU − 2·cross |
| `m6`, `m7` | the table files of M6 and M7 (`l2d_s4_m6.tsv`, `l2d_s4_m7.tsv`) |
| `evt`, `avg`, `bkg` | stage 3's pilot strata (event units; average cost; backgrounds). Stage 4 draws no strata and scores every data set; `evt_mark` is a split by the event mark of a one-sided unit (`none`, `informed` = at the informed side alone, `both`) |
| Tao's point | the share wrongly low at the side without data, on one-sided units whose informed side is an event neighbour |
| package D, R_d | the study's landscape scores per fit (`km_fit_measures`); R_0, R_1, R_2 = per-base ratio of pooled errors (`rmse_d`) of `U2` over `U0` at karyotypes 0, 1, 2 copy steps from the data |
| package E | the study's forecast package; engine alfak-dev `predict_evo`, ABM mode, 5 replicates, horizons 11, 26, 70 days |
| `K0` | package E's stored forecast of the stored `U0` fit (the default member of the pair when it passes identity (a)) |
| `F-L2d-U0`, `F-L2d-U2` | stage 4's forecast variants: a new forecast of the stored `U0` fit (item R only), and of the `U2` fit |
| `T`, `N` | package E's stored forecast from the true landscape, and its neutral forecast |
| `D_wide` | D on the units evaluable for the two members whatever `T`'s status; with its own resample key |
| G_m, G_T, position | G_m = median over bases of the per-base mean log score of member m minus that of `N`; G_T the same for `T`; position = G_m / G_T (0 = neutral forecast, 1 = true-landscape forecast) |
| Fig. 2d | E1's rank correlation of the distance moved per horizon, forecast against truth; `diff` = `U2` minus default |
| map facts | per pair of maps: the share of values that differ and the largest difference, inside and outside the fit's domain |
| identity (a), (b), (c) | (a) the default member is the forecast of the stored default fit (ids and sha256); (b) same rate, settings, seeds, engine build, data set input; (c) same karyotypes in the same order and the same start |
| item R, D, S | R: 70 new `F-L2d-U0` runs must equal `K0` in eleven fields; D: equal maps and rate give equal forecasts; S: our unit measures of `K0`, `N`, `T` equal package E's stored scores |
| probe | 34 `F-L2d-U2` runs on first-array fits before the forecast array (note 9.3) |
| identity set, carry-over | 40 `L2d-U0` fits that must equal their stored fits; 576 `U2` fits of stage 3 fitted again that must equal stage 3's records |
| S-3 | stage 3's stop where Tao ruled on row `none` |
| S-4a, S-4b, S-4c, S-4d | stage 4's stops: before the main fit array; before the forecast arrays; after scoring and re-computation; after the forecast arrays (a defect check of the forecast rows) |
| label_F | stage F's own label (`better`, `worse`, `no change`, …), written beside row F; stage F = O-L1e's forecast check, whose code stage 4 sources |
| O-L1e | the separate line on the residual prior; no result of it is read here |
| G-L2d-2 | the gate after this report, where Tao decides (amendment 7.3) |
| RED, CPU-h | the HPC `red.moffitt.org`; Slurm CPU time in hours |
| `abm_alfak`, `abm_karst` | the study's two simulators (generators of the populations) |
| Row U, row F | the reading rule of the fits (amendment 4.3) and of the forecasts (amendment 5.5); each gives one row word (`fail`, `open`, `cost`, `help`, `mixed`, `none`) and a fixed sentence |
| main cell | `pool3`, oracle arm, rate sets lit1 to lit3, all majors, the pair set, raw fitted steps (row U); the same cell, horizons pooled, log score (row F) |
| words of a ratio | for a ratio with tolerance t (0.05 for Cu, 0.02 for Ci): `cost` = median above 1 + t and lower end above 1; `help` = the mirror; `none` = the whole 95% interval inside [1 − t, 1 + t] (no material difference); `open` = none of these, or fewer than 5 bases |
| rule in force, strict reading | row `none` needs Cu `none` and a Ci that is neither `cost` nor `help` (Tao's ruling at S-3, kept by Q1); the strict reading is the rule as first approved, `none` needs Cu and Ci both `none` |
| Q1 to Q6 | the six questions Tao answered when he approved the amendment (Q1: S-3's ruling holds; Q2 (A): package D read beside with sign words and no band; Q3: row F's margin; Q4: oracle arm main; Q5: no fits on the 142 dropped data sets; Q6: the gate does not wait for stage M1) |
| sign words | for a measure with no band: `higher` (interval above 0, or above 1 for a ratio), `lower` (below), else "no difference shown"; "too little to tell" below 5 bases (or 100 units for Tao's point) |
| n_base, `end_near_bound` | bases with a value; an interval end within 0.005 of a bound of the word |
| `pair_loss_share` | among a cell's units with a value under `U0`, the share without a value under `U2` |
| x, \|x\| bins | x = the major's copy number of the chromosome minus the data set's centre (stage 1); bins \|x\| < 0.05, 0.05 to 0.25, ≥ 0.25 |
| level, kernel term | level = the median fitted step over the major's neighbours without data; kernel term = the part of a fitted step that the net form takes out |
| founder | the major karyotype the population started from (M6 reads event chromosomes there) |
| readings of row U and row F | `main`; `default_arm` (`pool3`, default arm, lit1-3); `r1` (`pool3`, arm `both`, r1); `iso`, `chr`, `ctx`, `bg-G`, `bg-MG` (one group, oracle, lit1-3); `lit1`, `lit2`, `lit3` (one rate); `pilot_out`, `pilot_in` (the data sets not in / in stage 3's pilot); row F also `h11`, `h26`, `h70` (one horizon: 11, 26, 70 days) and `abm_alfak`, `abm_karst` (one simulator) |
| pilot | stage 3's fits (476 data sets); the reading rule of stage 4 was written after they were seen |
| E1 | the study's note of forecast measures (`design/E1_FORECAST_MEASURES.md`) |
| D, Γ, Γ̂, margin | D = median over bases of the per-base mean of d, d = log score per cell of `F-L2d-U2` minus that of the default member (nat per cell; above 0 = `U2` better); Γ (the headroom) = the same for `T` minus the default member; Γ̂ = Γ's estimate; margin m = 0.10 · Γ̂. Row F's words: `cost` = D below −m and D's upper end below 0; `help` = the mirror; `none` = D's whole interval inside [−m, +m]; `open` = else, or no margin (Γ's lower end not above 0) |
| default member | the forecast paired with `F-L2d-U2`: `K0` when identity (a) holds, else `F-L2d-U0` |
| truth valid, evaluable unit | a forecast unit (data set, arm, horizon) whose target record keeps the horizon and is outside the truth-invalid cells; evaluable = truth valid, and `F-L2d-U2`, the default member and `T` all `ok` with a finite value |

## Outcome first

| Row | Word(s) | Median [95% interval] | n | Row and sentence |
|---|---|---|---|---|
| **U** (fits) | Cu `none`; Ci `open` | Cu 1.0227 [1.0137, 1.0474]; Ci 1.0157 [1.0081, 1.0282] | 23 bases; 1,502 data sets planned; 34,801 one-sided units (Cu); 68,793 informed sides (Ci) | **`none`**, second sentence (below) |
| **F** (forecasts) | `none` | D −0.00025 [−0.0060, +0.0020] nat per cell; Γ 1.342 [1.118, 1.462]; margin 0.134 | 23 bases; 3,888 evaluable units of 4,506 planned; 1,502 data sets | **`none`**: "No material difference in forecasts: the change is within one tenth of the headroom." |

Sources. Row U: TAB `l2d_s4_rows.tsv`, reading `main`, rule `in force` (columns `word_Cu`, `word_Ci`, `row`,
`sentence`, `n_planned`, `n_base_Cu`, `n_base_Ci`, `n_one_sided`, `share_failed`, `pair_loss_share`); medians and
intervals from TAB `l2d_s4_words.tsv` (`pool3`, `oracle`, `lit1-3`, `pair`, `none`, `all`, scale `raw`); sides from
TAB `l2d_s4_cell.tsv` measure `Ci`, `n_units` (68,793 = 34,801 + 2 × 16,996 units of class `both`, `l2d_s4_counts.tsv`,
so the column counts sides). Row F: FC `l2d_s4_fc_rowF.tsv`, reading `main` (columns `word`, `row`, `sentence`, `D`,
`D_low`, `D_high`, `gamma`, `gamma_low`, `gamma_high`, `margin`, `n_base`, `n_fail_den`); planned units from FC
`l2d_s4_fc_cells.tsv` (`n_units_planned`, `n_ds_planned`).

The row-U sentence, word for word (`l2d_s4_rows.tsv`, `sentence`): "No material difference at sides without data: U2
is within the tolerance there. Sides with data are within no tolerance band but show no material cost: the ratio is
1.016 [1.008, 1.028]. On accuracy U0 stays. U2 could be taken for another reason at no measured cost at sides
without data."

Rows U and F are given side by side and are not combined (amendment 4.3). No row decides the form (amendment 7.3).

**How row U was reached** (note 6.2, tested from the top; tolerances 0.05 for Cu, 0.02 for Ci):

- order 0, `not_readable`: no planned fit is `started` or `absent` (`n_not_complete` 0). Not met.
- `fail`: 0 of 1,502 planned `U2` fits failed where `U0` succeeded (`n_error_recorded` 0, `n_failed_final` 0,
  `share_failed` 0). Not met.
- `open` (counts): 23 bases for Cu and for Ci (at least 10 needed); 34,801 one-sided units (at least 200). Not met.
- `cost`, `help`, `mixed`: Cu is not `cost` (lower end 1.0137 is above 1, but the median 1.0227 is below 1.05) and
  Ci is not `cost` (lower end 1.0081 above 1, median 1.0157 below 1.02); neither is `help`. Not met.
- `none` (rule in force, S-3's ruling carried over by Tao's Q1): Cu `none` (interval inside [0.95, 1.05]); Ci
  `open` (upper end 1.0282 above 1.02), so neither `cost` nor `help`. **Met**, with the second sentence.

**The strict reading beside** (`l2d_s4_rows.tsv`, reading `main`, rule `strict`): row `open`, "Too little to tell.
Stage 4 does not fix the cost of U2 within the tolerance." The strict rule needs Ci `none` too; Ci's interval
[1.0081, 1.0282] is not inside [0.98, 1.02]. So S-3's ruling is what turns `open` into `none` here. In plain
numbers: at sides with data `U2`'s error is 1.6% above `U0`'s, with an interval wholly above 1 (from +0.8% to
+2.8%); its median is below the 2% tolerance, so it is not `cost`, and its upper end is above it, so it is not
`none`. At sides without data `U2`'s error is 2.3% above `U0`'s, interval wholly above 1 and inside the 5% band.

**How row F was reached** (note 10.1 and 10.2):

- order 0, `not_readable`: the class table of the `u2` forecast rows exists (`l2d_s4_fc_classes_u2.tsv`); no planned
  `F-L2d-U2` row is unclassified; S-4d is not open; no defect check of note 9.4 is open (FC `checks.txt`). Not met.
- `fail`: denominator 3,888 units (valid truth, default member `ok` with a finite log score), numerator 0
  (`n_fail_den`, `n_fail_num`, `share_no_forecast` 0). Not met.
- `open` (counts): 23 bases (at least 6). Not met.
- word (note 10.1): Γ's lower end 1.118 is above 0, so a margin exists, m = 0.134. D is not below −m or above +m; D's
  whole interval [−0.0060, +0.0020] lies inside [−0.134, +0.134]: **`none`**. D / Γ = −0.00019 [−0.0055, +0.0019]
  (`ratio`, `ratio_low`, `ratio_high`): the change is −0.02% of the headroom, interval −0.55% to +0.19%.
- Stage F's own label beside (`label_F`): `no change`; `within_margin` TRUE; `headroom` TRUE.

**First-lines flags the rules ask for.**

- `pair_loss_share` (units with a value under `U0` and none under `U2`) is 0 in every reading (`l2d_s4_rows.tsv`).
- Net form (kernel term taken out) and the M4 unit set give the same words as the main reading: Cu_n `none`
  1.0228 [1.0138, 1.0274]; Ci_n `open` 1.0157 [1.0080, 1.0280]; Cu on `pair_lev` `none` 1.0275 [1.0125, 1.0426]
  (`l2d_s4_words.tsv`). No word differs.
- Main Cu's interval has an end within 0.005 of a bound (upper end 1.0474, bound 1.05; `end_near_bound` TRUE). At
  200,000 resamples the interval is [1.0137, 1.0274] and the word stays `none` (RC `ref200k_words_fits.tsv`).

**Beside the rows** (sections 3 and 4 give each with its source):

- Default arm (fit and engine get 5e-5): row U `none` with Ci `none` (Cu 1.0118 [1.0101, 1.0311], Ci 1.0065
  [1.0024, 1.0113]); row F `none` (D +0.0041 [−0.0004, +0.0156]; its headroom also holds the rate gap).
- Group `iso` alone: row U `cost` at sides with data (Ci 1.0204 [1.0019, 1.0477]). `bg-G` and the three single rates:
  row U `open` (counts), 7 to 9 bases. All 17 readings of row F: `none`.
- Tao's point (a karyotype without data put wrongly low next to an event): share wrongly low `U0` 0.0364, `U2`
  0.0295 on 5,488 units in 23 bases; per-base difference 0 [−0.0066, 0], "no difference shown". Pooled: 51 units low
  under `U0` only, 13 under `U2` only, 149 under both.
- Package D's landscape scores, main cell: `U2`'s pooled error ratios R_0, R_1, R_2 are 1.004, 1.011, 1.009, all
  "higher" (worse); large-step recovery and rank correlations "lower" (worse) by about 0.003 to 0.013; detection,
  small-step error, event recovery and coverage "no difference shown".
- Fits: 4,576 of 4,576 `U2` fits `ok`; 0 failed. Forecasts: 4,576 `U2` forecast runs, 4,084 `ok`, 492 with recorded
  outcomes that the default member has at the same units; 0 final failures.
- Compute: about 242 CPU-h against the approved expected 271 and upper 428 (section 7).
- The re-computation agrees on every row, word and count, with reservations (section 6).

## 2. Fits

### 2.1 Frame and counts

`l2d_s4_frame_totals.tsv` (columns `item`, `value`, `expected`, `match`): every total equals amendment 3.1 — 2,828 kept
data sets (`iso` 895, `chr` 669, `ctx` 658, `bg-G` 293, `bg-MG` 313; lit1 693, lit2 565, lit3 490, r1 1,080); 4,576
planned `U2` fits; 576 carry-over rows (476 oracle, 100 default); 476 data sets in the pilot; main cell 1,502 data
sets on 23 bases; backgrounds at lit1 to lit3 246; `pool3` at r1 720; backgrounds at r1 360.

`l2d_s4_fits.tsv` (`variant`, `table`, `file_state`, `status`): 4,576 `L2d-U2` records (616 in the first table, 3,960
in the main table) and 40 `L2d-U0` identity records, all `file_state` `ok` and `status` `ok`.
`l2d_s4_failed_share_all.tsv` (`share_failed`): 0 in every scope and cell (0 recorded errors, 0 final failures, 0 not
complete). The stops on failed fits (S-4a above 5% in the first array, S-4b above 5% overall) were not triggered.

Units (`l2d_s4_counts.tsv`, main cell): 152,240 units, all with a value under both forms (0 dropped); classes `both`
16,996, `gain_only` 15,214, `loss_only` 19,587, `none` 100,443. Of the 34,801 one-sided units, 8,375 (24.1%) lie at
`U2`'s reference (this report, `11_units.out`, from `l2d_s4_units.tsv.gz` column `is_form_ref`). Data sets with units:
2,811 of 2,828 (this report); 1,491 of the 1,502 main-cell data sets.

### 2.2 Checks of amendment 3.4 (all passed; step 4.8 wrote `log/gate_l2d_s4_start.txt` at 00:56)

| Check | Result | Source |
|---|---|---|
| Library | `build_sha256` 45c76b1b…; every new record carries it (`structure_ok` TRUE, build checked by the units jobs) | `log/gate_l2d_s4_start.txt` line 2; TAB `l2d_s4_checks.txt` |
| Stored records (source and node) | one value of each hash over 4,576 rows: `library_hash` cdae8c41…, `method_hash` 18976298…, `runner_hash` 4ebebe62…, `code_hash` 0c61f2e0… (`library_hash` equals stage 3's source check) | `l2d_s4_stored_hashes.tsv` (`value`, `n_rows`) |
| Node kinds | 70 nodes, one kind (`location=local`) | `l2d_s4_node_kinds.tsv`; `log/L2D_4.7.md` §1 |
| Identity set (40 `L2d-U0` fits) | drawn as note 4.2: r1 4 per group (20), backgrounds 5 per background in both arms (20); 40 of 40 identical in all ten fields; kind and cores equal; structure ok | `l2d_s4_identity_cells.tsv`; `l2d_s4_chk_identity.tsv` (`identical`, 400 of 400 TRUE); `l2d_s4_chk_identity_nodes.tsv` (`kind_equal`, `cores_ok`, `structure_ok` 40 of 40) |
| Carry-over (576 `U2` fits against stage 3's records) | 7,488 field rows (13 fields × 576), all `identical`, all pass; 0 on another kind of node; largest difference 0 | `l2d_s4_chk_carry.tsv` (`identical`, `pass`, `rule`, `max_abs_diff`) |
| New records against stored | `domain`, `seed`, `beta_given` equal and `structure_ok` TRUE in 4,576 of 4,576; reference = dominant karyotype in 4,576 | `l2d_s4_fits.tsv` (`domain_equal_stored`, `seed_equal_stored`, `beta_equal_stored`, `structure_ok`, `reference`, `dominant`); TAB `l2d_s4_checks.txt` |
| Gradient, Laplace, rebuild, modes | not repeated (amendment 3.4); stage 3's accepted gradient control and mode counts carry over as limits (section 8) | amendment 3.4 |

### 2.3 Fit health and fitted scales

`l2d_s4_health.tsv` and `l2d_s4_fits.tsv`:

| Cell | Planned | ok | error / final | convergence ≠ 0, `U2` | same, stored `U0` (this report) | median T_fit / stored | median peak memory / stored |
|---|---|---|---|---|---|---|---|
| `pool3`, oracle, lit1-3 | 1,502 | 1,502 | 0 / 0 | 323 | 369 | 0.874 | 0.873 |
| `pool3`, default, lit1-3 | 1,502 | 1,502 | 0 / 0 | 249 | 268 | 0.874 | 0.871 |
| `pool3`, both, r1 | 720 | 720 | 0 / 0 | 221 | 235 | 0.907 | 0.880 |
| all 4,576 `U2` fits | 4,576 | 4,576 | 0 / 0 | 991 | 1,095 | 0.881 | 0.874 |

- The stored-`U0` column is this report's count from `l2d_s4_fits.tsv` (`stored_convergence`), on the same rows.
  `U2` has fewer fits with a non-zero convergence code than the stored `U0` fits of the same rows in every arm.
- No fit restarted (`restart` FALSE); no post-fit error (`n_post_error` 0); no structure failure.
- Largest outer gradient at the mode, median 4.9e-6 (oracle), 5.8e-6 (default), 5.6e-6 (r1). The upper quartile in
  r1 is 2.3e10 (`outer_gradient_max_q75`): 310 of the 1,080 r1 `U2` fits have a largest outer gradient above 1e3, all
  with convergence code 1 and messages such as "near-singular inner Hessian; gradient not small" (this report,
  `07_conv.out`). In r1, 333 `U2` fits and 357 stored `U0` fits of the same rows have a non-zero code, 253 rows under
  both forms. These fits stay in every count; the package records them with status `ok`.
- Fitted scales of `U2` (log, median [quartiles], `l2d_s4_health.tsv`): trend scale −3.36 [−4.09, −2.86] (oracle),
  −3.90 [−4.41, −3.43] (default), −3.50 [−4.26, −2.90] (r1, `pool3`); prior mean log(0.01·√2) = −4.26. Residual
  scale −4.61 (oracle), −4.87 (default), −4.49 (r1). The stored `U0` scales are not in the stage-4 tables
  (`log_u0_scale_curvature_*` and `stored_scale_curvature` are empty), so no side-by-side is given here; stage 3's
  check set showed `U2`'s single trend scale fitted larger than `U0`'s dosage scale in the oracle arm.
- Timing (`l2d_s4_timing.tsv`, 616 timed rows; `log/L2D_4.7.md` §3): median T_fit / stored seconds 0.878; median
  record 0.2 MB. `U2` fits were about 12% faster than the stored fits.

## 3. Scoring of the fits: everything beside row U

### 3.1 Row U on every reading (amendment 4.4 items 1 and 2)

`l2d_s4_rows.tsv` (`n_planned`, `n_base_Cu`, `n_base_Ci`, `n_one_sided`, `word_Cu`, `word_Ci`, `row`, both rules);
medians and intervals from `l2d_s4_words.tsv` (`pair`, raw). `share_failed` is 0 and `pair_loss_share` 0 in every
reading. Only `main` is the row of the stage.

| Reading | Data sets | Cu: median [interval], n_base, word | Ci: median [interval], n_base, word | One-sided units | Row in force | Row strict |
|---|---|---|---|---|---|---|
| **main** | 1,502 | 1.0227 [1.0137, 1.0474], 23, none | 1.0157 [1.0081, 1.0282], 23, open | 34,801 | **none** | open |
| default_arm | 1,502 | 1.0118 [1.0101, 1.0311], 23, none | 1.0065 [1.0024, 1.0113], 23, none | 34,801 | none | none |
| r1 | 720 | 1.0388 [1.0276, 1.0488], 30, none | 1.0161 [1.0091, 1.0192], 30, none | 15,231 | none | none |
| bg-G | 113 | 1.1266 [1.0169, 1.1988], 7, cost | 1.0378 [0.9976, 1.1066], 9, open | 2,288 | open (counts) | open (counts) |
| bg-MG | 133 | 1.0058 [0.9928, 1.0447], 12, none | 1.0057 [0.9871, 1.0103], 12, none | 2,557 | none | none |
| iso | 535 | 1.0208 [1.0025, 1.0504], 23, open | 1.0204 [1.0019, 1.0477], 23, cost | 11,350 | cost | cost |
| chr | 489 | 1.0213 [1.0047, 1.0379], 20, none | 1.0197 [1.0023, 1.0372], 21, open | 10,128 | none | open |
| ctx | 478 | 1.0154 [1.0095, 1.0208], 22, none | 1.0184 [1.0033, 1.0272], 22, open | 13,273 | none | open |
| lit1 | 594 | 1.0274 [1.0227, 1.0548], 8, open | 1.0151 [1.0103, 1.0338], 8, open | 17,165 | open (counts) | open (counts) |
| lit2 | 484 | 1.0084 [0.9966, 1.0206], 7, none | 1.0081 [0.9952, 1.0461], 7, open | 12,369 | open (counts) | open (counts) |
| lit3 | 424 | 1.0194 [0.9999, 1.0674], 8, open | 1.0190 [0.9777, 1.0799], 8, open | 5,267 | open (counts) | open (counts) |
| pilot_out | 1,066 | 1.0263 [1.0125, 1.0315], 23, none | 1.0108 [1.0062, 1.0360], 23, open | 24,802 | none | open |
| pilot_in | 436 | 1.0214 [1.0053, 1.0457], 23, none | 1.0170 [0.9978, 1.0235], 23, open | 9,999 | none | open |

- **The data sets outside the pilot** (1,066; the rule was written after the pilot was seen, amendment 2): row `none`,
  Ci `open` 1.0108 [1.0062, 1.0360]; the same row as the main reading. The pilot's own data sets (436) give `none`
  too, with Ci 1.0170 [0.9978, 1.0235], close to stage 3's 1.0157 [0.9999, 1.0239].
- **What S-3's ruling changes:** in force against strict, the row differs in `main`, `chr`, `ctx`, `pilot_out` and
  `pilot_in` (`none` against `open`): in each, Cu is `none` and Ci `open`. Where Ci is `none` (default arm, r1,
  `bg-MG`) or `cost` (`iso`) the two rules agree.
- Row `iso` `cost`: sentence "U2 costs. On these simulations uncoupling has a material price at sides with data. The
  other ratio: open." Ci 1.0204: median 0.0004 above the tolerance, lower end above 1 (end within 0.005 of a bound;
  the word is unchanged at 200,000 resamples, RC `ref200k_words_fits.tsv`).
- Rows `open` (counts): `bg-G` (7 bases for Cu, 9 for Ci; Cu's word would be `cost`, 1.127) and each single rate (7
  or 8 bases each, because each base belongs to one rate set).
- Against stage 3's pilot (`report/REP_L2d_stage3_Ver2.md`): Cu 1.0247 [1.0065, 1.0394] then, 1.0227 [1.0137,
  1.0474] now; Ci 1.0157 [0.9999, 1.0239] then, 1.0157 [1.0081, 1.0282] now. With all data sets Ci's lower end
  moved above 1, and its median stayed below 1.02.

### 3.2 Tao's point (amendment 4.4 item 3; note 5.3)

`l2d_s4_evt.tsv`, cell `all5`, oracle, lit1-3, raw, base rule "20 units, 3 data sets" (columns `n_units`, `n_base`,
`median_diff`, `lo`, `hi`, `word`, `share_form`, `share_U0`, `low_U0_only`, `low_form_only`, `low_both`,
`low_neither`). `pool3` gives identical numbers (the background data sets hold no such unit).

| Units | Units (used / all) | n_base | Share wrongly low `U0` / `U2` | Per-base difference `U2` − `U0` [interval] | Word | Low: `U0` only / `U2` only / both / neither |
|---|---|---|---|---|---|---|
| all marks, all majors (the reading) | 5,488 / 5,488 | 23 | 0.0364 / 0.0295 | 0 [−0.0066, 0] | no difference shown | 51 / 13 / 149 / 5,275 |
| mark at the informed side alone | 748 / 863 | 12 | 0.1889 / 0.1414 | 0 [−0.0357, 0] | no difference shown | 42 / 1 / 121 / 699 |
| mark at both sides | 4,616 / 4,625 | 21 | 0.0080 / 0.0086 | 0 [0, 0] | no difference shown | 9 / 12 / 28 / 4,576 |
| **at `U2`'s reference**, all marks | 2,022 / 2,038 | 22 | 0.0152 / 0.0137 | 0 [0, 0] | no difference shown | 10 / 7 / 21 / 2,000 |
| at `U2`'s reference, mark at the informed side alone | 0 / 106 | 0 | 0.0660 / 0.0094 | — | too little to tell | 6 / 0 / 1 / 99 |

- The reading with 10 units per base beside gives the same words (all marks: 23 bases; informed mark: 19 bases,
  [−0.0615, 0]; at the reference with the informed mark: 82 units on 6 bases, "too little to tell", fewer than 100
  units). Net form: the same words; all marks 0.0370 / 0.0295.
- Default arm (all marks): 0.0055 / 0.0009, 25 / 0 / 5 / 5,458, "no difference shown". r1 (`both`, all marks): 0.0560 /
  0.0163 on 982 units, 39 / 0 / 16 / 927, "no difference shown" (860 units on 15 bases; 10-unit rule 21 bases).
- The median difference is 0 because in most bases no unit is wrongly low under either form; the interval reaches
  below 0 but not past it, so the rule's word is "no difference shown". Pooled, `U2` puts fewer units wrongly low in
  every row except the mark at both sides (+3). At the informed-mark units, 163 are low under `U0` and 122 under
  `U2` (this report, from the four counts): 7 → 1 at `U2`'s reference and 156 → 121 at other majors. So the pooled
  change is not confined to `U2`'s reference.
- Stage 3's pilot had 19 such `U0` units, all at other majors; on the whole frame 7 of 163 lie at the reference.

### 3.3 M4 to M7 per form (amendment 4.4 item 4)

**M4** (`l2d_s4_cell.tsv`, `pool3`, oracle, lit1-3, `pair`, measures `ratio_raw`, `A0_raw`, `A1_raw`, `msU_raw`,
`cross_raw`; 23 bases, 22,594 one-sided units with a level on 1,225 data sets):

| | `U0` (stored fits) | `U2` |
|---|---|---|
| M4 raw, A0 / A1 | 0.9811 [0.9685, 0.9872] | 0.9989 [0.9960, 1.0017] |
| M4 s / n | 0.9810 / 0.9810 | 0.9985 / 0.9985 |
| A0 (fit) | 0.2140 | 0.2211 |
| A1 (level only) | 0.2266 | 0.2242 |
| msU / cross | 0.00090 / 0.00158 | 0.00052 / 0.00019 |

`U0` reproduces stage 1's main value (0.981; stage-3 report 2.2). `U2` moves M4 to 1: `cross` falls from 0.00158 to
0.00019. Cu on these units (`pair_lev`): 1.0275 [1.0125, 1.0426] `none`.

**M5** (same cell, measures `low_A0_raw`, `low_A1_raw`, `high_A0_raw`, `high_A1_raw`; median over 23 bases):
wrongly low, fit: `U0` 0.0303 [0.0127, 0.0420], `U2` 0.0284 [0.0095, 0.0427]; level only: 0.0287, 0.0333. Wrongly
high, fit: `U0` 0.175, `U2` 0.224; level only 0.207, 0.233. The intervals of wrongly low overlap widely.

**M6** (event chromosomes at the founder; `l2d_s4_m6.tsv`, rows with group `chr` or `ctx`, oracle, lit1-3, scale
`raw`, status `primary`; the table holds two sets of key columns, the first the cell and the second the group and
rate set, and this report reads the second; mean error = fitted − true step):

| Group, case | n (bases) | mean error, fit `U0` / `U2` | wrongly low, fit `U0` / `U2` | mean error, level only `U0` / `U2` |
|---|---|---|---|---|
| `chr`, a (favoured side informed, other not) | 54 (10) | −0.0466 / −0.0192 | 0.056 / 0 | −0.0012 / −0.0112 |
| `chr`, b (other side informed, favoured not) | 20 (2) | +0.0266 / +0.0324 | 0 / 0 | +0.0117 / +0.0026 |
| `ctx`, a | 42 (10) | −0.0069 / +0.0095 | 0 / 0 | +0.0203 / +0.0182 |
| `ctx`, b | 4 (1) | −0.0369 / −0.0276 | 0 / 0 | −0.0337 / −0.0302 |

Under the secondary status (stage 1's information measure), `chr` case a: 47 units (13 bases), mean error −0.0790
against −0.0145, wrongly low 0.149 against 0. Of the 428 founder majors of `chr` and `ctx` in this cell, 311 are
`U2`'s reference (this report, `12_founder.out`), so M6 is read mostly where `U2` uncouples. The counts are small.

**M7** (`l2d_s4_m7.tsv`, class `all`; share wrongly low among karyotypes without cells at the fit that reach 1%
later; pooled, no interval):

| Cell | n | fit `U0` / `U2` | level only `U0` / `U2` |
|---|---|---|---|
| `pool3`, oracle, lit1-3 | 5,345 | 0.0434 / 0.0436 | 0.152 / 0.174 |
| `pool3`, default, lit1-3 | 5,345 | 0.0133 / 0.0120 | 0.033 / 0.043 |
| `pool3`, both, r1 | 3,762 | 0.1199 / 0.1202 | 0.258 / 0.283 |
| `all5`, oracle, lit1-3 | 6,505 | 0.0486 / 0.0483 | 0.159 / 0.182 |

The two forms put the same share of later karyotypes wrongly low (within 0.002), and each far fewer than its own
level. By class (main cell): the class `none` (karyotypes whose unit has no informed side) has the largest share,
0.0895 / 0.0878.

### 3.4 Where `U2` can act, and the other splits (note 5.2; `l2d_s4_cell.tsv`, `l2d_s4_words.tsv`, `pool3`, oracle, lit1-3, `pair`, raw)

| Split, level | Cu: median [interval], word | Ci: median [interval], word | One-sided units / sides |
|---|---|---|---|
| reference: at `U2`'s reference | 1.0286 [1.0212, 1.0419], none | 1.0337 [1.0211, 1.0470], **cost** | 8,375 / 24,455 |
| reference: other major | 1.0204 [1.0090, 1.0255], none | 1.0096 [1.0002, 1.0217], open | 26,426 / 44,338 |
| \|x\| < 0.05 | 1.0164 [1.0081, 1.0355], none | 1.0210 [1.0026, 1.0222], **cost** | 21,868 / 45,198 |
| \|x\| 0.05 to 0.25 | 1.0346 [1.0137, 1.0660], open (22 bases) | 1.0362 [1.0221, 1.0601], **cost** | 5,805 / 11,040 |
| \|x\| ≥ 0.25 | 1.0209 [1.0052, 1.0264], none | 1.0131 [1.0003, 1.0266], open | 7,111 / 12,555 |
| event mark: none | 1.0160 [1.0036, 1.0287], none | 1.0068 [0.9968, 1.0169], none | 29,313 |
| event mark: informed side alone | 0.9820 [0.8727, 1.0010], open (12 bases) | 0.9965 [0.9822, 1.0004], none | 748 |
| event mark: both sides | 1.0446 [1.0166, 1.0681], open (21) | 1.0372 [1.0054, 1.0679], **cost** | 4,616 |
| generator `abm_alfak` | 1.0250 [1.0142, 1.0412], none (7 bases, flagged) | 1.0153 [1.0117, 1.0436], open | 8,405 |
| generator `abm_karst` | 1.0212 [1.0137, 1.0280], none | 1.0157 [1.0028, 1.0281], open | 26,396 |

- At its reference, where `U2` uncouples, it costs most at sides with data (Ci 1.034, `cost`); at other majors Ci is
  1.010 (`open`). Cu is about 1.02 to 1.03 in both.
- Where the informed side alone carries an event mark (Tao's case), Cu is 0.982 (pooled 0.958): `U2` is nearer the
  truth at the side without data there, by about 2%, with an interval from 0.873 to 1.001 that just crosses 1.
- Where both sides carry a mark, `U2` is further from the truth (Cu 1.045, Ci 1.037).
- Why the levels do not sum to 34,801 (this report, `14_fix_sums.out`, from `l2d_s4_units.tsv.gz` and
  `l2d_s4_base.tsv.gz`): a unit enters a cell's `n_units` only when its base has a value there (at least 20 sides from
  at least 3 data sets). The x bins count 34,784: in bin 0.05 to 0.25, 17 of its 5,822 units lie in the one base
  without a value. The event marks count 34,677: with the mark at the informed side alone, 115 of 863 units lie in 11
  bases without a value; with the mark at both sides, 9 of 4,625 in 1 base. Level `none` of the event mark holds the
  units with no mark (25,165) and those with a mark at the side without data only (4,148). With these, both splits
  sum to 34,801.
- Net form: the words above are the same in the net form; across all cells of `l2d_s4_words.tsv` raw and net words
  differ in three `pair_lev` cells only (`all5` oracle lit1-3; `ctx` oracle lit1; `iso` oracle lit1-3), none a reading.

### 3.5 Package D's measures (amendment 4.4 item 5; note 6.5; no band, sign words only)

`l2d_s4_sign.tsv`, reading `main` (columns `median`, `lo`, `hi`, `word`, `better_is`; 23 bases); the `U0` level is the
median over the main cell's data sets of `value_U0` in `l2d_s4_d.tsv.gz` (this report, `10_extra.out`; 725 to 1,491
data sets, `r_large_obs` having the fewest).

| Score (better is) | `U0` level | `U2` − `U0` or R_d [interval] | Word |
|---|---|---|---|
| R_0, R_1, R_2 (lower) | ratios | 1.0044 [1.0036, 1.0147]; 1.0107 [1.0049, 1.0184]; 1.0087 [1.0027, 1.0198] | higher, higher, higher |
| `r_large_all` (higher) | 0.332 | −0.0049 [−0.0124, −0.0009] | lower |
| `r_large_obs` (higher) | 0.419 | −0.0112 [−0.0176, −0.0081] | lower |
| `r_large_unobs` (higher) | 0.331 | −0.0051 [−0.0121, −0.0007] | lower |
| `r_large_event` (higher) | 0.336 | −0.0005 [−0.0031, +0.0050] | no difference shown |
| `r_small` (lower) | 1.225 | +0.0007 [−0.0105, +0.0104] | no difference shown |
| `det_auc` (higher) | 0.605 | +0.0014 [−0.0011, +0.0069] | no difference shown |
| `rmse_d0` / `d1` / `d2` (lower) | 0.126 / 0.179 / 0.214 | +0.0011 / +0.0019 / +0.0017, all intervals above 0 | higher ×3 |
| `spearman_d0` / `d1` / `d2` (higher) | 0.481 / 0.337 / 0.267 | −0.0030 / −0.0128 / −0.0124, all intervals below 0 | lower ×3 |
| `coverage95_d0` / `d1` / `d2` (near 0.95) | 0.892 / 0.973 / 0.988 | −0.0032 / −0.0005 / +0.0001, intervals across 0 | no difference shown ×3 |

- Read as stated: on these simulations `U2`'s fitted landscape is a little further from the truth (error 0.4% to
  1.1% higher at karyotypes with data and one and two steps away), recovers large steps a little less, and ranks
  karyotypes a little worse. Detection, small steps, event steps and coverage show no shift.
- Default arm (`l2d_s4_sign.tsv`, `default_arm`): R_0, R_1, R_2 1.003, 1.011, 1.011, higher; `coverage95_d1`, `d2`
  lower by 0.009 and 0.010; large-step recovery at unobserved karyotypes lower. r1: R_0, R_1 higher, R_2 no difference;
  `r_large_all` −0.025 and `det_auc` −0.030, lower.
- `coverage95` uses a calibrated standard deviation whose constants were fitted on `U0` fits (plug-in note 2.8).

## 4. Forecasts

### 4.1 Presence and how many `U0` forecasts were made anew

`l2d_s4_fc_presence_counts.tsv` (column sums): 4,576 (data set, arm) rows; `K0` completed and passing identity (a)
in 4,576; `T` completed in 4,576; target record present in 4,570. `l2d_s4_fc_presence_shares.tsv`: data sets without
`T` or a target record, `iso` 4 of 895 (0.45%), `bg-MG` 1 of 313, others 0; none above 10%. So **no `U0` forecast was
made anew beyond item R**: the `F-L2d-U0` table has 0 rows (`log/L2D_4.10.md` step 1). The default member is `K0` in
every pair (FC `l2d_s4_fc_counts.tsv`, `n_default_L2d` 0).

### 4.2 Items R, D, S, the probe, identity (a) to (c), classes

| Check | Result | Source |
|---|---|---|
| Item R (70 `F-L2d-U0` runs, 2 per cell of 35) | 70 of 70 identical in the eleven fields (after the rerun with the pinned library; section 6.1) | TAB `l2d_s4_fc_repro_r2.tsv` (`ok`); FC `checks.txt` |
| Probe (34 `F-L2d-U2` runs; one of 35 cells had no eligible row) | 34 of 34 pass; no `karst` namespace loaded by reading the `U2` records | TAB `l2d_s4_fc_probe_r2.tsv` (`pass`); `log/L2D_4.10.md` |
| Item D | 70 pairs, 70 equal | FC `checks.txt` |
| Item S (`K0`, `N`, `T` against package E's stored scores, stage F's parameter set) | each 13,728 compared, 13,728 equal, 0 not compared; largest difference 1.2e-7; 5 tie rows of `win_wasserstein`, none would have differed | FC `l2d_s4_fc_identity.tsv` (`compared`, `equal`, `largest`); FC `checks.txt` |
| Identity (a), (b), (c) | 4,576 / 4,084 / 4,118 asked, 0 failed (main cell 0) | FC `checks.txt` |
| Classes of the 4,576 `F-L2d-U2` rows | 4,084 `ok`, 492 `error` (completed records with recorded outcomes); 0 pending; 0 final failures | `log/L2D_4.10.md` (4.12b); TAB `l2d_s4_fc_classes_u2.tsv` |
| S-4d triggers | guard refusal 0; crash with exit 1: 0; final failures 0 of 4,576; engine errors recorded where the default has none 0 of 4,576 | TAB `l2d_s4_fc_failed_share_u2.tsv` (`value`, `holds` FALSE) |

The 492 recorded outcomes are the same at the same units in the default member: in all 13,728 units (4,576 rows × 3
horizons) the status of `F-L2d-U2` equals that of the default member (this report, `13_lost.out`, from FC
`l2d_s4_fc_units.tsv.gz`). In the main cell, 618 of 4,506 planned units are lost: 579 "fit has no map: no frequent
karyotypes detected for minobs = 10", 36 "no start cell on the map" (both members, so counted in `n_lost_several`
615), and 3 "no target record" (no valid truth) (FC `l2d_s4_fc_cells.tsv`; this report, `13_lost.out`).

### 4.3 Row F on every reading (amendment 5.5; note 10.3)

FC `l2d_s4_fc_rowF.tsv` (`n_base`, `n_fail_den`, `n_fail_num`, `D`, `D_low`, `D_high`, `gamma`, `gamma_low`,
`gamma_high`, `margin`, `word`, `row`, `label_F`). Every reading: `n_fail_num` 0, word `none`, row `none`, label_F
`no change`. Only `main` is the row of the stage.

| Reading | n_base | Units | D [interval] | Γ [interval] | margin |
|---|---|---|---|---|---|
| **main** | 23 | 3,888 | −0.00025 [−0.0060, +0.0020] | 1.342 [1.118, 1.462] | 0.134 |
| default_arm | 23 | 3,888 | +0.0041 [−0.0004, +0.0156] | 1.459 [1.317, 1.664] | 0.146 |
| r1 | 30 | 2,151 | +0.0200 [−0.0051, +0.0261] | 1.139 [1.009, 1.562] | 0.114 |
| iso | 23 | 1,560 | +0.000004 [−0.0060, +0.0024] | 1.123 [0.837, 1.744] | 0.112 |
| chr | 21 | 1,146 | −0.00019 [−0.0075, +0.0006] | 1.352 [1.007, 1.444] | 0.135 |
| ctx | 22 | 1,182 | −0.00073 [−0.0050, +0.0012] | 1.328 [1.001, 1.545] | 0.133 |
| bg-G | 9 | 246 | −0.00017 [−0.0168, +0.0341] | 1.361 [0.112, 1.587] | 0.136 |
| bg-MG | 12 | 378 | +0.0016 [−0.0033, +0.0371] | 1.009 [0.635, 1.354] | 0.101 |
| h11 | 23 | 1,296 | −0.0015 [−0.0036, +0.0002] | 0.536 [0.497, 0.799] | 0.054 |
| h26 | 23 | 1,296 | −0.00019 [−0.0044, +0.0018] | 1.164 [1.009, 1.373] | 0.116 |
| h70 | 23 | 1,296 | −0.00022 [−0.0135, +0.0057] | 1.670 [1.450, 2.256] | 0.167 |
| abm_alfak | 7 | 942 | +0.0014 [−0.0175, +0.0109] | 1.394 [0.878, 1.809] | 0.139 |
| abm_karst | 23 | 2,946 | −0.0014 [−0.0060, +0.0020] | 1.360 [1.088, 1.533] | 0.136 |
| lit1 | 8 | 1,773 | −0.0063 [−0.0154, +0.0119] | 1.496 [0.973, 1.793] | 0.150 |
| lit2 | 7 | 1,374 | −0.00025 [−0.0060, +0.0103] | 1.377 [1.118, 1.575] | 0.138 |
| lit3 | 8 | 741 | +0.0005 [−0.0081, +0.0054] | 1.152 [0.724, 1.417] | 0.115 |
| pilot_out | 23 | 2,778 | +0.0005 [−0.0031, +0.0031] | 1.254 [1.169, 1.508] | 0.125 |

- The sentence of `default_arm` ends with the caveat of note 10.3: "In the default arm the true-landscape forecast
  runs at the population's own rate and the two members at 5e-5. The headroom here therefore holds the gap of the
  rate as well as of the landscape, the margin is wider than in the main cell, and `none` is easier to reach."
- Every D interval lies far inside its margin: the widest, `bg-G`, spans 0.051 against ±0.136.
- `D_wide` (main): −0.00025 [−0.0060, +0.0052] (FC `l2d_s4_fc_cells.tsv`, `D_wide`, `D_wide_low`, `D_wide_high`).
- The main cell's D equals lit2's D: the median base of the 23 is a lit2 base (each base belongs to one rate set).

### 4.4 The other paired measures (amendment 5.4; FC `l2d_s4_fc_cells.tsv`, `pool3`, stratum `all`)

Sign words by note 6.5 (`higher` when the lower end is above 0, `lower` when the upper end is below 0, else "no
difference shown"; this report applies the rule to the stored intervals). Better is lower for `wasserstein_pred` and
`angle` (Γ is negative there), higher for the four wins.

| Measure | Main: D [interval] | Default arm | r1 |
|---|---|---|---|
| `wasserstein_pred` | −0.0013 [−0.0031, +0.0008] | −0.0066 [−0.0123, +0.0019] | −0.0028 [−0.0050, +0.0002] |
| `angle` | +0.173 [−0.037, +0.424] | −0.169 [−0.484, +0.211] | −0.196 [−0.662, +0.069] |
| `win_overlap` | 0 [0, +0.0062] | +0.0062 [0, +0.0256] | +0.0046 [0, +0.0185] |
| `win_cosine` | 0 [0, +0.0064] | +0.0031 [−0.0062, +0.0218] | +0.0139 [0, +0.0185] |
| `win_euclidean` | 0 [−0.0123, +0.0031] | +0.0062 [0, +0.0154] | 0 [0, 0] |
| `win_wasserstein` | +0.0064 [0, +0.0131] | +0.0085 [0, +0.0128] | 0 [0, +0.0185] |

Every entry: "no difference shown".

**Position between the neutral and the true-landscape forecast** (FC `l2d_s4_fc_position.tsv`, `log_score`, stratum
`all`): main cell, default member −0.260 [−0.415, −0.106], `U2` −0.263 [−0.409, −0.120] (G_T 1.089); default arm
−0.487 and −0.485; r1 −0.026 and +0.001. In the oracle arm both KARST forecasts score below the neutral forecast on
this measure, and `U2` leaves the position where it is. By horizon (main): 11 days −0.882 / −0.888, 26 days −0.268 /
−0.257, 70 days −0.175 / −0.171.

**Fig. 2d** (FC `l2d_s4_fc_fig2d.tsv`, member `pair`, horizon `all`): main `diff` +0.0014 [−0.0029, +0.0058], no
difference shown; default arm +0.0090 [+0.0018, +0.0162], higher (`U2`'s rank correlation of the distance moved is
higher by about 0.01 on levels of 0.68 to 0.89); r1 +0.0014 [−0.0053, +0.0095], no difference shown.

### 4.5 Map facts: where `U2` changed the map

FC `l2d_s4_fc_mapfacts.tsv`. In the main cell 1,309 of 1,502 pairs have two maps (the others have none under either
fit); the karyotypes are the same in all (`n_keys_differ` 0). In every pair with maps, values differ both inside and
outside the fit's domain (`share_pairs_diff_in`, `share_pairs_diff_out` 1). Median of the per-pair largest absolute
difference: 0.053 inside, 0.081 outside (largest 0.50 and 0.66); relative to the largest default value: 0.18 inside,
0.28 outside. Default arm: 0.042 and 0.069; r1: 0.052 and 0.083.

Does the forecast difference follow the map change inside or outside the domain? (this report, `10_extra.out`, from
FC `l2d_s4_fc_units.tsv.gz` and `l2d_s4_fc_pairs.tsv.gz`, main cell, 1,296 data sets with evaluable units): the
per-data-set absolute log-score difference has a rank correlation of 0.44 with the largest map change inside the
domain and 0.44 with that outside it, and the two map changes correlate 0.95 with each other. The stage cannot tell
which of the two drives the forecast difference; both move together. The per-data-set difference has median
absolute size 0.0068 nat per cell, is above 0 in 47% of data sets and exactly 0 in 3%.

## 5. What drives each number

### 5.1 The simulator

- **No general direction.** The simulated landscapes give gain and loss no systematic difference. Every row here
  says what `U2` costs on these landscapes. None says whether a separate gain or loss coefficient helps on real data,
  and no simulation of this kind can show that (caution 2).
- **What the tables show at sides without data.** `U0`'s fitted step there is nearer the truth than its own level
  (M4 0.981 [0.969, 0.987]); `U2`'s is not (M4 0.999 [0.996, 1.002]). `cross` (how far the fit's departure from its
  level follows the true departure) is 0.00158 under `U0` and 0.00019 under `U2` (section 3.3). So `U0`'s value at a
  side without data follows the truth a little through what it takes from the informed side, and `U2`'s much less.
  Cu's departure from 1 (+2.3%) goes with this. The tables do not split Cu into parts, so this is an association, not
  a decomposition. This stage did not measure the true coupling of the two sides, so it does not show why the
  borrowing carries information in this simulator.
- **Units whose informed side alone carries an event mark.** There `U2` is nearer the truth at the side without
  data (Cu 0.982 [0.873, 1.001]; Tao's point 0.189 → 0.141 pooled; M6 `chr` case a, mean error −0.047 → −0.019).
  These units are few (748 to 863 of 34,801 one-sided units, 12 to 19 bases), and no interval resolves the
  difference. Where both sides carry a mark, `U2` is further from the truth (Cu 1.045 `open`, Ci 1.037 `cost`).
- **Rate.** r1, the lowest rate, has the highest Cu of the readings with at least 10 bases (1.039); the default
  arm, where the fit's rate is below the generating rate of lit1 to lit3, has the lowest (1.012). The single lit
  rates have 7 or 8 bases each and show no order (1.027, 1.008, 1.019).
- **Forecasts.** The engine reads only the map's karyotypes, mean values and parent. `U2` changes every map a little
  (median largest change 0.05 to 0.08 in fitness), and that moves the log score by a few thousandths of a nat per
  cell against a headroom of about 1.3 (D −0.00025, Γ 1.342 in the main cell).

### 5.2 The form

- **`U2` uncouples only at its reference.** There it costs most at sides with data (Ci 1.034 `cost`). Its columns
  count copies from the reference in straight lines with no curvature, and one scale replaces two (plug-in note
  2.3), so its fitted values change at every major, not only at the reference. The tables show a smaller cost at sides
  with data at other majors (Ci 1.010, `open`) and a cost near the centre (|x| < 0.05: Ci 1.021 `cost`); they do not
  attribute it to a part of the form.
- **At the founder of event data sets**, which is `U2`'s reference in 311 of 428 cases (M6): in `chr` case a, 3 of
  54 units (10 bases) are wrongly low under `U0` and 0 under `U2`; under the secondary reading 7 of 47 units (13
  bases) against 0. The counts are small and carry no interval.
- **In the default arm** both forms fit with a rate below the generating one; the two are closer there (Cu 1.012,
  Ci 1.007, both `none`).

## 6. Incidents, stops and the re-computation

### 6.1 Stops and corrections during stage 4 (facts from the main log, given in the brief, and the step logs)

- **Start checks** (step 4.8): identity 40/40, carry-over 576 fits all pass, failed share 0; start gate written at
  00:56 (`log/gate_l2d_s4_start.txt`, line 4).
- **A read outside the guard** (01:18): the fit runner read two lines of a task table with a `split` column outside the
  guard (`log/L2D_4.9.md`); Tao ruled at 01:23 that it was not a forbidden read.
- **S-4b** (01:34): item R differed in 70 of 70 runs, and the probe failed check (b) in 34 of 34, only in the engine's
  build id (`log/L2D_4.10.md`, `log/L2D_4.11d.md`). Cause: today's runs loaded the container image's alfakR, package
  E's forecasts the study's pinned build `lib_alfak_dev_f93b2d2`; every forecast number was identical. The brief of
  step 4.10 had not named the library (a run-configuration omission). Tao chose option A (01:50): the 104 records set
  aside (suffix `.superseded_image_alfakR_20261219`) and rerun with the pinned library; item R 70/70 identical, probe
  34/34 pass (`l2d_s4_fc_repro_r2.tsv`, `l2d_s4_fc_probe_r2.tsv`); every later forecast used the same library.
- **Forecast cells file** (03:20): the first tables job named a fit-only cells file; package E's own forecast cells
  file `results/qualification/truth_invalid_cells.tsv` (cc84881a…) was used instead; an execution correction, not a
  rule change (protocol r3).
- **S-4c, first** (03:30): item S failed in 54 of 41,184 rows (`log/L2D_4.13s.md`): for 6 `abm_karst` data sets whose
  true-landscape run had errored, stage 4 wrote the status "no target record" where package E writes "no target
  record: <message>"; no measure differed. Tao chose (a) (11:29): unit code Ver3, all 2,828 unit tasks rerun into
  `fc_units_u3/`, protocol r4. Tables `s413c`: item D 70/70, item S 13,728/13,728 for each of `K0`, `N`, `T`, item R
  70/70, identity (a), (b), (c) 0 failed (`log/L2D_4.13r.md`).
- **S-4c, second** (18:52): the re-computation disagreed in four forecast side columns; Tao chose a targeted check
  first; its outcome is section 6.2.
- **S-4d**: not triggered (section 4.2).

### 6.2 The re-computation's verdict (steps 4.14 and 4.15d)

Sources: `log/L2D_4.14.md`, RC `comparison_all.tsv` (`n_compared`, `n_agree`, `max_abs_diff`), RC
`disagreements_all.tsv`, RC `ref200k_words_fits.tsv`, `log/L2D_4.15d.md`, DG `*_summary.tsv`, `*_fourway.tsv`.
Independent code (`R/kn_l2d_s4_recompute.R`, another agent) from the unit, later, fit and D tables and the forecast
unit and pair tables, with the bootstrap seed rule given.

**Verdict: agree, with these reservations explained.**

- **Fits, all agree:** 146,443 base rows (largest difference 4.3e-13), 13,092 cells (medians, interval ends, pooled,
  seeds, keys; largest 5.3e-14), 1,226 words, 980 rows of Tao's point, the 26 rows of row U with their sentences, 234
  sign words, 1,071 counts, 322,482 rows of the D table. Interval ends are reproduced exactly (the seed rule was given
  this time, unlike stage 3).
- **Forecasts, agree** on the 3,402 cells' counts, D, Γ, their intervals, D / Γ, status, keys and seeds (largest 5e-10);
  all 17 rows of row F (word, row, sentence); the counts table.
- **Reservation 1, near-bound words.** 619 words have an interval end within 0.005 of a bound. Against 200,000
  resamples 616 keep their word and 3 change: `all5`/oracle/lit1-3/`pair_lev`/Cu net `open` → `none`;
  `ctx`/oracle/lit1/`pair_lev`/Cu raw `none` → `open`; `iso`/oracle/lit1-3/`pair_lev`/Cu raw `open` → `none`. None
  enters a row (rows use the `pair` set). Main Cu: [1.0137, 1.0474] at 10,000 resamples, [1.0137, 1.0274] at 200,000;
  `none` under both. r1 Cu: upper end 1.0488 against 1.0472; `none` under both. The cause is the quantile of a
  discrete median (it jumps between base values), as in stage 3.
- **Reservation 2, `D_wide` intervals** (131 lower and 152 upper ends of 3,402 differed, up to 0.44 and 1.14). Cause
  (4.15d): `D_wide` resamples with its own seed key (`_wide` in the stratum field), which the note does not name and
  4.14 did not have; with it, 248 of 248 cells match. The stored values are right by their code. No word or row
  uses `D_wide`.
- **Reservation 3, `ratio_high` (1 cell) and the position table** (pos 8, pos_low 27, pos_high 2 values; largest 4.1e-6):
  12-digit rounding of the stored unit file, amplified by a small Γ or G_T in the divisor. On full-precision input both
  codes give the stored values (0 differences).
- **Reservation 4, Fig. 2d** (`rho` 44, `rho_U2` 22, `rho_default` 22, `diff` 18 values, largest 8e-6): the same
  rounding, which reorders near-tied ranks. Also four small cells (`chr` and `ctx` at lit3, both arms; 34 units per
  horizon in 6 bases) whose interval ends differ by up to 0.056 (`chr`/oracle/lit3: stored upper end 0.0618, 4.14
  0.0061): a reading the note leaves open. 4.14 applied the 20-unit rule again inside each resample; the scorer,
  following the library function the note names (`kl1f_rho_pair`, horizons fixed from the full table), does not. No
  reading cell is among them.
- **Not re-computed** (definitions outside 4.14's allowed reading): M4 to M7 base and cell values (A0, A1, msU,
  cross, wrong-way shares), `m6`, `m7`, fit health, `later`, stage F's label, the map facts. These numbers rest on the
  scorer alone.
- No stored table and no conclusion row changes; the stored tables stand.
- **Tao's choice after the targeted check** (2026-12-19 20:00 EST, "Keep all three defaults and proceed": all three as default,
  unchanged; go on): the three optional items of step 4.15d stay as they are: the re-computation's `D_wide` key line,
  the note's "Key:" line, and the reading of the Fig. 2d interval. No note or table was changed.

## 7. Compute used

From the step logs (sacct as each runner recorded it) and `log/L2D_hpc_actual.md` (stage-4 lines). The Mac copy of
`log/L2D_hpc_actual.md` holds only the two stage-4 diagnostic lines; every other figure below is the sacct line of the
named step log.

| Item | Tasks | CPU-h | Estimate | Source |
|---|---|---|---|---|
| First fit array (40 `L2d-U0` + 616 `U2`) | 656 | 11.72 | 12.40 | `log/L2D_4.7.md` §2 |
| Main fit array | 3,960 | 71.74 | 58.1 (+23%) | `log/L2D_4.9.md` |
| Item R + probe, first run (set aside, S-4b) | 104 | 3.16 | 3.6 | `log/L2D_4.10.md` step 3 |
| Item R + probe, rerun with the pinned library | 104 | 3.13 | 3.1 | `log/L2D_4.10.md` (4.10b) |
| `U2` forecasts | 4,576 | 120.05 | 138.1 | `log/L2D_4.10.md` (4.12) |
| Fit units (20 parts) | 20 | 3.90 | 4.4 | `log/L2D_4.10.md`, section 4.13 |
| Forecast unit tasks, first run (superseded at S-4c) | 2,828 | 13.21 | under 20 (note); 13.6 for the last 2,728 | same |
| Forecast unit tasks, Ver3 (`fc_units_u3`) | 2,828 | 13.20 | 13.4 | `log/L2D_4.13r.md` |
| Forecast tables `s413c` | 1 | 0.39 | — | `log/L2D_4.13r.md` |
| Diagnostics of S-4c (4.13s, 4.15d) | 2 | 0.74 | 1.5 to 3 (4.15d) | `log/L2D_hpc_actual.md` |
| Small jobs (checks, task tables, presence, prepare, repro, probe, classify, summary, two failed tables jobs), by wall time at one core | about 35 jobs | under 1 | under 1 each | step logs |
| **Total** | | **about 242** (241.2 by sacct + under 1) | approved: expected about **271**, upper about **428** | |

- The re-computation 4.14 ran on the Mac (no HPC). The jobs of step 4.6 (frame, stored, identity set, tasks) are in no
  file this report read; the note estimated them under 1 CPU-h.
- Of the 242, about 16.4 CPU-h is work set aside or superseded (first item R and probe 3.16; first forecast unit run
  13.21) and 0.74 diagnostics.
- Fits and their scoring: 83.5 + 3.9 + about 0.1 = about 87.5 (approved about 90). Forecasts in force: 3.13 +
  120.05 + 13.20 + 0.39 = 136.8.
- The main fit array exceeded its estimate by 23% (the 8G tier by 32%), below the standing stop at 50%. No `U0`
  forecast beyond item R was needed, so the upper bound's 156.5 CPU-h for them was not used. Add-hours monitors are
  not counted.

## 8. Limits

1. **The frame is conditioned on `U0`'s success.** Stage 1 dropped 142 data sets whose default oracle fit had ended in
   error (140 at lit3); `U2` was not tried on them (Q5: no). A form that would fit where `U0` failed is not seen.
2. **The rule was written after the pilot was seen**, and 476 of the 2,828 data sets were in it. Row U's tolerances
   (0.05, 0.02) and its row table were fixed before the pilot; row F's margin was O-L1e's and its word pattern was
   chosen before any `U2` forecast existed; for package D's measures nothing was fixed before the pilot, so they are
   read with sign words and no band (Q2 (A)). The data sets outside the pilot give the same row U (`none`, Ci `open`)
   and the same row F (`none`).
3. **S-3's ruling and the strict reading.** Under the rule as first approved, row U would be `open` (Ci 1.0157
   [1.0081, 1.0282] is not inside [0.98, 1.02]). The ruling was made for the pilot's size; stage 4 carried it over by
   Tao's Q1.
4. **Reference-only uncoupling.** `U2` unties the sides only at the karyotype with the most cells (24% of one-sided
   units). This stage cannot show what an uncoupling at every major would do; that would be a new form (gate item (b)).
5. **Stage 3's accepted gradient control and mode counts.** One `U0` control failed the finite-difference check in
   stage 3 and Tao accepted it as a limit of that check; stage 3 found a lower extra start in 2 of 15 data sets for
   `U0` and 1 of 15 for `U2`. Neither was repeated here.
6. **Forecast limits** (amendment 5.5): one engine, which is not the generator of the ABM-Karst populations, so the
   true-landscape forecast is a ceiling in name only; a forecast reads only the map's karyotypes, values and parent;
   complete cases; development data reused; many cells and no correction for multiplicity; the forecast is the mean
   of 5 replicates. In the default arm the headroom holds the rate gap as well. 615 of 4,506 main-cell units have no
   forecast under either member (no map or no start cell), so row F reads 3,888.
7. **No noise floor** was measured for the forecast pair; the `U2` map differs from the default map in every pair, so
   item D compares few pairs and a floor has no counterpart.
8. **Simulations with no general loss-gain asymmetry** (caution 2). A simulation shows what `U2` costs in the
   simulator, not whether it helps in real data.
9. **Development evidence, not confirmation.** Every number is on the study's development simulations; the intervals
   are exploratory.
10. **Small cells.** Single rates have 7 or 8 bases; `bg-G` 7 to 9; the informed-mark units 12 to 19 bases;
    `abm_alfak` 7 bases. Interval ends of a median over few bases jump (section 6.2, reservation 1).
11. **Numbers not re-computed independently:** M4 to M7, fit health, the map facts, stage F's label (section 6.2), and
    every "(this report)" number.

## 9. Files

- This report: `report/REP_L2d_stage4.md`. No figures.
- The report's scripts and outputs (every table read in R after `kn_split_guard_start()`, one process at a time):
  `results_local/l2d_s4_report/01_headers.R` to `13_lost.R` and their `.out` files. No table read had a column named
  `split`. `l2d_s4_m6.tsv` has duplicated column names (`group_set`, `arm`, `rate_set`, `form` twice: the cell key,
  then the group, rate set and scale); a reader of that table should know.
- Inputs: TAB (the tables named in the brief); FC (all 11 files); RC (`comparison_all.tsv`, `disagreements_all.tsv`,
  `ref200k_words_fits.tsv`); DG (summaries); the step logs `log/L2D_4.7.md`, `4.9`, `4.10`, `4.11d`, `4.13s`,
  `4.13r`, `4.14`, `4.15d`; `log/L2D_hpc_estimates.md`, `log/L2D_hpc_actual.md` (stage-4 lines); the gate files
  `log/gate_l2d_s4_start.txt`, `log/gate_l2d_s4_fc.txt`; the amendment, the note, the plug-in note and the stage-3
  report as the brief names them.

## Changes from the first version

Made after the number check (`log/L2D_5.1_check.md`). None changes a number, word or row of the main reading.

1. The key to every code now stands before the outcome (section 1, "read first"); the short code list is merged into
   it. Added or widened entries: informed side, one-sided unit, rows U and F, main cell, the words, the rule in force
   and the strict reading, Q1 to Q6, sign words, `pair_loss_share`, x and its bins, level and kernel term, founder,
   every reading name (`h11`, `h26`, `h70`, `pilot_in`, `pilot_out`, …), pilot, E1, D, Γ and row F's words, default
   member, evaluable unit. Caution 2 glosses `U2` where it first appears.
2. Section 6.2: Tao's choice of 2026-12-19 20:00 EST to leave the three optional items of step 4.15d unchanged.
3. Sections 5.1 and 5.2 state what the tables show, without an explanation stated as fact: the sentence on Cu's
   departure from 1 is now an association; the sentence on the signs of true gain and loss steps is removed (no table
   of this report shows it); M6 at the founder is given with its counts (3 of 54 units in 10 bases; 7 of 47 in 13
   bases on the secondary reading). Section 3.2: the closing explanation is replaced by what the counts show.
4. Rounding, to 4 decimals by the usual rule: 3.1 lit2 Ci upper end 1.0461 (was 1.0462), lit3 Ci median 1.0190 (was
   1.0191); 3.4 \|x\| < 0.05 Cu median 1.0164 (was 1.0165), event mark none Ci lower end 0.9968 (was 0.9969). All
   values of the tables of 3.1 and 3.4 were printed again at 4 decimals (`15_round.out`) and compared.
5. Section 6.1: the start gate time is 00:56, from the gate file.
6. Section 3.4: why the x bins (34,784) and the event marks (34,677) do not sum to 34,801 (`14_fix_sums.out`).

