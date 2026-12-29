# Does the repaired forecast of KARST hold on landscapes not used to choose it?

For Tao. Line UA, stage 2B, 27 December 2026. Author: the main session of the line, which did not write the scoring program or the second program. Version 2: wording corrected after the number check by another agent; no number changed. Development simulations only; no real data. The numbers from the score tables were put in by script.

## First page

**The question.** Two changes of KARST's forecast looked good on the landscapes on which they were chosen. Do they hold on landscapes never used for that? The rules were fixed before these landscapes were opened, and the test was scored once.

- **Route 1:** KARST at the model's own growth level. Starting cells whose karyotype is not on KARST's map are left out.
- **Route 2:** the same, with every starting cell taking part.

**The answer: yes, for route 2.** It is better than default KARST on both new main sets and keeps every guardrail: **verified on development data.** Against neutral the picture is mixed: above it on the own landscapes, not shown to differ on the coupled ones. At KARST's default missegregation rate route 2 still scores above default KARST, but nowhere shown above neutral, and on the coupled landscapes behind it.

| Log score, nat per cell | Own landscapes (11 new bases, 635 data sets) | Coupled landscapes (9 new bases, 843 data sets) |
| --- | --- | --- |
| Route 1 minus default KARST | +0.140 [+0.106, +0.181] better | +0.125 [+0.084, +0.166] better |
| Route 2 minus default KARST | +0.381 [+0.342, +0.523] better | +0.446 [+0.393, +0.677] better |
| Route 2 minus route 1 (names the route) | +0.264 [+0.160, +0.434] better | +0.291 [+0.265, +0.500] better |
| Route 1 minus neutral | −0.137 [−0.247, +0.222] not decided (not known) | −0.503 [−0.597, −0.177] worse |
| Route 2 minus neutral | +0.156 [+0.013, +0.381] better | −0.087 [−0.229, +0.106] not decided (not known) |
| Route 2 minus the true landscape | −0.801 [−1.356, −0.635] | −0.779 [−1.250, −0.536] |

*The true missegregation rate is given to every forecast. Above 0: the first forecast is better. Medians over base landscapes; [ ]: 95% interval. The words are explained in section 1. Source: S `ua_diff.tsv`.*

![Differences of the log score on the new and on the pilot landscapes](fig_UA_stage2B/fig1_new_and_pilot.png)

- **Which route is named:** route 2. It is better than route 1 on both sets, and it breaks no guardrail. By the rule only the named route is judged. Beside: route 1, too, is better than default KARST on both sets and holds every guardrail.
- **Verdict on the named route:** "verified on development data". The rule asked for "better than default KARST" on each of the two main sets and for every guardrail. The gain is about a third of the possible one: 0.381 of 1.255 nat per cell (own) and 0.446 of 1.188 (coupled), medians.
- **Against neutral** (all karyotypes equally fit): own landscapes: above, +0.156 [+0.013, +0.381], with the lower end close to 0. Coupled landscapes: not shown to differ, −0.087 [−0.229, +0.106].
- **At KARST's default missegregation rate** (a user usually does not know the true one): the gain over default KARST holds, +0.430 [+0.360, +0.628] (own) and +0.466 [+0.406, +0.713] (coupled). Against neutral the reading is weaker than at the true rate: own not decided (not known), −0.074 [−0.104, +0.104]; coupled behind, −0.106 [−0.291, −0.051].
- **The choice of the route hangs on how the selection signal is measured.** You ruled on 27 December that it is measured from the cells each forecast starts with. Measured from all starting cells, as before, route 2 loses against default KARST: −0.056 [−0.141, −0.009] (own) and −0.057 [−0.091, −0.027] (coupled); more than 0.03 counts as a loss. Then route 1 would have been named, and it would have been verified.

**What the verdict does not cover**

- **"New" means: not used to choose the two routes.** Default KARST, neutral, the true landscape and an early form of the repair had been scored on these landscapes before. The new and the pilot landscapes come from the same simulators.
- **Only data sets where default KARST gives a forecast.** 119 of 754 own data sets (16%) and 237 of 1,080 coupled ones (22%) have none and are left out.
- **"Verified" means better than default KARST,** not better than neutral and not close to the true landscape.
- **How the guardrails were read.** Each keeps the reference it was defined with: three compare with default KARST, the selection signal also with neutral. The rule you accepted on 27 December can also be read as asking that every guardrail is met against neutral too. You were told of this before the opening; no ruling of yours stands. Under that reading neither route passes. In the controls the lower end against neutral is −0.285 (A) and −0.198 (B) for route 2, −0.785 and −0.385 for route 1; the bound is −0.02.
- **The two control sets are not independent of the pilot:** 6 of 9 and 6 of 12 of their bases were pilot bases. Section 5 shows the new ones apart.
- **One difference between the new and the pilot control bases is not chance:** on control background A at the highest missegregation rate, default KARST gave a forecast for the two pilot bases and none for the two new ones.
- **Not run:** the lowest missegregation rate of the study, and the calculation with expected cell numbers.

## 1. How to read the numbers

- **Log score:** how probable the true cells are under the forecast, in nat per cell. "X minus Y" above 0 means that X is better.
- **Values** are medians over base landscapes (one value per base: the mean over its data sets and the days 11, 26, 70). Intervals: 95%, 10,000 resamples of whole bases. Fewer than 6 bases: no interval.
- **Words** use the possible gain, true landscape minus the forecast compared against. *Better* / *worse*: the whole interval lies above / below 0, and the difference is shown to be more than 10% of the possible gain. *Ahead* / *behind*: the same, but this size is not shown. *No difference*: the whole interval lies within 10% of the possible gain. *Not decided*: none of these, so not known. At the default missegregation rate there is no forecast with the true landscape, so only "ahead", "behind" and "not decided" can come up.
- **Default KARST:** what the package does today. **Neutral:** all karyotypes equally fit, at the true growth level. **True landscape:** the forecast with the true fitness values. The last two are yardsticks; a user could not have them.
- **Selection signal:** over the data sets, does the forecast move far where the true population moves far? A rank correlation; 1 = same order.
- **Own landscapes:** the study's own simulated landscapes with a driver event, at three missegregation rates. **Coupled landscapes:** built at five coupling strengths (how far the effect of gaining a chromosome copy tells the effect of losing it), at one missegregation rate, 4.9e−4. **Controls A and B:** own landscapes without a driver event, on two backgrounds.
- **New** bases: neither route had been run on them before this test. **Pilot** bases were used to choose the two routes. Their numbers come from the stage before this one (2A-2), except in the controls table of section 5: there they come from this scoring and hold more data sets of these bases.

## 2. New against pilot landscapes

| Log score | Own, new | Own, pilot | Coupled, new | Coupled, pilot |
| --- | --- | --- | --- | --- |
| Route 1 minus default KARST | +0.140 [+0.106, +0.181] | +0.101 [+0.053, +0.153] | +0.125 [+0.084, +0.166] | +0.115 [+0.075, +0.137] |
| Route 2 minus default KARST | +0.381 [+0.342, +0.523] | +0.286 [+0.214, +0.394] | +0.446 [+0.393, +0.677] | +0.506 [+0.403, +0.574] |
| Route 2 minus route 1 | +0.264 [+0.160, +0.434] | +0.169 [+0.067, +0.337] | +0.291 [+0.265, +0.500] | +0.419 [+0.296, +0.441] |
| Route 1 minus neutral | −0.137 [−0.247, +0.222] | −0.094 [−0.304, +0.104] | −0.503 [−0.597, −0.177] | −0.526 [−0.589, −0.392] |
| Route 2 minus neutral | +0.156 [+0.013, +0.381] | +0.080 [+0.004, +0.252] | −0.087 [−0.229, +0.106] | −0.088 [−0.199, −0.064] |
| Default KARST minus neutral | −0.248 [−0.372, +0.091] | −0.245 [−0.396, +0.037] | −0.605 [−0.741, −0.302] | −0.627 [−0.726, −0.481] |

*Bases: 11 new and 12 pilot (own), 9 and 6 (coupled). No test compares new with pilot. Source: S and S2A2 `ua_diff.tsv`.*

- **The gains over default KARST did not vanish on the new landscapes.** For route 2 the value is higher than on the pilot on the own landscapes and lower on the coupled ones.
- **Route 2 against neutral, coupled landscapes:** the values are nearly the same on new and pilot landscapes. The new interval is wider and holds 0, so the word is "not decided" here and was "worse" on the pilot. This is no sign that route 2 became better there.

**By forecast day** (route 2)

| Log score | Day 11 | Day 26 | Day 70 |
| --- | --- | --- | --- |
| Own, minus default KARST | +0.414 [+0.343, +0.589] | +0.445 [+0.402, +0.630] | +0.239 [+0.204, +0.472] |
| Coupled, minus default KARST | +0.798 [+0.567, +0.891] | +0.435 [+0.300, +0.808] | +0.172 [+0.046, +0.366] |
| Own, minus neutral | +0.113 [−0.021, +0.202] | +0.123 [+0.027, +0.455] | +0.115 [−0.085, +0.542] |
| Coupled, minus neutral | −0.184 [−0.272, +0.106] | −0.059 [−0.286, +0.313] | −0.093 [−0.129, +0.139] |

*Source: S `ua_diff_by_day.tsv`.*

- **Against default KARST** the interval lies above 0 on every day in both sets. By the value the gain is smallest on day 70.
- **Against neutral** the interval lies above 0 only on day 26 on the own landscapes. In the other five cells it holds 0: not known.

**By how far ahead the forecast goes** (route 2 minus default KARST; forecast day divided by the training interval)

| Log score | Below 1 | 1 to 3 | Above 3 (day 70 after an 11-day interval) |
| --- | --- | --- | --- |
| Own landscapes | +0.453 [+0.269, +0.594] | +0.430 [+0.303, +0.493] | +0.252 [+0.123, +0.322] |
| Coupled landscapes | +0.817 [+0.634, +0.971] | +0.355 [+0.264, +0.631] | +0.025 [0.000, +0.109] |

*No rule was set for this table. Source: S `ua_beside_bins.tsv`.*

- **On the coupled landscapes little is gained far ahead:** in the last column the interval reaches down to 0.
- **By design** (three training intervals, three numbers of cells per time point) the interval lies above 0 in all nine designs of both sets. The numbers of cells are 65, 220 and 640. The values run from +0.143 to +0.716 (own) and from +0.201 to +1.474 (coupled). On the coupled landscapes, at each interval, the value is higher the fewer cells were sampled. *(S `ua_beside_design.tsv`)*

## 3. By landscape and missegregation rate

**Own landscapes,** log score, nat per cell

| Driver event | Missegregation rate | Data sets | Bases | Route 1 minus default KARST | Route 2 minus default KARST | Route 1 minus neutral | Route 2 minus neutral |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Whole-chromosome event | 1.1e−4 | 108 | 4 | +0.221 | +0.455 | −0.178 | +0.056 |
| Whole-chromosome event | 4.9e−4 | 51 | 3 | +0.103 | +0.484 | −0.594 | −0.235 |
| Whole-chromosome event | 2.2e−3 | 24 | 2 | +0.040 | +0.431 | −0.441 | −0.051 |
| Context-dependent event | 1.1e−4 | 107 | 4 | +0.221 | +0.378 | +0.002 | +0.137 |
| Context-dependent event | 4.9e−4 | 50 | 3 | +0.201 | +0.466 | −0.459 | −0.193 |
| Context-dependent event | 2.2e−3 | 37 | 3 | +0.031 | +0.308 | −0.130 | −0.033 |
| Isolated-karyotype event | 1.1e−4 | 108 | 4 | +0.154 | +0.227 | +0.139 | +0.175 |
| Isolated-karyotype event | 4.9e−4 | 54 | 3 | +0.088 | +0.172 | +0.295 | +0.290 |
| Isolated-karyotype event | 2.2e−3 | 96 | 4 | +0.117 | +0.407 | +0.366 | +0.710 |
| Whole-chromosome event | all three | 183 | 9 | +0.103 [+0.070, +0.263] | +0.463 [+0.084, +0.524] | −0.332 [−0.750, −0.034] | −0.082 [−0.235, +0.157] |
| Context-dependent event | all three | 194 | 10 | +0.173 [+0.087, +0.222] | +0.413 [+0.244, +0.528] | −0.134 [−0.459, +0.109] | −0.003 [−0.113, +0.310] |
| Isolated-karyotype event | all three | 258 | 11 | +0.108 [+0.050, +0.181] | +0.305 [+0.149, +0.456] | +0.295 [−0.012, +0.340] | +0.295 [+0.055, +0.620] |

![Own landscapes by driver event and missegregation rate](fig_UA_stage2B/fig2_own_by_landscape.png)

**Coupled landscapes** (missegregation rate 4.9e−4), log score, nat per cell

| Coupling | Driver event | Data sets | Bases | Route 1 minus default KARST | Route 2 minus default KARST | Route 1 minus neutral | Route 2 minus neutral |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Strongest | with | 46 | 7 | +0.034 [+0.011, +0.061] | +0.237 [+0.195, +0.498] | −0.330 [−0.761, −0.291] | −0.103 [−0.292, −0.079] |
| Strongest | without | 68 | 9 | +0.048 [+0.006, +0.088] | +0.372 [+0.198, +0.696] | −0.332 [−0.446, −0.242] | −0.075 [−0.135, +0.004] |
| −0.50 | with | 78 | 9 | +0.067 [+0.038, +0.101] | +0.326 [+0.228, +0.408] | −0.516 [−0.529, −0.182] | −0.144 [−0.218, −0.060] |
| −0.50 | without | 87 | 9 | +0.065 [+0.032, +0.115] | +0.466 [+0.262, +0.853] | −0.625 [−0.968, −0.244] | −0.180 [−0.288, −0.039] |
| −0.25 | with | 81 | 9 | +0.073 [+0.040, +0.137] | +0.331 [+0.253, +0.438] | −0.404 [−0.589, −0.300] | −0.114 [−0.209, −0.083] |
| −0.25 | without | 99 | 9 | +0.139 [+0.074, +0.190] | +0.588 [+0.458, +0.766] | −0.623 [−0.864, −0.490] | −0.207 [−0.294, +0.091] |
| 0 | with | 96 | 9 | +0.127 [+0.063, +0.170] | +0.524 [+0.418, +0.731] | −0.500 [−0.720, −0.082] | −0.136 [−0.298, +0.270] |
| 0 | without | 94 | 9 | +0.176 [+0.116, +0.219] | +0.451 [+0.332, +0.690] | −0.424 [−0.622, −0.217] | −0.078 [−0.252, +0.040] |
| +0.25 | with | 97 | 9 | +0.140 [+0.118, +0.231] | +0.335 [+0.184, +0.734] | −0.387 [−0.658, +0.965] | +0.008 [−0.154, +0.965] |
| +0.25 | without | 97 | 9 | +0.172 [+0.145, +0.261] | +0.387 [+0.343, +0.768] | −0.330 [−0.906, −0.074] | −0.098 [−0.452, +0.083] |

![Coupled landscapes by coupling strength and driver event](fig_UA_stage2B/fig3_coupled_by_landscape.png)

*Missegregation rate per chromosome copy and division. A value without [ ] rests on fewer than 6 bases. No rule was set for these tables; they carry no word. Source: S `ua_by_landscape.tsv`.*

- **Route 2 against default KARST:** every value is above 0, on the own landscapes at each of the three rates for each driver event, on the coupled ones at each coupling strength. Where there is an interval, it lies above 0.
- **Route 2 against neutral, own landscapes:** only for the isolated-karyotype event does the interval over all three rates lie above 0. For the other two events it holds 0. At the middle rate, 4.9e−4, the values for the whole-chromosome and the context-dependent event are below 0, and so they are, by less, at 2.2e−3. These cells rest on 2 or 3 bases each and have no interval.
- **Over the three events together,** route 2 minus neutral is +0.138 at 1.1e−4 (4 bases), −0.109 at 4.9e−4 (3 bases) and +0.546 at 2.2e−3 (4 bases). *(S `ua_by_rate.tsv`)*
- **Route 2 against neutral, coupled landscapes:** the interval lies below 0 at coupling −0.50, with and without a driver event, and, with an event, at the strongest coupling and at −0.25. In the other classes it holds 0.

## 4. At KARST's default missegregation rate

KARST fits and forecasts with 5e−5, while the truth has another rate.

| Log score | Own landscapes | Coupled landscapes | Controls A | Controls B |
| --- | --- | --- | --- | --- |
| Route 1 minus default KARST | +0.163 [+0.111, +0.201] ahead | +0.127 [+0.090, +0.179] ahead | +0.185 [+0.034, +0.281] ahead | +0.112 [+0.043, +0.218] ahead |
| Route 2 minus default KARST | +0.430 [+0.360, +0.628] ahead | +0.466 [+0.406, +0.713] ahead | +0.487 [+0.076, +0.725] ahead | +0.305 [+0.181, +0.417] ahead |
| Route 1 minus neutral | −0.299 [−0.551, −0.072] behind | −0.473 [−0.730, −0.289] behind | −0.113 [−0.630, +0.141] not decided (not known) | −0.181 [−0.336, −0.058] behind |
| Route 2 minus neutral | −0.074 [−0.104, +0.104] not decided (not known) | −0.106 [−0.291, −0.051] behind | +0.014 [−0.084, +0.275] not decided (not known) | +0.005 [−0.046, +0.070] not decided (not known) |

*All forecasts of a row at the default rate. Source: S `ua_diff.tsv`.*

- **Against default KARST** both routes are ahead in all four sets. "Ahead" is the strongest word possible here, since there is no forecast with the true landscape at this rate. What share of the possible gain it is, is not known.
- **Route 2 against neutral** reads differently from the true rate on both main sets: it is no longer shown above neutral on the own landscapes, and it is behind neutral on the coupled ones. In the controls it is not decided at either rate.
- **Route 1 against neutral** is behind on the own landscapes here and not decided at the true rate; in controls A it is not decided here and worse at the true rate. On the coupled landscapes and in controls B it lies below neutral at both rates.
- Neutral has the same default missegregation rate here, but the true growth level. A user does not have that level.

## 5. Guardrails and controls

| Guardrail | Bound | Route 1, own | Route 1, coupled | Route 2, own | Route 2, coupled |
| --- | --- | --- | --- | --- | --- |
| Error at frequent karyotypes: at most 1.05 times that of default KARST | 0.084 (own); 0.063 (coupled) | 0.061 holds | 0.046 holds | 0.056 holds | 0.042 holds |
| Share of forecasts without a score | 0.05 | 0.000 holds | 0.000 holds | 0.000 holds | 0.000 holds |
| Default rate: not shown to be worse than default KARST (upper end) | 0 | +0.201 holds | +0.179 holds | +0.628 holds | +0.713 holds |
| Selection signal (table below) | | holds | holds | holds | holds |

| Guardrail in the controls | Bound | Route 1, A | Route 1, B | Route 2, A | Route 2, B |
| --- | --- | --- | --- | --- | --- |
| Log score minus default KARST, lower end of the interval | −0.02 | +0.043 holds | +0.065 holds | +0.077 holds | +0.182 holds |

*Source: S `ua_guardrails.tsv`.*

**The selection signal** (rule: above neutral with the whole interval, and no shown loss of more than 0.03 against default KARST; measured from the cells each forecast starts with)

| Selection signal | Route 1, own | Route 1, coupled | Route 2, own | Route 2, coupled |
| --- | --- | --- | --- | --- |
| Minus neutral | +0.346 [+0.209, +0.616] | +0.396 [+0.061, +0.730] | +0.411 [+0.279, +0.674] | +0.606 [+0.265, +0.916] |
| Minus default KARST | +0.058 [+0.019, +0.127] | +0.031 [+0.007, +0.054] | +0.123 [+0.077, +0.178] | +0.241 [+0.184, +0.310] |
| The same on the pilot: minus neutral | +0.381 [+0.095, +0.770] | −0.097 [−0.232, +0.069] | +0.391 [+0.197, +0.677] | +0.168 [+0.012, +0.345] |
| Beside: from all starting cells, minus neutral | +0.468 [+0.362, +0.715] | +0.659 [+0.310, +0.963] | +0.411 [+0.279, +0.675] | +0.606 [+0.265, +0.904] |
| Beside: from all starting cells, minus default KARST | +0.001 [−0.003, +0.012] | −0.004 [−0.007, 0.000] | −0.056 [−0.141, −0.009] | −0.057 [−0.091, −0.027] |

*Source: S `ua_sel.tsv`; the rule itself: S `ua_guard52.tsv`.*

**Controls, new and pilot bases apart** (beside, no rule)

| Log score | A, new | A, pilot | B, new | B, pilot |
| --- | --- | --- | --- | --- |
| Route 1 minus default KARST | +0.250 | +0.149 [+0.024, +0.294] | +0.121 [+0.065, +0.283] | +0.176 [+0.004, +0.262] |
| Route 2 minus default KARST | +0.449 | +0.561 [+0.068, +0.692] | +0.349 [+0.093, +0.400] | +0.298 [+0.182, +0.553] |
| Route 1 minus neutral | −0.062 | −0.293 [−0.820, −0.058] | −0.171 [−0.550, +0.187] | −0.294 [−0.385, −0.164] |
| Route 2 minus neutral | +0.067 | −0.041 [−0.277, +0.001] | −0.081 [−0.266, +0.188] | −0.065 [−0.264, +0.076] |

*Source: S `ua_controls_by_half.tsv`.*

- **Every guardrail holds for both routes.** No forecast failed and none is without a score.
- **Route 1 on the coupled landscapes** passes the selection signal here and did not on the pilot. No test compares the two, and the cause is not known. Its state carries the mark "hangs on the resampling", because the lower end against default KARST is within 0.01 of 0; the rule does not read that end.
- **The second part of the signal rule is weak:** it only asks that no loss is shown. Here it is not needed: measured by the rule, both routes lie above default KARST with the whole interval on both sets.
- **Measured from all starting cells,** route 2 lies below default KARST with the whole interval on both sets. Default KARST leaves starting cells out, and measured this way that gap counts as movement. Which way of measuring is right is a choice, not a result.
- **Controls, both routes against default KARST:** better in A and in B. On the new bases of B alone the interval lies above 0; A has only 3 new bases, so no interval.
- **Controls against neutral** (beside, all bases): route 1 is worse in both, −0.255 [−0.785, −0.026] (A) and −0.272 [−0.385, −0.118] (B); route 2 is not decided, −0.019 [−0.285, +0.067] and −0.065 [−0.198, +0.052]. *(S `ua_diff.tsv`)*

## 6. Beside: other measures, and alfak

| Median | Own: default KARST | Own: route 1 | Own: route 2 | Own: neutral | Coupled: default KARST | Coupled: route 1 | Coupled: route 2 | Coupled: neutral |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Error of the share of frequent karyotypes (lower is better) | 0.080 | 0.061 | 0.056 | 0.090 | 0.060 | 0.046 | 0.042 | 0.020 |
| Share of the starting cells in the forecast | 88% [73, 96] | 88% [73, 96] | 100% [100, 100] | 100% [100, 100] | 68% [59, 84] | 68% [59, 84] | 100% [100, 100] | 100% [100, 100] |

*Source: S `ua_per_major.tsv`, `ua_start_share.tsv`.*

**Distance between forecast and true population** (Wasserstein, copy numbers), minus default KARST; below 0 = closer: route 1 −0.010 [−0.037, −0.002] (own), −0.014 [−0.028, −0.010] (coupled); route 2 −0.059 [−0.128, −0.022], −0.129 [−0.179, −0.078]. *(S `ua_w1_diff.tsv`)*

**Against alfak** (its two builds; stored forecasts; only data sets where alfak gives one; no rule)

| Log score | Own: minus alfak-main | Own: minus alfak-dev | Coupled: minus alfak-main | Coupled: minus alfak-dev |
| --- | --- | --- | --- | --- |
| Data sets compared | 507 of 635 | 581 of 635 | 695 of 843 | 822 of 843 |
| Default KARST | +1.587 [+1.087, +1.972] | +1.187 [+0.948, +1.537] | +0.663 [+0.427, +1.282] | +0.430 [+0.256, +1.078] |
| Route 1 | +1.739 [+1.277, +2.193] | +1.369 [+1.152, +1.683] | +0.761 [+0.507, +1.402] | +0.516 [+0.359, +1.203] |
| Route 2 | +1.884 [+1.623, +2.383] | +1.568 [+1.445, +2.019] | +1.083 [+0.740, +1.676] | +0.991 [+0.652, +1.486] |

*True missegregation rate. Source: S `ua_alfak.tsv`.*

- **Frequent karyotypes:** both routes have a lower median error than default KARST on both sets. On the coupled landscapes neutral's error is about half of route 2's.
- **Starting cells:** default KARST and route 1 begin without the cells whose karyotype is not on KARST's map. Route 2 begins with all of them.
- **alfak:** in this table all three forecasts of KARST score above both builds of alfak, with the whole interval. Data sets without an alfak forecast are not in it. This is not the confirmation that waits in the separate line on alfak: no rule was fixed for it beforehand.

## 7. Data, checks, compute

- **Data:** 1,686 data sets, as the rules file had counted before: 635 own, 843 coupled, 82 and 126 controls. On the coupled landscapes 6 have no valid truth on day 26 and 15 on day 70. No forecast failed, and no score or distance is missing.
- **Order, 27 December:** rules audited by another agent and frozen at 03:44; code audited and re-checked; six checks on pilot or made-up data passed; landscapes opened at 09:26; four checks before the scoring passed; one scoring at 10:56, not restarted.
- **Before the opening** 12 pilot data sets went through the whole chain. Every stored fit, forecast and score came out again bit for bit. The new scoring program gave the pilot's 2,161 stored rows again without a difference.
- **During the run** both routes were made anew for the 50 pilot control data sets, at both rates: all 200 forecasts equal the stored ones bit for bit. The stored scores of the reference forecasts came out again (25,185 scores, largest difference 0).
- **Independent recomputation** by another author, who did not open the scoring program: all 27 tables agree (2,350 rows, largest difference 3e−13), with the same words, the same named route and the same verdict. For 60 data sets the score records were recomputed from the forecasts as well: 4.87 million values, none over the tolerance.
- **The second program was corrected before the opening,** on pilot data: it had read two columns of the wrong rate, and two bookkeeping tables were incomplete. The gaps were in what the main session had handed over. The scoring program did not change.
- **Two reads against the rules, before the opening:** the main session saw the header and two pilot rows of a task table with a development / held-out column; the auditor saw single code lines of older programs outside the brief. No score and no new landscape was seen. You were told of both.
- **With other resampling draws** the words were not tried again.
- **Compute, CPU-hours:** checks before the opening 11; task tables, fits, forecasts and score records 887; scoring 1.1; recomputation 0.9. Together about 900.

## 8. Limits

1. **Few bases:** 11 own, 9 coupled, 9 and 12 in the controls. By missegregation rate the own set has 3 or 4, so nothing by rate has an interval.
2. **Simulated data only,** from the simulators used in development. How far the result carries to other data is not known.
3. **These landscapes are now used.** A further change of the forecast cannot be verified on them again.
4. **Only data sets where default KARST has a forecast.** How route 2 does on the others is not known from this stage.
5. **Neutral and the true landscape are yardsticks.** They use the truth.
6. **Most of the way to the true landscape is left:** route 2 stays −0.801 [−1.356, −0.635] (own) and −0.779 [−1.250, −0.536] (coupled) behind it. This stage does not split that distance into causes.

## 9. Files

All paths are inside `dev/karst_next_20261205_1433/`. **S** = `results_local/ua/ua_s2b_20261227/score_s2b/`; **S2A2** = `results_local/ua/ua_s2a2_20261226/score_main/`. Recomputation: `results_local/ua/ua_s2b_20261227/second/compare.tsv`. Text and figures: `report/fig_UA_stage2B/`, filled by `R/kn_ua_s2b_report_tab.py` and `R/kn_ua_s2b_report_fig.R`, which check every table against its manifest. Rules: `design/D_UA_STAGE2B_r3.md`; opening: `log/gate_ua_s2b_open.txt`; your answers: `log/G-UA-4_answers.md`.

## Appendix. Codes and names

| Name in this report | Code |
| --- | --- |
| Default KARST; neutral; true landscape | K0; N; T |
| Route 1; route 2 | C1 = K0m; C2 = F1b-m |
| Own, new; coupled, new; controls A and B, all bases | held_own_pool3; held_cpl_old15; all_bg-G; all_bg-MG |
| The same, pilot | pilot_own_pool3; pilot_cpl_old15; pilot_bg-G; pilot_bg-MG |
| Rates 1.1e−4; 4.9e−4; 2.2e−3; default 5e−5 | lit1; lit2; lit3; +default |
| Whole-chromosome; context-dependent; isolated-karyotype event | chr; ctx; iso |
| Coupling strongest; −0.50; −0.25; 0; +0.25 | str; m0p50; m0p25; p0p00; p0p25 |
| Guardrails: controls; frequent karyotypes; scores and default rate; selection signal | F-b; F-c; F-d; 4.2 (T1) |
| alfak-main; alfak-dev | Am; Ad |
