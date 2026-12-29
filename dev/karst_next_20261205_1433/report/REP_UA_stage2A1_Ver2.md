# KARST's forecast at the model's own growth level, and with every starting cell

For Tao. Line UA, stage 2A-1. Author: agent `UA_2A.8`, 26 December 2026, who wrote none of the code, the scoring or the recomputation. Development simulations only; no real data. The numbers from the score tables were put in by script; sources stand under each table and in section 12.

Version 2, against version 1: section 4 is filled (a reading made after the results were seen); the measure is named wherever a forecast is called better or worse; some wording and one column label are corrected. No number of version 1 changed.

## First page

**The growth level (your decision 3 at stop G1).** The growth level is the mean division rate. Default KARST takes the level at which the population grows 40-fold over the training interval. "KARST at the model's own growth level" takes the level of its own fit, which assumes one division per day as baseline. The map is the same otherwise.

| Set | Bases | Data sets | KARST at the model's level minus default KARST | Left to neutral | Left to the true landscape |
| --- | --- | --- | --- | --- | --- |
| Own landscapes | 12 | 120 | +0.101 [+0.053, +0.153] **ahead** | −0.094 [−0.304, +0.104] not decided (not known) | −0.954 [−1.564, −0.701] |
| Coupled landscapes | 6 | 168 | +0.115 [+0.075, +0.137] **better** | −0.526 [−0.589, −0.392] worse | −0.911 [−1.058, −0.836] |
| Controls A | 6 | 24 | +0.156 [+0.024, +0.323] **better** | −0.215 [−0.783, +0.082] not decided (not known) | −0.837 [−1.223, −0.069] |
| Controls B | 6 | 26 | +0.187 [+0.002, +0.312] **better** | −0.358 [−1.115, −0.254] worse | −0.987 [−2.987, −0.327] |

*Log score, nat per cell; above 0 = the first forecast is better. Medians over bases; [ ]: 95% interval. Base: one simulated base landscape. Controls A and B: own landscapes without a driver event, two backgrounds. Source: S `ua_diff.tsv`, `ua_counts.tsv`.*

- The change **raises the log score in all four sets**. By the medians that is, on the main sets, about 10% (own) and 11% (coupled) of the way from default KARST to the true landscape. On the own landscapes the word is "ahead": the gain is shown, but its size is just short of the 10% line.
- **Most of the gap is left.** On the log score, KARST at the model's level is worse than neutral (all karyotypes equally fit, true level) on the coupled landscapes; on the own ones the order is not known.

**Does it help to let every starting cell take part?** On KARST's map only 61 [49, 95] % (own) and 52 [42, 65] % (coupled) of the starting cells have a place; the others are dropped from the forecast. Three forms put them back. They differ in the value given to a starting karyotype that is off the map:

- **First form:** one constant, the cell-weighted mean value of the starting cells on the map.
- **Second form:** the fit's own value where the fit has one; one common observed level for all karyotypes that the fit left out.
- **Third form:** as the second, but the karyotypes left out get different values, from KARST's own trend by chromosome copy number.

**Two measures point in different directions.** The **log score** asks how probable the true cells are under the forecast. The **selection signal** (Fig. 2d) asks something else: over the data sets, does the forecast move far from the starting population where the true population moves far? It is a rank correlation of the two distances (Wasserstein distance on chromosome copy numbers); 1 = same order.

| Set | Form | Log score minus KARST at the model's level | Log score minus neutral | Selection signal minus default KARST |
| --- | --- | --- | --- | --- |
| Own landscapes | First | +0.205 [+0.068, +0.406] **better** | +0.116 [+0.008, +0.294] better | −0.344 [−0.510, −0.186] **line broken** |
| Own landscapes | Second | +0.169 [+0.067, +0.337] **better** | +0.080 [+0.004, +0.252] ahead | −0.193 [−0.370, −0.052] **line broken** |
| Own landscapes | Third | +0.178 [+0.068, +0.341] **better** | +0.080 [+0.006, +0.257] ahead | −0.181 [−0.346, −0.051] **line broken** |
| Coupled landscapes | First | +0.402 [+0.303, +0.429] **better** | −0.110 [−0.197, −0.066] worse | −0.267 [−0.400, −0.140] **line broken** |
| Coupled landscapes | Second | +0.419 [+0.296, +0.441] **better** | −0.088 [−0.199, −0.064] worse | −0.011 [−0.092, +0.063] line holds |
| Coupled landscapes | Third | +0.413 [+0.302, +0.443] **better** | −0.101 [−0.184, −0.065] worse | −0.007 [−0.069, +0.060] line holds |

*All at the model's level. "Line": the selection signal may lie at most 0.03 below that of default KARST (point value). Source: S `ua_diff.tsv`, `ua_fig2d.tsv`, `ua_guardrails.tsv`.*

- **Log score:** all three forms are better than KARST at the model's level, on both main sets.
- **Selection signal:** on the own landscapes all three forms lose, and each interval lies wholly below the line. On the coupled ones the first form loses too. For the second and third form there, a loss is not shown, and not excluded.
- **By forecast day** the loss on the own landscapes is largest on day 11 and smallest on day 70 (section 3).

Neither measure is the truth about a forecast; they ask different things. Why the signal falls is not known from these tables; section 4 has one more reading on it.

**Where the ladder ends: KARST at the model's own growth level, without any of the three forms.** Each form met the score condition and was stopped by the selection signal. On the log score, this configuration is not shown to be better than neutral in any of the four sets. On the selection signal it is above neutral on both main sets (own +0.584 [+0.325, +0.959], coupled +0.174 [+0.002, +0.373]); in the controls that is not known.

**Guardrails.** KARST at the model's level breaks none. The forms break only the guardrails on the selection signal. None was unreadable.

**What could turn a conclusion**

- **The weight of one guardrail.** The spec wants every guardrail to hold on both main sets. On the coupled landscapes alone, the second and the third form hold all of theirs.
- **One guardrail state hangs on the resampling.** On the coupled landscapes, the selection signal of KARST at the model's level is above neutral by +0.174 [+0.002, +0.373]. With other resampling draws this state changed. If it counted as broken, KARST at the model's level would break a guardrail alone, and by the spec no form could move up on the ladder's word. The ladder would end at the same place, and you would decide.
- **A second reading of the selection signal (made after the results were seen; section 4).** Default KARST begins without the starting cells off its map. On the own landscapes the distance this makes at day 0, before any forecast, has nearly the signal of default KARST by itself: 0.88, 0.78 and 0.72 on days 11, 26 and 70, against 0.93, 0.84 and 0.77. Measured from its own start, KARST at the model's level has a lower signal than default KARST (−0.203 [−0.323, −0.095]). The second and third form are then not shown to differ from it; the first is lower. This compares two rankings and splits nothing into parts; KARST at the model's level and the forms begin with different cells, so their difference holds the starting cells too. It decides nothing, and the rule stands.
- **Better than neutral on the log score, on the own landscapes, is fragile.** In the simulation the forms score above neutral (+0.116 [+0.008, +0.294], +0.080 [+0.004, +0.252], +0.080 [+0.006, +0.257]). With the calculation of expected cell numbers the intervals just reach 0: not known.
- **Few bases:** 12, 6, 6 and 6. The least that can be read is 6. All data have been used in development: this is a choice, not a confirmation.

## 1. How to read the numbers

- **S** is the folder of the score tables, **Z** that of the check sheet (section 12). **The spec** is `design/D_UA_STAGE2A_r3.md`.
- **Sign:** "X minus Y" above 0 means that X is better, for the log score and for the selection signal. For the Wasserstein distance and the error at frequent karyotypes, lower is better.
- **Values** are medians over bases of base means. The selection signal is one correlation over all data sets of a set per forecast day, averaged over days 11, 26 and 70.
- **Intervals:** 95%, 10,000 resamples of whole bases. Each number has its own; two overlapping intervals do not test a difference.
- **Words.** They are read on the log score only. The yardstick is the possible gain: true landscape minus the forecast compared against. *No difference*: the whole interval lies within 10% of it; this comes first, even if the interval lies wholly above or below 0. *Better*: interval above 0 and a gain of more than 10%. *Ahead*: interval above 0, gain smaller. *Worse* and *behind*: the same below 0. *Not decided*: none of these. Against the true landscape there is no possible gain, so the word is always "behind".
- **"Not decided" means not known.** It never means that there is no effect.
- **Simulation** = the mean of five runs of the forecast engine. It decides. **Propagator** = a calculation of expected cell numbers without random runs (section 9). It stands beside.
- A table without a word is a description. No rule was set for it before the scoring.

## 2. The growth level

| Set | Training interval, days | Bases per design | Default KARST's level over the true one | The model's level over the true one | Map values of 0 or less at default KARST's level, % | Starting cells above one division per day at the model's level, % |
| --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | 11 | 8 to 12 | 0.43 to 0.52 | 1.26 to 1.47 | 0 | 75 to 85 |
| Own landscapes | 26 | 10 to 12 | 0.15 to 0.26 | 0.90 to 1.24 | 20 to 98 | 76 to 91 |
| Own landscapes | 70 | 10 to 12 | 0.08 to 0.15 | 0.77 to 1.00 | 80 to 100 | 72 to 94 |
| Coupled landscapes | 11 | 5 to 6 | 0.26 to 0.34 | 0.67 to 0.83 | 0 | 86 to 92 |
| Coupled landscapes | 26 | 6 | 0.12 to 0.19 | 0.57 to 0.76 | 1 to 10 | 61 to 85 |
| Coupled landscapes | 70 | 4 to 6 | 0.02 to 0.08 | 0.38 to 0.60 | 36 to 89 | 69 to 80 |
| Controls A | 11 | 2 to 4 | 0.61 to 0.67 | 1.63 to 1.77 | 0 | 44 to 81 |
| Controls A | 26 | 2 to 5 | 0.28 to 0.33 | 1.50 to 1.86 | 0 to 5 | 40 to 78 |
| Controls A | 70 | 1 to 3 | 0.17 to 0.19 | 1.36 to 1.57 | 29 to 37 | 69 to 100 |
| Controls B | 11 | 2 to 5 | 0.57 to 0.73 | 1.58 to 2.08 | 0 | 60 to 74 |
| Controls B | 26 | 2 to 5 | 0.25 to 0.27 | 1.51 to 1.76 | 0 to 93 | 35 to 46 |
| Controls B | 70 | 1 to 3 | 0.15 to 0.20 | 1.33 to 1.52 | 53 to 100 | 88 to 95 |

*Medians over bases, per design; the range is over the three depths (numbers of cells per time point). 1 = right. Bases per design: from the least to the most; a design with fewer than 6 is shown, not read. Source: S `ua_levels.tsv`.*

- Default KARST's level is too low in every design, and falls with the training interval. The model's level changes with it by a much smaller factor. It is too low on the coupled landscapes, on both sides of 1 on the own ones, and too high in the controls.
- At default KARST's level, 29% to 100% of the map values are 0 or less after 70 days, by set and depth; after 26 days it differs much by set and depth. The engine lets such karyotypes stand still. At the model's level this cannot happen.
- **To know:** at the model's level a large share of the starting cells divides more than once per day. There the engine warns that its time step may be too large. What this does to the forecasts was not measured.

**Neutral at three levels.** All values are equal, so any difference is the level alone (propagator):

| Set | Neutral at default KARST's level minus neutral | Neutral at the model's level minus neutral |
| --- | --- | --- |
| Own landscapes | 0.000 [−0.099, +0.268] not decided (not known) | +0.020 [+0.001, +0.039] no difference |
| Coupled landscapes | −0.125 [−0.179, −0.090] worse | −0.001 [−0.018, +0.014] no difference |
| Controls A | −0.162 [−0.222, −0.026] worse | +0.043 [+0.009, +0.114] better |
| Controls B | −0.024 [−0.159, +0.049] not decided (not known) | +0.005 [−0.093, +0.028] not decided (not known) |

*Source: S `ua_diff.tsv`, `engine` det.*

On the log score, on both main sets, a neutral forecast at the model's level is as good as one at the true level, within the 10% margin. At default KARST's level it is worse on the coupled landscapes; on the own ones that is not known.

## 3. The ladder, step by step

| Step | Tested | Own landscapes | Coupled landscapes | Score condition met | Guardrails that do not hold | Result |
| --- | --- | --- | --- | --- | --- | --- |
| Level | KARST at the model's level, against default KARST | +0.101 [+0.053, +0.153] ahead | +0.115 [+0.075, +0.137] better | yes | all hold | taken |
| Start | First form, against KARST at the model's level | +0.205 [+0.068, +0.406] better | +0.402 [+0.303, +0.429] better | yes | Own landscapes: selection signal too far below default KARST; Coupled landscapes: selection signal not above neutral; Coupled landscapes: selection signal too far below default KARST | stays out; KARST at the model's level remains |
| Start | Second form, against KARST at the model's level | +0.169 [+0.067, +0.337] better | +0.419 [+0.296, +0.441] better | yes | Own landscapes: selection signal too far below default KARST | stays out; KARST at the model's level remains |
| Start | Third form, against KARST at the model's level | +0.178 [+0.068, +0.341] better | +0.413 [+0.302, +0.443] better | yes | Own landscapes: selection signal too far below default KARST | stays out; KARST at the model's level remains |

*Log score of the simulation. Source: S `ua_ladder.tsv`, `ua_diff.tsv`, `ua_guardrails.tsv`.*

The level is taken for consistency, not for its score; only "worse" on the log score on both sets would have stopped it. A form moves up if, on the log score, it is "better" on one main set and at least "ahead" on the other, and every guardrail holds. A form that fails is skipped and the next is tested. No row is shown without a decision.

**The guardrails, against default KARST or neutral**

| Set | Guardrail | KARST at the model's level | First form | Second form | Third form |
| --- | --- | --- | --- | --- | --- |
| Controls A | Log score against default KARST: lower interval end at least −0.02 | +0.024 holds | +0.067 holds | +0.067 holds | +0.067 holds |
| Controls B | the same | +0.002 holds | +0.197 holds | +0.199 holds | +0.199 holds |
| Own landscapes | Selection signal against neutral: lower interval end above 0 | +0.325 holds | +0.033 holds | +0.193 holds | +0.207 holds |
| Own landscapes | Selection signal against default KARST: point value at least −0.03 | 0.000 holds | −0.344 **broken** | −0.193 **broken** | −0.181 **broken** |
| Own landscapes | Error at frequent karyotypes: at most 1.05 times that of default KARST | 0.075 (at most 0.105) holds | 0.070 (at most 0.105) holds | 0.077 (at most 0.105) holds | 0.076 (at most 0.105) holds |
| Coupled landscapes | Selection signal against neutral: lower interval end above 0 | +0.002 holds | −0.219 **broken** | +0.016 holds | +0.041 holds |
| Coupled landscapes | Selection signal against default KARST: point value at least −0.03 | −0.006 holds | −0.267 **broken** | −0.011 holds | −0.007 holds |
| Coupled landscapes | Error at frequent karyotypes: at most 1.05 times that of default KARST | 0.039 (at most 0.056) holds | 0.027 (at most 0.056) holds | 0.033 (at most 0.056) holds | 0.032 (at most 0.056) holds |
| All four | At most 5% of the scores missing; every record passes its check | 0% holds | 0% holds | 0% holds | 0% holds |

*Frequent karyotypes: those KARST's fit treats as majors, with starting cells. Source: S `ua_guardrails.tsv`; intervals: figure 1 and section 5.*

Against KARST at the model's level instead of default KARST, the selection signal of the forms reads the same: −0.344 [−0.510, −0.186], −0.193 [−0.372, −0.055] and −0.181 [−0.348, −0.049] on the own landscapes, −0.261 [−0.391, −0.123], −0.006 [−0.088, +0.075] and −0.001 [−0.064, +0.075] on the coupled ones.

![Figure 1](fig_UA_stage2A1/fig1_two_directions.png)

*Figure 1. Dashed: the line of the guardrail, 0.03 below default KARST. Some intervals are smaller than the marks. Source: S `ua_diff.tsv`, `ua_fig2d.tsv`, `engine` abm5, `ref` K0.*

**The selection signal itself, by forecast day** (the tables hold no interval by day)

| Set | Forecast day | Default KARST | KARST at the model's level | First form | Second form | Third form | Neutral | True landscape |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | 11 | 0.93 | 0.92 | 0.38 | 0.58 | 0.62 | 0.31 | 0.91 |
| Own landscapes | 26 | 0.84 | 0.84 | 0.51 | 0.68 | 0.68 | 0.23 | 0.90 |
| Own landscapes | 70 | 0.77 | 0.77 | 0.61 | 0.70 | 0.69 | 0.25 | 0.86 |
| Coupled landscapes | 11 | 0.73 | 0.72 | 0.23 | 0.67 | 0.70 | 0.34 | 0.94 |
| Coupled landscapes | 26 | 0.55 | 0.55 | 0.32 | 0.55 | 0.54 | 0.37 | 0.93 |
| Coupled landscapes | 70 | 0.36 | 0.36 | 0.30 | 0.39 | 0.40 | 0.40 | 0.75 |

*Source: S `ua_fig2d_by_day.tsv`, `rho_a`, `rho_b`.*

![Figure 2](fig_UA_stage2A1/fig2_selection_by_day.png)

*Figure 2. KARST at the model's level is not drawn: it differs from default KARST by less than 0.01 on every day. Source: as the table.*

- **Own landscapes, against default KARST:** the first form changes the signal by −0.55, −0.33 and −0.15 on days 11, 26 and 70; the second by −0.35, −0.16 and −0.07; the third by −0.31, −0.16 and −0.08.
- **Coupled landscapes:** the first form by −0.50, −0.24 and −0.07; the second by −0.06, 0.00 and +0.02; the third by −0.03, −0.02 and +0.03.
- On the own landscapes default KARST's signal is not shown to differ from that of the true landscape (true minus default +0.044 [−0.023, +0.119]). On the coupled ones it is lower (true minus default +0.323 [+0.255, +0.401]).
- The log score has no table by forecast day. The nearest reading is forecast day over training interval (section 6).

## 4. Made after the results were seen

**The question.** Default KARST's forecast begins without the starting cells that are off its map. Leaving them out is itself a distance from the starting population, there at day 0, before any forecast. How large is it, and how strong a selection signal does it carry alone?

| Set | Forecast day | Day-0 distance, % of the predicted one | Default KARST | Day-0 distance alone | KARST at the model's level | The same, own start | First form | Second form | Third form |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | 11 | 42 [2, 96] | 0.93 | 0.88 | 0.92 | 0.71 | 0.38 | 0.58 | 0.62 |
| Own landscapes | 26 | 33 [1, 90] | 0.84 | 0.78 | 0.84 | 0.65 | 0.51 | 0.68 | 0.68 |
| Own landscapes | 70 | 26 [0, 82] | 0.77 | 0.72 | 0.77 | 0.57 | 0.61 | 0.70 | 0.69 |
| Own landscapes | Difference to default KARST |  | 0 | −0.054 [−0.124, −0.005] | 0.000 [−0.007, +0.008] | −0.203 [−0.323, −0.095] | −0.344 [−0.510, −0.186] | −0.193 [−0.370, −0.052] | −0.181 [−0.346, −0.051] |
| Own landscapes | Difference to KARST at the model's level, own start |  |  |  |  | 0 | −0.141 [−0.304, −0.016] | +0.010 [−0.205, +0.207] | +0.022 [−0.183, +0.209] |
| Coupled landscapes | 11 | 89 [60, 98] | 0.73 | 0.60 | 0.72 | 0.34 | 0.23 | 0.67 | 0.70 |
| Coupled landscapes | 26 | 77 [44, 92] | 0.55 | 0.49 | 0.55 | 0.27 | 0.32 | 0.55 | 0.54 |
| Coupled landscapes | 70 | 61 [30, 84] | 0.36 | 0.44 | 0.36 | 0.21 | 0.30 | 0.39 | 0.40 |
| Coupled landscapes | Difference to default KARST |  | 0 | −0.038 [−0.106, +0.046] | −0.006 [−0.018, +0.003] | −0.276 [−0.356, −0.194] | −0.267 [−0.400, −0.140] | −0.011 [−0.092, +0.063] | −0.007 [−0.069, +0.060] |
| Coupled landscapes | Difference to KARST at the model's level, own start |  |  |  |  | 0 | +0.010 [−0.043, +0.057] | +0.265 [+0.199, +0.334] | +0.270 [+0.210, +0.335] |

*Days: the signal, no interval. "Difference": mean over the three days, with interval. "Day-0 distance": from all starting cells to those with a place on KARST's map. "Own start": distance from the cells the forecast begins with. The forms begin with all starting cells, so their distance is from their own start already. Its share: of the predicted distance of KARST at the model's level, which begins with the same cells as default KARST; median [quartiles] over data sets. Source: X `x1_by_day.tsv`, `x1_diff.tsv`, `x1_jump_share.tsv`; the forms minus default KARST: S `ua_fig2d.tsv`. Controls: appendix B11.*

- **Size.** 90 of 120 own and all 168 coupled data sets have such a distance. Its share of the predicted distance falls with the forecast day, by the median, and varies widely between data sets.
- **Its signal alone.** On the own landscapes it is lower than that of default KARST, by little; on the coupled ones a difference is not shown. **This compares two rankings. It does not split default KARST's signal into parts.** The day-0 distance is one value per data set, used on all three days, and it carries whatever else differs between data sets.
- **From its own start,** KARST at the model's level has a lower signal than default KARST on both main sets.
- **The forms against that.** On the own landscapes the first form is lower; for the second and third a difference is not known. On the coupled ones the second and third form are higher; for the first a difference is not known.

**What this does not show**

- It was made after the results were seen. It decides nothing. The guardrail reads the distances from all starting cells; that rule and its result stand.
- KARST at the model's level and the forms begin with different cells. Their difference holds the starting cells as well as the way the forecast moves.
- The distance from the forecast's own start is compared with a true distance that is measured from all starting cells.
- Why data sets with a larger day-0 distance tend to be those where the truth moves far is not known.
- It does not show that the forms are right.

## 5. All forecasts, by set

| Set | Forecast | Log score minus default KARST | Log score minus neutral | Selection signal minus default KARST | Selection signal minus neutral | Wasserstein distance | Error at frequent karyotypes |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | Default KARST | 0 | −0.245 [−0.396, +0.037] not decided (not known) | 0 | +0.58 [+0.33, +0.96] | 1.56 [0.95, 1.96] | 0.100 |
| Own landscapes | KARST at the model's level | +0.101 [+0.053, +0.153] ahead | −0.094 [−0.304, +0.104] not decided (not known) | 0.00 [−0.01, +0.01] | +0.58 [+0.33, +0.96] | 1.53 [0.94, 1.91] | 0.075 |
| Own landscapes | First form | +0.358 [+0.219, +0.436] better | +0.116 [+0.008, +0.294] better | −0.34 [−0.51, −0.19] | +0.24 [+0.03, +0.53] | 1.38 [0.93, 1.61] | 0.070 |
| Own landscapes | Second form | +0.286 [+0.214, +0.394] better | +0.080 [+0.004, +0.252] ahead | −0.19 [−0.37, −0.05] | +0.39 [+0.19, +0.68] | 1.39 [0.92, 1.64] | 0.077 |
| Own landscapes | Third form | +0.287 [+0.219, +0.402] better | +0.080 [+0.006, +0.257] ahead | −0.18 [−0.35, −0.05] | +0.40 [+0.21, +0.70] | 1.43 [0.91, 1.68] | 0.076 |
| Own landscapes | Neutral | +0.245 [−0.037, +0.396] not decided (not known) | 0 | −0.58 [−0.96, −0.33] | 0 | 1.52 [1.13, 1.88] | 0.074 |
| Own landscapes | True landscape | +1.034 [+0.859, +1.719] better | +0.839 [+0.614, +1.383] better | +0.04 [−0.02, +0.12] | +0.63 [+0.38, +0.98] | 1.07 [0.52, 1.38] | 0.018 |
| Coupled landscapes | Default KARST | 0 | −0.627 [−0.726, −0.481] worse | 0 | +0.18 [+0.01, +0.37] | 2.72 [2.43, 3.30] | 0.053 |
| Coupled landscapes | KARST at the model's level | +0.115 [+0.075, +0.137] better | −0.526 [−0.589, −0.392] worse | −0.01 [−0.02, 0.00] | +0.17 [0.00, +0.37] | 2.69 [2.41, 3.28] | 0.039 |
| Coupled landscapes | First form | +0.490 [+0.411, +0.560] better | −0.110 [−0.197, −0.066] worse | −0.27 [−0.40, −0.14] | −0.09 [−0.22, +0.07] | 2.56 [2.32, 3.12] | 0.027 |
| Coupled landscapes | Second form | +0.506 [+0.403, +0.574] better | −0.088 [−0.199, −0.064] worse | −0.01 [−0.09, +0.06] | +0.17 [+0.02, +0.35] | 2.56 [2.27, 3.09] | 0.033 |
| Coupled landscapes | Third form | +0.495 [+0.410, +0.580] better | −0.101 [−0.184, −0.065] worse | −0.01 [−0.07, +0.06] | +0.17 [+0.04, +0.34] | 2.55 [2.25, 3.10] | 0.032 |
| Coupled landscapes | Neutral | +0.627 [+0.481, +0.726] better | 0 | −0.18 [−0.37, −0.01] | 0 | 2.74 [2.39, 3.28] | 0.012 |
| Coupled landscapes | True landscape | +1.025 [+0.927, +1.179] better | +0.411 [+0.329, +0.558] better | +0.32 [+0.26, +0.40] | +0.50 [+0.40, +0.63] | 1.91 [1.71, 2.41] | 0.007 |
| Controls A | Default KARST | 0 | −0.339 [−0.999, −0.081] worse | 0 | +0.01 [−0.24, +0.37] | 1.57 [0.86, 2.75] | 0.048 |
| Controls A | KARST at the model's level | +0.156 [+0.024, +0.323] better | −0.215 [−0.783, +0.082] not decided (not known) | 0.00 [−0.01, +0.04] | +0.01 [−0.24, +0.37] | 1.53 [0.84, 2.70] | 0.035 |
| Controls A | First form | +0.400 [+0.067, +0.674] better | −0.042 [−0.326, +0.089] not decided (not known) | −0.50 [−0.85, −0.16] | −0.49 [−1.01, +0.10] | 1.46 [0.82, 2.60] | 0.018 |
| Controls A | Second form | +0.380 [+0.067, +0.678] better | −0.058 [−0.321, +0.085] not decided (not known) | −0.43 [−0.94, −0.14] | −0.42 [−1.06, +0.14] | 1.44 [0.81, 2.60] | 0.021 |
| Controls A | Third form | +0.402 [+0.067, +0.691] better | −0.038 [−0.308, +0.087] not decided (not known) | −0.27 [−0.82, −0.05] | −0.26 [−1.06, +0.25] | 1.46 [0.81, 2.62] | 0.019 |
| Controls A | Neutral | +0.339 [+0.081, +0.999] better | 0 | −0.01 [−0.36, +0.25] | 0 | 1.60 [0.88, 2.51] | 0.010 |
| Controls A | True landscape | +1.100 [+0.093, +1.439] better | +0.375 [+0.011, +0.826] better | −0.01 [−0.18, +0.21] | 0.00 [−0.29, +0.49] | 1.19 [0.60, 2.31] | 0.008 |
| Controls B | Default KARST | 0 | −0.577 [−1.396, −0.256] worse | 0 | +0.05 [−0.14, +0.44] | 1.27 [0.73, 3.18] | 0.067 |
| Controls B | KARST at the model's level | +0.187 [+0.002, +0.312] better | −0.358 [−1.115, −0.254] worse | +0.02 [0.00, +0.04] | +0.07 [−0.13, +0.44] | 1.28 [0.72, 3.13] | 0.056 |
| Controls B | First form | +0.388 [+0.197, +1.194] better | −0.083 [−0.341, −0.026] worse | −0.26 [−0.61, 0.00] | −0.20 [−0.42, +0.17] | 1.30 [0.72, 2.71] | 0.053 |
| Controls B | Second form | +0.381 [+0.199, +1.126] better | −0.126 [−0.368, −0.029] worse | −0.10 [−0.25, +0.03] | −0.05 [−0.19, +0.28] | 1.27 [0.72, 2.60] | 0.078 |
| Controls B | Third form | +0.382 [+0.199, +1.139] better | −0.113 [−0.368, −0.028] worse | −0.10 [−0.26, +0.03] | −0.05 [−0.19, +0.34] | 1.27 [0.72, 2.63] | 0.078 |
| Controls B | Neutral | +0.577 [+0.256, +1.396] better | 0 | −0.05 [−0.44, +0.14] | 0 | 1.57 [0.82, 2.73] | 0.047 |
| Controls B | True landscape | +1.205 [+0.329, +3.268] better | +0.629 [+0.073, +1.872] better | +0.12 [−0.02, +0.37] | +0.17 [+0.05, +0.62] | 1.04 [0.22, 2.11] | 0.014 |

*First to third form: all starting cells take part, at the model's level. Wasserstein distance: forecast to true population. Error at frequent karyotypes: mean absolute error of their cell shares, median over bases, no interval in the tables. Source: S `ua_diff.tsv`, `ua_fig2d.tsv`, `ua_w1.tsv`, `ua_per_major.tsv`.*

- **On the log score, every forecast is behind the true landscape in every set.** On the selection signal the true landscape is above default KARST on the coupled landscapes; on the own ones and in the controls that is not known.
- **Controls.** On the log score all three forms are better than KARST at the model's level there too. Their selection signal lies below that of default KARST in controls A, with the whole interval; in controls B that is not known. No guardrail reads the signal in the controls.
- **Error at frequent karyotypes.** On the main sets it is lower than default KARST's for the forms, by the point value. **In controls B it is higher for the second and third form,** 1.17 and 1.17 times. This guardrail is read on the main sets only.
- **Wasserstein distance.** On the main sets the point values of the forms are a little below default KARST's. The tables hold no interval for the difference: not known.
- **The forms at default KARST's level** were scored beside (appendix B1). Against KARST at the model's level, on the log score, they are "better" on the coupled landscapes and "not decided" on the own ones. The first of them is the repair of the gap report.

## 6. By design and by forecast horizon

The tables have **no reading by missegregation rate**.

![Figure 3](fig_UA_stage2A1/fig3_score_by_horizon.png)

*Figure 3. "Above 3" is day 70 after an 11-day interval only. Some intervals are smaller than the marks. Source: S `ua_beside_bins.tsv`.*

On both main sets the gain of the forms in log score is largest, by the point value, where the forecast day lies below the training interval. It is smallest above 3; on the coupled landscapes there is almost nothing left there (third form +0.005 [+0.002, +0.036]).

**Log score minus default KARST, by training interval and depth:** KARST at the model's level; the three forms, from the lowest to the highest (bases)

| Set | Training interval | Depth 1 | Depth 2 | Depth 3 |
| --- | --- | --- | --- | --- |
| Own landscapes | 11 days | +0.18; +0.21 (8) | +0.04; +0.10 to +0.17 (11) | +0.07; +0.21 to +0.24 (12) |
| Own landscapes | 26 days | +0.04; +0.09 (11) | +0.13; +0.36 to +0.41 (10) | +0.12; +0.18 to +0.25 (12) |
| Own landscapes | 70 days | +0.05; +0.18 to +0.23 (10) | +0.15; +0.37 to +0.55 (11) | +0.10; +0.29 to +0.37 (12) |
| Coupled landscapes | 11 days | +0.04; +0.53 to +0.65 (5) | +0.04; +0.33 to +0.35 (6) | +0.07; +0.20 (6) |
| Coupled landscapes | 26 days | +0.03; +0.78 to +0.79 (6) | +0.11; +0.44 to +0.48 (6) | +0.10; +0.32 to +0.36 (6) |
| Coupled landscapes | 70 days | +0.64; +0.91 to +0.95 (4) | +0.17; +0.87 to +0.92 (6) | +0.15; +0.38 to +0.39 (6) |

*Medians over bases. Depth 1 to 3: the three numbers of cells per time point. No word is set here. Fewer than 6 bases: not read. Intervals: appendix B6. Source: S `ua_beside_design.tsv`.*

## 7. Error of the relative values

**What the number is.** Take the karyotypes that a map and the true population share. Let selection alone act until the forecast day. The number says how far wrong relative values push the shares away from the true ones; 0 = no error. The table gives its **ratio to the same number for equal values on the same map: below 1 means closer to the truth than equal values.**

| Set | Forecast day | Units | Default KARST, map values | Default KARST, values the engine uses | KARST at the model's level | First form | Second form | Third form | Added karyotypes only: second form | Added karyotypes only: third form |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | 11 | 118 | 0.56 | 0.68 | 0.56 | 0.57 | 0.57 | 0.57 | 1.05 | 1.05 |
| Own landscapes | 26 | 114 | 0.71 | 0.83 | 0.71 | 0.74 | 0.71 | 0.71 | 0.97 | 0.96 |
| Own landscapes | 70 | 94 | 0.79 | 0.88 | 0.79 | 0.79 | 0.80 | 0.80 | 1.00 | 0.97 |
| Coupled landscapes | 11 | 167 | 0.92 | 0.92 | 0.92 | 0.95 | 0.96 | 0.95 | 1.03 | 0.88 |
| Coupled landscapes | 26 | 153 | 0.91 | 0.92 | 0.91 | 0.95 | 0.96 | 0.94 | 1.15 | 0.99 |
| Coupled landscapes | 70 | 74 | 0.93 | 0.93 | 0.93 | 0.93 | 0.95 | 0.93 | 1.03 | 0.97 |

*Medians over bases; the tables hold no interval for a ratio. "Values the engine uses": a value below zero acts as zero. Units with fewer than two shared karyotypes are left out; the added karyotypes are read on fewer units still. The added karyotypes under the first form have one value, so their ratio is 1 by construction. Source: S `kh/ua_kh.tsv`.*

- **Own landscapes:** values below zero that act as zero make default KARST's error larger, by the point value on all three days. At the model's level this loss is gone. On the coupled landscapes it is hardly there.
- **The forms change no value on KARST's map.** On the common karyotypes the error is that of KARST at the model's level.
- **Added karyotypes:** on the two main sets, by forecast day, the values of the second and third form are, by the point value, 0.88 to 1.15 times as far from the truth as equal values: closer in some rows, further away in others. In the controls it is 0.77 to 1.25 times by day.
- **What is left is large in numbers.** On day 70 the error at the model's level is 32.5 [23.4, 38.8] nat on own landscapes (equal values: 38.3) and 37.9 [18.6, 48.4] on coupled ones (40.8). The plan sets no line for "large" or "small".

## 8. The check sheet for shrinkage

Shrinkage would pull uncertain values towards the mean of the starting cells. Each value gets a weight from its distance to that mean and its standard deviation. Weight 0 = set to the mean; 0.9 or more = nearly untouched. No forecast was made for the sheet.

**Share with weight 0 / between / 0.9 or more, %**

| Kind of karyotype | Own: by starting cells | Own: by karyotype | Coupled: by starting cells | Coupled: by karyotype |
| --- | --- | --- | --- | --- |
| Frequent karyotypes | 31 / 37 / 23 | 35 / 43 / 19 | 16 / 57 / 27 | 20 / 50 / 31 |
| Other karyotypes with cells, inside the fit | 49 / 40 / 8 | 44 / 45 / 12 | 49 / 46 / 5 | 40 / 42 / 15 |
| Karyotypes without cells, inside the fit | no cells | 37 / 51 / 13 | no cells | 40 / 44 / 17 |
| Karyotypes with cells that the fit left out | 80 / 14 / 0 | 75 / 22 / 0 | 100 / 0 / 0 | 100 / 0 / 0 |
| Karyotypes without cells, outside the fit | no cells | 35 / 43 / 22 | no cells | 43 / 45 / 12 |
| All | 60 / 25 / 9 | 38 / 42 / 19 | 69 / 25 / 6 | 46 / 43 / 12 |

*Medians over bases, so three numbers need not add up to 100. Values at the model's level, off the map those of the second form. Standard deviation with the floor for the error per division (the primary setting). Source: Z `ua_z_shares.tsv`.*

- **By the spec's rule shrinkage is tested in stage 2A-2.** It would move much of the map: "no effect" does not hold on either main set.
- **No kind of karyotype is set to the mean beforehand.** That needs at least 95% of its karyotypes at weight 0 on both main sets.
- **The two main sets differ on the karyotypes that the fit left out:** 100% have weight 0 on the coupled landscapes, 75% on the own ones. For this case the spec says: tell both, and run shrinkage with its weights.
- The rule gives the same answers with the model's own standard deviation. *(Z `ua_z_rules.tsv`.)*
- **To know:** the sheet covers all starting cells. KARST at the model's level has no value for karyotypes off its map, so shrinkage on that base cannot touch them.
- **Known mismatch:** the standard deviation belongs to the distance from the mean of the frequent karyotypes, not of the starting cells. The spread of that distance stands beside the model's own standard deviation in appendix B9.

## 9. The propagator of expected cell numbers

**Does it give the same sign as the simulation?** Yes, in all eight comparisons (the sign check: passed).

| Step | Own: simulation; propagator | Coupled: simulation; propagator |
| --- | --- | --- |
| KARST at the model's level minus default KARST | +0.101 [+0.053, +0.153]; +0.102 | +0.115 [+0.075, +0.137]; +0.113 |
| First form minus KARST at the model's level | +0.205 [+0.068, +0.406]; +0.191 | +0.402 [+0.303, +0.429]; +0.403 |
| Second form minus KARST at the model's level | +0.169 [+0.067, +0.337]; +0.176 | +0.419 [+0.296, +0.441]; +0.420 |
| Third form minus KARST at the model's level | +0.178 [+0.068, +0.341]; +0.179 | +0.413 [+0.302, +0.443]; +0.413 |

*Source: S `ua_v3.tsv`; the same in `V3/v3_summary.tsv`.*

- **Rules and convergence** passed before the main run: 5 of 5 toy maps; a second program agrees in 24 of 24 rows; closer to the mean of 20 runs than to the mean of 5 in 39 of 40 data sets on both maps (line: 30); largest median ratio of the two distances 0.52 (line: 0.65).
- **The same count on scores, beside and without a line.** Data sets where the mean of 20 runs is nearer to the propagator than the mean of 5, day by day: log score 34 of 40 (default KARST) and 32 of 40 (model's level); Wasserstein distance 29 of 40 and 33 of 40. On the mean over the days: 34 of 40, 30 of 40; 24 of 40, 28 of 40. *(S `ua_v2_ls_w1.tsv`.)*
- **What it may do in stage 2A-2, by spec and plan:** test shrinkage and its sensitivity settings first, test the posterior draws, and trigger the 20-run simulations. It does not decide the ladder: shrinkage is judged on the 5-run simulation, posterior draws on the 20-run one.
- **What it cannot show:** rare lineages. It lets a thousandth of a cell grow. By day 70 it loses 1.0 [0.1, 3.2] % (own) and 1.4 [1.3, 1.6] % (coupled) of the daughter cells to karyotypes off the map of KARST at the model's level. *(S `ua_lost.tsv`.)*

## 10. Data, losses, checks, compute

- **Data sets:** 120 own, 168 coupled, 24 and 26 controls. Two coupled data sets have no valid truth on day 70, so there are 502 units of data set and day.
- **Forecasts:** 6,164 records, 6,147 of them ok. The other 17 are one outcome, a growth level that is not above 0: 8 for the first form and 9 for neutral, both at default KARST's level, on the propagator. In the simulation the same outcome takes 6 and 9 data sets. No engine failure. No arm is above the 5% line.
- **Default KARST came out again:** for the 40 timing data sets the map, and the first five of 20 runs, bit for bit.
- **Order:** the rules of the ladder were frozen before any forecast, the code before the timing batch. There was one scoring, after all forecasts were complete.
- **Independent recomputation** by another author, from the spec: all 21 tables agree (largest difference 5e-14; no word differs). That author corrected four faults of the second program on the way; the scorer was not changed.
- **One exception below the tables.** The Wasserstein distances of the single records, two of them the input of the selection signal, differ by up to 7.7e-8, more than the 1e-9 set before. The R package used rounds the masses and gives the remainder to karyotypes drawn at random, without a seed. The main session then set 1e-6 for these three quantities. The tables are not touched; records made again would differ in the 8th decimal.
- **With other resampling draws:** 0 of 72 words change, and 1 of 16 guardrail states (first page).
- **The reading of section 4** was computed twice, by two programs of two authors; the second had not opened the first. All rows of its two tables agree (correlations, differences and interval ends within 7e-16, median distances within 3.5e-9). The shares use the distances of both programs, which agree within 3e-8. *(`log/UA_X1r.md`, `R/kn_ua_x1_jump_share.py`.)*
- **Compute, CPU-hours:** timing batch 46.4, bundles 6.3, forecasts and propagator 186.3, unit records 17.8, scoring 1.35, recomputation 4.2.

*Numbers without a table name: `briefs/UA_2A.8_facts.md`; on section 4: `briefs/UA_2A.8r_corrections.md`.*

## 11. Limits

1. **Few bases per set** (12, 6, 6, 6), so wide intervals. The loss of one base would leave three of the four sets unread.
2. **Only data sets where default KARST has a forecast.**
3. **Every coupled pilot data set has a map that misses at least one starting karyotype.** The case "nothing is missing" was not seen there.
4. **Options were tested one after another against a moving base.** In the spec's made-up runs this raises the chance of a false winner from about 0.15% to about 0.4%.
5. **The map stays the one KARST fits by default.** The true missegregation rate is given, not estimated. A user usually does not know it.
6. **All data have been used in development:** a choice, not a confirmation. The held-out bases (11 own, 9 coupled) stay closed until stage 2B.
7. **The selection signal is one correlation over data sets.** By day it has no interval, and no missegregation rate is read apart.
8. **Neutral and the true landscape are yardsticks.** They use the truth; a user could not have them.
9. **The forms were not compared with each other.** Each stands against KARST at the model's level.

## 12. Files

All paths are inside `dev/karst_next_20261205_1433/`. **S** = `results_local/ua/ua_s2a_20261225/score/`; **Z** = `results_local/ua/ua_s2a_20261225/zsheet/`; **X** = `results_local/ua/ua_s2a_20261225/x1_start_jump/` (`x1_by_day.tsv`, `x1_diff.tsv`, `x1_jump_share.tsv`). The script checks every file of S and Z against its manifest, and those of X against their hashes, before it reads it. `R/kn_ua_s2a_report_tab_Ver2.R` fills `report/fig_UA_stage2A1/REP_text_Ver2.md`; `R/kn_ua_s2a_report_fig.R` draws the figures (PDF and PNG). The note for gate G2A1 is `report/NOTE_UA_G2A1_Ver2.md`. Hashes: appendix C.

**Sources of the first page.** Level table: `ua_diff.tsv`, rows `arm` K0m, `ref` K0, N, T. Starting cells: `ua_start_share.tsv`. Forms: `ua_diff.tsv`, `ref` K0m and N; `ua_fig2d.tsv`, `ref` K0. On the propagator: `ua_diff.tsv`, `engine` det, `ref` N. Made after the results were seen: X `x1_by_day.tsv`, `x1_diff.tsv`. Percent of the way to the true landscape: `D` / `gamma`.

## Appendix A. Codes and names

| Name in this report | Code |
| --- | --- |
| Default KARST; KARST at the model's own growth level | K0; K0m |
| All starting cells take part, first / second / third form, at the model's level | F1a-m; F1b-m; F1c-m |
| The same at default KARST's level (the first is the repair of the gap report, Kfill) | F1a-g0; F1b-g0; F1c-g0 |
| Neutral; neutral at default KARST's level; at the model's level; true landscape | N; N-g0; N-gm; T |
| Default KARST's level; the model's level | mean_g0; mean_model |
| Own landscapes; coupled landscapes; controls A; controls B | pilot_own_pool3; pilot_cpl_old15; pilot_bg-G; pilot_bg-MG |
| Simulation, five runs; propagator | abm5; det (DET) |
| Selection signal; Wasserstein distance; error at frequent karyotypes | Fig. 2d; W1; per-major error |
| Error of the relative values; for equal values; true cells on the map | K_h; Kh_eq; C |
| Map values; the values the engine uses | version map; version clamp |
| Common karyotypes; added karyotypes | nodes common (on R_d); nodes added (off R_d) |
| Steps of the ladder: level; start; shrinkage; posterior draws | L; S; Z; P |
| Shrinkage of uncertain values; posterior draws | F2; F3 |
| Frequent karyotypes; left out by the fit | majors; dropped |
| Checks of the propagator: its rules; its convergence; the sign | V1; V2; V3 |
| Day-0 distance; KARST at the model's level from its own start (section 4) | jump; own, K0m_own_start |
| Standard deviation: with the floor (primary); the model's own; calibrated | s_floor; s_model; s_cal |
| Guardrails: log score in the controls; selection signal and frequent karyotypes; missing scores | F-b; F-c; F-d |
| Training intervals 11, 26, 70 days; depth 1 to 3 | i1, i2, i3; d1, d2, d3 |

## Appendix B. All readings

Medians over bases with 95% intervals, unless said. "No interval": fewer than 6 bases, not read.

### B1. Log score differences, simulation

| Set | Forecast | Against | Units | Bases | Log score difference | Possible gain | Word |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | Default KARST | Neutral | 360 | 12 | −0.245 [−0.396, +0.037] | 0.839 [0.614, 1.383] | not decided (not known) |
| Own landscapes | Default KARST | True landscape | 360 | 12 | −1.034 [−1.719, −0.859] | 0 | behind |
| Own landscapes | KARST at the model's level | Default KARST | 360 | 12 | +0.101 [+0.053, +0.153] | 1.034 [0.859, 1.719] | ahead |
| Own landscapes | KARST at the model's level | Neutral | 360 | 12 | −0.094 [−0.304, +0.104] | 0.839 [0.614, 1.383] | not decided (not known) |
| Own landscapes | KARST at the model's level | True landscape | 360 | 12 | −0.954 [−1.564, −0.701] | 0 | behind |
| Own landscapes | First form | Default KARST | 360 | 12 | +0.358 [+0.219, +0.436] | 1.034 [0.859, 1.719] | better |
| Own landscapes | First form | Neutral | 360 | 12 | +0.116 [+0.008, +0.294] | 0.839 [0.614, 1.383] | better |
| Own landscapes | First form | True landscape | 360 | 12 | −0.631 [−1.209, −0.529] | 0 | behind |
| Own landscapes | First form | KARST at the model's level | 360 | 12 | +0.205 [+0.068, +0.406] | 0.954 [0.701, 1.564] | better |
| Own landscapes | Second form | Default KARST | 360 | 12 | +0.286 [+0.214, +0.394] | 1.034 [0.859, 1.719] | better |
| Own landscapes | Second form | Neutral | 360 | 12 | +0.080 [+0.004, +0.252] | 0.839 [0.614, 1.383] | ahead |
| Own landscapes | Second form | True landscape | 360 | 12 | −0.692 [−1.215, −0.529] | 0 | behind |
| Own landscapes | Second form | KARST at the model's level | 360 | 12 | +0.169 [+0.067, +0.337] | 0.954 [0.701, 1.564] | better |
| Own landscapes | Third form | Default KARST | 360 | 12 | +0.287 [+0.219, +0.402] | 1.034 [0.859, 1.719] | better |
| Own landscapes | Third form | Neutral | 360 | 12 | +0.080 [+0.006, +0.257] | 0.839 [0.614, 1.383] | ahead |
| Own landscapes | Third form | True landscape | 360 | 12 | −0.684 [−1.214, −0.547] | 0 | behind |
| Own landscapes | Third form | KARST at the model's level | 360 | 12 | +0.178 [+0.068, +0.341] | 0.954 [0.701, 1.564] | better |
| Own landscapes | First form at default KARST's level | Default KARST | 342 | 12 | +0.190 [+0.063, +0.406] | 1.041 [0.859, 1.719] | better |
| Own landscapes | First form at default KARST's level | Neutral | 342 | 12 | +0.043 [−0.176, +0.212] | 0.772 [0.571, 1.383] | not decided (not known) |
| Own landscapes | First form at default KARST's level | True landscape | 342 | 12 | −0.790 [−1.349, −0.553] | 0 | behind |
| Own landscapes | First form at default KARST's level | KARST at the model's level | 342 | 12 | +0.115 [−0.017, +0.347] | 0.972 [0.701, 1.564] | not decided (not known) |
| Own landscapes | Second form at default KARST's level | Default KARST | 360 | 12 | +0.179 [+0.070, +0.334] | 1.034 [0.859, 1.719] | better |
| Own landscapes | Second form at default KARST's level | Neutral | 360 | 12 | +0.008 [−0.179, +0.196] | 0.839 [0.614, 1.383] | not decided (not known) |
| Own landscapes | Second form at default KARST's level | True landscape | 360 | 12 | −0.790 [−1.365, −0.628] | 0 | behind |
| Own landscapes | Second form at default KARST's level | KARST at the model's level | 360 | 12 | +0.092 [−0.010, +0.308] | 0.954 [0.701, 1.564] | not decided (not known) |
| Own landscapes | Third form at default KARST's level | Default KARST | 360 | 12 | +0.179 [+0.066, +0.340] | 1.034 [0.859, 1.719] | better |
| Own landscapes | Third form at default KARST's level | Neutral | 360 | 12 | +0.010 [−0.196, +0.199] | 0.839 [0.614, 1.383] | not decided (not known) |
| Own landscapes | Third form at default KARST's level | True landscape | 360 | 12 | −0.787 [−1.377, −0.657] | 0 | behind |
| Own landscapes | Third form at default KARST's level | KARST at the model's level | 360 | 12 | +0.069 [−0.015, +0.305] | 0.954 [0.701, 1.564] | not decided (not known) |
| Own landscapes | Neutral | Default KARST | 360 | 12 | +0.245 [−0.037, +0.396] | 1.034 [0.859, 1.719] | not decided (not known) |
| Own landscapes | Neutral | True landscape | 360 | 12 | −0.839 [−1.383, −0.614] | 0 | behind |
| Own landscapes | Neutral at default KARST's level | Default KARST | 339 | 12 | +0.286 [+0.101, +0.426] | 1.041 [0.859, 1.719] | better |
| Own landscapes | Neutral at default KARST's level | Neutral | 339 | 12 | +0.010 [−0.095, +0.267] | 0.772 [0.541, 1.383] | not decided (not known) |
| Own landscapes | Neutral at default KARST's level | True landscape | 339 | 12 | −0.681 [−1.237, −0.473] | 0 | behind |
| Own landscapes | True landscape | Default KARST | 360 | 12 | +1.034 [+0.859, +1.719] | 1.034 [0.859, 1.719] | better |
| Own landscapes | True landscape | Neutral | 360 | 12 | +0.839 [+0.614, +1.383] | 0.839 [0.614, 1.383] | better |
| Coupled landscapes | Default KARST | Neutral | 502 | 6 | −0.627 [−0.726, −0.481] | 0.411 [0.329, 0.558] | worse |
| Coupled landscapes | Default KARST | True landscape | 502 | 6 | −1.025 [−1.179, −0.927] | 0 | behind |
| Coupled landscapes | KARST at the model's level | Default KARST | 502 | 6 | +0.115 [+0.075, +0.137] | 1.025 [0.927, 1.179] | better |
| Coupled landscapes | KARST at the model's level | Neutral | 502 | 6 | −0.526 [−0.589, −0.392] | 0.411 [0.329, 0.558] | worse |
| Coupled landscapes | KARST at the model's level | True landscape | 502 | 6 | −0.911 [−1.058, −0.836] | 0 | behind |
| Coupled landscapes | First form | Default KARST | 502 | 6 | +0.490 [+0.411, +0.560] | 1.025 [0.927, 1.179] | better |
| Coupled landscapes | First form | Neutral | 502 | 6 | −0.110 [−0.197, −0.066] | 0.411 [0.329, 0.558] | worse |
| Coupled landscapes | First form | True landscape | 502 | 6 | −0.562 [−0.676, −0.434] | 0 | behind |
| Coupled landscapes | First form | KARST at the model's level | 502 | 6 | +0.402 [+0.303, +0.429] | 0.911 [0.836, 1.058] | better |
| Coupled landscapes | Second form | Default KARST | 502 | 6 | +0.506 [+0.403, +0.574] | 1.025 [0.927, 1.179] | better |
| Coupled landscapes | Second form | Neutral | 502 | 6 | −0.088 [−0.199, −0.064] | 0.411 [0.329, 0.558] | worse |
| Coupled landscapes | Second form | True landscape | 502 | 6 | −0.549 [−0.683, −0.417] | 0 | behind |
| Coupled landscapes | Second form | KARST at the model's level | 502 | 6 | +0.419 [+0.296, +0.441] | 0.911 [0.836, 1.058] | better |
| Coupled landscapes | Third form | Default KARST | 502 | 6 | +0.495 [+0.410, +0.580] | 1.025 [0.927, 1.179] | better |
| Coupled landscapes | Third form | Neutral | 502 | 6 | −0.101 [−0.184, −0.065] | 0.411 [0.329, 0.558] | worse |
| Coupled landscapes | Third form | True landscape | 502 | 6 | −0.555 [−0.677, −0.416] | 0 | behind |
| Coupled landscapes | Third form | KARST at the model's level | 502 | 6 | +0.413 [+0.302, +0.443] | 0.911 [0.836, 1.058] | better |
| Coupled landscapes | First form at default KARST's level | Default KARST | 502 | 6 | +0.400 [+0.302, +0.426] | 1.025 [0.927, 1.179] | better |
| Coupled landscapes | First form at default KARST's level | Neutral | 502 | 6 | −0.229 [−0.320, −0.156] | 0.411 [0.329, 0.558] | worse |
| Coupled landscapes | First form at default KARST's level | True landscape | 502 | 6 | −0.670 [−0.808, −0.526] | 0 | behind |
| Coupled landscapes | First form at default KARST's level | KARST at the model's level | 502 | 6 | +0.282 [+0.194, +0.325] | 0.911 [0.836, 1.058] | better |
| Coupled landscapes | Second form at default KARST's level | Default KARST | 502 | 6 | +0.417 [+0.293, +0.437] | 1.025 [0.927, 1.179] | better |
| Coupled landscapes | Second form at default KARST's level | Neutral | 502 | 6 | −0.206 [−0.326, −0.155] | 0.411 [0.329, 0.558] | worse |
| Coupled landscapes | Second form at default KARST's level | True landscape | 502 | 6 | −0.663 [−0.812, −0.510] | 0 | behind |
| Coupled landscapes | Second form at default KARST's level | KARST at the model's level | 502 | 6 | +0.295 [+0.185, +0.341] | 0.911 [0.836, 1.058] | better |
| Coupled landscapes | Third form at default KARST's level | Default KARST | 502 | 6 | +0.409 [+0.300, +0.431] | 1.025 [0.927, 1.179] | better |
| Coupled landscapes | Third form at default KARST's level | Neutral | 502 | 6 | −0.226 [−0.311, −0.156] | 0.411 [0.329, 0.558] | worse |
| Coupled landscapes | Third form at default KARST's level | True landscape | 502 | 6 | −0.668 [−0.811, −0.513] | 0 | behind |
| Coupled landscapes | Third form at default KARST's level | KARST at the model's level | 502 | 6 | +0.294 [+0.192, +0.326] | 0.911 [0.836, 1.058] | better |
| Coupled landscapes | Neutral | Default KARST | 502 | 6 | +0.627 [+0.481, +0.726] | 1.025 [0.927, 1.179] | better |
| Coupled landscapes | Neutral | True landscape | 502 | 6 | −0.411 [−0.558, −0.329] | 0 | behind |
| Coupled landscapes | Neutral at default KARST's level | Default KARST | 502 | 6 | +0.485 [+0.388, +0.565] | 1.025 [0.927, 1.179] | better |
| Coupled landscapes | Neutral at default KARST's level | Neutral | 502 | 6 | −0.123 [−0.180, −0.092] | 0.411 [0.329, 0.558] | worse |
| Coupled landscapes | Neutral at default KARST's level | True landscape | 502 | 6 | −0.551 [−0.667, −0.476] | 0 | behind |
| Coupled landscapes | True landscape | Default KARST | 502 | 6 | +1.025 [+0.927, +1.179] | 1.025 [0.927, 1.179] | better |
| Coupled landscapes | True landscape | Neutral | 502 | 6 | +0.411 [+0.329, +0.558] | 0.411 [0.329, 0.558] | better |
| Controls A | Default KARST | Neutral | 72 | 6 | −0.339 [−0.999, −0.081] | 0.375 [0.011, 0.826] | worse |
| Controls A | Default KARST | True landscape | 72 | 6 | −1.100 [−1.439, −0.093] | 0 | behind |
| Controls A | KARST at the model's level | Default KARST | 72 | 6 | +0.156 [+0.024, +0.323] | 1.100 [0.093, 1.439] | better |
| Controls A | KARST at the model's level | Neutral | 72 | 6 | −0.215 [−0.783, +0.082] | 0.375 [0.011, 0.826] | not decided (not known) |
| Controls A | KARST at the model's level | True landscape | 72 | 6 | −0.837 [−1.223, −0.069] | 0 | behind |
| Controls A | First form | Default KARST | 72 | 6 | +0.400 [+0.067, +0.674] | 1.100 [0.093, 1.439] | better |
| Controls A | First form | Neutral | 72 | 6 | −0.042 [−0.326, +0.089] | 0.375 [0.011, 0.826] | not decided (not known) |
| Controls A | First form | True landscape | 72 | 6 | −0.620 [−0.845, −0.026] | 0 | behind |
| Controls A | First form | KARST at the model's level | 72 | 6 | +0.173 [+0.008, +0.457] | 0.837 [0.069, 1.223] | better |
| Controls A | Second form | Default KARST | 72 | 6 | +0.380 [+0.067, +0.678] | 1.100 [0.093, 1.439] | better |
| Controls A | Second form | Neutral | 72 | 6 | −0.058 [−0.321, +0.085] | 0.375 [0.011, 0.826] | not decided (not known) |
| Controls A | Second form | True landscape | 72 | 6 | −0.638 [−0.842, −0.026] | 0 | behind |
| Controls A | Second form | KARST at the model's level | 72 | 6 | +0.157 [+0.004, +0.462] | 0.837 [0.069, 1.223] | better |
| Controls A | Third form | Default KARST | 72 | 6 | +0.402 [+0.067, +0.691] | 1.100 [0.093, 1.439] | better |
| Controls A | Third form | Neutral | 72 | 6 | −0.038 [−0.308, +0.087] | 0.375 [0.011, 0.826] | not decided (not known) |
| Controls A | Third form | True landscape | 72 | 6 | −0.610 [−0.836, −0.025] | 0 | behind |
| Controls A | Third form | KARST at the model's level | 72 | 6 | +0.177 [+0.005, +0.475] | 0.837 [0.069, 1.223] | better |
| Controls A | Second form at default KARST's level | Default KARST | 72 | 6 | +0.159 [−0.002, +0.462] | 1.100 [0.093, 1.439] | not decided (not known) |
| Controls A | Second form at default KARST's level | Neutral | 72 | 6 | −0.217 [−0.538, −0.046] | 0.375 [0.011, 0.826] | worse |
| Controls A | Second form at default KARST's level | True landscape | 72 | 6 | −0.789 [−1.167, −0.057] | 0 | behind |
| Controls A | Second form at default KARST's level | KARST at the model's level | 72 | 6 | +0.043 [−0.193, +0.266] | 0.837 [0.069, 1.223] | not decided (not known) |
| Controls A | Third form at default KARST's level | Default KARST | 72 | 6 | +0.167 [−0.005, +0.477] | 1.100 [0.093, 1.439] | not decided (not known) |
| Controls A | Third form at default KARST's level | Neutral | 72 | 6 | −0.211 [−0.523, −0.048] | 0.375 [0.011, 0.826] | worse |
| Controls A | Third form at default KARST's level | True landscape | 72 | 6 | −0.772 [−1.162, −0.059] | 0 | behind |
| Controls A | Third form at default KARST's level | KARST at the model's level | 72 | 6 | +0.050 [−0.195, +0.281] | 0.837 [0.069, 1.223] | not decided (not known) |
| Controls A | Neutral | Default KARST | 72 | 6 | +0.339 [+0.081, +0.999] | 1.100 [0.093, 1.439] | better |
| Controls A | Neutral | True landscape | 72 | 6 | −0.375 [−0.826, −0.011] | 0 | behind |
| Controls A | Neutral at default KARST's level | Default KARST | 72 | 6 | +0.230 [+0.002, +0.781] | 1.100 [0.093, 1.439] | better |
| Controls A | Neutral at default KARST's level | Neutral | 72 | 6 | −0.161 [−0.219, −0.026] | 0.375 [0.011, 0.826] | worse |
| Controls A | Neutral at default KARST's level | True landscape | 72 | 6 | −0.536 [−1.045, −0.038] | 0 | behind |
| Controls A | True landscape | Default KARST | 72 | 6 | +1.100 [+0.093, +1.439] | 1.100 [0.093, 1.439] | better |
| Controls A | True landscape | Neutral | 72 | 6 | +0.375 [+0.011, +0.826] | 0.375 [0.011, 0.826] | better |
| Controls B | Default KARST | Neutral | 78 | 6 | −0.577 [−1.396, −0.256] | 0.629 [0.073, 1.872] | worse |
| Controls B | Default KARST | True landscape | 78 | 6 | −1.205 [−3.268, −0.329] | 0 | behind |
| Controls B | KARST at the model's level | Default KARST | 78 | 6 | +0.187 [+0.002, +0.312] | 1.205 [0.329, 3.268] | better |
| Controls B | KARST at the model's level | Neutral | 78 | 6 | −0.358 [−1.115, −0.254] | 0.629 [0.073, 1.872] | worse |
| Controls B | KARST at the model's level | True landscape | 78 | 6 | −0.987 [−2.987, −0.327] | 0 | behind |
| Controls B | First form | Default KARST | 78 | 6 | +0.388 [+0.197, +1.194] | 1.205 [0.329, 3.268] | better |
| Controls B | First form | Neutral | 78 | 6 | −0.083 [−0.341, −0.026] | 0.629 [0.073, 1.872] | worse |
| Controls B | First form | True landscape | 78 | 6 | −0.739 [−2.152, −0.132] | 0 | behind |
| Controls B | First form | KARST at the model's level | 78 | 6 | +0.215 [+0.075, +0.986] | 0.987 [0.327, 2.987] | better |
| Controls B | Second form | Default KARST | 78 | 6 | +0.381 [+0.199, +1.126] | 1.205 [0.329, 3.268] | better |
| Controls B | Second form | Neutral | 78 | 6 | −0.126 [−0.368, −0.029] | 0.629 [0.073, 1.872] | worse |
| Controls B | Second form | True landscape | 78 | 6 | −0.760 [−2.205, −0.130] | 0 | behind |
| Controls B | Second form | KARST at the model's level | 78 | 6 | +0.196 [+0.069, +0.939] | 0.987 [0.327, 2.987] | better |
| Controls B | Third form | Default KARST | 78 | 6 | +0.382 [+0.199, +1.139] | 1.205 [0.329, 3.268] | better |
| Controls B | Third form | Neutral | 78 | 6 | −0.113 [−0.368, −0.028] | 0.629 [0.073, 1.872] | worse |
| Controls B | Third form | True landscape | 78 | 6 | −0.759 [−2.194, −0.130] | 0 | behind |
| Controls B | Third form | KARST at the model's level | 78 | 6 | +0.197 [+0.069, +0.952] | 0.987 [0.327, 2.987] | better |
| Controls B | Second form at default KARST's level | Default KARST | 78 | 6 | +0.193 [+0.059, +0.961] | 1.205 [0.329, 3.268] | better |
| Controls B | Second form at default KARST's level | Neutral | 78 | 6 | −0.262 [−0.691, −0.063] | 0.629 [0.073, 1.872] | worse |
| Controls B | Second form at default KARST's level | True landscape | 78 | 6 | −0.989 [−2.464, −0.136] | 0 | behind |
| Controls B | Second form at default KARST's level | KARST at the model's level | 78 | 6 | +0.161 [−0.253, +0.804] | 0.987 [0.327, 2.987] | not decided (not known) |
| Controls B | Third form at default KARST's level | Default KARST | 78 | 6 | +0.190 [+0.069, +0.963] | 1.205 [0.329, 3.268] | better |
| Controls B | Third form at default KARST's level | Neutral | 78 | 6 | −0.260 [−0.681, −0.066] | 0.629 [0.073, 1.872] | worse |
| Controls B | Third form at default KARST's level | True landscape | 78 | 6 | −0.977 [−2.464, −0.139] | 0 | behind |
| Controls B | Third form at default KARST's level | KARST at the model's level | 78 | 6 | +0.158 [−0.243, +0.805] | 0.987 [0.327, 2.987] | not decided (not known) |
| Controls B | Neutral | Default KARST | 78 | 6 | +0.577 [+0.256, +1.396] | 1.205 [0.329, 3.268] | better |
| Controls B | Neutral | True landscape | 78 | 6 | −0.629 [−1.872, −0.073] | 0 | behind |
| Controls B | Neutral at default KARST's level | Default KARST | 72 | 6 | +0.418 [+0.250, +1.435] | 1.205 [0.337, 3.268] | better |
| Controls B | Neutral at default KARST's level | Neutral | 72 | 6 | −0.026 [−0.159, +0.052] | 0.629 [0.075, 1.872] | not decided (not known) |
| Controls B | Neutral at default KARST's level | True landscape | 72 | 6 | −0.787 [−1.833, −0.087] | 0 | behind |
| Controls B | True landscape | Default KARST | 78 | 6 | +1.205 [+0.329, +3.268] | 1.205 [0.329, 3.268] | better |
| Controls B | True landscape | Neutral | 78 | 6 | +0.629 [+0.073, +1.872] | 0.629 [0.073, 1.872] | better |

### B2. Log score differences, propagator

| Set | Forecast | Against | Units | Bases | Log score difference | Possible gain | Word |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | Default KARST | Neutral | 360 | 12 | −0.293 [−0.409, +0.035] | 0.836 [0.573, 1.376] | not decided (not known) |
| Own landscapes | Default KARST | True landscape | 360 | 12 | −1.034 [−1.730, −0.824] | 0 | behind |
| Own landscapes | KARST at the model's level | Default KARST | 360 | 12 | +0.102 [+0.067, +0.157] | 1.034 [0.824, 1.730] | ahead |
| Own landscapes | KARST at the model's level | Neutral | 360 | 12 | −0.108 [−0.305, +0.101] | 0.836 [0.573, 1.376] | not decided (not known) |
| Own landscapes | KARST at the model's level | True landscape | 360 | 12 | −0.954 [−1.570, −0.666] | 0 | behind |
| Own landscapes | First form | Default KARST | 360 | 12 | +0.347 [+0.218, +0.471] | 1.034 [0.824, 1.730] | better |
| Own landscapes | First form | Neutral | 360 | 12 | +0.110 [−0.007, +0.281] | 0.836 [0.573, 1.376] | not decided (not known) |
| Own landscapes | First form | True landscape | 360 | 12 | −0.614 [−1.217, −0.523] | 0 | behind |
| Own landscapes | First form | KARST at the model's level | 360 | 12 | +0.191 [+0.069, +0.405] | 0.954 [0.666, 1.570] | better |
| Own landscapes | Second form | Default KARST | 360 | 12 | +0.321 [+0.213, +0.402] | 1.034 [0.824, 1.730] | better |
| Own landscapes | Second form | Neutral | 360 | 12 | +0.072 [−0.007, +0.248] | 0.836 [0.573, 1.376] | not decided (not known) |
| Own landscapes | Second form | True landscape | 360 | 12 | −0.691 [−1.210, −0.520] | 0 | behind |
| Own landscapes | Second form | KARST at the model's level | 360 | 12 | +0.176 [+0.069, +0.334] | 0.954 [0.666, 1.570] | better |
| Own landscapes | Third form | Default KARST | 360 | 12 | +0.305 [+0.217, +0.408] | 1.034 [0.824, 1.730] | better |
| Own landscapes | Third form | Neutral | 360 | 12 | +0.068 [−0.007, +0.252] | 0.836 [0.573, 1.376] | not decided (not known) |
| Own landscapes | Third form | True landscape | 360 | 12 | −0.684 [−1.219, −0.522] | 0 | behind |
| Own landscapes | Third form | KARST at the model's level | 360 | 12 | +0.179 [+0.067, +0.340] | 0.954 [0.666, 1.570] | better |
| Own landscapes | First form at default KARST's level | Default KARST | 342 | 12 | +0.192 [+0.062, +0.406] | 1.041 [0.824, 1.730] | better |
| Own landscapes | First form at default KARST's level | Neutral | 342 | 12 | +0.017 [−0.189, +0.188] | 0.769 [0.531, 1.376] | not decided (not known) |
| Own landscapes | First form at default KARST's level | True landscape | 342 | 12 | −0.754 [−1.345, −0.555] | 0 | behind |
| Own landscapes | First form at default KARST's level | KARST at the model's level | 342 | 12 | +0.115 [−0.020, +0.313] | 0.972 [0.666, 1.570] | not decided (not known) |
| Own landscapes | Second form at default KARST's level | Default KARST | 360 | 12 | +0.176 [+0.070, +0.334] | 1.034 [0.824, 1.730] | better |
| Own landscapes | Second form at default KARST's level | Neutral | 360 | 12 | −0.021 [−0.188, +0.193] | 0.836 [0.573, 1.376] | not decided (not known) |
| Own landscapes | Second form at default KARST's level | True landscape | 360 | 12 | −0.755 [−1.376, −0.628] | 0 | behind |
| Own landscapes | Second form at default KARST's level | KARST at the model's level | 360 | 12 | +0.092 [−0.015, +0.274] | 0.954 [0.666, 1.570] | not decided (not known) |
| Own landscapes | Third form at default KARST's level | Default KARST | 360 | 12 | +0.177 [+0.067, +0.340] | 1.034 [0.824, 1.730] | better |
| Own landscapes | Third form at default KARST's level | Neutral | 360 | 12 | −0.025 [−0.209, +0.196] | 0.836 [0.573, 1.376] | not decided (not known) |
| Own landscapes | Third form at default KARST's level | True landscape | 360 | 12 | −0.749 [−1.387, −0.657] | 0 | behind |
| Own landscapes | Third form at default KARST's level | KARST at the model's level | 360 | 12 | +0.068 [−0.018, +0.270] | 0.954 [0.666, 1.570] | not decided (not known) |
| Own landscapes | Neutral | Default KARST | 360 | 12 | +0.293 [−0.035, +0.409] | 1.034 [0.824, 1.730] | not decided (not known) |
| Own landscapes | Neutral | True landscape | 360 | 12 | −0.836 [−1.376, −0.573] | 0 | behind |
| Own landscapes | Neutral at default KARST's level | Default KARST | 339 | 12 | +0.322 [+0.106, +0.428] | 1.041 [0.824, 1.730] | better |
| Own landscapes | Neutral at default KARST's level | Neutral | 339 | 12 | 0.000 [−0.099, +0.268] | 0.769 [0.501, 1.376] | not decided (not known) |
| Own landscapes | Neutral at default KARST's level | True landscape | 339 | 12 | −0.644 [−1.243, −0.473] | 0 | behind |
| Own landscapes | Neutral at the model's level | Default KARST | 360 | 12 | +0.278 [−0.007, +0.430] | 1.034 [0.824, 1.730] | not decided (not known) |
| Own landscapes | Neutral at the model's level | Neutral | 360 | 12 | +0.020 [+0.001, +0.039] | 0.836 [0.573, 1.376] | no difference |
| Own landscapes | Neutral at the model's level | True landscape | 360 | 12 | −0.798 [−1.347, −0.499] | 0 | behind |
| Own landscapes | True landscape | Default KARST | 360 | 12 | +1.034 [+0.824, +1.730] | 1.034 [0.824, 1.730] | better |
| Own landscapes | True landscape | Neutral | 360 | 12 | +0.836 [+0.573, +1.376] | 0.836 [0.573, 1.376] | better |
| Coupled landscapes | Default KARST | Neutral | 502 | 6 | −0.630 [−0.728, −0.481] | 0.409 [0.329, 0.557] | worse |
| Coupled landscapes | Default KARST | True landscape | 502 | 6 | −1.025 [−1.180, −0.929] | 0 | behind |
| Coupled landscapes | KARST at the model's level | Default KARST | 502 | 6 | +0.113 [+0.076, +0.136] | 1.025 [0.929, 1.180] | better |
| Coupled landscapes | KARST at the model's level | Neutral | 502 | 6 | −0.529 [−0.592, −0.393] | 0.409 [0.329, 0.557] | worse |
| Coupled landscapes | KARST at the model's level | True landscape | 502 | 6 | −0.912 [−1.059, −0.838] | 0 | behind |
| Coupled landscapes | First form | Default KARST | 502 | 6 | +0.491 [+0.410, +0.560] | 1.025 [0.929, 1.180] | better |
| Coupled landscapes | First form | Neutral | 502 | 6 | −0.112 [−0.199, −0.067] | 0.409 [0.329, 0.557] | worse |
| Coupled landscapes | First form | True landscape | 502 | 6 | −0.562 [−0.676, −0.435] | 0 | behind |
| Coupled landscapes | First form | KARST at the model's level | 502 | 6 | +0.403 [+0.303, +0.430] | 0.912 [0.838, 1.059] | better |
| Coupled landscapes | Second form | Default KARST | 502 | 6 | +0.505 [+0.403, +0.574] | 1.025 [0.929, 1.180] | better |
| Coupled landscapes | Second form | Neutral | 502 | 6 | −0.090 [−0.202, −0.065] | 0.409 [0.329, 0.557] | worse |
| Coupled landscapes | Second form | True landscape | 502 | 6 | −0.550 [−0.684, −0.419] | 0 | behind |
| Coupled landscapes | Second form | KARST at the model's level | 502 | 6 | +0.420 [+0.295, +0.442] | 0.912 [0.838, 1.059] | better |
| Coupled landscapes | Third form | Default KARST | 502 | 6 | +0.495 [+0.410, +0.580] | 1.025 [0.929, 1.180] | better |
| Coupled landscapes | Third form | Neutral | 502 | 6 | −0.103 [−0.186, −0.065] | 0.409 [0.329, 0.557] | worse |
| Coupled landscapes | Third form | True landscape | 502 | 6 | −0.555 [−0.677, −0.418] | 0 | behind |
| Coupled landscapes | Third form | KARST at the model's level | 502 | 6 | +0.413 [+0.303, +0.444] | 0.912 [0.838, 1.059] | better |
| Coupled landscapes | First form at default KARST's level | Default KARST | 502 | 6 | +0.401 [+0.301, +0.425] | 1.025 [0.929, 1.180] | better |
| Coupled landscapes | First form at default KARST's level | Neutral | 502 | 6 | −0.232 [−0.324, −0.157] | 0.409 [0.329, 0.557] | worse |
| Coupled landscapes | First form at default KARST's level | True landscape | 502 | 6 | −0.673 [−0.809, −0.526] | 0 | behind |
| Coupled landscapes | First form at default KARST's level | KARST at the model's level | 502 | 6 | +0.283 [+0.193, +0.326] | 0.912 [0.838, 1.059] | better |
| Coupled landscapes | Second form at default KARST's level | Default KARST | 502 | 6 | +0.418 [+0.292, +0.437] | 1.025 [0.929, 1.180] | better |
| Coupled landscapes | Second form at default KARST's level | Neutral | 502 | 6 | −0.209 [−0.328, −0.155] | 0.409 [0.329, 0.557] | worse |
| Coupled landscapes | Second form at default KARST's level | True landscape | 502 | 6 | −0.666 [−0.810, −0.511] | 0 | behind |
| Coupled landscapes | Second form at default KARST's level | KARST at the model's level | 502 | 6 | +0.297 [+0.185, +0.341] | 0.912 [0.838, 1.059] | better |
| Coupled landscapes | Third form at default KARST's level | Default KARST | 502 | 6 | +0.409 [+0.298, +0.432] | 1.025 [0.929, 1.180] | better |
| Coupled landscapes | Third form at default KARST's level | Neutral | 502 | 6 | −0.228 [−0.314, −0.157] | 0.409 [0.329, 0.557] | worse |
| Coupled landscapes | Third form at default KARST's level | True landscape | 502 | 6 | −0.670 [−0.810, −0.515] | 0 | behind |
| Coupled landscapes | Third form at default KARST's level | KARST at the model's level | 502 | 6 | +0.296 [+0.191, +0.328] | 0.912 [0.838, 1.059] | better |
| Coupled landscapes | Neutral | Default KARST | 502 | 6 | +0.630 [+0.481, +0.728] | 1.025 [0.929, 1.180] | better |
| Coupled landscapes | Neutral | True landscape | 502 | 6 | −0.409 [−0.557, −0.329] | 0 | behind |
| Coupled landscapes | Neutral at default KARST's level | Default KARST | 502 | 6 | +0.487 [+0.391, +0.567] | 1.025 [0.929, 1.180] | better |
| Coupled landscapes | Neutral at default KARST's level | Neutral | 502 | 6 | −0.125 [−0.179, −0.090] | 0.409 [0.329, 0.557] | worse |
| Coupled landscapes | Neutral at default KARST's level | True landscape | 502 | 6 | −0.551 [−0.664, −0.474] | 0 | behind |
| Coupled landscapes | Neutral at the model's level | Default KARST | 502 | 6 | +0.630 [+0.485, +0.718] | 1.025 [0.929, 1.180] | better |
| Coupled landscapes | Neutral at the model's level | Neutral | 502 | 6 | −0.001 [−0.018, +0.014] | 0.409 [0.329, 0.557] | no difference |
| Coupled landscapes | Neutral at the model's level | True landscape | 502 | 6 | −0.410 [−0.544, −0.347] | 0 | behind |
| Coupled landscapes | True landscape | Default KARST | 502 | 6 | +1.025 [+0.929, +1.180] | 1.025 [0.929, 1.180] | better |
| Coupled landscapes | True landscape | Neutral | 502 | 6 | +0.409 [+0.329, +0.557] | 0.409 [0.329, 0.557] | better |
| Controls A | Default KARST | Neutral | 72 | 6 | −0.348 [−1.006, −0.082] | 0.372 [0.012, 0.822] | worse |
| Controls A | Default KARST | True landscape | 72 | 6 | −1.106 [−1.443, −0.094] | 0 | behind |
| Controls A | KARST at the model's level | Default KARST | 72 | 6 | +0.158 [+0.024, +0.332] | 1.106 [0.094, 1.443] | better |
| Controls A | KARST at the model's level | Neutral | 72 | 6 | −0.218 [−0.784, +0.080] | 0.372 [0.012, 0.822] | not decided (not known) |
| Controls A | KARST at the model's level | True landscape | 72 | 6 | −0.837 [−1.221, −0.069] | 0 | behind |
| Controls A | First form | Default KARST | 72 | 6 | +0.408 [+0.067, +0.682] | 1.106 [0.094, 1.443] | better |
| Controls A | First form | Neutral | 72 | 6 | −0.043 [−0.323, +0.088] | 0.372 [0.012, 0.822] | not decided (not known) |
| Controls A | First form | True landscape | 72 | 6 | −0.619 [−0.839, −0.026] | 0 | behind |
| Controls A | First form | KARST at the model's level | 72 | 6 | +0.175 [+0.008, +0.461] | 0.837 [0.069, 1.221] | better |
| Controls A | Second form | Default KARST | 72 | 6 | +0.395 [+0.068, +0.681] | 1.106 [0.094, 1.443] | better |
| Controls A | Second form | Neutral | 72 | 6 | −0.056 [−0.324, +0.088] | 0.372 [0.012, 0.822] | not decided (not known) |
| Controls A | Second form | True landscape | 72 | 6 | −0.634 [−0.838, −0.026] | 0 | behind |
| Controls A | Second form | KARST at the model's level | 72 | 6 | +0.162 [+0.008, +0.460] | 0.837 [0.069, 1.221] | better |
| Controls A | Third form | Default KARST | 72 | 6 | +0.412 [+0.067, +0.694] | 1.106 [0.094, 1.443] | better |
| Controls A | Third form | Neutral | 72 | 6 | −0.038 [−0.312, +0.088] | 0.372 [0.012, 0.822] | not decided (not known) |
| Controls A | Third form | True landscape | 72 | 6 | −0.608 [−0.834, −0.026] | 0 | behind |
| Controls A | Third form | KARST at the model's level | 72 | 6 | +0.180 [+0.008, +0.473] | 0.837 [0.069, 1.221] | better |
| Controls A | First form at default KARST's level | Default KARST | 72 | 6 | +0.176 [+0.001, +0.460] | 1.106 [0.094, 1.443] | better |
| Controls A | First form at default KARST's level | Neutral | 72 | 6 | −0.207 [−0.545, −0.046] | 0.372 [0.012, 0.822] | worse |
| Controls A | First form at default KARST's level | True landscape | 72 | 6 | −0.775 [−1.171, −0.058] | 0 | behind |
| Controls A | First form at default KARST's level | KARST at the model's level | 72 | 6 | +0.038 [−0.194, +0.279] | 0.837 [0.069, 1.221] | not decided (not known) |
| Controls A | Second form at default KARST's level | Default KARST | 72 | 6 | +0.160 [+0.002, +0.462] | 1.106 [0.094, 1.443] | better |
| Controls A | Second form at default KARST's level | Neutral | 72 | 6 | −0.223 [−0.544, −0.046] | 0.372 [0.012, 0.822] | worse |
| Controls A | Second form at default KARST's level | True landscape | 72 | 6 | −0.791 [−1.170, −0.057] | 0 | behind |
| Controls A | Second form at default KARST's level | KARST at the model's level | 72 | 6 | +0.037 [−0.194, +0.266] | 0.837 [0.069, 1.221] | not decided (not known) |
| Controls A | Third form at default KARST's level | Default KARST | 72 | 6 | +0.167 [+0.001, +0.475] | 1.106 [0.094, 1.443] | better |
| Controls A | Third form at default KARST's level | Neutral | 72 | 6 | −0.214 [−0.531, −0.048] | 0.372 [0.012, 0.822] | worse |
| Controls A | Third form at default KARST's level | True landscape | 72 | 6 | −0.774 [−1.165, −0.059] | 0 | behind |
| Controls A | Third form at default KARST's level | KARST at the model's level | 72 | 6 | +0.043 [−0.194, +0.280] | 0.837 [0.069, 1.221] | not decided (not known) |
| Controls A | Neutral | Default KARST | 72 | 6 | +0.348 [+0.082, +1.006] | 1.106 [0.094, 1.443] | better |
| Controls A | Neutral | True landscape | 72 | 6 | −0.372 [−0.822, −0.012] | 0 | behind |
| Controls A | Neutral at default KARST's level | Default KARST | 72 | 6 | +0.233 [+0.005, +0.788] | 1.106 [0.094, 1.443] | better |
| Controls A | Neutral at default KARST's level | Neutral | 72 | 6 | −0.162 [−0.222, −0.026] | 0.372 [0.012, 0.822] | worse |
| Controls A | Neutral at default KARST's level | True landscape | 72 | 6 | −0.534 [−1.044, −0.038] | 0 | behind |
| Controls A | Neutral at the model's level | Default KARST | 72 | 6 | +0.451 [+0.091, +1.060] | 1.106 [0.094, 1.443] | better |
| Controls A | Neutral at the model's level | Neutral | 72 | 6 | +0.043 [+0.009, +0.114] | 0.372 [0.012, 0.822] | better |
| Controls A | Neutral at the model's level | True landscape | 72 | 6 | −0.329 [−0.708, −0.002] | 0 | behind |
| Controls A | True landscape | Default KARST | 72 | 6 | +1.106 [+0.094, +1.443] | 1.106 [0.094, 1.443] | better |
| Controls A | True landscape | Neutral | 72 | 6 | +0.372 [+0.012, +0.822] | 0.372 [0.012, 0.822] | better |
| Controls B | Default KARST | Neutral | 78 | 6 | −0.584 [−1.399, −0.257] | 0.628 [0.073, 1.864] | worse |
| Controls B | Default KARST | True landscape | 78 | 6 | −1.213 [−3.263, −0.330] | 0 | behind |
| Controls B | KARST at the model's level | Default KARST | 78 | 6 | +0.179 [+0.002, +0.307] | 1.213 [0.330, 3.263] | better |
| Controls B | KARST at the model's level | Neutral | 78 | 6 | −0.366 [−1.132, −0.254] | 0.628 [0.073, 1.864] | worse |
| Controls B | KARST at the model's level | True landscape | 78 | 6 | −0.994 [−2.996, −0.327] | 0 | behind |
| Controls B | First form | Default KARST | 78 | 6 | +0.383 [+0.196, +1.187] | 1.213 [0.330, 3.263] | better |
| Controls B | First form | Neutral | 78 | 6 | −0.084 [−0.354, −0.036] | 0.628 [0.073, 1.864] | worse |
| Controls B | First form | True landscape | 78 | 6 | −0.745 [−2.161, −0.133] | 0 | behind |
| Controls B | First form | KARST at the model's level | 78 | 6 | +0.216 [+0.075, +0.987] | 0.994 [0.327, 2.996] | better |
| Controls B | Second form | Default KARST | 78 | 6 | +0.370 [+0.199, +1.123] | 1.213 [0.330, 3.263] | better |
| Controls B | Second form | Neutral | 78 | 6 | −0.131 [−0.388, −0.029] | 0.628 [0.073, 1.864] | worse |
| Controls B | Second form | True landscape | 78 | 6 | −0.773 [−2.210, −0.131] | 0 | behind |
| Controls B | Second form | KARST at the model's level | 78 | 6 | +0.196 [+0.064, +0.944] | 0.994 [0.327, 2.996] | better |
| Controls B | Third form | Default KARST | 78 | 6 | +0.381 [+0.199, +1.125] | 1.213 [0.330, 3.263] | better |
| Controls B | Third form | Neutral | 78 | 6 | −0.130 [−0.378, −0.028] | 0.628 [0.073, 1.864] | worse |
| Controls B | Third form | True landscape | 78 | 6 | −0.761 [−2.210, −0.130] | 0 | behind |
| Controls B | Third form | KARST at the model's level | 78 | 6 | +0.197 [+0.074, +0.946] | 0.994 [0.327, 2.996] | better |
| Controls B | First form at default KARST's level | Default KARST | 72 | 6 | +0.200 [+0.073, +1.003] | 1.213 [0.337, 3.263] | better |
| Controls B | First form at default KARST's level | Neutral | 72 | 6 | −0.222 [−0.664, −0.083] | 0.628 [0.075, 1.864] | worse |
| Controls B | First form at default KARST's level | True landscape | 72 | 6 | −0.969 [−2.409, −0.158] | 0 | behind |
| Controls B | First form at default KARST's level | KARST at the model's level | 72 | 6 | +0.150 [−0.212, +0.849] | 0.994 [0.334, 2.996] | not decided (not known) |
| Controls B | Second form at default KARST's level | Default KARST | 78 | 6 | +0.193 [+0.058, +0.950] | 1.213 [0.330, 3.263] | better |
| Controls B | Second form at default KARST's level | Neutral | 78 | 6 | −0.275 [−0.700, −0.063] | 0.628 [0.073, 1.864] | worse |
| Controls B | Second form at default KARST's level | True landscape | 78 | 6 | −0.998 [−2.469, −0.136] | 0 | behind |
| Controls B | Second form at default KARST's level | KARST at the model's level | 78 | 6 | +0.160 [−0.249, +0.802] | 0.994 [0.327, 2.996] | not decided (not known) |
| Controls B | Third form at default KARST's level | Default KARST | 78 | 6 | +0.190 [+0.069, +0.952] | 1.213 [0.330, 3.263] | better |
| Controls B | Third form at default KARST's level | Neutral | 78 | 6 | −0.273 [−0.690, −0.066] | 0.628 [0.073, 1.864] | worse |
| Controls B | Third form at default KARST's level | True landscape | 78 | 6 | −0.986 [−2.469, −0.139] | 0 | behind |
| Controls B | Third form at default KARST's level | KARST at the model's level | 78 | 6 | +0.158 [−0.238, +0.803] | 0.994 [0.327, 2.996] | not decided (not known) |
| Controls B | Neutral | Default KARST | 78 | 6 | +0.584 [+0.257, +1.399] | 1.213 [0.330, 3.263] | better |
| Controls B | Neutral | True landscape | 78 | 6 | −0.628 [−1.864, −0.073] | 0 | behind |
| Controls B | Neutral at default KARST's level | Default KARST | 72 | 6 | +0.425 [+0.251, +1.436] | 1.213 [0.337, 3.263] | better |
| Controls B | Neutral at default KARST's level | Neutral | 72 | 6 | −0.024 [−0.159, +0.049] | 0.628 [0.075, 1.864] | not decided (not known) |
| Controls B | Neutral at default KARST's level | True landscape | 72 | 6 | −0.788 [−1.827, −0.087] | 0 | behind |
| Controls B | Neutral at the model's level | Default KARST | 78 | 6 | +0.612 [+0.262, +1.306] | 1.213 [0.330, 3.263] | better |
| Controls B | Neutral at the model's level | Neutral | 78 | 6 | +0.005 [−0.093, +0.028] | 0.628 [0.073, 1.864] | not decided (not known) |
| Controls B | Neutral at the model's level | True landscape | 78 | 6 | −0.600 [−1.957, −0.068] | 0 | behind |
| Controls B | True landscape | Default KARST | 78 | 6 | +1.213 [+0.330, +3.263] | 1.213 [0.330, 3.263] | better |
| Controls B | True landscape | Neutral | 78 | 6 | +0.628 [+0.073, +1.864] | 0.628 [0.073, 1.864] | better |

### B3. Selection signal

Against default KARST, neutral and, for the forms, KARST at the model's level. By day: the signal of the forecast; its difference to the other.

**Simulation**

| Set | Forecast | Against | Units | Bases | Selection signal, difference | Day 11: signal; difference | Day 26 | Day 70 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | Default KARST | Neutral | 360 | 12 | +0.584 [+0.332, +0.960] | 0.93; +0.62 | 0.84; +0.61 | 0.77; +0.52 |
| Own landscapes | KARST at the model's level | Default KARST | 360 | 12 | 0.000 [−0.007, +0.008] | 0.92; −0.01 | 0.84; 0.00 | 0.77; 0.00 |
| Own landscapes | KARST at the model's level | Neutral | 360 | 12 | +0.584 [+0.325, +0.959] | 0.92; +0.62 | 0.84; +0.61 | 0.77; +0.52 |
| Own landscapes | First form | Default KARST | 360 | 12 | −0.344 [−0.510, −0.186] | 0.38; −0.55 | 0.51; −0.33 | 0.61; −0.15 |
| Own landscapes | First form | Neutral | 360 | 12 | +0.240 [+0.033, +0.528] | 0.38; +0.07 | 0.51; +0.28 | 0.61; +0.36 |
| Own landscapes | First form | KARST at the model's level | 360 | 12 | −0.344 [−0.510, −0.186] | 0.38; −0.54 | 0.51; −0.33 | 0.61; −0.16 |
| Own landscapes | Second form | Default KARST | 360 | 12 | −0.193 [−0.370, −0.052] | 0.58; −0.35 | 0.68; −0.16 | 0.70; −0.07 |
| Own landscapes | Second form | Neutral | 360 | 12 | +0.391 [+0.193, +0.676] | 0.58; +0.28 | 0.68; +0.45 | 0.70; +0.45 |
| Own landscapes | Second form | KARST at the model's level | 360 | 12 | −0.193 [−0.372, −0.055] | 0.58; −0.34 | 0.68; −0.16 | 0.70; −0.07 |
| Own landscapes | Third form | Default KARST | 360 | 12 | −0.181 [−0.346, −0.051] | 0.62; −0.31 | 0.68; −0.16 | 0.69; −0.08 |
| Own landscapes | Third form | Neutral | 360 | 12 | +0.403 [+0.207, +0.695] | 0.62; +0.31 | 0.68; +0.46 | 0.69; +0.44 |
| Own landscapes | Third form | KARST at the model's level | 360 | 12 | −0.181 [−0.348, −0.049] | 0.62; −0.30 | 0.68; −0.16 | 0.69; −0.08 |
| Own landscapes | First form at default KARST's level | Default KARST | 342 | 12 | −0.535 [−0.770, −0.290] | 0.17; −0.75 | 0.30; −0.54 | 0.46; −0.32 |
| Own landscapes | First form at default KARST's level | Neutral | 342 | 12 | −0.003 [−0.195, +0.334] | 0.17; −0.18 | 0.30; +0.01 | 0.46; +0.16 |
| Own landscapes | First form at default KARST's level | KARST at the model's level | 342 | 12 | −0.533 [−0.767, −0.295] | 0.17; −0.75 | 0.30; −0.54 | 0.46; −0.31 |
| Own landscapes | Second form at default KARST's level | Default KARST | 360 | 12 | −0.236 [−0.430, −0.064] | 0.56; −0.37 | 0.62; −0.22 | 0.65; −0.12 |
| Own landscapes | Second form at default KARST's level | Neutral | 360 | 12 | +0.349 [+0.142, +0.669] | 0.56; +0.25 | 0.62; +0.40 | 0.65; +0.40 |
| Own landscapes | Second form at default KARST's level | KARST at the model's level | 360 | 12 | −0.235 [−0.435, −0.064] | 0.56; −0.36 | 0.62; −0.22 | 0.65; −0.12 |
| Own landscapes | Third form at default KARST's level | Default KARST | 360 | 12 | −0.217 [−0.401, −0.057] | 0.60; −0.33 | 0.64; −0.20 | 0.64; −0.12 |
| Own landscapes | Third form at default KARST's level | Neutral | 360 | 12 | +0.368 [+0.171, +0.659] | 0.60; +0.30 | 0.64; +0.41 | 0.64; +0.39 |
| Own landscapes | Third form at default KARST's level | KARST at the model's level | 360 | 12 | −0.216 [−0.400, −0.057] | 0.60; −0.32 | 0.64; −0.20 | 0.64; −0.13 |
| Own landscapes | Neutral | Default KARST | 360 | 12 | −0.584 [−0.956, −0.328] | 0.31; −0.62 | 0.23; −0.61 | 0.25; −0.52 |
| Own landscapes | Neutral at default KARST's level | Default KARST | 339 | 12 | −0.528 [−0.765, −0.354] | 0.39; −0.53 | 0.31; −0.53 | 0.25; −0.52 |
| Own landscapes | Neutral at default KARST's level | Neutral | 339 | 12 | −0.018 [−0.189, +0.189] | 0.39; +0.02 | 0.31; −0.01 | 0.25; −0.07 |
| Own landscapes | True landscape | Default KARST | 360 | 12 | +0.044 [−0.023, +0.119] | 0.91; −0.02 | 0.90; +0.05 | 0.86; +0.10 |
| Own landscapes | True landscape | Neutral | 360 | 12 | +0.628 [+0.376, +0.976] | 0.91; +0.60 | 0.90; +0.67 | 0.86; +0.61 |
| Coupled landscapes | Default KARST | Neutral | 502 | 6 | +0.179 [+0.008, +0.365] | 0.73; +0.39 | 0.55; +0.19 | 0.36; −0.04 |
| Coupled landscapes | KARST at the model's level | Default KARST | 502 | 6 | −0.006 [−0.018, +0.003] | 0.72; −0.01 | 0.55; −0.01 | 0.36; 0.00 |
| Coupled landscapes | KARST at the model's level | Neutral | 502 | 6 | +0.174 [+0.002, +0.373] | 0.72; +0.38 | 0.55; +0.18 | 0.36; −0.04 |
| Coupled landscapes | First form | Default KARST | 502 | 6 | −0.267 [−0.400, −0.140] | 0.23; −0.50 | 0.32; −0.24 | 0.30; −0.07 |
| Coupled landscapes | First form | Neutral | 502 | 6 | −0.087 [−0.219, +0.066] | 0.23; −0.11 | 0.32; −0.05 | 0.30; −0.10 |
| Coupled landscapes | First form | KARST at the model's level | 502 | 6 | −0.261 [−0.391, −0.123] | 0.23; −0.49 | 0.32; −0.23 | 0.30; −0.06 |
| Coupled landscapes | Second form | Default KARST | 502 | 6 | −0.011 [−0.092, +0.063] | 0.67; −0.06 | 0.55; 0.00 | 0.39; +0.02 |
| Coupled landscapes | Second form | Neutral | 502 | 6 | +0.168 [+0.016, +0.348] | 0.67; +0.33 | 0.55; +0.19 | 0.39; −0.01 |
| Coupled landscapes | Second form | KARST at the model's level | 502 | 6 | −0.006 [−0.088, +0.075] | 0.67; −0.05 | 0.55; +0.01 | 0.39; +0.03 |
| Coupled landscapes | Third form | Default KARST | 502 | 6 | −0.007 [−0.069, +0.060] | 0.70; −0.03 | 0.54; −0.02 | 0.40; +0.03 |
| Coupled landscapes | Third form | Neutral | 502 | 6 | +0.173 [+0.041, +0.342] | 0.70; +0.35 | 0.54; +0.17 | 0.40; 0.00 |
| Coupled landscapes | Third form | KARST at the model's level | 502 | 6 | −0.001 [−0.064, +0.075] | 0.70; −0.03 | 0.54; −0.01 | 0.40; +0.03 |
| Coupled landscapes | First form at default KARST's level | Default KARST | 502 | 6 | −0.299 [−0.417, −0.167] | 0.19; −0.54 | 0.28; −0.27 | 0.29; −0.08 |
| Coupled landscapes | First form at default KARST's level | Neutral | 502 | 6 | −0.119 [−0.235, +0.024] | 0.19; −0.16 | 0.28; −0.09 | 0.29; −0.11 |
| Coupled landscapes | First form at default KARST's level | KARST at the model's level | 502 | 6 | −0.293 [−0.415, −0.155] | 0.19; −0.54 | 0.28; −0.27 | 0.29; −0.08 |
| Coupled landscapes | Second form at default KARST's level | Default KARST | 502 | 6 | −0.018 [−0.101, +0.066] | 0.66; −0.07 | 0.54; −0.02 | 0.39; +0.03 |
| Coupled landscapes | Second form at default KARST's level | Neutral | 502 | 6 | +0.161 [+0.012, +0.342] | 0.66; +0.32 | 0.54; +0.17 | 0.39; −0.01 |
| Coupled landscapes | Second form at default KARST's level | KARST at the model's level | 502 | 6 | −0.012 [−0.094, +0.077] | 0.66; −0.06 | 0.54; −0.01 | 0.39; +0.03 |
| Coupled landscapes | Third form at default KARST's level | Default KARST | 502 | 6 | −0.014 [−0.082, +0.059] | 0.67; −0.05 | 0.53; −0.03 | 0.41; +0.04 |
| Coupled landscapes | Third form at default KARST's level | Neutral | 502 | 6 | +0.165 [+0.044, +0.323] | 0.67; +0.33 | 0.53; +0.16 | 0.41; 0.00 |
| Coupled landscapes | Third form at default KARST's level | KARST at the model's level | 502 | 6 | −0.008 [−0.076, +0.076] | 0.67; −0.05 | 0.53; −0.02 | 0.41; +0.04 |
| Coupled landscapes | Neutral | Default KARST | 502 | 6 | −0.179 [−0.365, −0.011] | 0.34; −0.39 | 0.37; −0.19 | 0.40; +0.04 |
| Coupled landscapes | Neutral at default KARST's level | Default KARST | 502 | 6 | −0.448 [−0.611, −0.296] | 0.08; −0.65 | 0.12; −0.43 | 0.10; −0.26 |
| Coupled landscapes | Neutral at default KARST's level | Neutral | 502 | 6 | −0.269 [−0.387, −0.117] | 0.08; −0.27 | 0.12; −0.24 | 0.10; −0.30 |
| Coupled landscapes | True landscape | Default KARST | 502 | 6 | +0.323 [+0.255, +0.401] | 0.94; +0.21 | 0.93; +0.38 | 0.75; +0.38 |
| Coupled landscapes | True landscape | Neutral | 502 | 6 | +0.502 [+0.397, +0.626] | 0.94; +0.60 | 0.93; +0.56 | 0.75; +0.35 |
| Controls A | Default KARST | Neutral | 72 | 6 | +0.010 [−0.238, +0.368] | 0.92; +0.03 | 0.90; +0.04 | 0.77; −0.04 |
| Controls A | KARST at the model's level | Default KARST | 72 | 6 | +0.003 [−0.008, +0.045] | 0.92; 0.00 | 0.90; 0.00 | 0.77; 0.00 |
| Controls A | KARST at the model's level | Neutral | 72 | 6 | +0.013 [−0.240, +0.368] | 0.92; +0.04 | 0.90; +0.04 | 0.77; −0.04 |
| Controls A | First form | Default KARST | 72 | 6 | −0.499 [−0.846, −0.165] | 0.10; −0.82 | 0.35; −0.54 | 0.64; −0.13 |
| Controls A | First form | Neutral | 72 | 6 | −0.490 [−1.008, +0.096] | 0.10; −0.79 | 0.35; −0.50 | 0.64; −0.18 |
| Controls A | First form | KARST at the model's level | 72 | 6 | −0.502 [−0.847, −0.145] | 0.10; −0.83 | 0.35; −0.55 | 0.64; −0.13 |
| Controls A | Second form | Default KARST | 72 | 6 | −0.431 [−0.944, −0.144] | 0.23; −0.69 | 0.41; −0.49 | 0.66; −0.12 |
| Controls A | Second form | Neutral | 72 | 6 | −0.421 [−1.058, +0.138] | 0.23; −0.65 | 0.41; −0.45 | 0.66; −0.16 |
| Controls A | Second form | KARST at the model's level | 72 | 6 | −0.434 [−0.949, −0.141] | 0.23; −0.69 | 0.41; −0.49 | 0.66; −0.12 |
| Controls A | Third form | Default KARST | 72 | 6 | −0.272 [−0.821, −0.053] | 0.52; −0.40 | 0.60; −0.30 | 0.65; −0.12 |
| Controls A | Third form | Neutral | 72 | 6 | −0.262 [−1.057, +0.252] | 0.52; −0.37 | 0.60; −0.26 | 0.65; −0.16 |
| Controls A | Third form | KARST at the model's level | 72 | 6 | −0.275 [−0.864, −0.056] | 0.52; −0.40 | 0.60; −0.30 | 0.65; −0.12 |
| Controls A | Second form at default KARST's level | Default KARST | 72 | 6 | −0.645 [−1.238, −0.156] | 0.06; −0.86 | 0.17; −0.73 | 0.43; −0.34 |
| Controls A | Second form at default KARST's level | Neutral | 72 | 6 | −0.635 [−1.326, +0.065] | 0.06; −0.83 | 0.17; −0.69 | 0.43; −0.39 |
| Controls A | Second form at default KARST's level | KARST at the model's level | 72 | 6 | −0.648 [−1.309, −0.155] | 0.06; −0.87 | 0.17; −0.74 | 0.43; −0.34 |
| Controls A | Third form at default KARST's level | Default KARST | 72 | 6 | −0.420 [−1.151, −0.051] | 0.41; −0.51 | 0.46; −0.43 | 0.46; −0.32 |
| Controls A | Third form at default KARST's level | Neutral | 72 | 6 | −0.410 [−1.210, +0.199] | 0.41; −0.48 | 0.46; −0.39 | 0.46; −0.36 |
| Controls A | Third form at default KARST's level | KARST at the model's level | 72 | 6 | −0.423 [−1.163, −0.052] | 0.41; −0.51 | 0.46; −0.44 | 0.46; −0.32 |
| Controls A | Neutral | Default KARST | 72 | 6 | −0.010 [−0.361, +0.246] | 0.88; −0.03 | 0.86; −0.04 | 0.82; +0.04 |
| Controls A | Neutral at default KARST's level | Default KARST | 72 | 6 | −0.115 [−0.497, +0.028] | 0.76; −0.16 | 0.78; −0.12 | 0.71; −0.07 |
| Controls A | Neutral at default KARST's level | Neutral | 72 | 6 | −0.106 [−0.453, +0.015] | 0.76; −0.13 | 0.78; −0.08 | 0.71; −0.11 |
| Controls A | True landscape | Default KARST | 72 | 6 | −0.010 [−0.176, +0.210] | 0.84; −0.08 | 0.87; −0.03 | 0.85; +0.08 |
| Controls A | True landscape | Neutral | 72 | 6 | −0.001 [−0.290, +0.490] | 0.84; −0.05 | 0.87; +0.01 | 0.85; +0.03 |
| Controls B | Default KARST | Neutral | 78 | 6 | +0.051 [−0.139, +0.440] | 0.94; +0.02 | 0.77; −0.08 | 0.77; +0.21 |
| Controls B | KARST at the model's level | Default KARST | 78 | 6 | +0.019 [0.000, +0.045] | 0.94; 0.00 | 0.78; +0.01 | 0.81; +0.04 |
| Controls B | KARST at the model's level | Neutral | 78 | 6 | +0.070 [−0.125, +0.442] | 0.94; +0.03 | 0.78; −0.07 | 0.81; +0.25 |
| Controls B | First form | Default KARST | 78 | 6 | −0.256 [−0.613, +0.001] | 0.51; −0.42 | 0.42; −0.34 | 0.77; 0.00 |
| Controls B | First form | Neutral | 78 | 6 | −0.205 [−0.418, +0.169] | 0.51; −0.40 | 0.42; −0.42 | 0.77; +0.21 |
| Controls B | First form | KARST at the model's level | 78 | 6 | −0.274 [−0.615, −0.021] | 0.51; −0.43 | 0.42; −0.36 | 0.77; −0.04 |
| Controls B | Second form | Default KARST | 78 | 6 | −0.100 [−0.254, +0.028] | 0.75; −0.18 | 0.65; −0.12 | 0.77; 0.00 |
| Controls B | Second form | Neutral | 78 | 6 | −0.049 [−0.192, +0.280] | 0.75; −0.16 | 0.65; −0.20 | 0.77; +0.21 |
| Controls B | Second form | KARST at the model's level | 78 | 6 | −0.119 [−0.260, −0.002] | 0.75; −0.18 | 0.65; −0.13 | 0.77; −0.04 |
| Controls B | Third form | Default KARST | 78 | 6 | −0.098 [−0.257, +0.030] | 0.77; −0.16 | 0.65; −0.12 | 0.77; −0.01 |
| Controls B | Third form | Neutral | 78 | 6 | −0.047 [−0.191, +0.339] | 0.77; −0.14 | 0.65; −0.20 | 0.77; +0.20 |
| Controls B | Third form | KARST at the model's level | 78 | 6 | −0.116 [−0.261, +0.008] | 0.77; −0.17 | 0.65; −0.13 | 0.77; −0.05 |
| Controls B | Second form at default KARST's level | Default KARST | 78 | 6 | −0.237 [−0.434, +0.010] | 0.66; −0.28 | 0.56; −0.21 | 0.55; −0.23 |
| Controls B | Second form at default KARST's level | Neutral | 78 | 6 | −0.186 [−0.370, +0.218] | 0.66; −0.25 | 0.56; −0.29 | 0.55; −0.02 |
| Controls B | Second form at default KARST's level | KARST at the model's level | 78 | 6 | −0.255 [−0.445, −0.012] | 0.66; −0.28 | 0.56; −0.22 | 0.55; −0.27 |
| Controls B | Third form at default KARST's level | Default KARST | 78 | 6 | −0.233 [−0.433, +0.024] | 0.67; −0.26 | 0.56; −0.20 | 0.54; −0.23 |
| Controls B | Third form at default KARST's level | Neutral | 78 | 6 | −0.182 [−0.381, +0.240] | 0.67; −0.24 | 0.56; −0.28 | 0.54; −0.02 |
| Controls B | Third form at default KARST's level | KARST at the model's level | 78 | 6 | −0.252 [−0.438, +0.005] | 0.67; −0.27 | 0.56; −0.22 | 0.54; −0.27 |
| Controls B | Neutral | Default KARST | 78 | 6 | −0.051 [−0.440, +0.140] | 0.91; −0.02 | 0.85; +0.08 | 0.56; −0.21 |
| Controls B | Neutral at default KARST's level | Default KARST | 72 | 6 | −0.083 [−0.661, +0.060] | 0.69; −0.24 | 0.75; +0.03 | 0.68; −0.03 |
| Controls B | Neutral at default KARST's level | Neutral | 72 | 6 | −0.079 [−0.649, +0.220] | 0.69; −0.23 | 0.75; −0.11 | 0.68; +0.10 |
| Controls B | True landscape | Default KARST | 78 | 6 | +0.120 [−0.024, +0.370] | 0.95; +0.02 | 0.97; +0.20 | 0.92; +0.14 |
| Controls B | True landscape | Neutral | 78 | 6 | +0.171 [+0.049, +0.621] | 0.95; +0.04 | 0.97; +0.12 | 0.92; +0.35 |

**Propagator**

| Set | Forecast | Against | Units | Bases | Selection signal, difference | Day 11: signal; difference | Day 26 | Day 70 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | Default KARST | Neutral | 360 | 12 | +0.585 [+0.330, +0.965] | 0.93; +0.63 | 0.84; +0.61 | 0.76; +0.51 |
| Own landscapes | KARST at the model's level | Default KARST | 360 | 12 | 0.000 [−0.007, +0.008] | 0.92; −0.01 | 0.84; 0.00 | 0.77; +0.01 |
| Own landscapes | KARST at the model's level | Neutral | 360 | 12 | +0.585 [+0.332, +0.971] | 0.92; +0.62 | 0.84; +0.62 | 0.77; +0.52 |
| Own landscapes | First form | Default KARST | 360 | 12 | −0.347 [−0.509, −0.188] | 0.37; −0.56 | 0.51; −0.33 | 0.61; −0.15 |
| Own landscapes | First form | Neutral | 360 | 12 | +0.238 [+0.028, +0.537] | 0.37; +0.07 | 0.51; +0.28 | 0.61; +0.36 |
| Own landscapes | First form | KARST at the model's level | 360 | 12 | −0.347 [−0.513, −0.191] | 0.37; −0.55 | 0.51; −0.33 | 0.61; −0.16 |
| Own landscapes | Second form | Default KARST | 360 | 12 | −0.194 [−0.374, −0.050] | 0.58; −0.35 | 0.68; −0.16 | 0.70; −0.06 |
| Own landscapes | Second form | Neutral | 360 | 12 | +0.391 [+0.195, +0.680] | 0.58; +0.27 | 0.68; +0.45 | 0.70; +0.45 |
| Own landscapes | Second form | KARST at the model's level | 360 | 12 | −0.194 [−0.371, −0.051] | 0.58; −0.35 | 0.68; −0.17 | 0.70; −0.07 |
| Own landscapes | Third form | Default KARST | 360 | 12 | −0.181 [−0.343, −0.046] | 0.62; −0.31 | 0.68; −0.16 | 0.69; −0.07 |
| Own landscapes | Third form | Neutral | 360 | 12 | +0.404 [+0.214, +0.699] | 0.62; +0.31 | 0.68; +0.46 | 0.69; +0.44 |
| Own landscapes | Third form | KARST at the model's level | 360 | 12 | −0.181 [−0.345, −0.048] | 0.62; −0.31 | 0.68; −0.16 | 0.69; −0.08 |
| Own landscapes | First form at default KARST's level | Default KARST | 342 | 12 | −0.546 [−0.786, −0.295] | 0.16; −0.77 | 0.29; −0.55 | 0.46; −0.32 |
| Own landscapes | First form at default KARST's level | Neutral | 342 | 12 | −0.013 [−0.208, +0.326] | 0.16; −0.19 | 0.29; 0.00 | 0.46; +0.15 |
| Own landscapes | First form at default KARST's level | KARST at the model's level | 342 | 12 | −0.545 [−0.788, −0.301] | 0.16; −0.77 | 0.29; −0.55 | 0.46; −0.32 |
| Own landscapes | Second form at default KARST's level | Default KARST | 360 | 12 | −0.237 [−0.433, −0.064] | 0.56; −0.37 | 0.62; −0.22 | 0.65; −0.12 |
| Own landscapes | Second form at default KARST's level | Neutral | 360 | 12 | +0.349 [+0.140, +0.654] | 0.56; +0.25 | 0.62; +0.40 | 0.65; +0.40 |
| Own landscapes | Second form at default KARST's level | KARST at the model's level | 360 | 12 | −0.237 [−0.433, −0.063] | 0.56; −0.37 | 0.62; −0.22 | 0.65; −0.12 |
| Own landscapes | Third form at default KARST's level | Default KARST | 360 | 12 | −0.217 [−0.402, −0.056] | 0.60; −0.33 | 0.64; −0.20 | 0.64; −0.12 |
| Own landscapes | Third form at default KARST's level | Neutral | 360 | 12 | +0.368 [+0.173, +0.671] | 0.60; +0.30 | 0.64; +0.41 | 0.64; +0.39 |
| Own landscapes | Third form at default KARST's level | KARST at the model's level | 360 | 12 | −0.217 [−0.404, −0.059] | 0.60; −0.32 | 0.64; −0.20 | 0.64; −0.13 |
| Own landscapes | Neutral | Default KARST | 360 | 12 | −0.585 [−0.947, −0.325] | 0.30; −0.63 | 0.23; −0.61 | 0.25; −0.51 |
| Own landscapes | Neutral at default KARST's level | Default KARST | 339 | 12 | −0.549 [−0.779, −0.368] | 0.35; −0.57 | 0.29; −0.55 | 0.25; −0.52 |
| Own landscapes | Neutral at default KARST's level | Neutral | 339 | 12 | −0.037 [−0.214, +0.189] | 0.35; −0.01 | 0.29; −0.02 | 0.25; −0.07 |
| Own landscapes | Neutral at the model's level | Default KARST | 360 | 12 | −0.617 [−0.972, −0.379] | 0.25; −0.68 | 0.20; −0.65 | 0.24; −0.53 |
| Own landscapes | Neutral at the model's level | Neutral | 360 | 12 | −0.032 [−0.162, +0.062] | 0.25; −0.05 | 0.20; −0.03 | 0.24; −0.01 |
| Own landscapes | True landscape | Default KARST | 360 | 12 | +0.044 [−0.020, +0.120] | 0.91; −0.02 | 0.90; +0.05 | 0.86; +0.10 |
| Own landscapes | True landscape | Neutral | 360 | 12 | +0.629 [+0.373, +0.982] | 0.91; +0.61 | 0.90; +0.67 | 0.86; +0.61 |
| Coupled landscapes | Default KARST | Neutral | 502 | 6 | +0.177 [+0.014, +0.362] | 0.73; +0.39 | 0.55; +0.18 | 0.36; −0.04 |
| Coupled landscapes | KARST at the model's level | Default KARST | 502 | 6 | −0.004 [−0.017, +0.005] | 0.72; −0.01 | 0.55; 0.00 | 0.36; 0.00 |
| Coupled landscapes | KARST at the model's level | Neutral | 502 | 6 | +0.173 [−0.001, +0.367] | 0.72; +0.38 | 0.55; +0.18 | 0.36; −0.04 |
| Coupled landscapes | First form | Default KARST | 502 | 6 | −0.265 [−0.396, −0.135] | 0.23; −0.50 | 0.32; −0.23 | 0.30; −0.07 |
| Coupled landscapes | First form | Neutral | 502 | 6 | −0.088 [−0.222, +0.060] | 0.23; −0.11 | 0.32; −0.05 | 0.30; −0.11 |
| Coupled landscapes | First form | KARST at the model's level | 502 | 6 | −0.261 [−0.391, −0.121] | 0.23; −0.49 | 0.32; −0.23 | 0.30; −0.06 |
| Coupled landscapes | Second form | Default KARST | 502 | 6 | −0.011 [−0.089, +0.062] | 0.67; −0.06 | 0.55; 0.00 | 0.38; +0.02 |
| Coupled landscapes | Second form | Neutral | 502 | 6 | +0.166 [+0.015, +0.343] | 0.67; +0.33 | 0.55; +0.18 | 0.38; −0.02 |
| Coupled landscapes | Second form | KARST at the model's level | 502 | 6 | −0.007 [−0.088, +0.071] | 0.67; −0.05 | 0.55; 0.00 | 0.38; +0.03 |
| Coupled landscapes | Third form | Default KARST | 501 | 6 | −0.003 [−0.069, +0.063] | 0.69; −0.03 | 0.54; −0.01 | 0.40; +0.04 |
| Coupled landscapes | Third form | Neutral | 501 | 6 | +0.175 [+0.040, +0.334] | 0.69; +0.36 | 0.54; +0.17 | 0.40; 0.00 |
| Coupled landscapes | Third form | KARST at the model's level | 501 | 6 | +0.001 [−0.062, +0.075] | 0.69; −0.03 | 0.54; −0.01 | 0.40; +0.04 |
| Coupled landscapes | First form at default KARST's level | Default KARST | 502 | 6 | −0.297 [−0.416, −0.164] | 0.19; −0.54 | 0.27; −0.27 | 0.29; −0.08 |
| Coupled landscapes | First form at default KARST's level | Neutral | 502 | 6 | −0.120 [−0.235, +0.019] | 0.19; −0.15 | 0.27; −0.09 | 0.29; −0.12 |
| Coupled landscapes | First form at default KARST's level | KARST at the model's level | 502 | 6 | −0.293 [−0.413, −0.160] | 0.19; −0.54 | 0.27; −0.27 | 0.29; −0.07 |
| Coupled landscapes | Second form at default KARST's level | Default KARST | 502 | 6 | −0.017 [−0.098, +0.063] | 0.66; −0.07 | 0.53; −0.02 | 0.39; +0.03 |
| Coupled landscapes | Second form at default KARST's level | Neutral | 502 | 6 | +0.159 [+0.010, +0.339] | 0.66; +0.32 | 0.53; +0.17 | 0.39; −0.01 |
| Coupled landscapes | Second form at default KARST's level | KARST at the model's level | 502 | 6 | −0.014 [−0.094, +0.072] | 0.66; −0.06 | 0.53; −0.01 | 0.39; +0.03 |
| Coupled landscapes | Third form at default KARST's level | Default KARST | 501 | 6 | −0.012 [−0.077, +0.057] | 0.68; −0.05 | 0.52; −0.03 | 0.41; +0.04 |
| Coupled landscapes | Third form at default KARST's level | Neutral | 501 | 6 | +0.166 [+0.041, +0.334] | 0.68; +0.34 | 0.52; +0.15 | 0.41; +0.01 |
| Coupled landscapes | Third form at default KARST's level | KARST at the model's level | 501 | 6 | −0.009 [−0.073, +0.071] | 0.68; −0.05 | 0.52; −0.03 | 0.41; +0.05 |
| Coupled landscapes | Neutral | Default KARST | 502 | 6 | −0.177 [−0.362, −0.005] | 0.34; −0.39 | 0.37; −0.18 | 0.40; +0.04 |
| Coupled landscapes | Neutral at default KARST's level | Default KARST | 502 | 6 | −0.451 [−0.613, −0.300] | 0.07; −0.66 | 0.12; −0.43 | 0.10; −0.26 |
| Coupled landscapes | Neutral at default KARST's level | Neutral | 502 | 6 | −0.274 [−0.392, −0.122] | 0.07; −0.27 | 0.12; −0.25 | 0.10; −0.30 |
| Coupled landscapes | Neutral at the model's level | Default KARST | 502 | 6 | −0.743 [−0.842, −0.626] | −0.27; −1.00 | −0.22; −0.76 | −0.11; −0.47 |
| Coupled landscapes | Neutral at the model's level | Neutral | 502 | 6 | −0.566 [−0.728, −0.395] | −0.27; −0.61 | −0.22; −0.58 | −0.11; −0.51 |
| Coupled landscapes | True landscape | Default KARST | 502 | 6 | +0.326 [+0.256, +0.404] | 0.94; +0.21 | 0.93; +0.38 | 0.75; +0.39 |
| Coupled landscapes | True landscape | Neutral | 502 | 6 | +0.503 [+0.401, +0.628] | 0.94; +0.60 | 0.93; +0.56 | 0.75; +0.35 |
| Controls A | Default KARST | Neutral | 72 | 6 | +0.009 [−0.260, +0.349] | 0.92; +0.03 | 0.90; +0.04 | 0.77; −0.04 |
| Controls A | KARST at the model's level | Default KARST | 72 | 6 | +0.003 [−0.008, +0.046] | 0.92; 0.00 | 0.90; 0.00 | 0.77; 0.00 |
| Controls A | KARST at the model's level | Neutral | 72 | 6 | +0.012 [−0.240, +0.353] | 0.92; +0.03 | 0.90; +0.05 | 0.77; −0.04 |
| Controls A | First form | Default KARST | 72 | 6 | −0.496 [−0.846, −0.165] | 0.11; −0.81 | 0.35; −0.54 | 0.64; −0.13 |
| Controls A | First form | Neutral | 72 | 6 | −0.487 [−1.008, +0.086] | 0.11; −0.78 | 0.35; −0.50 | 0.64; −0.18 |
| Controls A | First form | KARST at the model's level | 72 | 6 | −0.499 [−0.851, −0.165] | 0.11; −0.81 | 0.35; −0.55 | 0.64; −0.13 |
| Controls A | Second form | Default KARST | 72 | 6 | −0.435 [−0.920, −0.147] | 0.21; −0.71 | 0.42; −0.48 | 0.66; −0.12 |
| Controls A | Second form | Neutral | 72 | 6 | −0.426 [−1.051, +0.118] | 0.21; −0.68 | 0.42; −0.44 | 0.66; −0.16 |
| Controls A | Second form | KARST at the model's level | 72 | 6 | −0.438 [−0.958, −0.146] | 0.21; −0.71 | 0.42; −0.48 | 0.66; −0.12 |
| Controls A | Third form | Default KARST | 72 | 6 | −0.271 [−0.840, −0.046] | 0.52; −0.40 | 0.60; −0.30 | 0.65; −0.12 |
| Controls A | Third form | Neutral | 72 | 6 | −0.263 [−1.045, +0.240] | 0.52; −0.37 | 0.60; −0.26 | 0.65; −0.16 |
| Controls A | Third form | KARST at the model's level | 72 | 6 | −0.274 [−0.881, −0.056] | 0.52; −0.40 | 0.60; −0.30 | 0.65; −0.12 |
| Controls A | First form at default KARST's level | Default KARST | 72 | 6 | −0.801 [−1.340, −0.224] | −0.18; −1.10 | 0.03; −0.87 | 0.34; −0.44 |
| Controls A | First form at default KARST's level | Neutral | 72 | 6 | −0.792 [−1.389, −0.035] | −0.18; −1.07 | 0.03; −0.83 | 0.34; −0.48 |
| Controls A | First form at default KARST's level | KARST at the model's level | 72 | 6 | −0.804 [−1.343, −0.222] | −0.18; −1.10 | 0.03; −0.87 | 0.34; −0.44 |
| Controls A | Second form at default KARST's level | Default KARST | 72 | 6 | −0.649 [−1.254, −0.156] | 0.05; −0.87 | 0.17; −0.73 | 0.43; −0.34 |
| Controls A | Second form at default KARST's level | Neutral | 72 | 6 | −0.640 [−1.305, +0.053] | 0.05; −0.84 | 0.17; −0.69 | 0.43; −0.39 |
| Controls A | Second form at default KARST's level | KARST at the model's level | 72 | 6 | −0.652 [−1.301, −0.155] | 0.05; −0.88 | 0.17; −0.74 | 0.43; −0.34 |
| Controls A | Third form at default KARST's level | Default KARST | 72 | 6 | −0.421 [−1.117, −0.045] | 0.40; −0.52 | 0.47; −0.43 | 0.47; −0.31 |
| Controls A | Third form at default KARST's level | Neutral | 72 | 6 | −0.412 [−1.208, +0.171] | 0.40; −0.49 | 0.47; −0.39 | 0.47; −0.35 |
| Controls A | Third form at default KARST's level | KARST at the model's level | 72 | 6 | −0.423 [−1.176, −0.044] | 0.40; −0.52 | 0.47; −0.44 | 0.47; −0.31 |
| Controls A | Neutral | Default KARST | 72 | 6 | −0.009 [−0.352, +0.258] | 0.89; −0.03 | 0.86; −0.04 | 0.82; +0.04 |
| Controls A | Neutral at default KARST's level | Default KARST | 72 | 6 | −0.120 [−0.485, +0.035] | 0.74; −0.18 | 0.78; −0.12 | 0.71; −0.07 |
| Controls A | Neutral at default KARST's level | Neutral | 72 | 6 | −0.111 [−0.457, +0.013] | 0.74; −0.15 | 0.78; −0.08 | 0.71; −0.11 |
| Controls A | Neutral at the model's level | Default KARST | 72 | 6 | −0.008 [−0.319, +0.266] | 0.87; −0.04 | 0.85; −0.05 | 0.84; +0.07 |
| Controls A | Neutral at the model's level | Neutral | 72 | 6 | +0.001 [−0.095, +0.050] | 0.87; −0.01 | 0.85; −0.01 | 0.84; +0.03 |
| Controls A | True landscape | Default KARST | 72 | 6 | −0.008 [−0.166, +0.223] | 0.85; −0.07 | 0.87; −0.03 | 0.85; +0.07 |
| Controls A | True landscape | Neutral | 72 | 6 | +0.001 [−0.293, +0.468] | 0.85; −0.04 | 0.87; +0.01 | 0.85; +0.03 |
| Controls B | Default KARST | Neutral | 78 | 6 | +0.054 [−0.122, +0.447] | 0.94; +0.03 | 0.77; −0.08 | 0.77; +0.21 |
| Controls B | KARST at the model's level | Default KARST | 78 | 6 | +0.019 [0.000, +0.045] | 0.94; 0.00 | 0.78; +0.01 | 0.81; +0.04 |
| Controls B | KARST at the model's level | Neutral | 78 | 6 | +0.072 [−0.097, +0.448] | 0.94; +0.04 | 0.78; −0.07 | 0.81; +0.25 |
| Controls B | First form | Default KARST | 78 | 6 | −0.264 [−0.587, +0.003] | 0.50; −0.43 | 0.41; −0.36 | 0.77; 0.00 |
| Controls B | First form | Neutral | 78 | 6 | −0.210 [−0.424, +0.155] | 0.50; −0.40 | 0.41; −0.44 | 0.77; +0.21 |
| Controls B | First form | KARST at the model's level | 78 | 6 | −0.282 [−0.632, −0.023] | 0.50; −0.44 | 0.41; −0.37 | 0.77; −0.04 |
| Controls B | Second form | Default KARST | 78 | 6 | −0.106 [−0.246, +0.020] | 0.74; −0.19 | 0.64; −0.13 | 0.77; 0.00 |
| Controls B | Second form | Neutral | 78 | 6 | −0.053 [−0.188, +0.288] | 0.74; −0.16 | 0.64; −0.21 | 0.77; +0.21 |
| Controls B | Second form | KARST at the model's level | 78 | 6 | −0.125 [−0.256, −0.008] | 0.74; −0.20 | 0.64; −0.14 | 0.77; −0.04 |
| Controls B | Third form | Default KARST | 78 | 6 | −0.097 [−0.245, +0.029] | 0.77; −0.16 | 0.65; −0.12 | 0.77; −0.01 |
| Controls B | Third form | Neutral | 78 | 6 | −0.044 [−0.177, +0.298] | 0.77; −0.13 | 0.65; −0.21 | 0.77; +0.20 |
| Controls B | Third form | KARST at the model's level | 78 | 6 | −0.116 [−0.252, +0.004] | 0.77; −0.17 | 0.65; −0.13 | 0.77; −0.05 |
| Controls B | First form at default KARST's level | Default KARST | 72 | 6 | −0.312 [−0.644, −0.069] | 0.48; −0.45 | 0.39; −0.33 | 0.56; −0.15 |
| Controls B | First form at default KARST's level | Neutral | 72 | 6 | −0.310 [−0.469, +0.141] | 0.48; −0.44 | 0.39; −0.47 | 0.56; −0.02 |
| Controls B | First form at default KARST's level | KARST at the model's level | 72 | 6 | −0.336 [−0.636, −0.093] | 0.48; −0.46 | 0.39; −0.34 | 0.56; −0.21 |
| Controls B | Second form at default KARST's level | Default KARST | 78 | 6 | −0.237 [−0.434, +0.015] | 0.66; −0.28 | 0.56; −0.21 | 0.55; −0.23 |
| Controls B | Second form at default KARST's level | Neutral | 78 | 6 | −0.183 [−0.362, +0.218] | 0.66; −0.24 | 0.56; −0.29 | 0.55; −0.02 |
| Controls B | Second form at default KARST's level | KARST at the model's level | 78 | 6 | −0.255 [−0.438, −0.012] | 0.66; −0.28 | 0.56; −0.22 | 0.55; −0.27 |
| Controls B | Third form at default KARST's level | Default KARST | 77 | 6 | −0.236 [−0.433, +0.026] | 0.67; −0.26 | 0.56; −0.20 | 0.51; −0.24 |
| Controls B | Third form at default KARST's level | Neutral | 77 | 6 | −0.179 [−0.362, +0.262] | 0.67; −0.23 | 0.56; −0.29 | 0.51; −0.02 |
| Controls B | Third form at default KARST's level | KARST at the model's level | 77 | 6 | −0.256 [−0.438, 0.000] | 0.67; −0.27 | 0.56; −0.22 | 0.51; −0.28 |
| Controls B | Neutral | Default KARST | 78 | 6 | −0.054 [−0.447, +0.129] | 0.90; −0.03 | 0.85; +0.08 | 0.56; −0.21 |
| Controls B | Neutral at default KARST's level | Default KARST | 72 | 6 | −0.084 [−0.686, +0.052] | 0.69; −0.24 | 0.75; +0.03 | 0.68; −0.03 |
| Controls B | Neutral at default KARST's level | Neutral | 72 | 6 | −0.081 [−0.634, +0.208] | 0.69; −0.23 | 0.75; −0.12 | 0.68; +0.10 |
| Controls B | Neutral at the model's level | Default KARST | 78 | 6 | −0.154 [−0.746, +0.127] | 0.78; −0.15 | 0.73; −0.04 | 0.50; −0.28 |
| Controls B | Neutral at the model's level | Neutral | 78 | 6 | −0.101 [−0.354, +0.096] | 0.78; −0.12 | 0.73; −0.12 | 0.50; −0.07 |
| Controls B | True landscape | Default KARST | 78 | 6 | +0.118 [−0.027, +0.379] | 0.95; +0.02 | 0.97; +0.20 | 0.91; +0.14 |
| Controls B | True landscape | Neutral | 78 | 6 | +0.172 [+0.053, +0.642] | 0.95; +0.05 | 0.97; +0.12 | 0.91; +0.35 |

### B4. Log score, Wasserstein distance, starting cells that take part

**Simulation**

| Set | Forecast | Units | Bases | Log score | Wasserstein distance | Starting cells that take part, % |
| --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | Default KARST | 360 | 12 | −9.68 [−10.62, −5.25] | 1.56 [0.95, 1.96] | 61 [49, 95] |
| Own landscapes | KARST at the model's level | 360 | 12 | −9.60 [−10.53, −5.15] | 1.53 [0.94, 1.91] | 61 [49, 95] |
| Own landscapes | First form | 360 | 12 | −9.35 [−10.36, −5.03] | 1.38 [0.93, 1.61] | 100 [100, 100] |
| Own landscapes | Second form | 360 | 12 | −9.34 [−10.37, −5.03] | 1.39 [0.92, 1.64] | 100 [100, 100] |
| Own landscapes | Third form | 360 | 12 | −9.35 [−10.38, −5.03] | 1.43 [0.91, 1.68] | 100 [100, 100] |
| Own landscapes | First form at default KARST's level | 342 | 12 | −9.66 [−10.85, −5.14] | 1.39 [0.93, 1.80] | 100 [100, 100] |
| Own landscapes | Second form at default KARST's level | 360 | 12 | −9.43 [−10.46, −5.14] | 1.41 [0.92, 1.62] | 100 [100, 100] |
| Own landscapes | Third form at default KARST's level | 360 | 12 | −9.44 [−10.48, −5.14] | 1.46 [0.91, 1.68] | 100 [100, 100] |
| Own landscapes | Neutral | 360 | 12 | −9.38 [−10.60, −5.19] | 1.52 [1.13, 1.88] | 100 [100, 100] |
| Own landscapes | Neutral at default KARST's level | 339 | 12 | −9.43 [−10.80, −5.08] | 1.46 [1.06, 1.91] | 100 [100, 100] |
| Own landscapes | True landscape | 360 | 12 | −8.57 [−9.96, −3.78] | 1.07 [0.52, 1.38] | 100 [100, 100] |
| Coupled landscapes | Default KARST | 502 | 6 | −12.28 [−13.13, −11.84] | 2.72 [2.43, 3.30] | 52 [42, 65] |
| Coupled landscapes | KARST at the model's level | 502 | 6 | −12.18 [−13.04, −11.70] | 2.69 [2.41, 3.28] | 52 [42, 65] |
| Coupled landscapes | First form | 502 | 6 | −11.79 [−12.64, −11.35] | 2.56 [2.32, 3.12] | 100 [100, 100] |
| Coupled landscapes | Second form | 502 | 6 | −11.79 [−12.62, −11.36] | 2.56 [2.27, 3.09] | 100 [100, 100] |
| Coupled landscapes | Third form | 502 | 6 | −11.79 [−12.62, −11.35] | 2.55 [2.25, 3.10] | 100 [100, 100] |
| Coupled landscapes | First form at default KARST's level | 502 | 6 | −11.90 [−12.73, −11.49] | 2.57 [2.34, 3.13] | 100 [100, 100] |
| Coupled landscapes | Second form at default KARST's level | 502 | 6 | −11.89 [−12.71, −11.50] | 2.57 [2.29, 3.11] | 100 [100, 100] |
| Coupled landscapes | Third form at default KARST's level | 502 | 6 | −11.90 [−12.71, −11.49] | 2.56 [2.28, 3.12] | 100 [100, 100] |
| Coupled landscapes | Neutral | 502 | 6 | −11.65 [−12.53, −11.23] | 2.74 [2.39, 3.28] | 100 [100, 100] |
| Coupled landscapes | Neutral at default KARST's level | 502 | 6 | −11.78 [−12.68, −11.35] | 2.71 [2.39, 3.24] | 100 [100, 100] |
| Coupled landscapes | True landscape | 502 | 6 | −11.23 [−12.20, −10.68] | 1.91 [1.71, 2.41] | 100 [100, 100] |
| Controls A | Default KARST | 72 | 6 | −11.68 [−15.48, −6.62] | 1.57 [0.86, 2.75] | 62 [17, 97] |
| Controls A | KARST at the model's level | 72 | 6 | −11.53 [−15.45, −6.29] | 1.53 [0.84, 2.70] | 62 [17, 97] |
| Controls A | First form | 72 | 6 | −11.09 [−15.41, −6.13] | 1.46 [0.82, 2.60] | 100 [100, 100] |
| Controls A | Second form | 72 | 6 | −11.11 [−15.41, −6.13] | 1.44 [0.81, 2.60] | 100 [100, 100] |
| Controls A | Third form | 72 | 6 | −11.08 [−15.41, −6.12] | 1.46 [0.81, 2.62] | 100 [100, 100] |
| Controls A | Second form at default KARST's level | 72 | 6 | −11.26 [−15.44, −6.45] | 1.48 [0.84, 2.61] | 100 [100, 100] |
| Controls A | Third form at default KARST's level | 72 | 6 | −11.25 [−15.44, −6.45] | 1.51 [0.84, 2.66] | 100 [100, 100] |
| Controls A | Neutral | 72 | 6 | −10.85 [−15.40, −6.11] | 1.60 [0.88, 2.51] | 100 [100, 100] |
| Controls A | Neutral at default KARST's level | 72 | 6 | −11.01 [−15.42, −6.33] | 1.59 [0.87, 2.48] | 100 [100, 100] |
| Controls A | True landscape | 72 | 6 | −10.47 [−15.38, −5.29] | 1.19 [0.60, 2.31] | 100 [100, 100] |
| Controls B | Default KARST | 78 | 6 | −8.19 [−15.54, −5.03] | 1.27 [0.73, 3.18] | 86 [14, 99] |
| Controls B | KARST at the model's level | 78 | 6 | −7.98 [−15.54, −4.75] | 1.28 [0.72, 3.13] | 86 [14, 99] |
| Controls B | First form | 78 | 6 | −7.73 [−15.34, −3.92] | 1.30 [0.72, 2.71] | 100 [100, 100] |
| Controls B | Second form | 78 | 6 | −7.75 [−15.34, −3.97] | 1.27 [0.72, 2.60] | 100 [100, 100] |
| Controls B | Third form | 78 | 6 | −7.75 [−15.34, −3.96] | 1.27 [0.72, 2.63] | 100 [100, 100] |
| Controls B | Second form at default KARST's level | 78 | 6 | −7.98 [−15.35, −4.23] | 1.26 [0.73, 2.58] | 100 [100, 100] |
| Controls B | Third form at default KARST's level | 78 | 6 | −7.96 [−15.35, −4.23] | 1.26 [0.73, 2.62] | 100 [100, 100] |
| Controls B | Neutral | 78 | 6 | −7.62 [−15.28, −3.64] | 1.57 [0.82, 2.73] | 100 [100, 100] |
| Controls B | Neutral at default KARST's level | 72 | 6 | −7.77 [−15.17, −3.60] | 1.52 [0.81, 2.76] | 100 [100, 100] |
| Controls B | True landscape | 78 | 6 | −6.99 [−15.21, −1.76] | 1.04 [0.22, 2.11] | 100 [100, 100] |

**Propagator**

| Set | Forecast | Units | Bases | Log score | Wasserstein distance | Starting cells that take part, % |
| --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | Default KARST | 360 | 12 | −9.68 [−10.62, −5.25] | 1.56 [0.95, 1.96] | 61 [49, 95] |
| Own landscapes | KARST at the model's level | 360 | 12 | −9.59 [−10.53, −5.14] | 1.53 [0.94, 1.91] | 61 [49, 95] |
| Own landscapes | First form | 360 | 12 | −9.34 [−10.36, −5.03] | 1.37 [0.93, 1.61] | 100 [100, 100] |
| Own landscapes | Second form | 360 | 12 | −9.34 [−10.36, −5.02] | 1.39 [0.92, 1.64] | 100 [100, 100] |
| Own landscapes | Third form | 360 | 12 | −9.35 [−10.38, −5.02] | 1.42 [0.91, 1.68] | 100 [100, 100] |
| Own landscapes | First form at default KARST's level | 342 | 12 | −9.66 [−10.85, −5.14] | 1.39 [0.93, 1.80] | 100 [100, 100] |
| Own landscapes | Second form at default KARST's level | 360 | 12 | −9.43 [−10.46, −5.14] | 1.41 [0.92, 1.62] | 100 [100, 100] |
| Own landscapes | Third form at default KARST's level | 360 | 12 | −9.44 [−10.48, −5.13] | 1.46 [0.91, 1.68] | 100 [100, 100] |
| Own landscapes | Neutral | 360 | 12 | −9.37 [−10.60, −5.18] | 1.52 [1.13, 1.88] | 100 [100, 100] |
| Own landscapes | Neutral at default KARST's level | 339 | 12 | −9.42 [−10.80, −5.07] | 1.46 [1.06, 1.91] | 100 [100, 100] |
| Own landscapes | Neutral at the model's level | 360 | 12 | −9.34 [−10.52, −5.16] | 1.52 [1.14, 1.84] | 100 [100, 100] |
| Own landscapes | True landscape | 360 | 12 | −8.56 [−9.96, −3.80] | 1.07 [0.54, 1.38] | 100 [100, 100] |
| Coupled landscapes | Default KARST | 502 | 6 | −12.28 [−13.13, −11.83] | 2.72 [2.44, 3.30] | 52 [42, 65] |
| Coupled landscapes | KARST at the model's level | 502 | 6 | −12.18 [−13.04, −11.70] | 2.69 [2.41, 3.28] | 52 [42, 65] |
| Coupled landscapes | First form | 502 | 6 | −11.79 [−12.63, −11.35] | 2.56 [2.32, 3.12] | 100 [100, 100] |
| Coupled landscapes | Second form | 502 | 6 | −11.79 [−12.62, −11.35] | 2.56 [2.27, 3.09] | 100 [100, 100] |
| Coupled landscapes | Third form | 502 | 6 | −11.79 [−12.62, −11.35] | 2.56 [2.25, 3.10] | 100 [100, 100] |
| Coupled landscapes | First form at default KARST's level | 502 | 6 | −11.89 [−12.73, −11.49] | 2.57 [2.34, 3.13] | 100 [100, 100] |
| Coupled landscapes | Second form at default KARST's level | 502 | 6 | −11.89 [−12.71, −11.49] | 2.57 [2.29, 3.11] | 100 [100, 100] |
| Coupled landscapes | Third form at default KARST's level | 502 | 6 | −11.89 [−12.71, −11.49] | 2.57 [2.28, 3.12] | 100 [100, 100] |
| Coupled landscapes | Neutral | 502 | 6 | −11.65 [−12.53, −11.22] | 2.74 [2.39, 3.29] | 100 [100, 100] |
| Coupled landscapes | Neutral at default KARST's level | 502 | 6 | −11.77 [−12.68, −11.35] | 2.71 [2.39, 3.24] | 100 [100, 100] |
| Coupled landscapes | Neutral at the model's level | 502 | 6 | −11.65 [−12.55, −11.21] | 2.73 [2.39, 3.25] | 100 [100, 100] |
| Coupled landscapes | True landscape | 502 | 6 | −11.22 [−12.20, −10.68] | 1.91 [1.71, 2.41] | 100 [100, 100] |
| Controls A | Default KARST | 72 | 6 | −11.68 [−15.48, −6.61] | 1.57 [0.86, 2.75] | 62 [17, 97] |
| Controls A | KARST at the model's level | 72 | 6 | −11.52 [−15.45, −6.28] | 1.53 [0.84, 2.70] | 62 [17, 97] |
| Controls A | First form | 72 | 6 | −11.09 [−15.41, −6.12] | 1.46 [0.82, 2.60] | 100 [100, 100] |
| Controls A | Second form | 72 | 6 | −11.10 [−15.41, −6.12] | 1.44 [0.81, 2.60] | 100 [100, 100] |
| Controls A | Third form | 72 | 6 | −11.08 [−15.41, −6.11] | 1.46 [0.81, 2.62] | 100 [100, 100] |
| Controls A | First form at default KARST's level | 72 | 6 | −11.24 [−15.44, −6.45] | 1.49 [0.84, 2.59] | 100 [100, 100] |
| Controls A | Second form at default KARST's level | 72 | 6 | −11.26 [−15.44, −6.45] | 1.48 [0.84, 2.61] | 100 [100, 100] |
| Controls A | Third form at default KARST's level | 72 | 6 | −11.24 [−15.44, −6.44] | 1.52 [0.84, 2.66] | 100 [100, 100] |
| Controls A | Neutral | 72 | 6 | −10.84 [−15.40, −6.10] | 1.60 [0.88, 2.51] | 100 [100, 100] |
| Controls A | Neutral at default KARST's level | 72 | 6 | −11.00 [−15.42, −6.32] | 1.59 [0.87, 2.48] | 100 [100, 100] |
| Controls A | Neutral at the model's level | 72 | 6 | −10.80 [−15.39, −5.98] | 1.61 [0.89, 2.53] | 100 [100, 100] |
| Controls A | True landscape | 72 | 6 | −10.47 [−15.38, −5.28] | 1.18 [0.60, 2.31] | 100 [100, 100] |
| Controls B | Default KARST | 78 | 6 | −8.19 [−15.54, −5.02] | 1.27 [0.73, 3.18] | 86 [14, 99] |
| Controls B | KARST at the model's level | 78 | 6 | −7.97 [−15.54, −4.75] | 1.28 [0.72, 3.13] | 86 [14, 99] |
| Controls B | First form | 78 | 6 | −7.72 [−15.34, −3.92] | 1.30 [0.72, 2.71] | 100 [100, 100] |
| Controls B | Second form | 78 | 6 | −7.75 [−15.34, −3.97] | 1.27 [0.72, 2.60] | 100 [100, 100] |
| Controls B | Third form | 78 | 6 | −7.74 [−15.34, −3.97] | 1.27 [0.72, 2.63] | 100 [100, 100] |
| Controls B | First form at default KARST's level | 72 | 6 | −7.95 [−15.24, −4.17] | 1.29 [0.73, 2.72] | 100 [100, 100] |
| Controls B | Second form at default KARST's level | 78 | 6 | −7.97 [−15.35, −4.23] | 1.26 [0.73, 2.58] | 100 [100, 100] |
| Controls B | Third form at default KARST's level | 78 | 6 | −7.96 [−15.35, −4.23] | 1.26 [0.73, 2.62] | 100 [100, 100] |
| Controls B | Neutral | 78 | 6 | −7.61 [−15.28, −3.62] | 1.57 [0.82, 2.73] | 100 [100, 100] |
| Controls B | Neutral at default KARST's level | 72 | 6 | −7.76 [−15.17, −3.59] | 1.53 [0.81, 2.76] | 100 [100, 100] |
| Controls B | Neutral at the model's level | 78 | 6 | −7.58 [−15.28, −3.72] | 1.61 [0.84, 2.74] | 100 [100, 100] |
| Controls B | True landscape | 78 | 6 | −6.98 [−15.21, −1.76] | 1.04 [0.23, 2.11] | 100 [100, 100] |

### B5. Error at frequent karyotypes

**Simulation**

| Set | Forecast | Against | Units | Its error | Error of the other | Ratio | Data sets without a frequent karyotype |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | Default KARST | Neutral | 345 | 0.0997 | 0.0737 | 1.35 | 5 |
| Own landscapes | Default KARST | True landscape | 345 | 0.0997 | 0.0177 | 5.62 | 5 |
| Own landscapes | KARST at the model's level | Default KARST | 345 | 0.0749 | 0.0997 | 0.75 | 5 |
| Own landscapes | KARST at the model's level | Neutral | 345 | 0.0749 | 0.0737 | 1.02 | 5 |
| Own landscapes | KARST at the model's level | True landscape | 345 | 0.0749 | 0.0177 | 4.22 | 5 |
| Own landscapes | First form | Default KARST | 345 | 0.0695 | 0.0997 | 0.70 | 5 |
| Own landscapes | First form | Neutral | 345 | 0.0695 | 0.0737 | 0.94 | 5 |
| Own landscapes | First form | True landscape | 345 | 0.0695 | 0.0177 | 3.92 | 5 |
| Own landscapes | First form | KARST at the model's level | 345 | 0.0695 | 0.0749 | 0.93 | 5 |
| Own landscapes | Second form | Default KARST | 345 | 0.0771 | 0.0997 | 0.77 | 5 |
| Own landscapes | Second form | Neutral | 345 | 0.0771 | 0.0737 | 1.05 | 5 |
| Own landscapes | Second form | True landscape | 345 | 0.0771 | 0.0177 | 4.34 | 5 |
| Own landscapes | Second form | KARST at the model's level | 345 | 0.0771 | 0.0749 | 1.03 | 5 |
| Own landscapes | Third form | Default KARST | 345 | 0.0762 | 0.0997 | 0.76 | 5 |
| Own landscapes | Third form | Neutral | 345 | 0.0762 | 0.0737 | 1.03 | 5 |
| Own landscapes | Third form | True landscape | 345 | 0.0762 | 0.0177 | 4.30 | 5 |
| Own landscapes | Third form | KARST at the model's level | 345 | 0.0762 | 0.0749 | 1.02 | 5 |
| Own landscapes | First form at default KARST's level | Default KARST | 327 | 0.0814 | 0.0997 | 0.82 | 5 |
| Own landscapes | First form at default KARST's level | Neutral | 327 | 0.0814 | 0.0702 | 1.16 | 5 |
| Own landscapes | First form at default KARST's level | True landscape | 327 | 0.0814 | 0.0177 | 4.59 | 5 |
| Own landscapes | First form at default KARST's level | KARST at the model's level | 327 | 0.0814 | 0.0767 | 1.06 | 5 |
| Own landscapes | Second form at default KARST's level | Default KARST | 345 | 0.0858 | 0.0997 | 0.86 | 5 |
| Own landscapes | Second form at default KARST's level | Neutral | 345 | 0.0858 | 0.0737 | 1.16 | 5 |
| Own landscapes | Second form at default KARST's level | True landscape | 345 | 0.0858 | 0.0177 | 4.83 | 5 |
| Own landscapes | Second form at default KARST's level | KARST at the model's level | 345 | 0.0858 | 0.0749 | 1.14 | 5 |
| Own landscapes | Third form at default KARST's level | Default KARST | 345 | 0.0847 | 0.0997 | 0.85 | 5 |
| Own landscapes | Third form at default KARST's level | Neutral | 345 | 0.0847 | 0.0737 | 1.15 | 5 |
| Own landscapes | Third form at default KARST's level | True landscape | 345 | 0.0847 | 0.0177 | 4.77 | 5 |
| Own landscapes | Third form at default KARST's level | KARST at the model's level | 345 | 0.0847 | 0.0749 | 1.13 | 5 |
| Own landscapes | Neutral | Default KARST | 345 | 0.0737 | 0.0997 | 0.74 | 5 |
| Own landscapes | Neutral | True landscape | 345 | 0.0737 | 0.0177 | 4.15 | 5 |
| Own landscapes | Neutral at default KARST's level | Default KARST | 324 | 0.0550 | 0.0997 | 0.55 | 5 |
| Own landscapes | Neutral at default KARST's level | Neutral | 324 | 0.0550 | 0.0702 | 0.78 | 5 |
| Own landscapes | Neutral at default KARST's level | True landscape | 324 | 0.0550 | 0.0177 | 3.10 | 5 |
| Own landscapes | True landscape | Default KARST | 345 | 0.0177 | 0.0997 | 0.18 | 5 |
| Own landscapes | True landscape | Neutral | 345 | 0.0177 | 0.0737 | 0.24 | 5 |
| Coupled landscapes | Default KARST | Neutral | 502 | 0.0533 | 0.0122 | 4.36 | 0 |
| Coupled landscapes | Default KARST | True landscape | 502 | 0.0533 | 0.0072 | 7.43 | 0 |
| Coupled landscapes | KARST at the model's level | Default KARST | 502 | 0.0389 | 0.0533 | 0.73 | 0 |
| Coupled landscapes | KARST at the model's level | Neutral | 502 | 0.0389 | 0.0122 | 3.19 | 0 |
| Coupled landscapes | KARST at the model's level | True landscape | 502 | 0.0389 | 0.0072 | 5.43 | 0 |
| Coupled landscapes | First form | Default KARST | 502 | 0.0266 | 0.0533 | 0.50 | 0 |
| Coupled landscapes | First form | Neutral | 502 | 0.0266 | 0.0122 | 2.18 | 0 |
| Coupled landscapes | First form | True landscape | 502 | 0.0266 | 0.0072 | 3.71 | 0 |
| Coupled landscapes | First form | KARST at the model's level | 502 | 0.0266 | 0.0389 | 0.68 | 0 |
| Coupled landscapes | Second form | Default KARST | 502 | 0.0335 | 0.0533 | 0.63 | 0 |
| Coupled landscapes | Second form | Neutral | 502 | 0.0335 | 0.0122 | 2.74 | 0 |
| Coupled landscapes | Second form | True landscape | 502 | 0.0335 | 0.0072 | 4.67 | 0 |
| Coupled landscapes | Second form | KARST at the model's level | 502 | 0.0335 | 0.0389 | 0.86 | 0 |
| Coupled landscapes | Third form | Default KARST | 502 | 0.0318 | 0.0533 | 0.60 | 0 |
| Coupled landscapes | Third form | Neutral | 502 | 0.0318 | 0.0122 | 2.60 | 0 |
| Coupled landscapes | Third form | True landscape | 502 | 0.0318 | 0.0072 | 4.44 | 0 |
| Coupled landscapes | Third form | KARST at the model's level | 502 | 0.0318 | 0.0389 | 0.82 | 0 |
| Coupled landscapes | First form at default KARST's level | Default KARST | 502 | 0.0373 | 0.0533 | 0.70 | 0 |
| Coupled landscapes | First form at default KARST's level | Neutral | 502 | 0.0373 | 0.0122 | 3.05 | 0 |
| Coupled landscapes | First form at default KARST's level | True landscape | 502 | 0.0373 | 0.0072 | 5.21 | 0 |
| Coupled landscapes | First form at default KARST's level | KARST at the model's level | 502 | 0.0373 | 0.0389 | 0.96 | 0 |
| Coupled landscapes | Second form at default KARST's level | Default KARST | 502 | 0.0447 | 0.0533 | 0.84 | 0 |
| Coupled landscapes | Second form at default KARST's level | Neutral | 502 | 0.0447 | 0.0122 | 3.66 | 0 |
| Coupled landscapes | Second form at default KARST's level | True landscape | 502 | 0.0447 | 0.0072 | 6.23 | 0 |
| Coupled landscapes | Second form at default KARST's level | KARST at the model's level | 502 | 0.0447 | 0.0389 | 1.15 | 0 |
| Coupled landscapes | Third form at default KARST's level | Default KARST | 502 | 0.0436 | 0.0533 | 0.82 | 0 |
| Coupled landscapes | Third form at default KARST's level | Neutral | 502 | 0.0436 | 0.0122 | 3.57 | 0 |
| Coupled landscapes | Third form at default KARST's level | True landscape | 502 | 0.0436 | 0.0072 | 6.09 | 0 |
| Coupled landscapes | Third form at default KARST's level | KARST at the model's level | 502 | 0.0436 | 0.0389 | 1.12 | 0 |
| Coupled landscapes | Neutral | Default KARST | 502 | 0.0122 | 0.0533 | 0.23 | 0 |
| Coupled landscapes | Neutral | True landscape | 502 | 0.0122 | 0.0072 | 1.70 | 0 |
| Coupled landscapes | Neutral at default KARST's level | Default KARST | 502 | 0.0186 | 0.0533 | 0.35 | 0 |
| Coupled landscapes | Neutral at default KARST's level | Neutral | 502 | 0.0186 | 0.0122 | 1.52 | 0 |
| Coupled landscapes | Neutral at default KARST's level | True landscape | 502 | 0.0186 | 0.0072 | 2.59 | 0 |
| Coupled landscapes | True landscape | Default KARST | 502 | 0.0072 | 0.0533 | 0.13 | 0 |
| Coupled landscapes | True landscape | Neutral | 502 | 0.0072 | 0.0122 | 0.59 | 0 |
| Controls A | Default KARST | Neutral | 69 | 0.0484 | 0.0102 | 4.74 | 1 |
| Controls A | Default KARST | True landscape | 69 | 0.0484 | 0.0081 | 5.99 | 1 |
| Controls A | KARST at the model's level | Default KARST | 69 | 0.0353 | 0.0484 | 0.73 | 1 |
| Controls A | KARST at the model's level | Neutral | 69 | 0.0353 | 0.0102 | 3.46 | 1 |
| Controls A | KARST at the model's level | True landscape | 69 | 0.0353 | 0.0081 | 4.38 | 1 |
| Controls A | First form | Default KARST | 69 | 0.0181 | 0.0484 | 0.37 | 1 |
| Controls A | First form | Neutral | 69 | 0.0181 | 0.0102 | 1.77 | 1 |
| Controls A | First form | True landscape | 69 | 0.0181 | 0.0081 | 2.24 | 1 |
| Controls A | First form | KARST at the model's level | 69 | 0.0181 | 0.0353 | 0.51 | 1 |
| Controls A | Second form | Default KARST | 69 | 0.0208 | 0.0484 | 0.43 | 1 |
| Controls A | Second form | Neutral | 69 | 0.0208 | 0.0102 | 2.04 | 1 |
| Controls A | Second form | True landscape | 69 | 0.0208 | 0.0081 | 2.58 | 1 |
| Controls A | Second form | KARST at the model's level | 69 | 0.0208 | 0.0353 | 0.59 | 1 |
| Controls A | Third form | Default KARST | 69 | 0.0189 | 0.0484 | 0.39 | 1 |
| Controls A | Third form | Neutral | 69 | 0.0189 | 0.0102 | 1.85 | 1 |
| Controls A | Third form | True landscape | 69 | 0.0189 | 0.0081 | 2.34 | 1 |
| Controls A | Third form | KARST at the model's level | 69 | 0.0189 | 0.0353 | 0.53 | 1 |
| Controls A | Second form at default KARST's level | Default KARST | 69 | 0.0279 | 0.0484 | 0.58 | 1 |
| Controls A | Second form at default KARST's level | Neutral | 69 | 0.0279 | 0.0102 | 2.73 | 1 |
| Controls A | Second form at default KARST's level | True landscape | 69 | 0.0279 | 0.0081 | 3.45 | 1 |
| Controls A | Second form at default KARST's level | KARST at the model's level | 69 | 0.0279 | 0.0353 | 0.79 | 1 |
| Controls A | Third form at default KARST's level | Default KARST | 69 | 0.0242 | 0.0484 | 0.50 | 1 |
| Controls A | Third form at default KARST's level | Neutral | 69 | 0.0242 | 0.0102 | 2.37 | 1 |
| Controls A | Third form at default KARST's level | True landscape | 69 | 0.0242 | 0.0081 | 3.00 | 1 |
| Controls A | Third form at default KARST's level | KARST at the model's level | 69 | 0.0242 | 0.0353 | 0.69 | 1 |
| Controls A | Neutral | Default KARST | 69 | 0.0102 | 0.0484 | 0.21 | 1 |
| Controls A | Neutral | True landscape | 69 | 0.0102 | 0.0081 | 1.26 | 1 |
| Controls A | Neutral at default KARST's level | Default KARST | 69 | 0.0132 | 0.0484 | 0.27 | 1 |
| Controls A | Neutral at default KARST's level | Neutral | 69 | 0.0132 | 0.0102 | 1.30 | 1 |
| Controls A | Neutral at default KARST's level | True landscape | 69 | 0.0132 | 0.0081 | 1.64 | 1 |
| Controls A | True landscape | Default KARST | 69 | 0.0081 | 0.0484 | 0.17 | 1 |
| Controls A | True landscape | Neutral | 69 | 0.0081 | 0.0102 | 0.79 | 1 |
| Controls B | Default KARST | Neutral | 75 | 0.0668 | 0.0473 | 1.41 | 1 |
| Controls B | Default KARST | True landscape | 75 | 0.0668 | 0.0138 | 4.84 | 1 |
| Controls B | KARST at the model's level | Default KARST | 75 | 0.0557 | 0.0668 | 0.83 | 1 |
| Controls B | KARST at the model's level | Neutral | 75 | 0.0557 | 0.0473 | 1.18 | 1 |
| Controls B | KARST at the model's level | True landscape | 75 | 0.0557 | 0.0138 | 4.04 | 1 |
| Controls B | First form | Default KARST | 75 | 0.0528 | 0.0668 | 0.79 | 1 |
| Controls B | First form | Neutral | 75 | 0.0528 | 0.0473 | 1.12 | 1 |
| Controls B | First form | True landscape | 75 | 0.0528 | 0.0138 | 3.83 | 1 |
| Controls B | First form | KARST at the model's level | 75 | 0.0528 | 0.0557 | 0.95 | 1 |
| Controls B | Second form | Default KARST | 75 | 0.0784 | 0.0668 | 1.17 | 1 |
| Controls B | Second form | Neutral | 75 | 0.0784 | 0.0473 | 1.66 | 1 |
| Controls B | Second form | True landscape | 75 | 0.0784 | 0.0138 | 5.68 | 1 |
| Controls B | Second form | KARST at the model's level | 75 | 0.0784 | 0.0557 | 1.41 | 1 |
| Controls B | Third form | Default KARST | 75 | 0.0784 | 0.0668 | 1.17 | 1 |
| Controls B | Third form | Neutral | 75 | 0.0784 | 0.0473 | 1.66 | 1 |
| Controls B | Third form | True landscape | 75 | 0.0784 | 0.0138 | 5.69 | 1 |
| Controls B | Third form | KARST at the model's level | 75 | 0.0784 | 0.0557 | 1.41 | 1 |
| Controls B | Second form at default KARST's level | Default KARST | 75 | 0.0872 | 0.0668 | 1.31 | 1 |
| Controls B | Second form at default KARST's level | Neutral | 75 | 0.0872 | 0.0473 | 1.84 | 1 |
| Controls B | Second form at default KARST's level | True landscape | 75 | 0.0872 | 0.0138 | 6.32 | 1 |
| Controls B | Second form at default KARST's level | KARST at the model's level | 75 | 0.0872 | 0.0557 | 1.56 | 1 |
| Controls B | Third form at default KARST's level | Default KARST | 75 | 0.0871 | 0.0668 | 1.31 | 1 |
| Controls B | Third form at default KARST's level | Neutral | 75 | 0.0871 | 0.0473 | 1.84 | 1 |
| Controls B | Third form at default KARST's level | True landscape | 75 | 0.0871 | 0.0138 | 6.32 | 1 |
| Controls B | Third form at default KARST's level | KARST at the model's level | 75 | 0.0871 | 0.0557 | 1.56 | 1 |
| Controls B | Neutral | Default KARST | 75 | 0.0473 | 0.0668 | 0.71 | 1 |
| Controls B | Neutral | True landscape | 75 | 0.0473 | 0.0138 | 3.43 | 1 |
| Controls B | Neutral at default KARST's level | Default KARST | 72 | 0.0568 | 0.0668 | 0.85 | 0 |
| Controls B | Neutral at default KARST's level | Neutral | 72 | 0.0568 | 0.0473 | 1.20 | 0 |
| Controls B | Neutral at default KARST's level | True landscape | 72 | 0.0568 | 0.0138 | 4.12 | 0 |
| Controls B | True landscape | Default KARST | 75 | 0.0138 | 0.0668 | 0.21 | 1 |
| Controls B | True landscape | Neutral | 75 | 0.0138 | 0.0473 | 0.29 | 1 |

**Propagator**

| Set | Forecast | Against | Units | Its error | Error of the other | Ratio | Data sets without a frequent karyotype |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | Default KARST | Neutral | 345 | 0.0997 | 0.0737 | 1.35 | 5 |
| Own landscapes | Default KARST | True landscape | 345 | 0.0997 | 0.0180 | 5.52 | 5 |
| Own landscapes | KARST at the model's level | Default KARST | 345 | 0.0749 | 0.0997 | 0.75 | 5 |
| Own landscapes | KARST at the model's level | Neutral | 345 | 0.0749 | 0.0737 | 1.02 | 5 |
| Own landscapes | KARST at the model's level | True landscape | 345 | 0.0749 | 0.0180 | 4.15 | 5 |
| Own landscapes | First form | Default KARST | 345 | 0.0694 | 0.0997 | 0.70 | 5 |
| Own landscapes | First form | Neutral | 345 | 0.0694 | 0.0737 | 0.94 | 5 |
| Own landscapes | First form | True landscape | 345 | 0.0694 | 0.0180 | 3.85 | 5 |
| Own landscapes | First form | KARST at the model's level | 345 | 0.0694 | 0.0749 | 0.93 | 5 |
| Own landscapes | Second form | Default KARST | 345 | 0.0770 | 0.0997 | 0.77 | 5 |
| Own landscapes | Second form | Neutral | 345 | 0.0770 | 0.0737 | 1.05 | 5 |
| Own landscapes | Second form | True landscape | 345 | 0.0770 | 0.0180 | 4.27 | 5 |
| Own landscapes | Second form | KARST at the model's level | 345 | 0.0770 | 0.0749 | 1.03 | 5 |
| Own landscapes | Third form | Default KARST | 345 | 0.0761 | 0.0997 | 0.76 | 5 |
| Own landscapes | Third form | Neutral | 345 | 0.0761 | 0.0737 | 1.03 | 5 |
| Own landscapes | Third form | True landscape | 345 | 0.0761 | 0.0180 | 4.22 | 5 |
| Own landscapes | Third form | KARST at the model's level | 345 | 0.0761 | 0.0749 | 1.02 | 5 |
| Own landscapes | First form at default KARST's level | Default KARST | 327 | 0.0814 | 0.0997 | 0.82 | 5 |
| Own landscapes | First form at default KARST's level | Neutral | 327 | 0.0814 | 0.0702 | 1.16 | 5 |
| Own landscapes | First form at default KARST's level | True landscape | 327 | 0.0814 | 0.0190 | 4.29 | 5 |
| Own landscapes | First form at default KARST's level | KARST at the model's level | 327 | 0.0814 | 0.0767 | 1.06 | 5 |
| Own landscapes | Second form at default KARST's level | Default KARST | 345 | 0.0858 | 0.0997 | 0.86 | 5 |
| Own landscapes | Second form at default KARST's level | Neutral | 345 | 0.0858 | 0.0737 | 1.16 | 5 |
| Own landscapes | Second form at default KARST's level | True landscape | 345 | 0.0858 | 0.0180 | 4.75 | 5 |
| Own landscapes | Second form at default KARST's level | KARST at the model's level | 345 | 0.0858 | 0.0749 | 1.15 | 5 |
| Own landscapes | Third form at default KARST's level | Default KARST | 345 | 0.0847 | 0.0997 | 0.85 | 5 |
| Own landscapes | Third form at default KARST's level | Neutral | 345 | 0.0847 | 0.0737 | 1.15 | 5 |
| Own landscapes | Third form at default KARST's level | True landscape | 345 | 0.0847 | 0.0180 | 4.69 | 5 |
| Own landscapes | Third form at default KARST's level | KARST at the model's level | 345 | 0.0847 | 0.0749 | 1.13 | 5 |
| Own landscapes | Neutral | Default KARST | 345 | 0.0737 | 0.0997 | 0.74 | 5 |
| Own landscapes | Neutral | True landscape | 345 | 0.0737 | 0.0180 | 4.08 | 5 |
| Own landscapes | Neutral at default KARST's level | Default KARST | 324 | 0.0550 | 0.0997 | 0.55 | 5 |
| Own landscapes | Neutral at default KARST's level | Neutral | 324 | 0.0550 | 0.0702 | 0.78 | 5 |
| Own landscapes | Neutral at default KARST's level | True landscape | 324 | 0.0550 | 0.0190 | 2.90 | 5 |
| Own landscapes | Neutral at the model's level | Default KARST | 345 | 0.0684 | 0.0997 | 0.69 | 5 |
| Own landscapes | Neutral at the model's level | Neutral | 345 | 0.0684 | 0.0737 | 0.93 | 5 |
| Own landscapes | Neutral at the model's level | True landscape | 345 | 0.0684 | 0.0180 | 3.79 | 5 |
| Own landscapes | True landscape | Default KARST | 345 | 0.0180 | 0.0997 | 0.18 | 5 |
| Own landscapes | True landscape | Neutral | 345 | 0.0180 | 0.0737 | 0.24 | 5 |
| Coupled landscapes | Default KARST | Neutral | 502 | 0.0532 | 0.0122 | 4.36 | 0 |
| Coupled landscapes | Default KARST | True landscape | 502 | 0.0532 | 0.0071 | 7.50 | 0 |
| Coupled landscapes | KARST at the model's level | Default KARST | 502 | 0.0389 | 0.0532 | 0.73 | 0 |
| Coupled landscapes | KARST at the model's level | Neutral | 502 | 0.0389 | 0.0122 | 3.19 | 0 |
| Coupled landscapes | KARST at the model's level | True landscape | 502 | 0.0389 | 0.0071 | 5.49 | 0 |
| Coupled landscapes | First form | Default KARST | 502 | 0.0266 | 0.0532 | 0.50 | 0 |
| Coupled landscapes | First form | Neutral | 502 | 0.0266 | 0.0122 | 2.19 | 0 |
| Coupled landscapes | First form | True landscape | 502 | 0.0266 | 0.0071 | 3.76 | 0 |
| Coupled landscapes | First form | KARST at the model's level | 502 | 0.0266 | 0.0389 | 0.68 | 0 |
| Coupled landscapes | Second form | Default KARST | 502 | 0.0333 | 0.0532 | 0.63 | 0 |
| Coupled landscapes | Second form | Neutral | 502 | 0.0333 | 0.0122 | 2.74 | 0 |
| Coupled landscapes | Second form | True landscape | 502 | 0.0333 | 0.0071 | 4.70 | 0 |
| Coupled landscapes | Second form | KARST at the model's level | 502 | 0.0333 | 0.0389 | 0.86 | 0 |
| Coupled landscapes | Third form | Default KARST | 502 | 0.0318 | 0.0532 | 0.60 | 0 |
| Coupled landscapes | Third form | Neutral | 502 | 0.0318 | 0.0122 | 2.61 | 0 |
| Coupled landscapes | Third form | True landscape | 502 | 0.0318 | 0.0071 | 4.49 | 0 |
| Coupled landscapes | Third form | KARST at the model's level | 502 | 0.0318 | 0.0389 | 0.82 | 0 |
| Coupled landscapes | First form at default KARST's level | Default KARST | 502 | 0.0373 | 0.0532 | 0.70 | 0 |
| Coupled landscapes | First form at default KARST's level | Neutral | 502 | 0.0373 | 0.0122 | 3.06 | 0 |
| Coupled landscapes | First form at default KARST's level | True landscape | 502 | 0.0373 | 0.0071 | 5.26 | 0 |
| Coupled landscapes | First form at default KARST's level | KARST at the model's level | 502 | 0.0373 | 0.0389 | 0.96 | 0 |
| Coupled landscapes | Second form at default KARST's level | Default KARST | 502 | 0.0445 | 0.0532 | 0.84 | 0 |
| Coupled landscapes | Second form at default KARST's level | Neutral | 502 | 0.0445 | 0.0122 | 3.66 | 0 |
| Coupled landscapes | Second form at default KARST's level | True landscape | 502 | 0.0445 | 0.0071 | 6.28 | 0 |
| Coupled landscapes | Second form at default KARST's level | KARST at the model's level | 502 | 0.0445 | 0.0389 | 1.14 | 0 |
| Coupled landscapes | Third form at default KARST's level | Default KARST | 502 | 0.0435 | 0.0532 | 0.82 | 0 |
| Coupled landscapes | Third form at default KARST's level | Neutral | 502 | 0.0435 | 0.0122 | 3.57 | 0 |
| Coupled landscapes | Third form at default KARST's level | True landscape | 502 | 0.0435 | 0.0071 | 6.13 | 0 |
| Coupled landscapes | Third form at default KARST's level | KARST at the model's level | 502 | 0.0435 | 0.0389 | 1.12 | 0 |
| Coupled landscapes | Neutral | Default KARST | 502 | 0.0122 | 0.0532 | 0.23 | 0 |
| Coupled landscapes | Neutral | True landscape | 502 | 0.0122 | 0.0071 | 1.72 | 0 |
| Coupled landscapes | Neutral at default KARST's level | Default KARST | 502 | 0.0186 | 0.0532 | 0.35 | 0 |
| Coupled landscapes | Neutral at default KARST's level | Neutral | 502 | 0.0186 | 0.0122 | 1.53 | 0 |
| Coupled landscapes | Neutral at default KARST's level | True landscape | 502 | 0.0186 | 0.0071 | 2.62 | 0 |
| Coupled landscapes | Neutral at the model's level | Default KARST | 502 | 0.0142 | 0.0532 | 0.27 | 0 |
| Coupled landscapes | Neutral at the model's level | Neutral | 502 | 0.0142 | 0.0122 | 1.16 | 0 |
| Coupled landscapes | Neutral at the model's level | True landscape | 502 | 0.0142 | 0.0071 | 2.00 | 0 |
| Coupled landscapes | True landscape | Default KARST | 502 | 0.0071 | 0.0532 | 0.13 | 0 |
| Coupled landscapes | True landscape | Neutral | 502 | 0.0071 | 0.0122 | 0.58 | 0 |
| Controls A | Default KARST | Neutral | 69 | 0.0484 | 0.0102 | 4.76 | 1 |
| Controls A | Default KARST | True landscape | 69 | 0.0484 | 0.0081 | 5.97 | 1 |
| Controls A | KARST at the model's level | Default KARST | 69 | 0.0355 | 0.0484 | 0.73 | 1 |
| Controls A | KARST at the model's level | Neutral | 69 | 0.0355 | 0.0102 | 3.49 | 1 |
| Controls A | KARST at the model's level | True landscape | 69 | 0.0355 | 0.0081 | 4.38 | 1 |
| Controls A | First form | Default KARST | 69 | 0.0181 | 0.0484 | 0.37 | 1 |
| Controls A | First form | Neutral | 69 | 0.0181 | 0.0102 | 1.78 | 1 |
| Controls A | First form | True landscape | 69 | 0.0181 | 0.0081 | 2.24 | 1 |
| Controls A | First form | KARST at the model's level | 69 | 0.0181 | 0.0355 | 0.51 | 1 |
| Controls A | Second form | Default KARST | 69 | 0.0210 | 0.0484 | 0.43 | 1 |
| Controls A | Second form | Neutral | 69 | 0.0210 | 0.0102 | 2.06 | 1 |
| Controls A | Second form | True landscape | 69 | 0.0210 | 0.0081 | 2.59 | 1 |
| Controls A | Second form | KARST at the model's level | 69 | 0.0210 | 0.0355 | 0.59 | 1 |
| Controls A | Third form | Default KARST | 69 | 0.0188 | 0.0484 | 0.39 | 1 |
| Controls A | Third form | Neutral | 69 | 0.0188 | 0.0102 | 1.85 | 1 |
| Controls A | Third form | True landscape | 69 | 0.0188 | 0.0081 | 2.32 | 1 |
| Controls A | Third form | KARST at the model's level | 69 | 0.0188 | 0.0355 | 0.53 | 1 |
| Controls A | First form at default KARST's level | Default KARST | 69 | 0.0235 | 0.0484 | 0.49 | 1 |
| Controls A | First form at default KARST's level | Neutral | 69 | 0.0235 | 0.0102 | 2.31 | 1 |
| Controls A | First form at default KARST's level | True landscape | 69 | 0.0235 | 0.0081 | 2.90 | 1 |
| Controls A | First form at default KARST's level | KARST at the model's level | 69 | 0.0235 | 0.0355 | 0.66 | 1 |
| Controls A | Second form at default KARST's level | Default KARST | 69 | 0.0279 | 0.0484 | 0.58 | 1 |
| Controls A | Second form at default KARST's level | Neutral | 69 | 0.0279 | 0.0102 | 2.74 | 1 |
| Controls A | Second form at default KARST's level | True landscape | 69 | 0.0279 | 0.0081 | 3.44 | 1 |
| Controls A | Second form at default KARST's level | KARST at the model's level | 69 | 0.0279 | 0.0355 | 0.79 | 1 |
| Controls A | Third form at default KARST's level | Default KARST | 69 | 0.0242 | 0.0484 | 0.50 | 1 |
| Controls A | Third form at default KARST's level | Neutral | 69 | 0.0242 | 0.0102 | 2.38 | 1 |
| Controls A | Third form at default KARST's level | True landscape | 69 | 0.0242 | 0.0081 | 2.99 | 1 |
| Controls A | Third form at default KARST's level | KARST at the model's level | 69 | 0.0242 | 0.0355 | 0.68 | 1 |
| Controls A | Neutral | Default KARST | 69 | 0.0102 | 0.0484 | 0.21 | 1 |
| Controls A | Neutral | True landscape | 69 | 0.0102 | 0.0081 | 1.25 | 1 |
| Controls A | Neutral at default KARST's level | Default KARST | 69 | 0.0132 | 0.0484 | 0.27 | 1 |
| Controls A | Neutral at default KARST's level | Neutral | 69 | 0.0132 | 0.0102 | 1.30 | 1 |
| Controls A | Neutral at default KARST's level | True landscape | 69 | 0.0132 | 0.0081 | 1.63 | 1 |
| Controls A | Neutral at the model's level | Default KARST | 69 | 0.0088 | 0.0484 | 0.18 | 1 |
| Controls A | Neutral at the model's level | Neutral | 69 | 0.0088 | 0.0102 | 0.87 | 1 |
| Controls A | Neutral at the model's level | True landscape | 69 | 0.0088 | 0.0081 | 1.09 | 1 |
| Controls A | True landscape | Default KARST | 69 | 0.0081 | 0.0484 | 0.17 | 1 |
| Controls A | True landscape | Neutral | 69 | 0.0081 | 0.0102 | 0.80 | 1 |
| Controls B | Default KARST | Neutral | 75 | 0.0668 | 0.0473 | 1.41 | 1 |
| Controls B | Default KARST | True landscape | 75 | 0.0668 | 0.0139 | 4.82 | 1 |
| Controls B | KARST at the model's level | Default KARST | 75 | 0.0556 | 0.0668 | 0.83 | 1 |
| Controls B | KARST at the model's level | Neutral | 75 | 0.0556 | 0.0473 | 1.17 | 1 |
| Controls B | KARST at the model's level | True landscape | 75 | 0.0556 | 0.0139 | 4.01 | 1 |
| Controls B | First form | Default KARST | 75 | 0.0527 | 0.0668 | 0.79 | 1 |
| Controls B | First form | Neutral | 75 | 0.0527 | 0.0473 | 1.11 | 1 |
| Controls B | First form | True landscape | 75 | 0.0527 | 0.0139 | 3.80 | 1 |
| Controls B | First form | KARST at the model's level | 75 | 0.0527 | 0.0556 | 0.95 | 1 |
| Controls B | Second form | Default KARST | 75 | 0.0784 | 0.0668 | 1.17 | 1 |
| Controls B | Second form | Neutral | 75 | 0.0784 | 0.0473 | 1.66 | 1 |
| Controls B | Second form | True landscape | 75 | 0.0784 | 0.0139 | 5.65 | 1 |
| Controls B | Second form | KARST at the model's level | 75 | 0.0784 | 0.0556 | 1.41 | 1 |
| Controls B | Third form | Default KARST | 75 | 0.0784 | 0.0668 | 1.17 | 1 |
| Controls B | Third form | Neutral | 75 | 0.0784 | 0.0473 | 1.66 | 1 |
| Controls B | Third form | True landscape | 75 | 0.0784 | 0.0139 | 5.65 | 1 |
| Controls B | Third form | KARST at the model's level | 75 | 0.0784 | 0.0556 | 1.41 | 1 |
| Controls B | First form at default KARST's level | Default KARST | 72 | 0.0615 | 0.0668 | 0.92 | 0 |
| Controls B | First form at default KARST's level | Neutral | 72 | 0.0615 | 0.0473 | 1.30 | 0 |
| Controls B | First form at default KARST's level | True landscape | 72 | 0.0615 | 0.0139 | 4.44 | 0 |
| Controls B | First form at default KARST's level | KARST at the model's level | 72 | 0.0615 | 0.0556 | 1.11 | 0 |
| Controls B | Second form at default KARST's level | Default KARST | 75 | 0.0872 | 0.0668 | 1.31 | 1 |
| Controls B | Second form at default KARST's level | Neutral | 75 | 0.0872 | 0.0473 | 1.84 | 1 |
| Controls B | Second form at default KARST's level | True landscape | 75 | 0.0872 | 0.0139 | 6.29 | 1 |
| Controls B | Second form at default KARST's level | KARST at the model's level | 75 | 0.0872 | 0.0556 | 1.57 | 1 |
| Controls B | Third form at default KARST's level | Default KARST | 75 | 0.0872 | 0.0668 | 1.31 | 1 |
| Controls B | Third form at default KARST's level | Neutral | 75 | 0.0872 | 0.0473 | 1.84 | 1 |
| Controls B | Third form at default KARST's level | True landscape | 75 | 0.0872 | 0.0139 | 6.29 | 1 |
| Controls B | Third form at default KARST's level | KARST at the model's level | 75 | 0.0872 | 0.0556 | 1.57 | 1 |
| Controls B | Neutral | Default KARST | 75 | 0.0473 | 0.0668 | 0.71 | 1 |
| Controls B | Neutral | True landscape | 75 | 0.0473 | 0.0139 | 3.41 | 1 |
| Controls B | Neutral at default KARST's level | Default KARST | 72 | 0.0569 | 0.0668 | 0.85 | 0 |
| Controls B | Neutral at default KARST's level | Neutral | 72 | 0.0569 | 0.0473 | 1.20 | 0 |
| Controls B | Neutral at default KARST's level | True landscape | 72 | 0.0569 | 0.0139 | 4.10 | 0 |
| Controls B | Neutral at the model's level | Default KARST | 75 | 0.0415 | 0.0668 | 0.62 | 1 |
| Controls B | Neutral at the model's level | Neutral | 75 | 0.0415 | 0.0473 | 0.88 | 1 |
| Controls B | Neutral at the model's level | True landscape | 75 | 0.0415 | 0.0139 | 2.99 | 1 |
| Controls B | True landscape | Default KARST | 75 | 0.0139 | 0.0668 | 0.21 | 1 |
| Controls B | True landscape | Neutral | 75 | 0.0139 | 0.0473 | 0.29 | 1 |

### B6. Log score differences by design

**Simulation**

| Set | Forecast | Against | 11 d, depth 1 | 11 d, depth 2 | 11 d, depth 3 | 26 d, depth 1 | 26 d, depth 2 | 26 d, depth 3 | 70 d, depth 1 | 70 d, depth 2 | 70 d, depth 3 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | KARST at the model's level | Default KARST | +0.18 [+0.01, +0.22] | +0.04 [0.00, +0.12] | +0.07 [0.00, +0.16] | +0.04 [−0.01, +0.15] | +0.13 [+0.04, +0.21] | +0.12 [0.00, +0.25] | +0.05 [0.00, +0.18] | +0.15 [+0.02, +0.39] | +0.10 [+0.02, +0.30] |
| Own landscapes | First form | Default KARST | +0.21 [+0.11, +0.29] | +0.16 [+0.04, +0.22] | +0.23 [+0.11, +0.26] | +0.09 [−0.01, +0.31] | +0.36 [+0.14, +0.60] | +0.25 [+0.10, +0.32] | +0.18 [+0.03, +0.85] | +0.55 [+0.06, +0.82] | +0.29 [+0.04, +0.53] |
| Own landscapes | Second form | Default KARST | +0.21 [+0.11, +0.29] | +0.17 [+0.04, +0.21] | +0.24 [+0.11, +0.25] | +0.09 [−0.01, +0.23] | +0.41 [+0.12, +0.58] | +0.23 [+0.10, +0.34] | +0.23 [+0.03, +0.79] | +0.37 [+0.06, +0.84] | +0.37 [+0.04, +0.48] |
| Own landscapes | Third form | Default KARST | +0.21 [+0.11, +0.29] | +0.10 [+0.04, +0.19] | +0.21 [+0.06, +0.29] | +0.09 [−0.01, +0.23] | +0.40 [+0.13, +0.62] | +0.18 [+0.07, +0.28] | +0.22 [+0.03, +0.80] | +0.44 [+0.06, +0.85] | +0.36 [+0.04, +0.52] |
| Own landscapes | First form at default KARST's level | Default KARST | 0.00 [−0.02, +0.12] | 0.00 [0.00, +0.17] | +0.11 [0.00, +0.23] | 0.00 [0.00, +0.07] | +0.11 [0.00, +0.56] | +0.03 [0.00, +0.15] | +0.11 [0.00, +1.42] | +0.06 [0.00, +0.65] | +0.01 [0.00, +0.28] |
| Own landscapes | Second form at default KARST's level | Default KARST | 0.00 [−0.02, +0.11] | +0.01 [0.00, +0.17] | +0.11 [0.00, +0.22] | 0.00 [0.00, +0.08] | +0.06 [0.00, +0.47] | +0.03 [0.00, +0.14] | +0.03 [0.00, +0.66] | +0.08 [0.00, +0.45] | +0.02 [0.00, +0.33] |
| Own landscapes | Third form at default KARST's level | Default KARST | 0.00 [−0.03, +0.12] | 0.00 [−0.02, +0.17] | +0.05 [0.00, +0.27] | 0.00 [0.00, +0.08] | +0.04 [0.00, +0.50] | +0.01 [0.00, +0.11] | +0.03 [0.00, +0.82] | +0.08 [0.00, +0.46] | +0.01 [0.00, +0.31] |
| Own landscapes | Neutral | Default KARST | +0.47 [−0.08, +0.74] | +0.04 [−0.59, +0.45] | +0.15 [+0.04, +0.29] | +0.15 [−0.76, +0.88] | +0.63 [+0.02, +1.43] | +0.15 [−0.30, +0.48] | −0.05 [−0.42, +1.61] | +0.25 [−0.26, +0.96] | −0.09 [−0.82, +0.18] |
| Own landscapes | Neutral at default KARST's level | Default KARST | +0.26 [−0.23, +0.57] | +0.02 [−0.82, +0.43] | +0.16 [−0.02, +0.28] | +0.02 [−0.38, +0.59] | +0.52 [−0.03, +1.30] | +0.14 [−0.13, +0.35] | +0.39 [−0.01, +2.25] | +0.41 [−0.05, +0.97] | +0.01 [−0.29, +0.24] |
| Own landscapes | Neutral at default KARST's level | Neutral | −0.13 [−0.24, +0.04] | −0.02 [−0.16, +0.04] | −0.01 [−0.08, +0.04] | +0.11 [−0.15, +0.61] | −0.17 [−0.22, −0.02] | −0.01 [−0.11, +0.15] | +0.12 [−0.45, +0.28] | +0.05 [−0.46, +0.75] | +0.23 [−0.17, +0.65] |
| Own landscapes | True landscape | Default KARST | +0.85 [+0.67, +1.61] | +0.52 [+0.32, +1.06] | +0.55 [+0.28, +1.63] | +0.51 [+0.18, +1.09] | +1.03 [+0.39, +2.81] | +0.74 [+0.35, +1.47] | +1.64 [+0.26, +3.31] | +1.26 [+0.85, +2.40] | +0.71 [+0.22, +1.29] |
| Coupled landscapes | KARST at the model's level | Default KARST | +0.04 [no interval] | +0.04 [+0.02, +0.06] | +0.07 [+0.06, +0.07] | +0.03 [+0.01, +0.20] | +0.11 [+0.03, +0.15] | +0.10 [+0.04, +0.14] | +0.64 [no interval] | +0.17 [+0.08, +0.28] | +0.15 [+0.07, +0.19] |
| Coupled landscapes | First form | Default KARST | +0.62 [no interval] | +0.33 [+0.22, +0.64] | +0.20 [+0.12, +0.35] | +0.78 [+0.27, +0.95] | +0.48 [+0.27, +0.74] | +0.33 [+0.24, +0.46] | +0.91 [no interval] | +0.87 [+0.75, +1.09] | +0.38 [+0.22, +0.46] |
| Coupled landscapes | Second form | Default KARST | +0.53 [no interval] | +0.35 [+0.22, +0.68] | +0.20 [+0.12, +0.34] | +0.78 [+0.29, +0.96] | +0.44 [+0.28, +0.75] | +0.32 [+0.23, +0.40] | +0.95 [no interval] | +0.90 [+0.77, +1.15] | +0.39 [+0.23, +0.49] |
| Coupled landscapes | Third form | Default KARST | +0.65 [no interval] | +0.33 [+0.13, +0.70] | +0.20 [+0.13, +0.30] | +0.79 [+0.29, +0.96] | +0.47 [+0.28, +0.76] | +0.36 [+0.24, +0.46] | +0.94 [no interval] | +0.92 [+0.78, +1.15] | +0.39 [+0.23, +0.49] |
| Coupled landscapes | First form at default KARST's level | Default KARST | +0.55 [no interval] | +0.30 [+0.17, +0.60] | +0.14 [+0.06, +0.29] | +0.75 [+0.07, +0.94] | +0.33 [+0.15, +0.72] | +0.24 [+0.12, +0.39] | +0.08 [no interval] | +0.75 [+0.52, +0.88] | +0.18 [+0.10, +0.34] |
| Coupled landscapes | Second form at default KARST's level | Default KARST | +0.46 [no interval] | +0.30 [+0.18, +0.63] | +0.14 [+0.05, +0.28] | +0.75 [+0.09, +0.96] | +0.29 [+0.16, +0.72] | +0.22 [+0.11, +0.32] | +0.12 [no interval] | +0.79 [+0.55, +0.94] | +0.20 [+0.11, +0.38] |
| Coupled landscapes | Third form at default KARST's level | Default KARST | +0.58 [no interval] | +0.29 [+0.05, +0.65] | +0.13 [+0.06, +0.22] | +0.76 [+0.09, +0.95] | +0.31 [+0.16, +0.73] | +0.27 [+0.12, +0.38] | +0.11 [no interval] | +0.79 [+0.57, +0.94] | +0.20 [+0.12, +0.38] |
| Coupled landscapes | Neutral | Default KARST | +1.12 [no interval] | +0.46 [+0.26, +0.81] | +0.02 [−0.17, +0.35] | +1.37 [+0.50, +1.94] | +0.58 [+0.31, +0.98] | +0.31 [+0.15, +0.47] | +1.05 [no interval] | +1.13 [+0.90, +1.36] | +0.45 [+0.16, +0.52] |
| Coupled landscapes | Neutral at default KARST's level | Default KARST | +0.99 [no interval] | +0.40 [+0.19, +0.75] | −0.07 [−0.28, +0.28] | +1.19 [+0.27, +1.74] | +0.42 [+0.18, +0.90] | +0.18 [+0.04, +0.44] | +0.30 [no interval] | +0.95 [+0.71, +1.10] | +0.30 [+0.15, +0.39] |
| Coupled landscapes | Neutral at default KARST's level | Neutral | −0.12 [no interval] | −0.06 [−0.08, −0.04] | −0.08 [−0.12, −0.06] | −0.18 [−0.27, −0.16] | −0.14 [−0.19, −0.05] | −0.09 [−0.15, −0.03] | −0.73 [no interval] | −0.20 [−0.33, −0.11] | −0.11 [−0.19, 0.00] |
| Coupled landscapes | True landscape | Default KARST | +1.72 [no interval] | +0.79 [+0.54, +1.13] | +0.50 [+0.48, +0.76] | +1.62 [+0.68, +2.14] | +1.13 [+0.84, +1.30] | +0.74 [+0.56, +1.02] | +1.55 [no interval] | +1.48 [+1.41, +1.86] | +0.82 [+0.56, +1.06] |
| Controls A | KARST at the model's level | Default KARST | +0.11 [no interval] | +0.18 [no interval] | +0.07 [no interval] | +0.16 [no interval] | +0.33 [no interval] | +0.23 [no interval] | +0.33 [no interval] | +0.31 [no interval] | +0.18 [no interval] |
| Controls A | First form | Default KARST | +0.53 [no interval] | +0.19 [no interval] | +0.19 [no interval] | +0.68 [no interval] | +0.36 [no interval] | +0.30 [no interval] | +1.64 [no interval] | +0.64 [no interval] | +0.88 [no interval] |
| Controls A | Second form | Default KARST | +0.54 [no interval] | +0.19 [no interval] | +0.18 [no interval] | +0.70 [no interval] | +0.36 [no interval] | +0.31 [no interval] | +1.59 [no interval] | +0.68 [no interval] | +0.77 [no interval] |
| Controls A | Third form | Default KARST | +0.51 [no interval] | +0.18 [no interval] | +0.19 [no interval] | +0.69 [no interval] | +0.36 [no interval] | +0.25 [no interval] | +1.63 [no interval] | +0.69 [no interval] | +0.86 [no interval] |
| Controls A | Second form at default KARST's level | Default KARST | +0.42 [no interval] | 0.00 [no interval] | +0.11 [no interval] | +0.54 [no interval] | +0.03 [no interval] | +0.04 [no interval] | +1.26 [no interval] | +0.38 [no interval] | +0.63 [no interval] |
| Controls A | Third form at default KARST's level | Default KARST | +0.39 [no interval] | −0.02 [no interval] | +0.11 [no interval] | +0.54 [no interval] | +0.03 [no interval] | 0.00 [no interval] | +1.32 [no interval] | +0.38 [no interval] | +0.69 [no interval] |
| Controls A | Neutral | Default KARST | +1.29 [no interval] | +0.03 [no interval] | −0.04 [no interval] | +1.44 [no interval] | +0.16 [no interval] | +0.11 [no interval] | +2.25 [no interval] | +0.83 [no interval] | +0.95 [no interval] |
| Controls A | Neutral at default KARST's level | Default KARST | +1.24 [no interval] | −0.02 [no interval] | −0.09 [no interval] | +1.19 [no interval] | −0.09 [no interval] | +0.05 [no interval] | +1.79 [no interval] | +0.53 [no interval] | +0.75 [no interval] |
| Controls A | Neutral at default KARST's level | Neutral | −0.05 [no interval] | −0.07 [no interval] | −0.06 [no interval] | −0.24 [no interval] | −0.24 [no interval] | −0.17 [no interval] | −0.46 [no interval] | −0.30 [no interval] | −0.20 [no interval] |
| Controls A | True landscape | Default KARST | +1.63 [no interval] | +0.93 [no interval] | +0.31 [no interval] | +1.70 [no interval] | +0.93 [no interval] | +0.48 [no interval] | +2.61 [no interval] | +1.23 [no interval] | +1.18 [no interval] |
| Controls B | KARST at the model's level | Default KARST | +0.08 [no interval] | +0.05 [no interval] | +0.06 [no interval] | +0.18 [no interval] | +0.36 [no interval] | +0.06 [no interval] | +0.66 [no interval] | +0.26 [no interval] | +0.13 [no interval] |
| Controls B | First form | Default KARST | +1.10 [no interval] | +0.24 [no interval] | +0.16 [no interval] | +0.24 [no interval] | +0.39 [no interval] | +0.46 [no interval] | +0.66 [no interval] | +0.35 [no interval] | +0.13 [no interval] |
| Controls B | Second form | Default KARST | +1.10 [no interval] | +0.25 [no interval] | +0.17 [no interval] | +0.25 [no interval] | +0.37 [no interval] | +0.46 [no interval] | +0.68 [no interval] | +0.37 [no interval] | +0.13 [no interval] |
| Controls B | Third form | Default KARST | +1.10 [no interval] | +0.25 [no interval] | +0.16 [no interval] | +0.25 [no interval] | +0.38 [no interval] | +0.46 [no interval] | +0.66 [no interval] | +0.38 [no interval] | +0.13 [no interval] |
| Controls B | Second form at default KARST's level | Default KARST | +1.03 [no interval] | +0.22 [no interval] | +0.10 [no interval] | +0.06 [no interval] | 0.00 [no interval] | +0.17 [no interval] | +0.01 [no interval] | +0.09 [no interval] | 0.00 [no interval] |
| Controls B | Third form at default KARST's level | Default KARST | +1.03 [no interval] | +0.22 [no interval] | +0.08 [no interval] | +0.06 [no interval] | 0.00 [no interval] | +0.18 [no interval] | +0.01 [no interval] | +0.10 [no interval] | 0.00 [no interval] |
| Controls B | Neutral | Default KARST | +1.58 [no interval] | +0.36 [no interval] | −0.02 [no interval] | +0.27 [no interval] | +0.28 [no interval] | +0.40 [no interval] | +0.66 [no interval] | +0.43 [no interval] | −0.03 [no interval] |
| Controls B | Neutral at default KARST's level | Default KARST | +1.54 [no interval] | +0.35 [no interval] | −0.04 [no interval] | +0.13 [no interval] | +0.86 [no interval] | +0.75 [no interval] | +0.09 [no interval] | +0.25 [no interval] | +0.20 [no interval] |
| Controls B | Neutral at default KARST's level | Neutral | −0.03 [no interval] | −0.01 [no interval] | −0.02 [no interval] | −0.15 [no interval] | +0.01 [no interval] | −0.04 [no interval] | −0.57 [no interval] | −0.18 [no interval] | +0.09 [no interval] |
| Controls B | True landscape | Default KARST | +2.64 [no interval] | +0.69 [no interval] | +0.23 [no interval] | +0.46 [no interval] | +1.91 [no interval] | +2.11 [no interval] | +1.51 [no interval] | +1.22 [no interval] | +1.01 [no interval] |

**Propagator**

| Set | Forecast | Against | 11 d, depth 1 | 11 d, depth 2 | 11 d, depth 3 | 26 d, depth 1 | 26 d, depth 2 | 26 d, depth 3 | 70 d, depth 1 | 70 d, depth 2 | 70 d, depth 3 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | KARST at the model's level | Default KARST | +0.18 [+0.01, +0.23] | +0.04 [0.00, +0.12] | +0.07 [+0.01, +0.16] | +0.04 [−0.01, +0.15] | +0.13 [+0.04, +0.26] | +0.12 [0.00, +0.24] | +0.05 [0.00, +0.20] | +0.15 [+0.02, +0.46] | +0.10 [+0.02, +0.31] |
| Own landscapes | First form | Default KARST | +0.21 [+0.11, +0.29] | +0.17 [+0.04, +0.20] | +0.23 [+0.11, +0.27] | +0.10 [−0.01, +0.31] | +0.36 [+0.14, +0.56] | +0.24 [+0.10, +0.32] | +0.18 [+0.03, +0.85] | +0.54 [+0.06, +0.83] | +0.30 [+0.04, +0.51] |
| Own landscapes | Second form | Default KARST | +0.21 [+0.11, +0.28] | +0.17 [+0.04, +0.20] | +0.24 [+0.11, +0.26] | +0.10 [−0.01, +0.23] | +0.41 [+0.14, +0.55] | +0.23 [+0.10, +0.32] | +0.22 [+0.03, +0.79] | +0.46 [+0.06, +0.84] | +0.36 [+0.04, +0.52] |
| Own landscapes | Third form | Default KARST | +0.21 [+0.10, +0.28] | +0.12 [+0.04, +0.20] | +0.23 [+0.06, +0.29] | +0.10 [−0.01, +0.23] | +0.40 [+0.14, +0.58] | +0.18 [+0.08, +0.27] | +0.23 [+0.03, +0.80] | +0.46 [+0.06, +0.84] | +0.36 [+0.04, +0.52] |
| Own landscapes | First form at default KARST's level | Default KARST | 0.00 [−0.02, +0.13] | 0.00 [0.00, +0.17] | +0.11 [0.00, +0.24] | 0.00 [−0.01, +0.07] | +0.11 [0.00, +0.56] | +0.03 [0.00, +0.14] | +0.11 [0.00, +1.42] | +0.06 [0.00, +0.65] | 0.00 [0.00, +0.28] |
| Own landscapes | Second form at default KARST's level | Default KARST | 0.00 [−0.02, +0.12] | 0.00 [0.00, +0.17] | +0.12 [0.00, +0.22] | 0.00 [0.00, +0.08] | +0.07 [0.00, +0.47] | +0.03 [0.00, +0.13] | +0.03 [0.00, +0.81] | +0.08 [0.00, +0.46] | 0.00 [0.00, +0.33] |
| Own landscapes | Third form at default KARST's level | Default KARST | 0.00 [−0.03, +0.12] | 0.00 [0.00, +0.17] | +0.06 [0.00, +0.27] | 0.00 [0.00, +0.08] | +0.04 [0.00, +0.50] | +0.01 [0.00, +0.11] | +0.03 [0.00, +0.82] | +0.08 [0.00, +0.47] | 0.00 [0.00, +0.31] |
| Own landscapes | Neutral | Default KARST | +0.45 [−0.08, +0.75] | +0.04 [−0.57, +0.46] | +0.21 [+0.04, +0.31] | +0.15 [−0.76, +0.88] | +0.63 [+0.05, +1.32] | +0.15 [−0.30, +0.50] | −0.05 [−0.42, +1.75] | +0.25 [−0.27, +1.00] | −0.09 [−0.82, +0.22] |
| Own landscapes | Neutral at default KARST's level | Default KARST | +0.27 [−0.20, +0.58] | +0.03 [−0.76, +0.43] | +0.16 [−0.03, +0.28] | +0.02 [−0.37, +0.58] | +0.52 [−0.03, +1.30] | +0.14 [−0.13, +0.35] | +0.39 [−0.01, +2.25] | +0.44 [−0.05, +0.98] | +0.01 [−0.29, +0.24] |
| Own landscapes | Neutral at default KARST's level | Neutral | −0.12 [−0.22, +0.03] | −0.01 [−0.16, +0.03] | −0.03 [−0.11, +0.02] | +0.11 [−0.16, +0.61] | −0.17 [−0.27, −0.01] | −0.01 [−0.15, +0.14] | +0.12 [−0.54, +0.29] | +0.05 [−0.45, +0.75] | +0.24 [−0.19, +0.64] |
| Own landscapes | Neutral at the model's level | Default KARST | +0.45 [+0.01, +0.78] | +0.04 [−0.56, +0.51] | +0.21 [+0.02, +0.40] | +0.17 [−0.79, +0.84] | +0.62 [+0.08, +1.30] | +0.15 [−0.32, +0.44] | −0.05 [−0.31, +1.84] | +0.31 [−0.24, +0.93] | −0.09 [−0.59, +0.19] |
| Own landscapes | Neutral at the model's level | Neutral | +0.06 [−0.06, +0.09] | 0.00 [−0.01, +0.01] | 0.00 [−0.04, 0.00] | +0.01 [−0.04, +0.13] | 0.00 [−0.01, +0.05] | 0.00 [−0.02, +0.02] | +0.09 [−0.06, +0.13] | −0.02 [−0.08, +0.05] | +0.02 [−0.04, +0.08] |
| Own landscapes | True landscape | Default KARST | +0.86 [+0.67, +1.75] | +0.53 [+0.32, +1.06] | +0.55 [+0.28, +1.64] | +0.51 [+0.12, +1.09] | +1.04 [+0.39, +2.88] | +0.74 [+0.35, +1.49] | +1.65 [+0.26, +3.31] | +1.26 [+0.84, +2.39] | +0.71 [+0.22, +1.29] |
| Coupled landscapes | KARST at the model's level | Default KARST | +0.04 [no interval] | +0.04 [+0.02, +0.06] | +0.07 [+0.06, +0.07] | +0.03 [+0.01, +0.20] | +0.12 [+0.03, +0.14] | +0.10 [+0.04, +0.13] | +0.64 [no interval] | +0.17 [+0.08, +0.28] | +0.15 [+0.07, +0.19] |
| Coupled landscapes | First form | Default KARST | +0.62 [no interval] | +0.33 [+0.22, +0.64] | +0.20 [+0.12, +0.36] | +0.78 [+0.27, +0.95] | +0.48 [+0.27, +0.74] | +0.33 [+0.24, +0.46] | +0.92 [no interval] | +0.87 [+0.75, +1.09] | +0.38 [+0.22, +0.46] |
| Coupled landscapes | Second form | Default KARST | +0.53 [no interval] | +0.35 [+0.22, +0.68] | +0.20 [+0.12, +0.34] | +0.78 [+0.29, +0.96] | +0.44 [+0.28, +0.75] | +0.32 [+0.23, +0.40] | +0.94 [no interval] | +0.90 [+0.77, +1.14] | +0.39 [+0.23, +0.49] |
| Coupled landscapes | Third form | Default KARST | +0.65 [no interval] | +0.33 [+0.13, +0.70] | +0.20 [+0.13, +0.31] | +0.79 [+0.29, +0.96] | +0.47 [+0.28, +0.76] | +0.36 [+0.25, +0.46] | +0.94 [no interval] | +0.92 [+0.78, +1.15] | +0.39 [+0.23, +0.49] |
| Coupled landscapes | First form at default KARST's level | Default KARST | +0.55 [no interval] | +0.30 [+0.17, +0.60] | +0.14 [+0.06, +0.29] | +0.74 [+0.07, +0.94] | +0.33 [+0.15, +0.72] | +0.24 [+0.12, +0.39] | +0.09 [no interval] | +0.75 [+0.52, +0.88] | +0.18 [+0.10, +0.35] |
| Coupled landscapes | Second form at default KARST's level | Default KARST | +0.46 [no interval] | +0.30 [+0.18, +0.63] | +0.14 [+0.05, +0.28] | +0.75 [+0.09, +0.96] | +0.29 [+0.16, +0.72] | +0.22 [+0.11, +0.32] | +0.12 [no interval] | +0.79 [+0.55, +0.94] | +0.20 [+0.11, +0.38] |
| Coupled landscapes | Third form at default KARST's level | Default KARST | +0.58 [no interval] | +0.29 [+0.05, +0.65] | +0.13 [+0.06, +0.23] | +0.76 [+0.09, +0.95] | +0.31 [+0.16, +0.73] | +0.27 [+0.12, +0.38] | +0.12 [no interval] | +0.79 [+0.57, +0.94] | +0.20 [+0.11, +0.38] |
| Coupled landscapes | Neutral | Default KARST | +1.12 [no interval] | +0.47 [+0.26, +0.80] | +0.02 [−0.17, +0.36] | +1.37 [+0.50, +1.94] | +0.58 [+0.31, +0.98] | +0.31 [+0.15, +0.48] | +1.05 [no interval] | +1.13 [+0.91, +1.36] | +0.46 [+0.16, +0.53] |
| Coupled landscapes | Neutral at default KARST's level | Default KARST | +0.98 [no interval] | +0.40 [+0.19, +0.75] | −0.07 [−0.27, +0.28] | +1.19 [+0.28, +1.74] | +0.42 [+0.18, +0.90] | +0.19 [+0.04, +0.44] | +0.31 [no interval] | +0.95 [+0.71, +1.10] | +0.30 [+0.15, +0.39] |
| Coupled landscapes | Neutral at default KARST's level | Neutral | −0.12 [no interval] | −0.06 [−0.09, −0.04] | −0.07 [−0.12, −0.06] | −0.18 [−0.26, −0.16] | −0.14 [−0.19, −0.05] | −0.09 [−0.15, −0.03] | −0.72 [no interval] | −0.19 [−0.33, −0.11] | −0.11 [−0.20, 0.00] |
| Coupled landscapes | Neutral at the model's level | Default KARST | +1.10 [no interval] | +0.46 [+0.25, +0.81] | +0.02 [−0.20, +0.36] | +1.36 [+0.50, +1.95] | +0.58 [+0.31, +0.97] | +0.30 [+0.15, +0.48] | +1.06 [no interval] | +1.11 [+0.96, +1.36] | +0.45 [+0.21, +0.51] |
| Coupled landscapes | Neutral at the model's level | Neutral | −0.01 [no interval] | −0.01 [−0.02, +0.01] | 0.00 [−0.03, 0.00] | 0.00 [−0.02, +0.02] | −0.01 [−0.03, +0.02] | 0.00 [−0.02, +0.01] | 0.00 [no interval] | 0.00 [−0.01, +0.06] | −0.01 [−0.04, +0.08] |
| Coupled landscapes | True landscape | Default KARST | +1.72 [no interval] | +0.79 [+0.54, +1.13] | +0.50 [+0.49, +0.77] | +1.63 [+0.68, +2.14] | +1.13 [+0.84, +1.30] | +0.74 [+0.55, +1.02] | +1.55 [no interval] | +1.48 [+1.41, +1.86] | +0.82 [+0.55, +1.06] |
| Controls A | KARST at the model's level | Default KARST | +0.11 [no interval] | +0.20 [no interval] | +0.08 [no interval] | +0.16 [no interval] | +0.34 [no interval] | +0.23 [no interval] | +0.33 [no interval] | +0.31 [no interval] | +0.18 [no interval] |
| Controls A | First form | Default KARST | +0.53 [no interval] | +0.21 [no interval] | +0.19 [no interval] | +0.68 [no interval] | +0.37 [no interval] | +0.31 [no interval] | +1.65 [no interval] | +0.64 [no interval] | +0.88 [no interval] |
| Controls A | Second form | Default KARST | +0.54 [no interval] | +0.21 [no interval] | +0.19 [no interval] | +0.70 [no interval] | +0.38 [no interval] | +0.32 [no interval] | +1.59 [no interval] | +0.68 [no interval] | +0.81 [no interval] |
| Controls A | Third form | Default KARST | +0.51 [no interval] | +0.20 [no interval] | +0.20 [no interval] | +0.70 [no interval] | +0.37 [no interval] | +0.26 [no interval] | +1.64 [no interval] | +0.69 [no interval] | +0.86 [no interval] |
| Controls A | First form at default KARST's level | Default KARST | +0.42 [no interval] | 0.00 [no interval] | +0.11 [no interval] | +0.53 [no interval] | +0.03 [no interval] | +0.04 [no interval] | +1.33 [no interval] | +0.31 [no interval] | +0.69 [no interval] |
| Controls A | Second form at default KARST's level | Default KARST | +0.42 [no interval] | 0.00 [no interval] | +0.11 [no interval] | +0.55 [no interval] | +0.03 [no interval] | +0.04 [no interval] | +1.26 [no interval] | +0.36 [no interval] | +0.63 [no interval] |
| Controls A | Third form at default KARST's level | Default KARST | +0.38 [no interval] | −0.02 [no interval] | +0.12 [no interval] | +0.54 [no interval] | +0.03 [no interval] | +0.01 [no interval] | +1.31 [no interval] | +0.37 [no interval] | +0.68 [no interval] |
| Controls A | Neutral | Default KARST | +1.30 [no interval] | +0.03 [no interval] | −0.03 [no interval] | +1.43 [no interval] | +0.17 [no interval] | +0.11 [no interval] | +2.26 [no interval] | +0.83 [no interval] | +0.96 [no interval] |
| Controls A | Neutral at default KARST's level | Default KARST | +1.24 [no interval] | −0.02 [no interval] | −0.08 [no interval] | +1.19 [no interval] | −0.08 [no interval] | +0.05 [no interval] | +1.80 [no interval] | +0.52 [no interval] | +0.76 [no interval] |
| Controls A | Neutral at default KARST's level | Neutral | −0.06 [no interval] | −0.07 [no interval] | −0.05 [no interval] | −0.24 [no interval] | −0.25 [no interval] | −0.16 [no interval] | −0.47 [no interval] | −0.31 [no interval] | −0.20 [no interval] |
| Controls A | Neutral at the model's level | Default KARST | +1.35 [no interval] | +0.18 [no interval] | 0.00 [no interval] | +1.49 [no interval] | +0.28 [no interval] | +0.12 [no interval] | +2.35 [no interval] | +0.88 [no interval] | +0.97 [no interval] |
| Controls A | Neutral at the model's level | Neutral | +0.06 [no interval] | +0.09 [no interval] | +0.03 [no interval] | +0.06 [no interval] | +0.11 [no interval] | +0.04 [no interval] | +0.09 [no interval] | +0.04 [no interval] | +0.02 [no interval] |
| Controls A | True landscape | Default KARST | +1.63 [no interval] | +0.94 [no interval] | +0.32 [no interval] | +1.70 [no interval] | +0.93 [no interval] | +0.48 [no interval] | +2.61 [no interval] | +1.23 [no interval] | +1.18 [no interval] |
| Controls B | KARST at the model's level | Default KARST | +0.08 [no interval] | +0.05 [no interval] | +0.06 [no interval] | +0.18 [no interval] | +0.38 [no interval] | +0.06 [no interval] | +0.65 [no interval] | +0.27 [no interval] | +0.13 [no interval] |
| Controls B | First form | Default KARST | +1.10 [no interval] | +0.24 [no interval] | +0.16 [no interval] | +0.24 [no interval] | +0.37 [no interval] | +0.43 [no interval] | +0.67 [no interval] | +0.36 [no interval] | +0.13 [no interval] |
| Controls B | Second form | Default KARST | +1.10 [no interval] | +0.25 [no interval] | +0.17 [no interval] | +0.25 [no interval] | +0.38 [no interval] | +0.43 [no interval] | +0.68 [no interval] | +0.37 [no interval] | +0.13 [no interval] |
| Controls B | Third form | Default KARST | +1.10 [no interval] | +0.25 [no interval] | +0.16 [no interval] | +0.25 [no interval] | +0.38 [no interval] | +0.43 [no interval] | +0.68 [no interval] | +0.38 [no interval] | +0.13 [no interval] |
| Controls B | First form at default KARST's level | Default KARST | +1.03 [no interval] | +0.21 [no interval] | +0.10 [no interval] | +0.06 [no interval] | 0.00 [no interval] | +0.09 [no interval] | +0.01 [no interval] | +0.08 [no interval] | 0.00 [no interval] |
| Controls B | Second form at default KARST's level | Default KARST | +1.03 [no interval] | +0.22 [no interval] | +0.10 [no interval] | +0.06 [no interval] | 0.00 [no interval] | +0.17 [no interval] | +0.02 [no interval] | +0.10 [no interval] | 0.00 [no interval] |
| Controls B | Third form at default KARST's level | Default KARST | +1.03 [no interval] | +0.22 [no interval] | +0.08 [no interval] | +0.06 [no interval] | 0.00 [no interval] | +0.18 [no interval] | +0.02 [no interval] | +0.10 [no interval] | 0.00 [no interval] |
| Controls B | Neutral | Default KARST | +1.58 [no interval] | +0.36 [no interval] | −0.01 [no interval] | +0.27 [no interval] | +0.28 [no interval] | +0.40 [no interval] | +0.69 [no interval] | +0.44 [no interval] | −0.01 [no interval] |
| Controls B | Neutral at default KARST's level | Default KARST | +1.54 [no interval] | +0.35 [no interval] | −0.04 [no interval] | +0.13 [no interval] | +0.87 [no interval] | +0.75 [no interval] | +0.10 [no interval] | +0.26 [no interval] | +0.19 [no interval] |
| Controls B | Neutral at default KARST's level | Neutral | −0.04 [no interval] | −0.01 [no interval] | −0.03 [no interval] | −0.15 [no interval] | −0.02 [no interval] | −0.04 [no interval] | −0.59 [no interval] | −0.18 [no interval] | +0.09 [no interval] |
| Controls B | Neutral at the model's level | Default KARST | +1.66 [no interval] | +0.36 [no interval] | +0.03 [no interval] | +0.32 [no interval] | +0.28 [no interval] | +0.40 [no interval] | +0.76 [no interval] | +0.44 [no interval] | −0.26 [no interval] |
| Controls B | Neutral at the model's level | Neutral | +0.06 [no interval] | 0.00 [no interval] | +0.04 [no interval] | +0.05 [no interval] | −0.04 [no interval] | 0.00 [no interval] | +0.07 [no interval] | 0.00 [no interval] | −0.08 [no interval] |
| Controls B | True landscape | Default KARST | +2.65 [no interval] | +0.70 [no interval] | +0.23 [no interval] | +0.46 [no interval] | +1.91 [no interval] | +2.01 [no interval] | +1.54 [no interval] | +1.23 [no interval] | +1.01 [no interval] |

### B7. Log score minus default KARST, by forecast day over training interval

**Simulation**

| Set | Forecast | Below 1 | 1 to 3 | Above 3 |
| --- | --- | --- | --- | --- |
| Own landscapes | KARST at the model's level | +0.120 [+0.099, +0.162] | +0.109 [+0.059, +0.147] | +0.024 [0.000, +0.074] |
| Own landscapes | First form | +0.387 [+0.266, +0.830] | +0.259 [+0.173, +0.325] | +0.092 [+0.008, +0.156] |
| Own landscapes | Second form | +0.346 [+0.270, +0.773] | +0.232 [+0.167, +0.262] | +0.088 [+0.001, +0.148] |
| Own landscapes | Third form | +0.351 [+0.270, +0.771] | +0.231 [+0.174, +0.271] | +0.073 [+0.001, +0.182] |
| Own landscapes | First form at default KARST's level | +0.243 [+0.083, +0.708] | +0.128 [+0.029, +0.241] | +0.002 [0.000, +0.050] |
| Own landscapes | Second form at default KARST's level | +0.251 [+0.102, +0.663] | +0.117 [+0.038, +0.186] | +0.007 [0.000, +0.036] |
| Own landscapes | Third form at default KARST's level | +0.250 [+0.101, +0.665] | +0.096 [+0.036, +0.190] | +0.001 [0.000, +0.063] |
| Own landscapes | Neutral | +0.342 [−0.123, +0.846] | +0.165 [−0.052, +0.198] | +0.198 [+0.002, +0.548] |
| Own landscapes | Neutral at default KARST's level | +0.282 [+0.072, +0.811] | +0.161 [+0.061, +0.438] | +0.185 [+0.002, +0.442] |
| Own landscapes | True landscape | +0.898 [+0.536, +1.421] | +1.075 [+0.811, +1.777] | +0.738 [+0.045, +2.261] |
| Coupled landscapes | KARST at the model's level | +0.213 [+0.141, +0.237] | +0.073 [+0.051, +0.109] | +0.003 [0.000, +0.018] |
| Coupled landscapes | First form | +0.857 [+0.747, +0.971] | +0.326 [+0.286, +0.492] | +0.005 [+0.001, +0.030] |
| Coupled landscapes | Second form | +0.876 [+0.784, +1.029] | +0.330 [+0.263, +0.483] | +0.005 [+0.002, +0.035] |
| Coupled landscapes | Third form | +0.884 [+0.793, +1.031] | +0.330 [+0.266, +0.470] | +0.005 [+0.002, +0.036] |
| Coupled landscapes | First form at default KARST's level | +0.642 [+0.523, +0.787] | +0.265 [+0.210, +0.401] | +0.001 [0.000, +0.023] |
| Coupled landscapes | Second form at default KARST's level | +0.678 [+0.572, +0.838] | +0.267 [+0.179, +0.385] | +0.002 [0.000, +0.025] |
| Coupled landscapes | Third form at default KARST's level | +0.689 [+0.577, +0.840] | +0.260 [+0.185, +0.363] | +0.001 [−0.001, +0.025] |
| Coupled landscapes | Neutral | +1.077 [+0.828, +1.247] | +0.411 [+0.359, +0.642] | +0.021 [−0.041, +0.174] |
| Coupled landscapes | Neutral at default KARST's level | +0.804 [+0.599, +0.940] | +0.344 [+0.280, +0.559] | +0.014 [−0.044, +0.163] |
| Coupled landscapes | True landscape | +1.413 [+1.353, +1.740] | +0.928 [+0.744, +1.196] | +0.071 [+0.027, +0.404] |
| Controls A | KARST at the model's level | +0.198 [+0.047, +0.287] | +0.138 [+0.024, +0.357] | +0.056 [0.000, +0.315] |
| Controls A | First form | +0.488 [+0.190, +0.937] | +0.391 [+0.053, +0.611] | +0.099 [+0.001, +0.315] |
| Controls A | Second form | +0.491 [+0.190, +0.941] | +0.357 [+0.053, +0.614] | +0.111 [+0.001, +0.315] |
| Controls A | Third form | +0.489 [+0.190, +0.961] | +0.388 [+0.053, +0.632] | +0.118 [+0.001, +0.315] |
| Controls A | Second form at default KARST's level | +0.324 [+0.047, +0.709] | +0.114 [−0.016, +0.402] | 0.000 [0.000, +0.054] |
| Controls A | Third form at default KARST's level | +0.324 [+0.045, +0.731] | +0.124 [−0.019, +0.424] | 0.000 [0.000, +0.050] |
| Controls A | Neutral | +0.474 [+0.154, +1.175] | +0.304 [+0.066, +1.039] | +0.133 [−0.024, +0.645] |
| Controls A | Neutral at default KARST's level | +0.328 [+0.038, +0.878] | +0.201 [−0.024, +0.849] | +0.094 [−0.049, +0.563] |
| Controls A | True landscape | +0.568 [+0.229, +1.318] | +1.127 [+0.080, +1.567] | +0.876 [+0.007, +2.836] |
| Controls B | KARST at the model's level | +0.017 [+0.006, +0.240] | +0.225 [+0.002, +0.362] | +0.003 [0.000, +0.574] |
| Controls B | First form | +0.357 [+0.014, +0.459] | +0.476 [+0.172, +1.413] | +0.132 [+0.001, +2.595] |
| Controls B | Second form | +0.368 [+0.018, +0.465] | +0.424 [+0.176, +1.369] | +0.132 [+0.001, +2.394] |
| Controls B | Third form | +0.370 [+0.018, +0.472] | +0.425 [+0.175, +1.369] | +0.132 [0.000, +2.476] |
| Controls B | Second form at default KARST's level | +0.128 [+0.001, +0.448] | +0.170 [+0.083, +1.142] | +0.001 [0.000, +1.955] |
| Controls B | Third form at default KARST's level | +0.136 [0.000, +0.451] | +0.187 [+0.078, +1.136] | 0.000 [−0.001, +1.982] |
| Controls B | Neutral | +0.319 [−0.235, +0.583] | +0.829 [+0.227, +1.616] | +0.260 [+0.003, +3.670] |
| Controls B | Neutral at default KARST's level | +0.070 [no interval] | +0.658 [+0.341, +1.667] | +0.218 [+0.003, +3.559] |
| Controls B | True landscape | +0.530 [+0.219, +0.867] | +1.658 [+0.319, +3.562] | +0.754 [+0.006, +8.039] |

**Propagator**

| Set | Forecast | Below 1 | 1 to 3 | Above 3 |
| --- | --- | --- | --- | --- |
| Own landscapes | KARST at the model's level | +0.123 [+0.098, +0.163] | +0.111 [+0.055, +0.151] | +0.031 [0.000, +0.081] |
| Own landscapes | First form | +0.389 [+0.266, +0.831] | +0.255 [+0.182, +0.309] | +0.093 [+0.009, +0.183] |
| Own landscapes | Second form | +0.347 [+0.269, +0.774] | +0.242 [+0.182, +0.261] | +0.090 [+0.003, +0.180] |
| Own landscapes | Third form | +0.348 [+0.269, +0.772] | +0.232 [+0.183, +0.271] | +0.075 [+0.001, +0.212] |
| Own landscapes | First form at default KARST's level | +0.243 [+0.084, +0.709] | +0.127 [+0.029, +0.240] | +0.002 [0.000, +0.057] |
| Own landscapes | Second form at default KARST's level | +0.250 [+0.103, +0.662] | +0.117 [+0.035, +0.185] | +0.001 [0.000, +0.043] |
| Own landscapes | Third form at default KARST's level | +0.250 [+0.101, +0.664] | +0.097 [+0.035, +0.188] | +0.001 [0.000, +0.063] |
| Own landscapes | Neutral | +0.348 [−0.122, +0.852] | +0.156 [−0.026, +0.205] | +0.260 [+0.002, +0.536] |
| Own landscapes | Neutral at default KARST's level | +0.288 [+0.074, +0.813] | +0.142 [+0.062, +0.440] | +0.192 [+0.002, +0.455] |
| Own landscapes | Neutral at the model's level | +0.349 [−0.063, +0.850] | +0.162 [−0.023, +0.216] | +0.266 [+0.002, +0.658] |
| Own landscapes | True landscape | +0.896 [+0.537, +1.424] | +1.075 [+0.741, +1.761] | +0.741 [+0.045, +2.323] |
| Coupled landscapes | KARST at the model's level | +0.212 [+0.141, +0.237] | +0.074 [+0.051, +0.107] | +0.003 [0.000, +0.016] |
| Coupled landscapes | First form | +0.857 [+0.747, +0.971] | +0.327 [+0.285, +0.491] | +0.005 [+0.001, +0.034] |
| Coupled landscapes | Second form | +0.876 [+0.785, +1.029] | +0.330 [+0.261, +0.483] | +0.005 [+0.002, +0.032] |
| Coupled landscapes | Third form | +0.884 [+0.793, +1.031] | +0.330 [+0.267, +0.471] | +0.005 [+0.002, +0.038] |
| Coupled landscapes | First form at default KARST's level | +0.642 [+0.523, +0.789] | +0.265 [+0.208, +0.400] | 0.000 [0.000, +0.022] |
| Coupled landscapes | Second form at default KARST's level | +0.679 [+0.572, +0.838] | +0.268 [+0.179, +0.386] | 0.000 [0.000, +0.018] |
| Coupled landscapes | Third form at default KARST's level | +0.689 [+0.577, +0.840] | +0.260 [+0.182, +0.365] | +0.001 [0.000, +0.024] |
| Coupled landscapes | Neutral | +1.079 [+0.831, +1.250] | +0.414 [+0.359, +0.644] | +0.023 [−0.042, +0.172] |
| Coupled landscapes | Neutral at default KARST's level | +0.807 [+0.602, +0.943] | +0.347 [+0.282, +0.561] | +0.014 [−0.042, +0.165] |
| Coupled landscapes | Neutral at the model's level | +1.053 [+0.846, +1.225] | +0.415 [+0.358, +0.656] | +0.024 [−0.040, +0.174] |
| Coupled landscapes | True landscape | +1.414 [+1.353, +1.742] | +0.930 [+0.747, +1.195] | +0.070 [+0.027, +0.404] |
| Controls A | KARST at the model's level | +0.205 [+0.046, +0.289] | +0.140 [+0.025, +0.366] | +0.062 [0.000, +0.337] |
| Controls A | First form | +0.495 [+0.189, +0.940] | +0.400 [+0.054, +0.622] | +0.106 [+0.001, +0.337] |
| Controls A | Second form | +0.497 [+0.190, +0.943] | +0.378 [+0.054, +0.614] | +0.120 [+0.001, +0.337] |
| Controls A | Third form | +0.496 [+0.190, +0.965] | +0.402 [+0.054, +0.631] | +0.125 [+0.001, +0.337] |
| Controls A | First form at default KARST's level | +0.322 [+0.049, +0.696] | +0.144 [−0.011, +0.410] | 0.000 [0.000, +0.044] |
| Controls A | Second form at default KARST's level | +0.324 [+0.049, +0.710] | +0.115 [−0.010, +0.403] | 0.000 [0.000, +0.055] |
| Controls A | Third form at default KARST's level | +0.323 [+0.049, +0.731] | +0.123 [−0.010, +0.420] | 0.000 [0.000, +0.057] |
| Controls A | Neutral | +0.477 [+0.157, +1.177] | +0.316 [+0.067, +1.046] | +0.130 [−0.021, +0.674] |
| Controls A | Neutral at default KARST's level | +0.328 [+0.043, +0.879] | +0.205 [−0.016, +0.856] | +0.075 [−0.040, +0.589] |
| Controls A | Neutral at the model's level | +0.510 [+0.190, +1.232] | +0.421 [+0.078, +1.101] | +0.253 [−0.015, +0.794] |
| Controls A | True landscape | +0.573 [+0.231, +1.318] | +1.136 [+0.081, +1.570] | +0.884 [+0.007, +2.837] |
| Controls B | KARST at the model's level | +0.017 [+0.006, +0.238] | +0.228 [+0.002, +0.351] | +0.003 [0.000, +0.508] |
| Controls B | First form | +0.357 [+0.014, +0.459] | +0.482 [+0.172, +1.400] | +0.120 [+0.001, +2.541] |
| Controls B | Second form | +0.367 [+0.018, +0.464] | +0.419 [+0.176, +1.356] | +0.120 [+0.001, +2.376] |
| Controls B | Third form | +0.372 [+0.017, +0.472] | +0.437 [+0.176, +1.355] | +0.120 [0.000, +2.376] |
| Controls B | First form at default KARST's level | +0.073 [no interval] | +0.308 [+0.081, +1.170] | +0.001 [0.000, +2.206] |
| Controls B | Second form at default KARST's level | +0.127 [+0.001, +0.448] | +0.170 [+0.082, +1.124] | +0.001 [0.000, +1.961] |
| Controls B | Third form at default KARST's level | +0.134 [0.000, +0.451] | +0.188 [+0.078, +1.123] | 0.000 [0.000, +1.962] |
| Controls B | Neutral | +0.319 [−0.232, +0.584] | +0.842 [+0.227, +1.621] | +0.267 [+0.003, +3.662] |
| Controls B | Neutral at default KARST's level | +0.074 [no interval] | +0.671 [+0.343, +1.663] | +0.214 [+0.003, +3.586] |
| Controls B | Neutral at the model's level | +0.324 [−0.314, +0.588] | +0.886 [+0.235, +1.521] | +0.296 [+0.003, +3.576] |
| Controls B | True landscape | +0.533 [+0.220, +0.866] | +1.671 [+0.320, +3.552] | +0.759 [+0.006, +8.046] |

### B8. The growth level by design; failures; daughter cells lost off the map

| Set | Design | Data sets | Bases | Default level over true | Model's level over true | Map values ≤ 0, default level, % | Starting cells ≤ 0, default level, % | Starting cells > 1 per day, default level, % | The same, model's level, % |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | 11 d, depth 1 | 10 | 8 | 0.52 | 1.47 | 0.0 | 0.0 | 0.0 | 84.0 |
| Own landscapes | 11 d, depth 2 | 14 | 11 | 0.43 | 1.26 | 0.0 | 0.0 | 0.0 | 74.9 |
| Own landscapes | 11 d, depth 3 | 16 | 12 | 0.45 | 1.29 | 0.0 | 0.0 | 0.0 | 84.8 |
| Own landscapes | 26 d, depth 1 | 12 | 11 | 0.15 | 0.90 | 97.8 | 1.5 | 0.0 | 84.2 |
| Own landscapes | 26 d, depth 2 | 10 | 10 | 0.19 | 0.90 | 19.8 | 0.0 | 0.0 | 75.8 |
| Own landscapes | 26 d, depth 3 | 18 | 12 | 0.26 | 1.24 | 52.1 | 0.1 | 0.0 | 91.2 |
| Own landscapes | 70 d, depth 1 | 11 | 10 | 0.08 | 0.77 | 99.7 | 4.0 | 0.0 | 72.3 |
| Own landscapes | 70 d, depth 2 | 15 | 11 | 0.08 | 1.00 | 90.0 | 2.1 | 0.0 | 77.8 |
| Own landscapes | 70 d, depth 3 | 14 | 12 | 0.15 | 0.97 | 80.1 | 2.1 | 0.0 | 93.7 |
| Coupled landscapes | 11 d, depth 1 | 11 | 5 | 0.34 | 0.83 | 0.0 | 0.0 | 0.0 | 85.9 |
| Coupled landscapes | 11 d, depth 2 | 26 | 6 | 0.26 | 0.67 | 0.0 | 0.0 | 0.0 | 88.3 |
| Coupled landscapes | 11 d, depth 3 | 21 | 6 | 0.30 | 0.73 | 0.0 | 0.0 | 0.0 | 91.7 |
| Coupled landscapes | 26 d, depth 1 | 8 | 6 | 0.12 | 0.76 | 0.6 | 0.0 | 0.0 | 61.2 |
| Coupled landscapes | 26 d, depth 2 | 26 | 6 | 0.15 | 0.57 | 9.7 | 0.0 | 0.0 | 77.4 |
| Coupled landscapes | 26 d, depth 3 | 22 | 6 | 0.19 | 0.64 | 7.4 | 0.0 | 0.0 | 85.2 |
| Coupled landscapes | 70 d, depth 1 | 4 | 4 | 0.02 | 0.60 | 89.1 | 12.7 | 0.0 | 74.4 |
| Coupled landscapes | 70 d, depth 2 | 22 | 6 | 0.08 | 0.58 | 56.1 | 1.5 | 0.0 | 79.9 |
| Coupled landscapes | 70 d, depth 3 | 28 | 6 | 0.07 | 0.38 | 35.9 | 0.0 | 0.0 | 68.8 |
| Controls A | 11 d, depth 1 | 3 | 3 | 0.67 | 1.71 | 0.0 | 0.0 | 0.0 | 80.6 |
| Controls A | 11 d, depth 2 | 4 | 4 | 0.62 | 1.77 | 0.0 | 0.0 | 0.0 | 43.6 |
| Controls A | 11 d, depth 3 | 2 | 2 | 0.61 | 1.63 | 0.0 | 0.0 | 0.0 | 71.7 |
| Controls A | 26 d, depth 1 | 2 | 2 | 0.29 | 1.57 | 0.1 | 0.0 | 0.0 | 77.5 |
| Controls A | 26 d, depth 2 | 2 | 2 | 0.33 | 1.86 | 5.0 | 0.0 | 0.0 | 48.9 |
| Controls A | 26 d, depth 3 | 5 | 5 | 0.28 | 1.50 | 2.7 | 0.0 | 0.0 | 40.2 |
| Controls A | 70 d, depth 1 | 1 | 1 | 0.17 | 1.57 | 29.2 | 0.0 | 0.0 | 100.0 |
| Controls A | 70 d, depth 2 | 2 | 2 | 0.18 | 1.44 | 37.4 | 0.0 | 0.0 | 93.5 |
| Controls A | 70 d, depth 3 | 3 | 3 | 0.19 | 1.36 | 28.6 | 0.0 | 0.0 | 69.5 |
| Controls B | 11 d, depth 1 | 3 | 3 | 0.64 | 2.08 | 0.0 | 0.0 | 0.0 | 63.9 |
| Controls B | 11 d, depth 2 | 5 | 5 | 0.57 | 1.58 | 0.0 | 0.0 | 0.0 | 73.9 |
| Controls B | 11 d, depth 3 | 2 | 2 | 0.73 | 1.94 | 0.0 | 0.0 | 0.0 | 59.7 |
| Controls B | 26 d, depth 1 | 2 | 2 | 0.27 | 1.76 | 0.0 | 0.0 | 0.0 | 37.3 |
| Controls B | 26 d, depth 2 | 3 | 3 | 0.27 | 1.75 | 92.5 | 3.2 | 0.0 | 46.1 |
| Controls B | 26 d, depth 3 | 5 | 5 | 0.25 | 1.51 | 76.9 | 0.2 | 0.0 | 35.3 |
| Controls B | 70 d, depth 1 | 1 | 1 | 0.15 | 1.33 | 52.9 | 0.0 | 0.0 | 91.9 |
| Controls B | 70 d, depth 2 | 2 | 2 | 0.16 | 1.34 | 57.4 | 0.8 | 0.0 | 88.4 |
| Controls B | 70 d, depth 3 | 3 | 3 | 0.20 | 1.52 | 99.7 | 3.4 | 0.0 | 95.5 |

Forecasts that could not be made:

| Forecast | Way | Planned | Failed (level not above 0) |
| --- | --- | --- | --- |
| First form at default KARST's level | simulation | 288 | 6 |
| Neutral at default KARST's level | simulation | 338 | 9 |
| First form at default KARST's level | propagator | 338 | 8 |
| Neutral at default KARST's level | propagator | 338 | 9 |

Daughter cells lost off the map, propagator:

| Set | Forecast | Day 11, % | Day 26, % | Day 70, % |
| --- | --- | --- | --- | --- |
| Own landscapes | Default KARST | 0.74 [0.04, 2.39] | 0.73 [0.05, 2.59] | 0.88 [0.11, 2.58] |
| Own landscapes | KARST at the model's level | 0.82 [0.04, 3.19] | 0.87 [0.06, 3.29] | 1.05 [0.13, 3.24] |
| Own landscapes | First form | 1.09 [0.06, 4.69] | 1.03 [0.08, 4.33] | 1.08 [0.13, 3.65] |
| Own landscapes | Second form | 1.05 [0.06, 4.33] | 1.00 [0.07, 4.14] | 1.11 [0.13, 3.77] |
| Own landscapes | Third form | 1.08 [0.06, 4.42] | 1.10 [0.07, 4.27] | 1.22 [0.13, 3.80] |
| Own landscapes | First form at default KARST's level | 1.06 [0.06, 5.03] | 0.97 [0.07, 4.28] | 0.91 [0.12, 3.41] |
| Own landscapes | Second form at default KARST's level | 1.00 [0.05, 3.73] | 0.92 [0.06, 3.53] | 0.98 [0.12, 3.31] |
| Own landscapes | Third form at default KARST's level | 1.05 [0.05, 3.76] | 1.06 [0.06, 3.57] | 1.16 [0.12, 3.35] |
| Own landscapes | Neutral | 0.79 [0.02, 5.70] | 0.98 [0.03, 6.49] | 1.26 [0.07, 6.86] |
| Own landscapes | Neutral at default KARST's level | 0.65 [0.01, 4.93] | 0.70 [0.02, 5.32] | 0.82 [0.03, 5.71] |
| Own landscapes | Neutral at the model's level | 0.78 [0.02, 5.58] | 0.96 [0.04, 6.35] | 1.27 [0.08, 6.78] |
| Own landscapes | True landscape | 0.73 [0.02, 4.02] | 0.88 [0.04, 3.98] | 1.24 [0.21, 4.58] |
| Coupled landscapes | Default KARST | 0.74 [0.59, 0.93] | 0.87 [0.70, 1.04] | 1.25 [1.12, 1.33] |
| Coupled landscapes | KARST at the model's level | 0.88 [0.71, 1.08] | 1.06 [0.88, 1.25] | 1.42 [1.30, 1.55] |
| Coupled landscapes | First form | 1.36 [1.06, 1.64] | 1.30 [1.07, 1.55] | 1.46 [1.36, 1.62] |
| Coupled landscapes | Second form | 1.24 [0.97, 1.50] | 1.23 [1.04, 1.46] | 1.50 [1.43, 1.68] |
| Coupled landscapes | Third form | 1.30 [1.02, 1.56] | 1.33 [1.09, 1.55] | 1.56 [1.44, 1.76] |
| Coupled landscapes | First form at default KARST's level | 1.31 [1.00, 1.60] | 1.20 [0.96, 1.46] | 1.32 [1.20, 1.43] |
| Coupled landscapes | Second form at default KARST's level | 1.11 [0.85, 1.34] | 1.09 [0.89, 1.29] | 1.36 [1.29, 1.49] |
| Coupled landscapes | Third form at default KARST's level | 1.20 [0.92, 1.44] | 1.22 [0.95, 1.42] | 1.44 [1.30, 1.61] |
| Coupled landscapes | Neutral | 1.19 [0.97, 1.49] | 1.33 [1.19, 1.62] | 1.49 [1.45, 1.74] |
| Coupled landscapes | Neutral at default KARST's level | 1.06 [0.74, 1.32] | 1.11 [0.83, 1.36] | 1.21 [1.02, 1.45] |
| Coupled landscapes | Neutral at the model's level | 1.15 [0.88, 1.41] | 1.28 [1.08, 1.52] | 1.47 [1.37, 1.68] |
| Coupled landscapes | True landscape | 1.15 [0.93, 1.45] | 1.39 [1.30, 1.75] | 1.87 [1.82, 2.18] |
| Controls A | Default KARST | 0.77 [0.04, 6.04] | 0.80 [0.05, 6.38] | 1.09 [0.11, 6.29] |
| Controls A | KARST at the model's level | 0.89 [0.04, 6.43] | 1.01 [0.06, 6.82] | 1.35 [0.14, 7.02] |
| Controls A | First form | 1.19 [0.05, 8.27] | 1.16 [0.07, 8.10] | 1.36 [0.14, 7.29] |
| Controls A | Second form | 1.13 [0.05, 8.23] | 1.10 [0.07, 8.06] | 1.35 [0.14, 7.26] |
| Controls A | Third form | 1.16 [0.05, 8.40] | 1.15 [0.07, 8.30] | 1.43 [0.14, 8.04] |
| Controls A | First form at default KARST's level | 1.14 [0.05, 8.39] | 1.03 [0.06, 8.46] | 1.13 [0.12, 7.68] |
| Controls A | Second form at default KARST's level | 1.03 [0.05, 8.29] | 0.92 [0.06, 8.37] | 1.09 [0.12, 7.48] |
| Controls A | Third form at default KARST's level | 1.07 [0.05, 8.55] | 1.01 [0.06, 8.59] | 1.25 [0.12, 8.44] |
| Controls A | Neutral | 0.79 [0.01, 7.76] | 0.94 [0.02, 7.77] | 1.18 [0.05, 7.53] |
| Controls A | Neutral at default KARST's level | 0.72 [0.01, 7.72] | 0.81 [0.01, 7.76] | 0.98 [0.02, 7.75] |
| Controls A | Neutral at the model's level | 0.85 [0.02, 7.76] | 1.03 [0.04, 7.72] | 1.28 [0.08, 7.33] |
| Controls A | True landscape | 0.78 [0.02, 7.83] | 0.93 [0.03, 8.02] | 1.37 [0.15, 8.52] |
| Controls B | Default KARST | 0.23 [0.01, 2.89] | 0.21 [0.01, 3.41] | 0.21 [0.01, 4.08] |
| Controls B | KARST at the model's level | 0.32 [0.02, 5.91] | 0.34 [0.02, 5.77] | 0.38 [0.02, 5.44] |
| Controls B | First form | 0.48 [0.02, 7.74] | 0.45 [0.02, 7.42] | 0.42 [0.02, 5.88] |
| Controls B | Second form | 0.43 [0.02, 7.52] | 0.41 [0.02, 7.49] | 0.45 [0.02, 6.93] |
| Controls B | Third form | 0.44 [0.02, 7.83] | 0.42 [0.02, 7.83] | 0.45 [0.02, 7.41] |
| Controls B | First form at default KARST's level | 0.43 [0.01, 7.37] | 0.36 [0.01, 6.59] | 0.26 [0.01, 6.00] |
| Controls B | Second form at default KARST's level | 0.36 [0.01, 5.82] | 0.32 [0.01, 5.64] | 0.33 [0.01, 6.09] |
| Controls B | Third form at default KARST's level | 0.36 [0.01, 6.31] | 0.32 [0.01, 6.23] | 0.34 [0.01, 6.64] |
| Controls B | Neutral | 0.30 [0.01, 7.25] | 0.48 [0.02, 7.39] | 0.85 [0.04, 7.46] |
| Controls B | Neutral at default KARST's level | 0.22 [0.00, 6.81] | 0.30 [0.01, 6.99] | 0.52 [0.01, 7.24] |
| Controls B | Neutral at the model's level | 0.40 [0.01, 7.29] | 0.66 [0.02, 7.43] | 1.10 [0.06, 7.43] |
| Controls B | True landscape | 0.22 [0.01, 7.32] | 0.32 [0.02, 7.71] | 0.76 [0.09, 8.44] |

### B9. The check sheet

Share with weight 0 / between / 0.9 or more, %. Bases: with starting cells; with a karyotype.

| Set | Standard deviation | Kind | Data sets: with starting cells; with a karyotype | Bases | By starting cells | By karyotype |
| --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | with the floor (primary) | Frequent karyotypes | 115; 120 | 12; 12 | 31 / 37 / 23 | 35 / 43 / 19 |
| Own landscapes | with the floor (primary) | Other karyotypes with cells, inside the fit | 118; 119 | 12; 12 | 49 / 40 / 8 | 44 / 45 / 12 |
| Own landscapes | with the floor (primary) | Karyotypes without cells, inside the fit | 0; 120 | 0; 12 | no cells | 37 / 51 / 13 |
| Own landscapes | with the floor (primary) | Karyotypes with cells that the fit left out | 102; 108 | 11; 12 | 80 / 14 / 0 | 75 / 22 / 0 |
| Own landscapes | with the floor (primary) | Karyotypes without cells, outside the fit | 0; 120 | 0; 12 | no cells | 35 / 43 / 22 |
| Own landscapes | with the floor (primary) | All | 120; 120 | 12; 12 | 60 / 25 / 9 | 38 / 42 / 19 |
| Own landscapes | the model's own | Frequent karyotypes | 115; 120 | 12; 12 | 20 / 29 / 52 | 30 / 31 / 36 |
| Own landscapes | the model's own | Other karyotypes with cells, inside the fit | 118; 119 | 12; 12 | 43 / 45 / 11 | 38 / 45 / 17 |
| Own landscapes | the model's own | Karyotypes without cells, inside the fit | 0; 120 | 0; 12 | no cells | 34 / 51 / 17 |
| Own landscapes | the model's own | Karyotypes with cells that the fit left out | 102; 108 | 11; 12 | 80 / 14 / 0 | 75 / 22 / 0 |
| Own landscapes | the model's own | Karyotypes without cells, outside the fit | 0; 120 | 0; 12 | no cells | 32 / 40 / 29 |
| Own landscapes | the model's own | All | 120; 120 | 12; 12 | 54 / 24 / 27 | 35 / 39 / 26 |
| Own landscapes | calibrated | Frequent karyotypes | 115; 120 | 12; 12 | 43 / 33 / 0 | 53 / 39 / 1 |
| Own landscapes | calibrated | Other karyotypes with cells, inside the fit | 118; 119 | 12; 12 | 79 / 21 / 0 | 75 / 25 / 0 |
| Own landscapes | calibrated | Karyotypes without cells, inside the fit | 0; 120 | 0; 12 | no cells | 99 / 1 / 0 |
| Own landscapes | calibrated | Karyotypes with cells that the fit left out | 102; 108 | 11; 12 | 100 / 0 / 0 | 90 / 10 / 0 |
| Own landscapes | calibrated | Karyotypes without cells, outside the fit | 0; 120 | 0; 12 | no cells | 100 / 0 / 0 |
| Own landscapes | calibrated | All | 120; 120 | 12; 12 | 76 / 17 / 0 | 99 / 1 / 0 |
| Coupled landscapes | with the floor (primary) | Frequent karyotypes | 168; 168 | 6; 6 | 16 / 57 / 27 | 20 / 50 / 31 |
| Coupled landscapes | with the floor (primary) | Other karyotypes with cells, inside the fit | 168; 168 | 6; 6 | 49 / 46 / 5 | 40 / 42 / 15 |
| Coupled landscapes | with the floor (primary) | Karyotypes without cells, inside the fit | 0; 168 | 0; 6 | no cells | 40 / 44 / 17 |
| Coupled landscapes | with the floor (primary) | Karyotypes with cells that the fit left out | 168; 168 | 6; 6 | 100 / 0 / 0 | 100 / 0 / 0 |
| Coupled landscapes | with the floor (primary) | Karyotypes without cells, outside the fit | 0; 168 | 0; 6 | no cells | 43 / 45 / 12 |
| Coupled landscapes | with the floor (primary) | All | 168; 168 | 6; 6 | 69 / 25 / 6 | 46 / 43 / 12 |
| Coupled landscapes | the model's own | Frequent karyotypes | 168; 168 | 6; 6 | 14 / 48 / 38 | 17 / 46 / 39 |
| Coupled landscapes | the model's own | Other karyotypes with cells, inside the fit | 168; 168 | 6; 6 | 42 / 48 / 12 | 36 / 39 / 22 |
| Coupled landscapes | the model's own | Karyotypes without cells, inside the fit | 0; 168 | 0; 6 | no cells | 35 / 39 / 23 |
| Coupled landscapes | the model's own | Karyotypes with cells that the fit left out | 168; 168 | 6; 6 | 100 / 0 / 0 | 100 / 0 / 0 |
| Coupled landscapes | the model's own | Karyotypes without cells, outside the fit | 0; 168 | 0; 6 | no cells | 37 / 40 / 24 |
| Coupled landscapes | the model's own | All | 168; 168 | 6; 6 | 67 / 23 / 11 | 40 / 38 / 22 |
| Coupled landscapes | calibrated | Frequent karyotypes | 168; 168 | 6; 6 | 70 / 29 / 1 | 51 / 49 / 1 |
| Coupled landscapes | calibrated | Other karyotypes with cells, inside the fit | 168; 168 | 6; 6 | 82 / 18 / 0 | 65 / 35 / 0 |
| Coupled landscapes | calibrated | Karyotypes without cells, inside the fit | 0; 168 | 0; 6 | no cells | 94 / 6 / 0 |
| Coupled landscapes | calibrated | Karyotypes with cells that the fit left out | 168; 168 | 6; 6 | 100 / 0 / 0 | 100 / 0 / 0 |
| Coupled landscapes | calibrated | Karyotypes without cells, outside the fit | 0; 168 | 0; 6 | no cells | 97 / 3 / 0 |
| Coupled landscapes | calibrated | All | 168; 168 | 6; 6 | 90 / 10 / 0 | 96 / 4 / 0 |
| Controls A | with the floor (primary) | Frequent karyotypes | 23; 24 | 6; 6 | 38 / 44 / 21 | 29 / 49 / 19 |
| Controls A | with the floor (primary) | Other karyotypes with cells, inside the fit | 24; 24 | 6; 6 | 69 / 31 / 0 | 59 / 35 / 5 |
| Controls A | with the floor (primary) | Karyotypes without cells, inside the fit | 0; 24 | 0; 6 | no cells | 61 / 35 / 4 |
| Controls A | with the floor (primary) | Karyotypes with cells that the fit left out | 23; 24 | 6; 6 | 100 / 0 / 0 | 100 / 0 / 0 |
| Controls A | with the floor (primary) | Karyotypes without cells, outside the fit | 0; 24 | 0; 6 | no cells | 54 / 41 / 2 |
| Controls A | with the floor (primary) | All | 24; 24 | 6; 6 | 71 / 22 / 5 | 55 / 40 / 3 |
| Controls A | the model's own | Frequent karyotypes | 23; 24 | 6; 6 | 15 / 38 / 43 | 24 / 40 / 34 |
| Controls A | the model's own | Other karyotypes with cells, inside the fit | 24; 24 | 6; 6 | 55 / 39 / 3 | 48 / 36 / 11 |
| Controls A | the model's own | Karyotypes without cells, inside the fit | 0; 24 | 0; 6 | no cells | 56 / 32 / 11 |
| Controls A | the model's own | Karyotypes with cells that the fit left out | 23; 24 | 6; 6 | 100 / 0 / 0 | 100 / 0 / 0 |
| Controls A | the model's own | Karyotypes without cells, outside the fit | 0; 24 | 0; 6 | no cells | 46 / 32 / 11 |
| Controls A | the model's own | All | 24; 24 | 6; 6 | 65 / 23 / 12 | 47 / 32 / 11 |
| Controls A | calibrated | Frequent karyotypes | 23; 24 | 6; 6 | 66 / 33 / 0 | 56 / 44 / 0 |
| Controls A | calibrated | Other karyotypes with cells, inside the fit | 24; 24 | 6; 6 | 92 / 8 / 0 | 76 / 24 / 0 |
| Controls A | calibrated | Karyotypes without cells, inside the fit | 0; 24 | 0; 6 | no cells | 97 / 3 / 0 |
| Controls A | calibrated | Karyotypes with cells that the fit left out | 23; 24 | 6; 6 | 100 / 0 / 0 | 100 / 0 / 0 |
| Controls A | calibrated | Karyotypes without cells, outside the fit | 0; 24 | 0; 6 | no cells | 100 / 0 / 0 |
| Controls A | calibrated | All | 24; 24 | 6; 6 | 90 / 10 / 0 | 99 / 1 / 0 |
| Controls B | with the floor (primary) | Frequent karyotypes | 25; 26 | 6; 6 | 26 / 32 / 30 | 30 / 49 / 15 |
| Controls B | with the floor (primary) | Other karyotypes with cells, inside the fit | 26; 26 | 6; 6 | 44 / 46 / 5 | 43 / 52 / 6 |
| Controls B | with the floor (primary) | Karyotypes without cells, inside the fit | 0; 26 | 0; 6 | no cells | 30 / 61 / 6 |
| Controls B | with the floor (primary) | Karyotypes with cells that the fit left out | 21; 21 | 6; 6 | 100 / 0 / 0 | 100 / 0 / 0 |
| Controls B | with the floor (primary) | Karyotypes without cells, outside the fit | 0; 26 | 0; 6 | no cells | 13 / 66 / 7 |
| Controls B | with the floor (primary) | All | 26; 26 | 6; 6 | 66 / 27 / 4 | 26 / 65 / 7 |
| Controls B | the model's own | Frequent karyotypes | 25; 26 | 6; 6 | 15 / 36 / 50 | 27 / 45 / 23 |
| Controls B | the model's own | Other karyotypes with cells, inside the fit | 26; 26 | 6; 6 | 36 / 50 / 10 | 30 / 60 / 14 |
| Controls B | the model's own | Karyotypes without cells, inside the fit | 0; 26 | 0; 6 | no cells | 23 / 65 / 10 |
| Controls B | the model's own | Karyotypes with cells that the fit left out | 21; 21 | 6; 6 | 100 / 0 / 0 | 100 / 0 / 0 |
| Controls B | the model's own | Karyotypes without cells, outside the fit | 0; 26 | 0; 6 | no cells | 11 / 61 / 15 |
| Controls B | the model's own | All | 26; 26 | 6; 6 | 45 / 32 / 17 | 23 / 62 / 15 |
| Controls B | calibrated | Frequent karyotypes | 25; 26 | 6; 6 | 45 / 55 / 0 | 46 / 38 / 0 |
| Controls B | calibrated | Other karyotypes with cells, inside the fit | 26; 26 | 6; 6 | 63 / 37 / 0 | 72 / 28 / 0 |
| Controls B | calibrated | Karyotypes without cells, inside the fit | 0; 26 | 0; 6 | no cells | 100 / 0 / 0 |
| Controls B | calibrated | Karyotypes with cells that the fit left out | 21; 21 | 6; 6 | 100 / 0 / 0 | 100 / 0 / 0 |
| Controls B | calibrated | Karyotypes without cells, outside the fit | 0; 26 | 0; 6 | no cells | 100 / 0 / 0 |
| Controls B | calibrated | All | 26; 26 | 6; 6 | 90 / 10 / 0 | 99 / 1 / 0 |

Spread of the distance to the mean of the starting cells over the 50 draws, beside the model's own standard deviation (per day). The primary setting uses the one with the floor, which is not in this table:

| Set | Kind | Bases | Spread of the distance over the draws | The model's own standard deviation |
| --- | --- | --- | --- | --- |
| Own landscapes | Frequent karyotypes | 12 | 0.0314 | 0.0213 |
| Own landscapes | Other karyotypes with cells, inside the fit | 12 | 0.0620 | 0.0629 |
| Own landscapes | Karyotypes without cells, inside the fit | 12 | 0.0636 | 0.0643 |
| Own landscapes | Karyotypes with cells that the fit left out | 12 | 0.1031 | 0.1058 |
| Own landscapes | Karyotypes without cells, outside the fit | 12 | 0.0783 | 0.0817 |
| Coupled landscapes | Frequent karyotypes | 6 | 0.0369 | 0.0244 |
| Coupled landscapes | Other karyotypes with cells, inside the fit | 6 | 0.0417 | 0.0333 |
| Coupled landscapes | Karyotypes without cells, inside the fit | 6 | 0.0452 | 0.0373 |
| Coupled landscapes | Karyotypes with cells that the fit left out | 6 | 0.1277 | 0.1356 |
| Coupled landscapes | Karyotypes without cells, outside the fit | 6 | 0.0514 | 0.0460 |
| Controls A | Frequent karyotypes | 6 | 0.0321 | 0.0174 |
| Controls A | Other karyotypes with cells, inside the fit | 6 | 0.0348 | 0.0290 |
| Controls A | Karyotypes without cells, inside the fit | 6 | 0.0377 | 0.0312 |
| Controls A | Karyotypes with cells that the fit left out | 6 | 0.0891 | 0.0951 |
| Controls A | Karyotypes without cells, outside the fit | 6 | 0.0476 | 0.0458 |
| Controls B | Frequent karyotypes | 6 | 0.0247 | 0.0212 |
| Controls B | Other karyotypes with cells, inside the fit | 6 | 0.0558 | 0.0510 |
| Controls B | Karyotypes without cells, inside the fit | 6 | 0.0585 | 0.0534 |
| Controls B | Karyotypes with cells that the fit left out | 6 | 0.0905 | 0.0916 |
| Controls B | Karyotypes without cells, outside the fit | 6 | 0.0669 | 0.0661 |

### B10. Error of the relative values

Each cell: error with interval, nat; error of equal values; ratio; units read / units with fewer than two shared karyotypes. Simulation where the forecast has it, else propagator.

**Map values**

| Set | Forecast | Karyotypes | Day 11 | Day 26 | Day 70 | Below 1 | 1 to 3 | Above 3 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | Default KARST | all | 1.6 [0.5, 2.2]; 2.5; 0.56; 118/2 | 6.8 [5.7, 11.1]; 8.6; 0.71; 114/6 | 32.5 [23.6, 38.9]; 38.3; 0.79; 94/26 | 4.1 [2.9, 6.0]; 5.2; 0.65; 119/1 | 15.0 [11.2, 19.6]; 17.3; 0.76; 177/23 | 25.0 [8.0, 42.8]; 28.7; 0.87; 30/10 |
| Own landscapes | KARST at the model's level | all | 1.5 [0.5, 2.2]; 2.5; 0.56; 118/2 | 6.8 [5.7, 11.1]; 8.6; 0.71; 114/6 | 32.5 [23.4, 38.8]; 38.3; 0.79; 94/26 | 4.1 [2.9, 5.9]; 5.2; 0.65; 119/1 | 15.0 [11.2, 19.5]; 17.3; 0.76; 177/23 | 25.0 [8.0, 42.7]; 28.7; 0.87; 30/10 |
| Own landscapes | First form | added | 0.3 [0.2, 1.4]; 0.3; 1.00; 72/48 | 3.0 [0.9, 6.3]; 3.0; 1.00; 68/52 | 8.3 [4.1, 15.8]; 8.3; 1.00; 36/84 | 1.2 [0.5, 5.3]; 1.2; 1.00; 76/44 | 3.9 [2.6, 6.0]; 3.9; 1.00; 89/111 | 6.5 [3.1, 24.9]; 6.5; 1.00; 11/29 |
| Own landscapes | First form | all | 1.7 [0.5, 2.4]; 2.5; 0.57; 118/2 | 7.6 [5.6, 12.8]; 9.1; 0.74; 114/6 | 33.8 [26.5, 46.3]; 40.5; 0.79; 94/26 | 4.1 [2.9, 6.0]; 5.3; 0.66; 119/1 | 15.8 [12.4, 22.9]; 20.0; 0.77; 177/23 | 27.2 [8.0, 42.9]; 29.7; 0.90; 30/10 |
| Own landscapes | First form | common | 1.5 [0.5, 2.2]; 2.5; 0.56; 118/2 | 6.8 [5.7, 11.1]; 8.6; 0.71; 114/6 | 32.5 [23.4, 38.8]; 38.3; 0.79; 94/26 | 4.1 [2.9, 5.9]; 5.2; 0.65; 119/1 | 15.0 [11.2, 19.5]; 17.3; 0.76; 177/23 | 25.0 [8.0, 42.7]; 28.7; 0.87; 30/10 |
| Own landscapes | Second form | added | 0.4 [0.3, 1.5]; 0.3; 1.05; 72/48 | 2.9 [0.9, 6.4]; 3.0; 0.97; 68/52 | 10.9 [2.6, 16.3]; 8.3; 1.00; 36/84 | 1.7 [0.6, 5.0]; 1.2; 1.09; 76/44 | 3.7 [2.4, 6.9]; 3.9; 0.97; 89/111 | 10.3 [3.5, 24.7]; 6.5; 1.00; 11/29 |
| Own landscapes | Second form | all | 1.8 [0.5, 2.5]; 2.5; 0.57; 118/2 | 7.6 [5.5, 13.0]; 9.1; 0.71; 114/6 | 34.9 [27.4, 45.9]; 40.5; 0.80; 94/26 | 4.2 [2.9, 6.2]; 5.3; 0.65; 119/1 | 17.0 [12.4, 22.9]; 20.0; 0.79; 177/23 | 27.3 [8.0, 43.0]; 29.7; 0.90; 30/10 |
| Own landscapes | Second form | common | 1.5 [0.5, 2.2]; 2.5; 0.56; 118/2 | 6.8 [5.7, 11.1]; 8.6; 0.71; 114/6 | 32.5 [23.4, 38.8]; 38.3; 0.79; 94/26 | 4.1 [2.9, 5.9]; 5.2; 0.65; 119/1 | 15.0 [11.2, 19.5]; 17.3; 0.76; 177/23 | 25.0 [8.0, 42.7]; 28.7; 0.87; 30/10 |
| Own landscapes | Third form | added | 0.4 [0.2, 1.4]; 0.3; 1.05; 72/48 | 3.1 [0.7, 6.5]; 3.0; 0.96; 68/52 | 9.3 [3.3, 16.2]; 8.3; 0.97; 36/84 | 1.7 [0.5, 5.2]; 1.2; 1.08; 76/44 | 3.8 [2.4, 5.8]; 3.9; 0.99; 89/111 | 7.9 [3.8, 23.3]; 6.5; 0.95; 11/29 |
| Own landscapes | Third form | all | 1.8 [0.5, 2.4]; 2.5; 0.57; 118/2 | 7.6 [5.5, 12.6]; 9.1; 0.71; 114/6 | 34.6 [27.3, 46.0]; 40.5; 0.80; 94/26 | 4.2 [2.9, 6.1]; 5.3; 0.65; 119/1 | 16.8 [12.4, 22.7]; 20.0; 0.79; 177/23 | 26.5 [8.0, 42.7]; 29.7; 0.89; 30/10 |
| Own landscapes | Third form | common | 1.5 [0.5, 2.2]; 2.5; 0.56; 118/2 | 6.8 [5.7, 11.1]; 8.6; 0.71; 114/6 | 32.5 [23.4, 38.8]; 38.3; 0.79; 94/26 | 4.1 [2.9, 5.9]; 5.2; 0.65; 119/1 | 15.0 [11.2, 19.5]; 17.3; 0.76; 177/23 | 25.0 [8.0, 42.7]; 28.7; 0.87; 30/10 |
| Own landscapes | First form at default KARST's level | added | 0.3 [0.2, 1.2]; 0.3; 1.00; 68/46 | 2.4 [0.9, 5.3]; 2.4; 1.00; 64/50 | 8.3 [4.1, 15.9]; 8.3; 1.00; 31/83 | 1.2 [0.5, 3.0]; 1.2; 1.00; 68/41 | 3.7 [1.7, 5.2]; 3.7; 1.00; 84/109 | 6.5 [3.1, 24.9]; 6.5; 1.00; 11/29 |
| Own landscapes | First form at default KARST's level | all | 1.6 [0.5, 2.4]; 2.5; 0.57; 112/2 | 7.4 [5.6, 12.8]; 9.1; 0.74; 108/6 | 33.8 [26.3, 46.3]; 39.8; 0.79; 88/26 | 4.1 [2.3, 5.8]; 5.3; 0.66; 108/1 | 15.1 [11.1, 22.5]; 17.5; 0.77; 170/23 | 27.3 [8.0, 42.9]; 29.7; 0.90; 30/10 |
| Own landscapes | First form at default KARST's level | common | 1.4 [0.5, 2.2]; 2.5; 0.56; 112/2 | 6.2 [5.7, 11.1]; 8.6; 0.71; 108/6 | 31.1 [25.5, 38.6]; 39.5; 0.79; 88/26 | 4.2 [2.3, 5.7]; 5.3; 0.65; 108/1 | 13.7 [10.6, 18.1]; 17.2; 0.77; 170/23 | 25.0 [8.0, 42.8]; 28.7; 0.87; 30/10 |
| Own landscapes | Second form at default KARST's level | added | 0.4 [0.3, 1.5]; 0.3; 1.05; 72/48 | 3.0 [0.9, 6.5]; 3.0; 0.97; 68/52 | 10.9 [2.6, 16.0]; 8.3; 0.99; 36/84 | 1.7 [0.6, 5.0]; 1.2; 1.10; 76/44 | 3.8 [2.4, 6.8]; 3.9; 0.96; 89/111 | 10.2 [3.5, 25.1]; 6.5; 1.01; 11/29 |
| Own landscapes | Second form at default KARST's level | all | 1.8 [0.5, 2.5]; 2.5; 0.57; 118/2 | 7.7 [5.5, 13.0]; 9.1; 0.71; 114/6 | 35.1 [27.5, 46.0]; 40.5; 0.81; 94/26 | 4.2 [3.0, 6.2]; 5.3; 0.65; 119/1 | 17.0 [12.4, 23.0]; 20.0; 0.79; 177/23 | 27.4 [8.0, 43.0]; 29.7; 0.90; 30/10 |
| Own landscapes | Second form at default KARST's level | common | 1.6 [0.5, 2.2]; 2.5; 0.56; 118/2 | 6.8 [5.7, 11.1]; 8.6; 0.71; 114/6 | 32.5 [23.6, 38.9]; 38.3; 0.79; 94/26 | 4.1 [2.9, 6.0]; 5.2; 0.65; 119/1 | 15.0 [11.2, 19.6]; 17.3; 0.76; 177/23 | 25.0 [8.0, 42.8]; 28.7; 0.87; 30/10 |
| Own landscapes | Third form at default KARST's level | added | 0.4 [0.2, 1.4]; 0.3; 1.06; 72/48 | 3.2 [0.7, 6.5]; 3.0; 0.96; 68/52 | 9.3 [3.3, 15.9]; 8.3; 0.98; 36/84 | 1.7 [0.5, 5.3]; 1.2; 1.08; 76/44 | 3.8 [2.4, 5.7]; 3.9; 0.98; 89/111 | 8.0 [3.8, 23.7]; 6.5; 0.97; 11/29 |
| Own landscapes | Third form at default KARST's level | all | 1.8 [0.5, 2.4]; 2.5; 0.57; 118/2 | 7.7 [5.5, 12.6]; 9.1; 0.71; 114/6 | 34.8 [27.5, 46.1]; 40.5; 0.81; 94/26 | 4.2 [3.0, 6.2]; 5.3; 0.65; 119/1 | 16.8 [12.4, 22.7]; 20.0; 0.79; 177/23 | 26.6 [8.0, 42.7]; 29.7; 0.90; 30/10 |
| Own landscapes | Third form at default KARST's level | common | 1.6 [0.5, 2.2]; 2.5; 0.56; 118/2 | 6.8 [5.7, 11.1]; 8.6; 0.71; 114/6 | 32.5 [23.6, 38.9]; 38.3; 0.79; 94/26 | 4.1 [2.9, 6.0]; 5.2; 0.65; 119/1 | 15.0 [11.2, 19.6]; 17.3; 0.76; 177/23 | 25.0 [8.0, 42.8]; 28.7; 0.87; 30/10 |
| Own landscapes | Neutral | all | 2.7 [1.3, 4.0]; 2.7; 1.00; 118/2 | 10.5 [7.8, 18.5]; 10.5; 1.00; 114/6 | 41.5 [36.6, 65.4]; 41.5; 1.00; 94/26 | 6.1 [4.9, 10.5]; 6.1; 1.00; 119/1 | 21.0 [17.7, 30.8]; 21.0; 1.00; 177/23 | 31.5 [17.3, 49.6]; 31.5; 1.00; 30/10 |
| Own landscapes | Neutral at default KARST's level | all | 2.6 [1.3, 3.9]; 2.6; 1.00; 111/2 | 10.5 [7.3, 18.0]; 10.5; 1.00; 107/6 | 41.5 [34.7, 69.8]; 41.5; 1.00; 87/26 | 6.1 [3.9, 10.0]; 6.1; 1.00; 106/1 | 19.4 [14.9, 31.3]; 19.4; 1.00; 169/23 | 31.5 [17.3, 49.6]; 31.5; 1.00; 30/10 |
| Own landscapes | Neutral at the model's level | all | 2.7 [1.3, 4.0]; 2.7; 1.00; 118/2 | 10.5 [7.8, 18.5]; 10.5; 1.00; 114/6 | 41.5 [36.6, 65.4]; 41.5; 1.00; 94/26 | 6.1 [4.9, 10.5]; 6.1; 1.00; 119/1 | 21.0 [17.7, 30.8]; 21.0; 1.00; 177/23 | 31.5 [17.3, 49.6]; 31.5; 1.00; 30/10 |
| Own landscapes | True landscape | all | 0.0 [0.0, 0.0]; 2.7; 0.00; 118/2 | 0.0 [0.0, 0.0]; 10.5; 0.00; 114/6 | 0.0 [0.0, 0.0]; 41.5; 0.00; 94/26 | 0.0 [0.0, 0.0]; 6.1; 0.00; 119/1 | 0.0 [0.0, 0.0]; 21.0; 0.00; 177/23 | 0.0 [0.0, 0.0]; 31.5; 0.00; 30/10 |
| Coupled landscapes | Default KARST | all | 6.3 [3.8, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.8]; 19.4; 0.91; 153/15 | 37.9 [18.6, 48.4]; 40.8; 0.93; 74/92 | 13.7 [8.4, 16.1]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.90; 213/68 | 11.5 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | KARST at the model's level | all | 6.3 [3.7, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.8]; 19.4; 0.91; 153/15 | 37.9 [18.6, 48.4]; 40.8; 0.93; 74/92 | 13.6 [8.4, 16.1]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.90; 213/68 | 11.4 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | First form | added | 1.9 [1.0, 2.7]; 1.9; 1.00; 166/2 | 4.3 [3.2, 6.8]; 4.3; 1.00; 149/19 | 7.8 [5.4, 16.2]; 7.8; 1.00; 46/120 | 3.2 [2.0, 4.4]; 3.2; 1.00; 160/4 | 4.3 [3.1, 6.3]; 4.3; 1.00; 191/90 | 3.9 [no interval]; 3.9; 1.00; 10/47 |
| Coupled landscapes | First form | all | 6.7 [3.9, 9.8]; 7.3; 0.95; 167/1 | 18.3 [11.7, 24.6]; 20.2; 0.95; 153/15 | 39.6 [20.5, 48.5]; 42.6; 0.93; 74/92 | 14.3 [8.8, 16.6]; 15.2; 0.96; 163/1 | 21.1 [11.3, 23.5]; 22.8; 0.93; 213/68 | 13.5 [9.0, 41.4]; 14.4; 0.99; 18/39 |
| Coupled landscapes | First form | common | 6.3 [3.7, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.8]; 19.4; 0.91; 153/15 | 37.9 [18.6, 48.4]; 40.8; 0.93; 74/92 | 13.6 [8.4, 16.1]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.90; 213/68 | 11.4 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | Second form | added | 2.0 [1.0, 2.7]; 1.9; 1.03; 166/2 | 4.7 [3.8, 7.4]; 4.3; 1.15; 149/19 | 7.8 [5.8, 16.8]; 7.8; 1.03; 46/120 | 3.3 [2.0, 4.4]; 3.2; 1.04; 160/4 | 4.7 [3.5, 6.9]; 4.3; 1.09; 191/90 | 3.9 [no interval]; 3.9; 1.02; 10/47 |
| Coupled landscapes | Second form | all | 6.7 [4.0, 9.8]; 7.3; 0.96; 167/1 | 18.4 [11.9, 25.0]; 20.2; 0.96; 153/15 | 39.9 [20.8, 49.6]; 42.6; 0.95; 74/92 | 14.3 [8.9, 16.9]; 15.2; 0.97; 163/1 | 21.2 [11.5, 24.1]; 22.8; 0.94; 213/68 | 13.6 [8.2, 41.4]; 14.4; 1.00; 18/39 |
| Coupled landscapes | Second form | common | 6.3 [3.7, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.8]; 19.4; 0.91; 153/15 | 37.9 [18.6, 48.4]; 40.8; 0.93; 74/92 | 13.6 [8.4, 16.1]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.90; 213/68 | 11.4 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | Third form | added | 1.7 [0.8, 2.4]; 1.9; 0.88; 166/2 | 3.9 [3.1, 6.8]; 4.3; 0.99; 149/19 | 7.1 [5.0, 16.8]; 7.8; 0.97; 46/120 | 3.1 [1.8, 4.3]; 3.2; 0.98; 160/4 | 4.0 [2.4, 6.2]; 4.3; 0.90; 191/90 | 5.4 [no interval]; 3.9; 0.92; 10/47 |
| Coupled landscapes | Third form | all | 6.6 [3.9, 9.7]; 7.3; 0.95; 167/1 | 18.1 [11.6, 24.6]; 20.2; 0.94; 153/15 | 39.7 [19.5, 48.9]; 42.6; 0.93; 74/92 | 14.3 [8.9, 16.7]; 15.2; 0.96; 163/1 | 20.9 [10.9, 23.6]; 22.8; 0.91; 213/68 | 12.3 [7.9, 40.9]; 14.4; 0.94; 18/39 |
| Coupled landscapes | Third form | common | 6.3 [3.7, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.8]; 19.4; 0.91; 153/15 | 37.9 [18.6, 48.4]; 40.8; 0.93; 74/92 | 13.6 [8.4, 16.1]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.90; 213/68 | 11.4 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | First form at default KARST's level | added | 1.9 [1.0, 2.7]; 1.9; 1.00; 166/2 | 4.3 [3.2, 6.8]; 4.3; 1.00; 149/19 | 7.8 [5.4, 16.2]; 7.8; 1.00; 46/120 | 3.2 [2.0, 4.4]; 3.2; 1.00; 160/4 | 4.3 [3.1, 6.3]; 4.3; 1.00; 191/90 | 3.9 [no interval]; 3.9; 1.00; 10/47 |
| Coupled landscapes | First form at default KARST's level | all | 6.7 [3.9, 9.8]; 7.3; 0.95; 167/1 | 18.3 [11.7, 24.6]; 20.2; 0.95; 153/15 | 39.7 [20.5, 48.5]; 42.6; 0.93; 74/92 | 14.3 [8.8, 16.6]; 15.2; 0.96; 163/1 | 21.1 [11.3, 23.5]; 22.8; 0.93; 213/68 | 13.5 [8.9, 41.4]; 14.4; 1.00; 18/39 |
| Coupled landscapes | First form at default KARST's level | common | 6.3 [3.8, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.8]; 19.4; 0.91; 153/15 | 37.9 [18.6, 48.4]; 40.8; 0.93; 74/92 | 13.7 [8.4, 16.1]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.90; 213/68 | 11.5 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | Second form at default KARST's level | added | 2.0 [1.0, 2.7]; 1.9; 1.03; 166/2 | 4.7 [3.8, 7.4]; 4.3; 1.15; 149/19 | 7.8 [5.8, 16.9]; 7.8; 1.03; 46/120 | 3.3 [2.0, 4.5]; 3.2; 1.04; 160/4 | 4.7 [3.6, 6.9]; 4.3; 1.10; 191/90 | 4.0 [no interval]; 3.9; 1.03; 10/47 |
| Coupled landscapes | Second form at default KARST's level | all | 6.7 [4.0, 9.8]; 7.3; 0.96; 167/1 | 18.4 [11.9, 25.0]; 20.2; 0.96; 153/15 | 40.0 [20.8, 49.6]; 42.6; 0.95; 74/92 | 14.4 [8.9, 16.9]; 15.2; 0.97; 163/1 | 21.2 [11.5, 24.1]; 22.8; 0.94; 213/68 | 13.6 [8.2, 41.4]; 14.4; 1.00; 18/39 |
| Coupled landscapes | Second form at default KARST's level | common | 6.3 [3.8, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.8]; 19.4; 0.91; 153/15 | 37.9 [18.6, 48.4]; 40.8; 0.93; 74/92 | 13.7 [8.4, 16.1]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.90; 213/68 | 11.5 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | Third form at default KARST's level | added | 1.7 [0.8, 2.4]; 1.9; 0.88; 166/2 | 3.9 [3.2, 6.8]; 4.3; 0.99; 149/19 | 7.1 [5.0, 16.8]; 7.8; 0.97; 46/120 | 3.1 [1.9, 4.3]; 3.2; 0.98; 160/4 | 4.0 [2.5, 6.2]; 4.3; 0.90; 191/90 | 5.4 [no interval]; 3.9; 0.91; 10/47 |
| Coupled landscapes | Third form at default KARST's level | all | 6.6 [3.9, 9.7]; 7.3; 0.95; 167/1 | 18.1 [11.6, 24.6]; 20.2; 0.94; 153/15 | 39.7 [19.5, 48.9]; 42.6; 0.94; 74/92 | 14.3 [8.9, 16.8]; 15.2; 0.97; 163/1 | 20.9 [10.9, 23.6]; 22.8; 0.91; 213/68 | 12.4 [7.8, 40.9]; 14.4; 0.94; 18/39 |
| Coupled landscapes | Third form at default KARST's level | common | 6.3 [3.8, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.8]; 19.4; 0.91; 153/15 | 37.9 [18.6, 48.4]; 40.8; 0.93; 74/92 | 13.7 [8.4, 16.1]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.90; 213/68 | 11.5 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | Neutral | all | 8.0 [4.5, 11.3]; 8.0; 1.00; 167/1 | 21.5 [13.8, 29.3]; 21.5; 1.00; 153/15 | 47.1 [24.5, 63.6]; 47.1; 1.00; 74/92 | 16.0 [9.8, 19.2]; 16.0; 1.00; 163/1 | 25.3 [14.0, 30.1]; 25.3; 1.00; 213/68 | 17.4 [13.9, 43.4]; 17.4; 1.00; 18/39 |
| Coupled landscapes | Neutral at default KARST's level | all | 8.0 [4.5, 11.3]; 8.0; 1.00; 167/1 | 21.5 [13.8, 29.3]; 21.5; 1.00; 153/15 | 47.1 [24.5, 63.6]; 47.1; 1.00; 74/92 | 16.0 [9.8, 19.2]; 16.0; 1.00; 163/1 | 25.3 [14.0, 30.1]; 25.3; 1.00; 213/68 | 17.4 [13.9, 43.4]; 17.4; 1.00; 18/39 |
| Coupled landscapes | Neutral at the model's level | all | 8.0 [4.5, 11.3]; 8.0; 1.00; 167/1 | 21.5 [13.8, 29.3]; 21.5; 1.00; 153/15 | 47.1 [24.5, 63.6]; 47.1; 1.00; 74/92 | 16.0 [9.8, 19.2]; 16.0; 1.00; 163/1 | 25.3 [14.0, 30.1]; 25.3; 1.00; 213/68 | 17.4 [13.9, 43.4]; 17.4; 1.00; 18/39 |
| Coupled landscapes | True landscape | all | 0.0 [0.0, 0.0]; 8.0; 0.00; 167/1 | 0.0 [0.0, 0.0]; 21.5; 0.00; 153/15 | 0.0 [0.0, 0.0]; 47.1; 0.00; 74/92 | 0.0 [0.0, 0.0]; 16.0; 0.00; 163/1 | 0.0 [0.0, 0.0]; 25.3; 0.00; 213/68 | 0.0 [0.0, 0.0]; 17.4; 0.00; 18/39 |
| Controls A | Default KARST | all | 0.1 [0.1, 0.6]; 0.2; 0.69; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.7]; 5.2; 0.89; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.66; 41/1 | 6.7 [3.3, 13.9]; 5.4; 1.29; 9/0 |
| Controls A | KARST at the model's level | all | 0.1 [0.1, 0.6]; 0.2; 0.68; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.9]; 5.2; 0.96; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.65; 41/1 | 6.6 [3.5, 14.1]; 5.4; 1.32; 9/0 |
| Controls A | First form | added | 0.1 [0.0, 0.2]; 0.1; 1.00; 19/5 | 0.4 [0.1, 1.0]; 0.4; 1.00; 19/5 | 3.2 [no interval]; 3.2; 1.00; 15/9 | 0.2 [0.1, 0.2]; 0.2; 1.00; 19/2 | 1.1 [no interval]; 1.1; 1.00; 29/13 | 3.0 [no interval]; 3.0; 1.00; 5/4 |
| Controls A | First form | all | 0.1 [0.1, 0.7]; 0.2; 0.75; 24/0 | 0.8 [0.5, 3.4]; 1.0; 0.82; 24/0 | 5.7 [3.4, 17.7]; 6.0; 1.03; 23/1 | 0.2 [0.1, 0.4]; 0.3; 0.74; 21/0 | 1.9 [1.5, 3.4]; 2.6; 0.74; 41/1 | 7.3 [3.9, 19.9]; 5.9; 1.43; 9/0 |
| Controls A | First form | common | 0.1 [0.1, 0.6]; 0.2; 0.68; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.9]; 5.2; 0.96; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.65; 41/1 | 6.6 [3.5, 14.1]; 5.4; 1.32; 9/0 |
| Controls A | Second form | added | 0.1 [0.0, 0.2]; 0.1; 1.04; 19/5 | 0.6 [0.1, 1.0]; 0.4; 1.02; 19/5 | 4.1 [no interval]; 3.2; 1.25; 15/9 | 0.2 [0.1, 0.4]; 0.2; 1.13; 19/2 | 1.6 [no interval]; 1.1; 1.21; 29/13 | 4.6 [no interval]; 3.0; 1.17; 5/4 |
| Controls A | Second form | all | 0.1 [0.1, 0.7]; 0.2; 0.80; 24/0 | 0.8 [0.5, 3.5]; 1.0; 0.83; 24/0 | 5.9 [3.4, 18.1]; 6.0; 1.05; 23/1 | 0.3 [0.1, 0.5]; 0.3; 0.94; 21/0 | 2.0 [1.5, 3.5]; 2.6; 0.80; 41/1 | 6.9 [3.9, 20.4]; 5.9; 1.41; 9/0 |
| Controls A | Second form | common | 0.1 [0.1, 0.6]; 0.2; 0.68; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.9]; 5.2; 0.96; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.65; 41/1 | 6.6 [3.5, 14.1]; 5.4; 1.32; 9/0 |
| Controls A | Third form | added | 0.1 [0.0, 0.3]; 0.1; 1.02; 19/5 | 0.5 [0.1, 1.4]; 0.4; 1.20; 19/5 | 3.1 [no interval]; 3.2; 0.96; 15/9 | 0.2 [0.1, 0.3]; 0.2; 1.12; 19/2 | 1.2 [no interval]; 1.1; 0.97; 29/13 | 4.2 [no interval]; 3.0; 2.59; 5/4 |
| Controls A | Third form | all | 0.1 [0.1, 0.7]; 0.2; 0.73; 24/0 | 0.7 [0.5, 3.0]; 1.0; 0.81; 24/0 | 5.0 [3.3, 16.5]; 6.0; 0.98; 23/1 | 0.2 [0.1, 0.4]; 0.3; 0.86; 21/0 | 1.8 [1.5, 3.1]; 2.6; 0.69; 41/1 | 6.4 [3.8, 18.7]; 5.9; 1.39; 9/0 |
| Controls A | Third form | common | 0.1 [0.1, 0.6]; 0.2; 0.68; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.9]; 5.2; 0.96; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.65; 41/1 | 6.6 [3.5, 14.1]; 5.4; 1.32; 9/0 |
| Controls A | First form at default KARST's level | added | 0.1 [0.0, 0.2]; 0.1; 1.00; 19/5 | 0.4 [0.1, 1.0]; 0.4; 1.00; 19/5 | 3.2 [no interval]; 3.2; 1.00; 15/9 | 0.2 [0.1, 0.2]; 0.2; 1.00; 19/2 | 1.1 [no interval]; 1.1; 1.00; 29/13 | 3.0 [no interval]; 3.0; 1.00; 5/4 |
| Controls A | First form at default KARST's level | all | 0.1 [0.1, 0.7]; 0.2; 0.76; 24/0 | 0.8 [0.5, 3.4]; 1.0; 0.82; 24/0 | 5.7 [3.4, 17.5]; 6.0; 1.03; 23/1 | 0.2 [0.1, 0.4]; 0.3; 0.74; 21/0 | 1.9 [1.5, 3.4]; 2.6; 0.74; 41/1 | 7.3 [3.8, 19.7]; 5.9; 1.38; 9/0 |
| Controls A | First form at default KARST's level | common | 0.1 [0.1, 0.6]; 0.2; 0.69; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.7]; 5.2; 0.89; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.66; 41/1 | 6.7 [3.3, 13.9]; 5.4; 1.29; 9/0 |
| Controls A | Second form at default KARST's level | added | 0.1 [0.0, 0.2]; 0.1; 1.07; 19/5 | 0.7 [0.1, 1.0]; 0.4; 1.06; 19/5 | 4.4 [no interval]; 3.2; 1.24; 15/9 | 0.2 [0.1, 0.4]; 0.2; 1.16; 19/2 | 1.6 [no interval]; 1.1; 1.21; 29/13 | 4.5 [no interval]; 3.0; 1.16; 5/4 |
| Controls A | Second form at default KARST's level | all | 0.1 [0.1, 0.7]; 0.2; 0.80; 24/0 | 0.8 [0.5, 3.5]; 1.0; 0.82; 24/0 | 5.9 [3.5, 18.0]; 6.0; 1.08; 23/1 | 0.3 [0.1, 0.5]; 0.3; 0.96; 21/0 | 2.1 [1.6, 3.5]; 2.6; 0.81; 41/1 | 6.9 [3.7, 20.2]; 5.9; 1.34; 9/0 |
| Controls A | Second form at default KARST's level | common | 0.1 [0.1, 0.6]; 0.2; 0.69; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.7]; 5.2; 0.89; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.66; 41/1 | 6.7 [3.3, 13.9]; 5.4; 1.29; 9/0 |
| Controls A | Third form at default KARST's level | added | 0.1 [0.0, 0.3]; 0.1; 1.05; 19/5 | 0.5 [0.1, 1.4]; 0.4; 1.20; 19/5 | 3.1 [no interval]; 3.2; 1.06; 15/9 | 0.2 [0.1, 0.3]; 0.2; 1.12; 19/2 | 1.2 [no interval]; 1.1; 1.05; 29/13 | 4.1 [no interval]; 3.0; 2.43; 5/4 |
| Controls A | Third form at default KARST's level | all | 0.1 [0.1, 0.7]; 0.2; 0.74; 24/0 | 0.7 [0.5, 3.0]; 1.0; 0.81; 24/0 | 5.1 [3.4, 16.3]; 6.0; 1.01; 23/1 | 0.2 [0.1, 0.4]; 0.3; 0.87; 21/0 | 1.8 [1.5, 3.1]; 2.6; 0.70; 41/1 | 6.4 [3.7, 18.5]; 5.9; 1.33; 9/0 |
| Controls A | Third form at default KARST's level | common | 0.1 [0.1, 0.6]; 0.2; 0.69; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.7]; 5.2; 0.89; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.66; 41/1 | 6.7 [3.3, 13.9]; 5.4; 1.29; 9/0 |
| Controls A | Neutral | all | 0.2 [0.1, 0.4]; 0.2; 1.00; 24/0 | 1.0 [0.7, 1.9]; 1.0; 1.00; 24/0 | 6.4 [4.7, 7.8]; 6.4; 1.00; 23/1 | 0.3 [0.2, 0.4]; 0.3; 1.00; 21/0 | 2.6 [2.0, 3.1]; 2.6; 1.00; 41/1 | 6.4 [3.8, 8.0]; 6.4; 1.00; 9/0 |
| Controls A | Neutral at default KARST's level | all | 0.2 [0.1, 0.4]; 0.2; 1.00; 24/0 | 1.0 [0.7, 1.9]; 1.0; 1.00; 24/0 | 6.4 [4.7, 7.8]; 6.4; 1.00; 23/1 | 0.3 [0.2, 0.4]; 0.3; 1.00; 21/0 | 2.6 [2.0, 3.1]; 2.6; 1.00; 41/1 | 6.4 [3.8, 8.0]; 6.4; 1.00; 9/0 |
| Controls A | Neutral at the model's level | all | 0.2 [0.1, 0.4]; 0.2; 1.00; 24/0 | 1.0 [0.7, 1.9]; 1.0; 1.00; 24/0 | 6.4 [4.7, 7.8]; 6.4; 1.00; 23/1 | 0.3 [0.2, 0.4]; 0.3; 1.00; 21/0 | 2.6 [2.0, 3.1]; 2.6; 1.00; 41/1 | 6.4 [3.8, 8.0]; 6.4; 1.00; 9/0 |
| Controls A | True landscape | all | 0.0 [0.0, 0.0]; 0.2; 0.00; 24/0 | 0.0 [0.0, 0.0]; 1.0; 0.00; 24/0 | 0.0 [0.0, 0.0]; 6.4; 0.00; 23/1 | 0.0 [0.0, 0.0]; 0.3; 0.00; 21/0 | 0.0 [0.0, 0.0]; 2.6; 0.00; 41/1 | 0.0 [0.0, 0.0]; 6.4; 0.00; 9/0 |
| Controls B | Default KARST | all | 0.4 [0.1, 0.7]; 0.8; 0.58; 26/0 | 4.5 [2.3, 8.2]; 5.9; 0.67; 23/3 | 21.5 [no interval]; 23.4; 0.88; 22/4 | 2.3 [1.0, 5.4]; 4.0; 0.79; 22/0 | 11.6 [2.2, 24.1]; 13.6; 0.82; 41/5 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | KARST at the model's level | all | 0.4 [0.1, 0.7]; 0.8; 0.58; 26/0 | 4.5 [2.4, 8.1]; 5.9; 0.67; 23/3 | 21.6 [no interval]; 23.4; 0.87; 22/4 | 2.3 [1.0, 5.4]; 4.0; 0.79; 22/0 | 11.7 [2.3, 24.0]; 13.6; 0.82; 41/5 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | First form | added | 0.4 [no interval]; 0.4; 1.00; 18/8 | 2.2 [no interval]; 2.2; 1.00; 14/12 | 10.2 [no interval]; 10.2; 1.00; 8/18 | 0.6 [no interval]; 0.6; 1.00; 15/7 | 2.3 [no interval]; 2.3; 1.00; 20/26 | 11.5 [no interval]; 11.5; 1.00; 5/5 |
| Controls B | First form | all | 0.5 [0.1, 1.2]; 1.0; 0.60; 26/0 | 4.6 [3.6, 9.8]; 7.7; 0.69; 23/3 | 22.3 [no interval]; 23.7; 0.88; 22/4 | 2.3 [1.1, 5.4]; 4.0; 0.79; 22/0 | 12.0 [4.9, 24.6]; 13.7; 0.84; 41/5 | 22.3 [no interval]; 22.6; 0.98; 8/2 |
| Controls B | First form | common | 0.4 [0.1, 0.7]; 0.8; 0.58; 26/0 | 4.5 [2.4, 8.1]; 5.9; 0.67; 23/3 | 21.6 [no interval]; 23.4; 0.87; 22/4 | 2.3 [1.0, 5.4]; 4.0; 0.79; 22/0 | 11.7 [2.3, 24.0]; 13.6; 0.82; 41/5 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | Second form | added | 0.5 [no interval]; 0.4; 1.10; 18/8 | 2.8 [no interval]; 2.2; 1.00; 14/12 | 10.2 [no interval]; 10.2; 1.00; 8/18 | 0.6 [no interval]; 0.6; 1.00; 15/7 | 3.2 [no interval]; 2.3; 1.01; 20/26 | 11.5 [no interval]; 11.5; 1.00; 5/5 |
| Controls B | Second form | all | 0.5 [0.2, 1.3]; 1.0; 0.62; 26/0 | 5.5 [3.9, 10.1]; 7.7; 0.75; 23/3 | 23.4 [no interval]; 23.7; 0.89; 22/4 | 2.3 [1.7, 5.5]; 4.0; 0.80; 22/0 | 12.2 [6.0, 24.6]; 13.7; 0.85; 41/5 | 21.9 [no interval]; 22.6; 0.94; 8/2 |
| Controls B | Second form | common | 0.4 [0.1, 0.7]; 0.8; 0.58; 26/0 | 4.5 [2.4, 8.1]; 5.9; 0.67; 23/3 | 21.6 [no interval]; 23.4; 0.87; 22/4 | 2.3 [1.0, 5.4]; 4.0; 0.79; 22/0 | 11.7 [2.3, 24.0]; 13.6; 0.82; 41/5 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | Third form | added | 0.4 [no interval]; 0.4; 0.77; 18/8 | 2.8 [no interval]; 2.2; 0.91; 14/12 | 12.1 [no interval]; 10.2; 1.18; 8/18 | 0.6 [no interval]; 0.6; 0.89; 15/7 | 2.7 [no interval]; 2.3; 1.00; 20/26 | 16.7 [no interval]; 11.5; 1.45; 5/5 |
| Controls B | Third form | all | 0.5 [0.2, 1.1]; 1.0; 0.60; 26/0 | 4.7 [3.9, 9.7]; 7.7; 0.69; 23/3 | 22.3 [no interval]; 23.7; 0.88; 22/4 | 2.3 [1.5, 5.5]; 4.0; 0.80; 22/0 | 12.1 [4.8, 24.6]; 13.7; 0.85; 41/5 | 18.6 [no interval]; 22.6; 0.84; 8/2 |
| Controls B | Third form | common | 0.4 [0.1, 0.7]; 0.8; 0.58; 26/0 | 4.5 [2.4, 8.1]; 5.9; 0.67; 23/3 | 21.6 [no interval]; 23.4; 0.87; 22/4 | 2.3 [1.0, 5.4]; 4.0; 0.79; 22/0 | 11.7 [2.3, 24.0]; 13.6; 0.82; 41/5 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | First form at default KARST's level | added | 0.4 [no interval]; 0.4; 1.00; 16/8 | 2.2 [no interval]; 2.2; 1.00; 14/10 | 10.2 [no interval]; 10.2; 1.00; 8/16 | 0.4 [no interval]; 0.4; 1.00; 13/7 | 2.3 [no interval]; 2.3; 1.00; 20/22 | 11.5 [no interval]; 11.5; 1.00; 5/5 |
| Controls B | First form at default KARST's level | all | 0.5 [0.1, 1.4]; 1.1; 0.60; 24/0 | 4.6 [3.6, 9.8]; 7.7; 0.69; 23/1 | 22.1 [no interval]; 23.7; 0.88; 22/2 | 2.3 [no interval]; 5.0; 0.75; 20/0 | 11.9 [4.9, 24.7]; 13.7; 0.84; 41/1 | 22.7 [no interval]; 22.6; 0.98; 8/2 |
| Controls B | First form at default KARST's level | common | 0.4 [0.1, 0.6]; 0.8; 0.58; 24/0 | 4.5 [2.3, 8.2]; 5.9; 0.67; 23/1 | 21.5 [no interval]; 23.4; 0.88; 22/2 | 2.3 [no interval]; 5.0; 0.75; 20/0 | 11.6 [2.2, 24.1]; 13.6; 0.82; 41/1 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | Second form at default KARST's level | added | 0.5 [no interval]; 0.4; 1.14; 18/8 | 2.8 [no interval]; 2.2; 1.02; 14/12 | 10.3 [no interval]; 10.2; 1.01; 8/18 | 0.7 [no interval]; 0.6; 1.04; 15/7 | 3.2 [no interval]; 2.3; 1.03; 20/26 | 11.7 [no interval]; 11.5; 1.01; 5/5 |
| Controls B | Second form at default KARST's level | all | 0.5 [0.2, 1.3]; 1.0; 0.62; 26/0 | 5.5 [3.9, 10.1]; 7.7; 0.75; 23/3 | 23.7 [no interval]; 23.7; 0.89; 22/4 | 2.3 [1.7, 5.5]; 4.0; 0.80; 22/0 | 12.2 [6.0, 24.7]; 13.7; 0.85; 41/5 | 22.0 [no interval]; 22.6; 0.94; 8/2 |
| Controls B | Second form at default KARST's level | common | 0.4 [0.1, 0.7]; 0.8; 0.58; 26/0 | 4.5 [2.3, 8.2]; 5.9; 0.67; 23/3 | 21.5 [no interval]; 23.4; 0.88; 22/4 | 2.3 [1.0, 5.4]; 4.0; 0.79; 22/0 | 11.6 [2.2, 24.1]; 13.6; 0.82; 41/5 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | Third form at default KARST's level | added | 0.4 [no interval]; 0.4; 0.76; 18/8 | 2.8 [no interval]; 2.2; 0.93; 14/12 | 12.1 [no interval]; 10.2; 1.18; 8/18 | 0.6 [no interval]; 0.6; 0.90; 15/7 | 2.7 [no interval]; 2.3; 0.98; 20/26 | 16.9 [no interval]; 11.5; 1.47; 5/5 |
| Controls B | Third form at default KARST's level | all | 0.5 [0.2, 1.1]; 1.0; 0.61; 26/0 | 4.7 [3.9, 9.8]; 7.7; 0.69; 23/3 | 22.2 [no interval]; 23.7; 0.88; 22/4 | 2.3 [1.5, 5.4]; 4.0; 0.80; 22/0 | 12.1 [4.8, 24.7]; 13.7; 0.85; 41/5 | 18.9 [no interval]; 22.6; 0.85; 8/2 |
| Controls B | Third form at default KARST's level | common | 0.4 [0.1, 0.7]; 0.8; 0.58; 26/0 | 4.5 [2.3, 8.2]; 5.9; 0.67; 23/3 | 21.5 [no interval]; 23.4; 0.88; 22/4 | 2.3 [1.0, 5.4]; 4.0; 0.79; 22/0 | 11.6 [2.2, 24.1]; 13.6; 0.82; 41/5 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | Neutral | all | 1.1 [0.4, 1.6]; 1.1; 1.00; 26/0 | 8.5 [5.7, 14.7]; 8.5; 1.00; 23/3 | 25.4 [no interval]; 25.4; 1.00; 22/4 | 4.0 [1.0, 8.3]; 4.0; 1.00; 22/0 | 14.4 [5.5, 32.2]; 14.4; 1.00; 41/5 | 34.0 [no interval]; 34.0; 1.00; 8/2 |
| Controls B | Neutral at default KARST's level | all | 1.1 [0.4, 2.0]; 1.1; 1.00; 24/0 | 8.5 [5.7, 14.7]; 8.5; 1.00; 23/1 | 25.4 [no interval]; 25.4; 1.00; 22/2 | 5.0 [no interval]; 5.0; 1.00; 20/0 | 14.4 [5.5, 32.2]; 14.4; 1.00; 41/1 | 34.0 [no interval]; 34.0; 1.00; 8/2 |
| Controls B | Neutral at the model's level | all | 1.1 [0.4, 1.6]; 1.1; 1.00; 26/0 | 8.5 [5.7, 14.7]; 8.5; 1.00; 23/3 | 25.4 [no interval]; 25.4; 1.00; 22/4 | 4.0 [1.0, 8.3]; 4.0; 1.00; 22/0 | 14.4 [5.5, 32.2]; 14.4; 1.00; 41/5 | 34.0 [no interval]; 34.0; 1.00; 8/2 |
| Controls B | True landscape | all | 0.0 [0.0, 0.0]; 1.1; 0.00; 26/0 | 0.0 [0.0, 0.0]; 8.5; 0.00; 23/3 | 0.0 [no interval]; 25.4; 0.00; 22/4 | 0.0 [0.0, 0.0]; 4.0; 0.00; 22/0 | 0.0 [0.0, 0.0]; 14.4; 0.00; 41/5 | 0.0 [no interval]; 34.0; 0.00; 8/2 |

**Values the engine uses**

| Set | Forecast | Karyotypes | Day 11 | Day 26 | Day 70 | Below 1 | 1 to 3 | Above 3 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | Default KARST | all | 2.1 [0.6, 2.5]; 2.5; 0.68; 118/2 | 7.6 [6.4, 11.9]; 8.6; 0.83; 114/6 | 34.6 [25.8, 43.7]; 38.3; 0.88; 94/26 | 4.5 [3.9, 7.6]; 5.2; 0.82; 119/1 | 15.5 [13.6, 21.2]; 17.3; 0.84; 177/23 | 25.0 [7.1, 42.8]; 28.7; 0.87; 30/10 |
| Own landscapes | KARST at the model's level | all | 1.5 [0.5, 2.2]; 2.5; 0.56; 118/2 | 6.8 [5.7, 11.1]; 8.6; 0.71; 114/6 | 32.5 [23.4, 38.8]; 38.3; 0.79; 94/26 | 4.1 [2.9, 5.9]; 5.2; 0.65; 119/1 | 15.0 [11.2, 19.5]; 17.3; 0.76; 177/23 | 25.0 [8.0, 42.7]; 28.7; 0.87; 30/10 |
| Own landscapes | First form | added | 0.3 [0.2, 1.4]; 0.3; 1.00; 72/48 | 3.0 [0.9, 6.3]; 3.0; 1.00; 68/52 | 8.3 [4.1, 15.8]; 8.3; 1.00; 36/84 | 1.2 [0.5, 5.3]; 1.2; 1.00; 76/44 | 3.9 [2.6, 6.0]; 3.9; 1.00; 89/111 | 6.5 [3.1, 24.9]; 6.5; 1.00; 11/29 |
| Own landscapes | First form | all | 1.7 [0.5, 2.4]; 2.5; 0.57; 118/2 | 7.6 [5.6, 12.8]; 9.1; 0.74; 114/6 | 33.8 [26.5, 46.3]; 40.5; 0.79; 94/26 | 4.1 [2.9, 6.0]; 5.3; 0.66; 119/1 | 15.8 [12.4, 22.9]; 20.0; 0.77; 177/23 | 27.2 [8.0, 42.9]; 29.7; 0.90; 30/10 |
| Own landscapes | First form | common | 1.5 [0.5, 2.2]; 2.5; 0.56; 118/2 | 6.8 [5.7, 11.1]; 8.6; 0.71; 114/6 | 32.5 [23.4, 38.8]; 38.3; 0.79; 94/26 | 4.1 [2.9, 5.9]; 5.2; 0.65; 119/1 | 15.0 [11.2, 19.5]; 17.3; 0.76; 177/23 | 25.0 [8.0, 42.7]; 28.7; 0.87; 30/10 |
| Own landscapes | Second form | added | 0.4 [0.3, 1.5]; 0.3; 1.05; 72/48 | 2.9 [0.9, 6.4]; 3.0; 0.97; 68/52 | 10.9 [2.6, 16.3]; 8.3; 1.00; 36/84 | 1.7 [0.6, 5.0]; 1.2; 1.09; 76/44 | 3.7 [2.4, 6.9]; 3.9; 0.97; 89/111 | 10.3 [3.5, 24.7]; 6.5; 1.00; 11/29 |
| Own landscapes | Second form | all | 1.8 [0.5, 2.5]; 2.5; 0.57; 118/2 | 7.6 [5.5, 13.0]; 9.1; 0.71; 114/6 | 34.9 [27.4, 45.9]; 40.5; 0.80; 94/26 | 4.2 [2.9, 6.2]; 5.3; 0.65; 119/1 | 17.0 [12.4, 22.9]; 20.0; 0.79; 177/23 | 27.3 [8.0, 43.0]; 29.7; 0.90; 30/10 |
| Own landscapes | Second form | common | 1.5 [0.5, 2.2]; 2.5; 0.56; 118/2 | 6.8 [5.7, 11.1]; 8.6; 0.71; 114/6 | 32.5 [23.4, 38.8]; 38.3; 0.79; 94/26 | 4.1 [2.9, 5.9]; 5.2; 0.65; 119/1 | 15.0 [11.2, 19.5]; 17.3; 0.76; 177/23 | 25.0 [8.0, 42.7]; 28.7; 0.87; 30/10 |
| Own landscapes | Third form | added | 0.4 [0.2, 1.4]; 0.3; 1.05; 72/48 | 3.1 [0.7, 6.5]; 3.0; 0.96; 68/52 | 9.3 [3.3, 16.2]; 8.3; 0.97; 36/84 | 1.7 [0.5, 5.2]; 1.2; 1.08; 76/44 | 3.8 [2.4, 5.8]; 3.9; 0.99; 89/111 | 7.9 [3.8, 23.3]; 6.5; 0.95; 11/29 |
| Own landscapes | Third form | all | 1.8 [0.5, 2.4]; 2.5; 0.57; 118/2 | 7.6 [5.5, 12.6]; 9.1; 0.71; 114/6 | 34.6 [27.3, 46.0]; 40.5; 0.80; 94/26 | 4.2 [2.9, 6.1]; 5.3; 0.65; 119/1 | 16.8 [12.4, 22.7]; 20.0; 0.79; 177/23 | 26.5 [8.0, 42.7]; 29.7; 0.89; 30/10 |
| Own landscapes | Third form | common | 1.5 [0.5, 2.2]; 2.5; 0.56; 118/2 | 6.8 [5.7, 11.1]; 8.6; 0.71; 114/6 | 32.5 [23.4, 38.8]; 38.3; 0.79; 94/26 | 4.1 [2.9, 5.9]; 5.2; 0.65; 119/1 | 15.0 [11.2, 19.5]; 17.3; 0.76; 177/23 | 25.0 [8.0, 42.7]; 28.7; 0.87; 30/10 |
| Own landscapes | First form at default KARST's level | added | 0.3 [0.2, 1.2]; 0.3; 1.00; 68/46 | 2.4 [0.9, 5.3]; 2.4; 1.00; 64/50 | 8.3 [4.1, 15.9]; 8.3; 1.00; 31/83 | 1.2 [0.5, 3.0]; 1.2; 1.00; 68/41 | 3.7 [1.7, 5.2]; 3.7; 1.00; 84/109 | 6.5 [3.1, 24.9]; 6.5; 1.00; 11/29 |
| Own landscapes | First form at default KARST's level | all | 2.1 [0.5, 2.7]; 2.5; 0.66; 112/2 | 8.3 [6.1, 13.3]; 9.1; 0.82; 108/6 | 36.7 [27.9, 52.5]; 39.8; 0.87; 88/26 | 4.5 [2.8, 7.7]; 5.3; 0.79; 108/1 | 15.2 [13.6, 24.0]; 17.5; 0.84; 170/23 | 27.3 [7.1, 42.9]; 29.7; 0.90; 30/10 |
| Own landscapes | First form at default KARST's level | common | 1.9 [0.6, 2.5]; 2.5; 0.64; 112/2 | 7.4 [5.8, 11.7]; 8.6; 0.81; 108/6 | 33.3 [27.2, 43.9]; 39.5; 0.87; 88/26 | 4.5 [2.9, 7.5]; 5.3; 0.79; 108/1 | 14.0 [12.7, 21.1]; 17.2; 0.84; 170/23 | 25.0 [7.1, 42.8]; 28.7; 0.87; 30/10 |
| Own landscapes | Second form at default KARST's level | added | 0.4 [0.3, 1.5]; 0.3; 1.03; 72/48 | 2.9 [0.9, 6.5]; 3.0; 0.93; 68/52 | 10.7 [2.6, 16.3]; 8.3; 1.00; 36/84 | 1.5 [0.6, 5.0]; 1.2; 1.10; 76/44 | 3.8 [2.4, 6.8]; 3.9; 0.93; 89/111 | 10.2 [3.5, 25.1]; 6.5; 1.01; 11/29 |
| Own landscapes | Second form at default KARST's level | all | 2.2 [0.6, 2.8]; 2.5; 0.68; 118/2 | 8.4 [6.2, 14.3]; 9.1; 0.84; 114/6 | 37.0 [29.6, 50.9]; 40.5; 0.89; 94/26 | 4.7 [3.6, 8.3]; 5.3; 0.82; 119/1 | 18.7 [14.0, 24.6]; 20.0; 0.85; 177/23 | 27.4 [7.1, 43.0]; 29.7; 0.90; 30/10 |
| Own landscapes | Second form at default KARST's level | common | 2.1 [0.6, 2.5]; 2.5; 0.68; 118/2 | 7.6 [6.4, 11.9]; 8.6; 0.83; 114/6 | 34.6 [25.8, 43.7]; 38.3; 0.88; 94/26 | 4.5 [3.9, 7.6]; 5.2; 0.82; 119/1 | 15.5 [13.6, 21.2]; 17.3; 0.84; 177/23 | 25.0 [7.1, 42.8]; 28.7; 0.87; 30/10 |
| Own landscapes | Third form at default KARST's level | added | 0.4 [0.2, 1.4]; 0.3; 1.02; 72/48 | 3.1 [0.7, 6.5]; 3.0; 0.94; 68/52 | 9.1 [3.3, 15.2]; 8.3; 0.97; 36/84 | 1.5 [0.5, 5.2]; 1.2; 1.08; 76/44 | 3.8 [2.4, 5.6]; 3.9; 0.96; 89/111 | 8.0 [3.8, 23.7]; 6.5; 0.97; 11/29 |
| Own landscapes | Third form at default KARST's level | all | 2.2 [0.5, 2.7]; 2.5; 0.68; 118/2 | 8.3 [6.2, 13.8]; 9.1; 0.83; 114/6 | 37.0 [29.7, 50.9]; 40.5; 0.89; 94/26 | 4.7 [3.6, 8.3]; 5.3; 0.82; 119/1 | 18.6 [14.0, 24.2]; 20.0; 0.85; 177/23 | 26.6 [7.1, 42.7]; 29.7; 0.90; 30/10 |
| Own landscapes | Third form at default KARST's level | common | 2.1 [0.6, 2.5]; 2.5; 0.68; 118/2 | 7.6 [6.4, 11.9]; 8.6; 0.83; 114/6 | 34.6 [25.8, 43.7]; 38.3; 0.88; 94/26 | 4.5 [3.9, 7.6]; 5.2; 0.82; 119/1 | 15.5 [13.6, 21.2]; 17.3; 0.84; 177/23 | 25.0 [7.1, 42.8]; 28.7; 0.87; 30/10 |
| Own landscapes | Neutral | all | 2.7 [1.3, 4.0]; 2.7; 1.00; 118/2 | 10.5 [7.8, 18.5]; 10.5; 1.00; 114/6 | 41.5 [36.6, 65.4]; 41.5; 1.00; 94/26 | 6.1 [4.9, 10.5]; 6.1; 1.00; 119/1 | 21.0 [17.7, 30.8]; 21.0; 1.00; 177/23 | 31.5 [17.3, 49.6]; 31.5; 1.00; 30/10 |
| Own landscapes | Neutral at default KARST's level | all | 2.6 [1.3, 3.9]; 2.6; 1.00; 111/2 | 10.5 [7.3, 18.0]; 10.5; 1.00; 107/6 | 41.5 [34.7, 69.8]; 41.5; 1.00; 87/26 | 6.1 [3.9, 10.0]; 6.1; 1.00; 106/1 | 19.4 [14.9, 31.3]; 19.4; 1.00; 169/23 | 31.5 [17.3, 49.6]; 31.5; 1.00; 30/10 |
| Own landscapes | Neutral at the model's level | all | 2.7 [1.3, 4.0]; 2.7; 1.00; 118/2 | 10.5 [7.8, 18.5]; 10.5; 1.00; 114/6 | 41.5 [36.6, 65.4]; 41.5; 1.00; 94/26 | 6.1 [4.9, 10.5]; 6.1; 1.00; 119/1 | 21.0 [17.7, 30.8]; 21.0; 1.00; 177/23 | 31.5 [17.3, 49.6]; 31.5; 1.00; 30/10 |
| Own landscapes | True landscape | all | 0.0 [0.0, 0.0]; 2.7; 0.00; 118/2 | 0.0 [0.0, 0.0]; 10.5; 0.00; 114/6 | 0.0 [0.0, 1.8]; 41.5; 0.00; 94/26 | 0.0 [0.0, 0.0]; 6.1; 0.00; 119/1 | 0.0 [0.0, 0.6]; 21.0; 0.00; 177/23 | 0.0 [0.0, 0.0]; 31.5; 0.00; 30/10 |
| Coupled landscapes | Default KARST | all | 6.3 [3.8, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.9]; 19.4; 0.92; 153/15 | 37.9 [18.7, 48.5]; 40.8; 0.93; 74/92 | 13.7 [8.4, 16.2]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.91; 213/68 | 11.5 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | KARST at the model's level | all | 6.3 [3.7, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.8]; 19.4; 0.91; 153/15 | 37.9 [18.6, 48.4]; 40.8; 0.93; 74/92 | 13.6 [8.4, 16.1]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.90; 213/68 | 11.4 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | First form | added | 1.9 [1.0, 2.7]; 1.9; 1.00; 166/2 | 4.3 [3.2, 6.8]; 4.3; 1.00; 149/19 | 7.8 [5.4, 16.2]; 7.8; 1.00; 46/120 | 3.2 [2.0, 4.4]; 3.2; 1.00; 160/4 | 4.3 [3.1, 6.3]; 4.3; 1.00; 191/90 | 3.9 [no interval]; 3.9; 1.00; 10/47 |
| Coupled landscapes | First form | all | 6.7 [3.9, 9.8]; 7.3; 0.95; 167/1 | 18.3 [11.7, 24.6]; 20.2; 0.95; 153/15 | 39.6 [20.5, 48.5]; 42.6; 0.93; 74/92 | 14.3 [8.8, 16.6]; 15.2; 0.96; 163/1 | 21.1 [11.3, 23.5]; 22.8; 0.93; 213/68 | 13.5 [9.0, 41.4]; 14.4; 0.99; 18/39 |
| Coupled landscapes | First form | common | 6.3 [3.7, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.8]; 19.4; 0.91; 153/15 | 37.9 [18.6, 48.4]; 40.8; 0.93; 74/92 | 13.6 [8.4, 16.1]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.90; 213/68 | 11.4 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | Second form | added | 2.0 [1.0, 2.7]; 1.9; 1.03; 166/2 | 4.7 [3.8, 7.4]; 4.3; 1.15; 149/19 | 7.8 [5.8, 16.8]; 7.8; 1.03; 46/120 | 3.3 [2.0, 4.4]; 3.2; 1.04; 160/4 | 4.7 [3.5, 6.9]; 4.3; 1.09; 191/90 | 3.9 [no interval]; 3.9; 1.02; 10/47 |
| Coupled landscapes | Second form | all | 6.7 [4.0, 9.8]; 7.3; 0.96; 167/1 | 18.4 [11.9, 25.0]; 20.2; 0.96; 153/15 | 39.9 [20.8, 49.6]; 42.6; 0.95; 74/92 | 14.3 [8.9, 16.9]; 15.2; 0.97; 163/1 | 21.2 [11.5, 24.1]; 22.8; 0.94; 213/68 | 13.6 [8.2, 41.4]; 14.4; 1.00; 18/39 |
| Coupled landscapes | Second form | common | 6.3 [3.7, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.8]; 19.4; 0.91; 153/15 | 37.9 [18.6, 48.4]; 40.8; 0.93; 74/92 | 13.6 [8.4, 16.1]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.90; 213/68 | 11.4 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | Third form | added | 1.7 [0.8, 2.4]; 1.9; 0.88; 166/2 | 3.9 [3.1, 6.8]; 4.3; 0.99; 149/19 | 7.1 [5.0, 16.8]; 7.8; 0.97; 46/120 | 3.1 [1.8, 4.3]; 3.2; 0.98; 160/4 | 4.0 [2.4, 6.2]; 4.3; 0.90; 191/90 | 5.4 [no interval]; 3.9; 0.92; 10/47 |
| Coupled landscapes | Third form | all | 6.6 [3.9, 9.7]; 7.3; 0.95; 167/1 | 18.1 [11.6, 24.6]; 20.2; 0.94; 153/15 | 39.7 [19.5, 48.9]; 42.6; 0.93; 74/92 | 14.3 [8.9, 16.7]; 15.2; 0.96; 163/1 | 20.9 [10.9, 23.6]; 22.8; 0.91; 213/68 | 12.3 [7.9, 40.9]; 14.4; 0.94; 18/39 |
| Coupled landscapes | Third form | common | 6.3 [3.7, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.8]; 19.4; 0.91; 153/15 | 37.9 [18.6, 48.4]; 40.8; 0.93; 74/92 | 13.6 [8.4, 16.1]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.90; 213/68 | 11.4 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | First form at default KARST's level | added | 1.9 [1.0, 2.7]; 1.9; 1.00; 166/2 | 4.3 [3.2, 6.8]; 4.3; 1.00; 149/19 | 7.8 [5.4, 16.2]; 7.8; 1.00; 46/120 | 3.2 [2.0, 4.4]; 3.2; 1.00; 160/4 | 4.3 [3.1, 6.3]; 4.3; 1.00; 191/90 | 3.9 [no interval]; 3.9; 1.00; 10/47 |
| Coupled landscapes | First form at default KARST's level | all | 6.7 [3.9, 9.8]; 7.3; 0.95; 167/1 | 18.3 [11.7, 24.6]; 20.2; 0.95; 153/15 | 39.7 [20.5, 48.6]; 42.6; 0.93; 74/92 | 14.3 [8.8, 16.6]; 15.2; 0.96; 163/1 | 21.1 [11.3, 23.6]; 22.8; 0.93; 213/68 | 13.5 [8.9, 41.4]; 14.4; 1.00; 18/39 |
| Coupled landscapes | First form at default KARST's level | common | 6.3 [3.8, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.9]; 19.4; 0.92; 153/15 | 37.9 [18.7, 48.5]; 40.8; 0.93; 74/92 | 13.7 [8.4, 16.2]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.91; 213/68 | 11.5 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | Second form at default KARST's level | added | 2.0 [1.0, 2.7]; 1.9; 1.03; 166/2 | 4.7 [3.8, 7.4]; 4.3; 1.15; 149/19 | 7.8 [5.8, 16.9]; 7.8; 1.03; 46/120 | 3.3 [2.0, 4.5]; 3.2; 1.04; 160/4 | 4.7 [3.6, 6.9]; 4.3; 1.10; 191/90 | 4.0 [no interval]; 3.9; 1.03; 10/47 |
| Coupled landscapes | Second form at default KARST's level | all | 6.7 [4.0, 9.8]; 7.3; 0.96; 167/1 | 18.4 [11.9, 25.0]; 20.2; 0.96; 153/15 | 39.9 [20.9, 49.8]; 42.6; 0.95; 74/92 | 14.4 [9.0, 16.9]; 15.2; 0.97; 163/1 | 21.2 [11.5, 24.2]; 22.8; 0.94; 213/68 | 13.6 [8.2, 41.4]; 14.4; 1.00; 18/39 |
| Coupled landscapes | Second form at default KARST's level | common | 6.3 [3.8, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.9]; 19.4; 0.92; 153/15 | 37.9 [18.7, 48.5]; 40.8; 0.93; 74/92 | 13.7 [8.4, 16.2]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.91; 213/68 | 11.5 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | Third form at default KARST's level | added | 1.7 [0.8, 2.4]; 1.9; 0.89; 166/2 | 3.9 [3.2, 6.8]; 4.3; 0.99; 149/19 | 7.1 [5.0, 16.8]; 7.8; 0.97; 46/120 | 3.1 [1.9, 4.3]; 3.2; 0.98; 160/4 | 4.0 [2.5, 6.2]; 4.3; 0.90; 191/90 | 5.4 [no interval]; 3.9; 0.91; 10/47 |
| Coupled landscapes | Third form at default KARST's level | all | 6.6 [3.9, 9.7]; 7.3; 0.95; 167/1 | 18.1 [11.6, 24.6]; 20.2; 0.94; 153/15 | 39.7 [19.6, 49.0]; 42.6; 0.94; 74/92 | 14.3 [8.9, 16.8]; 15.2; 0.97; 163/1 | 20.9 [10.9, 23.6]; 22.8; 0.91; 213/68 | 12.4 [7.8, 40.9]; 14.4; 0.94; 18/39 |
| Coupled landscapes | Third form at default KARST's level | common | 6.3 [3.8, 9.3]; 7.0; 0.92; 167/1 | 17.3 [10.5, 22.9]; 19.4; 0.92; 153/15 | 37.9 [18.7, 48.5]; 40.8; 0.93; 74/92 | 13.7 [8.4, 16.2]; 14.4; 0.96; 163/1 | 20.1 [10.2, 22.3]; 21.3; 0.91; 213/68 | 11.5 [7.9, 40.9]; 13.5; 0.93; 18/39 |
| Coupled landscapes | Neutral | all | 8.0 [4.5, 11.3]; 8.0; 1.00; 167/1 | 21.5 [13.8, 29.3]; 21.5; 1.00; 153/15 | 47.1 [24.5, 63.6]; 47.1; 1.00; 74/92 | 16.0 [9.8, 19.2]; 16.0; 1.00; 163/1 | 25.3 [14.0, 30.1]; 25.3; 1.00; 213/68 | 17.4 [13.9, 43.4]; 17.4; 1.00; 18/39 |
| Coupled landscapes | Neutral at default KARST's level | all | 8.0 [4.5, 11.3]; 8.0; 1.00; 167/1 | 21.5 [13.8, 29.3]; 21.5; 1.00; 153/15 | 47.1 [24.5, 63.6]; 47.1; 1.00; 74/92 | 16.0 [9.8, 19.2]; 16.0; 1.00; 163/1 | 25.3 [14.0, 30.1]; 25.3; 1.00; 213/68 | 17.4 [13.9, 43.4]; 17.4; 1.00; 18/39 |
| Coupled landscapes | Neutral at the model's level | all | 8.0 [4.5, 11.3]; 8.0; 1.00; 167/1 | 21.5 [13.8, 29.3]; 21.5; 1.00; 153/15 | 47.1 [24.5, 63.6]; 47.1; 1.00; 74/92 | 16.0 [9.8, 19.2]; 16.0; 1.00; 163/1 | 25.3 [14.0, 30.1]; 25.3; 1.00; 213/68 | 17.4 [13.9, 43.4]; 17.4; 1.00; 18/39 |
| Coupled landscapes | True landscape | all | 0.0 [0.0, 0.0]; 8.0; 0.00; 167/1 | 0.0 [0.0, 0.0]; 21.5; 0.00; 153/15 | 0.0 [0.0, 0.0]; 47.1; 0.00; 74/92 | 0.0 [0.0, 0.0]; 16.0; 0.00; 163/1 | 0.0 [0.0, 0.0]; 25.3; 0.00; 213/68 | 0.0 [0.0, 0.0]; 17.4; 0.00; 18/39 |
| Controls A | Default KARST | all | 0.1 [0.1, 0.6]; 0.2; 0.69; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.7]; 5.2; 0.89; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.66; 41/1 | 6.7 [3.3, 13.9]; 5.4; 1.29; 9/0 |
| Controls A | KARST at the model's level | all | 0.1 [0.1, 0.6]; 0.2; 0.68; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.9]; 5.2; 0.96; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.65; 41/1 | 6.6 [3.5, 14.1]; 5.4; 1.32; 9/0 |
| Controls A | First form | added | 0.1 [0.0, 0.2]; 0.1; 1.00; 19/5 | 0.4 [0.1, 1.0]; 0.4; 1.00; 19/5 | 3.2 [no interval]; 3.2; 1.00; 15/9 | 0.2 [0.1, 0.2]; 0.2; 1.00; 19/2 | 1.1 [no interval]; 1.1; 1.00; 29/13 | 3.0 [no interval]; 3.0; 1.00; 5/4 |
| Controls A | First form | all | 0.1 [0.1, 0.7]; 0.2; 0.75; 24/0 | 0.8 [0.5, 3.4]; 1.0; 0.82; 24/0 | 5.7 [3.4, 17.7]; 6.0; 1.03; 23/1 | 0.2 [0.1, 0.4]; 0.3; 0.74; 21/0 | 1.9 [1.5, 3.4]; 2.6; 0.74; 41/1 | 7.3 [3.9, 19.9]; 5.9; 1.43; 9/0 |
| Controls A | First form | common | 0.1 [0.1, 0.6]; 0.2; 0.68; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.9]; 5.2; 0.96; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.65; 41/1 | 6.6 [3.5, 14.1]; 5.4; 1.32; 9/0 |
| Controls A | Second form | added | 0.1 [0.0, 0.2]; 0.1; 1.04; 19/5 | 0.6 [0.1, 1.0]; 0.4; 1.02; 19/5 | 4.1 [no interval]; 3.2; 1.25; 15/9 | 0.2 [0.1, 0.4]; 0.2; 1.13; 19/2 | 1.6 [no interval]; 1.1; 1.21; 29/13 | 4.6 [no interval]; 3.0; 1.17; 5/4 |
| Controls A | Second form | all | 0.1 [0.1, 0.7]; 0.2; 0.80; 24/0 | 0.8 [0.5, 3.5]; 1.0; 0.83; 24/0 | 5.9 [3.4, 18.1]; 6.0; 1.05; 23/1 | 0.3 [0.1, 0.5]; 0.3; 0.94; 21/0 | 2.0 [1.5, 3.5]; 2.6; 0.80; 41/1 | 6.9 [3.9, 20.4]; 5.9; 1.41; 9/0 |
| Controls A | Second form | common | 0.1 [0.1, 0.6]; 0.2; 0.68; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.9]; 5.2; 0.96; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.65; 41/1 | 6.6 [3.5, 14.1]; 5.4; 1.32; 9/0 |
| Controls A | Third form | added | 0.1 [0.0, 0.3]; 0.1; 1.02; 19/5 | 0.5 [0.1, 1.4]; 0.4; 1.20; 19/5 | 3.1 [no interval]; 3.2; 0.96; 15/9 | 0.2 [0.1, 0.3]; 0.2; 1.12; 19/2 | 1.2 [no interval]; 1.1; 0.97; 29/13 | 4.2 [no interval]; 3.0; 2.59; 5/4 |
| Controls A | Third form | all | 0.1 [0.1, 0.7]; 0.2; 0.73; 24/0 | 0.7 [0.5, 3.0]; 1.0; 0.81; 24/0 | 5.0 [3.3, 16.5]; 6.0; 0.98; 23/1 | 0.2 [0.1, 0.4]; 0.3; 0.86; 21/0 | 1.8 [1.5, 3.1]; 2.6; 0.69; 41/1 | 6.4 [3.8, 18.7]; 5.9; 1.39; 9/0 |
| Controls A | Third form | common | 0.1 [0.1, 0.6]; 0.2; 0.68; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.9]; 5.2; 0.96; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.65; 41/1 | 6.6 [3.5, 14.1]; 5.4; 1.32; 9/0 |
| Controls A | First form at default KARST's level | added | 0.1 [0.0, 0.2]; 0.1; 1.00; 19/5 | 0.4 [0.1, 1.0]; 0.4; 1.00; 19/5 | 3.2 [no interval]; 3.2; 1.00; 15/9 | 0.2 [0.1, 0.2]; 0.2; 1.00; 19/2 | 1.1 [no interval]; 1.1; 1.00; 29/13 | 3.0 [no interval]; 3.0; 1.00; 5/4 |
| Controls A | First form at default KARST's level | all | 0.1 [0.1, 0.7]; 0.2; 0.76; 24/0 | 0.8 [0.5, 3.4]; 1.0; 0.82; 24/0 | 5.7 [3.4, 17.5]; 6.0; 1.03; 23/1 | 0.2 [0.1, 0.4]; 0.3; 0.74; 21/0 | 1.9 [1.5, 3.4]; 2.6; 0.74; 41/1 | 7.3 [3.8, 19.7]; 5.9; 1.38; 9/0 |
| Controls A | First form at default KARST's level | common | 0.1 [0.1, 0.6]; 0.2; 0.69; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.7]; 5.2; 0.89; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.66; 41/1 | 6.7 [3.3, 13.9]; 5.4; 1.29; 9/0 |
| Controls A | Second form at default KARST's level | added | 0.1 [0.0, 0.2]; 0.1; 1.07; 19/5 | 0.7 [0.1, 1.0]; 0.4; 1.06; 19/5 | 4.4 [no interval]; 3.2; 1.24; 15/9 | 0.2 [0.1, 0.4]; 0.2; 1.16; 19/2 | 1.6 [no interval]; 1.1; 1.21; 29/13 | 4.5 [no interval]; 3.0; 1.16; 5/4 |
| Controls A | Second form at default KARST's level | all | 0.1 [0.1, 0.7]; 0.2; 0.80; 24/0 | 0.8 [0.5, 3.5]; 1.0; 0.82; 24/0 | 5.9 [3.5, 18.0]; 6.0; 1.08; 23/1 | 0.3 [0.1, 0.5]; 0.3; 0.96; 21/0 | 2.1 [1.6, 3.5]; 2.6; 0.81; 41/1 | 6.9 [3.7, 20.2]; 5.9; 1.34; 9/0 |
| Controls A | Second form at default KARST's level | common | 0.1 [0.1, 0.6]; 0.2; 0.69; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.7]; 5.2; 0.89; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.66; 41/1 | 6.7 [3.3, 13.9]; 5.4; 1.29; 9/0 |
| Controls A | Third form at default KARST's level | added | 0.1 [0.0, 0.3]; 0.1; 1.05; 19/5 | 0.5 [0.1, 1.4]; 0.4; 1.20; 19/5 | 3.1 [no interval]; 3.2; 1.06; 15/9 | 0.2 [0.1, 0.3]; 0.2; 1.12; 19/2 | 1.2 [no interval]; 1.1; 1.05; 29/13 | 4.1 [no interval]; 3.0; 2.43; 5/4 |
| Controls A | Third form at default KARST's level | all | 0.1 [0.1, 0.7]; 0.2; 0.74; 24/0 | 0.7 [0.5, 3.0]; 1.0; 0.81; 24/0 | 5.1 [3.4, 16.3]; 6.0; 1.01; 23/1 | 0.2 [0.1, 0.4]; 0.3; 0.87; 21/0 | 1.8 [1.5, 3.1]; 2.6; 0.70; 41/1 | 6.4 [3.7, 18.5]; 5.9; 1.33; 9/0 |
| Controls A | Third form at default KARST's level | common | 0.1 [0.1, 0.6]; 0.2; 0.69; 24/0 | 0.7 [0.4, 2.6]; 0.9; 0.78; 24/0 | 4.5 [1.9, 11.7]; 5.2; 0.89; 23/1 | 0.2 [0.1, 0.3]; 0.3; 0.60; 21/0 | 1.6 [0.7, 2.7]; 2.4; 0.66; 41/1 | 6.7 [3.3, 13.9]; 5.4; 1.29; 9/0 |
| Controls A | Neutral | all | 0.2 [0.1, 0.4]; 0.2; 1.00; 24/0 | 1.0 [0.7, 1.9]; 1.0; 1.00; 24/0 | 6.4 [4.7, 7.8]; 6.4; 1.00; 23/1 | 0.3 [0.2, 0.4]; 0.3; 1.00; 21/0 | 2.6 [2.0, 3.1]; 2.6; 1.00; 41/1 | 6.4 [3.8, 8.0]; 6.4; 1.00; 9/0 |
| Controls A | Neutral at default KARST's level | all | 0.2 [0.1, 0.4]; 0.2; 1.00; 24/0 | 1.0 [0.7, 1.9]; 1.0; 1.00; 24/0 | 6.4 [4.7, 7.8]; 6.4; 1.00; 23/1 | 0.3 [0.2, 0.4]; 0.3; 1.00; 21/0 | 2.6 [2.0, 3.1]; 2.6; 1.00; 41/1 | 6.4 [3.8, 8.0]; 6.4; 1.00; 9/0 |
| Controls A | Neutral at the model's level | all | 0.2 [0.1, 0.4]; 0.2; 1.00; 24/0 | 1.0 [0.7, 1.9]; 1.0; 1.00; 24/0 | 6.4 [4.7, 7.8]; 6.4; 1.00; 23/1 | 0.3 [0.2, 0.4]; 0.3; 1.00; 21/0 | 2.6 [2.0, 3.1]; 2.6; 1.00; 41/1 | 6.4 [3.8, 8.0]; 6.4; 1.00; 9/0 |
| Controls A | True landscape | all | 0.0 [0.0, 0.0]; 0.2; 0.00; 24/0 | 0.0 [0.0, 0.0]; 1.0; 0.00; 24/0 | 0.0 [0.0, 0.0]; 6.4; 0.00; 23/1 | 0.0 [0.0, 0.0]; 0.3; 0.00; 21/0 | 0.0 [0.0, 0.0]; 2.6; 0.00; 41/1 | 0.0 [0.0, 0.0]; 6.4; 0.00; 9/0 |
| Controls B | Default KARST | all | 0.4 [0.2, 0.6]; 0.8; 0.58; 26/0 | 5.3 [2.3, 8.8]; 5.9; 0.70; 23/3 | 21.5 [no interval]; 23.4; 0.89; 22/4 | 2.9 [0.9, 6.1]; 4.0; 0.79; 22/0 | 11.6 [2.2, 25.7]; 13.6; 0.86; 41/5 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | KARST at the model's level | all | 0.4 [0.1, 0.7]; 0.8; 0.58; 26/0 | 4.5 [2.4, 8.1]; 5.9; 0.67; 23/3 | 21.6 [no interval]; 23.4; 0.87; 22/4 | 2.3 [1.0, 5.4]; 4.0; 0.79; 22/0 | 11.7 [2.3, 24.0]; 13.6; 0.82; 41/5 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | First form | added | 0.4 [no interval]; 0.4; 1.00; 18/8 | 2.2 [no interval]; 2.2; 1.00; 14/12 | 10.2 [no interval]; 10.2; 1.00; 8/18 | 0.6 [no interval]; 0.6; 1.00; 15/7 | 2.3 [no interval]; 2.3; 1.00; 20/26 | 11.5 [no interval]; 11.5; 1.00; 5/5 |
| Controls B | First form | all | 0.5 [0.1, 1.2]; 1.0; 0.60; 26/0 | 4.6 [3.6, 9.8]; 7.7; 0.69; 23/3 | 22.3 [no interval]; 23.7; 0.88; 22/4 | 2.3 [1.1, 5.4]; 4.0; 0.79; 22/0 | 12.0 [4.9, 24.6]; 13.7; 0.84; 41/5 | 22.3 [no interval]; 22.6; 0.98; 8/2 |
| Controls B | First form | common | 0.4 [0.1, 0.7]; 0.8; 0.58; 26/0 | 4.5 [2.4, 8.1]; 5.9; 0.67; 23/3 | 21.6 [no interval]; 23.4; 0.87; 22/4 | 2.3 [1.0, 5.4]; 4.0; 0.79; 22/0 | 11.7 [2.3, 24.0]; 13.6; 0.82; 41/5 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | Second form | added | 0.5 [no interval]; 0.4; 1.10; 18/8 | 2.8 [no interval]; 2.2; 1.00; 14/12 | 10.2 [no interval]; 10.2; 1.00; 8/18 | 0.6 [no interval]; 0.6; 1.00; 15/7 | 3.2 [no interval]; 2.3; 1.01; 20/26 | 11.5 [no interval]; 11.5; 1.00; 5/5 |
| Controls B | Second form | all | 0.5 [0.2, 1.3]; 1.0; 0.62; 26/0 | 5.5 [3.9, 10.1]; 7.7; 0.75; 23/3 | 23.4 [no interval]; 23.7; 0.89; 22/4 | 2.3 [1.7, 5.5]; 4.0; 0.80; 22/0 | 12.2 [6.0, 24.6]; 13.7; 0.85; 41/5 | 21.9 [no interval]; 22.6; 0.94; 8/2 |
| Controls B | Second form | common | 0.4 [0.1, 0.7]; 0.8; 0.58; 26/0 | 4.5 [2.4, 8.1]; 5.9; 0.67; 23/3 | 21.6 [no interval]; 23.4; 0.87; 22/4 | 2.3 [1.0, 5.4]; 4.0; 0.79; 22/0 | 11.7 [2.3, 24.0]; 13.6; 0.82; 41/5 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | Third form | added | 0.4 [no interval]; 0.4; 0.77; 18/8 | 2.8 [no interval]; 2.2; 0.91; 14/12 | 12.1 [no interval]; 10.2; 1.18; 8/18 | 0.6 [no interval]; 0.6; 0.89; 15/7 | 2.7 [no interval]; 2.3; 1.00; 20/26 | 16.7 [no interval]; 11.5; 1.45; 5/5 |
| Controls B | Third form | all | 0.5 [0.2, 1.1]; 1.0; 0.60; 26/0 | 4.7 [3.9, 9.7]; 7.7; 0.69; 23/3 | 22.3 [no interval]; 23.7; 0.88; 22/4 | 2.3 [1.5, 5.5]; 4.0; 0.80; 22/0 | 12.1 [4.8, 24.6]; 13.7; 0.85; 41/5 | 18.6 [no interval]; 22.6; 0.84; 8/2 |
| Controls B | Third form | common | 0.4 [0.1, 0.7]; 0.8; 0.58; 26/0 | 4.5 [2.4, 8.1]; 5.9; 0.67; 23/3 | 21.6 [no interval]; 23.4; 0.87; 22/4 | 2.3 [1.0, 5.4]; 4.0; 0.79; 22/0 | 11.7 [2.3, 24.0]; 13.6; 0.82; 41/5 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | First form at default KARST's level | added | 0.4 [no interval]; 0.4; 1.00; 16/8 | 2.2 [no interval]; 2.2; 1.00; 14/10 | 10.2 [no interval]; 10.2; 1.00; 8/16 | 0.4 [no interval]; 0.4; 1.00; 13/7 | 2.3 [no interval]; 2.3; 1.00; 20/22 | 11.5 [no interval]; 11.5; 1.00; 5/5 |
| Controls B | First form at default KARST's level | all | 0.5 [0.2, 1.4]; 1.1; 0.61; 24/0 | 5.5 [3.6, 10.3]; 7.7; 0.72; 23/1 | 22.1 [no interval]; 23.7; 0.93; 22/2 | 3.5 [no interval]; 5.0; 0.75; 20/0 | 11.9 [4.9, 26.3]; 13.7; 0.86; 41/1 | 22.7 [no interval]; 22.6; 0.98; 8/2 |
| Controls B | First form at default KARST's level | common | 0.4 [0.2, 0.6]; 0.8; 0.58; 24/0 | 5.3 [2.3, 8.8]; 5.9; 0.70; 23/1 | 21.5 [no interval]; 23.4; 0.89; 22/2 | 3.5 [no interval]; 5.0; 0.75; 20/0 | 11.6 [2.2, 25.7]; 13.6; 0.86; 41/1 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | Second form at default KARST's level | added | 0.5 [no interval]; 0.4; 1.14; 18/8 | 2.8 [no interval]; 2.2; 1.02; 14/12 | 10.3 [no interval]; 10.2; 1.01; 8/18 | 0.7 [no interval]; 0.6; 1.04; 15/7 | 3.2 [no interval]; 2.3; 1.03; 20/26 | 11.7 [no interval]; 11.5; 1.01; 5/5 |
| Controls B | Second form at default KARST's level | all | 0.5 [0.2, 1.3]; 1.0; 0.62; 26/0 | 6.4 [3.9, 10.6]; 7.7; 0.79; 23/3 | 23.7 [no interval]; 23.7; 0.93; 22/4 | 2.9 [1.7, 6.1]; 4.0; 0.80; 22/0 | 12.2 [6.0, 26.4]; 13.7; 0.87; 41/5 | 22.0 [no interval]; 22.6; 0.94; 8/2 |
| Controls B | Second form at default KARST's level | common | 0.4 [0.2, 0.6]; 0.8; 0.58; 26/0 | 5.3 [2.3, 8.8]; 5.9; 0.70; 23/3 | 21.5 [no interval]; 23.4; 0.89; 22/4 | 2.9 [0.9, 6.1]; 4.0; 0.79; 22/0 | 11.6 [2.2, 25.7]; 13.6; 0.86; 41/5 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | Third form at default KARST's level | added | 0.4 [no interval]; 0.4; 0.76; 18/8 | 2.8 [no interval]; 2.2; 0.93; 14/12 | 12.1 [no interval]; 10.2; 1.18; 8/18 | 0.6 [no interval]; 0.6; 0.90; 15/7 | 2.7 [no interval]; 2.3; 0.98; 20/26 | 16.9 [no interval]; 11.5; 1.47; 5/5 |
| Controls B | Third form at default KARST's level | all | 0.5 [0.2, 1.1]; 1.0; 0.61; 26/0 | 5.6 [3.9, 10.3]; 7.7; 0.73; 23/3 | 22.2 [no interval]; 23.7; 0.93; 22/4 | 2.9 [1.5, 6.1]; 4.0; 0.80; 22/0 | 12.1 [4.8, 26.4]; 13.7; 0.87; 41/5 | 18.9 [no interval]; 22.6; 0.85; 8/2 |
| Controls B | Third form at default KARST's level | common | 0.4 [0.2, 0.6]; 0.8; 0.58; 26/0 | 5.3 [2.3, 8.8]; 5.9; 0.70; 23/3 | 21.5 [no interval]; 23.4; 0.89; 22/4 | 2.9 [0.9, 6.1]; 4.0; 0.79; 22/0 | 11.6 [2.2, 25.7]; 13.6; 0.86; 41/5 | 11.3 [no interval]; 13.5; 0.84; 8/2 |
| Controls B | Neutral | all | 1.1 [0.4, 1.6]; 1.1; 1.00; 26/0 | 8.5 [5.7, 14.7]; 8.5; 1.00; 23/3 | 25.4 [no interval]; 25.4; 1.00; 22/4 | 4.0 [1.0, 8.3]; 4.0; 1.00; 22/0 | 14.4 [5.5, 32.2]; 14.4; 1.00; 41/5 | 34.0 [no interval]; 34.0; 1.00; 8/2 |
| Controls B | Neutral at default KARST's level | all | 1.1 [0.4, 2.0]; 1.1; 1.00; 24/0 | 8.5 [5.7, 14.7]; 8.5; 1.00; 23/1 | 25.4 [no interval]; 25.4; 1.00; 22/2 | 5.0 [no interval]; 5.0; 1.00; 20/0 | 14.4 [5.5, 32.2]; 14.4; 1.00; 41/1 | 34.0 [no interval]; 34.0; 1.00; 8/2 |
| Controls B | Neutral at the model's level | all | 1.1 [0.4, 1.6]; 1.1; 1.00; 26/0 | 8.5 [5.7, 14.7]; 8.5; 1.00; 23/3 | 25.4 [no interval]; 25.4; 1.00; 22/4 | 4.0 [1.0, 8.3]; 4.0; 1.00; 22/0 | 14.4 [5.5, 32.2]; 14.4; 1.00; 41/5 | 34.0 [no interval]; 34.0; 1.00; 8/2 |
| Controls B | True landscape | all | 0.0 [0.0, 0.0]; 1.1; 0.00; 26/0 | 0.0 [0.0, 1.5]; 8.5; 0.00; 23/3 | 0.0 [no interval]; 25.4; 0.00; 22/4 | 0.0 [0.0, 1.9]; 4.0; 0.00; 22/0 | 0.0 [0.0, 8.9]; 14.4; 0.00; 41/5 | 0.0 [no interval]; 34.0; 0.00; 8/2 |

### B11. Made after the results were seen (section 4), all sets

By forecast day. Share: of the predicted distance of KARST at the model's level, median [quartiles]; in brackets the data sets that have a day-0 distance.

| Set | Forecast day | Data sets | Day-0 distance, % of the predicted one | Default KARST | Day-0 distance alone | KARST at the model's level | The same, own start | First form | Second form | Third form | Neutral | True landscape |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | 11 | 120 (90) | 42 [2, 96] | 0.93 | 0.88 | 0.92 | 0.71 | 0.38 | 0.58 | 0.62 | 0.31 | 0.91 |
| Own landscapes | 26 | 120 (90) | 33 [1, 90] | 0.84 | 0.78 | 0.84 | 0.65 | 0.51 | 0.68 | 0.68 | 0.23 | 0.90 |
| Own landscapes | 70 | 120 (90) | 26 [0, 82] | 0.77 | 0.72 | 0.77 | 0.57 | 0.61 | 0.70 | 0.69 | 0.25 | 0.86 |
| Coupled landscapes | 11 | 168 (168) | 89 [60, 98] | 0.73 | 0.60 | 0.72 | 0.34 | 0.23 | 0.67 | 0.70 | 0.34 | 0.94 |
| Coupled landscapes | 26 | 168 (168) | 77 [44, 92] | 0.55 | 0.49 | 0.55 | 0.27 | 0.32 | 0.55 | 0.54 | 0.37 | 0.93 |
| Coupled landscapes | 70 | 166 (166) | 61 [30, 84] | 0.36 | 0.44 | 0.36 | 0.21 | 0.30 | 0.39 | 0.40 | 0.40 | 0.75 |
| Controls A | 11 | 24 (20) | 56 [4, 97] | 0.92 | 0.94 | 0.92 | 0.53 | 0.10 | 0.23 | 0.52 | 0.88 | 0.84 |
| Controls A | 26 | 24 (20) | 31 [2, 82] | 0.90 | 0.81 | 0.90 | 0.60 | 0.35 | 0.41 | 0.60 | 0.86 | 0.87 |
| Controls A | 70 | 24 (20) | 20 [1, 71] | 0.77 | 0.70 | 0.77 | 0.50 | 0.64 | 0.66 | 0.65 | 0.82 | 0.85 |
| Controls B | 11 | 26 (18) | 36 [0, 90] | 0.94 | 0.96 | 0.94 | 0.79 | 0.51 | 0.75 | 0.77 | 0.91 | 0.95 |
| Controls B | 26 | 26 (18) | 20 [0, 73] | 0.77 | 0.94 | 0.78 | 0.63 | 0.42 | 0.65 | 0.65 | 0.85 | 0.97 |
| Controls B | 70 | 26 (18) | 14 [0, 56] | 0.77 | 0.89 | 0.81 | 0.67 | 0.77 | 0.77 | 0.77 | 0.56 | 0.92 |

Differences of the signal, mean over the three days. The second form minus default KARST stands here with another resampling than in S, so its interval ends differ a little from those in the text:

| Set | Signal of | Minus | Units | Bases | Difference |
| --- | --- | --- | --- | --- | --- |
| Own landscapes | Day-0 distance alone | Default KARST | 360 | 12 | −0.054 [−0.124, −0.005] |
| Own landscapes | KARST at the model's level, own start | Default KARST | 360 | 12 | −0.203 [−0.323, −0.095] |
| Own landscapes | KARST at the model's level, own start | Neutral | 360 | 12 | +0.381 [+0.096, +0.760] |
| Own landscapes | First form | KARST at the model's level, own start | 360 | 12 | −0.141 [−0.304, −0.016] |
| Own landscapes | Second form | KARST at the model's level, own start | 360 | 12 | +0.010 [−0.205, +0.207] |
| Own landscapes | Third form | KARST at the model's level, own start | 360 | 12 | +0.022 [−0.183, +0.209] |
| Own landscapes | Second form | Day-0 distance alone | 360 | 12 | −0.140 [−0.335, +0.032] |
| Own landscapes | KARST at the model's level | Default KARST | 360 | 12 | 0.000 [−0.007, +0.008] |
| Own landscapes | Second form | Default KARST | 360 | 12 | −0.193 [−0.368, −0.050] |
| Coupled landscapes | Day-0 distance alone | Default KARST | 502 | 6 | −0.038 [−0.106, +0.046] |
| Coupled landscapes | KARST at the model's level, own start | Default KARST | 502 | 6 | −0.276 [−0.356, −0.194] |
| Coupled landscapes | KARST at the model's level, own start | Neutral | 502 | 6 | −0.097 [−0.230, +0.071] |
| Coupled landscapes | First form | KARST at the model's level, own start | 502 | 6 | +0.010 [−0.043, +0.057] |
| Coupled landscapes | Second form | KARST at the model's level, own start | 502 | 6 | +0.265 [+0.199, +0.334] |
| Coupled landscapes | Third form | KARST at the model's level, own start | 502 | 6 | +0.270 [+0.210, +0.335] |
| Coupled landscapes | Second form | Day-0 distance alone | 502 | 6 | +0.027 [−0.130, +0.149] |
| Coupled landscapes | KARST at the model's level | Default KARST | 502 | 6 | −0.006 [−0.018, +0.003] |
| Coupled landscapes | Second form | Default KARST | 502 | 6 | −0.011 [−0.092, +0.065] |
| Controls A | Day-0 distance alone | Default KARST | 72 | 6 | −0.048 [−0.257, +0.269] |
| Controls A | KARST at the model's level, own start | Default KARST | 72 | 6 | −0.319 [−0.662, −0.090] |
| Controls A | KARST at the model's level, own start | Neutral | 72 | 6 | −0.309 [−0.833, +0.198] |
| Controls A | First form | KARST at the model's level, own start | 72 | 6 | −0.180 [−0.346, −0.035] |
| Controls A | Second form | KARST at the model's level, own start | 72 | 6 | −0.112 [−0.406, +0.066] |
| Controls A | Third form | KARST at the model's level, own start | 72 | 6 | +0.047 [−0.354, +0.318] |
| Controls A | Second form | Day-0 distance alone | 72 | 6 | −0.384 [−1.103, +0.100] |
| Controls A | KARST at the model's level | Default KARST | 72 | 6 | +0.003 [−0.008, +0.045] |
| Controls A | Second form | Default KARST | 72 | 6 | −0.431 [−0.902, −0.135] |
| Controls B | Day-0 distance alone | Default KARST | 78 | 6 | +0.104 [−0.043, +0.286] |
| Controls B | KARST at the model's level, own start | Default KARST | 78 | 6 | −0.127 [−0.370, +0.005] |
| Controls B | KARST at the model's level, own start | Neutral | 78 | 6 | −0.076 [−0.229, +0.215] |
| Controls B | First form | KARST at the model's level, own start | 78 | 6 | −0.129 [−0.344, +0.054] |
| Controls B | Second form | KARST at the model's level, own start | 78 | 6 | +0.027 [−0.085, +0.176] |
| Controls B | Third form | KARST at the model's level, own start | 78 | 6 | +0.030 [−0.087, +0.212] |
| Controls B | Second form | Day-0 distance alone | 78 | 6 | −0.204 [−0.373, −0.031] |
| Controls B | KARST at the model's level | Default KARST | 78 | 6 | +0.019 [0.000, +0.045] |
| Controls B | Second form | Default KARST | 78 | 6 | −0.100 [−0.254, +0.028] |

## Appendix C. Hashes

| File | sha256 |
| --- | --- |
| `results_local/ua/ua_s2a_20261225/score/ua_manifest.tsv` | `390dccf5431ba6f8f6774fdfc26f3c37b786462f960fd0c9d21294b9cb61e27f` |
| `results_local/ua/ua_s2a_20261225/score/ua_ls.tsv` | `ee426ce25d9d1ab206112e5f2c08c848028eec4623f64de6d7eccbf1c5c4ca38` |
| `results_local/ua/ua_s2a_20261225/score/ua_diff.tsv` | `832d3371d10d58bbefac14af89d7fbfcb1fd4625bfdf82c432f3b027b6026a29` |
| `results_local/ua/ua_s2a_20261225/score/ua_fig2d.tsv` | `34e7ab8fcd1771872fe4585711465f93259c1e0263926dd51c113112dffb15d0` |
| `results_local/ua/ua_s2a_20261225/score/ua_fig2d_by_day.tsv` | `cfca5842270474a9a88e49b0e0bf8e665855b936d24c951c73861e5b7b09a050` |
| `results_local/ua/ua_s2a_20261225/score/ua_w1.tsv` | `39935e0550d4cdf5dff48919319e6d34d608e791a77f30a2ddd15bc946443235` |
| `results_local/ua/ua_s2a_20261225/score/ua_per_major.tsv` | `b3b87213bc715b647cd27abd11d2e729208070f9b529e88c9089f91b9e66c4aa` |
| `results_local/ua/ua_s2a_20261225/score/ua_start_share.tsv` | `f227a4206b0e636747a6566f6c864fb7c2d71b2a6e320cbee9c4fe602bca4d93` |
| `results_local/ua/ua_s2a_20261225/score/ua_lost.tsv` | `68fd0a8c2c313953624ce33f1f9ed663060c5f88b3374ce42dc43ffa30a396c0` |
| `results_local/ua/ua_s2a_20261225/score/ua_beside_design.tsv` | `77574a14f68a2c4a77adc9a8eea17387e7a562d003050951129107c9879e1711` |
| `results_local/ua/ua_s2a_20261225/score/ua_beside_bins.tsv` | `d1ad6712565d4f9aa8f51b4295330416d37dab4d2b41cc4a751de73a36923072` |
| `results_local/ua/ua_s2a_20261225/score/ua_guardrails.tsv` | `19d561e3ecf4990521ea6ed3496dc455225cae5417e131ee1c5a5fbbc4ce2638` |
| `results_local/ua/ua_s2a_20261225/score/ua_ladder.tsv` | `5bca03f75bff6388443f14d8a1bca6deeb4a79d5bdcd5cecbd1652d575641a2b` |
| `results_local/ua/ua_s2a_20261225/score/ua_v2_ls_w1.tsv` | `6cb06038ac340312f4d67c5f6ed0f6a304dab09f189f3b4c7031c506c40c52a5` |
| `results_local/ua/ua_s2a_20261225/score/ua_v3.tsv` | `f3a398707211336ab4c2af4f3d1e896061d16c1263ab950c894d4860f87d2f39` |
| `results_local/ua/ua_s2a_20261225/score/ua_counts.tsv` | `7d754730b57d0eecdc91cbc86816074205482a755c6f4930a395827da355eac8` |
| `results_local/ua/ua_s2a_20261225/score/ua_failures.tsv` | `19b707ed12089bd847b9e57f1dde939c593d5f4b9d89090a877333e7ef65e8cb` |
| `results_local/ua/ua_s2a_20261225/score/ua_levels.tsv` | `c12e94ae4b5f0c77c296fc6fbf6ab7af43eaa2072c553c1cdf3b1e0fe76d6097` |
| `results_local/ua/ua_s2a_20261225/score/kh/ua_kh.tsv` | `2f28fbe5651b200bf776fd85d88b245df4a82f9c759edbfe8a810d5ea7a2c91b` |
| `results_local/ua/ua_s2a_20261225/score/ua_sheet.txt` | `43d3d733c9cc19fd162c7fa11ca8b3477bc727ce3b71d1ba2dd38044834e5039` |
| `results_local/ua/ua_s2a_20261225/zsheet/ua_z_manifest.tsv` | `98bfa5e3b7f74d30baaf104e5e52e83c906123557d12c818c9a395312cf8b349` |
| `results_local/ua/ua_s2a_20261225/zsheet/ua_z_shares.tsv` | `f72fa044119c5195b80a7a93346d75afb0dfd7e26327f8346f58afd5b0866a9f` |
| `results_local/ua/ua_s2a_20261225/zsheet/ua_z_rules.tsv` | `4efbdb7542a0d3e6ec860eb9d12f01419d8ec62f7a847b70c5eec7ea652a189f` |
| `results_local/ua/ua_s2a_20261225/zsheet/ua_z_sd.tsv` | `d15899ea647e5a273b17b4b34183c2be307ce910486423b8ace5c76334742b00` |
| `results_local/ua/ua_s2a_20261225/zsheet/ua_z_data_sets.tsv` | `2731d572beefe36bae7d060bca19812e897f66a1f9533c4a72a9ea3ca666eb8c` |
| `results_local/ua/ua_s2a_20261225/zsheet/ua_z_sheet.txt` | `4ef7832d6d3f3d9783228a3c89ffdeaf4d91a59e28fa2cacb9567c33b203527f` |
| `results_local/ua/ua_s2a_20261225/V3/v3_summary.tsv` | `52b058dd78897ef59bf82c0824225e4d34814fb831fdea7e3b2f74b880973eee` |
| `results_local/ua/ua_s2a_20261225/x1_start_jump/x1_by_day.tsv` | `ac8637a932ce8f38d8efb3a250522f3b1f1a592fa347f326a8f5bbbf5fe2867c` |
| `results_local/ua/ua_s2a_20261225/x1_start_jump/x1_diff.tsv` | `591ea6090fc504d0e2324eae67e14e6b2254c29c02b4786a54de45f00986e515` |
| `results_local/ua/ua_s2a_20261225/x1_start_jump/x1_jump_share.tsv` | `46b59ade19881904b06674e0b8ab0682dde8efa93820cb1eb5227b4aeb5b827f` |
| `R/kn_ua_x1_jump_share.py` | `19ce25d2b9efa438607703c36202054c7a9648c288cb044104138468371cf702` |
| `log/UA_X1r.md` | `e49e684e5496c7913006b98c9b7b39492c2cf82156b8e03c363ced9b8a13dca6` |
| `log/UA_2A.8c.md` | `c5c436e2cc93b2e4904d2543f4966e8cc40dcdf42798f16bff9af8ad6ddcdab9` |
| `briefs/UA_2A.8r_corrections.md` | `b4fad1e01fb918c215f909c32f0711cef6b661f34a8fa2e445adca0e17fd1558` |
| `design/D_UA_STAGE2A_r3.md` | `df586068e4267932ecd15b15b14e3e08c75cecc41ec060f160d9c8e8ac277fb6` |
| `design/D_UA_STAGE1_r4.md` | `dd24d655bdb94aa684feead9ad224b9357474db0a9eb32f32b6d9bfb213646ad` |
| `briefs/UA_2A.8_report.md` | `d102b9af9329f1f0259abfac72ca70995c12f11340b08ba23fec0ed3a88acefc` |
| `briefs/UA_2A.8_facts.md` | `2342b8bf8c08c9de64bc0a8c6ede6fa6df08373bbc65a76ced2c30e53d546d90` |
| `briefs/UA_2A.6_formats.md` | `ad25162027331d5002310fe159409de73796ee3c00250a260f718d6963b460f5` |
| `R/kn_ua_s2a_report_fig.R` | `7bd8d7ae636cbd71cb1680fc1a4e1642b567e210d599624b0d22a9a9291c3599` |
| `R/kn_ua_s2a_report_tab_Ver2.R` | `2cc4ac5b082124bc4ad64851a45e1d7304e9ce13dbae7d974af909b7d3c23591` |
| `report/fig_UA_stage2A1/REP_text_Ver2.md` | `3a0ebf6af8f0cddbc2116e14a83c60e78d9320dcc249796b86d042ddf16c70ca` |
| `report/fig_UA_stage2A1/NOTE_text_Ver2.md` | `037b5f5dce28f3d17b996fb1a551ce6f0368ab9d05987d5dd05792962af8f993` |
| `report/fig_UA_stage2A1/fig1_two_directions.pdf` | `79f9cfaea12d448bbbc4cf95c665afa4666c690db7c43ddacffa41f9b081c8f2` |
| `report/fig_UA_stage2A1/fig1_two_directions.png` | `99b8cadceee8adb7755500134b2e3fa0b48d126743da31a26ff91ea3b590f0fc` |
| `report/fig_UA_stage2A1/fig2_selection_by_day.pdf` | `8b266c2ced32c5571cf9ee69e5caa5dde41ea88c927a74445c16ad9d3f7a9999` |
| `report/fig_UA_stage2A1/fig2_selection_by_day.png` | `b703568e95c1a998361967e5f7483844c016179c08204d0dbf0909f3fcd7f1d0` |
| `report/fig_UA_stage2A1/fig3_score_by_horizon.pdf` | `490bd850759b7a28b53fafbb504bcd6696adcec5e6dfb5bec0310c2699a01c0c` |
| `report/fig_UA_stage2A1/fig3_score_by_horizon.png` | `a7f42541cc1950e6c212e8d195f4587171c890518f8abcee02d56c897f94018c` |
