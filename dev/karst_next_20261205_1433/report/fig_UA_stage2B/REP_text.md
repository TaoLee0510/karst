# [[TITLE]]

For Tao. Line UA, stage 2B, [[DATE]]. Author: the main session of the line, which did not write the scoring program or the second program. Development simulations only; no real data. The numbers from the score tables were put in by script.

## First page

**The question.** Two changes of KARST's forecast looked good on the landscapes on which they were chosen. Do they hold on landscapes never used for that? The rules were fixed before these landscapes were opened, and the test was scored once.

- **Route 1:** KARST at the model's own growth level. Starting cells whose karyotype is not on KARST's map are left out.
- **Route 2:** the same, with every starting cell taking part.

**The answer: [[ANSWER]]**

| Log score, nat per cell | Own landscapes ({{nb own}} new bases, {{nd own}} data sets) | Coupled landscapes ({{nb cpl}} new bases, {{nd cpl}} data sets) |
| --- | --- | --- |
| Route 1 minus default KARST | {{d own K0m K0}} | {{d cpl K0m K0}} |
| Route 2 minus default KARST | {{d own F1b-m K0}} | {{d cpl F1b-m K0}} |
| Route 2 minus route 1 (names the route) | {{d own F1b-m K0m}} | {{d cpl F1b-m K0m}} |
| Route 1 minus neutral | {{d own K0m N}} | {{d cpl K0m N}} |
| Route 2 minus neutral | {{d own F1b-m N}} | {{d cpl F1b-m N}} |
| Route 2 minus the true landscape | {{d own F1b-m T}} | {{d cpl F1b-m T}} |

*The true missegregation rate is given to every forecast. Above 0: the first forecast is better. Medians over base landscapes; [ ]: 95% interval. The words are explained in section 1. Source: S `ua_diff.tsv`.*

![Differences of the log score on the new and on the pilot landscapes](fig_UA_stage2B/fig1_new_and_pilot.png)

- **Which route is named:** [[NAMED]]
- **Verdict on the named route:** [[VERDICT]]
- **Against neutral** (all karyotypes equally fit): [[NEUTRAL]]
- **At KARST's default missegregation rate** (a user usually does not know the true one): [[DEFAULT]]

**What the verdict does not cover**

- **Only data sets where default KARST gives a forecast.** 119 of 754 own data sets (16%) and 237 of 1,080 coupled ones (22%) have none and are left out.
- **"Verified" means better than default KARST,** not better than neutral and not close to the true landscape.
- **How the guardrails were read.** Each keeps the reference it was defined with: three compare with default KARST, the selection signal also with neutral. Your rule of 26 December can also be read as asking that every guardrail is met against neutral too. [[OTHERREADING]]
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
- **New** bases were closed until this test. **Pilot** bases were used to choose the two routes; their numbers come from stage 2A-2.

## 2. New against pilot landscapes

| Log score | Own, new | Own, pilot | Coupled, new | Coupled, pilot |
| --- | --- | --- | --- | --- |
| Route 1 minus default KARST | {{dn own K0m K0}} | {{dn pown K0m K0}} | {{dn cpl K0m K0}} | {{dn pcpl K0m K0}} |
| Route 2 minus default KARST | {{dn own F1b-m K0}} | {{dn pown F1b-m K0}} | {{dn cpl F1b-m K0}} | {{dn pcpl F1b-m K0}} |
| Route 2 minus route 1 | {{dn own F1b-m K0m}} | {{dn pown F1b-m K0m}} | {{dn cpl F1b-m K0m}} | {{dn pcpl F1b-m K0m}} |
| Route 1 minus neutral | {{dn own K0m N}} | {{dn pown K0m N}} | {{dn cpl K0m N}} | {{dn pcpl K0m N}} |
| Route 2 minus neutral | {{dn own F1b-m N}} | {{dn pown F1b-m N}} | {{dn cpl F1b-m N}} | {{dn pcpl F1b-m N}} |
| Default KARST minus neutral | {{dn own K0 N}} | {{dn pown K0 N}} | {{dn cpl K0 N}} | {{dn pcpl K0 N}} |

*Bases: {{nb own}} new and {{nb pown}} pilot (own), {{nb cpl}} and {{nb pcpl}} (coupled). No test compares new with pilot. Source: S and S2A2 `ua_diff.tsv`.*

[[SEC2]]

**By forecast day** (route 2)

| Log score | Day 11 | Day 26 | Day 70 |
| --- | --- | --- | --- |
| Own, minus default KARST | {{day own F1b-m K0 11}} | {{day own F1b-m K0 26}} | {{day own F1b-m K0 70}} |
| Coupled, minus default KARST | {{day cpl F1b-m K0 11}} | {{day cpl F1b-m K0 26}} | {{day cpl F1b-m K0 70}} |
| Own, minus neutral | {{day own F1b-m N 11}} | {{day own F1b-m N 26}} | {{day own F1b-m N 70}} |
| Coupled, minus neutral | {{day cpl F1b-m N 11}} | {{day cpl F1b-m N 26}} | {{day cpl F1b-m N 70}} |

*Source: S `ua_diff_by_day.tsv`.*

## 3. By landscape and missegregation rate

**Own landscapes,** log score, nat per cell

{{table land_own}}

![Own landscapes by driver event and missegregation rate](fig_UA_stage2B/fig2_own_by_landscape.png)

**Coupled landscapes** (missegregation rate 4.9e−4), log score, nat per cell

{{table land_cpl}}

![Coupled landscapes by coupling strength and driver event](fig_UA_stage2B/fig3_coupled_by_landscape.png)

*Missegregation rate per chromosome copy and division. A value without [ ] rests on fewer than 6 bases. No rule was set for these tables; they carry no word. Source: S `ua_by_landscape.tsv`.*

[[SEC3]]

## 4. At KARST's default missegregation rate

KARST fits and forecasts with 5e−5, while the truth has another rate.

| Log score | Own landscapes | Coupled landscapes | Controls A | Controls B |
| --- | --- | --- | --- | --- |
| Route 1 minus default KARST | {{d own K0m+default K0+default}} | {{d cpl K0m+default K0+default}} | {{d cA K0m+default K0+default}} | {{d cB K0m+default K0+default}} |
| Route 2 minus default KARST | {{d own F1b-m+default K0+default}} | {{d cpl F1b-m+default K0+default}} | {{d cA F1b-m+default K0+default}} | {{d cB F1b-m+default K0+default}} |
| Route 1 minus neutral | {{d own K0m+default N+default}} | {{d cpl K0m+default N+default}} | {{d cA K0m+default N+default}} | {{d cB K0m+default N+default}} |
| Route 2 minus neutral | {{d own F1b-m+default N+default}} | {{d cpl F1b-m+default N+default}} | {{d cA F1b-m+default N+default}} | {{d cB F1b-m+default N+default}} |

*All forecasts of a row at the default rate. Source: S `ua_diff.tsv`.*

[[SEC4]]

## 5. Guardrails and controls

| Guardrail | Bound | Route 1, own | Route 1, coupled | Route 2, own | Route 2, coupled |
| --- | --- | --- | --- | --- | --- |
| Error at frequent karyotypes: at most 1.05 times that of default KARST | {{gb K0m own frequent}}; {{gb K0m cpl frequent}} | {{g K0m own frequent}} {{gs K0m own frequent}} | {{g K0m cpl frequent}} {{gs K0m cpl frequent}} | {{g F1b-m own frequent}} {{gs F1b-m own frequent}} | {{g F1b-m cpl frequent}} {{gs F1b-m cpl frequent}} |
| Share of forecasts without a score | 0.05 | {{g K0m own records}} {{gs K0m own records}} | {{g K0m cpl records}} {{gs K0m cpl records}} | {{g F1b-m own records}} {{gs F1b-m own records}} | {{g F1b-m cpl records}} {{gs F1b-m cpl records}} |
| Default rate: not shown to be worse than default KARST (upper end) | 0 | {{g K0m own default}} {{gs K0m own default}} | {{g K0m cpl default}} {{gs K0m cpl default}} | {{g F1b-m own default}} {{gs F1b-m own default}} | {{g F1b-m cpl default}} {{gs F1b-m cpl default}} |
| Selection signal (table below) | | {{gs K0m own signal}} | {{gs K0m cpl signal}} | {{gs F1b-m own signal}} | {{gs F1b-m cpl signal}} |

| Guardrail in the controls | Bound | Route 1, A | Route 1, B | Route 2, A | Route 2, B |
| --- | --- | --- | --- | --- | --- |
| Log score minus default KARST, lower end of the interval | −0.02 | {{g K0m cA F-b}} {{gs K0m cA F-b}} | {{g K0m cB F-b}} {{gs K0m cB F-b}} | {{g F1b-m cA F-b}} {{gs F1b-m cA F-b}} | {{g F1b-m cB F-b}} {{gs F1b-m cB F-b}} |

*Source: S `ua_guardrails.tsv`.*

**The selection signal** (rule: above neutral with the whole interval, and no shown loss of more than 0.03 against default KARST; measured from the cells each forecast starts with)

| Selection signal | Route 1, own | Route 1, coupled | Route 2, own | Route 2, coupled |
| --- | --- | --- | --- | --- |
| Minus neutral | {{s own K0m N own}} | {{s cpl K0m N own}} | {{s own F1b-m N own}} | {{s cpl F1b-m N own}} |
| Minus default KARST | {{s own K0m K0 own}} | {{s cpl K0m K0 own}} | {{s own F1b-m K0 own}} | {{s cpl F1b-m K0 own}} |
| The same on the pilot: minus neutral | {{s pown K0m N own}} | {{s pcpl K0m N own}} | {{s pown F1b-m N own}} | {{s pcpl F1b-m N own}} |
| Beside: from all starting cells, minus neutral | {{s own K0m N all}} | {{s cpl K0m N all}} | {{s own F1b-m N all}} | {{s cpl F1b-m N all}} |
| Beside: from all starting cells, minus default KARST | {{s own K0m K0 all}} | {{s cpl K0m K0 all}} | {{s own F1b-m K0 all}} | {{s cpl F1b-m K0 all}} |

*Source: S `ua_sel.tsv`; the rule itself: S `ua_guard52.tsv`.*

**Controls, new and pilot bases apart** (beside, no rule)

| Log score | A, new | A, pilot | B, new | B, pilot |
| --- | --- | --- | --- | --- |
| Route 1 minus default KARST | {{half G:heldout K0m K0}} | {{half G:pilot K0m K0}} | {{half MG:heldout K0m K0}} | {{half MG:pilot K0m K0}} |
| Route 2 minus default KARST | {{half G:heldout F1b-m K0}} | {{half G:pilot F1b-m K0}} | {{half MG:heldout F1b-m K0}} | {{half MG:pilot F1b-m K0}} |
| Route 1 minus neutral | {{half G:heldout K0m N}} | {{half G:pilot K0m N}} | {{half MG:heldout K0m N}} | {{half MG:pilot K0m N}} |
| Route 2 minus neutral | {{half G:heldout F1b-m N}} | {{half G:pilot F1b-m N}} | {{half MG:heldout F1b-m N}} | {{half MG:pilot F1b-m N}} |

*Source: S `ua_controls_by_half.tsv`.*

[[SEC5]]

## 6. Beside: other measures, and alfak

| Median | Own: default KARST | Own: route 1 | Own: route 2 | Own: neutral | Coupled: default KARST | Coupled: route 1 | Coupled: route 2 | Coupled: neutral |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Error of the share of frequent karyotypes (lower is better) | {{pm own K0}} | {{pm own K0m}} | {{pm own F1b-m}} | {{pm own N}} | {{pm cpl K0}} | {{pm cpl K0m}} | {{pm cpl F1b-m}} | {{pm cpl N}} |
| Share of the starting cells in the forecast | {{st own K0}} | {{st own K0m}} | {{st own F1b-m}} | {{st own N}} | {{st cpl K0}} | {{st cpl K0m}} | {{st cpl F1b-m}} | {{st cpl N}} |

*Source: S `ua_per_major.tsv`, `ua_start_share.tsv`.*

**Distance between forecast and true population** (Wasserstein, copy numbers), minus default KARST; below 0 = closer: route 1 {{w own K0m K0}} (own), {{w cpl K0m K0}} (coupled); route 2 {{w own F1b-m K0}}, {{w cpl F1b-m K0}}. *(S `ua_w1_diff.tsv`)*

**Against alfak** (its two builds; stored forecasts; only data sets where alfak gives one; no rule)

| Log score | Own: minus alfak-main | Own: minus alfak-dev | Coupled: minus alfak-main | Coupled: minus alfak-dev |
| --- | --- | --- | --- | --- |
| Data sets compared | {{alfn own K0 Am}} | {{alfn own K0 Ad}} | {{alfn cpl K0 Am}} | {{alfn cpl K0 Ad}} |
| Default KARST | {{alf own K0 Am}} | {{alf own K0 Ad}} | {{alf cpl K0 Am}} | {{alf cpl K0 Ad}} |
| Route 1 | {{alf own K0m Am}} | {{alf own K0m Ad}} | {{alf cpl K0m Am}} | {{alf cpl K0m Ad}} |
| Route 2 | {{alf own F1b-m Am}} | {{alf own F1b-m Ad}} | {{alf cpl F1b-m Am}} | {{alf cpl F1b-m Ad}} |

*True missegregation rate. Source: S `ua_alfak.tsv`.*

[[SEC6]]

## 7. Data, checks, compute

[[SEC7]]

## 8. Limits

[[SEC8]]

## 9. Files

[[SEC9]]

## Appendix. Codes and names

| Name in this report | Code |
| --- | --- |
| Default KARST; neutral; true landscape | K0; N; T |
| Route 1; route 2 | C1 = K0m; C2 = F1b-m |
| Own; coupled; controls A; controls B, new | held_own_pool3; held_cpl_old15; all_bg-G; all_bg-MG |
| The same, pilot | pilot_own_pool3; pilot_cpl_old15; pilot_bg-G; pilot_bg-MG |
| Rates 1.1e−4; 4.9e−4; 2.2e−3; default 5e−5 | lit1; lit2; lit3; +default |
| Whole-chromosome; context-dependent; isolated-karyotype event | chr; ctx; iso |
| Coupling strongest; −0.50; −0.25; 0; +0.25 | str; m0p50; m0p25; p0p00; p0p25 |
| Guardrails: controls; frequent karyotypes; scores and default rate; selection signal | F-b; F-c; F-d; 4.2 (T1) |
| alfak-main; alfak-dev | Am; Ad |
