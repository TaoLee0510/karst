# Does the repaired forecast of KARST hold on landscapes not used to choose it?

For Tao. Line UA, stage 2B, 27 December 2026. Author: the main session of the line, which did not write the scoring program or the second program. Version 2: wording corrected after the number check by another agent; no number changed. Development simulations only; no real data. The numbers from the score tables were put in by script.

## First page

**The question.** Two changes of KARST's forecast looked good on the landscapes on which they were chosen. Do they hold on landscapes never used for that? The rules were fixed before these landscapes were opened, and the test was scored once.

- **Route 1:** KARST at the model's own growth level. Starting cells whose karyotype is not on KARST's map are left out.
- **Route 2:** the same, with every starting cell taking part.

**The answer: yes, for route 2.** It is better than default KARST on both new main sets and keeps every guardrail: **verified on development data.** Against neutral the picture is mixed: above it on the own landscapes, not shown to differ on the coupled ones. At KARST's default missegregation rate route 2 still scores above default KARST, but nowhere shown above neutral, and on the coupled landscapes behind it.

| Log score, nat per cell | Own landscapes ({{nb own}} new bases, {{nd own}} data sets) | Coupled landscapes ({{nb cpl}} new bases, {{nd cpl}} data sets) |
| --- | --- | --- |
| Route 1 minus default KARST | {{d own K0m K0}} | {{d cpl K0m K0}} |
| Route 2 minus default KARST | {{d own F1b-m K0}} | {{d cpl F1b-m K0}} |
| Route 2 minus route 1 (names the route) | {{d own F1b-m K0m}} | {{d cpl F1b-m K0m}} |
| Route 1 minus neutral | {{d own K0m N}} | {{d cpl K0m N}} |
| Route 2 minus neutral | {{d own F1b-m N}} | {{d cpl F1b-m N}} |
| Route 2 minus the true landscape | {{dn own F1b-m T}} | {{dn cpl F1b-m T}} |

*The true missegregation rate is given to every forecast. Above 0: the first forecast is better. Medians over base landscapes; [ ]: 95% interval. The words are explained in section 1. Source: S `ua_diff.tsv`.*

![Differences of the log score on the new and on the pilot landscapes](fig_UA_stage2B/fig1_new_and_pilot.png)

- **Which route is named:** route 2. It is better than route 1 on both sets, and it breaks no guardrail. By the rule only the named route is judged. Beside: route 1, too, is better than default KARST on both sets and holds every guardrail.
- **Verdict on the named route:** "verified on development data". The rule asked for "better than default KARST" on each of the two main sets and for every guardrail. The gain is about a third of the possible one: {{fu ua_diff set=own engine=abm5 arm=F1b-m ref=K0 D}} of {{fu ua_diff set=own engine=abm5 arm=T ref=K0 D}} nat per cell (own) and {{fu ua_diff set=cpl engine=abm5 arm=F1b-m ref=K0 D}} of {{fu ua_diff set=cpl engine=abm5 arm=T ref=K0 D}} (coupled), medians.
- **Against neutral** (all karyotypes equally fit): own landscapes: above, {{dn own F1b-m N}}, with the lower end close to 0. Coupled landscapes: not shown to differ, {{dn cpl F1b-m N}}.
- **At KARST's default missegregation rate** (a user usually does not know the true one): the gain over default KARST holds, {{dn own F1b-m+default K0+default}} (own) and {{dn cpl F1b-m+default K0+default}} (coupled). Against neutral the reading is weaker than at the true rate: own not decided (not known), {{dn own F1b-m+default N+default}}; coupled behind, {{dn cpl F1b-m+default N+default}}.
- **The choice of the route hangs on how the selection signal is measured.** You ruled on 27 December that it is measured from the cells each forecast starts with. Measured from all starting cells, as before, route 2 loses against default KARST: {{s own F1b-m K0 all}} (own) and {{s cpl F1b-m K0 all}} (coupled); more than 0.03 counts as a loss. Then route 1 would have been named, and it would have been verified.

**What the verdict does not cover**

- **"New" means: not used to choose the two routes.** Default KARST, neutral, the true landscape and an early form of the repair had been scored on these landscapes before. The new and the pilot landscapes come from the same simulators.
- **Only data sets where default KARST gives a forecast.** 119 of 754 own data sets (16%) and 237 of 1,080 coupled ones (22%) have none and are left out.
- **"Verified" means better than default KARST,** not better than neutral and not close to the true landscape.
- **How the guardrails were read.** Each keeps the reference it was defined with: three compare with default KARST, the selection signal also with neutral. The rule you accepted on 27 December can also be read as asking that every guardrail is met against neutral too. You were told of this before the opening; no ruling of yours stands. Under that reading neither route passes. In the controls the lower end against neutral is {{f ua_diff set=cA engine=abm5 arm=F1b-m ref=N lo}} (A) and {{f ua_diff set=cB engine=abm5 arm=F1b-m ref=N lo}} (B) for route 2, {{f ua_diff set=cA engine=abm5 arm=K0m ref=N lo}} and {{f ua_diff set=cB engine=abm5 arm=K0m ref=N lo}} for route 1; the bound is −0.02.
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
| Route 1 minus default KARST | {{dn own K0m K0}} | {{dn pown K0m K0}} | {{dn cpl K0m K0}} | {{dn pcpl K0m K0}} |
| Route 2 minus default KARST | {{dn own F1b-m K0}} | {{dn pown F1b-m K0}} | {{dn cpl F1b-m K0}} | {{dn pcpl F1b-m K0}} |
| Route 2 minus route 1 | {{dn own F1b-m K0m}} | {{dn pown F1b-m K0m}} | {{dn cpl F1b-m K0m}} | {{dn pcpl F1b-m K0m}} |
| Route 1 minus neutral | {{dn own K0m N}} | {{dn pown K0m N}} | {{dn cpl K0m N}} | {{dn pcpl K0m N}} |
| Route 2 minus neutral | {{dn own F1b-m N}} | {{dn pown F1b-m N}} | {{dn cpl F1b-m N}} | {{dn pcpl F1b-m N}} |
| Default KARST minus neutral | {{dn own K0 N}} | {{dn pown K0 N}} | {{dn cpl K0 N}} | {{dn pcpl K0 N}} |

*Bases: {{nb own}} new and {{nb pown}} pilot (own), {{nb cpl}} and {{nb pcpl}} (coupled). No test compares new with pilot. Source: S and S2A2 `ua_diff.tsv`.*

- **The gains over default KARST did not vanish on the new landscapes.** For route 2 the value is higher than on the pilot on the own landscapes and lower on the coupled ones.
- **Route 2 against neutral, coupled landscapes:** the values are nearly the same on new and pilot landscapes. The new interval is wider and holds 0, so the word is "not decided" here and was "worse" on the pilot. This is no sign that route 2 became better there.

**By forecast day** (route 2)

| Log score | Day 11 | Day 26 | Day 70 |
| --- | --- | --- | --- |
| Own, minus default KARST | {{day own F1b-m K0 11}} | {{day own F1b-m K0 26}} | {{day own F1b-m K0 70}} |
| Coupled, minus default KARST | {{day cpl F1b-m K0 11}} | {{day cpl F1b-m K0 26}} | {{day cpl F1b-m K0 70}} |
| Own, minus neutral | {{day own F1b-m N 11}} | {{day own F1b-m N 26}} | {{day own F1b-m N 70}} |
| Coupled, minus neutral | {{day cpl F1b-m N 11}} | {{day cpl F1b-m N 26}} | {{day cpl F1b-m N 70}} |

*Source: S `ua_diff_by_day.tsv`.*

- **Against default KARST** the interval lies above 0 on every day in both sets. By the value the gain is smallest on day 70.
- **Against neutral** the interval lies above 0 only on day 26 on the own landscapes. In the other five cells it holds 0: not known.

**By how far ahead the forecast goes** (route 2 minus default KARST; forecast day divided by the training interval)

| Log score | Below 1 | 1 to 3 | Above 3 (day 70 after an 11-day interval) |
| --- | --- | --- | --- |
| Own landscapes | {{f ua_beside_bins set=own arm=F1b-m bin=below1 value}} [{{f ua_beside_bins set=own arm=F1b-m bin=below1 lo}}, {{f ua_beside_bins set=own arm=F1b-m bin=below1 hi}}] | {{f ua_beside_bins set=own arm=F1b-m bin=1to3 value}} [{{f ua_beside_bins set=own arm=F1b-m bin=1to3 lo}}, {{f ua_beside_bins set=own arm=F1b-m bin=1to3 hi}}] | {{f ua_beside_bins set=own arm=F1b-m bin=above3 value}} [{{f ua_beside_bins set=own arm=F1b-m bin=above3 lo}}, {{f ua_beside_bins set=own arm=F1b-m bin=above3 hi}}] |
| Coupled landscapes | {{f ua_beside_bins set=cpl arm=F1b-m bin=below1 value}} [{{f ua_beside_bins set=cpl arm=F1b-m bin=below1 lo}}, {{f ua_beside_bins set=cpl arm=F1b-m bin=below1 hi}}] | {{f ua_beside_bins set=cpl arm=F1b-m bin=1to3 value}} [{{f ua_beside_bins set=cpl arm=F1b-m bin=1to3 lo}}, {{f ua_beside_bins set=cpl arm=F1b-m bin=1to3 hi}}] | {{f ua_beside_bins set=cpl arm=F1b-m bin=above3 value}} [{{f ua_beside_bins set=cpl arm=F1b-m bin=above3 lo}}, {{f ua_beside_bins set=cpl arm=F1b-m bin=above3 hi}}] |

*No rule was set for this table. Source: S `ua_beside_bins.tsv`.*

- **On the coupled landscapes little is gained far ahead:** in the last column the interval reaches down to 0.
- **By design** (three training intervals, three numbers of cells per time point) the interval lies above 0 in all nine designs of both sets. The numbers of cells are 65, 220 and 640. The values run from {{f ua_beside_design set=own arm=F1b-m design_id=T2-i1-d3 value}} to {{f ua_beside_design set=own arm=F1b-m design_id=T2-i2-d1 value}} (own) and from {{f ua_beside_design set=cpl arm=F1b-m design_id=T2-i1-d3 value}} to {{f ua_beside_design set=cpl arm=F1b-m design_id=T2-i3-d1 value}} (coupled). On the coupled landscapes, at each interval, the value is higher the fewer cells were sampled. *(S `ua_beside_design.tsv`)*

## 3. By landscape and missegregation rate

**Own landscapes,** log score, nat per cell

{{table land_own}}

![Own landscapes by driver event and missegregation rate](fig_UA_stage2B/fig2_own_by_landscape.png)

**Coupled landscapes** (missegregation rate 4.9e−4), log score, nat per cell

{{table land_cpl}}

![Coupled landscapes by coupling strength and driver event](fig_UA_stage2B/fig3_coupled_by_landscape.png)

*Missegregation rate per chromosome copy and division. A value without [ ] rests on fewer than 6 bases. No rule was set for these tables; they carry no word. Source: S `ua_by_landscape.tsv`.*

- **Route 2 against default KARST:** every value is above 0, on the own landscapes at each of the three rates for each driver event, on the coupled ones at each coupling strength. Where there is an interval, it lies above 0.
- **Route 2 against neutral, own landscapes:** only for the isolated-karyotype event does the interval over all three rates lie above 0. For the other two events it holds 0. At the middle rate, 4.9e−4, the values for the whole-chromosome and the context-dependent event are below 0, and so they are, by less, at 2.2e−3. These cells rest on 2 or 3 bases each and have no interval.
- **Over the three events together,** route 2 minus neutral is {{rate F1b-m N lit1}} at 1.1e−4 (4 bases), {{rate F1b-m N lit2}} at 4.9e−4 (3 bases) and {{rate F1b-m N lit3}} at 2.2e−3 (4 bases). *(S `ua_by_rate.tsv`)*
- **Route 2 against neutral, coupled landscapes:** the interval lies below 0 at coupling −0.50, with and without a driver event, and, with an event, at the strongest coupling and at −0.25. In the other classes it holds 0.

## 4. At KARST's default missegregation rate

KARST fits and forecasts with 5e−5, while the truth has another rate.

| Log score | Own landscapes | Coupled landscapes | Controls A | Controls B |
| --- | --- | --- | --- | --- |
| Route 1 minus default KARST | {{d own K0m+default K0+default}} | {{d cpl K0m+default K0+default}} | {{d cA K0m+default K0+default}} | {{d cB K0m+default K0+default}} |
| Route 2 minus default KARST | {{d own F1b-m+default K0+default}} | {{d cpl F1b-m+default K0+default}} | {{d cA F1b-m+default K0+default}} | {{d cB F1b-m+default K0+default}} |
| Route 1 minus neutral | {{d own K0m+default N+default}} | {{d cpl K0m+default N+default}} | {{d cA K0m+default N+default}} | {{d cB K0m+default N+default}} |
| Route 2 minus neutral | {{d own F1b-m+default N+default}} | {{d cpl F1b-m+default N+default}} | {{d cA F1b-m+default N+default}} | {{d cB F1b-m+default N+default}} |

*All forecasts of a row at the default rate. Source: S `ua_diff.tsv`.*

- **Against default KARST** both routes are ahead in all four sets. "Ahead" is the strongest word possible here, since there is no forecast with the true landscape at this rate. What share of the possible gain it is, is not known.
- **Route 2 against neutral** reads differently from the true rate on both main sets: it is no longer shown above neutral on the own landscapes, and it is behind neutral on the coupled ones. In the controls it is not decided at either rate.
- **Route 1 against neutral** is behind on the own landscapes here and not decided at the true rate; in controls A it is not decided here and worse at the true rate. On the coupled landscapes and in controls B it lies below neutral at both rates.
- Neutral has the same default missegregation rate here, but the true growth level. A user does not have that level.

## 5. Guardrails and controls

| Guardrail | Bound | Route 1, own | Route 1, coupled | Route 2, own | Route 2, coupled |
| --- | --- | --- | --- | --- | --- |
| Error at frequent karyotypes: at most 1.05 times that of default KARST | {{fu ua_guardrails C=K0m set=own id=error_at_frequent_karyotypes bound}} (own); {{fu ua_guardrails C=K0m set=cpl id=error_at_frequent_karyotypes bound}} (coupled) | {{fu ua_guardrails C=K0m set=own id=error_at_frequent_karyotypes value}} {{gs K0m own frequent}} | {{fu ua_guardrails C=K0m set=cpl id=error_at_frequent_karyotypes value}} {{gs K0m cpl frequent}} | {{fu ua_guardrails C=F1b-m set=own id=error_at_frequent_karyotypes value}} {{gs F1b-m own frequent}} | {{fu ua_guardrails C=F1b-m set=cpl id=error_at_frequent_karyotypes value}} {{gs F1b-m cpl frequent}} |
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

- **Every guardrail holds for both routes.** No forecast failed and none is without a score.
- **Route 1 on the coupled landscapes** passes the selection signal here and did not on the pilot. No test compares the two, and the cause is not known. Its state carries the mark "hangs on the resampling", because the lower end against default KARST is within 0.01 of 0; the rule does not read that end.
- **The second part of the signal rule is weak:** it only asks that no loss is shown. Here it is not needed: measured by the rule, both routes lie above default KARST with the whole interval on both sets.
- **Measured from all starting cells,** route 2 lies below default KARST with the whole interval on both sets. Default KARST leaves starting cells out, and measured this way that gap counts as movement. Which way of measuring is right is a choice, not a result.
- **Controls, both routes against default KARST:** better in A and in B. On the new bases of B alone the interval lies above 0; A has only 3 new bases, so no interval.
- **Controls against neutral** (beside, all bases): route 1 is worse in both, {{dn cA K0m N}} (A) and {{dn cB K0m N}} (B); route 2 is not decided, {{dn cA F1b-m N}} and {{dn cB F1b-m N}}. *(S `ua_diff.tsv`)*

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

- **Frequent karyotypes:** both routes have a lower median error than default KARST on both sets. On the coupled landscapes neutral's error is about half of route 2's.
- **Starting cells:** default KARST and route 1 begin without the cells whose karyotype is not on KARST's map. Route 2 begins with all of them.
- **alfak:** in this table all three forecasts of KARST score above both builds of alfak, with the whole interval. Data sets without an alfak forecast are not in it. This is not the confirmation that waits in the separate line on alfak: no rule was fixed for it beforehand.

## 7. Data, checks, compute

- **Data:** 1,686 data sets, as the rules file had counted before: {{nd own}} own, {{nd cpl}} coupled, {{nd cA}} and {{nd cB}} controls. On the coupled landscapes 6 have no valid truth on day 26 and 15 on day 70. No forecast failed, and no score or distance is missing.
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
6. **Most of the way to the true landscape is left:** route 2 stays {{dn own F1b-m T}} (own) and {{dn cpl F1b-m T}} (coupled) behind it. This stage does not split that distance into causes.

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
