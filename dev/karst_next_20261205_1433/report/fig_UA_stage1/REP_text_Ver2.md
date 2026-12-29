# How much of default KARST's deficit is the growth level, and where does the landscape error sit?

For Tao. Line UA, stage 1, supplement to `report/REP_L2d_gap_Ver2.md` ("the gap report"). Author: agent `UA_1.7s`, 25 December 2026, who wrote none of the code, the scoring or the recomputation. Version 2: general sentences corrected after the number check; no number in a table changed. Development simulations only; no real data. Every number from the score tables was put in by script; the sources of this page stand in section 9.

## First page

**What was asked.** The gap report found that default KARST loses much of its forecast because karyotypes are missing from its map: most of the gap on coupled landscapes, about half on own ones. A neutral forecast (all karyotypes equally fit) scores higher than default KARST. Three things were left open. Does neutral win only because it is given the true growth level? Does the repair of the start help where KARST's map holds no starting cell at all? And in which karyotypes does the error of the landscape sit?

"**Growth level**", or level, means the mean division rate. It sets how many divisions, and so how much missegregation, happen in a forecast. **Neutral** gets the true level; KARST uses its own.

**(a) How much of neutral's lead over default KARST comes from the level alone?** Over all forecast days, about a fifth on the coupled landscapes and less than a tenth on the own ones. In all four sets the largest part, by its point value, is the karyotypes missing from the map. KARST's level is far below the true one, the more so the longer the training interval: {{V("ratio","pilot_own_pool3|p2:int11","median","u2")}} of it at 11 days and {{V("ratio","pilot_own_pool3|p2:int70","median","u2")}} at 70 days on own landscapes, {{V("ratio","pilot_cpl_old15|p2:int11","median","u2")}} and {{V("ratio","pilot_cpl_old15|p2:int70","median","u2")}} on coupled ones.

{{T_first()}}

*Lead: score of neutral minus score of default KARST, mean over bases, nat per cell. Base: one simulated base landscape. [ ]: 95% interval. The three parts add up to 100%. A part below 0% favours KARST. Controls A and B: own landscapes without a driver event, two backgrounds. Pilot set: the data sets drawn for this test.*

On the own landscapes the sign of the level part is not known: {{IV("part2","pilot_own_pool3|p2:main","mean_level","s3")}} nat per cell. For controls B the share is not known; that is no evidence of no effect.

**(b) Where KARST's map holds no starting cell,** default KARST gives no forecast. The repaired forecast exists there, but it is **below neutral**. Repair minus neutral: {{IV("part3","edge_own|Kedge-N","median","s3")}} on own landscapes ({{V("part3","edge_own|Kedge-N","n_bases")}} bases) and {{IV("part3","edge_cpl|Kedge-N","median","s3")}} on coupled ones ({{V("part3","edge_cpl|Kedge-N","n_bases")}} bases).

**(c) The coupled landscapes read together** (15 old bases, five strengths): **{{V("split","main","word")}}**, {{IV("split","main","share_ab","p1")}} % of the gap to the true landscape. The repair is **{{V("comp","main|Kfill-K","word")}}** than default KARST ({{IV("comp","main|Kfill-K","D","s3")}}) and still **{{V("comp","main|Kfill-N","word")}}** neutral ({{IV("comp","main|Kfill-N","D","s3")}}). The own landscapes read "both, not separated" in the gap report. So the two sets that count at the next stop (gate G1) differ.

**(d) Where the landscape error sits** (fit with the true missegregation rate; medians over bases):

1. **Observed karyotypes that the fit leaves out** hold {{IV("i1","own_pool3|counted|bench|oracle|lit1-3|share_sqerr","median","p0")}} % (own) and {{IV("i1","cpl_old15|counted|bench|oracle|lit2|share_sqerr","median","p0")}} % (coupled) of the squared error among karyotypes with cells, but only {{IV("i1","own_pool3|allnodes|bench|oracle|lit1-3|share_sqerr","median","p1")}} % and {{IV("i1","cpl_old15|allnodes|bench|oracle|lit2|share_sqerr","median","p1")}} % of the squared error over all karyotypes scored.
2. **Of the starting cells off KARST's map,** {{IV("i2","own_pool3|all|bench|oracle|lit1-3|share_dropped_of_off_map","median","p0")}} % (own) and {{IV("i2","cpl_old15|all|bench|oracle|lit2|share_dropped_of_off_map","median","p0")}} % (coupled) sit on such left-out karyotypes.
3. **Opposite an event, on the side without cells,** the fit is wrongly low in {{IV("i3","own_pool3|event|study|oracle|lit1-3|wrongly_low","median","p0")}} % of the cases (own). That is a wide interval, and the rates differ (see below). How often the sign is wrong there, and anything on coupled landscapes, is not known: there was no case to count.
4. **Frequent karyotypes that were absent at the first time point** carry {{IV("i4","own_pool3|all|study|oracle|lit1-3|size_share_abs","median","p1")}} % (own) and {{IV("i4","cpl_old15|all|study|oracle|lit2|size_share_abs","median","p1")}} % (coupled) of the size of all large steps. On own landscapes, over the three rates together, the large steps at them are recovered to a larger share than the others, not to a smaller one; on coupled ones a difference is not known.
5. **Steps to karyotypes without a training cell** hold {{V("i5","own_pool3|far0|study|oracle|lit1-3|share_of_small_sqerr","median","p0")}}% (own) and {{V("i5","cpl_old15|far0|study|oracle|lit2|share_of_small_sqerr","median","p0")}}% (coupled) of the squared error of small steps. Of large steps to them {{IV("i5","own_pool3|far0|study|oracle|lit1-3|r_large","median","p0")}} % (own) and {{IV("i5","cpl_old15|far0|study|oracle|lit2|r_large","median","p0")}} % (coupled) of the size is recovered.
6. **From a frequent karyotype to its neighbours without cells** the fit has no common direction of error: too high on the coupled landscapes, too low on own ones at the highest rate after 26 and 70 days; in the other own readings mostly not known.

**Where a set's reading does not hold** (by day, rate or design; the numbers here have no word of their own unless one is quoted)

- **(a), by day.** Coupled landscapes, day 70: the level part is not known, {{IV("part2","pilot_cpl_old15|p2:day70","mean_level","s3")}} nat per cell, {{IV("part2","pilot_cpl_old15|p2:day70","share_level","p1")}} % of the lead. Own landscapes, day 11: {{IV("part2","pilot_own_pool3|p2:day11","share_level","p1")}} % of the lead, so "less than a tenth" is not shown there.
- **(c), by day and rate.** Coupled landscapes, day 70: "{{V("split","day70","word")}}", reach {{IV("split","day70","share_ab","p1")}} % (the interval ends just below 50%), and the repair against default KARST is only "ahead, size open", {{IV("comp","day70|Kfill-K","D","s3")}}. Own landscapes in the gap report: "mainly values" at rate 1.1e-4, "mainly reach" at 2.2e-3 and on day 11.
- **(c), by design, for example:** repair minus neutral. Depth 1 to 3 = the three numbers of cells per time point. Coupled landscapes, 11-day interval, depth 3: {{IV("des","cpl_old15|p5:design:T2-i1-d3|Kfill-N","median","s3")}}, though the set is below. Own landscapes, depth 1: {{IV("des","own_pool3|p5:design:T2-i1-d1|Kfill-N","median","s3")}} at the 11-day and {{IV("des","own_pool3|p5:design:T2-i2-d1|Kfill-N","median","s3")}} at the 26-day interval, though the set is "not shown to differ"; at depth 3 the interval lies above 0 at all three training intervals (section 5.1). For (b) the tables have no reading by day, rate or design.
- **(d) 1 and 3, own landscapes by rate.** 1: at 1.1e-4 the share is {{IV("i1","own_pool3|counted|bench|oracle|lit1|share_sqerr","median","p0")}} %. 3: the medians for 1.1e-4, 4.9e-4 and 2.2e-3 are {{V("i3","own_pool3|event|study|oracle|lit1|wrongly_low","median","p0")}}, {{V("i3","own_pool3|event|study|oracle|lit2|wrongly_low","median","p0")}} and {{V("i3","own_pool3|event|study|oracle|lit3|wrongly_low","median","p0")}} %, from 5, 4 and 2 bases: not read.
- **(d) 4.** Own landscapes at 1.1e-4: the late karyotypes carry {{IV("i4","own_pool3|all|study|oracle|lit1|size_share_abs","median","p1")}} % of the size, and a difference in recovery (others minus these) is not known, {{IV("i4","own_pool3|all|study|oracle|lit1|deficit_other_minus_risen","median","s3")}}; nor is it at the lowest rate, {{IV("i4","own_pool3|all|study|both|r1|deficit_other_minus_risen","median","s3")}}. Coupled landscapes, without the event partners chosen with the truth: {{IV("i4","cpl_old15|all|bench|oracle|lit2|deficit_other_minus_risen","median","s3")}}, a larger share here too.
- **(d) 5, own landscapes by rate.** Over the three rates together the small steps are further from the truth than assuming no step ({{IV("i5","own_pool3|far0|study|oracle|lit1-3|r_small","median","u2")}} times its error). At 1.1e-4 this is not shown ({{IV("i5","own_pool3|far0|study|oracle|lit1|r_small","median","u2")}}). With the default rate no part of the large steps is shown to be recovered over the rates together, but at 1.1e-4 it is {{IV("i5","own_pool3|far0|study|default|lit1|r_large","median","p0")}} %, and at the lowest rate, where the two fits are one, {{IV("i5","own_pool3|far0|study|both|r1|r_large","median","p0")}} %.

**(e) What could turn a conclusion**

- **Few bases.** The pilot sets hold 12, 6, 6 and 6; the least that can be read is 6. One base less, and three of the four are not read.
- **The own landscapes are close to the line, and incomplete.** The interval of the level share ends at {{fmt1(row1("part2","pilot_own_pool3|p2:main")$share_level_hi,"p1")}}%, the line is 10%, and neutral's lead itself starts at only {{fmt1(row1("part2","pilot_own_pool3|p2:main")$gap_lo,"u3")}}. In 7 of the 120 data sets KARST's level is not above 0 and no forecast at that level exists. They are not in the answer. Where they would move it is not known.
- **Only data sets with a default forecast** are in (a) and (c).
- **The order of the parts is fixed:** level first, then missing karyotypes, then values. Another order was not computed, and in the gap report the order mattered.
- **All data have been used in development.** This is a diagnosis, not a confirmation.

## 1. How to read the numbers

- **S** is the folder of the score tables (section 9); **the spec** is `design/D_UA_STAGE1_r4.md`.
- **Sign:** scores are log scores in nat per cell; a higher score is a better forecast. "X minus Y" above 0 means that X scores higher. A part of a lead or of a gap above 0 means default KARST loses that much.
- **Interval:** 95%, from 10,000 resamples of whole bases. Fewer than 6 bases: no interval, and the result is not read.
- **Shares** rest on means over bases, so they add up; comparisons rest on medians over bases.
- **Words of the level:** "above 10%" and "below 10%" need the whole interval of the share on that side. All other words are those of the gap report.
- **"Not separated", "not shown to differ", "not decided" and "not read" mean: not known.** They never mean that there is no effect.
- A table without a word is a description. No rule was set for it before the scoring.

## 2. Neutral's lead over default KARST, in three parts

Two forecasts were added between neutral and default KARST. **Equal fitness at KARST's level** differs from neutral only in the level. **The same on KARST's map** also drops the karyotypes that KARST's map does not hold. What is left up to default KARST is the relative fitness values.

![Figure 1](fig_UA_stage1/fig1_level_part.png)

*Figure 1. Some intervals are smaller than the marks. Source: S `forecast/ua_part2.tsv`, p2:main, columns `mean_*` with `_lo`, `_hi`, `gap_lo`, `gap_hi`.*

By training interval and by forecast day (nat per cell; no word). By missegregation rate the tables have no reading.

{{T_p2nat(c("pilot_own_pool3","pilot_cpl_old15"), c("p2:int11","p2:int26","p2:int70","p2:day11","p2:day26","p2:day70"))}}

*Source: S `forecast/ua_part2.tsv`, columns `mean_*`. Controls: appendix B.*

- **Coupled landscapes:** the level part is above 0 at each training interval and on days 11 and 26. At day 70 it is not known.
- **Own landscapes:** in five of the six rows the interval of the level part holds 0. At day 70 it lies below 0: there the neutral forecast scores higher with KARST's level than with the true one. On day 11 the level share is {{IV("part2","pilot_own_pool3|p2:day11","share_level","p1")}} %; "below 10%" is shown for all days together only.
- **Relative values, coupled landscapes:** over all days the part is {{IV("part2","pilot_cpl_old15|p2:main","mean_values","s3")}}, a small advantage for KARST's values at KARST's own level; at the 70-day interval and on day 70 it is not known. The gap report compared them at the true level and read "no difference".

**KARST's level against the true one.** KARST's level is far below the true one in every set, and the lower, the longer the training interval. The plan expected this: for the forecast KARST works its level out from the length of the interval. Ratio, 1 = right:

{{T_ratio()}}

*Median over bases of KARST's mean level divided by the true mean level of the starting cells. Bases: for 11, 26, 70 days. Data sets whose level is not above 0 are in this table. Source: S `forecast/ua_part2_g0_over_f0.tsv`; means in appendix B.*

Over all days, a level that is this wrong costs more than a tenth of the lead on the coupled landscapes and on controls A. On the own landscapes it costs less than a tenth, as far as the pilot data sets show. On controls B it is not known; there, on day 70, the relative values are the largest part by the point value (appendix B1).

## 3. Data sets whose map holds no starting cell

Here the repair adds all starting cells at the mean fitness of the well-counted karyotypes on KARST's map (10 or more training cells). It uses the fit and the counts only.

{{T_part3()}}

*Medians over bases, nat per cell. Source: S `forecast/ua_part3.tsv`, `ua_part3_counts.tsv`.*

The repair makes a forecast possible, but in both groups it is below the plain neutral forecast. Neutral knows the true level, which a user does not. How much of the difference is the level was not computed here. There is no default forecast to compare with, so nothing is said about "better than default". The groups hold 12 own and 102 coupled data sets.

## 4. The coupled landscapes read together

The gap here is the one of the gap report: forecast from the true landscape minus default KARST. Reach = starting cells lost + cells lost on the way.

{{T_split(RD[1:4])}}

*Source: S `forecast/ua_coupled_old15_split.tsv`; last row `ua_coupled_old15_equal_levels.tsv` (all {{V("equal","main","n_bases_all_five_levels")}} bases have all five strengths).*

{{T_comp(RD[1:4])}}

*Medians over bases, nat per cell. Source: S `forecast/ua_coupled_old15_compare.tsv`, columns `D`, `lo`, `hi`, `gamma`, `word`.*

- Equal weight for each strength moves the share of reach by less than two points.
- The word is the same on days 11 and 26, with and without an event, and for KARST's simulator alone (appendix B2). alfak's simulator has 5 bases and is not read.
- **Day 70 is different:** the split reads "mainly values", and the repair is only "ahead, size open".
- The repair is below neutral in every reading of these tables that can be read. By design this differs (section 5.1).

## 5. By how far the forecast goes, and by design

### 5.1 Forecast day over training interval

![Figure 2](fig_UA_stage1/fig2_repair_by_horizon.png)

*Figure 2. "Above 3" is day 70 after an 11-day interval only. Some intervals are smaller than the marks. Source: S `forecast/ua_part5_bins.tsv`.*

By the point value the repair gains most over default KARST where the forecast day lies below the training interval: {{IV("bins","own_pool3|p5:bin:below1|Kfill-K","median","s3")}} (own) and {{IV("bins","cpl_old15|p5:bin:below1|Kfill-K","median","s3")}} (coupled). In the bin "above 3" it gains almost nothing: {{IV("bins","own_pool3|p5:bin:above3|Kfill-K","median","s3")}} and {{IV("bins","cpl_old15|p5:bin:above3|Kfill-K","median","s3")}}. Against neutral the interval holds 0 in every bin on own landscapes (not known), and lies below 0 in all three on coupled ones. No word is set here. All numbers, and the five strengths apart: appendix B3.

**Repair minus neutral by design.** Depth 1 to 3 stands for the three numbers of cells per time point.

{{T_grid(c("own_pool3","cpl_old15"), "Kfill-N")}}

*Medians over bases, nat per cell; no word. Source: S `forecast/ua_part5_design.tsv`, `quantity` Kfill-N. The other quantities: appendix B. The tables do not give the numbers of cells behind the depths; default KARST has a forecast for more data sets at depth 3 than at depth 1.*

At depth 3 the difference lies above 0, with its interval, on own landscapes at all three training intervals, and on coupled ones at the 11-day interval. At depth 1 it lies below 0 on coupled landscapes at all three, and on own ones at 11 and 26 days. In the other cells the interval holds 0, or, on coupled landscapes, lies below 0. So the sets' overall words are averages over designs that differ.

### 5.2 Error of the relative values

**What the number is.** Take the karyotypes that KARST's map and the true population share. Let selection alone act until the forecast day. The number says how far wrong relative fitness values push the shares of these karyotypes away from the true ones. 0 = no error. A wrong level does not count, but for a small leak at the highest rate. The right yardstick is the same number for equal values on the same map: a **ratio below 1 means that KARST's relative values are closer to the truth than equal values**.

{{T_kh(c("own_pool3","cpl_old15"))}}

*Medians over bases of base means. Left out: units with fewer than two shared karyotypes. Source: S `forecast/kh/ua_kh_ratio.tsv`, `ua_kh.tsv` (`of_a_base` mean; Kh_K, Kh_N_on_K, C_K), `ua_kh_left_out.tsv`.*

- KARST's relative values carry information in both sets: every ratio in this table is below 1, with its interval. (For single coupling strengths three intervals reach 1: appendix B5.) The error is about a quarter to two fifths lower on own landscapes, and about a tenth on coupled ones.
- On the coupled landscapes this small advantage does not show in the forecast scores at the true level (section 4): "no difference" over all days and on days 11 and 26, "not decided" (not known) on day 70. At KARST's own level section 2 finds a small advantage.
- At day 70 the coupled reading leaves out {{V("khl","cpl_old15|kh:day70","n_left_out_fewer_than_2")}} of {{V("khl","cpl_old15|kh:day70","n_units")}} units. It speaks for the rest only.

## 6. Where the landscape error sits

All fits with status ok and a valid truth; data sets without a map are in. The **main reading is the fit with the true missegregation rate**. Beside it: the fit with KARST's default rate, and the lowest rate, where the two fits are one. In each table the value is the median over bases. Controls by rate, and the default fit by rate: appendix B; none of the rates 1.1e-4, 4.9e-4 and 2.2e-3 of a control set has 6 bases.

### 6.1 Observed karyotypes that the fit leaves out ("dropped")

A dropped karyotype has training cells, but lies outside the domain of the fit.

{{T_i1()}}

*Error over that of equal values: root mean squared error on the dropped karyotypes, divided by that of a map on which all are equal; 1 = no closer to the truth. Source: S `axis1/ua_item1.tsv`.*

**For a user:** for an observed karyotype that the fit leaves out, KARST's value with the true rate was closer to the truth than equal values on own landscapes over the three rates together (ratio {{IV("i1","own_pool3|counted|bench|oracle|lit1-3|rmse_rel_zero","median","u3")}}) and, by very little, on coupled ones ({{IV("i1","cpl_old15|counted|bench|oracle|lit2|rmse_rel_zero","median","u3")}}). Of the three own rates only 2.2e-3 shows it by itself ({{IV("i1","own_pool3|counted|bench|oracle|lit3|rmse_rel_zero","median","u2")}}). With the default rate it was not shown to be closer, and on own landscapes at 2.2e-3 it was further away ({{IV("i1","own_pool3|counted|bench|default|lit3|rmse_rel_zero","median","u2")}}).

### 6.2 Starting cells that are off the map

{{T_i2()}}

*Third column of values: cell-weighted standard deviation of the true net rates among these karyotypes, times 70 days; a scale, not a bound on a gain. Values exist only for data sets with a map ({{V("cnt","item 2: set:arm:status|own_pool3:oracle:no_map","n")}} own and {{V("cnt","item 2: set:arm:status|cpl_old15:oracle:no_map","n")}} coupled ones, {{V("cnt","item 2: set:arm:status|bg-G:oracle:no_map","n")}} of controls A and {{V("cnt","item 2: set:arm:status|bg-MG:oracle:no_map","n")}} of controls B have none); the first column also needs a cell off the map. Source: S `axis1/ua_item2.tsv`, `ua_counts.tsv`.*

**For a user:** when starting cells are missing from KARST's map, most of them sit on karyotypes that the fit left out, and these differ in their true rates. At rate 1.1e-4 the interval of that spread starts at 0, so there it may be close to none.

The first column carries the rule for the third form of the start: the karyotypes that the fit leaves out get different values, from KARST's trend by chromosome copy number, instead of one common value. The line is at least 10% in one of the two sets. It is met in both. The spec expected this. It shows that this form has cells to act on, not that it would help.

### 6.3 The side without cells, opposite an event

{{T_i3(ROWS)}}

*Wrongly low: the fitted step is below the true one by at least the size of a large step. Wrong sign: only among true steps that are large; in brackets their units and bases. Controls have no event. Source: S `axis1/ua_item3.tsv`, cells `event` and `onesided`.*

**For a user:** opposite an event, a low value for the copy change without cells may be wrong; how often is known only roughly.

By rate only 5, 4 and 2 bases have a value, with medians of {{V("i3","own_pool3|event|study|oracle|lit1|wrongly_low","median","p0")}}%, {{V("i3","own_pool3|event|study|oracle|lit2|wrongly_low","median","p0")}}% and {{V("i3","own_pool3|event|study|oracle|lit3|wrongly_low","median","p0")}}% for 1.1e-4, 4.9e-4 and 2.2e-3. That is not read. The one number for the set may hide a large difference between rates. Over all one-sided steps the fit with the default rate gives large true steps the wrong sign more often than the fit with the true rate (last column): on own landscapes {{IV("i3","own_pool3|onesided|study|default|lit1-3|wrong_sign","median","p1")}} against {{IV("i3","own_pool3|onesided|study|oracle|lit1-3|wrong_sign","median","p1")}} %, on coupled ones {{IV("i3","cpl_old15|onesided|study|default|lit2|wrong_sign","median","p1")}} against {{IV("i3","cpl_old15|onesided|study|oracle|lit2|wrong_sign","median","p1")}} %. At rate 1.1e-4 the two intervals overlap (appendix B8).

### 6.4 Frequent karyotypes that were absent at the first time point ("late majors")

Recovery of large steps: 1 = in full, 0 = none.

{{T_i4()}}

*Bases: those of the first value; the recoveries may rest on fewer. Source: S `axis1/ua_item4.tsv`, `size_share_abs`, `r_large_risen_end`, `r_large_other`, `deficit_other_minus_risen`.*

**For a user:** large steps at karyotypes that appeared late are a small part of all over the rates together; the part is higher, by the point value, at 1.1e-4 and at the lowest rate. In no set was their recovery shown to be lower than that of the others.

The spec looked for a deficit at late majors. With the true rate, the own landscapes and both control sets show the opposite sign over the three rates together. On the coupled ones, and on own ones at the two lowest rates, the interval reaches 0: not known. Without the event partners chosen with the truth the coupled ones show the opposite sign too ({{IV("i4","cpl_old15|all|bench|oracle|lit2|deficit_other_minus_risen","median","s3")}}).

### 6.5 Steps, by training cells at the end that has fewer

![Figure 3](fig_UA_stage1/fig3_steps_by_cells.png)

*Figure 3. The point without an interval (coupled, 20 or more cells, large steps) rests on 5 bases and is not read. Some intervals are smaller than the marks. Source: S `axis1/ua_item5.tsv`, `r_large`, `r_small`.*

Steps to karyotypes without a training cell hold {{IV("i5","own_pool3|far0|study|oracle|lit1-3|share_of_small_sqerr","median","p1")}} % of the squared error of all small steps on own landscapes and {{IV("i5","cpl_old15|far0|study|oracle|lit2|share_of_small_sqerr","median","p1")}} % on coupled ones; with the default rate {{IV("i5","own_pool3|far0|study|default|lit1-3|share_of_small_sqerr","median","p1")}} % and {{IV("i5","cpl_old15|far0|study|default|lit2|share_of_small_sqerr","median","p1")}} %. How many steps each class holds is not in S, so a large share may only reflect how many there are. Rates apart, controls, both fits: appendix B10.

**For a user:** a fitted step to a karyotype without training cells says little: on coupled landscapes, and on own ones over the three rates together, KARST's small steps there are further from the truth than assuming no step, and with the default rate no part of the large ones was shown to be recovered. It differs by rate on own landscapes. At 1.1e-4 the small steps are not shown to be further (error over that of no step: {{IV("i5","own_pool3|far0|study|oracle|lit1|r_small","median","u2")}} with the true rate, {{IV("i5","own_pool3|far0|study|default|lit1|r_small","median","u2")}} with the default rate), and with the default rate {{IV("i5","own_pool3|far0|study|default|lit1|r_large","median","u2")}} of the large ones is recovered. The lowest rate, one fit, reads likewise: {{IV("i5","own_pool3|far0|study|both|r1|r_small","median","u2")}} and {{IV("i5","own_pool3|far0|study|both|r1|r_large","median","u2")}}. The error of small steps falls with more cells on coupled landscapes and on own ones over the rates together; at some rates and in controls B not at every step (appendix B10).

### 6.6 From a frequent karyotype to its one-step neighbours

Error of the fitted step, net rate per day. Above 0: the neighbour is put too high against the frequent karyotype.

{{T_i6()}}

*d = days of the training interval. Source: S `axis1/ua_item6.tsv`, `median_step_error`. The expected number of missegregations beside it (twice the rate times interval times division rate): appendix B.*

**For a user:** with the default rate, neighbours of a frequent karyotype come out too high in most readings, and for neighbours with cells the more so, the higher the true rate; with the true rate the error is mostly smaller, but for neighbours without cells it stays too high on coupled landscapes and too low on own ones at the highest rate after 26 and 70 days.

This also holds the effect of the prior. It does not show that KARST's forward model fails.

## 7. Data, losses, checks, compute

- **Pilot data sets:** 338 of 360 slots filled (own 120 on 12 bases, coupled 168 on 6, controls 24 and 26 on 6 each). Only data sets with a default forecast. The drawing rule was fixed at 05:12 on 25 December, Tao agreed to the numbers of bases at 09:42, and the gap experiment was scored at 11:51. So by the spec the level part may be read. *(`log/gate_ua_s1_pilot.txt`; `briefs/UA_1.7s_facts_2A.md`, section 5.)*
- **New forecasts:** {{V("fail","Ng0","n_planned")}} with equal fitness at KARST's level, {{V("fail","Nmapg0","n_planned")}} with the same on KARST's map, {{V("fail","Kedge","n_planned")}} repaired ones. Failed: {{V("fail","Ng0","n_failed")}}, {{V("fail","Nmapg0","n_failed")}} and {{V("fail","Kedge","n_failed")}} ({{V("fail","Ng0","share","p1")}}%, {{V("fail","Nmapg0","share","p1")}}%, {{V("fail","Kedge","share","p1")}}%); the stop was at 5%. *(S `forecast/ua_failures.tsv`.)* The 9 are the same data sets both times.
- **Landscape items:** 4,770 data sets. The fit failed on {{V("cnt","data set by arm: set:arm:rate:status|own_pool3:oracle:lit3:fit_error","n")}} own data sets at the highest rate, {{V("cnt","data set by arm: set:arm:rate:status|own_pool3:oracle:lit2:fit_error","n")}} at the middle one, on {{V("cnt","data set by arm: set:arm:rate:status|cpl_old15:oracle:lit2:fit_error","n")}} coupled ones, and at the highest rate on {{V("cnt","data set by arm: set:arm:rate:status|bg-G:oracle:lit3:fit_error","n")}} of controls A and {{V("cnt","data set by arm: set:arm:rate:status|bg-MG:oracle:lit3:fit_error","n")}} of controls B; a further {{V("cnt","data set by arm: set:arm:rate:status|cpl_old15:oracle:lit2:truth_invalid","n")}} coupled ones have no valid truth. These are out. *(S `axis1/ua_counts.tsv`.)*
- **Checks before scoring:** 12 of 12 stored neutral forecasts came out again bit for bit. 198 made-up tests, and 10 at full engine size on two real pilot data sets, passed. Two audits were done by an agent that wrote none of the code. The check of item 3 against the earlier study came out equal in all four numbers. *(S `axis1/ua_check_6p3.tsv`.)*
- **Independent recomputation,** from the rules: another author's program recomputed all 28 tables of the supplement; all compared numbers and words agree (32 comparisons; values to 1e-12, interval ends to 1e-9, no row on one side only). Not in its comparison, only checked against S: the gap of the equal-weight row of section 4, the unit counts of 6.3 and B8, and "27 of 168" of limit 4. The other three files of S are a list of the records read and two text sheets. In a first round 12 interval ends of one side table, the value beside item 6, differed by at most 0.016, because the two programs drew their resamples under two names; the second program was rerun with the name of the spec. Below the tables: 60 data sets of the forecasts and 100 of the items, no mismatch. None of the 16 main words changes with other resamples. *(`log/gate_ua_s1_recompute.txt`, `log/UA_1.6s2.md`.)*
- **Resamples left out** because their mean lead was not above 0: {{V("part2","pilot_own_pool3|p2:main","n_resamples_left_out")}} of 10,000 for the own pilot set, none for the other three.
- **Compute:** about 48 CPU-hours. No task failed but one test job; its two faults were corrected and all tests passed.

*Numbers without a table name: `briefs/UA_1.7s_facts.md`.*

## 8. Limits

1. **Few bases** in the pilot: 12, 6, 6, 6; the least that can be read is 6. The intervals are wide.
2. **Only data sets where default KARST has a forecast** are in the pilot sets.
3. **Every coupled pilot data set has a map that misses at least one starting karyotype.** So the first check, "repaired forecast equals KARST where nothing is missing", could not be made there.
4. **"Relative fitness values" also holds the non-viable karyotypes of KARST's map.** Coupled pilot: {{V("nonv","pilot_cpl_old15","n_with_non_viable")}} of {{V("nonv","pilot_cpl_old15","n_data_sets")}} data sets have some, {{V("nonv","pilot_cpl_old15","mean_per_data_set","u1")}} per data set on average over all. The other three pilot sets have none. *(S `forecast/ua_part2_non_viable.tsv`.)*
5. **A level that is not positive:** 9 of 338 pilot data sets, 7 own and 2 of controls B. They count as failed for both forecasts at KARST's level.
6. **One wrong member** in the group of section 3: a data set with a single karyotype was put there by a naming fault of a frozen program, and its forecast failed (0.9%). 114 are true members. S counts it among the data sets (13 own), but it has no score.
7. **Pilot and held-out bases differ at one point, not by chance.** For own landscapes with the background of controls A at the highest rate, the two pilot bases are the two whose control has a default forecast; the two held-out ones have none. Results there must not be compared as like with like.
8. **Controls A have exactly 6 pilot bases,** two of them with 3 and 2 usable data sets and none at the 70-day interval. If one base were lost, the set would not be read.
9. **Later, too few held-out bases can be read apart:** not the own landscapes by rate or on the background of controls A, not controls A, not the coupled ones with alfak's simulator. Exactly 6, with no room for a loss, have the own landscapes on the background of controls B, controls B, and the coupled ones without alfak's simulator.
10. **Neutral and equal fitness on KARST's map are yardsticks.** They use the truth, for the level or for the list of viable karyotypes. A user could not have them.
11. **The engine's time-step warning** of the gap report (section 6, point 7) was not looked at for the new forecasts in the files I have.
12. **All data have been used in development:** a diagnosis, not a confirmation.

## 9. Files and hashes

All paths are inside `dev/karst_next_20261205_1433/`. **S** = `results_local/ua/ua_s1_20261225/score/`, with `forecast/` and `axis1/`. The scripts check every file of S against its manifest before they read it.

**Sources of the first page.** (a): `forecast/ua_part2.tsv`, `reading` p2:main, columns `mean_gap`, `share_level`, `share_support`, `share_values`, `mean_level` with their `_lo` and `_hi`, `word`; data sets: `n_units` of p2:day11; levels: `forecast/ua_part2_g0_over_f0.tsv`. (b): `forecast/ua_part3.tsv`. (c): `forecast/ua_coupled_old15_split.tsv` and `_compare.tsv`, `reading` main. (d): `axis1/ua_item1.tsv` to `ua_item6.tsv`, `arm` oracle. Where a set's reading does not hold: the same tables with `reading` p2:day11, p2:day70 and day70, `forecast/ua_part5_design.tsv` (`quantity` Kfill-N), `rates` lit1 to lit3 and r1, `nodes` bench; own landscapes by rate and day: the gap report, sections 2.2 and 2.3.

The sha256 of every file used or made stand in appendix C. `REP_text_Ver2.md` is this text with places for the numbers; `kn_ua_s1_report_tab_Ver2.R` fills them from S. The note for gate G1 that goes with it is `report/NOTE_UA_G1_Ver2.md`.

## Appendix A. Codes and names

| Name in this report | Code |
| --- | --- |
| Default KARST; neutral; forecast from the true landscape | K; N; T |
| Equal fitness at KARST's level | Ng0 |
| The same on KARST's map | Nmapg0 |
| The repair (missing starting cells added) | Kfill |
| The repair where no starting cell is on the map: starting cells added at the mean fitness of well-counted karyotypes | Kedge |
| Equal fitness on KARST's map at the true level | Nmap |
| Growth level; karyotypes missing from the map; relative fitness values | N − Ng0; Ng0 − Nmapg0; Nmapg0 − K |
| KARST's level; the true level | g0; f0 |
| Starting cells lost; cells lost on the way; wrong fitness values; reach | a; b; c; ab |
| Own landscapes; coupled landscapes, five strengths together | own_pool3; cpl_old15 |
| Coupling: strongest; −0.50; −0.25; 0; +0.25 (15 old bases) | cpl_str_old; cpl_m0p50_old; cpl_m0p25_old; cpl_p0p00_old; cpl_p0p25_old |
| Controls A; controls B | bg-G; bg-MG |
| Pilot sets | pilot_ and the set's code |
| Data sets without a starting cell on the map: own; coupled | edge_own; edge_cpl |
| Rates 1.1e-4; 4.9e-4; 2.2e-3; the lowest rate | lit1; lit2; lit3; r1 |
| Fit with the true rate; with the default rate; the two are one | oracle; default; both |
| Error of the relative values; for equal values on the same map; true cells on the map | Kh_K; Kh_N_on_K; C_K |
| Dropped; frequent karyotype; late major | dropped; major; risen major |
| Recovery of large steps; error of small steps | R-large; R-small |
| The third form of the start: the karyotypes that the fit leaves out get different values, from KARST's trend by chromosome copy number, instead of one common value | F1c |
| Training intervals 11, 26, 70 days; depth 1 to 3 | i1, i2, i3; d1, d2, d3 |

## Appendix B. All readings

Medians over bases with 95% intervals, unless said. "No interval": fewer than 6 bases, not read. The means beside the medians stand in the same rows of S, column `mean`.

### B1. Neutral's lead and its parts, shares

{{tb(c("Pilot set","Reading","Units","Bases","Lead","Level, %","Missing, %","Values, %","Medians: lead; level; missing; values","Word","Resamples left out"), unlist(lapply(P4, function(s) sapply(c("p2:main","p2:int11","p2:int26","p2:int70","p2:day11","p2:day26","p2:day70"), function(r) { k <- paste0(s,"|",r); q <- function(c) IV("part2",k,c,"p1"); ln(SN[[s]], RN[[r]], V("part2",k,"n_units"), V("part2",k,"n_bases"), IV("part2",k,"mean_gap","s3"), q("share_level"), q("share_support"), q("share_values"), paste(sapply(c("median_gap","median_level","median_support","median_values"), function(c) V("part2",k,c,"s3")), collapse="; "), wd(row1("part2",k)$word), {z <- row1("part2",k)$n_resamples_left_out; if (is.na(z)) "" else z}) }))))}}

*No share where the interval of the lead is not wholly above 0. In rows with fewer than 6 bases the shares have no interval. Source: S `forecast/ua_part2.tsv`.*

Controls, nat per cell:

{{T_p2nat(c("pilot_bg-G","pilot_bg-MG"), c("p2:main","p2:int11","p2:int26","p2:int70","p2:day11","p2:day26","p2:day70"))}}

KARST's level over the true one, means over bases (11, 26, 70 days): {{paste(sapply(P4, function(s) paste0(SN[[s]], " ", paste(sapply(c("p2:int11","p2:int26","p2:int70"), function(r) V("ratio", paste0(s,"|",r), "mean", "u2")), collapse=", "))), collapse="; ")}}.

### B2. Coupled landscapes together: event, simulator, and the two comparisons without a word

{{T_split(RD[5:8], FALSE)}}

{{T_comp(RD[5:8])}}

{{T_compall()}}

### B3. By forecast day over training interval

{{A5("bins", S7, names(BR), QS, BR)}}

{{A5("bins", P4, names(BR), QP, BR)}}

*Source: S `forecast/ua_part5_bins.tsv`.*

### B4. By design

{{A5("des", S7, names(DR), QS, DR)}}

{{A5("des", P4, names(DR), QP, DR)}}

*Source: S `forecast/ua_part5_design.tsv`.*

### B5. Error of the relative values

{{T_khall()}}

*Base means; the medians over units stand in S. Source: S `forecast/kh/ua_kh.tsv`, `ua_kh_ratio.tsv`.*

### B6. Observed karyotypes that the fit leaves out

{{T_i1(ALLROWS)}}

### B7. Starting cells off the map

{{T_i2(ALLROWS)}}

### B8. The side without cells, opposite an event

{{T_i3(ALLROWS, "study", TRUE)}}

The same without the event partners that were chosen with the truth:

{{T_i3(ALLROWS, "bench", TRUE)}}

*Loose reading: without the rule on the level, and with events on both sides.*

### B9. Late majors

{{T_i4(ALLROWS)}}

The same without the event partners that were chosen with the truth:

{{T_i4(ALLROWS, "bench")}}

### B10. Steps by training cells at the poorer end (number of bases)

Recovery of large steps:

{{T_i5(ALLROWS, "r_large", "u2")}}

Error of small steps, 1 = that of assuming no step:

{{T_i5(ALLROWS, "r_small", "u2")}}

Share of the squared error of small steps, %:

{{T_i5(ALLROWS, "share_of_small_sqerr", "p2")}}

*Without the event partners chosen with the truth: S `axis1/ua_item5.tsv`, `nodes` bench.*

### B11. From a frequent karyotype to its neighbours

{{T_i6(ALL6)}}

Beside it, twice the rate times interval times true division rate (fit with the true rate; the lowest rate last):

{{T_i6b(c(I6R[1:4], list(c("bg-G","oracle","lit1"), c("bg-G","oracle","lit2"), c("bg-G","oracle","lit3"), c("bg-MG","oracle","lit1"), c("bg-MG","oracle","lit2"), c("bg-MG","oracle","lit3"), c("own_pool3","both","r1"), c("bg-G","both","r1"), c("bg-MG","both","r1"))))}}

*In this last table a first round of the recomputation differed in 12 interval ends; the rerun agrees (section 7). Source: S `axis1/ua_item6_beside.tsv`.*

## Appendix C. Hashes

| File | sha256 |
| --- | --- |
{{paste(sapply(c(file.path(S,"forecast/ua_manifest.tsv"), file.path(S,"axis1/ua_manifest.tsv"), "design/D_UA_STAGE1_r4.md", "design/D_UA_STAGE1_AMEND1_r2.md", "report/REP_L2d_gap_Ver2.md", "log/UA_1.6s2.md", "briefs/UA_1.7s_report.md", "briefs/UA_1.7s_facts.md", "briefs/UA_1.7s_facts_2A.md", "log/gate_ua_s1_pilot.txt", "log/gate_ua_s1_recompute.txt", "R/kn_ua_s1_report_tab_Ver2.R", "R/kn_ua_s1_report_fig.R", "report/fig_UA_stage1/REP_text_Ver2.md", "report/fig_UA_stage1/fig1_level_part.png", "report/fig_UA_stage1/fig1_level_part.pdf", "report/fig_UA_stage1/fig2_repair_by_horizon.png", "report/fig_UA_stage1/fig2_repair_by_horizon.pdf", "report/fig_UA_stage1/fig3_steps_by_cells.png", "report/fig_UA_stage1/fig3_steps_by_cells.pdf"), function(f) sprintf("| `%s` | %s |", f, sha(f))), collapse = "\n")}}
