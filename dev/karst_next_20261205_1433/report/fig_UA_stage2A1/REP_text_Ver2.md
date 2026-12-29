# KARST's forecast at the model's own growth level, and with every starting cell

For Tao. Line UA, stage 2A-1. Author: agent `UA_2A.8`, 26 December 2026, who wrote none of the code, the scoring or the recomputation. Development simulations only; no real data. The numbers from the score tables were put in by script; sources stand under each table and in section 12.

Version 2, against version 1: section 4 is filled (a reading made after the results were seen); the measure is named wherever a forecast is called better or worse; some wording and one column label are corrected. No number of version 1 changed.

## First page

**The growth level (your decision 3 at stop G1).** The growth level is the mean division rate. Default KARST takes the level at which the population grows 40-fold over the training interval. "KARST at the model's own growth level" takes the level of its own fit, which assumes one division per day as baseline. The map is the same otherwise.

{{T_level_first}}

*Log score, nat per cell; above 0 = the first forecast is better. Medians over bases; [ ]: 95% interval. Base: one simulated base landscape. Controls A and B: own landscapes without a driver event, two backgrounds. Source: S `ua_diff.tsv`, `ua_counts.tsv`.*

- The change **raises the log score in all four sets**. By the medians that is, on the main sets, about {{part("own","K0m","K0")}}% (own) and {{part("cpl","K0m","K0")}}% (coupled) of the way from default KARST to the true landscape. On the own landscapes the word is "ahead": the gain is shown, but its size is just short of the 10% line.
- **Most of the gap is left.** On the log score, KARST at the model's level is worse than neutral (all karyotypes equally fit, true level) on the coupled landscapes; on the own ones the order is not known.

**Does it help to let every starting cell take part?** On KARST's map only {{v1(SS,"own","K0",0,k=100)}} % (own) and {{v1(SS,"cpl","K0",0,k=100)}} % (coupled) of the starting cells have a place; the others are dropped from the forecast. Three forms put them back. They differ in the value given to a starting karyotype that is off the map:

- **First form:** one constant, the cell-weighted mean value of the starting cells on the map.
- **Second form:** the fit's own value where the fit has one; one common observed level for all karyotypes that the fit left out.
- **Third form:** as the second, but the karyotypes left out get different values, from KARST's own trend by chromosome copy number.

**Two measures point in different directions.** The **log score** asks how probable the true cells are under the forecast. The **selection signal** (Fig. 2d) asks something else: over the data sets, does the forecast move far from the starting population where the true population moves far? It is a rank correlation of the two distances (Wasserstein distance on chromosome copy numbers); 1 = same order.

{{T_forms_first}}

*All at the model's level. "Line": the selection signal may lie at most 0.03 below that of default KARST (point value). Source: S `ua_diff.tsv`, `ua_fig2d.tsv`, `ua_guardrails.tsv`.*

- **Log score:** all three forms are better than KARST at the model's level, on both main sets.
- **Selection signal:** on the own landscapes all three forms lose, and each interval lies wholly below the line. On the coupled ones the first form loses too. For the second and third form there, a loss is not shown, and not excluded.
- **By forecast day** the loss on the own landscapes is largest on day 11 and smallest on day 70 (section 3).

Neither measure is the truth about a forecast; they ask different things. Why the signal falls is not known from these tables; section 4 has one more reading on it.

**Where the ladder ends: KARST at the model's own growth level, without any of the three forms.** Each form met the score condition and was stopped by the selection signal. On the log score, this configuration is not shown to be better than neutral in any of the four sets. On the selection signal it is above neutral on both main sets (own {{R("own","K0m","N")}}, coupled {{R("cpl","K0m","N")}}); in the controls that is not known.

**Guardrails.** KARST at the model's level breaks none. The forms break only the guardrails on the selection signal. None was unreadable.

**What could turn a conclusion**

- **The weight of one guardrail.** The spec wants every guardrail to hold on both main sets. On the coupled landscapes alone, the second and the third form hold all of theirs.
- **One guardrail state hangs on the resampling.** On the coupled landscapes, the selection signal of KARST at the model's level is above neutral by {{R("cpl","K0m","N")}}. With other resampling draws this state changed. If it counted as broken, KARST at the model's level would break a guardrail alone, and by the spec no form could move up on the ladder's word. The ladder would end at the same place, and you would decide.
- **A second reading of the selection signal (made after the results were seen; section 4).** Default KARST begins without the starting cells off its map. On the own landscapes the distance this makes at day 0, before any forecast, has nearly the signal of default KARST by itself: {{XR("own","jump_alone",11)}}, {{XR("own","jump_alone",26)}} and {{XR("own","jump_alone",70)}} on days 11, 26 and 70, against {{XR("own","K0",11)}}, {{XR("own","K0",26)}} and {{XR("own","K0",70)}}. Measured from its own start, KARST at the model's level has a lower signal than default KARST ({{XD("own","own","K0")}}). The second and third form are then not shown to differ from it; the first is lower. This compares two rankings and splits nothing into parts; KARST at the model's level and the forms begin with different cells, so their difference holds the starting cells too. It decides nothing, and the rule stands.
- **Better than neutral on the log score, on the own landscapes, is fragile.** In the simulation the forms score above neutral ({{D("own","F1a-m","N")}}, {{D("own","F1b-m","N")}}, {{D("own","F1c-m","N")}}). With the calculation of expected cell numbers the intervals just reach 0: not known.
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

{{T_levels}}

*Medians over bases, per design; the range is over the three depths (numbers of cells per time point). 1 = right. Bases per design: from the least to the most; a design with fewer than 6 is shown, not read. Source: S `ua_levels.tsv`.*

- Default KARST's level is too low in every design, and falls with the training interval. The model's level changes with it by a much smaller factor. It is too low on the coupled landscapes, on both sides of 1 on the own ones, and too high in the controls.
- At default KARST's level, 29% to 100% of the map values are 0 or less after 70 days, by set and depth; after 26 days it differs much by set and depth. The engine lets such karyotypes stand still. At the model's level this cannot happen.
- **To know:** at the model's level a large share of the starting cells divides more than once per day. There the engine warns that its time step may be too large. What this does to the forecasts was not measured.

**Neutral at three levels.** All values are equal, so any difference is the level alone (propagator):

{{T_neutral3}}

*Source: S `ua_diff.tsv`, `engine` det.*

On the log score, on both main sets, a neutral forecast at the model's level is as good as one at the true level, within the 10% margin. At default KARST's level it is worse on the coupled landscapes; on the own ones that is not known.

## 3. The ladder, step by step

{{T_ladder}}

*Log score of the simulation. Source: S `ua_ladder.tsv`, `ua_diff.tsv`, `ua_guardrails.tsv`.*

The level is taken for consistency, not for its score; only "worse" on the log score on both sets would have stopped it. A form moves up if, on the log score, it is "better" on one main set and at least "ahead" on the other, and every guardrail holds. A form that fails is skipped and the next is tested. No row is shown without a decision.

**The guardrails, against default KARST or neutral**

{{T_guard}}

*Frequent karyotypes: those KARST's fit treats as majors, with starting cells. Source: S `ua_guardrails.tsv`; intervals: figure 1 and section 5.*

Against KARST at the model's level instead of default KARST, the selection signal of the forms reads the same: {{R("own","F1a-m","K0m")}}, {{R("own","F1b-m","K0m")}} and {{R("own","F1c-m","K0m")}} on the own landscapes, {{R("cpl","F1a-m","K0m")}}, {{R("cpl","F1b-m","K0m")}} and {{R("cpl","F1c-m","K0m")}} on the coupled ones.

![Figure 1](fig_UA_stage2A1/fig1_two_directions.png)

*Figure 1. Dashed: the line of the guardrail, 0.03 below default KARST. Some intervals are smaller than the marks. Source: S `ua_diff.tsv`, `ua_fig2d.tsv`, `engine` abm5, `ref` K0.*

**The selection signal itself, by forecast day** (the tables hold no interval by day)

{{T_days}}

*Source: S `ua_fig2d_by_day.tsv`, `rho_a`, `rho_b`.*

![Figure 2](fig_UA_stage2A1/fig2_selection_by_day.png)

*Figure 2. KARST at the model's level is not drawn: it differs from default KARST by less than 0.01 on every day. Source: as the table.*

- **Own landscapes, against default KARST:** the first form changes the signal by {{rhod("own","F1a-m",11)}}, {{rhod("own","F1a-m",26)}} and {{rhod("own","F1a-m",70)}} on days 11, 26 and 70; the second by {{rhod("own","F1b-m",11)}}, {{rhod("own","F1b-m",26)}} and {{rhod("own","F1b-m",70)}}; the third by {{rhod("own","F1c-m",11)}}, {{rhod("own","F1c-m",26)}} and {{rhod("own","F1c-m",70)}}.
- **Coupled landscapes:** the first form by {{rhod("cpl","F1a-m",11)}}, {{rhod("cpl","F1a-m",26)}} and {{rhod("cpl","F1a-m",70)}}; the second by {{rhod("cpl","F1b-m",11)}}, {{rhod("cpl","F1b-m",26)}} and {{rhod("cpl","F1b-m",70)}}; the third by {{rhod("cpl","F1c-m",11)}}, {{rhod("cpl","F1c-m",26)}} and {{rhod("cpl","F1c-m",70)}}.
- On the own landscapes default KARST's signal is not shown to differ from that of the true landscape (true minus default {{R("own","T","K0")}}). On the coupled ones it is lower (true minus default {{R("cpl","T","K0")}}).
- The log score has no table by forecast day. The nearest reading is forecast day over training interval (section 6).

## 4. Made after the results were seen

**The question.** Default KARST's forecast begins without the starting cells that are off its map. Leaving them out is itself a distance from the starting population, there at day 0, before any forecast. How large is it, and how strong a selection signal does it carry alone?

{{T_x}}

*Days: the signal, no interval. "Difference": mean over the three days, with interval. "Day-0 distance": from all starting cells to those with a place on KARST's map. "Own start": distance from the cells the forecast begins with. The forms begin with all starting cells, so their distance is from their own start already. Its share: of the predicted distance of KARST at the model's level, which begins with the same cells as default KARST; median [quartiles] over data sets. Source: X `x1_by_day.tsv`, `x1_diff.tsv`, `x1_jump_share.tsv`; the forms minus default KARST: S `ua_fig2d.tsv`. Controls: appendix B11.*

- **Size.** {{XS("own")$n_with_jump}} of {{XS("own")$n_units}} own and all {{XS("cpl")$n_units}} coupled data sets have such a distance. Its share of the predicted distance falls with the forecast day, by the median, and varies widely between data sets.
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

{{T_arms}}

*First to third form: all starting cells take part, at the model's level. Wasserstein distance: forecast to true population. Error at frequent karyotypes: mean absolute error of their cell shares, median over bases, no interval in the tables. Source: S `ua_diff.tsv`, `ua_fig2d.tsv`, `ua_w1.tsv`, `ua_per_major.tsv`.*

- **On the log score, every forecast is behind the true landscape in every set.** On the selection signal the true landscape is above default KARST on the coupled landscapes; on the own ones and in the controls that is not known.
- **Controls.** On the log score all three forms are better than KARST at the model's level there too. Their selection signal lies below that of default KARST in controls A, with the whole interval; in controls B that is not known. No guardrail reads the signal in the controls.
- **Error at frequent karyotypes.** On the main sets it is lower than default KARST's for the forms, by the point value. **In controls B it is higher for the second and third form,** {{pmr("B","F1b-m")}} and {{pmr("B","F1c-m")}} times. This guardrail is read on the main sets only.
- **Wasserstein distance.** On the main sets the point values of the forms are a little below default KARST's. The tables hold no interval for the difference: not known.
- **The forms at default KARST's level** were scored beside (appendix B1). Against KARST at the model's level, on the log score, they are "better" on the coupled landscapes and "not decided" on the own ones. The first of them is the repair of the gap report.

## 6. By design and by forecast horizon

The tables have **no reading by missegregation rate**.

![Figure 3](fig_UA_stage2A1/fig3_score_by_horizon.png)

*Figure 3. "Above 3" is day 70 after an 11-day interval only. Some intervals are smaller than the marks. Source: S `ua_beside_bins.tsv`.*

On both main sets the gain of the forms in log score is largest, by the point value, where the forecast day lies below the training interval. It is smallest above 3; on the coupled landscapes there is almost nothing left there (third form {{ci(one(BB,set=SET[["cpl"]],engine="abm5",arm="F1c-m",bin="above3")$value, one(BB,set=SET[["cpl"]],engine="abm5",arm="F1c-m",bin="above3")$lo, one(BB,set=SET[["cpl"]],engine="abm5",arm="F1c-m",bin="above3")$hi)}}).

**Log score minus default KARST, by training interval and depth:** KARST at the model's level; the three forms, from the lowest to the highest (bases)

{{T_design}}

*Medians over bases. Depth 1 to 3: the three numbers of cells per time point. No word is set here. Fewer than 6 bases: not read. Intervals: appendix B6. Source: S `ua_beside_design.tsv`.*

## 7. Error of the relative values

**What the number is.** Take the karyotypes that a map and the true population share. Let selection alone act until the forecast day. The number says how far wrong relative values push the shares away from the true ones; 0 = no error. The table gives its **ratio to the same number for equal values on the same map: below 1 means closer to the truth than equal values.**

{{T_kh}}

*Medians over bases; the tables hold no interval for a ratio. "Values the engine uses": a value below zero acts as zero. Units with fewer than two shared karyotypes are left out; the added karyotypes are read on fewer units still. The added karyotypes under the first form have one value, so their ratio is 1 by construction. Source: S `kh/ua_kh.tsv`.*

- **Own landscapes:** values below zero that act as zero make default KARST's error larger, by the point value on all three days. At the model's level this loss is gone. On the coupled landscapes it is hardly there.
- **The forms change no value on KARST's map.** On the common karyotypes the error is that of KARST at the model's level.
- **Added karyotypes:** on the two main sets, by forecast day, the values of the second and third form are, by the point value, 0.88 to 1.15 times as far from the truth as equal values: closer in some rows, further away in others. In the controls it is 0.77 to 1.25 times by day.
- **What is left is large in numbers.** On day 70 the error at the model's level is {{ci(kh("own","K0m","day70")$Kh, kh("own","K0m","day70")$Kh_lo, kh("own","K0m","day70")$Kh_hi, 1, FALSE)}} nat on own landscapes (equal values: {{num(kh("own","K0m","day70")$Kh_eq,1)}}) and {{ci(kh("cpl","K0m","day70")$Kh, kh("cpl","K0m","day70")$Kh_lo, kh("cpl","K0m","day70")$Kh_hi, 1, FALSE)}} on coupled ones ({{num(kh("cpl","K0m","day70")$Kh_eq,1)}}). The plan sets no line for "large" or "small".

## 8. The check sheet for shrinkage

Shrinkage would pull uncertain values towards the mean of the starting cells. Each value gets a weight from its distance to that mean and its standard deviation. Weight 0 = set to the mean; 0.9 or more = nearly untouched. No forecast was made for the sheet.

**Share with weight 0 / between / 0.9 or more, %**

{{T_sheet}}

*Medians over bases, so three numbers need not add up to 100. Values at the model's level, off the map those of the second form. Standard deviation with the floor for the error per division (the primary setting). Source: Z `ua_z_shares.tsv`.*

- **By the spec's rule shrinkage is tested in stage 2A-2.** It would move much of the map: "no effect" does not hold on either main set.
- **No kind of karyotype is set to the mean beforehand.** That needs at least 95% of its karyotypes at weight 0 on both main sets.
- **The two main sets differ on the karyotypes that the fit left out:** {{num(100*zs("cpl","dropped")$node_w0,0)}}% have weight 0 on the coupled landscapes, {{num(100*zs("own","dropped")$node_w0,0)}}% on the own ones. For this case the spec says: tell both, and run shrinkage with its weights.
- The rule gives the same answers with the model's own standard deviation. *(Z `ua_z_rules.tsv`.)*
- **To know:** the sheet covers all starting cells. KARST at the model's level has no value for karyotypes off its map, so shrinkage on that base cannot touch them.
- **Known mismatch:** the standard deviation belongs to the distance from the mean of the frequent karyotypes, not of the starting cells. The spread of that distance stands beside the model's own standard deviation in appendix B9.

## 9. The propagator of expected cell numbers

**Does it give the same sign as the simulation?** Yes, in all eight comparisons (the sign check: passed).

{{T_v3}}

*Source: S `ua_v3.tsv`; the same in `V3/v3_summary.tsv`.*

- **Rules and convergence** passed before the main run: 5 of 5 toy maps; a second program agrees in 24 of 24 rows; closer to the mean of 20 runs than to the mean of 5 in 39 of 40 data sets on both maps (line: 30); largest median ratio of the two distances 0.52 (line: 0.65).
- **The same count on scores, beside and without a line.** Data sets where the mean of 20 runs is nearer to the propagator than the mean of 5, day by day: log score {{v2("K0","log score","days")}} (default KARST) and {{v2("K0m","log score","days")}} (model's level); Wasserstein distance {{v2("K0","W1","days")}} and {{v2("K0m","W1","days")}}. On the mean over the days: {{v2("K0","log score","mean")}}, {{v2("K0m","log score","mean")}}; {{v2("K0","W1","mean")}}, {{v2("K0m","W1","mean")}}. *(S `ua_v2_ls_w1.tsv`.)*
- **What it may do in stage 2A-2, by spec and plan:** test shrinkage and its sensitivity settings first, test the posterior draws, and trigger the 20-run simulations. It does not decide the ladder: shrinkage is judged on the 5-run simulation, posterior draws on the 20-run one.
- **What it cannot show:** rare lineages. It lets a thousandth of a cell grow. By day 70 it loses {{v1(LO |> subset(horizon==70),"own","K0m",1,"det",100)}} % (own) and {{v1(LO |> subset(horizon==70),"cpl","K0m",1,"det",100)}} % (coupled) of the daughter cells to karyotypes off the map of KARST at the model's level. *(S `ua_lost.tsv`.)*

## 10. Data, losses, checks, compute

- **Data sets:** {{nds("own")}} own, {{nds("cpl")}} coupled, {{nds("A")}} and {{nds("B")}} controls. Two coupled data sets have no valid truth on day 70, so there are {{units("cpl")}} units of data set and day.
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

{{B_diff("abm5")}}

### B2. Log score differences, propagator

{{B_diff("det")}}

### B3. Selection signal

Against default KARST, neutral and, for the forms, KARST at the model's level. By day: the signal of the forecast; its difference to the other.

**Simulation**

{{B_fig("abm5")}}

**Propagator**

{{B_fig("det")}}

### B4. Log score, Wasserstein distance, starting cells that take part

**Simulation**

{{B_one("abm5")}}

**Propagator**

{{B_one("det")}}

### B5. Error at frequent karyotypes

**Simulation**

{{B_pm("abm5")}}

**Propagator**

{{B_pm("det")}}

### B6. Log score differences by design

**Simulation**

{{B_des("abm5")}}

**Propagator**

{{B_des("det")}}

### B7. Log score minus default KARST, by forecast day over training interval

**Simulation**

{{B_bin("abm5")}}

**Propagator**

{{B_bin("det")}}

### B8. The growth level by design; failures; daughter cells lost off the map

{{B_lev}}

Forecasts that could not be made:

{{B_fail}}

Daughter cells lost off the map, propagator:

{{B_lost}}

### B9. The check sheet

Share with weight 0 / between / 0.9 or more, %. Bases: with starting cells; with a karyotype.

{{B_z}}

Spread of the distance to the mean of the starting cells over the 50 draws, beside the model's own standard deviation (per day). The primary setting uses the one with the floor, which is not in this table:

{{B_zd}}

### B10. Error of the relative values

Each cell: error with interval, nat; error of equal values; ratio; units read / units with fewer than two shared karyotypes. Simulation where the forecast has it, else propagator.

**Map values**

{{B_kh("map")}}

**Values the engine uses**

{{B_kh("clamp")}}

### B11. Made after the results were seen (section 4), all sets

By forecast day. Share: of the predicted distance of KARST at the model's level, median [quartiles]; in brackets the data sets that have a day-0 distance.

{{B_x_day}}

Differences of the signal, mean over the three days. The second form minus default KARST stands here with another resampling than in S, so its interval ends differ a little from those in the text:

{{B_x_diff}}

## Appendix C. Hashes

{{C_hash()}}
