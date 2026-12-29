# Do KARST's forecasts with a U form beat alfak's?

For Tao, for the gate G-L2d-4. Line L2d, Amendment 4, step 4.3c, version 3. Author: agent `L2D_A4_4.3`, 24 December 2026, who wrote none of the code, the scoring or the re-computation. Version 2 took in the ten corrections of the number check (`log/L2D_A4_4.4.md`), version 3 the three of the re-check (`log/L2D_A4_4.4b.md`: point 2 of the first page, one reference, the mark ‡ under the table of section 12); no number changed. Rules: `PLAN_L2d_AMENDMENT_4_r4.md` ("the amendment", e94b7026). Development simulations only; no real data. Sources stand under each table; **S** is the folder of the score tables (section 11).

## First page

**The answer to your question: Yes.** With a U form, and told the true missegregation rate, KARST forecasts better than alfak in all six landscape sets. Each of the five forms reaches this answer by itself. **But default KARST does so too, no form forecasts differently from the default (to within 10% of the possible gain), and all of these forecasts are worse than assuming that all karyotypes are equally fit.**

| Question | Answer in all six sets |
|---|---|
| A. Is default KARST better than alfak? | **Yes**, better in each set |
| B. Is KARST with a U form better than alfak? | **Yes**, better in each set, for each of the five forms. For the two learned forms: **"The fit of this form may depend on where it starts here"** (from 0.5: at −0.50 and +0.25; from 0.1: at the strongest coupling, −0.50 and −0.25) |
| C. Is a U form better than default KARST? | **No difference** in each set, for each form: the whole interval lies within 10% of the possible gain |
| Whose advantage is it? | The rule's sentence is the same for every form and set: **"The advantage is not the form's alone: the default has one too."** |
| Against the neutral forecast | Default KARST, all five forms and alfak are **worse** in each set |
| Against "no change" | Default KARST and all five forms are better in five sets, and **not shown to be better at the strongest coupling**. alfak is worse than "no change" in five sets and not shown to differ at coupling 0 |

The six sets are: the study's own landscapes with a driver event, and the landscapes built at five coupling strengths (strongest, −0.50, −0.25, 0, +0.25). "Coupling" is how far the effect of gaining a chromosome copy tells the effect of losing it.

**The sizes.** Nat per cell; above 0 = the first one forecasts better.

| Landscape set | Default minus alfak [99%] | % of possible gain | Five forms minus alfak, lowest to highest median | % of possible gain | Forms minus default, lowest to highest median | KARST, all six, against neutral | KARST, all six, against no change |
|---|---|---|---|---|---|---|---|
| Own landscapes with a driver event | +1.187 [+0.943, +1.712] | 47.7 | +1.176 to +1.182 | 47.2 to 47.4 | −0.0074 to −0.0000 | below | above |
| Coupling: strongest | +0.086 [+0.031, +0.138] | 12.2 | +0.072 to +0.081 | 10.2 to 11.5 | −0.0049 to −0.0007 | below | not shown to differ |
| Coupling set at −0.50 | +0.202 [+0.126, +0.335] | 18.0 | +0.193 to +0.201 | 17.2 to 17.9 | −0.0015 to +0.0007 | below | above |
| Coupling set at −0.25 | +0.217 [+0.154, +0.315] | 17.3 | +0.217 to +0.220 | 17.4 to 17.6 | −0.0016 to +0.0063 | below | above |
| Coupling set at 0 | +0.273 [+0.123, +0.393] | 18.4 | +0.274 to +0.293 | 18.5 to 19.8 | −0.0009 to +0.0118 | below | above |
| Coupling set at +0.25 | +0.654 [+0.345, +0.792] | 32.8 | +0.658 to +0.685 | 33.0 to 34.4 | +0.0028 to +0.0383 | below | above |

*Median over base landscapes. Source: S `a4_cells.tsv`, rows `cell` = the set, `reading` main, `list` main, `question` A (default), B (forms), C (form minus default); columns `D`, `D_low`, `D_high`, `pct`. Places: S `a4_place.tsv`, `reading` main, `against` N and P, column `place`. Answers: S `a4_overall.tsv`, `a4_single.tsv`; the sentence on the two learned forms: `a4_overall.tsv`, column `text`.*

![Figure 1](fig_L2d_vs_alfak_Ver2/fig1_main_sets_vs_alfak.png)

*Figure 1. Default KARST and the five forms against alfak in the six sets. ‡: the fit of this form may depend on where it starts here. Source: S `a4_cells.tsv`, as above.*

**Names used in this report**

| Name | What it is |
|---|---|
| Default | KARST with today's trend form: what the data say about gaining a chromosome also moves the estimate for losing it |
| Shared scale | the form that gives all copy-number effects one shared scale |
| Split at reference | the form that separates gain from loss, at the reference copy number only |
| Split everywhere | the form that separates gain from loss at every copy number |
| Learned, from 0.5; learned, from 0.1 | the form in which the data decide how far one copy step continues the last; it starts at 0.5 or at 0.1 |
| alfak | the better of its two builds, alfak-dev and alfak-main, chosen on one half of the base landscapes and judged on the other |
| Neutral forecast | all karyotypes are equally fit (it uses the true mean fitness at the start, so it is a reference and not a method) |
| "No change" | the starting cells stay as they are |
| Possible gain | the score of the forecast from the true landscape minus the score of the one compared with (alfak in A and B, the default in C) |
| Base | one simulated base landscape; the intervals say how far a result could move if other bases had been drawn |

**What to know before you use the answer**

1. **The "Yes" hangs on the strongest coupling.** The lead there is small: 10.2% to 12.2% of the possible gain, where "better" needs more than 10%. In other readings the word there is only "ahead, size open": with the default rate 5e-5 (default and all forms), in the second version, where a missing forecast counts as "no change" (default and all forms), and on data without an event (split everywhere only). On the ten new bases alone, on data with an event alone, and at day 26 alone, it is also "ahead, size open" for all. In the other five sets each of these readings, where it exists, says "better". Under the same rule for the overall answer, the default rate and the second version would each give "In part" and not "Yes", for the default and for every form (derived in this report; these readings carry no answer). *(S `a4_firstlines.tsv`, rows `reading_differs`; `a4_cells.tsv`, `cell` cpl_str, readings `default_arm`, `event_free`, `event_with`, `new10`, `day26`, and `list` second, column `word`.)*
2. **The methods are told the population's true missegregation rate,** which a user does not know. **Giving them the default rate 5e-5 instead matters on the coupled landscapes** (true rate 4.9e-4); on the own landscapes with a driver event, the three rates and three kinds of event pooled, no word and no place changes. By single rate or kind of event no word changes there, but places do, always towards the weaker one: at 2.2e-3 all six KARST members go from "not shown to differ" to below neutral, with the event on a chromosome all six go from above "no change" to not shown to differ, and fewer members change at 4.9e-4 and with the event on scattered single karyotypes. KARST stays better than alfak except as said in point 1. But on the coupled landscapes it is then **no longer shown to beat "no change"** at any strength. At the strongest coupling it is worse than "no change"; at −0.50 so are the default, shared scale, split everywhere and learned from 0.5. On the pooled own landscapes it still beats "no change". *(S `a4_place.tsv`, `reading` default_arm against main, `against` N and P, `place`; `a4_cells.tsv`, the same readings, `word`. Pooled: `cell` own_pool3; single rates and kinds of event: own_lit1, own_lit2, own_lit3, own_iso, own_chr, own_ctx.)*
3. **At day 70 the lead over alfak is mostly not shown on the coupled landscapes:** not decided at the strongest coupling, −0.50 and −0.25; ahead with size open at 0; at +0.25 not decided for the default and shared scale, better for the other four forms. On the own landscapes it is there on all three days. *(S `a4_cells.tsv`, `reading` day70; section 3.)*
4. **Often alfak gives no landscape, and such data are not in the comparison.** On the own main set (1,502 data sets) alfak-dev has a usable landscape on 1,232 (82%) and alfak-main on 994 (66%). Default KARST has a fit on every one, because the set is defined so; still it gives no forecast on 615 of the 4,503 forecast units there, where alfak gives none either. On the coupled landscapes all methods fail at times. Of all planned data sets, at the true rate, there is no forecast for: *(S `a4_alfak_nomap.tsv`, groups iso, chr, ctx at lit1 to lit3, arm oracle; `a4_missing.tsv`, category all; the table below: `count_sources/old_l2d_a4c_fc_perfc_counts_all.tsv` and `new_fc_perfc_counts.tsv`, `n_expected` minus `bT_evaluated`, `arm` oracle. The old file has no true-rate row for the default: its 502 stands in its default-rate row and equals the rows of the five forms at the true rate. Folder: section 11.)*

   | Coupled landscapes | Data sets | Default KARST | alfak-dev | alfak-main |
   |---|---:|---:|---:|---:|
   | 15 old bases | 1,980 | 502 | 533 | 781 |
   | 10 new bases | 900 | 219 | 228 | 365 |

   The five forms have the same counts as the default. **Forecast units left out of the main comparison** (one unit = one data set at one day): 18.8% on the own landscapes, 40.3% at the strongest coupling, 27.1% at −0.50, 23.9% at −0.25, 17.4% at 0, 13.7% at +0.25. *(S `a4_cells.tsv`, `share_lost`; `a4_firstlines.tsv`, rows `share_lost`.)*
5. **142 data sets were left out of the own landscapes** because the default KARST fit failed on them (140 at the highest rate). alfak-main has a landscape on 6 of them and a forecast on none; alfak-dev has a landscape on 34 and a forecast on 3. **This can favour KARST in A and B.** The word for the own landscapes speaks mostly of the two lower rates and of data where alfak gives a landscape: 1,611, 1,344 and 702 of its 3,657 units are at the rates 1.1e-4, 4.9e-4 and 2.2e-3. *(`log/L2D_A4_1.1.md`, table of the 142; S `a4_firstlines.tsv`, row `left_out`; `a4_cells.tsv`, `n_units`.)*
6. **"No difference" between a form and the default is a statement about forecasts, not about the fits.** It is easily reached, because the maps of the forms and the default are nearly alike. The largest median difference is +2.7% of the possible gain (learned from 0.1, at +0.25). On the ten new bases alone the sign of the difference at −0.50 turns for split at reference and learned from 0.1; both differences are below 0.005 nat per cell. *(S `a4_cells.tsv`, `question` C, `pct`; readings main and new10, `D`. Maps nearly alike: the amendment, section 9, row "`no difference` for C".)*
7. **For two forms the fit may depend on where it starts** at some strengths: learned from 0.5 at −0.50 and +0.25; learned from 0.1 at the strongest coupling, −0.50 and −0.25. These sets count, as you approved. Without them the overall answer of these two forms is "In part"; that of the other three stays "Yes". *(S `a4_overall.tsv`, `dagger_cells`, `answer_without_dagger`. The amendment counts these sets: section 2.9 (Q4).)*
8. **No other reading that the first lines must name changes a main word:** not KARST's simulator alone, and not the other alfak build (alfak-main in all six sets). No main word depends on the random draw of the intervals. *(S `a4_cells.tsv`, readings `sim_abm_karst`, `build_Am`; `depends_on_draw`.)*
9. **These are simulations for development.** They are no confirmation and say nothing about real data.

## 1. How the words are given

- **Score.** The log score of the forecast against the true population, in nat per cell. Higher is better. **Unit:** one data set at one forecast day. For each base the mean difference over its units is taken; the result is the median over bases.
- **Interval.** 99% for A and B (five forms are five chances to win; the default is read at the same level), 95% for C and for the places against neutral and "no change".
- **Better:** the interval is above 0 and the median is above 10% of the possible gain. **Worse:** the mirror image. **No difference:** the whole interval lies within plus or minus 10% of the possible gain. These three need a possible gain whose own interval is above 0.
- **Ahead (behind), size open:** the interval is above (below) 0, but the rest is not met. **Not decided:** the interval reaches 0. **Not read:** fewer than 8 bases for A and B, fewer than 6 for C or a place. "Open" words never mean equal.
- **Above, below, not shown to differ:** the place against neutral or "no change".
- **% of the possible gain:** its interval is that of the ratio, taken anew in each resample. It is not the interval of the difference divided by the gain. The possible gain has an interval of its own.
- Only the six main sets carry an answer. Everything in sections 3 to 5 stands beside it and carries none.
- Tables round to three or four decimals; "−0.000" is a value just below 0.

*Source: the amendment, 2.1 to 2.6. The interval of the percentage: `log/L2D_A4_4.2.md`, "Not defined by the rules".*

## 2. The six main sets

### 2.1 Overall answers

| Member | Against alfak: overall answer | Sets marked ‡ (start check) | Answer if marked sets do not count | Against the default, each of the six sets |
|---|---|---|---|---|
| Default | **Yes**: better in all six sets | none | the same | (is the default) |
| Shared scale | **Yes**: better in all six sets | none | the same | no difference |
| Split at reference | **Yes**: better in all six sets | none | the same | no difference |
| Split everywhere | **Yes**: better in all six sets | none | the same | no difference |
| Learned, from 0.5 | **Yes**: better in all six sets. "The fit of this form may depend on where it starts here" (Coupling set at −0.50; Coupling set at +0.25) | Coupling set at −0.50; Coupling set at +0.25 | In part | no difference |
| Learned, from 0.1 | **Yes**: better in all six sets. "The fit of this form may depend on where it starts here" (Coupling: strongest; Coupling set at −0.50; Coupling set at −0.25) | Coupling: strongest; Coupling set at −0.50; Coupling set at −0.25 | In part | no difference |

Six sets were looked at; all six could be read. "In part" for the two marked forms: they are better in the sets that remain, but not all six then count. *Source: S `a4_overall.tsv`, columns `answer`, `b`, `text`, `dagger_cells`, `answer_without_dagger`; last column: `a4_cells.tsv`, `question` C, `word`, the six sets.*

### 2.2 The line of each form

The rule makes one line per form and set. For each form it is the same in all six sets, word for word:

- **Shared scale.** "With the form with one shared scale for all copy-number effects KARST forecasts better than alfak. The default forecasts better than alfak. The form forecasts no differently from the default (to within 10% of the possible gain). The advantage is not the form's alone: the default has one too. With the form KARST is worse than assuming equal fitness. The default is worse than assuming equal fitness."
- **Split at reference.** "With the form that separates gain from loss at the reference copy number KARST forecasts better than alfak. The default forecasts better than alfak. The form forecasts no differently from the default (to within 10% of the possible gain). The advantage is not the form's alone: the default has one too. With the form KARST is worse than assuming equal fitness. The default is worse than assuming equal fitness."
- **Split everywhere.** "With the form that separates gain from loss at every copy number KARST forecasts better than alfak. The default forecasts better than alfak. The form forecasts no differently from the default (to within 10% of the possible gain). The advantage is not the form's alone: the default has one too. With the form KARST is worse than assuming equal fitness. The default is worse than assuming equal fitness."
- **Learned, from 0.5.** "With the form with a learned step continuation (starting at 0.5) KARST forecasts better than alfak. The default forecasts better than alfak. The form forecasts no differently from the default (to within 10% of the possible gain). The advantage is not the form's alone: the default has one too. With the form KARST is worse than assuming equal fitness. The default is worse than assuming equal fitness." In these sets the line goes on: "The fit of this form may depend on where it starts here." (Coupling set at −0.50; Coupling set at +0.25)
- **Learned, from 0.1.** "With the form with a learned step continuation (starting at 0.1) KARST forecasts better than alfak. The default forecasts better than alfak. The form forecasts no differently from the default (to within 10% of the possible gain). The advantage is not the form's alone: the default has one too. With the form KARST is worse than assuming equal fitness. The default is worse than assuming equal fitness." In these sets the line goes on: "The fit of this form may depend on where it starts here." (Coupling: strongest; Coupling set at −0.50; Coupling set at −0.25)

The two last sentences are the place against neutral. No other cause may be named. *Source: S `a4_lines.tsv`, column `line`, 30 rows.*

### 2.3 Questions A and B: sizes, intervals, places

‡: the fit of this form may depend on where it starts here.

**Own landscapes with a driver event.** 3,657 units, 23 bases. Possible gain over alfak 2.490 [2.124, 2.899]; 10% of it is 0.249.

| Member | Minus alfak [99%] | % of possible gain [99%] | Word | Word at 95% | Minus neutral [95%] | Minus no change [95%] |
|---|---|---|---|---|---|---|
| Default | +1.187 [+0.943, +1.712] | 47.7 [38.6, 67.3] | better | better | −0.276 [−0.416, −0.040] below | +0.362 [+0.253, +0.406] above |
| Shared scale | +1.177 [+0.931, +1.663] | 47.3 [38.2, 67.2] | better | better | −0.309 [−0.417, −0.067] below | +0.344 [+0.220, +0.399] above |
| Split at reference | +1.182 [+0.931, +1.697] | 47.4 [38.8, 67.4] | better | better | −0.286 [−0.410, −0.075] below | +0.354 [+0.253, +0.393] above |
| Split everywhere | +1.179 [+0.949, +1.680] | 47.3 [38.9, 67.3] | better | better | −0.279 [−0.411, −0.092] below | +0.355 [+0.249, +0.392] above |
| Learned, from 0.5 | +1.176 [+0.940, +1.705] | 47.2 [39.1, 67.2] | better | better | −0.274 [−0.408, −0.067] below | +0.358 [+0.250, +0.391] above |
| Learned, from 0.1 | +1.180 [+0.934, +1.681] | 47.4 [38.9, 67.3] | better | better | −0.274 [−0.411, −0.091] below | +0.355 [+0.251, +0.391] above |
| alfak, chosen build |  |  |  |  | −1.466 [−1.642, −1.288] below | −1.008 [−1.228, −0.755] below |

**Coupling: strongest.** 834 units, 25 bases. Possible gain over alfak 0.705 [0.487, 0.940]; 10% of it is 0.071.

| Member | Minus alfak [99%] | % of possible gain [99%] | Word | Word at 95% | Minus neutral [95%] | Minus no change [95%] |
|---|---|---|---|---|---|---|
| Default | +0.086 [+0.031, +0.138] | 12.2 [4.9, 17.7] | better | better | −0.422 [−0.469, −0.339] below | −0.051 [−0.123, +0.077] not shown to differ |
| Shared scale | +0.081 [+0.032, +0.126] | 11.5 [5.1, 17.0] | better | better | −0.435 [−0.470, −0.341] below | −0.051 [−0.123, +0.069] not shown to differ |
| Split at reference | +0.081 [+0.030, +0.131] | 11.4 [4.8, 17.7] | better | better | −0.418 [−0.473, −0.334] below | −0.057 [−0.122, +0.074] not shown to differ |
| Split everywhere | +0.072 [+0.030, +0.125] | 10.2 [4.5, 16.9] | better | better | −0.445 [−0.468, −0.345] below | −0.055 [−0.123, +0.074] not shown to differ |
| Learned, from 0.5 | +0.076 [+0.031, +0.140] | 10.8 [4.9, 17.8] | better | better | −0.425 [−0.467, −0.338] below | −0.054 [−0.123, +0.079] not shown to differ |
| Learned, from 0.1 ‡ | +0.077 [+0.030, +0.137] | 10.9 [4.8, 17.6] | better | better | −0.435 [−0.468, −0.346] below | −0.055 [−0.123, +0.076] not shown to differ |
| alfak, chosen build |  |  |  |  | −0.529 [−0.616, −0.380] below | −0.115 [−0.179, −0.061] below |

**Coupling set at −0.50.** 1,104 units, 25 bases. Possible gain over alfak 1.123 [0.784, 1.344]; 10% of it is 0.112.

| Member | Minus alfak [99%] | % of possible gain [99%] | Word | Word at 95% | Minus neutral [95%] | Minus no change [95%] |
|---|---|---|---|---|---|---|
| Default | +0.202 [+0.126, +0.335] | 18.0 [11.2, 30.0] | better | better | −0.557 [−0.591, −0.437] below | +0.095 [+0.050, +0.152] above |
| Shared scale | +0.196 [+0.122, +0.337] | 17.5 [11.0, 31.0] | better | better | −0.567 [−0.603, −0.435] below | +0.093 [+0.051, +0.154] above |
| Split at reference | +0.193 [+0.119, +0.333] | 17.2 [10.6, 31.1] | better | better | −0.557 [−0.596, −0.450] below | +0.089 [+0.049, +0.161] above |
| Split everywhere | +0.199 [+0.122, +0.341] | 17.7 [11.5, 31.0] | better | better | −0.562 [−0.591, −0.440] below | +0.092 [+0.047, +0.158] above |
| Learned, from 0.5 ‡ | +0.200 [+0.127, +0.342] | 17.8 [11.7, 30.6] | better | better | −0.563 [−0.584, −0.439] below | +0.092 [+0.048, +0.159] above |
| Learned, from 0.1 ‡ | +0.201 [+0.125, +0.341] | 17.9 [11.6, 30.9] | better | better | −0.562 [−0.592, −0.440] below | +0.092 [+0.047, +0.158] above |
| alfak, chosen build |  |  |  |  | −0.783 [−0.923, −0.571] below | −0.176 [−0.228, −0.023] below |

**Coupling set at −0.25.** 1,226 units, 25 bases. Possible gain over alfak 1.250 [1.020, 1.465]; 10% of it is 0.125.

| Member | Minus alfak [99%] | % of possible gain [99%] | Word | Word at 95% | Minus neutral [95%] | Minus no change [95%] |
|---|---|---|---|---|---|---|
| Default | +0.217 [+0.154, +0.315] | 17.3 [12.6, 25.3] | better | better | −0.581 [−0.629, −0.488] below | +0.138 [+0.064, +0.285] above |
| Shared scale | +0.218 [+0.155, +0.316] | 17.4 [12.7, 25.1] | better | better | −0.582 [−0.632, −0.497] below | +0.138 [+0.061, +0.279] above |
| Split at reference | +0.217 [+0.170, +0.320] | 17.4 [14.2, 24.8] | better | better | −0.583 [−0.626, −0.483] below | +0.154 [+0.061, +0.287] above |
| Split everywhere | +0.219 [+0.163, +0.321] | 17.5 [13.3, 25.8] | better | better | −0.579 [−0.637, −0.481] below | +0.147 [+0.068, +0.284] above |
| Learned, from 0.5 | +0.219 [+0.164, +0.320] | 17.6 [13.6, 25.5] | better | better | −0.581 [−0.634, −0.486] below | +0.148 [+0.070, +0.289] above |
| Learned, from 0.1 ‡ | +0.220 [+0.164, +0.320] | 17.6 [13.3, 25.7] | better | better | −0.580 [−0.635, −0.480] below | +0.146 [+0.070, +0.289] above |
| alfak, chosen build |  |  |  |  | −0.823 [−0.988, −0.698] below | −0.098 [−0.127, −0.059] below |

**Coupling set at 0.** 1,338 units, 25 bases. Possible gain over alfak 1.480 [1.297, 2.179]; 10% of it is 0.148.

| Member | Minus alfak [99%] | % of possible gain [99%] | Word | Word at 95% | Minus neutral [95%] | Minus no change [95%] |
|---|---|---|---|---|---|---|
| Default | +0.273 [+0.123, +0.393] | 18.4 [8.8, 26.3] | better | better | −0.641 [−0.801, −0.489] below | +0.226 [+0.052, +0.440] above |
| Shared scale | +0.274 [+0.129, +0.390] | 18.5 [9.2, 26.4] | better | better | −0.651 [−0.800, −0.488] below | +0.220 [+0.055, +0.435] above |
| Split at reference | +0.287 [+0.123, +0.396] | 19.4 [8.8, 26.4] | better | better | −0.639 [−0.787, −0.479] below | +0.256 [+0.055, +0.432] above |
| Split everywhere | +0.293 [+0.132, +0.402] | 19.8 [9.4, 26.6] | better | better | −0.633 [−0.780, −0.473] below | +0.264 [+0.057, +0.440] above |
| Learned, from 0.5 | +0.293 [+0.125, +0.400] | 19.8 [8.9, 26.5] | better | better | −0.635 [−0.780, −0.472] below | +0.264 [+0.056, +0.441] above |
| Learned, from 0.1 | +0.293 [+0.135, +0.405] | 19.8 [9.5, 26.5] | better | better | −0.630 [−0.780, −0.472] below | +0.266 [+0.059, +0.441] above |
| alfak, chosen build |  |  |  |  | −1.002 [−1.141, −0.861] below | −0.075 [−0.280, +0.057] not shown to differ |

**Coupling set at +0.25.** 1,398 units, 25 bases. Possible gain over alfak 1.991 [1.743, 2.472]; 10% of it is 0.199.

| Member | Minus alfak [99%] | % of possible gain [99%] | Word | Word at 95% | Minus neutral [95%] | Minus no change [95%] |
|---|---|---|---|---|---|---|
| Default | +0.654 [+0.345, +0.792] | 32.8 [19.0, 38.7] | better | better | −0.662 [−0.823, −0.525] below | +0.298 [+0.134, +0.510] above |
| Shared scale | +0.658 [+0.317, +0.792] | 33.0 [17.1, 38.9] | better | better | −0.659 [−0.809, −0.536] below | +0.262 [+0.137, +0.508] above |
| Split at reference | +0.680 [+0.321, +0.824] | 34.2 [17.6, 41.1] | better | better | −0.638 [−0.799, −0.521] below | +0.333 [+0.209, +0.492] above |
| Split everywhere | +0.685 [+0.363, +0.865] | 34.4 [19.9, 41.9] | better | better | −0.628 [−0.765, −0.494] below | +0.358 [+0.241, +0.534] above |
| Learned, from 0.5 ‡ | +0.684 [+0.360, +0.853] | 34.4 [19.8, 41.8] | better | better | −0.635 [−0.772, −0.493] below | +0.330 [+0.234, +0.521] above |
| Learned, from 0.1 | +0.685 [+0.363, +0.864] | 34.4 [19.9, 41.9] | better | better | −0.631 [−0.768, −0.493] below | +0.357 [+0.242, +0.524] above |
| alfak, chosen build |  |  |  |  | −1.201 [−1.438, −1.045] below | −0.202 [−0.388, −0.046] below |

*Source: S `a4_cells.tsv`, `reading` main, `list` main, `question` A (default) and B (forms); columns `D`, `D_low`, `D_high`, `pct`, `pct_low`, `pct_high`, `word`, `word95`, `gamma`, `gamma_low`, `gamma_high`, `margin`, `n_units`, `n_base`. Places: S `a4_place.tsv`, `reading` main, `against` N and P; `member` Astar is the chosen alfak build.*

For each base, "form minus alfak" less "default minus alfak" is exactly "form minus default". The medians in the tables do not add up in this way.

![Figure 2](fig_L2d_vs_alfak_Ver2/fig2_places.png)

*Figure 2. Every member against the neutral forecast (top) and against "no change" (bottom). ‡ as in Figure 1. Source: S `a4_place.tsv`, `reading` main.*

### 2.4 Question C: the forms against the default

Each cell: difference in nat per cell [95%]; the same in % of the possible gain [95%]. Every word is **no difference**.

| Landscape set | Possible gain over the default [95%] | 10% of it | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 |
|---|---|---|---|---|---|---|---|
| Own landscapes with a driver event | 1.255 [1.158, 1.449] | 0.125 | −0.0074 [−0.0179, −0.0032]; −0.6% [−1.5, −0.2] | −0.0000 [−0.0081, +0.0017]; −0.0% [−0.6, +0.1] | −0.0018 [−0.0060, +0.0029]; −0.1% [−0.4, +0.3] | −0.0028 [−0.0067, +0.0014]; −0.2% [−0.5, +0.1] | −0.0006 [−0.0049, +0.0019]; −0.1% [−0.4, +0.1] |
| Coupling: strongest | 0.605 [0.466, 0.711] | 0.061 | −0.0025 [−0.0080, −0.0013]; −0.4% [−1.3, −0.2] | −0.0017 [−0.0045, +0.0003]; −0.3% [−0.7, +0.1] | −0.0049 [−0.0101, −0.0019]; −0.8% [−1.6, −0.4] | −0.0007 [−0.0033, +0.0006]; −0.1% [−0.5, +0.1] | −0.0022 [−0.0041, −0.0006]; −0.4% [−0.7, −0.1] ‡ |
| Coupling set at −0.50 | 0.900 [0.669, 1.022] | 0.090 | −0.0015 [−0.0060, −0.0003]; −0.2% [−0.6, −0.0] | −0.0002 [−0.0042, +0.0019]; −0.0% [−0.5, +0.2] | −0.0008 [−0.0037, +0.0015]; −0.1% [−0.4, +0.2] | +0.0007 [−0.0006, +0.0028]; +0.1% [−0.1, +0.3] ‡ | −0.0005 [−0.0016, +0.0017]; −0.1% [−0.2, +0.2] ‡ |
| Coupling set at −0.25 | 1.091 [0.863, 1.119] | 0.109 | −0.0016 [−0.0032, +0.0010]; −0.1% [−0.3, +0.1] | +0.0016 [−0.0004, +0.0064]; +0.1% [−0.0, +0.6] | +0.0046 [−0.0011, +0.0106]; +0.4% [−0.1, +1.0] | +0.0057 [+0.0017, +0.0098]; +0.5% [+0.2, +1.0] | +0.0063 [+0.0020, +0.0098]; +0.6% [+0.2, +1.0] ‡ |
| Coupling set at 0 | 1.201 [1.076, 1.518] | 0.120 | −0.0009 [−0.0041, +0.0021]; −0.1% [−0.3, +0.2] | +0.0037 [+0.0007, +0.0103]; +0.3% [+0.1, +0.8] | +0.0093 [+0.0065, +0.0204]; +0.8% [+0.5, +1.6] | +0.0092 [+0.0049, +0.0204]; +0.8% [+0.4, +1.6] | +0.0118 [+0.0043, +0.0203]; +1.0% [+0.4, +1.6] |
| Coupling set at +0.25 | 1.443 [1.250, 1.629] | 0.144 | +0.0028 [−0.0111, +0.0057]; +0.2% [−0.7, +0.4] | +0.0245 [+0.0120, +0.0474]; +1.7% [+0.9, +3.2] | +0.0341 [+0.0312, +0.0563]; +2.4% [+2.1, +3.8] | +0.0305 [+0.0260, +0.0412]; +2.1% [+1.8, +2.9] ‡ | +0.0383 [+0.0287, +0.0556]; +2.7% [+2.1, +3.9] |

**Small signs inside the margin.** Interval wholly above 0: at +0.25 and at 0 all forms but shared scale; at −0.25 the two learned forms. The medians are at most +2.7% of the possible gain. Interval wholly below 0: shared scale on the own landscapes, at the strongest coupling and at −0.50; split everywhere and learned from 0.1 at the strongest coupling. None of this comes near the 10% margin. *Source: S `a4_cells.tsv`, `question` C, `reading` main, `list` main; columns `gamma`, `gamma_low`, `gamma_high`, `margin`, `D`, `D_low`, `D_high`, `pct`, `pct_low`, `pct_high`, `word`.*

![Figure 3](fig_L2d_vs_alfak_Ver2/fig3_forms_vs_default.png)

*Figure 3. The five forms against the default, with the margin of 10% of the possible gain. Source: as the table.*

## 3. By rate or level, and by day

Differences to alfak in nat per cell [99%]. A word other than "better" is in italics. These cells carry no answer.

![Figure 4](fig_L2d_vs_alfak_Ver2/fig4_by_day_vs_alfak.png)

*Figure 4. All members against alfak by day. Source: as the tables below.*

### 3.1 The study's own landscapes

Rates 1.1e-4 to 2.2e-3: landscapes with a driver event. Rate 5e-5: all landscapes, with and without an event; it is not part of the main set.

| Member | Rate | Bases | Day 11 | Day 26 | Day 70 |
|---|---|---|---|---|---|
| Default | 1.1e-4 | 8 (fewer than 10 bases) | +0.626 [+0.424, +1.252] better | +1.579 [+0.971, +2.081] better | +1.572 [+0.839, +3.194] better |
| Default | 4.9e-4 | 7 | +0.755 [+0.213, +1.145] *not read* | +1.212 [+0.496, +1.998] *not read* | +1.585 [+0.018, +3.208] *not read* |
| Default | 2.2e-3 | 8 (fewer than 10 bases) | +0.736 [+0.368, +0.991] better | +1.344 [+0.930, +1.786] better | +1.615 [+0.544, +2.819] better |
| Default | 5e-5 (beside) | 30 | +0.710 [+0.281, +1.090] better | +1.130 [+0.718, +1.677] better | +1.262 [+1.057, +1.691] better |
| Shared scale | 1.1e-4 | 8 (fewer than 10 bases) | +0.623 [+0.424, +1.260] better | +1.576 [+0.983, +2.042] better | +1.499 [+0.798, +3.062] better |
| Shared scale | 4.9e-4 | 7 | +0.752 [+0.209, +1.140] *not read* | +1.202 [+0.490, +1.992] *not read* | +1.604 [+0.006, +3.205] *not read* |
| Shared scale | 2.2e-3 | 8 (fewer than 10 bases) | +0.735 [+0.368, +0.989] better | +1.343 [+0.930, +1.775] better | +1.599 [+0.545, +2.809] better |
| Shared scale | 5e-5 (beside) | 30 | +0.708 [+0.280, +1.088] better | +1.116 [+0.702, +1.657] better | +1.171 [+0.672, +1.616] better |
| Split at reference | 1.1e-4 | 8 (fewer than 10 bases) | +0.623 [+0.423, +1.261] better | +1.572 [+0.979, +2.123] better | +1.551 [+0.812, +3.232] better |
| Split at reference | 4.9e-4 | 7 | +0.751 [+0.208, +1.142] *not read* | +1.209 [+0.490, +2.000] *not read* | +1.582 [+0.011, +3.239] *not read* |
| Split at reference | 2.2e-3 | 8 (fewer than 10 bases) | +0.733 [+0.370, +0.993] better | +1.342 [+0.922, +1.788] better | +1.611 [+0.543, +2.809] better |
| Split at reference | 5e-5 (beside) | 30 | +0.715 [+0.280, +1.091] better | +1.123 [+0.800, +1.697] better | +1.388 [+1.087, +1.765] better |
| Split everywhere | 1.1e-4 | 8 (fewer than 10 bases) | +0.624 [+0.423, +1.260] better | +1.569 [+0.980, +2.115] better | +1.543 [+0.830, +3.250] better |
| Split everywhere | 4.9e-4 | 7 | +0.743 [+0.210, +1.144] *not read* | +1.209 [+0.482, +1.996] *not read* | +1.588 [−0.007, +3.221] *not read* |
| Split everywhere | 2.2e-3 | 8 (fewer than 10 bases) | +0.732 [+0.368, +0.994] better | +1.341 [+0.921, +1.790] better | +1.613 [+0.543, +2.808] better |
| Split everywhere | 5e-5 (beside) | 30 | +0.710 [+0.281, +1.092] better | +1.119 [+0.760, +1.678] better | +1.434 [+0.974, +1.906] better |
| Learned, from 0.5 | 1.1e-4 | 8 (fewer than 10 bases) | +0.627 [+0.425, +1.259] better | +1.571 [+0.975, +2.098] better | +1.576 [+0.823, +3.272] better |
| Learned, from 0.5 | 4.9e-4 | 7 | +0.751 [+0.213, +1.144] *not read* | +1.212 [+0.491, +1.990] *not read* | +1.589 [−0.004, +3.197] *not read* |
| Learned, from 0.5 | 2.2e-3 | 8 (fewer than 10 bases) | +0.733 [+0.368, +0.993] better | +1.340 [+0.922, +1.793] better | +1.617 [+0.543, +2.806] better |
| Learned, from 0.5 | 5e-5 (beside) | 30 | +0.710 [+0.281, +1.092] better | +1.137 [+0.726, +1.674] better | +1.307 [+1.044, +1.800] better |
| Learned, from 0.1 | 1.1e-4 | 8 (fewer than 10 bases) | +0.626 [+0.424, +1.259] better | +1.572 [+0.983, +2.108] better | +1.531 [+0.821, +3.243] better |
| Learned, from 0.1 | 4.9e-4 | 7 | +0.750 [+0.212, +1.142] *not read* | +1.210 [+0.489, +1.993] *not read* | +1.580 [+0.011, +3.214] *not read* |
| Learned, from 0.1 | 2.2e-3 | 8 (fewer than 10 bases) | +0.732 [+0.368, +0.994] better | +1.341 [+0.921, +1.790] better | +1.613 [+0.543, +2.809] better |
| Learned, from 0.1 | 5e-5 (beside) | 30 | +0.715 [+0.279, +1.090] better | +1.123 [+0.736, +1.661] better | +1.371 [+0.994, +1.767] better |

*Source: S `a4_cells.tsv`, `cell` own_lit1, own_lit2, own_lit3, own_r1; `reading` day11, day26, day70; `list` main; `question` A and B; columns `D`, `D_low`, `D_high`, `word`, `n_base`.*

- At 4.9e-4 there are 7 bases, one too few for a word. At 95% the word would be "better" on each day. *(column `word95`)*
- At the other rates every day reads "better", as the pooled set does. With 8 bases these rows carry the note "fewer than 10 bases" *(column `fewer_than_10_bases`)*.
- By kind of event at day 70: with an event on a chromosome the word is "not decided" for all six members; with an event in a certain context it is "not decided" for shared scale and "better" for the others. *(`cell` own_chr, own_ctx, `reading` day70)*

**Places by day.** KARST: lowest to highest median of the six members, then the place.

| Rate | Day | Units | KARST, all six, against neutral | alfak against neutral | KARST, all six, against no change | alfak against no change |
|---|---|---|---|---|---|---|
| 1.1e-4 (fewer than 10 bases) | 11 | 537 | −0.189 to −0.186; not shown to differ | −0.886 [−1.017, −0.564] below | +0.301 to +0.304; above | −0.318 [−0.695, −0.223] below |
| 1.1e-4 (fewer than 10 bases) | 26 | 537 | −0.165 to −0.151; not shown to differ | −1.735 [−2.021, −1.497] below | +0.561 to +0.575; above | −0.999 [−1.241, −0.425] below |
| 1.1e-4 (fewer than 10 bases) | 70 | 537 | −0.336 to −0.283; below (Shared scale; Split at reference; Learned, from 0.5; Learned, from 0.1), not shown to differ (Default; Split everywhere) | −2.145 [−3.147, −1.160] below | +0.488 to +0.592; above | −1.100 [−2.118, −0.456] below |
| 4.9e-4 | 11 | 448 | −0.567 to −0.555; below | −1.294 [−1.415, −1.134] below | +0.362 to +0.368; above | −0.368 [−0.635, −0.016] below |
| 4.9e-4 | 26 | 448 | −0.566 to −0.556; below | −1.768 [−1.888, −1.696] below | +0.408 to +0.423; above | −0.921 [−1.544, −0.630] below |
| 4.9e-4 | 70 | 448 | −0.139 to −0.101; not shown to differ | −1.631 [−1.980, −0.976] below | +0.016 to +0.035; not shown to differ | −1.459 [−1.654, −0.715] below |
| 2.2e-3 (fewer than 10 bases) | 11 | 234 | −0.205 to −0.204; not shown to differ | −0.796 [−1.302, −0.622] below | +0.467 to +0.470; above | −0.301 [−0.817, −0.022] below |
| 2.2e-3 (fewer than 10 bases) | 26 | 234 | −0.035 to −0.023; not shown to differ | −1.142 [−1.980, −0.905] below | +0.311 to +0.323; not shown to differ | −1.125 [−1.836, −0.739] below |
| 2.2e-3 (fewer than 10 bases) | 70 | 234 | +0.268 to +0.285; not shown to differ | −1.195 [−1.800, −0.973] below | +0.134 to +0.152; not shown to differ | −1.575 [−1.914, −1.391] below |
| 5e-5 (beside) | 11 | 662 | −0.007 to −0.002; not shown to differ | −0.688 [−0.944, −0.446] below | +0.233 to +0.237; above | −0.453 [−0.771, −0.191] below |
| 5e-5 (beside) | 26 | 662 | +0.110 to +0.136; above | −1.148 [−1.370, −0.682] below | +0.507 to +0.558; above | −0.594 [−0.925, −0.300] below |
| 5e-5 (beside) | 70 | 662 | −0.254 to −0.013; not shown to differ (Default; Split at reference; Split everywhere; Learned, from 0.5; Learned, from 0.1), below (Shared scale) | −1.477 [−1.716, −1.082] below | +0.799 to +1.099; above | −0.221 [−0.589, +0.098] not shown to differ |

*Source: S `a4_place.tsv`, same cells and readings, `against` N and P.* The one place above neutral for all six KARST members is at the rate 5e-5, day 26.

### 3.2 The coupled landscapes

All at the rate 4.9e-4. ‡ as above.

| Member | Level | Bases | Day 11 | Day 26 | Day 70 |
|---|---|---|---|---|---|
| Default | strongest | 25 | +0.156 [+0.067, +0.327] better | +0.022 [+0.000, +0.145] *ahead, size open* | +0.000 [+0.000, +0.000] *not decided* |
| Default | −0.50 | 25 | +0.316 [+0.192, +0.492] better | +0.302 [+0.053, +0.489] better | +0.000 [−0.000, +0.070] *not decided* |
| Default | −0.25 | 25 | +0.371 [+0.183, +0.475] better | +0.329 [+0.167, +0.501] better | +0.010 [−0.000, +0.028] *not decided* |
| Default | 0 | 25 | +0.298 [+0.157, +0.580] better | +0.390 [+0.205, +0.847] better | +0.022 [+0.000, +0.169] *ahead, size open* |
| Default | +0.25 | 25 | +0.483 [+0.310, +0.584] better | +0.845 [+0.477, +1.213] better | +0.316 [−0.019, +1.009] *not decided* |
| Shared scale | strongest | 25 | +0.150 [+0.054, +0.311] better | +0.020 [+0.000, +0.132] *ahead, size open* | +0.000 [+0.000, +0.000] *not decided* |
| Shared scale | −0.50 | 25 | +0.316 [+0.187, +0.485] better | +0.315 [+0.053, +0.490] better | +0.000 [−0.000, +0.067] *not decided* |
| Shared scale | −0.25 | 25 | +0.371 [+0.184, +0.470] better | +0.327 [+0.170, +0.498] better | +0.009 [−0.000, +0.023] *not decided* |
| Shared scale | 0 | 25 | +0.289 [+0.158, +0.583] better | +0.387 [+0.193, +0.858] better | +0.023 [+0.000, +0.154] *ahead, size open* |
| Shared scale | +0.25 | 25 | +0.482 [+0.312, +0.591] better | +0.844 [+0.433, +1.235] better | +0.334 [−0.002, +0.932] *not decided* |
| Split at reference | strongest | 25 | +0.152 [+0.061, +0.317] better | +0.025 [+0.000, +0.140] *ahead, size open* | +0.000 [+0.000, +0.000] *not decided* |
| Split at reference | −0.50 | 25 | +0.318 [+0.191, +0.487] better | +0.280 [+0.055, +0.507] better | +0.001 [+0.000, +0.071] *not decided* |
| Split at reference | −0.25 | 25 | +0.374 [+0.187, +0.493] better | +0.326 [+0.165, +0.503] better | +0.012 [+0.000, +0.065] *not decided* |
| Split at reference | 0 | 25 | +0.297 [+0.153, +0.588] better | +0.449 [+0.191, +0.852] better | +0.021 [+0.000, +0.159] *ahead, size open* |
| Split at reference | +0.25 | 25 | +0.492 [+0.311, +0.587] better | +0.873 [+0.525, +1.219] better | +0.416 [+0.056, +1.016] better |
| Split everywhere | strongest | 25 | +0.147 [+0.046, +0.311] better | +0.018 [+0.000, +0.127] *ahead, size open* | +0.000 [+0.000, +0.000] *not decided* |
| Split everywhere | −0.50 | 25 | +0.319 [+0.187, +0.498] better | +0.321 [+0.053, +0.508] better | +0.000 [−0.000, +0.072] *not decided* |
| Split everywhere | −0.25 | 25 | +0.376 [+0.192, +0.492] better | +0.340 [+0.170, +0.501] better | +0.012 [+0.000, +0.064] *not decided* |
| Split everywhere | 0 | 25 | +0.299 [+0.161, +0.589] better | +0.426 [+0.207, +0.861] better | +0.026 [+0.000, +0.196] *ahead, size open* |
| Split everywhere | +0.25 | 25 | +0.495 [+0.317, +0.597] better | +0.885 [+0.598, +1.222] better | +0.502 [+0.052, +1.021] better |
| Learned, from 0.5 | strongest | 25 | +0.150 [+0.059, +0.328] better | +0.019 [+0.000, +0.136] *ahead, size open* | +0.000 [+0.000, +0.000] *not decided* |
| Learned, from 0.5 ‡ | −0.50 | 25 | +0.319 [+0.191, +0.499] better | +0.323 [+0.053, +0.516] better | +0.000 [−0.000, +0.071] *not decided* |
| Learned, from 0.5 | −0.25 | 25 | +0.376 [+0.191, +0.491] better | +0.340 [+0.168, +0.510] better | +0.012 [+0.000, +0.065] *not decided* |
| Learned, from 0.5 | 0 | 25 | +0.300 [+0.161, +0.587] better | +0.429 [+0.207, +0.859] better | +0.029 [+0.000, +0.163] *ahead, size open* |
| Learned, from 0.5 ‡ | +0.25 | 25 | +0.494 [+0.315, +0.595] better | +0.874 [+0.595, +1.205] better | +0.448 [+0.051, +1.019] better |
| Learned, from 0.1 ‡ | strongest | 25 | +0.150 [+0.060, +0.318] better | +0.017 [+0.000, +0.137] *ahead, size open* | +0.000 [+0.000, +0.000] *not decided* |
| Learned, from 0.1 ‡ | −0.50 | 25 | +0.319 [+0.192, +0.499] better | +0.325 [+0.050, +0.514] better | +0.000 [−0.000, +0.069] *not decided* |
| Learned, from 0.1 ‡ | −0.25 | 25 | +0.376 [+0.190, +0.490] better | +0.342 [+0.168, +0.504] better | +0.012 [+0.000, +0.064] *not decided* |
| Learned, from 0.1 | 0 | 25 | +0.299 [+0.161, +0.588] better | +0.427 [+0.208, +0.860] better | +0.032 [+0.000, +0.188] *ahead, size open* |
| Learned, from 0.1 | +0.25 | 25 | +0.494 [+0.314, +0.595] better | +0.877 [+0.599, +1.218] better | +0.480 [+0.051, +1.020] better |

*Source: S `a4_cells.tsv`, `cell` cpl_str, cpl_m0p50, cpl_m0p25, cpl_p0p00, cpl_p0p25; otherwise as in 3.1.*

**Where a day reads otherwise than the pooled word "better":**

- **Day 70:** not decided at the strongest coupling, −0.50 and −0.25 for all six members; ahead, size open at 0 for all six; not decided at +0.25 for the default and shared scale. At the strongest coupling the possible gain itself is 0.0002 nat per cell at day 70 and its interval reaches 0, so there is nothing to measure by. *(columns `gamma`, `gamma_low`)*
- **Day 26:** ahead, size open at the strongest coupling for all six.
- **Day 11:** better everywhere.

**Places by day.**

| Level | Day | Units | KARST, all six, against neutral | alfak against neutral | KARST, all six, against no change | alfak against no change |
|---|---|---|---|---|---|---|
| strongest | 11 | 283 | −0.950 to −0.923; below | −1.161 [−1.334, −0.940] below | −0.150 to −0.134; not shown to differ | −0.255 [−0.394, −0.127] below |
| strongest | 26 | 280 | −0.281 to −0.261; below | −0.357 [−0.490, −0.053] below | −0.012 to −0.008; not shown to differ | −0.030 [−0.075, −0.009] below |
| strongest | 70 | 271 | −0.000 to −0.000; not shown to differ | −0.000 [−0.001, +0.000] not shown to differ | +0.000 to +0.000; not shown to differ | +0.000 [−0.000, +0.000] not shown to differ |
| −0.50 | 11 | 373 | −0.994 to −0.980; below | −1.404 [−1.449, −1.217] below | +0.109 to +0.121; above | −0.270 [−0.394, −0.035] below |
| −0.50 | 26 | 369 | −0.548 to −0.514; below | −0.932 [−1.088, −0.463] below | +0.165 to +0.174; above | −0.131 [−0.220, +0.002] not shown to differ |
| −0.50 | 70 | 362 | −0.011 to −0.009; below | −0.018 [−0.102, −0.003] below | +0.001 to +0.002; not shown to differ | −0.001 [−0.009, +0.000] not shown to differ |
| −0.25 | 11 | 410 | −0.974 to −0.965; below | −1.351 [−1.633, −1.286] below | +0.245 to +0.261; above | −0.183 [−0.350, −0.018] below |
| −0.25 | 26 | 409 | −0.599 to −0.553; below | −1.000 [−1.277, −0.795] below | +0.211 to +0.214; above | −0.117 [−0.219, +0.022] not shown to differ |
| −0.25 | 70 | 407 | −0.037 to −0.028; below | −0.045 [−0.102, −0.011] below | +0.002 to +0.007; not shown to differ | +0.000 [−0.008, +0.001] not shown to differ |
| 0 | 11 | 446 | −1.064 to −1.046; below | −1.316 [−1.469, −1.237] below | +0.299 to +0.311; above | −0.055 [−0.224, +0.184] not shown to differ |
| 0 | 26 | 446 | −0.755 to −0.740; below | −1.263 [−1.431, −1.051] below | +0.254 to +0.270; above | −0.176 [−0.340, +0.101] not shown to differ |
| 0 | 70 | 446 | −0.098 to −0.072; below | −0.222 [−0.491, −0.055] below | +0.030 to +0.062; not shown to differ | −0.001 [−0.068, +0.014] not shown to differ |
| +0.25 | 11 | 466 | −0.952 to −0.935; below | −1.431 [−1.554, −1.129] below | +0.408 to +0.447; above | −0.047 [−0.254, +0.136] not shown to differ |
| +0.25 | 26 | 466 | −0.760 to −0.717; below | −1.590 [−1.860, −1.328] below | +0.380 to +0.497; above | −0.312 [−0.518, −0.139] below |
| +0.25 | 70 | 466 | −0.269 to −0.184; below | −0.789 [−1.059, −0.370] below | +0.064 to +0.273; above (Split at reference; Split everywhere; Learned, from 0.5; Learned, from 0.1), not shown to differ (Default; Shared scale) | −0.089 [−0.501, +0.027] not shown to differ |

*Source: S `a4_place.tsv`, same cells and readings, `against` N and P.*

## 4. Other readings, beside the answer

Each table: differences to alfak in nat per cell [99%] and the word; then the places. All forms and the default together. "Below; above" in the last column: alfak against neutral; against "no change". *Source of all tables in this section, if not said otherwise: S `a4_cells.tsv`, `list` main, `question` A and B, columns `n_units`, `n_base`, `D`, `D_low`, `D_high`, `word`; S `a4_place.tsv`, `against` N and P, column `place`; the `reading` stands under each table.*

### 4.1 The methods are given the default rate 5e-5

| Landscape set | Units; bases | Default | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 | KARST against neutral | KARST against no change | alfak against neutral; no change |
|---|---|---|---|---|---|---|---|---|---|---|
| Own landscapes with a driver event | 3,657; 23 | +1.090 [+0.754, +1.555] better | +1.095 [+0.751, +1.521] better | +1.107 [+0.759, +1.521] better | +1.110 [+0.754, +1.521] better | +1.097 [+0.760, +1.541] better | +1.115 [+0.752, +1.530] better | below | above | below; below |
| Coupling: strongest | 834; 25 | +0.060 [+0.015, +0.094] *ahead, size open* | +0.059 [+0.015, +0.093] *ahead, size open* | +0.061 [+0.016, +0.106] *ahead, size open* | +0.057 [+0.015, +0.089] *ahead, size open* | +0.060 [+0.015, +0.095] *ahead, size open* | +0.059 [+0.016, +0.095] *ahead, size open* ‡ | below | below | below; below |
| Coupling set at −0.50 | 1,104; 25 | +0.193 [+0.099, +0.284] better | +0.191 [+0.096, +0.271] better | +0.190 [+0.099, +0.284] better | +0.192 [+0.100, +0.280] better | +0.192 [+0.099, +0.278] better ‡ | +0.190 [+0.100, +0.281] better ‡ | below | below (Default; Shared scale; Split everywhere; Learned, from 0.5), not shown to differ (Split at reference; Learned, from 0.1) | below; below |
| Coupling set at −0.25 | 1,226; 25 | +0.178 [+0.105, +0.346] better | +0.174 [+0.104, +0.344] better | +0.211 [+0.118, +0.351] better | +0.197 [+0.114, +0.355] better | +0.196 [+0.115, +0.355] better | +0.194 [+0.114, +0.356] better ‡ | below | not shown to differ | below; below |
| Coupling set at 0 | 1,338; 25 | +0.282 [+0.123, +0.394] better | +0.280 [+0.122, +0.389] better | +0.295 [+0.124, +0.393] better | +0.294 [+0.134, +0.403] better | +0.305 [+0.133, +0.405] better | +0.301 [+0.133, +0.405] better | below | not shown to differ | below; below |
| Coupling set at +0.25 | 1,398; 25 | +0.566 [+0.341, +0.719] better | +0.559 [+0.342, +0.710] better | +0.599 [+0.348, +0.820] better | +0.624 [+0.382, +0.836] better | +0.625 [+0.374, +0.840] better ‡ | +0.624 [+0.374, +0.834] better | below | not shown to differ | below; below |

*Source: `reading` default_arm.*

### 4.2 Second version: a missing forecast counts as "no change"

Every unit with valid truth is scored. If both sides are missing, the difference is 0. The forecast from the true landscape, too, takes "no change" where it is missing. The places were not scored in this version.

| Landscape set | Units; bases | Default | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 |
|---|---|---|---|---|---|---|---|
| Own landscapes with a driver event | 4,503; 23 | +1.070 [+0.445, +1.420] better | +1.074 [+0.443, +1.389] better | +1.085 [+0.443, +1.397] better | +1.083 [+0.442, +1.381] better | +1.087 [+0.441, +1.404] better | +1.083 [+0.442, +1.382] better |
| Coupling: strongest | 1,398; 25 | +0.043 [+0.015, +0.091] *ahead, size open* | +0.040 [+0.012, +0.087] *ahead, size open* | +0.040 [+0.014, +0.088] *ahead, size open* | +0.036 [+0.012, +0.088] *ahead, size open* | +0.038 [+0.013, +0.091] *ahead, size open* | +0.039 [+0.014, +0.090] *ahead, size open* ‡ |
| Coupling set at −0.50 | 1,515; 25 | +0.149 [+0.079, +0.224] better | +0.146 [+0.077, +0.220] better | +0.148 [+0.075, +0.222] better | +0.146 [+0.080, +0.220] better | +0.149 [+0.080, +0.221] better ‡ | +0.145 [+0.080, +0.221] better ‡ |
| Coupling set at −0.25 | 1,611; 25 | +0.150 [+0.095, +0.279] better | +0.151 [+0.097, +0.270] better | +0.169 [+0.103, +0.283] better | +0.152 [+0.098, +0.285] better | +0.152 [+0.099, +0.280] better | +0.153 [+0.100, +0.286] better ‡ |
| Coupling set at 0 | 1,620; 25 | +0.212 [+0.106, +0.350] better | +0.224 [+0.107, +0.341] better | +0.237 [+0.109, +0.352] better | +0.240 [+0.118, +0.357] better | +0.240 [+0.111, +0.355] better | +0.240 [+0.119, +0.360] better |
| Coupling set at +0.25 | 1,620; 25 | +0.485 [+0.311, +0.692] better | +0.487 [+0.264, +0.693] better | +0.503 [+0.303, +0.723] better | +0.511 [+0.334, +0.748] better | +0.505 [+0.331, +0.740] better ‡ | +0.508 [+0.333, +0.748] better |

*Source: `reading` main, `list` second. The true-landscape forecast in this version: the scorer, `R/kn_l2d_a4_score_lib_Ver3.R`, functions `.ka4s_vals` and the lines that make `g` (statement of the main session, 2026-12-24).*

### 4.3 The lowest rate, 5e-5, on the own landscapes

| Landscape set | Units; bases | Default | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 | KARST against neutral | KARST against no change | alfak against neutral; no change |
|---|---|---|---|---|---|---|---|---|---|---|
| rate 5e-5 | 1,986; 30 | +0.979 [+0.688, +1.438] better | +0.925 [+0.553, +1.445] better | +1.038 [+0.638, +1.395] better | +1.036 [+0.623, +1.525] better | +1.033 [+0.684, +1.487] better | +1.041 [+0.624, +1.497] better | not shown to differ | above | below; below |

| Landscape set | Units; bases | Default | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 | KARST against neutral | KARST against no change | alfak against neutral; no change |
|---|---|---|---|---|---|---|---|---|---|---|
| rate 5e-5, without an event | 606; 29 | +0.588 [+0.341, +0.894] better | +0.539 [+0.292, +0.866] better | +0.622 [+0.340, +1.027] better | +0.586 [+0.294, +1.062] better | +0.590 [+0.297, +0.955] better | +0.591 [+0.263, +0.987] better | not shown to differ | above | below; not shown to differ |
| rate 5e-5, with an event | 1,380; 29 | +1.232 [+0.736, +1.787] better | +1.126 [+0.700, +1.777] better | +1.295 [+0.719, +1.846] better | +1.292 [+0.727, +1.852] better | +1.309 [+0.713, +1.871] better | +1.262 [+0.677, +1.862] better | not shown to differ | above | below; below |

*Source: `cell` own_r1; `reading` main (first table), event_free and event_with (second table).*

### 4.4 Own landscapes without a driver event, three higher rates

| Landscape set | Units; bases | Default | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 | KARST against neutral | KARST against no change | alfak against neutral; no change |
|---|---|---|---|---|---|---|---|---|---|---|
| no event, smooth background | 165; 7 | +0.520 [−0.074, +0.755] *not read* | +0.528 [−0.084, +0.660] *not read* | +0.512 [+0.009, +0.652] *not read* | +0.498 [−0.154, +0.653] *not read* | +0.510 [−0.099, +0.734] *not read* | +0.522 [−0.148, +0.715] *not read* | below | above | below; above |
| no event, patchy background | 318; 12 | +0.218 [+0.065, +1.258] better | +0.207 [+0.063, +1.285] better | +0.247 [+0.064, +1.297] better | +0.232 [+0.063, +1.294] better | +0.214 [+0.064, +1.268] better | +0.229 [+0.063, +1.288] better | below | above | below; not shown to differ |

On the smooth background only 7 bases have a unit on the main list, so no word is given; in the second version, with 11 bases, the word is "not decided" for all six members. **Counts:** the tables hold 11 and 12 bases for the two backgrounds; the amendment (3.14) had expected 9 and 12. The tables' numbers are used.

*Source: `cell` own_bg-G, own_bg-MG; `reading` main; for the second version `list` second.*

### 4.5 Own landscapes by kind of event and by rate

| Landscape set | Units; bases | Default | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 | KARST against neutral | KARST against no change | alfak against neutral; no change |
|---|---|---|---|---|---|---|---|---|---|---|
| event on scattered single karyotypes | 1,470; 23 | +1.532 [+1.045, +2.675] better | +1.521 [+1.047, +2.657] better | +1.533 [+1.052, +2.668] better | +1.536 [+1.053, +2.675] better | +1.525 [+1.053, +2.676] better | +1.522 [+1.054, +2.669] better | not shown to differ | above | below; below |
| event on a chromosome | 1,074; 21 | +0.403 [+0.097, +1.002] better | +0.405 [+0.095, +0.952] better | +0.386 [+0.095, +1.005] better | +0.389 [+0.096, +1.032] better | +0.377 [+0.095, +1.013] better | +0.383 [+0.096, +1.018] better | below | above | below; below |
| event in a certain context | 1,113; 22 | +0.708 [+0.103, +1.041] better | +0.677 [+0.105, +1.019] better | +0.689 [+0.105, +1.057] better | +0.708 [+0.107, +1.045] better | +0.705 [+0.103, +1.038] better | +0.701 [+0.107, +1.045] better | below | above | below; below |
| rate 1.1e-4 | 1,611; 8 (fewer than 10 bases) | +1.338 [+0.809, +1.954] better | +1.311 [+0.798, +1.916] better | +1.338 [+0.796, +1.981] better | +1.338 [+0.807, +1.989] better | +1.338 [+0.804, +1.987] better | +1.337 [+0.803, +1.985] better | not shown to differ | above | below; below |
| rate 4.9e-4 | 1,344; 7 | +1.195 [+0.242, +2.055] *not read* | +1.177 [+0.235, +2.051] *not read* | +1.189 [+0.236, +2.066] *not read* | +1.192 [+0.228, +2.058] *not read* | +1.192 [+0.233, +2.049] *not read* | +1.192 [+0.237, +2.055] *not read* | below | above | below; below |
| rate 2.2e-3 | 702; 8 (fewer than 10 bases) | +1.100 [+0.701, +1.825] better | +1.096 [+0.701, +1.816] better | +1.100 [+0.698, +1.821] better | +1.098 [+0.697, +1.822] better | +1.098 [+0.697, +1.823] better | +1.099 [+0.697, +1.821] better | not shown to differ | not shown to differ | below; below |

*Source: `cell` own_iso, own_chr, own_ctx, own_lit1, own_lit2, own_lit3; `reading` main.*

### 4.6 Coupled landscapes without and with the chromosome event

Without:

| Landscape set | Units; bases | Default | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 | KARST against neutral | KARST against no change | alfak against neutral; no change |
|---|---|---|---|---|---|---|---|---|---|---|
| Coupling: strongest | 519; 25 | +0.081 [+0.031, +0.188] better | +0.077 [+0.032, +0.179] better | +0.076 [+0.031, +0.186] better | +0.072 [+0.030, +0.174] *ahead, size open* | +0.079 [+0.032, +0.186] better | +0.078 [+0.032, +0.185] better ‡ | below | not shown to differ | below; below |
| Coupling set at −0.50 | 600; 25 | +0.213 [+0.092, +0.400] better | +0.211 [+0.110, +0.396] better | +0.209 [+0.082, +0.392] better | +0.213 [+0.111, +0.398] better | +0.210 [+0.111, +0.411] better ‡ | +0.211 [+0.111, +0.395] better ‡ | below | above | below; not shown to differ |
| Coupling set at −0.25 | 663; 25 | +0.234 [+0.145, +0.401] better | +0.232 [+0.144, +0.397] better | +0.230 [+0.152, +0.380] better | +0.246 [+0.169, +0.389] better | +0.247 [+0.169, +0.393] better | +0.244 [+0.163, +0.396] better ‡ | below | above | below; below |
| Coupling set at 0 | 702; 25 | +0.267 [+0.141, +0.530] better | +0.276 [+0.144, +0.562] better | +0.285 [+0.151, +0.613] better | +0.311 [+0.159, +0.674] better | +0.298 [+0.161, +0.670] better | +0.300 [+0.159, +0.672] better | below | above | below; not shown to differ |
| Coupling set at +0.25 | 702; 25 | +0.414 [+0.236, +1.020] better | +0.389 [+0.237, +1.019] better | +0.523 [+0.245, +1.041] better | +0.537 [+0.271, +1.054] better | +0.532 [+0.278, +1.037] better ‡ | +0.533 [+0.270, +1.053] better | below | above | below; not shown to differ |

*Source: `reading` event_free.*

With:

| Landscape set | Units; bases | Default | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 | KARST against neutral | KARST against no change | alfak against neutral; no change |
|---|---|---|---|---|---|---|---|---|---|---|
| Coupling: strongest | 315; 21 | +0.051 [+0.004, +0.081] *ahead, size open* | +0.038 [+0.003, +0.078] *ahead, size open* | +0.038 [+0.005, +0.078] *ahead, size open* | +0.036 [+0.003, +0.080] *ahead, size open* | +0.047 [+0.004, +0.081] *ahead, size open* | +0.047 [+0.004, +0.082] *ahead, size open* ‡ | below | not shown to differ | below; not shown to differ |
| Coupling set at −0.50 | 504; 23 | +0.121 [+0.057, +0.380] better | +0.115 [+0.058, +0.375] better | +0.108 [+0.054, +0.375] better | +0.114 [+0.057, +0.378] better | +0.114 [+0.055, +0.379] better ‡ | +0.114 [+0.055, +0.378] better ‡ | below | not shown to differ | below; not shown to differ |
| Coupling set at −0.25 | 563; 25 | +0.180 [+0.104, +0.293] better | +0.174 [+0.104, +0.298] better | +0.204 [+0.115, +0.308] better | +0.197 [+0.083, +0.289] better | +0.200 [+0.102, +0.290] better | +0.196 [+0.100, +0.292] better ‡ | below | above | below; not shown to differ |
| Coupling set at 0 | 636; 25 | +0.192 [+0.032, +0.356] better | +0.195 [+0.031, +0.352] better | +0.176 [+0.034, +0.356] better | +0.162 [+0.040, +0.352] better | +0.166 [+0.038, +0.359] better | +0.158 [+0.038, +0.356] better | below | not shown to differ | below; not shown to differ |
| Coupling set at +0.25 | 696; 25 | +0.427 [+0.147, +0.698] better | +0.420 [+0.157, +0.705] better | +0.440 [+0.160, +0.717] better | +0.442 [+0.186, +0.768] better | +0.443 [+0.179, +0.765] better ‡ | +0.442 [+0.185, +0.770] better | below | above | below; not shown to differ |

*Source: `reading` event_with.*

### 4.7 Each simulator

**KARST's simulator alone.** 20 of the 25 bases of the coupled landscapes come from KARST's own simulator only.

| Landscape set | Units; bases | Default | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 | KARST against neutral | KARST against no change | alfak against neutral; no change |
|---|---|---|---|---|---|---|---|---|---|---|
| Own landscapes with a driver event | 2,784; 23 | +1.195 [+0.968, +1.712] better | +1.181 [+0.969, +1.663] better | +1.201 [+0.971, +1.697] better | +1.206 [+0.971, +1.680] better | +1.206 [+0.971, +1.705] better | +1.193 [+0.971, +1.681] better | below | above | below; below |
| Coupling: strongest | 699; 25 | +0.082 [+0.035, +0.120] better | +0.081 [+0.039, +0.118] better | +0.081 [+0.036, +0.125] better | +0.082 [+0.032, +0.116] better | +0.082 [+0.040, +0.122] better | +0.082 [+0.042, +0.116] better ‡ | below | not shown to differ | below; below |
| Coupling set at −0.50 | 894; 25 | +0.184 [+0.121, +0.315] better | +0.183 [+0.120, +0.312] better | +0.187 [+0.111, +0.315] better | +0.184 [+0.122, +0.314] better | +0.185 [+0.122, +0.313] better ‡ | +0.184 [+0.122, +0.314] better ‡ | below | not shown to differ | below; not shown to differ |
| Coupling set at −0.25 | 1,013; 25 | +0.182 [+0.131, +0.436] better | +0.179 [+0.128, +0.434] better | +0.213 [+0.124, +0.441] better | +0.178 [+0.131, +0.443] better | +0.178 [+0.136, +0.443] better | +0.176 [+0.135, +0.441] better ‡ | below | above | below; below |
| Coupling set at 0 | 1,107; 25 | +0.304 [+0.123, +0.393] better | +0.286 [+0.129, +0.390] better | +0.302 [+0.123, +0.396] better | +0.315 [+0.132, +0.402] better | +0.313 [+0.125, +0.400] better | +0.311 [+0.135, +0.405] better | below | above | below; not shown to differ |
| Coupling set at +0.25 | 1,158; 25 | +0.676 [+0.325, +0.815] better | +0.665 [+0.317, +0.831] better | +0.680 [+0.312, +0.864] better | +0.707 [+0.358, +0.865] better | +0.693 [+0.354, +0.853] better ‡ | +0.708 [+0.357, +0.864] better | below | above | below; below |

*Source: `reading` sim_abm_karst.*

**alfak's simulator alone.** 5 to 7 bases: no word can be given. Sizes only.

| Landscape set | Units; bases | Default | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 | KARST against neutral | KARST against no change | alfak against neutral; no change |
|---|---|---|---|---|---|---|---|---|---|---|
| Own landscapes with a driver event | 873; 7 | +1.164 [+0.311, +2.196] *not read* | +1.133 [+0.308, +2.193] *not read* | +1.144 [+0.313, +2.207] *not read* | +1.166 [+0.304, +2.197] *not read* | +1.159 [+0.307, +2.185] *not read* | +1.149 [+0.305, +2.194] *not read* | not shown to differ | not shown to differ | below; below |
| Coupling: strongest | 135; 5 | +0.117 [−0.047, +0.246] *not read* | +0.113 [−0.051, +0.228] *not read* | +0.113 [−0.048, +0.248] *not read* | +0.113 [−0.052, +0.221] *not read* | +0.116 [−0.049, +0.241] *not read* | +0.117 [−0.050, +0.237] *not read* ‡ | not read | not read | not read; not read |
| Coupling set at −0.50 | 210; 5 | +0.200 [+0.059, +1.372] *not read* | +0.194 [+0.044, +1.348] *not read* | +0.198 [+0.033, +1.404] *not read* | +0.191 [+0.041, +1.377] *not read* | +0.202 [+0.060, +1.358] *not read* ‡ | +0.189 [+0.057, +1.359] *not read* ‡ | not read | not read | not read; not read |
| Coupling set at −0.25 | 213; 5 | +0.299 [+0.218, +2.275] *not read* | +0.297 [+0.221, +2.211] *not read* | +0.304 [+0.219, +2.573] *not read* | +0.308 [+0.222, +2.599] *not read* | +0.306 [+0.222, +2.593] *not read* | +0.308 [+0.222, +2.600] *not read* ‡ | not read | not read | not read; not read |
| Coupling set at 0 | 231; 5 | +0.186 [+0.097, +1.165] *not read* | +0.188 [+0.091, +1.166] *not read* | +0.194 [+0.107, +1.256] *not read* | +0.245 [+0.110, +1.238] *not read* | +0.224 [+0.114, +1.245] *not read* | +0.222 [+0.112, +1.238] *not read* | not read | not read | not read; not read |
| Coupling set at +0.25 | 240; 5 | +0.493 [+0.328, +0.659] *not read* | +0.500 [+0.329, +0.664] *not read* | +0.509 [+0.343, +0.663] *not read* | +0.524 [+0.348, +0.666] *not read* | +0.525 [+0.349, +0.664] *not read* ‡ | +0.524 [+0.336, +0.664] *not read* | not read | not read | not read; not read |

*Source: `reading` sim_abm_alfak.*

### 4.8 Each alfak build

**Against alfak-dev in every fold:**

| Landscape set | Units; bases | Default | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 | KARST against neutral | KARST against no change | alfak against neutral; no change |
|---|---|---|---|---|---|---|---|---|---|---|
| Own landscapes with a driver event | 3,657; 23 | +1.187 [+0.943, +1.712] better | +1.177 [+0.931, +1.663] better | +1.182 [+0.931, +1.697] better | +1.179 [+0.949, +1.680] better | +1.176 [+0.940, +1.705] better | +1.180 [+0.934, +1.681] better | below | above | below; below |
| Coupling: strongest | 834; 25 | +0.086 [+0.031, +0.138] better | +0.081 [+0.032, +0.126] better | +0.081 [+0.030, +0.131] better | +0.072 [+0.030, +0.125] better | +0.076 [+0.031, +0.140] better | +0.077 [+0.030, +0.137] better ‡ | below | not shown to differ | below; below |
| Coupling set at −0.50 | 1,104; 25 | +0.202 [+0.126, +0.335] better | +0.196 [+0.122, +0.337] better | +0.193 [+0.119, +0.333] better | +0.199 [+0.122, +0.341] better | +0.200 [+0.127, +0.342] better ‡ | +0.201 [+0.125, +0.341] better ‡ | below | above | below; below |
| Coupling set at −0.25 | 1,226; 25 | +0.217 [+0.154, +0.315] better | +0.218 [+0.155, +0.316] better | +0.217 [+0.170, +0.320] better | +0.219 [+0.163, +0.321] better | +0.219 [+0.164, +0.320] better | +0.220 [+0.164, +0.320] better ‡ | below | above | below; below |
| Coupling set at 0 | 1,338; 25 | +0.273 [+0.123, +0.393] better | +0.274 [+0.129, +0.390] better | +0.287 [+0.123, +0.396] better | +0.293 [+0.132, +0.402] better | +0.293 [+0.125, +0.400] better | +0.293 [+0.135, +0.405] better | below | above | below; not shown to differ |
| Coupling set at +0.25 | 1,398; 25 | +0.654 [+0.345, +0.792] better | +0.658 [+0.317, +0.792] better | +0.680 [+0.321, +0.824] better | +0.685 [+0.363, +0.865] better | +0.684 [+0.360, +0.853] better ‡ | +0.685 [+0.363, +0.864] better | below | above | below; below |

*Source: `reading` build_Ad.*

**Against alfak-main in every fold:**

| Landscape set | Units; bases | Default | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 | KARST against neutral | KARST against no change | alfak against neutral; no change |
|---|---|---|---|---|---|---|---|---|---|---|
| Own landscapes with a driver event | 2,973; 23 | +1.264 [+0.959, +1.704] better | +1.249 [+0.959, +1.697] better | +1.276 [+0.959, +1.683] better | +1.278 [+0.959, +1.683] better | +1.286 [+0.958, +1.688] better | +1.266 [+0.958, +1.683] better | not shown to differ | above | below; below |
| Coupling: strongest | 684; 25 | +0.132 [+0.073, +0.272] better | +0.129 [+0.073, +0.263] better | +0.134 [+0.077, +0.268] better | +0.124 [+0.071, +0.268] better | +0.131 [+0.073, +0.275] better | +0.130 [+0.073, +0.271] better ‡ | below | not shown to differ | below; below |
| Coupling set at −0.50 | 890; 25 | +0.424 [+0.239, +0.576] better | +0.426 [+0.238, +0.579] better | +0.422 [+0.197, +0.587] better | +0.420 [+0.239, +0.583] better | +0.421 [+0.239, +0.587] better ‡ | +0.421 [+0.238, +0.583] better ‡ | below | above | below; below |
| Coupling set at −0.25 | 990; 25 | +0.397 [+0.293, +0.544] better | +0.393 [+0.296, +0.520] better | +0.447 [+0.324, +0.586] better | +0.406 [+0.298, +0.585] better | +0.402 [+0.299, +0.587] better | +0.404 [+0.300, +0.588] better ‡ | below | above | below; below |
| Coupling set at 0 | 1,089; 25 | +0.457 [+0.284, +0.640] better | +0.451 [+0.284, +0.636] better | +0.508 [+0.304, +0.647] better | +0.512 [+0.314, +0.635] better | +0.513 [+0.316, +0.635] better | +0.513 [+0.314, +0.635] better | below | above | below; below |
| Coupling set at +0.25 | 1,164; 25 | +0.890 [+0.489, +1.008] better | +0.845 [+0.468, +1.029] better | +0.903 [+0.572, +1.115] better | +0.890 [+0.646, +1.149] better | +0.879 [+0.644, +1.142] better ‡ | +0.880 [+0.647, +1.146] better | below | above | below; below |

*Source: `reading` build_Am.*

**How many bases were judged with each build:**

| Landscapes | Rate given to the methods | Build | Bases judged with it |
|---|---|---|---|
| Own, with a driver event | own | alfak-dev | 23 |
| Own, with a driver event | 5e-5 | alfak-dev | 23 |
| Own, rate 5e-5 | 5e-5, which is the own rate | alfak-main | 30 |
| Own, no event, smooth background | own | alfak-main | 11 |
| Own, no event, smooth background | 5e-5 | alfak-main | 11 |
| Own, no event, patchy background | own | alfak-dev | 6 |
| Own, no event, patchy background | own | alfak-main | 6 |
| Own, no event, patchy background | 5e-5 | alfak-dev | 6 |
| Own, no event, patchy background | 5e-5 | alfak-main | 6 |
| Coupled landscapes, all levels | own | alfak-dev | 25 |
| Coupled landscapes, all levels | 5e-5 | alfak-dev | 25 |

In the six main sets alfak-dev was chosen for every base, so the main reading and the alfak-dev reading hold the same data and give the same differences to alfak. *Source: S `a4_build_bases.tsv`.*

### 4.9 Old and new bases of the coupled landscapes

**Ten new bases alone.** The only data on which no form had been seen before.

| Landscape set | Units; bases | Default | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 | KARST against neutral | KARST against no change | alfak against neutral; no change |
|---|---|---|---|---|---|---|---|---|---|---|
| Coupling: strongest | 303; 10 | +0.069 [+0.018, +0.120] *ahead, size open* | +0.060 [+0.019, +0.118] *ahead, size open* | +0.061 [+0.017, +0.125] *ahead, size open* | +0.052 [+0.018, +0.111] *ahead, size open* | +0.060 [+0.018, +0.122] *ahead, size open* | +0.061 [+0.018, +0.113] *ahead, size open* ‡ | below | not shown to differ | below; below |
| Coupling set at −0.50 | 375; 10 | +0.183 [+0.069, +0.408] better | +0.180 [+0.069, +0.399] better | +0.178 [+0.071, +0.416] better | +0.176 [+0.069, +0.418] better | +0.179 [+0.069, +0.419] better ‡ | +0.180 [+0.069, +0.419] better ‡ | below | above | below; not shown to differ |
| Coupling set at −0.25 | 401; 10 | +0.217 [+0.117, +0.474] better | +0.214 [+0.118, +0.471] better | +0.231 [+0.116, +0.476] better | +0.213 [+0.118, +0.466] better | +0.214 [+0.119, +0.469] better | +0.212 [+0.118, +0.467] better ‡ | below | above | below; not shown to differ |
| Coupling set at 0 | 441; 10 | +0.285 [+0.021, +0.393] better | +0.269 [+0.017, +0.390] better | +0.286 [+0.024, +0.396] better | +0.300 [+0.020, +0.402] better | +0.302 [+0.020, +0.400] better | +0.301 [+0.020, +0.405] better | below | above | below; not shown to differ |
| Coupling set at +0.25 | 474; 10 | +0.684 [+0.145, +0.812] better | +0.672 [+0.147, +0.831] better | +0.701 [+0.156, +0.824] better | +0.728 [+0.155, +0.865] better | +0.724 [+0.175, +0.853] better ‡ | +0.728 [+0.151, +0.864] better | below | above | below; not shown to differ |

*Source: `reading` new10.*

**How the ten new bases came about.** Their seeds are 169101 to 169110. None was replaced, and no reserve seed was used. Of the 180 data sets planned per level on them, these were usable, counted before any fit: 105 at the strongest coupling, 126 at −0.50, 138 at −0.25, 148 at 0 and 159 at +0.25. *(Seeds: `log/L2D_A4_3.3.md`, second run, point 4. Usable data sets: the count gate of step 3.3, statement of the main session, 2026-12-24.)*

**Fifteen old bases alone.** The default and four of the forms (all but shared scale) had been scored on them before.

| Landscape set | Units; bases | Default | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 | KARST against neutral | KARST against no change | alfak against neutral; no change |
|---|---|---|---|---|---|---|---|---|---|---|
| Coupling: strongest | 531; 15 | +0.089 [+0.007, +0.183] better | +0.087 [+0.005, +0.174] better | +0.090 [+0.007, +0.178] better | +0.082 [+0.004, +0.173] better | +0.088 [+0.006, +0.184] better | +0.087 [+0.006, +0.179] better ‡ | below | not shown to differ | below; below |
| Coupling set at −0.50 | 729; 15 | +0.243 [+0.110, +0.335] better | +0.249 [+0.110, +0.337] better | +0.254 [+0.111, +0.333] better | +0.250 [+0.111, +0.341] better | +0.255 [+0.111, +0.342] better ‡ | +0.249 [+0.111, +0.341] better ‡ | below | not shown to differ | below; below |
| Coupling set at −0.25 | 825; 15 | +0.217 [+0.141, +0.568] better | +0.218 [+0.140, +0.543] better | +0.217 [+0.170, +0.612] better | +0.219 [+0.159, +0.604] better | +0.219 [+0.159, +0.610] better | +0.220 [+0.160, +0.607] better ‡ | below | not shown to differ (Default; Shared scale; Split at reference; Learned, from 0.5), above (Split everywhere; Learned, from 0.1) | below; below |
| Coupling set at 0 | 897; 15 | +0.273 [+0.153, +0.749] better | +0.274 [+0.154, +0.765] better | +0.287 [+0.163, +0.818] better | +0.293 [+0.170, +0.915] better | +0.293 [+0.171, +0.888] better | +0.293 [+0.171, +0.902] better | below | above | below; not shown to differ |
| Coupling set at +0.25 | 924; 15 | +0.548 [+0.287, +0.861] better | +0.558 [+0.271, +0.877] better | +0.575 [+0.312, +0.907] better | +0.595 [+0.320, +0.925] better | +0.584 [+0.313, +0.919] better ‡ | +0.591 [+0.334, +0.922] better | below | above | below; below |

*Source: `reading` old15.*

### 4.10 The hinge twin

180 data sets on the old bases, built with two straight lines that meet at the founder's copy number, to test the form "split at reference". They enter no main set and no choice of a build. Beside them the level −0.25 without an event.

| Landscape set | Units; bases | Default | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 | KARST against neutral | KARST against no change | alfak against neutral; no change |
|---|---|---|---|---|---|---|---|---|---|---|
| Level −0.25, without an event | 663; 25 | +0.234 [+0.145, +0.401] better | +0.232 [+0.144, +0.397] better | +0.230 [+0.152, +0.380] better | +0.246 [+0.169, +0.389] better | +0.247 [+0.169, +0.393] better | +0.244 [+0.163, +0.396] better ‡ | below | above | below; below |
| Hinge twin (holds no event data) | 357; 15 | +0.157 [+0.039, +0.315] better | +0.164 [+0.038, +0.322] better | +0.172 [+0.041, +0.335] better | +0.164 [+0.038, +0.321] better | +0.166 [+0.040, +0.317] better | +0.165 [+0.041, +0.317] better | below | not shown to differ | below; not shown to differ |

*Source: `cell` cpl_m0p25, `reading` event_free; `cell` cpl_hng, `reading` main.*

## 5. The forms against each other

First form minus second, nat per cell [95%], in the six main sets on the main list. "n.d.s." = no difference shown. ‡: the fit of one of the two forms, or of both, may depend on where it starts here; this holds for the same pairs and levels in the list below too.

| Pair | Own landscapes with a driver event | Coupling: strongest | Coupling set at −0.50 | Coupling set at −0.25 | Coupling set at 0 | Coupling set at +0.25 |
|---|---|---|---|---|---|---|
| Split at reference minus shared scale | +0.0041 [+0.0003, +0.0121] **higher** | +0.0027 [−0.0001, +0.0049] n.d.s. | +0.0016 [−0.0033, +0.0055] n.d.s. | +0.0043 [−0.0005, +0.0081] n.d.s. | +0.0065 [−0.0011, +0.0125] n.d.s. | +0.0292 [+0.0086, +0.0509] **higher** |
| Split everywhere minus shared scale | +0.0054 [+0.0004, +0.0147] **higher** | −0.0013 [−0.0045, −0.0004] **lower** | +0.0007 [−0.0005, +0.0029] n.d.s. | +0.0061 [+0.0000, +0.0127] **higher** | +0.0123 [+0.0045, +0.0287] **higher** | +0.0376 [+0.0289, +0.0601] **higher** |
| Learned, from 0.5 minus shared scale | +0.0037 [−0.0001, +0.0148] n.d.s. | +0.0018 [+0.0003, +0.0045] **higher** | +0.0028 [+0.0011, +0.0067] **higher** ‡ | +0.0083 [+0.0018, +0.0112] **higher** | +0.0106 [+0.0053, +0.0258] **higher** | +0.0288 [+0.0238, +0.0448] **higher** ‡ |
| Learned, from 0.1 minus shared scale | +0.0036 [+0.0020, +0.0112] **higher** | +0.0003 [−0.0013, +0.0043] n.d.s. ‡ | +0.0012 [+0.0001, +0.0046] **higher** ‡ | +0.0079 [+0.0026, +0.0126] **higher** ‡ | +0.0144 [+0.0056, +0.0266] **higher** | +0.0366 [+0.0279, +0.0631] **higher** |
| Split everywhere minus split at reference | +0.0000 [−0.0022, +0.0015] n.d.s. | −0.0028 [−0.0081, −0.0005] **lower** | +0.0004 [−0.0032, +0.0043] n.d.s. | +0.0003 [−0.0024, +0.0056] n.d.s. | +0.0065 [+0.0026, +0.0102] **higher** | +0.0141 [+0.0078, +0.0247] **higher** |
| Learned, from 0.5 minus split at reference | −0.0001 [−0.0017, +0.0044] n.d.s. | +0.0005 [−0.0005, +0.0030] n.d.s. | +0.0002 [−0.0018, +0.0049] n.d.s. ‡ | +0.0016 [−0.0021, +0.0045] n.d.s. | +0.0065 [+0.0028, +0.0121] **higher** | +0.0106 [+0.0029, +0.0212] **higher** ‡ |
| Learned, from 0.1 minus split at reference | −0.0004 [−0.0023, +0.0003] n.d.s. | +0.0001 [−0.0024, +0.0020] n.d.s. ‡ | +0.0003 [−0.0024, +0.0044] n.d.s. ‡ | +0.0018 [−0.0005, +0.0035] n.d.s. ‡ | +0.0065 [+0.0036, +0.0125] **higher** | +0.0154 [+0.0066, +0.0249] **higher** |
| Learned, from 0.5 minus split everywhere | +0.0011 [−0.0004, +0.0033] n.d.s. | +0.0041 [+0.0009, +0.0077] **higher** | +0.0013 [+0.0001, +0.0042] **higher** ‡ | +0.0013 [−0.0004, +0.0022] n.d.s. | −0.0002 [−0.0017, +0.0015] n.d.s. | −0.0037 [−0.0078, −0.0013] **lower** ‡ |
| Learned, from 0.1 minus split everywhere | +0.0000 [−0.0003, +0.0011] n.d.s. | +0.0027 [+0.0012, +0.0049] **higher** ‡ | +0.0011 [−0.0002, +0.0017] n.d.s. ‡ | +0.0009 [−0.0003, +0.0018] n.d.s. ‡ | +0.0006 [−0.0002, +0.0018] n.d.s. | −0.0003 [−0.0032, +0.0005] n.d.s. |
| Learned, from 0.1 minus learned, from 0.5 | −0.0001 [−0.0029, +0.0005] n.d.s. | −0.0006 [−0.0017, −0.0000] **lower** ‡ | −0.0004 [−0.0012, +0.0003] n.d.s. ‡ | −0.0000 [−0.0010, +0.0011] n.d.s. ‡ | +0.0001 [−0.0005, +0.0018] n.d.s. | +0.0030 [+0.0022, +0.0071] **higher** ‡ |

*Source: S `a4_pairs.tsv`, `reading` main; columns `D`, `D_low`, `D_high`, `sign`.*

**These are 10 pairs in 6 sets, 60 readings. If no pair differed anywhere, about 3 of them would show a sign by chance.** The table supports no sentence about alfak and none about a best form. Every difference is far below the 10% margin of question C. Signs that stand both on the ten new bases alone and on the fifteen old bases alone:

- strongest: Split everywhere minus split at reference (lower); Learned, from 0.5 minus split everywhere (higher)
- −0.25: Learned, from 0.5 minus shared scale (higher)
- +0.25: Split at reference minus shared scale (higher); Split everywhere minus shared scale (higher); Learned, from 0.5 minus shared scale (higher); Learned, from 0.1 minus shared scale (higher); Split everywhere minus split at reference (higher); Learned, from 0.1 minus split at reference (higher); Learned, from 0.1 minus learned, from 0.5 (higher)

*Source: S `a4_pairs.tsv`, `reading` new10 and old15, `sign`. The full tables by day and on the ten and the fifteen bases: appendix D.*

![Figure 5](fig_L2d_vs_alfak_Ver2/fig5_pairs.png)

*Figure 5. The ten pairs. ‡ as in the table. Source: as the table.*

## 6. Missing results

**Data sets on which an alfak build gives no usable landscape,** methods given the population's own rate:

| Landscapes | Data sets | alfak-dev: no usable landscape | alfak-main: no usable landscape |
|---|---:|---:|---:|
| Own landscapes with a driver event | 1,502 | 270 (18%) | 508 (34%) |
| Own, rate 5e-5, with and without event | 1,080 | 145 (13%) | 418 (39%) |
| Own, no event, three higher rates | 246 | 55 (22%) | 99 (40%) |
| Coupling: strongest | 540 | 166 (31%) | 257 (48%) |
| Coupling set at −0.50 | 540 | 110 (20%) | 208 (39%) |
| Coupling set at −0.25 | 540 | 94 (17%) | 197 (36%) |
| Coupling set at 0 | 540 | 76 (14%) | 173 (32%) |
| Coupling set at +0.25 | 540 | 60 (11%) | 148 (27%) |
| Hinge twin (beside −0.25) | 180 | 32 (18%) | 64 (36%) |

*Source: S `a4_alfak_nomap.tsv`, columns `n_datasets`, `n_without`; `arm` oracle or both; sums over the groups and rates of a row. Basis: all data sets of the frame. For the coupled landscapes old and new bases together.*

**Forecast units,** same rate. One unit = one data set at one day; only units with valid truth. This is another basis than the table above.

| Landscapes | Units with valid truth | All methods have a forecast | Missing for KARST and both alfak builds | Missing for both alfak builds only | Missing for alfak-main only | Missing for KARST only | Not on the main list |
|---|---:|---:|---:|---:|---:|---:|---:|
| Own landscapes with a driver event | 4,503 | 2,973 | 615 | 231 | 684 | 0 | 846 (18.8%) |
| rate 5e-5 | 3,228 | 1,986 | 0 | 435 | 807 | 0 | 1,242 (38.5%) |
| no event, smooth background | 339 | 165 | 93 | 33 | 48 | 0 | 174 (51.3%) |
| no event, patchy background | 399 | 276 | 21 | 24 | 78 | 0 | 81 (20.3%) |
| Coupling: strongest | 1,398 | 684 | 549 | 12 | 150 | 3 | 564 (40.3%) |
| Coupling set at −0.50 | 1,515 | 890 | 396 | 15 | 214 | 0 | 411 (27.1%) |
| Coupling set at −0.25 | 1,611 | 990 | 355 | 30 | 236 | 0 | 385 (23.9%) |
| Coupling set at 0 | 1,620 | 1,089 | 258 | 24 | 249 | 0 | 282 (17.4%) |
| Coupling set at +0.25 | 1,620 | 1,164 | 201 | 21 | 234 | 0 | 222 (13.7%) |
| Hinge twin (beside −0.25) | 540 | 306 | 165 | 18 | 51 | 0 | 183 (33.9%) |

*Source: S `a4_missing.tsv`, column `n_units` summed over `group`, `rate`, `cause`, by `category`; last column `a4_cells.tsv`, `n_valid_units`, `n_units`, `share_lost`. At the rate 5e-5 and on the smooth background alfak-main is the chosen build, so units that only it lacks are off the main list there; on the patchy background it was chosen for half of the bases.*

**The same by recorded cause:**

| Landscapes | Who has none | Fit failed | Fit failed for one, fit without a landscape for the other | Fit failed for one, start cell not on the landscape for the other | Start cell not on the landscape |
|---|---|---:|---:|---:|---:|
| Own landscapes with a driver event | all | 0 | 579 | 27 | 9 |
| Own landscapes with a driver event | both alfak builds | 231 | 0 | 0 | 0 |
| Own landscapes with a driver event | alfak-main only | 684 | 0 | 0 | 0 |
| rate 5e-5 | both alfak builds | 435 | 0 | 0 | 0 |
| rate 5e-5 | alfak-main only | 807 | 0 | 0 | 0 |
| no event, smooth background | all | 0 | 93 | 0 | 0 |
| no event, smooth background | both alfak builds | 33 | 0 | 0 | 0 |
| no event, smooth background | alfak-main only | 48 | 0 | 0 | 0 |
| no event, patchy background | all | 0 | 15 | 6 | 0 |
| no event, patchy background | both alfak builds | 24 | 0 | 0 | 0 |
| no event, patchy background | alfak-main only | 78 | 0 | 0 | 0 |
| Coupling: strongest | all | 109 | 250 | 128 | 62 |
| Coupling: strongest | both alfak builds | 12 | 0 | 0 | 0 |
| Coupling: strongest | alfak-main only | 129 | 0 | 0 | 21 |
| Coupling: strongest | KARST only | 3 | 0 | 0 | 0 |
| Coupling set at −0.50 | all | 25 | 238 | 80 | 53 |
| Coupling set at −0.50 | both alfak builds | 15 | 0 | 0 | 0 |
| Coupling set at −0.50 | alfak-main only | 202 | 0 | 0 | 12 |
| Coupling set at −0.25 | all | 25 | 218 | 88 | 24 |
| Coupling set at −0.25 | both alfak builds | 30 | 0 | 0 | 0 |
| Coupling set at −0.25 | alfak-main only | 224 | 0 | 0 | 12 |
| Coupling set at 0 | all | 15 | 186 | 48 | 9 |
| Coupling set at 0 | both alfak builds | 24 | 0 | 0 | 0 |
| Coupling set at 0 | alfak-main only | 246 | 0 | 0 | 3 |
| Coupling set at +0.25 | all | 0 | 159 | 30 | 12 |
| Coupling set at +0.25 | both alfak builds | 21 | 0 | 0 | 0 |
| Coupling set at +0.25 | alfak-main only | 234 | 0 | 0 | 0 |
| Hinge twin (beside −0.25) | all | 21 | 54 | 57 | 33 |
| Hinge twin (beside −0.25) | both alfak builds | 18 | 0 | 0 | 0 |
| Hinge twin (beside −0.25) | alfak-main only | 48 | 0 | 0 | 3 |

*Source: S `a4_missing.tsv`, columns `category`, `cause`, `n_units`.*

- **Every one of the five forms has a forecast wherever the default has one.** The share without a form is 0 in every cell. *(S `a4_cells.tsv`, `share_no_form`)*
- **Why alfak gives no landscape** (15 old bases of the coupled landscapes, 1,940 data sets; the 40 data sets of the timing batch are not in these counts): alfak-main: no karyotype with enough cells (10 counts) on 349 data sets, its own error "non-numeric matrix extent" on 275, a colinear matrix on 46, "subscript out of bounds" on 38, a missing value on 3. alfak-dev: 349 and a colinear matrix on 37. *(`count_sources/old_l2d_a4c_fit_errors__*.tsv`, `arm` oracle, columns `cause`, `message`, `n`. Folder: section 11.)*
- **The same on the ten new bases** (900 data sets): alfak-main: no karyotype with enough cells on 141, "non-numeric matrix extent" on 164, a colinear matrix on 11, "subscript out of bounds" on 18, a missing value on 1. alfak-dev: 141 and a colinear matrix on 11. *(`count_sources/new_l2d_a4n_fit_errors__*.tsv`, tables of the first and the main part added, `arm` oracle, `n`.)*
- alfak-main asks for more than 10 cells per karyotype, alfak-dev and KARST for 10 or more. *(The amendment, 3.13.)*

## 7. How the intervals were made

Whole bases are drawn with replacement, 10,000 times; the median is taken anew each time, and the interval is the middle 99% or 95%. All members of a cell, the difference and the possible gain share the same draws. Every main word was read again with 200,000 draws: all 66 stay the same (36 against alfak, 30 against the default). 24 words of question C have an interval end within 0.005 of 0 or of the margin; none of them changes. An interval over few bases can jump; 8 bases is a floor, not a guarantee of 1%. *(S `a4_cells.tsv`, `word_200k`, `depends_on_draw`; `log/L2D_A4_4.2.md`, "Near bounds"; the amendment, 2.1, 2.2.)*

## 8. Checks

| Check | Result | Source |
|---|---|---|
| Scores that were stored before came out again | 123,948 of 123,948 | S `checks.txt`, item S; `a4_items.tsv` |
| Pairs of fits with the same rate and map have the same forecast | 277 of 277 | S `checks.txt`, item D |
| The coupling study's 20 rows of question C came out again | 20 rows, 0 differing fields | S `checks.txt`; `a4_stagec_again.tsv` (empty) |
| Final failures of a fit or forecast, any member | 0 of 5,760 rows (coupled), 0 of 4,576 (own) | S `a4_failshare.tsv`, `n_final`, `n_rows` |
| Rows with a recorded engine error | 6 of 4,576 for the neutral and for the true-landscape forecast on the own landscapes; 0 for every method | S `a4_failshare.tsv`, `n_engine_error` |
| Re-computation by other code | no difference in any score, difference, interval, word, line or answer; three points beside, all settled (below) | `log/L2D_A4_4.2.md` |

- **What the re-computation found: three points beside.**
  1. The start-check mark on 10 rows that stand beside. It is settled by the approved text (appendix C).
  2. The largest deviation in the check of stored scores (own landscapes; alfak-main, alfak-dev and the true-landscape forecast) also came out differently at first, because the re-computation took the largest over all columns. The rule you approved on 2026-12-17 does not judge the ratio column and exempts ties in the column that says who wins by the Wasserstein distance; without these columns the re-computation gives the stored values for all six members of the own landscapes. *(S `a4_items.tsv`, `max_abs`; `log/L2D_A4_4.2.md`, D4; the rule: `KL1F$item_s_params` in `R/kn_l1e_fc_lib.R`, "option A", columns `ratio` and `win_wasserstein`, statement of the main session.)*
  3. At two places its own first pass had left out a written rule; with the rule there is no difference. *(`log/L2D_A4_4.2.md`, D2, D3.)*
- **What it could not recompute:** the row on the 142 data sets and how often alfak succeeded on them; the planned and equal counts and the pass column of the check on stored scores; the counts of guard refusals and of all engine errors, and the stop columns; the columns that say whether a check is open; the scorer's own bookkeeping (manifest, `checks.txt`, unit records, unit table). The texts of the answers were compared by their fields, not word for word.
- **The first score job stopped** at a wrong input file named by the main session (truth cells without forecast days). No score had been made. The second job used package E's file, as stages 4 and 6 had. *(Statement of the main session, 2026-12-24.)*

## 9. What had been seen before, and which rules are new

- On the coupled landscapes, 15 old bases, the forecasts of the default and of four forms (all but shared scale) had been scored before. The coupling report shows them there form against default, and on a scale from "no change" to the forecast from the true landscape. On the own landscapes the forecasts of the default and split at reference had been seen on all data sets, and those of split everywhere and the two learned forms on a part of them (the pilot), with their place against neutral and the true landscape. **No comparison of a form with alfak had been seen in this line.**
- **Default KARST against alfak on the own landscapes:** nobody in this line had opened such a comparison. It exists in package E's records, and another line of the study makes one, whose files this line does not open. The memory index in the main session's context holds one line on an older simulation study that compared the two (statement of the main session, 2026-12-23).
- The ten new bases are the only data on which no form had been seen. The rules of the amendment, not the data of the new bases, were written knowing the earlier results.
- **Older than the forms' forecasts:** the words better, worse and no difference, the 10% margin, the way of drawing bases, the choice of the alfak build. **New in the amendment:** the possible gain against alfak, the 99% intervals, the split of the open words, the six main sets and their pooling, the overall answer, the list of units, the rule for the mark ‡, the count check of the new bases.

*Source: the amendment, 3.15; what the coupling report shows: `report/REP_L2d_coupling_Ver6.md`, 8.1 and 8.6 ("Position").*

## 10. Limits

1. **The own landscapes hold only data on which default KARST gave a fit.** 142 were left out; the direction is towards KARST in A and B. The coupled landscapes have no such filter.
2. **Only units with a forecast from all sides are compared.** The second version (4.2) shows whether leaving units out matters, not by how much a method fails: "no change" can score close to a real forecast.
3. **A level is a set of landscapes here, not a coupling value.** The coupling that the populations realised was measured on the 15 old bases only: −0.593, −0.537, −0.314, −0.152, +0.054 from the strongest level to +0.25. Section 1 of the amendment expected it on 25; no such measurement was found. With the chromosome event three levels came out nearly the same. No answer here rests on a coupling value, and nothing is said about a trend along the levels. The counts at the strongest level on 25 bases that the amendment (2.12) wanted beside (bases and one-sided units) are not in the score tables and are not given here. *(`report/REP_L2d_coupling_Ver6.md`, first page.)*
4. **Most of the coupled bases come from KARST's simulator only** (20 of 25). alfak's alone has 5 and gives no word.
5. **One rate on the coupled landscapes** (4.9e-4). On the own landscapes one base has one rate, so single rates rest on 7 or 8 bases.
6. **The forecast engine is the same for all,** and it is not KARST's simulator. The forecast from the true landscape is therefore a reference, not a true ceiling.
7. **The neutral forecast knows the true mean fitness at the start.** No method is given it.
8. **The build is chosen once per landscape set and half,** not per level, rate or day. It can be the worse one in one place; both stand in 4.8.
9. **Many readings, no correction in sections 3 to 5.** The bases of the old sets have been used in development before.
10. **Development simulations.** The coupled landscapes are built on assumptions of ours; which of them holds for cells is not known.

## 11. Files and compute

**S** = `results_local/l2d_a4_recompute/input/score_s2/` (score label s2; 18 files, each sha256 checked against `log/L2D_A4_4.1_score_s2_sha256.txt`, 353ba52a). Figures: `report/fig_L2d_vs_alfak_Ver2/`, PDF and PNG, made by `R/kn_l2d_a4_report_fig_Ver2.R` from S. Tables and numbers in the text: `R/kn_l2d_a4_report_tab_Ver2.R` with `results_local/l2d_a4_report/REP_template_Ver3.md`. **Counts of runs without a forecast and alfak's causes:** `results_local/l2d_a4_report/count_sources/` (list `log/L2D_A4_4.4_count_sources_sha256.txt`).

| Stage | Jobs | Tasks | CPU-hours used | Expected | Upper |
|---|---:|---:|---:|---:|---:|
| Own landscapes | 26 | 39,594 | 912.6 | 966 | 1,463 |
| Coupled landscapes, 1,980 data sets | 66 | 39,835 | 3,114.7 | 2,890 | 5,348 |
| Ten new base landscapes | 83 | 35,158 | 1,913.9 | 2,041 | 3,533 |
| Scores (re-computation ran on the Mac) | 2 | 2 | 0.1 | 10 | 20 |
| **All** | 177 | 114,589 | **5,941.2** | 5,907 | 10,364 |

*Used: `log/L2D_hpc_actual.md`, job lines `kn2_l2d_a4o_*`, `kn2_l2d_a4c_*`, `kn2_l2d_a4n_*`: 178 lines, 177 jobs, each job once; the two score jobs are taken out of the first row. Expected and upper: the amendment, 7.2. 3 single helper jobs failed and were run again: a4n_tables 25868827, a4c_units_rows 25932157, a4o_score 25933411; no array task failed. You lifted the cost stop on 2026-12-24 (statement of the main session).*

## 12. What you decide at the gate

This report recommends no form.

1. **Which forms stay.** In forecasts no form differs from the default by more than 10% of the possible gain in any of the six sets (2.4). In 15 of the 30 readings the interval lies on one side of 0, but the differences are small: at most +2.7% of the possible gain. That does not say that the fits are alike; the earlier reports hold what the forms do to the fits.
2. **Whether and with which words the overall answer may be used, and for which landscapes.** The rules ask that the place against neutral goes with it. The points it depends on are on the first page: the strongest coupling, the rate given to the methods, day 70, the data without an alfak landscape, the 142.
3. **Whether more seeds are worth it.** No main word is open. Everything that is open beside, in questions A and B, stands in the table under this list.
4. **Whether anything goes to a confirmation on unseen data.**

**Every reading of questions A and B whose word is not "better".** Where several readings of a set have the same word for the same members, they share a row.

| Landscapes | Word | Members | Readings (number of bases) |
|---|---|---|---|
| Coupling: strongest | ahead, size open | all six | day 26 (25); default rate 5e-5 (25); with an event (21); ten new bases (10); second version (25) |
| Coupling: strongest | ahead, size open | Split everywhere | without an event (25) |
| Coupling set at 0 | ahead, size open | all six | day 70 (25) |
| Coupling: strongest | not decided | all six | day 70 (25) |
| Coupling set at −0.50 | not decided | all six | day 70 (25) |
| Coupling set at −0.25 | not decided | all six | day 70 (25) |
| Coupling set at +0.25 | not decided | Default; Shared scale | day 70 (25) |
| Own landscapes, no event, smooth background | not decided | all six | second version (11) |
| Own landscapes, no event, patchy background | not decided | all six | day 70 (12); KARST's simulator alone (12) |
| Own landscapes, event on a chromosome | not decided | all six | day 70 (21) |
| Own landscapes, event in a certain context | not decided | Shared scale | day 70 (22) |
| Hinge twin (beside −0.25) | not decided | all six | day 70 (15); KARST's simulator alone (15) |
| Own landscapes with a driver event | no word (fewer than 8 bases) | all six | alfak's simulator alone (7) |
| Coupling: strongest | no word (fewer than 8 bases) | all six | alfak's simulator alone (5) |
| Coupling set at −0.50 | no word (fewer than 8 bases) | all six | alfak's simulator alone (5) |
| Coupling set at −0.25 | no word (fewer than 8 bases) | all six | alfak's simulator alone (5) |
| Coupling set at 0 | no word (fewer than 8 bases) | all six | alfak's simulator alone (5) |
| Coupling set at +0.25 | no word (fewer than 8 bases) | all six | alfak's simulator alone (5) |
| Own landscapes, rate 1.1e-4 | no word (fewer than 8 bases) | all six | alfak's simulator alone (3) |
| Own landscapes, rate 4.9e-4 | no word (fewer than 8 bases) | all six | all days together (7); day 11 (7); day 26 (7); day 70 (7); default rate 5e-5 (7); KARST's simulator alone (7); alfak's simulator alone (2); against alfak-dev (7); against alfak-main (7); second version (7) |
| Own landscapes, rate 2.2e-3 | no word (fewer than 8 bases) | all six | alfak's simulator alone (2) |
| Own landscapes, no event, smooth background | no word (fewer than 8 bases) | all six | all days together (7); day 11 (7); day 26 (7); day 70 (7); default rate 5e-5 (7); KARST's simulator alone (7); alfak's simulator alone (2); against alfak-main (7) |
| Own landscapes, no event, patchy background | no word (fewer than 8 bases) | all six | alfak's simulator alone (4) |
| Own landscapes, event on scattered single karyotypes | no word (fewer than 8 bases) | all six | alfak's simulator alone (7) |
| Own landscapes, event on a chromosome | no word (fewer than 8 bases) | all six | alfak's simulator alone (6) |
| Own landscapes, event in a certain context | no word (fewer than 8 bases) | all six | alfak's simulator alone (7) |
| Hinge twin (beside −0.25) | no word (fewer than 8 bases) | all six | alfak's simulator alone (5) |

‡ (the fit of this form may depend on where it starts here) holds inside these "all six" rows: learned from 0.1 in the three rows of the strongest coupling; both learned forms in the two rows of −0.50; learned from 0.1 in the two rows of −0.25; learned from 0.5 in the row of +0.25 on alfak's simulator alone. No other row holds a marked form at a marked level.

*Source: S `a4_cells.tsv`, `question` A and B, all rows with `word` other than better; columns `cell`, `reading`, `list`, `form`, `n_base`. The mark: the amendment, 2.9.*

## Appendix A. Codes

| Plain name | Code in the tables |
|---|---|
| Default; shared scale; split at reference; split everywhere; learned, from 0.5; learned, from 0.1 | `K0` (`U0`); `U1`; `U2`; `U3`; `U4a`; `U4b` |
| alfak-main; alfak-dev; the chosen build | `Am`; `Ad`; `Astar` (`A*`) |
| Neutral; "no change"; from the true landscape | `N`; `P`; `T` |
| Own landscapes with a driver event | `own_pool3` = groups `iso` (event on scattered single karyotypes), `chr` (on a chromosome), `ctx` (in a certain context) at the three higher rates |
| Rates 1.1e-4; 4.9e-4; 2.2e-3; 5e-5 | `lit1`; `lit2`; `lit3`; `r1` (cells `own_lit1` and so on) |
| No event, smooth background; patchy background | `own_bg-G`; `own_bg-MG` |
| Coupling strongest; −0.50; −0.25; 0; +0.25; hinge twin | `cpl_str`; `cpl_m0p50`; `cpl_m0p25`; `cpl_p0p00`; `cpl_p0p25`; `cpl_hng` |
| Questions A, B, C | `question` A (default minus alfak), B (form minus alfak), C (form minus default) |
| Difference; possible gain; 10% of it; % of it | `D`; `gamma`; `margin`; `pct` (each with `_low`, `_high`) |
| The population's own rate is given; 5e-5 is given | arm `oracle` (readings `main` and all others); `default_arm` |
| Main list; second version; the coupling study's own list | `list` main; second; fc53 |

## Appendix B. Question C in the other readings

Form minus default, nat per cell [95%]; a word other than "no difference" is in italics. *Source: S `a4_cells.tsv`, `question` C; columns `D`, `D_low`, `D_high`, `margin`, `word`, `n_units`, `n_base`.*

**Default rate 5e-5** (`default_arm`)

| Landscape set | Units; bases | 10% of the possible gain | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 |
|---|---|---|---|---|---|---|---|
| Own landscapes with a driver event | 3,657; 23 | 0.140 | −0.0068 [−0.0156, +0.0016] | +0.0045 [−0.0004, +0.0161] | +0.0011 [−0.0012, +0.0197] | +0.0041 [+0.0012, +0.0169] | +0.0048 [−0.0017, +0.0195] |
| Coupling: strongest | 834; 25 | 0.069 | −0.0017 [−0.0035, −0.0006] | +0.0004 [−0.0012, +0.0019] | −0.0028 [−0.0065, −0.0012] | −0.0006 [−0.0021, +0.0002] | −0.0006 [−0.0030, +0.0005] ‡ |
| Coupling set at −0.50 | 1,104; 25 | 0.104 | −0.0019 [−0.0058, −0.0009] | +0.0002 [−0.0014, +0.0039] | −0.0000 [−0.0023, +0.0022] | +0.0006 [−0.0003, +0.0030] ‡ | +0.0005 [−0.0019, +0.0042] ‡ |
| Coupling set at −0.25 | 1,226; 25 | 0.123 | −0.0019 [−0.0036, −0.0008] | +0.0055 [+0.0022, +0.0081] | +0.0052 [+0.0016, +0.0094] | +0.0054 [+0.0035, +0.0095] | +0.0058 [+0.0021, +0.0109] ‡ |
| Coupling set at 0 | 1,338; 25 | 0.145 | −0.0017 [−0.0038, −0.0003] | +0.0015 [−0.0013, +0.0107] | +0.0109 [+0.0026, +0.0143] | +0.0122 [+0.0024, +0.0189] | +0.0124 [+0.0009, +0.0169] |
| Coupling set at +0.25 | 1,398; 25 | 0.166 | −0.0023 [−0.0053, +0.0009] | +0.0140 [+0.0078, +0.0453] | +0.0268 [+0.0213, +0.0467] | +0.0288 [+0.0204, +0.0439] ‡ | +0.0291 [+0.0197, +0.0434] |

**Second version** (`list` second)

| Landscape set | Units; bases | 10% of the possible gain | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 |
|---|---|---|---|---|---|---|---|
| Own landscapes with a driver event | 4,503; 23 | 0.128 | −0.0066 [−0.0181, −0.0023] | −0.0002 [−0.0056, +0.0012] | −0.0018 [−0.0034, +0.0027] | −0.0009 [−0.0041, +0.0007] | −0.0009 [−0.0041, +0.0008] |
| Coupling: strongest | 1,398; 25 | 0.053 | −0.0020 [−0.0054, −0.0007] | −0.0011 [−0.0021, +0.0001] | −0.0024 [−0.0069, −0.0010] | −0.0003 [−0.0018, +0.0003] | −0.0011 [−0.0031, −0.0004] ‡ |
| Coupling set at −0.50 | 1,515; 25 | 0.089 | −0.0010 [−0.0041, −0.0001] | −0.0001 [−0.0034, +0.0013] | −0.0005 [−0.0030, +0.0009] | +0.0004 [−0.0004, +0.0018] ‡ | −0.0004 [−0.0013, +0.0011] ‡ |
| Coupling set at −0.25 | 1,611; 25 | 0.105 | −0.0012 [−0.0028, +0.0006] | +0.0009 [−0.0013, +0.0044] | +0.0036 [−0.0011, +0.0077] | +0.0042 [+0.0015, +0.0063] | +0.0043 [+0.0001, +0.0071] ‡ |
| Coupling set at 0 | 1,620; 25 | 0.132 | −0.0009 [−0.0027, +0.0016] | +0.0033 [+0.0005, +0.0071] | +0.0083 [+0.0052, +0.0182] | +0.0076 [+0.0035, +0.0172] | +0.0105 [+0.0031, +0.0183] |
| Coupling set at +0.25 | 1,620; 25 | 0.149 | +0.0022 [−0.0099, +0.0077] | +0.0229 [+0.0113, +0.0356] | +0.0317 [+0.0260, +0.0494] | +0.0284 [+0.0200, +0.0343] ‡ | +0.0341 [+0.0235, +0.0472] |

**On the coupling study's own list of units** (form, default and true landscape have a forecast; `list` fc53)

| Landscape set | Units; bases | 10% of the possible gain | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 |
|---|---|---|---|---|---|---|---|
| Own landscapes with a driver event | 3,888; 23 | 0.134 | −0.0074 [−0.0184, −0.0035] | −0.0003 [−0.0081, +0.0020] | −0.0020 [−0.0060, +0.0027] | −0.0011 [−0.0067, +0.0011] | −0.0010 [−0.0049, +0.0012] |
| Coupling: strongest | 846; 25 | 0.059 | −0.0025 [−0.0080, −0.0013] | −0.0016 [−0.0045, +0.0003] | −0.0049 [−0.0101, −0.0019] | −0.0006 [−0.0029, +0.0006] | −0.0022 [−0.0040, −0.0006] ‡ |
| Coupling set at −0.50 | 1,119; 25 | 0.090 | −0.0015 [−0.0060, −0.0003] | −0.0002 [−0.0041, +0.0019] | −0.0008 [−0.0037, +0.0015] | +0.0007 [−0.0006, +0.0028] ‡ | −0.0005 [−0.0015, +0.0017] ‡ |
| Coupling set at −0.25 | 1,256; 25 | 0.109 | −0.0016 [−0.0035, +0.0010] | +0.0015 [−0.0021, +0.0064] | +0.0042 [−0.0017, +0.0106] | +0.0057 [+0.0017, +0.0096] | +0.0052 [+0.0002, +0.0098] ‡ |
| Coupling set at 0 | 1,362; 25 | 0.120 | −0.0012 [−0.0040, +0.0021] | +0.0037 [+0.0007, +0.0103] | +0.0093 [+0.0065, +0.0204] | +0.0092 [+0.0049, +0.0204] | +0.0118 [+0.0043, +0.0203] |
| Coupling set at +0.25 | 1,419; 25 | 0.148 | +0.0028 [−0.0111, +0.0077] | +0.0238 [+0.0120, +0.0474] | +0.0333 [+0.0312, +0.0563] | +0.0305 [+0.0245, +0.0412] ‡ | +0.0383 [+0.0282, +0.0556] |

**Without an event** (`event_free`)

| Landscape set | Units; bases | 10% of the possible gain | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 |
|---|---|---|---|---|---|---|---|
| Coupling: strongest | 519; 25 | 0.063 | −0.0039 [−0.0097, −0.0022] | −0.0012 [−0.0050, −0.0004] | −0.0067 [−0.0127, −0.0037] | −0.0013 [−0.0038, −0.0003] | −0.0030 [−0.0052, −0.0007] ‡ |
| Coupling set at −0.50 | 600; 25 | 0.086 | −0.0018 [−0.0067, +0.0001] | −0.0016 [−0.0052, +0.0056] | −0.0030 [−0.0098, +0.0027] | +0.0007 [−0.0011, +0.0046] ‡ | −0.0004 [−0.0043, +0.0030] ‡ |
| Coupling set at −0.25 | 663; 25 | 0.110 | −0.0015 [−0.0050, −0.0003] | +0.0021 [−0.0034, +0.0067] | +0.0027 [−0.0034, +0.0157] | +0.0066 [−0.0003, +0.0130] | +0.0052 [−0.0006, +0.0140] ‡ |
| Coupling set at 0 | 702; 25 | 0.123 | +0.0008 [−0.0039, +0.0091] | +0.0076 [+0.0000, +0.0188] | +0.0203 [+0.0128, +0.0343] | +0.0200 [+0.0089, +0.0284] | +0.0207 [+0.0119, +0.0250] |
| Coupling set at +0.25 | 702; 25 | 0.130 | +0.0028 [−0.0009, +0.0125] | +0.0441 [+0.0127, +0.0676] | +0.0450 [+0.0238, +0.0668] | +0.0446 [+0.0241, +0.0606] ‡ | +0.0446 [+0.0241, +0.0616] |

**With an event** (`event_with`)

| Landscape set | Units; bases | 10% of the possible gain | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 |
|---|---|---|---|---|---|---|---|
| Coupling: strongest | 315; 21 | 0.052 | −0.0011 [−0.0022, −0.0000] | −0.0001 [−0.0023, +0.0012] | −0.0015 [−0.0046, −0.0006] | −0.0001 [−0.0020, +0.0008] | −0.0006 [−0.0019, −0.0000] ‡ |
| Coupling set at −0.50 | 504; 23 | 0.083 | −0.0016 [−0.0029, +0.0003] | −0.0005 [−0.0062, +0.0016] | −0.0013 [−0.0034, +0.0007] | −0.0010 [−0.0036, +0.0019] ‡ | −0.0013 [−0.0041, +0.0017] ‡ |
| Coupling set at −0.25 | 563; 25 | 0.074 | +0.0003 [−0.0015, +0.0024] | +0.0052 [+0.0002, +0.0076] | +0.0028 [−0.0023, +0.0081] | +0.0027 [−0.0027, +0.0070] | +0.0028 [−0.0014, +0.0086] ‡ |
| Coupling set at 0 | 636; 25 | 0.108 | −0.0026 [−0.0045, +0.0002] | +0.0010 [−0.0055, +0.0063] | +0.0059 [−0.0023, +0.0079] | +0.0037 [−0.0003, +0.0073] | +0.0037 [−0.0011, +0.0088] |
| Coupling set at +0.25 | 696; 25 | 0.125 | +0.0011 [−0.0025, +0.0057] | +0.0143 [+0.0017, +0.0391] | +0.0306 [+0.0172, +0.0496] | +0.0259 [+0.0134, +0.0408] ‡ | +0.0300 [+0.0142, +0.0525] |

**Ten new bases** (`new10`)

| Landscape set | Units; bases | 10% of the possible gain | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 |
|---|---|---|---|---|---|---|---|
| Coupling: strongest | 303; 10 | 0.060 | −0.0040 [−0.0094, −0.0003] | −0.0011 [−0.0044, +0.0012] | −0.0081 [−0.0207, −0.0008] | −0.0034 [−0.0058, −0.0003] | −0.0053 [−0.0095, −0.0009] ‡ |
| Coupling set at −0.50 | 375; 10 | 0.077 | −0.0013 [−0.0064, +0.0019] | +0.0009 [−0.0101, +0.0077] | −0.0003 [−0.0055, +0.0092] | +0.0014 [−0.0020, +0.0089] ‡ | +0.0016 [−0.0015, +0.0106] ‡ |
| Coupling set at −0.25 | 401; 10 | 0.094 | −0.0030 [−0.0041, −0.0009] | +0.0013 [−0.0043, +0.0036] | +0.0040 [−0.0034, +0.0124] | +0.0051 [−0.0020, +0.0130] | +0.0053 [−0.0025, +0.0110] ‡ |
| Coupling set at 0 | 441; 10 | 0.117 | −0.0026 [−0.0098, +0.0036] | +0.0020 [−0.0021, +0.0064] | +0.0076 [−0.0024, +0.0120] | +0.0051 [−0.0034, +0.0128] | +0.0089 [−0.0021, +0.0131] |
| Coupling set at +0.25 | 474; 10 | 0.135 | +0.0016 [−0.0111, +0.0091] | +0.0227 [+0.0092, +0.0661] | +0.0432 [+0.0276, +0.1073] | +0.0366 [+0.0295, +0.1045] ‡ | +0.0424 [+0.0274, +0.1075] |

**Fifteen old bases** (`old15`)

| Landscape set | Units; bases | 10% of the possible gain | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 |
|---|---|---|---|---|---|---|---|
| Coupling: strongest | 531; 15 | 0.061 | −0.0024 [−0.0088, −0.0009] | −0.0021 [−0.0046, +0.0003] | −0.0049 [−0.0073, −0.0028] | −0.0000 [−0.0022, +0.0007] | −0.0013 [−0.0036, −0.0006] ‡ |
| Coupling set at −0.50 | 729; 15 | 0.100 | −0.0023 [−0.0053, −0.0002] | −0.0011 [−0.0047, +0.0019] | −0.0029 [−0.0049, +0.0019] | +0.0005 [−0.0018, +0.0071] ‡ | −0.0015 [−0.0026, +0.0019] ‡ |
| Coupling set at −0.25 | 825; 15 | 0.111 | +0.0002 [−0.0022, +0.0022] | +0.0058 [−0.0021, +0.0267] | +0.0046 [−0.0011, +0.0128] | +0.0057 [+0.0028, +0.0103] | +0.0063 [+0.0035, +0.0128] ‡ |
| Coupling set at 0 | 897; 15 | 0.128 | +0.0008 [−0.0012, +0.0031] | +0.0098 [+0.0020, +0.0169] | +0.0204 [+0.0065, +0.0436] | +0.0204 [+0.0051, +0.0434] | +0.0203 [+0.0026, +0.0466] |
| Coupling set at +0.25 | 924; 15 | 0.148 | +0.0029 [−0.0160, +0.0098] | +0.0274 [+0.0113, +0.0511] | +0.0333 [+0.0276, +0.0641] | +0.0262 [+0.0148, +0.0360] ‡ | +0.0383 [+0.0278, +0.0613] |

**Day 70** (`day70`)

| Landscape set | Units; bases | 10% of the possible gain | Shared scale | Split at reference | Split everywhere | Learned, from 0.5 | Learned, from 0.1 |
|---|---|---|---|---|---|---|---|
| Own landscapes with a driver event | 1,219; 23 | 0.180 | −0.0200 [−0.0505, −0.0013] | −0.0002 [−0.0138, +0.0051] | −0.0001 [−0.0109, +0.0027] | −0.0016 [−0.0105, +0.0036] | −0.0028 [−0.0073, +0.0009] |
| Coupling: strongest | 271; 25 | 0.000 | +0.0000 [−0.0000, +0.0000] *not decided* | +0.0000 [−0.0000, +0.0000] *not decided* | +0.0000 [−0.0000, +0.0000] *not decided* | +0.0000 [−0.0000, +0.0000] *not decided* | +0.0000 [−0.0000, +0.0000] *not decided* ‡ |
| Coupling set at −0.50 | 362; 25 | 0.006 | −0.0000 [−0.0010, +0.0000] | +0.0000 [+0.0000, +0.0013] | +0.0000 [−0.0001, +0.0015] | +0.0001 [+0.0000, +0.0010] ‡ | +0.0000 [−0.0001, +0.0006] ‡ |
| Coupling set at −0.25 | 407; 25 | 0.009 | −0.0009 [−0.0033, +0.0000] | +0.0000 [−0.0000, +0.0041] | +0.0001 [−0.0000, +0.0023] | +0.0000 [−0.0000, +0.0023] | +0.0000 [−0.0000, +0.0043] ‡ |
| Coupling set at 0 | 446; 25 | 0.037 | +0.0004 [−0.0001, +0.0056] | +0.0011 [−0.0000, +0.0183] | +0.0055 [+0.0000, +0.0461] *ahead, size open* | +0.0036 [−0.0000, +0.0351] | +0.0067 [−0.0000, +0.0461] *not decided* |
| Coupling set at +0.25 | 466; 25 | 0.118 | +0.0040 [−0.0149, +0.0087] | +0.0584 [+0.0108, +0.0945] | +0.0785 [+0.0325, +0.0970] | +0.0632 [+0.0106, +0.0851] ‡ | +0.0775 [+0.0342, +0.0975] |

Beyond these tables a word other than "no difference" is found only on alfak's simulator alone in cells with fewer than 6 bases ("not read"), on the smooth background at day 70 (split everywhere: "behind, size open", 7 bases), and on the hinge twin at day 70 ("not decided", all forms).

## Appendix C. Notes on the tables

- **The mark ‡.** The amendment (2.9) marks a level that missed the start check on old or new bases. Learned from 0.5: −0.50 (old), +0.25 (old and new). Learned from 0.1: strongest (new), −0.50 (new), −0.25 (old and new). The column `dagger` of the score table marks a place only if the miss was on bases that are in the reading. This report follows 2.9 and marks the level in every reading. So it also marks, against the stored column, learned from 0.1 at the strongest level and −0.50 in "fifteen old bases" and "alfak's simulator alone", and learned from 0.5 at −0.50 in "ten new bases" (10 rows, questions B and C). No word changes. *(S `a4_cells.tsv`, `dagger`; `log/L2D_A4_4.2.md`, D1.)*
- **The other yardstick.** If the 10% margin is taken from the possible gain over the default instead of over alfak, all 36 main words of A and B are "better" too. *(S `a4_cells.tsv`, `word_margin_T_minus_K0`.)*
- **At 95%** all 36 main words of A and B are "better" as well. *(`word95`)*

**The choice of the build**

| Landscapes | Rate given | Fold | Bases judged | Build | Other fold: median of alfak-dev minus alfak-main | Other fold: bases; units |
|---|---|---|---|---|---|---|
| Own, with a driver event | own | 1 | 12 | alfak-dev | +0.0003 | 11; 1,179 |
| Own, with a driver event | own | 2 | 11 | alfak-dev | +0.1593 | 12; 1,794 |
| Own, with a driver event | 5e-5 | 1 | 12 | alfak-dev | +0.1392 | 11; 1,179 |
| Own, with a driver event | 5e-5 | 2 | 11 | alfak-dev | +0.2351 | 12; 1,794 |
| Own, rate 5e-5 | 5e-5 (own) | 1 | 15 | alfak-main | −0.1298 | 15; 999 |
| Own, rate 5e-5 | 5e-5 (own) | 2 | 15 | alfak-main | −0.0510 | 15; 987 |
| Own, no event, smooth background | own | 1 | 6 | alfak-main | −0.4681 | 3; 57 |
| Own, no event, smooth background | own | 2 | 5 | alfak-main | −0.0648 | 4; 108 |
| Own, no event, smooth background | 5e-5 | 1 | 6 | alfak-main | −0.4055 | 3; 57 |
| Own, no event, smooth background | 5e-5 | 2 | 5 | alfak-main | −0.0493 | 4; 108 |
| Own, no event, patchy background | own | 1 | 6 | alfak-main | −0.0364 | 6; 111 |
| Own, no event, patchy background | own | 2 | 6 | alfak-dev | +0.0968 | 6; 165 |
| Own, no event, patchy background | 5e-5 | 1 | 6 | alfak-main | −0.0054 | 6; 111 |
| Own, no event, patchy background | 5e-5 | 2 | 6 | alfak-dev | +0.0964 | 6; 165 |
| Coupled landscapes, all levels | own | 1 | 13 | alfak-dev | +0.1121 | 12; 2,324 |
| Coupled landscapes, all levels | own | 2 | 12 | alfak-dev | +0.0898 | 13; 2,496 |
| Coupled landscapes, all levels | 5e-5 | 1 | 13 | alfak-dev | +0.1403 | 12; 2,324 |
| Coupled landscapes, all levels | 5e-5 | 2 | 12 | alfak-dev | +0.1277 | 13; 2,496 |

*Above 0: alfak-dev is chosen; below 0: alfak-main. Source: S `a4_builds.tsv`.*

**Units per base in the main sets**

| Landscape set | Bases | Units | Fewest units in a base | Median | Most |
|---|---:|---:|---:|---:|---:|
| Own landscapes with a driver event | 23 | 3,657 | 45 | 147 | 315 |
| Coupling: strongest | 25 | 834 | 9 | 33 | 81 |
| Coupling set at −0.50 | 25 | 1,104 | 6 | 42 | 93 |
| Coupling set at −0.25 | 25 | 1,226 | 27 | 45 | 108 |
| Coupling set at 0 | 25 | 1,338 | 36 | 48 | 102 |
| Coupling set at +0.25 | 25 | 1,398 | 39 | 51 | 105 |

*Source: S `a4_units_per_base.tsv`.*

**The coupling study's own rows, made again.** 15 old bases, without an event, its own list of units, 95%. These rows were known before.

| Form | Level | Bases | Form minus default [95%] | Possible gain [95%] | % of possible gain | Word |
|---|---|---|---|---|---|---|
| Split at reference | strongest | 15 | −0.0035 [−0.0052, −0.0004] | 0.597 [0.434, 0.761] | −0.6 | no material difference |
| Split everywhere | strongest | 15 | −0.0063 [−0.0109, −0.0033] | 0.597 [0.538, 0.761] | −1.1 | no material difference |
| Learned, from 0.5 | strongest | 15 | −0.0010 [−0.0019, +0.0009] | 0.597 [0.538, 0.770] | −0.2 | no material difference |
| Learned, from 0.1 | strongest | 15 | −0.0025 [−0.0044, −0.0006] | 0.597 [0.434, 0.770] | −0.4 | no material difference |
| Split at reference | −0.50 | 15 | −0.0042 [−0.0155, +0.0033] | 1.011 [0.695, 1.316] | −0.4 | no material difference |
| Split everywhere | −0.50 | 15 | −0.0027 [−0.0115, +0.0010] | 1.011 [0.695, 1.316] | −0.3 | no material difference |
| Learned, from 0.5 ‡ | −0.50 | 15 | +0.0007 [−0.0026, +0.0103] | 1.011 [0.695, 1.316] | +0.1 | no material difference |
| Learned, from 0.1 | −0.50 | 15 | −0.0015 [−0.0118, +0.0030] | 1.011 [0.695, 1.316] | −0.1 | no material difference |
| Split at reference | −0.25 | 15 | +0.0003 [−0.0047, +0.0144] | 1.131 [0.927, 1.483] | +0.0 | no material difference |
| Split everywhere | −0.25 | 15 | +0.0027 [−0.0070, +0.0111] | 1.131 [0.927, 1.456] | +0.2 | no material difference |
| Learned, from 0.5 | −0.25 | 15 | +0.0054 [+0.0018, +0.0099] | 1.131 [0.939, 1.456] | +0.5 | no material difference |
| Learned, from 0.1 ‡ | −0.25 | 15 | +0.0041 [−0.0006, +0.0102] | 1.131 [0.927, 1.456] | +0.4 | no material difference |
| Split at reference | 0 | 15 | +0.0156 [−0.0026, +0.0320] | 1.489 [1.103, 1.773] | +1.0 | no material difference |
| Split everywhere | 0 | 15 | +0.0271 [+0.0186, +0.0510] | 1.489 [1.103, 1.667] | +1.8 | no material difference |
| Learned, from 0.5 | 0 | 15 | +0.0247 [+0.0200, +0.0604] | 1.489 [1.174, 1.773] | +1.7 | no material difference |
| Learned, from 0.1 | 0 | 15 | +0.0247 [+0.0204, +0.0539] | 1.489 [1.103, 1.773] | +1.7 | no material difference |
| Split at reference | +0.25 | 15 | +0.0449 [+0.0381, +0.0676] | 1.674 [1.243, 1.851] | +2.7 | no material difference |
| Split everywhere | +0.25 | 15 | +0.0476 [+0.0309, +0.0896] | 1.674 [1.264, 1.770] | +2.8 | no material difference |
| Learned, from 0.5 ‡ | +0.25 | 15 | +0.0491 [+0.0137, +0.0606] | 1.674 [1.264, 1.770] | +2.9 | no material difference |
| Learned, from 0.1 | +0.25 | 15 | +0.0463 [+0.0273, +0.0924] | 1.674 [1.243, 1.851] | +2.8 | no material difference |

*Source: S `a4_stagec_rows.tsv`, columns `D`, `D_low`, `D_high`, `gamma`, `gamma_low`, `gamma_high`, `ratio`, `word` (code `none`). ‡ as in that study's report.*

## Appendix D. The forms against each other, by day and on the new and the old bases

First form minus second, nat per cell [95%]; "n.d.s." and ‡ as in section 5. These tables stand beside. With no difference anywhere, about 1 in 20 readings would show a sign by chance. They support no sentence about alfak and none about a best form.

**By day**

| Pair | Day | Own landscapes with a driver event | Coupling: strongest | Coupling set at −0.50 | Coupling set at −0.25 | Coupling set at 0 | Coupling set at +0.25 |
|---|---|---|---|---|---|---|---|
| Split at reference minus shared scale | 11 | +0.0011 [+0.0000, +0.0024] **higher** | +0.0026 [−0.0019, +0.0066] n.d.s. | −0.0001 [−0.0035, +0.0042] n.d.s. | +0.0031 [+0.0005, +0.0066] **higher** | +0.0008 [−0.0018, +0.0069] n.d.s. | +0.0032 [+0.0014, +0.0088] **higher** |
| Split at reference minus shared scale | 26 | +0.0007 [−0.0019, +0.0027] n.d.s. | +0.0015 [−0.0001, +0.0051] n.d.s. | +0.0006 [−0.0042, +0.0052] n.d.s. | +0.0048 [+0.0007, +0.0091] **higher** | +0.0075 [−0.0055, +0.0137] n.d.s. | +0.0234 [+0.0015, +0.0358] **higher** |
| Split at reference minus shared scale | 70 | +0.0114 [+0.0039, +0.0334] **higher** | +0.0000 [+0.0000, +0.0000] n.d.s. | +0.0000 [+0.0000, +0.0025] n.d.s. | +0.0008 [+0.0000, +0.0073] **higher** | +0.0023 [+0.0000, +0.0069] **higher** | +0.0544 [+0.0108, +0.1158] **higher** |
| Split everywhere minus shared scale | 11 | +0.0011 [+0.0001, +0.0029] **higher** | −0.0031 [−0.0096, −0.0002] **lower** | +0.0008 [−0.0008, +0.0033] n.d.s. | +0.0051 [+0.0001, +0.0090] **higher** | +0.0069 [+0.0049, +0.0100] **higher** | +0.0133 [+0.0110, +0.0184] **higher** |
| Split everywhere minus shared scale | 26 | +0.0001 [−0.0043, +0.0034] n.d.s. | −0.0008 [−0.0036, −0.0000] **lower** | +0.0006 [−0.0005, +0.0020] n.d.s. | +0.0070 [−0.0013, +0.0166] n.d.s. | +0.0096 [+0.0034, +0.0274] **higher** | +0.0316 [+0.0180, +0.0492] **higher** |
| Split everywhere minus shared scale | 70 | +0.0136 [+0.0000, +0.0284] **higher** | +0.0000 [−0.0000, +0.0000] n.d.s. | +0.0000 [−0.0000, +0.0025] n.d.s. | +0.0006 [+0.0000, +0.0056] n.d.s. | +0.0055 [+0.0001, +0.0404] **higher** | +0.0889 [+0.0350, +0.1489] **higher** |
| Learned, from 0.5 minus shared scale | 11 | +0.0015 [−0.0001, +0.0032] n.d.s. | +0.0032 [+0.0000, +0.0074] **higher** | +0.0030 [+0.0008, +0.0058] **higher** ‡ | +0.0048 [+0.0008, +0.0085] **higher** | +0.0066 [+0.0040, +0.0092] **higher** | +0.0120 [+0.0060, +0.0211] **higher** ‡ |
| Learned, from 0.5 minus shared scale | 26 | +0.0010 [−0.0018, +0.0038] n.d.s. | +0.0014 [−0.0000, +0.0091] n.d.s. | +0.0036 [+0.0004, +0.0082] **higher** ‡ | +0.0076 [+0.0022, +0.0161] **higher** | +0.0125 [+0.0069, +0.0213] **higher** | +0.0345 [+0.0161, +0.0481] **higher** ‡ |
| Learned, from 0.5 minus shared scale | 70 | +0.0130 [+0.0016, +0.0289] **higher** | +0.0000 [+0.0000, +0.0000] n.d.s. | +0.0001 [+0.0000, +0.0019] **higher** ‡ | +0.0025 [+0.0000, +0.0052] **higher** | +0.0049 [+0.0000, +0.0303] **higher** | +0.0675 [+0.0314, +0.1084] **higher** ‡ |
| Learned, from 0.1 minus shared scale | 11 | +0.0013 [−0.0000, +0.0029] n.d.s. | +0.0005 [−0.0027, +0.0056] n.d.s. ‡ | +0.0024 [−0.0011, +0.0048] n.d.s. ‡ | +0.0059 [+0.0020, +0.0096] **higher** ‡ | +0.0066 [+0.0046, +0.0105] **higher** | +0.0135 [+0.0099, +0.0178] **higher** |
| Learned, from 0.1 minus shared scale | 26 | −0.0001 [−0.0034, +0.0009] n.d.s. | +0.0002 [−0.0003, +0.0058] n.d.s. ‡ | +0.0026 [+0.0006, +0.0056] **higher** ‡ | +0.0094 [+0.0011, +0.0147] **higher** ‡ | +0.0101 [+0.0034, +0.0246] **higher** | +0.0322 [+0.0127, +0.0498] **higher** |
| Learned, from 0.1 minus shared scale | 70 | +0.0111 [+0.0019, +0.0306] **higher** | +0.0000 [+0.0000, +0.0000] n.d.s. ‡ | +0.0001 [+0.0000, +0.0011] n.d.s. ‡ | +0.0006 [+0.0000, +0.0059] **higher** ‡ | +0.0057 [+0.0000, +0.0413] **higher** | +0.0840 [+0.0336, +0.1567] **higher** |
| Split everywhere minus split at reference | 11 | +0.0001 [−0.0009, +0.0007] n.d.s. | −0.0038 [−0.0111, −0.0008] **lower** | +0.0001 [−0.0035, +0.0040] n.d.s. | −0.0001 [−0.0040, +0.0057] n.d.s. | +0.0036 [+0.0019, +0.0062] **higher** | +0.0100 [+0.0064, +0.0144] **higher** |
| Split everywhere minus split at reference | 26 | −0.0002 [−0.0029, +0.0007] n.d.s. | −0.0020 [−0.0069, −0.0003] **lower** | −0.0019 [−0.0036, +0.0017] n.d.s. | −0.0002 [−0.0093, +0.0060] n.d.s. | +0.0037 [−0.0016, +0.0139] n.d.s. | +0.0171 [+0.0088, +0.0266] **higher** |
| Split everywhere minus split at reference | 70 | +0.0004 [−0.0019, +0.0029] n.d.s. | +0.0000 [−0.0000, +0.0000] n.d.s. | +0.0000 [−0.0008, +0.0002] n.d.s. | −0.0000 [−0.0002, +0.0007] n.d.s. | +0.0029 [+0.0000, +0.0158] **higher** | +0.0112 [+0.0010, +0.0330] **higher** |
| Learned, from 0.5 minus split at reference | 11 | +0.0007 [−0.0007, +0.0020] n.d.s. | +0.0016 [−0.0015, +0.0042] n.d.s. | +0.0006 [−0.0010, +0.0081] n.d.s. ‡ | +0.0023 [−0.0013, +0.0040] n.d.s. | +0.0047 [+0.0023, +0.0084] **higher** | +0.0086 [+0.0054, +0.0110] **higher** ‡ |
| Learned, from 0.5 minus split at reference | 26 | −0.0002 [−0.0030, +0.0021] n.d.s. | +0.0000 [−0.0005, +0.0018] n.d.s. | −0.0001 [−0.0023, +0.0060] n.d.s. ‡ | +0.0011 [−0.0014, +0.0058] n.d.s. | +0.0049 [−0.0029, +0.0136] n.d.s. | +0.0137 [+0.0042, +0.0201] **higher** ‡ |
| Learned, from 0.5 minus split at reference | 70 | +0.0028 [−0.0006, +0.0070] n.d.s. | +0.0000 [+0.0000, +0.0000] n.d.s. | +0.0000 [−0.0008, +0.0002] n.d.s. ‡ | +0.0000 [−0.0001, +0.0004] n.d.s. | +0.0035 [−0.0000, +0.0130] n.d.s. | +0.0030 [−0.0049, +0.0270] n.d.s. ‡ |
| Learned, from 0.1 minus split at reference | 11 | −0.0000 [−0.0010, +0.0009] n.d.s. | −0.0007 [−0.0028, +0.0014] n.d.s. ‡ | +0.0007 [−0.0023, +0.0037] n.d.s. ‡ | +0.0017 [−0.0004, +0.0055] n.d.s. ‡ | +0.0049 [+0.0018, +0.0069] **higher** | +0.0105 [+0.0057, +0.0142] **higher** |
| Learned, from 0.1 minus split at reference | 26 | −0.0011 [−0.0024, +0.0003] n.d.s. | +0.0000 [−0.0016, +0.0011] n.d.s. ‡ | −0.0002 [−0.0044, +0.0050] n.d.s. ‡ | +0.0012 [−0.0036, +0.0057] n.d.s. ‡ | +0.0056 [−0.0012, +0.0176] n.d.s. | +0.0175 [+0.0094, +0.0293] **higher** |
| Learned, from 0.1 minus split at reference | 70 | −0.0003 [−0.0027, +0.0004] n.d.s. | +0.0000 [+0.0000, +0.0000] n.d.s. ‡ | +0.0000 [−0.0017, +0.0001] n.d.s. ‡ | +0.0000 [−0.0004, +0.0001] n.d.s. ‡ | +0.0027 [−0.0000, +0.0175] n.d.s. | +0.0144 [−0.0003, +0.0320] n.d.s. |
| Learned, from 0.5 minus split everywhere | 11 | +0.0007 [−0.0000, +0.0010] n.d.s. | +0.0049 [+0.0026, +0.0163] **higher** | +0.0019 [+0.0002, +0.0046] **higher** ‡ | +0.0009 [−0.0005, +0.0028] n.d.s. | −0.0002 [−0.0018, +0.0017] n.d.s. | −0.0019 [−0.0035, −0.0004] **lower** ‡ |
| Learned, from 0.5 minus split everywhere | 26 | +0.0014 [−0.0012, +0.0031] n.d.s. | +0.0022 [+0.0006, +0.0085] **higher** | +0.0022 [+0.0003, +0.0037] **higher** ‡ | +0.0017 [−0.0005, +0.0033] n.d.s. | +0.0002 [−0.0025, +0.0035] n.d.s. | −0.0036 [−0.0061, −0.0007] **lower** ‡ |
| Learned, from 0.5 minus split everywhere | 70 | +0.0023 [−0.0003, +0.0076] n.d.s. | +0.0000 [+0.0000, +0.0000] n.d.s. | +0.0001 [+0.0000, +0.0006] n.d.s. ‡ | +0.0000 [−0.0000, +0.0005] n.d.s. | −0.0001 [−0.0010, +0.0013] n.d.s. | −0.0045 [−0.0153, −0.0009] **lower** ‡ |
| Learned, from 0.1 minus split everywhere | 11 | −0.0001 [−0.0002, +0.0006] n.d.s. | +0.0050 [+0.0017, +0.0084] **higher** ‡ | +0.0010 [+0.0001, +0.0025] **higher** ‡ | +0.0011 [−0.0003, +0.0019] n.d.s. ‡ | +0.0003 [−0.0005, +0.0007] n.d.s. | −0.0003 [−0.0011, +0.0004] n.d.s. |
| Learned, from 0.1 minus split everywhere | 26 | −0.0004 [−0.0010, +0.0009] n.d.s. | +0.0013 [+0.0001, +0.0081] **higher** ‡ | +0.0019 [−0.0000, +0.0036] n.d.s. ‡ | +0.0013 [−0.0005, +0.0028] n.d.s. ‡ | +0.0004 [−0.0011, +0.0014] n.d.s. | −0.0001 [−0.0036, +0.0014] n.d.s. |
| Learned, from 0.1 minus split everywhere | 70 | +0.0000 [−0.0032, +0.0018] n.d.s. | +0.0000 [+0.0000, +0.0000] n.d.s. ‡ | +0.0000 [+0.0000, +0.0003] n.d.s. ‡ | +0.0000 [−0.0001, +0.0004] n.d.s. ‡ | +0.0005 [−0.0000, +0.0012] n.d.s. | −0.0011 [−0.0033, +0.0003] n.d.s. |
| Learned, from 0.1 minus learned, from 0.5 | 11 | −0.0003 [−0.0011, +0.0001] n.d.s. | −0.0012 [−0.0024, −0.0000] **lower** ‡ | −0.0006 [−0.0020, −0.0000] **lower** ‡ | +0.0000 [−0.0008, +0.0014] n.d.s. ‡ | −0.0005 [−0.0016, +0.0009] n.d.s. | +0.0019 [+0.0003, +0.0035] **higher** ‡ |
| Learned, from 0.1 minus learned, from 0.5 | 26 | −0.0014 [−0.0035, +0.0011] n.d.s. | −0.0001 [−0.0028, +0.0000] n.d.s. ‡ | −0.0002 [−0.0017, +0.0016] n.d.s. ‡ | −0.0004 [−0.0018, +0.0022] n.d.s. ‡ | −0.0007 [−0.0028, +0.0012] n.d.s. | +0.0039 [+0.0024, +0.0047] **higher** ‡ |
| Learned, from 0.1 minus learned, from 0.5 | 70 | −0.0008 [−0.0062, +0.0013] n.d.s. | +0.0000 [+0.0000, +0.0000] n.d.s. ‡ | +0.0000 [−0.0001, +0.0000] n.d.s. ‡ | +0.0000 [−0.0006, +0.0000] n.d.s. ‡ | +0.0003 [−0.0000, +0.0022] n.d.s. | +0.0028 [+0.0016, +0.0158] **higher** ‡ |

*Source: S `a4_pairs.tsv`, `reading` day11, day26, day70; columns `D`, `D_low`, `D_high`, `sign`.*

**On the ten new bases** (`new10`)

| Pair | Coupling: strongest | Coupling set at −0.50 | Coupling set at −0.25 | Coupling set at 0 | Coupling set at +0.25 |
|---|---|---|---|---|---|
| Split at reference minus shared scale | +0.0021 [−0.0018, +0.0064] n.d.s. | +0.0002 [−0.0062, +0.0092] n.d.s. | +0.0025 [−0.0039, +0.0098] n.d.s. | +0.0069 [−0.0024, +0.0132] n.d.s. | +0.0208 [+0.0086, +0.0824] **higher** |
| Split everywhere minus shared scale | −0.0044 [−0.0092, −0.0006] **lower** | +0.0006 [−0.0015, +0.0069] n.d.s. | +0.0069 [−0.0024, +0.0163] n.d.s. | +0.0041 [−0.0034, +0.0185] n.d.s. | +0.0381 [+0.0284, +0.1244] **higher** |
| Learned, from 0.5 minus shared scale | +0.0024 [−0.0017, +0.0038] n.d.s. | +0.0039 [−0.0014, +0.0097] n.d.s. ‡ | +0.0098 [+0.0001, +0.0154] **higher** | +0.0043 [−0.0040, +0.0162] n.d.s. | +0.0365 [+0.0238, +0.1204] **higher** ‡ |
| Learned, from 0.1 minus shared scale | −0.0016 [−0.0037, +0.0024] n.d.s. ‡ | +0.0039 [−0.0004, +0.0094] n.d.s. ‡ | +0.0084 [−0.0015, +0.0170] n.d.s. ‡ | +0.0056 [−0.0029, +0.0216] n.d.s. | +0.0381 [+0.0276, +0.1255] **higher** |
| Split everywhere minus split at reference | −0.0063 [−0.0182, −0.0004] **lower** | +0.0017 [−0.0083, +0.0116] n.d.s. | +0.0007 [−0.0103, +0.0101] n.d.s. | +0.0036 [−0.0015, +0.0077] n.d.s. | +0.0205 [+0.0099, +0.0330] **higher** |
| Learned, from 0.5 minus split at reference | −0.0019 [−0.0046, +0.0013] n.d.s. | +0.0017 [−0.0059, +0.0129] n.d.s. ‡ | +0.0021 [−0.0054, +0.0119] n.d.s. | +0.0032 [−0.0025, +0.0061] n.d.s. | +0.0184 [+0.0106, +0.0292] **higher** ‡ |
| Learned, from 0.1 minus split at reference | −0.0017 [−0.0102, +0.0021] n.d.s. ‡ | +0.0029 [−0.0057, +0.0118] n.d.s. ‡ | +0.0013 [−0.0088, +0.0103] n.d.s. ‡ | +0.0042 [−0.0016, +0.0095] n.d.s. | +0.0207 [+0.0093, +0.0328] **higher** |
| Learned, from 0.5 minus split everywhere | +0.0040 [+0.0008, +0.0151] **higher** | +0.0016 [+0.0001, +0.0042] **higher** ‡ | +0.0013 [−0.0011, +0.0038] n.d.s. | −0.0003 [−0.0018, +0.0016] n.d.s. | −0.0021 [−0.0070, +0.0005] n.d.s. ‡ |
| Learned, from 0.1 minus split everywhere | +0.0029 [−0.0000, +0.0099] n.d.s. ‡ | +0.0015 [+0.0001, +0.0042] **higher** ‡ | +0.0005 [−0.0005, +0.0012] n.d.s. ‡ | +0.0006 [−0.0001, +0.0018] n.d.s. | −0.0001 [−0.0020, +0.0013] n.d.s. |
| Learned, from 0.1 minus learned, from 0.5 | −0.0002 [−0.0056, +0.0006] n.d.s. ‡ | +0.0002 [−0.0004, +0.0010] n.d.s. ‡ | −0.0011 [−0.0030, +0.0009] n.d.s. ‡ | +0.0006 [−0.0008, +0.0034] n.d.s. | +0.0028 [+0.0012, +0.0051] **higher** ‡ |

**On the fifteen old bases** (`old15`)

| Pair | Coupling: strongest | Coupling set at −0.50 | Coupling set at −0.25 | Coupling set at 0 | Coupling set at +0.25 |
|---|---|---|---|---|---|
| Split at reference minus shared scale | +0.0035 [−0.0009, +0.0056] n.d.s. | +0.0021 [−0.0041, +0.0069] n.d.s. | +0.0047 [−0.0008, +0.0243] n.d.s. | +0.0041 [−0.0011, +0.0131] n.d.s. | +0.0301 [+0.0069, +0.0690] **higher** |
| Split everywhere minus shared scale | −0.0013 [−0.0037, +0.0015] n.d.s. | +0.0010 [−0.0010, +0.0039] n.d.s. | +0.0057 [+0.0010, +0.0127] **higher** | +0.0196 [+0.0052, +0.0405] **higher** | +0.0376 [+0.0266, +0.0601] **higher** |
| Learned, from 0.5 minus shared scale | +0.0017 [+0.0003, +0.0093] **higher** | +0.0026 [+0.0011, +0.0087] **higher** ‡ | +0.0051 [+0.0018, +0.0105] **higher** | +0.0196 [+0.0063, +0.0300] **higher** | +0.0267 [+0.0167, +0.0448] **higher** ‡ |
| Learned, from 0.1 minus shared scale | +0.0011 [−0.0003, +0.0074] n.d.s. ‡ | +0.0011 [−0.0008, +0.0037] n.d.s. ‡ | +0.0076 [+0.0026, +0.0126] **higher** ‡ | +0.0196 [+0.0058, +0.0332] **higher** | +0.0366 [+0.0258, +0.0631] **higher** |
| Split everywhere minus split at reference | −0.0019 [−0.0055, −0.0005] **lower** | +0.0001 [−0.0043, +0.0043] n.d.s. | +0.0003 [−0.0055, +0.0070] n.d.s. | +0.0094 [+0.0065, +0.0193] **higher** | +0.0088 [+0.0001, +0.0200] **higher** |
| Learned, from 0.5 minus split at reference | +0.0026 [−0.0003, +0.0045] n.d.s. | +0.0002 [−0.0018, +0.0069] n.d.s. ‡ | +0.0016 [−0.0021, +0.0078] n.d.s. | +0.0092 [+0.0065, +0.0187] **higher** | +0.0035 [−0.0057, +0.0119] n.d.s. ‡ |
| Learned, from 0.1 minus split at reference | +0.0008 [−0.0009, +0.0026] n.d.s. ‡ | +0.0000 [−0.0032, +0.0053] n.d.s. ‡ | +0.0018 [−0.0051, +0.0096] n.d.s. ‡ | +0.0088 [+0.0049, +0.0190] **higher** | +0.0119 [+0.0004, +0.0226] **higher** |
| Learned, from 0.5 minus split everywhere | +0.0051 [+0.0021, +0.0060] **higher** | +0.0011 [−0.0002, +0.0044] n.d.s. ‡ | +0.0007 [−0.0025, +0.0048] n.d.s. | +0.0008 [−0.0022, +0.0027] n.d.s. | −0.0071 [−0.0115, −0.0025] **lower** ‡ |
| Learned, from 0.1 minus split everywhere | +0.0027 [+0.0015, +0.0049] **higher** ‡ | −0.0000 [−0.0005, +0.0015] n.d.s. ‡ | +0.0015 [−0.0008, +0.0036] n.d.s. ‡ | +0.0006 [−0.0042, +0.0021] n.d.s. | −0.0007 [−0.0068, +0.0005] n.d.s. |
| Learned, from 0.1 minus learned, from 0.5 | −0.0006 [−0.0019, −0.0002] **lower** ‡ | −0.0010 [−0.0020, +0.0001] n.d.s. ‡ | +0.0004 [−0.0002, +0.0022] n.d.s. ‡ | −0.0000 [−0.0024, +0.0032] n.d.s. | +0.0035 [+0.0024, +0.0209] **higher** ‡ |

*Source of both: S `a4_pairs.tsv`, `reading` new10 and old15; same columns. The own landscapes have no such split.*
