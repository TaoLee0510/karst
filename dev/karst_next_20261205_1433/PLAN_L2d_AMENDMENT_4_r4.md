# Line L2d, Amendment 4, fourth version (r4): do KARST's forecasts with a U form beat alfak's?

Author: agent `L2D_A4_fix3`, 2026-12-23. Basis: `log/L2D_A4_plan_approved.md` (sha256 e5a70ca7…), approved by Tao on 2026-12-23. Replaces r3 (`PLAN_L2d_AMENDMENT_4_r3.md`, c7ffbe5e…), r2 (674700db…) and the first version (c36d2af5…); all are unchanged on disk. Review: `log/L2D_A4_review.md` (0b190758…); re-check: `log/L2D_A4_recheck.md` (bbc24143…). No code, no new base seed and no job before Tao approves this file by its sha256.

## First page, for Tao

**The question.** With a U form, does KARST forecast better than alfak? The U forms are six ways of estimating what an extra or missing chromosome copy does to fitness. `U0` is today's default. `U1` gives all these effects one shared scale. `U2` and `U3` stop a chromosome's gain data from moving the estimate of its loss (`U2` only at the reference copy number, `U3` everywhere). `U4a` and `U4b` let the data decide how far one copy step continues the last (starting at 0.5 and at 0.1).

**Three questions, kept apart.** A: is default KARST better than alfak? B: is KARST with a U form better than alfak? C: is the U form better than default KARST? Your question is B. Whether U is the reason needs all three.

**What is run.** All methods get the same data, the same forecast engine and the same random numbers. Forecasts are read at days 11, 26 and 70.

| Simulated landscapes | Already there | Added |
|---|---|---|
| **The study's own**: 2,828 data sets, three missegregation rates and the lowest rate 5e-5 | default, `U2`, both alfak builds, the neutral forecast (all karyotypes equally fit), the forecast from the true landscape | `U1`, `U3`, `U4a`, `U4b` |
| **The coupling study**: 1,980 data sets from 15 base landscapes, one rate. "Coupling" is how far the effect of gaining a copy tells the effect of losing it; it was set at five strengths, from strong to about none | fits of five forms and their forecasts at the true rate | `U1`, both alfak builds, the neutral forecast, all forecasts at the default rate |
| **Ten new base landscapes** of the coupling study: 900 data sets | nothing | everything |

**How a word is given.** Alfak is the better of its two builds, chosen on one half of the base landscapes and judged on the other. The **possible gain** is the score of the forecast from the true landscape minus alfak's score (for C: minus the default's). The **interval** says how far the difference could move if other base landscapes had been drawn. A and B are both read with a 99% interval, because five forms are five chances to win; C with 95%.
- **Better**: the whole interval is above 0 and the difference is more than 10% of the possible gain. **Worse**: the mirror image.
- **No difference**: the whole interval lies within plus or minus 10% of the possible gain.
- These three are given only where the forecast from the true landscape is itself **shown to beat** alfak (for C: the default). Otherwise there is no possible gain to measure by, and the word is open.
- **Not read**: too few base landscapes, fewer than 8 for A and B or 6 for C, or a check still open. Then no word is given; where only landscapes are lacking, the sizes are shown.
- **Open**: anything else. If the interval is wholly on one side of 0 the report says "ahead" or "behind, size open"; only otherwise "not decided". Open never means equal.

**What the report will say.** For each landscape set, one line made of three fixed parts and a reason:
1. B: "With this form KARST forecasts [word] than alfak."
2. A: "The default forecasts [word] than alfak."
3. C: "The form forecasts [word] than the default." If the form has no forecast on more than 5% of the data where the default has one, or a check of this comparison is open, the line says that in place of a word.
4. The reason, only when B is "better". It credits the form only where the default is shown not to have the advantage:
   - The default is better or ahead too: "The advantage is not the form's alone."
   - The default is no different, worse or behind, and C is "better": "The form makes the difference."
   - The default is not decided or not read, and C is "better": "The form adds to the forecast; how much of the lead over alfak is the default's own is not known."
   - Otherwise: "The form is not shown to make the difference."

If B is "not read", the line says only that.

**The one answer to your question** comes from six landscape sets: one from the study's own landscapes and the five coupling strengths.
- **The study's own set** in the answer is 1,502 of the 2,828 data sets: landscapes with a driver event (on scattered single karyotypes, on a chromosome, or only in a certain context), at the three higher rates. Beside it, without a say in the answer: 720 with an event at the lowest rate and 606 without any (246 at the higher rates, 360 at the lowest).
- **Each coupling strength** holds data with and without a chromosome event (Q6).

| In the six sets, one and the same form is | Answer |
|---|---|
| better in all six | **Yes** |
| better in some, worse or behind in others | **It depends on the landscape**, with both named |
| better in some, worse or behind in none | **In part**, with the sets named; also when it is better in every set that could be read, but not all six could |
| better in none, and ahead, not decided or not read in at least one (but not unread in all six) | **Not shown** |
| no difference, worse or behind in all six | **No** |
| not read in all six | **No answer** |

Every answer names the sets that could not be read. **If the forms get different answers**, the one answer to you is the best that any single form reaches, in the order Yes, In part, It depends, Not shown, No, No answer. It names that form, or those forms, and gives the answers of all others beside it. A "Yes" is never put together from different forms.

Single days, single rates and single alfak builds are shown with sizes and intervals. They describe and carry no answer.

**What you should know beforehand.**
- On the study's own landscapes the default, `U2`, `U3`, `U4a` and `U4b` scored **below the neutral forecast** on average (`U1` has never been forecast). So "better than alfak" can be true of a forecast worse than assuming equal fitness. Every such sentence says where the method stands against neutral.
- The main answer is for methods that are **told the population's true missegregation rate**, which a user does not know. The same reading at the default rate 5e-5 stands beside it.
- The study's own set holds only data on which the default KARST fit succeeded; 142 data sets were left out for that reason. This can favour KARST. The report says so in its first lines and counts how often alfak succeeded on the 142.
- How wide the intervals against alfak will be is not known. If they are as wide as those between the true-landscape forecast and the default, many answers will be "open".
- Simulations for development only: not a confirmation, and nothing about real data.

**Price.** Expected about 5,900 CPU-hours, upper about 10,400 (approved plan: about 5,360). The difference is mainly the alfak forecasts, which cost three to four times a KARST forecast in the study's records (section 7).

**What you decide now** ("default" holds if you simply approve):

| No. | Question | Default |
|---|---|---|
| Q1 | Possible gain in A and B: true landscape minus alfak, or minus the KARST default? | minus alfak |
| Q2 | Five forms are five chances to win: a 99% interval for all, or one form named now and read at 95%? | 99% for all, no form named. **This changes the plan you approved:** there "better" needed a 95% interval. It holds for the default KARST too (question A), although that is only one comparison: read at two levels, the default could come out "better" and a form "open" from the same numbers. The words at 95% stand beside |
| Q3 | New base seeds 169101 to 169110, reserves 169131 to 169140. At most how many may be replaced because their landscape cannot be built as set? | 2; a third is a stop. A seed found already in use is a stop, as approved |
| Q4 | **What does a missed start check do to `U4`?** The check asks whether another starting point gives a better fit. It was missed at two of the five coupling strengths for `U4a` and at one for `U4b`. With ten new places to check, at least one more miss has a chance of about 97%. If a marked set could not count, neither form could get "Yes" whatever is run. | A marked set **counts**, and every sentence resting on it says "the fit may depend on where it starts". A new miss is told to you and work goes on. **This changes the plan you approved:** there a missed check stopped the work until you decided |
| Q5 | Accept rounding differences up to 1e-12 in the **inputs** of the neutral forecast, as you did for one check of the coupling study? | yes; forecasts must be identical |
| Q6 | **Do the five coupling strengths in the answer hold the data with a chromosome event too?** Half of the data have one. *With them:* the answer speaks of all landscapes built at a strength, but not of coupling itself, because with the event three of the five strengths came out nearly the same. *Without them:* the answer speaks of the strength itself, as the coupling report did, but not of landscapes with an event, and half of the data stand beside. | with them. All approved data then count. And in the fits already seen no form helped where there was an event, so leaving these data out now would favour the forms. Data without the event stand beside; a word that differs is in the report's first lines |

## 1. Words

- **Members**: `K0` = default KARST (`U0`); `U1`, `U2`, `U3`, `U4a`, `U4b` = the five forms; `Am`, `Ad` = alfak-main, alfak-dev; `A*` = the build chosen by 3.14; `N` = neutral; `T` = from the true landscape; `P` = "no change" (the parent cells).
- **Arm**: `oracle` = the method is given the population's own rate (main); `default` = it is given 5e-5 (beside). At rate `r1` (5e-5) both are one run.
- **Own landscapes**: stage 4's frame, 2,828 data sets, 4,576 (data set, arm) rows. Rates `lit1` 1.1e-4, `lit2` 4.9e-4, `lit3` 2.2e-3, `r1`. `pool3` = the groups `iso`, `chr`, `ctx` at `lit1` to `lit3`, 23 bases. All three hold a driver event: on isolated karyotypes, on a chromosome, in a context (A3, corrected gloss of `iso`; the key of the stage 4 report still says "without events"). `bg-G`, `bg-MG` hold none.
- **Stage C** = the coupling study, label `l2d_cpl_20261220`, rate `lit2`, levels `str`, `m0p50`, `m0p25`, `p0p00`, `p0p25`. Their realised coupling on the old 15 bases was −0.593, −0.537, −0.314, −0.152, +0.054; it is measured again on 25. Tables are joined by level id, never by the number, because the value written for `str` is a median over the bases in use.
- **Unit**: one data set at one forecast day in one arm. **Base**: one base seed, the thing that is resampled.
- **Score**: log score LS of E1 2.1 against the true population; higher is better.
- **Notes**: E1 = `design/E1_FORECAST_MEASURES.md`; RS = `design/RECORD_SPEC.md`; FC = `design/D2d_COUPLING_FC_r4.md`; CPL = `design/D2d_COUPLING_r2.md`; S4 = `design/D2d_STAGE4_r2.md`; U34 = `design/D2d_U3U4_r2.md`; A3 = `PLAN_L2d_AMENDMENT_3_r3.md`.

## 2. The twelve points of the approved plan, section 8

### 2.1 Possible gain, margin and words (Q1)

For a comparison X − Y in a cell: D = median over bases of the per-base mean of LS(X) − LS(Y); Γ = the same for T − Y on the same units; margin m = 0.10·Γ̂. A and B use Y = `A*`; C uses Y = `K0` (FC 5.2). Intervals: percentile bootstrap, 10,000 resamples of whole bases, the same resamples for D and Γ.

**One level for each question.** A and B: 99%, for D **and** for Γ. C: 95%, for D and for Γ. Position against `N` and `P`: 95%.

| Order | Word | Condition |
|---|---|---|
| 1 | `not read` | fewer than 8 bases (A, B) or 6 bases (C); or a check of section 5 on one of the two members is open |
| 2 | `better` | Γ's interval above 0, D > +m, D's interval above 0 |
| 3 | `worse` | Γ's interval above 0, D < −m, D's interval below 0 |
| 4 | `no difference` | Γ's interval above 0, D's interval inside [−m, +m] |
| 5 | `ahead, size open` | D's interval above 0 |
| 6 | `behind, size open` | D's interval below 0 |
| 7 | `not decided` | the rest |

- Words 5 to 7 are the three kinds of `open`. Where Γ's interval reaches 0 there is no yardstick: words 2 to 4 cannot be given, but 5 and 6 can. So a KARST clearly behind an alfak that forecasts as well as the true landscape reads `behind, size open`, with the note "alfak is not shown to be below the true-landscape forecast here".
- For C, `better`, `worse`, `no difference` are FC's `help`, `cost`, `none`; 5 to 7 split FC's `open`. FC's row states come first, as there, also before `not read`: `not_readable` (a check of FC 6 is open, or a planned run is neither completed nor classified), then `fail` (more than 5% of the units with valid truth and default lack the form).
- **Second look at the draw.** Every main word is read again with 200,000 resamples. The word from 10,000 stands; if the two differ, the word carries "depends on the draw" and the report's first lines say so.
- **Reason for Q1's default.** The gain asks how much of the room above the comparator is used. **Not taken:** T − `K0` for all; the word under that margin stands in the appendix.

### 2.2 Several forms (Q2)

- A 99% interval for five forms (Bonferroni). **A change of the approved plan**, whose section 3 asks for a 95% interval. A is one comparison and would not need it; it is read at the same level so that A and B can differ only through their numbers, never through the strictness of the reading. The word at 95% stands beside both, in the same column, and carries nothing. If Tao names one form instead, A and B are both read at 95%, with at least 6 bases.
- **The 95% column** needs 6 bases. With 6 or 7 bases A and B are `not read`, and the 95% word is still given in its column.
- 8 bases is the smallest number at which equal signs are enough evidence (E1 7: 2·2^-n is 0.0156 at 7, 0.0078 at 8). It is a floor, not a guarantee of 1%: in the review's trial on random numbers the 99% interval excluded 0 wrongly in 1.4% to 3.1% of draws at 8 to 25 bases, about half of that upwards.
- A form singled out because of its stage C result is not confirmed by the same 15 seeds; the report says so.
- **Not taken:** name `U3` now. It had the largest reported exception, so a seen result would pick the form.

### 2.3 From A, B and C to one sentence

Each cell gets **one** line: part B, part A, part C, and the reason.

- **Parts.** One wording per word of 2.1: "forecasts better than", "worse than", "no differently from (to within 10% of the possible gain)", "is ahead of, size open", "is behind, size open", "is not decided against". `not read`: "is not read against [alfak, the default]: too few base landscapes (n)" or "…: a check is open". If B is `not read`, the line is that sentence alone, with the sizes where only bases are lacking.
- **C's two row states.** `fail`: "The form has no forecast on [x]% of the data where the default has one, so the two are not compared." `not_readable`: "The form is not compared with the default: a check is open." Both count as "any word but `better`" in the table below: they never credit the form.
- **Reason, only where B is `better`:**

| A | C | Reason |
|---|---|---|
| `better` or `ahead` | any | "The advantage is not the form's alone: the default has one too." Part C then says what the form adds or costs |
| `no difference`, `worse` or `behind` | `better` | "The form makes the difference." |
| `not decided` or `not read` | `better` | "The form adds to the forecast; how much of the lead over alfak is the default's own is not known." |
| `no difference`, `worse`, `behind`, `not decided` or `not read` | any word but `better`, `fail`, `not_readable` and `not read` included | "The form is not shown to make the difference." |

- **Why the second row is true whenever it is written.** `worse` and `behind`: the default is shown to lie below alfak. `no difference`: the default's lead is shown to be at most 10% of the possible gain, so it is not `better`, and the form's own gain over the default is material. A small lead of the default may still be part of the whole; its size stands in the line.
- **Why `not decided` has its own row.** Its interval holds 0 and can also hold a lead larger than what the form adds. Then nothing may be said about whose lead it is. A `not read` with B read can come only from an open check on the default; it is treated alike.

- No other text may name a cause. "Because of U" may stand only for the second row. The function is total: every combination of words gives exactly one line.
- Every line with B or A `better` or `ahead` ends with the member's place against neutral (2.4).
- Per base, B − A = C exactly on one unit list; the medians do not add up. Said once.

**Worked through.**

| Case | Line |
|---|---|
| A, B and C all `better` | With the form KARST forecasts better than alfak. The default forecasts better than alfak. The form forecasts better than the default. The advantage is not the form's alone: the default has one too |
| A `no difference` (+7%), C `no difference` (+5%), B `better` (+12%) | With the form KARST forecasts better than alfak. The default forecasts no differently from alfak. The form forecasts no differently from the default. The form is not shown to make the difference |
| A `not decided` (+30%, interval −2% to +60%), C `better` (+12%), B `better` (+42%) | With the form KARST forecasts better than alfak. The default is not decided against alfak. The form forecasts better than the default. The form adds to the forecast; how much of the lead over alfak is the default's own is not known |
| A `behind` (−8%), C `better` (+22%), B `better` (+14%) | With the form KARST forecasts better than alfak. The default is behind alfak, size open. The form forecasts better than the default. The form makes the difference |
| A `no difference`, C `fail` (8% missing), B `better` | With the form KARST forecasts better than alfak. The default forecasts no differently from alfak. The form has no forecast on 8% of the data where the default has one, so the two are not compared. The form is not shown to make the difference |
| A `better` at 95%, B open only because B is read more strictly | Cannot arise: both are read at 99%. If the numbers are alike, both get the same word; the 95% column shows for both what the milder reading would give |

### 2.4 The neutral floor

- For each member and `A*`, the place against `N` and against `P`: "above", "below" or "not shown to differ" (95% interval of the difference). Sentences: "…and it is above the neutral forecast", "…but it is worse than assuming equal fitness", "…but it is not shown to be better than assuming equal fitness".
- `N` uses the true mean fitness at the start (E1 3): a reference, not a method.
- **Known before:** in the own main cell the default's position is −0.260 [−0.415, −0.106]. That is its difference to neutral divided by the true landscape's gain over neutral (1.089 nat per cell), so the difference is about −0.28 nat per cell (`REP_L2d_stage4_Ver2.md` 4.4).
- **Not taken:** "above neutral" as a condition of `better`; it would mix two questions.

### 2.5 What is pooled, and which cells carry an answer

- **Six main cells per form**: own `pool3` (1,502 data sets: `iso`, `chr`, `ctx` at `lit1` to `lit3`); stage C's five levels on 25 bases. Oracle arm; three days, all designs, both simulators, and in stage C both event conditions pooled within base; each unit counts the same within its base, each base once. So all approved data enter the main answer, the hinge twin excepted (3.18).
- Own landscapes and stage C are never pooled with each other: they are built differently.
- **Only the main cells carry an answer.** Beside, with sizes, intervals and words but no answer: each day; each own rate; `r1`; `bg-G`, `bg-MG`; `iso`, `chr`, `ctx`; the default arm; each event condition; each simulator; each alfak build; the ten new bases and the old 15 alone.
- **First lines.** If a main word differs in one of these readings, the first lines name it: the default arm; event-free data alone; KARST's simulator alone; the other alfak build; the second version of 2.6; the ten new bases alone (sign only).
- **Overall answer per form**, with K = main cells read, b = number `better`, w = number `worse` or `behind`, u = number `ahead` or `not decided`:

| Order | Condition | Answer |
|---|---|---|
| 1 | K = 0 | No answer |
| 2 | b = 6 | Yes |
| 3 | b ≥ 1, w ≥ 1 | It depends on the landscape |
| 4 | b ≥ 1, w = 0 | In part |
| 5 | b = 0, and u ≥ 1 or K < 6 | Not shown |
| 6 | b = 0, u = 0, K = 6 | No |

- "Yes" and "No" need all six cells. With K below 6 every answer names the cells `not read`. Better in all K cells read, with K below 6, is "In part: better in all [K] sets that could be read". Question A gets an overall answer by the same table.
- **The single answer to Tao**: the best answer any one form reaches, in the order Yes, In part, It depends, Not shown, No, No answer, with that form or those forms named and the answers of all others beside. "Yes" is never put together from different forms.
- The line always says how many cells were looked at. Six cells at a chance of 1 to 1.5% each give about 6 to 9% for one false `better` per form (derived here), so "In part" on one cell adds: "one of six; a single one can be chance."
- **Counts:** a base counts with at least 1 unit; there is no minimum of units per base (E1 7, FC 5.2). Units per base are tabled; rows with 8 or 9 bases (C: 6 to 9) carry "fewer than 10 bases". Own single rates have 8, 7 and 8 bases; at `lit2` A and B are `not read` and only the 95% column holds a word (2.2).
- Event conditions: with the event the populations of three levels realised nearly the same coupling (`REP_L2d_coupling_Ver6.md`). So a level is a set of landscapes here, not a coupling value; event-free data alone stand beside.
- **Event data in the main cells is Tao's question (Q6);** the approved plan left it open (its section 8, point 5). Default: in. Reasons: all approved data enter, and in the fits already seen no form helped with an event at any level (coupling report, first page), so leaving them out now would tilt the answer towards the forms. **If he answers "without":** "both event conditions" becomes "event-free" in the main cells here, in the units of 3.14 and in the count gate (at least 3 usable of 9 data sets); event data stand beside as event-free data do now. Nothing else changes, and no run is dropped.

### 2.6 Missing results

- **Main list.** Units with valid truth where `K0`, all five forms, the **chosen** alfak build and `T` have a result. One list serves A, B, C in a cell and arm. The place against `N` uses the same list where `N` has a result; losses are counted.
- **Build tables.** For each alfak build by itself: the same rule with that build in place of the chosen one.
- **C beside** on FC 5.3's own list (form, `K0`, `T`), to stay comparable with stages 4, 6 and C.
- **Second version** (E1 6, as approved): every attempted unit with valid truth; **every** missing forecast of a method is scored as `P`, "no start cell on the map" included. If both sides are missing the difference is 0. Only units without valid truth or without training cells stay out.
- **Counts by cause** (RS 10) for units missing only for KARST, only for `Am`, only for `Ad`, for all.
- The second version shows whether leaving units out matters, not by how much a method fails: "no change" can score close to a real forecast.
- FC's row state `fail` (more than 5% of the units with valid truth and default lack the form) stays for C.
- **What it cannot show.** The own landscapes' frame holds only data sets where the default KARST fit succeeded. Stage 1 left out 142, 140 of them at `lit3` (`REP_L2d_stage4_Ver2.md` 8 item 1). No such filter was made for alfak. Step 1.1 counts, from stored records and through the split guard, on how many of the 142 each alfak build has a fit with a map and a forecast. The 142 stay out of every reading. The count and "this can favour KARST in A and B" stand in the report's first lines. Stage C has no such filter.

### 2.7 alfak-main's reconstructed values

They occur only in node predictions; maps hold table rows (RS 12; `kn_e2_run_alfak` writes `source = "table"` itself). So no forecast uses one, by construction. No check is made and no number here reads node predictions.

### 2.8 Seeds (Q3)

- Block 42 = 165000 + 100·41 + replicate: **169101 to 169110**; reserves **169131 to 169140** in ascending order.
- Replaced only for the truth-only reasons of CPL 12.1 (a level out of reach; the founder rule; more than 9 attempts). Reserves passed over for such a reason count too. **Cap 2**, a third is a stop. With stage C's 1 in 15 the chance of a third is about 2.5%; if the true rate were 2 in 15, about 14%.
- **Seed check** on these 20 seeds, before any landscape is built. Compared with: (i) the register, the design's blocks 1 to 28, the pilots' seeds and the design tables, as `kn_l2d_cpl_seed_check()` does; (ii) **new**: stage C's 25 seeds (169001 to 169015, 169031 to 169040) and their derived keys; (iii) **new**: the base seeds of stage M1, from the constants of its table builder `R/kn_l2d_m1_tables_Ver2.R`, and their derived keys. **One hit is a stop**; no reserve is taken for it and the builder does not move to another block.
- The replaced seeds, reasons and backgrounds are reported. Replacing a landscape that cannot reach a level changes which landscapes are studied.

### 2.9 `U4`'s start check (Q4)

- **Rule.** CPL 15.7 with one change. There: one base in two simulators. Here: the occupants of the **first two new slots** in KARST's simulator. The shares are the same: event-free, 5 levels × 2 bases × 9 designs = 90 data sets, 18 per level, oracle arm, 4 starts × 2 settings = 720 starts; "lower" by more than 0.01 against the standard-start fit; a miss at 6 or more of 18, at fewer than 15 readable, or for `U4a` by case (iii) of rule M.
- **Mark ‡** for a level missed on old or new seeds. Now: `U4a` at −0.5 and +0.25, `U4b` at −0.25. On the own landscapes the check gave no miss (`REP_L2d_stage6_Ver3.md`, 1 and 3 of 15).
- **Default.** A ‡ cell keeps its word and **counts** in 2.5. Its line and any overall answer resting on it add: "the fit of this form may depend on where it starts here". Beside: the overall answer without ‡ cells.
- **Reason.** The forecast is made from the fit the method gives a user, so the comparison is a true statement about the method as it runs. What ‡ puts in doubt is that the fit is the best one.
- **Alternative.** A ‡ cell does not count: then `U4a` and `U4b` cannot get "Yes" as things stand.
- **A new miss** is told to Tao and work goes on (the approved plan had a stop; this is part of Q4). At 3 misses in 10 places before, at least one in ten new places has a chance of about 97% if places are independent (derived here).
- **What waits:** 3.3 below.

### 2.10 What is reused, what is copied (Q5)

- **Reused unchanged:** libraries `lib_l2d_form3`, `lib_l2d_cpl_code`, `lib_l2d_cpl_rvsim`; engine `lib_alfak_dev_f93b2d2`; the image's alfakR (f93b2d2); the alfak-main library (4ad82b0); the plug-in files `R/kn_e2_*.R`; the runner `R/kn_run2_task.R`; the measures and the guards.
- **Marked copies** (6.3): new file, every changed line marked, sha256 of the original in the header.
- Stage C's protocol file is never made again.
- **Size rule (Q5).** Tao's ruling `log/ruling_l2d_cpl_fc_R2.txt` covers R2 of stage C only. Asked here: the same bound, 1e-12·max(1, |old|), for `f0`, `map$mean` and `ref_set$fitness` of (i) `N` made again for package E's 8 check data sets, and (ii) each added `N` against the stored target record of its data set. Every other field, the forecast included, identical.

**Field lists and one node rule for every other re-made record.**

| Record | Fields that must agree | Left out, and why |
|---|---|---|
| KARST fit, against stages 3 and 6 | `seed`, `seed_key`, `extra$as_alfak_seed`, `extra$rng`, `minobs`, `extra$l2d$reference`, `domain`, `status`, `convergence`, `map`, `prediction` (S4 4.4); for `U3`, `U4a`, `U4b` also the two build hashes | `U1`: build hashes, since it moves from `lib_l2d_form` to `lib_l2d_form3` |
| alfak fit, against package E | `seed`, `seed_key`, `extra$krig_seed`, `extra$build$build_id`, `minobs`, `status`, `map`, `prediction` | time, node, job, code hash |
| forecast **from the same stored fit** | the eleven fields of S4 9.3 | none |
| forecast from a **re-made** fit, against stage 6 | the same without `fit_ids`, and only where the two fits' `map` are `identical()` | `fit_ids` holds the fit file's sha256 and differs in every new file |

- **Node rule for fits** (S4 4.4): identical on the same known kind of node; on another known kind the same rows, columns and texts, numbers within 1e-8. Unknown kind with a difference: a failure.
- **Node rule for forecasts** (FC 6): `identical()`; if the nodes are of two kinds and it differs, the row is run once more on the stored side's kind and must then be identical.
- Forecasts whose maps differ within 1e-8 are counted and not compared: a last-digit difference may move a random path.

### 2.11 Coverage of the stored forecasts

- `K0`, `T`, `N` and `U2`: present for the frame, shown by stage 4. Open is only `Am` and `Ad`.
- **Step 1.1**, for each of the 4,576 rows: a completed fit and forecast record of `Am` and `Ad` (a recorded outcome counts as present); engine build, settings, 5 seeds, rate and parent equal to `K0`'s (FC 6 (b)); fit file as recorded (FC 6 (a)).
- Up to 10% of a build's rows missing: run under the new label with the alfak rows that 1.2's copies can make. More, or any mismatch: stop S-A4-2.

### 2.12 The span of the coupling levels

Not repaired and not judged again: 0.647 before the fits, 0.601 after, 0.743 required. Nothing is said about coupling outside about −0.6 to +0.05, and no trend sentence along the levels is made for A or B. The count at `str` (4 bases after the fits, 5 needed) may be repaired and is reported on 25 bases, with CPL 11.7's counts (10 bases, 200 one-sided units) beside.

## 3. The further points

### 3.13 Common support

- **Settled by the code.** The support of a target record is made from counts only: parent, drawn neighbours and R_d (`kn_e2_support()`). R_d holds every karyotype with 10 or more training cells, its neighbours and theirs. Both alfak builds' maps lie in it by their own rule (read by the reviewer in alfakR's source), and both fit plug-ins end the task as a defect if one karyotype lies outside. So stage C's stored targets, forecasts and scores stay valid when members are added, and nothing is extended. No target depends on a map.
- alfak-main asks for **more than** 10 cells, alfak-dev and KARST for 10 or more. So alfak-main's map can be smaller, lack the start cell, or not exist where the others have one. These are its recorded outcomes (2.6).
- **Check:** `extra$map_outside_Rd` is 0 in every fit record; for KARST forms FC 6 (c): the same karyotypes and start as `K0`. A failure is a defect: stop S-A4-6. Both hold by construction in a correct run; they test the wiring.
- All members are scored by the new unit step. For stored members the stored scores must come out again within the tolerance set of S4 8.3.

### 3.14 Choice of the alfak build (E1 8.1, unchanged)

- For the bases of fold j: the median over the bases of the **other** fold of the per-base mean of LS(`Ad`) − LS(`Am`), over units where **both** builds have a result. Above 0: `Ad`; below 0: `Am`; exactly 0 or fewer than 3 bases: `Ad`. The choice is held fixed in the bootstrap.
- **Units:** all units of the group that enter main cells: both simulators, both event conditions, all days and designs; not the hinge twin.
- **Group = landscape set × arm:**

| Group | Bases | Folds |
|---|---|---|
| own `pool3` | 23 | 12 + 11 |
| own `r1` | 30 | 15 + 15 |
| own `bg-G`; `bg-MG` | 9; 12 | 5 + 4; 6 + 6 |
| stage C, old and new seeds | 25 | old 8 + 7, new 5 + 5 |

- Order by SHA-256 of `L2A|fold|<group>|<base_seed>`, alternating 1, 2, on **planned** bases; in stage C separately within old and new.
- One build per fold and arm; it may not differ by level, rate, event or day. A choice per cell would rest on 3 or 4 bases at a single own rate.
- The readings of 15 and 10 bases use the choice made on all 25. How many bases were judged with each build is reported.

### 3.15 The ten new seeds, and what had been seen

| Reading | A and B | C and pairs of forms |
|---|---|---|
| all 25 | **main** | **main** |
| new 10 alone | beside | beside; the only data on which no form had been seen |
| old 15 alone | beside | beside; seen before |

- **Check: stage C's own numbers come out again.** Question C is also computed exactly as stage C did it: old 15 bases, event-free, both simulators, oracle arm, FC 5.3's unit list, 95%, FC 5.8's resample keys (`L2F|boot|<pair>|l2d_cpl|<set>|oracle|lit2|none|all|log_score`), pairs `U2-U0`, `U3-U0`, `U4a-U0`, `U4b-U0`, five levels: 20 rows. D, Γ, their intervals, the counts and FC's words must equal the stored rows (`l2d_cpl_fc_levels.tsv`, `l2d_cpl_20261220`): numbers within 1e-9·max(1, |v|), counts and words identical. One difference: no number is told until it is settled. These rows are the reprint beside the new reading.
- "Unseen" holds for the data of the ten seeds, not for the rules: these were written knowing the results below.
- **Seen before this file was written:** on stage C, the fits and forecasts of the default, `U2`, `U3`, `U4a`, `U4b` on the 15 old seeds, also by event, simulator and day; on the own landscapes, the forecasts of the default and `U2` on the whole frame and of `U3`, `U4a`, `U4b` on the pilot, with their place against neutral and the true landscape. **No comparison of a trend form with alfak** has been seen in this line.
- Default KARST against alfak on the own landscapes is what E1 8 was written for. **Statement of the main session, 2026-12-23:** in this line nobody has opened such a comparison on these landscapes. It exists in package E's records, and another line of the study makes one, whose files this line does not open. The memory index in the main session's context holds one line on an older simulation study that compared default KARST with alfak. The report repeats this statement.
- **Rules older than the forms' forecasts:** the words `better`, `worse`, `no difference`, the 10% margin, the bootstrap, E1's build choice. **New here:** the possible gain against alfak, 99%, the split of `open`, the main cells and their pooling, the overall answer, the unit list, the ‡ rule, the count gate. The report says so in one paragraph.

### 3.16 Simulators

- The main cells hold every unit of a base, from KARST's simulator and, for the five old bases that have it, alfak's. This is the approved reading, stage C's own way and that of the own landscapes. A base with two simulators still counts once.
- **Beside:** KARST's simulator alone (all 25 bases of one kind); alfak's alone (5 bases, `not read` by construction, sizes only). The report says that 20 of 25 bases come from KARST's own simulator only.

### 3.17 What the intervals can resolve

- **Known:** at 95%, half-widths in units of the 10% margin were: a form against the default at most 0.19 (`U4b` at +0.25); the true-landscape forecast against the default 1.5 to 3.1 on stage C's 15 bases, 1.3 on the own main cell, 2.4 on `r1`; the default against "no change" 0.9 to 2.6 on stage C (the review, from the same reports).
- **Not known:** the width of a form against alfak. A form and alfak share the counts, the start and nearly all karyotypes, so it may be narrower than these.
- **What follows:** `no difference` needs a half-width below 1. At equal spread the 99% interval is about 1.3 times as wide as the 95% one, and 25 bases instead of 15 narrow it by about √(15/25) = 0.77 (derived here). If the spread were that of true landscape against default, `no difference` could hardly be reached, and `better` would need roughly 17 to 31% of the possible gain.
- **If most main cells are open**, the report's first page says "these data do not decide whether KARST with a U form forecasts better than alfak". It gives for each main cell the difference, its interval and the largest advantage of either side that the interval still allows, in % of the possible gain. Never "about equal", "tends to" or "numerically better".

### 3.18 The hinge twin

180 of the 1,980 data sets: landscapes in which the copy-number effect is two straight lines meeting at the founder's copy number, built to test `U2`, beside the level −0.25. They are run with all members, as approved (about 260 CPU-hours), and enter **no** main cell and **no** build choice; they take their base's build. Shown beside −0.25 in the appendix. They have no new seeds.

### 3.19 The timing batch (step 2.3b)

- **40 data sets:** the first two bases by SHA-256 of `L2A|timing|<base_seed>` among stage C's 15 without the occupant of slot 1, which was cheaper than the rest; KARST's simulator; 5 levels × 2 event conditions; intervals 11 and 70 days at 220 cells.
- **Runs, both arms:** fits of `U1`, `Am`, `Ad` (240); forecasts of `U1`, `Am`, `Ad`, `N` (320). About 50 CPU-hours. They are rows of the main tables and are not run twice.
- **It decides** unit prices (alfak's per build), memory and time limit. No score is made or read.
- **Its estimate replaces section 7 as the reference for every later array.** "More than half above its own estimate": the sum of sacct `CPUTimeRAW` of an array is above 1.5 times the value logged for it before submission; looked at when a quarter of its tasks have ended (mean × all tasks) and at the end. Then nothing more is submitted, running tasks go on, Tao is told. If the new estimate of a stage is itself above 1.5 times section 7's, the same standing stop applies.

### 3.20 The forms against each other

- **Pairs:** all 15 pairs of `K0`, `U1`, `U2`, `U3`, `U4a`, `U4b`. The five with `K0` are question C. The other ten: `U1` with each of the four others; `U3` − `U2`, `U4a` − `U2`, `U4b` − `U2`; `U4a` − `U3`, `U4b` − `U3`; `U4b` − `U4a`.
- **Reading of the ten:** D with its 95% interval in the six main cells, on the main unit list with the same resamples, on 25, 10 and 15 bases; by day beside. One sign word: `higher`, `lower`, `no difference shown`. No margin word.
- They support no sentence about alfak and none about "the best form". 10 pairs × 6 cells are 60 readings; with no difference anywhere about 3 would show a sign by chance. Said under the table.
- Made by the scorer (1.2, 4.1), recomputed in 4.2, one table and one figure in the report.

## 4. Steps

The author of a step never audits it. One Opus agent at high effort at a time; code steps never two at once; arrays may run beside code steps; a Sonnet agent may run beside an Opus agent if they write different new files. The main session writes every gate file. Limits: 8.4.

**May overlap:** arrays 1.4 beside 2.1, 2.2, 3.1; arrays 2.3 beside 3.1, 3.2; 3.3 beside 2.3. **Never:** 1.2, 2.1, 3.1 with each other; 1.3, 2.2, 3.2, 4.3 with each other. **2.1 waits for 1.3's pass**, because it uses 1.2's scorer and task code. Stage 4 starts when all arrays have ended.

### Stage 1, own landscapes

| Step | Inputs | Outputs | Judged by | A failure means | Model · effort |
|---|---|---|---|---|---|
| 1.1 Coverage | stage 4's frame; package E's records of `Am`, `Ad`; the 142 data sets | coverage table; missing rows; counts on the 142; alfak-main's library folder and hashes, read **on the HPC**, where `log/run2_submissions/` lies (6.3) | 2.11 | stop S-A4-2 | Sonnet 5.5 · medium |
| 1.2 Code | the originals of 6.3; this file; FC 5, 6; S4 4.4, 9, 10 | marked copies; plug-in with `U1`; alfak rows; scorer (words, lines, overall answers, pairs) and tests | tests of section 5 | not handed to audit | Sonnet 5.5 · high |
| 1.3 Audit | 1.2's files and tests | audit log; gate file | no open finding that can change a number | back to 1.2, new version | Opus 5.5 · high |
| 1.4 Run | the gate; tables of 4 × 4,576 rows; missing alfak rows | 18,304 fits, 18,304 forecasts, unit records | first array = the pilot rows of stages 3 and 6, by the field lists of 2.10; then every row completed or with a recorded outcome | carry-over: stop S-A4-2; failures: S-A4-6 | Sonnet 5.5 · low |

### Stage 2, stage C's 1,980 data sets

| Step | Inputs | Outputs | Judged by | A failure means | Model · effort |
|---|---|---|---|---|---|
| 2.1 Code | the originals of 6.3; 1.2's scorer | copies that make `Am`, `Ad`, `U1`, `N` and the default arm; own protocol list | tests of section 5 | not handed to audit | Sonnet 5.5 · high |
| 2.2 Audit | 2.1's files | audit log; gate file | as 1.3 | back to 2.1 | Opus 5.5 · high |
| 2.3a Checks | the gate; package E's 8 check data sets (FC 6); stage 3's 30 `U1` check fits | alfak fits made again (both builds, both arms); stored alfak fits forecast again; `N` again; `U1` fits again | field lists and node rules of 2.10; Q5's bound for `N`'s inputs | stop S-A4-2 | Sonnet 5.5 · low |
| 2.3b Timing | 40 data sets | prices, memory, new estimates | 3.19 | stop S-A4-5 | Sonnet 5.5 · low |
| 2.3c Run | the rest of the tables | in all 3,960 `U1` and 7,920 alfak fits; 13,860 form, 7,920 alfak, 3,960 neutral forecasts; units | rows complete; 3.13; each `N`: `f0` and reference set equal to the stored target record (Q5's bound); one failed `N` is a stop | S-A4-2 or S-A4-6 | Sonnet 5.5 · low |

Default-arm forecasts are made for all six forms; their fits exist except `U1`'s. `T` is not run again: it uses the true rate in both arms.

### Stage 3, ten new seeds

| Step | Inputs | Outputs | Judged by | A failure means | Model · effort |
|---|---|---|---|---|---|
| 3.1 Seeds and tables | `R/kn_l2d_cpl_tables_Ver2.R`; the seed lists of 2.8 | the builder's copy with the changes of 6.4; seed-check record; tables | seed check clean; 100 landscapes, 100 populations, 900 data sets | a hit: stop S-A4-1 | Sonnet 5.5 · high |
| 3.2 Audit | 3.1's files | audit log; gate file | as 1.3; each change of 6.4 tested | back to 3.1 | Opus 5.5 · high |
| 3.3 Simulate and check | the gate | the order below, parts 1 to 4 | 2.8, count gate, 2.9 | S-A4-1, S-A4-3; N-A4-4 | Sonnet 5.5 · low |
| 3.4 Run | gates of 3.3 | the order below, part 5 | as 2.3c; for every `T` and target FC 6's C1, C3, C4 | one failed reference: S-A4-2; failures: S-A4-6 | Sonnet 5.5 · low |

**Order.**
1. Qualification, 100 populations, 900 data sets with truth objects.
2. **Count gate**, from counts and truth only: per level at least 6 of the 10 new bases with at least 3 usable data sets (of 18, both event conditions). Usable: valid truth on at least one of the three days; a karyotype with 10 or more training cells; a start cell in R_d; at least one cell inside the model's domain (`kn_cpl_domain()`, as the pre-fit step computes it). Truth is counted per day beside.
3. **First fit array:** all data sets of the first two slots, 180 data sets × 2 arms: six forms (2,160 fits) and both alfak builds (720 fits). It gives the standard-start fits that the start check needs.
4. **Start check** (2.9): 720 starts, then read by the main session, which writes its gate file with "passed" or the marks ‡.
5. Main arrays. At once after part 3: fits of the other eight slots for `U0` to `U3` and alfak; `T` with targets; `N`; forecasts of those members. **After the gate file of part 4 only:** the main fits of `U4a` and `U4b` and all their forecasts.

In all: 10,800 form and 3,600 alfak fits; 10,800 form, 3,600 alfak, 900 `T`, 1,800 `N` forecasts. The gate asks for 6 bases; the ten seeds alone need 8 for a 99% word. A level can pass and still have none.

### Stage 4, scores and report

| Step | Inputs | Outputs | Judged by | A failure means | Model · effort |
|---|---|---|---|---|---|
| 4.1 Score | unit records; the audited scorer | tables of A, B, C, pairs, places, counts, build choices; the 200,000 reading | complete; stored scores come out again (3.13); stage C's 20 rows come out again (3.15) | no number is told | Sonnet 5.5 · low |
| 4.2 Recompute | unit records; own code, not the scorer | its own tables | main cells, pairs, **and every reading that can enter the first lines** (2.5): values within 1e-9·max(1, \|v\|), words, lines and overall answers identical | no number is told until settled | Sonnet 5.5 · medium |
| 4.3 Report | the checked tables; the statement of 3.15 | `report/REP_L2d_forecast_vs_alfak_Ver1.md`, figures | layout below | back to the author | Opus 5.5 · high |
| 4.4 Check numbers | report and tables | a list, number by number | every number traced; required sentences present | corrected in Ver2 | Sonnet 5.5 · medium |
| 4.5 Gate note | all of it | `log/G-L2d-4.md`; stop for Tao | | | main session |

**Report layout.** First lines: the single answer; the overall answer per form; what 2.5, 2.6 and 2.1 put into the first lines. Then the six main cells: line, size, interval, % of possible gain, place against neutral. Then per landscape set one table: rows = rate or level, columns = days 11, 26, 70, one block per member. Plain names; codes only in the appendix. Figures: differences with intervals by level or rate, one panel per day, all members together. No summed counts of wins; the overall answer counts landscape sets, not wins, and always names them.

## 5. Checks before a number is told

1. **Identity of what is reused.** sha256 of each sourced file, library list and engine against the lists in force: `stage4_code_set_in_force_v3.txt`, `code_set_s6_v6.txt`, `code_set_cpl_v6.txt`, `code_set_cpl_fc_v5.txt`. The files in none of them are held to the hashes of 6.3 and to the code hashes that package E's alfak run records carry (`cmp:runner_hash`, `cmp:method_hash`, `cmp:library_hash`). A difference is a stop for that step.
2. **Reuse of stored forecasts:** FC 6 (a), (b), (c).
3. **Split guard:** every table through `R/kn_split_guard.R`, development rows only. A sealed row stops the whole line.
4. **Audit before sync:** no new code on the HPC before its audit has passed and the gate file holds the sha256 of each file.
5. **Tests on data of the real shape** (made-up numbers, real columns and layout), at least:
   - every combination of words in A and B (the six words and `not read`) and in C (these, `fail`, `not_readable`) gives exactly one line; every case worked through in 2.3; every row of the overall table; K from 0 to 6; two forms with different answers;
   - each word of 2.1 reached and just missed; Γ's interval touching 0 and below 0; a word that differs at 95% and 99%, and at 10,000 and 200,000 resamples;
   - 5, 6, 7, 8, 9 and 10 bases; a base with two simulators; a ‡ cell; `r1` with one run for both arms;
   - a missing map; no start cell for one method only; one build missing, chosen and not chosen; both sides missing;
   - the build choice where the medians of two builds and the median of their differences disagree; a tie; 2 bases;
   - a sealed row refused; a label of another stage refused; more than 4 hours refused.
6. **Protocol hash file** per label: every sourced file, script, library list and task table. Each task checks it first.
7. **Independent re-computation** (4.2).
8. **Failures:** more than 5% final failures of one member, or more than 5% recorded engine errors where the default has none: stop (S4 9.7; FC, S-CF 3).

| Tolerance | Value | Fixed in |
|---|---|---|
| re-made fits; forecasts | 2.10's lists and node rules | S4 4.4; S4 9.3, FC 6 |
| neutral inputs | 1e-12·max(1, \|old\|) | 2.10 (Q5) |
| stored scores again | the set of S4 8.3 | S4 8.3 |
| stage C's 20 rows of question C again | 1e-9·max(1, \|v\|); counts and words identical | 3.15 |
| parts of a unit; recomputed values | 1e-9; 1e-9·max(1, \|v\|) | FC 6 |

## 6. Labels, seeds, job names, files

### 6.1 Labels

| Label | For | Job names |
|---|---|---|
| `l2d_a4own_<date>` | stage 1 | `kn2_l2d_a4o_*` |
| `l2d_a4cpl_<date>` | stage 2 | `kn2_l2d_a4c_*` |
| `l2d_a4new_<date>` | stage 3 | `kn2_l2d_a4n_*` |

`<date>` = yyyymmdd of the first submission. None is in use (`l2d_s3_20261218`, `l2d_s4_20261219`, `l2d_s6_20261220`, `l2d_s6r_20261220`, `l2d_cpl_20261220`, `…x`, `…t`). Each copy accepts only its own pattern. Results under `results_hpc/l2d/<label>/`, logs under `log/L2d_a4/`. Old folders are read only; a label is never overwritten.

### 6.2 Ids and random numbers

- Ids as in RS. Fit variants `L2d-U1` … `L2d-U4b`, forecast variants `F-L2d-U0` … `F-L2d-U4b`, new `F-L2d-U1`. alfak: methods `alfak-main`, `alfak-dev`, fit variant `default`, forecast variant `none`, as package E.
- Fit seeds `fit|<dataset_id>|<method>|<variant>`; engine seeds `E1|forecast_abm|<dataset_id>|<i>`, 5 replicates, shared by all members of a data set.
- New keys: `L2A|boot|<cell>|<reading>` (with `|200k` for the second look), `L2A|fold|<group>|<base_seed>`, `L2A|timing|<base_seed>`. All members of a cell share the resamples. Only the reproduction of stage C's rows (3.15) uses FC 5.8's keys.

### 6.3 Files to copy or reuse

| Part | Originals (versions in force) |
|---|---|
| own landscapes, fits | `R/kn_l2d_s6_tasks_Ver3.R`, `R/kn_l2d_s6_plugins_Ver2.R`, `R/kn_l2d_s6_checks_Ver2.R`; `hpc/l2d_s6_submit_Ver4.sh`, `hpc/l2d_s6_array_task_Ver4.sh`, `hpc/l2d_s6_job_Ver4.sh`, `hpc/l2d_s6_job_submit_Ver4.sh` |
| own landscapes, forecasts | `R/kn_l2d_s6_fc_lib.R`, `R/kn_l2d_s6_fc_plugins.R`, `R/kn_l2d_s6_fc_task.R`, `R/kn_l2d_s6_fc_make_tasks_Ver2.R`, `R/kn_l2d_s6_fc_units_Ver4.R`, `R/kn_l2d_s6_fc_score_Ver4.R`; `hpc/l2d_s6_fc_submit_Ver5.sh`, `hpc/l2d_s6_fc_array_task_Ver5.sh`, `hpc/l2d_s6_fc_prep_Ver4.sh`, `hpc/l2d_s6_fc_job_Ver5.sh`, `hpc/l2d_s6_fc_job_submit_Ver5.sh` |
| new seeds, data | `R/kn_l2d_cpl_tables_Ver2.R`, `R/kn_l2d_cpl_population_task_Ver2.R`, `R/kn_l2d_cpl_dataset_task_Ver2.R`, `R/kn_l2d_cpl_truth_task_Ver2.R`, `R/kn_l2d_cpl_qualify_Ver2.R`, `R/kn_l2d_cpl_task_common_Ver2.R`, `R/kn_l2d_cpl_prefit_Ver2.R`; reused unchanged: `R/kn_l2d_cpl_landscape.R`; `hpc/l2d_cpl_submit_Ver2.sh`, `hpc/l2d_cpl_array_task_Ver2.sh`, `hpc/l2d_cpl_job_Ver3.sh`, `hpc/l2d_cpl_job_submit_Ver3.sh` |
| stage C and new seeds, fits | `R/kn_l2d_cpl_fit_tasks_Ver3.R`; `hpc/l2d_cpl_fit_submit_Ver3.sh`, `hpc/l2d_cpl_fit_array_task_Ver3.sh`, `hpc/l2d_cpl_fit_job_Ver4.sh`, `hpc/l2d_cpl_fit_job_submit_Ver4.sh` |
| stage C and new seeds, forecasts | `R/kn_l2d_cpl_fc_lib_Ver3.R`, `R/kn_l2d_cpl_fc_plugins_Ver3.R`, `R/kn_l2d_cpl_fc_task_Ver3.R`, `R/kn_l2d_cpl_fc_make_tasks_Ver3.R`, `R/kn_l2d_cpl_fc_units_Ver3.R`, `R/kn_l2d_cpl_fc_score_Ver4.R`, `R/kn_l2d_cpl_fc_refcheck_Ver3.R`; `hpc/l2d_cpl_fc_submit_Ver3.sh`, `hpc/l2d_cpl_fc_array_task_Ver3.sh`, `hpc/l2d_cpl_fc_prep_Ver3.sh`, `hpc/l2d_cpl_fc_job_Ver4.sh`, `hpc/l2d_cpl_fc_job_submit_Ver4.sh`, `hpc/l2d_cpl_fc_state.sh`, `hpc/l2d_cpl_fc_protocol_list_Ver4.txt` |
| alfak and runner, reused as they are, in no code list | `R/kn_run2_task.R` 63d2a608; `R/kn_e2_fit.R` 86c4cccb. In a list already: `R/kn_e2_plugins.R` 02d531c8, `R/kn_e2_lib.R` 0327eb52, `R/kn_e2_forecast.R` 0e24374f |
| how package E ran alfak, to read, not to run | `hpc/run2_array_task.sh` 7e3c4141, `hpc/run2_submit.sh` 7e1244a2 |

**Changes the copies need, besides label, job name and file names.**
- **`U1`.** Stage 6's plug-in has none. Add it from `R/kn_l2d_form_plugins_Ver2.R`; run on `lib_l2d_form3`.
- **alfak fits.** The fit task maker makes no alfak row and the fit array script fixes method `karst` and library `lib_l2d_form3`. The copies take the method from the row's table: `karst` → the new plug-in, `lib_l2d_form3`; `alfak-dev` → `R/kn_e2_plugins.R`, no extra library (the image's alfakR); `alfak-main` → `R/kn_e2_plugins.R`, the alfak-main library first. One array per method.
- **The alfak-main library folder** is named in none of the files the author may read. Step 1.1 takes it from the line "libraries:" of package E's submission record for `fit / alfak-main` in `log/run2_submissions/` on the HPC (the folder is not in the local study folder), and its hash from the run records. The plug-in refuses any other build.
- **alfak forecasts.** The forecast plug-in registers `karst` and the references only. The copy adds `kn_e2_forecast_fit_plugin("alfak-dev")` and `("alfak-main")`, variant `none`, under the pinned engine.
- **Fit root from the row** (S4 8.2): forecasts of `U0`, `U2`, `U3`, `U4a`, `U4b` on stage C's data read the fits of `l2d_cpl_20261220`; those of `U1` and alfak the new label.
- **Neutral, default arm:** the forecast task maker refuses them; the copy allows them.
- **Paths into the container:** package E's array script does not pass `KN_RUN2_OUT`, `KN_RUN2_DATASETS`, `KN_RUN2_NODES`; stage C's fit script does. So stage C's is the one to copy.
- **Queue:** scripts that name qos xxlarge or 12 hours go through `hpc/qos_xlarge_v2/sbatch` and refuse more than 4 hours.

### 6.4 Changes to the table builder for the new seeds (step 3.1)

As it stands, `--block 42` makes 15 bases with ABM-alfak on five and the twin, 1,980 data sets. The marked copy changes:

1. block 42, `block_ids` "CPL42" (now fixed text "CPL41"), and `--seeds-only` checks this block;
2. slots 1 to 10 in place of 1 to 15; reserves 31 to 40;
3. no ABM-alfak (the column `alfak` is FALSE in every landscape row, so no such population is made); no twin;
4. asserted counts 100 landscapes, 100 populations, 900 data sets; first stage (slots 1 and 2) 20, 20, 180;
5. the stage "timing" (slot 1) becomes "first" (slots 1 and 2), also in the fit and forecast task makers;
6. cap 2: the builder's copy passes `cap = 2` to `kn_cpl_select_bases()`, whose default is 3; `R/kn_l2d_cpl_landscape.R` itself stays unchanged;
7. a seed-check hit stops; it takes no reserve;
8. a block in use stops; no move to the next block;
9. the comparisons (ii) and (iii) of 2.8.

Unchanged and tested to be so: the landscape code, share, levels, solve size, keys, days and nine designs. The landscape of an old seed built by the copy must have the stored `table_sha256`.

## 7. Prices (CPU-hours)

### 7.1 Unit prices

| Item | Price | Kind and source |
|---|---|---|
| KARST fit, stage C | 0.0245 | measured, `log/L2D_hpc_actual.md` |
| form forecast, own; stage C | 0.0262; 0.0363 | measured: stage 4's array (120.05 / 4,576); 359.8 / 9,900 |
| own fits `U1`, `U3`, `U4a`, `U4b` | 0.0192, 0.0248, 0.0279, 0.0287 | measured on pilots (stage 3 and 6 reports), scaled |
| alfak fit, both builds together | 0.0131 | approved plan's line (sacct, 31,416 tasks per build); not in the two files the author reads |
| **alfak forecast on stage C** | **alfak-dev 0.138; alfak-main 0.110** | transferred, see below |
| neutral, stage C | 0.304 | 0.0945 × 0.331 / 0.1028; package E's and stage M1's ratios to `T` (0.92, 0.89) agree |
| `T`, stage C | 0.331 | measured |
| population, data set and truth | 0.014 | measured |
| units and scores per data set, own; stage C | 0.0076; 0.021 | measured, scaled for the added members |

**The alfak forecast price.** No alfak forecast has run on stage C.
- **Evidence** (`log/L2D_hpc_actual.md`, 2026-12-23 02:09 EST; sacct, 31,416 tasks per method on package E's runs): KARST 0.0227, alfak-dev 0.0863, alfak-main 0.0686 CPU-hours per forecast. So 3.8 and 3.0 times a KARST forecast. Over arrays with equal row counts the ratio was 3.0 to 4.7 and 2.0 to 3.8, leaving out the cheapest arrays (about 0.004 per KARST forecast).
- **Expected:** a KARST form's measured price on stage C times the ratio over all tasks: 0.0363 × 3.80 = 0.138 and 0.0363 × 3.02 = 0.110.
- **Upper:** the highest ratio of an array, times 1.5: 0.0363 × 4.7 × 1.5 = 0.256 and 0.0363 × 3.8 × 1.5 = 0.207.
- **Assumed:** that the ratio carries over to stage C. Why alfak's forecasts cost more on the same engine is not known. r2 had assumed that they cost the same; the records contradict it.

### 7.2 Per stage

| Stage | Parts | Expected | Upper |
|---|---|---|---|
| 1 | fits 460; forecasts 480; units 21; checks 5 | **966** | 1,463 |
| 2 | `U1` fits 97; alfak fits 52; form forecasts 503; alfak forecasts 982; neutral 1,204; units 42; checks 10 | **2,890** | 5,348 |
| 3 | seeds and data 17; form fits 265; start check 23; alfak fits 24; form forecasts 392; alfak forecasts 446; `T` 298; neutral 547; units 19; checks 10 | **2,041** | 3,533 |
| 4 | tables, 200,000 resamples, re-computation | **10** | 20 |
| All | | **about 5,900** (5,907) | **about 10,400** (10,364) |

Upper = 1.5 × measured, 2 × transferred or assumed, alfak forecasts as in 7.1. The transferred prices of alfak's and the neutral forecasts carry about 3,180 of the 5,907; the timing batch replaces them. Not in the table: stored alfak rows found missing in 1.1, at most about 80 at the 10% limit.

### 7.3 Against the approved 5,360

| Cause | Difference |
|---|---|
| alfak forecasts on stage C at 0.138 and 0.110, not at the own landscapes' 0.0863 and 0.0686 | about +535 |
| stage 1: unit tasks paid once; forms' forecasts at the measured price | about −85 |
| form forecasts on stage C at 0.0363, not 0.037 | about −20 |
| units of the added members; neutral at 0.304, not 0.30 | about +70 |
| start check, seed work, checks, stage 4 | about +55 |
| Sum | about +550 |

## 8. Stops, gate, what stays fixed

### 8.1 Stops for Tao

| Stop | When | What Tao decides |
|---|---|---|
| S-A4-0 | now | this file by sha256; Q1 to Q6 |
| S-A4-1 | a new seed is in use; a third replacement is needed | another block or seeds; a higher cap; fewer than ten seeds; or stage 3 is given up |
| S-A4-2 | stored records missing (more than 10%) or not matching; a re-made check differs; a reference fails | whether a defect is at work; run the member anew under the new label, or leave it out and say so |
| S-A4-3 | the count gate is missed at a level | go on with that level marked, take reserves as added seeds, or drop the new seeds at that level |
| S-A4-5 | an array more than half above its estimate, or a stage's new estimate more than half above section 7 | go on at the new price, cut a part (first candidates: the default arm of neutral, the hinge twin), or stop |
| S-A4-6 | more than 5% failures of one member; a form's map with other karyotypes than the default's; a karyotype outside R_d; a sealed row | defect or not. If a defect: new code version, own audit, new label part. If none: the failures stand and are reported |
| G-L2d-4 | the end | 8.2 |

**N-A4-4, a notice and not a stop** (if Q4's default holds): `U4`'s start check is missed; Tao is told which levels are marked, and work goes on. The standing stops of `PLAN_L2d.md` section 11 hold as well.

### 8.2 The final gate, G-L2d-4

Tao decides: which forms stay; whether and with which words the overall answer may be used, for which landscapes, with the addition on neutral; whether an open answer is worth more seeds; whether anything goes to a confirmation on unseen data. The gate note gives words and sizes and recommends no form.

### 8.3 What stays fixed

`PLAN_L2d.md` section 2; Amendments 1 to 3 where this file does not change them; the residual prior (default Gaussian); E1's engine and measures; development simulations only, no real data, no sealed input; no change to the karst package, no commit, no push; new files only.
**Changed for these comparisons only:** 99% intervals for A and B, where the approved plan had 95% (Q2); 25 bases in place of 15; `U1` joins the forms; stage C's main cells hold both event conditions unless Q6 is answered otherwise (stage C's own report read event-free data; its words are reprinted beside); two bases in one simulator for the start check.

### 8.4 Limits of every submission

qos **xlarge**, never xxlarge; at most 4 hours; through `hpc/qos_xlarge_v2/sbatch`; one row per task; its own add-hours monitor. Estimate into `log/L2D_hpc_estimates.md` before, sacct use into `log/L2D_hpc_actual.md` after. No CPU-hour cap. NODE_FAIL tasks are never resubmitted. On a login node nothing over 15 minutes and nothing multi-core. One heavy R process on the Mac.

## 9. Can a rule be met or missed by construction?

| Rule | Answer |
|---|---|
| A and B on the own landscapes | **tilted towards KARST**: the frame holds only data where the default KARST fit succeeded (142 left out). Neither version of 2.6 shows it; the count of 1.1 only gives its size |
| `better`, `worse`, `no difference` for A and B | none forced; all three impossible where alfak is as good as the true landscape, and then `ahead` or `behind` can still be given |
| `no difference` for C | easily reached, because the forms' maps are nearly alike; a true statement about forecasts, not about the fits |
| 99% for A and B | makes every firm word harder, never easier, and the same for both |
| "The form makes the difference" | needs the default shown to be `no difference`, `worse` or `behind`; with wide intervals A is often `not decided`, and then the sentence cannot be written even if the form is the reason. It errs against crediting the form |
| overall "Yes" | missed as soon as one of six cells is open or cannot be read; with wide intervals the likely answers are "In part" and "Not shown". That is said with the answer |
| 8 bases | alfak's simulator alone (5 bases) and own `lit2` (7) always miss it |
| chosen build | can be the worse one in one cell; both are shown |
| main unit list | a member that fails often shrinks it for everyone; counts and second version stand beside |
| `U4`'s start check | not forced, but at least one new miss is nearly sure (97%) |
| check (c), support, `source = "table"` | met by construction in a correct run; they test the wiring only |
| count gate | can be missed at `str`; not forced. Independent of every fit |
| ten seeds alone | never more than 10 bases; the 99% word fails if three are lost |

## 10. Numbers and their kind of evidence

| Number | Kind | Source |
|---|---|---|
| 2,828; 4,576; 142 (140 at `lit3`) | count of records | `REP_L2d_stage4_Ver2.md` 8; S4 |
| 1,502 main; 720; 606 (246 and 360) | count of data sets; the last four by subtraction from 895 + 669 + 658, 293 + 313, 1,080 at `r1` | `REP_L2d_stage4_Ver2.md`, frame and outcome table |
| with the event: −0.65, −0.08, −0.10, −0.02 at −0.5 to +0.25, none at `str` | measured | `REP_L2d_coupling_Ver6.md`, first page |
| 1,980; realised coupling; span 0.647, 0.601; 0.743 | count; measured; rule | `REP_L2d_coupling_Ver6.md`; CPL 11.6 |
| position −0.260 [−0.415, −0.106]; 1.089 | development estimate | `REP_L2d_stage4_Ver2.md` 4.4 |
| half-widths of 3.17 | development estimates | the two reports; the review, check 4 |
| start check 3 of 10; 1 and 3 of 15 | count | coupling report, first page; stage 6 report |
| 10% margin, 10,000 resamples, 6 bases, build choice | rule in force | FC 5.2; E1 7, 8.1 |
| 99%, 8 bases, main cells, overall answer, cap 2, 10% missing rows, count gate | **rule set here** | sections 2 to 4 |
| wrong exclusions 1.4% to 3.1% | trial on random numbers | the review, check 3 item 6 |
| 97%, 2.5%, 14%, 6 to 9%, 0.77, 1.3, 17 to 31% | derived | 2.5, 2.8, 2.9, 3.17 |
| prices | as marked | section 7 |

## 11. Still to be checked

1. Coverage of `Am`, `Ad` and the count on the 142 (1.1).
2. The alfak-main library folder and hashes (1.1).
3. Stage M1's seed list: its builder was not on the author's list (3.1).
4. The alfak and neutral prices on stage C (2.3b).
5. The chances of 2.5 and 2.9 assume independent cells and places.

## 12. Files it creates

- `R/`, `hpc/`: marked copies of 6.3 and 6.4 with `l2d_a4` in their names; one scorer with tests; one re-computation script.
- `results_hpc/l2d/l2d_a4own_<date>/`, `l2d_a4cpl_<date>/`, `l2d_a4new_<date>/`: tables, protocol file, fits, forecasts, units, scores; for the new seeds also populations, data sets, truths.
- `results_local/l2d_a4_dev/`: code lists in force, checked tables.
- `log/`: one log per step (`L2D_A4_<step>.md`), `gate_l2d_a4_*.txt`, `L2d_a4/`, `G-L2d-4.md`; new lines in the two HPC price logs.
- `report/REP_L2d_forecast_vs_alfak_Ver1.md` with figures (PDF and PNG). `briefs/`: one brief per step.

## 13. Changes

### 13.0 Changes from r3

| Item | What changed | Where |
|---|---|---|
| R1 | the first page asks, as 2.1 does, that the true-landscape forecast is shown to beat the comparator, and it has the word "not read" | first page; 2.1 |
| R2 | one overall rule for sets not read: none read is "No answer"; "Yes" and "No" need all six; the answers name the sets not read. The rule for forms with different answers is on the first page | first page, 2.5, 9 |
| R3 | wording for C = `fail` and `not_readable`, and their reason sentence; `not read` for A; one case worked through | first page, 2.1, 2.3 |
| R4 | Q2 says that 99% changes the approved 95%, for the default too, and why | first page, 2.2, 8.3 |
| R5 | restored: stage C's 20 rows of question C must come out again with FC 5.8's keys; no minimum of units per base. Listed in 13.2: the addition in 2.12. Corrected: section 5 point 5; row M1 of 13.2 | 2.5, 3.15, step 4.1, 5, 6.2, 13.2 |
| Remarks | `U1` is not among the forms that scored below neutral; `log/run2_submissions/` is read on the HPC; the 95% column below 8 bases | first page; 1.1, 6.3; 2.2, 2.5 |

### 13.1 Changes from r2

| Item | What changed | Where |
|---|---|---|
| 1 | alfak forecast on stage C priced per build from the records: 0.138 and 0.110 expected, 0.256 and 0.207 upper; all sums new | first page, 3.18, 3.19, 7 |
| 2 | event data in the main cells is now question Q6, with what each answer means | first page, 2.5, 8.1, 8.3 |
| 3 | the own main set named with its counts: 1,502 of 2,828, landscapes with a driver event at the higher rates; the groups glossed | first page, 1, 2.5, 10 |
| 4 | "The form makes the difference" only where the default is `no difference`, `worse` or `behind`; `not decided` has a sentence of its own; two cases worked through | first page, 2.3, 9 |
| 5a | Q4 says that the approved plan had a stop there | first page |
| 5b | the main session's statement on what was seen; item 5 of section 11 dropped | 3.15, step 4.3, 11 |

### 13.2 Changes from the first version to r2

Items changed again in r3 are marked (r3).


| Finding | What changed | Where |
|---|---|---|
| M1 | one line from B, A, C plus a reason; "the form makes the difference" only where the default is `no difference`, `worse` or `behind` (r3) and C is `better` | first page, 2.3 |
| M2 | A and B both at 99% (D and Γ), C at 95%, places at 95%; the same on the first page | first page, 2.1, 2.2 |
| M3 | `open` split into `ahead`, `behind`, `not decided`; signs are read also where there is no room | first page, 2.1 |
| M4 | only six main cells carry an answer; overall answer for every mix | first page, 2.5 |
| M5.1 | carried: both event conditions in the main cells (r3: now Q6) | 2.5 |
| M5.2 | carried: E1 8.1 word for word, with its unit set | 3.14 |
| M5.3 | carried: every missing forecast scored as "no change", also without a start cell | 2.6 |
| M5.4 | carried: the main list needs the chosen build only | 2.6 |
| M5.5 | told on the first page | first page |
| M6 | all 15 pairs, their reading, table and step | 3.20 |
| M7 | first lines, section 9, count in 1.1; the 142 stay out | first page, 2.6, 9 |
| M8 | the mark's effect and the 97% beside Q4; default: a marked set counts | first page, 2.9 |
| M9 | four field lists, two node rules; stored fits forecast again apart from re-made fits | 2.10 |
| M10 | nine changes to the table builder | 6.4 |
| M11 | first fit array, start check, main arrays in order; only `U4a` and `U4b` wait | stage 3 |
| S1 | support extension out; one check with a stop | 3.13 |
| S2 | 8 bases called a floor; 200,000 resamples; re-computation of all first-line readings | 2.1, 2.2, 4.2 |
| S3 | first page says only that the width is not known; 3.17 corrected (0.19, `U4b`; 17 to 31%) | first page, 3.17 |
| S4 | position and difference told apart | 2.4 |
| S5 | question dropped: both simulators are pooled, as approved; KARST's alone beside | 3.16 |
| S6 | full list of what was seen and which rules are new | 3.15 |
| S7 | called a change | 2.9, 8.3 |
| S8 | runner, alfak plug-ins, library folder, changes to the copies; 1.2 makes the alfak rows | 6.3, 1.1, 1.2 |
| S9 | C1, C3, C4 on each new `T`; `N` against the target record; one failed reference stops | 2.3c, 3.4 |
| S10 | sources named; stage C's and M1's seeds added | 2.8 |
| S11 | domain added; valid truth on at least one day | stage 3, part 2 |
| S12 | what Tao decides; S-A4-4 is now the notice N-A4-4 | 8.1 |
| S13 | coupling, interval, neutral explained; "the study's own"; the twin is no longer a question | first page, 3.18 |
| S14 | sources and basis given; alfak forecast price changed (r3) | 7.1 |
| no finding | added in 2.12: CPL 11.7's counts (10 bases, 200 one-sided units) are reported beside. Removed in r2 and restored in r4: the check with FC 5.8's keys; the rule on units per base | 2.12, 3.15, 2.5 |
| R1, R4 of the review | said as met by construction; the `source` check dropped | 2.7, 3.13, 9 |
| R2, R3, R5, R6, R7, R8 | taken | 2.11; 2.6; 1; stage 3; 5; 4 |
| Questions | Q1 to Q5 stay, Q4 rewritten, Q2 and Q3 shorter; Q6 (simulator), Q7 (twin), Q8 (price stop) dropped: the approved plan or a standing rule already answers them | first page |
