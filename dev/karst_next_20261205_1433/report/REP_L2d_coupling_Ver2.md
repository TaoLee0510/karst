# L2d stage C | Landscapes with a set coupling: what the trend forms `U3` and `U4` cost or gain, read as a curve (label `l2d_cpl_20261220`)

For Tao, for gate G-L2d-3b (the gate after stage C). Part 1: the fits, the curve, the cross-check. The section on the forecasts comes later.
**Version 2**: the first version with the corrections of the number check (`log/L2D_C.16a_check.md`); section 12 lists every change. The first version stays as `REP_L2d_coupling.md`.
Author: agent `L2D_C.16a` (claude-opus-5-5), 21 December 2026; corrections by agent `L2D_C.16a_fix` (claude-sonnet-5-5). The author wrote none of the code, the scoring or the re-computation.
Development simulations only; no real data.

## First page

**Read first: three things missed on the way, and your terms for going on.**

1. **The levels span less than was asked for.** The coupling that the populations realised rises with the level, but its span is 0.647 before the
   fits and 0.601 after them, against 0.743 required. The bound was not changed. The miss stands.
2. **The strongest level, `str`, rests on few bases.** Its realised coupling could be measured on 5 base landscapes before the fits and on 4 after
   them; 5 are needed. The axis stays the one measured before the fits: `str` −0.593, level −0.5: −0.537, −0.25: −0.314, 0: −0.152, +0.25: +0.054. No statement along the
   realised coupling rests on `str` alone, and nothing is said outside about −0.6 to +0.05. The strong end is read on the cross-check, apart.
3. **The start check of `U4` was missed at three places:** `U4a` at −0.5 (6 of 17 data sets read reach a better fit from another start), `U4a` at +0.25 (6 of 18), `U4b` at −0.25 (7 of 17); the rule's limit is 6 of the 18 data sets planned (table in section 4). The rows
   of `U4` stand with this reservation (marked ‡). Its fitted share is not read at these places, nor is R at these three
   levels. (R: how much of the gap between the two priors of `U4` the data leave open; it needs both settings.)

**What the curve can say.** "Each level is an assumption about how chromosomes behave. The curve says how each form does under that assumption. It does not
say which assumption holds." "The landscapes are a GRF background plus an additive layer that is not a GRF. The layer's share of the one-step variance near the founder is 0.6 at
every level; it is a second assumption. The background brings a coupling of about −0.5 of its own. So the layer is a straight line per chromosome at the level `str`, has steps that
mostly continue at −0.5, nearly independent steps at −0.25, and is a zig-zag at 0 and +0.25. At `str` and −0.5 `U4` is fitted to a truth close to its own kind, at −0.25 `U3` is, and
at 0 and +0.25 the additive part has a shape that only `U0`'s curvature term comes near." (GRF: the study's random wave-field landscape. Founder: the karyotype every population starts from. Zig-zag: along the copy numbers of a chromosome, fitness goes up and down in turn.)

**What was asked.** KARST's default trend (`U0`) lets a gain of a chromosome inform the loss of the same chromosome. You want a form that does not. On the study's own landscapes gain
and loss are linked, so such a form tends to lose there. You asked for landscapes where the link, the **coupling**, is set by us, at several levels: −1 means a loss undoes what
a gain does; 0 means the two are unrelated; above 0 both tend to point the same way.

| Form | In plain words |
|---|---|
| `U3` | gain and loss of a chromosome are separate at every major karyotype (a karyotype with many cells) |
| `U4a` | the data set fits how far one copy step continues the step before it; the prior starts at "half" |
| `U4b` | the same form; the prior starts near "not at all" |
| `U2`, beside | gain and loss are separate only where a chromosome has the copy number of the dominant karyotype |

**What came out.** Error of the fitted fitness steps over the default's error; below 1 is better than the default. A "side" is a major's neighbour, one copy more or less of one chromosome.
It is "with data" if it has at least one cell. Medians over 15 base landscapes; landscapes without an event; fits given the population's own missegregation rate.

| Form | Error at | `str` | −0.5 | −0.25 | 0 | +0.25 |
|---|---|---|---|---|---|---|
| `U3` | sides without data (Cu) | 1.115 `cost` | 1.037 `none` | 1.006 `none` | 0.997 `open` | 0.946 `help` |
|  | sides with data (Ci) | 1.052 `cost` | 0.993 `none` | 0.963 `help` | 0.903 `help` | 0.928 `help` |
| `U4a` | sides without data (Cu) | 1.000 `none` | 1.009 `none` | 0.993 `none` | 0.981 `open` | 0.949 `help` |
|  | sides with data (Ci) | 1.011 `none` | 0.993 `none` | 0.968 `help` | 0.927 `help` | 0.957 `help` |
| `U4b` | sides without data (Cu) | 1.055 `cost` | 1.023 `none` | 1.005 `none` | 0.994 `open` | 0.945 `help` |
|  | sides with data (Ci) | 1.025 `cost` | 0.988 `open` | 0.967 `help` | 0.903 `help` | 0.930 `help` |
| `U2` | sides without data (Cu) | 1.049 `open` | 1.018 `none` | 0.994 `none` | 1.005 `open` | 0.984 `none` |
|  | sides with data (Ci) | 1.038 `cost` | 0.997 `open` | 0.984 `open` | 0.962 `open` | 0.952 `help` |

`cost`, `help`: a material difference (tolerance 5% at sides without data, 2% at sides with data). `none`: inside the tolerance. `open`: the interval fits no word.

![Figure 1](fig_L2d_coupling/fig1_curve_Ver2.png)

*Figure 1. The curve. The points marked ‡ (`U4a` at −0.5 and +0.25, `U4b` at −0.25; both panels) carry the reservation of point 3. Source: TAB `l2d_cpl_curve_words.tsv`, `l2d_cpl_coordinates.tsv`; script `R/kn_l2d_cpl_report_fig_Ver2.R`.*

**What it means.**

- **`U3`: it depends on the level.** At the strongest level built (`str`; 5 bases before the fits, 4 after) it costs (11.5% at sides without data); this is not read as an effect of the realised coupling (−0.59 at `str` against −0.54 at −0.5). At −0.5 and −0.25 there is no material difference at sides
  without data. At +0.25 it helps there (5.4%). At sides with data it helps from −0.25 upwards.
- **At the level 0, "unrelated", `U3` shows no gain at sides without data** (0.997, `open`). This was not predicted.
- **`U4a` costs at no level** (‡ at −0.5 and +0.25) and helps in the same places as `U3`. `U4b` behaves like `U3`, with a smaller cost at `str`.
- **In the main reading (own rate) the default does not adapt:** its fitted coupling stays between −0.80 and −0.90 at the levels −0.5 to +0.25 while the truth goes from −0.54 to +0.05. In the default arm (5e-5) it rises with the level, from −0.81 to −0.64, and stays far below the truth.
- **The gain of `U3` at sides without data sits in one place:** "off the hinge", where the major's copy number of the chromosome differs from the dominant karyotype's (16% to 23% of the places with data at one side only). There `U2` still ties the loss to the gain. Elsewhere `U3` and `U2` are alike. These landscapes lean to `U3` at just these units (section 5.3). "The two differ only at units away from the hinge. On these landscapes the layer there is a chain, which is nearer to `U3`'s prior; the hinge twin is the one condition built the other way."
- **`U4` reads the data, on the levels that are left** (this report; section 4). R rests on two levels, `str` and 0; at 0 it is below 1 only with the fits between the two branches left out (with them its interval is [0.813, 1.034]); for `U4a` the word is the branch's, which gives the direction of the answer, not its size. At `str` the data close about half of the gap between its two priors; at 0 about a tenth.

**Where the other readings say less, or otherwise.**

- *Default rate (5e-5) in the fit:* costs at `str` remain for `U3` and `U2`. Help at sides without data disappears for every form; help at sides with data remains at 0 and +0.25 for the new forms.
- *With a chromosome event:* no form helps at any level, and at sides without data no trend is shown. `U3` and `U2` still cost at `str`. With the event the populations at −0.25, 0 and +0.25 realised nearly the same coupling (−0.08, −0.10, −0.02); at −0.5 it was −0.65; no value at `str` (3 bases).
- *On the units where borrowing itself can be measured* (M4's units): no form helps at any level, and `U3` and `U4b` cost at −0.5 (8%).
- *One word hangs on the draw:* `U3` at −0.5 is row `none` in the main reading and `open` in the reading beside it (the pair set). The units are the same; only the random draw of the interval differs. Seven more cells differ between the two sets or at 200,000 resamples (`U4a` Ci at −0.5 and `str`, `U4b` Cu at −0.5, `U4b` Ci at −0.5 (sign word), `U4a` Cu at 0; `U3` over `U2` at −0.5 and −0.25): table in 3.1.
- *Pure wave fields, apart:* `U3`, `U4b` and `U2` are worse at sides without data at the wavelengths 0.4 and 0.8 (coupling −0.82 and −0.98; 5% to 13%), but not at 1.6 (−1.02). `U4a` stays within the tolerance at all four. Read apart: three wavelengths on 7 to 11 bases each, where ruggedness and coupling change together and the couplings lie outside the range of the curve (about −0.6 to +0.05); not part of the curve.

**What it does not show.** Which level holds for cells. No number here decides that. The gain at +0.25 follows from landscapes built at +0.25, with a zig-zag layer. One family of landscapes, one generating rate, 15 base
landscapes; development evidence, not confirmation.

**What you decide at G-L2d-3b** (this report recommends nothing):

| | Option | Price, CPU-hours |
|---|---|---|
| (a) | `U3`: dropped, or kept beside `U2` as an optional form for the later implementation plan. `U4`: the same, with the p you name. `U0` stays the default in either case | 0 |
| (b) | Forecasts on the new landscapes | already chosen by you (option B); under way |
| (c) | One more level (both conditions, 360 data sets) | about 95 |
| (c) | Ten more base seeds in one simulator, all levels, both conditions (900 data sets) | about 237 |
| (c) | Another family of five levels, both conditions (1,800 data sets); without the event | about 473; about 237 |
| (d) | Deferred from G-L2d-3a: a form on all of stage 1's data sets, with forecasts | `U3` about 258, `U4a` about 272, `U4b` about 275 (stage-6 report) |

*Prices of (c): this report, from measured unit costs (section 9), without forecasts.*

## 1. Key to every code

Folders: **ROOT** = `results_hpc/l2d/l2d_cpl_20261220`; **TAB** = `ROOT/tables/`; **PRE** = `ROOT/prefit/`; **XTAB** = `results_hpc/l2d/l2d_cpl_20261220x/xw/tables/`. "The plan" = `PLAN_L2d_AMENDMENT_3_r3.md`
(fc19a493); "the note" = `design/D2d_COUPLING_r2.md` (916a25e4); "the forms note" = `design/D2d_U3U4_r2.md` (083f41fe). "(this report)" = made here, not yet re-computed by another agent.

| Code | Plain meaning |
|---|---|
| `U0` | the package's default trend: per chromosome one dosage and one curvature coefficient; data at one side of a chromosome also move the other side |
| `U2` | per chromosome one coefficient above and one below the dominant karyotype's copy number |
| `U3` | every one-copy step of a chromosome has its own coefficient |
| `U4a`, `U4b` | `U3`'s steps plus one dosage slope per chromosome, with two fitted scales; preset p = 0.5 and 0.1 |
| coupling | how far the gain step of a chromosome tells its loss step. A slope, stage 1's "split" form |
| set level | the coupling a landscape is built to have, near the founder: −0.5, −0.25, 0, +0.25 |
| `str` | the strongest level the family reaches: the layer is a straight line. No set value; its measured value is −0.81 (median) |
| realised coupling; M3, `M3pre` | the true coupling at the majors of the populations; after the fits, and before them |
| M2 | the coupling of the fitted steps |
| layer; share; φ | the additive part of the landscape; its part of the one-step variance (0.6); how far one step of the layer continues the one before (1 straight line, 0 independent, below 0 zig-zag) |
| background | the study's patchy mixture of wave fields, `MG-J3-P4-g` |
| hinge twin, `hng` | one extra condition: the layer is two straight lines that meet at the founder's copy number. Set beside the level −0.25 only |
| base | one simulated base landscape with all its levels, populations and data sets |
| major; unit; side; informed | a karyotype with many cells; one data set, major and chromosome with both neighbours; one neighbour; it has at least one cell ("with data") |
| one-sided unit | exactly one side informed |
| reference; hinge | the karyotype with the most cells; its copy number of a chromosome. At the hinge `U2` separates gain and loss, off the hinge it ties them |
| Cu, Ci | root mean square error of a form over that of `U0`, at sides without data and with data; median over bases |
| words | tolerance t = 0.05 (Cu), 0.02 (Ci). `cost`: median above 1 + t and lower end above 1. `help`: the mirror. `none`: whole interval inside 1 ± t. `open`: none of these, or fewer than 5 bases |
| \* after a word | an interval end lies within 0.005 of a bound |
| sign words | no tolerance: `higher` (interval wholly above 1), `lower`, else "no difference shown" (n.d.) |
| row U | the rule that joins Cu and Ci (plan 6.4). In force (S-3, your ruling in stage 3): row `none` needs Cu `none` and Ci neither `cost` nor `help`. Strict: both `none` |
| main cell | oracle arm, no event, both simulators, all majors, units with a value under all five forms (common set). Pair set: units with a value under the form and `U0` |
| oracle arm; default arm | the fit gets the population's own rate; or 5e-5. All populations here have the rate lit2, 4.9e-4 (the note, section 12: every population is at lit2) |
| T̂; π̂; π° | `U4`'s fitted total size of a first step; the fitted share of it that continues; the share its prior alone gives at that total |
| displacement; branch | π̂ − π°, where the prior has one mode; where it has two, the side the fit took: "upper" = continuation |
| R | the part of the gap between `U4a` and `U4b` that remains. 1: the priors alone; 0: the data decide |
| start check (mode check) | extra starts of a fit; a miss is 6 or more of 18 data sets with a better fit from another start |
| M4; "level only" | error at the side without data over the error of predicting the major's general step there. Below 1: borrowing from the other side helps |
| package D; R_0, R_1, R_2 | the study's landscape scores per fit; error ratios at karyotypes 0, 1, 2 copy steps from the data |
| S-C2 | stage C's stop after a missed gate |
| GRF; wavelength | the study's random wave field; a short wave is rugged |

## 2. What was built, and what passed before the fits

**The family.** Fitness = the background, scaled down, plus a layer: one value per chromosome and copy number. Between the levels of a base only φ changes (and with it, slightly, the layer's scale).
Background, raw draws, event, first day and the simulators' random numbers are shared. φ is solved for every base landscape, so that the whole landscape has the set coupling near the founder.

| | `str` | −0.5 | −0.25 | 0 | +0.25 | hinge twin |
|---|---|---|---|---|---|---|
| measured coupling, independent sample, median (range) of 15 | −0.812 (−0.871 to −0.749) | −0.501 (−0.507 to −0.495) | −0.249 (−0.260 to −0.238) | 0.002 (−0.006 to 0.009) | 0.253 (0.236 to 0.260) | −0.269 (−0.295 to −0.257) |
| the same further out (walks to 16 steps) | −0.80 | −0.51 | −0.28 | −0.08 | 0.15 | −0.34 |
| realised at the majors, before the fits [interval], bases | −0.593 [−1.024, −0.520], 5 | −0.537 [−0.623, −0.341], 11 | −0.314 [−0.392, −0.142], 12 | −0.152 [−0.451, −0.073], 13 | 0.054 [−0.133, 0.220], 13 | −0.396 [−0.668, −0.090], 9 |
| realised, after the fits | 4 bases: no value | −0.537 | −0.314 | −0.152 | 0.054 | −0.396 |
| φ, median (range) | 1 | 0.56 (0.15 to 0.83) | 0.11 (−0.33 to 0.61) | −0.33 (−0.64 to 0.22) | −0.76 (−0.91 to −0.41) | 0.11 (−0.33 to 0.61) |
| layer's share, median | 0.600 | 0.602 | 0.600 | 0.600 | 0.599 | 0.601 |
| additive share near the founder, median | 0.71 | 0.69 | 0.69 | 0.70 | 0.71 | 0.70 |
| step size over that at −0.5, median | 1.02 | 1 | 1.00 | 1.01 | 1.02 | 1.01 |

- **The additive share is about 0.7 at every level**, against 0.32 for the background alone (the note, 5.3). These landscapes are mostly a sum over chromosomes near the founder. That is more than in the study's patchy landscapes.
- **What held by construction.** φ and the layer's scale are solved, so "set against measured" and "share" on the solve sample test the code only. The independent sample and the realised coupling are the tests.
- **Passed:** the patched code returns every old landscape and both stored populations unchanged (34 rows, 0 different); the law of the layer (2,000 layers, 0 rows failed); all 897 truth gates on 165 landscapes (0 missed); a
  second computation of the coupling by other code (165 of 165); the comparison with stage 1's stored values; every condition informative (15 of 15 and 5 of 5 landscapes); the counts (12 or more bases, 407 or more one-sided units).
- **One base seed of 15 was replaced** by a reserve, on the truth alone: 169012 could not reach a level. It had the most strongly coupled background (−0.75).
- **Missed (stop S-C2, twice): the realised coupling.** It rises: slope 0.659 [0.519, 1.126] before the fits, [0.497, 1.126] after (13 bases). Its span is short. Required: 0.70 × 1.062 = 0.743; found 0.647 and 0.601. After the fits `str` also has too few bases.
  You ruled: go on, the bound is not changed.
- **Missed (stop S-C2): the start check of `U4`** (first page, point 3). It ran on 18 event-free data sets per level in the oracle arm (174 of the 180 planned were read), 706 of 720 extra starts (14 could not be drawn as asked). Table in section 4.

*Sources: `ROOT/qual_summary/qual_landscapes.tsv` (rows without event: `cpl_indep`, `cpl_omega16`, `phi`, `share_indep`, `additive_share_near`, `step_ratio_region`; medians this report); PRE `prefit_cell.tsv` (cpl, cpl-hng, m3_split), `prefit_gate.txt`,
`prefit_gate_spans.tsv`, `prefit_counts.tsv`; TAB `l2d_cpl_coordinates.tsv`, `l2d_cpl_m3_after_cell.tsv`, `l2d_cpl_coupling.tsv` (hng), `l2d_cpl_gate_after.txt`, `l2d_cpl_selection.tsv`, `l2d_cpl_frame_counts.tsv`; span 0.601 with the 4 bases of `str`: `log/L2D_C.14.md`; `ROOT/qual_dataset/qual_informative_counts.tsv`;
`log/L2D_C.7b.md`, `log/L2D_C.8a.md`, `log/L2D_C.10.md`; `log/gate_l2d_cpl_fits.txt`, `log/gate_l2d_cpl_u4modes.txt`.*

## 3. The curve

### 3.1 Rows per level (main cell)

15 bases at every level; 162, 175, 177, 179 and 180 data sets; 2,286, 2,689, 3,375, 3,552 and 3,680 one-sided units, from `str` to +0.25.

| Form | Level | Cu, word, sign | Ci, word, sign | Bases Cu / Ci | Row in force | Row strict |
|---|---|---|---|---|---|---|
| `U3` | `str` | 1.115 [1.046, 1.173] `cost`\*, higher | 1.052 [1.031, 1.064] `cost`, higher | 15 / 15 | **`cost`** | `cost` |
| `U3` | −0.5 | 1.037 [1.017, 1.042] `none`, higher | 0.993 [0.981, 1.011] `none`\*, n.d. | 15 / 15 | **`none`** | `none` |
| `U3` | −0.25 | 1.006 [0.984, 1.038] `none`, n.d. | 0.963 [0.935, 0.992] `help`, lower | 15 / 15 | **`help`** | `help` |
| `U3` | 0 | 0.997 [0.915, 1.005] `open`, n.d. | 0.903 [0.859, 0.959] `help`, lower | 15 / 15 | **`help`** | `help` |
| `U3` | +0.25 | 0.946 [0.926, 0.970] `help`, lower | 0.928 [0.866, 0.968] `help`, lower | 15 / 15 | **`help`** | `help` |
| `U4a` | `str` | 1.000 [0.974, 1.032] `none`, n.d. | 1.011 [0.989, 1.014] `none`, n.d. | 15 / 15 | **`none`** | `none` |
| `U4a` ‡ | −0.5 | 1.009 [0.992, 1.020] `none`, n.d. | 0.993 [0.981, 1.011] `none`\*, n.d. | 15 / 15 | **`none`** | `none` |
| `U4a` | −0.25 | 0.993 [0.960, 1.022] `none`, n.d. | 0.968 [0.964, 0.992] `help`, lower | 15 / 15 | **`help`** | `help` |
| `U4a` | 0 | 0.981 [0.923, 0.998] `open`\*, lower | 0.927 [0.867, 0.960] `help`, lower | 15 / 15 | **`help`** | `help` |
| `U4a` ‡ | +0.25 | 0.949 [0.912, 0.979] `help`, lower | 0.957 [0.869, 0.970] `help`, lower | 15 / 15 | **`help`** | `help` |
| `U4b` | `str` | 1.055 [1.018, 1.064] `cost`, higher | 1.025 [1.014, 1.040] `cost`, higher | 15 / 15 | **`cost`** | `cost` |
| `U4b` | −0.5 | 1.023 [1.019, 1.040] `none`, higher | 0.988 [0.977, 0.998] `open`\*, lower | 15 / 15 | **`none`** | `open` |
| `U4b` ‡ | −0.25 | 1.005 [0.974, 1.028] `none`, n.d. | 0.967 [0.940, 0.992] `help`, lower | 15 / 15 | **`help`** | `help` |
| `U4b` | 0 | 0.994 [0.915, 1.003] `open`\*, n.d. | 0.903 [0.869, 0.978] `help`\*, lower | 15 / 15 | **`help`** | `help` |
| `U4b` | +0.25 | 0.945 [0.918, 0.971] `help`, lower | 0.930 [0.874, 0.958] `help`, lower | 15 / 15 | **`help`** | `help` |
| `U2` | `str` | 1.049 [1.033, 1.092] `open`, higher | 1.038 [1.025, 1.046] `cost`\*, higher | 15 / 15 | **`cost`** | `cost` |
| `U2` | −0.5 | 1.018 [1.004, 1.040] `none`\*, higher | 0.997 [0.989, 1.024] `open`\*, n.d. | 15 / 15 | **`none`** | `open` |
| `U2` | −0.25 | 0.994 [0.981, 1.024] `none`, n.d. | 0.984 [0.955, 0.991] `open`, lower | 15 / 15 | **`none`** | `open` |
| `U2` | 0 | 1.005 [0.930, 1.022] `open`, n.d. | 0.962 [0.930, 1.000] `open`\*, n.d. | 15 / 15 | **`open`** | `open` |
| `U2` | +0.25 | 0.984 [0.955, 1.007] `none`\*, n.d. | 0.952 [0.934, 0.977] `help`\*, lower | 15 / 15 | **`help`** | `help` |

‡ the start check of `U4` was missed here.

**The sentences** (plan 6.4; the table's stored sentences carry stage 4's wording and are not used):

- `cost`, `U3` at `str`: "`U3` costs. On these simulations uncoupling at every major has a material price at sides without data and at sides with data. The other ratio: cost." `U4b` at `str`: the same with "the form". `U2` at `str`: a material price at sides with data; the other ratio: open.
- `help`, both sides (`U3`, `U4a` ‡, `U4b` at +0.25): "[The form] helps at sides without data and at sides with data on these simulations. This is a property of how these landscapes were built."
- `help` at sides with data only (`U3`, `U4a`, `U4b` ‡ at −0.25; the three at 0; `U2` at +0.25): "[The form] helps at sides with data on these simulations. The other ratio: none [at 0: open]. This is a property of how these landscapes were built."
- `none`, both sides (`U3` at −0.5, `U4a` at `str` and −0.5 ‡): "No material difference. On accuracy `U0` stays. [The form] is within the tolerance at sides without data and at sides with data: it could be taken for another reason at no measured cost."
- `none`, Ci open (`U4b` and `U2` at −0.5, `U2` at −0.25): "No material difference at sides without data: [the form] is within the tolerance there. Sides with data are within no tolerance band but show no material cost: the ratio is m [lo, hi] (table). On accuracy `U0` stays. [The form] could be taken for another reason at no measured cost at sides without data."
- `open`, `U2` at 0: "Too little to tell. The pilot does not fix the cost of `U2` within the tolerance."

Where `U3` stands beside `U2`: "The two differ only at units away from the hinge. On these landscapes the layer there is a chain, which is nearer to `U3`'s prior; the hinge twin is the one condition built the other way."

**How the rows were reached.** `fail`: 0 planned fits without a final record where `U0` succeeded. Counts: 15 bases and at least 2,286 units, against 10 and 200. No unit was lost to another form.

**Words that hang on the resample draw.** Common and pair set hold the same units here; only the seed differs.

| Cell | Common set | Pair set | With 200,000 resamples |
|---|---|---|---|
| `U3`, Cu, −0.5 | `none`, higher; row `none` | `open`, higher; **row `open`** | common `none`, pair `open` |
| `U4a` ‡, Ci, −0.5 | `none`; strict row `none` | `open`; strict row `open` | **`open`** on both; row in force stays `none` |
| `U4b`, Ci, −0.5 | `open`, lower | `open`, lower | sign word becomes **no difference shown** (common) |
| `U4b`, Cu, −0.5 | `none`, higher | `none`, n.d. | common higher; pair `open`, n.d. |
| `U4a`, Cu, 0 | `open`, lower | `open`, n.d. | the same difference |
| `U4a`, Ci, `str` | `none`; strict row `none` | `open`; strict row `open` | the same difference |
| `U3` over `U2`, Ci, −0.5 | `none` | not given | `open` |
| `U3` over `U2`, Ci, −0.25 | `open`, lower | not given | sign word becomes no difference shown |

*Sources: TAB `l2d_cpl_curve_words.tsv`, `l2d_cpl_rows.tsv` (main@level; common and pair; `n_planned`, `n_one_sided`, `share_failed`, `n_lost_other_form`), `l2d_cpl_words.tsv`; 200,000 resamples: `log/L2D_C.14.md`.*

### 3.2 The words along the curve (reading 1)

| Form | Sides without data (Cu) | Sides with data (Ci) |
|---|---|---|
| `U3` | Uncoupling costs up to level `str`. Uncoupling pays from level +0.25. Between: `none`, `none`, `open` | costs up to `str`; pays from −0.25. Between: `none` |
| `U4a` | The form pays from +0.25 ‡. No level up to which it costs | pays from −0.25; no level up to which it costs |
| `U4b` | The form costs up to `str`; pays from +0.25. Between: `none`, `none`, `open` | costs up to `str`; pays from −0.25 ‡. Between: `open` |
| `U2` | no level from which it pays, none up to which it costs | costs up to `str`; pays from +0.25. Between: `open` three times |
| **Sign of the ratio** | changes between −0.5 and +0.25 for `U3` and `U4b`; no change shown for `U4a` and `U2` | changes between `str` and −0.25 for `U3`; between `str` and −0.5 for `U4b` (with 200,000 resamples: `str` and −0.25); between `str` and +0.25 for `U2`; none shown for `U4a` |

These are words on the set level. "Costs up to `str`" names one level, whose realised coupling (−0.59) differs little from that of −0.5 (−0.54). So the step from `none` to `cost` cannot be read as an effect of the realised coupling. Along the realised coupling only the trend below is read.

*Source: TAB `l2d_cpl_curve_sentences.tsv`, `l2d_cpl_curve_words.tsv`.*

### 3.3 The trend within a base (reading 2)

Slope of the log ratio on the level, per base; median [interval]. "Falls" = the form does better as the coupling gets weaker.

| Form | Ratio | On the set level (15 bases) | On the realised coupling (13 bases) | Default arm, set level | With the event, set level |
|---|---|---|---|---|---|
| `U3` | Cu | −0.154 [−0.222, −0.091] falls | −0.145 [−0.216, −0.115] falls | −0.086 [−0.162, −0.056] falls | −0.001 [−0.050, 0.013] no trend |
|  | Ci | −0.144 [−0.169, −0.120] falls | −0.101 [−0.183, −0.026] falls | −0.073 [−0.114, −0.039] falls | −0.060 [−0.077, −0.009] falls |
| `U4a` | Cu | −0.078 [−0.098, −0.040] falls | −0.094 [−0.135, −0.016] falls | −0.045 [−0.061, −0.024] falls | −0.005 [−0.037, 0.007] no trend |
|  | Ci | −0.103 [−0.157, −0.052] falls | −0.067 [−0.164, −0.022] falls | −0.057 [−0.100, −0.020] falls | −0.039 [−0.078, −0.014] falls |
| `U4b` | Cu | −0.130 [−0.161, −0.041] falls | −0.161 [−0.196, −0.073] falls | −0.058 [−0.062, −0.028] falls | −0.002 [−0.013, 0.010] no trend |
|  | Ci | −0.127 [−0.165, −0.066] falls | −0.092 [−0.183, −0.029] falls | −0.057 [−0.101, −0.023] falls | −0.049 [−0.074, −0.005] falls |
| `U2` | Cu | −0.083 [−0.121, −0.015] falls | −0.096 [−0.117, −0.045] falls | −0.043 [−0.082, −0.008] falls | 0.007 [−0.029, 0.017] no trend |
|  | Ci | −0.086 [−0.099, −0.065] falls | −0.064 [−0.090, −0.016] falls | −0.053 [−0.066, −0.037] falls | −0.031 [−0.071, 0.003] no trend |
| `U3` over `U2` | Cu | −0.078 [−0.098, −0.035] falls | −0.054 [−0.094, −0.016] falls | −0.034 [−0.053, −0.014] falls | −0.002 [−0.035, 0.005] no trend |
|  | Ci | −0.071 [−0.113, −0.021] falls | −0.025 [−0.064, −0.000] falls | −0.029 [−0.046, −0.002] falls | −0.027 [−0.057, 0.004] no trend |
| `U4a` over `U3` | Cu | 0.064 [0.039, 0.168] rises | 0.050 [0.034, 0.083] rises | 0.055 [0.018, 0.103] rises | 0.008 [−0.005, 0.013] no trend |
|  | Ci | 0.040 [0.021, 0.067] rises | 0.012 [0.004, 0.035] rises | 0.019 [0.009, 0.037] rises | 0.015 [0.003, 0.027] rises |
| `U4b` over `U4a` | Cu | −0.044 [−0.085, −0.001] falls | −0.044 [−0.064, −0.020] falls | −0.006 [−0.060, −0.003] falls | −0.000 [−0.015, 0.006] no trend |
|  | Ci | −0.024 [−0.037, −0.011] falls | −0.014 [−0.026, −0.003] falls | −0.002 [−0.008, −0.001] falls | −0.003 [−0.010, 0.000] no trend |

- **Every form falls: on the set level in both arms, and on the realised coupling.** On the set level `U3` falls fastest.
- Where `U3` stands beside `U2` (the rows `U3` over `U2`): "The two differ only at units away from the hinge. On these landscapes the layer there is a chain, which is nearer to `U3`'s prior; the hinge twin is the one condition built the other way."
- **With the event** nothing falls at sides without data. At sides with data `U3`, `U4a` and `U4b` fall by less than half as much.

![Figure 2](fig_L2d_coupling/fig2_realised.png)

*Figure 2. The same errors against the coupling the populations realised, per base. Nothing is said outside about −0.6 to +0.05, although single bases lie there. Source: TAB `l2d_cpl_base.tsv.gz`, `l2d_cpl_m3_after_base.tsv`.*

*Source of the table: TAB `l2d_cpl_curve_trends.tsv` (x = axis, realised; oracle and default; cpl, cpl-chr).*

### 3.4 Does the default adapt by itself? (reading 3)

| Coupling (split slope) | −0.5 | −0.25 | 0 | +0.25 |
|---|---|---|---|---|
| **true, at the majors** (M3) | −0.54 [−0.62, −0.34] | −0.31 [−0.40, −0.14] | −0.15 [−0.45, −0.07] | 0.05 [−0.13, 0.22] |
| fitted, `U0`, oracle arm | −0.86 [−0.88, −0.75] | −0.88 [−0.89, −0.86] | −0.90 [−0.91, −0.75] | −0.80 [−0.87, −0.52] |
| fitted, `U3`, oracle arm | 0.07 [−0.09, 0.11] | 0.01 [−0.02, 0.19] | 0.04 [−0.02, 0.14] | 0.11 [0.06, 0.17] |
| fitted, `U4a`, oracle arm | −0.62 [−0.83, −0.20] | −0.71 [−0.89, −0.04] | −0.45 [−0.71, −0.14] | −0.28 [−0.73, −0.05] |
| fitted, `U4b`, oracle arm | −0.06 [−0.20, 0.08] | −0.02 [−0.10, 0.21] | −0.04 [−0.09, 0.10] | 0.10 [0.03, 0.16] |
| fitted, `U2`, oracle arm | −0.16 [−0.42, 0.07] | −0.03 [−0.26, 0.03] | −0.20 [−0.24, −0.03] | 0.02 [−0.08, 0.12] |
| fitted, `U0`, default arm | −0.81 [−0.85, −0.58] | −0.76 [−0.86, −0.63] | −0.70 [−0.75, −0.53] | −0.64 [−0.77, −0.44] |
| with the event: true | −0.65 [−0.71, −0.29] | −0.08 [−0.21, 0.01] | −0.10 [−0.18, 0.03] | −0.02 [−0.29, 0.14] |
| with the event: fitted, `U0` | −0.90 [−0.92, −0.87] | −0.84 [−0.96, −0.63] | −0.89 [−0.93, −0.56] | −0.79 [−0.90, −0.56] |

- **Oracle arm: no trend shown.** The slope of `U0`'s fitted coupling on the level is 0.137 [−0.019, 0.308] (13 bases). At +0.25 the truth is about 0 and `U0` still fits −0.80.
- **Default arm: "`U0`'s fitted coupling follows the truth"** (slope 0.237 [0.108, 0.487]). It follows from far away: at +0.25 it is −0.64.
- `U3` and `U4b` fit a coupling near 0 at every level. `U4a` keeps a coupling that weakens (‡ at −0.5 and +0.25).
- At `str` no fitted value is given (4 bases).
- One stage-1 check asks whether `U0`'s fitted coupling lies in the band that its own scales allow. It failed in 7 of 841 data sets (1 of 214 without event, 4 of 142 with event, 2 of 158 at the wavelength 0.2; the other groups 0), as it did in stage 1 (15 of 1,605 pairs). The check was not changed. It concerns the reading of `U0`'s fitted coupling only.

![Figure 3](fig_L2d_coupling/fig3_U0_coupling.png)

*Figure 3. The default's fitted coupling beside the true one. The title's statement ("stays strong at every level") is that of the oracle arm; in the default arm the fitted coupling rises from −0.81 to −0.64 (section 3.4). Source: TAB `l2d_cpl_coupling.tsv`; PRE `prefit_cell.tsv` (truth at `str`).*

*Sources: TAB `l2d_cpl_coupling.tsv` (split none, lit1-3, `m2_split`, `m3_split`; intervals of the truth from the rows of `U0`), `l2d_cpl_curve_u0.tsv`; the check: `log/L2D_C.13.md` (1 of 214, 4 of 142, 2 of 158) and the main session's log of 2026-12-21, 00:55 (7 of 841 with the other groups 0, and stage 1's 15 of 1,605 pairs; facts of the main session, not read by the number check).*

## 4. Does `U4` read the coupling? (readings 4 and 5, made again without the dropped levels)

The stored tables of these readings, and their sentences, hold all levels and are **not used**. `R/kn_l2d_cpl_report_u4.R` makes them again. With all levels at or below 0 it gives the stored numbers: 12 of 12 readings, every base count, word and seed, largest difference 2e-15; and R
in 32 of 32 cells (its medians and base counts; the intervals are the stored ones). Then the dropped levels go: `U4a` is read over `str`, −0.25, 0; `U4b` over `str`, −0.5, 0. A base needs all three.

**The start check at every level** (source: TAB `l2d_cpl_modes_counts.tsv`). Each cell: data sets with a better fit from another start / data sets read (starts refused). 18 data sets were planned per level and setting. A miss is 6 or more of the 18 planned.

| Level | `U4a` | `U4b` |
|---|---|---|
| `str` | 2 / 18 (2) | 5 / 18 (0) |
| −0.5 | **6 / 17 (2) ‡ miss** | 3 / 17 (0) |
| −0.25 | 5 / 17 (2) | **7 / 17 (3) ‡ miss** |
| 0 | 5 / 17 (0) | 3 / 17 (3) |
| +0.25 | **6 / 18 (1) ‡ miss** | 2 / 18 (1) |

180 data sets planned, 174 read; 14 refused starts (706 of 720 starts made). The highest count at a level that passed is 5. In all 10 cells the rules on too few readings and on the saddle did not stop the check.

**Reading 4. Slope on the level, median over bases (this report).**

| Setting | Reading | Main cell | Default arm | With the event |
|---|---|---|---|---|
| `U4a` | displacement | too little to tell (2 bases) | −0.553 [−0.814, −0.432], 12: **follows** | too little to tell (2) |
| `U4a` | branch | −0.729 [−1.117, −0.558], 15: **the branch follows** | −0.902 [−1.063, −0.300], 11: the branch follows | −0.655 [−0.709, −0.478], 11: the branch follows |
| `U4b` | displacement | −0.815 [−1.030, −0.592], 15: **follows** | −0.671 [−0.895, −0.487], 15: follows | −0.614 [−0.768, −0.126], 11: follows |
| `U4b` | branch | 0 [−0.872, 0], 5: no trend shown | too little to tell (0) | 0 [−0.101, 0], 6: no trend shown |

"Follows": π̂ lies higher against what the prior alone gives where the coupling is stronger. "The branch follows": more fits take the "continuation" side there; the data then hold the direction of the answer, not its size. The start check ran in the oracle arm without the event only. The same levels are dropped in the other two columns. Confirmed by the main session: the split readings of `U4` are dropped at the three places in the default arm and in the condition with the event too, although the start check ran in the oracle arm without the event only.

**What lies behind it, at the levels that are read (main cell).**

| | `str` | −0.5 | −0.25 | 0 |
|---|---|---|---|---|
| `U4a`: fits on the upper / lower branch (share upper) | 90 / 15 (0.86) | dropped | 44 / 82 (0.35) | 30 / 94 (0.24) |
| `U4b`: displacement, median over bases | 0.657 [0.367, 0.884] | 0.238 [0.008, 0.329] | dropped | 0.000 [−0.001, 0.002] |
| π̂, median over bases: `U4a`; `U4b` | 0.87; 0.62 | dropped; 0.04 | 0.32; dropped | 0.13; 0.01 |
| what the landscape's additive part holds (median) | 0.93 | 0.48 | 0.16 | −0.17 |
| **R** (fits between the two branches left out) | **0.546 [0.446, 0.629]**, 15 bases | dropped | dropped | **0.889 [0.825, 0.978]**, 13 bases |
| R with those fits kept | 0.531 [0.376, 0.622] | dropped | dropped | 0.889 [0.813, 1.034] |

Data sets left out of R (oracle arm; source: TAB `l2d_cpl_share.tsv`): at `str` 18 at the band edge and 6 between the two branches, none at a bound, 138 used; at 0 23 at the band edge and 3 between the two branches, none at a bound, 153 used. With the between-branch fits kept: 144 and 156 used.

**Reading 5 and the summary sentence.** The sentence needs a word "follows" or "the branch follows", and R's interval wholly below 1. Both hold on what remains, for each setting:

- "**`U4a` reads the data**" (the branch follows over three levels; R 0.546 and 0.889 at two levels). (this report)
- "**`U4b` reads the data**" (the displacement follows over three levels; the same R). (this report)

**How far that carries.** R rests on **two** levels, `str` and 0, and the words on three. At 0 it holds only with the between-branch fits left out, which is the frozen main reading; with them R's interval includes 1. At `str` and −0.5 the landscapes are close to `U4`'s own kind, so "follows" is partly built in. On pure wave fields R is 0.99 [0.96, 1.00] at the wavelength 0.2: there the priors decide (section 6).

![Figure 4](fig_L2d_coupling/fig4_U4_kept.png)

*Figure 4. `U4` on the levels that are kept. Source: TAB `l2d_cpl_share.tsv`, `l2d_cpl_curve_u4_levels.tsv`.*

*Sources: `R/kn_l2d_cpl_report_u4.R` on TAB `l2d_cpl_fits.tsv` and PRE `prefit_axis.tsv` (keys with the suffix `|kept`; listed in `log/L2D_C.16a.md`); TAB `l2d_cpl_share.tsv` (R: rows `str` and `p0p00`, oracle, saddle out and in; `n_fits`, `share_upper_among_branch`), `l2d_cpl_curve_u4_levels.tsv` (oracle, cpl); additive part: PRE `prefit_axis.tsv` (`pi_add`; medians this report).*

## 5. Beside the curve

### 5.1 The default arm (the fit is given 5e-5; the populations ran at 4.9e-4)

*The rate 4.9e-4 is the rate lit2 of every population (the note, section 12).*

| Form | Level | Cu, word, sign | Ci, word, sign | Bases Cu / Ci | Row in force | Row strict |
|---|---|---|---|---|---|---|
| `U3` | `str` | 1.079 [1.054, 1.140] `cost`\*, higher | 1.046 [1.031, 1.078] `cost`, higher | 15 / 15 | **`cost`** | `cost` |
| `U3` | −0.5 | 1.026 [1.012, 1.035] `none`, higher | 1.005 [0.994, 1.022] `open`\*, n.d. | 15 / 15 | **`none`** | `open` |
| `U3` | −0.25 | 1.026 [1.003, 1.050] `none`\*, higher | 1.008 [0.990, 1.011] `none`, n.d. | 15 / 15 | **`none`** | `none` |
| `U3` | 0 | 0.988 [0.980, 1.012] `none`, n.d. | 0.972 [0.961, 0.989] `help`, lower | 15 / 15 | **`help`** | `help` |
| `U3` | +0.25 | 0.979 [0.968, 1.005] `none`, n.d. | 0.976 [0.949, 0.992] `help`, lower | 15 / 15 | **`help`** | `help` |
| `U4a` | `str` | 1.007 [0.996, 1.022] `none`\*, n.d. | 1.016 [1.002, 1.037] `open`\*, higher | 15 / 15 | **`none`** | `open` |
| `U4a` ‡ | −0.5 | 1.004 [1.000, 1.019] `none`\*, n.d. | 0.999 [0.987, 1.015] `none`, n.d. | 15 / 15 | **`none`** | `none` |
| `U4a` | −0.25 | 1.004 [0.996, 1.040] `none`\*, n.d. | 1.001 [0.986, 1.014] `none`, n.d. | 15 / 15 | **`none`** | `none` |
| `U4a` | 0 | 0.986 [0.976, 1.005] `none`, n.d. | 0.972 [0.965, 0.988] `help`, lower | 15 / 15 | **`help`** | `help` |
| `U4a` ‡ | +0.25 | 0.971 [0.958, 0.995] `none`\*, lower | 0.956 [0.941, 0.997] `help`\*, lower | 15 / 15 | **`help`** | `help` |
| `U4b` | `str` | 1.034 [1.004, 1.080] `open`\*, higher | 1.019 [1.004, 1.039] `open`\*, higher | 15 / 15 | **`open`** | `open` |
| `U4b` | −0.5 | 1.018 [1.004, 1.033] `none`\*, higher | 0.999 [0.989, 1.017] `none`\*, n.d. | 15 / 15 | **`none`** | `none` |
| `U4b` ‡ | −0.25 | 1.018 [1.004, 1.044] `none`\*, higher | 1.002 [0.991, 1.015] `none`, n.d. | 15 / 15 | **`none`** | `none` |
| `U4b` | 0 | 0.989 [0.983, 1.014] `none`, n.d. | 0.972 [0.965, 0.985] `help`, lower | 15 / 15 | **`help`** | `help` |
| `U4b` | +0.25 | 0.978 [0.966, 1.009] `none`, n.d. | 0.956 [0.941, 0.994] `help`, lower | 15 / 15 | **`help`** | `help` |
| `U2` | `str` | 1.054 [1.035, 1.096] `cost`, higher | 1.031 [1.016, 1.036] `cost`\*, higher | 15 / 15 | **`cost`** | `cost` |
| `U2` | −0.5 | 1.012 [1.006, 1.029] `none`, higher | 1.006 [0.995, 1.019] `none`\*, n.d. | 15 / 15 | **`none`** | `none` |
| `U2` | −0.25 | 1.023 [1.013, 1.029] `none`, higher | 1.003 [0.994, 1.012] `none`, n.d. | 15 / 15 | **`none`** | `none` |
| `U2` | 0 | 1.006 [0.993, 1.023] `none`, n.d. | 0.996 [0.968, 1.004] `open`\*, n.d. | 15 / 15 | **`none`** | `open` |
| `U2` | +0.25 | 1.011 [1.002, 1.018] `none`\*, higher | 0.987 [0.978, 1.004] `open`\*, n.d. | 15 / 15 | **`none`** | `open` |

It says less than the main reading at both ends. `cost` at `str` stays for `U3` and `U2` and is `open` for `U4b`. No Cu is `help`. Ci is `help` at 0 and +0.25 for the three new forms, no longer at −0.25.

### 5.2 The condition with one chromosome event (×2)

| Form | Level | Cu, word, sign | Ci, word, sign | Bases Cu / Ci | Row in force | Row strict |
|---|---|---|---|---|---|---|
| `U3` | `str` | 1.008 [0.999, 1.079] `open`\*, n.d. | 1.034 [1.015, 1.058] `cost`, higher | 11 / 12 | **`cost`** | `cost` |
| `U3` | −0.5 | 1.007 [0.998, 1.018] `none`\*, n.d. | 0.997 [0.981, 1.007] `none`\*, n.d. | 14 / 14 | **`none`** | `none` |
| `U3` | −0.25 | 1.011 [1.002, 1.022] `none`\*, higher | 0.993 [0.969, 1.011] `open`, n.d. | 15 / 15 | **`none`** | `open` |
| `U3` | 0 | 1.001 [0.987, 1.021] `none`, n.d. | 0.982 [0.966, 1.008] `open`, n.d. | 15 / 15 | **`none`** | `open` |
| `U3` | +0.25 | 1.003 [0.992, 1.032] `none`, n.d. | 0.971 [0.958, 1.002] `open`\*, n.d. | 15 / 15 | **`none`** | `open` |
| `U4a` | `str` | 1.002 [0.994, 1.045] `none`, n.d. | 1.008 [1.000, 1.033] `open`\*, higher | 11 / 12 | **`none`** | `open` |
| `U4a` ‡ | −0.5 | 0.999 [0.992, 1.006] `none`, n.d. | 0.992 [0.982, 1.003] `none`\*, n.d. | 14 / 14 | **`none`** | `none` |
| `U4a` | −0.25 | 0.997 [0.986, 1.002] `none`\*, n.d. | 0.994 [0.977, 1.009] `open`\*, n.d. | 15 / 15 | **`none`** | `open` |
| `U4a` | 0 | 0.998 [0.982, 1.003] `none`\*, n.d. | 0.980 [0.967, 1.005] `open`, n.d. | 15 / 15 | **`none`** | `open` |
| `U4a` ‡ | +0.25 | 1.001 [0.986, 1.004] `none`\*, n.d. | 0.972 [0.946, 1.002] `open`\*, n.d. | 15 / 15 | **`none`** | `open` |
| `U4b` | `str` | 1.005 [0.994, 1.067] `open`, n.d. | 1.017 [1.009, 1.029] `open`, higher | 11 / 12 | **`open`** | `open` |
| `U4b` | −0.5 | 1.005 [0.999, 1.019] `none`\*, n.d. | 0.994 [0.976, 1.007] `open`\*, n.d. | 14 / 14 | **`none`** | `open` |
| `U4b` ‡ | −0.25 | 1.009 [0.995, 1.036] `none`, n.d. | 0.992 [0.977, 1.011] `open`\*, n.d. | 15 / 15 | **`none`** | `open` |
| `U4b` | 0 | 1.000 [0.982, 1.013] `none`, n.d. | 0.980 [0.955, 1.007] `open`, n.d. | 15 / 15 | **`none`** | `open` |
| `U4b` | +0.25 | 1.003 [0.980, 1.033] `none`, n.d. | 0.970 [0.946, 1.001] `open`\*, n.d. | 15 / 15 | **`none`** | `open` |
| `U2` | `str` | 1.004 [0.995, 1.051] `open`\*, n.d. | 1.024 [1.011, 1.054] `cost`, higher | 11 / 12 | **`cost`** | `cost` |
| `U2` | −0.5 | 1.005 [0.997, 1.021] `none`\*, n.d. | 1.008 [0.997, 1.017] `none`\*, n.d. | 14 / 14 | **`none`** | `none` |
| `U2` | −0.25 | 1.015 [1.001, 1.020] `none`\*, higher | 1.005 [0.997, 1.013] `none`\*, n.d. | 15 / 15 | **`none`** | `none` |
| `U2` | 0 | 1.003 [0.999, 1.011] `none`\*, n.d. | 1.001 [0.974, 1.010] `open`, n.d. | 15 / 15 | **`none`** | `open` |
| `U2` | +0.25 | 1.007 [0.998, 1.023] `none`\*, n.d. | 1.002 [0.978, 1.010] `open`\*, n.d. | 15 / 15 | **`none`** | `open` |

- **It says otherwise.** No row is `help`; the only rows with a word of difference are `cost` for `U3` and `U2` at `str`.
- **One fact that goes with it:** with the event the populations at −0.25, 0 and +0.25 realised nearly the same coupling (−0.08, −0.10, −0.02); at −0.5 it was −0.65 (7 to 13 bases); there is no value at `str` (3 bases). The event itself also changes the landscape's coupling, because φ is solved without it.
- **These rows are not your point** (a karyotype without data next to an event, put wrongly low). That cannot be read from these fits, and this is no defect. Nearly every major already carries the event: 47,276 of 47,292 units; the founder is a major in 0 of 820 data sets. So only 35
  one-sided units have the event at the side with data. 996 have it at the side without data, where the event would be lost. The table for your point therefore holds no base, and stage 1's event measure M6 has no unit. The full rows show how the forms do in populations that have already taken the event. They are read as rows, nothing more.
- M7 (later karyotypes) has no table, because no target record existed at the scoring.

*Counts 47,276 of 47,292, 0 of 820, 996 and 35: counted by the main session on 2026-12-21 from stage 1's unit and data-set tables of the group `cpl-chr`, oracle arm, through the split guard (the tables are on RED); not re-computed on the Mac. The number check found again 47,292 and 35 (below) and 0 of 820 (`share_datasets_ref_founder`, 0 at every event level). 47,292 and 35: TAB `l2d_cpl_counts.tsv` (units), `l2d_cpl_evt.tsv` (`n_units_all`; sums this report). Tables 5.1 and 5.2: TAB `l2d_cpl_curve_words_default_arm.tsv`, `l2d_cpl_curve_words_event.tsv`, `l2d_cpl_rows.tsv` (common), `l2d_cpl_coupling.tsv`.*

### 5.3 The forms against each other (main cell)

| First over second | Ratio | `str` | −0.5 | −0.25 | 0 | +0.25 |
|---|---|---|---|---|---|---|
| `U3` over `U2` | Cu | 1.032 [1.014, 1.063] `open`, higher | 1.015 [1.008, 1.027] `none`, higher | 1.002 [0.992, 1.024] `none`, n.d. | 0.988 [0.974, 0.996] `none`\*, lower | 0.981 [0.947, 0.984] `open`\*, lower |
|  | Ci | 1.015 [0.999, 1.058] `open`\*, n.d. | 0.996 [0.981, 1.002] `none`\*, n.d. | 0.992 [0.960, 0.997] `open`\*, lower | 0.960 [0.918, 0.985] `help`, lower | 0.977 [0.918, 0.984] `help`\*, lower |
| `U4a` over `U3` | Cu | 0.938 [0.877, 0.966] `help`, lower | 0.976 [0.937, 0.987] `open`, lower | 0.993 [0.984, 0.999] `none`\*, lower | 0.996 [0.988, 1.013] `none`, n.d. | 1.001 [0.992, 1.014] `none`, n.d. |
|  | Ci | 0.963 [0.944, 0.981] `help`\*, lower | 0.998 [0.990, 1.022] `open`\*, n.d. | 1.003 [0.999, 1.010] `none`\*, n.d. | 1.004 [0.998, 1.013] `none`\*, n.d. | 1.006 [1.000, 1.020] `open`\*, n.d. |
| `U4b` over `U4a` | Cu | 1.029 [1.014, 1.086] `open`, higher | 1.017 [1.002, 1.062] `open`\*, higher | 1.011 [0.998, 1.014] `none`\*, n.d. | 1.002 [0.991, 1.008] `none`, n.d. | 0.999 [0.981, 1.004] `none`\*, n.d. |
|  | Ci | 1.009 [1.008, 1.025] `open`, higher | 1.004 [0.994, 1.010] `none`, n.d. | 1.001 [0.996, 1.006] `none`\*, n.d. | 0.998 [0.996, 1.002] `none`\*, n.d. | 0.996 [0.983, 1.000] `none`\*, n.d. |

- **`U3` beside `U2`.** "The two differ only at units away from the hinge. On these landscapes the layer there is a chain, which is nearer to `U3`'s prior; the hinge twin is the one condition built the other way." `U3` is further from the truth than `U2` at the strong end and nearer at 0 and +0.25.
- **`U4a` over `U3`**: 6% better at `str` at sides without data, no difference from 0 upwards.
- **`U4b` over `U4a`**: worse at `str` and −0.5 at sides without data (sign word), alike above.

*Source: TAB `l2d_cpl_curve_words.tsv` (`U3:U2`, `U4a:U3`, `U4b:U4a`). ‡ applies to every pair with `U4a` at −0.5 and +0.25 or `U4b` at −0.25.*

### 5.4 Where the difference sits: at the hinge and off it

| Units | Cu of | `str` | −0.5 | −0.25 | 0 | +0.25 |
|---|---|---|---|---|---|---|
| at the hinge | units / bases | 1835 / 14 | 2096 / 14 | 2730 / 15 | 2741 / 15 | 3027 / 15 |
|  | `U3` | 1.079 [1.049, 1.145] `cost`\* | 1.035 [1.016, 1.049] `none`\* | 1.007 [0.976, 1.026] `none` | 1.005 [0.929, 1.020] `open` | 0.987 [0.950, 1.009] `open`\* |
|  | `U4a` | 0.996 [0.975, 1.016] `none` | 1.005 [0.998, 1.016] `none`\* | 0.997 [0.975, 1.011] `none` | 0.986 [0.932, 1.014] `open` | 0.980 [0.964, 1.007] `none` |
|  | `U4b` | 1.032 [1.025, 1.077] `open` | 1.034 [1.017, 1.040] `none` | 1.006 [0.978, 1.031] `none` | 1.005 [0.940, 1.021] `open` | 0.981 [0.953, 0.993] `none`\* |
|  | `U2` | 1.067 [1.038, 1.130] `cost` | 1.033 [1.010, 1.048] `none`\* | 1.003 [0.961, 1.026] `none` | 1.006 [0.916, 1.037] `open` | 0.973 [0.963, 0.998] `none`\* |
|  | `U3` over `U2` | 1.004 [1.000, 1.013] `none`\* | 1.002 [0.998, 1.006] `none`\* | 1.003 [0.999, 1.011] `none`\* | 0.999 [0.990, 1.003] `none`\* | 0.996 [0.987, 1.011] `none` |
| off the hinge | units / bases | 352 / 9 | 548 / 12 | 600 / 12 | 811 / 15 | 636 / 14 |
|  | `U3` | 1.113 [1.056, 1.450] `cost` | 1.047 [1.009, 1.155] `open` | 1.016 [0.963, 1.062] `open` | 0.945 [0.835, 0.957] `help` | 0.826 [0.804, 0.859] `help` |
|  | `U4a` | 1.026 [0.988, 1.077] `open` | 1.015 [0.963, 1.059] `open` | 0.996 [0.958, 1.051] `open`\* | 0.954 [0.900, 0.957] `open` | 0.832 [0.804, 0.916] `help` |
|  | `U4b` | 1.088 [1.005, 1.251] `cost` | 1.032 [0.969, 1.108] `open` | 1.018 [0.968, 1.060] `open` | 0.944 [0.848, 0.957] `help` | 0.825 [0.802, 0.889] `help` |
|  | `U2` | 1.016 [0.993, 1.067] `open` | 1.011 [0.982, 1.020] `none` | 0.982 [0.957, 1.020] `none` | 0.989 [0.921, 1.013] `open` | 0.972 [0.962, 1.018] `none` |
|  | `U3` over `U2` | 1.112 [1.037, 1.372] `cost` | 1.096 [1.027, 1.166] `cost` | 1.030 [0.983, 1.056] `open` | 0.943 [0.889, 0.991] `help` | 0.857 [0.817, 0.880] `help` |

- **At the hinge** `U3` and `U2` are the same within 1%. Both cost at `str`; neither has a `help` anywhere.
- **Off the hinge** `U3` over `U2` runs from 1.11 (`cost`) at `str` to 0.86 (`help`) at +0.25. Every `help` of `U3`, `U4a` and `U4b` in this table is here (the table is for sides without data).
- **`U4a`** is within the tolerance at the hinge at every level but 0 (`open`).
- Where `U3` stands beside `U2` (the rows `U3` over `U2`): "The two differ only at units away from the hinge. On these landscapes the layer there is a chain, which is nearer to `U3`'s prior; the hinge twin is the one condition built the other way."

*Source: TAB `l2d_cpl_words.tsv`, `l2d_cpl_cell.tsv` (split hinge, common, oracle; `n_units`, `n_base` of Cu: units in bases with a value).*

### 5.5 Is borrowing right at all? (M4)

|  | `str` | −0.5 | −0.25 | 0 | +0.25 |
|---|---|---|---|---|---|
| M4, `U0` | 0.905 [0.802, 1.161] | 0.907 [0.845, 0.968] | 0.946 [0.928, 1.000] | 0.967 [0.935, 1.010] | 0.995 [0.972, 1.024] |
| M4, `U3` | 1.002 [0.975, 1.008] | 0.981 [0.968, 0.995] | 0.982 [0.975, 0.986] | 0.981 [0.974, 0.993] | 0.998 [0.989, 1.011] |
| M4, `U4a` | 0.917 [0.814, 1.057] | 0.951 [0.874, 0.976] | 0.971 [0.943, 0.987] | 0.963 [0.950, 0.994] | 0.991 [0.975, 1.008] |
| M4, `U4b` | 0.999 [0.971, 1.015] | 0.980 [0.963, 0.993] | 0.979 [0.972, 0.994] | 0.981 [0.975, 0.989] | 0.996 [0.989, 1.013] |
| M4, `U2` | 0.967 [0.895, 0.995] | 0.971 [0.950, 0.991] | 0.983 [0.967, 0.993] | 0.981 [0.971, 0.998] | 1.024 [1.011, 1.037] |
| Cu on M4's units, `U3` | 1.089 [0.852, 1.212] `open` | 1.082 [1.057, 1.097] `cost` | 1.038 [0.999, 1.066] `open`\* | 1.030 [0.960, 1.053] `open`\* | 0.994 [0.965, 1.018] `none` |
| Cu on M4's units, `U4a` | 0.998 [0.871, 1.032] `open` | 1.017 [0.985, 1.041] `none` | 1.007 [0.985, 1.027] `none` | 1.003 [0.992, 1.024] `none` | 0.992 [0.967, 1.008] `none` |
| Cu on M4's units, `U4b` | 1.076 [0.857, 1.213] `open` | 1.081 [1.023, 1.090] `cost` | 1.032 [0.993, 1.065] `open` | 1.022 [0.966, 1.048] `none`\* | 0.975 [0.957, 1.004] `none`\* |
| Cu on M4's units, `U2` | 1.047 [0.833, 1.119] `open` | 1.044 [1.022, 1.085] `open` | 1.022 [0.998, 1.046] `none`\* | 1.024 [0.974, 1.055] `open`\* | 1.007 [0.976, 1.030] `none` |
| one-sided units / bases of this row | 396 / 6 | 670 / 12 | 922 / 14 | 1123 / 14 | 1360 / 15 |

- **Borrowing pays most where the coupling is strong.** `U0`'s error at the side without data is 9% below "level only" at −0.5, and equal to it at +0.25. At `str` the interval is wide (6 bases).
- **`U3`, `U4b` and `U2` borrow little** at every level: within about 3% of "level only".
- **On M4's units no form is better than `U0`,** and `U3` costs at −0.5. So the `help` of Cu at +0.25 comes from units outside this set. (M4's units are 17% to 37% of the one-sided units, from `str` to +0.25.)
- **Steps put wrongly low** (too low by the data set's large-step threshold or more) are rare on these units: the median share over bases is 0 at every level and form.

*Source: TAB `l2d_cpl_cell.tsv` (`ratio_raw`, `low_A0_raw`; `n_units`, `n_base`), `l2d_cpl_words.tsv` (`common_lev`; the set of units on which M4 is defined, as in the stage-6 report 4.6); percentages this report.*

### 5.6 The hinge twin (beside the level −0.25 only)

The layer's two straight lines meet at the founder's copy number. That is `U2`'s own shape where the founder is the dominant karyotype, which holds in 20% of these data sets. 168 data sets, 15 bases, realised coupling −0.40.

| Form | Cu, word, sign | Ci, word, sign | Row in force | Row strict |
|---|---|---|---|---|
| `U2` | 1.039 [0.995, 1.044] `none`\*, n.d. | 0.992 [0.979, 1.016] `open`\*, n.d. | `none` | `open` |
| `U3` | 1.047 [1.015, 1.069] `open`, higher | 1.002 [0.964, 1.017] `open`\*, n.d. | `open` | `open` |
| `U4a` | 0.996 [0.993, 1.007] `none`, n.d. | 0.990 [0.973, 1.004] `open`\*, n.d. | `none` | `open` |
| `U4b` | 1.032 [1.010, 1.046] `none`\*, higher | 0.987 [0.969, 1.012] `open`, n.d. | `none` | `open` |
| `U3` over `U2` | 1.021 [1.008, 1.026] `none`, higher | 1.002 [0.994, 1.009] `none`, n.d. | – | – |
| `U4a` over `U3` | 0.957 [0.940, 0.987] `open`, lower | 1.000 [0.982, 1.033] `open`\*, n.d. | – | – |
| `U4b` over `U4a` | 1.024 [1.010, 1.054] `open`\*, higher | 0.997 [0.986, 1.005] `none`\*, n.d. | – | – |

- **Here `U3` is worse than `U2`** at sides without data (2.1%, `none`, sign `higher`), as the construction leads one to expect. At −0.25 of the curve no difference is shown.
- `U4a` is closest to `U0`. On the pair set `U4b`'s Cu, and so its row, is `open`.

*Source: TAB `l2d_cpl_words.tsv`, `l2d_cpl_rows.tsv` (hinge_twin); PRE `prefit_counts.tsv` (`share_datasets_ref_founder`).*

### 5.7 The study's landscape scores (package D)

Median over bases of the form against `U0`; bold where the sign word shows a difference, without tolerance. "Higher" and "lower" state the direction; compare with "better is".

| Score (better is) | Form | `str` | −0.5 | −0.25 | 0 | +0.25 |
|---|---|---|---|---|---|---|
| error ratio on the majors and other karyotypes with data, R_0 (lower) | `U3` | 1.004 **higher** | 1.002 | 0.999 | 0.990 **lower** | 0.991 **lower** |
|  | `U4a` | 1.003 **higher** | 1.001 | 0.998 | 0.995 **lower** | 0.991 **lower** |
|  | `U4b` | 1.004 **higher** | 0.999 | 0.999 | 0.990 **lower** | 0.987 **lower** |
|  | `U2` | 1.005 **higher** | 1.001 **higher** | 1.002 | 0.999 | 0.995 **lower** |
| error ratio one step out, R_1 (lower) | `U3` | 1.028 **higher** | 1.005 | 1.007 | 0.985 | 0.974 **lower** |
|  | `U4a` | 1.010 **higher** | 1.003 **higher** | 1.003 | 0.988 | 0.972 **lower** |
|  | `U4b` | 1.014 **higher** | 0.997 | 1.003 | 0.989 | 0.972 **lower** |
|  | `U2` | 1.014 **higher** | 1.008 **higher** | 1.006 | 0.994 | 0.985 **lower** |
| error ratio two steps out, R_2 (lower) | `U3` | 1.027 **higher** | 1.007 | 1.009 | 0.986 | 0.979 **lower** |
|  | `U4a` | 1.008 | 1.007 **higher** | 1.007 | 0.992 **lower** | 0.974 **lower** |
|  | `U4b` | 1.013 **higher** | 0.998 | 1.005 | 0.991 | 0.973 **lower** |
|  | `U2` | 1.018 **higher** | 1.010 **higher** | 1.008 | 0.990 | 0.982 |
| rank correlation one step out (higher) | `U3` | −0.049 **lower** | −0.023 | +0.009 | +0.043 **higher** | +0.067 **higher** |
|  | `U4a` | −0.008 **lower** | −0.003 | +0.014 **higher** | +0.035 **higher** | +0.058 **higher** |
|  | `U4b` | −0.018 **lower** | −0.005 | +0.016 **higher** | +0.045 **higher** | +0.060 **higher** |
|  | `U2` | −0.031 **lower** | −0.001 | +0.003 | +0.023 **higher** | +0.039 **higher** |
| rank correlation two steps out (higher) | `U3` | −0.070 **lower** | −0.027 | +0.012 **higher** | +0.051 **higher** | +0.081 **higher** |
|  | `U4a` | −0.009 | −0.003 | +0.015 **higher** | +0.036 **higher** | +0.071 **higher** |
|  | `U4b` | −0.020 **lower** | −0.006 | +0.016 **higher** | +0.051 **higher** | +0.077 **higher** |
|  | `U2` | −0.032 **lower** | −0.001 | +0.011 **higher** | +0.028 **higher** | +0.045 **higher** |
| large steps recovered, `r_large_all` (higher) | `U3` | −0.034 **lower** | −0.027 **lower** | −0.011 | +0.003 | +0.009 **higher** |
|  | `U4a` | +0.006 | −0.005 | +0.002 | +0.006 | +0.011 **higher** |
|  | `U4b` | −0.015 **lower** | −0.018 | −0.012 | +0.003 | +0.011 |
|  | `U2` | −0.019 **lower** | −0.014 | −0.004 | +0.005 | +0.004 |
| `r_small` (lower) | `U3` | −0.057 **lower** | −0.042 **lower** | −0.031 **lower** | −0.057 **lower** | −0.037 **lower** |
|  | `U4a` | −0.021 | −0.022 **lower** | −0.013 | −0.041 **lower** | −0.035 **lower** |
|  | `U4b` | −0.034 **lower** | −0.037 **lower** | −0.029 **lower** | −0.053 **lower** | −0.036 **lower** |
|  | `U2` | −0.020 | −0.018 **lower** | −0.014 **lower** | −0.033 **lower** | −0.026 **lower** |

- **The whole map tells the same story as the steps.** At `str` every median is worse one and two steps from the data, `U3`'s most (2.8%, 2.7%), `U4a`'s least (1.0%, 0.8%). At +0.25 every median is better.
- **Ranking moves more than error.** At 0 and +0.25 `U3` and `U4` rank karyotypes without data better by 0.04 to 0.08 in the rank correlation; at `str` `U3` ranks them worse by 0.05 to 0.07.
- The scores for steps next to an event do not exist in the event-free condition.

*Source: TAB `l2d_cpl_sign.tsv` (main@level). `r_small` is the study's name; stage 6's report lists it without a gloss.*

## 6. The cross-check on pure wave fields

**"The wavelength changes ruggedness and coupling together."** It is read by wavelength, never pooled with a level, and never part of the curve. It has no landscape near coupling 0. It is the reading of `U3` and `U4` on a truth that is not of their shape, and the reading of the strong end.
Oracle arm, three literature rates, stored data sets: 135, 132, 113 and 116 at the wavelengths 0.2, 0.4, 0.8 and 1.6.

| Wavelength | True coupling at the majors | `U0` fits | `U3` fits | `U4a` fits | `U4b` fits | R |
|---|---|---|---|---|---|---|
| 0.2 | −0.12 [−0.24, −0.06], 11 bases | −0.40 [−0.81, −0.13] | 0.05 | −0.36 | 0.04 | 0.994 [0.961, 1.002] |
| 0.4 | −0.82 [−0.88, −0.60], 8 | −0.79 [−0.92, −0.71] | −0.05 | −0.72 | −0.05 | 0.943 [0.807, 0.996] |
| 0.8 | −0.98 [−1.13, −0.83], 6 | −0.88 [−0.91, −0.81] | −0.08 | −0.87 | −0.42 | 0.670 [0.309, 0.831] |
| 1.6 | −1.02 [−1.09, −1.02], 7 | −0.79 [−0.88, −0.57] | −0.10 | −0.75 | −0.46 | 0.576 [0.405, 0.989] |

| Wavelength | Form | Cu, word, sign | Ci, word, sign | Bases Cu / Ci | Row in force | Row strict |
|---|---|---|---|---|---|---|
| 0.2 | `U3` | 0.997 [0.976, 1.042] `none`, n.d. | 0.987 [0.982, 1.000] `none`\*, n.d. | 11 / 11 | `none` | `none` |
|  | `U4a` | 0.995 [0.988, 1.017] `none`, n.d. | 0.993 [0.984, 1.009] `none`\*, n.d. | 11 / 11 | `none` | `none` |
|  | `U4b` | 0.998 [0.978, 1.041] `none`, n.d. | 0.990 [0.971, 1.001] `open`\*, n.d. | 11 / 11 | `none` | `open` |
|  | `U2` | 1.009 [0.990, 1.039] `none`, n.d. | 0.992 [0.981, 1.003] `none`\*, n.d. | 11 / 11 | `none` | `none` |
|  | `U3` over `U2` | 0.995 [0.977, 1.002] `none`\*, n.d. | 0.998 [0.989, 1.005] `none`, n.d. | 11 / 11 | – | – |
|  | `U4a` over `U3` | 0.998 [0.987, 1.011] `none`, n.d. | 1.007 [0.992, 1.019] `none`\*, n.d. | 11 / 11 | – | – |
|  | `U4b` over `U4a` | 1.006 [0.991, 1.015] `none`, n.d. | 0.991 [0.974, 1.010] `open`, n.d. | 11 / 11 | – | – |
| 0.4 | `U3` | 1.090 [1.047, 1.146] `cost`\*, higher | 1.027 [0.997, 1.062] `open`\*, n.d. | 11 / 11 | `cost` | `cost` |
|  | `U4a` | 1.011 [0.983, 1.026] `none`, n.d. | 1.008 [0.991, 1.069] `open`, n.d. | 11 / 11 | `none` | `open` |
|  | `U4b` | 1.090 [1.039, 1.141] `cost`, higher | 1.025 [0.996, 1.059] `open`\*, n.d. | 11 / 11 | `cost` | `cost` |
|  | `U2` | 1.076 [1.029, 1.138] `cost`, higher | 1.027 [1.001, 1.060] `cost`\*, higher | 11 / 11 | `cost` | `cost` |
|  | `U3` over `U2` | 1.008 [0.992, 1.022] `none`, n.d. | 0.996 [0.984, 1.000] `none`\*, lower | 11 / 11 | – | – |
|  | `U4a` over `U3` | 0.953 [0.876, 0.965] `open`, lower | 0.978 [0.954, 0.988] `help`, lower | 11 / 11 | – | – |
|  | `U4b` over `U4a` | 1.057 [1.036, 1.140] `cost`, higher | 1.017 [1.007, 1.045] `open`, higher | 11 / 11 | – | – |
| 0.8 | `U3` | 1.129 [1.066, 1.265] `cost`, higher | 1.062 [1.003, 1.122] `cost`\*, higher | 7 / 9 | `open` (counts) | `open` (counts) |
|  | `U4a` | 1.027 [0.998, 1.047] `none`\*, n.d. | 0.996 [0.971, 1.023] `open`\*, n.d. | 7 / 9 | `open` (counts) | `open` (counts) |
|  | `U4b` | 1.052 [1.021, 1.099] `cost`, higher | 1.026 [0.998, 1.064] `open`\*, n.d. | 7 / 9 | `open` (counts) | `open` (counts) |
|  | `U2` | 1.127 [1.017, 1.199] `cost`, higher | 1.038 [0.998, 1.107] `open`\*, n.d. | 7 / 9 | `open` (counts) | `open` (counts) |
|  | `U3` over `U2` | 1.042 [1.016, 1.055] `open`, higher | 1.008 [1.000, 1.030] `open`\*, n.d. | 7 / 9 | – | – |
|  | `U4a` over `U3` | 0.871 [0.812, 1.021] `open`, n.d. | 0.946 [0.895, 0.979] `help`\*, lower | 7 / 9 | – | – |
|  | `U4b` over `U4a` | 1.054 [0.981, 1.092] `open`, n.d. | 1.027 [1.001, 1.056] `cost`\*, higher | 7 / 9 | – | – |
| 1.6 | `U3` | 0.987 [0.965, 1.052] `open`\*, n.d. | 1.015 [1.000, 1.045] `open`\*, n.d. | 9 / 10 | `open` (counts) | `open` (counts) |
|  | `U4a` | 1.001 [0.954, 1.017] `none`\*, n.d. | 1.003 [1.000, 1.012] `none`\*, n.d. | 9 / 10 | `open` (counts) | `open` (counts) |
|  | `U4b` | 0.987 [0.949, 1.010] `open`\*, n.d. | 1.003 [0.996, 1.018] `none`\*, n.d. | 9 / 10 | `open` (counts) | `open` (counts) |
|  | `U2` | 0.981 [0.932, 1.046] `open`\*, n.d. | 1.006 [1.000, 1.051] `open`\*, higher | 9 / 10 | `open` (counts) | `open` (counts) |
|  | `U3` over `U2` | 1.004 [0.995, 1.050] `open`\*, n.d. | 1.000 [0.991, 1.001] `none`\*, n.d. | 9 / 10 | – | – |
|  | `U4a` over `U3` | 1.016 [0.926, 1.030] `open`, n.d. | 0.995 [0.947, 1.005] `open`, n.d. | 9 / 10 | – | – |
|  | `U4b` over `U4a` | 0.994 [0.987, 1.001] `none`\*, n.d. | 1.001 [0.997, 1.006] `none`\*, n.d. | 9 / 10 | – | – |

![Figure 5](fig_L2d_coupling/fig5_wavelength.png)

*Figure 5. The cross-check. At 0.8 and 1.6 fewer than 10 bases have a value of Cu (7 and 9), so every row there is `open` by its counts. Source: XTAB `l2d_cpl_words.tsv`, `l2d_cpl_coupling.tsv`.*

- **At 0.4 and 0.8** the forms that uncouple are worse at sides without data: `U3` by 9% and 13%, `U2` by 8% and 13%, `U4b` by 9% and 5%. This agrees with `cost` at `str` on the curve. At 0.8 it is a word on 7 bases, not a row.
- **At 1.6 (coupling −1.02) no such cost is shown:** `U3` 0.987 [0.965, 1.052], `open`, 9 bases. There `U0`'s own borrowing does not beat "level only" either (M4 1.024 [0.952, 1.036]). A possible reason, not shown here: the steps are smallest at this wavelength.
- **At 0.2** nothing differs, and `U0`'s fitted coupling is weak too (−0.40): so the default's coupling can be weak where the landscape is this rugged.
- **`U4a`** is within the tolerance at sides without data at all four.
- A single rate has at most 4 bases per wavelength: too little to tell.
- **Caution for this section.** Three wavelengths, 7 to 11 bases each (Cu); ruggedness and coupling change together; the couplings at 0.4, 0.8 and 1.6 (−0.82, −0.98, −1.02) lie outside the range of the curve (about −0.6 to +0.05). What is shown here stands apart from the curve and does not extend it.

*Sources: XTAB `l2d_cpl_words.tsv` (lit1-3, common, none, raw), `l2d_cpl_rows.tsv`, `l2d_cpl_coupling.tsv` (`m3_split`, `m2_split`), `l2d_cpl_share.tsv` (R, saddle out), `l2d_cpl_cell.tsv` (`ratio_raw`), `l2d_cpl_xw_per_wavelength.tsv`, `l2d_cpl_xw_note.txt`; step size: the note, 5.1. Sign words: this report, by the plan's rule on the stored intervals. `U4`'s start check was not run on these data sets.*

## 7. The predictions of record, written before any fit

| Prediction (the note, section 13) | Found | |
|---|---|---|
| Cu of `U3` at `str`: `cost` | 1.115 `cost` | held |
| at −0.5 and −0.25: `none` | 1.037, 1.006 `none` (−0.5: `open` on the pair set) | held |
| at 0: `help`, if `U0` does not adapt | 0.997 `open`; `U0` does not adapt | **not held** |
| at +0.25: `help`, if `U0` does not adapt | 0.946 `help` | held |
| sizes, likelier columns, `str` to +0.25: 1.12 to 1.22; 1.03 to 1.06; 0.97 to 0.98; 0.90 to 0.93; 0.84 to 0.89 | 1.115; 1.037; 1.006; 0.997; 0.946 | cost side near the range; **gain side smaller than predicted at three levels** |
| `U3` and `U4b` "fall with weaker coupling" | both fall | held |
| `U2` lies between `U0` and `U3` | at `str`, −0.5, +0.25; at −0.25 and 0 none of them differs | held where a difference is shown |
| T̂ does not move with the level (2 settings, 2 arms) | 4 of 4 intervals hold 0 | held |
| T̂ is 0.035 to 0.05 (own rate), 0.02 to 0.03 (default rate) | 20 of 20 medians | held |
| Flags | `U4a` in both arms and `U4b` in the default arm as predicted | 3 of 4 held |
| — `U4b`, own rate: a third or more with T̂ at or above 0.0528 | 27% to 32% (this report); 0 of 5 levels | **not held** |
| The prior's own share π° shows no trend with the level | a trend in 3 of 4: `U4a` in both arms, `U4b` in the oracle arm (−0.007) (stored slopes; they hold the dropped levels; the number check could not reproduce them) | **1 of 4 held** |
| `U4b`'s displacement: "follows" or "no trend shown" | follows (this report) | held |
| `U4a`'s branch: "the branch follows" | the branch follows (this report) | held |
| `U4a`'s displacement: "follows", if 5 bases have a slope | 2 bases | not decided |
| R below 1 at `str`, near 1 at 0 | 0.55; 0.89 [0.83, 0.98] | held at `str`; at 0 nearer to 1, but below it |

**Facts end here; possible reasons, not shown:**

- The gain side is small. The formula holds one number for how much a fit borrows. In the fits the gain at sides without data comes only off the hinge, on about a fifth of the units (5.4).
- At 0 the layer is a zig-zag, a shape no new form has as its prior (first page). A form that does not borrow then has little to offer beyond not being wrong.
- π° of `U4a` moves because it is taken on the branch the fit chose, and the branch moves with the level. So this line and the word "the branch follows" are not two findings. Its stored slope also holds the dropped level −0.5 (for `U4b` the stored slope holds the dropped level −0.25).

*Sources: the note 13.1 to 13.4; TAB `l2d_cpl_predictions_cu.tsv`, `l2d_cpl_predictions.tsv` (28 of 32 rows held: 4 not held), `l2d_cpl_curve_words.tsv`, `l2d_cpl_curve_trends.tsv`; section 4.*

## 8. Forecasts

The forecasts on these landscapes are under way; this section follows.

## 9. Counts, fit health, checks, compute

### 9.1 Fits

- **Curve and twin:** 1,980 data sets, 19,800 fits (first array 1,980, main array 17,820), all completed, none out of memory. 910 hold a recorded method error, 91 for each form and arm, on the same data sets: "A timepoint has no cell inside the model domain". The default has the same, so row `fail` is 0 everywhere.
- **Read:** 1,861 data sets: 873 of 900 without event (27 left out for a failed default fit), 820 of 900 with event (54 left out for an invalid truth, 26 for a failed default fit), 168 of 180 in the twin.
- **Units with both sides informed,** per data set, median (what `U4` can learn from): 9, 10, 15, 14 and 16.5 from `str` to +0.25. Counted before the fits.
- **The optimiser did not report convergence** (main cell, of 873 fits): `U2` 184, `U3` 178, `U4a` 208, `U4b` 192. They stay in every count. Fit time against `U0`: `U3` 0.83 to 0.89, `U4a` 0.97 to 1.01, `U4b` 0.94 to 1.07 (medians by level). *These two lines were not re-computed.*
- **Cross-check:** 496 data sets of 522; 26 left out because the stored default fit had failed; 1,871 new fits, 0 failed. A first run was thrown away unread: it had also left out stored fits that did not report convergence, a rule used nowhere else in the line. The first scoring stopped because it also took the data sets of the control rate (5e-5); it was repaired and run again.

*Sources: `log/L2D_C.10.md`, `log/L2D_C.12d.md`, `log/L2D_C.13.md`, `log/L2D_C.13b.md`, `log/L2D_C.13_fix.md`; TAB `l2d_cpl_health.tsv` (oracle; sums this report), `l2d_cpl_checks.txt`; PRE `prefit_counts.tsv`; XTAB `l2d_cpl_xw_per_wavelength.tsv`, `l2d_cpl_xw_left_out.tsv`, `l2d_cpl_xw_frame.tsv`. "Unread" and the reason: the brief of this report.*

### 9.2 The independent re-computation (`log/L2D_C.14.md`)

Another agent, other code, from the unit tables. **The curve: AGREE.** Every compared number within 1e-10, every word, sentence, row and count; the missed gate too. **The cross-check: agrees but for 16 cells** that write "no base" as 0 against a missing value (`U` forms at rate lit3, wavelength 0.8); no number, word or row differs.

Reservations:

1. Not re-computed: the table of correlations of the fitted coupling (not used here); fit health beyond counts (marked above); M6; the counts of 5.2 marked there.
2. Sections 4 and the numbers marked "(this report)" are new and not yet re-computed.
3. Words near a bound: 17 of 101 cells of the main reading change a word or a sign word at 200,000 resamples; the four in the common set on raw steps are in 3.1. In the cross-check none of the words changes, and two sign words do (kernel-free steps, `U3`, 1.6).
4. No row `fail` or `mixed` occurs, so those branches are untested.
5. `U0` equals stage 1's code on 1,861 and 486 data sets (0 failed).

### 9.3 Compute

| Item | CPU-h used | Plan (r3 11.3): expected; upper |
|---|---|---|
| Builds, gates, tables, qualification, second computation | 2.2 | under 10; 10 |
| Timing unit (one base seed) | 1.6 | in the next line |
| Populations, data sets, truths | 25.8 | 27.6; 46.4 |
| First fit array, 1,980 | 42.2 | |
| Main fit array, 17,820 | 443.5 | with the first: 340 to 538; 861 (for 18,000 fits) |
| Start check of `U4`, 706 | 22.7 | 14 to 22; 43 |
| Scoring | 8.1 | 6; 12 |
| **The curve with the twin** | **about 546** | **about 400 to 610; about 990** (without the twin) |
| Cross-check: thrown-away run / second run / scoring | 24.3 / 43.1 / 1.2 | the note: about 43 to 66; 135 |
| **All** | **about 615** | |

- The twin is a tenth more data sets than the plan's figure holds.
- Cost per fit: 0.0245 CPU-h, inside the plan's 0.0189 to 0.0299. The main array took 443.5 against 380 estimated.
- Populations, data sets and truths took 2.2 times their own estimate (12): the later base seeds cost about twice the first.
- Prices of option (c): 0.263 CPU-h per data set (ten fits 0.245, population, data set and truth 0.014, scoring 0.004). They assume that new data sets cost what these did.

*Sources: `log/L2D_hpc_actual.md`, stage-C lines (jobs 25583779 to 25648369); sums and prices this report. Small jobs (link, frame, tasks, pre-fit lists) are not recorded with a cost.*

## 10. Limits

1. **Every level is an assumption of ours.** Nothing here says which one holds for cells.
2. **The layer's share is a second assumption.** It is 0.6 at every level and sets how large every difference is. About 0.7 of the one-step variance near the founder is a plain sum over chromosomes.
3. **A GRF background plus a layer that is not a GRF.** At 0 and +0.25 the layer is a zig-zag, a shape that no new form has as its prior.
4. **The family leans to `U3` against `U2`** off the hinge. At `str` and −0.5 it is close to `U4`'s own kind, at −0.25 to `U3`'s.
5. **The strongest level** is what the family reaches at this share, not the −0.9 first asked for.
6. **The realised coupling at the majors differs from the set one,** spans less than required, and is thin at `str`. With the event the levels −0.25, 0 and +0.25 hardly differ in it (−0.08, −0.10, −0.02); −0.5 is at −0.65.
7. **`U4`:** the start check was missed at three places (limit: 6 of the 18 data sets planned); at the levels that passed, up to 5 data sets (of 17 or 18 read) may reach a better fit from another start. Where the data are silent its answer is its prior's.
8. **One family, one generating rate (4.9e-4, lit2 of every population; the note, section 12), 15 base seeds,** both simulators pooled (the second on 5 seeds).
9. **Your point next to an event** is not tested (5.2).
10. **The frame needs `U0`'s success.**
11. **Many cells, no correction for multiplicity;** intervals over 15 bases can jump with the resample key (3.1). Development evidence, not confirmation.
12. No forecasts in this part.

**The four cautions in full** (amendment 3, section 2, without its revision marks; section numbers are those of the amendment). The last three sentences of caution 2 were corrected before the fits by the definition note: with this background the level 0 is not `U3`'s own shape, and `U4` is near its own kind at `str` and −0.5 only (first page).

1. No form is expected to win. Every outcome row of sections 6.4, 6.5 and 8.6 is equally reportable,
   row `fail` included. None is a failure of a stage.
2. A simulation shows how a form behaves on landscapes that were built in a certain way. The study's
   landscapes hold no general direction between loss and gain, and stage 1's main cell holds a true
   coupling of about −0.53. That number is a blend: the main cell pools landscapes on a
   smooth background (−0.98 for the background alone) and on a patchy one (−0.28 alone; section 4.1). On
   them a form that uncouples can show a cost. A landscape with another coupling is an assumption of ours;
   a gain found on it follows from that assumption. Section 4 gives the numbers. The family of stage C
   makes two assumptions per level, not one: the coupling, and the share of the additive layer, which sets
   how large every difference is. And it equates "uncoupled" with independent steps, which is `U3`'s own
   prior; a truth that is uncoupled at one baseline copy number only and linear inside a direction, which
   is `U2`'s prior, is not on its axis. So on the new landscapes `U3` against `U2` leans to `U3` by
   construction (sections 4.4, 8.2). The same holds for `U4` along the whole curve:
   between the levels −1 and 0 the layer has the shape of `U4`'s own prior, so `U4` is fitted there to a
   truth of its own kind (section 4.4).
3. Which coupling real cells have is a question of biology. No row and no curve answers it.
4. Where the data of a data set are silent, `U4` answers with its prior. That is not
   always the preset p: it is the share that the prior prefers at the fitted total. For `U4b` that share
   equals p only near a total of 0.014 and falls as the total grows. For `U4a` it equals p up to a total
   of 0.023 and is one of two extremes above it (section 3.6). A good score of `U4a` on the study's
   landscapes (true coupling −0.53 in the main cell) can be a coincidence of its prior and is not by
   itself a sign that `U4` reads the data. The comparison of `U4a` with `U4b` and the curve of stage C are
   there to tell the two apart, and each reading of them is made against the silent-data reference
   (sections 3.6, 4.5, 6.4, 8.6).

## 11. Files

This report (Version 2); `R/kn_l2d_cpl_report_u4.R` (section 4); `R/kn_l2d_cpl_report_fig.R` (figures 2 to 5, as in the first version); `R/kn_l2d_cpl_report_fig_Ver2.R` (figure 1 with ‡); `report/fig_L2d_coupling/fig1_curve_Ver2`, `fig2_realised`, `fig3_U0_coupling`, `fig4_U4_kept`, `fig5_wavelength` (PDF and PNG); `log/L2D_C.16a.md`, `log/L2D_C.16a_check.md`, `log/L2D_C.16a_fix.md`.

## 12. Changes from the first version

Source of every change: `log/L2D_C.16a_check.md` (item named), the brief of the fix round, and the main session's facts named in it. No value, word, row, count or verdict is changed beyond these lines.

1. **D1.** Section 6, table 1, row 0.2, column `U4b` fits: 0.05 became 0.04.
2. **D2.** Section 4, first paragraph: "R in 30 of 30 cells" became "32 of 32 cells".
3. **D3.** First page, option (c), the 1,800 data sets: "about 474" became "about 473".
4. **D4.** First page, point 3: "6 of 18 data sets reach a better fit from another start ... (6) ... (7)" became "6 of 17 data sets read ..., 6 of 18, 7 of 17; the rule's limit is 6 of the 18 data sets planned". Section 2, last bullet: "174 of the 180 planned were read" added. Section 10, item 7: "up to 5 of 18" became "up to 5 data sets (of 17 or 18 read)" and the limit is named.
5. **D5.** Section 7, last bullet: the dropped level of `U4b` (−0.25) added to the note on the stored slope. Section 7, row on the prior's own share: "stored slopes; they hold the dropped levels; the number check could not reproduce them" added.
6. **D6.** Section 3.4, last bullet: the three groups (1 of 214, 4 of 142, 2 of 158) and "the other groups 0" added to the 7 of 841; "15 of 1,605" became "15 of 1,605 pairs"; the source line names `log/L2D_C.13.md` and the main session's log of 2026-12-21, 00:55 (the brief's wording; facts of the main session).
7. **D7.** Section 5.2, source note: the counts 47,276 of 47,292, 0 of 820, 996 and 35 are said to be counted by the main session on 2026-12-21 from stage 1's unit and data-set tables of the group `cpl-chr`, oracle arm, through the split guard (tables on RED); what the number check found again is named.
8. **D9.** The rate 4.9e-4 now has its source (lit2 of every population, the note, section 12): section 1 (row "oracle arm; default arm"), the line under the heading of 5.1, section 10 item 8.
9. **W1.** First page: the bullet on the default now names its arm (own rate: no adaptation; default arm: rises from −0.81 to −0.64, far below the truth). Figure 3's caption says the title is the oracle arm's statement.
10. **W2 (Tao's term).** First page: the bullet "it depends on the coupling ... under a strong coupling" became "it depends on the level ... at the strongest level built (`str`; 5 bases before the fits, 4 after)", with the sentence that this is not read as an effect of the realised coupling. Section 6: the sentence "a strong coupling alone does not make the cost" is gone (see W5); a caution sentence of its own stands on the first page and at the end of section 6.
11. **W3.** First page, 5.2 and section 10 item 6: "the populations (levels) hardly realised different couplings" became the numbers: −0.08, −0.10, −0.02 at −0.25, 0 and +0.25; −0.65 at −0.5; no value at `str` (3 bases).
12. **W4.** First page, bullet on `U4`: both reservations added (R on two levels, and at 0 only without the between-branch fits; the `U4a` word is the branch's).
13. **W5.** Section 6, third bullet: "At 1.6, the strongest coupling, no such cost is shown ... So a strong coupling alone does not make the cost" became "At 1.6 (coupling −1.02) no such cost is shown: `U3` 0.987 [0.965, 1.052], `open`, 9 bases."
14. **W6.** First page, bullet on the draw: seven more cells that differ between the two sets or at 200,000 resamples are named; the table is in 3.1. (The check's text says "four more"; its own list holds seven cells.)
15. **W7.** Section 4, under the R rows: the data sets left out of R, by reason, at `str` and 0, with the used counts.
16. **W8.** The sentence "The two differ only at units away from the hinge ..." added where `U3` stands beside `U2`: first page, 3.1, 3.3, 5.4 (it stood in 5.3 only).
17. **W9.** Figure 1 is `fig1_curve_Ver2` (PDF, PNG), made by `R/kn_l2d_cpl_report_fig_Ver2.R`, with ‡ drawn on the three points; its caption says so. Figures 2 to 5 are unchanged.
18. **W10.** Section 3.1, the cost sentence of `U3` and `U4b` at `str`: "The other ratio: cost." added.
19. **Item 3 (main session).** Section 4, under reading 4: the confirmation that the split readings of `U4` are dropped at the three places in the default arm and in the condition with the event too, although the start check ran in the oracle arm without the event only.
20. **Item 8.** Section 4: a table of the start check (better start / data sets read, both settings, five levels, three misses marked, refused starts), with its source `TAB/l2d_cpl_modes_counts.tsv`.
21. **Head and files.** The head names Version 2 and this section; section 11 lists the new files.
