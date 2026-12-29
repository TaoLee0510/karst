# L2d stage 6 | Pilot of the trend forms `U3` and `U4` against the default `U0`, with forecasts (label `l2d_s6_20261220`)

For Tao, for gate G-L2d-3a (the gate after stage 6). Author: agent `L2D_6.16` (claude-opus-5-5), 21 December 2026. The author wrote none of the
code, the scoring or the re-computations. Development simulations only; no real data.

**Third version.** Second version: fix round `L2D_6.16_fix`, after the number check `L2D_6.16_check`. Third: one sentence of the first
page, as the re-check `L2D_6.16_recheck` words it. The earlier versions stay as they were; the last section lists every change.

## First page

**Four cautions** (short form; the full text is in section 8).
1. No form is expected to win. Every outcome row is equally reportable, row `fail` included. None is a failure of a stage.
2. A simulation shows how a form behaves on landscapes built in a certain way. The study's main cell has a true
   coupling of about −0.53, a blend of a smooth background (−0.98) and a patchy one (−0.28). On them a form that uncouples
   can show a cost. A landscape with another coupling is an assumption of ours. On stage C's landscapes (the later stage
   with landscapes of a set coupling) `U3` (at the level 0) and `U4` (between the levels −1 and 0) are fitted to a truth
   of their own shape.
3. Which coupling real cells have is a question of biology. No row and no curve answers it.
4. Where the data are silent, `U4` answers with its prior: the share π°(T̂) (T̂ is the fitted total size of a first step),
   which is the preset p only in part of the range.

**What was asked.** KARST's default trend (`U0`) lets a gain of a chromosome inform the loss of the same chromosome.
You want a form that does not, for a biological reason. Stage 6 fitted three new forms to 476 simulated data sets and
asked two things: are the fitted fitness steps further from the truth than under `U0`, and are the forecasts worse?

| Form | In plain words |
|---|---|
| `U3` | gain and loss of a chromosome are separate at **every** major karyotype (a karyotype with many cells) |
| `U4a` | the data set fits how far one copy step continues the step before it; the prior starts at "half" (0.5) |
| `U4b` | the same form; the prior starts near "not at all" (0.1) |
| `U2`, beside | stage 4's form: separate only where a chromosome has the copy number of the dominant karyotype |

**What came out.** A "side" is a major's neighbour with one copy more or less of one chromosome; it is "with data" if it has at
least one cell. Cu and Ci are the form's error over `U0`'s; above 1 is worse. D is the change of the forecast's log score per
cell; above 0 is better; its margin is one tenth of the gap between the default's forecast and the forecast from the true
landscape. Intervals are 95%, over 23 base landscapes.

| Form | Sides without data: Cu (tolerance 0.05) | Sides with data: Ci (tolerance 0.02) | **Row U** (fits) | D (margin ±0.123) | **Row F** (forecasts) |
|---|---|---|---|---|---|
| `U3` | 1.024 [1.015, 1.039] none | 1.017 [1.000, 1.025] open | **none** | −0.0003 [−0.0176, +0.0011] | **none** |
| `U4a` | 1.004 [0.999, 1.014] none | 1.001 [0.994, 1.019] none | **none** | +0.0005 [−0.0073, +0.0010] | **none** |
| `U4b` | 1.017 [1.006, 1.027] none | 1.009 [0.995, 1.023] open | **none** | −0.0004 [−0.0099, +0.0009] | **none** |
| `U2`, beside | 1.025 [1.007, 1.039] none | 1.016 [1.004, 1.024] open | none | −0.0009 [−0.0147, +0.0011] | none |

`none` = no material difference; `open` = the interval fits no word. Rows U and F stand side by side and are not combined.

**What it means.**
- No new form has a material price at sides without data. In the main reading no median change D of the forecasts reaches 1%
  of the margin; the widest interval there, `U3`'s, reaches 14% of it (other readings in 4.8 reach more). The rule's sentence
  for row `none` is: "On accuracy `U0` stays." No form helps (in the main reading no median of Cu or Ci is below 1; the word
  `help` occurs in no reading).
- `U3` is measurably, not materially, further from the truth: 2.4% at sides without data. At sides with data it is 1.7%,
  and there the pilot does **not** place it inside the 2% tolerance. Its sign word at sides with data (`higher`) is not
  settled: it hangs on the resample draw, because the lower end of the interval stands at the 2.5% point by a margin of
  0.001 in probability (0.0240 against 0.025); with 200,000 resamples and three seeds it is `higher` on both unit sets
  (`U2` the same; section 3.1). Row `none` for `U3` and `U4b` rests on your ruling at
  S-3 (in stage 3; judged at sides without data). Under the strict reading, which asks for `none` at both kinds of side, both are `open`;
  `U4a` is `none` under both.
- `U3` and `U2` score alike (`U3` over `U2`: 1.002). One reason is known: of the places with data at one side only, 85%
  already lie where `U2` separates gain from loss, so `U3` can differ directly at 15% only.
- `U4a` stays closest to `U0`, and it is the form that keeps coupling (fitted coupling −0.61, against −0.74 for `U0` and
  −0.03 for `U3`; −1 means a loss undoes a gain, 0 means they are unrelated).
- `U4`'s fitted share is held mostly by its prior in the main reading: 0.92 [0.83, 0.98] of the gap that the two priors
  alone would leave remains.
- A caution inside the pilot: on its core (the first 100 of the 368 main data sets) `U3` reads `cost` at sides with data
  (1.023 [1.011, 1.038]), and so does `U2` (1.027 [1.003, 1.038]).

**What it does not show.** These landscapes link gain and loss (true coupling about −0.53, a blend of two backgrounds),
and they have no general direction of gain against loss. They can show what separating the two costs here. They
cannot show whether it would pay under another coupling, nor whether it is right for cells. Your argument is about biology, and nothing here speaks for or against
it. The data are development data.

**What you decide at G-L2d-3a** (or defer to G-L2d-3b, the gate after stage C, the landscapes with a set coupling):

| | Option | Price, CPU-hours |
|---|---|---|
| (a) | No run on the whole frame now, or defer | 0 |
| (a) | Whole frame (4,576 fits per form, forecasts, scoring) with one form | `U3` about 258; `U4a` about 272; `U4b` about 275 |
| (a) | Whole frame with `U3` and `U4a`; with all three | about 507; about 760 |
| (a) | Beside any of these: the second export (no step continued beyond the copy numbers seen in the fit) with its forecasts | about +131 per form |
| (b) | Whether anything of stage C changes in the light of the pilot | no price; stage C does not wait |

A whole-frame run needs an amendment of its own. The frozen rules decide no form, and this report recommends none.

![Figure 1](fig_L2d_stage6/fig1_Cu_Ci.png)

*Figure 1. Errors of the fitted steps against `U0`. Source: TAB `l2d_s6_words.tsv`.*

## 1. Key to every code

Folders: **TAB** = `results_hpc/l2d/l2d_s6_20261220/tables/`; **FC** = `results_hpc/l2d/l2d_s6_20261220/fc_score/fc_s6_v1/`;
**S6R** = `results_hpc/l2d/l2d_s6r_20261220/tables/` (step 6.0). "The plan" = `PLAN_L2d_AMENDMENT_3_r3.md` (fc19a493);
"the note" = `design/D2d_U3U4_r2.md` (083f41fe). "(this report)" = simple arithmetic or a count of this report from the
named table; not re-computed by another agent.

| Code | Plain meaning |
|---|---|
| `U0` | the package's default trend: per chromosome one dosage and one curvature coefficient. Data at one side of a chromosome also move the other side. Read from the stored fits |
| `U2` | per chromosome one coefficient above and one below the dominant karyotype's copy number. Read from stage 4's records |
| `U3` | every one-copy step of a chromosome has its own coefficient |
| `U4a`, `U4b` | `U3`'s steps plus one dosage slope per chromosome, with two fitted scales; preset p = 0.5 and 0.1 |
| row U, row F | the frozen reading rule of the fits (plan 6.4) and of the forecasts (plan 6.5) |
| G-L2d-3a, G-L2d-3b | the gate after stage 6; the gate after stage C (landscapes with a set coupling) |
| stage C | the later stage of the line: simulated landscapes with a set coupling between gain and loss, read as a curve over the levels |
| kernel term; net | the part of a fitted step that comes from the missegregation kernel at the fit's rate: the birth rate times the difference of the neighbour's and the major's "self" terms (profile note 3.4). The net step (the `m2_net` columns) has it taken out |
| `h11`, `h26`, `h70` | the forecast horizons of 11, 26 and 70 days (rows of 4.8) |
| base | one simulated base landscape. Each base has one rate |
| major | a karyotype with at least 1% of the cells at a time point and at least 3 cells |
| unit; side; informed | one data set, one major, one chromosome, with both one-copy neighbours; a side is one neighbour; it is informed ("with data") if it has at least one cell |
| one-sided unit | exactly one side informed; the other is the "side without data" |
| step; level | fitness of a neighbour minus that of its major (log birth rate); level = the general step of a data set |
| coupling | how far the gain step tells the loss step: −1 a loss undoes a gain, 0 they are unrelated |
| reference; hinge | the karyotype with the most cells; the hinge is its copy number of a chromosome. "At the hinge" the major has that copy number: `U2` separates gain and loss there only |
| Cu, Ci | root mean square error of the form over that of `U0`, at sides without data (Cu) and with data (Ci); median over bases |
| words of a ratio | tolerance t = 0.05 (Cu), 0.02 (Ci). `cost`: median above 1 + t and lower end above 1. `help`: the mirror. `none`: whole interval inside 1 ± t. `open`: none of these, or fewer than 5 bases |
| \* after a word | an interval end lies within 0.005 of a bound |
| rule in force; strict | in force (S-3, your ruling in stage 3): row `none` needs Cu `none` and Ci neither `cost` nor `help`. Strict: both `none` |
| sign words | no tolerance: `higher` (interval wholly above 1, or 0 for a difference), `lower`, else "no difference shown" (n.d.) |
| D; Γ; margin | D: median over bases of the mean log score of the form's forecast minus the default's, nat per cell. Γ: the same for the true landscape's forecast (the headroom). Margin = 0.10 · Γ |
| `K0`, `T`, `N` | package E's (the study's forecast package) stored forecasts: of the `U0` fit; from the true landscape; neutral |
| position | 0 = neutral forecast, 1 = true-landscape forecast |
| T̂; π̂ | `U4`'s fitted total size of a first step; the fitted share of it that continues (0 = `U3`, 1 = straight line) |
| π°; displacement | the share the prior alone gives at that total (silent-data reference); displacement = π̂ − π° |
| flag of a `U4` fit | `one`: the prior has one mode at T̂; `upper`, `lower`: two modes, the fit on the "continuation" or the "no continuation" one; `edge`: near the threshold (`threshold`) or between the two modes (`saddle`); `bound`: a scale at its limit |
| R | the share of the silent-data gap between `U4a` and `U4b` that remains. 1: the priors alone; 0: the data decide |
| oracle arm; default arm | the fit gets the population's own missegregation rate; or 5e-5 |
| lit1, lit2, lit3 | generating rates 1.1e-4, 4.9e-4, 2.2e-3; `lit1-3` = all three |
| `iso`, `chr`, `ctx` | groups of landscapes with a driver event: isolated karyotypes, a chromosome event, a context event |
| `avg`, core, `evt`, `bkg`, `hng` | pilot strata: 16 data sets per base (368); its first 100; 100 with an event neighbour (your point); 40 from the event-free backgrounds; `hng` (extra units off the hinge) was not drawn |
| check set | 15 data sets of the core, both arms: 30 rows; drawn among data sets whose stored default fits report convergence in both arms |
| main cell | `avg`, oracle arm, lit1 to lit3, all majors, units with a value under all five forms (the common set) |
| pair set | units with a value under the form and `U0` |
| second export, `-xb`, rule (b) | the map written again with no further step beyond the copy numbers seen in the fit; the export of record, rule (a), continues the outermost step |
| D1 | your ruling that one copy step seen from its two ends is one step |
| M2, M3; M4 to M7 | stage 1's measures: fitted and true coupling; error against "level only"; wrong-way shares; event chromosomes at the founder; later karyotypes |
| package D; R_0, R_1, R_2 | the study's landscape scores per fit; error ratios at karyotypes 0, 1, 2 copy steps from the data |
| item R, D, S; identity (a), (b), (c); probe | defect checks of the forecasts (section 6) |
| S-6b, S-6d | stage 6's stops: checks before the pilot; defects after a run |

## 2. The forms, and where they can differ

`U2` separates gain and loss at the hinge only. Off the hinge it uses one coefficient for both, so the loss there is
exactly minus the gain (plan 3.1). `U3` has one coefficient per copy step, so the two are independent before data at every
major. "No inference" is not "no value": the side without data gets its major's value plus the level, and the same copy
step if another major shows it. `U4` adds one slope per chromosome. Its prior coupling is −π, and the data set fits π as
far as it can.

Counts of step 6.0:

| One-sided units | All of stage 1's main data sets | Stage 6's main cell (`avg`) |
|---|---|---|
| all | 34,801 | 8,204 |
| at the hinge: `U2` already separates | 29,931 (86.0%) | 7,012 (85.5%) |
| off the hinge | 4,870 (14.0%) | 1,192 (14.5%) |
| of these, informed side a major / not | 2,685 / 2,185 | 648 / 544 |

- Stage 4's report said that `U2` separates "only at its reference", 24% of the one-sided units. That counts by
  karyotype. By chromosome it is 86%.
- What ruling D1 leaves in (34,801 units): the missing step is seen at another major in the same direction in 15,519, from
  its other end in 267, both in 1,040, and at no other unit in 17,975. The last class does not mean "informed nowhere".
- Pilot data sets silent on `U4`'s split, as far as the table can show: 38 of 432 (8.8%, an upper bound).
- The extra stratum `hng` was not drawn: 1,192 units and 21 bases with a value are above the rule's 200 and 10.

*Sources: S6R `l2d_s6r_counts.tsv` (reading main), `l2d_s6r_hng.tsv`, `l2d_s6r_d1.tsv` (main, all, crossed any),
`l2d_s6r_split_summary.tsv` (pilot_in, `silent_share`); percentages this report. Stage 4's 24%: its report, 2.1.*

## 3. Outcome

### 3.1 Row U, the fits

Main cell: 368 data sets, 23 bases, 8,204 one-sided units (Cu), 16,380 informed sides (Ci).

| Form | Cu, word, sign | Ci, word, sign | Row in force | Strict |
|---|---|---|---|---|
| `U3` | 1.0243 [1.0153, 1.0394] `none`, higher | 1.0168 [1.0004, 1.0247] `open`, higher (see below) | **`none`** | `open` |
| `U4a` | 1.0038 [0.9986, 1.0138] `none`, n.d. | 1.0009 [0.9941, 1.0192] `none`, n.d. | **`none`** | `none` |
| `U4b` | 1.0175 [1.0060, 1.0267] `none`, higher | 1.0094 [0.9954, 1.0232] `open`, n.d. | **`none`** | `open` |
| `U2`, beside | 1.0247 [1.0065, 1.0394] `none`, higher | 1.0157 [1.0045, 1.0238] `open`, higher (see below) | `none` | `open` |

The sentences, word for word (plan 6.4):

- **`U3`:** "No material difference at sides without data: `U3` is within the tolerance there. Sides with data are within no
  tolerance band but show no material cost: the ratio is 1.0168 [1.0004, 1.0247]. On accuracy `U0` stays. `U3` could be
  taken for another reason at no measured cost at sides without data."
- **`U4a`:** "No material difference. On accuracy `U0` stays. `U4a` is within the tolerance at sides without data and at
  sides with data: it could be taken for another reason at no measured cost."
- **`U4b`:** "No material difference at sides without data: `U4b` is within the tolerance there. Sides with data are within no
  tolerance band but show no material cost: the ratio is 1.0094 [0.9954, 1.0232]. On accuracy `U0` stays. `U4b` could be
  taken for another reason at no measured cost at sides without data."
- `U2`, beside: as `U3`'s, with 1.0157 [1.0045, 1.0238]. Its row of record stays stage 4's.
- Strict reading of `U3`, `U4b` and `U2`: "Too little to tell. The pilot does not fix the cost of `U3` [`U4b`, `U2`] within
  the tolerance." Strict reading of `U4a`: its sentence above.

**How each row was reached** (tested from the top). `fail`: 0 of 368 planned fits failed under each form. `open` (counts):
23 bases and 8,204 units, against 10 and 200 needed. `cost`: `U3`'s two medians are below 1.05 and 1.02; the same for `U4a`
and `U4b`. `help`: no median is below 1. `mixed`: not met. `none`: Cu `none` in all three; Ci `none` for `U4a`, `open` for
`U3` and `U4b`, because the upper ends 1.0247 and 1.0232 pass 1.02.

**Flags the rules ask to be named first.**

- The pair set gives the same rows and words in every reading of row U. No unit was lost to another form.
- **The sign word of `U3` and `U2` at sides with data depends on the resample draw.** With 10,000 resamples it is `higher` for
  the common set and `no difference shown` for the pair set ([0.9942, 1.0247], `U2` [0.9999, 1.0238]); in 40 other seeds it is
  `higher` in 31. With 200,000 resamples and three seeds it is `higher` on both sets (`U3` [1.0004, 1.0208], `U2` [1.0045, 1.0238]);
  the exact bootstrap puts a probability of 0.0240 on a resample median at or below 1, against the 0.025 that the lower end needs.
  `U4b` reads `no difference shown` in every case. The tolerance words do not move.
- In splits, and in readings with the kernel term taken out (the part of a fitted step that comes from the missegregation kernel;
  see the key), 10 words differ between the two unit sets, again through the
  resample key alone. Two are in table 4.3: `U4b`'s Cu at the hinge and `U2`'s Ci where the missing step is not seen elsewhere
  (both `open`, pair set `none`). One is a `cost`: `U3`'s Ci on `evt` with the kernel term out, 1.0203 [1.0001, 1.0296] (pair
  set `open`).
- Of the words with an end near a bound, 19 change with 200,000 resamples. None is in the main reading and none feeds a row.

*Sources: TAB `l2d_s6_rows.tsv` (reading main; `n_planned`, `share_failed`, `n_base_Cu`, `n_base_Ci`, `n_one_sided`,
`word_*`, `row`, `n_lost_other_form`); `l2d_s6_words.tsv` (avg, oracle, lit1-3, common and pair, none, all, raw);
`l2d_s6_cell.tsv` (Ci, `n_units`). Sign words of Cu and Ci: this report, by the plan's rule on the stored intervals (the
stored sign table holds package D only). The table's stored `sentence` column carries stage 4's wording; the plan's text is
used here. 200,000 resamples: `log/L2D_6.14a.md`.*

### 3.2 Row F, the forecasts

Main cell: 368 data sets, 1,104 units planned (3 horizons), 909 with a forecast, 23 bases. Γ = 1.233; margin 0.123.

| Form | D [interval] | D as a share of Γ | Sentence (plan 6.5) | Row |
|---|---|---|---|---|
| `U3` | −0.00029 [−0.0176, +0.0011] | −0.02% [−1.42%, +0.12%] | "No material difference in forecasts: the change is within one tenth of the headroom." | **`none`** |
| `U4a` | +0.00048 [−0.0073, +0.0010] | +0.04% [−0.78%, +0.12%] | the same | **`none`** |
| `U4b` | −0.00045 [−0.0099, +0.0009] | −0.04% [−0.94%, +0.10%] | the same | **`none`** |
| `U2`, beside | −0.00092 [−0.0147, +0.0011] | −0.07% [−1.22%, +0.10%] | the same | `none` |

**How each was reached.** `fail`: 0 of 909 units with a valid truth and an `ok` default forecast lack the form's forecast.
`open` (counts): 23 bases, 6 needed. Γ's interval lies above 0 ([0.86, 1.54] for `U3`), so a margin exists. Each whole
interval of D lies inside ±0.123. Stage F's own label (O-L1e's forecast check, whose code is sourced): `no change` for each.
With 200,000 resamples no word of row F changes.

- **Expected in part by construction.** Under rule (a) the three new forms share the rule two steps out, and stage 4's D was
  already far inside the margin. The note called `none` "the likely row whatever the forms do".
- **Missing forecasts.** 195 of the 1,104 units have none, under the form and under the default alike: the fit has no map, or
  its map holds no start cell. Over all strata and arms, 8 (data set, arm) cases per form (7 oracle, 1 default), that is 24 forecast
  records per form (three horizons each), have a map but no start cell; the default lacks a forecast on the same records. That is why `fail`'s numerator is 0 and its denominator 909.

![Figure 2](fig_L2d_stage6/fig2_D_margin.png)

*Figure 2. The forecast change D against the margin. Source: FC `l2d_s6_fc_rowF.tsv`, reading main.*

*Sources: FC `l2d_s6_fc_rowF.tsv` (main: `D*`, `gamma*`, `ratio*`, `margin`, `n_fail_num`, `n_fail_den`, `word`, `row`,
`sentence`, `label_F`); `l2d_s6_fc_cells.tsv` (`n_units_planned`, `n_units`, `n_lost_several` 195, `n_lost_first` 0);
`l2d_s6_fc_counts.tsv` (status "no start cell on the map": 7 oracle and 1 default per form); note 17; `log/L2D_6.14b.md`.*

### 3.3 `U4`'s fitted share, read against its silent-data reference

| Main cell, 368 fits each | `U4a` (preset 0.5) | `U4b` (preset 0.1) |
|---|---|---|
| fitted total T̂, median [quartiles] | 0.031 [0.015, 0.054] | 0.033 [0.016, 0.056] |
| flag `one` | 134 | 259 |
| flag `edge`: near the threshold / between the modes | 31 / 14 | 5 / 0 |
| flag `lower` (no continuation) / `upper` (continuation) | 40 / 149 | 102 / 2 |
| flag `bound` | 0 | 0 |
| fitted share π̂, median [quartiles] | 0.60 [0.50, 0.95] | 0.04 [0.01, 0.12] |
| displacement π̂ − π°, median over bases | +0.004 [+0.001, +0.006] | +0.001 [+0.000, +0.001] |

| R: share of the silent-data gap that remains | Without the 14 between-mode fits (main) | With them |
|---|---|---|
| **main cell** | **0.92 [0.83, 0.98]**, 23 bases, 318 data sets | 0.87 [0.83, 0.94], 332 data sets |
| `U4a` flagged `one` / `upper` / `lower` | 1.01 [0.82, 1.06] / 0.91 [0.75, 0.97] / no base | the same |
| low / middle / high third by two-sided units | 0.87 / 0.93 / 0.93 | 0.85 / 0.90 / 0.91 |
| core, own rate | 0.93 [0.69, 0.99] | 0.95 [0.85, 1.00] |
| core, default rate | 0.62 [0.36, 0.82] | 0.64 [0.44, 0.75] |

How to read it.

- **R is near 1: the preset, more than the data, sets the fitted share.** The medians 0.60 and 0.04 of the same data sets
  differ because the presets differ. Do not read either as "the continuation in these landscapes".
- **The data are not wholly silent, and R cannot show where they spoke.** It reads each fit on its own branch. `U4a`'s prior
  weighs its two branches equally, yet 149 of 189 branch fits (79%) sit on "continuation". And 53 of 368 `U4b` fits (14%)
  went from a preset near 0 to a share above one half.
- More two-sided units do not lower R in the main cell. In the default arm more of the gap closes.
- 36 data sets are left out of every R because a fit lies near a threshold of the prior. R has no word and makes no row.
- For comparison only, the plain gap G is 0.53, and G divided by 0.4 is 1.33.
- **`U4a`'s preset sits beside the truth here** (−0.5 against about −0.53). Its good score is not evidence that it reads the
  data.

![Figure 4](fig_L2d_stage6/fig4_U4_share.png)

*Figure 4. `U4` against its silent-data reference. Source: TAB `l2d_s6_share.tsv`.*

*Sources: TAB `l2d_s6_share.tsv` (avg oracle, avg_core oracle, avg_core default; lit1-3; items `n_fits`, `R`,
`R_within_flag_of_U4a`, `R_in_thirds_of_n_both`, `displacement_median`, `datasets_*`, `plain_gap_G`,
`share_upper_among_branch`; saddle out and in); T̂: `l2d_s6_health.tsv` (`total_*`); quartiles of π̂ and the count 53:
this report, from `l2d_s6_fits.tsv` (`in_avg`, oracle, `share`).*

## 4. Everything beside the rows

### 4.1 Row U on every reading

Sentence codes (plan 6.4; put in the form's name and the row's own numbers m [lo, hi]):

- **S1** "No material difference. On accuracy `U0` stays. `U3` is within the tolerance at sides without data and at sides with
  data: it could be taken for another reason at no measured cost."
- **S2** "No material difference at sides without data: `U3` is within the tolerance there. Sides with data are within no
  tolerance band but show no material cost: the ratio is m [lo, hi]. On accuracy `U0` stays. `U3` could be taken for another
  reason at no measured cost at sides without data."
- **S3** "`U3` costs. On these simulations uncoupling at every major has a material price at sides with data. The other ratio:
  open." (For `U2` stage 4's wording holds: "uncoupling has a material price".)
- **S4** "Too little to tell. The pilot does not fix the cost of `U3` within the tolerance."
- **S5** "Too little to tell." (too few bases)

| Reading (data sets) | Form | Cu, word | Ci, word | bases Cu / Ci | Row in force, sentence | Row strict, sentence |
|---|---|---|---|---|---|---|
| main (368) | `U3` | 1.0243 [1.0153, 1.0394] none | 1.0168 [1.0004, 1.0247] open* | 23 / 23 | none, S2 | open, S4 |
|  | `U4a` | 1.0038 [0.9986, 1.0138] none* | 1.0009 [0.9941, 1.0192] none* | 23 / 23 | none, S1 | none, S1 |
|  | `U4b` | 1.0175 [1.0060, 1.0267] none | 1.0094 [0.9954, 1.0232] open* | 23 / 23 | none, S2 | open, S4 |
|  | `U2` | 1.0247 [1.0065, 1.0394] none | 1.0157 [1.0045, 1.0238] open* | 23 / 23 | none, S2 | open, S4 |
| default_arm (100) | `U3` | 1.0208 [1.0119, 1.0416] none | 1.0069 [1.0007, 1.0158] none* | 21 / 22 | none, S1 | none, S1 |
|  | `U4a` | 1.0051 [0.9997, 1.0099] none* | 1.0007 [0.9987, 1.0062] none* | 21 / 22 | none, S1 | none, S1 |
|  | `U4b` | 1.0107 [1.0038, 1.0200] none* | 1.0018 [0.9991, 1.0087] none* | 21 / 22 | none, S1 | none, S1 |
|  | `U2` | 1.0141 [1.0079, 1.0461] none* | 1.0059 [1.0016, 1.0139] none* | 21 / 22 | none, S1 | none, S1 |
| core_oracle (100) | `U3` | 1.0330 [1.0151, 1.0621] open | 1.0228 [1.0106, 1.0379] cost | 21 / 22 | cost, S3 | cost, S3 |
|  | `U4a` | 1.0028 [0.9997, 1.0210] none* | 1.0068 [0.9953, 1.0157] none* | 21 / 22 | none, S1 | none, S1 |
|  | `U4b` | 1.0192 [1.0036, 1.0619] open* | 1.0143 [1.0018, 1.0306] open* | 21 / 22 | open, S4 | open, S4 |
|  | `U2` | 1.0350 [1.0077, 1.0707] open | 1.0270 [1.0032, 1.0376] cost* | 21 / 22 | cost, S3 | cost, S3 |
| evt (100) | `U3` | 1.0314 [1.0033, 1.0432] none* | 1.0203 [0.9993, 1.0296] open* | 23 / 23 | none, S2 | open, S4 |
|  | `U4a` | 0.9989 [0.9939, 1.0209] none | 1.0024 [0.9850, 1.0210] open* | 23 / 23 | none, S2 | open, S4 |
|  | `U4b` | 1.0134 [0.9937, 1.0333] none | 1.0099 [1.0025, 1.0208] open* | 23 / 23 | none, S2 | open, S4 |
|  | `U2` | 1.0224 [1.0060, 1.0472] none* | 1.0224 [0.9993, 1.0383] open* | 23 / 23 | none, S2 | open, S4 |
| bkg (40) | `U3` | no value | no value | 0 / 0 | open, S5 | open, S5 |
|  | `U4a` | no value | no value | 0 / 0 | open, S5 | open, S5 |
|  | `U4b` | no value | no value | 0 / 0 | open, S5 | open, S5 |
|  | `U2` | no value | no value | 0 / 0 | open, S5 | open, S5 |
| iso (135) | `U3` | 1.0399 [1.0080, 1.0618] open | 1.0258 [0.9916, 1.0509] open | 21 / 21 | open, S4 | open, S4 |
|  | `U4a` | 1.0015 [0.9997, 1.0089] none* | 1.0009 [0.9890, 1.0194] none* | 21 / 21 | none, S1 | none, S1 |
|  | `U4b` | 1.0314 [1.0011, 1.0466] none* | 1.0053 [0.9933, 1.0354] open | 21 / 21 | none, S2 | open, S4 |
|  | `U2` | 1.0145 [1.0000, 1.0449] none* | 1.0044 [0.9935, 1.0439] open | 21 / 21 | none, S2 | open, S4 |
| chr (114) | `U3` | 1.0391 [1.0149, 1.0656] open | 1.0071 [0.9866, 1.0281] open | 14 / 16 | open, S4 | open, S4 |
|  | `U4a` | 1.0020 [0.9871, 1.0363] none | 1.0123 [0.9954, 1.0286] open* | 14 / 16 | none, S2 | open, S4 |
|  | `U4b` | 1.0371 [1.0034, 1.0527] open* | 1.0034 [0.9825, 1.0198] none* | 14 / 16 | open, S4 | open, S4 |
|  | `U2` | 1.0382 [1.0161, 1.0611] open | 1.0181 [0.9854, 1.0286] open | 14 / 16 | open, S4 | open, S4 |
| ctx (119) | `U3` | 1.0231 [1.0028, 1.0351] none* | 1.0104 [0.9868, 1.0389] open | 19 / 19 | none, S2 | open, S4 |
|  | `U4a` | 1.0054 [0.9979, 1.0149] none* | 0.9982 [0.9879, 1.0152] none* | 19 / 19 | none, S1 | none, S1 |
|  | `U4b` | 1.0163 [1.0014, 1.0295] none* | 1.0032 [0.9941, 1.0311] open | 19 / 19 | none, S2 | open, S4 |
|  | `U2` | 1.0199 [1.0053, 1.0296] none | 1.0026 [0.9927, 1.0261] open | 19 / 19 | none, S2 | open, S4 |
| lit1 (128) | `U3` | 1.0391 [1.0243, 1.0485] none* | 1.0150 [0.9743, 1.0193] open* | 8 / 8 | open, S5 | open, S5 |
|  | `U4a` | 1.0079 [0.9880, 1.0412] none | 0.9945 [0.9891, 1.0283] open | 8 / 8 | open, S5 | open, S5 |
|  | `U4b` | 1.0310 [1.0172, 1.0442] none | 1.0114 [0.9785, 1.0232] open* | 8 / 8 | open, S5 | open, S5 |
|  | `U2` | 1.0371 [1.0261, 1.0499] none* | 1.0149 [1.0046, 1.0238] open* | 8 / 8 | open, S5 | open, S5 |
| lit2 (112) | `U3` | 1.0039 [0.9982, 1.0233] none* | 1.0159 [0.9841, 1.0609] open* | 7 / 7 | open, S5 | open, S5 |
|  | `U4a` | 0.9988 [0.9944, 1.0159] none | 1.0138 [0.9946, 1.0192] none* | 7 / 7 | open, S5 | open, S5 |
|  | `U4b` | 1.0035 [0.9980, 1.0175] none* | 1.0034 [0.9744, 1.0468] open | 7 / 7 | open, S5 | open, S5 |
|  | `U2` | 1.0032 [1.0020, 1.0148] none* | 1.0157 [0.9836, 1.0592] open* | 7 / 7 | open, S5 | open, S5 |
| lit3 (128) | `U3` | 1.0268 [1.0013, 1.0926] open* | 1.0357 [1.0004, 1.0841] cost* | 8 / 8 | open, S5 | open, S5 |
|  | `U4a` | 1.0024 [0.9924, 1.0868] open | 1.0047 [0.9938, 1.0848] open | 8 / 8 | open, S5 | open, S5 |
|  | `U4b` | 1.0152 [0.9921, 1.0619] open | 1.0151 [0.9954, 1.0506] open* | 8 / 8 | open, S5 | open, S5 |
|  | `U2` | 1.0156 [0.9947, 1.0897] open | 1.0235 [0.9916, 1.0826] open | 8 / 8 | open, S5 | open, S5 |

- `core_oracle`: the core's 100 data sets, own rate. **Selection note:** the core and the extension were drawn by a fixed order
  that reads no fit outcome (stage 3's selection, `R/kn_l2d_pilot_select_Ver3.R`). Only the check set (15 data sets of the core,
  for the defect checks) was drawn among data sets whose stored default fits report convergence in both arms. The scoring uses
  every fit with status `ok`, converged or not.
- `bkg` has no base that meets the count rule, so stage 6 says nothing on the event-free backgrounds. Each single rate has 7
  or 8 bases, below the 10 needed.
- `hng` was not drawn.

*Sources: TAB `l2d_s6_rows.tsv` (common), `l2d_s6_words.tsv` (common, raw).*

### 4.2 The forms against each other

The first form's error over the second's, same tolerances, no row.

| Comparison | Cell | Cu | Ci |
|---|---|---|---|
| `U3` over `U2` | main | 1.0024 [1.0000, 1.0055] none* | 1.0002 [0.9970, 1.0016] none* |
| `U3` over `U2` | core, own rate | 1.0020 [0.9957, 1.0089] none* | 0.9975 [0.9943, 1.0008] none* |
| `U3` over `U2` | core, default rate | 1.0027 [0.9994, 1.0050] none* | 0.9997 [0.9993, 1.0006] none* |
| `U3` over `U2` | `evt` | 0.9999 [0.9973, 1.0070] none* | 1.0000 [0.9941, 1.0055] none |
| | main, at the hinge | 1.0019 [1.0008, 1.0061] none* | 0.9994 [0.9966, 1.0009] none* |
| | main, off the hinge | 1.0049 [0.9931, 1.0234] none | 1.0002 [0.9928, 1.0184] none* |
| `U4a` over `U3` | main | 0.9913 [0.9766, 0.9927] none | 0.9995 [0.9794, 1.0027] open* |
| `U4a` over `U3` | core, own rate | 0.9876 [0.9687, 0.9979] none* | 0.9960 [0.9746, 1.0053] open |
| `U4a` over `U3` | core, default rate | 0.9904 [0.9724, 0.9956] none* | 0.9990 [0.9906, 0.9996] none* |
| `U4a` over `U3` | `evt` | 0.9864 [0.9792, 1.0015] none* | 1.0006 [0.9825, 1.0047] none* |
| | main, at the hinge | 0.9902 [0.9743, 0.9964] none* | 0.9978 [0.9799, 1.0019] open* |
| | main, off the hinge | 0.9958 [0.9736, 1.0122] none | 0.9952 [0.9746, 1.0001] open* |
| `U4b` over `U4a` | main | 1.0072 [1.0014, 1.0181] none* | 1.0021 [0.9994, 1.0088] none* |
| `U4b` over `U4a` | core, own rate | 1.0101 [1.0013, 1.0190] none* | 1.0019 [0.9961, 1.0196] none* |
| `U4b` over `U4a` | core, default rate | 1.0024 [1.0014, 1.0093] none* | 1.0003 [1.0001, 1.0011] none* |
| `U4b` over `U4a` | `evt` | 1.0022 [1.0005, 1.0160] none* | 0.9996 [0.9874, 1.0233] open* |
| | main, at the hinge | 1.0082 [1.0025, 1.0181] none* | 1.0033 [0.9995, 1.0077] none* |
| | main, off the hinge | 1.0009 [0.9955, 1.0135] none* | 1.0084 [0.9993, 1.0158] none* |

- `U3` over `U2`: every word in the table is `none`. In the main reading the two are the same within 1%.
- `U4a` over `U3`: its error at sides without data is 0.9% lower, interval wholly below 1. This is consistent with the gain of keeping the
  coupling on landscapes that have it.
- `U4b` over `U4a`: 0.7% higher at sides without data, interval above 1.
- With 200,000 resamples two words of `U4b` over `U4a` change: Ci on the core at its own rate (to `open`) and Ci on `evt` (to `none`).

*Source: TAB `l2d_s6_words.tsv` (forms `U3:U2`, `U4a:U3`, `U4b:U4a`).*

### 4.3 Where a form can act: the splits of the main cell

| Units | one-sided units, bases | Ratio | `U3` | `U4a` | `U4b` | `U2` |
|---|---|---|---|---|---|---|
| at the hinge | 7012, 23 | Cu | 1.0253 [1.0121, 1.0546] open* | 1.0019 [0.9990, 1.0101] none* | 1.0193 [1.0056, 1.0525] open* | 1.0216 [1.0105, 1.0427] none |
|  |  | Ci | 1.0197 [1.0004, 1.0238] open* | 1.0072 [0.9970, 1.0197] none* | 1.0141 [0.9988, 1.0231] open* | 1.0203 [0.9998, 1.0289] open* |
| off the hinge | 1165, 21 | Cu | 1.0113 [0.9945, 1.0380] none | 1.0067 [0.9933, 1.0185] none | 1.0144 [0.9997, 1.0290] none* | 1.0222 [0.9987, 1.0292] none* |
|  |  | Ci | 1.0017 [0.9867, 1.0366] open | 1.0007 [0.9764, 1.0103] open* | 1.0010 [0.9894, 1.0452] open | 1.0034 [0.9836, 1.0167] none* |
| off, informed side a major | 554, 13 | Cu | 0.9839 [0.9428, 1.0147] open | 1.0010 [0.9627, 1.0181] none | 0.9954 [0.9607, 1.0109] none | 1.0045 [0.9858, 1.0253] none |
|  |  | Ci | 1.0004 [0.9896, 1.0183] none* | 1.0009 [0.9913, 1.0051] none | 1.0003 [0.9892, 1.0181] none* | 1.0005 [0.9945, 1.0167] none* |
| off, informed side not a major | 432, 13 | Cu | 1.0814 [1.0111, 1.1635] cost | 1.0218 [1.0122, 1.0588] open | 1.0535 [1.0110, 1.1037] cost | 1.0324 [1.0133, 1.0569] open |
|  |  | Ci | 1.0269 [0.9905, 1.0499] open | 1.0011 [0.9917, 1.0413] open | 1.0058 [0.9901, 1.0501] open | 1.0114 [0.9634, 1.0281] open |
| major is the reference | 1996, 23 | Cu | 1.0326 [1.0016, 1.0553] open* | 1.0119 [0.9997, 1.0375] none* | 1.0222 [1.0015, 1.0344] none* | 1.0300 [1.0001, 1.0490] none* |
|  |  | Ci | 1.0137 [1.0008, 1.0417] open* | 1.0121 [0.9946, 1.0417] open | 1.0138 [0.9959, 1.0437] open* | 1.0197 [0.9963, 1.0478] open* |
| other major | 6208, 23 | Cu | 1.0258 [1.0127, 1.0363] none | 0.9999 [0.9968, 1.0146] none* | 1.0174 [1.0075, 1.0279] none | 1.0216 [1.0045, 1.0336] none* |
|  |  | Ci | 1.0053 [0.9914, 1.0205] open* | 0.9960 [0.9908, 1.0011] none* | 1.0027 [0.9925, 1.0149] none | 1.0137 [0.9963, 1.0270] open* |
| distance from centre < 0.05 | 5088, 23 | Cu | 1.0209 [1.0093, 1.0552] open | 1.0014 [0.9983, 1.0077] none* | 1.0143 [1.0062, 1.0211] none | 1.0158 [1.0072, 1.0476] none* |
|  |  | Ci | 1.0182 [0.9993, 1.0242] open* | 1.0003 [0.9950, 1.0234] open* | 1.0126 [0.9968, 1.0380] open* | 1.0182 [0.9999, 1.0332] open* |
| 0.05 to 0.25 | 1372, 20 | Cu | 1.0335 [1.0192, 1.0966] open | 1.0089 [0.9966, 1.0210] none* | 1.0218 [1.0053, 1.0789] open | 1.0238 [1.0143, 1.0929] open |
|  |  | Ci | 1.0332 [1.0000, 1.0539] open* | 0.9965 [0.9864, 1.0120] none | 1.0282 [0.9968, 1.0484] open* | 1.0382 [0.9985, 1.0522] open* |
| 0.25 or more | 1693, 22 | Cu | 1.0273 [1.0028, 1.0516] open* | 1.0024 [0.9946, 1.0205] none | 1.0094 [0.9988, 1.0273] none* | 1.0048 [1.0015, 1.0386] none* |
|  |  | Ci | 1.0112 [0.9994, 1.0277] open* | 1.0021 [0.9986, 1.0272] open* | 1.0093 [1.0002, 1.0279] open* | 1.0103 [1.0006, 1.0152] none* |
| event mark: none | 6697, 23 | Cu | 1.0051 [1.0029, 1.0254] none* | 1.0013 [0.9963, 1.0096] none* | 1.0059 [1.0013, 1.0249] none* | 1.0091 [1.0032, 1.0215] none* |
|  |  | Ci | 0.9981 [0.9857, 1.0074] none | 0.9998 [0.9906, 1.0059] none | 1.0001 [0.9944, 1.0113] none | 1.0007 [0.9923, 1.0086] none |
| mark at informed side alone | 125, 5 | Cu | 0.9622 [0.4792, 0.9965] open* | 0.9848 [0.6698, 0.9957] open* | 0.9604 [0.4804, 0.9958] open* | 0.9769 [0.4708, 1.0120] open |
|  |  | Ci | 0.9582 [0.9424, 1.0000] open* | 0.9896 [0.9389, 1.0001] open* | 0.9623 [0.9419, 1.0000] open* | 0.9635 [0.9409, 1.0000] open* |
| mark at both sides | 1240, 17 | Cu | 1.0131 [0.9869, 1.0827] open | 1.0037 [0.9959, 1.0489] none* | 1.0150 [0.9999, 1.0454] none* | 1.0092 [0.9864, 1.0819] open |
|  |  | Ci | 1.0282 [0.9980, 1.0819] open* | 0.9995 [0.9912, 1.0554] open | 1.0038 [0.9981, 1.0420] open* | 1.0156 [0.9959, 1.0868] open* |
| missing step not seen elsewhere | 4219, 23 | Cu | 1.0226 [1.0069, 1.0326] none | 1.0000 [0.9958, 1.0155] none* | 1.0109 [0.9978, 1.0273] none* | 1.0186 [0.9963, 1.0258] none* |
|  |  | Ci | 1.0084 [0.9977, 1.0229] open* | 1.0008 [0.9983, 1.0194] none* | 1.0075 [0.9969, 1.0304] open* | 1.0074 [0.9922, 1.0242] open* |
| missing step seen at another major | 3677, 23 | Cu | 1.0270 [1.0184, 1.0362] none | 1.0023 [0.9993, 1.0165] none* | 1.0203 [1.0054, 1.0314] none | 1.0180 [1.0119, 1.0358] none |
|  |  | Ci | 1.0102 [1.0032, 1.0298] open* | 1.0017 [0.9855, 1.0299] open | 1.0082 [0.9991, 1.0298] open* | 1.0050 [0.9990, 1.0301] open* |
| simulator ABM-Karst | 6800, 23 | Cu | 1.0243 [1.0182, 1.0393] none | 1.0058 [0.9982, 1.0138] none* | 1.0249 [1.0013, 1.0267] none* | 1.0247 [1.0006, 1.0422] none* |
|  |  | Ci | 1.0159 [1.0004, 1.0247] open* | 1.0002 [0.9917, 1.0138] none | 1.0034 [0.9931, 1.0173] none* | 1.0120 [1.0008, 1.0161] none* |
| simulator ABM-alfak | 1404, 7 | Cu | 1.0251 [1.0131, 1.0552] open | 1.0208 [0.9985, 1.0723] open* | 1.0134 [1.0107, 1.0675] open | 1.0286 [1.0196, 1.0430] none |
|  |  | Ci | 1.0170 [0.9971, 1.0421] open* | 1.0397 [0.9922, 1.0926] open | 1.0156 [1.0018, 1.0417] open* | 1.0207 [0.9935, 1.0427] open |

- **Off the hinge, where `U3` differs from `U2` by design,** the overall word of Cu is `none` for all. Inside it the parts point
  apart. Beside a major `U3` is nearer the truth (0.984, `open`). Where the informed side is not a major it reads **`cost`**
  (1.081 [1.011, 1.164]), and so does `U4b` (1.054). These are 432 units in 13 bases, one split among many.
- Your case, the event mark at the informed side alone: medians below 1 for every form, but on 125 units in 5 bases.
- With 200,000 resamples `U4b`'s Cu at the hinge and `U2`'s Ci in the row "not seen elsewhere" both become `none`.
- **Not used:** the flag `crossed` (units with two majors on opposite sides of the missing step). A re-computation from the
  table differs in 763 of 13,171 units. The cause is supposed (a major without units is not in the table), not shown. No
  reading split by it is used in this report.

*Sources: TAB `l2d_s6_words.tsv`, `l2d_s6_cell.tsv` (`n_units`, `n_base` of Cu; units in bases with a value);
`log/L2D_6.14a.md` gap 4.*

### 4.4 The coupling itself

| Main cell, median over 23 bases | `U0` | `U2` | `U3` | `U4a` | `U4b` |
|---|---|---|---|---|---|
| fitted, log birth scale (`m2_g`) | −0.744 | −0.127 | −0.031 [−0.040, +0.011] | −0.614 [−0.704, −0.435] | −0.061 [−0.068, −0.010] |
| fitted, kernel term out (`m2_net`) | −0.703 | −0.103 | −0.040 [−0.056, −0.002] | −0.641 [−0.712, −0.479] | −0.075 [−0.112, −0.040] |
| fitted, raw (`m2_slope`) | −0.704 | −0.112 | −0.039 | −0.628 | −0.081 |
| fitted, partner of the truth (`m2_split`) | −0.690 | −0.151 | −0.057 | −0.622 | −0.083 |
| at the hinge, `m2_g` (3,937 units) | −0.710 | −0.015 | −0.029 | −0.607 | −0.053 |
| off the hinge, `m2_g` (269 units, 9 bases) | −0.900 | −0.771 | +0.082 | −0.698 | −0.025 |
| missing step not seen elsewhere, `m2_g` (2,291 units) | −0.721 | −0.163 | −0.049 [−0.097, −0.011] | −0.620 | −0.057 |
| correlation beside, pooled (`corr_g`) | −0.756 | −0.361 | −0.086 | −0.751 | −0.141 |

**True coupling** (`m3_split`, compared with `m2_split`): **−0.53 [−0.66, −0.32]**; as a plain slope −0.46 [−0.56, −0.20].

- **`U3` does what it is built to do:** near 0 at and off the hinge. A small negative rest remains among units whose missing
  step is not seen elsewhere.
- **`U2` still couples off the hinge** (−0.77), as its definition says.
- **`U4` follows −π̂ in order of size:** −0.61 beside a median share of 0.60 (`U4a`), −0.06 beside 0.04 (`U4b`). This
  compares medians, not fit by fit.
- The two predictions were made for the class that needs the flag `crossed`. As that flag is not used, all units and the
  whole class "not seen elsewhere" are shown.
- M2 and M3 are slopes. They leave out units whose informed side is a major. The truth off the hinge rests on 167 units in 5
  bases and is not quoted.

*Sources: TAB `l2d_s6_coupling.tsv` (avg, oracle, lit1-3; none, hinge, d1_class none), `l2d_s6_coupling_corr.tsv`; interval of
the truth from the row of `U0`.*

### 4.5 Your point: a karyotype without data put wrongly low next to an event

Stratum `evt` (oracle arm, all event marks): 881 units.

| | `U0` | `U3` | `U4a` | `U4b` | `U2` |
|---|---|---|---|---|---|
| share wrongly low | 2.2% | 3.0% | 2.2% | 3.0% | 3.0% |
| low under `U0` only / the form only / both / neither | | 1 / 8 / 18 / 854 | 1 / 1 / 18 / 861 | 1 / 8 / 18 / 854 | 1 / 8 / 18 / 854 |
| per-base difference (13 bases; with the 10-unit rule 21) | | 0 [0, 0] n.d. | 0 [0, 0] n.d. | 0 [0, 0] n.d. | 0 [0, 0] n.d. |

- At the hinge the counts are 1 / 8 / 3 / 706 for `U3`, `U4b` and `U2`; off the hinge no unit changes (15 of 163 low under
  every form), "too little to tell".
- Mark at the informed side alone: 93 units; 19 low under `U0`, 18 under each form. Mark at both sides: 788 units; 0 low under
  `U0`, 8 under `U3`, `U4b` and `U2`, 1 under `U4a`. Neither shows a difference that the rule resolves.
- On `avg` (1,507 such units) the pooled counts go the other way: 76 low under `U0`, 53 under `U3`, 72 under `U4a`, 63 under
  `U4b`, 62 under `U2`. No difference shown per base.
- So in this pilot separating gain from loss does not clearly remove the error you pointed at, nor add to it.

*Source: TAB `l2d_s6_evt.tsv` (evt and avg, oracle, lit1-3, raw, rules "20 units, 3 data sets" and "10 units", marks all,
informed, both; hinge all, at_hinge, off_hinge); sums this report.*

### 4.6 M4 to M7

| Main cell | `U0` | `U2` | `U3` | `U4a` | `U4b` |
|---|---|---|---|---|---|
| M4: error at the side without data over that of "level only" | 0.978 [0.968, 0.989] | 0.997 [0.995, 1.000] | 0.997 [0.994, 1.000] | 0.990 [0.982, 0.992] | 0.996 [0.990, 1.000] |
| Cu on M4's units (5,494) | 1 | 1.0293 `none` | 1.0285 `none` | 1.0031 `none` | 1.0201 `none` |
| M5: wrongly low / wrongly high there | 0.028 / 0.183 | 0.020 / 0.204 | 0.026 / 0.185 | 0.022 / 0.189 | 0.026 / 0.183 |
| M6: mean error, `chr`, favoured side informed (18 units, 7 bases) | −0.017 | −0.003 | +0.008 | −0.006 | +0.008 |
| M7: later karyotypes put wrongly low (1,177) | 0.054 | 0.052 | 0.057 | 0.055 | 0.057 |

M4 is where the cost comes from. `U0` borrows from the informed side and gains 2.2% on "level only". `U3`, `U2` and `U4b` borrow
almost nothing and gain about 0.3% to 0.4%. `U4a` keeps about half of the gain. With the kernel term out, the main cell's words
are the same (Cu 1.0243, 1.0038, 1.0175; Ci 1.0167, 1.0010, 1.0093). The interval key of M6 is not confirmed; no M6 interval
is quoted.

*Sources: TAB `l2d_s6_cell.tsv` (`ratio_raw`, `low_A0_raw`, `high_A0_raw`), `l2d_s6_words.tsv` (common_lev; net),
`l2d_s6_m6.tsv` (chr, primary, case a, A0, raw), `l2d_s6_m7.tsv` (class all).*

### 4.7 Package D's landscape scores

Sign words only, no tolerance (your Q2 of amendment 2). R_0 to R_2 are error ratios; the others are form minus `U0`; median over
bases (23; `r_large_obs` 22). **higher** and **lower** state the direction, not good or bad; compare with "better is".

| Score (better is) | `U3` | `U4a` | `U4b` | `U2` |
|---|---|---|---|---|
| `R_0` (lower) | 1.0044 [1.0008, 1.0137] **higher** | 1.0039 [1.0004, 1.0081] **higher** | 1.0047 [0.9997, 1.0119] n.d. | 1.0093 [1.0030, 1.0138] **higher** |
| `R_1` (lower) | 1.0068 [0.9995, 1.0145] n.d. | 1.0065 [1.0012, 1.0111] **higher** | 1.0044 [0.9997, 1.0119] n.d. | 1.0083 [0.9978, 1.0161] n.d. |
| `R_2` (lower) | 1.0031 [0.9980, 1.0167] n.d. | 1.0034 [1.0010, 1.0109] **higher** | 1.0037 [1.0011, 1.0091] **higher** | 1.0109 [1.0003, 1.0131] **higher** |
| `r_large_all` (higher) | -0.0063 [-0.0180, -0.0038] **lower** | +0.0005 [-0.0064, +0.0021] n.d. | -0.0076 [-0.0132, +0.0014] n.d. | -0.0045 [-0.0227, -0.0019] **lower** |
| `r_large_obs` (higher) | -0.0212 [-0.0285, -0.0019] **lower** | +0.0007 [-0.0172, +0.0017] n.d. | -0.0030 [-0.0276, +0.0027] n.d. | -0.0150 [-0.0269, -0.0029] **lower** |
| `r_large_unobs` (higher) | -0.0046 [-0.0150, +0.0001] n.d. | +0.0007 [-0.0061, +0.0050] n.d. | -0.0076 [-0.0167, +0.0013] n.d. | -0.0041 [-0.0232, -0.0005] **lower** |
| `r_large_event` (higher) | -0.0008 [-0.0099, +0.0038] n.d. | +0.0000 [-0.0061, +0.0020] n.d. | -0.0017 [-0.0065, +0.0056] n.d. | -0.0008 [-0.0111, +0.0020] n.d. |
| `r_small` (lower) | -0.0033 [-0.0115, +0.0064] n.d. | +0.0015 [-0.0178, +0.0143] n.d. | -0.0018 [-0.0086, +0.0137] n.d. | +0.0002 [-0.0200, +0.0040] n.d. |
| `det_auc` (higher) | -0.0014 [-0.0037, +0.0065] n.d. | +0.0012 [+0.0002, +0.0034] **higher** | -0.0001 [-0.0024, +0.0030] n.d. | -0.0016 [-0.0056, +0.0044] n.d. |
| `spearman_d0` (higher) | -0.0109 [-0.0133, -0.0020] **lower** | -0.0000 [-0.0020, +0.0058] n.d. | -0.0052 [-0.0123, -0.0003] **lower** | -0.0057 [-0.0120, -0.0014] **lower** |
| `spearman_d1` (higher) | -0.0242 [-0.0300, -0.0065] **lower** | +0.0015 [-0.0025, +0.0079] n.d. | -0.0138 [-0.0203, -0.0011] **lower** | -0.0102 [-0.0221, -0.0055] **lower** |
| `spearman_d2` (higher) | -0.0227 [-0.0301, -0.0056] **lower** | +0.0003 [-0.0049, +0.0065] n.d. | -0.0165 [-0.0200, -0.0025] **lower** | -0.0112 [-0.0272, -0.0047] **lower** |
| `rmse_d0` (lower) | +0.0008 [-0.0005, +0.0025] n.d. | +0.0003 [-0.0000, +0.0008] n.d. | +0.0007 [-0.0003, +0.0022] n.d. | +0.0014 [-0.0001, +0.0022] n.d. |
| `rmse_d1` (lower) | +0.0019 [-0.0004, +0.0029] n.d. | +0.0009 [-0.0003, +0.0044] n.d. | +0.0018 [-0.0004, +0.0032] n.d. | +0.0027 [-0.0002, +0.0032] n.d. |
| `rmse_d2` (lower) | +0.0009 [+0.0000, +0.0030] **higher** | +0.0013 [-0.0005, +0.0032] n.d. | +0.0015 [-0.0010, +0.0026] n.d. | +0.0024 [-0.0001, +0.0031] n.d. |
| `coverage95_d0` (near 0.95) | +0.0019 [-0.0050, +0.0074] n.d. | +0.0015 [-0.0056, +0.0042] n.d. | +0.0009 [-0.0044, +0.0075] n.d. | +0.0036 [-0.0056, +0.0043] n.d. |
| `coverage95_d1` (near 0.95) | -0.0003 [-0.0029, +0.0009] n.d. | +0.0007 [-0.0005, +0.0023] n.d. | -0.0001 [-0.0032, +0.0009] n.d. | -0.0006 [-0.0039, +0.0008] n.d. |
| `coverage95_d2` (near 0.95) | -0.0001 [-0.0034, +0.0010] n.d. | +0.0000 [-0.0007, +0.0019] n.d. | +0.0003 [-0.0009, +0.0015] n.d. | -0.0001 [-0.0018, +0.0009] n.d. |

- `U3`, `U4b` and `U2` rank karyotypes a little worse (rank correlations 0.005 to 0.024 lower), and `U3` and `U2` recover large
  steps a little less.
- `U4a` shows no loss in ranking or large steps. Its error ratios are 0.3% to 0.7% higher.
- With 200,000 resamples 27 of these sign words change, among them `U2`'s R_1 in the main cell (to `higher`).

*Sources: TAB `l2d_s6_sign.tsv` (reading main); `log/L2D_6.14a.md`.*

### 4.8 Row F on every reading

Every word is `none` and every `fail` numerator is 0 (stratum `hng` has no unit). The sentence is the one of 3.2. For
`default_arm` it goes on: "In the default arm the true-landscape forecast runs at the population's own rate and the two members
at 5e-5. The headroom here therefore holds the gap of the rate as well as of the landscape, the margin is wider than in the
main cell, and `none` is easier to reach." In this pilot the default arm's margin is 0.093, against 0.123 in the main cell, so
here it is narrower; the sentence is stage 4's wording.

| Reading | bases, `fail` denominator | Γ (margin) | `U3`: D [interval] | `U4a` | `U4b` | `U2` beside |
|---|---|---|---|---|---|---|
| main | 23, 909 | 1.233 (0.123) | -0.0003 [-0.0176, +0.0011] | +0.0005 [-0.0073, +0.0010] | -0.0004 [-0.0099, +0.0009] | -0.0009 [-0.0147, +0.0011] |
| default_arm | 22, 261 | 0.925 (0.093) | -0.0033 [-0.0095, +0.0090] | +0.0018 [-0.0022, +0.0059] | +0.0043 [-0.0025, +0.0099] | -0.0009 [-0.0053, +0.0050] |
| core_oracle | 22, 261 | 0.769 (0.077) | -0.0007 [-0.0087, +0.0027] | -0.0013 [-0.0048, +0.0008] | -0.0018 [-0.0076, +0.0009] | -0.0014 [-0.0091, +0.0015] |
| evt | 23, 297 | 1.347 (0.135) | -0.0010 [-0.0068, +0.0003] | -0.0005 [-0.0026, +0.0007] | -0.0006 [-0.0032, +0.0010] | +0.0003 [-0.0009, +0.0052] |
| bkg | 20, 93 | 0.695 (0.070) | +0.0000 [-0.0206, +0.0096] | +0.0001 [-0.0030, +0.0201] | +0.0001 [-0.0176, +0.0043] | +0.0002 [-0.0025, +0.0088] |
| iso | 23, 399 | 0.773 (0.077) | -0.0004 [-0.0117, +0.0002] | -0.0001 [-0.0105, +0.0011] | -0.0002 [-0.0044, +0.0002] | -0.0012 [-0.0046, +0.0000] |
| chr | 18, 243 | 1.220 (0.122) | -0.0001 [-0.0208, +0.0220] | +0.0030 [-0.0048, +0.0107] | +0.0011 [-0.0094, +0.0244] | +0.0006 [-0.0063, +0.0049] |
| ctx | 20, 267 | 1.145 (0.115) | -0.0036 [-0.0162, -0.0000] † | -0.0004 [-0.0084, +0.0028] | -0.0034 [-0.0142, -0.0000] † | -0.0061 [-0.0196, -0.0000] † |
| lit1 | 8, 384 | 1.287 (0.129) | +0.0028 [-0.0176, +0.0221] | +0.0086 [-0.0140, +0.0309] | -0.0012 [-0.0146, +0.0266] | -0.0082 [-0.0414, +0.0458] |
| lit2 | 7, 306 | 1.305 (0.131) | -0.0181 [-0.0342, +0.0045] | -0.0016 [-0.0187, +0.0009] | -0.0092 [-0.0214, +0.0199] | -0.0034 [-0.0203, +0.0077] |
| lit3 | 8, 219 | 0.856 (0.086) | -0.0001 [-0.0123, +0.0011] | +0.0002 [-0.0149, +0.0010] | -0.0002 [-0.0121, +0.0009] | +0.0004 [-0.0222, +0.0037] |
| h11 | 23, 303 | 0.449 (0.045) | -0.0018 [-0.0029, -0.0001] † | -0.0008 [-0.0015, -0.0001] † | -0.0012 [-0.0018, -0.0001] † | -0.0015 [-0.0023, -0.0001] † |
| h26 | 23, 303 | 1.167 (0.117) | -0.0017 [-0.0133, +0.0018] | +0.0001 [-0.0037, +0.0035] | -0.0012 [-0.0065, +0.0019] | -0.0014 [-0.0065, +0.0016] |
| h70 | 23, 303 | 1.546 (0.155) | -0.0001 [-0.0134, +0.0078] | +0.0006 [-0.0089, +0.0100] | -0.0002 [-0.0143, +0.0032] | -0.0000 [-0.0165, +0.0047] |

† stage F's label is `worse`: D's interval lies wholly below 0. The median D is at most 5.3% of the margin there; the lower interval end at most 17%. All other labels are
`no change`. Γ and the margin are from `U3`'s rows.

Paired differences in the main cell, first form minus second: `U3` − `U2` −0.0011 [−0.0032, +0.0020]; `U4a` − `U3` +0.0035
[+0.0001, +0.0088]; `U4b` − `U4a` −0.0012 [−0.0055, +0.0003].

**Position** (0 = neutral forecast, 1 = true landscape), main cell: `U0` −0.234 [−0.357, +0.022]; `U2` −0.238; `U3` −0.226;
`U4a` −0.214; `U4b` −0.226. Over all horizons no KARST forecast is resolved from the neutral one, and every median lies below it. At 11
days all lie clearly below it (−0.66 to −0.68). The choice of the form does not move this.

![Figure 3](fig_L2d_stage6/fig3_position.png)

*Figure 3. Each form's forecast between the neutral and the true-landscape forecast. Source: FC `l2d_s6_fc_position.tsv`.*

**Other forecast measures**, main cell (Wasserstein distance, angle, four win shares): no interval lies wholly on one side of 0
for any form. Rank correlation of the distance moved: `U3` −0.005 [−0.013, +0.001], `U4a` −0.001, `U4b` −0.004, `U2` −0.004,
none resolved; on the core at its own rate `U3` (−0.013 [−0.027, −0.002]) and `U4b` (−0.014 [−0.031, −0.001]) are lower.

**Map facts**, main cell, 309 of 368 pairs have maps. Median over data sets of the largest change of a map value:

| | inside the fit's domain | outside it, within the copy numbers seen | beyond the copy numbers seen |
|---|---|---|---|
| `U3` against `U0` | 0.064 | 0.084 | 0.088 |
| `U4a` against `U0` | 0.017 | 0.023 | 0.028 |
| `U4b` against `U0` | 0.050 | 0.062 | 0.064 |
| `U3` against `U2` | 0.039 (4% of the maps identical) | 0.048 | 0.045 |

*Sources: FC `l2d_s6_fc_rowF.tsv`, `l2d_s6_fc_diff.tsv` (log_score), `l2d_s6_fc_position.tsv`, `l2d_s6_fc_cells.tsv`,
`l2d_s6_fc_fig2d.tsv` (pair, all), `l2d_s6_fc_mapfacts.tsv` (`median_max_abs_in`, `_out_in`, `_out_out`).*

### 4.9 The second export (stop S-6d, your option A), beside only

It exists for 1,474 of 1,728 fits. 240 fits have no map, because no karyotype has enough cells. 14 failed one item of the rebuild
check (the inner gradient), taken as a limit of the check, as at S-6b.

| Form | `fail` numerator / denominator | D of the second export [interval] | Second export minus first [interval] |
|---|---|---|---|
| `U3` | 6 / 909 | -0.00029 [-0.0170, +0.0011] none | -0.000016 [-0.00042, +0.00005] |
| `U4a` | 3 / 909 | +0.00026 [-0.0095, +0.0013] none | +0.000031 [-0.00000, +0.00032] |
| `U4b` | 12 / 909 | -0.00045 [-0.0092, +0.0008] none | +0.000000 [-0.00033, +0.00025] |

The two rules differ only beyond the copy numbers seen, where the largest map change has a median of 0.020 (`U3`), 0.002 (`U4a`)
and 0.010 (`U4b`). The forecasts do not react. Package D two steps from the data: the change of the error is not resolved; the
rank correlation is lower by 0.001 (`U3`) or less.

*Sources: FC `l2d_s6_fc_rowF.tsv` (`U3xb`, `U4axb`, `U4bxb`, main), `l2d_s6_fc_diff.tsv`, `l2d_s6_fc_mapfacts.tsv` (versus fit),
`l2d_s6_fc_dscores_xb.tsv` (avg, oracle; the 23-base rows); `log/L2D_6.12b.md`, `log/L2D_6.12diag.md`,
`log/L2D_hpc_actual.md` (item 2 of the rebuild check).*

## 5. What drives each number

**The simulator.** The landscapes are smooth wave fields and patchy mixtures, with driver events. They tie a chromosome's loss to
its gain with a true coupling of about −0.53. On such a landscape, borrowing from the informed side is right on average, so a
form that gives it up should lose about 2% at sides without data (note 10.1; plan 4.2). `U3`, `U2` and `U4b` lose 1.7% to 2.5%.
The landscapes hold no general direction of gain against loss, so nothing about a direction can be read.

**The form.**
- `U3` close to `U2`: they differ by design at 14.5% of the one-sided units, and not at all where one major is the reference.
- `U4a` close to `U0`: both couple. Its preset sits beside the truth.
- `U4b` between them: mostly `U3` with a very small tie, and 14% of its fits go over to continuation.
- Ci of `U3`: separate coefficients also lose what two informed sides tell each other.
- D: maps change, but the log score hardly reacts, against a headroom of 1.2 nat per cell.

**The note's predictions, written before any fit, against what was found.**

| Quantity | Predicted (note 10.2) | Found | |
|---|---|---|---|
| Median first-step size, own rate / default | 0.033 / 0.020 | `U3` 0.033 / 0.019; `U4a` 0.031 / 0.020; `U4b` 0.033 / 0.020 | met |
| Flags of `U4a`: one / threshold / above | 35% / 10% / 55% | 36% / 8% / 55% | met |
| The same, core, default rate | 50% / 15% / 30 to 35% | 51% / 14% / 35% | met |
| Flags of `U4b`: one / above | 70% / 30% | 70% / 30% | met |
| Share on `U4a`'s continuation branch | 0.4 to 0.6 | 0.79 | **not met** |
| π̂ of `U4b`, median | about 0.02, range 0.005 to 0.08 | 0.04, quartiles 0.01 and 0.12 | higher than predicted |
| Displacement: `U4a` flag `one`; `U4b` | −0.1 to +0.1; 0 to +0.03 | +0.002 (this report); +0.001 | met |
| R | 0.80 to 1.02 | 0.92 | met |
| Cu of `U3` | 1.025 to 1.05, centre 1.03; `none`; higher | 1.0243 `none`, higher | word met; value just below the range |
| Cu of `U4a`; `U4b` | 0.99 to 1.04; 1.015 to 1.05 | 1.004; 1.017 | met |
| Ci of `U3`; `U4a`; `U4b` | 1.015 to 1.03; 0.995 to 1.03; 1.005 to 1.03 | 1.017; 1.001; 1.009 | met |
| Row U of each form | `none` | `none` | met |
| Failed fits | under 5% | 0 | met |

The ranges are wide, so "met" is weak support for the algebra. The failed one says that the note's rough estimate missed how far
these data lean to continuation. That is a finding about the algebra, not about the form.

*Sources: `l2d_s6_health.tsv` (`log_scale_trend_median`, exponentiated here; `total_median`), `l2d_s6_share.tsv`,
`l2d_s6_words.tsv`; displacement of flag `one`: median over fits, `l2d_s6_fits.tsv`.*

## 6. Checks, defects, re-computation

### 6.1 Checks before the pilot, and fit health

| Check | Result |
|---|---|
| Compiled library | equal to stage 2's (8 of 8 source items) |
| `U0` through the new code equals the stored fit | 30 of 30, all fields |
| `U2` through the new code equals stage 3's record | 30 of 30 |
| Gradient, judged fits | `U3` 28 of 29, `U4a` 29 of 29, `U4b` 28 of 29, `U2` 30 of 30, `U0` 29 of 30 |
| Laplace; structure | Laplace: all judged fits pass (29 of 29 for each new form); structure: 30 of 30 per form |
| Rebuild from the record | 150 fits, 147 judged, 0 failed |
| Lower objective from another start (stop at 5 of 15) | `U3` 2, `U4a` 1, `U4b` 3 of 15: no stop |
| One major: `U3` equals `U2` | 27 fits, 162 of 162 fields |

- **Stop S-6b.** One `U3` fit and one `U4b` fit failed the gradient check with "finite difference not stable". You accepted both
  as limits of the check, as you did in stage 3 for the one `U0` control that failed again here.
- **Caution for `U4`:** on stage C's landscapes this same start check (a lower objective from another start) failed at three places on 20 December.
- **Fit health.** 1,728 of 1,728 new fits have status `ok`; 0 failed. Main cell, optimiser did not report convergence: `U2` 65,
  `U3` 69, `U4a` 90, `U4b` 81 of 368. They stay in every count. Over all 576 rows: `U3` 106, `U4a` 129, `U4b` 121, stored `U0`
  134. One fit restarted (`U4a`). Fit time against `U0`: `U3` 0.86, `U4a` 0.99, `U4b` 0.99.

*Sources: `log/gate_l2d_s6_checks.txt`; TAB `l2d_s6_chk_judged_r2.tsv`, `l2d_s6_chk_modes_counts.tsv`, `l2d_s6_chk_r8.tsv`,
`l2d_s6_health.tsv`; all-row counts from `l2d_s6_fits.tsv` (`convergence`, `stored_convergence`, `restart`); `log/L2D_6.8.md`,
`log/L2D_6.10.md`. Stage C's sentence: given by the brief of this report; its results were not read.*

### 6.2 Checks of the scorer and the forecasts

- `U0`'s errors equal stage 1's on 471 data sets. 92 judged base values of `U2` equal stage 3's to 1e-10.
- **Item R** (the wrapper reproduces package E's forecast): 22 of 22 identical. **Probes:** 66 of 66 pass, and 66 of 66 for the
  second export. They ran on **22 check-set rows each, not 30**: 8 rows are not eligible, so 24 of 90 probe rows have no fit with
  a map.
- Item D (equal maps give equal forecasts): 43 of 43. Item S (our measures equal package E's): 5,184 of 5,184. Identity (a), (b),
  (c) (same default forecast, same settings, same karyotypes and start): 3,778, 3,402 and 3,458 asked, 0 failed.

*Sources: TAB `l2d_s6_checks.txt`; FC `checks.txt`, `l2d_s6_fc_identity.tsv`; `log/L2D_6.12b.md`, `log/L2D_6.13.md`.*

### 6.3 Defects found at run time and fixed

| Defect | Effect | After the fix |
|---|---|---|
| The export script called a function from a file it did not load | all 1,728 export tasks stopped at the start | 1,474 exports; the other 254 are section 4.9's |
| The forecast scorer used its library before loading it | every mode of the script stopped | all modes ran |
| The forecast unit task expected both arms for every data set; 376 have one | 376 of 476 tasks failed; the 100 finished records were set aside | 476 of 476, all made again |
| The comparison of the second export would have written an empty table | none: found by a test before it had run | 81 rows written |

The first fit-scoring array also stopped within 3 seconds, because the protocol hash file did not list ten sourced files. The
file was completed with your approval and the array passed. No result had been read when any of these was fixed, and no rule,
margin, seed or measure is in a changed line.

*Sources: `log/L2D_6.4.md` (Fix 6.12), `log/L2D_6.13fix.md`, `log/L2D_6.13.md`, `log/L2D_6.11.md`; "no result had been read": the
brief of this report, and for the third and fourth defects also `log/L2D_6.13fix.md`.*

### 6.4 The two independent re-computations: both AGREE

Another agent, other code. **Fits:** 243,950 base rows, 14,684 cells, 1,652 words, 192 rows, 1,386 sign words of package D, `U4`'s
flags, references, displacements and R; largest difference 4.3e-14. **Forecasts:** 735 cells, 105 rows F with sentences,
positions, map facts; no difference. Reservations:

1. The lost-unit counts are asserted, not independent: the unit table holds only units with a value under all five forms.
2. The seed key of the M6 intervals is not confirmed; other keys reproduce them as well.
3. `crossed` differs in 763 of 13,171 units (section 4.3).
4. Two identity counts, (a) and (c), and items R and D could not be derived from the tables.
5. Words that do not occur (`cost`, `help`, `open`, `fail` of row F; three of stage F's labels) are untested, with their
   sentences.
6. 19 fit words change with 200,000 resamples, none in the main reading; row F: 0.
7. The stored sentences of the fits carry stage 4's wording (50 of 192 differ from the plan's); this report uses the plan's.
8. A few readings that the documents leave open were settled by agreement with the stored tables: the thirds of R, the displacement
   medians, the event-mark level `none`, the default row of the rank correlation. The pooled value of a cell was changed to the
   note's text after a first difference.

*Sources: `log/L2D_6.14a.md`, `log/L2D_6.14b.md`.*

## 7. Compute used, and the price of the whole frame

### 7.1 Used against the estimate (99 CPU-hours; 165 with the second export)

| Item | CPU-h | Planned |
|---|---|---|
| Step 6.0, build, first array, checks, start check (a lower objective from another start), gradient probe | 3.9 | 7.6 |
| Pilot array, 1,638 fits | 44.4 | 31.0 (28.7 after the first array) |
| Scoring of the fits | 1.3 | 2.2 |
| Item R and probes | 2.2 | 3.6 |
| Forecasts, 1,728 runs | 44.6 | 45.3 |
| Forecast unit tasks: **failed first run** / rerun; tables | 4.8 / 3.6; 0.3 | 7.8 |
| **Without the second export** | **about 105** | **about 99** |
| Second export: exports 7.5 (first array 3.3 failed at the start; 254 of 1,728 tasks of the second array failed), probe about 1.6, forecasts 44.1, scores 1.1 | about 54 | about 63 |
| **Total** | **about 159** | **about 165** |

- The pilot array cost 55% more than its estimate. The plan's unit cost was 0.0189 CPU-h per fit; measured 0.0271.
- Failed or repeated runs named: the failed unit array (4.8); the first export array (stopped at the start, 3.3); the first
  fit-scoring array (20 tasks of 3 s, 0.02). Recorded since the first version: package D's scores on the second export, 1.1.

*Sources: `log/L2D_hpc_actual.md`, stage-6 lines, sum 152.1 before its last line, which adds the three arrays recorded since the
first version (3.31 + 0.02 + 1.13 CPU-h, sacct). Not there, from step logs: scoring 1.20 + 0.07 (`log/L2D_6.11.md`), probe
of the second export about 1.6 (`log/L2D_6.13.md`). Planned: plan 11.2; note 6.1 fact 6.*

### 7.2 A run on the whole frame, per form (gate question (a))

| CPU-h | `U3` | `U4a` | `U4b` | Unit cost and basis |
|---|---|---|---|---|
| Fits, 4,576 | 114 | 127 | 131 | 0.0271 per fit (44.41 / 1,638), split by the forms' own fit times: 0.0248, 0.0279, 0.0287 |
| Forecasts, 4,576 runs | 118 | 118 | 118 | 0.0258 per run (44.57 / 1,728) |
| Scoring of the fits | 3 | 3 | 3 | 1.27 / 1,728 per fit |
| Forecast unit tasks, 2,828 data sets | 22 | 22 | 22 | 3.62 / 476 per data set; paid once for any number of forms |
| Item R, probe, tables | 1 | 1 | 1 | 0.55 + 0.54 + 0.3 |
| **Total** | **about 258** | **about 272** | **about 275** | |
| Second export, if wanted | +131 | +131 | +131 | exports 11, forecasts 117, scores 3 (1.13 CPU-h measured on the pilot's rows, scaled) |
| If the pilot's 576 rows are not run again | about 228 | about 240 | about 244 | 4,000 rows |

Two forms (`U3` and `U4a`) about 507; three about 760. The plan's orientation was about 225 per form. The difference is the cost per fit:
at stage 4's 0.0181 CPU-h, `U3`'s fits would be 83 and its total about 227. Why the pilot's fits cost more is not known; `U3`'s own fit
time equals `U2`'s, and about 34 s per task lie outside the recorded fit time. Assumptions: frame rows cost what pilot rows cost (the control rate r1 was not in the pilot); no reruns; the
time outside the fit is equal for the three forms.

*Sources: `log/L2D_hpc_actual.md`; `l2d_s6_fits.tsv` (`seconds`: means 55.9, 66.7, 69.6 s on the 546 pilot rows); plan 9.1 and 14.
All prices: this report.*

## 8. Limits

1. **The landscapes.** True coupling about −0.53 in the main cell, a blend of two backgrounds; no general direction. Another coupling could
   give another answer; stage C is for that. Whether `U3` is right for cells is not tested.
2. **The frame needs `U0`'s success.** Stage 1 dropped 142 data sets whose default fit had failed. A form that fits where `U0` fails is
   not seen.
3. **A pilot of 476 data sets.** The main cell cannot place Ci of `U3` and `U4b` inside 2%.
4. **The rule came after `U2`'s values** on these data sets were seen (stages 3 and 4). It is reused unchanged; nothing was chosen anew.
5. **S-3's ruling carries row `none`** of `U3` and `U4b`; the strict reading is `open`.
6. **D1 as you decided it** leaves in the use of one copy step seen from its two ends (267 + 1,040 of 34,801 units). **D4 (a), the export
   of record,** infers a further gain from a gain beyond the copy numbers seen, and hides `U4`'s share there. The second export removes
   this and changes nothing measurable, but 254 fits lack it.
7. **p of `U4` as you set it** (0.5 and 0.1), with caution 4: where data are silent the answer is the prior's. Above a fitted total of
   0.0233 `U4a`'s prior has two modes (the band 0.0212 to 0.0283 is flagged `edge`), and 55% of its fits lie above the band (`lower`,
   `upper` and a few `saddle`).
8. **The common set of five forms** couples the rows (Q19). No unit was lost, so it did not matter here.
9. **Gradient control.** One `U0` control and two new fits failed a finite-difference check and were accepted.
10. **The core** (the first 100 of the 368 main data sets) was drawn by a fixed order that reads no fit outcome; it is not a
    selection by convergence. Only the check set (15 data sets of the core) was drawn among data sets whose stored default fits
    report convergence in both arms (section 4.1).
11. **Forecasts:** one engine; complete cases (909 of 1,104 units); development data reused; many cells and no correction for multiplicity;
    no noise floor.
12. **Development evidence, not confirmation.** Intervals are exploratory. With few bases an interval end can jump with the resample key
    (section 3.1).
13. Fitted standard deviations use a calibration made on `U0` fits.

**The four cautions in full** (amendment 3, section 2, word for word, without its revision marks; the section numbers inside the
text are those of the amendment).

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

## 9. Files

This report; `R/kn_l2d_s6_report_fig.R` (reads four summary tables); `report/fig_L2d_stage6/fig1_Cu_Ci`, `fig2_D_margin`, `fig3_position`,
`fig4_U4_share` (PDF and PNG); `log/L2D_6.16.md`.

## 10. Changes from the first version

Every change answers a point of `log/L2D_6.16_check.md`. No table value, word, row, count or verdict was changed beyond them.

1. D1: section 7.1: the three arrays recorded since the first version (3.31, 0.02, 1.13 CPU-h) are in; second export about 54 (was about 50); total about 159 (was about 155); the bullet names the failed arrays.
2. D2: the price of the second export is "about +131" (was +132): first page and 7.2; its scores are measured (3), not estimated (4).
3. D3: section 5, displacement of `U4a` flag `one`: +0.002 (was +0.003).
4. D4: section 4.8: after the quoted default-arm sentence, the remark that the default arm's margin (0.093) is narrower than the main cell's (0.123).
5. D5: section 4.1, key (check set) and section 8 item 10: the core is not chosen among converged fits; only the check set is.
6. D6: section 8 item 7: threshold 0.0233, band 0.0212 to 0.0283, 55% above the band (was "about 0.028").
7. D7: first page: the four short cautions are named "short form", with "None is a failure of a stage." and "On them a form that uncouples can show a cost."; section 8 holds the four cautions of amendment 3 section 2 word for word.
8. D8: section 6.1: Laplace 29 of 29 per new form; structure 30 of 30 per form.
9. Task 3: section 3.1 flag rewritten with the check's text (probability 0.0240 against 0.025; `higher` at 200,000 resamples with three seeds on both sets); the first page carries the same remark where it speaks of Ci of `U3` and `U2`.
10. Claims 1 to 4: first page ("`U4a` stays closest to `U0`, and it is the form that keeps coupling"; "On accuracy `U0` stays" only as the rule's quoted sentence; "no median D reaches 1% of the margin; the widest interval, `U3`'s, reaches 14%"); section 4.2 ("consistent with the gain of keeping the coupling").
11. Smaller points: footnote of 4.8 (in the cells marked there: "median D at most 5.3% of the margin; lower interval end at most 17%"); section 3.2 ("8 (data set, arm) cases per form, 24 forecast records per form"); "start check" glossed in 7.1 and 6.1.
12. Glosses added at first use and in the key: kernel term (and net), `h11`, `h26`, `h70`, `G-L2d-3a`, stage C, T̂, S-3.
13. Header: a line naming this version.
14. Third version: the first page's sentence on D and on `help` is limited to the main reading (`log/L2D_6.16_recheck.md`, point 4).
