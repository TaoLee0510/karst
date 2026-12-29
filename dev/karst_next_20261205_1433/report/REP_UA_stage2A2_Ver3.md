# Two ways of handling uncertain fitness values in KARST's forecast: neither helps

For Tao. Line UA, stage 2A-2, 26 December 2026. Author: the main session of the line, which did not write the scoring program or the second program. Development simulations only; no real data. The numbers from the score tables were put in by script.

Version 3: corrected twice after the number check by another agent (`log/UA_2A.15c.md`). No number of a table was wrong; sentences that said more than the numbers show were changed.

## First page

**The question.** KARST's fitness values are uncertain, most of all for rare karyotypes. A forecast treats them as if they were exact. Two changes of the forecast step were tested. Neither needs a new fit.

- **Shrinkage:** each fitness value is pulled towards the average of the starting cells, the more so the less certain it is.
- **Averaging over possible landscapes:** 20 landscapes that all agree with the data are drawn from KARST's fit, each is forecast, and the 20 forecasts are averaged.

Both were tested on the two routes that you kept at the last gate:

- **Route 1:** KARST at the model's own growth level. Starting cells whose karyotype is not on KARST's map are left out.
- **Route 2:** the same, with every starting cell taking part (the "second form" of the last report).

**The answer: neither change makes the forecast better, on either route.**

| Change of the log score | Own landscapes (12 bases) | Coupled landscapes (6 bases) |
| --- | --- | --- |
| Shrinkage, route 1 | −0.001 [−0.014, +0.021] no difference | −0.005 [−0.011, +0.003] no difference |
| Shrinkage, route 2 | +0.005 [−0.010, +0.024] no difference | 0.000 [−0.010, +0.009] no difference |
| Averaging, route 1 (calculation) | +0.005 [−0.004, +0.051] no difference | −0.010 [−0.012, +0.001] no difference |
| Averaging, route 2 (calculation) | +0.020 [−0.008, +0.040] no difference | −0.014 [−0.026, +0.015] no difference |

*Nat per cell, each change against the same route without it; above 0 = better. Medians over bases; [ ]: 95% interval. "No difference": the whole interval lies within 10% of what the true landscape would gain. "Calculation": expected cell numbers without random runs; the other rows are simulations with five runs. Source: S `ua_diff.tsv`.*

![Change of the log score by each change of the forecast step](fig_UA_stage2A2/fig1_steps.png)

- **Shrinkage also makes the map worse.** The error of the relative fitness values grows by 4% to 9% (route 1) and 4% to 6% (route 2) on the own landscapes, and by 4% to 5% and 0% to 6% on the coupled ones. The line was 2%.
- **Averaging was tested by calculation only.** It did not reach the condition for the costlier simulations with 20 runs, so these are not needed. That is not a proof that it has no effect in a simulation.
- **Both routes go on unchanged.** The largest part of the gap to the true landscape is still there: route 1 −0.954 [−1.564, −0.701] (own) and −0.911 [−1.058, −0.836] (coupled), route 2 −0.692 [−1.215, −0.529] and −0.549 [−0.683, −0.417].
- **At KARST's default missegregation rate** (a user usually does not know the true one) both routes also score above default KARST: route 1 +0.137 [+0.100, +0.176] (own) and +0.123 [+0.089, +0.135] (coupled), route 2 +0.377 [+0.221, +0.509] and +0.510 [+0.419, +0.572].

**What could turn a conclusion**

- **Few bases:** 12 and 6. A single base weighs much, and the controls have 6 bases each.
- **On controls B a gain is not excluded.** Shrinkage gives +0.026 [−0.002, +0.100] not decided (not known) on route 1 and +0.066 [−0.004, +0.193] not decided (not known) on route 2; averaging on route 2 +0.071 [−0.002, +0.170] not decided (not known). The controls have no vote for a change, only against one.
- **On the own landscapes the changes look better at the lowest missegregation rate than at the others** (section 5). These are 4 bases without an interval: a hint, not a result.

## 1. How to read the numbers

- **Log score:** how probable the true cells are under the forecast, in nat per cell. "X minus Y" above 0 means that X is better.
- **Values** are medians over base landscapes. Intervals: 95%, 10,000 resamples of whole bases.
- **Words** use the possible gain, true landscape minus the forecast compared against. *No difference*: the whole interval lies within 10% of it. *Better* / *worse*: the whole interval lies above / below 0, and the difference is more than 10%. *Ahead* / *behind*: the same, but the difference is smaller. *Not decided*: none of these, so not known.
- **Neutral:** all karyotypes equally fit, at the true growth level. **Default KARST:** what the package does today.
- **Selection signal:** over the data sets, does the forecast move far where the true population moves far? A rank correlation; 1 = same order.
- **Own landscapes** (120 data sets) and **coupled landscapes** (168) are the main sets. **Controls A and B** (24 and 26) are own landscapes without a driver event, on two backgrounds.
- **Your decision of 26 December, 11:41:** a change is judged against the route without it, not against default KARST.

## 2. Where the two routes stand

| Log score of the route | Own landscapes | Coupled landscapes | Controls A | Controls B |
| --- | --- | --- | --- | --- |
| Route 1 minus default KARST | +0.101 [+0.053, +0.153] ahead | +0.115 [+0.075, +0.137] better | +0.156 [+0.024, +0.323] better | +0.187 [+0.002, +0.312] better |
| Route 2 minus default KARST | +0.286 [+0.214, +0.394] better | +0.506 [+0.403, +0.574] better | +0.380 [+0.067, +0.678] better | +0.381 [+0.199, +1.126] better |
| Route 2 minus route 1 | +0.169 [+0.067, +0.337] better | +0.419 [+0.296, +0.441] better | +0.157 [+0.004, +0.462] better | +0.196 [+0.069, +0.939] better |
| Route 1 minus neutral | −0.094 [−0.304, +0.104] not decided (not known) | −0.526 [−0.589, −0.392] worse | −0.215 [−0.783, +0.082] not decided (not known) | −0.358 [−1.115, −0.254] worse |
| Route 2 minus neutral | +0.080 [+0.004, +0.252] ahead | −0.088 [−0.199, −0.064] worse | −0.058 [−0.321, +0.085] not decided (not known) | −0.126 [−0.368, −0.029] worse |

*Simulation. The forecasts are those of stage 2A-1; route 1 minus default KARST and route 2 minus route 1 were computed again in this stage, with difference 0. Source: S `ua_diff.tsv`, `ua_repro.tsv`.*

- Both routes score above default KARST in all four sets.
- **Against neutral, only route 2 on the own landscapes is ahead.** On the coupled landscapes both routes are worse than neutral.
- **Error of the share of frequent karyotypes** (lower is better; median): own landscapes, default KARST 0.100, route 1 0.075, route 2 0.077, neutral 0.074; coupled, 0.053, 0.039, 0.033, 0.012.
- **Distance between forecast and true population** (Wasserstein, copy numbers; below 0 = closer than default KARST): route 1 −0.027 [−0.037, −0.003] (own), −0.025 [−0.031, −0.019] (coupled); route 2 −0.153 [−0.250, −0.017], −0.144 [−0.268, −0.128].

## 3. Shrinkage

**How much is moved.** On route 1, by the median over bases, 33% (own) and 42% (coupled) of the karyotypes on the map lose their own value and get the average. Among the karyotypes that the fit left out it is 75% and 100%. On route 2 the shares are 38% and 46%, and 75% and 100%.

**Error of the relative fitness values, shrunk over not shrunk** (1 = unchanged, above 1 = worse; line 1.02)

| Distance from a karyotype with cells | Route 1, own | Route 1, coupled | Route 2, own | Route 2, coupled |
| --- | --- | --- | --- | --- |
| 0 | 1.090 | 1.039 | 1.049 | 1.004 |
| 1 | 1.037 | 1.040 | 1.043 | 1.052 |
| 2 | 1.061 | 1.047 | 1.064 | 1.055 |

*Source: S `ua_fa.tsv`; the shares: Z `ua_z_shares.tsv`, primary setting.*

All ratios are above the line except one: route 2, coupled, distance 0. So pulling the values to the average takes away more correct information than noise.

**Other settings** (calculation, beside, no vote). None is better on a main set.

| Log score against the route without shrinkage | Route 1, own | Route 1, coupled | Route 2, own | Route 2, coupled |
| --- | --- | --- | --- | --- |
| Weaker shrinkage | 0.000 [−0.004, +0.019] no difference | 0.000 [−0.006, +0.006] no difference | +0.005 [−0.007, +0.024] no difference | +0.003 [−0.004, +0.014] no difference |
| Stronger shrinkage | −0.015 [−0.038, −0.002] no difference | −0.013 [−0.023, −0.005] no difference | −0.005 [−0.036, +0.009] no difference | −0.013 [−0.024, +0.003] no difference |
| Only the model's own uncertainty | −0.001 [−0.010, +0.023] no difference | −0.003 [−0.007, +0.006] no difference | +0.006 [−0.008, +0.027] no difference | +0.001 [−0.006, +0.013] no difference |
| Stronger only for karyotypes without cells | −0.004 [−0.027, +0.001] no difference | −0.009 [−0.015, +0.001] no difference | −0.001 [−0.019, +0.011] no difference | −0.006 [−0.015, +0.007] no difference |

## 4. Averaging over possible landscapes

| Log score against the route without shrinkage and without averaging (calculation) | Own landscapes | Coupled landscapes | Controls A | Controls B |
| --- | --- | --- | --- | --- |
| Route 1, 20 landscapes | +0.005 [−0.004, +0.051] no difference | −0.010 [−0.012, +0.001] no difference | −0.001 [−0.019, +0.020] no difference | +0.016 [0.000, +0.084] no difference |
| Route 2, 20 landscapes | +0.020 [−0.008, +0.040] no difference | −0.014 [−0.026, +0.015] no difference | +0.006 [−0.005, +0.023] no difference | +0.071 [−0.002, +0.170] not decided (not known) |
| Route 1, shrunk, then 20 landscapes | −0.002 [−0.011, +0.024] no difference | −0.005 [−0.010, +0.002] no difference | −0.001 [−0.012, +0.019] no difference | +0.030 [−0.002, +0.151] not decided (not known) |
| Route 2, shrunk, then 20 landscapes | +0.011 [−0.005, +0.032] no difference | 0.000 [−0.008, +0.010] no difference | +0.002 [−0.009, +0.031] no difference | +0.072 [−0.002, +0.260] not decided (not known) |
| Route 1, with KARST's wider calibrated spread | −1.386 [−2.468, −0.869] worse | −0.091 [−0.147, −0.053] behind | −0.261 [−0.489, −0.022] worse | −0.130 [−2.145, −0.009] worse |
| Route 2, with KARST's wider calibrated spread | −1.393 [−2.483, −0.899] worse | −0.108 [−0.161, −0.068] worse | −0.266 [−0.498, −0.033] worse | −0.143 [−2.388, −0.014] worse |

*Source: S `ua_diff.tsv`, engine det.*

- **KARST's wider calibrated spread makes the forecast much worse on the own landscapes, and worse by about 0.1 on the coupled ones.** KARST widens its uncertainty so that its intervals cover the truth. Drawing whole landscapes from that wider spread changes the log score by −1.386 (route 1) and −1.393 (route 2) nat per cell on the own landscapes.
- **Twenty landscapes are enough.** The median change with 50 in place of 20 was to stay within 0.005; it does on both routes and both main sets (table below).
- **On the coupled landscapes the selection signal falls with averaging.** Route 2: −0.088 [−0.120, −0.049]; route 1 from its own start: −0.058 [−0.099, −0.015]. For route 1 from all starting cells a fall is not shown: −0.009 [−0.028, +0.017].
- **On the own landscapes a fall is not shown,** but by the point value, which the line of −0.03 uses, route 2 breaks it (−0.0305) and route 1 from its own start just holds it (−0.0300): −0.030 [−0.092, +0.019] and −0.030 [−0.080, +0.031].

| 50 against 20 landscapes, log score (60 data sets) | Median change | Size of the change, median over data sets | Size of the change, 90% of data sets below |
| --- | --- | --- | --- |
| Route 1, own | +0.0001 | 0.0012 | 0.0267 |
| Route 1, coupled | +0.0005 | 0.0010 | 0.0051 |
| Route 2, own | +0.0012 | 0.0039 | 0.0273 |
| Route 2, coupled | +0.0005 | 0.0037 | 0.0129 |

*Source: S `ua_draws.tsv`.*

## 5. By missegregation rate

Point values without intervals on the own landscapes: 4 bases per rate, too few to read. The coupled landscapes have one rate only, the middle one.

| Log score | Own, 1.1e-4 | Own, 4.9e-4 | Own, 2.2e-3 | Coupled, 4.9e-4 |
| --- | --- | --- | --- | --- |
| Shrinkage, route 1 | +0.051 | −0.005 | −0.004 | −0.005 |
| Shrinkage, route 2 | +0.062 | −0.006 | +0.005 | 0.000 |
| Averaging, route 1 (calculation) | +0.119 | +0.005 | −0.004 | −0.010 |
| Averaging, route 2 (calculation) | +0.105 | +0.004 | +0.007 | −0.014 |
| Route 1 minus default KARST | +0.197 | +0.104 | +0.069 | +0.115 |
| Route 2 minus default KARST | +0.286 | +0.461 | +0.185 | +0.506 |
| Route 1 minus neutral | −0.094 | −0.349 | +0.197 | −0.526 |
| Route 2 minus neutral | +0.034 | −0.002 | +0.296 | −0.088 |

*Missegregation rate per chromosome copy and division. Source: S `ua_by_rate.tsv`.*

- At the lowest rate both changes gain on both routes, by 0.05 to 0.12 nat per cell. At the two higher rates every change is within 0.02 of 0.
- Both routes score above default KARST at every rate.

## 6. The guardrails

| Guardrail, change against the route without it | Shrinkage, route 1 | Shrinkage, route 2 | Averaging, route 1 (beside) | Averaging, route 2 (beside) |
| --- | --- | --- | --- | --- |
| Error of the map, at most 1.02 times | **broken** on both sets | **broken** on both sets | not asked | not asked |
| Log score in the controls, interval not below −0.02 | A broken, B holds | A broken, B holds | A holds, B holds | A holds, B holds |
| Selection signal from its own start, at most 0.03 lower | own holds, coupled broken | own holds, coupled holds | own holds, coupled broken | own broken, coupled broken |
| Selection signal from all starting cells, the same | own holds, coupled holds | own holds, coupled holds | own holds, coupled holds | own broken, coupled broken |
| Error at frequent karyotypes; missing scores | holds | holds | holds | holds |

*Source: S `ua_guardrails.tsv`, reading own.*

- **Under the old rule** (against default KARST, above neutral) the result would be the same: no change moves up.
- **What start and level lose together, no rule of this stage sees.** The routes against default KARST, selection signal from all starting cells: route 1 0.000 [−0.007, +0.008] (own), −0.006 [−0.018, +0.003] (coupled); **route 2 −0.193 [−0.370, −0.052] (own)**, −0.011 [−0.092, +0.063] (coupled). Log score in the controls: section 2.

## 7. At KARST's default missegregation rate

A user usually does not know the missegregation rate. Here KARST fits and forecasts with its default, 5e-5, while the truth has another rate. "Level freed": the same with one setting of KARST changed (`balance_level = "free"`). KARST assumes that rare karyotypes start in balance between missegregation and selection. By default this balance sets how many cells they start with; with the level freed it sets only the differences between them, and one common factor is estimated.

| Log score minus default KARST at the same rate | Own landscapes | Coupled landscapes | Controls A | Controls B |
| --- | --- | --- | --- | --- |
| Route 1, default fit (the guardrail) | +0.137 [+0.100, +0.176] | +0.123 [+0.089, +0.135] | +0.189 [+0.019, +0.314] | +0.159 [+0.009, +0.303] |
| Route 2, default fit (the guardrail) | +0.377 [+0.221, +0.509] | +0.510 [+0.419, +0.572] | +0.414 [+0.056, +0.695] | +0.399 [+0.196, +1.282] |
| Route 1, level freed (beside) | +0.136 [+0.082, +0.178] | +0.116 [+0.092, +0.122] | +0.196 [+0.015, +0.294] | +0.146 [+0.001, +0.310] |
| Route 2, level freed (beside) | +0.336 [+0.230, +0.489] | +0.522 [+0.411, +0.563] | +0.417 [+0.051, +0.677] | +0.407 [+0.194, +1.195] |

*Simulation. Source: S0 `ua_default.tsv`, `ua_fd.tsv`.*

- **The guardrail holds for both routes.** It asked that no route is shown to be worse than default KARST at this rate.
- **No comparison against neutral was computed at this rate.** The medians alone, not paired, say that the order may differ from section 2: on the own landscapes route 2 −9.433, neutral −9.256; coupled −11.937 and −11.836.
- No forecast with the true landscape is stored at this rate. So a gain is shown, but it is not known what share of the possible gain it is.
- **The forecasts with the level freed were not compared with those of the default fit.** Both stand against default KARST only.

**Two settings of KARST, map only** (default rate). *Recovery of large steps*: 1 = in full, 0 = none. *Error of small steps*: 1 = as far from the truth as assuming no step; lower is better.

| | Default fit | Level freed | Level freed minus default | Start freed | Start freed minus default |
| --- | --- | --- | --- | --- | --- |
| Large steps, own | −0.022 [−0.067, 0.152] | 0.055 [−0.004, 0.165] | +0.041 [+0.014, +0.070] | 0.060 [0.008, 0.169] | +0.043 [−0.010, +0.089] |
| Large steps, coupled | −0.029 [−0.048, −0.018] | 0.054 [0.047, 0.070] | +0.090 [+0.078, +0.098] | 0.054 [0.037, 0.074] | +0.088 [+0.074, +0.097] |
| Small steps, own | 1.248 [0.996, 1.397] | 1.051 [0.949, 1.260] | −0.084 [−0.188, +0.001] | 1.038 [0.979, 1.287] | −0.078 [−0.225, +0.048] |
| Small steps, coupled | 1.158 [1.093, 1.226] | 1.001 [0.957, 1.048] | −0.161 [−0.179, −0.132] | 0.981 [0.946, 1.026] | −0.178 [−0.209, −0.139] |

*"Start freed": no balance is assumed; the starting number of every karyotype is estimated (`initial_state = "free"`). No rule was set for this table. The column "minus default" is a median of differences, so it need not equal the difference of the two medians. Source: S0 `ua_map_accuracy.tsv`.*

- On the coupled landscapes both settings recover a little more of the large steps and lower the error of the small ones; on the own landscapes this is shown only for the large steps with the level freed.
- **Little is recovered all the same:** with either setting about 5% to 6% of the size of the large steps on the main sets (medians). In the controls it is 9% to 25%, with 6 bases each.
- **This does not fit KARST's own help page,** which says that freeing the level made KARST about a fifth less accurate on its development landscapes. Here the fit is given a rate that is too low; whether that is the reason was not tested.

## 8. Which rule for the selection signal in the next stage?

This is for your decision 2 in the note. The rule used so far measures the forecast's movement from **all** starting cells. Route 1 leaves cells out at the start, and this gap counts as movement although the forecast did not predict it. The proposed rule measures from the cells the forecast **starts with**. It was written after the results of stage 2A-1 were known, and it turns round which route passes.

The proposed rule has two parts, and both must hold on both main sets:

1. **Above neutral:** the whole interval of the signal minus that of neutral lies above 0.
2. **No shown loss against default KARST:** broken only if the whole interval lies below 0 **and** the point value is below −0.03. The rule so far looks at the point value alone. So the second part is easier to pass than before: a true loss of 0.2 on the own landscapes would be shown in only about 45% of cases on the new bases (rough calculation). "Loss not shown" is not "no loss".

| Reading (selection signal; above 0 wanted) | Route 1, own | Route 1, coupled | Route 2, own | Route 2, coupled |
| --- | --- | --- | --- | --- |
| Rule so far: from all starting cells, minus neutral | +0.584 [+0.325, +0.959] | +0.174 [+0.002, +0.373] | +0.391 [+0.193, +0.676] | +0.168 [+0.016, +0.348] |
| Rule so far: minus default KARST, at least −0.03 | 0.000 [−0.007, +0.008] | −0.006 [−0.018, +0.003] | −0.193 [−0.370, −0.052] | −0.011 [−0.092, +0.063] |
| **Proposed rule:** from its own start, minus neutral | +0.381 [+0.095, +0.770] | −0.097 [−0.232, +0.069] | +0.391 [+0.197, +0.677] | +0.168 [+0.012, +0.345] |
| Proposed rule: minus default KARST from its own start | +0.157 [+0.047, +0.271] | +0.013 [−0.004, +0.033] | +0.167 [+0.022, +0.318] | +0.278 [+0.205, +0.347] |
| Beside 1: against the same start standing still | +0.053 [+0.003, +0.126] | +0.033 [−0.055, +0.106] | +0.653 [+0.477, +0.771] | +0.538 [+0.441, +0.621] |
| Beside 2: truth also from the forecast's own start, minus neutral | +0.364 [+0.071, +0.754] | −0.216 [−0.370, −0.023] | +0.391 [+0.191, +0.682] | +0.168 [+0.016, +0.348] |
| **Passes the rule so far** | yes | yes, by 0.002 | **no** | yes |
| **Passes the proposed rule** | yes | **no** | yes | yes |

*Simulation. Source: S `ua_sel.tsv`, `ua_d_i.tsv`, `ua_guard52.tsv`. For route 2 the still start has no movement, so "beside 1" asks it only for a signal above 0: an easier test than for route 1.*

- **On the coupled landscapes route 1 is not shown to add a signal.** It has one from its own start (+0.273 [+0.200, +0.339]), but it is not shown to be above that of neutral, nor above that of its own start standing still. If the truth is also measured from its start, it lies below neutral, with the whole interval below 0.
- **Route 2 passes every reading except the one against default KARST from all starting cells,** on the own landscapes.
- Default KARST itself, from its own start, is not shown to beat neutral on either main set: +0.224 [−0.028, +0.592] (own), −0.110 [−0.230, +0.041] (coupled).

## 9. Data, checks, compute

- **Data:** 338 data sets: 120 own, 168 coupled, 24 and 26 controls. Two coupled ones have no valid truth on day 70. No forecast failed, and no score or distance is missing.
- **Order:** rules frozen at 02:37, programs at 08:03, before any run. One scoring of the main part, after your decision of 11:41.
- **The base came out again:** for 10 data sets both routes were made anew and equal the stored forecasts bit for bit; two differences of stage 2A-1 (route 1 minus default KARST, route 2 minus route 1) came out again with difference 0 in all four sets.
- **Independent recomputation** by another author, from the rules and a description of the file formats: all 35 tables of the main part and all 13 of the default rate agree; largest difference 4e-13; no word differs. For 60 data sets the layer below was recomputed too: 30.9 million values, none over the tolerance.
- **One message of the check was ruled on by the main session.** At the default rate the second program ended with "does not agree", because it looked for a table that neither program makes there (cells lost in the calculation; there is no calculation at that rate). Nothing else differed. *(`log/gate_ua_s2a2_recompute_default.txt`)*
- **With other resampling draws** no word and no guardrail state of the main part changes. For the default rate this was not tried.
- **One read against the rules:** while preparing the default-rate part, the main session opened a task table with a development / held-out column directly and saw its header and first row, a development data set. No held-out row and no result was seen.
- **Compute, CPU-hours:** timing batch 10.6; forecasts and calculation 145.7; score records 27.5; scoring 4.8; default rate 176.5, its fits included; recomputation 6.9. Together about 372.

## 10. Limits

1. **Few bases per set** (12, 6, 6, 6).
2. **All data were used in development.** This is a choice, not a confirmation. The 20 held-out bases (11 own, 9 coupled) stay closed until stage 2B.
3. **Averaging was tested by calculation only,** and the calculation was checked on the smaller map of route 1, not on the larger one of route 2.
4. **Only data sets where default KARST has a forecast.** Every coupled data set has a map that misses at least one starting karyotype.
5. **The rules of this stage were written after the results of stage 2A-1 were known,** before any result of this stage.
6. **Neutral and the true landscape are yardsticks.** They use the truth; a user could not have them.

## 11. Files

All paths are inside `dev/karst_next_20261205_1433/`. **S** = `results_local/ua/ua_s2a2_20261226/score_main/`; **S0** = the same, `score_default/`; **Z** = `results_local/ua/ua_s2a2_20261226/zsheet_b1/` (route 1) and `results_local/ua/ua_s2a_20261225/zsheet/` (route 2). Text and figures: `report/fig_UA_stage2A2/`, filled by `R/kn_ua_2a2_report_tab.py`, which checks every table against its manifest. Rules: `design/D_UA_STAGE2A2_r4.md`; your answers: `log/G-UA-2_answers.md`, `log/G-UA-3_answer_T2.md`; check of the recomputation: `log/gate_ua_s2a2_recompute.txt`.

## Appendix. Codes and names

| Name in this report | Code |
| --- | --- |
| Default KARST; neutral; true landscape | K0; N; T |
| Route 1; route 2 | K0m (branch 1); F1b-m (branch 2) |
| Shrinkage; weaker; stronger; only the model's uncertainty; stronger without cells | F2: X-z; X-z.c1; X-z.c4; X-z.sm; X-z.tier |
| Averaging; shrunk, then averaged; calibrated spread; 50 landscapes | F3: X-p; X-zp; X-p.cal; X-p50, X-zp50 |
| Simulation, five runs; calculation | abm5; det |
| Own; coupled; controls A; controls B | pilot_own_pool3; pilot_cpl_old15; pilot_bg-G; pilot_bg-MG |
| Rates 1.1e-4; 4.9e-4; 2.2e-3 | lit1; lit2; lit3 |
| Error of the map; log score in the controls; signal and frequent karyotypes; missing scores and the default rate | F-a; F-b; F-c; F-d |
| Beside 1; beside 2 (section 8) | D; I |
| Rule for the selection signal; choice between the routes | T1 (spec 5.2); T3 (spec 6) |
