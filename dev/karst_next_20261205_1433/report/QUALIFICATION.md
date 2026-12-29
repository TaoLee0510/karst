# Qualification of the simulated landscapes, populations and data sets (C8)

Study `dev/karst_next_20261205_1433`, package C, step C8 (PLAN_Ver4.md 7.4, 7.5). Feeds gate G-A.
Report author: claude-opus-5-5 (phase 3; substitute for Fable 5.2, PLAN_Ver4.md 16). Runs: claude-sonnet-5-5
(phases 1 and 2, `log/C8.md`). Number check: separate brief (Sonnet 5.5 high).
Written 2026-12-11 10:40 EST.

**Scope.** Truth only. Development half only: 915 + 305 development landscapes, 1,600 development
populations, 17,600 development data sets. No sealed item was opened. No fit of any method was run or
read, so this report holds no fit result. Every number below comes from a file in
`results/qualification/` (paths relative to the study folder) or from a log, cited at the point of use.
Where a number is a count or quantile taken from a table, the filter is written beside it.

---

## 1. Verdicts at a glance

| Rule | What it asks (PLAN_Ver4.md 7.5; DESIGN 3.4, 9) | Decides on | Result | Source |
|---|---|---|---|---|
| Q1 patches | V_B at the matching radius above the controls' pooled 95th percentile in at least 12 of 15 landscapes, for the 12 main patchy conditions at patch 2 and 4 | ABM-Karst | **Met, 12 of 12** | `q1_verdict.tsv`, `q1.tsv` |
| Q2 tails | Median excess kurtosis above every single-wavelength control's median, patchy conditions, landscapes with wavelength span at least 4 | ABM-Karst | **Met, 18 of 18** | `q2.tsv`, `q123_verdict.tsv` |
| Q3 heights | Peak-height spread larger with η = 0.5 than with equal heights | ABM-Karst | **Met** (paired median +0.0949; 15 of 15 larger) | `q3.tsv` |
| Q4 informative | Informative rule in at least 8 of 15 development base landscapes, at `T2-i2-d2` | ABM-Karst main | **59 of 61 informative.** 2 selection-poor, neither a main patchy condition | `q4.tsv` |
| Q5 within-data mixing | Share of populations crossing at least 2 patches; below 20% means "mixed between data sets" | reported, no pass rule | 25 conditions mixed within, 6 mixed between, 30 not evaluable | `q5.tsv` |
| Span | Each judged column spanned by the pooled simulated bag | report (DESIGN 8.2) | **10 of 10 spanned**, median inside 10 of 10 | `t0_span.tsv`, `t0_span_summary.tsv` |

The stop rule of PLAN_Ver4.md 7.5 (Q1, Q2 or Q3 fails for the main patchy conditions) does not apply.
The phase 2 stop rule (Q4, Q5 or span fails for the main patchy conditions) does not apply either.
Nothing was changed after any result.

Figures:
- `results/qualification/figures/q4_informative.pdf` and `.png` (Q4 per condition, ABM-Karst main).
- `results/qualification/figures/q5_by_level.pdf` and `.png` (Q5 by level, both generators).
- `results/qualification/figures/t0_span.pdf` and `.png` (card range against the simulated bag).

---

## 2. Q1 to Q3: the landscapes

Run in phase 1 on the Mac (`log/C8.md`, phase 1). 1,220 jobs: 915 ABM-Karst and 305 ABM-alfak
development landscapes. 0.29 CPU-h, mean 0.87 CPU-s per job, longest 3.06 s
(`landscape_run_time.tsv`).

### 2.1 Q1 (V_B decides; Tao's ruling 2026-12-05, PLAN_Ver4.md 16)

Thresholds: the 95th percentile of V_B over the 4 × 15 = 60 control landscapes (`G-w0p2`, `G-w0p4`,
`G-w0p8`, `G-w1p6`). ABM-Karst: 0.0246 at r = 2, 0.0149 at r = 4 (`q1.tsv`, column `threshold`).

ABM-Karst, the 12 rule conditions (`q1.tsv`, `statistic == "V_B"`, `in_rule == TRUE`):

| Condition | Radius | Above threshold, of 15 |
|---|---|---|
| `MG-J{2,3,4}-P2-{g,s}` (6) | 2 | 15 each |
| `MG-J2-P4-g` | 4 | **13** (lowest) |
| `MG-J2-P4-s` | 4 | 14 |
| `MG-J3-P4-g`, `MG-J4-P4-g`, `MG-J3-P4-s`, `MG-J4-P4-s` | 4 | 15 each |

The share S (the plan's original statistic) is reported beside with the same rule. It is above its
threshold in 0 landscapes of the 12 rule conditions, for both generators (`q1.tsv`, `statistic == "S"`).
It decides nothing.

### 2.2 Q2

ABM-Karst: the 18 patchy conditions have median excess kurtosis 0.484 (`MG-J2-P8-g`) to 5.30
(`MG-J2-P4-s`). The largest control median is 0.0254 (`G-w0p8`). The landscapes used are those with
wavelength span at least 4: 5 to 15 of 15 per condition (`q2.tsv`, `n_subset`; J = 2 has the fewest:
11 at P2, 9 at P4, 5 at P8).

### 2.3 Q3

ABM-Karst, `MG-J3-P4-g` against `MG-J3-P4-g-eqh` on the same 15 base seeds: median paired difference
of `peak_sd` +0.0949; larger in 15 of 15; medians 0.244 against 0.153. No unconverged hill-climb start
(`q3.tsv`).

### 2.4 Measured patch size (DEFINITION.md 9.3; reported)

ABM-Karst (`patch_size.tsv`): nominal 2 measures 1.90 to 2.29; nominal 4 measures 3.97 to 4.81 for the
six main patchy conditions, and for the variants 3.87 (`MG-J3-P4-g-match`), 3.93 (`MG-J3-P4-g-eqh`) and
3.70 (`MG-cont-P4-g`); nominal 8 measures 5.73 to 8.28. The J = 3
P8 conditions are the low ones (5.73, 5.91). Note: the phase 1 log gives the P4 range as 3.87 to 4.81;
it left out `MG-cont-P4-g`.

---

## 3. Q4: informative conditions

Rule (DESIGN 9): a base landscape passes when a karyotype other than the founder holds at least 1% of
the cells by the last training day (the frozen column `informative`). Judged at `T2-i2-d2` (last
training day T0 + 26), ABM-Karst main populations, each at its own literature level. At least 8 of 15
must pass.

**Result** (`q4.tsv`, `decides == TRUE`): 59 of 61 informative. Per condition the median is 11 of 15,
the range 4 to 15. Every main patchy condition passes with 10 to 12 of 15.

| Selection-poor (stays in, labelled) | Informative of 15 | By level, lit1 / lit2 / lit3 / lit4 |
|---|---|---|
| `MD-G0p8-chr-x2` | 7 | 4/4, 3/3, 0/4, 0/4 |
| `N-flat` (no selection, as expected) | 4 | 0/4, 4/4, 0/3, 0/4 |

**At `lit4` almost nothing is informative.** In the 18 main patchy conditions every `lit4` landscape
fails (0 of 3 or 0 of 4; `q4.tsv`, column `lit4`). Pooled over conditions (`q4_by_t0_level.tsv`,
`design_id == "T2-i2-d2"`, summed over T0):

| ABM-Karst | lit1 | lit2 | lit3 | lit4 | r1 |
|---|---|---|---|---|---|
| Informative / present | 225 / 240 | 230 / 230 | 196 / 224 | **4 / 221** | 232 / 285 |
| T0 = 30 | 106 / 118 | 118 / 118 | 123 / 139 | 3 / 135 | 135 / 168 |
| T0 = 60 | 119 / 122 | 112 / 112 | 73 / 85 | 1 / 86 | 97 / 117 |

This was known in advance (DESIGN 9, 17 point 7). At `lit4` the label "selection-poor" can mean "rate
too high for any clone to reach 1%". The same holds beside for ABM-alfak (2 of 75 at `lit4`).

**The other last training days** (`q4_by_design.tsv`, ABM-Karst main): selection-poor conditions are 3
at `T2-i1-d2` (the two above and `MF-D-c2`, 7 of 15), 2 at `T2-i2-d2`, `T2-i3-d2` and `S4-d2`, and 1 at
`S8-d2` (`MD-G0p8-chr-x2` only).

**Total-variation distance, T0 to the last training day** (reported, no rule; `tv_t0_last.tsv`,
`T2-i2-d2`). Median for ABM-Karst: lit1 0.29, lit2 0.53, lit3 0.82, lit4 0.999, r1 0.13. So the true
population moves inside the training window at every level. At `lit4` it moves almost completely but
stays spread over rare karyotypes, which is why Q4 fails there.

---

## 4. Q5: mixing within data sets (reported, no pass rule)

Measure: share of populations whose karyotypes at 1% (by the last training day) lie in at least 2
patches (dominant gate component). Defined only for conditions with a softmax gate. At the reference
design `T2-i2-d2` (`q5.tsv`).

ABM-Karst main, 61 conditions:
- **30 not evaluable**: the conditions without a patch measure (5 controls, 3 global mixtures, 10 pure
  levels of M-F, 12 driver conditions). Note: the phase 2 log calls the 61 "patchy ABM-Karst main"; the
  count is over all 61 conditions.
- **25 mixed within data sets** (share at least 0.20).
- **6 mixed between data sets** (share below 0.20): `MF-E-P4-g` 0.17, `MF-E-P4-s` 0.17, `MF-P-P4-g`
  0.08, `MF-P-P4-s` 0.18, `MG-J2-P8-s` 0.17, `MG-J4-P8-g` 0.17. Two are main patchy conditions (both P8).
- Evaluable populations per evaluable condition: 11 to 14 of 15 (`n_evaluable`); the missing ones are
  mostly `lit4` landscapes with no karyotype at 1%.

The label depends on the design (`q5_by_design.tsv`, ABM-Karst main): "mixed between" for 8 conditions
at `T2-i1-d2`, 6 at `T2-i2-d2`, and 1 at `T2-i3-d2`, `S4-d2` and `S8-d2`.

By level and by patch, pooled over conditions (`q5_by_level.tsv`, `q5_by_patch.tsv`):

| Share crossing at least 2 patches | lit1 | lit2 | lit3 | lit4 | r1 |
|---|---|---|---|---|---|
| ABM-Karst | 0.31 (n 122) | 0.59 (118) | 0.40 (112) | 0.00 (13) | 0.16 (180) |
| ABM-alfak | 0.35 (43) | 0.53 (34) | 0.47 (43) | 0.00 (3) | 0.13 (60) |

| Share crossing at least 2 patches | patch 2 | patch 4 | patch 8 |
|---|---|---|---|
| ABM-Karst main | 0.64 (n 67) | 0.37 (227) | 0.38 (71) |
| ABM-Karst r1 | 0.07 (30) | 0.18 (120) | 0.20 (30) |

The `lit4` value rests on 13 populations and says little.

---

## 5. Span of the first and second time points (DESIGN 8.2)

**Bag.** Every training time point of the nine two-time-point designs (day T0 and T0 + 11, 26, 70; depths
65, 220, 640 cells) of the ABM-Karst main development populations, levels pooled as drawn. 12 time
points per population. Design count 10,980. **Used: 10,920** (`t0_span_summary.tsv`). The 5 populations
that are truth-invalid by END(T0) give none (60 time points; listed in `t0_span_population_flags.tsv`,
`truth_invalid_by_END == TRUE`, see section 6). The three cell-number columns use only depths 220 and
640: 7,280 time points.

**Card range.** 10% to 90% quantile of each column over all rows of the Salehi time-point summary, one
pooled bag, as DESIGN 8.2 allows. The card values are those printed in `t0_span.tsv`.

**Result** (`t0_span.tsv`): all 10 judged columns spanned; median inside the card range in all 10.

| Column | Card q10 to q90 | Sim q05 / q50 / q95 |
|---|---|---|
| `karyotypes_per_cell` | 0.098 to 0.802 | 0.05 / 0.46 / 1 |
| `largest_clone_share` | 0.038 to 0.734 | 0 / 0.17 / 0.89 |
| `singleton_karyotype_share` | 0.694 to 0.91 | 0.48 / 0.79 / 1 |
| `evenness` | 0.35 to 0.964 | 0.22 / 0.84 / 1 |
| `step_share_0` | 0.038 to 0.734 | 0 / 0.17 / 0.89 |
| `step_share_1` | 0.04 to 0.274 | 0 / 0.11 / 0.38 |
| `step_share_2` | 0.028 to 0.272 | 0 / 0.04 / 0.28 |
| `step_share_3` | 0.008 to 0.17 | 0 / 0.01 / 0.23 |
| `step_share_4` | 0 to 0.14 | 0 / 0 / 0.20 |
| `step_share_ge5` | 0.018 to 0.68 | 0 / 0.11 / 1 |

- The tightest end is the high end of `step_share_2`: 0.28 against 0.272.
- `step_share_0` equals `largest_clone_share` by construction (isolation/RULES_Ver3.md 6.5, note 6:
  "s_{0} equals statistic 3"; and 6.11, item 6 of the checks). So the 10 judged columns carry 9
  distinct pieces of information.
- No judged column is unspanned, so the design label "time points do not span the card range in:
  <columns>" (DESIGN 8.3) is not needed.

**Ploidy (reported, not judged).** Four of the five ploidy columns are not spanned: the low end of
`ploidy_share_1.5to2.5` (sim q05 0.87 against card q10 0.02) and the high ends of
`ploidy_share_2.5to3.5` (sim q95 0.13 against 0.98), `3.5to4.5` (0 against 0.062) and `ge4.5` (0
against 0.02). Every population starts diploid. This is a limit of the founder, as DESIGN 8.2 and 17
point 5 say. Near-tetraploid populations are missing.

**Beside, no rule** (`t0_span_beside_karst_main.tsv`, `t0_span_by_depth_quantiles.tsv`; judged columns
spanned / median inside):

| Group | Spanned | Median inside | Time points |
|---|---|---|---|
| T0 = 30 | 10 / 10 | 10 / 10 | 6,084 |
| T0 = 60 | 10 / 10 | 10 / 10 | 4,836 |
| First time points | 10 / 10 | 10 / 10 | 2,730 |
| Second time points | 10 / 10 | 10 / 10 | 8,190 |
| Depth 220 | 10 / 10 | 10 / 10 | 3,640 |
| Depth 640 | 10 / 10 | 10 / 10 | 3,640 |
| Depth 65 (7 columns; the 3 cell-number columns not judged below 100 cells) | 7 / 7 | 7 / 7 | 3,640 |
| lit1 | 3 / 10 | 6 / 10 | 2,880 |
| lit2 | 3 / 10 | 9 / 10 | 2,724 |
| lit3 | 6 / 10 | 8 / 10 | 2,664 |
| lit4 | 0 / 10 | 1 / 10 | 2,652 |

No single level spans the card range. `lit1` and `lit2` sit on the clonal side (median largest clone
0.71 and 0.35), `lit3` and `lit4` on the diverse side (0.05 and 0.00; at `lit4` the median
`karyotypes_per_cell` is 1.00, all singletons). The pooled span is a property of the union of levels
(DESIGN 17 point 4).

ABM-alfak main and the r1 controls are in section 9.

---

## 6. Truth-invalid populations and cells (DESIGN 11, consequences 3 and 4)

**Populations** (`t0_span_population_flags.tsv`; `truth_invalid_populations.tsv`). 16 of 1,600
development populations are truth-invalid by END(T0): ABM-Karst 6 (main 5, r1 1), ABM-alfak 10 (main 9,
r1 1). **All 16 are in the pairwise-epistasis family E** (`MF-E-c2`, `MF-E-P4-g`, `MF-E-P4-s`), on base
seeds 166602, 166603 and 166604. By level: lit2 3 + 3, lit3 2 + 3, lit4 0 + 3, r1 1 + 1 (ABM-Karst +
ABM-alfak); none at lit1. The first invalid day is 60 to 268. Five populations are invalid from day 60,
their own T0 (for example `abm_karst__MF-E-P4-g__S166604__lit3`).

**Cells** (`truth_invalid_cells.tsv`). One row per condition × design × generator × measure (fit,
forecast_h1 to h3) × rate set. The label "truth-invalid at this design" needs at least 4 of 15 lost
(ABM-Karst) or at least 2 of 5 (ABM-alfak), main levels pooled (ruling M3).

| | Rows | Labelled | Largest loss in a row |
|---|---|---|---|
| ABM-Karst main | 2,684 | **0** | 2 of 15 (16 rows; 75 rows lose 1) |
| ABM-Karst r1 | 836 | 0 | 1 of 15 (3 rows) |
| ABM-alfak main | 2,684 | **123** | 3 of 5 |
| ABM-alfak r1 | 836 | 0 | 1 of 5 (2 rows; 20%, not above the limit) |

- **The 123 labelled ABM-alfak cells** are the three E conditions (`MF-E-c2`, `MF-E-P4-g`, `MF-E-P4-s`):
  fit at 8 designs each (all but `T2-i1-*`) and forecast h1, h2 and h3 at all 11 designs each
  (3 × 8 + 3 × 3 × 11 = 123). They lose 2 or 3 of 5. By ruling M3 these condition × design cells are
  removed from the scored ABM-alfak main set, for every configuration. ABM-alfak keeps only the fits
  at `T2-i1-*` for these three conditions. Note: the phase 2 log reports only the ABM-Karst count
  (0 of 671 fit rows); the ABM-alfak labels are in the same table.
- **Level lost** (`truth_invalid_by_level.tsv`, `level_lost == TRUE`): 275 rows, all ABM-alfak, the
  three E conditions at `lit2`, `lit3` and `lit4` (each level has 1 or 2 ABM-alfak landscapes there).
  The mark removes nothing. ABM-Karst has no "level lost" row.
- **Paired main and r1 comparison** (`truth_invalid_paired.tsv`): 123 rows excluded, the same ABM-alfak
  E cells (labelled on the main side). No r1 cell is labelled.
- Data-set rows not scored (`extinct.tsv`, summed): ABM-Karst fit 24, forecast h1 26, h2 26, h3 34;
  ABM-alfak fit 60, h1 69, h2 70, h3 78. Total 387. All 387 are truth-invalid; none is extinct.

---

## 7. Extinct data sets

None. `extinct.tsv`: `n_extinct` is 0 in every row (17,600 development data sets × 4 measures). No
population has a day with no cells (`truth_invalid_populations.tsv`, `n_with_extinct_day` 0 in every row).
The extinct check therefore removes nothing here.

---

## 8. The "fast" label (DESIGN 11, consequence 5)

Rule: a condition × design is "fast" when the median speed ratio s at its last training day exceeds 2.
Median over the ABM-Karst main populations, four levels pooled. **Ruling (main session, after phase 1):
the median is over every population with a defined s;** the median over populations whose truth is
still valid on that day is shown beside (`fast_scored_only`). The label removes nothing. Driver
conditions are not exempted (column `has_driver`). The five last training days are T0 + 11, 26, 70,
78 and 182 (`T2-i1`, `T2-i2`, `T2-i3`, `S4-d2`, `S8-d2`).

**Result** (`fast.tsv`, `decides == TRUE`): **47 of 305** condition × last-day cells are fast (46 by the
scored-only reading). The one difference is `MF-E-P4-s` at `S8-d2`: s median 2.46, scored-only 1.87.

| Last training day | Fast, of 61 | Of these, driver conditions |
|---|---|---|
| `T2-i1` (T0 + 11) | 4 | 4 |
| `T2-i2` (T0 + 26) | 5 | 5 |
| `T2-i3` (T0 + 70) | 7 | 6 |
| `S4-d2` (T0 + 78) | 7 | 6 |
| `S8-d2` (T0 + 182) | 24 | 10 |
| All | 47 | 31 |

- At the reference design every fast cell is a ×2 driver condition. A ×2 driver doubles fitness by
  design.
- The 16 fast cells without a driver: 14 at `S8-d2` (`MF-E-c2`, `MF-E-P4-s`, `MG-cont-P4-g` and 11 of
  the 18 main patchy conditions), and `MG-J3-P8-s` at `S4-d2` and `T2-i3-d2`.
- Median s over the 305 cells: 1.45; largest 4.45 (`MD-J3P4g-chr-x2`, `S8-d2`). No population lacks a
  record on its last training day (`n_not_record_day` 0).
- By level (`fast_by_level.tsv`, ABM-Karst, cells with `s_median > 2`): lit1 38, lit2 65, lit3 96,
  lit4 49 of 305 each; r1 8 of 95. A level-cell holds only 3 or 4 populations.
- Beside: ABM-alfak main 52 of 305 (29 with a driver); r1 8 of 95 for each generator, all driver
  conditions (`fast.tsv`, `decides == FALSE`).

**Realised divisions** (`realised_divisions.tsv`; sum over the training intervals of the mean true rate
divided by ln 2). Median over the ABM-Karst main data sets, by level (my aggregation of that file; R:
`aggregate(realised_divisions ~ rate_id + design_id, median)` on `generator == "abm_karst"`):

| Level | `T2-i1-d2` (11 d) | `T2-i2-d2` (26 d) | `T2-i3-d2` (70 d) | `S4-d2` (78 d) | `S8-d2` (182 d) |
|---|---|---|---|---|---|
| lit1 | 7.8 | 18.8 | 57.1 | 64.5 | 172.7 |
| lit2 | 8.1 | 21.0 | 65.9 | 74.6 | 198.6 |
| lit3 | 9.0 | 23.2 | 70.8 | 81.1 | 222.8 |
| lit4 | 7.6 | 18.6 | 57.1 | 65.6 | 175.6 |
| r1 | 7.4 | 17.9 | 52.1 | 58.8 | 155.3 |

---

## 9. What is shown beside, and why

Nothing in this section decides a rule.

**ABM-alfak** (second generator; slots 1 to 5 of each block; same landscapes, T0 and levels as
ABM-Karst; DESIGN 3.3). It shows whether a result depends on the simulator.
- Q1: 12 of 12, every rule condition 5 of 5 (`q1_verdict.tsv`; its own thresholds from its 20 control
  landscapes, 0.0237 and 0.0141). Q2: 18 of 18 (control maximum 0.209). Q3: +0.082, 5 of 5 (`q3.tsv`).
- Q4 (rule 3 of 5): 55 informative, 6 selection-poor: `G-w0p8`, `G-w1p6`, `MD-G0p8-chr-x1p3`,
  `MD-G0p8-chr-x2`, `MF-D-P4-g`, `N-flat` (`q4.tsv`). None is a main patchy condition. With 5 landscapes
  one `lit4` landscape is 20% of the condition.
- Q5: 27 mixed within, 4 mixed between, 30 not evaluable (`q5.tsv`).
- Span: 10 of 10 spanned, median inside 10 of 10, 3,552 time points (`t0_span_abm_alfak_main.tsv`). By
  level 2, 3, 6 and 1 of 10 (`t0_span_abm_alfak_main_by_level.tsv`). This span is built from the
  per-population rows with the same bag construction, because `kn_span_production` stops on
  ABM-alfak (phase 1 deviation 4).
- Truth-invalid: the 123 E cells of section 6. Fast: section 8.

**The r1 controls** (β = 5e-5 on 23 conditions; 19 have a development half: 285 ABM-Karst and 95
ABM-alfak populations; DESIGN 4.3). They show what the old single rate gives. They are never pooled
with the main populations.
- Q4: ABM-Karst 17 informative, 2 selection-poor (`MF-D-P4-g` 3 of 15, `N-flat` 0 of 15); ABM-alfak 16
  and 3 (`q4.tsv`).
- Q5: shares 0.16 and 0.13 (section 4); 6 conditions mixed between data sets for ABM-Karst.
- **Span: 1 of 10 judged columns spanned** for both generators (`step_share_1` only), median inside 2
  of 10 (`t0_span_summary.tsv`, `t0_span_r1_karst.tsv`, `t0_span_r1_abm_alfak.tsv`). r1 time points
  are clonal: median largest clone 0.87, median `karyotypes_per_cell` 0.05. This is the expected
  result for a control and the reason the literature rates were adopted (DESIGN 4.1; pilot 1 of 10).
- Truth-invalid: 2 populations (one per generator, `MF-E-P4-g` S166604), no labelled cell.

**The extra Q1 and Q2 rows** (ruling 3 after phase 1: they stay, marked "beside, no rule"; `in_rule`
FALSE in `q1.tsv` and `q2.tsv`).
- Global mixtures `MG-J{2,3,4}-global` at r = 2, 4, 8. They mix components without patches. If V_B
  were high for them too, it would measure mixing, not patches. They exceed the threshold in 2 to 7 of
  15 landscapes at r = 2 and 4 (13% to 47%), and 11 to 12 of 15 at r = 8 (`q1.tsv`).
- Equal heights `MG-J3-P4-g-eqh`: 14, 15 and 13 of 15 at r = 2, 4, 8. The patches do not depend on the
  height field.
- The six P8 conditions at r = 8: 14 or 15 of 15. Q1 covers only patch 2 and 4; these rows show that
  patch 8 behaves the same at its own radius.
- Q2 variants `MG-cont-P4-g`, `MG-J3-P4-g-eqh`, `MG-J3-P4-g-match`: median kurtosis 2.62, 1.56, 1.66,
  all above the control maximum 0.0254 (`q2.tsv`).

**Landscape measures by rate** (`landscape_by_rate.tsv`). The landscape does not depend on the rate; the
level only labels which base seeds were drawn for it. So these medians differ only by draw. Example,
ABM-Karst M-G patchy: median kurtosis 2.59, 2.82, 2.49, 2.37 and median V_B at r = 4 0.044, 0.057,
0.056, 0.050 for lit1 to lit4. No level stands out.

---

## 10. Deviations and rulings

From `log/C8.md` (phases 1 and 2, coordinator's notes) and `log/MAIN.md` (2026-12-07 04:06,
2026-12-11 10:36).

1. **Q1 to Q3 ran in phase 1 on the real development landscapes,** although the brief limited phase 1
   to tests on calibration seeds or dry results. The main session accepted it: the measures and
   thresholds were fixed before the run.
2. **Ruling 1 (fast label):** median over all populations with a defined s; scored-only beside. It
   changes 1 of 305 cells (section 8).
3. **Ruling 2:** phase 2 ran on the HPC in `_main`.
4. **Ruling 3:** the extra Q1 and Q2 rows stay, marked "beside, no rule" (section 9).
5. Phase 1 choices inside the documents: Q4 reads the frozen `informative` column (`informative_1_8`
   kept in the caches); Q4 and Q5 are judged at `T2-i2-d2`, the other four last days beside; the
   ABM-alfak span is built from per-population rows; by-level tables use the literature level, r1 its
   own level.
6. Phase 2 used its own `sbatch` calls and two new scripts, `scripts/c8/c8_array_task.sh` and
   `scripts/c8/c8_figures.R`. Neither is in the population or data-set code hash. After the sync the
   hashes were unchanged (population `ba31a2c2…`, data set `d352b427…`, manifest `01fc5a70…`).
   Time limit 4 h. The whole-table resource report was not used for these arrays.
7. Resources (`log/hpc_actual.md`, C8 phase 2): arrays 24937389 (lit4, 296 tasks, 16G, 12.51 CPU-h,
   longest 496 s, max RSS 1.79 GB), 24937391 (lit3, 302, 8G, 1.20 CPU-h), 24937393 (lit1, lit2, r1,
   1,002, 4G, 2.03 CPU-h), 24937395 (data-set flags, 36 chunks, 8G, 0.08 CPU-h). Total 15.82 CPU-h
   against an estimate of 24 (`log/hpc_estimates.md`). Failures 0, OOM 0, TIMEOUT 0. Three NODE_FAIL
   tasks of 24937391 were requeued by Slurm and completed; none was resubmitted.
8. Corrections to the phase logs found while writing this report (numbers unchanged in the tables):
   the ABM-alfak truth-invalid labels (123 cells) are missing from the phase 2 summary; the phase 2
   Q5 counts are over all 61 conditions, not over patchy conditions only; the phase 1 P4 patch-size
   range leaves out `MG-cont-P4-g` (3.70).
9. Figure `results/qualification/figures/t0_span.png` (and PDF): the title was cut at the right edge.
   Fixed in phase 3 (title on two lines; only that figure re-rendered on the Mac from the pulled
   tables; `log/C8.md`, phase 3).

---

## 11. Starting abundance (package S): see S5 tables

Full reading in `report/S5.md`; tables in `results/s5b/score/` and `results/s5/`.
- **Run (S5b).** Development half, nine two-time-point designs: 14,337 fair data sets scored, 63 left out as
  truth-invalid (`results/s5b/score/scored_counts.tsv`); bias arm 11,066 built, 1,734 `miss` rows without a
  candidate (`results/s5b/completeness.tsv`). S5a (780 stored data sets of two earlier studies) is beside.
- **Gate under "divisions recorded"** (`results/s5b/score/gate_summary_recorded.tsv`, `gate_sg3_recorded.tsv`):
  - S-G1 passes at the caps 1.1, 1.3, 2 and 4 (median 1 over 300 landscapes).
  - S-G1b fails at 1.1 (median 0; pooled 23 of 357) and is not evaluable at 1.3 (23 karyotypes), 2 and 4 (none).
  - S-G2 passes at every cap (largest share 0.0166; `gate_sg2_recorded.tsv`).
  - S-G3 fails at every cap (best: cap 1.1, pooled 0.180 of 1,194, median over landscapes 0).
- **Level rule:** C1 is empty, so "package S closes", under both scenarios (`level_rule_recorded.txt`,
  `level_rule_unknown.txt`; hand check `results/s5/level_rule_handcheck.txt`). Closing is Tao's decision at G-A.

---

## 12. Limits

1. **Development half only.** The sealed half is not qualified. Its own truth-invalid losses are shown
   in the same form when Tao releases it (DESIGN 11, consequence 4). The families T and S and the
   M-X mixtures have no development half and are not qualified before confirmation (DESIGN 3.4).
2. **No fit.** This report says nothing about how any method will do. In particular, DESIGN 17 point 3
   (at `lit4` almost every cell is a singleton, and KARST may have no anchor) is untested.
3. **Few landscapes per level.** A condition has 3 or 4 development landscapes per level (ABM-alfak 1
   or 2). Every by-level number here is pooled over conditions. Nothing can be read per condition and
   level.
4. **`lit4` is nearly invisible to Q4 and Q5.** 4 of 221 ABM-Karst `lit4` populations are informative;
   Q5 rests on 13. The populations do move (median total-variation distance 0.999), but they spread
   over rare karyotypes. Q4's pass at the condition level therefore comes from lit1 to lit3.
5. **The span holds for the union, not for any level.** No level spans more than 6 of 10 columns
   (lit4: 0). A median inside the card range does not make a single simulated time point typical.
6. **Ploidy is not spanned** (founder diploid; section 5).
7. **Two of the ten judged span columns are the same** (`step_share_0` = `largest_clone_share`).
8. **Simulated time points have no measurement error.** `karyotypes_per_cell` and
   `singleton_karyotype_share` are sensitive to it (DESIGN 8.3).
9. **Truth failures cluster in one family.** All 16 truth-invalid populations are E conditions on
   three base seeds. Pooled counting keeps every ABM-Karst cell below the limit (at most 2 of 15). For
   ABM-alfak, `MF-E-c2`, `MF-E-P4-g` and `MF-E-P4-s` are almost wholly removed from scoring (section 6),
   so the comparison of the two generators on these three keeps only the fits at `T2-i1-*`. `MF-E-c1`
   is not affected.
10. **"Fast" is mostly the driver layer and the longest design.** 31 of 47 fast cells carry a driver,
    and 24 of 47 are at `S8-d2` (182 days). The label removes nothing; readers should use the
    realised divisions (section 8) to see the interval a population had.
11. **Q5 depends on the design.** The "mixed between" set has 8 conditions at the shortest interval
    and 1 at the longer ones (section 4).
12. **Young first time points.** T0 is day 30 or 60 (DESIGN 17 point 6). Established lines are older.
