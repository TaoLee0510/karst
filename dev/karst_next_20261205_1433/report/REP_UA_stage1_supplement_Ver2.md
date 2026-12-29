# How much of default KARST's deficit is the growth level, and where does the landscape error sit?

For Tao. Line UA, stage 1, supplement to `report/REP_L2d_gap_Ver2.md` ("the gap report"). Author: agent `UA_1.7s`, 25 December 2026, who wrote none of the code, the scoring or the recomputation. Version 2: general sentences corrected after the number check; no number in a table changed. Development simulations only; no real data. Every number from the score tables was put in by script; the sources of this page stand in section 9.

## First page

**What was asked.** The gap report found that default KARST loses much of its forecast because karyotypes are missing from its map: most of the gap on coupled landscapes, about half on own ones. A neutral forecast (all karyotypes equally fit) scores higher than default KARST. Three things were left open. Does neutral win only because it is given the true growth level? Does the repair of the start help where KARST's map holds no starting cell at all? And in which karyotypes does the error of the landscape sit?

"**Growth level**", or level, means the mean division rate. It sets how many divisions, and so how much missegregation, happen in a forecast. **Neutral** gets the true level; KARST uses its own.

**(a) How much of neutral's lead over default KARST comes from the level alone?** Over all forecast days, about a fifth on the coupled landscapes and less than a tenth on the own ones. In all four sets the largest part, by its point value, is the karyotypes missing from the map. KARST's level is far below the true one, the more so the longer the training interval: 0.46 of it at 11 days and 0.10 at 70 days on own landscapes, 0.28 and 0.07 on coupled ones.

| Pilot set | Bases | Data sets | Neutral's lead, nat per cell | Growth level, % | Word for the level | Karyotypes missing from the map, % | Relative fitness values, % |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | 12 | 113 | 0.232 [0.046, 0.433] | −35.4 [−334.8, 8.8] | **below 10%** | 151.6 [102.4, 491.4] | −16.1 [−71.1, 2.7] |
| Coupled landscapes | 6 | 168 | 0.611 [0.520, 0.699] | 21.6 [18.9, 24.4] | **above 10%** | 86.2 [81.4, 91.6] | −7.8 [−12.3, −3.6] |
| Controls A | 6 | 24 | 0.473 [0.167, 0.818] | 28.6 [18.5, 56.1] | **above 10%** | 78.4 [56.3, 91.4] | −7.1 [−24.0, 3.9] |
| Controls B | 6 | 24 | 0.745 [0.370, 1.280] | 5.9 [−3.6, 24.5] | **not separated from 10% (not known)** | 71.3 [28.0, 97.6] | 22.7 [−0.3, 63.4] |

*Lead: score of neutral minus score of default KARST, mean over bases, nat per cell. Base: one simulated base landscape. [ ]: 95% interval. The three parts add up to 100%. A part below 0% favours KARST. Controls A and B: own landscapes without a driver event, two backgrounds. Pilot set: the data sets drawn for this test.*

On the own landscapes the sign of the level part is not known: −0.082 [−0.198, +0.029] nat per cell. For controls B the share is not known; that is no evidence of no effect.

**(b) Where KARST's map holds no starting cell,** default KARST gives no forecast. The repaired forecast exists there, but it is **below neutral**. Repair minus neutral: −1.235 [−1.614, −0.698] on own landscapes (8 bases) and −0.504 [−0.685, −0.326] on coupled ones (15 bases).

**(c) The coupled landscapes read together** (15 old bases, five strengths): **mainly reach**, 64.8 [59.0, 70.3] % of the gap to the true landscape. The repair is **better** than default KARST (+0.360 [+0.300, +0.392]) and still **below** neutral (−0.253 [−0.305, −0.177]). The own landscapes read "both, not separated" in the gap report. So the two sets that count at the next stop (gate G1) differ.

**(d) Where the landscape error sits** (fit with the true missegregation rate; medians over bases):

1. **Observed karyotypes that the fit leaves out** hold 58 [36, 72] % (own) and 78 [70, 83] % (coupled) of the squared error among karyotypes with cells, but only 2.4 [0.5, 3.5] % and 5.2 [4.0, 5.9] % of the squared error over all karyotypes scored.
2. **Of the starting cells off KARST's map,** 85 [82, 87] % (own) and 84 [81, 86] % (coupled) sit on such left-out karyotypes.
3. **Opposite an event, on the side without cells,** the fit is wrongly low in 15 [1, 31] % of the cases (own). That is a wide interval, and the rates differ (see below). How often the sign is wrong there, and anything on coupled landscapes, is not known: there was no case to count.
4. **Frequent karyotypes that were absent at the first time point** carry 4.4 [2.6, 8.1] % (own) and 2.4 [1.3, 3.3] % (coupled) of the size of all large steps. On own landscapes, over the three rates together, the large steps at them are recovered to a larger share than the others, not to a smaller one; on coupled ones a difference is not known.
5. **Steps to karyotypes without a training cell** hold 98% (own) and 93% (coupled) of the squared error of small steps. Of large steps to them 20 [12, 25] % (own) and 5 [4, 6] % (coupled) of the size is recovered.
6. **From a frequent karyotype to its neighbours without cells** the fit has no common direction of error: too high on the coupled landscapes, too low on own ones at the highest rate after 26 and 70 days; in the other own readings mostly not known.

**Where a set's reading does not hold** (by day, rate or design; the numbers here have no word of their own unless one is quoted)

- **(a), by day.** Coupled landscapes, day 70: the level part is not known, +0.004 [−0.027, +0.038] nat per cell, 3.3 [−60.6, 18.6] % of the lead. Own landscapes, day 11: 16.8 [−4.9, 30.0] % of the lead, so "less than a tenth" is not shown there.
- **(c), by day and rate.** Coupled landscapes, day 70: "mainly values", reach 42.6 [35.4, 49.6] % (the interval ends just below 50%), and the repair against default KARST is only "ahead, size open", +0.046 [+0.016, +0.111]. Own landscapes in the gap report: "mainly values" at rate 1.1e-4, "mainly reach" at 2.2e-3 and on day 11.
- **(c), by design, for example:** repair minus neutral. Depth 1 to 3 = the three numbers of cells per time point. Coupled landscapes, 11-day interval, depth 3: +0.101 [+0.046, +0.159], though the set is below. Own landscapes, depth 1: −0.271 [−0.549, −0.105] at the 11-day and −0.365 [−0.386, −0.173] at the 26-day interval, though the set is "not shown to differ"; at depth 3 the interval lies above 0 at all three training intervals (section 5.1). For (b) the tables have no reading by day, rate or design.
- **(d) 1 and 3, own landscapes by rate.** 1: at 1.1e-4 the share is 32 [9, 34] %. 3: the medians for 1.1e-4, 4.9e-4 and 2.2e-3 are 1, 16 and 93 %, from 5, 4 and 2 bases: not read.
- **(d) 4.** Own landscapes at 1.1e-4: the late karyotypes carry 13.3 [2.6, 19.4] % of the size, and a difference in recovery (others minus these) is not known, −0.022 [−0.067, +0.013]; nor is it at the lowest rate, −0.007 [−0.017, +0.015]. Coupled landscapes, without the event partners chosen with the truth: −0.012 [−0.038, −0.007], a larger share here too.
- **(d) 5, own landscapes by rate.** Over the three rates together the small steps are further from the truth than assuming no step (1.60 [1.08, 2.63] times its error). At 1.1e-4 this is not shown (1.01 [0.78, 1.15]). With the default rate no part of the large steps is shown to be recovered over the rates together, but at 1.1e-4 it is 9 [5, 14] %, and at the lowest rate, where the two fits are one, 28 [22, 37] %.

**(e) What could turn a conclusion**

- **Few bases.** The pilot sets hold 12, 6, 6 and 6; the least that can be read is 6. One base less, and three of the four are not read.
- **The own landscapes are close to the line, and incomplete.** The interval of the level share ends at 8.8%, the line is 10%, and neutral's lead itself starts at only 0.046. In 7 of the 120 data sets KARST's level is not above 0 and no forecast at that level exists. They are not in the answer. Where they would move it is not known.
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

| Pilot set | Reading | Units | Bases | Neutral's lead | Growth level | Karyotypes missing | Relative values |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | 11-day interval | 120 | 12 | +0.184 [−0.049, +0.385] | +0.007 [−0.087, +0.078] | +0.289 [+0.137, +0.476] | −0.113 [−0.295, +0.066] |
| Own landscapes | 26-day interval | 117 | 12 | +0.234 [−0.083, +0.568] | −0.073 [−0.218, +0.042] | +0.194 [+0.110, +0.286] | +0.113 [−0.121, +0.379] |
| Own landscapes | 70-day interval | 102 | 12 | +0.249 [−0.287, +0.700] | −0.264 [−0.646, +0.043] | +0.560 [+0.272, +0.866] | −0.047 [−0.101, +0.006] |
| Own landscapes | forecast day 11 | 113 | 12 | +0.372 [+0.168, +0.613] | +0.062 [−0.010, +0.139] | +0.371 [+0.215, +0.555] | −0.062 [−0.082, −0.041] |
| Own landscapes | forecast day 26 | 113 | 12 | +0.179 [−0.034, +0.418] | −0.080 [−0.204, +0.041] | +0.381 [+0.229, +0.556] | −0.122 [−0.200, −0.062] |
| Own landscapes | forecast day 70 | 113 | 12 | +0.145 [−0.104, +0.395] | −0.229 [−0.411, −0.062] | +0.302 [+0.160, +0.460] | +0.072 [−0.016, +0.171] |
| Coupled landscapes | 11-day interval | 173 | 6 | +0.490 [+0.323, +0.666] | +0.086 [+0.076, +0.097] | +0.507 [+0.351, +0.671] | −0.103 [−0.158, −0.061] |
| Coupled landscapes | 26-day interval | 168 | 6 | +0.608 [+0.499, +0.718] | +0.123 [+0.100, +0.145] | +0.541 [+0.443, +0.641] | −0.056 [−0.082, −0.028] |
| Coupled landscapes | 70-day interval | 161 | 6 | +0.744 [+0.576, +0.903] | +0.186 [+0.114, +0.260] | +0.532 [+0.436, +0.616] | +0.025 [−0.003, +0.052] |
| Coupled landscapes | forecast day 11 | 168 | 6 | +1.083 [+0.970, +1.175] | +0.270 [+0.236, +0.300] | +0.902 [+0.824, +0.975] | −0.089 [−0.104, −0.074] |
| Coupled landscapes | forecast day 26 | 168 | 6 | +0.620 [+0.471, +0.758] | +0.120 [+0.077, +0.163] | +0.579 [+0.471, +0.670] | −0.079 [−0.106, −0.053] |
| Coupled landscapes | forecast day 70 | 166 | 6 | +0.127 [+0.028, +0.260] | +0.004 [−0.027, +0.038] | +0.096 [+0.041, +0.168] | +0.027 [−0.006, +0.062] |

*Source: S `forecast/ua_part2.tsv`, columns `mean_*`. Controls: appendix B.*

- **Coupled landscapes:** the level part is above 0 at each training interval and on days 11 and 26. At day 70 it is not known.
- **Own landscapes:** in five of the six rows the interval of the level part holds 0. At day 70 it lies below 0: there the neutral forecast scores higher with KARST's level than with the true one. On day 11 the level share is 16.8 [−4.9, 30.0] %; "below 10%" is shown for all days together only.
- **Relative values, coupled landscapes:** over all days the part is −0.047 [−0.069, −0.024], a small advantage for KARST's values at KARST's own level; at the 70-day interval and on day 70 it is not known. The gap report compared them at the true level and read "no difference".

**KARST's level against the true one.** KARST's level is far below the true one in every set, and the lower, the longer the training interval. The plan expected this: for the forecast KARST works its level out from the length of the interval. Ratio, 1 = right:

| Pilot set | 11-day interval | 26-day interval | 70-day interval | Bases |
| --- | --- | --- | --- | --- |
| Own landscapes | 0.46 [0.36, 0.50] | 0.19 [0.11, 0.29] | 0.10 [0.06, 0.14] | 12, 12, 12 |
| Coupled landscapes | 0.28 [0.19, 0.38] | 0.15 [0.10, 0.21] | 0.07 [0.04, 0.09] | 6, 6, 6 |
| Controls A | 0.64 [0.53, 0.71] | 0.28 [0.19, 0.35] | 0.18 [no interval] | 6, 6, 4 |
| Controls B | 0.62 [0.54, 0.70] | 0.27 [0.11, 0.35] | 0.18 [no interval] | 6, 6, 4 |

*Median over bases of KARST's mean level divided by the true mean level of the starting cells. Bases: for 11, 26, 70 days. Data sets whose level is not above 0 are in this table. Source: S `forecast/ua_part2_g0_over_f0.tsv`; means in appendix B.*

Over all days, a level that is this wrong costs more than a tenth of the lead on the coupled landscapes and on controls A. On the own landscapes it costs less than a tenth, as far as the pilot data sets show. On controls B it is not known; there, on day 70, the relative values are the largest part by the point value (appendix B1).

## 3. Data sets whose map holds no starting cell

Here the repair adds all starting cells at the mean fitness of the well-counted karyotypes on KARST's map (10 or more training cells). It uses the fit and the counts only.

| Landscapes | Units | Bases | Repair minus neutral | Repair minus the forecast from the true landscape |
| --- | --- | --- | --- | --- |
| Own landscapes | 36 | 8 | −1.235 [−1.614, −0.698] below | −1.614 [−2.068, −1.402] below |
| Coupled landscapes | 285 | 15 | −0.504 [−0.685, −0.326] below | −0.752 [−1.017, −0.480] below |

*Medians over bases, nat per cell. Source: S `forecast/ua_part3.tsv`, `ua_part3_counts.tsv`.*

The repair makes a forecast possible, but in both groups it is below the plain neutral forecast. Neutral knows the true level, which a user does not. How much of the difference is the level was not computed here. There is no default forecast to compare with, so nothing is said about "better than default". The groups hold 12 own and 102 coupled data sets.

## 4. The coupled landscapes read together

The gap here is the one of the gap report: forecast from the true landscape minus default KARST. Reach = starting cells lost + cells lost on the way.

| Reading | Bases | Gap, nat per cell | Starting cells lost, % | Cells lost on the way, % | Wrong fitness values, % | Reach, % | Word |
| --- | --- | --- | --- | --- | --- | --- | --- |
| all days | 15 | 1.259 [1.106, 1.428] | 38.3 [33.1, 43.8] | 26.4 [24.3, 28.9] | 35.2 [29.7, 41.0] | 64.8 [59.0, 70.3] | mainly reach |
| day 11 | 15 | 1.440 [1.318, 1.560] | 51.6 [47.9, 54.8] | 24.2 [22.2, 26.3] | 24.2 [21.9, 26.9] | 75.8 [73.1, 78.1] | mainly reach |
| day 26 | 15 | 1.465 [1.263, 1.684] | 38.9 [32.2, 45.0] | 28.0 [24.7, 31.5] | 33.2 [28.2, 39.2] | 66.8 [60.8, 71.8] | mainly reach |
| day 70 | 15 | 0.865 [0.538, 1.237] | 15.1 [9.7, 20.3] | 27.5 [21.8, 34.2] | 57.4 [50.4, 64.6] | 42.6 [35.4, 49.6] | mainly values |
| all days, equal weight per strength | 15 | 1.172 [1.017, 1.350] | 39.6 [35.1, 44.4] | 26.6 [24.7, 28.8] | 33.7 [29.0, 38.7] | 66.3 [61.3, 71.0] | no word by the spec |

*Source: S `forecast/ua_coupled_old15_split.tsv`; last row `ua_coupled_old15_equal_levels.tsv` (all 15 bases have all five strengths).*

| Reading | Median gap | Repair minus default KARST | Repair minus neutral | KARST's values minus equal fitness, same map |
| --- | --- | --- | --- | --- |
| all days | 1.172 [1.031, 1.289] | +0.360 [+0.300, +0.392] better | −0.253 [−0.305, −0.177] below | −0.010 [−0.045, +0.018] no difference |
| day 11 | 1.366 [1.296, 1.600] | +0.615 [+0.529, +0.660] better | −0.409 [−0.421, −0.269] below | −0.027 [−0.078, −0.018] no difference |
| day 26 | 1.365 [1.239, 1.502] | +0.372 [+0.285, +0.441] better | −0.275 [−0.306, −0.099] below | +0.055 [+0.005, +0.101] no difference |
| day 70 | 0.557 [0.262, 1.162] | +0.046 [+0.016, +0.111] ahead, size open | −0.085 [−0.188, −0.019] below | −0.015 [−0.084, +0.027] not decided (not known) |

*Medians over bases, nat per cell. Source: S `forecast/ua_coupled_old15_compare.tsv`, columns `D`, `lo`, `hi`, `gamma`, `word`.*

- Equal weight for each strength moves the share of reach by less than two points.
- The word is the same on days 11 and 26, with and without an event, and for KARST's simulator alone (appendix B2). alfak's simulator has 5 bases and is not read.
- **Day 70 is different:** the split reads "mainly values", and the repair is only "ahead, size open".
- The repair is below neutral in every reading of these tables that can be read. By design this differs (section 5.1).

## 5. By how far the forecast goes, and by design

### 5.1 Forecast day over training interval

![Figure 2](fig_UA_stage1/fig2_repair_by_horizon.png)

*Figure 2. "Above 3" is day 70 after an 11-day interval only. Some intervals are smaller than the marks. Source: S `forecast/ua_part5_bins.tsv`.*

By the point value the repair gains most over default KARST where the forecast day lies below the training interval: +0.358 [+0.223, +0.429] (own) and +0.605 [+0.487, +0.734] (coupled). In the bin "above 3" it gains almost nothing: +0.008 [+0.000, +0.051] and +0.013 [+0.002, +0.025]. Against neutral the interval holds 0 in every bin on own landscapes (not known), and lies below 0 in all three on coupled ones. No word is set here. All numbers, and the five strengths apart: appendix B3.

**Repair minus neutral by design.** Depth 1 to 3 stands for the three numbers of cells per time point.

| Landscape set | Training interval | Depth 1 | Depth 2 | Depth 3 |
| --- | --- | --- | --- | --- |
| Own landscapes | 11 days | −0.271 [−0.549, −0.105] | +0.054 [−0.116, +0.175] | +0.221 [+0.047, +0.428] |
| Own landscapes | 26 days | −0.365 [−0.386, −0.173] | −0.025 [−0.115, +0.089] | +0.092 [+0.023, +0.348] |
| Own landscapes | 70 days | −0.135 [−0.485, +0.176] | +0.035 [−0.110, +0.184] | +0.138 [+0.038, +0.370] |
| Coupled landscapes together | 11 days | −0.656 [−0.845, −0.592] | −0.169 [−0.215, −0.125] | +0.101 [+0.046, +0.159] |
| Coupled landscapes together | 26 days | −0.774 [−0.803, −0.569] | −0.218 [−0.318, −0.054] | −0.029 [−0.064, +0.138] |
| Coupled landscapes together | 70 days | −0.744 [−0.955, −0.517] | −0.357 [−0.467, −0.292] | −0.148 [−0.242, −0.038] |

*Medians over bases, nat per cell; no word. Source: S `forecast/ua_part5_design.tsv`, `quantity` Kfill-N. The other quantities: appendix B. The tables do not give the numbers of cells behind the depths; default KARST has a forecast for more data sets at depth 3 than at depth 1.*

At depth 3 the difference lies above 0, with its interval, on own landscapes at all three training intervals, and on coupled ones at the 11-day interval. At depth 1 it lies below 0 on coupled landscapes at all three, and on own ones at 11 and 26 days. In the other cells the interval holds 0, or, on coupled landscapes, lies below 0. So the sets' overall words are averages over designs that differ.

### 5.2 Error of the relative values

**What the number is.** Take the karyotypes that KARST's map and the true population share. Let selection alone act until the forecast day. The number says how far wrong relative fitness values push the shares of these karyotypes away from the true ones. 0 = no error. A wrong level does not count, but for a small leak at the highest rate. The right yardstick is the same number for equal values on the same map: a **ratio below 1 means that KARST's relative values are closer to the truth than equal values**.

| Landscape set | Forecast day | Units | Left out | KARST's values, nat | Equal values, nat | Ratio, KARST over equal | True cells on KARST's map, % |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | 11 | 1,294 | 2 | 1.4 [0.9, 1.6] | 2.4 [1.8, 3.4] | 0.59 [0.50, 0.62] | 78 [66, 93] |
| Own landscapes | 26 | 1,280 | 16 | 6.6 [5.7, 7.5] | 9.5 [8.6, 11.6] | 0.68 [0.66, 0.71] | 68 [58, 87] |
| Own landscapes | 70 | 1,142 | 154 | 25.5 [22.1, 33.3] | 34.6 [31.7, 41.0] | 0.73 [0.67, 0.79] | 47 [33, 59] |
| Coupled landscapes together | 11 | 1,330 | 6 | 5.6 [4.1, 8.1] | 6.7 [4.6, 9.7] | 0.90 [0.84, 0.92] | 51 [43, 61] |
| Coupled landscapes together | 26 | 1,259 | 71 | 16.2 [13.8, 22.8] | 18.4 [15.1, 25.0] | 0.90 [0.87, 0.92] | 33 [25, 48] |
| Coupled landscapes together | 70 | 740 | 578 | 39.8 [32.5, 52.8] | 43.3 [35.8, 56.0] | 0.92 [0.91, 0.94] | 7 [3, 23] |

*Medians over bases of base means. Left out: units with fewer than two shared karyotypes. Source: S `forecast/kh/ua_kh_ratio.tsv`, `ua_kh.tsv` (`of_a_base` mean; Kh_K, Kh_N_on_K, C_K), `ua_kh_left_out.tsv`.*

- KARST's relative values carry information in both sets: every ratio in this table is below 1, with its interval. (For single coupling strengths three intervals reach 1: appendix B5.) The error is about a quarter to two fifths lower on own landscapes, and about a tenth on coupled ones.
- On the coupled landscapes this small advantage does not show in the forecast scores at the true level (section 4): "no difference" over all days and on days 11 and 26, "not decided" (not known) on day 70. At KARST's own level section 2 finds a small advantage.
- At day 70 the coupled reading leaves out 578 of 1,318 units. It speaks for the rest only.

## 6. Where the landscape error sits

All fits with status ok and a valid truth; data sets without a map are in. The **main reading is the fit with the true missegregation rate**. Beside it: the fit with KARST's default rate, and the lowest rate, where the two fits are one. In each table the value is the median over bases. Controls by rate, and the default fit by rate: appendix B; none of the rates 1.1e-4, 4.9e-4 and 2.2e-3 of a control set has 6 bases.

### 6.1 Observed karyotypes that the fit leaves out ("dropped")

A dropped karyotype has training cells, but lies outside the domain of the fit.

| Landscape set | Rate; fit | Bases | Dropped, % of karyotypes with cells | Their % of the squared error there | Their error over that of equal values | Dropped, % of all karyotypes scored | Their % of all squared error |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | three rates; fit with the true rate | 23 | 43.0 [22.8, 56.4] | 57.7 [36.5, 71.7] | 0.92 [0.85, 0.99] | 2.5 [0.5, 4.4] | 2.4 [0.5, 3.5] |
| Own landscapes | rate 1.1e-4; fit with the true rate | 8 | 14.8 [3.9, 17.3] | 31.6 [9.1, 34.3] | 1.01 [0.89, 1.29] | 0.3 [0.0, 0.5] | 0.3 [0.0, 0.4] |
| Own landscapes | rate 4.9e-4; fit with the true rate | 7 | 43.0 [29.4, 54.7] | 67.0 [50.5, 75.3] | 0.94 [0.89, 1.72] | 2.5 [1.0, 3.9] | 2.4 [0.9, 3.2] |
| Own landscapes | rate 2.2e-3; fit with the true rate | 8 | 72.0 [61.0, 77.5] | 72.7 [63.8, 82.5] | 0.77 [0.73, 0.91] | 8.3 [7.0, 8.8] | 3.8 [3.5, 5.5] |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 15 | 59.8 [52.0, 68.5] | 78.2 [69.8, 83.0] | 0.99 [0.94, 1.00] | 4.1 [3.1, 5.5] | 5.2 [4.0, 5.9] |
| Controls A | three rates; fit with the true rate | 11 | 58.1 [16.0, 68.6] | 59.6 [37.4, 82.1] | 1.08 [0.99, 1.14] | 4.2 [0.4, 10.4] | 3.1 [0.6, 5.3] |
| Controls B | three rates; fit with the true rate | 12 | 35.2 [13.9, 59.3] | 54.5 [29.6, 68.9] | 1.11 [0.92, 1.36] | 1.2 [0.2, 6.0] | 0.9 [0.1, 3.5] |
| Own landscapes | three rates; fit with the default rate | 23 | 43.0 [22.8, 56.4] | 57.1 [32.6, 63.7] | 1.04 [0.96, 1.07] | 2.5 [0.5, 7.0] | 1.4 [0.4, 2.0] |
| Coupled landscapes together | rate 4.9e-4; fit with the default rate | 15 | 59.8 [52.1, 70.2] | 74.1 [65.6, 82.3] | 1.02 [1.00, 1.05] | 4.1 [3.6, 5.7] | 3.4 [2.3, 4.2] |
| Own landscapes | lowest rate; one fit | 30 | 6.1 [5.2, 7.2] | 14.7 [11.4, 16.3] | 1.07 [0.96, 1.19] | 0.1 [0.1, 0.1] | 0.1 [0.0, 0.1] |

*Error over that of equal values: root mean squared error on the dropped karyotypes, divided by that of a map on which all are equal; 1 = no closer to the truth. Source: S `axis1/ua_item1.tsv`.*

**For a user:** for an observed karyotype that the fit leaves out, KARST's value with the true rate was closer to the truth than equal values on own landscapes over the three rates together (ratio 0.916 [0.853, 0.994]) and, by very little, on coupled ones (0.989 [0.942, 0.997]). Of the three own rates only 2.2e-3 shows it by itself (0.77 [0.73, 0.91]). With the default rate it was not shown to be closer, and on own landscapes at 2.2e-3 it was further away (1.05 [1.04, 1.07]).

### 6.2 Starting cells that are off the map

| Landscape set | Rate; fit | Bases | Dropped, % of the starting cells off the map | Dropped and off the map, % of all starting cells | Spread of their true rates, times 70 days |
| --- | --- | --- | --- | --- | --- |
| Own landscapes | three rates; fit with the true rate | 23 | 84.9 [82.3, 87.0] | 20.7 [3.4, 23.5] | 5.7 [4.6, 6.8] |
| Own landscapes | rate 1.1e-4; fit with the true rate | 8 | 81.1 [71.9, 83.2] | 1.7 [0.1, 2.9] | 3.4 [0.0, 4.0] |
| Own landscapes | rate 4.9e-4; fit with the true rate | 7 | 85.9 [84.8, 88.1] | 21.4 [8.5, 24.3] | 6.4 [5.5, 6.6] |
| Own landscapes | rate 2.2e-3; fit with the true rate | 8 | 89.5 [83.9, 98.3] | 38.2 [21.4, 52.6] | 10.7 [6.8, 14.2] |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 15 | 83.8 [80.8, 86.3] | 31.5 [25.6, 39.5] | 12.0 [11.1, 14.2] |
| Controls A | three rates; fit with the true rate | 9 | 88.9 [80.2, 100.0] | 23.0 [1.5, 78.4] | 3.9 [1.2, 5.2] |
| Controls B | three rates; fit with the true rate | 11 | 95.7 [81.9, 100.0] | 8.3 [1.3, 54.3] | 5.7 [2.1, 9.1] |
| Own landscapes | three rates; fit with the default rate | 23 | 84.9 [82.3, 87.0] | 20.7 [3.4, 23.5] | 5.7 [4.6, 6.8] |
| Coupled landscapes together | rate 4.9e-4; fit with the default rate | 15 | 83.8 [80.8, 86.3] | 31.5 [26.7, 39.5] | 12.0 [11.1, 14.2] |
| Own landscapes | lowest rate; one fit | 26 | 72.2 [56.7, 82.9] | 0.2 [0.1, 0.3] | 0.9 [0.4, 1.4] |

*Third column of values: cell-weighted standard deviation of the true net rates among these karyotypes, times 70 days; a scale, not a bound on a gain. Values exist only for data sets with a map (193 own and 251 coupled ones, 31 of controls A and 5 of controls B have none); the first column also needs a cell off the map. Source: S `axis1/ua_item2.tsv`, `ua_counts.tsv`.*

**For a user:** when starting cells are missing from KARST's map, most of them sit on karyotypes that the fit left out, and these differ in their true rates. At rate 1.1e-4 the interval of that spread starts at 0, so there it may be close to none.

The first column carries the rule for the third form of the start: the karyotypes that the fit leaves out get different values, from KARST's trend by chromosome copy number, instead of one common value. The line is at least 10% in one of the two sets. It is met in both. The spec expected this. It shows that this form has cells to act on, not that it would help.

### 6.3 The side without cells, opposite an event

| Landscape set | Rate; fit | Side opposite an event: units; bases | Wrongly low, % | Wrong sign, % | All one-sided steps: units; bases | Wrongly low, % | Wrong sign, % |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | three rates; fit with the true rate | 612; 11 | 14.7 [1.0, 31.4] | no unit | 22,594; 23 | 3.0 [1.2, 4.2] | 0.4 [0.0, 3.0] (7,140; 23) |
| Own landscapes | rate 1.1e-4; fit with the true rate | 436; 5 | 1.0 [no interval] | no unit | 13,669; 8 | 0.2 [0.1, 1.8] | 1.5 [0.0, 5.6] (2,347; 8) |
| Own landscapes | rate 4.9e-4; fit with the true rate | 119; 4 | 16.3 [no interval] | no unit | 5,929; 7 | 4.2 [1.9, 14.8] | 3.9 [0.4, 4.5] (2,515; 7) |
| Own landscapes | rate 2.2e-3; fit with the true rate | 57; 2 | 93.4 [no interval] | no unit | 2,996; 8 | 4.2 [3.0, 40.7] | 0.0 [0.0, 0.3] (2,278; 8) |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 0; 0 | no unit | no unit | 8,623; 15 | 0.0 [0.0, 0.4] | 17.2 [9.4, 23.3] (605; 13) |
| Controls A | three rates; fit with the true rate | not defined |  |  | 1,324; 7 | 0.0 [0.0, 4.2] | 0.0 [no interval] (147; 4) |
| Controls B | three rates; fit with the true rate | not defined |  |  | 1,636; 9 | 0.0 [0.0, 22.5] | 0.0 [0.0, 3.6] (238; 6) |
| Own landscapes | three rates; fit with the default rate | 612; 11 | 0.0 [0.0, 2.9] | no unit | 22,594; 23 | 0.0 [0.0, 0.6] | 27.9 [16.9, 43.4] (7,140; 23) |
| Coupled landscapes together | rate 4.9e-4; fit with the default rate | 0; 0 | no unit | no unit | 8,623; 15 | 0.0 [0.0, 0.0] | 57.8 [55.7, 68.6] (605; 13) |
| Own landscapes | lowest rate; one fit | 418; 10 | 7.8 [0.0, 15.6] | no unit | 13,583; 30 | 0.6 [0.2, 1.6] | 1.0 [0.0, 6.9] (2,018; 27) |

*Wrongly low: the fitted step is below the true one by at least the size of a large step. Wrong sign: only among true steps that are large; in brackets their units and bases. Controls have no event. Source: S `axis1/ua_item3.tsv`, cells `event` and `onesided`.*

**For a user:** opposite an event, a low value for the copy change without cells may be wrong; how often is known only roughly.

By rate only 5, 4 and 2 bases have a value, with medians of 1%, 16% and 93% for 1.1e-4, 4.9e-4 and 2.2e-3. That is not read. The one number for the set may hide a large difference between rates. Over all one-sided steps the fit with the default rate gives large true steps the wrong sign more often than the fit with the true rate (last column): on own landscapes 27.9 [16.9, 43.4] against 0.4 [0.0, 3.0] %, on coupled ones 57.8 [55.7, 68.6] against 17.2 [9.4, 23.3] %. At rate 1.1e-4 the two intervals overlap (appendix B8).

### 6.4 Frequent karyotypes that were absent at the first time point ("late majors")

Recovery of large steps: 1 = in full, 0 = none.

| Landscape set | Rate; fit | Bases | Their % of all large-step size | Recovery at steps with a late major | Recovery at the other large steps | Other minus late |
| --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | three rates; fit with the true rate | 23 | 4.4 [2.6, 8.1] | 0.30 [0.25, 0.52] | 0.19 [0.13, 0.29] | −0.103 [−0.313, −0.043] |
| Own landscapes | rate 1.1e-4; fit with the true rate | 8 | 13.3 [2.6, 19.4] | 0.23 [0.11, 0.29] | 0.16 [0.12, 0.29] | −0.022 [−0.067, +0.013] |
| Own landscapes | rate 4.9e-4; fit with the true rate | 7 | 2.9 [2.0, 3.7] | 0.29 [0.23, 0.31] | 0.13 [0.09, 0.21] | −0.135 [−0.211, −0.027] |
| Own landscapes | rate 2.2e-3; fit with the true rate | 8 | 4.7 [2.0, 7.2] | 0.75 [0.55, 0.90] | 0.36 [0.23, 0.45] | −0.358 [−0.681, −0.312] |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 15 | 2.4 [1.3, 3.3] | 0.06 [0.05, 0.08] | 0.05 [0.04, 0.06] | −0.018 [−0.028, +0.000] |
| Controls A | three rates; fit with the true rate | 11 | 1.4 [0.3, 7.1] | 0.74 [0.63, 5.17] | 0.49 [0.34, 0.74] | −0.159 [−1.838, −0.035] |
| Controls B | three rates; fit with the true rate | 12 | 7.0 [2.7, 11.8] | 0.50 [0.34, 0.64] | 0.42 [0.28, 0.52] | −0.086 [−0.189, −0.019] |
| Own landscapes | three rates; fit with the default rate | 23 | 4.4 [2.6, 8.1] | 0.07 [0.04, 0.15] | −0.03 [−0.08, 0.05] | −0.059 [−0.118, −0.046] |
| Coupled landscapes together | rate 4.9e-4; fit with the default rate | 15 | 2.4 [1.4, 3.3] | −0.00 [−0.01, 0.00] | −0.07 [−0.09, −0.04] | −0.066 [−0.080, −0.048] |
| Own landscapes | lowest rate; one fit | 30 | 10.1 [7.0, 21.2] | 0.26 [0.24, 0.33] | 0.27 [0.21, 0.39] | −0.007 [−0.017, +0.015] |

*Bases: those of the first value; the recoveries may rest on fewer. Source: S `axis1/ua_item4.tsv`, `size_share_abs`, `r_large_risen_end`, `r_large_other`, `deficit_other_minus_risen`.*

**For a user:** large steps at karyotypes that appeared late are a small part of all over the rates together; the part is higher, by the point value, at 1.1e-4 and at the lowest rate. In no set was their recovery shown to be lower than that of the others.

The spec looked for a deficit at late majors. With the true rate, the own landscapes and both control sets show the opposite sign over the three rates together. On the coupled ones, and on own ones at the two lowest rates, the interval reaches 0: not known. Without the event partners chosen with the truth the coupled ones show the opposite sign too (−0.012 [−0.038, −0.007]).

### 6.5 Steps, by training cells at the end that has fewer

![Figure 3](fig_UA_stage1/fig3_steps_by_cells.png)

*Figure 3. The point without an interval (coupled, 20 or more cells, large steps) rests on 5 bases and is not read. Some intervals are smaller than the marks. Source: S `axis1/ua_item5.tsv`, `r_large`, `r_small`.*

Steps to karyotypes without a training cell hold 97.7 [96.5, 98.2] % of the squared error of all small steps on own landscapes and 93.3 [91.4, 94.7] % on coupled ones; with the default rate 97.5 [96.2, 98.4] % and 95.8 [95.0, 97.0] %. How many steps each class holds is not in S, so a large share may only reflect how many there are. Rates apart, controls, both fits: appendix B10.

**For a user:** a fitted step to a karyotype without training cells says little: on coupled landscapes, and on own ones over the three rates together, KARST's small steps there are further from the truth than assuming no step, and with the default rate no part of the large ones was shown to be recovered. It differs by rate on own landscapes. At 1.1e-4 the small steps are not shown to be further (error over that of no step: 1.01 [0.78, 1.15] with the true rate, 0.97 [0.83, 1.10] with the default rate), and with the default rate 0.09 [0.05, 0.14] of the large ones is recovered. The lowest rate, one fit, reads likewise: 1.07 [0.90, 1.23] and 0.28 [0.22, 0.37]. The error of small steps falls with more cells on coupled landscapes and on own ones over the rates together; at some rates and in controls B not at every step (appendix B10).

### 6.6 From a frequent karyotype to its one-step neighbours

Error of the fitted step, net rate per day. Above 0: the neighbour is put too high against the frequent karyotype.

| Landscape set | Rate; fit | Bases | 11 d, with cells | 26 d, with cells | 70 d, with cells | 11 d, no cells | 26 d, no cells | 70 d, no cells |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | rate 1.1e-4; fit with the true rate | 8 | +0.002 [−0.011, +0.024] | −0.024 [−0.040, +0.009] | −0.032 [−0.051, −0.006] | +0.027 [−0.003, +0.047] | +0.014 [−0.008, +0.056] | +0.027 [+0.004, +0.068] |
| Own landscapes | rate 4.9e-4; fit with the true rate | 7 | +0.019 [−0.028, +0.030] | −0.002 [−0.046, +0.005] | −0.012 [−0.056, +0.002] | +0.020 [+0.003, +0.048] | −0.007 [−0.021, +0.029] | −0.012 [−0.056, +0.034] |
| Own landscapes | rate 2.2e-3; fit with the true rate | 8 | −0.008 [−0.039, +0.007] | −0.017 [−0.029, +0.008] | +0.009 [−0.010, +0.046] | −0.067 [−0.113, +0.030] | −0.067 [−0.265, −0.012] | −0.146 [−0.273, −0.031] |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 15 | +0.039 [+0.020, +0.056] | +0.001 [−0.016, +0.017] | −0.004 [−0.020, +0.028] | +0.080 [+0.064, +0.115] | +0.053 [+0.039, +0.083] | +0.063 [+0.042, +0.094] |
| Own landscapes | rate 1.1e-4; fit with the default rate | 8 | +0.058 [+0.043, +0.106] | +0.020 [−0.002, +0.101] | +0.034 [+0.002, +0.055] | +0.094 [+0.066, +0.139] | +0.072 [+0.032, +0.149] | +0.066 [+0.032, +0.193] |
| Own landscapes | rate 4.9e-4; fit with the default rate | 7 | +0.117 [+0.100, +0.163] | +0.112 [+0.080, +0.144] | +0.095 [+0.078, +0.121] | +0.135 [+0.096, +0.174] | +0.119 [+0.086, +0.167] | +0.119 [+0.050, +0.152] |
| Own landscapes | rate 2.2e-3; fit with the default rate | 8 | +0.255 [+0.228, +0.291] | +0.252 [+0.219, +0.291] | +0.271 [+0.256, +0.307] | +0.200 [+0.147, +0.246] | +0.172 [+0.002, +0.203] | +0.101 [−0.047, +0.225] |
| Coupled landscapes together | rate 4.9e-4; fit with the default rate | 15 | +0.104 [+0.081, +0.140] | +0.080 [+0.060, +0.124] | +0.049 [+0.032, +0.079] | +0.155 [+0.135, +0.185] | +0.130 [+0.115, +0.167] | +0.119 [+0.090, +0.142] |
| Own landscapes | lowest rate; one fit | 30 | +0.004 [−0.017, +0.019] | −0.026 [−0.037, −0.017] | −0.030 [−0.051, −0.025] | +0.018 [−0.004, +0.037] | −0.001 [−0.028, +0.009] | +0.023 [−0.001, +0.054] |

*d = days of the training interval. Source: S `axis1/ua_item6.tsv`, `median_step_error`. The expected number of missegregations beside it (twice the rate times interval times division rate): appendix B.*

**For a user:** with the default rate, neighbours of a frequent karyotype come out too high in most readings, and for neighbours with cells the more so, the higher the true rate; with the true rate the error is mostly smaller, but for neighbours without cells it stays too high on coupled landscapes and too low on own ones at the highest rate after 26 and 70 days.

This also holds the effect of the prior. It does not show that KARST's forward model fails.

## 7. Data, losses, checks, compute

- **Pilot data sets:** 338 of 360 slots filled (own 120 on 12 bases, coupled 168 on 6, controls 24 and 26 on 6 each). Only data sets with a default forecast. The drawing rule was fixed at 05:12 on 25 December, Tao agreed to the numbers of bases at 09:42, and the gap experiment was scored at 11:51. So by the spec the level part may be read. *(`log/gate_ua_s1_pilot.txt`; `briefs/UA_1.7s_facts_2A.md`, section 5.)*
- **New forecasts:** 338 with equal fitness at KARST's level, 338 with the same on KARST's map, 115 repaired ones. Failed: 9, 9 and 1 (2.7%, 2.7%, 0.9%); the stop was at 5%. *(S `forecast/ua_failures.tsv`.)* The 9 are the same data sets both times.
- **Landscape items:** 4,770 data sets. The fit failed on 116 own data sets at the highest rate, 2 at the middle one, on 53 coupled ones, and at the highest rate on 13 of controls A and 11 of controls B; a further 54 coupled ones have no valid truth. These are out. *(S `axis1/ua_counts.tsv`.)*
- **Checks before scoring:** 12 of 12 stored neutral forecasts came out again bit for bit. 198 made-up tests, and 10 at full engine size on two real pilot data sets, passed. Two audits were done by an agent that wrote none of the code. The check of item 3 against the earlier study came out equal in all four numbers. *(S `axis1/ua_check_6p3.tsv`.)*
- **Independent recomputation,** from the rules: another author's program recomputed all 28 tables of the supplement; all compared numbers and words agree (32 comparisons; values to 1e-12, interval ends to 1e-9, no row on one side only). Not in its comparison, only checked against S: the gap of the equal-weight row of section 4, the unit counts of 6.3 and B8, and "27 of 168" of limit 4. The other three files of S are a list of the records read and two text sheets. In a first round 12 interval ends of one side table, the value beside item 6, differed by at most 0.016, because the two programs drew their resamples under two names; the second program was rerun with the name of the spec. Below the tables: 60 data sets of the forecasts and 100 of the items, no mismatch. None of the 16 main words changes with other resamples. *(`log/gate_ua_s1_recompute.txt`, `log/UA_1.6s2.md`.)*
- **Resamples left out** because their mean lead was not above 0: 49 of 10,000 for the own pilot set, none for the other three.
- **Compute:** about 48 CPU-hours. No task failed but one test job; its two faults were corrected and all tests passed.

*Numbers without a table name: `briefs/UA_1.7s_facts.md`.*

## 8. Limits

1. **Few bases** in the pilot: 12, 6, 6, 6; the least that can be read is 6. The intervals are wide.
2. **Only data sets where default KARST has a forecast** are in the pilot sets.
3. **Every coupled pilot data set has a map that misses at least one starting karyotype.** So the first check, "repaired forecast equals KARST where nothing is missing", could not be made there.
4. **"Relative fitness values" also holds the non-viable karyotypes of KARST's map.** Coupled pilot: 27 of 168 data sets have some, 13.8 per data set on average over all. The other three pilot sets have none. *(S `forecast/ua_part2_non_viable.tsv`.)*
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

| Pilot set | Reading | Units | Bases | Lead | Level, % | Missing, % | Values, % | Medians: lead; level; missing; values | Word | Resamples left out |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | all | 339 | 12 | +0.232 [+0.046, +0.433] | −35.4 [−334.8, 8.8] | 151.6 [102.4, 491.4] | −16.1 [−71.1, 2.7] | +0.245; −0.010; +0.312; −0.021 | below 10% | 49 |
| Own landscapes | 11-day interval | 120 | 12 | +0.184 [−0.049, +0.385] | no value | no value | no value | +0.239; +0.027; +0.218; −0.049 |  |  |
| Own landscapes | 26-day interval | 117 | 12 | +0.234 [−0.083, +0.568] | no value | no value | no value | +0.208; +0.011; +0.132; +0.003 |  |  |
| Own landscapes | 70-day interval | 102 | 12 | +0.249 [−0.287, +0.700] | no value | no value | no value | +0.388; −0.182; +0.440; −0.021 |  |  |
| Own landscapes | forecast day 11 | 113 | 12 | +0.372 [+0.168, +0.613] | 16.8 [−4.9, 30.0] | 99.9 [83.5, 138.7] | −16.7 [−39.4, −8.5] | +0.222; +0.058; +0.330; −0.056 |  | 0 |
| Own landscapes | forecast day 26 | 113 | 12 | +0.179 [−0.034, +0.418] | no value | no value | no value | +0.165; −0.006; +0.337; −0.080 |  |  |
| Own landscapes | forecast day 70 | 113 | 12 | +0.145 [−0.104, +0.395] | no value | no value | no value | +0.191; −0.203; +0.213; +0.057 |  |  |
| Coupled landscapes | all | 502 | 6 | +0.611 [+0.520, +0.699] | 21.6 [18.9, 24.4] | 86.2 [81.4, 91.6] | −7.8 [−12.3, −3.6] | +0.627; +0.123; +0.537; −0.053 | above 10% | 0 |
| Coupled landscapes | 11-day interval | 173 | 6 | +0.490 [+0.323, +0.666] | 17.6 [11.9, 28.3] | 103.5 [96.8, 114.9] | −21.0 [−43.3, −9.6] | +0.399; +0.083; +0.474; −0.089 |  | 0 |
| Coupled landscapes | 26-day interval | 168 | 6 | +0.608 [+0.499, +0.718] | 20.2 [16.0, 25.6] | 89.0 [85.0, 92.4] | −9.2 [−14.9, −4.6] | +0.552; +0.126; +0.454; −0.057 |  | 0 |
| Coupled landscapes | 70-day interval | 161 | 6 | +0.744 [+0.576, +0.903] | 25.1 [18.8, 29.8] | 71.5 [67.1, 76.9] | 3.4 [−0.4, 8.0] | +0.747; +0.161; +0.565; +0.027 |  | 0 |
| Coupled landscapes | forecast day 11 | 168 | 6 | +1.083 [+0.970, +1.175] | 24.9 [23.9, 26.4] | 83.3 [81.0, 86.1] | −8.3 [−10.4, −6.8] | +1.127; +0.277; +0.901; −0.089 |  | 0 |
| Coupled landscapes | forecast day 26 | 168 | 6 | +0.620 [+0.471, +0.758] | 19.3 [15.2, 23.4] | 93.4 [87.5, 103.2] | −12.8 [−20.1, −7.6] | +0.680; +0.121; +0.615; −0.076 |  | 0 |
| Coupled landscapes | forecast day 70 | 166 | 6 | +0.127 [+0.028, +0.260] | 3.3 [−60.6, 18.6] | 75.4 [63.3, 146.1] | 21.3 [−17.3, 37.0] | +0.104; −0.000; +0.085; +0.022 |  | 16 |
| Controls A | all | 72 | 6 | +0.473 [+0.167, +0.818] | 28.6 [18.5, 56.1] | 78.4 [56.3, 91.4] | −7.1 [−24.0, 3.9] | +0.339; +0.161; +0.281; −0.040 | above 10% | 0 |
| Controls A | 11-day interval | 27 | 6 | +0.319 [+0.107, +0.547] | 18.8 [13.6, 39.5] | 79.8 [17.7, 107.4] | 1.3 [−22.9, 46.3] | +0.200; +0.063; +0.053; +0.016 |  | 0 |
| Controls A | 26-day interval | 27 | 6 | +0.564 [+0.106, +1.368] | 28.9 [12.6, 144.3] | 82.4 [41.0, 93.8] | −11.2 [−137.6, 5.5] | +0.126; +0.212; +0.111; −0.005 |  | 0 |
| Controls A | 70-day interval | 18 | 4 | +0.954 [no interval] | 26.9 [no interval] | 75.7 [no interval] | −2.6 [no interval] | +0.992; +0.230; +0.861; −0.011 |  |  |
| Controls A | forecast day 11 | 24 | 6 | +0.509 [+0.174, +0.967] | 29.0 [18.6, 55.1] | 75.9 [51.8, 85.0] | −5.0 [−10.6, −3.1] | +0.331; +0.157; +0.233; −0.020 |  | 0 |
| Controls A | forecast day 26 | 24 | 6 | +0.487 [+0.128, +0.951] | 26.9 [15.8, 76.2] | 88.1 [75.5, 98.0] | −15.0 [−72.5, −6.4] | +0.376; +0.163; +0.285; −0.082 |  | 1 |
| Controls A | forecast day 70 | 24 | 6 | +0.424 [+0.121, +0.846] | 30.2 [15.3, 60.9] | 70.3 [47.0, 125.3] | −0.5 [−40.6, 17.5] | +0.350; +0.059; +0.281; −0.016 |  | 0 |
| Controls B | all | 72 | 6 | +0.745 [+0.370, +1.280] | 5.9 [−3.6, 24.5] | 71.3 [28.0, 97.6] | 22.7 [−0.3, 63.4] | +0.577; +0.026; +0.328; +0.045 | not separated from 10% (not known) | 0 |
| Controls B | 11-day interval | 30 | 6 | +1.172 [+0.298, +2.656] | 2.2 [−0.7, 14.4] | 87.6 [24.0, 102.6] | 10.1 [−3.2, 61.4] | +0.534; +0.022; +0.256; +0.013 |  | 0 |
| Controls B | 26-day interval | 24 | 5 | +0.626 [no interval] | 12.2 [no interval] | 38.0 [no interval] | 49.8 [no interval] | +0.404; +0.025; +0.238; −0.008 |  |  |
| Controls B | 70-day interval | 18 | 4 | +0.166 [no interval] | −9.2 [no interval] | 26.6 [no interval] | 82.6 [no interval] | +0.106; −0.021; +0.029; +0.107 |  |  |
| Controls B | forecast day 11 | 24 | 6 | +0.420 [+0.192, +0.651] | 12.7 [0.8, 34.2] | 99.7 [75.9, 125.7] | −12.3 [−31.8, −2.8] | +0.389; +0.031; +0.464; −0.029 |  | 0 |
| Controls B | forecast day 26 | 24 | 6 | +0.692 [+0.202, +1.445] | 0.9 [−7.8, 25.6] | 104.6 [65.6, 115.5] | −5.5 [−9.8, 17.1] | +0.350; +0.007; +0.246; −0.019 |  | 0 |
| Controls B | forecast day 70 | 24 | 6 | +1.124 [+0.226, +2.091] | 6.5 [−3.7, 31.6] | 40.3 [1.1, 72.0] | 53.2 [24.0, 92.2] | +0.666; +0.019; +0.015; +0.170 |  | 0 |

*No share where the interval of the lead is not wholly above 0. In rows with fewer than 6 bases the shares have no interval. Source: S `forecast/ua_part2.tsv`.*

Controls, nat per cell:

| Pilot set | Reading | Units | Bases | Neutral's lead | Growth level | Karyotypes missing | Relative values |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Controls A | all | 72 | 6 | +0.473 [+0.167, +0.818] | +0.136 [+0.066, +0.200] | +0.371 [+0.117, +0.701] | −0.033 [−0.078, +0.020] |
| Controls A | 11-day interval | 27 | 6 | +0.319 [+0.107, +0.547] | +0.060 [+0.036, +0.080] | +0.254 [+0.023, +0.543] | +0.004 [−0.101, +0.092] |
| Controls A | 26-day interval | 27 | 6 | +0.564 [+0.106, +1.368] | +0.163 [+0.083, +0.237] | +0.464 [+0.083, +1.198] | −0.063 [−0.161, +0.034] |
| Controls A | 70-day interval | 18 | 4 | +0.954 [no interval] | +0.256 [no interval] | +0.722 [no interval] | −0.025 [no interval] |
| Controls A | forecast day 11 | 24 | 6 | +0.509 [+0.174, +0.967] | +0.148 [+0.079, +0.210] | +0.386 [+0.094, +0.796] | −0.025 [−0.039, −0.012] |
| Controls A | forecast day 26 | 24 | 6 | +0.487 [+0.128, +0.951] | +0.131 [+0.063, +0.196] | +0.429 [+0.113, +0.856] | −0.073 [−0.128, −0.025] |
| Controls A | forecast day 70 | 24 | 6 | +0.424 [+0.121, +0.846] | +0.128 [+0.025, +0.245] | +0.298 [+0.094, +0.535] | −0.002 [−0.100, +0.127] |
| Controls B | all | 72 | 6 | +0.745 [+0.370, +1.280] | +0.044 [−0.038, +0.140] | +0.531 [+0.167, +1.102] | +0.169 [−0.001, +0.432] |
| Controls B | 11-day interval | 30 | 6 | +1.172 [+0.298, +2.656] | +0.026 [−0.015, +0.069] | +1.027 [+0.088, +2.590] | +0.119 [−0.036, +0.326] |
| Controls B | 26-day interval | 24 | 5 | +0.626 [no interval] | +0.076 [no interval] | +0.238 [no interval] | +0.312 [no interval] |
| Controls B | 70-day interval | 18 | 4 | +0.166 [no interval] | −0.015 [no interval] | +0.044 [no interval] | +0.137 [no interval] |
| Controls B | forecast day 11 | 24 | 6 | +0.420 [+0.192, +0.651] | +0.053 [+0.003, +0.108] | +0.418 [+0.169, +0.655] | −0.052 [−0.104, −0.013] |
| Controls B | forecast day 26 | 24 | 6 | +0.692 [+0.202, +1.445] | +0.006 [−0.090, +0.106] | +0.723 [+0.149, +1.636] | −0.038 [−0.134, +0.041] |
| Controls B | forecast day 70 | 24 | 6 | +1.124 [+0.226, +2.091] | +0.073 [−0.037, +0.213] | +0.453 [+0.010, +1.155] | +0.598 [+0.056, +1.339] |

KARST's level over the true one, means over bases (11, 26, 70 days): Own landscapes 0.44, 0.20, 0.09; Coupled landscapes 0.28, 0.15, 0.07; Controls A 0.63, 0.27, 0.20; Controls B 0.62, 0.24, 0.20.

### B2. Coupled landscapes together: event, simulator, and the two comparisons without a word

| Reading | Bases | Gap, nat per cell | Starting cells lost, % | Cells lost on the way, % | Wrong fitness values, % | Reach, % | Word |
| --- | --- | --- | --- | --- | --- | --- | --- |
| without a driver event | 15 | 1.328 [1.138, 1.538] | 38.3 [30.4, 46.7] | 26.6 [23.7, 30.0] | 35.1 [27.7, 42.8] | 64.9 [57.2, 72.3] | mainly reach |
| with a driver event | 15 | 1.159 [0.978, 1.397] | 38.3 [33.1, 42.5] | 26.3 [22.9, 30.0] | 35.4 [30.7, 41.4] | 64.6 [58.6, 69.3] | mainly reach |
| KARST's simulator | 15 | 1.269 [1.096, 1.463] | 39.4 [33.4, 45.7] | 26.0 [23.2, 28.9] | 34.6 [29.3, 40.4] | 65.4 [59.6, 70.7] | mainly reach |
| alfak's simulator | 5 | 1.219 [no interval] | 37.9 [no interval] | 28.2 [no interval] | 33.9 [no interval] | 66.1 [no interval] | not read |

| Reading | Median gap | Repair minus default KARST | Repair minus neutral | KARST's values minus equal fitness, same map |
| --- | --- | --- | --- | --- |
| without a driver event | 1.219 [1.020, 1.440] | +0.382 [+0.348, +0.414] better | −0.260 [−0.335, −0.197] below | −0.022 [−0.043, +0.011] no difference |
| with a driver event | 0.992 [0.906, 1.120] | +0.303 [+0.239, +0.363] better | −0.229 [−0.262, −0.134] below | −0.034 [−0.044, +0.049] no difference |
| KARST's simulator | 1.172 [1.048, 1.723] | +0.360 [+0.308, +0.374] better | −0.212 [−0.308, −0.137] below | −0.005 [−0.034, +0.055] no difference |
| alfak's simulator | 1.099 [no interval] | +0.391 [no interval] not read | −0.288 [no interval] not read | −0.015 [no interval] not read |

| Reading | Cost of reach, all values equal | True values minus equal fitness, same map |
| --- | --- | --- |
| all days | +0.578 [+0.510, +0.643] | +0.354 [+0.278, +0.475] |
| day 11 | +0.873 [+0.832, +1.046] | +0.309 [+0.222, +0.324] |
| day 26 | +0.651 [+0.519, +0.721] | +0.443 [+0.365, +0.612] |
| day 70 | +0.140 [+0.078, +0.250] | +0.271 [+0.134, +0.835] |
| without a driver event | +0.598 [+0.543, +0.740] | +0.383 [+0.191, +0.581] |
| with a driver event | +0.491 [+0.366, +0.600] | +0.329 [+0.223, +0.632] |
| KARST's simulator | +0.597 [+0.506, +0.643] | +0.365 [+0.278, +0.603] |
| alfak's simulator | +0.599 [no interval] | +0.247 [no interval] |

### B3. By forecast day over training interval

| Set | Reading | Units | Bases | Starting cells lost | Lost on the way | Wrong values | Gap | Default KARST minus neutral | KARST's values minus equal, same map | Repair minus default KARST | Repair minus neutral |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | below 1 | 1,254 | 23 | +0.434 [+0.258, +0.634] | +0.135 [+0.044, +0.181] | +0.271 [+0.244, +0.323] | +0.880 [+0.688, +1.070] | −0.327 [−0.603, −0.149] | +0.079 [−0.040, +0.271] | +0.358 [+0.223, +0.429] | −0.039 [−0.201, +0.192] |
| Own landscapes | 1 to 3 | 2,182 | 23 | +0.380 [+0.264, +0.578] | +0.218 [+0.152, +0.306] | +0.513 [+0.393, +0.961] | +1.393 [+1.156, +1.555] | −0.262 [−0.384, +0.047] | +0.174 [+0.110, +0.275] | +0.241 [+0.181, +0.270] | −0.005 [−0.146, +0.114] |
| Own landscapes | above 3 | 452 | 23 | +0.097 [+0.036, +0.292] | +0.229 [+0.054, +0.393] | +0.827 [+0.310, +1.215] | +1.365 [+1.253, +2.205] | −0.177 [−0.429, +0.045] | +0.247 [+0.000, +0.446] | +0.008 [+0.000, +0.051] | −0.014 [−0.301, +0.186] |
| Coupled landscapes together | below 1 | 1,212 | 15 | +0.672 [+0.577, +0.781] | +0.321 [+0.297, +0.396] | +0.486 [+0.403, +0.506] | +1.456 [+1.342, +1.777] | −0.952 [−1.031, −0.809] | −0.113 [−0.169, −0.010] | +0.605 [+0.487, +0.734] | −0.378 [−0.463, −0.219] |
| Coupled landscapes together | 1 to 3 | 2,280 | 15 | +0.393 [+0.343, +0.476] | +0.387 [+0.318, +0.446] | +0.391 [+0.279, +0.533] | +1.110 [+1.048, +1.398] | −0.523 [−0.639, −0.283] | +0.041 [−0.003, +0.078] | +0.300 [+0.234, +0.362] | −0.241 [−0.274, −0.108] |
| Coupled landscapes together | above 3 | 492 | 15 | +0.022 [+0.002, +0.031] | +0.066 [+0.002, +0.206] | +0.063 [+0.027, +0.464] | +0.203 [+0.060, +0.720] | −0.056 [−0.250, −0.021] | −0.001 [−0.022, −0.000] | +0.013 [+0.002, +0.025] | −0.043 [−0.175, −0.007] |
| Coupling: strongest | below 1 | 145 | 15 | +0.794 [+0.607, +1.116] | +0.277 [+0.109, +0.395] | +0.209 [+0.055, +0.307] | +1.308 [+1.124, +1.665] | −0.951 [−1.173, −0.856] | −0.091 [−0.111, −0.029] | +0.673 [+0.524, +0.769] | −0.267 [−0.375, −0.183] |
| Coupling: strongest | 1 to 3 | 318 | 15 | +0.225 [+0.139, +0.309] | +0.172 [+0.120, +0.321] | +0.058 [+0.036, +0.114] | +0.456 [+0.391, +0.609] | −0.304 [−0.334, −0.229] | +0.004 [−0.013, +0.031] | +0.194 [+0.113, +0.229] | −0.095 [−0.177, −0.063] |
| Coupling: strongest | above 3 | 74 | 15 | +0.000 [+0.000, +0.000] | +0.000 [+0.000, +0.000] | +0.000 [+0.000, +0.000] | +0.000 [+0.000, +0.001] | +0.000 [−0.000, +0.000] | +0.000 [+0.000, +0.000] | +0.000 [+0.000, +0.000] | +0.000 [+0.000, +0.000] |
| Coupling set at −0.50 | below 1 | 210 | 15 | +0.816 [+0.677, +1.015] | +0.345 [+0.202, +0.559] | +0.358 [+0.311, +0.457] | +1.612 [+1.216, +1.768] | −1.053 [−1.384, −0.827] | −0.112 [−0.129, +0.000] | +0.729 [+0.612, +0.950] | −0.391 [−0.490, −0.208] |
| Coupling set at −0.50 | 1 to 3 | 434 | 15 | +0.352 [+0.208, +0.457] | +0.301 [+0.180, +0.362] | +0.166 [+0.080, +0.253] | +0.889 [+0.620, +1.013] | −0.450 [−0.516, −0.310] | +0.029 [−0.011, +0.069] | +0.243 [+0.191, +0.286] | −0.160 [−0.208, −0.088] |
| Coupling set at −0.50 | above 3 | 97 | 15 | +0.000 [+0.000, +0.001] | +0.000 [+0.000, +0.036] | +0.000 [+0.000, +0.044] | +0.002 [+0.000, +0.091] | +0.000 [−0.000, +0.000] | +0.000 [+0.000, +0.003] | +0.000 [−0.000, +0.000] | +0.000 [−0.000, +0.000] |
| Coupling set at −0.25 | below 1 | 262 | 15 | +0.778 [+0.712, +0.870] | +0.381 [+0.275, +0.399] | +0.430 [+0.334, +0.485] | +1.433 [+1.357, +1.886] | −1.050 [−1.128, −0.866] | −0.096 [−0.135, −0.045] | +0.623 [+0.504, +0.741] | −0.386 [−0.527, −0.281] |
| Coupling set at −0.25 | 1 to 3 | 481 | 15 | +0.368 [+0.309, +0.443] | +0.315 [+0.261, +0.387] | +0.242 [+0.154, +0.429] | +0.961 [+0.724, +1.318] | −0.464 [−0.571, −0.407] | +0.030 [+0.003, +0.079] | +0.292 [+0.253, +0.366] | −0.190 [−0.254, −0.145] |
| Coupling set at −0.25 | above 3 | 103 | 15 | +0.000 [+0.000, +0.002] | +0.006 [+0.000, +0.020] | +0.003 [+0.000, +0.244] | +0.012 [+0.001, +0.258] | −0.000 [−0.143, +0.000] | +0.000 [−0.001, +0.013] | +0.000 [+0.000, +0.002] | −0.000 [−0.130, +0.000] |
| Coupling set at 0 | below 1 | 294 | 15 | +0.650 [+0.433, +0.978] | +0.282 [+0.223, +0.451] | +0.484 [+0.478, +0.553] | +1.441 [+1.306, +1.663] | −0.857 [−1.130, −0.745] | −0.113 [−0.245, −0.067] | +0.536 [+0.394, +0.633] | −0.376 [−0.497, −0.220] |
| Coupling set at 0 | 1 to 3 | 517 | 15 | +0.441 [+0.218, +0.770] | +0.414 [+0.334, +0.548] | +0.392 [+0.295, +0.779] | +1.327 [+1.107, +1.871] | −0.617 [−0.895, −0.344] | +0.047 [+0.021, +0.098] | +0.367 [+0.274, +0.467] | −0.262 [−0.384, −0.101] |
| Coupling set at 0 | above 3 | 107 | 15 | +0.008 [−0.000, +0.029] | +0.024 [+0.006, +0.303] | +0.037 [+0.002, +0.433] | +0.373 [+0.008, +0.783] | −0.057 [−0.216, −0.003] | −0.001 [−0.015, −0.000] | +0.002 [+0.000, +0.014] | −0.056 [−0.213, −0.003] |
| Coupling set at +0.25 | below 1 | 301 | 15 | +0.453 [+0.394, +0.701] | +0.254 [+0.179, +0.405] | +0.551 [+0.468, +0.575] | +1.497 [+1.164, +1.576] | −0.895 [−0.944, −0.546] | −0.100 [−0.168, −0.029] | +0.574 [+0.301, +0.616] | −0.279 [−0.353, −0.138] |
| Coupling set at +0.25 | 1 to 3 | 530 | 15 | +0.556 [+0.090, +0.715] | +0.413 [+0.308, +0.509] | +0.790 [+0.409, +0.991] | +1.837 [+1.354, +2.016] | −0.672 [−0.940, −0.547] | +0.007 [−0.027, +0.159] | +0.339 [+0.103, +0.595] | −0.236 [−0.316, −0.192] |
| Coupling set at +0.25 | above 3 | 111 | 15 | +0.015 [+0.001, +0.083] | +0.041 [+0.003, +0.174] | +0.202 [+0.053, +1.213] | +0.447 [+0.268, +1.207] | −0.104 [−0.210, −0.001] | −0.002 [−0.041, +0.119] | +0.009 [+0.002, +0.041] | −0.059 [−0.178, −0.001] |

| Set | Reading | Units | Bases | Neutral's lead | Growth level | Karyotypes missing | Relative values |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | below 1 | 107 | 12 | +0.342 [−0.063, +0.846] | +0.031 [−0.185, +0.211] | +0.367 [+0.112, +0.878] | −0.062 [−0.090, −0.040] |
| Own landscapes | 1 to 3 | 192 | 12 | +0.170 [−0.052, +0.198] | −0.073 [−0.292, +0.050] | +0.226 [+0.082, +0.394] | −0.004 [−0.137, +0.032] |
| Own landscapes | above 3 | 40 | 12 | +0.198 [+0.002, +0.548] | +0.005 [−0.010, +0.047] | +0.075 [+0.002, +0.325] | −0.028 [−0.085, +0.000] |
| Coupled landscapes | below 1 | 164 | 6 | +1.077 [+0.828, +1.247] | +0.274 [+0.183, +0.351] | +0.821 [+0.647, +0.966] | −0.027 [−0.059, −0.003] |
| Coupled landscapes | 1 to 3 | 281 | 6 | +0.411 [+0.359, +0.642] | +0.072 [+0.045, +0.112] | +0.417 [+0.370, +0.593] | −0.071 [−0.104, −0.022] |
| Coupled landscapes | above 3 | 57 | 6 | +0.021 [−0.041, +0.174] | +0.006 [+0.001, +0.013] | +0.016 [−0.001, +0.130] | −0.000 [−0.047, +0.036] |
| Controls A | below 1 | 21 | 6 | +0.474 [+0.154, +1.175] | +0.202 [+0.059, +0.297] | +0.381 [+0.068, +0.912] | −0.034 [−0.080, −0.002] |
| Controls A | 1 to 3 | 42 | 6 | +0.304 [+0.066, +1.039] | +0.125 [+0.025, +0.232] | +0.268 [+0.041, +0.834] | −0.029 [−0.129, +0.042] |
| Controls A | above 3 | 9 | 6 | +0.133 [−0.024, +0.645] | +0.042 [+0.000, +0.104] | +0.068 [+0.004, +0.344] | +0.026 [−0.206, +0.372] |
| Controls B | below 1 | 20 | 5 | +0.314 [no interval] | +0.064 [no interval] | +0.089 [no interval] | −0.023 [no interval] |
| Controls B | 1 to 3 | 42 | 6 | +0.829 [+0.355, +1.616] | +0.013 [−0.051, +0.171] | +0.514 [+0.112, +1.331] | +0.066 [−0.039, +0.683] |
| Controls B | above 3 | 10 | 6 | +0.260 [+0.003, +3.670] | −0.000 [−0.072, +0.224] | +0.007 [−0.007, +2.712] | +0.004 [−0.001, +1.065] |

*Source: S `forecast/ua_part5_bins.tsv`.*

### B4. By design

| Set | Reading | Units | Bases | Starting cells lost | Lost on the way | Wrong values | Gap | Default KARST minus neutral | KARST's values minus equal, same map | Repair minus default KARST | Repair minus neutral |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | 11 days, depth 1 | 408 | 23 | +0.227 [+0.000, +0.742] | +0.232 [+0.096, +0.481] | +0.347 [+0.218, +0.668] | +1.610 [+1.146, +1.895] | −0.582 [−0.785, −0.105] | +0.068 [−0.027, +0.279] | +0.203 [+0.015, +0.357] | −0.271 [−0.549, −0.105] |
| Own landscapes | 11 days, depth 2 | 453 | 23 | +0.166 [+0.054, +0.324] | +0.128 [+0.073, +0.221] | +0.471 [+0.273, +0.551] | +1.073 [+0.908, +1.625] | −0.156 [−0.309, +0.006] | +0.131 [+0.058, +0.283] | +0.165 [+0.033, +0.251] | +0.054 [−0.116, +0.175] |
| Own landscapes | 11 days, depth 3 | 495 | 23 | +0.066 [+0.015, +0.152] | +0.034 [+0.024, +0.101] | +0.542 [+0.290, +0.745] | +0.857 [+0.695, +1.112] | +0.223 [−0.054, +0.357] | +0.333 [+0.111, +0.437] | +0.062 [+0.010, +0.099] | +0.221 [+0.047, +0.428] |
| Own landscapes | 26 days, depth 1 | 387 | 23 | +0.438 [+0.165, +0.482] | +0.311 [+0.032, +0.479] | +0.369 [+0.249, +0.681] | +1.645 [+0.937, +1.762] | −0.711 [−0.932, −0.384] | −0.028 [−0.081, +0.190] | +0.350 [+0.124, +0.538] | −0.365 [−0.386, −0.173] |
| Own landscapes | 26 days, depth 2 | 441 | 23 | +0.186 [+0.072, +0.253] | +0.143 [+0.048, +0.262] | +0.478 [+0.333, +0.945] | +1.233 [+0.881, +1.499] | −0.130 [−0.358, −0.022] | +0.120 [+0.003, +0.255] | +0.167 [+0.044, +0.263] | −0.025 [−0.115, +0.089] |
| Own landscapes | 26 days, depth 3 | 474 | 23 | +0.109 [+0.061, +0.218] | +0.056 [+0.014, +0.077] | +0.549 [+0.431, +0.764] | +0.976 [+0.870, +1.392] | +0.075 [−0.084, +0.241] | +0.198 [+0.119, +0.375] | +0.108 [+0.052, +0.157] | +0.092 [+0.023, +0.348] |
| Own landscapes | 70 days, depth 1 | 360 | 23 | +0.791 [+0.222, +1.235] | +0.193 [+0.059, +0.407] | +0.333 [+0.283, +0.506] | +1.879 [+1.101, +2.157] | −0.544 [−1.228, −0.148] | +0.226 [−0.036, +0.402] | +0.604 [+0.082, +0.742] | −0.135 [−0.485, +0.176] |
| Own landscapes | 70 days, depth 2 | 429 | 23 | +0.246 [+0.131, +0.672] | +0.166 [+0.088, +0.283] | +0.446 [+0.307, +0.677] | +1.213 [+1.006, +1.581] | −0.236 [−0.526, +0.035] | +0.181 [+0.036, +0.519] | +0.155 [+0.097, +0.455] | +0.035 [−0.110, +0.184] |
| Own landscapes | 70 days, depth 3 | 441 | 23 | +0.147 [+0.054, +0.264] | +0.033 [+0.008, +0.071] | +0.451 [+0.343, +0.781] | +0.978 [+0.578, +1.279] | −0.003 [−0.172, +0.315] | +0.213 [+0.093, +0.500] | +0.077 [+0.045, +0.181] | +0.138 [+0.038, +0.370] |
| Coupled landscapes together | 11 days, depth 1 | 360 | 15 | +0.723 [+0.631, +1.125] | +0.530 [+0.401, +0.932] | +0.158 [+0.098, +0.183] | +1.765 [+1.214, +2.130] | −1.189 [−1.543, −0.930] | −0.023 [−0.056, +0.002] | +0.470 [+0.273, +0.601] | −0.656 [−0.845, −0.592] |
| Coupled landscapes together | 11 days, depth 2 | 556 | 15 | +0.296 [+0.281, +0.497] | +0.289 [+0.240, +0.342] | +0.177 [+0.136, +0.295] | +0.890 [+0.690, +1.171] | −0.451 [−0.601, −0.347] | +0.018 [+0.005, +0.055] | +0.285 [+0.243, +0.418] | −0.169 [−0.215, −0.125] |
| Coupled landscapes together | 11 days, depth 3 | 579 | 15 | +0.190 [+0.119, +0.259] | +0.100 [+0.084, +0.145] | +0.281 [+0.245, +0.511] | +0.678 [+0.540, +0.892] | −0.068 [−0.226, +0.043] | +0.154 [+0.082, +0.198] | +0.181 [+0.133, +0.223] | +0.101 [+0.046, +0.159] |
| Coupled landscapes together | 26 days, depth 1 | 273 | 15 | +0.849 [+0.424, +1.407] | +0.531 [+0.382, +0.887] | +0.169 [+0.111, +0.354] | +1.711 [+1.455, +2.283] | −1.270 [−1.477, −0.943] | −0.060 [−0.068, −0.002] | +0.605 [+0.324, +0.721] | −0.774 [−0.803, −0.569] |
| Coupled landscapes together | 26 days, depth 2 | 516 | 15 | +0.457 [+0.307, +0.634] | +0.320 [+0.222, +0.425] | +0.375 [+0.189, +0.525] | +1.127 [+0.955, +1.278] | −0.599 [−0.909, −0.379] | −0.023 [−0.069, +0.048] | +0.367 [+0.239, +0.555] | −0.218 [−0.318, −0.054] |
| Coupled landscapes together | 26 days, depth 3 | 563 | 15 | +0.267 [+0.154, +0.356] | +0.189 [+0.074, +0.213] | +0.394 [+0.317, +0.682] | +0.894 [+0.862, +0.994] | −0.313 [−0.358, −0.025] | +0.031 [+0.007, +0.185] | +0.268 [+0.177, +0.315] | −0.029 [−0.064, +0.138] |
| Coupled landscapes together | 70 days, depth 1 | 198 | 14 | +0.948 [+0.309, +1.632] | +0.474 [+0.319, +0.652] | +0.628 [+0.496, +0.723] | +2.075 [+1.508, +2.689] | −1.248 [−1.642, −0.944] | −0.149 [−0.520, −0.054] | +0.518 [+0.130, +1.196] | −0.744 [−0.955, −0.517] |
| Coupled landscapes together | 70 days, depth 2 | 405 | 15 | +0.510 [+0.390, +0.726] | +0.375 [+0.368, +0.439] | +0.551 [+0.459, +0.598] | +1.468 [+1.289, +2.187] | −0.954 [−1.036, −0.640] | −0.128 [−0.200, −0.065] | +0.476 [+0.348, +0.634] | −0.357 [−0.467, −0.292] |
| Coupled landscapes together | 70 days, depth 3 | 534 | 15 | +0.217 [+0.172, +0.298] | +0.183 [+0.094, +0.232] | +0.619 [+0.497, +0.811] | +1.125 [+0.843, +1.273] | −0.374 [−0.536, −0.227] | −0.067 [−0.140, +0.026] | +0.212 [+0.153, +0.261] | −0.148 [−0.242, −0.038] |
| Coupling: strongest | 11 days, depth 1 | 36 | 8 | +0.099 [−0.029, +1.002] | +0.568 [+0.150, +0.857] | +0.085 [+0.045, +0.261] | +0.790 [+0.456, +1.718] | −0.657 [−1.343, −0.178] | −0.015 [−0.096, −0.002] | +0.153 [−0.009, +0.635] | −0.488 [−0.723, −0.251] |
| Coupling: strongest | 11 days, depth 2 | 91 | 15 | +0.290 [+0.083, +0.413] | +0.139 [+0.080, +0.228] | +0.043 [+0.016, +0.091] | +0.471 [+0.281, +0.611] | −0.370 [−0.474, −0.218] | +0.007 [−0.003, +0.045] | +0.252 [+0.098, +0.323] | −0.119 [−0.151, −0.090] |
| Coupling: strongest | 11 days, depth 3 | 105 | 15 | +0.190 [+0.082, +0.290] | +0.083 [+0.059, +0.123] | +0.078 [+0.047, +0.179] | +0.408 [+0.271, +0.582] | −0.156 [−0.317, −0.071] | +0.058 [+0.007, +0.087] | +0.153 [+0.107, +0.258] | +0.006 [−0.045, +0.051] |
| Coupling: strongest | 26 days, depth 1 | 15 | 4 | +0.825 [no interval] | +0.279 [no interval] | +0.042 [no interval] | +1.872 [no interval] | −1.493 [no interval] | −0.023 [no interval] | +0.547 [no interval] | −0.727 [no interval] |
| Coupling: strongest | 26 days, depth 2 | 73 | 13 | +0.432 [+0.287, +0.500] | +0.169 [+0.124, +0.352] | +0.043 [+0.015, +0.160] | +0.590 [+0.489, +1.025] | −0.507 [−0.585, −0.405] | −0.016 [−0.047, −0.003] | +0.332 [+0.245, +0.397] | −0.174 [−0.233, −0.116] |
| Coupling: strongest | 26 days, depth 3 | 91 | 14 | +0.336 [+0.249, +0.497] | +0.108 [+0.066, +0.193] | +0.104 [+0.049, +0.261] | +0.593 [+0.530, +0.771] | −0.408 [−0.480, −0.317] | −0.014 [−0.038, −0.002] | +0.360 [+0.246, +0.432] | −0.075 [−0.100, −0.060] |
| Coupling: strongest | 70 days, depth 1 | 18 | 4 | +2.221 [no interval] | +0.046 [no interval] | +0.271 [no interval] | +2.302 [no interval] | −1.928 [no interval] | −0.135 [no interval] | +1.088 [no interval] | −0.696 [no interval] |
| Coupling: strongest | 70 days, depth 2 | 30 | 7 | +0.337 [+0.017, +1.682] | +0.258 [+0.003, +0.618] | +0.086 [+0.032, +0.319] | +1.718 [+0.776, +2.022] | −0.708 [−1.586, −0.397] | −0.031 [−0.240, −0.020] | +0.246 [+0.057, +1.314] | −0.407 [−0.560, −0.260] |
| Coupling: strongest | 70 days, depth 3 | 78 | 11 | +0.151 [+0.077, +0.431] | +0.152 [+0.043, +0.245] | +0.150 [+0.115, +0.492] | +0.716 [+0.567, +1.307] | −0.519 [−0.615, −0.337] | −0.100 [−0.160, −0.075] | +0.297 [+0.048, +0.400] | −0.192 [−0.227, −0.135] |
| Coupling set at −0.50 | 11 days, depth 1 | 75 | 14 | +0.302 [+0.158, +0.666] | +0.357 [+0.213, +0.638] | +0.094 [+0.064, +0.155] | +0.829 [+0.638, +1.581] | −0.636 [−1.166, −0.565] | −0.039 [−0.066, +0.004] | +0.242 [+0.105, +0.440] | −0.559 [−0.711, −0.366] |
| Coupling set at −0.50 | 11 days, depth 2 | 111 | 14 | +0.391 [+0.203, +0.517] | +0.164 [+0.122, +0.288] | +0.125 [+0.060, +0.237] | +0.656 [+0.521, +0.999] | −0.377 [−0.598, −0.325] | +0.018 [−0.019, +0.079] | +0.255 [+0.148, +0.419] | −0.120 [−0.198, −0.099] |
| Coupling set at −0.50 | 11 days, depth 3 | 114 | 15 | +0.174 [+0.108, +0.278] | +0.123 [+0.076, +0.152] | +0.241 [+0.108, +0.322] | +0.621 [+0.437, +0.887] | −0.199 [−0.229, +0.082] | +0.101 [+0.043, +0.281] | +0.217 [+0.062, +0.239] | +0.041 [+0.021, +0.193] |
| Coupling set at −0.50 | 26 days, depth 1 | 48 | 10 | +0.631 [+0.238, +1.989] | +0.368 [+0.096, +0.873] | +0.059 [+0.004, +0.160] | +1.460 [+1.127, +3.100] | −1.298 [−2.018, −0.801] | −0.006 [−0.047, +0.001] | +0.470 [+0.184, +0.810] | −0.755 [−1.091, −0.589] |
| Coupling set at −0.50 | 26 days, depth 2 | 98 | 14 | +0.406 [+0.126, +0.622] | +0.221 [+0.099, +0.305] | +0.240 [+0.062, +0.388] | +0.890 [+0.637, +1.324] | −0.654 [−0.720, −0.263] | −0.004 [−0.066, +0.051] | +0.339 [+0.146, +0.485] | −0.175 [−0.300, −0.061] |
| Coupling set at −0.50 | 26 days, depth 3 | 112 | 15 | +0.300 [+0.172, +0.390] | +0.137 [+0.051, +0.231] | +0.235 [+0.099, +0.300] | +0.830 [+0.420, +0.919] | −0.303 [−0.473, −0.006] | +0.013 [−0.000, +0.168] | +0.283 [+0.144, +0.442] | −0.036 [−0.062, +0.096] |
| Coupling set at −0.50 | 70 days, depth 1 | 27 | 6 | +1.073 [+0.136, +3.091] | +1.175 [+0.090, +2.998] | +0.230 [+0.084, +0.790] | +2.676 [+1.829, +5.162] | −1.738 [−3.602, −1.302] | −0.066 [−0.472, +0.132] | +1.242 [+0.211, +3.239] | −0.667 [−1.220, −0.062] |
| Coupling set at −0.50 | 70 days, depth 2 | 57 | 11 | +0.541 [+0.245, +1.011] | +0.402 [+0.190, +0.592] | +0.337 [+0.177, +0.561] | +1.456 [+0.924, +1.990] | −0.635 [−1.174, −0.556] | −0.096 [−0.184, +0.128] | +0.686 [+0.196, +0.875] | −0.360 [−0.555, +0.089] |
| Coupling set at −0.50 | 70 days, depth 3 | 99 | 13 | +0.214 [+0.170, +0.488] | +0.218 [+0.161, +0.298] | +0.434 [+0.340, +0.601] | +1.150 [+0.782, +1.513] | −0.462 [−0.797, −0.343] | −0.125 [−0.175, −0.121] | +0.287 [+0.142, +0.496] | −0.259 [−0.301, −0.177] |
| Coupling set at −0.25 | 11 days, depth 1 | 72 | 15 | +0.870 [+0.411, +1.411] | +0.452 [+0.296, +0.800] | +0.073 [+0.054, +0.131] | +1.327 [+0.933, +2.745] | −0.948 [−1.788, −0.762] | −0.036 [−0.064, −0.009] | +0.467 [+0.194, +0.809] | −0.652 [−0.892, −0.459] |
| Coupling set at −0.25 | 11 days, depth 2 | 117 | 15 | +0.263 [+0.123, +0.390] | +0.304 [+0.229, +0.424] | +0.186 [+0.149, +0.259] | +0.769 [+0.648, +0.868] | −0.435 [−0.549, −0.267] | +0.017 [−0.028, +0.042] | +0.235 [+0.176, +0.364] | −0.185 [−0.204, −0.089] |
| Coupling set at −0.25 | 11 days, depth 3 | 120 | 15 | +0.164 [+0.041, +0.207] | +0.114 [+0.060, +0.222] | +0.276 [+0.215, +0.514] | +0.662 [+0.532, +0.856] | −0.142 [−0.228, −0.079] | +0.132 [−0.001, +0.207] | +0.177 [+0.053, +0.237] | +0.062 [−0.049, +0.139] |
| Coupling set at −0.25 | 26 days, depth 1 | 57 | 14 | +1.109 [+0.503, +1.762] | +0.207 [+0.093, +0.438] | +0.050 [+0.013, +0.364] | +1.639 [+1.343, +2.262] | −1.290 [−1.597, −0.888] | −0.028 [−0.075, −0.007] | +0.585 [+0.205, +0.973] | −0.770 [−0.910, −0.527] |
| Coupling set at −0.25 | 26 days, depth 2 | 111 | 15 | +0.421 [+0.154, +0.629] | +0.280 [+0.096, +0.424] | +0.156 [+0.104, +0.271] | +0.915 [+0.653, +1.127] | −0.591 [−0.824, −0.396] | −0.018 [−0.050, +0.026] | +0.383 [+0.182, +0.579] | −0.232 [−0.295, −0.163] |
| Coupling set at −0.25 | 26 days, depth 3 | 120 | 15 | +0.161 [+0.100, +0.346] | +0.155 [+0.099, +0.236] | +0.261 [+0.190, +0.440] | +0.720 [+0.587, +0.822] | −0.232 [−0.376, −0.181] | +0.017 [−0.026, +0.104] | +0.251 [+0.128, +0.287] | −0.029 [−0.089, +0.026] |
| Coupling set at −0.25 | 70 days, depth 1 | 42 | 9 | +1.997 [+0.095, +3.105] | +0.413 [+0.014, +1.736] | +0.379 [+0.037, +0.723] | +3.130 [+1.397, +4.892] | −2.127 [−3.350, −0.377] | −0.029 [−0.669, +0.029] | +0.627 [+0.126, +2.301] | −1.098 [−1.474, −0.108] |
| Coupling set at −0.25 | 70 days, depth 2 | 90 | 13 | +0.333 [+0.094, +1.087] | +0.350 [+0.194, +0.439] | +0.324 [+0.256, +0.404] | +0.911 [+0.827, +1.526] | −0.719 [−1.221, −0.316] | −0.088 [−0.171, +0.135] | +0.266 [+0.099, +0.528] | −0.342 [−0.447, −0.218] |
| Coupling set at −0.25 | 70 days, depth 3 | 117 | 15 | +0.127 [+0.057, +0.241] | +0.183 [+0.077, +0.245] | +0.404 [+0.300, +0.533] | +0.817 [+0.494, +1.003] | −0.346 [−0.494, +0.064] | −0.086 [−0.123, +0.073] | +0.136 [+0.050, +0.303] | −0.168 [−0.239, +0.067] |
| Coupling set at 0 | 11 days, depth 1 | 84 | 15 | +0.893 [+0.371, +1.959] | +0.633 [+0.420, +1.259] | +0.054 [+0.031, +0.130] | +2.426 [+1.732, +2.885] | −1.731 [−1.934, −1.334] | −0.009 [−0.017, +0.031] | +0.796 [+0.306, +0.997] | −0.989 [−1.028, −0.741] |
| Coupling set at 0 | 11 days, depth 2 | 117 | 15 | +0.285 [+0.183, +0.372] | +0.257 [+0.137, +0.335] | +0.210 [+0.162, +0.641] | +0.955 [+0.731, +1.349] | −0.461 [−0.544, −0.372] | +0.026 [−0.039, +0.067] | +0.289 [+0.152, +0.351] | −0.188 [−0.263, −0.105] |
| Coupling set at 0 | 11 days, depth 3 | 120 | 15 | +0.119 [+0.085, +0.276] | +0.107 [+0.063, +0.175] | +0.343 [+0.250, +0.566] | +0.780 [+0.597, +1.066] | −0.017 [−0.167, +0.090] | +0.177 [+0.117, +0.279] | +0.151 [+0.085, +0.211] | +0.144 [+0.024, +0.239] |
| Coupling set at 0 | 26 days, depth 1 | 78 | 13 | +0.568 [+0.035, +1.123] | +0.567 [+0.165, +1.394] | +0.301 [+0.197, +0.406] | +1.866 [+1.498, +3.278] | −1.156 [−2.035, −1.052] | −0.075 [−0.146, −0.000] | +0.560 [+0.169, +1.002] | −0.815 [−1.018, −0.721] |
| Coupling set at 0 | 26 days, depth 2 | 114 | 15 | +0.318 [+0.193, +0.384] | +0.266 [+0.166, +0.455] | +0.350 [+0.252, +0.933] | +1.166 [+0.809, +1.248] | −0.538 [−0.734, −0.237] | −0.027 [−0.089, +0.016] | +0.269 [+0.107, +0.444] | −0.244 [−0.364, −0.109] |
| Coupling set at 0 | 26 days, depth 3 | 120 | 15 | +0.137 [+0.016, +0.256] | +0.180 [+0.048, +0.255] | +0.551 [+0.355, +1.179] | +1.050 [+0.834, +1.311] | −0.289 [−0.423, +0.137] | +0.024 [−0.015, +0.133] | +0.186 [+0.079, +0.261] | −0.064 [−0.093, +0.141] |
| Coupling set at 0 | 70 days, depth 1 | 51 | 10 | +0.231 [+0.010, +2.103] | +0.256 [+0.125, +0.760] | +0.563 [+0.485, +0.712] | +1.626 [+1.019, +3.217] | −0.855 [−1.808, −0.607] | −0.305 [−0.454, +0.071] | +0.150 [−0.049, +1.177] | −0.599 [−0.859, −0.417] |
| Coupling set at 0 | 70 days, depth 2 | 114 | 15 | +0.583 [+0.194, +0.777] | +0.415 [+0.101, +0.526] | +0.514 [+0.344, +0.648] | +1.642 [+1.300, +1.876] | −0.666 [−1.129, −0.486] | −0.127 [−0.224, −0.083] | +0.494 [+0.317, +0.621] | −0.383 [−0.508, −0.097] |
| Coupling set at 0 | 70 days, depth 3 | 120 | 15 | +0.191 [+0.032, +0.386] | +0.131 [+0.040, +0.176] | +0.617 [+0.523, +0.864] | +1.042 [+0.804, +1.294] | −0.327 [−0.538, −0.043] | −0.055 [−0.132, +0.149] | +0.169 [+0.032, +0.362] | −0.147 [−0.198, +0.099] |
| Coupling set at +0.25 | 11 days, depth 1 | 93 | 14 | +0.609 [+0.144, +1.424] | +0.413 [+0.174, +0.755] | +0.255 [+0.116, +0.488] | +1.553 [+0.937, +2.454] | −0.822 [−1.511, −0.484] | −0.022 [−0.055, −0.007] | +0.192 [+0.088, +0.690] | −0.626 [−0.757, −0.408] |
| Coupling set at +0.25 | 11 days, depth 2 | 120 | 15 | +0.335 [+0.027, +0.779] | +0.400 [+0.218, +0.510] | +0.289 [+0.178, +0.555] | +1.223 [+0.830, +1.971] | −0.425 [−0.771, −0.151] | +0.035 [−0.014, +0.099] | +0.276 [+0.036, +0.552] | −0.179 [−0.321, −0.056] |
| Coupling set at +0.25 | 11 days, depth 3 | 120 | 15 | +0.093 [+0.012, +0.295] | +0.107 [+0.024, +0.122] | +0.474 [+0.359, +1.118] | +0.844 [+0.683, +1.243] | −0.033 [−0.303, +0.288] | +0.184 [+0.100, +0.317] | +0.132 [+0.012, +0.273] | +0.136 [−0.000, +0.354] |
| Coupling set at +0.25 | 26 days, depth 1 | 75 | 14 | +0.484 [+0.165, +1.168] | +0.302 [+0.126, +0.664] | +0.159 [+0.088, +0.421] | +1.511 [+1.125, +2.498] | −0.905 [−1.346, −0.436] | +0.005 [−0.060, +0.092] | +0.484 [+0.146, +0.594] | −0.577 [−0.809, −0.283] |
| Coupling set at +0.25 | 26 days, depth 2 | 120 | 15 | +0.452 [+0.037, +0.889] | +0.298 [+0.219, +0.561] | +0.473 [+0.236, +0.934] | +1.480 [+1.223, +1.869] | −0.645 [−1.036, −0.067] | −0.027 [−0.063, +0.202] | +0.339 [+0.202, +0.757] | −0.198 [−0.348, +0.063] |
| Coupling set at +0.25 | 26 days, depth 3 | 120 | 15 | +0.110 [+0.010, +0.390] | +0.084 [+0.031, +0.208] | +0.820 [+0.383, +0.954] | +1.022 [+0.899, +1.548] | −0.122 [−0.338, +0.250] | +0.028 [−0.044, +0.216] | +0.150 [+0.013, +0.245] | −0.020 [−0.093, +0.266] |
| Coupling set at +0.25 | 70 days, depth 1 | 60 | 12 | +0.259 [+0.000, +0.843] | +0.598 [+0.069, +1.144] | +0.948 [+0.420, +1.449] | +1.856 [+1.454, +2.758] | −1.085 [−1.327, −0.488] | −0.130 [−0.633, +0.084] | +0.095 [−0.057, +0.767] | −0.725 [−0.973, −0.113] |
| Coupling set at +0.25 | 70 days, depth 2 | 114 | 15 | +0.243 [+0.017, +0.418] | +0.165 [+0.025, +0.416] | +0.692 [+0.572, +1.317] | +1.669 [+1.342, +1.812] | −0.701 [−1.048, −0.168] | −0.199 [−0.227, +0.133] | +0.234 [−0.003, +0.499] | −0.414 [−0.467, +0.066] |
| Coupling set at +0.25 | 70 days, depth 3 | 120 | 15 | +0.065 [+0.012, +0.212] | +0.102 [+0.047, +0.137] | +0.843 [+0.740, +1.522] | +1.280 [+0.948, +1.654] | −0.191 [−0.457, +0.270] | −0.100 [−0.204, +0.314] | +0.097 [+0.008, +0.209] | −0.182 [−0.326, +0.268] |

| Set | Reading | Units | Bases | Neutral's lead | Growth level | Karyotypes missing | Relative values |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | 11 days, depth 1 | 30 | 8 | +0.466 [−0.075, +0.742] | +0.133 [−0.037, +0.228] | +0.180 [+0.003, +0.575] | −0.019 [−0.252, +0.012] |
| Own landscapes | 11 days, depth 2 | 42 | 11 | +0.037 [−0.586, +0.453] | +0.016 [−0.043, +0.160] | +0.201 [+0.001, +0.467] | −0.039 [−0.768, −0.001] |
| Own landscapes | 11 days, depth 3 | 48 | 12 | +0.155 [+0.040, +0.294] | +0.010 [−0.044, +0.077] | +0.120 [+0.032, +0.327] | −0.040 [−0.154, +0.033] |
| Own landscapes | 26 days, depth 1 | 36 | 11 | +0.150 [−0.759, +0.882] | −0.107 [−0.614, +0.154] | +0.022 [−0.000, +0.216] | −0.109 [−0.298, +0.079] |
| Own landscapes | 26 days, depth 2 | 27 | 9 | +0.697 [+0.025, +1.435] | +0.172 [+0.016, +0.220] | +0.424 [+0.125, +0.713] | −0.007 [−0.191, +1.086] |
| Own landscapes | 26 days, depth 3 | 54 | 12 | +0.150 [−0.304, +0.475] | +0.013 [−0.148, +0.114] | +0.075 [+0.019, +0.140] | +0.000 [−0.197, +0.165] |
| Own landscapes | 70 days, depth 1 | 24 | 7 | +0.114 [−0.164, +2.801] | −0.118 [−0.279, +0.452] | +0.606 [+0.000, +2.275] | −0.023 [−0.028, +0.096] |
| Own landscapes | 70 days, depth 2 | 36 | 9 | +0.246 [−0.348, +1.106] | −0.055 [−0.747, +0.456] | +0.108 [+0.000, +0.927] | +0.000 [−0.145, +0.157] |
| Own landscapes | 70 days, depth 3 | 42 | 12 | −0.087 [−0.815, +0.180] | −0.235 [−0.648, +0.173] | +0.003 [−0.007, +0.275] | −0.037 [−0.249, +0.012] |
| Coupled landscapes | 11 days, depth 1 | 33 | 5 | +1.118 [no interval] | +0.123 [no interval] | +0.990 [no interval] | +0.001 [no interval] |
| Coupled landscapes | 11 days, depth 2 | 77 | 6 | +0.463 [+0.261, +0.806] | +0.064 [+0.044, +0.085] | +0.450 [+0.253, +0.767] | −0.041 [−0.073, −0.018] |
| Coupled landscapes | 11 days, depth 3 | 63 | 6 | +0.020 [−0.175, +0.351] | +0.076 [+0.065, +0.121] | +0.157 [+0.080, +0.361] | −0.223 [−0.360, −0.082] |
| Coupled landscapes | 26 days, depth 1 | 24 | 6 | +1.366 [+0.497, +1.939] | +0.179 [+0.159, +0.266] | +1.199 [+0.253, +1.737] | +0.001 [−0.012, +0.021] |
| Coupled landscapes | 26 days, depth 2 | 78 | 6 | +0.580 [+0.305, +0.978] | +0.136 [+0.048, +0.189] | +0.453 [+0.293, +0.909] | −0.044 [−0.134, +0.014] |
| Coupled landscapes | 26 days, depth 3 | 66 | 6 | +0.307 [+0.148, +0.474] | +0.094 [+0.031, +0.149] | +0.275 [+0.154, +0.468] | −0.095 [−0.141, −0.007] |
| Coupled landscapes | 70 days, depth 1 | 12 | 4 | +1.046 [no interval] | +0.731 [no interval] | +0.240 [no interval] | +0.007 [no interval] |
| Coupled landscapes | 70 days, depth 2 | 66 | 6 | +1.128 [+0.903, +1.364] | +0.198 [+0.114, +0.328] | +0.945 [+0.678, +1.088] | −0.002 [−0.029, +0.075] |
| Coupled landscapes | 70 days, depth 3 | 83 | 6 | +0.454 [+0.161, +0.525] | +0.114 [−0.003, +0.192] | +0.221 [+0.124, +0.386] | +0.022 [−0.012, +0.095] |
| Controls A | 11 days, depth 1 | 9 | 3 | +1.292 [no interval] | +0.051 [no interval] | +1.057 [no interval] | +0.130 [no interval] |
| Controls A | 11 days, depth 2 | 12 | 4 | +0.034 [no interval] | +0.070 [no interval] | −0.004 [no interval] | −0.016 [no interval] |
| Controls A | 11 days, depth 3 | 6 | 2 | −0.037 [no interval] | +0.057 [no interval] | +0.139 [no interval] | −0.233 [no interval] |
| Controls A | 26 days, depth 1 | 6 | 2 | +1.435 [no interval] | +0.243 [no interval] | +1.226 [no interval] | −0.034 [no interval] |
| Controls A | 26 days, depth 2 | 6 | 2 | +0.156 [no interval] | +0.242 [no interval] | +0.122 [no interval] | −0.208 [no interval] |
| Controls A | 26 days, depth 3 | 15 | 5 | +0.114 [no interval] | +0.168 [no interval] | +0.105 [no interval] | −0.002 [no interval] |
| Controls A | 70 days, depth 1 | 3 | 1 | +2.255 [no interval] | +0.465 [no interval] | +1.823 [no interval] | −0.033 [no interval] |
| Controls A | 70 days, depth 2 | 6 | 2 | +0.830 [no interval] | +0.302 [no interval] | +0.519 [no interval] | +0.009 [no interval] |
| Controls A | 70 days, depth 3 | 9 | 3 | +0.955 [no interval] | +0.201 [no interval] | +0.783 [no interval] | −0.029 [no interval] |
| Controls B | 11 days, depth 1 | 9 | 3 | +1.577 [no interval] | +0.034 [no interval] | +1.545 [no interval] | +0.029 [no interval] |
| Controls B | 11 days, depth 2 | 15 | 5 | +0.357 [no interval] | +0.009 [no interval] | +0.339 [no interval] | +0.022 [no interval] |
| Controls B | 11 days, depth 3 | 6 | 2 | −0.017 [no interval] | +0.024 [no interval] | +0.081 [no interval] | −0.122 [no interval] |
| Controls B | 26 days, depth 1 | 6 | 2 | +0.274 [no interval] | +0.147 [no interval] | +0.145 [no interval] | −0.018 [no interval] |
| Controls B | 26 days, depth 2 | 6 | 2 | +0.857 [no interval] | −0.008 [no interval] | −0.036 [no interval] | +0.901 [no interval] |
| Controls B | 26 days, depth 3 | 12 | 4 | +0.792 [no interval] | +0.045 [no interval] | +0.132 [no interval] | +0.121 [no interval] |
| Controls B | 70 days, depth 1 | 3 | 1 | +0.661 [no interval] | +0.572 [no interval] | +0.042 [no interval] | +0.047 [no interval] |
| Controls B | 70 days, depth 2 | 6 | 2 | +0.435 [no interval] | +0.182 [no interval] | +0.125 [no interval] | +0.128 [no interval] |
| Controls B | 70 days, depth 3 | 9 | 3 | −0.031 [no interval] | −0.093 [no interval] | +0.001 [no interval] | +0.127 [no interval] |

*Source: S `forecast/ua_part5_design.tsv`.*

### B5. Error of the relative values

| Set | Reading | Units | Bases | KARST's values | Equal, same map | Repair's map | Equal, repair's map | Neutral's map | Ratio | Cells on KARST's map, % | on the repair's, % | on neutral's, % |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | day 11 | 1,294 | 23 | 1.4 [0.9, 1.6] | 2.4 [1.8, 3.4] | 1.4 [1.1, 1.8] | 2.5 [1.8, 3.5] | 2.5 [1.8, 3.4] | 0.59 [0.50, 0.62] | 78 [66, 93] | 83 [73, 95] | 83 [79, 97] |
| Own landscapes | day 26 | 1,280 | 23 | 6.6 [5.7, 7.5] | 9.5 [8.6, 11.6] | 7.5 [6.2, 9.3] | 9.5 [8.9, 14.3] | 10.1 [9.0, 14.8] | 0.68 [0.66, 0.71] | 68 [58, 87] | 74 [61, 90] | 79 [69, 94] |
| Own landscapes | day 70 | 1,142 | 23 | 25.5 [22.1, 33.3] | 34.6 [31.7, 41.0] | 28.6 [25.1, 33.9] | 39.0 [34.7, 43.9] | 40.2 [35.3, 45.6] | 0.73 [0.67, 0.79] | 47 [33, 59] | 49 [36, 64] | 51 [40, 68] |
| Own landscapes | below 1 | 1,250 | 23 | 3.1 [2.4, 5.7] | 4.8 [4.1, 7.9] | 3.1 [2.5, 5.8] | 5.0 [4.2, 8.0] | 5.2 [4.2, 8.0] | 0.67 [0.65, 0.72] | 76 [63, 88] | 81 [69, 93] | 85 [74, 96] |
| Own landscapes | 1 to 3 | 2,079 | 23 | 12.7 [10.6, 15.3] | 17.4 [14.6, 21.8] | 13.6 [11.1, 16.0] | 17.4 [15.7, 22.8] | 18.3 [16.4, 23.1] | 0.71 [0.66, 0.75] | 63 [52, 80] | 68 [57, 81] | 72 [63, 85] |
| Own landscapes | above 3 | 387 | 22 | 24.5 [18.7, 30.5] | 34.2 [26.6, 37.3] | 26.4 [19.7, 32.2] | 34.9 [30.1, 39.5] | 37.2 [32.0, 41.3] | 0.75 [0.70, 0.79] | 41 [28, 55] | 41 [29, 55] | 46 [34, 59] |
| Coupled landscapes together | day 11 | 1,330 | 15 | 5.6 [4.1, 8.1] | 6.7 [4.6, 9.7] | 5.9 [4.2, 8.3] | 6.7 [4.6, 10.3] | 6.9 [5.0, 10.7] | 0.90 [0.84, 0.92] | 51 [43, 61] | 59 [52, 66] | 67 [62, 74] |
| Coupled landscapes together | day 26 | 1,259 | 15 | 16.2 [13.8, 22.8] | 18.4 [15.1, 25.0] | 17.6 [14.7, 23.9] | 19.3 [15.9, 25.7] | 23.1 [18.0, 28.0] | 0.90 [0.87, 0.92] | 33 [25, 48] | 38 [29, 50] | 43 [35, 55] |
| Coupled landscapes together | day 70 | 740 | 15 | 39.8 [32.5, 52.8] | 43.3 [35.8, 56.0] | 41.0 [33.0, 55.5] | 44.1 [36.1, 58.4] | 53.3 [43.7, 67.5] | 0.92 [0.91, 0.94] | 7 [3, 23] | 8 [3, 24] | 10 [5, 28] |
| Coupled landscapes together | below 1 | 1,208 | 15 | 13.3 [9.1, 15.8] | 14.5 [9.6, 17.4] | 13.5 [9.4, 16.6] | 14.9 [9.9, 18.4] | 15.4 [10.5, 20.1] | 0.93 [0.90, 0.94] | 52 [45, 62] | 59 [52, 67] | 65 [60, 74] |
| Coupled landscapes together | 1 to 3 | 1,905 | 15 | 18.4 [14.3, 21.1] | 20.7 [16.4, 24.6] | 19.6 [15.4, 22.1] | 21.4 [17.0, 25.3] | 25.5 [21.7, 28.5] | 0.90 [0.87, 0.92] | 25 [22, 42] | 29 [25, 44] | 35 [31, 49] |
| Coupled landscapes together | above 3 | 216 | 14 | 21.5 [13.3, 45.6] | 25.5 [14.7, 51.5] | 25.1 [15.3, 48.0] | 26.8 [15.5, 53.5] | 35.1 [20.7, 56.8] | 0.89 [0.85, 0.92] | 2 [0, 5] | 2 [1, 5] | 3 [1, 7] |
| Coupling: strongest | day 11 | 176 | 15 | 5.2 [3.3, 6.5] | 5.8 [3.6, 7.6] | 5.7 [4.2, 8.1] | 6.1 [4.4, 8.5] | 8.4 [5.4, 9.1] | 0.91 [0.86, 0.95] | 26 [11, 37] | 34 [21, 45] | 40 [26, 49] |
| Coupling: strongest | day 26 | 148 | 15 | 10.0 [2.4, 15.5] | 10.6 [6.1, 17.0] | 12.4 [7.0, 18.9] | 11.7 [7.5, 19.6] | 13.5 [9.6, 23.6] | 0.87 [0.79, 0.92] | 5 [0, 9] | 8 [0, 11] | 11 [1, 16] |
| Coupling: strongest | day 70 | 37 | 7 | 18.8 [16.0, 31.4] | 21.3 [14.2, 29.6] | 20.3 [16.1, 31.4] | 23.2 [14.1, 29.7] | 30.4 [18.4, 75.8] | 0.91 [0.88, 1.06] | 0 [0, 0] | 0 [0, 0] | 0 [0, 1] |
| Coupling: strongest | below 1 | 142 | 15 | 8.8 [2.9, 14.0] | 9.4 [3.1, 14.1] | 9.8 [4.7, 14.7] | 10.7 [4.9, 14.7] | 10.8 [7.7, 18.9] | 0.96 [0.94, 1.00] | 20 [11, 23] | 27 [23, 33] | 30 [28, 38] |
| Coupling: strongest | 1 to 3 | 208 | 15 | 6.6 [3.1, 9.6] | 7.6 [4.5, 11.0] | 7.8 [5.9, 11.9] | 8.1 [5.1, 12.1] | 10.0 [7.6, 16.7] | 0.86 [0.72, 0.92] | 9 [4, 15] | 12 [6, 18] | 16 [7, 20] |
| Coupling: strongest | above 3 | 11 | 3 | 11.5 [no interval] | 17.5 [no interval] | 14.6 [no interval] | 19.2 [no interval] | 24.7 [no interval] | 0.66 [no interval] | 0 [0, 0] | 0 [0, 0] | 0 [0, 0] |
| Coupling set at −0.50 | day 11 | 252 | 15 | 5.1 [3.5, 8.0] | 6.1 [3.2, 9.3] | 7.6 [3.9, 8.2] | 7.7 [3.5, 9.5] | 8.5 [4.0, 9.7] | 0.92 [0.84, 0.96] | 40 [34, 51] | 48 [44, 62] | 59 [51, 71] |
| Coupling set at −0.50 | day 26 | 228 | 15 | 12.1 [7.9, 19.5] | 13.1 [9.0, 23.0] | 13.3 [8.9, 22.7] | 13.9 [9.8, 24.5] | 19.0 [10.6, 27.3] | 0.90 [0.79, 0.92] | 14 [5, 27] | 19 [8, 33] | 24 [14, 40] |
| Coupling set at −0.50 | day 70 | 98 | 11 | 33.8 [23.4, 101.6] | 36.2 [20.0, 108.5] | 34.8 [22.4, 103.2] | 36.2 [19.7, 108.4] | 45.4 [19.7, 109.5] | 0.93 [0.90, 0.98] | 1 [0, 2] | 1 [0, 2] | 1 [0, 4] |
| Coupling set at −0.50 | below 1 | 210 | 15 | 11.7 [4.9, 14.1] | 12.1 [5.5, 16.1] | 12.6 [5.6, 14.3] | 12.7 [6.1, 16.8] | 13.1 [6.6, 17.1] | 0.95 [0.90, 0.98] | 34 [23, 47] | 41 [29, 54] | 50 [34, 62] |
| Coupling set at −0.50 | 1 to 3 | 340 | 15 | 9.4 [6.0, 21.2] | 11.3 [7.6, 24.3] | 11.0 [7.5, 24.2] | 11.8 [8.4, 27.8] | 16.4 [9.1, 31.1] | 0.89 [0.84, 0.92] | 17 [9, 27] | 21 [12, 30] | 26 [15, 34] |
| Coupling set at −0.50 | above 3 | 28 | 8 | 24.5 [8.9, 87.3] | 27.9 [7.7, 92.8] | 24.5 [13.9, 87.3] | 27.9 [8.2, 92.8] | 29.0 [12.2, 91.5] | 0.92 [0.87, 0.98] | 0 [0, 3] | 0 [0, 3] | 0 [0, 4] |
| Coupling set at −0.25 | day 11 | 282 | 15 | 5.9 [3.6, 7.1] | 6.6 [4.3, 7.6] | 6.3 [3.7, 7.3] | 6.9 [4.4, 7.7] | 7.2 [4.5, 7.8] | 0.90 [0.80, 0.93] | 53 [43, 58] | 61 [51, 64] | 68 [58, 75] |
| Coupling set at −0.25 | day 26 | 272 | 15 | 17.0 [12.9, 20.7] | 18.2 [14.9, 21.8] | 17.7 [13.3, 22.4] | 19.0 [15.0, 24.1] | 20.1 [17.4, 25.2] | 0.90 [0.88, 0.93] | 29 [19, 44] | 31 [24, 50] | 39 [32, 56] |
| Coupling set at −0.25 | day 70 | 142 | 13 | 20.9 [16.3, 27.3] | 23.7 [19.7, 33.1] | 20.8 [18.7, 28.8] | 23.6 [21.6, 34.3] | 35.4 [22.4, 62.7] | 0.90 [0.86, 0.96] | 1 [0, 6] | 1 [0, 6] | 1 [0, 7] |
| Coupling set at −0.25 | below 1 | 261 | 15 | 12.6 [8.4, 14.6] | 14.7 [9.6, 15.4] | 13.0 [9.5, 14.9] | 14.9 [10.5, 15.7] | 15.2 [11.0, 15.9] | 0.92 [0.86, 0.95] | 47 [42, 64] | 54 [48, 69] | 61 [57, 74] |
| Coupling set at −0.25 | 1 to 3 | 398 | 15 | 12.1 [10.2, 16.9] | 13.8 [11.9, 17.4] | 13.4 [11.4, 19.9] | 15.0 [12.6, 20.1] | 17.8 [14.4, 26.3] | 0.88 [0.81, 0.92] | 21 [18, 39] | 24 [21, 44] | 29 [26, 49] |
| Coupling set at −0.25 | above 3 | 37 | 10 | 16.3 [7.2, 37.4] | 15.7 [8.1, 44.8] | 16.4 [9.4, 38.6] | 16.1 [8.1, 46.0] | 16.8 [7.3, 58.7] | 0.89 [0.80, 1.03] | 0 [0, 3] | 0 [0, 3] | 0 [0, 4] |
| Coupling set at 0 | day 11 | 306 | 15 | 5.0 [4.7, 10.3] | 6.3 [5.4, 11.8] | 5.8 [4.8, 10.5] | 6.5 [5.5, 12.0] | 6.6 [5.5, 12.3] | 0.88 [0.85, 0.91] | 60 [53, 72] | 67 [62, 76] | 72 [69, 84] |
| Coupling set at 0 | day 26 | 300 | 15 | 19.3 [17.5, 25.6] | 22.5 [19.8, 28.1] | 19.8 [18.6, 26.1] | 22.7 [20.3, 28.6] | 23.4 [20.7, 30.1] | 0.91 [0.88, 0.92] | 47 [30, 50] | 52 [36, 58] | 58 [43, 68] |
| Coupling set at 0 | day 70 | 217 | 15 | 41.2 [24.2, 52.8] | 47.8 [25.8, 56.0] | 44.3 [25.9, 53.8] | 49.1 [27.6, 56.7] | 51.8 [43.4, 68.6] | 0.92 [0.86, 0.94] | 9 [0, 22] | 10 [1, 24] | 13 [1, 31] |
| Coupling set at 0 | below 1 | 294 | 15 | 12.4 [9.4, 14.9] | 13.7 [10.6, 16.2] | 12.5 [9.6, 15.0] | 13.8 [10.6, 16.3] | 13.9 [10.6, 16.6] | 0.91 [0.88, 0.93] | 61 [49, 72] | 68 [62, 79] | 72 [68, 86] |
| Coupling set at 0 | 1 to 3 | 464 | 15 | 24.7 [18.4, 29.7] | 26.4 [20.5, 32.2] | 25.6 [20.2, 29.9] | 27.1 [21.8, 32.7] | 32.5 [27.1, 36.2] | 0.92 [0.90, 0.93] | 32 [20, 42] | 37 [23, 48] | 43 [27, 58] |
| Coupling set at 0 | above 3 | 65 | 14 | 19.3 [11.4, 31.5] | 23.3 [12.5, 36.2] | 21.9 [13.4, 35.9] | 24.6 [13.0, 36.5] | 32.5 [17.2, 47.5] | 0.88 [0.77, 0.96] | 1 [0, 3] | 1 [0, 3] | 5 [0, 7] |
| Coupling set at +0.25 | day 11 | 314 | 15 | 4.6 [4.0, 9.0] | 5.4 [4.8, 10.7] | 4.6 [4.1, 8.9] | 5.3 [4.9, 11.1] | 5.5 [5.0, 11.1] | 0.83 [0.77, 0.91] | 65 [55, 76] | 72 [65, 80] | 80 [75, 84] |
| Coupling set at +0.25 | day 26 | 311 | 15 | 17.9 [15.1, 24.5] | 20.1 [17.6, 26.5] | 18.3 [16.0, 25.6] | 21.3 [18.2, 27.4] | 22.3 [19.2, 28.7] | 0.87 [0.83, 0.93] | 49 [41, 77] | 58 [46, 82] | 68 [52, 89] |
| Coupling set at +0.25 | day 70 | 246 | 15 | 49.7 [33.4, 63.0] | 54.9 [37.8, 70.0] | 49.6 [35.6, 63.4] | 55.7 [39.2, 70.2] | 56.8 [46.4, 75.0] | 0.91 [0.88, 0.94] | 22 [6, 39] | 23 [7, 44] | 27 [9, 54] |
| Coupling set at +0.25 | below 1 | 301 | 15 | 11.1 [9.2, 14.9] | 12.4 [10.6, 16.0] | 11.1 [9.5, 15.1] | 12.4 [10.9, 16.1] | 12.4 [11.0, 16.3] | 0.87 [0.86, 0.92] | 70 [63, 83] | 78 [69, 91] | 83 [76, 95] |
| Coupling set at +0.25 | 1 to 3 | 495 | 15 | 23.4 [21.9, 31.8] | 26.5 [23.4, 36.5] | 24.5 [23.4, 32.1] | 27.5 [25.2, 36.6] | 31.4 [26.7, 39.3] | 0.90 [0.88, 0.93] | 38 [33, 63] | 45 [38, 67] | 51 [44, 77] |
| Coupling set at +0.25 | above 3 | 75 | 14 | 20.4 [16.8, 69.1] | 26.4 [19.1, 73.0] | 25.5 [18.5, 69.1] | 26.6 [20.0, 73.0] | 37.9 [23.4, 74.7] | 0.87 [0.78, 0.95] | 4 [1, 25] | 4 [2, 25] | 6 [3, 28] |

*Base means; the medians over units stand in S. Source: S `forecast/kh/ua_kh.tsv`, `ua_kh_ratio.tsv`.*

### B6. Observed karyotypes that the fit leaves out

| Landscape set | Rate; fit | Bases | Dropped, % of karyotypes with cells | Their % of the squared error there | Their error over that of equal values | Dropped, % of all karyotypes scored | Their % of all squared error |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | three rates; fit with the true rate | 23 | 43.0 [22.8, 56.4] | 57.7 [36.5, 71.7] | 0.92 [0.85, 0.99] | 2.5 [0.5, 4.4] | 2.4 [0.5, 3.5] |
| Own landscapes | rate 1.1e-4; fit with the true rate | 8 | 14.8 [3.9, 17.3] | 31.6 [9.1, 34.3] | 1.01 [0.89, 1.29] | 0.3 [0.0, 0.5] | 0.3 [0.0, 0.4] |
| Own landscapes | rate 4.9e-4; fit with the true rate | 7 | 43.0 [29.4, 54.7] | 67.0 [50.5, 75.3] | 0.94 [0.89, 1.72] | 2.5 [1.0, 3.9] | 2.4 [0.9, 3.2] |
| Own landscapes | rate 2.2e-3; fit with the true rate | 8 | 72.0 [61.0, 77.5] | 72.7 [63.8, 82.5] | 0.77 [0.73, 0.91] | 8.3 [7.0, 8.8] | 3.8 [3.5, 5.5] |
| Own landscapes | three rates; fit with the default rate | 23 | 43.0 [22.8, 56.4] | 57.1 [32.6, 63.7] | 1.04 [0.96, 1.07] | 2.5 [0.5, 7.0] | 1.4 [0.4, 2.0] |
| Own landscapes | rate 1.1e-4; fit with the default rate | 8 | 14.8 [3.9, 17.3] | 30.2 [7.8, 32.6] | 0.95 [0.87, 1.07] | 0.3 [0.0, 0.5] | 0.3 [0.0, 0.4] |
| Own landscapes | rate 4.9e-4; fit with the default rate | 7 | 43.0 [29.4, 54.7] | 57.1 [34.3, 65.9] | 1.00 [0.96, 1.09] | 2.5 [1.0, 3.9] | 1.4 [0.8, 1.8] |
| Own landscapes | rate 2.2e-3; fit with the default rate | 8 | 72.0 [61.0, 77.5] | 72.6 [61.5, 79.0] | 1.05 [1.04, 1.07] | 8.3 [7.0, 8.8] | 2.8 [2.0, 3.2] |
| Own landscapes | lowest rate; one fit | 30 | 6.1 [5.2, 7.2] | 14.7 [11.4, 16.3] | 1.07 [0.96, 1.19] | 0.1 [0.1, 0.1] | 0.1 [0.0, 0.1] |
| Controls A | three rates; fit with the true rate | 11 | 58.1 [16.0, 68.6] | 59.6 [37.4, 82.1] | 1.08 [0.99, 1.14] | 4.2 [0.4, 10.4] | 3.1 [0.6, 5.3] |
| Controls A | rate 1.1e-4; fit with the true rate | 4 | 15.9 [no interval] | 37.8 [no interval] | 1.08 [no interval] | 0.4 [no interval] | 0.5 [no interval] |
| Controls A | rate 4.9e-4; fit with the true rate | 3 | 58.1 [no interval] | 81.7 [no interval] | 1.11 [no interval] | 4.2 [no interval] | 5.3 [no interval] |
| Controls A | rate 2.2e-3; fit with the true rate | 4 | 79.7 [no interval] | 77.3 [no interval] | 1.03 [no interval] | 10.5 [no interval] | 4.8 [no interval] |
| Controls A | three rates; fit with the default rate | 11 | 58.1 [16.0, 68.6] | 65.5 [36.5, 75.2] | 1.05 [1.01, 1.26] | 4.2 [0.4, 10.4] | 1.0 [0.5, 3.4] |
| Controls A | rate 1.1e-4; fit with the default rate | 4 | 15.9 [no interval] | 36.4 [no interval] | 1.02 [no interval] | 0.4 [no interval] | 0.5 [no interval] |
| Controls A | rate 4.9e-4; fit with the default rate | 3 | 58.1 [no interval] | 73.7 [no interval] | 1.05 [no interval] | 4.2 [no interval] | 3.4 [no interval] |
| Controls A | rate 2.2e-3; fit with the default rate | 4 | 79.7 [no interval] | 76.6 [no interval] | 1.28 [no interval] | 10.5 [no interval] | 2.2 [no interval] |
| Controls A | lowest rate; one fit | 15 | 9.8 [6.5, 11.4] | 24.3 [17.3, 29.9] | 1.07 [0.94, 1.15] | 0.1 [0.1, 0.2] | 0.1 [0.1, 0.2] |
| Controls B | three rates; fit with the true rate | 12 | 35.2 [13.9, 59.3] | 54.5 [29.6, 68.9] | 1.11 [0.92, 1.36] | 1.2 [0.2, 6.0] | 0.9 [0.1, 3.5] |
| Controls B | rate 1.1e-4; fit with the true rate | 4 | 7.0 [no interval] | 15.3 [no interval] | 0.89 [no interval] | 0.1 [no interval] | 0.1 [no interval] |
| Controls B | rate 4.9e-4; fit with the true rate | 4 | 35.2 [no interval] | 54.5 [no interval] | 1.15 [no interval] | 1.2 [no interval] | 0.9 [no interval] |
| Controls B | rate 2.2e-3; fit with the true rate | 4 | 73.1 [no interval] | 82.5 [no interval] | 1.18 [no interval] | 8.5 [no interval] | 4.8 [no interval] |
| Controls B | three rates; fit with the default rate | 12 | 35.2 [13.9, 59.3] | 41.7 [23.7, 61.6] | 1.02 [0.95, 1.15] | 1.2 [0.2, 6.0] | 0.6 [0.1, 1.3] |
| Controls B | rate 1.1e-4; fit with the default rate | 4 | 7.0 [no interval] | 12.7 [no interval] | 1.02 [no interval] | 0.1 [no interval] | 0.1 [no interval] |
| Controls B | rate 4.9e-4; fit with the default rate | 4 | 35.2 [no interval] | 41.7 [no interval] | 1.03 [no interval] | 1.2 [no interval] | 0.8 [no interval] |
| Controls B | rate 2.2e-3; fit with the default rate | 4 | 73.1 [no interval] | 75.1 [no interval] | 1.10 [no interval] | 8.5 [no interval] | 1.3 [no interval] |
| Controls B | lowest rate; one fit | 15 | 4.1 [0.7, 5.0] | 8.2 [1.8, 11.6] | 1.46 [0.99, 2.90] | 0.0 [0.0, 0.0] | 0.0 [0.0, 0.0] |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 15 | 59.8 [52.0, 68.5] | 78.2 [69.8, 83.0] | 0.99 [0.94, 1.00] | 4.1 [3.1, 5.5] | 5.2 [4.0, 5.9] |
| Coupled landscapes together | rate 4.9e-4; fit with the default rate | 15 | 59.8 [52.1, 70.2] | 74.1 [65.6, 82.3] | 1.02 [1.00, 1.05] | 4.1 [3.6, 5.7] | 3.4 [2.3, 4.2] |

### B7. Starting cells off the map

| Landscape set | Rate; fit | Bases | Dropped, % of the starting cells off the map | Dropped and off the map, % of all starting cells | Spread of their true rates, times 70 days |
| --- | --- | --- | --- | --- | --- |
| Own landscapes | three rates; fit with the true rate | 23 | 84.9 [82.3, 87.0] | 20.7 [3.4, 23.5] | 5.7 [4.6, 6.8] |
| Own landscapes | rate 1.1e-4; fit with the true rate | 8 | 81.1 [71.9, 83.2] | 1.7 [0.1, 2.9] | 3.4 [0.0, 4.0] |
| Own landscapes | rate 4.9e-4; fit with the true rate | 7 | 85.9 [84.8, 88.1] | 21.4 [8.5, 24.3] | 6.4 [5.5, 6.6] |
| Own landscapes | rate 2.2e-3; fit with the true rate | 8 | 89.5 [83.9, 98.3] | 38.2 [21.4, 52.6] | 10.7 [6.8, 14.2] |
| Own landscapes | three rates; fit with the default rate | 23 | 84.9 [82.3, 87.0] | 20.7 [3.4, 23.5] | 5.7 [4.6, 6.8] |
| Own landscapes | rate 1.1e-4; fit with the default rate | 8 | 81.1 [71.9, 83.2] | 1.7 [0.3, 2.9] | 3.4 [1.3, 4.0] |
| Own landscapes | rate 4.9e-4; fit with the default rate | 7 | 85.9 [84.8, 88.1] | 21.4 [8.5, 24.3] | 6.4 [5.5, 6.6] |
| Own landscapes | rate 2.2e-3; fit with the default rate | 8 | 89.5 [83.9, 98.3] | 38.2 [21.4, 51.7] | 10.7 [6.8, 14.2] |
| Own landscapes | lowest rate; one fit | 26 | 72.2 [56.7, 82.9] | 0.2 [0.1, 0.3] | 0.9 [0.4, 1.4] |
| Controls A | three rates; fit with the true rate | 9 | 88.9 [80.2, 100.0] | 23.0 [1.5, 78.4] | 3.9 [1.2, 5.2] |
| Controls A | rate 1.1e-4; fit with the true rate | 4 | 81.1 [no interval] | 1.6 [no interval] | 1.4 [no interval] |
| Controls A | rate 4.9e-4; fit with the true rate | 3 | 88.9 [no interval] | 29.8 [no interval] | 4.3 [no interval] |
| Controls A | rate 2.2e-3; fit with the true rate | 2 | 100.0 [no interval] | 81.9 [no interval] | 5.1 [no interval] |
| Controls A | three rates; fit with the default rate | 9 | 88.9 [80.2, 100.0] | 23.0 [1.5, 78.4] | 3.9 [1.2, 5.2] |
| Controls A | rate 1.1e-4; fit with the default rate | 4 | 81.1 [no interval] | 1.6 [no interval] | 1.4 [no interval] |
| Controls A | rate 4.9e-4; fit with the default rate | 3 | 88.9 [no interval] | 29.8 [no interval] | 4.3 [no interval] |
| Controls A | rate 2.2e-3; fit with the default rate | 2 | 100.0 [no interval] | 81.9 [no interval] | 5.1 [no interval] |
| Controls A | lowest rate; one fit | 14 | 76.4 [61.1, 100.0] | 0.3 [0.1, 1.1] | 0.3 [0.0, 0.9] |
| Controls B | three rates; fit with the true rate | 11 | 95.7 [81.9, 100.0] | 8.3 [1.3, 54.3] | 5.7 [2.1, 9.1] |
| Controls B | rate 1.1e-4; fit with the true rate | 3 | 90.7 [no interval] | 0.5 [no interval] | 1.4 [no interval] |
| Controls B | rate 4.9e-4; fit with the true rate | 4 | 88.2 [no interval] | 8.3 [no interval] | 5.3 [no interval] |
| Controls B | rate 2.2e-3; fit with the true rate | 4 | 97.0 [no interval] | 78.5 [no interval] | 9.4 [no interval] |
| Controls B | three rates; fit with the default rate | 11 | 95.7 [81.9, 100.0] | 8.3 [1.3, 54.3] | 5.7 [2.1, 9.1] |
| Controls B | rate 1.1e-4; fit with the default rate | 3 | 90.7 [no interval] | 0.5 [no interval] | 1.4 [no interval] |
| Controls B | rate 4.9e-4; fit with the default rate | 4 | 88.2 [no interval] | 8.3 [no interval] | 5.3 [no interval] |
| Controls B | rate 2.2e-3; fit with the default rate | 4 | 97.0 [no interval] | 78.5 [no interval] | 9.4 [no interval] |
| Controls B | lowest rate; one fit | 7 | 83.3 [50.0, 100.0] | 0.0 [0.0, 0.0] | 0.0 [0.0, 3.1] |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 15 | 83.8 [80.8, 86.3] | 31.5 [25.6, 39.5] | 12.0 [11.1, 14.2] |
| Coupled landscapes together | rate 4.9e-4; fit with the default rate | 15 | 83.8 [80.8, 86.3] | 31.5 [26.7, 39.5] | 12.0 [11.1, 14.2] |

### B8. The side without cells, opposite an event

| Landscape set | Rate; fit | Side opposite an event: units; bases | Wrongly low, % | Wrong sign, % | All one-sided steps: units; bases | Wrongly low, % | Wrong sign, % | Event, loose reading: units; bases | Wrongly low, % | Wrong sign, % |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | three rates; fit with the true rate | 612; 11 | 14.7 [1.0, 31.4] | no unit | 22,594; 23 | 3.0 [1.2, 4.2] | 0.4 [0.0, 3.0] (7,140; 23) | 5,488; 23 | 1.9 [0.8, 3.7] | 0.0 [0.0, 0.0] (4,616; 21) |
| Own landscapes | rate 1.1e-4; fit with the true rate | 436; 5 | 1.0 [no interval] | no unit | 13,669; 8 | 0.2 [0.1, 1.8] | 1.5 [0.0, 5.6] (2,347; 8) | 1,040; 8 | 0.7 [0.0, 8.3] | 1.4 [0.0, 6.2] (543; 6) |
| Own landscapes | rate 4.9e-4; fit with the true rate | 119; 4 | 16.3 [no interval] | no unit | 5,929; 7 | 4.2 [1.9, 14.8] | 3.9 [0.4, 4.5] (2,515; 7) | 1,584; 7 | 3.7 [2.5, 5.7] | 0.0 [0.0, 0.0] (1,340; 7) |
| Own landscapes | rate 2.2e-3; fit with the true rate | 57; 2 | 93.4 [no interval] | no unit | 2,996; 8 | 4.2 [3.0, 40.7] | 0.0 [0.0, 0.3] (2,278; 8) | 2,864; 8 | 1.5 [0.3, 18.9] | 0.0 [0.0, 0.0] (2,733; 8) |
| Own landscapes | three rates; fit with the default rate | 612; 11 | 0.0 [0.0, 2.9] | no unit | 22,594; 23 | 0.0 [0.0, 0.6] | 27.9 [16.9, 43.4] (7,140; 23) | 5,488; 23 | 0.0 [0.0, 0.0] | 9.4 [6.9, 40.1] (4,616; 21) |
| Own landscapes | rate 1.1e-4; fit with the default rate | 436; 5 | 0.0 [no interval] | no unit | 13,669; 8 | 0.0 [0.0, 0.7] | 8.3 [0.0, 15.0] (2,347; 8) | 1,040; 8 | 0.0 [0.0, 5.8] | 5.3 [1.0, 12.9] (543; 6) |
| Own landscapes | rate 4.9e-4; fit with the default rate | 119; 4 | 0.0 [no interval] | no unit | 5,929; 7 | 0.0 [0.0, 0.0] | 27.9 [18.4, 33.7] (2,515; 7) | 1,584; 7 | 0.0 [0.0, 0.0] | 8.0 [3.1, 8.6] (1,340; 7) |
| Own landscapes | rate 2.2e-3; fit with the default rate | 57; 2 | 1.5 [no interval] | no unit | 2,996; 8 | 0.6 [0.0, 2.1] | 56.0 [46.2, 74.9] (2,278; 8) | 2,864; 8 | 0.0 [0.0, 0.2] | 52.9 [40.1, 70.5] (2,733; 8) |
| Own landscapes | lowest rate; one fit | 418; 10 | 7.8 [0.0, 15.6] | no unit | 13,583; 30 | 0.6 [0.2, 1.6] | 1.0 [0.0, 6.9] (2,018; 27) | 860; 15 | 2.9 [0.0, 11.7] | 0.0 [0.0, 1.3] (308; 7) |
| Controls A | three rates; fit with the true rate | not defined |  |  | 1,324; 7 | 0.0 [0.0, 4.2] | 0.0 [no interval] (147; 4) | not defined |  |  |
| Controls A | rate 1.1e-4; fit with the true rate | not defined |  |  | 1,118; 4 | 0.3 [no interval] | 0.0 [no interval] (123; 3) | not defined |  |  |
| Controls A | rate 4.9e-4; fit with the true rate | not defined |  |  | 206; 3 | 0.0 [no interval] | 0.0 [no interval] (24; 1) | not defined |  |  |
| Controls A | rate 2.2e-3; fit with the true rate | not defined |  |  | 0; 0 | no unit | no unit | not defined |  |  |
| Controls A | three rates; fit with the default rate | not defined |  |  | 1,324; 7 | 0.0 [0.0, 0.0] | 19.9 [no interval] (147; 4) | not defined |  |  |
| Controls A | rate 1.1e-4; fit with the default rate | not defined |  |  | 1,118; 4 | 0.0 [no interval] | 15.9 [no interval] (123; 3) | not defined |  |  |
| Controls A | rate 4.9e-4; fit with the default rate | not defined |  |  | 206; 3 | 0.0 [no interval] | 37.5 [no interval] (24; 1) | not defined |  |  |
| Controls A | rate 2.2e-3; fit with the default rate | not defined |  |  | 0; 0 | no unit | no unit | not defined |  |  |
| Controls A | lowest rate; one fit | not defined |  |  | 4,243; 15 | 0.4 [0.0, 1.2] | 5.5 [0.0, 8.7] (432; 11) | not defined |  |  |
| Controls B | three rates; fit with the true rate | not defined |  |  | 1,636; 9 | 0.0 [0.0, 22.5] | 0.0 [0.0, 3.6] (238; 6) | not defined |  |  |
| Controls B | rate 1.1e-4; fit with the true rate | not defined |  |  | 1,048; 4 | 0.0 [no interval] | 0.0 [no interval] (91; 3) | not defined |  |  |
| Controls B | rate 4.9e-4; fit with the true rate | not defined |  |  | 526; 4 | 11.2 [no interval] | 0.0 [no interval] (147; 3) | not defined |  |  |
| Controls B | rate 2.2e-3; fit with the true rate | not defined |  |  | 62; 1 | 0.0 [no interval] | no unit | not defined |  |  |
| Controls B | three rates; fit with the default rate | not defined |  |  | 1,636; 9 | 0.0 [0.0, 0.0] | 19.4 [5.4, 43.9] (238; 6) | not defined |  |  |
| Controls B | rate 1.1e-4; fit with the default rate | not defined |  |  | 1,048; 4 | 0.0 [no interval] | 10.7 [no interval] (91; 3) | not defined |  |  |
| Controls B | rate 4.9e-4; fit with the default rate | not defined |  |  | 526; 4 | 0.0 [no interval] | 35.9 [no interval] (147; 3) | not defined |  |  |
| Controls B | rate 2.2e-3; fit with the default rate | not defined |  |  | 62; 1 | 0.0 [no interval] | no unit | not defined |  |  |
| Controls B | lowest rate; one fit | not defined |  |  | 2,537; 15 | 0.7 [0.0, 2.4] | 4.4 [0.0, 8.3] (231; 8) | not defined |  |  |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 0; 0 | no unit | no unit | 8,623; 15 | 0.0 [0.0, 0.4] | 17.2 [9.4, 23.3] (605; 13) | 0; 0 | no unit | no unit |
| Coupled landscapes together | rate 4.9e-4; fit with the default rate | 0; 0 | no unit | no unit | 8,623; 15 | 0.0 [0.0, 0.0] | 57.8 [55.7, 68.6] (605; 13) | 0; 0 | no unit | no unit |

The same without the event partners that were chosen with the truth:

| Landscape set | Rate; fit | Side opposite an event: units; bases | Wrongly low, % | Wrong sign, % | All one-sided steps: units; bases | Wrongly low, % | Wrong sign, % | Event, loose reading: units; bases | Wrongly low, % | Wrong sign, % |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | three rates; fit with the true rate | 610; 11 | 14.7 [1.0, 32.4] | no unit | 19,801; 23 | 3.2 [1.8, 8.5] | 0.4 [0.0, 2.5] (4,720; 23) | 3,358; 23 | 3.1 [1.2, 6.6] | 0.0 [0.0, 0.0] (2,517; 21) |
| Own landscapes | rate 1.1e-4; fit with the true rate | 436; 5 | 1.0 [no interval] | no unit | 13,293; 8 | 0.2 [0.1, 1.8] | 1.8 [0.0, 5.9] (2,050; 8) | 998; 8 | 0.7 [0.0, 8.6] | 1.1 [0.0, 6.9] (503; 6) |
| Own landscapes | rate 4.9e-4; fit with the true rate | 118; 4 | 16.3 [no interval] | no unit | 4,942; 7 | 4.3 [2.5, 15.0] | 4.3 [0.4, 5.1] (1,720; 7) | 1,204; 7 | 4.3 [2.8, 6.6] | 0.0 [0.0, 0.0] (983; 7) |
| Own landscapes | rate 2.2e-3; fit with the true rate | 56; 2 | 95.6 [no interval] | no unit | 1,566; 8 | 9.9 [8.3, 45.6] | 0.0 [0.0, 0.3] (950; 8) | 1,156; 8 | 4.7 [1.2, 21.4] | 0.0 [0.0, 0.0] (1,031; 8) |
| Own landscapes | three rates; fit with the default rate | 610; 11 | 0.0 [0.0, 2.9] | no unit | 19,801; 23 | 0.0 [0.0, 0.3] | 28.5 [16.0, 36.2] (4,720; 23) | 3,358; 23 | 0.0 [0.0, 0.0] | 9.5 [6.1, 48.5] (2,517; 21) |
| Own landscapes | rate 1.1e-4; fit with the default rate | 436; 5 | 0.0 [no interval] | no unit | 13,293; 8 | 0.0 [0.0, 0.4] | 8.4 [0.0, 16.0] (2,050; 8) | 998; 8 | 0.0 [0.0, 6.2] | 4.0 [0.5, 13.7] (503; 6) |
| Own landscapes | rate 4.9e-4; fit with the default rate | 118; 4 | 0.0 [no interval] | no unit | 4,942; 7 | 0.0 [0.0, 0.0] | 28.5 [18.5, 31.6] (1,720; 7) | 1,204; 7 | 0.0 [0.0, 0.0] | 6.1 [3.4, 7.6] (983; 7) |
| Own landscapes | rate 2.2e-3; fit with the default rate | 56; 2 | 1.5 [no interval] | no unit | 1,566; 8 | 1.4 [0.0, 5.9] | 56.1 [46.5, 67.9] (950; 8) | 1,156; 8 | 0.0 [0.0, 0.7] | 52.3 [48.5, 65.9] (1,031; 8) |
| Own landscapes | lowest rate; one fit | 418; 10 | 7.8 [0.0, 15.6] | no unit | 13,534; 30 | 0.6 [0.2, 1.6] | 1.0 [0.0, 6.9] (2,012; 27) | 860; 15 | 2.9 [0.0, 10.4] | 0.0 [0.0, 1.3] (308; 7) |
| Controls A | three rates; fit with the true rate | not defined |  |  | 1,324; 7 | 0.0 [0.0, 4.2] | 0.0 [no interval] (147; 4) | not defined |  |  |
| Controls A | rate 1.1e-4; fit with the true rate | not defined |  |  | 1,118; 4 | 0.3 [no interval] | 0.0 [no interval] (123; 3) | not defined |  |  |
| Controls A | rate 4.9e-4; fit with the true rate | not defined |  |  | 206; 3 | 0.0 [no interval] | 0.0 [no interval] (24; 1) | not defined |  |  |
| Controls A | rate 2.2e-3; fit with the true rate | not defined |  |  | 0; 0 | no unit | no unit | not defined |  |  |
| Controls A | three rates; fit with the default rate | not defined |  |  | 1,324; 7 | 0.0 [0.0, 0.0] | 19.9 [no interval] (147; 4) | not defined |  |  |
| Controls A | rate 1.1e-4; fit with the default rate | not defined |  |  | 1,118; 4 | 0.0 [no interval] | 15.9 [no interval] (123; 3) | not defined |  |  |
| Controls A | rate 4.9e-4; fit with the default rate | not defined |  |  | 206; 3 | 0.0 [no interval] | 37.5 [no interval] (24; 1) | not defined |  |  |
| Controls A | rate 2.2e-3; fit with the default rate | not defined |  |  | 0; 0 | no unit | no unit | not defined |  |  |
| Controls A | lowest rate; one fit | not defined |  |  | 4,243; 15 | 0.4 [0.0, 1.2] | 5.5 [0.0, 8.7] (432; 11) | not defined |  |  |
| Controls B | three rates; fit with the true rate | not defined |  |  | 1,636; 9 | 0.0 [0.0, 22.5] | 0.0 [0.0, 3.6] (238; 6) | not defined |  |  |
| Controls B | rate 1.1e-4; fit with the true rate | not defined |  |  | 1,048; 4 | 0.0 [no interval] | 0.0 [no interval] (91; 3) | not defined |  |  |
| Controls B | rate 4.9e-4; fit with the true rate | not defined |  |  | 526; 4 | 11.2 [no interval] | 0.0 [no interval] (147; 3) | not defined |  |  |
| Controls B | rate 2.2e-3; fit with the true rate | not defined |  |  | 62; 1 | 0.0 [no interval] | no unit | not defined |  |  |
| Controls B | three rates; fit with the default rate | not defined |  |  | 1,636; 9 | 0.0 [0.0, 0.0] | 19.4 [5.4, 43.9] (238; 6) | not defined |  |  |
| Controls B | rate 1.1e-4; fit with the default rate | not defined |  |  | 1,048; 4 | 0.0 [no interval] | 10.7 [no interval] (91; 3) | not defined |  |  |
| Controls B | rate 4.9e-4; fit with the default rate | not defined |  |  | 526; 4 | 0.0 [no interval] | 35.9 [no interval] (147; 3) | not defined |  |  |
| Controls B | rate 2.2e-3; fit with the default rate | not defined |  |  | 62; 1 | 0.0 [no interval] | no unit | not defined |  |  |
| Controls B | lowest rate; one fit | not defined |  |  | 2,537; 15 | 0.7 [0.0, 3.2] | 4.4 [0.0, 8.3] (231; 8) | not defined |  |  |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 0; 0 | no unit | no unit | 8,598; 15 | 0.0 [0.0, 0.2] | 17.2 [10.5, 23.3] (590; 13) | 0; 0 | no unit | no unit |
| Coupled landscapes together | rate 4.9e-4; fit with the default rate | 0; 0 | no unit | no unit | 8,598; 15 | 0.0 [0.0, 0.0] | 57.8 [54.2, 68.6] (590; 13) | 0; 0 | no unit | no unit |

*Loose reading: without the rule on the level, and with events on both sides.*

### B9. Late majors

| Landscape set | Rate; fit | Bases | Their % of all large-step size | Recovery at steps with a late major | Recovery at the other large steps | Other minus late |
| --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | three rates; fit with the true rate | 23 | 4.4 [2.6, 8.1] | 0.30 [0.25, 0.52] | 0.19 [0.13, 0.29] | −0.103 [−0.313, −0.043] |
| Own landscapes | rate 1.1e-4; fit with the true rate | 8 | 13.3 [2.6, 19.4] | 0.23 [0.11, 0.29] | 0.16 [0.12, 0.29] | −0.022 [−0.067, +0.013] |
| Own landscapes | rate 4.9e-4; fit with the true rate | 7 | 2.9 [2.0, 3.7] | 0.29 [0.23, 0.31] | 0.13 [0.09, 0.21] | −0.135 [−0.211, −0.027] |
| Own landscapes | rate 2.2e-3; fit with the true rate | 8 | 4.7 [2.0, 7.2] | 0.75 [0.55, 0.90] | 0.36 [0.23, 0.45] | −0.358 [−0.681, −0.312] |
| Own landscapes | three rates; fit with the default rate | 23 | 4.4 [2.6, 8.1] | 0.07 [0.04, 0.15] | −0.03 [−0.08, 0.05] | −0.059 [−0.118, −0.046] |
| Own landscapes | rate 1.1e-4; fit with the default rate | 8 | 13.3 [2.6, 19.4] | 0.12 [0.07, 0.16] | 0.08 [0.05, 0.14] | −0.013 [−0.053, −0.000] |
| Own landscapes | rate 4.9e-4; fit with the default rate | 7 | 2.9 [2.0, 3.7] | 0.03 [0.02, 0.04] | −0.03 [−0.06, −0.02] | −0.059 [−0.088, −0.052] |
| Own landscapes | rate 2.2e-3; fit with the default rate | 8 | 4.7 [2.0, 7.2] | 0.26 [0.01, 0.51] | −0.68 [−1.59, −0.20] | −1.029 [−1.715, −0.682] |
| Own landscapes | lowest rate; one fit | 30 | 10.1 [7.0, 21.2] | 0.26 [0.24, 0.33] | 0.27 [0.21, 0.39] | −0.007 [−0.017, +0.015] |
| Controls A | three rates; fit with the true rate | 11 | 1.4 [0.3, 7.1] | 0.74 [0.63, 5.17] | 0.49 [0.34, 0.74] | −0.159 [−1.838, −0.035] |
| Controls A | rate 1.1e-4; fit with the true rate | 4 | 2.3 [no interval] | 0.65 [no interval] | 0.54 [no interval] | −0.073 [no interval] |
| Controls A | rate 4.9e-4; fit with the true rate | 3 | 0.9 [no interval] | 0.63 [no interval] | 0.44 [no interval] | −0.100 [no interval] |
| Controls A | rate 2.2e-3; fit with the true rate | 4 | 6.4 [no interval] | 5.18 [no interval] | 0.82 [no interval] | −2.734 [no interval] |
| Controls A | three rates; fit with the default rate | 11 | 1.4 [0.3, 7.1] | 0.47 [0.21, 2.98] | 0.07 [−0.36, 0.31] | −0.136 [−3.037, −0.100] |
| Controls A | rate 1.1e-4; fit with the default rate | 4 | 2.3 [no interval] | 0.47 [no interval] | 0.37 [no interval] | −0.100 [no interval] |
| Controls A | rate 4.9e-4; fit with the default rate | 3 | 0.9 [no interval] | 0.10 [no interval] | −0.30 [no interval] | −0.244 [no interval] |
| Controls A | rate 2.2e-3; fit with the default rate | 4 | 6.4 [no interval] | 3.11 [no interval] | −1.04 [no interval] | −3.105 [no interval] |
| Controls A | lowest rate; one fit | 15 | 4.6 [3.0, 5.4] | 0.61 [0.55, 0.63] | 0.51 [0.43, 0.58] | −0.082 [−0.088, −0.056] |
| Controls B | three rates; fit with the true rate | 12 | 7.0 [2.7, 11.8] | 0.50 [0.34, 0.64] | 0.42 [0.28, 0.52] | −0.086 [−0.189, −0.019] |
| Controls B | rate 1.1e-4; fit with the true rate | 4 | 9.7 [no interval] | 0.37 [no interval] | 0.33 [no interval] | −0.043 [no interval] |
| Controls B | rate 4.9e-4; fit with the true rate | 4 | 7.1 [no interval] | 0.53 [no interval] | 0.42 [no interval] | −0.109 [no interval] |
| Controls B | rate 2.2e-3; fit with the true rate | 4 | 2.8 [no interval] | 1.44 [no interval] | 0.55 [no interval] | −1.087 [no interval] |
| Controls B | three rates; fit with the default rate | 12 | 7.0 [2.7, 11.8] | 0.11 [0.04, 0.28] | −0.02 [−0.67, 0.14] | −0.116 [−0.158, −0.024] |
| Controls B | rate 1.1e-4; fit with the default rate | 4 | 9.7 [no interval] | 0.23 [no interval] | 0.16 [no interval] | −0.070 [no interval] |
| Controls B | rate 4.9e-4; fit with the default rate | 4 | 7.1 [no interval] | 0.07 [no interval] | −0.02 [no interval] | −0.092 [no interval] |
| Controls B | rate 2.2e-3; fit with the default rate | 4 | 2.8 [no interval] | 0.72 [no interval] | −1.23 [no interval] | −1.568 [no interval] |
| Controls B | lowest rate; one fit | 15 | 7.8 [3.1, 13.9] | 0.41 [0.32, 0.54] | 0.31 [0.27, 0.43] | −0.052 [−0.107, −0.033] |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 15 | 2.4 [1.3, 3.3] | 0.06 [0.05, 0.08] | 0.05 [0.04, 0.06] | −0.018 [−0.028, +0.000] |
| Coupled landscapes together | rate 4.9e-4; fit with the default rate | 15 | 2.4 [1.4, 3.3] | −0.00 [−0.01, 0.00] | −0.07 [−0.09, −0.04] | −0.066 [−0.080, −0.048] |

The same without the event partners that were chosen with the truth:

| Landscape set | Rate; fit | Bases | Their % of all large-step size | Recovery at steps with a late major | Recovery at the other large steps | Other minus late |
| --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | three rates; fit with the true rate | 23 | 9.5 [4.4, 12.2] | 0.37 [0.27, 0.55] | 0.26 [0.19, 0.31] | −0.107 [−0.244, −0.012] |
| Own landscapes | rate 1.1e-4; fit with the true rate | 8 | 14.2 [2.5, 19.4] | 0.24 [0.13, 0.29] | 0.19 [0.15, 0.25] | −0.022 [−0.066, +0.052] |
| Own landscapes | rate 4.9e-4; fit with the true rate | 7 | 4.4 [2.3, 5.5] | 0.44 [0.27, 0.51] | 0.24 [0.19, 0.26] | −0.172 [−0.291, −0.012] |
| Own landscapes | rate 2.2e-3; fit with the true rate | 8 | 10.4 [4.1, 12.8] | 0.76 [0.55, 0.96] | 0.46 [0.33, 0.56] | −0.239 [−0.481, −0.137] |
| Own landscapes | three rates; fit with the default rate | 23 | 9.5 [4.4, 12.2] | 0.08 [0.06, 0.14] | −0.02 [−0.06, 0.07] | −0.077 [−0.123, −0.048] |
| Own landscapes | rate 1.1e-4; fit with the default rate | 8 | 14.2 [6.6, 19.4] | 0.13 [0.07, 0.17] | 0.09 [0.07, 0.14] | −0.011 [−0.055, +0.018] |
| Own landscapes | rate 4.9e-4; fit with the default rate | 7 | 4.4 [2.3, 5.5] | 0.05 [0.03, 0.06] | −0.03 [−0.06, −0.01] | −0.077 [−0.117, −0.048] |
| Own landscapes | rate 2.2e-3; fit with the default rate | 8 | 10.4 [4.1, 12.8] | 0.25 [0.01, 0.54] | −0.46 [−1.06, −0.06] | −0.757 [−1.723, −0.512] |
| Own landscapes | lowest rate; one fit | 30 | 10.1 [6.8, 21.2] | 0.26 [0.24, 0.33] | 0.27 [0.21, 0.39] | −0.006 [−0.022, +0.014] |
| Controls A | three rates; fit with the true rate | 11 | 1.4 [0.3, 7.1] | 0.74 [0.63, 5.17] | 0.49 [0.34, 0.74] | −0.159 [−1.838, −0.035] |
| Controls A | rate 1.1e-4; fit with the true rate | 4 | 2.3 [no interval] | 0.65 [no interval] | 0.54 [no interval] | −0.073 [no interval] |
| Controls A | rate 4.9e-4; fit with the true rate | 3 | 0.9 [no interval] | 0.63 [no interval] | 0.44 [no interval] | −0.100 [no interval] |
| Controls A | rate 2.2e-3; fit with the true rate | 4 | 6.4 [no interval] | 5.18 [no interval] | 0.82 [no interval] | −2.734 [no interval] |
| Controls A | three rates; fit with the default rate | 11 | 1.4 [0.3, 7.1] | 0.47 [0.21, 2.98] | 0.07 [−0.36, 0.31] | −0.136 [−3.037, −0.100] |
| Controls A | rate 1.1e-4; fit with the default rate | 4 | 2.3 [no interval] | 0.47 [no interval] | 0.37 [no interval] | −0.100 [no interval] |
| Controls A | rate 4.9e-4; fit with the default rate | 3 | 0.9 [no interval] | 0.10 [no interval] | −0.30 [no interval] | −0.244 [no interval] |
| Controls A | rate 2.2e-3; fit with the default rate | 4 | 6.4 [no interval] | 3.11 [no interval] | −1.04 [no interval] | −3.105 [no interval] |
| Controls A | lowest rate; one fit | 15 | 4.6 [3.0, 5.4] | 0.61 [0.55, 0.63] | 0.51 [0.42, 0.58] | −0.082 [−0.088, −0.056] |
| Controls B | three rates; fit with the true rate | 12 | 7.0 [2.7, 11.8] | 0.50 [0.34, 0.64] | 0.42 [0.28, 0.52] | −0.086 [−0.189, −0.019] |
| Controls B | rate 1.1e-4; fit with the true rate | 4 | 9.7 [no interval] | 0.37 [no interval] | 0.33 [no interval] | −0.043 [no interval] |
| Controls B | rate 4.9e-4; fit with the true rate | 4 | 7.1 [no interval] | 0.53 [no interval] | 0.42 [no interval] | −0.109 [no interval] |
| Controls B | rate 2.2e-3; fit with the true rate | 4 | 2.8 [no interval] | 1.44 [no interval] | 0.55 [no interval] | −1.087 [no interval] |
| Controls B | three rates; fit with the default rate | 12 | 7.0 [2.7, 11.8] | 0.11 [0.04, 0.28] | −0.02 [−0.67, 0.14] | −0.116 [−0.158, −0.024] |
| Controls B | rate 1.1e-4; fit with the default rate | 4 | 9.7 [no interval] | 0.23 [no interval] | 0.16 [no interval] | −0.070 [no interval] |
| Controls B | rate 4.9e-4; fit with the default rate | 4 | 7.1 [no interval] | 0.07 [no interval] | −0.02 [no interval] | −0.092 [no interval] |
| Controls B | rate 2.2e-3; fit with the default rate | 4 | 2.8 [no interval] | 0.72 [no interval] | −1.23 [no interval] | −1.568 [no interval] |
| Controls B | lowest rate; one fit | 15 | 7.8 [3.1, 13.9] | 0.41 [0.32, 0.54] | 0.31 [0.24, 0.43] | −0.052 [−0.107, −0.033] |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 15 | 3.1 [2.2, 4.1] | 0.10 [0.08, 0.12] | 0.07 [0.07, 0.09] | −0.012 [−0.038, −0.007] |
| Coupled landscapes together | rate 4.9e-4; fit with the default rate | 15 | 3.1 [2.2, 4.1] | −0.01 [−0.01, −0.00] | −0.09 [−0.12, −0.06] | −0.077 [−0.104, −0.060] |

### B10. Steps by training cells at the poorer end (number of bases)

Recovery of large steps:

| Landscape set | Rate; fit | 0 cells | 1 cell | 2 to 4 | 5 to 19 | 20 or more |
| --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | three rates; fit with the true rate | 0.20 [0.12, 0.25] (23) | 0.46 [0.41, 0.57] (23) | 0.65 [0.57, 0.74] (21) | 0.63 [0.42, 0.73] (18) | 0.60 [0.48, 0.84] (6) |
| Own landscapes | rate 1.1e-4; fit with the true rate | 0.16 [0.12, 0.29] (8) | 0.41 [0.29, 0.58] (8) | 0.59 [0.41, 0.74] (6) | 0.46 [no interval] (4) | 0.70 [no interval] (2) |
| Own landscapes | rate 4.9e-4; fit with the true rate | 0.13 [0.09, 0.21] (7) | 0.57 [0.40, 0.63] (7) | 0.83 [0.74, 0.90] (7) | 0.81 [0.68, 1.00] (6) | 0.54 [no interval] (3) |
| Own landscapes | rate 2.2e-3; fit with the true rate | 0.36 [0.23, 0.47] (8) | 0.49 [0.41, 0.57] (8) | 0.58 [0.53, 0.66] (8) | 0.48 [0.36, 0.68] (8) | 0.47 [no interval] (1) |
| Own landscapes | three rates; fit with the default rate | −0.03 [−0.08, 0.05] (23) | 0.06 [−0.00, 0.13] (23) | 0.10 [−0.00, 0.14] (21) | 0.11 [0.01, 0.22] (18) | 0.53 [0.30, 0.70] (6) |
| Own landscapes | rate 1.1e-4; fit with the default rate | 0.09 [0.05, 0.14] (8) | 0.24 [0.15, 0.35] (8) | 0.36 [0.27, 0.43] (6) | 0.40 [no interval] (4) | 0.70 [no interval] (2) |
| Own landscapes | rate 4.9e-4; fit with the default rate | −0.03 [−0.06, −0.01] (7) | 0.06 [0.04, 0.08] (7) | 0.11 [0.08, 0.12] (7) | 0.16 [0.11, 0.26] (6) | 0.41 [no interval] (3) |
| Own landscapes | rate 2.2e-3; fit with the default rate | −0.62 [−1.68, −0.17] (8) | −0.01 [−0.02, −0.00] (8) | −0.01 [−0.02, −0.00] (8) | 0.01 [−0.01, 0.01] (8) | 0.20 [no interval] (1) |
| Own landscapes | lowest rate; one fit | 0.28 [0.22, 0.37] (30) | 0.41 [0.28, 0.48] (28) | 0.50 [0.43, 0.63] (13) | 0.61 [0.44, 0.67] (10) | 0.67 [0.53, 0.86] (10) |
| Controls A | three rates; fit with the true rate | 0.49 [0.35, 0.75] (11) | 0.28 [0.04, 0.56] (9) | 0.71 [no interval] (3) | 0.66 [no interval] (3) | 0.80 [no interval] (1) |
| Controls A | rate 1.1e-4; fit with the true rate | 0.54 [no interval] (4) | 0.56 [no interval] (3) | 0.73 [no interval] (1) | 0.67 [no interval] (1) | no value (0) |
| Controls A | rate 4.9e-4; fit with the true rate | 0.45 [no interval] (3) | 0.34 [no interval] (3) | 0.71 [no interval] (1) | 0.57 [no interval] (1) | 0.80 [no interval] (1) |
| Controls A | rate 2.2e-3; fit with the true rate | 1.11 [no interval] (4) | 0.04 [no interval] (3) | 0.37 [no interval] (1) | 0.66 [no interval] (1) | no value (0) |
| Controls A | three rates; fit with the default rate | 0.24 [−0.36, 0.42] (11) | 0.14 [0.00, 0.38] (9) | 0.60 [no interval] (3) | 0.59 [no interval] (3) | 0.62 [no interval] (1) |
| Controls A | rate 1.1e-4; fit with the default rate | 0.37 [no interval] (4) | 0.38 [no interval] (3) | 0.60 [no interval] (1) | 0.59 [no interval] (1) | no value (0) |
| Controls A | rate 4.9e-4; fit with the default rate | −0.34 [no interval] (3) | 0.14 [no interval] (3) | 0.62 [no interval] (1) | 0.50 [no interval] (1) | 0.62 [no interval] (1) |
| Controls A | rate 2.2e-3; fit with the default rate | −1.07 [no interval] (4) | 0.01 [no interval] (3) | 0.27 [no interval] (1) | 0.71 [no interval] (1) | no value (0) |
| Controls A | lowest rate; one fit | 0.50 [0.44, 0.56] (15) | 0.66 [0.50, 0.68] (8) | 0.73 [no interval] (5) | 0.55 [no interval] (3) | 0.78 [no interval] (3) |
| Controls B | three rates; fit with the true rate | 0.48 [0.33, 0.56] (12) | 0.44 [0.27, 0.54] (11) | 0.45 [0.31, 0.71] (8) | 0.55 [no interval] (1) | no value (0) |
| Controls B | rate 1.1e-4; fit with the true rate | 0.33 [no interval] (4) | 0.54 [no interval] (3) | 0.35 [no interval] (1) | no value (0) | no value (0) |
| Controls B | rate 4.9e-4; fit with the true rate | 0.42 [no interval] (4) | 0.50 [no interval] (4) | 0.63 [no interval] (4) | 0.55 [no interval] (1) | no value (0) |
| Controls B | rate 2.2e-3; fit with the true rate | 0.60 [no interval] (4) | 0.27 [no interval] (4) | 0.39 [no interval] (3) | no value (0) | no value (0) |
| Controls B | three rates; fit with the default rate | −0.02 [−0.37, 0.14] (12) | 0.11 [−0.04, 0.18] (11) | 0.04 [−0.08, 0.13] (8) | 0.23 [no interval] (1) | no value (0) |
| Controls B | rate 1.1e-4; fit with the default rate | 0.16 [no interval] (4) | 0.25 [no interval] (3) | 0.16 [no interval] (1) | no value (0) | no value (0) |
| Controls B | rate 4.9e-4; fit with the default rate | −0.02 [no interval] (4) | 0.10 [no interval] (4) | 0.09 [no interval] (4) | 0.23 [no interval] (1) | no value (0) |
| Controls B | rate 2.2e-3; fit with the default rate | −0.92 [no interval] (4) | −0.04 [no interval] (4) | −0.08 [no interval] (3) | no value (0) | no value (0) |
| Controls B | lowest rate; one fit | 0.31 [0.28, 0.44] (15) | 0.47 [0.43, 0.57] (7) | no value (0) | no value (0) | 0.87 [no interval] (1) |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 0.05 [0.04, 0.06] (15) | 0.10 [0.06, 0.11] (15) | 0.21 [0.13, 0.24] (15) | 0.24 [0.20, 0.42] (11) | 0.44 [no interval] (5) |
| Coupled landscapes together | rate 4.9e-4; fit with the default rate | −0.07 [−0.09, −0.05] (15) | 0.01 [−0.00, 0.02] (15) | 0.02 [0.01, 0.10] (15) | 0.15 [0.07, 0.35] (11) | 0.39 [no interval] (5) |

Error of small steps, 1 = that of assuming no step:

| Landscape set | Rate; fit | 0 cells | 1 cell | 2 to 4 | 5 to 19 | 20 or more |
| --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | three rates; fit with the true rate | 1.60 [1.08, 2.63] (23) | 1.08 [0.92, 1.26] (23) | 0.96 [0.88, 1.24] (23) | 0.78 [0.68, 1.01] (22) | 0.51 [0.42, 0.55] (18) |
| Own landscapes | rate 1.1e-4; fit with the true rate | 1.01 [0.78, 1.15] (8) | 0.87 [0.77, 0.95] (8) | 0.86 [0.80, 0.90] (8) | 0.67 [0.61, 0.82] (8) | 0.48 [0.40, 0.60] (8) |
| Own landscapes | rate 4.9e-4; fit with the true rate | 1.80 [1.18, 1.85] (7) | 1.15 [0.99, 1.26] (7) | 0.96 [0.91, 1.24] (7) | 0.72 [0.66, 1.07] (7) | 0.51 [0.37, 0.55] (7) |
| Own landscapes | rate 2.2e-3; fit with the true rate | 5.12 [2.63, 5.57] (8) | 1.39 [1.19, 1.56] (8) | 1.54 [1.14, 1.83] (8) | 1.10 [0.99, 1.84] (7) | 0.53 [no interval] (3) |
| Own landscapes | three rates; fit with the default rate | 1.37 [1.10, 2.84] (23) | 1.06 [0.96, 1.15] (23) | 0.99 [0.87, 1.43] (23) | 0.82 [0.73, 1.07] (22) | 0.54 [0.49, 0.63] (18) |
| Own landscapes | rate 1.1e-4; fit with the default rate | 0.97 [0.83, 1.10] (8) | 0.90 [0.82, 0.93] (8) | 0.83 [0.78, 0.87] (8) | 0.67 [0.62, 0.78] (8) | 0.50 [0.41, 0.62] (8) |
| Own landscapes | rate 4.9e-4; fit with the default rate | 1.72 [1.17, 2.18] (7) | 1.14 [1.06, 1.21] (7) | 0.99 [0.97, 1.24] (7) | 0.83 [0.78, 0.97] (7) | 0.55 [0.52, 0.68] (7) |
| Own landscapes | rate 2.2e-3; fit with the default rate | 17.89 [4.66, 55.88] (8) | 1.22 [1.11, 1.38] (8) | 1.56 [1.38, 2.43] (8) | 1.41 [1.31, 2.34] (7) | 0.74 [no interval] (3) |
| Own landscapes | lowest rate; one fit | 1.07 [0.90, 1.23] (30) | 0.95 [0.86, 1.10] (30) | 1.01 [0.89, 1.11] (30) | 0.68 [0.65, 0.75] (29) | 0.41 [0.37, 0.42] (30) |
| Controls A | three rates; fit with the true rate | 1.69 [0.89, 5.67] (11) | 1.24 [0.81, 1.38] (11) | 0.98 [0.80, 1.43] (10) | 0.65 [0.58, 1.04] (9) | 0.36 [0.34, 0.45] (7) |
| Controls A | rate 1.1e-4; fit with the true rate | 0.88 [no interval] (4) | 0.80 [no interval] (4) | 0.79 [no interval] (4) | 0.63 [no interval] (4) | 0.40 [no interval] (4) |
| Controls A | rate 4.9e-4; fit with the true rate | 1.69 [no interval] (3) | 1.34 [no interval] (3) | 0.99 [no interval] (3) | 0.62 [no interval] (3) | 0.36 [no interval] (3) |
| Controls A | rate 2.2e-3; fit with the true rate | 7.87 [no interval] (4) | 1.34 [no interval] (4) | 1.80 [no interval] (3) | 1.38 [no interval] (2) | no value (0) |
| Controls A | three rates; fit with the default rate | 2.41 [0.88, 9.32] (11) | 1.19 [0.74, 1.44] (11) | 1.12 [0.69, 1.89] (10) | 0.76 [0.57, 1.79] (9) | 0.40 [0.37, 0.46] (7) |
| Controls A | rate 1.1e-4; fit with the default rate | 0.86 [no interval] (4) | 0.73 [no interval] (4) | 0.67 [no interval] (4) | 0.58 [no interval] (4) | 0.42 [no interval] (4) |
| Controls A | rate 4.9e-4; fit with the default rate | 2.41 [no interval] (3) | 1.27 [no interval] (3) | 1.19 [no interval] (3) | 0.81 [no interval] (3) | 0.40 [no interval] (3) |
| Controls A | rate 2.2e-3; fit with the default rate | 13.17 [no interval] (4) | 1.45 [no interval] (4) | 1.98 [no interval] (3) | 2.54 [no interval] (2) | no value (0) |
| Controls A | lowest rate; one fit | 0.98 [0.95, 1.15] (15) | 0.93 [0.87, 1.13] (15) | 0.96 [0.79, 0.99] (15) | 0.62 [0.53, 0.70] (15) | 0.33 [0.30, 0.38] (13) |
| Controls B | three rates; fit with the true rate | 1.73 [0.88, 2.83] (12) | 1.17 [0.86, 1.44] (12) | 1.34 [1.03, 1.59] (12) | 1.10 [0.93, 1.19] (12) | 0.47 [0.34, 0.71] (9) |
| Controls B | rate 1.1e-4; fit with the true rate | 0.86 [no interval] (4) | 0.85 [no interval] (4) | 1.23 [no interval] (4) | 1.05 [no interval] (4) | 0.35 [no interval] (4) |
| Controls B | rate 4.9e-4; fit with the true rate | 2.07 [no interval] (4) | 1.44 [no interval] (4) | 1.34 [no interval] (4) | 1.16 [no interval] (4) | 0.59 [no interval] (4) |
| Controls B | rate 2.2e-3; fit with the true rate | 3.44 [no interval] (4) | 1.28 [no interval] (4) | 1.26 [no interval] (4) | 0.98 [no interval] (4) | 0.51 [no interval] (1) |
| Controls B | three rates; fit with the default rate | 1.23 [0.89, 5.51] (12) | 1.08 [0.85, 1.34] (12) | 1.08 [0.81, 1.53] (12) | 0.92 [0.81, 1.30] (12) | 0.60 [0.39, 0.70] (9) |
| Controls B | rate 1.1e-4; fit with the default rate | 0.83 [no interval] (4) | 0.78 [no interval] (4) | 0.77 [no interval] (4) | 0.73 [no interval] (4) | 0.42 [no interval] (4) |
| Controls B | rate 4.9e-4; fit with the default rate | 1.25 [no interval] (4) | 1.13 [no interval] (4) | 1.10 [no interval] (4) | 0.92 [no interval] (4) | 0.62 [no interval] (4) |
| Controls B | rate 2.2e-3; fit with the default rate | 8.96 [no interval] (4) | 1.44 [no interval] (4) | 1.91 [no interval] (4) | 1.59 [no interval] (4) | 0.69 [no interval] (1) |
| Controls B | lowest rate; one fit | 0.94 [0.83, 1.23] (15) | 1.04 [0.81, 1.09] (15) | 1.37 [1.04, 1.74] (15) | 0.78 [0.57, 1.05] (12) | 0.32 [0.29, 0.47] (12) |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 1.18 [1.08, 1.33] (15) | 1.09 [1.02, 1.13] (15) | 0.96 [0.88, 1.03] (15) | 0.77 [0.75, 0.80] (15) | 0.62 [0.58, 0.69] (15) |
| Coupled landscapes together | rate 4.9e-4; fit with the default rate | 1.53 [1.41, 2.20] (15) | 1.10 [1.06, 1.12] (15) | 1.05 [1.03, 1.09] (15) | 0.89 [0.86, 0.92] (15) | 0.69 [0.63, 0.75] (15) |

Share of the squared error of small steps, %:

| Landscape set | Rate; fit | 0 cells | 1 cell | 2 to 4 | 5 to 19 | 20 or more |
| --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | three rates; fit with the true rate | 97.70 [96.52, 98.17] (23) | 1.69 [1.49, 2.57] (23) | 0.47 [0.26, 0.72] (23) | 0.08 [0.05, 0.15] (23) | 0.00 [0.00, 0.02] (23) |
| Own landscapes | rate 1.1e-4; fit with the true rate | 97.49 [96.30, 98.12] (8) | 1.81 [1.50, 2.57] (8) | 0.55 [0.46, 0.86] (8) | 0.15 [0.08, 0.29] (8) | 0.03 [0.02, 0.05] (8) |
| Own landscapes | rate 4.9e-4; fit with the true rate | 96.52 [95.79, 97.54] (7) | 2.86 [2.02, 3.52] (7) | 0.63 [0.47, 0.76] (7) | 0.08 [0.06, 0.15] (7) | 0.00 [0.00, 0.02] (7) |
| Own landscapes | rate 2.2e-3; fit with the true rate | 99.48 [98.26, 99.83] (8) | 0.45 [0.16, 1.49] (8) | 0.06 [0.01, 0.23] (8) | 0.00 [0.00, 0.03] (8) | 0.00 [0.00, 0.00] (8) |
| Own landscapes | three rates; fit with the default rate | 97.50 [96.22, 98.43] (23) | 1.83 [0.40, 2.76] (23) | 0.51 [0.07, 0.83] (23) | 0.09 [0.03, 0.13] (23) | 0.00 [0.00, 0.02] (23) |
| Own landscapes | rate 1.1e-4; fit with the default rate | 97.58 [96.01, 98.21] (8) | 1.78 [1.56, 2.80] (8) | 0.50 [0.29, 0.89] (8) | 0.14 [0.07, 0.33] (8) | 0.03 [0.02, 0.05] (8) |
| Own landscapes | rate 4.9e-4; fit with the default rate | 95.87 [95.25, 96.75] (7) | 2.94 [2.52, 3.74] (7) | 0.83 [0.61, 0.94] (7) | 0.12 [0.09, 0.16] (7) | 0.00 [0.00, 0.02] (7) |
| Own landscapes | rate 2.2e-3; fit with the default rate | 99.97 [99.53, 100.00] (8) | 0.03 [0.00, 0.40] (8) | 0.00 [0.00, 0.07] (8) | 0.00 [0.00, 0.00] (8) | 0.00 [0.00, 0.00] (8) |
| Own landscapes | lowest rate; one fit | 98.03 [97.88, 98.28] (30) | 1.29 [1.22, 1.49] (30) | 0.44 [0.37, 0.52] (30) | 0.11 [0.10, 0.16] (30) | 0.02 [0.02, 0.03] (30) |
| Controls A | three rates; fit with the true rate | 95.90 [93.60, 99.06] (11) | 2.63 [0.70, 5.09] (11) | 0.84 [0.23, 1.23] (11) | 0.12 [0.01, 0.29] (11) | 0.01 [0.00, 0.04] (11) |
| Controls A | rate 1.1e-4; fit with the true rate | 95.72 [no interval] (4) | 2.64 [no interval] (4) | 1.18 [no interval] (4) | 0.37 [no interval] (4) | 0.08 [no interval] (4) |
| Controls A | rate 4.9e-4; fit with the true rate | 93.18 [no interval] (3) | 5.84 [no interval] (3) | 1.11 [no interval] (3) | 0.12 [no interval] (3) | 0.01 [no interval] (3) |
| Controls A | rate 2.2e-3; fit with the true rate | 99.51 [no interval] (4) | 0.36 [no interval] (4) | 0.12 [no interval] (4) | 0.01 [no interval] (4) | 0.00 [no interval] (4) |
| Controls A | three rates; fit with the default rate | 96.72 [96.06, 99.91] (11) | 2.10 [0.05, 3.11] (11) | 0.68 [0.03, 0.87] (11) | 0.10 [0.00, 0.26] (11) | 0.01 [0.00, 0.08] (11) |
| Controls A | rate 1.1e-4; fit with the default rate | 96.60 [no interval] (4) | 2.18 [no interval] (4) | 0.87 [no interval] (4) | 0.30 [no interval] (4) | 0.10 [no interval] (4) |
| Controls A | rate 4.9e-4; fit with the default rate | 96.06 [no interval] (3) | 3.11 [no interval] (3) | 0.68 [no interval] (3) | 0.10 [no interval] (3) | 0.01 [no interval] (3) |
| Controls A | rate 2.2e-3; fit with the default rate | 99.94 [no interval] (4) | 0.05 [no interval] (4) | 0.02 [no interval] (4) | 0.00 [no interval] (4) | 0.00 [no interval] (4) |
| Controls A | lowest rate; one fit | 97.48 [97.27, 98.05] (15) | 1.54 [1.26, 1.80] (15) | 0.67 [0.58, 0.75] (15) | 0.16 [0.15, 0.20] (15) | 0.02 [0.01, 0.04] (15) |
| Controls B | three rates; fit with the true rate | 97.58 [96.54, 98.20] (12) | 1.84 [1.28, 2.66] (12) | 0.53 [0.41, 0.68] (12) | 0.08 [0.04, 0.17] (12) | 0.00 [0.00, 0.01] (12) |
| Controls B | rate 1.1e-4; fit with the true rate | 97.66 [no interval] (4) | 1.57 [no interval] (4) | 0.59 [no interval] (4) | 0.11 [no interval] (4) | 0.01 [no interval] (4) |
| Controls B | rate 4.9e-4; fit with the true rate | 96.50 [no interval] (4) | 2.66 [no interval] (4) | 0.66 [no interval] (4) | 0.17 [no interval] (4) | 0.01 [no interval] (4) |
| Controls B | rate 2.2e-3; fit with the true rate | 98.18 [no interval] (4) | 1.52 [no interval] (4) | 0.27 [no interval] (4) | 0.03 [no interval] (4) | 0.00 [no interval] (4) |
| Controls B | three rates; fit with the default rate | 98.00 [95.62, 99.14] (12) | 1.60 [0.69, 3.27] (12) | 0.37 [0.11, 0.76] (12) | 0.09 [0.01, 0.13] (12) | 0.01 [0.00, 0.01] (12) |
| Controls B | rate 1.1e-4; fit with the default rate | 98.24 [no interval] (4) | 1.43 [no interval] (4) | 0.26 [no interval] (4) | 0.07 [no interval] (4) | 0.02 [no interval] (4) |
| Controls B | rate 4.9e-4; fit with the default rate | 95.62 [no interval] (4) | 3.27 [no interval] (4) | 0.76 [no interval] (4) | 0.13 [no interval] (4) | 0.01 [no interval] (4) |
| Controls B | rate 2.2e-3; fit with the default rate | 99.55 [no interval] (4) | 0.33 [no interval] (4) | 0.10 [no interval] (4) | 0.01 [no interval] (4) | 0.00 [no interval] (4) |
| Controls B | lowest rate; one fit | 98.36 [98.09, 98.52] (15) | 1.21 [1.00, 1.43] (15) | 0.43 [0.30, 0.51] (15) | 0.08 [0.04, 0.11] (15) | 0.01 [0.00, 0.03] (15) |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 93.25 [91.38, 94.68] (15) | 5.55 [4.24, 7.10] (15) | 1.03 [0.83, 1.12] (15) | 0.13 [0.11, 0.19] (15) | 0.01 [0.00, 0.02] (15) |
| Coupled landscapes together | rate 4.9e-4; fit with the default rate | 95.80 [94.95, 96.99] (15) | 3.29 [2.41, 3.44] (15) | 0.69 [0.45, 0.76] (15) | 0.10 [0.06, 0.14] (15) | 0.00 [0.00, 0.01] (15) |

*Without the event partners chosen with the truth: S `axis1/ua_item5.tsv`, `nodes` bench.*

### B11. From a frequent karyotype to its neighbours

| Landscape set | Rate; fit | Bases | 11 d, with cells | 26 d, with cells | 70 d, with cells | 11 d, no cells | 26 d, no cells | 70 d, no cells |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Own landscapes | rate 1.1e-4; fit with the true rate | 8 | +0.002 [−0.011, +0.024] | −0.024 [−0.040, +0.009] | −0.032 [−0.051, −0.006] | +0.027 [−0.003, +0.047] | +0.014 [−0.008, +0.056] | +0.027 [+0.004, +0.068] |
| Own landscapes | rate 4.9e-4; fit with the true rate | 7 | +0.019 [−0.028, +0.030] | −0.002 [−0.046, +0.005] | −0.012 [−0.056, +0.002] | +0.020 [+0.003, +0.048] | −0.007 [−0.021, +0.029] | −0.012 [−0.056, +0.034] |
| Own landscapes | rate 2.2e-3; fit with the true rate | 8 | −0.008 [−0.039, +0.007] | −0.017 [−0.029, +0.008] | +0.009 [−0.010, +0.046] | −0.067 [−0.113, +0.030] | −0.067 [−0.265, −0.012] | −0.146 [−0.273, −0.031] |
| Own landscapes | rate 1.1e-4; fit with the default rate | 8 | +0.058 [+0.043, +0.106] | +0.020 [−0.002, +0.101] | +0.034 [+0.002, +0.055] | +0.094 [+0.066, +0.139] | +0.072 [+0.032, +0.149] | +0.066 [+0.032, +0.193] |
| Own landscapes | rate 4.9e-4; fit with the default rate | 7 | +0.117 [+0.100, +0.163] | +0.112 [+0.080, +0.144] | +0.095 [+0.078, +0.121] | +0.135 [+0.096, +0.174] | +0.119 [+0.086, +0.167] | +0.119 [+0.050, +0.152] |
| Own landscapes | rate 2.2e-3; fit with the default rate | 8 | +0.255 [+0.228, +0.291] | +0.252 [+0.219, +0.291] | +0.271 [+0.256, +0.307] | +0.200 [+0.147, +0.246] | +0.172 [+0.002, +0.203] | +0.101 [−0.047, +0.225] |
| Own landscapes | lowest rate; one fit | 30 | +0.004 [−0.017, +0.019] | −0.026 [−0.037, −0.017] | −0.030 [−0.051, −0.025] | +0.018 [−0.004, +0.037] | −0.001 [−0.028, +0.009] | +0.023 [−0.001, +0.054] |
| Controls A | rate 1.1e-4; fit with the true rate | 4 | −0.020 [no interval] | −0.025 [no interval] | −0.026 [no interval] | −0.012 [no interval] | −0.025 [no interval] | −0.017 [no interval] |
| Controls A | rate 4.9e-4; fit with the true rate | 3 | +0.008 [no interval] | −0.011 [no interval] | −0.029 [no interval] | +0.015 [no interval] | +0.001 [no interval] | −0.012 [no interval] |
| Controls A | rate 2.2e-3; fit with the true rate | 1 to 4 | −0.111 [no interval] | −0.059 [no interval] | −0.325 [no interval] | −0.151 [no interval] | −0.199 [no interval] | −0.564 [no interval] |
| Controls A | rate 1.1e-4; fit with the default rate | 4 | +0.018 [no interval] | +0.007 [no interval] | −0.015 [no interval] | +0.023 [no interval] | +0.009 [no interval] | −0.001 [no interval] |
| Controls A | rate 4.9e-4; fit with the default rate | 3 | +0.078 [no interval] | +0.049 [no interval] | +0.018 [no interval] | +0.088 [no interval] | +0.055 [no interval] | +0.034 [no interval] |
| Controls A | rate 2.2e-3; fit with the default rate | 1 to 4 | +0.099 [no interval] | +0.170 [no interval] | +0.046 [no interval] | +0.013 [no interval] | +0.038 [no interval] | −0.283 [no interval] |
| Controls A | lowest rate; one fit | 15 | −0.014 [−0.023, +0.027] | −0.021 [−0.039, −0.014] | −0.028 [−0.034, −0.016] | −0.001 [−0.018, +0.028] | −0.022 [−0.050, −0.012] | −0.013 [−0.022, −0.009] |
| Controls B | rate 1.1e-4; fit with the true rate | 4 | −0.064 [no interval] | −0.076 [no interval] | −0.055 [no interval] | +0.002 [no interval] | −0.005 [no interval] | +0.007 [no interval] |
| Controls B | rate 4.9e-4; fit with the true rate | 4 | −0.068 [no interval] | −0.070 [no interval] | −0.058 [no interval] | −0.058 [no interval] | −0.057 [no interval] | −0.032 [no interval] |
| Controls B | rate 2.2e-3; fit with the true rate | 2 to 4 | −0.044 [no interval] | −0.113 [no interval] | −0.100 [no interval] | −0.015 [no interval] | −0.096 [no interval] | −0.121 [no interval] |
| Controls B | rate 1.1e-4; fit with the default rate | 4 | +0.033 [no interval] | +0.008 [no interval] | +0.000 [no interval] | +0.095 [no interval] | +0.069 [no interval] | +0.056 [no interval] |
| Controls B | rate 4.9e-4; fit with the default rate | 4 | +0.087 [no interval] | +0.053 [no interval] | +0.025 [no interval] | +0.090 [no interval] | +0.063 [no interval] | +0.050 [no interval] |
| Controls B | rate 2.2e-3; fit with the default rate | 2 to 4 | +0.132 [no interval] | +0.146 [no interval] | +0.098 [no interval] | +0.167 [no interval] | +0.158 [no interval] | +0.073 [no interval] |
| Controls B | lowest rate; one fit | 15 | −0.022 [−0.062, −0.011] | −0.048 [−0.073, −0.034] | −0.039 [−0.052, −0.030] | +0.006 [−0.008, +0.019] | −0.028 [−0.057, +0.004] | −0.004 [−0.034, +0.024] |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 15 | +0.039 [+0.020, +0.056] | +0.001 [−0.016, +0.017] | −0.004 [−0.020, +0.028] | +0.080 [+0.064, +0.115] | +0.053 [+0.039, +0.083] | +0.063 [+0.042, +0.094] |
| Coupled landscapes together | rate 4.9e-4; fit with the default rate | 15 | +0.104 [+0.081, +0.140] | +0.080 [+0.060, +0.124] | +0.049 [+0.032, +0.079] | +0.155 [+0.135, +0.185] | +0.130 [+0.115, +0.167] | +0.119 [+0.090, +0.142] |

Beside it, twice the rate times interval times true division rate (fit with the true rate; the lowest rate last):

| Landscape set | Rate; fit | 11 days | 26 days | 70 days |
| --- | --- | --- | --- | --- |
| Own landscapes | rate 1.1e-4; fit with the true rate | 0.0018 [0.0017, 0.0025] | 0.0048 [0.0043, 0.0060] | 0.0164 [0.0150, 0.0175] |
| Own landscapes | rate 4.9e-4; fit with the true rate | 0.0102 [0.0084, 0.0116] | 0.0260 [0.0209, 0.0285] | 0.0837 [0.0783, 0.0845] |
| Own landscapes | rate 2.2e-3; fit with the true rate | 0.0499 [0.0411, 0.0558] | 0.1317 [0.1003, 0.1514] | 0.3831 [0.3477, 0.4325] |
| Coupled landscapes together | rate 4.9e-4; fit with the true rate | 0.0229 [0.0173, 0.0300] | 0.0630 [0.0477, 0.0804] | 0.2088 [0.1730, 0.2591] |
| Controls A | rate 1.1e-4; fit with the true rate | 0.0012 [no interval] | 0.0032 [no interval] | 0.0103 [no interval] |
| Controls A | rate 4.9e-4; fit with the true rate | 0.0068 [no interval] | 0.0171 [no interval] | 0.0519 [no interval] |
| Controls A | rate 2.2e-3; fit with the true rate | 0.0340 [no interval] | 0.0838 [no interval] | 0.2582 [no interval] |
| Controls B | rate 1.1e-4; fit with the true rate | 0.0013 [no interval] | 0.0033 [no interval] | 0.0102 [no interval] |
| Controls B | rate 4.9e-4; fit with the true rate | 0.0051 [no interval] | 0.0132 [no interval] | 0.0518 [no interval] |
| Controls B | rate 2.2e-3; fit with the true rate | 0.0278 [no interval] | 0.0808 [no interval] | 0.3155 [no interval] |
| Own landscapes | lowest rate; one fit | 0.0008 [0.0006, 0.0008] | 0.0020 [0.0017, 0.0021] | 0.0063 [0.0058, 0.0069] |
| Controls A | lowest rate; one fit | 0.0005 [0.0005, 0.0006] | 0.0014 [0.0013, 0.0016] | 0.0045 [0.0043, 0.0050] |
| Controls B | lowest rate; one fit | 0.0005 [0.0005, 0.0006] | 0.0013 [0.0012, 0.0015] | 0.0039 [0.0037, 0.0042] |

*In this last table a first round of the recomputation differed in 12 interval ends; the rerun agrees (section 7). Source: S `axis1/ua_item6_beside.tsv`.*

## Appendix C. Hashes

| File | sha256 |
| --- | --- |
| `results_local/ua/ua_s1_20261225/score/forecast/ua_manifest.tsv` | 4e8abe57b5ab3867c560d7f4fbbf95fa4e6bdf04eed4cf9e674999e2f69e2730 |
| `results_local/ua/ua_s1_20261225/score/axis1/ua_manifest.tsv` | 6ac806ae53c95f47e807223b18c1261a588575647e1cd3b8f6da3cdf709fc49f |
| `design/D_UA_STAGE1_r4.md` | dd24d655bdb94aa684feead9ad224b9357474db0a9eb32f32b6d9bfb213646ad |
| `design/D_UA_STAGE1_AMEND1_r2.md` | 9a98a981df7fcc9d749a4442a8438604b452502520265e6e5524e6ad4730f030 |
| `report/REP_L2d_gap_Ver2.md` | 4115aa1e8cad7159bd8752aed653d5f11fbe9376c61c360add98d639ac9b6b3a |
| `log/UA_1.6s2.md` | 7d86602571165b2a855ec522d0b1c8d91de94c19d93fd46e857499be49a3d978 |
| `briefs/UA_1.7s_report.md` | d09dd2547d142c31459ab209dec9a207365be5486fdfadffe9f339c4abb4310b |
| `briefs/UA_1.7s_facts.md` | 28385d4b4c5a18d0131b01ab81a0a1eea1885e298374cee71ef0ac07ee414c51 |
| `briefs/UA_1.7s_facts_2A.md` | b63b48cbacff29cac79cf70609f44e85992d542ae0eee310eb851f31a363258b |
| `log/gate_ua_s1_pilot.txt` | 8e8e2df91c22200618b8cbf3f2b31cb0072a87ea7fb740753ecf2dc41f3704f6 |
| `log/gate_ua_s1_recompute.txt` | 15a9f892b100c35f397f9cc101fecbb47e9888616b3075b2128687afe8eb2a69 |
| `R/kn_ua_s1_report_tab_Ver2.R` | 65824065bc5600b5072913405dd011b4a96af30f3eacdd226ab264d9ea5b6e34 |
| `R/kn_ua_s1_report_fig.R` | 7580c6e3fe36676647f4a48138032e6fe28bbabad4be705b692245381d520297 |
| `report/fig_UA_stage1/REP_text_Ver2.md` | 7eaac7b063538460f053ecfa084ee454c67d7f505ad0119dc628592dce7e891d |
| `report/fig_UA_stage1/fig1_level_part.png` | a06c497a3261377ada4cbae202ae77fd0c19ceb96a6ca04fa20acfa91594250c |
| `report/fig_UA_stage1/fig1_level_part.pdf` | c2defe525e8d54d97c483fdd64b68bff064bf90695213ed8d4c8067939faf9e3 |
| `report/fig_UA_stage1/fig2_repair_by_horizon.png` | 8dc9f4e72e444976676933227f98af32e2a64698fb979ee8af464bff96c9392a |
| `report/fig_UA_stage1/fig2_repair_by_horizon.pdf` | c62c215f60a2a6e6e01a94e6928b0a57b747681366f1c7b047e94c558c0b9438 |
| `report/fig_UA_stage1/fig3_steps_by_cells.png` | 0fae85cd625c6abd6997d70f262b7d84e64c65012b5f96c6d65741e97d8abcf4 |
| `report/fig_UA_stage1/fig3_steps_by_cells.pdf` | 99d7c601d091bd5f0557234b4b87fd6cb79f0084a6a55eaa82acc00fe35bc345 |
