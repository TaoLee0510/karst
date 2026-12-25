# Line L2d, Amendment 4: do KARST's forecasts with a U form beat alfak's?

Author: agent `L2D_A4`, 2026-12-23. Basis: `log/L2D_A4_plan_approved.md` (sha256 e5a70ca7…), which Tao approved on 2026-12-23. This file makes that plan exact and changes none of its points. No code, no new base seed and no job before Tao approves this file by its sha256.

## First page, for Tao

**The question.** KARST estimates how much fitness each extra or missing chromosome copy costs. The "U forms" are six ways of doing this step. `U0` is today's default. `U1` gives all these effects one shared scale. `U2` and `U3` stop a chromosome's gain data from moving the estimate of its loss (`U2` only at the reference copy number, `U3` everywhere). `U4a` and `U4b` let the data decide how far one copy step continues the last one. You want to know: **with a U form, does KARST forecast better than alfak?**

**Three questions, always answered apart.**
- A. Is default KARST better than alfak?
- B. Is KARST with a U form better than alfak?
- C. Is the U form better than default KARST?

"With U better than alfak" rests on B. "Better **because of** U" needs B and C together. If A and B are "better" and C is "no difference", the advantage is KARST's own and is there without U.

**What is run.**

| Landscapes | Exists | Is added |
|---|---|---|
| The study's own (2,828 data sets; three missegregation rates and the lowest rate 5e-5) | default, `U2`, both alfak builds, neutral, true landscape | `U1`, `U3`, `U4a`, `U4b` |
| The coupling study, "stage C" (1,980 data sets, 15 base seeds, five coupling levels, one missegregation rate) | fits of five forms, forecasts at the true rate | `U1`, both alfak builds, the neutral forecast, all forecasts at the default rate |
| Ten new base seeds of the coupling study (900 data sets) | nothing | everything |

All methods get the same data, the same forecast engine and the same random numbers. Forecasts are read at days 11, 26 and 70.

**How a word is given.** Alfak is the better of its two builds, chosen on one half of the base seeds and judged on the other half. "Possible gain" is the score of a forecast from the true landscape minus alfak's score. The interval comes from resampling whole base seeds.
- **Better**: the interval lies above 0 **and** the difference is more than 10% of the possible gain.
- **Worse**: the mirror image.
- **No difference**: the whole interval lies within plus or minus 10% of the possible gain.
- **Open**: anything else. Open does not mean equal.

Every sentence also says whether the method beats the **neutral forecast** (all karyotypes equally fit). On your own landscapes the default and the forms scored below it on average, so "better than alfak" can be true of a forecast that is worse than assuming nothing.

**What each answer lets us say.**

| B (form against alfak) | C (form against default) | Sentence |
|---|---|---|
| better | better | With this form KARST forecasts better than alfak, and the form adds to it. |
| better | no difference | KARST forecasts better than alfak with this form; the form does not add to it. |
| better | open | KARST forecasts better than alfak with this form; whether the form adds is not known. |
| better | worse | KARST forecasts better than alfak, but the form costs part of the advantage. |
| no difference | any | With this form KARST and alfak forecast equally well, to within 10% of the possible gain. |
| worse | any | With this form KARST forecasts worse than alfak. |
| open | any | These data do not decide it; the report gives the size and what the interval excludes. |

**A warning on "open".** Intervals between unlike methods were wide so far: about 1.3 to 3 times the 10% margin on each side. If form against alfak is as wide, "no difference" is nearly out of reach, and "better" needs an advantage of roughly 13 to 24% of the possible gain, more under the stricter intervals of Q2 (section 3.17).

**What it cannot show.** These are simulations used for development. The intervals are not a confirmation, and nothing here says how the methods do on real data.

**Price.** Expected about 5,730 CPU-hours, upper about 10,200. The approved plan said about 5,360 (section 7 explains the difference).

**What you decide now** (details in section 2; "default" is what happens if you just approve):

| No. | Question | Default |
|---|---|---|
| Q1 | Possible gain against alfak: true landscape minus alfak, or minus the KARST default? | minus alfak |
| Q2 | Five new forms are five chances to win: stricter intervals for all, or one form named in advance? | stricter intervals (99%), no form named |
| Q3 | New seeds 169101 to 169110: is a seed found already in use a stop? At most how many replacements? | stop; at most 2 |
| Q4 | If `U4`'s starting-point check is missed again: stop only to tell you, or drop the cell? | stop, tell you, go on with the cell marked |
| Q5 | Accept differences below 1e-12 in the neutral forecast's inputs (rounding between computers)? | yes, inputs only; forecasts must be identical |
| Q6 | Main reading of the coupling study: only the KARST simulator, which all 25 seeds have? | yes; both simulators shown beside |
| Q7 | Run the 180 "hinge twin" data sets too (about 250 CPU-hours)? They enter no main comparison. | yes, as approved (1,980) |
| Q8 | Stop also when the timing batch puts a stage above 1.5 times its expected price here? | yes |

## 1. Words used below

- **Member**: one forecast source. `K0` = default KARST (`U0`); `U1`, `U2`, `U3`, `U4a`, `U4b` = the five other forms; `Am`, `Ad` = alfak-main, alfak-dev; `N` = neutral; `T` = from the true landscape; `P` = "no change" (the parent cells). `A*` = the alfak build chosen by cross-fitting.
- **Arm**: `oracle` = the method is given the population's own missegregation rate (main); `default` = it is given 5e-5 (beside). At rate `r1` (5e-5) both are the same run.
- **Own landscapes**: stage 4's frame, 2,828 data sets, 4,576 (data set, arm) rows (`report/REP_L2d_stage4_Ver2.md`). Rates `lit1` 1.1e-4, `lit2` 4.9e-4, `lit3` 2.2e-3, `r1` 5e-5. Main cell `pool3` = `lit1` to `lit3`, 23 bases.
- **Stage C**: 1,980 data sets, rate `lit2` only, levels `str`, `m0p50`, `m0p25`, `p0p00`, `p0p25` with realised coupling −0.593, −0.537, −0.314, −0.152, +0.054 (`report/REP_L2d_coupling_Ver6.md`).
- **New seeds**: the 900 data sets of stage 3 below.
- **Unit**: one data set at one forecast day in one arm. **Base**: one base seed; the thing that is resampled.
- **Score**: log score LS of E1 2.1 (`design/E1_FORECAST_MEASURES.md`), against the true population, higher is better.
- Short names of notes: **E1** (above), **RS** = `design/RECORD_SPEC.md`, **FC** = `design/D2d_COUPLING_FC_r4.md`, **CPL** = `design/D2d_COUPLING_r2.md`, **S4** = `design/D2d_STAGE4_r2.md`, **A3** = `PLAN_L2d_AMENDMENT_3_r3.md`.

## 2. The twelve points of the approved plan, section 8

### 2.1 Possible gain and margin (Q1)

- **Rule.** For a comparison X − Y the possible gain is Γ = T − Y on the same units, summarised as the difference itself is (mean per base, median over bases). Margin m = 0.10·Γ. So A and B use T − `A*`; C uses T − `K0`, as in FC 5.2, unchanged.
- **Words** (FC 5.2, in this order): fewer than 6 bases → `open (counts)`; lower end of Γ's interval ≤ 0 → `open (no room)`; D < −m and upper end < 0 → `worse`; D > +m and lower end > 0 → `better`; whole interval in [−m, +m] → `no difference`; else `open`. For C the words `better` and `worse` replace `help` and `cost`; the rule is the same.
- An `open` cell whose interval lies wholly on one side of 0 carries the note "the sign is shown, the size is not".
- **Reason.** Γ asks how much of the room above the comparator is used. T − `K0` would measure alfak against a room that has nothing to do with alfak.
- **Alternative not taken.** T − `K0` everywhere, so that one margin serves A, B and C. The word under that margin is printed beside in the appendix; if it differs, the row says so.
- **By construction?** No word is forced. `open (no room)` is certain where alfak scores as well as the truth; that is a real answer and is given with sizes. On stage C at day 70, T − `K0` was near 0 at `str` and 0.113 [0.000, 0.315] at `m0p50` (`REP_L2d_coupling_Ver6.md`), so C was `open` there for want of room; how it falls with 25 bases and against alfak is not known.

### 2.2 Several forms (Q2)

- **Rule.** Question A is one comparison and uses the 95% interval. Question B has five forms: the word that supports a claim uses a **99% interval** (Bonferroni, 5 forms). The word at 95% stands beside and supports no claim. The 99% word needs at least 8 bases; with 6 or 7 only the 95% word is given.
- C keeps the 95% interval, as in stages 4, 6 and C.
- The correction covers the forms, not the landscapes: every claim names the cell it was found in. The sentence "on both sets of landscapes" needs the same form `better` at 99% in the own main cell and in every stage C level that is not `open (counts)`.
- **Must be said:** a form singled out because of its stage C result is not confirmed by the same 15 seeds.
- **Reason.** Five tries at 95% find a false "better" too often. 8 bases: E1 7's sign argument (2·2^-n must be below the error level) gives 0.0156 at n = 7 and 0.0078 at n = 8 (derived here, to be checked).
- **Alternative not taken.** Name `U3` as primary. It is the form with the largest reported exception (12.5% at +0.25, day 70), so naming it now would let seen results pick the winner.
- **By construction?** The five forms' maps are nearly alike, so their B words will tend to agree and the correction is stricter than needed. That can turn a `better` into `open`, never the reverse.

### 2.3 Three questions

- **Rule.** Every table has the blocks A, B, C on the same units. The sentences are those of the first page. "Because of U" is written only where B (99%) and C (95%) are both `better` in the same cell and arm.
- Per base, B − A = C exactly; the medians do not add up, and the report says so once.
- **Alternative not taken.** One ranking of all members: it hides which part is the default's.

### 2.4 The neutral floor

- **Rule.** For each member and for `A*`, the position against `N` and against `P` is given on the same units as `above`, `below` or `not resolved` (95% interval wholly above 0, wholly below 0, or neither). Any sentence with "better than alfak" for a member not `above` neutral says in the same sentence: "but it is not shown to be better than assuming equal fitness" or, if `below`, "but it is worse than assuming equal fitness".
- `N` uses the true mean fitness at the start (E1 3); it is a reference, not a method anyone could use. Said once in the report.
- **Known before:** default against neutral on the own main cell −0.260 [−0.415, −0.106] (`REP_L2d_stage4_Ver2.md`).
- **Alternative not taken.** Make "above neutral" a condition of `better`. It would mix two questions; the reader gets both.

### 2.5 What is pooled

- Own landscapes and stage C are **never pooled**. They differ in how landscapes are made and in rates.
- **Main cells (six per member):** own `pool3`; stage C's five levels without the event. Oracle arm, three days and all designs pooled within base, equal weight per unit.
- **Always shown:** each main cell by forecast day (11, 26, 70), and the own landscapes by rate. **Beside:** event condition, default arm, `r1`, the two background groups (`bg-G`, `bg-MG`), groups `iso`, `chr`, `ctx`.
- **Counts.** A word needs 6 bases; a base counts with at least 1 unit (E1 7, FC 5.2: no minimum per base). Units per base are tabled. Rows with 6 to 9 bases carry "fewer than 10 bases". Single own rates have 8, 7 and 8 bases, so they always carry it, and `lit2` has no 99% word.
- **Alternative not taken.** Pool the levels of stage C for one strong answer. The levels are the study's axis, and their span missed its gate (2.12).
- **By construction?** The new seeds alone have at most 10 bases per level; one lost base puts the row below 10. It is then marked, not dropped.

### 2.6 Missing results

- **Main version.** Units with a valid truth where the form, `K0`, `Am`, `Ad`, `N` and `T` all have a result. One unit list per cell and arm serves A, B, C and all forms.
- **Second version.** Units with a valid truth; a missing `K0`, form or alfak result is scored as `P` ("no change", E1 6). Units with no truth or no start cell stay out for everyone.
- **Told apart:** units missing only for KARST, only for `Am`, only for `Ad`, for both sides, by recorded cause (RS 10).
- If a word differs between the versions, the first lines of the report name the cell and both words.
- For C, the word on FC 5.3's own unit list (form, `K0` and `T` only) stands beside, so that C stays comparable with stages 4, 6 and C.
- FC's row state `fail` (more than 5% of units with valid truth and default present lack the form) stays for C.
- **Reason.** Maps' karyotypes follow the counts, so the KARST forms miss the same units; stage C had 502 of 1,980 runs per form end in a recorded outcome, the same for each form. Alfak may miss others.
- **Alternative not taken.** Pairwise unit lists. More units, but A, B and C would no longer be about the same data.
- **By construction?** If alfak misses hard data sets, the main version flatters it; the second version shows by how much.

### 2.7 alfak-main's reconstructed values

- `kriging_reconstructed` appears only in alfak-main's node predictions; both builds' maps hold table rows only (RS 12), so no forecast uses one. **Check:** `map$source` is `table` in every alfak map used; one other value is a stop for that build. They enter no statistic here.

### 2.8 Seeds (Q3)

- **Block 42:** S = 165000 + 100·41 + replicate = **169101 to 169110**. Reserves **169131 to 169140**, taken in ascending order. This is stage C's pattern (1 to 15 used, 31 to 40 reserve).
- A seed is replaced only for a truth-only reason (a level out of reach, founder rule, more than 9 attempts; CPL 11.6 ff.). **Cap: 2 replacements;** a third is a stop. With stage C's 1 in 15, more than 2 of 10 has a chance of about 2.5% (derived here).
- The replaced seed, its reason and its backgrounds are reported; replacement by coupling strength changes which landscapes are studied, and the report says so.
- **Seed check** on 169101 to 169150 against every seed list of the study. **One hit is a stop**, as approved.
- **Alternative not taken.** Take the next reserve after a hit and tell Tao. Cheaper, but a used seed means a register is wrong, and that should be understood first.

### 2.9 `U4`'s start check (Q4)

- **Rule.** CPL 15.7 unchanged: event-free data sets of the first two new bases, 5 levels × 2 bases × 9 designs = 90 data sets (18 per level), 4 starts × 2 settings = 720 starts, "lower" by more than 0.01, stop with 6 or more of 18 in a level or fewer than 15 of 18 readable, rule M for `U4a` (its case iii counts as a miss).
- **On a miss:** stop, tell Tao, then go on. The cell gets the mark ‡ "the fit may depend on where it starts".
- A level carries ‡ if it was missed on the old seeds (`U4a` at `m0p50` and `p0p25`, `U4b` at `m0p25`) or on the new ones. A ‡ cell keeps its word but **cannot by itself support** "a U form is better than alfak".
- **Alternative not taken.** Drop the cell. `U4` stays in the study by Tao's decision, and dropping cells after seeing them is a choice on results.
- **By construction?** The bound of 6 in 18 was missed at 3 of 10 places before, so another miss is quite possible; it is not forced.

### 2.10 What is reused, what is copied (Q5)

- **Reused unchanged:** libraries `lib_l2d_form3`, `lib_l2d_cpl_code`, `lib_l2d_cpl_rvsim`; engine `lib_alfak_dev_f93b2d2`; the image's alfakR (f93b2d2) for alfak-dev; the alfak-main library (4ad82b0) for alfak-main; all sourced `R/kn_e2_*`, `R/kn_forecast_measures.R` and guard files.
- **Marked copies** (new file, every changed line marked, sha256 of the original in the header): every task maker, plug-in, task, unit and score file and every HPC script that checks a label or names a file (section 6.3).
- **Stage C's protocol file is never made again.** New labels have protocol files of their own.
- **The size ruling** (`log/ruling_l2d_cpl_fc_R2.txt`) covers R2 of stage C only. Here the same bound is asked for **one** check: the neutral plug-in with the patched landscape library against package E's stored `N` on its 8 check data sets. Allowed: `f0`, `map$mean`, `ref_set$fitness` within 1e-12·max(1, |old|). Everything else, the forecast included, identical.
- Every other comparison with stored records is strict: identical fields, with FC section 6's node rule (a difference is re-run on the kind of node that made the stored record before it is judged).
- **Alternative not taken.** A general size rule for all checks. It would let a real difference pass.

### 2.11 Coverage of the stored forecasts

- **Rule (step 1.1).** For each of the 4,576 rows: `K0`, `Am`, `Ad`, `N`, `T`, `U2` present or ended in a recorded outcome; 4,570 target records; the same engine build, number of replicates, seeds, rate and settings (FC section 6, identity (b)).
- Up to 10% of rows missing for a member: the missing rows are run under the new label and listed. More than 10%, or any mismatch of engine, seed, rate or setting: **stop**.
- Package E ran 17,600 default-arm and 13,420 oracle-arm development data sets per method (RS), so full coverage is likely but not checked by the author.
- **Alternative not taken.** Take only the rows that exist: the unit list would then depend on an old run's gaps.

### 2.12 The span of the coupling levels

- Not repaired and not judged again: 0.647 before the fits, 0.601 after, 0.743 required (`REP_L2d_coupling_Ver6.md`). Nothing is said about coupling outside about −0.6 to +0.05, and no new trend sentence along the levels (A3 8.6) is made for A or B.
- The **count** at `str` (4 bases after the fits, 5 needed) may be repaired by new seeds; the count on 25 bases is reported against the same bound.

## 3. The further points

### 3.13 Common support

What E1 and RS say: the scoring support U_d holds the parents, their one- and two-step neighbours (drawn, up to 2,000 + 2,000), R_d and all baseline maps (E1 1.1). R_d is every karyotype with at least 10 cells over the training time points, its neighbours and their neighbours. It depends on counts only. Score code refuses a forecast with mass outside U_d.

- **Can alfak's maps leave the support on stage C?** By E1 1.1 KARST's and alfak's maps follow the counts and lie in F and its neighbourhood, so they should lie inside R_d and hence inside U_d. **Derived here, to be checked:** the author did not read alfak's neighbour rule or its count threshold.
- **Rule.** Before any score, every alfak, `U1` and `N` map on stage C and on the new seeds is compared with the stored support of its data set. Same check for `U1`, `U3`, `U4a`, `U4b` on the own landscapes, plus FC check (c): the same karyotypes and start as `K0`'s map.
- **If all lie inside** (expected): stage C's stored forecasts, targets and references stay valid. Because the unit list and the members change, all scores are made anew under the new label; the stored scores serve as an identity check (the same unit and member must give the same score to 1e-9·max(1, |v|)).
- **If one lies outside:** for that data set a **support-extension record** is made under the new label: the added karyotypes, their true counts from the stored population, the new size |S|. All members of that data set are scored on the extended support. Forecasts (`T`, `N` and forms) do not change, since they do not read the support; stored files are not touched. The number of such data sets is reported; the old and new scores of the stored members on them are shown side by side.
- If a form's map fails check (c): stop, since then the difference between forms is no longer only the fit.
- **Alternative not taken.** Clip alfak's map to the stored support. It would change alfak's forecast.

### 3.14 Cross-fitting

- **Rule** (E1 8.1). Bases are split in two folds. For fold j the build is chosen on the other fold: the build with the higher median over bases of the per-base mean LS. Tie, or fewer than 3 usable bases there → alfak-dev. The choice is held fixed while bases are resampled.
- **Group = landscape set × arm**, no finer:

| Group | Bases | Folds |
|---|---|---|
| own `pool3` | 23 | 12 + 11 |
| own `r1` | 30 | 15 + 15 |
| own `bg-G` | 9 | 5 + 4 |
| own `bg-MG` | 12 | 6 + 6 |
| stage C with new seeds, both event conditions | 25 | old 15: 8 + 7; new 10: 5 + 5 |

- Order within a group by SHA-256 of `L2A|fold|<group>|<base_seed>`, alternating 1, 2, on **planned** bases; for stage C separately within old and new, so both folds hold old and new seeds.
- **One build per fold and arm.** The choice may not differ by level, event, rate or day. Reason: a choice per cell would rest on 3 or 4 bases at a single own rate, and its noise would look like alfak doing worse.
- The 15-alone and 10-alone readings use the choice made on all 25.
- The choice uses LS only. Each build is also shown alone in every table, so a reader sees where the other build would have been better.
- The number of bases judged with each build is reported.
- **By construction?** The chosen build can be the worse one in a single cell. Then B looks better for KARST than against the best build there. The report therefore names every cell where the word against the other build differs.

### 3.15 The ten new seeds

| Reading | A and B (against alfak) | C and form against form |
|---|---|---|
| all 25 bases | **main** | **main** |
| new 10 alone | beside | beside; **the only unseen reading of the forms** |
| old 15 alone | beside | beside; seen before |

- On the old 15 the forms' and the default's scores were seen; alfak's never. So A and B are half new even there: the KARST side is known, the difference is not.
- **Could the seen results steer these rules?** Yes in principle. The word rule, the 10% and the bootstrap come from FC and A3 6.5 and were fixed before those forecasts. New in this file, and written knowing the forms' stage C results but no comparison with alfak: Γ against alfak, the 99% interval, the six main cells, the ‡ rule. The report says this in one paragraph. No form is named, partly for this reason.
- If the 10 alone and the 15 alone give different signs in a cell and neither is `open (counts)`, the first lines say so.

### 3.16 Simulators (Q6)

- **Main:** populations simulated in ABM-Karst only. All 25 bases have it, so every base is the same kind of data.
- **Beside:** (a) both simulators, units of a base averaged over what it has (stage C's old way; five bases have two); (b) ABM-alfak alone, five bases, `open (counts)` by construction, sizes only.
- Own landscapes: both simulators pooled within base, as in stage 4; ABM-Karst alone beside.
- C in its old form (15 bases, both simulators) is reprinted from the stage C report, marked as such, so the change of the main reading is visible.
- **Alternative not taken.** Pool both as main. Five of 25 bases would mix in alfak's own simulator, which may favour alfak or not; that should be seen, not averaged in.

### 3.17 What the intervals can resolve

From reported widths only; half-width in units of the 10% margin.

| Kind of difference | Half-width / margin | Source |
|---|---|---|
| form − default, stage C, `U3` at +0.25 (the widest) | 0.18 | `REP_L2d_coupling_Ver6.md` |
| T − default, stage C by level, 15 bases | 1.5 to 3.1 | the same |
| the same scaled to 25 bases by √(15/25) | 1.2 to 2.4 | derived here |
| T − default, own main cell, 23 bases | 1.3 | `REP_L2d_stage4_Ver2.md` |
| T − default, own `r1`, 30 bases | 2.4 | the same |

- Form − default is narrow because the maps are nearly alike. Form − alfak has no such reason. T − default is the nearest reported likeness, not an estimate; the true width is not known.
- **If the width is like T − default:** `no difference` cannot be reached (it needs a half-width below 1), and `better` needs a difference of about 1.3 to 2.4 margins, 13 to 24% of the possible gain at 95%, more at 99%.
- **If it is much narrower:** all four words are open to it.
- **If most cells are `open`:** the first page of the report says "these data do not decide whether KARST with a U form forecasts better than alfak". It then gives, per main cell, the difference, its interval, and the largest advantage of either side that the interval still allows, in % of the possible gain. No sentence of the kind "about equal", "tends to" or "numerically better".

### 3.18 The hinge twin (Q7)

- 180 data sets built to test `U2` at one level (−0.25). They get all members (the approved plan runs all 1,980), but enter **no** main cell and **no** build choice; they take the build of their base's fold.
- Shown beside level `m0p25` in the appendix. No new seeds for them.
- **Alternative not taken.** Leave them out and save about 250 CPU-hours.

### 3.19 The timing batch (step 2.3) (Q8)

- **Data sets (40).** The two bases that come first by SHA-256 of `L2A|timing|<base_seed>` among stage C's 15, **without** the base of slot 1, which was cheaper than the rest (T: 0.242 against 0.341 CPU-h). ABM-Karst, ten conditions, intervals 11 d and 70 d at 220 cells: 2 × 10 × 2 = 40.
- **Members, both arms:** fits of `U1`, `Am`, `Ad`; forecasts of `U1`, `Am`, `Ad`, `N`. 240 fits and 320 forecasts, about 48 CPU-h. They are the first rows of the main tables and are kept, not run twice.
- **Decides only:** unit prices, memory tier, time limit, and the new estimates for stages 2 and 3. No score is made or looked at.
- **Before the main arrays go out:** if the new estimate of a stage is above 1.5 times its expected price in section 7, stop and ask Tao.
- **"An array more than half above its own estimate":** the sum of sacct `CPUTimeRAW` over its tasks is above 1.5 times the expected value logged for that array before submission. Looked at when a quarter of the tasks have ended (their mean times all tasks) and at the end. Then nothing further is submitted, running tasks go on, Tao is told.
- **By construction?** Two bases can be dear or cheap by chance; hence the second look at a quarter of each array.

## 4. Steps

Rules for all steps. The author of a step never audits it. One Opus agent at high effort at a time; code steps never two at once; arrays may run beside code steps; a Sonnet agent may run beside an Opus agent if they write different new files. The main session writes every gate file. Limits of section 8.4 hold for each submission.

**May overlap:** array 1.4 beside 2.1, 2.2 and 3.1; array 2.3 beside 3.1 and 3.2; 3.3 beside 2.3. **Never:** 1.2, 2.1 and 3.1 with each other; 1.3, 2.2, 3.2 and 4.3 with each other. Stage 4 starts when all arrays have ended.

### Stage 1, own landscapes

| Step | Inputs | Outputs | Judged by | A failure means | Model · effort |
|---|---|---|---|---|---|
| 1.1 Check coverage | stage 4's frame; stored records of `K0`, `Am`, `Ad`, `N`, `T`, `U2`, targets | a coverage table, a list of missing rows, `log/L2D_A4_1.1.md` | 2.11 | more than 10% missing or a mismatch: stop S-A4-2 | Sonnet 5.5 · medium |
| 1.2 Code | the files of 6.3, own landscapes; this file; FC sections 5, 6; S4 sections 9, 10 | marked copies, new plug-in for `U1`, the comparison scorer and its tests | tests of section 5.5 pass | not handed to audit | Sonnet 5.5 · high |
| 1.3 Audit | 1.2's files and tests | audit log; gate file | no finding open that can change a number | back to 1.2, new version, short re-check | Opus 5.5 · high |
| 1.4 Run | the gate; tables of 4 × 4,576 rows | 18,304 fits, 18,304 forecasts, unit records | first array: the pilot rows against stage 3's (`U1` fits) and stage 6's (`U3`, `U4a`, `U4b`) records, strict (2.10); then all rows present or with a recorded outcome | carry-over differs: stop S-A4-2; more than 5% final failures of one member: stop (A3's rule) | Sonnet 5.5 · low |

The comparison scorer of 1.2 is written once for both sets of landscapes; 2.1 and 3.1 only give it new unit lists.

### Stage 2, stage C's 1,980 data sets

| Step | Inputs | Outputs | Judged by | A failure means | Model · effort |
|---|---|---|---|---|---|
| 2.1 Code | the files of 6.3, stage C; `R/kn_e2_plugins.R`, `R/kn_e2_fit.R` (alfak fits); 1.2's scorer | marked copies that accept `Am`, `Ad`, `U1`, `N` and the default arm; support check and extension (3.13); own protocol list | tests of 5.5 | not handed to audit | Sonnet 5.5 · high |
| 2.2 Audit | 2.1's files | audit log; gate file | as 1.3, and by reading alfak's source: the map's karyotype rule (3.13) | back to 2.1 | Opus 5.5 · high |
| 2.3a Checks | the gate; package E's 8 check data sets | re-made alfak fits and forecasts (both builds, both arms) and `N`; `U1` on stage 3's 30 check fits | identical (2.10; `N`'s inputs by size if Q5 is yes) | stop S-A4-2 | Sonnet 5.5 · low |
| 2.3b Timing | 40 data sets (3.19) | times, memory; new estimates in `log/L2D_hpc_estimates.md` | 1.5 times section 7 | stop S-A4-5 | Sonnet 5.5 · low |
| 2.3c Run | the rest of the tables | in all 3,960 `U1` and 7,920 alfak fits; 13,860 form, 7,920 alfak, 3,960 neutral forecasts; units | rows complete; `map$source`; support check | as in 2.7, 3.13; more than 5% failures of one member: stop | Sonnet 5.5 · low |

Default-arm forecasts are made for all six forms (their fits exist, except `U1`'s). `T` is not run again: it uses the true rate in both arms.

### Stage 3, ten new seeds

| Step | Inputs | Outputs | Judged by | A failure means | Model · effort |
|---|---|---|---|---|---|
| 3.1 Seeds and tables | `R/kn_l2d_cpl_tables_Ver2.R` (`--seeds-only`, then `--block 42`); the study's seed lists | seed check record; task tables; marked copies for the new label and for 25 bases in scorer and folds | seed check clean; tables hold 10 bases, 100 populations, 900 data sets | a hit: stop S-A4-1 | Sonnet 5.5 · high |
| 3.2 Audit | 3.1's files | audit log; gate file | as 1.3; also that the builder's fixed lists do not carry block 41's seeds into block 42 (the author did not read its body) | back to 3.1 | Opus 5.5 · high |
| 3.3 Simulate and check | the gate | qualification, 100 populations, 900 data sets with truth; pre-fit gate; `U4` start check | cap of 2 replacements (2.8); count gate below; 2.9 | stop S-A4-1, S-A4-3 or S-A4-4 | Sonnet 5.5 · low |
| 3.4 Run | data sets that passed | 10,800 form fits, 3,600 alfak fits; 10,800 form, 3,600 alfak, 900 `T`, 1,800 `N` forecasts; targets with all maps in the support (E1 1.1) | as 2.3c; realised coupling per level reported | more than 5% failures of one member: stop | Sonnet 5.5 · low |

**Count gate (3.3), before any fit.** Per event-free level at least 6 of the 10 new bases with at least 3 usable data sets. Usable: valid truth, a karyotype with 10 or more training cells, a start cell in R_d. From truth and counts only, so no form or alfak can influence it. Stage C lost up to 38% of runs per level (`str`), mostly for these reasons, so it can be missed at `str`; it is not met by construction.

### Stage 4, scores and report

| Step | Inputs | Outputs | Judged by | A failure means | Model · effort |
|---|---|---|---|---|---|
| 4.1 Score | all unit records; the audited scorer | tables A, B, C for all cells and readings; build choices; missing counts | complete; stored scores reproduced (3.13) | no number is told | Sonnet 5.5 · low |
| 4.2 Recompute | unit records only, own code, not the scorer | its own tables | every number of the main cells within 1e-9·max(1, \|v\|); words identical; bootstrap ends identical with the same seeds | both sides checked; no number is told until settled | Sonnet 5.5 · medium |
| 4.3 Report | the checked tables | `report/REP_L2d_forecast_vs_alfak_Ver1.md` and figures | layout below | back to the author | Opus 5.5 · high |
| 4.4 Check numbers | the report and the tables | a list, number by number | every number traced; every required sentence (2.3, 2.4, 3.15, 3.17) present | corrected in Ver2 | Sonnet 5.5 · medium |
| 4.5 Gate note | all of it | `log/G-L2d-4.md`; stop for Tao | | | main session |

**Report layout.** First page: the answers to A, B and C for the six main cells, each as word, size, interval, % of possible gain, position against neutral. Then one table per landscape set: rows = missegregation rate or coupling level, columns = day 11, 26, 70, one block per member. Plain names; codes only in the appendix. Figures: difference with interval by level or rate, one panel per day, all members in the same panel. No summed counts of wins anywhere.

## 5. Checks before a number is told

1. **Identity of what is reused.** sha256 of each library's file list, of the engine and of each sourced file against the lists in force (`stage4_code_set_in_force_v3.txt`, `code_set_s6_v6.txt`, `code_set_cpl_v6.txt`, `code_set_cpl_fc_v5.txt`). One difference is a stop for that step.
2. **Reuse of stored forecasts.** FC section 6, identity (a), (b), (c): sha256 of the fit the forecast came from; rate, settings, seeds, engine, parent; the same karyotypes and start. Strict.
3. **Split guard.** Every table is read through `R/kn_split_guard.R`; development rows only. A sealed row is a stop for the whole line.
4. **Audits before sync.** No new code goes to the HPC before its audit has passed and the main session has written the gate file with the sha256 of each file.
5. **Tests on data of the real shape** (made-up numbers, real columns and file layout), at least: an alfak map missing; one build missing; KARST start cell missing; a map outside the support; a ‡ cell; a base with two simulators; `r1` with one run for both arms; 5, 6, 7, 8, 9 and 10 bases; Γ's interval touching 0; each of the four words reached and just missed; the build choice with a tie and with 2 bases; a sealed row refused.
6. **Protocol hash files.** One per label, listing every sourced file, script, library list and task table. Each task checks it before it runs.
7. **Independent re-computation** (4.2).
8. **Failures.** More than 5% final failures of one member, or more than 5% recorded engine errors where the default has none, is a stop (A3; S-CF 3).

| Tolerance | Value | Fixed in |
|---|---|---|
| re-made fits and forecasts | identical, node rule | FC section 6 |
| neutral check, inputs only | 1e-12·max(1, \|old\|) | here, 2.10 (Q5) |
| parts of a unit; re-computed scores | 1e-9; 1e-9·max(1, \|v\|) | FC section 6 |
| carry-over of the pilot rows | the fields of S4 9.3, identical | S4 9.3 |

## 6. Labels, seeds, job names, files

### 6.1 Labels

| Label | For | Job names |
|---|---|---|
| `l2d_a4own_<date>` | stage 1, own landscapes | `kn2_l2d_a4o_*` |
| `l2d_a4cpl_<date>` | stage 2, additions on stage C's data sets | `kn2_l2d_a4c_*` |
| `l2d_a4new_<date>` | stage 3, new seeds | `kn2_l2d_a4n_*` |

`<date>` = yyyymmdd of the first submission. None equals a label in use (`l2d_s3_20261218`, `l2d_s4_20261219`, `l2d_s6_20261220`, `l2d_s6r_20261220`, `l2d_cpl_20261220`, `…x`, `…t`); the label checks of the copies accept only their own pattern (`^l2d_a4own_`, `^l2d_a4cpl_`, `^l2d_a4new_`), so no new run can write into an old folder. Results go under `results_hpc/l2d/<label>/`, submission logs under `log/L2d_a4/`. Old folders are read only. A label is never overwritten.

### 6.2 Ids and random numbers

- Fit and forecast ids as in RS (`<ds>__fit__<method>__<arm>__<variant>`, `<ds>__fc__…`), new forecast variant `F-L2d-U1`. alfak keeps package E's method names and variant tags.
- Fit seeds `fit|<dataset_id>|<method>|<variant>` (RS), engine seeds `E1|forecast_abm|<dataset_id>|<i>` with 5 replicates (E1 3), so all members of a data set share the engine's random numbers.
- New resampling and folds: `L2A|boot|<cell>|<reading>`, `L2A|fold|<group>|<base_seed>`, `L2A|timing|<base_seed>`; 10,000 resamples of whole bases. All members of a cell use the same resamples. Where question C repeats a stage C row on the old 15 bases, it keeps FC 5.8's key, so the old number must come out again.

### 6.3 Files to copy (the versions in force)

| Part | Originals |
|---|---|
| own landscapes, fits | `R/kn_l2d_s6_tasks_Ver3.R`, `_plugins_Ver2.R`, `_checks_Ver2.R`; `hpc/l2d_s6_submit_Ver4.sh`, `_array_task_Ver4`, `_job_Ver4`, `_job_submit_Ver4` |
| own landscapes, forecasts | `R/kn_l2d_s6_fc_lib.R`, `_plugins.R`, `_task.R`, `_make_tasks_Ver2.R`, `_units_Ver4.R`, `_score_Ver4.R`; `hpc/l2d_s6_fc_submit_Ver5.sh`, `_array_task_Ver5`, `_prep_Ver4`, `_job_Ver5`, `_job_submit_Ver5` |
| stage C and new seeds, data | `R/kn_l2d_cpl_tables_Ver2.R`, `_population_task_Ver2.R`, `_dataset_task_Ver2.R`, `_truth_task_Ver2.R`, `_qualify_Ver2.R`, `_task_common_Ver2.R`, `_prefit_Ver2.R`; `hpc/l2d_cpl_submit_Ver2.sh`, `_array_task_Ver2`, `_job_Ver3`, `_job_submit_Ver3` |
| stage C and new seeds, fits | `R/kn_l2d_cpl_fit_tasks_Ver3.R`; `hpc/l2d_cpl_fit_submit_Ver3.sh`, `_fit_array_task_Ver3`, `_fit_job_Ver4`, `_fit_job_submit_Ver4` |
| stage C and new seeds, forecasts | `R/kn_l2d_cpl_fc_lib_Ver3.R`, `_plugins_Ver3`, `_task_Ver3`, `_make_tasks_Ver3`, `_units_Ver3`, `_score_Ver4`, `_refcheck_Ver3`; `hpc/l2d_cpl_fc_submit_Ver3.sh`, `_array_task_Ver3`, `_prep_Ver3`, `_job_Ver4`, `_job_submit_Ver4`, `_state.sh`; list `hpc/l2d_cpl_fc_protocol_list_Ver4.txt` |

- `U1`: stage 6's plug-in has no `U1`. The copy adds it from `R/kn_l2d_form_plugins_Ver2.R` and runs on `lib_l2d_form3`, whose patch leaves `U1`'s lines unchanged; proved by the 30 check fits (2.3a).
- The old forecast task maker refuses the neutral forecast in the default arm; the copy must allow it.
- Some old scripts name qos xxlarge and up to 12 hours. The copies go through `hpc/qos_xlarge_v2/sbatch` and refuse more than 4 hours.

## 7. Prices (CPU-hours)

### 7.1 Unit prices

| Item | Price | Kind |
|---|---|---|
| KARST fit, stage C | 0.0245 | measured |
| KARST form forecast: own landscapes; stage C | 0.0262; 0.0363 | measured (stage 6 pilot; 359.8 / 9,900) |
| own-landscape fits `U1`, `U3`, `U4a`, `U4b` | 0.0192, 0.0248, 0.0279, 0.0287 | measured on pilots, scaled to the frame |
| alfak fits, both builds together | 0.0131 | measured on own landscapes, transferred |
| alfak forecasts, both builds together | 0.1549 own; **0.218 on stage C** | assumption: × 1.41, as KARST's form forecasts rose |
| neutral forecast, stage C | 0.304 | assumption: 0.0945 × 0.331 / 0.1028 |
| `T` forecast, stage C | 0.331 | measured |
| population, data set and truth | 0.014 | measured |
| units and scores, per data set | 0.0076 own; 0.021 stage C | measured, scaled for three kinds of new members |

### 7.2 Per stage

| Stage | Parts | Expected | Upper |
|---|---|---|---|
| 1 | fits 460; forecasts 480; units 22; checks 5 | **966** | 1,463 |
| 2 | `U1` fits 97; alfak fits 52; form forecasts 503; alfak forecasts 865; neutral 1,204; units 42; checks 10 | **2,772** | 5,245 |
| 3 | seeds and data 17; form fits 265; start check 23; alfak fits 24; form forecasts 392; alfak forecasts 393; `T` 298; neutral 547; units 19; checks 10 | **1,987** | 3,485 |
| 4 | tables and re-computation | **6** | 12 |
| All | | **about 5,730** | **about 10,200** |

Upper = 1.5 times what was measured for the same work, 2 times what is transferred or assumed. The hinge twin is 252 of stage 2.

### 7.3 Against the approved 5,360

| Cause | Difference |
|---|---|
| alfak forecasts cost more on stage C's populations (× 1.41), not in the approved price | about +365 |
| units and scores of the added members; neutral at 0.304, not 0.30 | about +70 |
| start check, seed work and checks, not priced before | about +50 |
| form forecasts on stage C at 0.0363, not 0.037 | about −20 |
| stage 1: unit tasks paid once, not once per form; `U1`'s forecasts at the forms' measured price | about −85 |
| Sum | about +370 |

The timing batch replaces the two assumptions (alfak and neutral on stage C), which carry about 3,000 of the 5,730.

## 8. Stops, gate, what stays fixed

### 8.1 Stops for Tao

| Stop | When |
|---|---|
| S-A4-0 | Now: Tao approves this file by sha256 and answers Q1 to Q8 |
| S-A4-1 | a new seed is already in use, or a third replacement is needed |
| S-A4-2 | stored forecasts or re-made checks do not match; more than 10% of stored rows missing |
| S-A4-3 | the count gate of 3.3 is missed |
| S-A4-4 | `U4`'s start check is missed (work goes on with ‡ once Tao has been told, Q4) |
| S-A4-5 | an array is more than half above its estimate, or a stage's new estimate is above 1.5 times section 7 (Q8) |
| S-A4-6 | more than 5% failures of one member; a form's map differs from the default's in karyotypes; a sealed row |
| G-L2d-4 | the end: Tao reads the report |

PLAN_L2d section 11's standing stops hold as well.

### 8.2 The final gate, G-L2d-4

Tao decides: which forms stay; whether the sentence "with a U form KARST forecasts better than alfak" may be used, for which landscapes and with which addition on neutral; whether an open answer is worth more seeds; whether anything goes to a confirmation on unseen data. The gate note gives the words and sizes and recommends no form.

### 8.3 Fixed

`PLAN_L2d.md` section 2; Amendments 1 to 3 where this file does not change them; the residual prior (default Gaussian); the engine and measures of E1; simulations for development only, no real data, no sealed input; no change to the karst package, no commit, no push; new files only.
Changed against Amendment 3, for these comparisons only: the main reading of stage C uses ABM-Karst (3.16); 25 bases in place of 15; `U1` joins the forms.

### 8.4 Limits of every submission

qos **xlarge**, never xxlarge; at most 4 hours; through `hpc/qos_xlarge_v2/sbatch`; one row per task; an add-hours monitor of its own. Estimate into `log/L2D_hpc_estimates.md` before, sacct use into `log/L2D_hpc_actual.md` after. No CPU-hour cap. NODE_FAIL tasks are never resubmitted. On a login node nothing over 15 minutes and nothing multi-core. One heavy R process on the Mac.

## 9. Can a rule be met or missed by construction?

| Rule | Answer |
|---|---|
| `better` / `worse` for A and B | neither forced; needs a difference beyond both margin and interval |
| `no difference` for A and B | nearly unreachable if widths are like T − default (3.17) |
| `no difference` for C | easily reached, because the forms' maps are nearly alike; it is then a true statement about forecasts, not about the fits |
| 99% for five forms | makes `better` and `worse` harder, never easier |
| `open (no room)` | forced where the comparator is as good as the truth |
| 6 bases | ABM-alfak alone (5 bases) always misses it; single own rates (8, 7, 8) never reach 10, and `lit2` (7) never has a 99% word |
| cross-fitted build | can be the worse build in one cell; both are shown |
| same unit list for all | a member that fails often shrinks it for everyone; second version and missing counts show it |
| count gate at `str` | can be missed; not forced |
| `U4` start check | missed at 3 of 10 before; neither forced |
| new seeds alone | cannot exceed 10 bases; same sign rule as elsewhere |

## 10. Numbers and their kind of evidence

| Number | Kind | Source |
|---|---|---|
| 2,828 data sets, 4,576 rows, 4,570 targets | count of records | `REP_L2d_stage4_Ver2.md`; S4 |
| 1,980 data sets; 502 recorded outcomes per form | count of records | `REP_L2d_coupling_Ver6.md`; FC |
| realised coupling, span 0.647 and 0.601, 0.743 required | measured; rule | the same; CPL 11.6 |
| default − neutral −0.260 [−0.415, −0.106] | development estimate | `REP_L2d_stage4_Ver2.md` |
| T − default and form − default widths | development estimates, bootstrap over bases | coupling Ver6, stage 4 Ver2 |
| 10% margin, 6 bases, 10,000 resamples | rule | FC 5.2; E1 7 |
| 99%, 8 bases, cap of 2, 10% missing rows, count gate 6 of 10, 1.5 times | **rule set here** | sections 2, 3, 4 |
| 2.5% chance of more than 2 replacements; √(15/25); half-widths in margins | derived here, to be checked | 2.8, 3.17 |
| prices | measured or assumed as marked | section 7 |

## 11. Derived here, to be checked

1. alfak's maps lie inside R_d on stage C (3.13): audit 2.2 reads alfak's source; the support check tests it on every map.
2. A target record does not depend on a forecast, and a forecast does not read the support (3.13): audit 2.2.
3. `--block 42` of the table builder works without carried-over seeds (3.1): audit 3.2.
4. alfak and neutral prices on stage C (section 7): timing batch.
5. 8 bases for a 99% word (2.2): reviewer 0.2.
6. Package E's stored records cover stage 4's frame (2.11): step 1.1.

## 12. Files it creates

- `R/` and `hpc/`: marked copies of section 6.3 with `l2d_a4` in their names; one comparison scorer with its tests; one re-computation script (4.2).
- `results_hpc/l2d/l2d_a4own_<date>/`, `l2d_a4cpl_<date>/`, `l2d_a4new_<date>/`: tables, protocol file, fits, forecasts, units, scores; for the new seeds also populations, data sets, truths.
- `results_local/l2d_a4_dev/`: code lists in force, checked tables.
- `log/`: one log per step (`L2D_A4_<step>.md`), `gate_l2d_a4_*.txt`, `L2d_a4/`, `G-L2d-4.md`; new lines in the two HPC price logs.
- `report/REP_L2d_forecast_vs_alfak_Ver1.md` with figures (PDF and PNG).
- `briefs/`: one brief per step.
