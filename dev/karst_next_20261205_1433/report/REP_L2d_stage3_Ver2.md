# L2d stage 3 | Cost test of the trend forms `U2` and `U1` against the default `U0` (pilot `l2d_s3_20261218`), Ver2

Version 2 of `report/REP_L2d_stage3.md` (sha256 e7812d06…, kept unchanged), after the number check
`log/L2D_3.12_check.md`. The changes are listed at the end; none changes a number, word or row of the main reading.

Line L2d, step 3.12. Author: agent `L2D_3.12` (claude-opus-5-5), 2026-12-18. The author did not write the
plug-in note, the code or the re-computation. Every number below names its file and column; files without a
folder are in `results_hpc/l2d/l2d_s3_20261218/tables/` (called TAB). Numbers marked "(this report)" were
computed by this report's own scripts in `results_local/l2d_s3_report/` from TAB; they are not in the scorer's
tables and were not re-computed independently.

**Three cautions (amendment section 2).** (1) No form is expected to win; every row of the reading rule is as
legitimate a result as any other. (2) The simulated landscapes hold no general asymmetry between chromosome
loss and gain, so they can show what a form costs, but they cannot show that a separate gain or loss
coefficient helps. (3) Which form is true is a question of biology. A row describes the simulator.

**Codes used in the first lines, in plain words** (section 1 has the full list):

- `U0` = the package's default trend, in which data at one side of a chromosome (one copy more or one copy less)
  also move the fitted value at the other side; `U1` = the same trend with one shared prior scale, which loosens
  that tie near the centre of the data; `U2` = a trend with a separate coefficient for copies above and for
  copies below a reference karyotype, which removes the tie at that reference.
- Cu = the error (root mean square, against the simulated truth) of a new form divided by the error of `U0`, at
  sides without data; Ci = the same at sides with data. Above 1 means the new form is further from the truth.
- `avg` = the average-cost stratum of the pilot (16 data sets per base landscape); oracle arm = fits given the
  population's own missegregation rate; lit1 to lit3 = the three generating rates taken from the literature.
- common set = the units (a data set, a major karyotype, a chromosome) with a value under all three forms; raw
  form = fitted steps as stored, with nothing taken out.
- n_base = the number of base landscapes (independent simulated landscapes) with a value.
- The words: `none` = the whole 95% interval lies within the tolerance around 1 (no material difference);
  `open` = undecided; `cost` / `help` = a resolved worsening / improvement beyond the tolerance.
- S-3 = the stop after the sizing, where Tao fixed the pilot's size; "the amendment" = `PLAN_L2d_AMENDMENT_1_r2.md`;
  "the note" = `design/D2d_PLUGIN_r3.md`.

## Outcome first

The frozen rule is note `design/D2d_PLUGIN_r3.md` section 8.2 (with Tao's change at stop S-3: row `none` needs
Cu `none` and a Ci that is neither `cost` nor `help`). Main reading only: stratum `avg`, oracle arm, rate sets
lit1 to lit3, groups pooled per base landscape, the common set, raw form.

| Form | Cu: median [95% interval], n_base, word | Ci: median [95% interval], n_base, word | Failed fits | Row |
|---|---|---|---|---|
| **`U2`** | 1.0247 [1.0065, 1.0394], 23, `none` | 1.0157 [0.9999, 1.0239], 23, `open` | 0 of 368 | **`none`** |
| **`U1`** | 1.0045 [0.9991, 1.0150], 23, `none` | 1.0009 [0.9988, 1.0095], 23, `none` | 0 of 368 | **`none`** |

Source: `l2d_s3_rows.tsv` (columns `word_Cu`, `word_Ci`, `row`, `sentence`, `share_error`, `n_base_Cu`,
`n_base_Ci`, `n_one_sided`); medians and intervals from `l2d_s3_words.tsv` rows `avg`, `oracle`, `lit1-3`,
`common`, `none`, `all`, measures `Cu`, `Ci`. Units: 8,204 one-sided units (Cu) on 353 data sets; 16,380
informed sides (Ci) on 357 data sets (`l2d_s3_cell.tsv`, `n_units`, `n_datasets`; for Ci the column counts
sides, see section 6).

The sentences the rule gives (`l2d_s3_rows.tsv`, `sentence`), word for word:

- **`U2`:** "No material difference at sides without data: U2 is within the tolerance there. Sides with data are
  within no tolerance band but show no material cost: the ratio is 1.016 [0.9999, 1.024]. On accuracy U0 stays.
  U2 could be taken for another reason at no measured cost at sides without data."
- **`U1`:** "No material difference. On accuracy U0 stays. U1 is within the tolerance at sides without data and
  at sides with data: it could be taken for another reason at no measured cost."

How each row was reached, rows tested from the top (note 8.2):

- `fail`: 0 of 368 fits of either form ended in error where `U0` succeeded (`share_error` 0). Not met.
- `open` (counts): 23 bases with a value for Cu and for Ci (at least 10 needed), 8,204 one-sided units (at least
  200 needed). Not met.
- `cost`, `help`, `mixed`: no ratio has the word `cost` or `help`. Not met.
- `none`: Cu is `none` for both forms (interval inside [0.95, 1.05]). Ci is `none` for `U1` (inside
  [0.98, 1.02]) and `open` for `U2` (its upper end 1.0239 lies above 1.02; its median 1.0157 is below 1.02, so it
  is not `cost` either). So both forms give row `none`; `U2` with the second sentence.

**The asymmetry of `none`, named as the rule asks.** `cost` and `help` each need one resolved ratio. `none`
needed both ratios inside their bands in the approved rule; at stop S-3 Tao ruled that "no material difference"
is judged on the sides without data only ("Run up to the limit. Assess the absence of a material difference only on the side without data": run at the upper bound, n = 16; judge
"no material difference" on the sides without data only). The sizing had predicted that at sides with data the
interval would be too wide for the 0.02 band at any size up to 16 data sets per base (predicted half-width
0.0389, section 5.2). The realised intervals at sides with data are narrower than predicted: half-width 0.0054
for `U1` and 0.0120 for `U2` (arithmetic on the intervals above). For `U1` the interval falls inside the band, so
its `none` holds at both kinds of side. For `U2` it does not: an interval from 0.9999 to 1.0239 has a width of
0.024 and reaches 0.0039 past the 0.02 tolerance. So for `U2` "none" rests on the sides without data; at sides
with data the pilot shows no material cost but cannot exclude a cost of up to about 2.4%. Under the rule as first
approved, `U2` would have been row `open` ("too little to tell"), `U1` row `none`.

Plainly, in numbers: at sides without data `U2`'s root mean square error is 2.5% above `U0`'s (median 1.0247), with
an interval wholly above 1, and below the 5% band. `U1`'s is 0.4% above, with an interval across 1.

**Words that might differ elsewhere (note 8.3 item 5).** In the main cell the pair set (units with a value under
the form and `U0`) and the net form (kernel term taken out of every fitted step) give the same words as the main
reading for both forms and both ratios (`l2d_s3_words.tsv`, `unit_set` `pair`, measures `Cu_n`, `Ci_n`). No word
differs, so nothing is raised here.

**Beside the rows (section 2 gives each with its source):**

- **Tao's point, stratum `evt`** (data sets with a one-sided unit whose informed side is an event neighbour):
  share wrongly low at the side without data, `U0` 0.0216, `U1` 0.0227, `U2` 0.0295, on 881 units; per-base paired
  difference to `U0` 0 [0, 0] on 13 bases (745 units) for both forms: **"no difference shown"** for `U1` and
  `U2`, raw and net, and under the 10-unit rule beside. All 19 units that `U0` puts wrongly low sit where neither
  form uncouples (section 3.3).
- **M4** (fit against "level only" at the side without data; below 1 = the fit is nearer the truth): `U0` 0.978,
  `U1` 0.993, `U2` 0.997, all with intervals below 1; stage 1's main value 0.981 [0.957, 0.988]. Uncoupling moves
  the fit towards its own level, as expected. **M7** (karyotypes without data that reach 1% later): wrongly low
  `U0` 0.054, `U1` 0.056, `U2` 0.052 of 1,177.
- Default arm, groups, rates, bins: mostly `none` or `open`; on the 100-data-set core of `avg` alone (oracle arm)
  `U2`'s Ci is `cost`, 1.0270 [1.0017, 1.0376] (section 2.4).
- Fit health: 0 errors and 0 final failures in 1,362 new fits; fewer non-zero convergence codes than the stored
  `U0` fits of the same rows; new fits 8% to 16% faster than `U0`.
- **Price of stage 4** (section 7): about 0.019 CPU-h per fit, measured. Fits on all of stage 1's 2,828 data sets
  (2 × 1,748 lit1-3 data sets in both arms + 1,080 r1 data sets in one arm = 4,576 fits per form): `U2` 85 CPU-h,
  `U1` 88 CPU-h, both 173 CPU-h; with one forecast run per new fit, add 159 CPU-h per form.

## 1. Words and codes used

| Code | Plain meaning |
|---|---|
| `U0` | the package's default trend: per chromosome one dosage coefficient (gain and loss steps of opposite sign) and one curvature coefficient (same sign), with two fitted prior scales; data at one side of a chromosome inform the other side through them |
| `U1` | the same columns as `U0`, but one shared scale for all 44 trend coefficients; it uncouples the two sides only near the centre of the data |
| `U2` | per chromosome one coefficient for copies above a reference karyotype and one for copies below it, independent priors, one scale; it uncouples the sides only at its reference (the dominant karyotype) |
| arm, oracle, default | the fit is given the population's own missegregation rate (oracle) or 5e-5 (default) |
| lit1, lit2, lit3; r1 | the generating missegregation rates 1.1e-4, 4.9e-4, 2.2e-3 from the literature; r1 is stage 1's control rate (not in stage 3) |
| base | one simulated base landscape (`base_id`); 23 in the frame |
| `iso`, `chr`, `ctx`; `bg-G`, `bg-MG` | stage 1's development groups (`chr` with chromosome events, `ctx` with context events) and their two background conditions |
| unit | one data set, one major karyotype K, one chromosome c, with both one-step neighbours (one copy above, one below) |
| side | one neighbour of a unit; informed = the neighbour has at least one cell |
| one-sided unit | a unit with exactly one informed side (`gain_only` or `loss_only`) |
| Cu | root mean square error (RMSE) of a form over that of `U0`, at the uninformed sides of one-sided units; above 1 = the form is further from the truth |
| Ci | the same ratio at every informed side |
| `avg` | the average-cost stratum: 16 data sets per base from `iso`, `chr`, `ctx` (368); its first 100 are the "core" |
| `evt` | 100 data sets with a one-sided unit whose informed side is an event neighbour (Tao's point) |
| `bkg` | 40 data sets from the two background conditions |
| common set | units with a value under `U0`, `U1` and `U2`; pair set: under one form and `U0`; `common_lev`: one-sided units of the common set whose major has a level |
| level | the median fitted step over a major's neighbours that have no data; "level only" predicts that value at the uninformed side |
| A0, A1 | RMSE at the uninformed side of the fit (A0) and of "level only" (A1); M4 = A0 / A1 |
| `msU`, `cross` | the parts of M4: msU = mean square of the fit's departure from its level at the uninformed side; cross = mean product of that departure and the true departure from the level; A0² = A1² + msU − 2·cross |
| J | a fit's final objective, the negative log marginal likelihood; a lower J from another start means a better mode |
| M4 to M7 | stage 1's measures: M4 as above; M5 wrong-way shares at the uninformed side; M6 event chromosomes at the founder; M7 karyotypes without cells at the fit that reach 1% later |
| θ, wrongly low | the data set's large-step threshold; a side is wrongly low when fitted step − true step ≤ −θ |
| raw, net, s | fitted step as stored (raw), with the kernel term taken out (net), and stage 1's third form (s) |
| words | `cost` (median above 1 + t, lower end above 1), `help` (mirror), `none` (interval inside [1 − t, 1 + t]), `open` (none of these); t = 0.05 for Cu, 0.02 for Ci |
| package D's measures | the study's landscape scores (large-step recovery `r_large_*`, small-step error `r_small`, detection `det_auc`, error `rmse_d`, rank correlation `spearman_d` and interval coverage `coverage95_d` at distance d = 0, 1, 2 from observed karyotypes) |
| S-3, G-L2d-2a | the stop after the sizing; the gate after this report |
| T_fit | a fit's own seconds (record seconds minus post-fit work and checks) |
| CPU-h | Slurm CPU time (sacct `CPUTimeRAW`) in hours; RED = the HPC |

## 2. Everything beside the rows (note 8.3)

### 2.1 Tao's point on stratum `evt`

Source: `l2d_s3_evt.tsv`. Oracle arm, lit1 to lit3, one-sided units whose informed side is an event neighbour
(`evt_unit`), common set, 881 units on 100 data sets and 23 bases.

| Form | Rule | Scale | Units used | n_base | Median paired difference [interval] | Word | Share wrongly low, form / `U0` | Low: `U0` only / form only / both / neither |
|---|---|---|---|---|---|---|---|---|
| `U1` | 20 units, 3 data sets | raw | 745 | 13 | 0 [0, 0] | no difference shown | 0.0227 / 0.0216 | 0 / 1 / 19 / 861 |
| `U2` | 20 units, 3 data sets | raw | 745 | 13 | 0 [0, 0] | no difference shown | 0.0295 / 0.0216 | 1 / 8 / 18 / 854 |
| `U1` | 20 units, 3 data sets | net | 745 | 13 | 0 [0, 0] | no difference shown | 0.0227 / 0.0216 | 0 / 1 / 19 / 861 |
| `U2` | 20 units, 3 data sets | net | 745 | 13 | 0 [0, 0] | no difference shown | 0.0284 / 0.0216 | 1 / 7 / 18 / 855 |
| `U1`, `U2` | 10 units (beside) | raw, net | 868 | 21 | 0 [0, 0] | no difference shown | as above | as above |

- The reading (stage 1's per-base rule, Tao's ruling (b)) has 13 bases, above the 10-base flag and the 5-base and
  100-unit floors. The 10-unit reading beside gives the same word.
- The median difference is exactly 0 because in most bases no unit is wrongly low under either form. Pooled, `U2`
  puts 26 of 881 units wrongly low against 19 for `U0` (+7); `U1` 20 against 19.
- **Where the wrongly low units are** (this report, `results_local/l2d_s3_report/10_evt.out`, `11_evt_split.out`,
  from `l2d_s3_units.tsv.gz`, wrongly low = `err_unf` ≤ −`theta`): the stratum's 881 units split by the event
  marks into 788 units whose two sides both carry a mark (`marked_side` = `both`; wrongly low `U0` 0, `U1` 0,
  `U2` 8) and 93 units whose informed side alone carries it (`informed`; `U0` 19, `U1` 20, `U2` 18, shares
  0.204 / 0.215 / 0.194). Of the 19 `U0` units, 19 lie at a major other than `U2`'s reference and 17 lie at
  |x| ≥ 0.25 from the centre. Those are the places where `U2` keeps the two sides tied (it uncouples at its
  reference only) and where `U1`'s coupling returns (note 7.6). So the forms leave the wrongly low units as they
  are because they do not act where those units are; the pilot does not test an uncoupling at those majors.
  Mean error at the uninformed side of the 93 units: `U0` −0.037, `U1` −0.042, `U2` −0.021.
- Stage 1, on its whole frame, found 0.147 wrongly low against 0.029 for "level only" on 612 event units
  (amendment 3.2). The `informed` subset here (0.204 under `U0`, 93 units) is of that kind; the 788 `both`
  units, which dominate the stratum, are not. The note's open question O7 (`informed` against `both`) bears on
  this. At selection (`l2d_s3_select_counts.tsv`), 701 data sets with 5,488 units qualified on `informed` or `both`;
  on `informed` alone 415 data sets with 863 units; `both` alone 4,625 units. The stratum drew 100 of the 701 by a
  round over the 23 bases, so it holds mostly `both` units.

### 2.2 M4 to M7 per form, against stage 1

**M4** (`l2d_s3_cell.tsv`, `avg`, oracle, `common`, measure `ratio_raw` etc.; 23 bases, 5,494 one-sided units with a
level on 299 data sets):

| | `U0` (stored fits) | `U1` | `U2` | Stage 1, main value |
|---|---|---|---|---|
| M4 raw, A0 / A1 | 0.9783 [0.9679, 0.9886] | 0.9931 [0.9876, 0.9979] | 0.9973 [0.9952, 0.9995] | 0.9811 [0.9566, 0.9876] (23 bases, 22,594 units; `report/REP_L2d_profile_Ver2.md` 2.1) |
| M4 s / n | 0.9777 / 0.9777 | 0.9947 / 0.9949 | 0.9973 / 0.9974 | 0.981 / 0.981 |
| A0 (fit) | 0.1961 | 0.1989 | 0.2015 | 0.214 |
| A1 (level only) | 0.2098 | 0.2077 | 0.2070 | 0.227 |
| `msU` / `cross` (msU = mean square of the fit's departure from its level at the uninformed side; cross = mean product of that departure and the true departure from the level; A0² = A1² + msU − 2·cross) | 0.0006 / 0.0015 | 0.0007 / 0.0005 | 0.0004 / 0.0002 | 0.00090 / 0.00158 |

- `U0` on the pilot's units reproduces stage 1's value (0.978 against 0.981).
- Both new forms move M4 towards 1. The term `cross` (how far the fit's departure from the level follows the
  true departure) falls from 0.0015 to 0.0005 (`U1`) and 0.0002 (`U2`). With less borrowing from the informed
  side, the value at the uninformed side stays nearer the level, and the small real information that `U0`
  borrows in this simulator (section 3.1) is given up. That is what Cu measures directly.
- Cu on these same units (note 8.3 item 6; `common_lev`): `U1` 1.0143 [1.0049, 1.0180], `U2` 1.0293
  [1.0055, 1.0470], both `none`.

**M5** (wrong-way shares at the uninformed side, median over 23 bases, raw; `l2d_s3_cell.tsv` measures `low_A0_raw`,
`low_A1_raw`, `high_A0_raw`, `high_A1_raw`):

| | `U0` | `U1` | `U2` |
|---|---|---|---|
| wrongly low, fit | 0.0281 [0.0053, 0.0503] | 0.0316 [0.0053, 0.0495] | 0.0200 [0.0046, 0.0662] |
| wrongly low, level only | 0.0302 [0.0027, 0.0389] | 0.0302 [0.0046, 0.0495] | 0.0333 [0.0046, 0.0822] |
| wrongly high, fit | 0.1833 | 0.1944 | 0.2044 |
| wrongly high, level only | 0.2055 | 0.2101 | 0.1907 |

The intervals overlap widely; no form separates.

**M6** (event chromosomes at the founder; `l2d_s3_m6.tsv`, `avg`, oracle, lit1-3, primary, raw, predictor A0):

| Group, case | n (bases) | mean error `U0` / `U1` / `U2` | wrongly low `U0` / `U1` / `U2` | level only, mean error `U0` / `U1` / `U2` |
|---|---|---|---|---|
| `chr`, a (favoured side informed, other not) | 18 (7) | −0.017 / −0.033 / −0.003 | 0 / 0.056 / 0 | +0.015 / +0.008 / +0.003 |
| `chr`, b (other side informed, favoured not) | 6 (2) | +0.040 / +0.046 / +0.030 | 0 / 0 / 0 | +0.019 / +0.011 / +0.006 |
| `ctx`, a | 9 (6) | −0.003 / −0.014 / +0.005 | 0 / 0 / 0 | +0.018 / +0.026 / +0.013 |

Stage 1 found −0.047 against −0.001 and 3 of 54 wrongly low (`chr`, case a). Here the counts are small (18 units);
`U2` moves the mean error of case a towards 0, `U1` away from it.

**M7** (`l2d_s3_m7.tsv`, class `all`, raw; share wrongly low among karyotypes without cells at the fit that reach a
share of 0.01 later; pooled, no interval):

| Stratum, arm | n | fit `U0` / `U1` / `U2` | level only `U0` / `U1` / `U2` |
|---|---|---|---|
| `avg`, oracle | 1,177 | 0.0535 / 0.0561 / 0.0518 | 0.146 / 0.170 / 0.161 |
| `avg` core, default | 339 | 0.0177 / 0.0177 / 0.0177 | 0.067 / 0.067 / 0.081 |
| `evt`, oracle | 230 | 0.0739 / 0.0739 / 0.0696 | 0.320 / 0.369 / 0.361 |
| `bkg`, oracle | 162 | 0.123 / 0.099 / 0.093 | 0.278 / 0.286 / 0.286 |

Stage 1 (whole frame): 0.094 for the coupled fit against 0.155 for its level (amendment 3.6). In every stratum
each form puts fewer later karyotypes wrongly low than its own level does, and the three forms are within about
0.03 of each other.

### 2.3 Where a form can act (note 7.6)

`l2d_s3_words.tsv`, `avg`, oracle, `common`. 1,996 of the 8,204 one-sided units (24.3%) lie at `U2`'s reference
(this report, `09_units.out`); the |x| bins hold 5,088 (`lt0.05`), 1,415 (`0.05-0.25`) and 1,701 (`ge0.25`) units.

| Split | Level | `U2` Cu | `U2` Ci | `U1` Cu | `U1` Ci |
|---|---|---|---|---|---|
| reference | reference | 1.0300 [1.0001, 1.0490] none | 1.0197 [0.9991, 1.0478] open | 1.0034 [0.9975, 1.0112] none | 1.0016 [0.9981, 1.0125] none |
| reference | other major | 1.0216 [1.0098, 1.0328] none | 1.0137 [0.9963, 1.0205] open | 1.0062 [1.0008, 1.0173] none | 1.0032 [0.9973, 1.0098] none |
| \|x\| | < 0.05 | 1.0158 [1.0070, 1.0476] none | 1.0182 [0.9999, 1.0283] open | 1.0069 [0.9999, 1.0221] none | 1.0004 [0.9911, 1.0136] none |
| \|x\| | 0.05 to 0.25 | 1.0238 [1.0143, 1.0929] open (20 bases) | 1.0382 [0.9979, 1.0522] open | 1.0120 [0.9954, 1.0309] none (20) | 1.0096 [0.9950, 1.0254] open (22) |
| \|x\| | ≥ 0.25 | 1.0048 [1.0015, 1.0333] none (22) | 1.0103 [1.0013, 1.0152] none | 0.9993 [0.9914, 1.0079] none (22) | 1.0005 [0.9955, 1.0037] none |

- `U2` costs slightly more at its reference (Cu 1.030) than at other majors (1.022), where its sides stay tied.
  It changes other majors too, because the whole trend is refitted with other columns (linear from the
  reference, not centred) and one scale.
- `U1` is nearest `U0` at |x| ≥ 0.25, where its coupling returns.
- The re-computation's one differing word is in this table's neighbourhood: `reference` level, `U2`, net form
  `Cu_n` is stored `open` (upper end 1.0595), re-computed `none` (section 6.3).

### 2.4 Default arm, core, groups, rates, stratum `evt`, net forms (`l2d_s3_words.tsv`)

| Cell | `U2` Cu | `U2` Ci | `U1` Cu | `U1` Ci |
|---|---|---|---|---|
| `avg` core, default arm (21 / 22 bases) | 1.0141 [1.0079, 1.0461] none | 1.0059 [1.0017, 1.0139] none | 1.0071 [1.0014, 1.0304] none | 1.0045 [1.0018, 1.0149] none |
| `avg` core, oracle arm (21 / 22) | 1.0350 [1.0077, 1.0707] open | **1.0270 [1.0017, 1.0376] cost** | 1.0123 [1.0000, 1.0379] none | 1.0051 [0.9911, 1.0137] none |
| `evt`, oracle (23) | 1.0224 [1.0060, 1.0472] none | 1.0224 [0.9993, 1.0383] open | 0.9898 [0.9867, 1.0031] none | 0.9948 [0.9823, 1.0031] none |
| group `chr` (14 / 16) | 1.0382 [1.0161, 1.0611] open | 1.0181 [0.9854, 1.0286] open | 1.0257 [1.0051, 1.0528] open | 1.0011 [0.9958, 1.0251] open |
| group `ctx` (19) | 1.0199 [1.0053, 1.0296] none | 1.0026 [0.9927, 1.0261] open | 1.0015 [0.9993, 1.0224] none | 1.0052 [0.9801, 1.0260] open |
| group `iso` (21) | 1.0145 [1.0000, 1.0449] none | 1.0044 [0.9935, 1.0439] open | 1.0019 [0.9931, 1.0265] none | 1.0001 [0.9888, 1.0011] none |
| rate lit1 (8, flagged) | 1.0371 [1.0261, 1.0499] none | 1.0149 [1.0046, 1.0238] open | 1.0273 [1.0071, 1.0457] none | 1.0068 [0.9772, 1.0166] open |
| rate lit2 (7, flagged) | 1.0032 [1.0020, 1.0148] none | 1.0157 [0.9836, 1.0592] open | 0.9991 [0.9965, 1.0190] none | 1.0095 [0.9864, 1.0141] none |
| rate lit3 (8, flagged) | 1.0156 [0.9947, 1.0897] open | 1.0235 [0.9916, 1.0826] open | 1.0012 [0.9879, 1.0124] none | 1.0000 [0.9975, 1.0009] none |

- The core of 100 data sets (oracle arm) alone would give `U2` row `cost` at sides with data (1.027, lower end
  above 1). The main reading on 368 data sets gives `open` (1.016). The rule reads the 368; the core is beside.
  Both say the same thing in direction: `U2` is about 1.5% to 2.7% further from the truth at sides with data in
  the oracle arm.
- In the default arm (core) every ratio of both forms is `none`; all intervals lie above 1.
- `U2`'s Cu is highest at lit1, the lowest rate (1.037). Rate cells have 7 or 8 bases (flagged below 10).
- In the core, groups have 2 to 5 bases with a value: no group reading there.
- Net forms: every `Cu_n` and `Ci_n` word of these cells equals its raw word, with two exceptions, both `U2`'s Cu
  near the 1.05 bound: the `reference` level of section 2.3 (`Cu_n` `open`, upper end 1.0595) and rate lit1
  (`Cu_n` 1.0371 [1.0261, 1.050046] `open`; raw `Cu` 1.0371 [1.0261, 1.0499] `none`). Neither is a main-reading cell.

**Cu on stratum `bkg`.** The scorer wrote no Cu or Ci cell for `bkg` (`l2d_s3_cell.tsv` has `bkg` only for package
D's measures). By the base rule (at least 20 sides from at least 3 data sets) no base has a value: the 40
data sets lie on 23 bases (6 with 1 data set, 17 with 2; `l2d_s3_fits.tsv`, this report `14_fix.out`); 39 of them
have units (one `bg-G` data set at lit3 has none), and 20 bases carry one-sided units, with 1 to 69 sides each
(this report, `09_units.out`, `results_local/l2d_s3_report/09_bkg_cu_per_base.tsv`). No base reaches 3 data sets. So Cu on `bkg` is "too little to tell". Pooled over its 716
one-sided units (this report, no interval): `U1` 1.0096, `U2` 1.0046.

### 2.5 Fitted scales

`l2d_s3_health.tsv` (log scales, median [quartiles]) and, on the 15 data sets of the check set where all three forms
exist, `12_scales.out` (this report, from `l2d_s3_fits.tsv`):

| | `U0` | `U1` | `U2` |
|---|---|---|---|
| prior mean of the log trend scale | log 0.01 = −4.61 | −4.61 | log(0.01·√2) = −4.26 |
| `avg` oracle, log trend scale | not in the table | −3.73 [−4.59, −3.18] | −3.41 [−4.13, −2.86] |
| check set, oracle: trend / curvature / residual | −4.61 / −4.70 / −4.61 | −3.84 / – / −4.61 | −3.63 / – / −4.61 |
| check set, default | −4.63 / −4.95 / −4.80 | −4.92 / – / −4.80 | −4.49 / – / −4.80 |

In the oracle arm the single trend scale of `U1` and `U2` is fitted larger than `U0`'s dosage scale (by about
0.8 to 1 on the log scale on the check set): with one scale for both kinds of coefficient, the scale takes the
size the larger kind needs. In the default arm `U1`'s scale is smaller than `U0`'s dosage scale (−4.92 against
−4.63) and `U2`'s a little larger (−4.49). The residual scale does not change.

### 2.6 Package D's measures (beside, not primaries)

`l2d_s3_cell.tsv`, measures `D:<score>`, value = mean over a base's data sets of the paired difference form − `U0`
(`l2d_s3_d.tsv.gz`, column `diff`), median over 23 bases. `avg`, oracle (358 to 364 data sets; `r_large_obs` 173
on 22 bases). The level of each score under `U0` is the median over data sets of `value_U0` (this report,
`13_dlevel.out`).

| Score (better is) | `U0` level | `U1` − `U0` | `U2` − `U0` |
|---|---|---|---|
| `r_large_all` (higher) | 0.392 | −0.0036 [−0.0105, 0.0045] | −0.0045 [−0.0165, −0.0019] |
| `r_large_obs` (higher) | 0.535 | −0.0018 [−0.0144, 0.0013] | −0.0150 [−0.0269, −0.0029] |
| `r_large_unobs` (higher) | 0.390 | −0.0036 [−0.0092, 0.0048] | −0.0041 [−0.0162, −0.0005] |
| `r_large_event` (higher) | 0.407 | +0.0020 [−0.0063, 0.0059] | −0.0008 [−0.0111, 0.0020] |
| `r_small` (lower) | 1.409 | +0.0077 [−0.0039, 0.0225] | +0.0002 [−0.0200, 0.0065] |
| `det_auc` (higher) | 0.603 | +0.0005 [−0.0013, 0.0027] | −0.0016 [−0.0056, 0.0044] |
| `rmse_d0` / `d1` / `d2` (lower) | 0.140 / 0.199 / 0.229 | −0.0000 / +0.0012 / +0.0015, intervals across 0 | +0.0014 / +0.0027 / +0.0024, intervals across 0 |
| `spearman_d0` (higher) | 0.456 | −0.0064 [−0.0163, 0.0013] | −0.0057 [−0.0120, −0.0007] |
| `spearman_d1` (higher) | 0.280 | −0.0096 [−0.0260, −0.0079] | −0.0102 [−0.0253, −0.0055] |
| `spearman_d2` (higher) | 0.225 | −0.0126 [−0.0285, −0.0041] | −0.0112 [−0.0208, −0.0048] |
| `coverage95_d0` / `d1` / `d2` | 0.879 / 0.984 / 0.997 | −0.002 / +0.004 / +0.002 | +0.004 / −0.001 / −0.000 |

- Both forms rank karyotypes one and two copy steps from the data a little worse (`spearman_d1`, `d2`: about
  −0.01 on levels of 0.28 and 0.23, intervals below 0). `U2` recovers large steps a little less (`r_large_all`
  −0.0045 on 0.392; `r_large_obs` −0.015 on 0.535). The other scores show no shift.
- `coverage95` uses the calibrated standard deviation whose constants were fitted on `U0` fits (note 2.8).
- The other strata and every other score are in the same table; `bkg` `r_large_event` has no base with a value.

### 2.7 Fit health

`l2d_s3_health.tsv`, `l2d_s3_fits.tsv`.

| Stratum, arm | Form | Planned | ok | error / final failure | convergence ≠ 0 | restart | post-fit error | structure failed | median T_fit / stored | median peak memory / stored |
|---|---|---|---|---|---|---|---|---|---|---|
| `avg`, oracle | `U1` | 368 | 368 | 0 / 0 | 77 | 0 | 0 | 0 | 0.916 | 0.939 |
| `avg`, oracle | `U2` | 368 | 368 | 0 / 0 | 65 | 0 | 0 | 0 | 0.844 | 0.869 |
| `avg` core, default | `U1` | 100 | 100 | 0 / 0 | 15 | 0 | 0 | 0 | 0.905 | 0.930 |
| `avg` core, default | `U2` | 100 | 100 | 0 / 0 | 13 | 0 | 0 | 0 | 0.873 | 0.865 |
| `evt`, oracle | `U1` / `U2` | 100 / 100 | 100 / 100 | 0 / 0 | 21 / 16 | 0 | 0 | 0 | 0.915 / 0.874 | 0.943 / 0.873 |
| `bkg`, oracle | `U1` / `U2` | 40 / 40 | 40 / 40 | 0 / 0 | 6 / 6 | 0 | 0 | 0 | 0.889 / 0.837 | 0.941 / 0.872 |

- On the 546 pilot rows of each form (oracle and default), convergence codes other than 0: `U1` 110, `U2` 96;
  the stored `U0` fits of the same rows: 134 (`l2d_s3_fits.tsv`, `convergence`, `stored_convergence`).
- Largest outer gradient at the mode, median: 3e-6 to 6e-6 for every form and stratum (`outer_gradient_max_median`).
- All 1,362 new records: `structure_ok`, `seed_equal_stored` and `domain_equal_stored` TRUE; no centre flag;
  `U2`'s reference equals the dominant karyotype in all 636 `U2` records.

## 3. What drives each number

### 3.1 The simulator

- **No general direction.** The simulated landscapes give gain and loss no systematic difference (plan F7). A
  row here says what uncoupling costs on these landscapes. It says nothing about whether a separate gain or loss
  coefficient helps on real data, and no simulation of this kind could show that.
- **A smooth background ties the two sides.** Where the true landscape is smooth along a chromosome, the true
  gain step and the true loss step tend to be opposite in sign (stage 1 measured a negative true coupling, M3).
  `U0`'s dosage coefficient makes the same assumption, so what it borrows from an informed side carries a little
  real information: M4 below 1 (0.978) and `cross` above `msU / 2`. `U1` and `U2` borrow less, give that up,
  and land nearer the level (M4 0.993, 0.997). This is the whole of Cu's departure from 1 at sides without data:
  `U2` +2.5%, `U1` +0.4%.
- **A one-sided event breaks the tie.** Where an event raises or lowers only one side, the coupled fit carries
  that side's value across, which is what Tao's point is about. In the pilot such units are few (93 of the 881
  `evt` units carry a mark at the informed side alone), and all of `U0`'s wrongly low ones lie where neither
  form uncouples (section 2.1).
- **Rate.** Lower missegregation rates leave more one-sided units with fewer cells (stage 1's M1); `U2`'s Cu is
  highest at lit1 (1.037). Rate cells are flagged (7 or 8 bases).

### 3.2 The forms

- **`U2`** uncouples only at its reference. Its other majors stay tied, but its columns count copies from the
  reference in straight lines (no curvature), and one scale replaces two. So it changes values everywhere a
  little, and its fitted scale is larger (section 2.5). The small cost at sides with data (Ci 1.016; 1.027 on
  the core) is of this kind: a different shape of the trend near data, not a loss of borrowing.
- **`U1`** keeps `U0`'s columns and ties the two scales. It uncouples near the centre (|x| < 0.05, 5,088 of
  8,204 units), where it costs least at sides with data (Ci 1.0004) and a little at sides without (Cu 1.0069);
  far from the centre (|x| ≥ 0.25) it is `U0` again in effect (Cu 0.9993).

## 4. Checks, counts, sizing, decisions

### 4.1 Build, checks before the pilot, gate

- Build of the study copy: job 25488417, `build_sha256` 45c76b1b30e1639b… (`log/gate_l2d_s3_checks.txt`); protocol
  file `protocol_r2.sha256` (9bf8a716…805b5a; `log/L2D_3.7c.md` line 19, re-hashed by the main session). Compiled library `karst.so` of the study copy equals stage 2's
  (87060fd34ed1c417…; `l2d_s3_chk_source.tsv` item 8).
- **Source and nodes** (job 25489660; `l2d_s3_chk_source.tsv`): items 1 to 8 pass. One `library_hash`
  (cdae8c41…) equal to today's; the stage-2 library is a build of db9893c1; `method_hash`, `runner_hash` and
  `code_hash` equal today's; seed key and seed of all 30 stored records equal the stored default fit's; all 30
  converged; one node kind (`location=local`).
- **Identity** (30 `U0` fits through the plug-in, both arms; `l2d_s3_chk_identity_r2.tsv`): 30 of 30 identical in
  all ten fields (`status`, `convergence`, `map`, `domain`, `prediction`, `minobs`, `seed`, `seed_key`,
  `as_alfak_seed`, `rng`). The first run (25490093; `l2d_s3_chk_identity.tsv`) was already identical in every
  field; it failed only because the node-kinds table listed 23 nodes and 16 tasks ran on nodes outside it
  (`l2d_s3_chk_identity_nodes.tsv`). Tao chose to complete the table (70 nodes, one feature `location=local`;
  `l2d_s3_node_kinds_r2.tsv`) and re-run the comparison without new fits: 25490706, 30 of 30 with kind and cores
  equal (`l2d_s3_chk_identity_nodes_r2.tsv`).
- **Gradient** (compare job 25490095; `l2d_s3_chk_gradient.tsv`, `l2d_s3_chk_judged.tsv`): judged fits `U1` 28 of
  30 (2 not converged, not judged), `U2` 30, `U0` control 30. All judged `U1` and `U2` fits pass. **One `U0`
  control fails**: `abm_karst__MD-G0p8-chr-x1p3__S165215__lit3__T2-i1-d3`, default arm, the unpatched model; all
  three outer parameters fail at the mode (they pass at the start) with "finite difference not stable" (the two
  finite differences disagree by more than the bound, for example parameter 3: g = 0.0358, g_fd = 0.00039 at
  h = 1e-3 and −0.0016 at h = 1e-4). By the note this is a stop of its own (the check, not a form, at fault).
  Tao accepted it as a limit of the finite-difference check ("Follow both recommendations": both items as recommended). The
  code's gate job 25491167 prints "not PASS" for this one count only; the main session wrote the gate file
  `PASS` with this limit named (`log/gate_l2d_s3_checks.txt`).
- **Laplace** (`l2d_s3_chk_laplace.tsv`): every judged fit passes all three items (`U0` 30, `U1` 28, `U2` 30); the
  2 non-judged `U1` fits pass too. This is a check of health, not of the accuracy of the Laplace approximation.
- **Structure** (`l2d_s3_chk_structure.tsv`): 90 of 90 pass all four items; and `structure_ok` holds for all 1,362
  records.
- **Rebuild** (25490841 + 25490951; `l2d_s3_chk_rebuild.tsv`): 90 tasks, judged 88, failed 0. Joint objective and
  trend coefficients equal to the record (difference 0); the package's own gradient at the stored mode at most
  2.9e-8; `as_alfak` again gives identical `k` and `mean` where a map exists (item 4 not applicable for 8 of
  30 records per form, which hold no map).
- **Modes** (25490973 + 25491162; `l2d_s3_chk_modes_counts.tsv`, `l2d_s3_chk_modes.tsv`): c_U0 = 2, c_U1 = 1,
  c_U2 = 1 data sets of 15 with a lower extra start (J, the fit's final objective = the negative log marginal
  likelihood, lower by more than 0.01); 15 of 15 readings per form; no
  stop (the stop needs c_U1 or c_U2 − c_U0 ≥ 3, or c_U0 ≥ 3). The lower starts are in two `ctx` data sets at
  lit3; the largest drop in J is 4.46 (`U0`), 0.89 (`U1`), 5.92 (`U2`); the largest change of fitted fitness
  over the nodes 0.10 to 0.21.

### 4.2 Counts

- **Fits** (`l2d_s3_fits.tsv`): 1,362 records, all `file_state` `ok`, `status` `ok`: 30 identity (`U0`), 60 check
  fits (`U1`, `U2`, both arms, also pilot fits), 180 mode fits, 1,092 pilot fits (`U1` and `U2`: 461 oracle and
  85 default each). Distinct data sets with new fits: 476 in the oracle arm, 100 in the default arm.
- **Data sets per stratum** (`l2d_s3_counts.tsv`, `planned_fits`): `avg` 368 (core 100, extension 268; 23 bases × 16),
  `evt` 100, `bkg` 40 (20 `bg-G`, 20 `bg-MG`), default arm 100 (the core; 7 of them also in `evt`). Planned = run
  for every form and stratum. Dropped fits: none, for any reason.
- **Units** (`l2d_s3_counts.tsv`, oracle unless named): no unit dropped for lack of a value under any form, so the
  common set and the pair set equal all units.

  | Set | Units | both | gain only | loss only | none |
  |---|---|---|---|---|---|
  | `avg` | 38,944 | 4,088 | 3,504 | 4,700 | 26,652 |
  | `avg` core (oracle; default the same) | 10,461 | 1,225 | 1,058 | 1,398 | 6,780 |
  | `evt` | 9,737 | 1,174 | 1,120 | 1,440 | 6,003 |
  | `bkg` | 3,802 | 480 | 319 | 397 | 2,606 |

- **Frame condition**: the stored `U0` fit is the comparator. Stage 1 dropped 142 of 2,970 planned data sets
  whose default oracle fit had ended in error (140 at lit3); the pilot is drawn from the 2,828 kept.

### 4.3 Sizing and stop S-3

From `l2d_s3_size_rule.tsv` (rows `w_u_n*`, `w_i_n*`; the same values as note 6.4, and recomputed from
`l2d_s3_size.tsv` as the median of `half_width` over the 200 subsamples, this report `14_fix.out`): median half-width
w(n) of the 95% interval of each stand-in. The floor of P_u on all frame data sets, `w_u_all`, is 0.0162; the frame
holds a median of 54 data sets per base (37 to 108; `frame_datasets_per_base_*`, `l2d_s3_size_base.tsv`).

| Stand-in | Limit | n = 4 | 6 | 8 | 12 | 16 |
|---|---|---|---|---|---|---|
| P_u, sides without data (for Cu) | 0.04 | 0.0237 | 0.0184 | 0.0175 | 0.0156 | 0.0139 |
| P_i, sides with data (for Ci) | 0.015 | 0.0858 | 0.0738 | 0.0617 | 0.0475 | 0.0389 |

No n met both limits, so S-3 fired before any new fit (w_i(16) = 0.0389 = 2.6 times its limit). Tao: run at the
upper bound, n = 16, and judge "no material difference" on the sides without data only (note r3, row `none`).
Realised half-widths at n = 16 (main reading): Cu 0.0079 (`U1`) and 0.0164 (`U2`); Ci 0.0054 and 0.0120. The
stand-in for Ci was three (`U2`) to seven (`U1`) times too wide; the one for Cu was close for `U2`.

### 4.4 Tao's decisions in this stage

| When | Decision |
|---|---|
| after the review of the note | (a) checks drawn only from stored fits with `convergence == 0` and judged only on converged fits; (b) `evt` read with stage 1's per-base rule (at least 20 units from at least 3 data sets), 10 units beside |
| stop S-3 | run at the upper bound (n = 16); "no material difference" on sides without data only |
| identity, first run | complete the node-kinds table (70 nodes) and re-run the comparison without new fits |
| gradient, one `U0` control | accept it as a limit of the finite-difference check ("Follow both recommendations") |

### 4.5 Compute used

Measured (sacct `CPUTimeRAW`, from the main log as given in the brief; `log/L2D_hpc_actual.md`): first array 1.78
CPU-h for 90 fits; mode check 2.70 CPU-h for 180 fits (estimate 1.9 CPU-h, `log/L2D_3.8.md` line 9 and
`log/L2D_hpc_estimates.md` line 42; ×1.42 low); pilot 20.63 CPU-h for 1,092 fits (estimate 26 CPU-h,
`log/L2D_3.10.md` line 8 and `log/L2D_hpc_estimates.md` line 44); rebuild and identity re-run 0.71; units and
summary 1.11. Total 26.93 CPU-h: the sum of these five items; about 0.14 CPU-h of small check jobs is not in it
(`log/L2D_3.12_check.md`). The amendment's planning figure was about 1,440 CPU-h for stage 3 at the cap, at an
assumed 1 CPU-h per fit (`PLAN_L2d_AMENDMENT_1_r2.md` line 568, section 6.2). Pilot jobs: array 25491188, units 25492324 (40
parts), summary 25492371. Memory tiers 8G and 16G; no out-of-memory.

## 5. Re-computation (step 3.11, agent L2D_3.11b)

Source: `log/L2D_3.11b.md`, `results_local/l2d_s3_recompute/summary_compare.tsv`,
`results_local/l2d_s3_recompute/words_nearbound.tsv`. Independent code, from the per-unit, later, fit and D tables
alone. **Verdict: reproduced, with three reservations.**

- Every base value (62,963 rows, largest difference 6.9e-15), cell median and pooled ratio (4,884 cells, 5.8e-15
  and 7.3e-15), the `evt` reading (8 rows, exact), M6 (1,440 rows, one `median_ratio` at 1.2e-10), M7, health and
  counts (exact or below 1e-14) agree. Rows `U1` and `U2`: every field equal. Main-reading words: equal.
- **Reservation 1, Monte Carlo spread of the intervals.** Interval ends from an independent bootstrap of 10,000
  resamples agree within 0.005 at 3,781 of 3,891 lower ends and 3,726 of 3,891 upper ends; the largest
  difference on a ratio cell is 0.12 (`log/L2D_3.11b.md`); on package D's count-scale scores the stored and
  re-computed ends differ by up to 5 (lower) and 0.4 (upper) (`summary_compare.tsv`, rows `lo`, `hi`). A
  200,000-resample reference sits within 0.005 of at least one of the two at every end. The cause is the
  quantile of a discrete median (it jumps between base values), not a difference of method. The seed rule of
  note 7.3 could not be reproduced (the hash behind `km_seed()` was not given to the re-computation).
  Main reading, stored against re-computed: `U2` Cu [1.0065, 1.0394] against [1.0065, 1.0444]; `U2` Ci
  [0.9999, 1.0239] against [0.9999, 1.0238], 200,000-resample reference [1.0045, 1.0238]; `U1` Cu [0.9991,
  1.0150] against [1.0001, 1.0150]; `U1` Ci [0.9988, 1.0095] against [0.9988, 1.0121]. Every main word is the
  same under all three intervals. `U2`'s Ci stays `open` under every version because its upper end lies above
  1.02 and its median (1.0157) below it; its Cu stays `none` (re-computed upper end 0.0056 under 1.05).
- **Reservation 2, one word of 432.** `avg`, oracle, `common`, split `reference`, level `reference`, `U2`, `Cu_n`:
  stored [1.0017, 1.0595] `open`; re-computed and reference [1.0017, 1.0491] `none`. The stored upper end is the
  outlier. Not a main-reading cell. 253 words have an interval end within 0.005 of a decision bound
  (`words_nearbound.tsv`); only this one changes.
- **Reservation 3, a label.** The stored `n_units` of the informed-side measures (Ci, Ci_n, E_F_i, E_0_i; 6,080 base
  rows, 416 cells) counts sides, not distinct units (up to 377 apart). The values are unaffected. This report
  calls the 16,380 of section "Outcome first" sides.

## 6. Limits

1. **The frame is conditioned on `U0`'s success.** Units exist only where the stored `U0` fit produced values:
   stage 1 dropped 142 data sets whose default fit failed (140 at lit3). A form that would fit where `U0` failed,
   or fail where it was never tried, is not seen.
2. **The asymmetry of `none`.** With the size at the upper bound (S-3), the pilot can show a material cost or gain
   at sides with data, but not their absence within 0.02 unless the interval falls inside the band. For `U1` it
   does ([0.9988, 1.0095]); for `U2` it does not ([0.9999, 1.0239], 0.0039 past the band), and on the 100-data-set
   core `U2`'s Ci reads `cost` (1.027 [1.0017, 1.0376]). `U2`'s row `none` rests on the sides without data.
3. **One accepted gradient control.** The finite-difference check failed on one converged `U0` control (default arm)
   at the mode; Tao accepted it as a limit of that check. So the gradient check is shown to work on 29 of 30
   controls, not 30.
4. **Monte Carlo spread of intervals**: ends move by up to about 0.005 on most ratio cells and up to 0.12 on a few
   (section 5). No main word depends on it.
5. **Where the forms act.** `U2` uncouples at its reference only (24% of one-sided units), `U1` near the centre
   only. Tao's wrongly low units in `evt` lie elsewhere (section 2.1), so the pilot cannot show whether
   uncoupling at those majors would change them.
6. **Strata with few bases.** `bkg` has no base with a value for Cu (1 or 2 data sets on each of 23 bases); rate cells have 7
   or 8 bases; core group cells 2 to 5. The `informed`-marked `evt` subset has 93 units.
7. The sizing's stand-in for Ci was three to seven times wider than the realised Ci intervals (section 4.3), so
   the sizing was a poor guide at sides with data; the selection and sizing tables (`l2d_s3_select*.tsv`,
   `l2d_s3_size*.tsv`) agree with the note and with the counts used here.
8. Every result is on simulations of two simulators with no general gain/loss asymmetry; it is development
   evidence, not confirmation.

## 7. The price of stage 4 (for Tao at G-L2d-2a, amendment 3.8 (c))

**Measured cost per fit.** Pilot array: 20.63 CPU-h for 1,092 fits = **0.0189 CPU-h (68 CPU-s) per fit**, the
post-fit work included. Split by the forms' summed record seconds (`l2d_s3_fits.tsv`, pilot rows: `U1` 32,213 s,
`U2` 31,095 s): `U1` 0.0192, `U2` 0.0186 CPU-h per fit. One core per task (`l2d_s3_stored_times.tsv`,
`stored_cores_per_task`).

**Assumptions.**

- A1. Stage 4 fits each form on all of stage 1's kept data sets (2,828: lit1 693, lit2 565, lit3 490, r1 1,080;
  stage 1's `l2d_counts.tsv`, item `kept`, as given by `log/L2D_3.12_check.md`). Stage 1 read r1 in one arm
  ("both"), the lit1-3 data sets in two. So the fits per form are 2 × 1,748 + 1,080 = **4,576**. (The first version
  used the upper bound 5,656.) Adding the 142 data sets stage 1 dropped (all at lit2 or lit3) would add 284 fits
  per form (5.4 CPU-h).
- A2. The pilot's rows cost what the frame's rows cost. The pilot drew `avg` uniformly over bases; its stored
  `U0` seconds average 65 s (oracle) and 61 s (default) per fit (`l2d_s3_stored_times.tsv`). r1 rows were not
  in the pilot; their cost is assumed the same.
- A3. The stored `U0` fits are reused; `U0` is not fitted again.
- A4. Scoring scales with the number of fits: 1.11 CPU-h for 1,152 new fits in stage 3.
- A5. Forecasts: the amendment names them but fixes no number. Priced at one forecast run of 5 replicates per new
  fit, at 125 CPU-s per run. That figure is an assumption here: it is the amendment's cost of a forecast run of
  stage M1 (`PLAN_L2d_AMENDMENT_1_r2.md` line 569 and line 606: "125 CPU-s, 5 replicates, 3 horizons", plan F9, upper
  value), not a measurement of stage 4's forecasts. If the stored `U0` fits have no forecasts yet,
  their runs are a separate line.
- A6. The fold follower of `as_alfak` (held-out folds under `U1`, `U2`): the amendment defers its price to stage 4
  and gives no figure; nothing in this stage measured it, and the patch refuses folds under `U1`, `U2` today. It
  needs a code step and an audit first. Priced only as a unit: if one held-out refit costs one fit, each refit
  per data set and arm adds the fit line again.
- A7. No reruns: the pilot had 0 failures and 0 out-of-memory.

**Price (CPU-h).**

| Item | `U2` only | `U1` only | Both |
|---|---|---|---|
| Fits (4,576 per form) | 84.9 | 88.0 | 172.9 |
| Scoring (A4) | 4.4 | 4.4 | 8.8 |
| **Fits and scoring** | **89.3** | **92.4** | **181.7** |
| Forecasts, one run per new fit (A5) | +158.9 | +158.9 | +317.8 |
| **With forecasts** | **248.2** | **251.3** | **499.5** |
| `U0` forecasts, if not already made (A5) | +158.9 | +158.9 | +158.9 |
| Fold follower, per held-out refit (A6) | +84.9 | +88.0 | +172.9 |

These equal the number check's figures (`log/L2D_3.12_check.md`).

Disk: pilot records have a median of 0.178 MB (`U2`) and 0.193 MB (`U1`) and at most 0.72 MB (`l2d_s3_fits.tsv`,
`record_bytes`), so 4,576 records take about 0.81 GB (`U2`) to 0.88 GB (`U1`) per form (3.3 GB if all were as large
as the largest). The check's 0.85 GB lies between the two.

## 8. Files

- This report: `report/REP_L2d_stage3_Ver2.md` (first version `report/REP_L2d_stage3.md` kept). No figures.
- The report's scripts and outputs (all reads in R after `kn_split_guard_start()`, one process at a time):
  `results_local/l2d_s3_report/01_headers.R` to `14_fix.R` and their `.out` files;
  `09_bkg_cu_per_base.tsv`.
- Inputs: TAB (`l2d_s3_rows.tsv`, `_words.tsv`, `_cell.tsv`, `_base.tsv.gz`, `_evt.tsv`, `_m6.tsv`, `_m7.tsv`,
  `_health.tsv`, `_counts.tsv`, `_d.tsv.gz`, `_fits.tsv`, `_units.tsv.gz`, `_timing.tsv`, `_stored_times.tsv`,
  `_select.tsv`, `_select_counts.tsv`, `_size.tsv`, `_size_base.tsv`, `_size_rule.tsv`, the
  `_chk_*` tables with the `_r2` identity tables in force); `log/L2D_3.11b.md`; the re-computation's two files;
  `log/gate_l2d_s3_checks.txt`; the note, the plan and the amendment sections named in the brief; `log/L2D_3.12_check.md`;
  the source lines of `log/L2D_3.7c.md`, `log/L2D_3.8.md`, `log/L2D_3.10.md`, `log/L2D_hpc_estimates.md`. No table
  had a column named `split`.

## Changes from the first version

Made after the number check (`log/L2D_3.12_check.md`). None changes a number, word or row of the main reading.

1. Section 2.4: the net-form sentence named one differing word; there are two (`reference` level and rate lit1,
   both `U2`'s `Cu_n` `open` against raw `none`, near 1.05).
2. Section 2.4 and limit 6, `bkg`: 40 data sets on 23 bases (6 with 1, 17 with 2), 39 with units, 20 bases with
   one-sided units; the first version said 20 bases. The conclusion (no base with a Cu value) stands.
3. Section 2.6 roundings: `r_small` level 1.409; `r_large_event` `U2` − `U0` −0.0008; `det_auc` `U2` − `U0` lower
   end −0.0056. Section 4.3: `U2`'s Cu half-width 0.0164.
4. Section 7 and "Outcome first": stage 1's 2,828 data sets are lit1 693, lit2 565, lit3 490, r1 1,080, r1 read in
   one arm, so 4,576 fits per form, not 5,656. Price table recomputed from the same measured cost per fit; it equals
   the check's figures. Disk 0.81 to 0.88 GB per form.
5. Section 2.1, 4.3 and limit 7: the selection and sizing tables are now on the Mac; their numbers replace the
   "not on the Mac" notes (evt qualifying counts; sizing values from `l2d_s3_size_rule.tsv`, all ten equal to the
   note's; `w_u_all` 0.0162).
6. Sources named: estimates 1.9 and 26 CPU-h (`log/L2D_3.8.md`, `log/L2D_3.10.md`, `log/L2D_hpc_estimates.md`);
   `protocol_r2.sha256` (`log/L2D_3.7c.md`); 1,440 CPU-h and 125 CPU-s (amendment lines 568, 569, 606; the latter
   marked as an assumption for stage 4); the stage-3 total is the sum of five items, about 0.14 CPU-h of small
   jobs not in it.
7. Glosses: a plain-words key to the codes of the first lines before "Outcome first"; `msU` and `J` glossed where
   they first appear and in section 1.
