# Does a chromosome trend with gains and losses apart make KARST's map better?

For Tao. Line UA, module M2, 29 December 2026. Author: UA_M2.10, which wrote none of the rules, code, scoring or recomputation. Version 2, by the main session: wording corrected after the number check by another agent; no number of a table changed. Development simulations only. Numbers from the score tables were put in by script.

## First page

**The question.** KARST's default pulls the fitness effect of every chromosome step toward one common trend per chromosome, the same line for a gain and for a loss. The new trend lets a gain and a loss of the same chromosome have trends of their own. Does this repair faults of the fitted map without new ones, and does it leave the forecast unharmed?

**Verdict: "{{verdict}}".** The map fails its rule; the forecast keeps its rule. The rules were frozen before any value of this test was seen, and both parts were scored once and opened together.

- **Threshold:** the size from which a true fitness step counts as large in a data set (net growth rate per day).
- **Wrong sign:** a truly large step is fitted as beneficial although it is harmful, or the other way round.
- **Sign convention:** all differences are new trend minus default trend. Faults: below 0 is better. Forecast score: above 0 is better.
- **"Rate given"** is the missegregation rate told to the fit: the true one, or KARST's default 5e-5. The true rates of the landscapes are 1.1e-4, 4.9e-4 and 2.2e-3 (own) and 4.9e-4 (coupled).

**What got worse.** Five readings are broken. The bound for each: the whole 99.5% interval above 0 and a mean rise of more than 1 point.

- **Wrong signs, default rate given:** {{d1(mp(2,"S","own_pool3","default"))}} points on the own landscapes ({{pc(mp(2,"S","own_pool3","default")$share_default)}} → {{pc(mp(2,"S","own_pool3","default")$share_g3)}}) and {{d1(mp(2,"S","cpl_old15","default"))}} on the coupled ones ({{pc(mp(2,"S","cpl_old15","default")$share_default)}} → {{pc(mp(2,"S","cpl_old15","default")$share_g3)}}). The medians rise by similar amounts.
- **Steps off by at least the threshold:** own landscapes {{d1(mp(2,"W","own_pool3","true"))}} at the true rate and {{d1(mp(2,"W","own_pool3","default"))}} at the default rate; coupled landscapes {{d1(mp(2,"W","cpl_old15","default"))}} at the default rate. The two at the default rate are small: their medians are {{pt(mp(2,"W","own_pool3","default")$diff_median)}} and {{pt(mp(2,"W","cpl_old15","default")$diff_median)}} point.

**What got better.** One reading, on the own landscapes with the true rate given: large steps fitted too low (where a driver event lies only on the side with cells), {{pc(mp(1,"E","own_pool3","true")$share_default)}} → {{pc(mp(1,"E","own_pool3","true")$share_g3)}}, {{d1(mp(1,"E","own_pool3","true"),2)}} points. It falls by the rule, but only just: the upper end is {{pt(mp(1,"E","own_pool3","true")$hi,2)}}. **The median is 0:** the gain comes from 4 of the 11 base landscapes, one of them by a single case; the others do not change. This helps a user who knows the missegregation rate.

**Not shown to rise.** Wrong signs with the true rate given, on both sets; whether they change is not known. On the coupled landscapes with the true rate given, the steps off by at least the threshold do go up, but by less than the 1 point the rule counts as a rise ({{d1(mp(2,"W","cpl_old15","true"))}}). All guardrails hold, two of them just: failed fits are equal in number, which is the bound, and the one-step error in controls A is {{sprintf("%.4f",gr("N-d","one-step error relative to zero, G3 / default","bg-G",dist=1)$value)}} times the default's, the bound is 1.02.

**The map.** At least one of the three readings with a 98.3% interval had to fall; none of the ten was allowed to rise.

{{t_map()}}

*Shares: percent of cases, mean over base landscapes. Differences in points. Source: S `m2_map.tsv`, rows by `point`, `fault`, `set`, `rate`; columns `n_bases` to `state`.*

**The forecast** (log score of the repaired forecast, once on each map; median over bases)

{{t_fc(c("own_pool3","cpl_old15"))}}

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

{{t_by(c("E;own_pool3;true_rate;lit1;Too low next to an event, own, 1.1e-4","E;own_pool3;true_rate;lit2;Too low next to an event, own, 4.9e-4","E;own_pool3;true_rate;lit3;Too low next to an event, own, 2.2e-3","S;own_pool3;true_rate;lit1;Wrong sign, own, 1.1e-4","S;own_pool3;true_rate;lit2;Wrong sign, own, 4.9e-4","S;own_pool3;true_rate;lit3;Wrong sign, own, 2.2e-3","S;cpl_old15;true_rate;lit2;Wrong sign, coupled, 4.9e-4","W;own_pool3;true_rate;lit1;Off by the threshold, own, 1.1e-4","W;own_pool3;true_rate;lit2;Off by the threshold, own, 4.9e-4","W;own_pool3;true_rate;lit3;Off by the threshold, own, 2.2e-3","W;cpl_old15;true_rate;lit2;Off by the threshold, coupled, 4.9e-4"),"Fault, landscapes, true rate")}}

**By class of landscape (own)**

{{t_by(c("E;own_pool3;class;chr;Too low next to an event, whole-chromosome event","E;own_pool3;class;ctx;Too low next to an event, context-dependent event","E;own_pool3;class;iso;Too low next to an event, isolated-karyotype event","S;own_pool3;class;chr;Wrong sign, whole-chromosome event","S;own_pool3;class;ctx;Wrong sign, context-dependent event","S;own_pool3;class;iso;Wrong sign, isolated-karyotype event","W;own_pool3;class;chr;Off by the threshold, whole-chromosome event","W;own_pool3;class;ctx;Off by the threshold, context-dependent event","W;own_pool3;class;iso;Off by the threshold, isolated-karyotype event"),"Fault, class")}}

**By coupling strength (coupled, true rate 4.9e-4): steps off by at least the threshold**

{{t_by(c("W;cpl_old15;coupling;str;Strongest","W;cpl_old15;coupling;m0p50;−0.50","W;cpl_old15;coupling;m0p25;−0.25","W;cpl_old15;coupling;p0p00;0","W;cpl_old15;coupling;p0p25;+0.25"),"Coupling")}}

**Too low and too high apart** (all cases)

{{t_by(c("W;own_pool3;direction;low;Own, too low","W;own_pool3;direction;high;Own, too high","W;cpl_old15;direction;low;Coupled, too low","W;cpl_old15;direction;high;Coupled, too high"),"Landscapes, direction")}}

*Source: S `m2_map_by.tsv`, rows by `fault`, `set`, `by` (true_rate, class, coupling, direction), `level`; columns `n_bases` to `diff_median`.*

- **Wrong signs, default rate given:** on the own landscapes the interval lies above 0 at 1.1e-4 and at 4.9e-4, and for each of the three classes. At 2.2e-3 the mean is up as well, but the interval holds 0: not known. The largest rise by rate is at 4.9e-4, by class at the whole-chromosome event.
- **Wrong signs, true rate given:** no rise is shown over all own landscapes, but one class differs: whole-chromosome event, {{d1(by("S","own_pool3","true","class","chr"))}}, median {{pt(by("S","own_pool3","true","class","chr")$diff_median)}}.
- **Steps off by the threshold, own landscapes:** up at every true rate, except at 2.2e-3 with the default rate given, where no change is shown and the share is already {{pc(by("W","own_pool3","default","true_rate","lit3")$share_default,0)}}.
- **Large steps fitted too low:** the fall sits in three bases at 1.1e-4 and in one at 4.9e-4. Most of these rows have fewer than 6 bases: they describe, they show nothing. At 2.2e-3, where the fault is by far the most frequent (2 bases), nothing changes. By class, in the bases with enough cases: for the whole-chromosome (4 bases) and the context-dependent event (6) none of these cases is left; for the isolated-karyotype event (2) none is repaired. With the default rate given the fault is rare under both trends.
- **Direction:** the rise is one of steps fitted too **high**, on both sets and at both rates given. The share fitted too low falls slightly on the coupled landscapes with the true rate given ({{d1(by("W","cpl_old15","true","direction","low"))}}); elsewhere no change of it is shown.
- **By coupling:** with the default rate given the rise is largest at the strongest coupling; at 0 and +0.25 none is shown. With the true rate given only −0.50 has an interval above 0.
- **Wrong signs by coupling:** not known. At most one base has enough cases at any strength.

## 3. Cases repaired and cases newly wrong

{{t_ch(c("own_pool3","cpl_old15"))}}

*Controls: table B4. Counts over all cases of a set. Bases with many cases weigh more here, so no rule and no interval rests on them; cases of bases too small for section 2 are included. Source: S `m2_changes.tsv`, columns `n_pairs`, `n_fault_default`, `n_fault_g3`, `n_repaired`, `n_new`.*

- **Too low next to an event** is the only fault with repairs and no newly wrong case, at both rates given.
- **Wrong signs, default rate given:** the new trend repairs some and makes several times as many new ones, on both main sets.

## 4. Guardrails and controls

Each value is a point value with no interval: the median over bases (fit health: over data sets or fits). True rate given.

{{t_gr(MS,c("own_pool3","cpl_old15"))}}

{{t_gr(MC,c("bg-G","bg-MG"))}}

*Differences are new minus default. Bases: 23, 15, 11, 12. Source: S `m2_guardrails.tsv`, rows `role` = rule; columns `value`, `bound`, `state`; margin = distance to the bound.*

- **Every guardrail holds.** Failed fits are equal in number, so that margin is 0. Of the others the narrowest is the one-step error in controls A: margin {{sprintf("%.4f",1.02-gr("N-d","one-step error relative to zero, G3 / default","bg-G",dist=1)$value)}} of the 0.02 allowed. Next are the coverage at two steps and the error at two steps, both on the coupled landscapes, with about a quarter and about half of the allowed change left.
- **With the true rate given, all error ratios on the two main sets are slightly above 1:** the new trend is nowhere shown to make the fitted fitness more accurate there.
- **With the default rate given** (beside, no rule) the same bounds would hold too, again with a one-step error of {{sprintf("%.4f",gr("N-d","one-step error relative to zero, G3 / default","bg-G","default",1)$value)}} in controls A.
- **Faults in the controls** (beside, no rule; table B3): steps off by the threshold go up in both controls at both rates given, most in controls A with the default rate given: {{d1(by("W","bg-G","default","all","all"))}} points. Wrong signs: controls A have only 4 bases, so no interval; in controls B no change is shown.

## 5. The forecast

![The forecast on the new trend against the default trend](fig_UA_M2/fig3_forecast_Ver2.png)

All tables: log score, new minus default trend, nat per cell, median over bases [95%]. A score is one data set on one forecast day.

**Own landscapes by class and true missegregation rate**

{{t_fb(c("own_pool3;class;chr:lit1;Whole-chromosome event, 1.1e-4","own_pool3;class;chr:lit2;Whole-chromosome event, 4.9e-4","own_pool3;class;chr:lit3;Whole-chromosome event, 2.2e-3","own_pool3;class;ctx:lit1;Context-dependent event, 1.1e-4","own_pool3;class;ctx:lit2;Context-dependent event, 4.9e-4","own_pool3;class;ctx:lit3;Context-dependent event, 2.2e-3","own_pool3;class;iso:lit1;Isolated-karyotype event, 1.1e-4","own_pool3;class;iso:lit2;Isolated-karyotype event, 4.9e-4","own_pool3;class;iso:lit3;Isolated-karyotype event, 2.2e-3"),"Class, true rate")}}

**Coupled landscapes (true rate 4.9e-4) by coupling strength**

{{t_fb(c("cpl_old15;coupling;str;Strongest","cpl_old15;coupling;m0p50;−0.50","cpl_old15;coupling;m0p25;−0.25","cpl_old15;coupling;p0p00;0","cpl_old15;coupling;p0p25;+0.25"),"Coupling")}}

*Source: S `m2_fc_by.tsv`, rows `measure` = log_score, by `by` and `level`; columns `value`, `lo`, `hi`, `word`. No rule for these rows.*

- **Own landscapes:** over all classes, the word is "no difference" at each true rate when the fit is given the true rate, and "not decided" at each when it is given the default rate (table B2). By class the new trend is "ahead" in two cells, both with the default rate given: context-dependent event at 2.2e-3 and isolated-karyotype event at 1.1e-4.
- **Coupled landscapes:** the new trend scores slightly higher overall, about {{sprintf("%.0f%%",100*fc("cpl_old15","true")$D/fc("cpl_old15","true")$gamma)}} of the possible gain at the true rate. By the value the difference grows from the strongest coupling to +0.25. With the default rate given it is behind at the strongest coupling, by {{sprintf("%.4f",-fb("cpl_old15","default","coupling","str")$value)}} nat per cell, and ahead at +0.25. With and without a driver event apart: table B1.
- **By forecast day** (table B2): no difference on any day with the true rate given. With the default rate given the new trend is ahead on day 70 on the own landscapes and on all three days on the coupled ones; these medians stay below 0.02 nat per cell.
- **Controls** (same source as the first page): A {{f3(fc("bg-G","true")$D,fc("bg-G","true")$lo,fc("bg-G","true")$hi)}} at the true rate, {{f3(fc("bg-G","default")$D,fc("bg-G","default")$lo,fc("bg-G","default")$hi)}} at the default rate; B {{f3(fc("bg-MG","true")$D,fc("bg-MG","true")$lo,fc("bg-MG","true")$hi)}} and {{f3(fc("bg-MG","default")$D,fc("bg-MG","default")$lo,fc("bg-MG","default")$hi)}}. True rate: no difference; default rate: not known.

**Where both forecasts stand**

{{t_ref()}}

*Source: S `m2_fc_by.tsv`, `by` = all, `arm` and `ref`. At the default rate no forecast with the true landscape exists.*

- **Against default KARST** the repaired forecast keeps its gain on either map. **Against the true landscape** nearly all of the distance is left with either trend.
- **Against neutral** two words differ between the trends on the own landscapes: at the true rate "better" with the default trend, "ahead" with the new one; at the default rate "behind" with the default trend, "not decided" with the new one. The values lie close together; no test compares the words. On the coupled landscapes both stay below neutral.

**Selection signal and error at frequent karyotypes**

{{t_sel()}}

*Selection signal: does the forecast move far where the true population moves far? Rank correlation, measured from each forecast's own start. Error of the share of frequent karyotypes: median over bases, lower is better, no interval was made. Source: S `m2_fc_by.tsv`, `measure` = selection_signal, error_frequent.*

- **Selection signal:** no change is shown in any set, at either rate given. **Error at frequent karyotypes:** nearly the same with both trends.

## 6. Map and forecast side by side

| Landscapes | Rate given | Map | Forecast |
| --- | --- | --- | --- |
| Own | true | too low next to an event falls; off by the threshold rises | no difference |
| Own | default | wrong signs and off by the threshold rise | not known |
| Coupled | true | no change counted by the rule | no difference |
| Coupled | default | wrong signs and off by the threshold rise | ahead, by {{sprintf("%.3f",fc("cpl_old15","default")$D)}} nat per cell |

On the coupled landscapes with the default rate given the two point in different directions: a map with more faults, a forecast that scores slightly higher. The cause is not known; nothing in this test separates it. The two parts also do not use the same data sets.

## 7. Data, losses, checks, compute

- **Map:** data sets on which both trends were fitted: 1,502 own, 1,800 coupled, 113 and 133 in the controls. On 142 more own and control data sets the default fit had failed at both rates, so the new trend was never tried. How it would do there is not known.
- **Forecast:** 1,974 data sets where the repaired forecast with the default trend was stored: 755 own, 1,011 coupled, 82 and 126 controls. No forecast with the new trend is without a score where the default trend has one, on any set at either rate given *(S `m2_fc.tsv`, `kind` = records)*.
- **Failed fits of the new trend:** 0 of 1,502 own; 79 of 1,800 coupled at each rate given; 0 in both controls. On both main sets that is the same number as with the default trend *(S `m2_guardrails.tsv`)*.
- **Checks before the scoring:** the new program with the default trend gave the stored forecasts bit for bit (49 of 49 rows). Five of the six checks passed. The remaining one compared scores with the stored tables of the line that made the new trend: all 1,140 and 6,772 comparable rows were equal, but two counts of rows did not match the expected ones. This was explained in writing before the scoring.
- **Independent recomputation** by another agent's program from the raw records: 7 tables, no row differs; 4,640 map measures of 60 data sets and 720 forecast scores, none differs.
- **Compute, CPU-hours:** this run with its checks and the second program 522 (estimate 540); the stopped run 535; trials 7.5.

## 8. Limits (beside those on the first page)

1. **The one fall:** 11 bases, 4 of them at 4.9e-4 and 2 at 2.2e-3. The two at 2.2e-3 make up {{sprintf("%.0f",100*2*by("E","own_pool3","true","true_rate","lit3")$share_default/11)}} of the {{sprintf("%.0f",100*mp(1,"E","own_pool3","true")$share_default)}} points of the default trend's mean share, and there nothing changes.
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

{{t_fb(c("cpl_old15;class;str:event_yes;Strongest, with event","cpl_old15;class;str:event_no;Strongest, without","cpl_old15;class;m0p50:event_yes;−0.50, with event","cpl_old15;class;m0p50:event_no;−0.50, without","cpl_old15;class;m0p25:event_yes;−0.25, with event","cpl_old15;class;m0p25:event_no;−0.25, without","cpl_old15;class;p0p00:event_yes;0, with event","cpl_old15;class;p0p00:event_no;0, without","cpl_old15;class;p0p25:event_yes;+0.25, with event","cpl_old15;class;p0p25:event_no;+0.25, without"),"Coupling, driver event")}}

**B2. Forecast by true rate, by day, and in the pilot and the other bases apart**

{{t_fb(c("own_pool3;true_rate;lit1;Own, true rate, 1.1e-4","own_pool3;true_rate;lit2;Own, true rate, 4.9e-4","own_pool3;true_rate;lit3;Own, true rate, 2.2e-3","own_pool3;day;11;Own, day 11","own_pool3;day;26;Own, day 26","own_pool3;day;70;Own, day 70","cpl_old15;day;11;Coupled, day 11","cpl_old15;day;26;Coupled, day 26","cpl_old15;day;70;Coupled, day 70","own_pool3;half;pilot;Own, pilot bases","own_pool3;half;other;Own, other bases","cpl_old15;half;pilot;Coupled, pilot bases","cpl_old15;half;other;Coupled, other bases"),"Part")}}

*B1, B2: S `m2_fc_by.tsv`, `measure` = log_score, `by` = class, true_rate, day, half.*

**B3. Faults in the controls** (cells as in section 2; S `m2_map_by.tsv`, `by` = all)

{{t_by(c("S;bg-G;all;all;Wrong sign, controls A","S;bg-MG;all;all;Wrong sign, controls B","W;bg-G;all;all;Off by the threshold, controls A","W;bg-MG;all;all;Off by the threshold, controls B"),"Fault, landscapes")}}

**B4. Cases repaired and newly wrong in the controls** (S `m2_changes.tsv`)

{{t_ch(c("bg-G","bg-MG"))}}
