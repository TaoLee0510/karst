# Does a chromosome trend with gains and losses apart make KARST's map better?

For Tao. Line UA, module M2, 29 December 2026. Author: UA_M2.10, which wrote none of the rules, code, scoring or recomputation. Version 2, by the main session: wording corrected after the number check by another agent; no number of a table changed. Development simulations only. Numbers from the score tables were put in by script.

## First page

**The question.** KARST's default pulls the fitness effect of every chromosome step toward one common trend per chromosome, the same line for a gain and for a loss. The new trend lets a gain and a loss of the same chromosome have trends of their own. Does this repair faults of the fitted map without new ones, and does it leave the forecast unharmed?

**Verdict: "does not pass".** The map fails its rule; the forecast keeps its rule. The rules were frozen before any value of this test was seen, and both parts were scored once and opened together.

- **Threshold:** the size from which a true fitness step counts as large in a data set (net growth rate per day).
- **Wrong sign:** a truly large step is fitted as beneficial although it is harmful, or the other way round.
- **Sign convention:** all differences are new trend minus default trend. Faults: below 0 is better. Forecast score: above 0 is better.
- **"Rate given"** is the missegregation rate told to the fit: the true one, or KARST's default 5e-5. The true rates of the landscapes are 1.1e-4, 4.9e-4 and 2.2e-3 (own) and 4.9e-4 (coupled).

**What got worse.** Five readings are broken. The bound for each: the whole 99.5% interval above 0 and a mean rise of more than 1 point.

- **Wrong signs, default rate given:** +6.5 [+1.7, +11.0] points on the own landscapes (32.0% → 38.6%) and +12.0 [+4.8, +19.2] on the coupled ones (62.0% → 74.0%). The medians rise by similar amounts.
- **Steps off by at least the threshold:** own landscapes +2.3 [+1.0, +3.8] at the true rate and +1.4 [+0.3, +2.6] at the default rate; coupled landscapes +1.3 [+0.4, +2.3] at the default rate. The two at the default rate are small: their medians are +1.0 and +0.8 point.

**What got better.** One reading, on the own landscapes with the true rate given: large steps fitted too low (where a driver event lies only on the side with cells), 27.0% → 23.1%, −3.93 [−9.33, −0.09] points. It falls by the rule, but only just: the upper end is −0.09. **The median is 0:** the gain comes from 4 of the 11 base landscapes, one of them by a single case; the others do not change. This helps a user who knows the missegregation rate.

**Not shown to rise.** Wrong signs with the true rate given, on both sets; whether they change is not known. On the coupled landscapes with the true rate given, the steps off by at least the threshold do go up, but by less than the 1 point the rule counts as a rise (+0.6 [+0.1, +1.1]). All guardrails hold, two of them just: failed fits are equal in number, which is the bound, and the one-step error in controls A is 1.0195 times the default's, the bound is 1.02.

**The map.** At least one of the three readings with a 98.3% interval had to fall; none of the ten was allowed to rise.

| Fault | Landscapes | Rate given | Bases / data sets / pairs | Default trend | New trend | Mean difference [99.5%], for a rise | 98.3% interval, for a fall | Median difference [95%] | Reading |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Large steps fitted too low | Own | true | 11 / 265 / 612 | 27.0% | 23.1% | −3.9 [−10.3, 0.0] | [−9.33, −0.09] | 0.0 [−8.3, 0.0] | **falls** |
| Large steps fitted too low | Own | default | 11 / 265 / 612 | 2.4% | 0.3% | −2.2 [−6.6, 0.0] | – | 0.0 [0.0, 0.0] | not shown to rise |
| Wrong sign on large steps | Own | true | 23 / 1,029 / 7,140 | 2.1% | 2.3% | +0.2 [−0.6, +1.1] | – | 0.0 [0.0, 0.0] | not shown to rise |
| Wrong sign on large steps | Own | default | 23 / 1,029 / 7,140 | 32.0% | 38.6% | +6.5 [+1.7, +11.0] | [+2.3, +10.4] | +6.8 [+4.4, +8.0] | **rises: broken** |
| Wrong sign on large steps | Coupled | true | 13 / 316 / 605 | 16.8% | 15.9% | −0.9 [−7.5, +5.0] | – | 0.0 [−3.3, +1.4] | not shown to rise |
| Wrong sign on large steps | Coupled | default | 13 / 316 / 605 | 62.0% | 74.0% | +12.0 [+4.8, +19.2] | [+5.9, +18.2] | +10.3 [+6.8, +18.8] | **rises: broken** |
| Steps off by at least the threshold | Own | true | 23 / 1,225 / 22,594 | 29.2% | 31.5% | +2.3 [+1.0, +3.8] | – | +1.8 [+0.6, +2.5] | **rises: broken** |
| Steps off by at least the threshold | Own | default | 23 / 1,225 / 22,594 | 45.9% | 47.3% | +1.4 [+0.3, +2.6] | – | +1.0 [+0.3, +1.6] | **rises: broken** |
| Steps off by at least the threshold | Coupled | true | 15 / 780 / 8,623 | 4.9% | 5.5% | +0.6 [+0.1, +1.1] | – | +0.5 [+0.2, +1.3] | not shown to rise |
| Steps off by at least the threshold | Coupled | default | 15 / 780 / 8,623 | 11.9% | 13.2% | +1.3 [+0.4, +2.3] | – | +0.8 [+0.2, +2.0] | **rises: broken** |

*Shares: percent of cases, mean over base landscapes. Differences in points. Source: S `m2_map.tsv`, rows by `point`, `fault`, `set`, `rate`; columns `n_bases` to `state`.*

**The forecast** (log score of the repaired forecast, once on each map; median over bases)

| Landscapes | Rate given | Bases / data sets | New minus default trend, nat per cell [95%] | Possible gain | Word | Rule |
| --- | --- | --- | --- | --- | --- | --- |
| Own | true | 23 / 755 | +0.0038 [−0.0003, +0.0065] | 0.747 | no difference | holds |
| Own | default | 23 / 755 | +0.0040 [−0.0052, +0.0113] | none exists | not decided | holds |
| Coupled | true | 15 / 1,011 | +0.0139 [+0.0068, +0.0158] | 0.680 | no difference | holds |
| Coupled | default | 15 / 1,011 | +0.0099 [+0.0036, +0.0212] | none exists | ahead | holds |

*Words: "no difference": the interval lies within 10% of the possible gain, even where it does not hold 0; "ahead": the interval lies above 0, how much is not shown; "not decided": not known. Possible gain: true landscape minus the forecast with the default trend. Rule: at the true rate the word is neither "worse" nor "behind"; at the default rate the interval is not wholly below 0. Source: S `m2_fc.tsv`, rows `kind` = log_score; columns `D`, `lo`, `hi`, `gamma`, `word`, `state`.*

**Known limits**

- A new form that changes nothing would also pass the forecast's line. Keeping it shows no harm, not a benefit.
- The mean for "large steps fitted too low" hangs on few base landscapes, and its line was not written blind: earlier measurements of this fault were known.
- Development data only: all these landscapes had been used before.
- A first scoring attempt was stopped before any value of the new trend was seen, because a checking program was faulty. One line of that check was repaired and re-checked by another agent, and everything was run again under a new label.

![The readings of the map](fig_UA_M2/fig1_map_readings_Ver2.png)

## 1. How to read the numbers

- **Case (pair):** one chromosome of a frequent karyotype where the neighbour with one copy more has cells in the data and the one with one copy less has none, or the other way round.
- **Large steps fitted too low:** too low by at least the threshold, counted where a driver event lies only on the side with cells. This does not occur on the coupled landscapes. **Wrong sign:** counted among truly large steps. **Steps off by at least the threshold:** too low or too high, among all cases.
- **Base landscape:** one simulated landscape, used for many data sets. A base counts with at least 20 cases from at least 3 data sets. Its value is the pooled share of its cases; tables give the mean over bases. Fewer than 6 bases: no interval.
- **Intervals:** 10,000 resamples of whole bases. The rule uses 98.3% where three readings could show a fall and 99.5% where ten could show a rise. The forecast's rule uses 95%. The other 95% intervals carry no rule and no correction for the many rows; guardrails have no interval.
- **Own landscapes:** the study's landscapes with a driver event. **Coupled:** built at five strengths of coupling between the effects of gaining and losing a copy. **Controls A and B:** own landscapes without a driver event, on two backgrounds.
- **Repaired forecast:** the one verified on development data on 27 December: the model's own growth level, every starting cell takes part. **Neutral:** all karyotypes equally fit. **Default KARST:** the package's own forecast.
- **Words for the forecast,** against the possible gain (true landscape minus the forecast compared against): *better* / *worse*: interval wholly above / below 0 and the value itself more than 10% of the possible gain; *ahead* / *behind*: the same, size not shown; *no difference*: interval within 10% of the possible gain, even where it does not hold 0; *not decided*: not known. At the default rate, and against the true landscape, only ahead, behind and not decided can come up.

## 2. The map by landscape and missegregation rate

![Share of cases with a fault by missegregation rate](fig_UA_M2/fig2_map_by_rate.png)

Cells: default trend → new trend; mean difference in points [95%]; median difference.

**By true missegregation rate**

| Fault, landscapes, true rate | Bases / data sets / pairs | True rate given | Default rate given |
| --- | --- | --- | --- |
| Too low next to an event, own, 1.1e-4 | 5 / 169 / 436 | 7.3% → 0.3%; −7.0; median −1.0 | 4.7% → 0.0%; −4.7; median 0.0 |
| Too low next to an event, own, 4.9e-4 | 4 / 77 / 119 | 18.5% → 16.4%; −2.1; median 0.0 | 0.0% → 0.0%; 0.0; median 0.0 |
| Too low next to an event, own, 2.2e-3 | 2 / 19 / 57 | 93.4% → 93.4%; 0.0; median 0.0 | 1.5% → 1.5%; 0.0; median 0.0 |
| Wrong sign, own, 1.1e-4 | 8 / 494 / 2,347 | 3.2% → 3.0%; −0.2 [−1.1, +0.7]; median 0.0 | 8.6% → 12.1%; +3.5 [+1.0, +6.1]; median +2.7 |
| Wrong sign, own, 4.9e-4 | 7 / 357 / 2,515 | 3.1% → 3.9%; +0.8 [−0.5, +2.5]; median +0.4 | 27.8% → 37.9%; +10.1 [+4.5, +16.0]; median +8.0 |
| Wrong sign, own, 2.2e-3 | 8 / 178 / 2,278 | 0.2% → 0.3%; +0.1 [0.0, +0.3]; median 0.0 | 59.1% → 65.6%; +6.4 [−1.1, +12.3]; median +7.5 |
| Wrong sign, coupled, 4.9e-4 | 13 / 316 / 605 | 16.8% → 15.9%; −0.9 [−5.5, +3.4]; median 0.0 | 62.0% → 74.0%; +12.0 [+7.1, +17.1]; median +10.3 |
| Off by the threshold, own, 1.1e-4 | 8 / 587 / 13,669 | 9.5% → 10.2%; +0.7 [+0.1, +1.5]; median +0.4 | 13.3% → 15.0%; +1.8 [+0.8, +2.8]; median +1.2 |
| Off by the threshold, own, 4.9e-4 | 7 / 405 / 5,929 | 24.5% → 27.2%; +2.7 [+1.7, +3.8]; median +2.2 | 47.9% → 50.9%; +2.9 [+1.6, +4.4]; median +1.9 |
| Off by the threshold, own, 2.2e-3 | 8 / 233 / 2,996 | 53.0% → 56.4%; +3.4 [+1.3, +5.8]; median +2.4 | 76.6% → 76.3%; −0.3 [−1.2, +0.4]; median +0.1 |
| Off by the threshold, coupled, 4.9e-4 | 15 / 780 / 8,623 | 4.9% → 5.5%; +0.6 [+0.3, +1.0]; median +0.5 | 11.9% → 13.2%; +1.3 [+0.6, +2.0]; median +0.8 |

**By class of landscape (own)**

| Fault, class | Bases / data sets / pairs | True rate given | Default rate given |
| --- | --- | --- | --- |
| Too low next to an event, whole-chromosome event | 4 / 68 / 187 | 9.6% → 0.0%; −9.6; median −6.8 | 8.4% → 0.0%; −8.4; median −6.8 |
| Too low next to an event, context-dependent event | 6 / 86 / 239 | 6.0% → 0.0%; −6.0 [−10.8, −1.2]; median −3.5 | 1.7% → 0.0%; −1.7 [−5.1, 0.0]; median 0.0 |
| Too low next to an event, isolated-karyotype event | 2 / 17 / 55 | 95.5% → 95.5%; 0.0; median 0.0 | 0.0% → 0.0%; 0.0; median 0.0 |
| Wrong sign, whole-chromosome event | 12 / 227 / 819 | 2.7% → 5.3%; +2.6 [+0.3, +5.6]; median +0.3 | 20.8% → 34.2%; +13.5 [+5.5, +21.9]; median +14.0 |
| Wrong sign, context-dependent event | 13 / 288 / 1,961 | 6.1% → 4.6%; −1.5 [−3.4, +0.2]; median 0.0 | 28.2% → 36.6%; +8.4 [+1.0, +16.8]; median +5.3 |
| Wrong sign, isolated-karyotype event | 22 / 444 / 4,224 | 0.4% → 0.6%; +0.1 [−0.1, +0.4]; median 0.0 | 27.7% → 31.4%; +3.7 [+0.5, +6.5]; median +3.6 |
| Off by the threshold, whole-chromosome event | 17 / 329 / 6,379 | 6.0% → 7.4%; +1.4 [+0.4, +2.6]; median +0.3 | 17.8% → 20.8%; +2.9 [+1.7, +4.2]; median +2.0 |
| Off by the threshold, context-dependent event | 18 / 368 / 7,605 | 22.6% → 24.4%; +1.8 [+0.5, +3.8]; median +0.6 | 33.4% → 35.3%; +1.8 [+0.8, +3.1]; median +0.7 |
| Off by the threshold, isolated-karyotype event | 23 / 495 / 8,538 | 30.5% → 33.0%; +2.4 [+1.2, +3.9]; median +1.3 | 53.9% → 54.9%; +1.0 [+0.2, +1.9]; median +0.3 |

**By coupling strength (coupled, true rate 4.9e-4): steps off by at least the threshold**

| Coupling | Bases / data sets / pairs | True rate given | Default rate given |
| --- | --- | --- | --- |
| Strongest | 11 / 80 / 770 | 15.5% → 16.7%; +1.2 [−2.1, +3.6]; median +2.9 | 24.3% → 30.2%; +5.9 [+2.7, +8.9]; median +8.0 |
| −0.50 | 13 / 126 / 1,186 | 6.5% → 8.1%; +1.6 [+0.7, +2.6]; median +1.2 | 17.9% → 20.0%; +2.1 [+1.0, +3.3]; median +1.2 |
| −0.25 | 15 / 171 / 1,762 | 4.6% → 5.2%; +0.5 [−0.2, +1.4]; median 0.0 | 13.6% → 15.1%; +1.6 [+0.5, +2.6]; median +2.0 |
| 0 | 15 / 182 / 2,168 | 4.3% → 4.7%; +0.4 [−0.1, +1.1]; median 0.0 | 10.7% → 11.3%; +0.6 [−0.4, +1.6]; median +0.4 |
| +0.25 | 15 / 204 / 2,688 | 3.3% → 3.6%; +0.2 [−0.4, +0.9]; median 0.0 | 9.3% → 9.1%; −0.2 [−1.2, +0.5]; median 0.0 |

**Too low and too high apart** (all cases)

| Landscapes, direction | Bases / data sets / pairs | True rate given | Default rate given |
| --- | --- | --- | --- |
| Own, too low | 23 / 1,225 / 22,594 | 7.2% → 7.3%; +0.1 [−0.3, +0.5]; median 0.0 | 0.6% → 0.6%; 0.0 [−0.1, 0.0]; median 0.0 |
| Own, too high | 23 / 1,225 / 22,594 | 22.0% → 24.1%; +2.2 [+1.2, +3.3]; median +1.1 | 45.3% → 46.7%; +1.5 [+0.6, +2.3]; median +1.0 |
| Coupled, too low | 15 / 780 / 8,623 | 0.3% → 0.0%; −0.2 [−0.4, −0.1]; median 0.0 | 0.0% → 0.0%; 0.0 [−0.1, 0.0]; median 0.0 |
| Coupled, too high | 15 / 780 / 8,623 | 4.6% → 5.4%; +0.8 [+0.4, +1.2]; median +0.7 | 11.9% → 13.2%; +1.3 [+0.6, +2.0]; median +0.8 |

*Source: S `m2_map_by.tsv`, rows by `fault`, `set`, `by` (true_rate, class, coupling, direction), `level`; columns `n_bases` to `diff_median`.*

- **Wrong signs, default rate given:** on the own landscapes the interval lies above 0 at 1.1e-4 and at 4.9e-4, and for each of the three classes. At 2.2e-3 the mean is up as well, but the interval holds 0: not known. The largest rise by rate is at 4.9e-4, by class at the whole-chromosome event.
- **Wrong signs, true rate given:** no rise is shown over all own landscapes, but one class differs: whole-chromosome event, +2.6 [+0.3, +5.6], median +0.3.
- **Steps off by the threshold, own landscapes:** up at every true rate, except at 2.2e-3 with the default rate given, where no change is shown and the share is already 77%.
- **Large steps fitted too low:** the fall sits in three bases at 1.1e-4 and in one at 4.9e-4. Most of these rows have fewer than 6 bases: they describe, they show nothing. At 2.2e-3, where the fault is by far the most frequent (2 bases), nothing changes. By class, in the bases with enough cases: for the whole-chromosome (4 bases) and the context-dependent event (6) none of these cases is left; for the isolated-karyotype event (2) none is repaired. With the default rate given the fault is rare under both trends.
- **Direction:** the rise is one of steps fitted too **high**, on both sets and at both rates given. The share fitted too low falls slightly on the coupled landscapes with the true rate given (−0.2 [−0.4, −0.1]); elsewhere no change of it is shown.
- **By coupling:** with the default rate given the rise is largest at the strongest coupling; at 0 and +0.25 none is shown. With the true rate given only −0.50 has an interval above 0.
- **Wrong signs by coupling:** not known. At most one base has enough cases at any strength.

## 3. Cases repaired and cases newly wrong

| Landscapes | Fault | Pairs | True rate given | Default rate given |
| --- | --- | --- | --- | --- |
| Own | Large steps fitted too low | 702 | 144 → 104; 40 repaired, 0 new | 25 → 2; 23 repaired, 0 new |
| Own | Wrong sign on large steps | 7,140 | 175 → 184; 65 repaired, 74 new | 2,330 → 2,834; 209 repaired, 713 new |
| Own | Steps off by at least the threshold | 22,594 | 4,226 → 4,525; 277 repaired, 576 new | 6,913 → 7,299; 207 repaired, 593 new |
| Coupled | Wrong sign on large steps | 631 | 88 → 85; 26 repaired, 23 new | 369 → 452; 21 repaired, 104 new |
| Coupled | Steps off by at least the threshold | 8,623 | 371 → 417; 33 repaired, 79 new | 912 → 1,001; 46 repaired, 135 new |

*Controls: table B4. Counts over all cases of a set. Bases with many cases weigh more here, so no rule and no interval rests on them; cases of bases too small for section 2 are included. Source: S `m2_changes.tsv`, columns `n_pairs`, `n_fault_default`, `n_fault_g3`, `n_repaired`, `n_new`.*

- **Too low next to an event** is the only fault with repairs and no newly wrong case, at both rates given.
- **Wrong signs, default rate given:** the new trend repairs some and makes several times as many new ones, on both main sets.

## 4. Guardrails and controls

Each value is a point value with no interval: the median over bases (fit health: over data sets or fits). True rate given.

| Guardrail | Bound | Own | Coupled |
| --- | --- | --- | --- |
| Error of the fitted fitness, new / default, karyotypes in the data | at most 1.02 | 1.0044 (margin 0.0156) | 1.0009 (margin 0.0191) |
| The same, one step from the data | at most 1.02 | 1.0088 (margin 0.0112) | 1.0080 (margin 0.0120) |
| The same, two steps | at most 1.02 | 1.0097 (margin 0.0103) | 1.0108 (margin 0.0092) |
| Rank correlation with the truth, in the data | at least −0.01 | −0.0043 (margin 0.0057) | +0.0078 (margin 0.0178) |
| Coverage of the 95% intervals, in the data | at least −0.02 | −0.0019 (margin 0.0181) | +0.0059 (margin 0.0259) |
| The same, one step | at least −0.02 | −0.0008 (margin 0.0192) | −0.0093 (margin 0.0107) |
| The same, two steps | at least −0.02 | −0.0008 (margin 0.0192) | −0.0146 (margin 0.0054) |
| 11-day interval: error, new / default, in the data | at most 1.02 | 1.0034 (margin 0.0166) | 1.0011 (margin 0.0189) |
| The same, one step | at most 1.02 | 1.0085 (margin 0.0115) | 1.0033 (margin 0.0167) |
| The same, two steps | at most 1.02 | 1.0053 (margin 0.0147) | 1.0042 (margin 0.0158) |
| 11-day interval: sign accuracy, one step | at least −0.01 | −0.0002 (margin 0.0098) | +0.0108 (margin 0.0208) |
| Failed fits, new minus default | at most 0 | 0 (margin 0) | 0 (margin 0) |
| Share of fits that stopped without full convergence (code 1) | at most +0.05 | −0.0433 (margin 0.0933) | −0.0383 (margin 0.0883) |
| Fitting time, new / default (timed in different runs) | at most 2 | 0.89 (margin 1.11) | 0.89 (margin 1.11) |

| Guardrail | Bound | Controls A | Controls B |
| --- | --- | --- | --- |
| One-step error relative to zero, new / default | at most 1.02 | 1.0195 (margin 0.0005) | 0.9989 (margin 0.0211) |
| Share of steps called large, new minus default | at most +0.01 | 0.0000 (margin 0.0100) | −0.0012 (margin 0.0112) |

*Differences are new minus default. Bases: 23, 15, 11, 12. Source: S `m2_guardrails.tsv`, rows `role` = rule; columns `value`, `bound`, `state`; margin = distance to the bound.*

- **Every guardrail holds.** Failed fits are equal in number, so that margin is 0. Of the others the narrowest is the one-step error in controls A: margin 0.0005 of the 0.02 allowed. Next are the coverage at two steps and the error at two steps, both on the coupled landscapes, with about a quarter and about half of the allowed change left.
- **With the true rate given, all error ratios on the two main sets are slightly above 1:** the new trend is nowhere shown to make the fitted fitness more accurate there.
- **With the default rate given** (beside, no rule) the same bounds would hold too, again with a one-step error of 1.0195 in controls A.
- **Faults in the controls** (beside, no rule; table B3): steps off by the threshold go up in both controls at both rates given, most in controls A with the default rate given: +6.5 [+2.8, +10.1] points. Wrong signs: controls A have only 4 bases, so no interval; in controls B no change is shown.

## 5. The forecast

![The forecast on the new trend against the default trend](fig_UA_M2/fig3_forecast_Ver2.png)

All tables: log score, new minus default trend, nat per cell, median over bases [95%]. A score is one data set on one forecast day.

**Own landscapes by class and true missegregation rate**

| Class, true rate | Bases / scores | True rate given | Default rate given |
| --- | --- | --- | --- |
| Whole-chromosome event, 1.1e-4 | 8 / 363 | +0.0251 [−0.0764, +0.1365] not decided | +0.0066 [−0.0077, +0.0136] not decided |
| Whole-chromosome event, 4.9e-4 | 7 / 195 | +0.0040 [−0.0017, +0.0080] no difference | −0.0043 [−0.0078, +0.0092] not decided |
| Whole-chromosome event, 2.2e-3 | 6 / 93 | +0.0001 [−0.0144, +0.0025] not decided | 0.0000 [−0.0015, +0.0037] not decided |
| Context-dependent event, 1.1e-4 | 8 / 360 | −0.0050 [−0.0216, +0.0567] no difference | +0.0043 [−0.0342, +0.0794] not decided |
| Context-dependent event, 4.9e-4 | 7 / 192 | +0.0046 [−0.0157, +0.0253] no difference | −0.0064 [−0.0294, +0.0396] not decided |
| Context-dependent event, 2.2e-3 | 7 / 138 | +0.0027 [0.0000, +0.0033] no difference | +0.0003 [0.0000, +0.0009] ahead |
| Isolated-karyotype event, 1.1e-4 | 8 / 366 | +0.0104 [−0.0194, +0.1416] not decided | +0.0196 [+0.0025, +0.1146] ahead |
| Isolated-karyotype event, 4.9e-4 | 7 / 198 | −0.0002 [−0.0068, +0.0138] no difference | +0.0116 [−0.0127, +0.0717] not decided |
| Isolated-karyotype event, 2.2e-3 | 8 / 360 | +0.0029 [−0.0091, +0.0091] no difference | +0.0046 [−0.0514, +0.0197] not decided |

**Coupled landscapes (true rate 4.9e-4) by coupling strength**

| Coupling | Bases / scores | True rate given | Default rate given |
| --- | --- | --- | --- |
| Strongest | 15 / 421 | −0.0043 [−0.0060, +0.0010] no difference | −0.0025 [−0.0066, −0.0010] behind |
| −0.50 | 15 / 576 | −0.0010 [−0.0071, +0.0037] no difference | +0.0002 [−0.0027, +0.0042] not decided |
| −0.25 | 15 / 645 | +0.0038 [+0.0018, +0.0230] no difference | +0.0046 [−0.0013, +0.0076] not decided |
| 0 | 15 / 678 | +0.0164 [+0.0047, +0.0539] no difference | +0.0100 [−0.0007, +0.0164] not decided |
| +0.25 | 15 / 690 | +0.0337 [+0.0174, +0.0436] no difference | +0.0221 [+0.0161, +0.0716] ahead |

*Source: S `m2_fc_by.tsv`, rows `measure` = log_score, by `by` and `level`; columns `value`, `lo`, `hi`, `word`. No rule for these rows.*

- **Own landscapes:** over all classes, the word is "no difference" at each true rate when the fit is given the true rate, and "not decided" at each when it is given the default rate (table B2). By class the new trend is "ahead" in two cells, both with the default rate given: context-dependent event at 2.2e-3 and isolated-karyotype event at 1.1e-4.
- **Coupled landscapes:** the new trend scores slightly higher overall, about 2% of the possible gain at the true rate. By the value the difference grows from the strongest coupling to +0.25. With the default rate given it is behind at the strongest coupling, by 0.0025 nat per cell, and ahead at +0.25. With and without a driver event apart: table B1.
- **By forecast day** (table B2): no difference on any day with the true rate given. With the default rate given the new trend is ahead on day 70 on the own landscapes and on all three days on the coupled ones; these medians stay below 0.02 nat per cell.
- **Controls** (same source as the first page): A +0.0002 [−0.0345, +0.0160] at the true rate, −0.0017 [−0.0429, +0.0128] at the default rate; B −0.0005 [−0.0058, +0.0288] and +0.0043 [−0.0017, +0.0154]. True rate: no difference; default rate: not known.

**Where both forecasts stand**

| Repaired forecast against | Rate given | Own, default trend | Own, new trend | Coupled, default trend | Coupled, new trend |
| --- | --- | --- | --- | --- | --- |
| neutral | true | +0.092 [+0.027, +0.223] better | +0.067 [+0.024, +0.263] ahead | −0.087 [−0.194, −0.065] worse | −0.081 [−0.170, −0.044] worse |
| neutral | default | −0.051 [−0.105, −0.004] behind | −0.035 [−0.084, 0.000] not decided | −0.076 [−0.140, −0.060] behind | −0.066 [−0.131, −0.044] behind |
| default KARST | true | +0.377 [+0.301, +0.404] better | +0.374 [+0.307, +0.435] better | +0.457 [+0.408, +0.560] better | +0.493 [+0.407, +0.567] better |
| default KARST | default | +0.391 [+0.360, +0.465] ahead | +0.389 [+0.332, +0.545] ahead | +0.469 [+0.428, +0.552] ahead | +0.513 [+0.430, +0.606] ahead |
| the true landscape | true | −0.747 [−1.149, −0.614] behind | −0.749 [−1.145, −0.631] behind | −0.680 [−0.779, −0.536] behind | −0.678 [−0.959, −0.480] behind |

*Source: S `m2_fc_by.tsv`, `by` = all, `arm` and `ref`. At the default rate no forecast with the true landscape exists.*

- **Against default KARST** the repaired forecast keeps its gain on either map. **Against the true landscape** nearly all of the distance is left with either trend.
- **Against neutral** two words differ between the trends on the own landscapes: at the true rate "better" with the default trend, "ahead" with the new one; at the default rate "behind" with the default trend, "not decided" with the new one. The values lie close together; no test compares the words. On the coupled landscapes both stay below neutral.

**Selection signal and error at frequent karyotypes**

| Landscapes | Rate given | Selection signal, default trend | New trend | Difference [95%] | Error at frequent karyotypes, default trend | New trend |
| --- | --- | --- | --- | --- | --- | --- |
| Own | true | 0.721 | 0.718 | −0.0026 [−0.0070, +0.0020] | 0.0559 | 0.0572 |
| Own | default | 0.472 | 0.473 | +0.0011 [−0.0112, +0.0158] | 0.0456 | 0.0445 |
| Coupled | true | 0.590 | 0.605 | +0.0153 [−0.0051, +0.0318] | 0.0387 | 0.0381 |
| Coupled | default | 0.532 | 0.538 | +0.0068 [−0.0138, +0.0244] | 0.0252 | 0.0263 |
| Controls A | true | 0.525 | 0.525 | 0.0000 [−0.0556, +0.0604] | 0.0302 | 0.0300 |
| Controls A | default | 0.154 | 0.132 | −0.0222 [−0.0915, +0.0213] | 0.0177 | 0.0179 |
| Controls B | true | 0.722 | 0.720 | −0.0024 [−0.0146, +0.0141] | 0.0719 | 0.0712 |
| Controls B | default | 0.408 | 0.405 | −0.0030 [−0.0452, +0.0391] | 0.0383 | 0.0375 |

*Selection signal: does the forecast move far where the true population moves far? Rank correlation, measured from each forecast's own start. Error of the share of frequent karyotypes: median over bases, lower is better, no interval was made. Source: S `m2_fc_by.tsv`, `measure` = selection_signal, error_frequent.*

- **Selection signal:** no change is shown in any set, at either rate given. **Error at frequent karyotypes:** nearly the same with both trends.

## 6. Map and forecast side by side

| Landscapes | Rate given | Map | Forecast |
| --- | --- | --- | --- |
| Own | true | too low next to an event falls; off by the threshold rises | no difference |
| Own | default | wrong signs and off by the threshold rise | not known |
| Coupled | true | no change counted by the rule | no difference |
| Coupled | default | wrong signs and off by the threshold rise | ahead, by 0.010 nat per cell |

On the coupled landscapes with the default rate given the two point in different directions: a map with more faults, a forecast that scores slightly higher. The cause is not known; nothing in this test separates it. The two parts also do not use the same data sets.

## 7. Data, losses, checks, compute

- **Map:** data sets on which both trends were fitted: 1,502 own, 1,800 coupled, 113 and 133 in the controls. On 142 more own and control data sets the default fit had failed at both rates, so the new trend was never tried. How it would do there is not known.
- **Forecast:** 1,974 data sets where the repaired forecast with the default trend was stored: 755 own, 1,011 coupled, 82 and 126 controls. No forecast with the new trend is without a score where the default trend has one, on any set at either rate given *(S `m2_fc.tsv`, `kind` = records)*.
- **Failed fits of the new trend:** 0 of 1,502 own; 79 of 1,800 coupled at each rate given; 0 in both controls. On both main sets that is the same number as with the default trend *(S `m2_guardrails.tsv`)*.
- **Checks before the scoring:** the new program with the default trend gave the stored forecasts bit for bit (49 of 49 rows). Five of the six checks passed. The remaining one compared scores with the stored tables of the line that made the new trend: all 1,140 and 6,772 comparable rows were equal, but two counts of rows did not match the expected ones. This was explained in writing before the scoring.
- **Independent recomputation** by another agent's program from the raw records: 7 tables, no row differs; 4,640 map measures of 60 data sets and 720 forecast scores, none differs.
- **Compute, CPU-hours:** this run with its checks and the second program 522 (estimate 540); the stopped run 535; trials 7.5.

## 8. Limits (beside those on the first page)

1. **The one fall:** 11 bases, 4 of them at 4.9e-4 and 2 at 2.2e-3. The two at 2.2e-3 make up 17 of the 27 points of the default trend's mean share, and there nothing changes.
2. **Many rows without a rule:** sections 2 and 5 hold many 95% intervals; some will miss 0 by chance.
3. **Guardrails are point values.** A value inside the bound does not show that the true change is inside.
4. **Not in the test:** data sets where default KARST has no fit (map) or no forecast (forecast); the study's lowest missegregation rate. The sealed data stay closed.
5. **Simulated data only,** from the simulators used in development.

## 9. Files

All paths are inside `dev/karst_next_20261205_1433/`. **S** = `results_local/ua/ua_s3m2_20261229/score_m2/` (manifest `m2_manifest.tsv`, sha256 b4e6a39d…). Recomputation: `results_local/ua/ua_s3m2_20261229/second/compare.tsv`, `compare_records.tsv`. Rules: `design/D_UA_M2_RUN_r4.md`. Facts on history, checks and compute (section 7): `briefs/UA_M2.10_facts.md`. Text templates and figures (PDF, PNG): `report/fig_UA_M2/`; scripts `R/kn_ua_m2_report_tab_Ver2.R`, `R/kn_ua_m2_report_fig_Ver2.R`. The four bases behind the one fall: `results_local/ua/ua_s3m2_20261229/by_base_job26017970.txt`, made after the scoring from the counts of the second program, no rule. Number check: `log/UA_M2.11.md`. Note for the gate: `report/NOTE_UA_GM2_Ver2.md`.

## Appendix A. Codes and names

| Name in this report | Code |
| --- | --- |
| Default trend; new trend (gains and losses apart) | U0; U3 |
| Repaired forecast with the default trend; with the new trend | F1b-m; G3 |
| Default KARST; neutral; true landscape | K0; N; T |
| Large steps fitted too low; wrong sign on large steps; steps off by at least the threshold | E; S; W |
| Threshold | theta (θ) |
| Own; coupled; controls A; controls B | own_pool3; cpl_old15; bg-G; bg-MG |
| True rates 1.1e-4; 4.9e-4; 2.2e-3 | lit1; lit2; lit3 |
| Rate given: true; default 5e-5 | true (oracle); default |
| Whole-chromosome; context-dependent; isolated-karyotype event | chr; ctx; iso |
| Coupling strongest; −0.50; −0.25; 0; +0.25 | str; m0p50; m0p25; p0p00; p0p25 |
| Guardrails: accuracy; 11-day interval; fit health; controls | N-a; N-b; N-c; N-d |

## Appendix B. Further tables (no rule)

**B1. Forecast, coupled landscapes, by coupling and driver event** (new minus default trend, nat per cell, median [95%])

| Coupling, driver event | Bases / scores | True rate given | Default rate given |
| --- | --- | --- | --- |
| Strongest, with event | 12 / 169 | −0.0020 [−0.0080, +0.0014] no difference | −0.0029 [−0.0101, −0.0007] behind |
| Strongest, without | 15 / 252 | −0.0018 [−0.0079, +0.0010] no difference | −0.0028 [−0.0041, −0.0011] behind |
| −0.50, with event | 14 / 264 | −0.0001 [−0.0073, +0.0098] no difference | +0.0032 [+0.0001, +0.0080] ahead |
| −0.50, without | 15 / 312 | −0.0025 [−0.0042, 0.0000] no difference | +0.0004 [−0.0047, +0.0074] not decided |
| −0.25, with event | 15 / 294 | +0.0042 [−0.0006, +0.0226] no difference | +0.0049 [−0.0046, +0.0081] not decided |
| −0.25, without | 15 / 351 | +0.0028 [−0.0009, +0.0309] no difference | +0.0082 [−0.0028, +0.0113] not decided |
| 0, with event | 15 / 342 | +0.0081 [−0.0095, +0.0164] no difference | +0.0065 [−0.0057, +0.0104] not decided |
| 0, without | 15 / 336 | +0.0241 [+0.0110, +0.0371] no difference | +0.0187 [−0.0080, +0.0271] not decided |
| +0.25, with event | 15 / 345 | +0.0268 [+0.0028, +0.0324] no difference | +0.0193 [+0.0129, +0.0303] ahead |
| +0.25, without | 15 / 345 | +0.0441 [+0.0144, +0.1069] ahead | +0.0284 [+0.0157, +0.1129] ahead |

**B2. Forecast by true rate, by day, and in the pilot and the other bases apart**

| Part | Bases / scores | True rate given | Default rate given |
| --- | --- | --- | --- |
| Own, true rate, 1.1e-4 | 8 / 1,089 | +0.0066 [−0.0211, +0.0895] no difference | +0.0098 [−0.0123, +0.0936] not decided |
| Own, true rate, 4.9e-4 | 7 / 585 | +0.0046 [0.0000, +0.0124] no difference | −0.0052 [−0.0195, +0.0458] not decided |
| Own, true rate, 2.2e-3 | 8 / 591 | +0.0010 [−0.0091, +0.0054] no difference | +0.0036 [−0.0306, +0.0158] not decided |
| Own, day 11 | 23 / 755 | −0.0002 [−0.0018, +0.0004] no difference | −0.0003 [−0.0012, +0.0019] not decided |
| Own, day 26 | 23 / 755 | +0.0036 [−0.0036, +0.0155] no difference | −0.0042 [−0.0069, +0.0029] not decided |
| Own, day 70 | 23 / 755 | +0.0021 [−0.0126, +0.0181] no difference | +0.0129 [+0.0025, +0.0396] ahead |
| Coupled, day 11 | 15 / 1,011 | +0.0019 [−0.0011, +0.0064] no difference | +0.0053 [+0.0043, +0.0072] ahead |
| Coupled, day 26 | 15 / 1,005 | +0.0162 [+0.0106, +0.0253] no difference | +0.0129 [+0.0048, +0.0178] ahead |
| Coupled, day 70 | 15 / 994 | +0.0218 [+0.0026, +0.0351] no difference | +0.0104 [+0.0026, +0.0308] ahead |
| Own, pilot bases | 12 / 360 | +0.0025 [−0.0107, +0.0095] no difference | −0.0035 [−0.0174, +0.0163] not decided |
| Own, other bases | 11 / 1,905 | +0.0046 [−0.0060, +0.0103] no difference | +0.0084 [+0.0019, +0.0197] ahead |
| Coupled, pilot bases | 6 / 502 | +0.0110 [+0.0038, +0.0247] no difference | +0.0035 [−0.0001, +0.0135] not decided |
| Coupled, other bases | 9 / 2,508 | +0.0140 [+0.0059, +0.0849] ahead | +0.0141 [+0.0056, +0.0678] ahead |

*B1, B2: S `m2_fc_by.tsv`, `measure` = log_score, `by` = class, true_rate, day, half.*

**B3. Faults in the controls** (cells as in section 2; S `m2_map_by.tsv`, `by` = all)

| Fault, landscapes | Bases / data sets / pairs | True rate given | Default rate given |
| --- | --- | --- | --- |
| Wrong sign, controls A | 4 / 38 / 147 | 0.4% → 3.6%; +3.2; median +3.6 | 20.8% → 49.1%; +28.3; median +21.1 |
| Wrong sign, controls B | 6 / 60 / 238 | 1.2% → 1.2%; 0.0 [0.0, 0.0]; median 0.0 | 22.9% → 29.6%; +6.7 [−0.5, +15.6]; median +3.3 |
| Off by the threshold, controls A | 7 / 63 / 1,324 | 5.4% → 8.1%; +2.6 [+0.7, +4.7]; median +1.9 | 20.5% → 27.1%; +6.5 [+2.8, +10.1]; median +7.1 |
| Off by the threshold, controls B | 9 / 94 / 1,636 | 9.2% → 10.1%; +0.9 [+0.2, +1.7]; median 0.0 | 22.5% → 23.7%; +1.3 [+0.5, +2.1]; median +0.7 |

**B4. Cases repaired and newly wrong in the controls** (S `m2_changes.tsv`)

| Landscapes | Fault | Pairs | True rate given | Default rate given |
| --- | --- | --- | --- | --- |
| Controls A | Wrong sign on large steps | 165 | 4 → 8; 2 repaired, 6 new | 33 → 70; 1 repaired, 38 new |
| Controls A | Steps off by at least the threshold | 1,328 | 43 → 75; 9 repaired, 41 new | 125 → 207; 3 repaired, 85 new |
| Controls B | Wrong sign on large steps | 271 | 2 → 2; 0 repaired, 0 new | 76 → 93; 6 repaired, 23 new |
| Controls B | Steps off by at least the threshold | 1,666 | 161 → 172; 14 repaired, 25 new | 276 → 292; 5 repaired, 21 new |
