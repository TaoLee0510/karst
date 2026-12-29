# L2d stage 1: what the default prior does at a direction without data (report, step 1.7), Ver2

Author: agent L2D_1.7 (Opus 5.5, effort high), 2026-12-17; revised as L2D_1.7_fix on 2026-12-18 (Ver2; the
first version, `report/REP_L2d_profile.md`, is kept). Line L2d, stage 1. For Tao (stop S-1).
Specification: `design/D2d_PROFILE_r4.md` (sha256 `87f5c63d…`; "the note"; Tao's rulings in its 0.0). Plan:
`PLAN_L2d.md` sections 4 and 7. Run: label `l2d_20261217b`, code Ver3, jobs 25475830 (array), 25476095
(assemble), 25476097 (join); check-only job 25473450 (label `l2d_20261217`); re-computation of step 1.6, job
25476131. The job ids and the time of Tao's choice (2026-12-17 23:06 EST) are from the main session's log
`log/L2D_MAIN.md`. No number here comes from real data.

## Outcome first

- **Outcome row: row 3, "no material difference on average".** All three forms of M4 give row 3. The
  truth-blind units (`row_base`) also give row 3. No form and no unit set gives another row in the main cell.
- **Main ratio A0/A1 (raw M4): 0.981, 95% interval [0.957, 0.988]**, 23 base landscapes, 22,594 one-sided units.
  Form s: 0.981 [0.969, 0.988]. Form n: 0.981 [0.969, 0.988]. `row_base`: 0.984 [0.968, 0.988] (19,801 units).
- The plan's four rows, each in its own words, and what each would have meant (plan 7.2, note 5.2):

  | Row | Condition | What it would have meant |
  |---|---|---|
  | 1 | ratio above 1.05 and interval above 1 | the coupling hurts on these simulations; stage 2 is proposed |
  | 2 | ratio below 0.95 and interval below 1 | the coupling carries real information here; uncoupling would cost, and stage 2 would have to weigh that cost |
  | 3 | otherwise, with enough units | no material difference on average |
  | 4 | fewer than 5 base landscapes with a value, or fewer than 200 one-sided units | too little to tell |

  The numbers give **row 3**. Rows 1 and 2 each need the ratio beyond its threshold (above 1.05, below 0.95);
  0.981 is beyond neither. Row 4 needs fewer than 5 bases or 200 units; there are 23 and 22,594.
- The interval, read the same way in both directions. An interval wholly above 1 would have meant that the
  fit's value at the side without data is, on average, a little further from the truth than the level alone.
  An interval wholly below 1 means a little nearer. An interval across 1 would have meant no sign. Here the
  interval lies wholly below 1: the fit is about 2% nearer in root mean square error. The size (0.981) lies
  between 0.95 and 1.05, where the plan's rule gives row 3 whatever the interval.
- **Check 8.2 failed** in 15 of 1,605 checked (data set, arm) pairs in iso, chr and ctx (0 in the default arm;
  7 in the main cell). The note makes this failure a stop. Tao chose (2026-12-17 23:06 EST; `log/L2D_MAIN.md`) to keep the note
  as frozen, report the failure with the diagnosis classes, and go on. Section 6 gives the details. Checks 8.1
  and 8.3 passed.
- Beside the row (Tao's point, a karyotype without data put too low):
  - **M5.** On all units the share wrongly low is 0.030 for the fit against 0.029 for the level only. Where the
    informed side is itself an event neighbour, it is 0.147 against 0.029. That subset has 612 units and 11 bases.
  - **M6.** Take an event chromosome at the founder, with the favoured side informed. The fit puts the other
    side lower than the truth: mean error −0.047 against −0.001 for the level only. It is wrongly low in 3 of
    54 units; the level only, in 0 of 54 (chr, oracle, lit1-3).
  - **M7.** Of the karyotypes that reach 1% later, the fit puts fewer wrongly low than the level only does:
    0.094 against 0.155, n = 1,469 (pooled share, no interval).
- **What a row means here:** the simulated landscapes hold no general loss-against-gain asymmetry (section 5).
  So the row describes the simulator, not biology. Simulations cannot show that a directional term helps.

## 1. Sources and how they were read

| File (under `results_hpc/l2d/l2d_20261217b/`) | sha256 (first 8) | Used for |
|---|---|---|
| `summary/l2d_outcome.tsv` | `b4c76e88` | outcome rows (all cells, forms, unit sets) |
| `summary/l2d_cell.tsv` | `2d83796d` | M1 to M5 per cell and stratum (`median`, `lo`, `hi`, `n_base`, `n_units`) |
| `summary/l2d_m6.tsv` | `363ec72f` | M6 |
| `summary/l2d_m7.tsv` | `cbb00c93` | M7 |
| `summary/l2d_counts.tsv` | `10a1db28` | counts |
| `summary/l2d_checks83.tsv`, `summary/checks.txt` | `0c1854c5`, `9e0a61db` | 8.3, 8.2 coverage, outcome line |
| `join/l2d_edge_check.tsv`, `join/checks.txt` | `b79b8424`, `c2d866d3` | 8.1 |
| `{iso,chr,ctx,bg-G,bg-MG}/checks.txt` | (text) | 8.2 per group, 8.3 per group, drops |
| `summary/manifest.tsv`, `join/manifest.tsv` | `96656c29`, `8be64b98` | the hashes above agree with them |
| `summary/l2d_base.tsv.gz` | `c70614ba` | loaded, not used for a number |

The diagnosis of 8.2 is in `log/L2D_1.5_diag.md` (sha256 `8814924e…`, parts 1 and 2).

All tables were opened in one R process under the guard: `kn_boot_guard.R`, `kn_split_guard.R`,
`kn_split_guard_start()` last, and a liveness check before each read. Each header was read first. None of these
tables has a `split` column, so `kn_dev_rows` had no row to remove. The figures were drawn in the same process.

**How to trace a number.** Most numbers come from `l2d_cell.tsv`. They are cited as
cell(group set, arm, rate set, status, unit set, stratum, level, measure). Unless the text says otherwise, it
is the `median` column with [`lo`, `hi`].

**The main cell** is (`pool3`, `oracle`, `lit1-3`, `primary`, `all`, `all`, `all`). It is the only cell with
`role = main` in `l2d_cell.tsv` and `l2d_outcome.tsv`. It has 23 bases, so `n_base_lt10 = FALSE`.

## 2. The outcome row on M4 (note 5.2; plan 7.2)

### 2.1 Main reading

| Form | n_base | one-sided units | ratio | 95% interval | row |
|---|---|---|---|---|---|
| raw (main) | 23 | 22,594 | 0.9811 | [0.9566, 0.9876] | 3 |
| s | 23 | 22,594 | 0.9810 | [0.9687, 0.9881] | 3 |
| n | 23 | 22,594 | 0.9810 | [0.9687, 0.9878] | 3 |
| raw, `all_base` units (`row_base`) | 23 | 19,801 | 0.9837 | [0.9685, 0.9878] | 3 |
| raw, partner units | 18 | 2,761 | 0.9782 | [0.9645, 0.9858] | 3 |

Source: `l2d_outcome.tsv`, rows with group_set `pool3`, arm `oracle`, rate_set `lit1-3`, status `primary`;
columns `median`, `lo`, `hi`, `row`. The same line is in `summary/checks.txt`.

Each row tested in the same words (row 4 first, then 1, then 2, as note 5.2 orders them):
- Row 4 would apply with fewer than 5 bases or fewer than 200 one-sided units: there are 23 and 22,594. Not met.
- Row 1 would apply with a ratio above 1.05 and an interval above 1: the ratio is 0.981 and the interval is
  below 1. Not met.
- Row 2 would apply with a ratio below 0.95 and an interval below 1: the interval is below 1, the ratio 0.981
  is not below 0.95. Not met.
- Row 3 is what remains. So the row is 3. The three forms differ by at most 0.0002 in the median. So the kernel
term (S-h) does not move this row.

**The parts of the error** (cell(main, A0_raw / A1_raw / msU_raw / cross_raw)):

| | Value |
|---|---|
| A0 | 0.214 [0.174, 0.260] |
| A1 | 0.227 [0.177, 0.264] |
| `msU` | 0.00090 |
| `cross` | 0.00158 |

`cross` is larger than `msU`/2, which is the condition in note 9.1 for a ratio below 1. The fitted deviation at
the side without data follows the true deviation a little more than it adds noise. (These are medians of
separate quantities, so the identity of note 4.4 holds per base, not between these medians. Check 8.3 tested it
per base.)

### 2.2 Readings beside (never an outcome row of their own)

Primary status, all units, raw form. Source: `l2d_outcome.tsv`. Cells with 5 to 9 bases are flagged (`n_base_lt10`).

| Group set | Arm | Rate set | n_base | units | ratio [interval] | row |
|---|---|---|---|---|---|---|
| pool3 | default | lit1-3 | 23 | 22,594 | 0.975 [0.962, 0.991] | 3 |
| pool3 | both | r1 | 30 | 13,583 | 0.952 [0.924, 0.960] | 3 |
| pool3 | oracle | lit1 | 8 (flag) | 13,669 | 0.949 [0.927, 0.970] | 2 |
| pool3 | oracle | lit2 | 7 (flag) | 5,929 | 0.983 [0.957, 0.987] | 3 |
| pool3 | oracle | lit3 | 8 (flag) | 2,996 | 0.995 [0.987, 0.999] | 3 |
| iso | oracle / default / r1 | lit1-3 / lit1-3 / r1 | 23 / 23 / 30 | 8,538 / 8,538 / 4,955 | 0.998 / 0.991 / 0.984 | 3 / 3 / 3 |
| chr | oracle / default / r1 | | 17 / 17 / 15 | 6,379 / 6,379 / 4,894 | 0.937 [0.902, 0.968] / 0.949 [0.905, 0.966] / 0.912 [0.851, 0.970] | 2 / 2 / 2 |
| ctx | oracle / default / r1 | | 18 / 18 / 15 | 7,605 / 7,605 / 3,734 | 0.970 / 0.968 / 0.939 [0.911, 0.944] | 3 / 3 / 2 |
| bg-G | oracle / default / r1 | | 7 (flag) / 7 (flag) / 15 | 1,324 / 1,324 / 4,243 | 0.845 [0.769, 0.923] / 0.805 [0.713, 0.887] / 0.860 [0.825, 0.879] | 2 / 2 / 2 |
| bg-MG | oracle / default / r1 | | 9 (flag) / 9 (flag) / 15 | 1,636 / 1,636 / 2,537 | 0.968 [0.929, 1.016] / 0.953 / 0.991 [0.954, 1.005] | 3 / 3 / 3 |
| pool5 | oracle / default / r1 | | 23 / 23 / 30 | 25,588 / 25,588 / 20,363 | 0.981 / 0.975 / 0.943 [0.918, 0.957] | 3 / 3 / 2 |

- **Row 1 occurs nowhere.** In the primary status, no cell, form or unit set gives row 1. The rows are:
  - all units: row 2 in 15 cells, row 3 in 32, row 4 in 16 (per form);
  - `all_base` units: 16, 31 and 16;
  - partner units: 22 cells of row 3 and 23 of row 4.
- In the secondary status there is one row-1 cell: iso, oracle, lit3, `all_base`. It is row 3 on all units.
- **Secondary status, main cell:** 0.964 [0.944, 0.981], 9,516 units, row 3.
- Where `row_base` differs from the row on all units (beside cells only):
  - ctx, default, lit1, primary: row 3 on all units, row 2 on `all_base`;
  - ctx, default, lit1-3, secondary: the same;
  - chr, default, lit1, secondary: row 2 on all units, row 3 on `all_base`;
  - iso, oracle, lit3, secondary: row 3 on all units, row 1 on `all_base`.
- Row 4 cells are lit3 and the single lit levels of the background conditions. bg-G has no lit3 base with a
  value. Most of the 142 dropped data sets are lit3 (section 7).
- **One major against two or more** (note 5.3): the main cell's one-major stratum has only 4 bases and 185 units
  (cell(main, stratum `n_major_class`, level `one`)). So it has no value, and the coupling at a single major
  cannot be read apart from what the trend carries between majors. The multi-major stratum gives 0.981
  [0.968, 0.987].

### 2.3 Strata of the main cell (raw M4)

Source: cell(main, stratum, level, `ratio_raw`). The table gives the ratio [interval] with the number of bases.

| Stratum | Levels |
|---|---|
| `marked_side` | none 0.969 [0.925, 0.987] 21; both 0.988 [0.983, 0.995] 21; **informed 1.009 [1.004, 1.388] 11** (612 units); uninformed 0.964 [0.955, 0.982] 13 |
| `inf_large` | down 0.989 [0.982, 0.994] 22; small 0.981 [0.956, 0.991] 23; up 1.005 [0.829, 2.576] 5 (212 units) |
| `rate_id` | lit1 0.949 [0.927, 0.969] 8; lit2 0.983 [0.957, 0.987] 7; lit3 0.995 [0.987, 0.999] 8 |
| `dt` | 11: 0.979; 26: 0.973; 70: 0.986 [0.976, 0.995] (23 each) |
| `background` | G 0.981 [0.945, 0.998] 11; MG 0.980 [0.969, 0.987] 12 |
| `inf_side` | gain 0.980 [0.942, 0.995]; loss 0.985 [0.976, 0.995] (23 each) |
| `absx` | lt0.05 0.986; 0.05-0.25 0.963 [0.919, 0.988]; ge0.25 0.984 |
| `inf_count` | 1: 0.983; 2-4: 0.948 [0.931, 0.972]; 5-19: 0.948 [0.907, 0.961] 14; 20+: 1.005 [0.982, 1.022] 15 |
| `generator` | abm_karst 0.981 [0.966, 0.988] 23; abm_alfak 0.984 [0.973, 0.991] 7 |

The only stratum whose interval lies above 1 is `marked_side = informed`, where the informed side is an event
neighbour. There the truth has almost no coupling: `m3_split` is −0.065 [−0.287, 0.311] (5 bases, so the
interval is the smallest and the largest base value). The fit still couples: `m2_split` is −0.866
[−0.939, −0.627] (5 bases). In r1 the same stratum gives 1.391 [1.007, 1.961] (pool3, both, 10 bases). This is
the case that note section 6 lists for M4: "S-c to S-e pull it above 1 for any coupling that is not zero". In
the pooled main cell it is outweighed by the units where the truth is coupled.

## 3. M1 to M3 (main reading first)

### 3.1 M1, frequency

Source: cell(main, `share_one_sided` / `share_one_sided_lev` / `share_gain`).

| Measure | Main cell | Beside |
|---|---|---|
| share of one-sided units among units with an informed side | 0.628 [0.575, 0.753] (51,797 units, 1,449 data sets) | r1 0.856 [0.822, 0.881]; secondary status 0.889 [0.842, 0.908] |
| the same, majors with a level (D14) | 0.873 [0.829, 0.896] | |
| share of gain-only among one-sided units | 0.461 [0.432, 0.485] | r1 0.436 [0.379, 0.471] |

In the main cell, about five in eight units with data on at least one side have data on one side only. Among
the units counted in the level form, it is seven in eight. One-sided units with the gain side informed are a
little fewer than those with the loss side informed.

Units per class, primary status, summed over groups (`l2d_counts.tsv`, items `units_primary_*`; arm oracle for
lit, arm both for r1):

| Group | both | gain only | loss only | none |
|---|---|---|---|---|
| iso | 7,662 | 7,241 | 9,644 | 57,853 |
| chr | 6,042 | 6,638 | 9,248 | 57,041 |
| ctx | 5,895 | 7,654 | 9,607 | 48,935 |
| bg-G | 2,345 | 2,896 | 4,481 | 27,676 |
| bg-MG | 2,274 | 2,370 | 2,990 | 20,938 |

### 3.2 M2, coupling in the fit, and M3, coupling in the truth

Source: cell(·, `m2_slope`, `m2_net`, `m2_g`, `m2_split`, `m3_slope`, `m3_split`, `m3_both`, `m3_both_split`).

| Cell | m2_slope | m2_g | m2_split | m3_slope | m3_split | m3_both | m3_both_split |
|---|---|---|---|---|---|---|---|
| **main** | −0.700 [−0.743, −0.643] | −0.740 [−0.763, −0.654] | −0.708 [−0.763, −0.643] | −0.460 [−0.552, −0.228] | −0.531 [−0.618, −0.385] | −0.223 [−0.340, −0.071] | −0.352 [−0.539, −0.167] |
| pool3 default lit1-3 | −0.687 | −0.723 | −0.697 | (same truth) | | | |
| pool3 r1 | −0.621 | −0.684 | −0.617 [−0.674, −0.537] | −0.785 | −0.775 [−0.843, −0.704] | −0.703 | −0.664 |
| iso oracle lit1-3 | −0.553 | −0.603 | −0.590 | −0.571 | −0.637 | −0.574 | −0.670 |
| chr oracle lit1-3 | −0.839 | −0.896 | −0.841 | −0.628 | −0.675 | −0.487 | −0.437 |
| ctx oracle lit1-3 | −0.750 | −0.849 | −0.783 | −0.313 | −0.448 | 0.052 | −0.275 |
| bg-G oracle lit1-3 (2 to 7 bases) | −0.874 | −0.906 | −0.877 | −1.022 | −0.981 | NA | NA |
| bg-MG oracle lit1-3 (4 to 9 bases) | −0.748 | −0.797 | −0.681 | −0.413 | −0.284 | −0.316 | NA |

Other values on the main cell's units: `m2_net` −0.700 [−0.779, −0.651]; `m2_both` −0.669; `m3_both_nomaj`
−0.237.

- **The fit couples the two sides negatively.** When the informed side is above the level, the fit puts the
  side without data below it, by about 0.7 of the size.
- **The truth is coupled negatively too, though less.** `m2_split` is −0.71 against `m3_split` −0.53 (the like
  for like pair of note 4.3). The fit's coupling is about a third stronger than the truth's in the main cell.
  In r1 it is weaker (−0.62 against −0.78). In bg-G both are near −0.9 to −1.0.
- **The level's noise tilts the plain M3, as note 4.3 predicts.** The plain `m3_slope` is nearer 0 than
  `m3_split` in the main cell and in iso, chr and ctx. It is not in pool3 r1, bg-G or bg-MG. In the main cell's `n_lev` strata the gap shrinks as the level gets
  more sides:
  - `n_lev` 5-9: `m3_slope` −0.328, `m3_split` −0.453;
  - `n_lev` 10-19: −0.433 and −0.506;
  - `n_lev` 20+: −0.583 and −0.657.
- **By |x|** (main cell, `m2_slope`): −0.596 at |x| < 0.05, −0.815 at 0.05 to 0.25, and −0.858 at |x| ≥ 0.25.
  The coupling grows with the distance from the centre, as note 1.5 (difference 1) says.

## 4. M5, M6, M7: Tao's point (a karyotype without data put too low)

These are read whatever the row is (note 5.4).

### 4.1 M5, wrong-way values at the uninformed side

Source: cell(main, stratum, level, `low_A0_raw`, `low_A1_raw`, `high_A0_raw`, `high_A1_raw`). θ is the
large-step threshold of D1e (`summary$theta`). Figure 2: `report/fig_L2d_profile/fig2_m5_wrongly_low.{pdf,png}`.

| Units | wrongly low, fit (A0) | wrongly low, level (A1) | wrongly high, A0 | wrongly high, A1 |
|---|---|---|---|---|
| all (main cell; 22,594 units, 23 bases) | 0.030 [0.013, 0.043] | 0.029 [0.012, 0.042] | 0.175 [0.101, 0.282] | 0.207 [0.079, 0.299] |
| informed side is an event neighbour (`marked_side` informed; 612, 11) | **0.147 [0.010, 0.314]** | 0.029 [0.000, 0.314] | 0.000 | 0.000 |
| informed true step large and up (`inf_large` up; 212, 5) | **0.351 [0.111, 1.000]** | 0.028 [0.000, 1.000] | 0.000 | 0.027 |
| informed true step large and down (4,060, 22) | 0.002 | 0.004 | 0.412 [0.231, 0.507] | 0.420 |
| uninformed side is an event neighbour (1,732, 13) | 0.000 | 0.000 | 0.716 [0.419, 0.749] | 0.737 |
| uninformed side is a loss (`inf_side` gain) | 0.029 | 0.018 | 0.177 | 0.195 |
| uninformed side is a gain (`inf_side` loss) | 0.037 | 0.030 | 0.148 | 0.176 |
| default arm, all (pool3, default, lit1-3) | 0.000 [0.000, 0.002] | 0.000 | 0.404 [0.206, 0.599] | 0.421 |
| r1, all (pool3, both) | 0.006 [0.002, 0.016] | 0.005 | 0.063 | 0.084 |
| secondary status, main cell | 0.025 | 0.021 | 0.141 | 0.148 |

- On all units the fit is wrongly low about as often as the level only (0.030 against 0.029). It is wrongly high
  less often (0.175 against 0.207).
- The fit is wrongly low much more often where the informed side holds a large rise. Then the negative coupling
  pushes the side without data down, and the truth of that side keeps the background value. This is S-c to S-e
  (event and isolated neighbours; note 6). The two subsets are small: 612 and 212 units, 11 and 5 bases. With 5
  bases the interval is the smallest and the largest base value (note 4.0).
- The form n values equal the raw values to the third decimal in the main cell (`low_A0_n` 0.030, `low_A1_n`
  0.029). So the kernel term (S-h) does not drive M5 here.
- At the uninformed side, being wrongly high is far more common than being wrongly low, for both predictors.
  In the default arm it is 0.40. Neither predictor sees a large fall at a side without data.

### 4.2 M6, event chromosomes at the founder (chr, ctx)

Source: `l2d_m6.tsv`, status `primary`. The columns are `n`, `n_base`, `mean_err`, `rmse`, `share_low`,
`median_ratio`, and `rmse_base_median` with `lo` and `hi`.

| Group, arm, rate set | Case | n (bases) | mean error A0 / A1 | RMSE A0 / A1 | base-median RMSE A0 / A1 [lo, hi] | wrongly low A0 / A1 | median U/I (A0) |
|---|---|---|---|---|---|---|---|
| chr, oracle, lit1-3 | a | 54 (10) | −0.047 / −0.001 | 0.123 / 0.096 | 0.094 [0.057, 0.117] / 0.071 [0.039, 0.104] | 0.056 / 0.000 | −0.513 |
| chr, default, lit1-3 | a | 54 (10) | +0.019 / +0.068 | 0.133 / 0.126 | 0.076 / 0.081 | 0.056 / 0.000 | −0.763 |
| chr, both, r1 | a | 84 (12) | −0.036 / +0.018 | 0.084 / 0.052 | 0.070 [0.065, 0.092] / 0.046 [0.040, 0.067] | 0.107 / 0.000 | −0.540 |
| ctx, oracle, lit1-3 | a | 42 (10) | −0.007 / +0.020 | 0.101 / 0.086 | 0.069 [0.031, 0.117] / 0.042 [0.024, 0.082] | 0.000 / 0.000 | −0.134 |
| ctx, default, lit1-3 | a | 42 (10) | +0.064 / +0.091 | 0.119 / 0.127 | 0.063 / 0.079 | 0.000 / 0.000 | −0.266 |
| ctx, both, r1 | a | 51 (6) | −0.049 / +0.032 | 0.103 / 0.069 | 0.103 [0.076, 0.121] / 0.070 [0.045, 0.082] | 0.000 / 0.000 | −0.344 |
| chr, oracle, lit1-3 | b | 20 (2) | +0.027 / +0.012 | 0.110 / 0.106 | no interval | 0 / 0 | −0.193 |
| ctx, oracle, lit1-3 | b | 4 (1) | −0.037 / −0.034 | 0.045 / 0.042 | no interval | 0 / 0 | −0.216 |

The raw and n forms differ by at most 0.0004 in mean error and RMSE, and by up to 0.003 at the ends of the
base-median RMSE interval (0.00295, `hi`).

- **Case (a)** is the favoured side informed, with the value read at the other side.
  - In the oracle arm and in r1, the fit puts that side lower than the level only does, and lower than the
    truth: the mean error is negative.
  - Its RMSE is larger than the level's in the oracle arm and in r1. In the default arm it is larger in chr
    (0.133 against 0.126) and smaller in ctx (0.119 against 0.127).
  - In chr it is wrongly low in 5.6% (lit1-3) and 10.7% (r1) of these units. The level only is wrongly low in
    none of them.
  - This is the effect Tao describes, at the place where the simulator has a one-sided event (S-c, S-d). The
    numbers are small: 42 to 84 units, 6 to 12 bases.
- **Case (b)** is the favoured side without data. It has too few bases (1 to 2) for an interval, and there is
  no case (b) in ctx r1.
- **The column layout.** In `l2d_m6.tsv`, `lo` and `hi` stand beside `rmse_base_median`, so I read them as its
  interval over bases. The note (4.6) says only "interval over bases". Step 1.6 should confirm which statistic
  they bound.
- **Counts** (`l2d_counts.tsv`, summed over rate sets):

  | `m6_status` | chr | ctx |
  |---|---|---|
  | `ok` | 227 | 136 |
  | `founder_not_major` | 305 | 318 |
  | `no_marked_unit` | 32 | 147 |
  | `no_level` | 105 | 57 |

  `both_marked` and `marked_lower` are 0.

### 4.3 M7, karyotypes that appear later

Source: `l2d_m7.tsv`, status `primary`. The shares are pooled over karyotypes; the table holds no interval.

| Cell | class | n | wrongly low A0 | wrongly low A1 |
|---|---|---|---|---|
| main (pool3, oracle, lit1-3) | all | 1,469 | 0.094 | 0.155 |
| | gain only | 29 | 0.103 | 0.231 |
| | loss only | 82 | 0.146 | 0.206 |
| | none | 1,185 | 0.089 | 0.142 |
| | not a unit | 173 | 0.098 | 0.231 |
| pool3, default, lit1-3 | all | 1,469 | 0.018 | 0.033 |
| pool3, both, r1 | all | 1,613 | 0.224 | 0.295 |
| main, secondary status | all | 5,345 | 0.043 | 0.138 |

- For the karyotypes without cells at the fit that reach a share of at least 1% later in the simulated future,
  the fit puts fewer wrongly low than the level only does. This holds in every class and cell above.
- Most of them are of class `none`: both neighbours of their major are without cells. Only 111 of the 1,469
  are on the uninformed side of a one-sided unit.
- **Counted, not valued** (note D7). Main cell: `n_outside_node` 1,037 and `n_outside_not_node` 1,181. These are
  karyotypes that appear later and are no side of a unit.
- **A column the note does not define.** `l2d_m7.tsv` has a column `n_undetermined`: 59,351 in the main cell
  and 488 in pool3 r1. The note does not define it, so this report does not interpret it. Step 1.6 should state
  what it counts. If it counts candidates whose appearance could not be decided, the M7 shares cover a small
  part of the lit candidates.

## 5. Which feature of the simulator can drive each number (note section 6; plan F7)

**The limit that holds for the whole stage.** No simulated landscape has a general "loss is worse" (or "gain is
worse") asymmetry:
- the direction of every event is drawn at random;
- the backgrounds are random fields with no direction (S-f).

So whatever row this stage gives describes these simulators, not biology. These simulations can show what the
coupling costs or carries here. They cannot show that a directional term, such as a prior centre that differs
between gain and loss, would help. Tao's biological argument is not decided by this row.

| Number | Feature that can drive it | What the tables show |
|---|---|---|
| M1 one-sided share 0.63 (r1 0.86) | depth, interval and rate set; S-g (the fitter neighbour is observed more often); S-c to S-e; the node table | r1 is higher than lit. The gain-only share 0.46 is below one half. By S-f no direction is favoured in the truth, so this reflects which side has cells (S-g, dynamics), not the landscape's direction. Not resolved here. |
| M2 −0.70 | the fit alone: the scales, x, the information in zero counts (note 1.4) | M2 grows in size with |x|, as note 1.5 says. The raw, net and log-birth forms differ by 0.040 in the main cell, 0.057 in chr and 0.099 in ctx (oracle, lit1-3). |
| M3 −0.53 (split) | S-a (smooth background, negative), S-b (patchy, weaker), S-c to S-e (none); the level's noise in the plain form | bg-G (smooth) gives −0.98, bg-MG (patchy) −0.28 in lit1-3 (−0.63 in r1), and the event-informed stratum −0.07. This is the ordering note 6 expects. Every group of the main cell sits on a G or MG background, so S-a is present in all of them. |
| M4 0.981 | the fit's coupling sign against the truth's. S-a pulls the ratio below 1; S-c to S-e pull it above 1; `msU` alone pushes it above 1; S-h pushes the raw form above 1 | Below 1 where the truth is coupled (bg-G 0.85, chr 0.94). Above 1 where the informed side is an event neighbour (1.009 [1.004, 1.388]). The forms s and n equal raw to 0.0002, so S-h is negligible. The main row 3 is the pooled balance of S-a against S-c to S-e (note 9.1, row 3, first route). |
| M5 | S-c, S-d, S-e with the raised side informed; S-a where the mirror image is true; S-h by direction in the raw form | Wrongly low concentrates where the informed side holds a large rise (0.147 and 0.351 against 0.03). Form n equals raw. |
| M6 | S-c and S-d only. By S-f gain and loss are alike in the truth | Case (a): the fit lowers the non-favoured side. That side has the background value in the truth, so this is the coupling acting where the truth has none. |
| M7 | the forward dynamics; S-c to S-e raise single states; S-a and S-b decide the rest | The fit is less often wrongly low than the level only. Most later karyotypes are of class `none`, where S-a/S-b and the level dominate. |

**Rate.** The ratio rises towards 1 from lit1 to lit3 (0.949, 0.983, 0.995; main-cell strata and pool3
cells). It is lower in r1 (0.952). The fewest data sets are kept at lit3 (section 7). This report does not
separate the rate from the selection by fit failure.

## 6. F2: what the note derived, what the fits showed, and check 8.2

### 6.1 What the note derived (note section 1) against the plan's F2

The note agrees with the plan's F2 only in part:

- **Agrees.**
  - On the log birth scale, at x = 0 with both neighbours not majors: G = b + q + s and L = −b + q + s.
  - The common level s is free in practice.
  - G − L has prior mean 0 and no free term, for any x.
  - The prior correlation at x = 0 is (σq² − σb²)/(σq² + σb²).
- **Differs: the factors.** In general the factors of q are 1 + 2x and 1 − 2x, and s is absent at a neighbour
  that is a major.
- **Differs: fitness units.** In fitness units (2P − 1)·exp(g), the kernel term gives every gain step and every
  loss step a term of opposite sign. So G − L is not exactly free of a direction term there. This comes from
  the kernel, not from the prior.
- **Differs: the plan's line (iii), in three ways.**
  1. **The centre.** The correlation depends on x. For |x| ≥ 1/2 it is negative whatever the scales are.
  2. **Slope against correlation.** M2 is a slope. It equals the correlation only at x = 0.
  3. **Fitted values.** The fitted slope is κ2·λ·φ. λ = V/(V + σe²) needs the residual scale. φ in (0, 1] holds
     the information in zero counts.
- **The consequence (R).** Per clean unit, U/I has the sign of c_x and lies between 0 and κ3, and κ3 lies
  between 0 and κ2. So the scales give the sign and an upper bound of the size, not the value. That is why 8.2
  is a band (D2) on the log birth scale (D3).

### 6.2 What the fits showed

**Attained ratio near 1.** `attained` = `m2_g_clean` / P3, over the checked data sets that have scales (band
`three`). Source: each group's `checks.txt`; the band is per `log/L2D_1.5_diag.md` part 1.

| Group | min | q1 | median | q3 | max |
|---|---|---|---|---|---|
| iso | −0.469 | 0.891 | 0.963 | 0.995 | 1.97 |
| chr | −0.074 | 0.873 | 0.972 | 1.00 | 1.44 |
| ctx | 0.624 | 0.931 | 0.989 | 1.05 | 1.76 |
| bg-G | 0.828 | 0.921 | 0.958 | 0.966 | 0.974 |
| bg-MG | 0.963 | 0.976 | 0.989 | 1.00 | 1.02 |

- Where the scales are known, the fitted coupling sits almost at the bound the scales give. So φ ≈ 1: the zero
  counts carry little information at the side without cells. This is the diagnosis's reading. The bulk agrees
  with note 1.4. In band `three`, 76 of 282 data sets with a defined `attained` lie beyond P3 but inside the
  hull plus τ (diagnosis, part 2).
- **The coupling's size.** The main cell's M2 (−0.70 raw, −0.74 on the log birth scale) is about twice the value
  −0.37. That value is plan F3 (`PLAN_L2d.md` section 4, F3): the planning session's arithmetic at the medians
of O-L1e's fitted scales, at x = 0. M2 is −0.60 even
  at |x| < 0.05. With `attained` near 1 where scales exist, the larger size must come from the scales of these
  fits, or from x. The per-data-set scales are in `l2d_perds.tsv`, which this step did not read. This is
  reported as an open point, not as a finding.

### 6.3 Coverage of 8.2

Source: `summary/checks.txt`, the n_checked line; `l2d_counts.tsv`.

- **No default record holds scales.** `scale_src_default` = 0 everywhere. So the default arm is checked only
  with the scale-free band `free`. That band asks only that the slope lie between −1 and about 1 (note 9.2).
- **The three-scale band** used proxy scales from oracle-build records with no acting option:
  - 256 data sets in the oracle arm of lit and 307 in r1 (`scale_src_proxy`);
  - per note 4.2, a subset chosen with the truth;
  - in iso, chr and ctx: 360 checked pairs in band `three` and 1,245 in band `free`.
- **The main cell** (oracle, lit): 155 pairs in band `three` (iso 58, chr 58, ctx 39) and 380 in band `free`.
- **Route.** Every data set took route B (`abs_route_A` = 0), with the γ grid.

### 6.4 The failure of 8.2, reported as it is

- **The result.**
  - 15 of 1,605 checked (data set, arm) pairs in iso, chr and ctx were outside the band for every γ: iso 6 of
    747, chr 1 of 435, ctx 8 of 423.
  - bg-G (157) and bg-MG (231) passed.
  - By arm: r1 (`both`) 8 of 535, oracle 7 of 535, default 0 of 535.
  - By band: `three` 10 of 360, all with proxy scales; `free` 5 of 1,245, all without scales.
  - 7 failures fall in the main cell (iso 4, ctx 3).
  - Every failure is at the lower edge: the fit's slope is more negative than the band allows.
- **The note's rule.** The note makes this a stop, not a finding (9.2).
- **Tao's choice** (2026-12-17 23:06 EST; `log/L2D_MAIN.md`): keep the note as frozen, report the failure, go on. The check is not
  loosened or reinterpreted here.
- **The diagnosis** (`log/L2D_1.5_diag.md`, part 2):
  - The stored verdicts and the verdicts recomputed from the stored units agree: 15 fail and 1,590 pass.
  - No code defect was found. Class (a) is not supported.
  - Its classes, each a reading and none a decision:

| Class | Cases | What the numbers show |
|---|---|---|
| (b) the tolerance or tightening is too tight | 7 | Each lies inside the two-scale band and fails only under the three-scale band (the note's tightening 0.3 item 7). The excess is 0.0002 to 0.021 in slope units, mostly where the band is narrow (\|P3\| ≤ 0.06) and the steps are small. |
| (c), weak: a small real exceedance of the first-order bound | 5, possibly 6 | Fits with large steps, dominated by dosage, all r1 at β 5e-5. The proportional slope is −1.02 to −1.06 where (R) allows at most −1 in size. The level is exact there. These are second-order terms or a log-likelihood that is not concave at the side without cells (φ > 1), which note 9.2 lists as "8.2 can fail without a defect". |
| (d) the level's error dominates the statistic | 2 | The two large violations (0.12 and 1.25). The steps are smaller than the spread of the level's sides; the uninformed sides sit at a common offset. |
| (c) or (d) | 1 (chr) | Its three units cannot separate a real exceedance from level noise. |

- **What this means for F2.** In about 5 r1 fits with large steps, the fitted coupling goes 2 to 6% beyond the
  first-order bound of −1. The rest are tightening and level-noise effects. The bulk of the checked data sets
  lies at the bound (`attained` near 1).
- **Limits of this check.**
  - 8.2 covers clean units only.
  - The three-scale band uses proxy scales from a truth-chosen subset.
  - The default arm has no scales at all.
  - So a pass says nothing about the other units (note 9.2).
- **Reading M2 to M7 after the failed check.** This rests on Tao's choice above. It is not a release given by
  the note.

## 7. Checks and counts

**8.1, agreement with O-L1e's edge tables** (`join/l2d_edge_check.tsv`): pass in every group and arm that the
tables hold. Bad edges were 0 for both `dr` and `dp`. Shared edges:

| Group | oracle | default | both (r1) |
|---|---|---|---|
| iso | 39,677 | 39,677 | 8,665 |
| chr | 8,296 | 8,296 | 2,413 |
| ctx | 15,052 | 15,052 | 3,814 |

bg-G and bg-MG are `not_applied`: O-L1e's tables do not hold them. The check covers large steps only (note 8.1).

**8.3, counts** (`summary/l2d_checks83.tsv` and every group's `checks.txt`): all 12 checks pass with 0 bad
rows, among them:
- planned = kept + dropped (20 group × rate rows);
- 22 × `n_major` = units + dropped triples (2,828 data sets);
- the arms have identical unit keys (352,626);
- the identity A0² = A1² + msU − 2·cross in every base row of M4, in all three forms (16,058 each);
- the shared a0 − a1 of forms s and n (71,539 units).

**8.2:** failed as reported in 6.4.

**Data sets** (`l2d_counts.tsv`, items `planned`, `kept`, `dropped_*`):

| Group | planned | kept | dropped (all `fit_error_oracle`) | of these at lit3 |
|---|---|---|---|---|
| iso | 900 | 895 | 5 | 5 |
| chr | 720 | 669 | 51 | 51 |
| ctx | 720 | 658 | 62 | 60 (2 at lit2) |
| bg-G | 306 | 293 | 13 | 13 |
| bg-MG | 324 | 313 | 11 | 11 |
| total | 2,970 | 2,828 | 142 | 140 |

- No data set was dropped for any other reason.
- All kept data sets have `major_check` `equal`.
- The record filter on variant `default` selected 25,380 rows; variant `none` selected 0 (D9 confirmed).

**Units and triples** (summed over rate sets; `l2d_counts.tsv`):

| Group | units | lone sides | triples dropped, `nb_not_node` | `nb_not_in_domain` | `nb_rate_na` |
|---|---|---|---|---|---|
| iso | 82,400 | 22,961 | 26,073 | 6,598 | 715 |
| chr | 78,969 | 76,633 | 96,619 | 32,531 | 749 |
| ctx | 72,091 | 59,407 | 71,634 | 16,063 | 1,032 |
| bg-G | 37,398 | 24,617 | 32,606 | 8,030 | 0 |
| bg-MG | 28,572 | 11,241 | 15,600 | 2,076 | 436 |

- Total units: 299,430. Unit rows over arms: 475,743 (`summary/checks.txt`).
- Most lost triples fail because a neighbour is not a node in the node table (the node table's reach; note 9.1,
  row 4).
- Units whose major has no level: iso 9,777; chr 12,916; ctx 13,032; bg-G 4,688; bg-MG 3,325.
- Units whose informed side is a major (left out of M2 and M3; D8): 2,825; 3,947; 4,155; 1,952; 1,269.
- `no_log_step`: 4 units (chr, lit3).

## 8. Limits

- **The simulator, not biology** (section 5). There is no general direction in the truth, so no row can
  support or refute a directional prior.
- **A1 is the same fit's level, not a refit** (note 4.4). In a real uncoupled fit the scales and the informed
  side would change too. No row says what a new prior would gain.
- **Few bases in some cells.** Cells with 5 to 9 bases are flagged. At 5 bases the interval is the smallest and
  the largest base value. The subsets that carry Tao's point most directly have 5 to 12 bases and a few hundred
  units or fewer:
  - `marked_side` informed: 11 bases;
  - `inf_large` up: 5 bases;
  - M6 case (a): 6 to 12 bases.
- **lit3 lost data sets to failed oracle fits** (140 of 142 drops). Selection by fit failure is not separated
  from the effect of the rate.
- **No one-major reading.** The coupling at a single major cannot be separated from what the trend carries
  between majors (4 bases).
- **Check 8.2 failed** (section 6.4). It was not revised after the result; any revision would be a change after
  seeing the result and needs Tao's ruling.
- **Two columns are not defined in the note:** `n_undetermined` in M7, and which statistic `lo`/`hi` bound in
  M6. Step 1.6 (independent re-computation) should settle both.
- **Secondary-status split measures are missing** (step 1.6, E3). The profile writes no `m2_split`, `m3_split`
  or `m3_both_split` under the secondary status, though note 4.0 asks for the secondary measures beside. No
  number in this report depends on them. Whether to add them is a decision for Tao (section 10).
- **Not read by this step:** the per-data-set scales (`l2d_perds.tsv`) and the per-unit table. Section 6.2 marks
  the size of M2 against plan F3 as open for that reason.

## 9. Figures

- `report/fig_L2d_profile/fig1_m4_ratio_cells.{pdf,png}`: M4 ratio (raw) with its 95% interval for every
  group set × arm × rate set (lit1-3, r1) that has a value. The main cell is in red. The dashed lines are at 0.95
  and 1.05. Source: `l2d_outcome.tsv`.
- `report/fig_L2d_profile/fig2_m5_wrongly_low.{pdf,png}`: M5, the share wrongly low under A0 and A1 in the main
  cell by stratum. Source: `l2d_cell.tsv`.

Both were drawn by the same guarded R process that read the tables. The code was not kept as a file in the study.

## 10. Independent re-computation (step 1.6)

Source: `log/L2D_1.6.md`, section "Verdict" (job 25476131, run with `--boot none`; other code than the profile's).

**Verdict: reproduced with listed exceptions.** No error was found in a reported summary number.

What was reproduced, and to what precision:
- Main cell raw M4 ratio 0.981135590888928, n_base 23, n_units 22,594: difference below 1e-14. Its row 3
  re-derived. `ratio_s` 0.980987…, `ratio_n` 0.981013…, `row_base` and partner medians: reproduced, rows 3.
- `l2d_base` (93,782 keys, all 36 measures, M1 to M5 and the three M4 forms): 0 mismatches, largest difference
  4.9e-15. `l2d_cell` medians and counts (10,432 keys): 0 mismatches. `l2d_outcome` (948 keys): 0 mismatches.
- M6 (360 rows): counts exact; means, RMSE, shares, median ratio within 1e-9. M7 (567 rows): n exact, shares
  within 5e-16. Counts derived from units (405 items) and the five unit-table checks of 8.3: exact.
- The intervals of the cells with 5 bases (360 cells) are exact by rule and were reproduced.

What was not re-computed:
- **Every interval of a cell with 6 or more bases**, the main cell's [0.9566, 0.9876] included (no bootstrap in
  that run). Row 3 does not depend on it: the median lies inside 0.95 to 1.05.
- M6 intervals were compared with an own seed only: the ends differ by up to 0.0031 (resampling noise, not a
  reproduction).
- The 2,828 kept data sets were taken from the counts table, not recomputed.
- The two columns that the note does not define (`n_undetermined` in M7; what `lo`/`hi` bound in M6) were not
  settled by step 1.6. They stay open (section 8).

Exceptions, one line each:
- **E1.** The stored per-unit columns `I_fit` … `err_A1n` hold values only for the M2 units; the re-computation
  fills every unit with a level. Where both are finite they agree to 1e-14. No M4 number depends on it.
- **E2.** `levg_fit_p` differs for 13 units: the note does not say whether a log-scale level needs 5 sides or 5
  finite log steps. No effect on `m2_g`.
- **E3.** The profile omits the secondary-status split measures `m2_split`, `m3_split` and `m3_both_split`, which
  note 4.0 asks for beside. No reported number depends on them. **This is a limit (section 8) and a decision
  for Tao:** add them in a later run, or leave them out.
- **E4.** `m6_case` differs for 24 of 475,743 units; the M6 table built from either version is the same on all
  360 rows.
- **E5.** 78 outcome rows (26 empty partner cells × 3 forms) have n_base 0 and row 4 in the summary; the
  re-computation writes no row for an empty cell. Row 4 is the note's rule there. No number changes.

