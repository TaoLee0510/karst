# L2d, Amendment 3, revision 3 | Stage 6 (`U3`: a trend form that uncouples gain and loss at every major karyotype; `U4`: a form that fits how far one step continues the step before it; with a pilot) and stage C (landscapes with a set coupling, read as a curve)

Revision 3 (r3), written on 20 December 2026, 00:11 EST by agent `L2D_A3_fix` (claude-fable-5-2, high
effort). It is the fix round after the review of revision 2 (`log/L2D_A3_review.md`, sha256 `e476d0a6…5d35`,
by agent `L2D_A3_review`, Opus 5.5; verdict: fix round, with 4 findings "must fix", 12 "should fix" and 9
remarks). Revision 2 (`PLAN_L2d_AMENDMENT_3_r2.md`, sha256 `13fb0a91…f3a0`) was written on 19 December 2026,
23:30 EST, by the discussion partner of line L2d (claude-fable-5-2, high effort), from the first draft
`PLAN_L2d_AMENDMENT_3.md` (sha256 `a10158a3…0010`, written by agent `L2D_A3` at 22:24 EST) after a
discussion with Tao. The draft and revision 2 are kept unchanged. Section 0 lists every change of r2 from
the draft. Section 0b lists every change of r3 from r2, by the review's finding. Tao's rulings stand as
recorded. Where a finding touches a ruling or one of its numbers, r3 does not decide: it puts a question
with a default (Q17 to Q19 are new; Q15 has a changed default). Text marked "(r2)" is the reviser's; text
marked "(r3)" is this fix round's. Status: **proposed**. Nothing in it starts until Tao approves this file
by its sha256.

STUDY = `/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433`. Paths are relative to it.
The package is `/Users/4482173/Documents/GitHub/karst`, HEAD `db9893c1`. It is not changed.

It amends `PLAN_L2d.md` (sha256 `16103433…d2`, "the plan"), `PLAN_L2d_AMENDMENT_1_r2.md` (`ff4d9830…`,
"amendment 1") and `PLAN_L2d_AMENDMENT_2_r2.md` (`ea1f7294…`, "amendment 2"). None is edited. It adds two
stages, **stage 6** and **stage C**, and two gates, **G-L2d-3a** and **G-L2d-3b**. Stage M1 (amendment 1
section 4) is not changed; section 10 below only orders the stages.

**What the author read.** The plan (sections 2, 5, 10 to 14); amendments 1 and 2; `briefs/COMMON.md`; the
gate notes `log/G-L2d-2.md` and `log/G-L2d-2a.md`; `report/REP_L2d_stage4_Ver2.md` (`0d2ece44…`, "the
stage-4 report"); `report/REP_L2d_stage3_Ver2.md` (`f784df87…`, "the stage-3 report") sections 1 to 4, 6, 7;
`design/D2d_FORM_r5.md` (`2a559d9d…`, "the form note") sections 0 and A1 to A7; `design/D2d_PLUGIN_r3.md`
(`6b0fd873…`, "the plug-in note") sections 0 to 3, 7 to 10, 12, 13; `design/D2d_STAGE4_r2.md`
(`9e2ca13a…`, "the stage-4 note") sections 3.1, 3.2 and 8.1; the two lists of the code sets in force and
the comment headers of the files they name; file names under `R/`, `hpc/`, `design/`, `landscape/`. After
two additions to the brief by the main session, also: `report/REP_L2d_profile_Ver2.md` (`32f71ec0…`, "the
stage-1 report") section 3.2; `landscape/DEFINITION.md` (`6adcc60e…`, "the landscape definition") sections
0 to 5, 8, 10, 11; `design/DESIGN.md` (`d26863c7…`, "the design note") sections 1, 2.6, 3.1 to 3.3, 7.6 and the
first part of 10. No result table, no fit or forecast record, no table with a `split` column, no main log,
no log, brief or report of O-L1e (the separate line on the residual prior) was opened. Every number below
comes from one of the files named here. **Not read, and needed:** stage M1's measured costs per
population, data set and truth object; no file given to the author holds them (section 11.3). Start
check: no line of the memory index holds a finding from real data.

**What the reviser read (r2).** The draft, its author's log `log/L2D_A3.md` and its brief
`briefs/L2D_A3.md`; the gate notes `log/G-L2d-2.md` and `log/G-L2d-2a.md`; the form note sections 0, A1
and A3 to A7; the stage-4 report's key and outcome; the stage-1 report sections 3.1 and 3.2; the landscape
definition sections 0 to 5, 8, 10, 11; the design note sections 2.6 to 3.3; and the start prompt
`START_PROMPT_20261219_2230_L2D_A3_discuss.md`, which gives stage M1's measured costs from the main log
(section 11.3). The reviser did **not** read again the plan, amendments 1 and 2, `briefs/COMMON.md`, the
stage-3 report, the plug-in note or the stage-4 note: what this file says about them is the draft's, and
the review checks it. No main log, no result table, no fit or forecast record, no table with a `split`
column, nothing of O-L1e, nothing under `karst/doc/` or `~/.claude`, no real data. No code was run. Start
check of the reviser: no line of the memory index holds a finding from real data.

**What the fixer read (r3).** Revision 2, all; the review `log/L2D_A3_review.md`, all; the reviser's log
`log/L2D_A3_discuss.md`, the draft author's log `log/L2D_A3.md`, the draft's brief `briefs/L2D_A3.md` and
the review's brief `briefs/L2D_A3_review.md`; `log/L2D_hpc_actual.md` and `log/L2D_M1.16.md`, all (stage
M1's sacct records); the lists of headings of the design note, the landscape definition, the stage-1 report,
the plug-in note and the form note; the design note sections 2.6 and 3.1 to 3.3; the landscape definition
section 0; the stage-1 report section 3; the plug-in note sections 7.1 to 7.3; the form note sections A1.6
and A5. The fixer did **not** read again the plan, amendments 1 and 2, `briefs/COMMON.md`, the stage-3 and
stage-4 reports or the stage-4 note: what this file says about them is the draft's, as the review checked
it, or is quoted from the review and marked so. No main log, no other brief, no result table, no fit or
forecast record, no table with a `split` column, nothing of O-L1e, nothing under `karst/doc/` or
`~/.claude`, no real data. No R, nothing on the HPC, no git. The arithmetic of sections 3.6, 8.2 and 11.3
was checked with two calls of plain Python that read and wrote no file. Start check of the fixer: no line of
the memory index holds a finding from real data.

## 0. Changes from the draft

(r3, review S1) r2 said here that every change follows a ruling of Tao or one of the ten defaults he
approved. That was too wide. The changes are of three kinds, and the last column says which. **Ruling**:
Tao's words of 23:10 EST (section 1, third table). **Default**: one of the ten defaults that Tao accepted at
23:15 EST with "Write it using the defaults above". **Proposal**: the reviser's own, not ruled by Tao; it becomes part of the plan
only if Tao approves this file, and section 1's fourth table lists every such item again. Section numbers
are this file's.

| # | Change | Where | Whose (r3) |
|---|---|---|---|
| 1 | **`U3` is confirmed in reading (i)**: gain and loss are meant relative to each major karyotype. The consequence is stated in plain words with an example: under `U3` the step from 2 to 3 copies says nothing about the step from 3 to 4 copies. Where a karyotype without data then gets its value is stated | sections 1, 3.1b | Ruling (23:10 EST, item 2). The plain words and the example are the reviser's |
| 2 | **Form `U4` is added** beside `U3`: per chromosome a dosage coefficient plus `U3`'s independent steps, with two fitted scales, so that the data set how far a step continues the step before it. Two settings of its preset, `U4a` (p = 0.5) and `U4b` (p = 0.1). It enters stage 6 and stage C. Requirement R1 is `U3`'s only. A fourth caution | sections 2, 3.2 to 3.6, 4.5, 5 to 9, 11 to 15 | Ruling for the form (23:10 EST, item 1). Default 2 for the two values of p (confirmed or changed at S-6a). **Proposals:** the names `U4a` and `U4b`; that both settings run wherever `U3` runs (Q16); R10 and R11; D10 to D12; the fourth caution |
| 3 | **D1 is ruled in principle as (a)** (the same step read forwards and backwards is one step; candidate I). Stop S-6a confirms it with the counts | sections 1, 3.5, 12 | Default 1 |
| 4 | **The landscape construction is accepted**: a GRF background plus an additive layer that is not a GRF. The file says so in these words. The layer's share is fixed across levels and reported; the truth-only additive share is reported | sections 1, 8.1 (L2, L9), 8.2, 8.4 | Ruling for the construction (23:10 EST, item 3). Default 3 for the fixed share and the additive share. **Proposal:** the layer-share gate of 8.4 |
| 5 | **A hinge-layer condition** (the home ground of `U2`) is weighed by the definition note, priced here, and decided by Tao at S-C0. The caution that the family leans to `U3` against `U2` is added | sections 2, 4.4, 8.2, 8.3, 12 (Q14) | Default 4 |
| 6 | **The pure-GRF cross-check is firm**, with a proposed size and a price | sections 8.2, 8.3, 8.7, 11.3, 12 (Q15) | Default 5 for the cross-check being firm. **Proposal:** its size (Q15; changed in r3) |
| 7 | **Sign words** beside every word of rows U, in the pilot and at every level of the curve. The tolerances are not changed | sections 6.4, 8.6 | Default 6 |
| 8 | **Two new readings of the curve**: whether `U4`'s fitted share follows the set coupling, and how much of the gap between `U4a` and `U4b` remains | sections 6.4, 8.6 | **Proposal.** Rewritten in r3 after review M4 (sections 6.4, 8.6) |
| 9 | **Costs**: stage M1's measured unit costs are written in; the fits of `U4` are added. Stage 6: about 99 CPU-h expected (draft: 36). Stage C: about 390 to 590 CPU-h expected (draft: about 420 plus unpriced tasks) | section 11 | Default 7. The figures are arithmetic; r3 corrects their source (review M1) |
| 10 | **The gloss of `iso`** is marked for the review: the draft says "no events"; the design note 2.6 lists `iso` as an event kind | words below; section 8.3 | Default 8. Settled in r3 (review M2) |
| 11 | **D4**: the design note must say whether one fit can be exported under both rules; unchanged otherwise | section 3.5 | Default 9 |
| 12 | **The draft's three "unverified" statements** (sections 3.4, 4.3 and 8.2) were derived again by the reviser and hold; they stay marked for the review. The fourth item of the author's log, the rows of the table in section 3.1, was read off `U2`'s columns again and holds. Statements new in r2 are marked "new in r2, unverified" | sections 3.1b, 3.4, 3.6, 4.3, 4.4, 8.2, 14 | Default 10. The review derived the statements again (its remark R1); r3 marks each |
| 13 | The design note of stage 6 covers both forms and is named `design/D2d_U3U4.md` (the draft named it after `U3` alone) | sections 5.2, 7, 13, 15 | **Proposal** (a file name) |

Not changed: the reading rules of rows U and F and their tolerances; the checks of section 5.3 except
their counts; stage 6's frame; the levels, base seeds, events, rate and designs of stage C; the stops and
gates; the order of section 10; the questions Q1 to Q12 and their defaults (their prices are updated;
Q13 to Q16 are new). (r3) Q17 to Q19 are new in r3, and Q15's default is changed there
(section 0b).

## 0b. Changes from r2 (the fix round after the review)

Findings are cited by the review's numbers: "review M1" to "review M4" (must fix), "review S1" to "review
S12" (should fix), "review R1" to "review R9" (remarks). Stage 1's measures M2 to M7 keep their names:
"review M3" is a finding, "stage 1's M3" is a measure. One row per finding acted on.

| Review | The finding, in short | What r3 changed | Where |
|---|---|---|---|
| M1 | Stage M1's cost per fit was not in the records | The main session added the sacct line of fit array 25522448 to `log/L2D_hpc_actual.md` (19 December, 23:47 EST): 5,265 fits COMPLETED, 157.25 CPU-h, longest 00:10:20, MaxRSS 1.13G, 0.0299 CPU-h per fit. r3 cites that file for all five figures of stage M1. No price changes by this (157.25 / 5,265 = 0.0299) | 11.3, 14 |
| M2 | `iso` is not "no events" | `iso` is glossed as isolated-karyotype events (a random 0.5% of karyotypes carry the multiplier). Every gloss is corrected and the "if" is dropped. Stated: stage 1's main cell holds no event-free landscape; its −0.531 is a blend of landscapes on a smooth background (−0.981 alone) and on a patchy one (−0.284 alone); stage C's default background is the patchy one alone; the event-free condition of stage C is set beside `bg-MG`; the reason given for the level −0.5 is reworded | words; 2 (caution 2); 4.1 to 4.3; 8.2; 8.3; 9; 14 |
| M3 | The realised-coupling gate and the data-set qualification could not run before the fits | Chosen: a measure that needs no fit (the review's way (a)). A pre-fit unit list and `M3pre`, with a test against stage 1's stored unit list and stored M3. The realised-coupling gate and a count gate run on it before the main fit arrays. Stage 1's own M3 is computed after the fits and checked again. The order of steps C.9 to C.12 and the gate files are made exact. Reasons for (a) and against "`U0` first": section 8.2 | words; 8.2; 8.4; 8.5; 8.7 (C.1, C.5, C.9 to C.13, C.15); 12; 13; 15 |
| M4 | `U4`'s readings of the fitted share could be met by the prior alone | (a) Every π̂ is read against the silent-data reference π° at that fit's own fitted total and branch: r2's gap divided by 0.4 becomes R, the share of the silent-data gap that remains; "follows" is read on the displacement π̂ − π° and, where the prior has two modes, on the branch. (b) The notes of steps 6.1 and C.1 predict the fitted total per level and setting before any fit. (c) A mode check of `U4a` and `U4b` on the first base seed of stage C (720 fits) with a stop rule, before the main fit arrays. (d) Total, flag, reference and displacement are reported for every `U4` fit | 2 (caution 4); 3.6; 4.5; 5.2; 5.3; 6.2; 6.4; 6.6; 8.5; 8.6; 8.7; 11.3; 12; 13; 14 |
| S1 | Section 0 called every change a ruling or an approved default | Section 0 has a column that says ruling, default or proposal. Section 1 has a fourth table of all proposals that Tao has not ruled on, r2's and r3's | 0; 1 |
| S2 | "About −0.5 for the patchy mixtures" is in no source; the level −0.9 strains L1, L2 and L4 | The background's measured coupling (−0.284) replaces the unsourced number. The reachable levels by layer share are tabulated: −0.9 needs a share of about 0.86 or more, which leaves at most 14% of the one-step variance non-additive. The tension is stated beside Q9 and put to Tao as Q17 with a default. Stated too: the background's coupling differs widely between base landscapes | 8.1 (L4); 8.2; 8.3; 12 (Q9, Q17); 14 |
| S3 | The new landscapes are `U4`'s own ground along the curve | Said in caution 2, in sections 4.4 and 4.5, in the candidates' table, beside the two words of item 4 of the curve, in the first lines and the limits of the stage-C report. The definition note says which construction the layer has | 2; 4.4; 4.5; 8.2; 8.6; 9.2 |
| S4 | "Unchanged rule" hid a choice between the common set and the pair set | The choice is named: the common set of the five forms carries the main reading, as stage 3's rule does when carried to five forms; the pair set is read beside; plug-in note 7.1's rule is carried (a word that differs between the two sets is said in the report's first lines); units lost to another form's failure are counted. Put to Tao as Q19 | 6.2; 6.4; 8.6; 12 (Q19) |
| S5 | A check of step 6.0 failed by construction | The sums 34,801 and 68,793 are checked on the per-unit table before the base rule; the sums after it are reported, not checked | 5.1; 14 |
| S6 | Rows `open (counts)` by construction at a level or a wavelength | The definition note projects the bases with a value per level and per wavelength. The cross-check is sized by bases, not by data sets (Q15, changed default, with a price band). The timing unit gives the counts of one base seed (S-C1). A count gate on the pre-fit unit list stops before the main fit arrays (S-C2). What is enlarged if a level falls short is put to Tao as Q18 | 8.2; 8.3; 8.4; 8.7; 11.3; 12 (Q15, Q18) |
| S7 | Two outcomes were stated as expected | Reworded: −0.9 is where the formula of 4.4 puts the largest cost; +0.25 extends the curve past 0 | 8.3 |
| S8 | The stops for R6 and D5 sat after the code | Found by the note: put to Tao at S-6a. Found during steps 6.3 to 6.5: a stop S-6b at once | 3.3 (R6); 3.5 (D5); 5.2; 7; 12 |
| S9 | The S-C2 row left out the layer-share gate | Added, with the new causes of r3 (the realised coupling before and after the fits, the counts, the mode check of `U4`) | 12 |
| S10 | `U2` would have been fitted again where stage 4's record exists | In the cross-check, stage 4's `U2` record is read where one exists, as the stored `U0` fit is. `U2` is fitted for the first time on the other cross-check data sets, and section 2 states that exception | 2; 8.3; 8.5 |
| S11 | The coupling gate and the share gate can hold by construction | Said for both: if φ, or the layer's scale, is solved per base landscape, the gate tests the code only. The tolerance 0.05 applies to every base in that case, and to the median over the 15 base landscapes when φ is one value per level | 8.4; 14 |
| S12 | The transfer of form note A1.6 to `U4` was incomplete | Added: one-sided units of one chromosome at majors with different copy numbers also inform the split; the share a setting falls back to depends on the total (the table of π°) | 3.6; 5.2 |
| R1 | The unverified statements, derived again by the review | Each is now marked with the review's verdict. L(n) = −G(n − 1) is stated for any landscape. The rough couplings of a single wave field are replaced by the review's variance-weighted values. The dosage column's place in the span of the step columns, and what follows for identifiability, is written in | 3.1b; 3.4; 3.6; 4.3; 4.4; 8.2; 14 |
| R2 | `U3` in reading (i) is well defined; R8 needs `U2`'s sign and order of columns | Added to R8 and to the note's content | 3.3; 5.2 |
| R3 | Stage 1's coupling is a slope; sections 3 and 8 speak of a correlation | Said in the words and in L1; the notes name which one each gate and reading uses and report both. The like-for-like pair `m2_split` −0.708 is named | words; 4.4; 6.2; 8.1; 8.2; 14 |
| R4 | Unit costs still missing | Named in section 11: package E's references on new data sets (stage M1's reference arrays will give them), the unit step and builds (assumptions), memory-tier reruns (not priced), a `U4` fit at `U2`'s cost (assumption). The timing unit's price is given item by item | 11.2; 11.3 |
| R5 | M1.17's slot; one heavy R process on the Mac | Both written into section 10 | 10 |
| R6 | The hinge layer puts the hinge at the founder's copy number, `U2` at the dominant karyotype's | Said wherever the hinge layer is called `U2`'s home ground; the definition note says how often the two agree | 4.4; 8.2; 8.3; 12 (Q14) |
| R8 | The family codes shared the letter F with row F and other names | Renamed: `fam-S`, `fam-W`, `fam-L`, `fam-H` (r2: F-S, F-W, F-L, F-H) | 2; 4.4; 8.2; 8.3; 8.7 |

Not changed by a remark: review R7 (D4 (a) keeps a continuation outside the domain; r2 already says so and
leaves it to Tao at S-6a) and review R9 (the review found Tao's rulings carried in full). Remarks taken in
part: review R3, where the expected ratios of 4.4 are not computed again with −0.708 (they change in the
third decimal).

Where the brief of the fix round let the fixer choose, the choice and its reason are in the text (the
pre-fit measure for review M3, section 8.2). Where a finding touches a ruling of Tao or one of its numbers,
r3 puts a question with a default and does not decide: Q17 (the level −0.9 against one share and "not
additive"), Q18 (what is enlarged if a level has too few bases), Q19 (the unit set of the main reading), and
the changed default of Q15 (the size of the cross-check).

Costs after r3 (section 11). Stage 6: about 99 CPU-h expected, 153 upper (114 and 176 with `hng`),
unchanged. Stage C, the curve: about 400 to 610 CPU-h expected, about 990 upper (r2: 390 to 590; 935); the
difference is the mode check of `U4` and a higher upper bound for the unit step before the fits. Stage C
with the pure-GRF cross-check: about 430 to 645 expected at r2's size and about 495 to 755 if it takes all
stored data sets; upper about 1,050 and about 1,290 (r2: 415 to 625; 995).

Words used below, once:

- **Trend forms.** `U0`: the package's default trend. Per chromosome one dosage coefficient and one
  curvature coefficient, two fitted prior scales. Data at one side of a chromosome also move the fitted
  value at the other side. `U2`: per chromosome one coefficient for copies above a reference karyotype
  and one for copies below it, independent priors, one scale. `U1` (one shared scale) was tested in stage
  3 and is not used here. **`U3`** and **`U4`**: the two new forms of this amendment, defined in sections
  3.2 to 3.6. `U3`: every one-copy step of a chromosome has its own coefficient. `U4`: `U3`'s steps plus
  one dosage coefficient per chromosome, with two fitted scales. **`U4a`**, **`U4b`**: `U4` at its two
  preset values of p (0.5 and 0.1). **The new forms**: `U3`, `U4a`, `U4b`.
- **Dosage continuation**: the next copy of a chromosome changes fitness as the copy before it did.
  **p**: under `U4`, the share of the dosage part in the prior variance of a first step, at the prior
  medians of the two scales. **Fitted share, π̂**: the same share at the two fitted scales of a `U4` fit,
  between 0 (no continuation: `U3`) and 1 (straight-line dosage).
  (r3) **Fitted total, T̂**: √(σ̂d² + σ̂s²) of a `U4` fit, the fitted prior standard deviation of a first
  step. **Silent-data reference, π°**: the share at which `U4`'s prior of the two log scales is largest for
  a given total; it is what a fit gives when the data fix the total and say nothing on the split (section
  3.6). **Displacement**: π̂ − π° at the fit's own total. **Flag**: where a `U4` fit stands against its
  prior (`one`, `upper`, `lower`, `edge`, `bound`; section 3.6).
- **Level**: one fitted number per data set, the general change of the log birth rate from a major to a
  one-step neighbour (the trend's shell coefficient; form note A1.1, A1.7).
- **Reference, r**: under `U2`, the karyotype with the most cells over both time points. r_c is its copy
  number of chromosome c.
- **Major karyotype** (the stage-4 report's term): a karyotype that holds many cells. The fit's domain is
  the majors and their one-step neighbours (form note A1.1). The exact rule is stage 1's (its profile note,
  section 3.1, as the plug-in note section 1 cites it); the note of step 6.1 quotes it word for word.
- **Unit**: one data set, one major K, one chromosome c, with both one-step neighbours (one copy of c
  more: the gain side; one copy less: the loss side). **Informed side**: its neighbour has at least one
  cell. **One-sided unit**: exactly one informed side; the other is the "side without data".
- (r3) **Pre-fit unit list**: stage 1's units of a data set, made from the counts and the truth alone,
  without the rules of stage 1's list that need a fit (its rule 4 asks for a finite `U0` prediction in both
  arms). **`M3pre`**: stage 1's measure M3 of the true coupling, computed on the pre-fit unit list (section
  8.2). It serves the gates that must run before the fits.
- **Step**: fitted or true value of a side minus that of its major, on the log birth scale.
- **Coupling**: how far the gain step of a unit tells its loss step. −1: a loss undoes exactly what a
  gain does (straight-line dosage). 0: the two say nothing about each other. Above 0: both tend to move
  the same way (an optimum copy number). **True coupling, ρ**: this in the simulated truth; stage 1
  measured it as −0.531 [−0.618, −0.385] in its main cell (its measure M3, column `m3_split`). **Fitted
  coupling, κ**: the same in the fit; −0.700 for `U0` in the main cell (measure M2).
  (r3, review M2) The main cell pools landscapes on two backgrounds, so −0.531 is a blend (see "Groups" and
  section 4.1). (r3, review R3) Stage 1's M2 and M3 are slopes: the step at one side regressed on the step
  at the other, around the level. Sections 3.1b, 3.6 and 8.1 speak of a correlation. The two agree only when
  gain steps and loss steps have the same variance. The notes of steps 6.1 and C.1 name which one each gate
  and reading uses, and report both.
- **Hinge**: the copy number of chromosome c at which `U2` changes from its "below" coefficient to its
  "above" coefficient. It is r_c. A unit (K, c) is **at the hinge** when K_c = r_c and **off the hinge**
  when K_c ≠ r_c (section 3.1).
- **Arms.** Oracle arm: the fit is given the population's own missegregation rate. Default arm: 5e-5.
- **Rate sets.** lit1, lit2, lit3: the generating rates 1.1e-4, 4.9e-4, 2.2e-3. r1: the control rate 5e-5.
- **Groups.** `iso`, `chr`, `ctx`: stage 1's development groups. All three are landscapes **with a driver
  event**; they differ in the kind of event. `iso`: isolated-karyotype events (a random 0.5% of karyotypes
  carry the multiplier). `chr`: a chromosome event. `ctx`: a context event. (r3, review M2: settled from the
  design note 2.6 and the landscape definition section 0. The draft and the stage-4 report's key glossed
  `iso` as "landscapes without events"; that was wrong.) Each of the three pools landscapes on two
  backgrounds (design note 2.6, 3.1). `bg-G`, `bg-MG`: the two background conditions, which are the study's
  event-free landscapes (`G-w0p8`, a single smooth wave field; `MG-J3-P4-g`, a patchy mixture). So stage 1's
  main cell (`iso`, `chr`, `ctx`) holds no event-free landscape, and it mixes landscapes on a smooth and on
  a patchy background. **Base**: one simulated base landscape (one base seed).
- **GRF**: the study's wave-field landscape, a sum of sine waves of the distance to random centres
  (landscape definition sections 1 and 2).
- **Driver event**: in the study's landscapes, a multiplier of fitness (×1.3 or ×2) that acts on one
  side of one chromosome (a chromosome event) or in one region (a context event).
- **ABM-Karst, ABM-alfak**: the study's two simulators of cell populations. **Landscape code**: the C++
  header `landscape.h` and its R side, which both simulators use to compute a karyotype's fitness.
- **Pilot strata of stage 3.** `avg`: 16 data sets per base from `iso`, `chr`, `ctx` (368 data sets; its
  first 100 are the "core"). `evt`: 100 data sets with a one-sided unit whose informed side is next to a
  driver event (Tao's point). `bkg`: 40 data sets from the two backgrounds. **Check set**: 15 data
  sets of the core.
- **Cu, Ci**: root mean square error of a form's fitted steps over that of `U0`, at sides without data
  (Cu) and at sides with data (Ci). Above 1 means the form is further from the truth.
- **M4**: stage 1's measure: the fit's error at the side without data over the error of "level only"
  (the median fitted step of the major's neighbours without data). Below 1 means the fit's borrowing
  from the informed side helps. **Wrongly low**: fitted step minus true step at most −θ, θ the data
  set's large-step threshold.
- **Package D's measures**: the study's landscape scores per fit. **Package E**: the study's forecast
  package (engine: alfak-dev's `predict_evo`, 5 replicates, horizons 11, 26, 70 days). **`K0`**: package
  E's stored forecast of the stored `U0` fit. **`T`**, **`N`**: its stored forecasts from the true
  landscape and the neutral one.
- **Stored `U0` fit**: the stage-2 default fit of the same data set and arm. It is never run again,
  apart from an identity check.
- **`as_alfak`**: the package's export of a fit to alfak's file format; the study's maps come from it.
- **RED**: the HPC `red.moffitt.org`. **CPU-h**: Slurm's CPU time from sacct.
- **S-3**: the stop of stage 3 where Tao ruled that "no material difference" is judged at sides without
  data.

## 1. Tao's decisions that this amendment carries out

From `log/G-L2d-2.md` section 4 (2026-12-19 22:01 EST):

| Item | Decision |
|---|---|
| (a) | a2: `U0` stays the default. `U2` is kept as an optional form for a later implementation plan. That plan is not part of this line; the package is not changed in this line |
| (b) | **Yes**: a form that uncouples gain and loss at **every** major karyotype is wanted. Tao's reason is biological: no inference from a gain to a loss of the same chromosome. It starts again at a design note, after this amendment is approved |
| (c) | Combining a trend form with an outcome of O-L1e: later, after O-L1e's gate |

From Tao in chat, as the main session gave them to the author in two additions to the brief:

| When | Decision |
|---|---|
| 2026-12-19 22:07 EST | "It looks like I need a new landscape with decoupled effects": a new landscape is wanted in which gain and loss are uncoupled, so that a form like `U3` is tested where uncoupling can matter |
| 2026-12-19 22:11 EST | "Agreed. Make the correlation adjustable along a curve": the landscape's coupling is a **set parameter with several levels**, and the result is read as a **curve**. This is fixed. The exact levels, the number of landscapes per level and the use of driver events are proposed here with defaults (section 12) |

From Tao in the discussion of the draft with the discussion partner (log `log/L2D_A3_discuss.md`):

| When | Decision |
|---|---|
| 2026-12-19 23:10 EST | "Add U4 and confirm option (i) for U3. Use a GRF background plus an additive layer for the new landscape". Three rulings. **(1) `U4` is added**: a form in which the data set how strongly a step continues the step before it (section 3.6). **(2) `U3` is confirmed in reading (i)**: gain and loss are meant relative to each major karyotype, so that where a major has 3 copies of a chromosome the step from 2 to 3 copies says nothing about the step from 3 to 4 (section 3.1b). Reading (ii), gain and loss relative to one baseline karyotype with dosage continuation kept inside a direction, would have been `U2` and is not what Tao means. **(3) The new landscape may be a GRF background plus an additive layer** (section 8.2). Tao accepted this after the discussion partner said that the layer is not a GRF, and that with a large share of the layer the landscape comes near an "additive part plus random part" construction |
| 2026-12-19 23:15 EST | "Write it using the defaults above": this revision is written, with the ten defaults the discussion partner had listed: (1) D1 ruled in principle as (a), confirmed at S-6a; (2) p of `U4`: 0.5 and 0.1 proposed, confirmed or changed at S-6a; (3) the layer's share fixed across levels and reported, with the additive share; (4) a hinge-layer condition weighed by the definition note and decided at S-C0, with the caution; (5) the pure-GRF cross-check firm; (6) sign words beside every level, tolerances unchanged; (7) stage M1's measured costs and the fits of `U4` in section 11.3; (8) the gloss of `iso` marked for the review; (9) D4 decided at S-6a as drafted, the note says whether one fit serves both rules; (10) the draft's three unverified statements noted as derived again and left for the review |

**Proposals that Tao has not ruled on (r3, review S1).** From `log/L2D_A3_discuss.md` ("Not ruled by Tao")
and from this fix round. Each becomes part of the plan only by Tao's approval of this file by its sha256;
until then each is open, and Tao may strike or change any of them at approval.

| Proposal | By | Where |
|---|---|---|
| The names `U4a` and `U4b` for the two settings of `U4` | reviser (r2) | 3.6 |
| Both settings of `U4` run wherever `U3` runs (Q16) | reviser (r2) | 12 |
| Requirements R10 and R11; design choices D10 to D12 | reviser (r2) | 3.6 |
| The fourth caution | reviser (r2); reworded in r3 | 2 |
| The layer-share gate | reviser (r2); what it tests said in r3 | 8.4 |
| The size of the pure-GRF cross-check (Q15) | reviser (r2): at most 60 data sets per wavelength. Fixer (r3): sized by bases | 8.3; 12 |
| The readings of `U4`'s fitted share | reviser (r2): "follows" on the plain π̂, and the gap divided by 0.4. Fixer (r3): the displacement, the branch and R, each against the silent-data reference | 6.4; 8.6 |
| The flags of a `U4` fit, the band of `edge` (0.021 to 0.026), the base rule of R (3 data sets, a mean silent-data gap of 0.1) | fixer (r3) | 3.6; 6.4 |
| The pre-fit unit list and `M3pre` for the gates before the fits; stage 1's M3 checked again after the fits | fixer (r3) | 8.2; 8.4 |
| The count gate before the main fit arrays (10 bases, 200 one-sided units per level) | fixer (r3), from row `open (counts)` | 8.4 |
| The mode check of `U4` on stage C's first base seed and its stop rule (6 or more of 18; fewer than 15 of 18) | fixer (r3), from section 5.3's shares | 8.5 |
| What gives way if the level −0.9 needs a near-additive landscape (Q17) | fixer (r3) | 8.2; 12 |
| What is enlarged if a level has too few bases (Q18) | fixer (r3) | 8.3; 12 |
| The unit set of the main reading is named (Q19) | fixer (r3) | 6.2; 6.4; 12 |
| The family names `fam-S`, `fam-W`, `fam-L`, `fam-H` | fixer (r3) | 2; 8.2 |

This amendment releases: for `U3` and `U4`, one design note, one plug-in with its checks and a pilot on
stage 3's pilot rows (stage 6); for the landscapes, a definition note, their code in a study copy, their
qualification, populations, data sets and truths in both simulators, fits of `U0`, `U2`, `U3`, `U4a` and
`U4b` on them, and the cross-check on the stored single-wave-field data sets (stage C). It does not
release a run of a new form on all of stage 1's data sets, and no forecasts on the new landscapes. Both
are priced at the gates.

## 2. What stays fixed

- **Everything of plan section 2.** The package is not changed. No commit, no push. Development
  simulations only; no real data and no result on real data; no sealed input. **Real data stay test
  data only.** The line is exploratory and its intervals are not confirmation. The residual prior is the
  default Gaussian. O-L1e's files are not written, its results are not read, its gates are not waited
  for.
- **Amendments 1 and 2**, wherever this file does not say otherwise: the author rule (the main session
  writes each brief from the plan's and the amendments' text only; agents start clean; author is never
  auditor); the split guard; new files only, add-only sync; the compute rules of `briefs/COMMON.md`
  (sbatch only; nothing multi-core or longer than 15 minutes on a login node; one fit, one population or
  one forecast run per task; no throttle; `--qos=xxlarge`; `--time` at most 12:00:00; one add-hours
  monitor in qos small for 3 days per array; NODE_FAIL never resubmitted; an estimate logged before
  every submission and sacct use after; no CPU-hour cap); every task loads exactly one study library by
  its path; at most one heavy R process on the Mac for this line.
- **The results of stages 3 and 4 stand.** `U2`: row `none` in the fits and in the forecasts; `U1`: row
  `none`. Neither is fitted again where its record exists (stage 1's frame), except 30 `U2` control fits (section 5.3).
  (r3, review S10) One exception, stated here: in the pure-GRF cross-check `U2` is fitted for the first time
  on stored data sets that are outside stage 1's frame and have no `U2` record (the controls at the
  wavelengths 0.2, 0.4 and 1.6). Where stage 4's `U2` record exists, it is read and `U2` is not fitted again
  (section 8.3).
  The library `lib_l2d_form`, its patch and its plug-in are not rebuilt, not edited, not overwritten.
- **The study's landscape code, simulators, design tables and stored populations are not edited.** Stage
  C works on a study copy with a patch, built apart, as stage M1 did for its rate patches.
- **Tao's decisions of section 1.** `U0` stays the default whatever stages 6 and C find. `U3` and `U4`
  are study-only.
- **Models** as plan section 5. The main session is Opus 5.5 at high effort.
- **Four cautions.** They go into every brief, note and report of stages 6 and C.
  1. No form is expected to win. Every outcome row of sections 6.4, 6.5 and 8.6 is equally reportable,
     row `fail` included. None is a failure of a stage.
  2. A simulation shows how a form behaves on landscapes that were built in a certain way. The study's
     landscapes hold no general direction between loss and gain, and stage 1's main cell holds a true
     coupling of about −0.53. (r3, review M2) That number is a blend: the main cell pools landscapes on a
     smooth background (−0.98 for the background alone) and on a patchy one (−0.28 alone; section 4.1). On
     them a form that uncouples can show a cost. A landscape with another coupling is an assumption of ours;
     a gain found on it follows from that assumption. Section 4 gives the numbers. The family of stage C
     makes two assumptions per level, not one: the coupling, and the share of the additive layer, which sets
     how large every difference is. And it equates "uncoupled" with independent steps, which is `U3`'s own
     prior; a truth that is uncoupled at one baseline copy number only and linear inside a direction, which
     is `U2`'s prior, is not on its axis. So on the new landscapes `U3` against `U2` leans to `U3` by
     construction (sections 4.4, 8.2). (r3, review S3) The same holds for `U4` along the whole curve:
     between the levels −1 and 0 the layer has the shape of `U4`'s own prior, so `U4` is fitted there to a
     truth of its own kind (section 4.4).
  3. Which coupling real cells have is a question of biology. No row and no curve answers it.
  4. Where the data of a data set are silent, `U4` answers with its prior. (r3, review M4) That is not
     always the preset p: it is the share that the prior prefers at the fitted total. For `U4b` that share
     equals p only near a total of 0.014 and falls as the total grows. For `U4a` it equals p up to a total
     of 0.023 and is one of two extremes above it (section 3.6). A good score of `U4a` on the study's
     landscapes (true coupling −0.53 in the main cell) can be a coincidence of its prior and is not by
     itself a sign that `U4` reads the data. The comparison of `U4a` with `U4b` and the curve of stage C are
     there to tell the two apart, and each reading of them is made against the silent-data reference
     (sections 3.6, 4.5, 6.4, 8.6).
- **Names.** Forms `U3` and `U4` (settings `U4a`, `U4b`). Stage 6 with steps 6.0 to 6.17, stops **S-6a** (Tao approves the design note;
  before any code of the forms), **S-6b** (a failed check before the pilot), **S-6c** (a failed forecast
  start check, or many failed fits), **S-6d** (a failed defect check of the scoring), gate **G-L2d-3a**,
  label `l2d_s6_<date>`. Stage C with steps C.1 to C.18, stops **S-C0** (Tao approves the landscape
  definition; before any landscape code), **S-C1** (after the qualification and the timing unit; before
  the population arrays), **S-C2** (a failed gate or defect check), gate **G-L2d-3b**, label
  `l2d_cpl_<date>`. The letter T still names no route. (r3) The candidate families of stage C are named `fam-S`,
  `fam-W`, `fam-L` and `fam-H` (r2 wrote F-S, F-W, F-L, F-H; renamed after review R8, because the letter F
  already names row F, the forecast members `F-L2d-…`, O-L1e's stage F and the plan's facts F2, F3, F7). New
  in r3: the measure `M3pre`, the gate file `log/gate_l2d_cpl_u4modes.txt`, the purpose `L2d-cpl-modes`.

## 3. What `U3` and `U4` must do, and what is left to their design note

### 3.1 Where `U2` uncouples, exactly

The stage-4 report says that `U2` "uncouples only at its reference", which holds 24% of the one-sided
units (8,375 of 34,801). That sentence is a simplification by karyotype. The form note (A3.3) gives the
exact statement. `U2`'s columns for chromosome c are up_c = max(k_c − r_c, 0) and down_c = max(r_c − k_c, 0).
So, for a unit (K, c), shell term apart:

| Where the major K sits at chromosome c | Gain step | Loss step | Before data |
|---|---|---|---|
| K_c = r_c (at the hinge) | u_c | d_c | independent: **uncoupled** |
| K_c above r_c (off the hinge) | u_c | −u_c | one coefficient: **tied**, slope −1 |
| K_c below r_c (off the hinge) | −d_c | d_c | one coefficient: **tied**, slope −1 |

u_c and d_c are `U2`'s two coefficients of chromosome c. Three things follow.

1. `U2` uncouples **per chromosome**, not per karyotype. A major other than the reference is uncoupled
   at every chromosome where it has the reference's copy number. It is tied only at the chromosomes
   where it differs from the reference.
2. So the true share of units that `U2` uncouples is **above 24%**. How far above is not in the stage-4
   tables: they split units by "the major is the reference" against "another major", not by K_c = r_c.
   Step 6.0 (section 5.1) counts it from the stored tables.
3. At a unit off the hinge the tie is strict. If K is one copy of c above r, the loss side of K is r
   itself, a major with many cells. `U2` then puts at the gain side of K the step from r to K again,
   with no trend uncertainty (form note A3.3: "stronger than `U0`, which leaves 2σq"). `U0` does the
   same in the mean when the two majors have equal weight (form note A1.4: slopes −1 and +1 "whatever
   the scales are"). These are the units where an inference from one side to the other is strongest,
   because the informed side is a major. `U2` does not remove it there.

### 3.1b In plain words: what `U3` gives up, and where a value without data then comes from (new in r2)

Seen from the reference, the tie off the hinge is **dosage continuation**: the next copy is expected to
do what the copy before it did. The example Tao was shown in the discussion:

- A: the reference, with 2 copies of chromosome 7 and many cells.
- B: a second major, A plus one copy of chromosome 7 (3 copies), with many cells. The data show B fitter
  than A by Δ. Both ends are majors, so this step is well measured.
- C: B plus one more copy (4 copies), no cells. D: A minus one copy (1 copy), no cells.

| Form | D (1 copy, no data) | C (4 copies, no data) |
|---|---|---|
| `U0` | A's value + the level − about Δ: a loss inferred from a gain | B's value + the level + about Δ: dosage continues |
| `U2` | A's value + the level | B's value + the level + Δ: dosage continues |
| `U3` | A's value + the level | B's value + the level |

(`U0`'s two cells are form note A1.4 for two majors of equal weight, with the curvature term left out;
`U2`'s are section 3.1.)

- **`U3` differs from `U2` in the cell of C only.** Seen from B, going back to 2 copies is B's loss and
  going to 4 copies is B's gain. "Uncouple at every major", applied at B, forbids using the first to
  guess the second. Both forms keep the step from 2 to 3 copies as one coefficient, read forwards from A
  and backwards from B (design choice D1).
- **Tao's reading (i), confirmed on 19 December (section 1):** gain and loss are meant relative to each
  major karyotype. So under `U3` the effect of the step from 2 to 3 copies says nothing about the effect
  of the step from 3 to 4 copies, wherever a major has 3 copies.
- **Why the two statements are one (new in r2; derived again by the review, R1: right).** Let the trend be a
  sum over chromosomes,
  and h(n) the part of one chromosome at n copies. The gain step at n copies is G(n) = h(n + 1) − h(n).
  The loss step is L(n) = h(n − 1) − h(n) = −G(n − 1). So the coupling of gain and loss at n copies is
  minus the correlation of the two successive one-copy steps that meet at n. "No inference from a gain to
  a loss at a major" and "no dosage continuation through that major's copy number" are the same
  statement. The coupling axis of stage C is therefore a dosage-continuation axis.
  (r3) The review adds that L(n) = −G(n − 1) holds for any landscape, not only for a trend that is a sum
  over chromosomes: the loss step of a karyotype is minus the gain step of the karyotype one copy below.
- **"No inference" is not "no value".** By form note A1.7, the fitted value of a karyotype without data
  is the sum of: (1) the fitted value of its major neighbour; (2) the level; (3) the same step of the
  same chromosome where it has data elsewhere in the data set (at another major with the same copy
  number), taken over in full, which `U3` keeps; (4) what its own two zero counts say, which is little
  (form note A1.5). `U0` and `U2` add a term that is specific to the chromosome, from the other side or
  from the step before. `U3` adds none. So under `U3` the neighbours without data around a major all get
  about that major's value plus the level, with a wider uncertainty.

### 3.2 What "uncouple at every major" means

**Requirement R1 (the definition of `U3`).** Take any data set, any major K of it and any chromosome c. Before
data, given the prior scales, the trend's gain step and the trend's loss step of (K, c) are independent
(zero prior covariance, shell term apart). This holds at the hinge and off the hinge, whatever the
centre of the data is, however many majors there are, and also when one of the two sides is itself a
major.

What R1 says about each form: `U0` fails it at almost every unit (form note A1.3: the covariance is
(1 − 4x²)σq² − σb², x the offset of the major from the centre). `U1` meets it only at x = 0. `U2` meets
it at the hinge only. `U3` must meet it at every unit. `U4` does not meet R1 and is not asked to: its
prior covariance of the two steps is minus the square of its dosage scale, which the data set (section
3.6).

What R1 does not ask, and the note must say for the form it proposes:

- R1 is about the prior. After the fit, two sides still share the fitted level, the fitted scale and
  the intercept. That is not a coupling of gain against loss.
- R1 allows one side to learn from **the same side of the same chromosome** at another major with the
  same copy number. `U0` and `U2` both do that through additivity (form note A1.7, item 2).
- R1 does not settle one case, which is Tao's to rule on (design choice D1 below): the same change of
  copy number seen from its two ends at two different majors.

### 3.3 What `U3` and `U4` must keep

R2 to R7 and R9 hold for `U4` as for `U3`. R8 is `U3`'s. `U4` has two more, R10 and R11 (section 3.6).

| # | Requirement |
|---|---|
| R2 | **Off means `U0`, bit for bit.** The form argument's default is `U0`. With the default, the study copy gives the stored default fit with `identical()` on the ten fields of stage 3's identity check |
| R3 | **`U2` is untouched.** The new study copy still holds `U2`. A `U2` fit through it equals stage 3's record of the same fit id on the same fields |
| R4 | **The form reaches every rebuild.** The form and everything needed to build its columns again are stored in the fit's settings and in the fit record. The rebuild, prediction outside the domain and the draws of `as_alfak` build the design from the stored values, and a stored value that differs from the recomputed one is a stop (plug-in note 2.3, 2.4) |
| R5 | **Refusals as in stage 3.** Held-out folds of `as_alfak` under `U3` or `U4`, data with more than two time points, a replaced design in a rebuild: each stops with a clear message and has a unit test |
| R6 | **No change in C++** unless the note shows one is needed. If the note finds that one is needed: it is put to Tao at S-6a, before any code, because the identity of the compiled library with stage 2's (stage-3 report 4.1) would be lost. (r3, review S8) If the need turns up later, during steps 6.3 to 6.5: the step stops at once and the main session calls stop S-6b then, not at step 6.9 |
| R7 | **Common random numbers.** A fit of a new form uses the stored default fit's seed key. The form and its setting are in the fit id, never in the fit's seed key (the extra starts of the mode check have keys of their own) |
| R8 | **One major gives `U2`.** In a data set where every major has the reference's copy number at every chromosome, `U3` and `U2` are the same model inside the domain. The note says how exact the identity is (bit for bit if the two designs are identical matrices) and makes it a check. (r3, review R2) For an identity bit for bit the note uses `U2`'s sign and order of columns (`U2`'s down coefficient is h(r − 1) − h(r)) |
| R9 | **A structure check on every fit**, as in stage 3, extended to what `U3` and `U4` store |

### 3.4 Candidates the note must weigh

The note of step 6.1 weighs at least these, derives R1 for the one it proposes, and says why the others
are not proposed.

| Candidate | What it is | For | Against |
|---|---|---|---|
| **I, independent level steps** (the form note's own third shape, A3.3, "independent increments") | Per chromosome, every one-copy step between two neighbouring copy numbers seen in the domain has its own coefficient, with independent priors. The trend stays a sum over chromosomes of one function of the copy number | Meets R1 at every unit: the gain step of (K, c) is the step above K_c, the loss step is the step below it, and they are two coefficients. No reference is needed for the fit. With one major it is `U2` (R8). The columns of `U0` and of `U2` both lie in its column space inside the domain | More coefficients: 44 plus, per chromosome, the spread of the majors' copy numbers. The set of copy numbers must be stored and rebuilt. No dosage: a second gain learns nothing from the first. Copy numbers outside the fitted set have no coefficient (D4) |
| **L, local sides** | Gain and loss coefficients are counted from the **nearest major**, not from one reference. Either shared over majors (44 coefficients) or one pair per major | Meets R1 and also cuts the case of D1: a gain seen at one major says nothing about a loss at another | The trend is no longer a sum over chromosomes. "Nearest major" enters the design, with ties, and changes between folds. The differences between majors need a model of their own. Prediction two steps out needs a rule. Much more code must follow |
| Partial forms | `U0` or `U2` plus extra free terms; a wider curvature scale; `U1` | Small changes | They weaken the tie and do not remove it. R1 fails. **Not candidates for `U3`.** One form of this kind, candidate I's steps plus a dosage coefficient with a fitted scale of its own, is added by Tao's ruling as a form of its own, `U4` (section 3.6) |

A derived point (new in the draft; the review derived it again, R1: right). If the trend stays additive over
chromosomes, R1 at a major with copy number n of chromosome c says exactly this: the step from n − 1 to n
and the step from n to n + 1 have independent priors. So every additive form that meets R1 has
independent priors for the two steps that meet at any major's copy number. Candidate I is the simplest
such form. Ties between steps that do not meet at a major (a gain and the next gain but one) are not
forbidden by R1; the note names what it does with them. (r2: the reviser derived this point again and
agrees; (r3) so did the review, R1. Section 3.1b states it as: the coupling at n copies is minus the
correlation of the two steps that meet at n.)

### 3.5 Open design choices, with candidate answers and a proposed default

The note settles each from mathematics and from the package's code. It does not settle any of them from
a simulated score: choosing a form because it scores well on these landscapes would fit the form to the
simulator (form note A3.3 gives the same reason against the plateau shape). Items marked **Tao** are
decided by Tao at stop S-6a. D1 was ruled in principle on 19 December 2026 (section 1) and is confirmed
there. D2 to D9 hold for `U3` and for the step block of `U4`; D10 to D13 of section 3.6 are `U4`'s own.

| # | Choice | Candidate answers | Proposed default and why |
|---|---|---|---|
| D1 (**Tao**) | The same change of copy number seen from two ends. Major K has n copies of c; major K′ has n + 1. The gain step of K and the loss step of K′ are the same step, read forwards and backwards. Does Tao's rule forbid using one for the other? | (a) No: it is one step, not an inference from a gain to a loss. Candidate I. (b) Yes, also across karyotypes. Candidate L | **(a), candidate I. Ruled in principle by Tao on 19 December 2026, 23:15 EST (section 1); S-6a confirms it with the counts. Candidate L is not developed unless Tao changes D1 there.** When K′ is K plus one copy of c, the two steps are the same pair of karyotypes and the statement is an identity. When K and K′ also differ elsewhere, it is the additivity over chromosomes that the trend has always had; the residual term still fits what is not additive where there are cells. (b) gives up the additive trend and costs far more code. The note counts, from the data alone, how many one-sided units are of this kind, so that Tao sees what (a) leaves in |
| D2 | Scales | (a) One scale for all step coefficients, prior mean of its log at log(0.01·√2), as `U2`. (b) Two scales, by direction away from the reference | **(a).** A first step has the same prior as under `U2`, so `U3` against `U2` differs in the coupling alone, and R8 holds. A shared scale lets the size of gains inform the size of losses, not their sign; the note says so plainly. (b) needs two scales from few informed sides each (form note A3.3) |
| D3 | The reference of the parameterisation | The dominant karyotype, as `U2`; or none | **The dominant karyotype.** Under candidate I it only fixes which karyotype the intercept describes and the signs of the columns. The note shows what in a fit depends on it (the intercept's prior) and how much |
| D4 (**Tao**) | Copy numbers outside the fitted set (prediction outside the domain, the map of `as_alfak`, so the forecasts and package D's scores two steps from the data) | (a) Continue the outermost fitted step of that side, as `U2` does: a gain continues a gain, a loss a loss. (b) No further step in the mean, with the prior variance of an unseen step added: what the model's own prior says. (c) Shell term only | **(a) for the pilot.** With (a), `U3` and `U2` give the same map wherever every major has the reference's copy number, so the pilot changes one thing at a time: the tie off the hinge. (a) infers from a gain to a further gain, never from a gain to a loss. (b) is the consistent reading of independent steps and is the natural rule if `U3` is ever proposed for the package; it changes two things at once against `U2`. The note says whether the same fit can be exported under both rules at no new fit, and at what forecast cost. (r2) With reading (i) confirmed, (b) is the rule that agrees with what `U3` does inside the domain. If one fit serves both rules, the note prices a second export and forecast of the pilot rows under (b) (576 runs per form, about 15 CPU-h at stage 4's 0.0262 CPU-h per run), for Tao at S-6a |
| D5 | Does a design whose number of columns differs between data sets break any code on the fit, rebuild, prediction or `as_alfak` path? | Settled from the code, as question Q7 was in stage 3 (plug-in note 2.7) | No default. If a path assumes 2 × 22 trend columns and cannot follow by data alone: found by the note, it is put to Tao at S-6a, before any code; found during steps 6.3 to 6.5, the step stops at once and the main session calls stop S-6b then (r3, review S8) |
| D6 | Steps that only appear in a sum (two majors three or more copies apart at one chromosome) | Keep each as a coefficient with its prior; or merge them | The note decides and shows the fit is well posed |
| D7 | Redundancy with the shell term and the intercept | As form note A2.1 for `U2` at one major; derived again for several majors | The note derives it |
| D8 | The start values of the mode check | Four extra seeded starts, at least one off every line of symmetry of the form (amendment 1, 3.3) | The note fixes them for `U3`'s variable number of coefficients, and for `U4`'s two scales (D12) |
| D9 | What is stored | The form, the reference, the per-chromosome set of copy numbers; for `U4` also p and the two prior medians (R11); each recomputed and compared at every rebuild | The note names the fields; `trend$reference` keeps its present meaning |

Limits the note carries forward unchanged: the calibrated standard deviation uses constants fitted on
`U0` fits (plug-in note 2.8); held-out folds and series data are refused (R5).

### 3.6 `U4`: a form that fits how far a step continues the step before it (new in r2)

**Why it is added.** `U3` fixes the answer "no continuation". `U2` fixes the answer "continuation"
everywhere but at its hinge. Neither has a parameter for it, and a fit of either says nothing about
whether a data set holds dosage continuation. `U0` has such a parameter in the ratio of its two scales,
but only at the centre. Off the centre by half a copy or more the coupling is negative whatever the
scales are, and between two majors of equal weight the slope is −1 whatever the scales are (form note
A1.3, A1.4). Stage 1 set `U0`'s fitted coupling beside the true one by group (its
report 3.2, columns `m2_split` and `m3_split`): the truth runs from −0.981 to −0.284 and the fit from
−0.877 to −0.590, and the order does not match (`bg-MG`: truth −0.284, fit −0.681). Tao's question in the
discussion was what a form can do if it is not known whether dosage continuation exists. `U4` lets the
data say, as far as they can, and the same way at every major.

**Definition (the note of step 6.1 makes it exact).**

- **Columns.** `U3`'s step columns, and per chromosome one dosage column: the copy number counted from
  the reference's, k_c − r_c. The dosage column lies in the span of the step columns; the two priors
  make the model well posed, and the note shows it (D7).
  (r3) The review derived both (R1). Inside the domain the dosage column of a chromosome is exactly the sum
  of its step columns (weighted by width where D6 merges steps). The model is well posed: the priors are
  Gaussian and the scales are bounded below by 1e-4, so the inner Hessian is positive definite. But the
  likelihood does not separate d_c from the steps. Only the variance structure and the prior do. That is why
  every reading of π̂ needs the guards of sections 6.4 and 8.6.
- **Priors.** Dosage coefficients N(0, σd²). Step coefficients N(0, σs²). Both scales are fitted, each
  with the package's normal prior on its log (standard deviation 1.5; form note A1.1), inside the
  package's bounds (1e-4 to 0.5; form note A1.6).
- **Prior medians.** σd: 0.01·√2·√p. σs: 0.01·√2·√(1 − p). So at the medians a first step has the prior
  standard deviation 0.01·√2 for every p, as under `U0`, `U2` and `U3` (form note A3.3), and p alone
  sets the split.
- **Coupling.** The gain step of a unit is d_c plus the step above; the loss step is −d_c minus the step
  below. Before data and given the scales their covariance is −σd² and each variance is σd² + σs². So
  the coupling is −σd² / (σd² + σs²) at every unit, whatever the centre, the reference and the number of
  majors are (shell term apart). At the prior medians it is −p (r3: the review derived both, R1: right). The **fitted share** is
  π̂ = σ̂d² / (σ̂d² + σ̂s²).
- **Limits.** With σd at its lower bound `U4` is `U3` in practice (not bit for bit). With σs at its
  lower bound it is straight-line dosage. `U4` expresses couplings from −1 to 0. A coupling above 0 (an
  optimum copy number) is outside its range; its nearest model there is `U3`.
- **C++.** No change is expected: the template takes the groups, the free scales and the prior means of
  the log scales through its data and has two scale slots that can be left free (form note A3.1). R6
  applies.

**Two settings.** `U4a`: p = 0.5, the reading of "not known"; prior medians 0.0100 and 0.0100. `U4b`:
p = 0.1, a preset near "no continuation"; prior medians 0.0045 and 0.0134. Both are proposed here. Tao
confirms or changes them at S-6a (D13, Q13). p comes from reasoning or from Tao's biological judgement.
It is never chosen from a simulated score and never from real data.

**What the data can tell, and why there are two settings.** Transferred from form note A1.6, which derives
it for `U0`'s two scales. (r3) The review derived the transfer again (R1, S12, M4): it holds for `U4a`, and
it was incomplete in two places, which are written in below. The note of step 6.1 derives all of it again,
with the bounds of the scales.

- A unit with one informed side shows one number with the variance σd² + σs² (plus residual and noise). So
  one-sided units tell the **total** T = √(σd² + σs²), not the split, as long as their majors have the same
  copy number of the chromosome.
- The split comes from four places only: units with both sides informed; steps between majors; (r3, review
  S12) one-sided units of one chromosome at majors with different copy numbers, whose steps share the dosage
  coefficient d_c and no step coefficient (this is `U4`'s counterpart of the offset x ≠ 0 of form note A1.6,
  which r2 had dropped); and the prior of the two log scales. In the study's main cell a data set holds on
  average about 11 units with both sides informed and about 23 one-sided units (16,996 and 34,801 units in
  1,502 data sets; stage-4 report, outcome).
- **What the prior alone gives: the silent-data reference π° (r3, review M4).** Take the case in which the
  data fix T and say nothing on the split. The fit then goes to the share at which the prior of the two log
  scales is largest on the curve σd² + σs² = T². That share depends on T and on p:

  | T | `U4a` (p = 0.5): π° | `U4b` (p = 0.1): π° | Silent-data gap, `U4a` minus `U4b` |
  |---|---|---|---|
  | 0.0100 | 0.50 | 0.17 | 0.33 |
  | 0.0141 (the total at the prior medians) | 0.50 | 0.10 | 0.40 |
  | 0.0174 (stage 1's typical total for `U0`) | 0.50 | 0.068 | 0.43 |
  | 0.0233 (the threshold of `U4a`) | 0.50 | 0.038 | 0.46 |
  | 0.030 | 0.83 or 0.17 (two modes) | 0.023 | 0.81 or 0.14 |
  | 0.050 | 0.95 or 0.05 (two modes) | 0.008 | 0.95 or 0.04 |

  (The review's table, computed again by the fixer, with the gap added. Arithmetic under the assumption just
  named; the bounds of the scales are left out.) Three things follow.
  1. The share a silent data set falls back to is not the preset p. It is π°(T), which moves with T. For
     `U4b` it is p only at T = 0.0141. For `U4a` it is p up to the threshold and one of two other values
     above it. So "the coupling each setting falls back to" is a curve over T, not one number.
  2. For `U4a` the threshold is T* = 0.01·√2·e^½ = 0.0233, whatever the standard deviation of the prior
     (1.5) is. Below it the prior prefers the equal split. Above it the prior has two modes, one towards
     straight-line dosage and one towards no continuation, and does not say which; small asymmetries of the
     data then choose, and a fit can stay on the saddle between them (form note A1.6 and C3). `U4b` has one
     mode over the range of the table; a second, weaker mode towards straight-line dosage appears between T
     = 0.05 and 0.08 (the fixer's arithmetic).
  3. So the gap that silent data leave between the two settings is a function of T and of the branch: from
     0.04 to 0.95 in the table. It is not 0.4. A small gap can be met by the prior alone (the lower branch
     at a large T), and so can a large one. r2's reading "near 0: the data decide" could therefore be met
     with nothing learned from the data. Sections 6.4 and 8.6 now read every π̂ against π° at that fit's own
     T̂ and branch.
- Stage 1's typical total for `U0` is 0.0174 (form note A1.6), below the threshold. On stage C the layer
  gives the trend more to explain, so the total is expected to be larger there, and may lie above the
  threshold at every level. The notes of steps 6.1 and C.1 predict T̂ and the flag per level and setting
  before any fit (sections 5.2, 8.2). Stage 6's mode check does not test that regime, so a mode check of
  `U4` runs on stage C's first base seed before the main fit arrays (section 8.5).
- So in a sparse data set `U4`'s answer is largely its prior (caution 4). No default is free of an
  assumption: p = 0.5 is "half continuation" at small totals and "one of two extremes" at large ones, not
  "nothing assumed".
- The two settings measure this. Where both fits leave their silent-data references and come to the same π̂,
  the data decide. Where each stays at its own reference, the prior decides. Sections 6.4 and 8.6 fix how
  this is read.

**Reported for every `U4` fit (r3, review M4).** The two fitted scales, T̂ and π̂; the **flag**; π°(T̂) for
that flag; the displacement π̂ − π°(T̂). The flag is `one` (the prior has one mode at T̂), `upper` or
`lower` (the prior has two modes; the side of the saddle on which π̂ lies; `upper` is towards straight-line
dosage), `edge` (T̂ lies in the band around a threshold in which the prior is nearly flat in the split and
π° is not sharp; proposed for `U4a`: 0.021 to 0.026; the note fixes the band for both settings), or `bound`
(a scale at a bound of the box). Fits flagged `edge` or `bound` are counted and are left out of the readings
that use π°.

**Requirements of `U4`**, beside R2 to R7 and R9:

| # | Requirement |
|---|---|
| R10 | **`U4`'s step block is `U3`'s.** On the same data set the step columns of the two forms are identical matrices, and the dosage columns equal k_c − r_c. Part of the structure check |
| R11 | **p is stored and follows every rebuild.** p and the two prior medians are in the fit's settings and in the fit record, and are recomputed and compared at every rebuild, as R4 asks. π̂, the fitted total T̂, the flag, π°(T̂) and the displacement are computed from the stored scales and are columns of the fits table (r3, review M4) |

**Design choices of `U4`** (the note settles them from mathematics and from the code, never from a
simulated score):

| # | Choice | Proposed default and why |
|---|---|---|
| D10 | The origin of the dosage column: the reference's copy number, or the centre | The reference's: an integer vector that is stored already for the step block. The note shows what in a fit depends on it |
| D11 | Copy numbers outside the fitted set | The dosage part continues by its definition; the step part follows D4. The note says what `U4` then puts two steps out under D4 (a) and under D4 (b) |
| D12 | Starts of the mode check for two scales | As D8, with at least one start on each side of the line on which the two scales stand in the ratio of their prior medians. (r3, review M4) Where the prior has two modes at the fitted total, at least one start lies on each side of the saddle between them. The note says whether the standard start lies on a line of symmetry of the objective, as `U0`'s does (form note A1.6) |
| D13 (**Tao**) | p of the two settings | 0.5 and 0.1 (above). Decided at S-6a, after the note has given the share each setting falls back to at each total (the table of π°; r3) |

The note sets `U4` beside `U0`, `U2` and `U3` in a table of what each form puts at a side without data
and with what uncertainty (as form note A4).

## 4. What the simulations can and cannot show

### 4.1 Direction and coupling are two things

- **Direction.** Is a loss worse than a gain on average? The study's landscapes hold no such general
  direction (plan F7). Nothing about a direction can be learned from them.
- **Coupling.** At one karyotype, does the true gain step of a chromosome tell the true loss step of
  the same chromosome? In the study's landscapes it does. They are built from smooth wave fields
  (landscape definition sections 1 to 4), so a gain step and a loss step tend to have opposite signs.
  Stage 1 measured the true coupling at −0.531 and `U0`'s fitted coupling at −0.700 in its main cell.
  (r3, review M2) The main cell pools the driver groups `iso`, `chr` and `ctx`, and each of them holds
  landscapes on the smooth background `G-w0p8` and on the patchy background `MG-J3-P4-g` (design note 2.6).
  The backgrounds alone were measured at −0.981 and −0.284. So −0.531 is a blend of two kinds of landscape,
  not the coupling of one kind.

"The conclusion is set when the simulator is set up" means this. The simulator is the pair of programs
that grow a cell population on a landscape (ABM-Karst, ABM-alfak) together with the landscape they are
given. The true coupling of every simulated population was fixed when the landscape families were
defined (the landscape definition of 5 December 2026 and the design note of 5 and 6 December), for
reasons that had nothing to do with coupling. Every later fit inherits it.

### 4.2 Why uncoupling has cost so far, in numbers

Form note A5. λ is the share of an informed side's deviation that the fit believes, between 0 and 1.

- A fit that carries the informed side across with slope κ has, at the side without data, a mean square
  error of V · (1 − λ · (2κρ − κ²)). A form that predicts the level has V.
- So borrowing beats the level exactly when 2κρ is above κ²: when the true coupling has the fit's sign
  and is more than half as strong as the fitted one. Here 0.531 is above 0.350. Borrowing is right on
  average on these landscapes.
- With stage 1's numbers the ratio fit / level is √(1 − 0.2534 · λ), which is the measured M4 of 0.981
  at λ = 0.149. A form that gives up all borrowing should then be about 1 / 0.981 = 1.019 times worse at
  sides without data. Stage 4 measured 1.023 for `U2` (1.0275 on the units of M4). The cost seen in
  stages 3 and 4 is the size the algebra gives.

So the cost is a consequence of how the landscapes were built. It is not a finding about chromosomes.

**What the stored results already hint**, for the reader only (cells differ in more than their coupling,
two of them have few bases, and (r3) `iso`, `chr` and `ctx` each pool landscapes on both backgrounds): where
the true coupling is stronger, `U2` cost more.

| Cell (oracle arm, lit1 to lit3) | True coupling, stage 1 (`m3_split`) | Cu of `U2`, stage 4 |
|---|---|---|
| `bg-G` | −0.981 | 1.127 [1.017, 1.199], 7 bases |
| `chr` | −0.675 | 1.021 |
| `iso` | −0.637 | 1.021 |
| `ctx` | −0.448 | 1.015 |
| `bg-MG` | −0.284 | 1.006 [0.993, 1.045], 12 bases |

### 4.3 What stage 6 (the pilot on the study's own landscapes) can and cannot show

It can show: what `U3` costs on landscapes with a true coupling near −0.53 (a blend; section 4.1), at sides
without data, at
sides with data and in forecasts, beside `U2` and `U0` on the same data sets and random numbers; whether
`U3` fits where `U0` fits; and what happens at the units off the hinge, the only place where `U3` differs
from `U2`. Read through the formula above with slope −1 (new in the draft; the review found the arithmetic
right, R1; a reading, not a measurement): borrowing beats the level there only when the true coupling is stronger than −0.5, and the
overall −0.531 is barely past that. The ratio would be √(1 − 0.062 · λ): 0.995 at λ = 0.15 and 0.969 at
λ = 1. So at these units the study's landscapes sit near break-even, and the true coupling at exactly
these units was not measured in anything this amendment read. `U3` may cost a little there, or help a
little. The note of step 6.1 writes its own predictions before any fit.

For `U4` the pilot can show: whether it fits where `U0` fits, with its two scales; where its fitted
share π̂ lies under each setting on landscapes with a true coupling near −0.53; and how far `U4a` and
`U4b` stay apart on these data sets, each read against its silent-data reference (r3). It cannot show that
`U4` reads the data: `U4a`'s preset (−0.5) sits beside the truth (−0.53) here, and at stage 1's typical total
(0.0174) `U4a`'s silent-data reference is also 0.5 (section 3.6; caution 4).

It cannot show whether `U3` would pay under another coupling, or whether `U4` follows one. Stage C is
for that.

### 4.4 What stage C (landscapes with a set coupling) can and cannot show

**It can show** a curve: for each set level of the true coupling, the error of `U3` and of `U2` against
`U0`. From it: at which coupling uncoupling starts to pay in real KARST fits (the formula puts the
break-even near half the fitted coupling, which itself moves with the truth); how far `U0` adapts by
itself through its two scales (it cannot adapt at units off the hinge beside a second major, where its
slope is −1 whatever the scales are); and that the plug-in and the scorer report a gain as readily as a
cost.

**It cannot show** which coupling real cells have. **Every landscape of stage C is an assumption.** A
level of the curve says how each form behaves if chromosomes were coupled that much. It does not say
that they are. A gain of `U3` at the level 0 follows from having built landscapes at the level 0. Real
data stay test data only: they are not read to choose a level, and no level is called "realistic" in any
report of this line.

**Expected sizes (new in r2; the review found the arithmetic right, R1; a reading, not the predictions of
record, which the note of step 6.1 writes).** Take the formula of 4.2 with stage 1's λ = 0.149 and with `U0`'s fitted coupling
kept at −0.70. A form that predicts the level then has, against `U0`, an error ratio of 1.063 at a true
coupling of −0.9, 1.016 at −0.5, 0.990 at −0.25, 0.965 at 0 and 0.943 at +0.25. If `U0` adapts to the
truth, the differences are smaller. (r3, review R1 and R3) The premise is unmeasured: `U0`'s fitted coupling
and λ are held at stage 1's values. The like-for-like pair of stage 1 is `m2_split` −0.708 against `m3_split`;
with −0.708 the ratios change in the third decimal. Two things follow.

- With sizes like these the words of row U (tolerance 0.05 at sides without data) would be `none` at the
  levels −0.5, −0.25 and 0. A trend would show in the sign words and in the slope within base (section
  8.6), which have no tolerance band. The tolerances are not changed for this.
- λ is not a constant of nature. It is the share of an informed side's deviation that the trend is
  allowed to explain. A landscape with a large additive layer gives the trend more to explain, so λ
  rises and every difference between the forms grows. The layer's share is therefore a second assumption
  of every level. It is fixed across levels, stated and reported (L2, section 8.1).

**What the family cannot compare fairly: `U3` against `U2`.** At a correlation of 0 between successive steps
the layer of family `fam-S` (section 8.2) is `U3`'s own prior. At a correlation of 1 it is straight-line
dosage. `U2`'s own prior, two independent straight lines that meet at one baseline copy number, is not on
this axis. So on the new landscapes `U2` can at best tie with `U3` at the level 0, by construction. The
reports say so wherever `U3` and `U2` are set side by side. A hinge-layer condition (section 8.2, candidate
`fam-H`) would be `U2`'s home ground where `U2`'s hinge r_c is the founder's copy number (r3, review R6);
the definition note weighs it and Tao decides at S-C0 (Q14).

**And `U4` is on its own ground along the curve (r3, review S3).** If the layer is built as one common slope
per chromosome plus independent steps, then for every φ from 0 to 1 the layer is exactly `U4`'s prior with π
= φ. If it is built as a chain, in which each step depends on the step before it, it is nearly so for
neighbouring steps. So between the levels −1 and 0 `U4` is fitted to a truth of its own shape, as `U3` is at
the level 0. A good score of `U4` there, and a fitted share that follows the level, are then partly built
in. Every note and report says so wherever `U4` stands beside another form. The definition note says which
of the two constructions it uses. The pure-GRF cross-check (section 8.3) and the study's own landscapes
(stage 6) are the places where `U4` is read on a truth that is not of its shape.

### 4.5 What `U4` can and cannot show on the curve (new in r2)

**It can show** whether a form can read dosage continuation from data of this kind: the true coupling of
each level is set by us, so the fitted share π̂ can be set beside it. (r3, review M4) π̂ is never read by
itself. It is read against the silent-data reference π° at each fit's own total (section 3.6). If π̂ leaves
π° further at the level −0.9 than at the level 0, as the set coupling asks, the form reads the data. If
every π̂ sits at its π° at every level, data of this kind do not hold the answer, and only a rule from
biology can give it. It can also show what a wrong prior costs: `U4b` at the level −0.9, and `U4a` at the
level 0. (r3, review S3) All of this is on `U4`'s own ground (section 4.4): the curve can show that `U4`
reads a truth of its own shape, not that it reads any truth.

**It cannot show** that real data hold as much two-sided information as the new data sets do. The counts
of units with both sides informed per data set are reported per level beside every reading of `U4`. And
it cannot show which p is right for real cells: that is caution 3 again.

## 5. Stage 6: the steps before the pilot

### 5.1 Step 6.0: a re-reading of the stored stage-4 tables by hinge (no new fit)

Purpose: to set `U3` beside `U2` fairly, one must know where `U2` is already uncoupled. That is not in
any stored summary (section 3.1).

- **Input.** Stage 4's per-unit table (`results_hpc/l2d/l2d_s4_20261219/tables/l2d_s4_units.tsv.gz`), its
  fits table and its base table. No fit record, no forecast record. None of these tables has a `split`
  column (stage-4 note 5.6); the script still starts the split guard first, as every script does.
- **The split, fixed here.** For every unit: `at_hinge` (K_c = r_c) or `off_hinge` (K_c ≠ r_c), K and r
  taken from the table's `major` and `form_reference` columns. Within `off_hinge`: the informed side is
  itself a major, or not. r depends on the counts only, so the split is a property of the data and is the
  same for every form and arm.
- **What is computed**, for stage 4's main cell (`iso`, `chr`, `ctx` pooled per base, oracle arm, lit1 to
  lit3), and beside for the default arm, r1, and stage 3's pilot data sets alone: the counts of units,
  one-sided units, informed sides and bases per level; Cu and Ci of `U2` against `U0` per level, with
  stage 4's base rule (at least 20 sides from at least 3 data sets), median over bases, 95% interval
  from 10,000 resamples of whole bases, and the words of section 6.4; Tao's point per level (shares
  wrongly low under `U0` and `U2`, the four pooled counts); the shares of wrongly low and wrongly high at
  the side without data per level. Seed keys begin `d1|table|l2d_s6r|`.
- **Checks of the script (a failure is a stop for the main session).** Counted on the per-unit table before
  the base rule, the two levels sum to stage 4's counts (34,801 one-sided units and 68,793 informed sides in
  the main cell). (r3, review S5) Counted in the cells after the base rule they can sum to less, because a
  unit enters a cell's count only when its base has a value there (in the stage-4 report 3.4 the x bins sum
  to 34,784 and the event marks to 34,677); the script reports those sums and the difference by base, and
  they are not a check. Without the split, the
  per-base Cu and Ci equal stage 4's base table to 1e-10. Every unit at the reference karyotype is
  `at_hinge`. An independent re-computation by other code agrees on every count and value.
- **How it is read.** Beside. It makes no row and decides nothing. Its counts go to the note of step 6.1
  and to Tao at S-6a. Its error ratios go to Tao at S-6a and into the stage-6 report; **the note does not
  use them to choose between candidates** (section 3.5).
- **The stratum `hng`, by a rule fixed here.** If stage 3's stratum `avg` (368 data sets, oracle arm)
  holds fewer than 200 one-sided units off the hinge, or fewer than 10 bases with a value for Cu off the
  hinge, the pilot gets one more stratum, `hng`: up to 100 data sets of `iso`, `chr`, `ctx` at lit1 to
  lit3 that are not in stage 3's pilot and hold at least one one-sided unit off the hinge, drawn by a
  seeded order spread over bases as stage 3 drew `evt` (plug-in note 5.4), oracle arm. The selection
  reads classes and copy numbers only, no error of any fit. `hng` is read beside and never enters the
  main reading. It costs only fits and forecasts of the new forms: the `U2` fits and forecasts of every
  frame data set exist from stage 4. Tao may strike it (section 12, Q5).

Why a re-reading and not only the pilot: the stored tables hold `U2` and `U0` on all 2,828 data sets,
about six times the pilot's 476. The pilot then adds the new forms on its own data sets with the same
split.

### 5.2 Steps 6.1 and 6.2: the design note, its review, stop S-6a

The note `design/D2d_U3U4.md` holds: the major's definition quoted; section 3.1's table derived again; R1
proved for the form it proposes; the candidates of 3.4 weighed; every choice D1 to D9 settled or put to
Tao with a recommendation; the columns, groups, free scales and prior means; a table of what `U3` puts at
a side without data and its uncertainty, beside `U0` and `U2` (as form note A4); the price by the algebra
of form note A5, with its predictions for the pilot **and for every level of stage C's curve**, written
before any fit; **for `U4`** (section 3.6): the definition made exact; the coupling formula derived; form
note A1.6's algebra derived again for `U4` at both settings (what one-sided units tell, also at majors with
different copy numbers of one chromosome; the thresholds; the silent-data reference π°(T) of each setting
with the bounds of the box, and the band of the flag `edge`; whether the standard start lies on a line of
symmetry; how far the assumption "silent data fix the total only" holds); (r3, review M4) the fitted total
T̂ and the flag it predicts per setting for the pilot, and for stage C as a formula in the layer's share and
step size, which the note of step C.1 turns into numbers per level; (r3, review R2) R8 with `U2`'s sign and
order of columns; (r3, review R3) which of slope and correlation each reading of the coupling uses; the
proof that the model is well posed with a dosage column in the span of the step columns; D10 to D13; R10
and R11; its predictions of π̂, Cu and Ci per setting for the pilot and for every level of the curve,
written before any fit; the patch as requirements, row by row of form note A3.6 and plug-in note 2.3; what is
stored and compared at a rebuild; the fit ids, variants and seed route; the checks of section 5.3 with
their tests; the unit tests; the scorer's changes; rows U and F made exact (it may tighten sections 6.4
and 6.5, never loosen them); the forecast wrapper file by file; the tables and their columns; the timing
plan; "can a row or a check be met or missed by construction?".

The review (another agent) derives the algebra again; checks every "must follow" in the code; asks
whether R1 really holds at every unit, also where a side is a major and where two majors are several
copies apart; whether a row can be met or missed by construction; whether any choice was made with a
simulated score in view; for `U4`, whether the transferred algebra holds, and whether a reading of
section 6.4 or 8.6 can be met by the priors alone at any fitted total. A fix round by the author gives
`design/D2d_U3U4_r2.md`; a re-check follows.

**Stop S-6a.** Tao reads the note's summary, the review's verdict and the numbers of step 6.0, confirms
D1, decides D4 and D13 (p of `U4a` and `U4b`), and approves the note by its sha256. No code of the forms
is written before. (r3, review S8) If the note finds that a change in C++ is needed (R6), or a path that
cannot follow a design with a variable number of columns (D5), Tao decides on it here.

### 5.3 The study copy, the plug-in and the checks before the pilot

A **second study copy** of the package: the files at `db9893c1` plus a new patch `R/kn_l2d_form3.patch`,
built into its own library `lib_l2d_form3` (`DESCRIPTION` line `KnL2dBuild: form3`). The new patch is the
stage-3 patch (`9ce8d30c…`) plus `U3` and `U4`; the audit shows that it differs from the stage-3 patch
only where marked. The form argument becomes `c("U0", "U1", "U2", "U3", "U4")`, default `U0`; how p is
passed is the note's. `lib_l2d_form` is never
loaded in stage 6 or stage C. Stage M1's libraries are never loaded either.

All fits of this section run through the new plug-in, with its fit-id scheme and the stored seed key.

| Check | Content | Fits | Pass, or stop S-6b |
|---|---|---|---|
| Source, compiled library, nodes | As stage 3 (plug-in note 4.1), for the check set's stored fits. If the note finds no C++ change, `karst.so` of `lib_l2d_form3` equals stage 2's | none | a difference is a stop before submission |
| Identity (R2) | `U0` through the new plug-in on the check set, both arms: the ten fields of stage 3's identity equal the stored default fit's with `identical()`, on nodes of the stored fits' kind | 30 | 30 of 30 |
| `U2` control (R3) | `U2` through the new plug-in on the check set, both arms, against stage 3's records of the same fit ids: the fields of stage 4's carry-over check (amendment 2, 3.4), with its rule for another kind of node (1e-8 on `map` and `prediction`) | 30 | 30 of 30 |
| Gradient | The check of amendment 1, 3.3, unchanged (steps 1e-3 and 1e-4; bound 1e-4 · max(1, \|g\|)), on the `U3`, `U4a` and `U4b` fits of the check set; the 30 identity fits are the control. Judged on converged fits only (Tao's ruling (a) of stage 3) | 30 of each new form: 90 (these are pilot fits) | every judged fit of a new form passes. A failing `U0` control is a stop of its own; the one control that failed in stage 3 and that Tao accepted as a limit of the check is named in advance and does not stop again if it fails in the same way |
| Laplace | Same fits: the inner optimisation converges, the inner Hessian is positive definite at the mode, the standard deviations are finite. A check of health | the same | every judged fit passes |
| Structure (R9) | On every new fit: columns, groups, free scales, prior means and the stored fields of `U3` and `U4` against a direct computation | all | the scorer stops on a record whose check is not TRUE |
| Rebuild (R4) | `U3`, `U4a`, `U4b`, `U2` and `U0` fits of the check set rebuilt from their records in a fresh session: joint objective and coefficients equal to 1e-8; `as_alfak` again gives the same map; for `U4`, p and the prior medians equal the stored ones (R11) | 150 tasks, no new fit | judged fits all pass |
| One major gives `U2` (R8) | On the pilot's data sets where every major has the reference's copy number at every chromosome (their number is counted from the data; if there is none, on a synthetic fixture only): the `U3` fit against the `U2` fit, as exact as the note says | pilot fits | all pass |
| `U4`'s step block (R10) | On every `U4a` and `U4b` fit: the step columns equal those of the `U3` fit of the same row as matrices; the dosage columns equal k_c − r_c; p and the prior medians are the setting's | pilot fits | all pass |
| Modes | Check set, oracle arm, each new form, 4 extra seeded starts (D8, D12). A start is "lower" when its final objective is below the standard start's by more than 0.01. Stage 3 found a lower start in 2 of 15 data sets for `U0` and 1 of 15 for `U2`; these counts are reused, because the identity and the `U2` control show the same fits | 60 per new form: 180 | stop if a new form's count is 5 or more (3 above `U0`'s 2), or if fewer than 12 of 15 data sets give a reading for it. For `U4` the stop asks first whether the starts were on a line of symmetry (form note A1.6). (r3, review M4) The fitted totals and flags of the check set's `U4` fits are reported with the counts. This check tests the regime of stage 1's data sets (a total near 0.017 is expected, where each prior has one mode); the regime of stage C is tested there (section 8.5) |
| Unit tests | On synthetic fixtures against a temporary library of the study copy: columns and groups of `U3` and `U4`; R1 on the built prior of `U3` (zero covariance of the two steps at every unit of a fixture with several majors); for `U4`, the covariance of the two steps equals minus the squared dosage scale at every unit of that fixture, and the prior medians follow p; R8; R10; the rebuild keeps form, setting, columns and mode; prediction and `as_alfak` under `U3` and `U4` agree with a direct computation; the refusals of R5; D4's and D11's rules | none | all pass |

**Timing before the arrays are priced.** The first array (30 fits of each of `U0`, `U2`, `U3`, `U4a` and
`U4b`: 150) is estimated from the
stored `U0` times of its rows × 5, as in stage 3 (plug-in note 10). From its sacct use and its timing
table, the estimates of the mode check and of the pilot array are written into
`log/L2D_hpc_estimates.md` before either is submitted. The assumption of section 11.2 is then replaced.

**Gate files.** `log/gate_l2d_s6_checks.txt` (written by the main session in step 6.9 after it has read
the checks) must read `PASS` for the build of `lib_l2d_form3` and name the label, before any pilot fit
runs. It is checked at submission and in every task, as stage 4's gate was (stage-4 note 3.1), with the
build hash as a constant in the scripts and `--supersede` refused. **The fits of stage C need the same
file** (section 8.5).

## 6. Stage 6: the pilot

### 6.1 Frame and counts

The pilot's rows are **stage 3's pilot rows, unchanged**: no new selection, no new sizing. The size in
force is 16 data sets per base in `avg` (Tao at S-3).

| Stratum | Data sets | Arm | Source |
|---|---|---|---|
| `avg` | 368 (23 bases × 16); core 100 | oracle; the core also in the default arm | stage-3 report 4.2 |
| `evt` | 100 | oracle | the same |
| `bkg` | 40 | oracle | the same |
| all | 476 distinct data sets in the oracle arm, 100 in the default arm: **576 rows** | | the same; 576 = 546 pilot rows + the 30 rows of the check set, run first |
| `hng` | 0, or up to 100 more (oracle), only by the rule of 5.1 | oracle | this amendment |

The lists are read from stage 3's own selection table. Step 6.7 counts the rows per stratum and arm
against this table; **a count that differs is a stop S-6b before the first array.**

For every row five fits are set side by side:

| Form | Where the fit comes from |
|---|---|
| `U0` | the stored default fit (stage 2). Never run again |
| `U2` | stage 4's record of the same row (label `l2d_s4_20261219`), which stage 4 showed identical to stage 3's record in all 576 rows. Read only |
| `U3` | new, label `l2d_s6_<date>` |
| `U4a` | new, the same label |
| `U4b` | new, the same label |

New fits on the pilot's rows: 576 × 3 = 1,728. Of them 90 are in the first array (the 30 rows of the
check set under each new form) and 1,638 in the pilot array.

The frame is conditioned on `U0`'s success: stage 1 dropped 142 data sets whose default oracle fit ended
in error. The report says so in its limits.

### 6.2 Measures of the fits

All as the plug-in note sections 7.1 to 7.7 and the stage-4 note section 5 define them, with these
differences only:

- **Forms:** `U0`, `U2`, `U3`, `U4a`, `U4b`. The **common set** is the units with a value under all five. It
  carries the main reading. (r3, review S4) This is a choice, named here and put to Tao as Q19. It is stage
  3's rule (plug-in note 7.1: the common set of the forms fitted, with the pair set beside) carried to five
  forms. Stage 4's rows were read on the pair set, which was its common set of two forms. With five forms
  the two sets differ, and the common set couples the rows: a failed `U4b` fit removes that data set's units
  from `U3`'s row. So: dropped units are counted by form and reason, and for each form's row the units it
  loses only because another form has no value are counted apart; the **pair set** of each form with `U0` is
  read beside, with the same words; and if a word differs between the common set and the pair set, the
  report says so in its first lines (plug-in note 7.1's rule). Row `fail` is counted on the planned fits of
  its own form, never on the common set.
- **Cu, Ci** for each new form against `U0`, and again for `U2` against `U0` on the same common set and
  with stage 6's resample seeds, so that they stand side by side. A scorer check: the per-base Cu and Ci
  of `U2` on `avg` equal stage 3's (`l2d_s3_base.tsv`) to 1e-10 wherever the common set is the same.
- **Forms against each other directly:** `U3` against `U2`, `U4a` against `U3`, and `U4b` against `U4a`:
  the same two ratios with the second form in the denominator. They get the words of
  6.4 with the same tolerances and are reported beside. They make no row.
- **`U4`'s fitted share:** per fit and setting, the two fitted scales, π̂, and (r3, review M4) the fitted
  total T̂, the flag, the silent-data reference π°(T̂) and the displacement π̂ − π°(T̂) (section 3.6), with
  the data set's count of units with both sides informed beside them.
- **Where a form can act:** the split of 5.1 (`at_hinge`, `off_hinge`, and within `off_hinge` whether the
  informed side is a major), for every form. Beside it the two older splits (the major is the reference
  or not; the three bins of the distance from the centre).
- **Tao's point** on stratum `evt`, as stage 3 read it (stage 1's base rule; 10 units per base beside),
  under all five forms, also split by hinge and by the event mark (at the informed side alone; at
  both sides).
- **The coupling itself:** the fitted coupling of each form (stage 1's M2) beside the true coupling
  (M3), overall and by hinge. Under `U3` the fitted coupling should be near 0 at every unit. Under `U4`
  it should follow −π̂; the note says exactly what M2 reads under each form (r3, review R3: M2 and M3 are
  slopes and −π̂ is a correlation; the note says how they stand to each other). The report says whether
  they do.
- **M4 to M7**, fit health, the fitted scales, **package D's measures** (all columns; sign words and no
  band, as Tao chose at Q2 of amendment 2; the pooled error ratios R_0, R_1, R_2 of amendment 2, 4.3, at
  karyotypes 0, 1 and 2 copy steps from the data).
- **Under candidate I only:** the split of the one-sided units by whether the step at the side without
  data is seen elsewhere in the data set (the same step at another major; the same step read backwards,
  D1). Counts from the data alone.

### 6.3 Forecasts are part of the pilot (default: yes)

**Default: the pilot includes forecasts of the fits of the new forms.** Reasons:

1. A forecast is how a user meets the form. Tao kept `U2` as an option at G-L2d-2 on the forecast row.
2. `U3`'s map differs from `U2`'s most plainly outside the fit's domain (D4), and only the forecasts and
   package D's two-step scores read the map there.
3. It is cheap in compute. `K0` exists for every row and passed identity (a) in stage 4; the `U2`
   forecasts of every row exist from stage 4. Only the forecasts of the new forms are new: 576 runs per
   form, 1,728 in all, about 45 CPU-h.
4. It may make a run on the whole frame unnecessary. Stage 4's forecast interval was far inside its
   margin (D from −0.0060 to +0.0020 against ±0.134). If the pilot's is too, Tao can decide at G-L2d-3a
   without a stage like stage 4.

Against: a second code step (marked copies of the stage-4 forecast files) and a larger audit. Stage 4's
forecast side also caused its three defect stops. Tao may strike the forecasts at approval (Q2); steps
6.4, 6.12 and 6.13 and row F then fall away, and the gate has row U only.

Members per row: `F-L2d-U3`, `F-L2d-U4a`, `F-L2d-U4b` (new: the forecasts of the fits of the new forms);
the default member `K0`; `F-L2d-U2`
(stage 4's stored forecast, read only); `T`, `N` and the target record (package E's, read only). Row F
has one pair per new form: (`F-L2d-U3`, `K0`), (`F-L2d-U4a`, `K0`), (`F-L2d-U4b`, `K0`). The checks of
amendment 2, 5.3, apply to each pair: identity (a) is read
from stage 4's presence table for the pilot's rows and its sha256 comparison is made again; identity (b)
and (c), item D and item S as there. **Item R** (the wrapper reproduces package E: a new forecast of the
stored `U0` fit equals `K0` in the eleven fields) is run again on the check set in both arms, 30 runs,
because the wrapper files are new copies. A **probe** of 30 runs per new form (90 runs) on the check
set's fits goes before the forecast array, as in stage 4. Every forecast task uses the pinned engine library
`lib_alfak_dev_f93b2d2` (the cause of stage 4's stop S-4b was that a brief did not name it; the briefs of
steps 6.12 and 6.13 name it).

### 6.4 Row U: the reading rule of the fits, fixed by Tao's approval of this file, before any fit of a new form

The rule is the one in force in stages 3 and 4 (plug-in note 8.1 and 8.2 in revision 3; amendment 2,
4.3), **unchanged**. It was fixed before any `U2` fit was seen. No tolerance is chosen anew. The note of
step 6.1 may tighten it, never loosen it. Its hash goes into the protocol hash file before the pilot
array.

**Main reading:** stratum `avg`, oracle arm, lit1 to lit3, groups pooled per base, all majors, the common
set of the five forms (section 6.2; Q19), raw fitted steps; the median over bases of the per-base ratio, with a 95% interval [lo, hi] from
10,000 resamples of whole bases. Tolerances: t = 0.05 for Cu, t = 0.02 for Ci.

| Word | Condition on a ratio with tolerance t |
|---|---|
| cost | median above 1 + t and lo above 1 |
| help | median below 1 − t and hi below 1 |
| none | lo at least 1 − t and hi at most 1 + t |
| open | none of the three; also every ratio with fewer than 5 bases |

**One row per new form**: `U3`, `U4a` and `U4b` each get a row. The table is written for `U3`. For
`U4a` and `U4b` the same table is used with the form's name in the place of `U3` and the form's own
counts, and with "the form" in the place of "uncoupling at every major" in the `cost` sentence. The row
for `U3`, tested from the top:

| Row | Condition | Sentence the report uses |
|---|---|---|
| `fail` | more than 5% of the planned `U3` fits of the main reading ended in error, or have no completed record that is final, where `U0` succeeded | "`U3` fails to fit in x% of the data sets where `U0` fits. That is a cost of the form or of its plug-in. The accuracy rows are not read." |
| `open` (counts) | fewer than 10 bases with a value for Cu or for Ci, or fewer than 200 one-sided units | "Too little to tell." |
| `cost` | Cu or Ci is cost, and neither is help | "`U3` costs. On these simulations uncoupling at every major has a material price at [sides without data / sides with data]. The other ratio: [word]." |
| `help` | Cu or Ci is help, and neither is cost | "`U3` helps at [..] on these simulations. The other ratio: [word]. This is a property of how these landscapes were built." |
| `mixed` | one is cost and the other is help | "`U3` costs at [..] and helps at [..] on these simulations." |
| `none` | Cu is none, and Ci is neither cost nor help | Ci none: "No material difference. On accuracy `U0` stays. `U3` is within the tolerance at sides without data and at sides with data: it could be taken for another reason at no measured cost." Ci open: "No material difference at sides without data: `U3` is within the tolerance there. Sides with data are within no tolerance band but show no material cost: the ratio is m [lo, hi]. On accuracy `U0` stays. `U3` could be taken for another reason at no measured cost at sides without data." |
| `open` | anything else | "Too little to tell. The pilot does not fix the cost of `U3` within the tolerance." |

- Row `none` is S-3's ruling, as carried into stage 4 by Tao's answer to Q1 of amendment 2. **The strict
  reading** (`none` needs Cu and Ci both none) is reported beside in every table. Q1 of this file asks
  Tao to confirm.
- The same table is filled for `U2` on the same common set and reported beside. `U2`'s row of record
  stays stage 4's.
- `cost` and `help` are mirror images. No row decides the form.

**Read beside every row**, each with median, interval and its own count: the strict reading; the sign
words; the default
arm (the core of `avg`); `evt` and `bkg` (and `hng` if drawn); each group; each rate; the forms against
each other directly (6.2); the splits of 6.2; Tao's point; M4 to M7; fit health and the scales; π̂ of
`U4` read against its silent-data reference (below; r3); package D's measures; Cu
and Ci with the kernel term taken out, and on the units of M4; what drives each number in the simulator.
A word with an interval end within 0.005 of a bound is listed and checked against a 200,000-resample
reference; if the word differs there, the report gives both in its first lines (in stage 4 the main Cu's
upper end moved from 1.0474 to 1.0274 between the two).

**Sign words (new in r2).** Beside every word of Cu and of Ci, in every reading: `higher` (the 95%
interval lies wholly above 1), `lower` (wholly below 1), else "no difference shown"; "too little to tell"
below 5 bases. These are stage 4's sign words (its report's key). They have no tolerance band. They make
no row and change no word.

**`U4` against its silent-data reference (r2's "gap between the two settings", rewritten in r3 after review
M4; fixed here, before any `U4` fit).** r2 divided the gap between the two settings by 0.4 and read "near 0"
as "the data decide". The review showed that the prior alone gives a gap anywhere from 0.04 to 0.95,
depending on the fitted total and the branch (section 3.6). So every reading is now made against the
silent-data reference π° at that fit's own fitted total T̂ and flag.

- Per `U4` fit: T̂, π̂, the flag, π°(T̂) and the displacement π̂ − π°(T̂). Fits flagged `edge` or `bound`
  are counted and left out of what follows.
- Per data set with both fits: the observed gap g, which is π̂ of `U4a` minus π̂ of `U4b`; and the
  silent-data gap g°, which is π° of `U4a` minus π° of `U4b`, each at its own T̂ and flag.
- **R, the share of the silent-data gap that remains.** Per base: the sum of g over its data sets divided by
  the sum of g°. A base has a value only with at least 3 data sets and a mean g° of at least 0.1 (proposed;
  below that the two priors nearly agree and the gap cannot tell). R is the median over the bases with a
  value, with a 95% interval from 10,000 resamples of whole bases; "too little to tell" with fewer than 5
  bases. Near 1: both fits sit where their priors alone put them at their fitted totals. Near 0: the two
  settings agree where their priors alone would hold them apart, so the data decide the split. A data set
  with a small g° weighs little in the sum, as it should. Under the assumption of section 3.6 the prior
  alone gives R = 1 on either branch, so "near 0" cannot be met by the prior alone.
- Main reading: stratum `avg`, oracle arm, lit1 to lit3. R has no word and makes no row. Beside it: the
  counts of fits per flag and setting; R within each flag of `U4a` (`one`, `upper`, `lower`), always with
  the counts; the median displacement per setting with its interval; the same in thirds of the data sets by
  their count of units with both sides informed; r2's plain gap G (the median over bases of the per-base
  median of π̂ under `U4a` minus the same under `U4b`) and G divided by 0.4, for comparison only; Cu and Ci
  of `U4b` against `U4a`.
- What R rests on: form note A1.6's assumption that silent data fix the total only. The note of step 6.1
  says how far it holds for `U4` (the bounds of the scales; what one-sided units at majors with different
  copy numbers add). It may tighten this rule, never loosen it, and its review asks again whether any
  reading can be met by the priors alone.

### 6.5 Row F: the reading rule of the forecasts, fixed here, before any forecast of a new form

The rule is amendment 2's section 5.5, **unchanged**. It was written before any forecast of a `U2` fit
existed. **One row F per new form**: `U3`, `U4a` and `U4b`. The text below is written for `U3`; for
`U4a` and `U4b` read the form's own forecast member and name.

Unit: one data set, one arm, one horizon. d = log score per cell of `F-L2d-U3` minus that of `K0`, in
nat per cell; above 0 means `U3` is better. D = the median over bases of the per-base mean of d. Γ (the
headroom) = the same for `T` minus `K0` on the same units. Intervals from 10,000 resamples of whole
bases, one set for both. Margin m = 0.10 · Γ̂, where Γ's interval lies above 0.

**Main cell:** stratum `avg`, oracle arm, lit1 to lit3, horizons pooled (368 data sets, 1,104 units
planned: 368 × 3).

| Word | Condition |
|---|---|
| cost | D below −m and the upper end of D's interval below 0 |
| help | D above +m and the lower end of D's interval above 0 |
| none | D's whole interval inside [−m, +m] |
| open | none of the three; also where Γ's interval does not lie above 0 |

Tested from the top: `fail` (among the main cell's units with a valid truth and an `ok` default member,
more than 5% have no `ok` forecast under `U3`); `open` (counts: fewer than 6 bases); then the word, with
the sentences of amendment 2, 5.5, `U3` in the place of `U2`. Stage F's own label (stage F is O-L1e's
forecast check; its code is sourced, its results are not read) is written beside every word and never
changes it.

Beside: the same rule for `U2` on the same cell from stage 4's stored forecasts; the paired differences
`U3` minus `U2`, `U4a` minus `U3` and `U4b` minus `U4a`; the default arm; `evt`, `bkg` (and `hng`); each
horizon; each group; the other measures
of package E; the position of each form between the neutral forecast (0) and the true-landscape forecast
(1); the map facts (how many map values differ and by how much, inside and outside the domain, each new
form against `U0` and against `U2`), which show what D4's and D11's rules do.

Rows U and F are given side by side and are not combined. The limits of amendment 2, 5.5, are repeated in
the report (one engine; complete cases; development data reused; many cells and no correction for
multiplicity; no noise floor).

### 6.6 Checks of the scorer and the independent re-computation

Defect checks, read by the main session in step 6.15. A failure is **stop S-6d**; no word or row is
issued before it is resolved.

- The scorer check of 6.2 against stage 3's `U2` values (1e-10). For `U0`, the error at the side without
  data equals stage 1's value of the same unit to 1e-12.
- Every new record: `domain`, `seed`, `seed_key` and the `as_alfak` seed equal the stored record's; the
  structure check is TRUE; the build hash is `lib_l2d_form3`'s.
- Forecasts: identity (b) and (c) for every pair of the main cell; items D and S.
- **Independent re-computation** of every summary number, word and row of rows U and F of every new
  form, of the sign words, and of the flags, silent-data references, displacements and R of `U4` (6.4), from
  the per-unit,
  fits, D and forecast unit tables alone, by other code and another agent. The brief gives **every**
  resample seed key the scorer uses, with its exact form, and the rule for a cell's units inside a
  resample (two of stage 4's reservations came from a key and a rule that the brief did not give).
  Agreement: fits to 1e-10, forecasts to 1e-9 · max(1, |value|), words, rows and counts identical.

## 7. Steps of stage 6

| Step | Content | Model · effort |
|---|---|---|
| 6.0a | Code of the re-reading (5.1): `R/kn_l2d_s6_hinge.R`, its job script, tests on a synthetic unit table | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| 6.0b | Audit of 6.0a before it is synced (short: one script that reads three stored tables) | Opus 5.5 · high |
| 6.0c | RED: sync, the job by sbatch, sacct; independent re-computation by other code | Sonnet 5.5 · low; re-computation Sonnet 5.5 · medium |
| 6.1 | Design note `design/D2d_U3U4.md` for `U3` and `U4` (5.2, 3.6). Reads: this amendment; the form note parts A1 to A5 and A3.6; the plug-in note sections 2 to 4, 7, 8, 11; the stage-4 note sections 3, 5, 6, 8 to 10; the keys, outcomes and limits of the stage-3 and stage-4 reports; `R/kn_l2d_form.patch`; the package's `R/sparse-joint.R`, `R/alfak-compat.R`, `src/sparse_joint_model.h` and the functions the review of stage 3 named for Q7; `design/RECORD_SPEC.md` sections 1 to 5; the counts of step 6.0 when they exist (counts only). No result besides; no log, brief or report of O-L1e | Fable 5.2 · high |
| 6.2 | Review of the note (5.2). Fix round by the author; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| S-6a | **Stop.** Tao: D1 confirmed, D4, D13 (p of `U4a` and `U4b`), the note by its sha256; the numbers of 6.0; `hng` by the rule; (r3) a change in C++ or a path that cannot follow a variable design, if the note found one (R6, D5) | Tao |
| 6.3 | Code A, fits and their scoring: `R/kn_l2d_form3.patch`; the plug-in, checks, task-table and scorer files and the HPC scripts of section 13; tests against a temporary library | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| 6.4 | Code B, the forecast wrapper (marked copies of stage 4's forecast files), after 6.3, never beside it; tests | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| 6.5 | Code audit of 6.3 and 6.4 before anything is synced: the patch against the note and against the stage-3 patch; the default stays `U0`; no package file and no existing study file changed; every marked copy differs from its original only where marked; the gate check at submission and in every task; `--supersede` refused; guard and isolation; ids and seeds; nothing written under stage 3's or stage 4's labels, package E's or O-L1e's folders; the engine call is package E's; the measures and both rows against the note. Fix round; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| 6.6 | RED: add-only sync, dry run first; build of `lib_l2d_form3` by sbatch; sha256 of the patch, of the copied files against HEAD, of the library | Sonnet 5.5 · low |
| 6.7 | By sbatch: the task tables from stage 3's lists (and `hng` if the rule drew it); counts against 6.1; the source and node check; the stored times; protocol hash file (this amendment, the note, the lists, the code) with a second check | Sonnet 5.5 · low; second check Haiku 5.5 · low |
| 6.8 | First array (30 fits of each of `U0`, `U2`, `U3`, `U4a`, `U4b`: 150, with the gradient and Laplace checks), estimate logged before; identity and `U2` control comparisons; rebuild array (150 tasks); timing table; then the mode check (60 fits per new form: 180) with its own estimate; sacct | Sonnet 5.5 · low |
| 6.9 | Main session reads the checks of 5.3 and the counts of 6.7. All pass: it writes `log/gate_l2d_s6_checks.txt`. One fails: **stop S-6b** | main session |
| 6.10 | Pilot array: the other 546 rows under each new form (1,638 fits; and `hng`), one fit per task; monitor; missing rows rerun at the next memory tier (128G, 256G, 512G, 1000G); sacct | Sonnet 5.5 · low |
| 6.11 | Scoring of the fits by sbatch (units in parts, one summary) | Sonnet 5.5 · low |
| 6.12 | Forecast start checks by sbatch: identity (a) for the pilot's rows; item R (30 runs) and the probes (30 runs per new form: 90) with the pinned engine library; sacct; the estimate of the forecast array logged | Sonnet 5.5 · low |
| 6.13 | Main session reads item R, the probes and the fit health. Item R or a probe fails, or more than 5% of the fits of a new form failed: **stop S-6c**. Else it writes `log/gate_l2d_s6_fc.txt`; then the forecast array (576 runs per new form: 1,728; and `hng`), the unit tasks and the forecast tables; sacct | main session; runner Sonnet 5.5 · low |
| 6.14 | Independent re-computation of rows U and F and everything beside (6.6) | Sonnet 5.5 · medium |
| 6.15 | Main session reads the defect checks of 6.6. All pass: go on. One fails: **stop S-6d** | main session |
| 6.16 | Report `report/REP_L2d_stage6.md` (section 9.1). Number check against the tables by another agent; a fix round gives `_Ver2` | Opus 5.5 · high; check Sonnet 5.5 · medium |
| 6.17 | Gate note `log/G-L2d-3a.md`, from the report only; **gate G-L2d-3a** | main session; Tao |

(r3, review S8) A change in C++ (R6) or a path that cannot follow a design with a variable number of columns
(D5) is a matter for Tao before any code. If the note of step 6.1 finds it, it goes to stop S-6a. If it
turns up later, during steps 6.3 to 6.5, that step stops at once and the main session calls stop S-6b then;
it does not wait for step 6.9.

Judged by: the frozen rules of 6.4 and 6.5, on the main reading only. Checked by: the review, the audit,
the identity, the `U2` control, the checks of 5.3, item R, the scorer checks, the re-computation, the
protocol hash.

Failed fits are handled as in amendment 2, 3.3: a stop on many failed fits asks only whether a defect is
at work. Without a defect the failures stand, are never refitted with other settings and never leave a
denominator, and row `fail` is read and reported like any other row.

## 8. Stage C: landscapes with a set coupling, read as a curve

Tao's ruling of 22:11 fixes the idea: the coupling is a parameter with several levels, and the result is
a curve. His ruling of 23:10 accepts the construction: a GRF background plus an additive layer. This
section says what the landscape family must do, what its definition note must settle, and
how the curve is read.

### 8.1 What the family must do

| # | Requirement |
|---|---|
| L1 | **One parameter sets the coupling.** For a set level ρ*, the true coupling between the gain step and the loss step of a chromosome around a karyotype is ρ*, by construction and as measured (8.4). (r3, review R3) L1 speaks of a correlation; stage 1's M3 is a slope. The two agree only when gain steps and loss steps have the same variance. The note names which one each gate uses and reports both |
| L2 | **Only the coupling changes between levels.** Between levels only the correlation of successive steps in the layer changes. **The layer's share of the one-step variance is one fixed number at all levels** (r2), chosen in the definition note with its reason and approved by Tao at S-C0. It is not tuned per level to reach a coupling. The size of one-copy steps (their standard deviation at the founder and over the qualification region of the landscape definition, section 0) is the same at every level within a tolerance the note fixes. Everything else of the landscape (interactions between chromosomes, driver events, founder, viability rule) is the same |
| L3 | **Levels are paired.** The levels of one base seed share every random draw that is not the coupling itself, so that the curve is read within a base, as the study pairs conditions on purpose (design note 3.1) |
| L4 | **Not a purely additive truth.** The trend forms are additive over chromosomes. A landscape that is additive too would be the home ground of every form and would leave the residual term nothing to do. The family keeps interactions between chromosomes of the kind the study's landscapes have, and the note says how much. (r3, review S2) With a layer share w, at most 1 − w of the one-step variance is left to anything that is not a sum over chromosomes. On the proposed background the level −0.9 needs a share of about 0.86 or more, which is close to the additive truth that this requirement rules out. Section 8.2 states the tension and Q17 asks which requirement gives way |
| L5 | **The existing landscapes are untouched.** With the new family switched off, the patched landscape code returns every existing landscape's fitness bit for bit, in both simulators, and a patched simulator reproduces a stored development population bit for bit (the pattern of stage M1's "old path" gates, amendment 1, 4.3) |
| L6 | **Both simulators** run the family, on the same base seeds, as the study does (design note 3.3) |
| L7 | **Truth objects, labels and scored karyotypes** are made by the study's own code paths (landscape definition section 8), so that stage 1's units and measures apply unchanged |
| L8 | **Development only.** New base seeds, from a range that the seed check shows unused. There is no sealed half. The design tables are read through the split guard with no edit of the guard, as stage M1's were; if that cannot be done: a stop for Tao |
| L9 | **The additive share is reported** (r2). The truth-only additive share is the part of the variance of the one-copy steps over the qualification region that a sum over chromosomes of free functions of the copy number explains; the note makes it exact. It is computed per level and set beside the same number for the study's own landscapes of the reference block (`MG-J3-P4-g` and the driver conditions on it). It shows how far the new family lies from the study's landscapes in something other than the coupling. Reported, not gated |

### 8.2 What the definition note must settle, with candidates

The note `design/D2d_COUPLING.md` (step C.1) settles each point from mathematics, from the landscape
code, and from truth-only prototypes (landscapes drawn and evaluated; no population, no fit), as the
landscape definition itself was made.

**The measure.** The note quotes stage 1's definition of the true coupling (M3, `m3_split`) and defines a
landscape-level coupling on the truth alone (over the karyotypes of the qualification region), so that a
set level, the landscape's measured level and the level realised at the majors of a population can be
set side by side. The three can differ: majors are fit karyotypes, not random ones.

**A measure for the gates before the fits (r3, review M3).** Stage 1's unit list needs a finite `U0`
prediction in both arms (its rule 4; plug-in note 7.1). So stage 1's M3 cannot be computed before the fits,
and r2's gate "realised coupling at the majors" and its count of units could not run where r2 put them. The
note therefore defines a **pre-fit unit list**: stage 1's units from the counts and the truth alone, without
the rules of stage 1's list that need a fit. And **`M3pre`**: stage 1's M3 (`m3_split`, with `m3_slope`
beside) on that list. The note names every rule of stage 1's list that needs a fit, makes `M3pre` exact from
the profile note's definition of M3, and gives the test that step C.5 must pass on stage-1 data sets: the
pre-fit list, less the units that those rules drop, is stage 1's stored list; and M3 computed by the new
code on stage 1's stored list equals stage 1's stored value of the same cell to 1e-12.

Why this way and not the review's other way out, "`U0` fits of all stage-C data sets first, then the gate,
then the other four forms". (1) The gate decides whether the fits are worth running. It should not need
3,600 of them (68 to 108 CPU-h) and a second place where arrays wait for a reading. (2) Rule 4 conditions
the units on `U0`'s success, which can differ between levels; a gate after the fits would be read on a set
that a fit has selected. (3) The count gate of section 8.4 (review S6) needs the units before the fits in
any case. What the other way would have kept, and how it is kept here: after the fits, stage 1's own M3 on
stage 1's own unit list is computed per level and set beside `M3pre`. It is the number the curve is read
against (section 8.6), and it is checked once more before any word is issued (section 8.4, last row).

**Candidates for the family.**

| Candidate | What it is | For | Against |
|---|---|---|---|
| **`fam-S`, a chromosome-step layer** | Per chromosome a function of the copy number whose successive one-copy steps have a set correlation φ (φ = 1: a straight line; 0: independent steps; below 0: a zig-zag, an optimum copy number). The coupling of the layer is −φ. It is added to a background of the study's kind, with one fixed share of the layer at all levels (L2); φ is chosen so that the whole landscape has the set coupling | Direct control: the parameter is the coupling. Levels can share the background and the layer's raw draws (L3). Step size is matched by one scale factor (L2). At φ = 0 the layer is exactly `U3`'s prior under candidate I, and at φ = 1 it is straight-line dosage. (r3, review S3) Built as one common slope per chromosome plus independent steps, the layer is, for every φ from 0 to 1, exactly `U4`'s prior with π = φ; built as a chain, nearly so. So `U4` is on its own ground along the curve (section 4.4) | New code in `landscape.h` (a new family or component code), so both simulators are rebuilt in a study copy. The background brings its own coupling. (r3, review S2) r2 wrote "about −0.5 for the patchy mixtures"; that number is in no source. Stage 1 measured the proposed background `MG-J3-P4-g` alone at −0.284 and the smooth control at −0.981 (`m3_split`). So the note must derive the mix that reaches each level and which levels can be reached; the level −0.9 is in doubt (below, and Q17) |
| **`fam-W`, the wavelength of the existing wave fields** | The study's single-wave-field control at several wavelengths (the family exists; four wavelengths have stored development data sets). A long wave gives a coupling near −1 (stage 1: −0.98 at wavelength 0.8); a short wave gives a coupling near 0 or above | No new landscape code. For wavelengths that have stored data sets: no new population either, only fits of `U2` and `U3` | The wavelength changes everything at once: how rugged the landscape is, how far any neighbour predicts any other. A curve over wavelength is not a curve over coupling alone (L2 fails). The level reached is found, not set |
| **`fam-L`, a local construction** | Around every karyotype the two steps are drawn with a set correlation directly | Exact at every karyotype | Hard to make consistent as one function of the karyotype; far from the study's code |
| **`fam-H`, a hinge layer** (new in r2; one extra condition, not a family of levels) | The layer of `fam-S` with another shape: per chromosome two straight lines that meet at the founder's copy number, with independent slopes above and below it. The layer's coupling is 0 at karyotypes with the founder's copy number of the chromosome, and −1 elsewhere | It is `U2`'s own prior where `U2`'s hinge is the founder's copy number, as `fam-S` at φ = 0 is `U3`'s. (r3, review R6) `U2`'s hinge is r_c, the copy number of the dominant karyotype, which need not be the founder's; the note says how often the two agree, and the condition is `U2`'s home ground only there. With it the comparison of `U3` with `U2` has a ground on each side (section 4.4). If the layer is coded as a table of effects per chromosome and copy number, the same code serves it. Same background, share, base seeds and pairing | One more condition: one fifth more populations, data sets and fits (section 11.3). Its coupling is not one number over the region, so the gate "set against measured coupling" is read at the founder's copy number only |

A rough check of `fam-W` by the draft's author (new in the draft; the review derived it again, R1: right):
for one sine wave whose phase moves by δ per copy,
the coupling of the two steps is −cos δ. Short waves move the phase more per copy, so the coupling rises
from −1 towards 0 and beyond as the wavelength falls.

(r2) The reviser derived −cos δ again and agrees. For the study's wave fields a one-copy step moves the
phase of a wave by about u_c / λ, with u_c the chromosome's part of the unit vector to the wave's centre and
λ the wavelength; u_c² has the mean 1/22 (landscape definition section 2). (r3, review R1) The review
computed the coupling of a single wave field from this, weighted by variance and with the direction drawn at
random in 22 dimensions: −0.976 at the wavelength 1.6, −0.906 at 0.8, −0.658 at 0.4 and −0.047 at 0.2. r2
had −0.98, −0.93, −0.7 and −0.1, "roughly right"; a plain mean of −cos δ would be wrong. Stage 1 measured
−0.981 at the majors of the 0.8 control. Two things follow. A pure GRF reaches a coupling near 0 only where
its correlation length is about 2 steps (44 λ² = 1.8 steps at wavelength 0.2; landscape definition section
2), so its coupling and its ruggedness move together and it does not go above 0. And the coupling of a
mixture background depends on which wavelengths its base seed drew, so it differs between base landscapes: a
mixture that drew the wavelength 0.2 has a background coupling near 0, because the short wave carries most
of the step variance (r3, review S2).

**The construction: `fam-S` on a background of the study's kind. Tao accepted it on 19 December 2026, 23:10
EST (section 1): a GRF background plus an additive layer.** The layer is not a GRF, and every note and
report of stage C says so in these words. Reason for `fam-S`: Tao asked for a set coupling and a curve; only
`fam-S` makes the coupling the one thing that changes. **The pure-GRF cross-check (`fam-W`) is firm** (section
8.3, Q15). **The hinge layer (`fam-H`) is weighed by the note with a recommendation; Tao decides at S-C0**
(Q14).

**Other points the note settles:** the background (default: the reference patchy mixture `MG-J3-P4-g`,
because the study's driver layer already wraps it. (r3, review M2) r2's other reason, that `iso`, `chr` and
`ctx` are built on the study's mixtures, was half right: they are built on this mixture and on the smooth
control `G-w0p8`. The note says plainly that stage 1's main cell is a blend of the two, that this background
alone was measured at −0.284, and that a family on it is set beside `bg-MG`); the layer's share (one number
for all levels, L2) with its reason, and which levels can then be reached (below); which construction the
layer has, a common slope plus independent steps or a chain, and what that means for `U4` (section 4.4; r3,
review S3); whether φ is solved per base landscape, so that each landscape meets the set level, or is one
value per level, given that the background's coupling differs between base landscapes, and what the gates of
8.4 then test (r3, review S11); how the layer is continued above 8 copies in ABM-alfak, which has no upper
limit of the copy number (landscape definition section 8); the cross-check on the pure GRFs (its data sets
counted, its selection rule, its size by bases, which fits and unit tables exist, its price); the hinge
layer `fam-H`, with how often r_c is the founder's copy number; the scale that keeps the step size equal;
how driver events are laid on top (the study's driver layer, unchanged, same event at every level of a base
seed); the viability and reject rules; the seeds and keys (the level is in the landscape id; the keys shared
between levels are listed); the identity gates of L5; the law gates of 8.4 with their tolerances; (r3) the
pre-fit unit list and `M3pre` (above); the projection of the bases with a value per level and per wavelength
(section 8.3; review S6); the fitted total T̂ and the flag of `U4` that it predicts per level and setting,
from the formula of the note of step 6.1 and the layer's step size (review M4); the new record fields;
counts per level; what the qualification reports; the base seeds.

**A rough guide to the reachable levels** (new in r2; the review derived it, R1: right, and exact for a
correlation pooled by variance when layer and background are independent and each has equal gain and loss
variance). The whole landscape's coupling is about w · (−φ) + (1 − w) · ρ_b, with w the layer's share and
ρ_b the background's coupling. So a wide range of levels asks for a large additive layer, and the note
weighs the range against how far the additive share then lies from the study's landscapes (L9).

**The level −0.9 against one share and "not additive" (r3, review S2; Q17).** r2's example took ρ_b = −0.4.
The measured value for the proposed background is −0.284 (stage 1, group `bg-MG`: `m3_split`; `m3_slope`
−0.413; 4 to 9 bases; at the majors of its populations, as a slope). With it the guide gives:

| Layer's share w | Most negative level (φ = 1) | Most positive level (φ = −1) | Largest part of the one-step variance that is not additive (1 − w) |
|---|---|---|---|
| 0.5 | −0.64 | +0.36 | 50% |
| 0.6 | −0.71 | +0.49 | 40% |
| 0.7 | −0.79 | +0.61 | 30% |
| 0.8 | −0.86 | +0.74 | 20% |
| 0.86 | −0.90 | +0.82 | 14% |

The levels −0.5, −0.25, 0 and +0.25 can be reached with a share of about 0.42 or more. The level −0.9 can be
reached only with a share of about 0.86 or more (0.62 / 0.72). By L2 the share is one number for all levels,
so the share that −0.9 needs would be the share of every level. It leaves at most 14% of the one-step
variance to anything that is not a sum over chromosomes. That is close to the purely additive truth that L4
rules out, and close to the "additive part plus random part" landscape that Tao was told about on 19
December (section 1). So L1 (the level −0.9), L2 (one share) and L4 (not additive) cannot all hold on this
background. Tao sees this at approval and again at S-C0; Q17 gives the ways out and a default. The guide is
rough in two ways that the note must close: ρ_b was measured at majors, as a slope, on few bases; and it
differs between base landscapes (above), so with one φ per level the levels of single base landscapes spread
(section 8.4).

### 8.3 Design: levels, landscapes per level, events (proposed defaults; open questions for Tao)

| Item | Proposed default | Why | Alternatives |
|---|---|---|---|
| **Levels of the set coupling** (Q9) | **Five: −0.9, −0.5, −0.25, 0, +0.25**; the most negative one as Q17 leaves it (r3) | −0.5 is near the coupling stage 1 measured in its main cell (−0.531). (r3, review M2) That number is a blend of landscapes on a smooth and on a patchy background; the family here stands on the patchy background alone (−0.284) plus a layer. So the level −0.5 has the main cell's coupling and not its make-up, and it is not called "the study's present level". 0 is the uncoupled landscape Tao asked for. −0.25 lies between them, where the formula of 4.2 puts the break-even (near half the fitted coupling: −0.35 at stage 1's fitted −0.70). (r3, review S7) −0.9 is the other end: it is where the formula of 4.4 puts the largest cost of a form that predicts the level; whether the family can reach it is Q17. +0.25 extends the curve past 0. A curve needs points on both sides of the place where the formula puts its crossing | Four, without −0.9 (one fifth cheaper; the main session's example). Six, with −0.75 (one fifth more) |
| **Base landscapes per level** (Q10) | **15 base seeds**, shared by all levels; ABM-Karst runs all 15, ABM-alfak the first 5 | It is the size of every condition's development half in the study (design note 3.2, 3.3). A row needs at least 10 bases. The curve is read within base, which the pairing sharpens. (r3, review S6) Whether 15 base seeds give 10 bases with a value at every level is not certain: see "Counts that a row needs" below, and Q18 | 10 (the least a row allows; a quarter cheaper, ABM-alfak staying on 5). 23 (the main cell of stages 3 and 4; about 40% more) |
| **Driver events** (Q11) | **Both: every base seed and level once without events and once with one chromosome event** (multiplier ×2; the same chromosome and direction at every level of a base seed) | Tao's point is about a karyotype without data next to an event, and stage 4 found `U2` nearer the truth exactly where the informed side alone carries an event mark. Without events the curve is the clean reading of coupling. Together they cost twice the populations | Without events only (half the cost). With context events as well (half as much again) |
| Generating rate | lit2, 4.9e-4, alone | The middle literature rate; stage M1's pilot used it | lit1 to lit3 (three times the cost) |
| Observation designs | The nine of the design note 7.6: intervals 11, 26, 70 days × depths 65, 220, 640 cells | The study's frozen values; stage M1 used the same nine | fewer |
| Forms and arms | `U0`, `U2`, `U3`, `U4a`, `U4b`; oracle and default arm. All five are fitted anew through the stage-6 plug-in, with one seed key per data set | No stored `U0` fit exists on new data sets. One library and one plug-in for all five keeps them comparable; stage 6's identity check shows that `U0` through the plug-in is the package's `U0`. `U4a` and `U4b` together are the measurement of what the prior decides (section 3.6) | oracle arm only (half the fits); without `U4b` (one fifth of the fits less, and no reading of R) |
| **Hinge-layer condition** (Q14; new in r2) | **Not in the defaults.** The definition note weighs it and gives a recommendation; Tao decides at S-C0. If added: one condition (family `fam-H`, section 8.2) on the same 15 base seeds, without and with the event | It is `U2`'s home ground where r_c is the founder's copy number (r3, review R6; section 8.2). Without it `U3` against `U2` leans to `U3` on the new landscapes (section 4.4) | added: 40 populations, 360 data sets, 3,600 fits more (one fifth of stage C) |
| **Pure-GRF cross-check** (Q15; new in r2; size changed in r3) | **Firm.** Fits of the five forms on stored development data sets of the single-wave-field controls at the wavelengths 0.2, 0.4, 0.8 and 1.6, oracle arm, rates lit1 to lit3. **Size (r3, review S6): by bases, not by data sets.** Per wavelength the note takes the smallest seeded selection, spread over bases as stage 3 drew `evt`, that it projects to give at least 10 bases with a value; where all stored data sets give fewer, all of them. r2's size (at most 60 data sets per wavelength, 240 in all) is the lower end. All stored data sets are the upper end (about 1,200 if the other controls hold about as many as the 0.8 control's 293; an assumption that the note replaces by a count). The selection reads conditions, rates, base seeds and the counts of the pre-fit unit list only, no error of any fit. A stored default fit serves as `U0` where one exists and passes the identity check. (r3, review S10) Where a data set has stage 4's `U2` record (the 0.8 control's data sets of stage 1's frame), that record is read, as the stored `U0` fit is, and `U2` is not fitted again; on the other data sets of the cross-check `U2` is fitted for the first time. Stage 1's unit step is run on the data sets it did not cover, once their `U0` fit exists | Tao asked whether the new landscape is still a GRF. This is the reading on pure GRFs: no new population and no new landscape code. Its axis is the wavelength, with the realised coupling (M3) beside. It changes ruggedness and coupling together (section 8.2), and every table of it says so. It is read beside the curve and never enters it. (r3) It is also the one reading of `U4` on a truth that is not of `U4`'s shape, and the strong-coupling end on real GRFs (0.8 and 1.6) | r2's size; both arms (twice the fits) |
| Forecasts on the new landscapes (Q12) | **Not released here.** Priced at S-C1 and again at G-L2d-3b | They need package E's references and targets for new populations, which is the larger part of the cost (11.3). In stage 4 the forecasts did not move while the fits did. The curve of the fits comes first | released with the fits |

Counts with the defaults: 5 levels × 2 event conditions × (15 + 5) populations = **200 populations**; × 9
designs = **1,800 data sets** and 1,800 truth objects; × 5 forms × 2 arms = **18,000 fits** (3,600 per
form). (r3) The mode check of `U4` on the first base seed adds 720 fits (section 8.5). The cross-check adds
between 240 and about 1,200 stored data sets, by its size, and at most 5 fits per data set, fewer where a
stored fit serves. The bootstrap unit is the base seed (15), with every level, condition, design and
simulator of a base seed going with it (design note 3.1).

**The gloss of `iso` is settled (r3, review M2).** `iso` is an event kind of the driver layer:
isolated-karyotype events, in which a random 0.5% of karyotypes carry the multiplier (design note 2.6;
landscape definition section 0). Three things follow. (1) Stage 1's main cell (`iso`, `chr`, `ctx`) holds no
event-free landscape; the event-free landscapes of the study are the two backgrounds, `bg-G` and `bg-MG`.
(2) Each of `iso`, `chr` and `ctx` pools landscapes on the smooth background `G-w0p8` (true coupling −0.981)
and on the patchy background `MG-J3-P4-g` (−0.284) (design note 2.6, 3.1). So the main cell's −0.531 is a
blend of the two, while stage C's default background is the patchy one alone. (3) The rule for the reports
of stage C: the event-free condition is set beside the background group `bg-MG`, which is the same
background without the layer; the condition with a chromosome event is set beside the group `chr`, with the
note that `chr` pools two backgrounds; neither is set beside the main cell as a whole, and no level is
called "the study's landscapes".

**Counts that a row needs (r3, review S6).** Row U needs at least 10 bases with a value, and a base has a
value only with at least 20 sides from at least 3 data sets (plug-in note 7.3). In stage 4, with all three
rates, `bg-G` had a value of Cu on 7 bases (from 293 data sets) and `bg-MG` on 12 (from 313) (the review's
finding S6, from the stage-4 report). A level's main cell here has 15 bases with 9 data sets each, 18 on the
5 bases that ABM-alfak also runs, at one rate and before the data-set qualification. So a level can fall
below 10 bases, and its row U would then read `open (counts)` whatever the fits do. The cross-check as r2
sized it (60 data sets per wavelength, about 4 per base) would be likely to fall below 5 bases, which reads
"too little to tell". Therefore: (1) the definition note projects, from the counts of stages 1 and 4 by
base, the bases with a value per level and per wavelength, sizes the cross-check by that, and says what it
would enlarge if a level falls short (S-C0; Q15, Q18); (2) the timing unit gives the counts of one base seed
(S-C1); (3) the counts on the pre-fit unit list are a gate before the main fit arrays (section 8.4). At the
wavelength 0.8 all stored data sets of stage 1's frame gave 7 bases; if no more can be had, the
cross-check's row there is `open (counts)` by construction, and it is read by its median, interval and sign
word, marked as having fewer than 10 bases.

### 8.4 Qualification (truth first, then populations)

| Gate | Content | When |
|---|---|---|
| Old path, landscapes (L5) | With the family off, the patched code gives the stored fitness of existing landscapes bit for bit, in both simulators' styles | after the build |
| Old path, populations (L5) | Each patched simulator reproduces one stored development population bit for bit | after the build |
| Law of the layer | On the layer alone, for every level: the measured correlation of successive steps equals the set φ within the note's tolerance, over the note's number of draws; a wrong φ fails (the note shows the power) | truth only |
| **Set against measured coupling (L1)** | Per level: the landscape's measured coupling in the qualification region against the set level; tolerance proposed: 0.05. (r3, review S11) What this gate tests depends on how φ is set, which the note decides. **If φ is solved per base landscape**, so that each landscape meets the level, the gate holds by construction: it tests the code only, the tolerance applies to every base landscape, and the note and the reports say so; the test of the axis is then the realised coupling at the majors (below). **If φ is one value per level**, the tolerance applies to the median over the 15 base landscapes; the values of the single base landscapes and their range are reported, their misses follow from the spread of the background's coupling (section 8.2) and are no stop, and the curve is also read against each base landscape's measured coupling. **A level that misses is a stop S-C2**: the curve's axis would be wrong | truth only |
| Step size (L2) | Per level: the one-step standard deviation at the founder and over the region, against the reference level −0.5; ratio within the note's tolerance (proposed: 0.9 to 1.1) | truth only |
| Layer share (L2; r2) | Per level and base landscape: the layer's share of the one-step variance over the region equals the fixed value within the note's tolerance. A level that misses is a stop S-C2. (r3, review S11) If the layer's scale is solved per base landscape to reach the share, this gate also holds by construction and tests the code only; the note and the reports say so | truth only |
| Additive share (L9; r2) | Per level, beside the study's reference landscapes. Reported; no stop | truth only |
| The study's own qualification measures | Ruggedness, patches, peaks, reject rate, share of f ≤ 0 (landscape definition section 9), per level; reported, with a stop only where the note sets one | truth only |
| **Realised coupling at the majors, before the fits** (r3, review M3) | After the populations and data sets exist: `M3pre` (section 8.2) on each level's data sets of the main cell of 8.6, with its interval. Reported beside the set level. If it does not rise with the set level, or the five levels realise a range narrower than the note's bound: **stop S-C2**, because the fits would then not be tested on different couplings | after C.10, before the main fit arrays |
| Data-set qualification and counts (r3, review M3 and S6) | The study's span and informativeness checks on the new data sets (design note 8.2, 9). On the pre-fit unit list, per level and for the main cell of 8.6: the bases that meet the base rule (at least 20 sides from at least 3 data sets) for the sides of Cu and for the sides of Ci; the one-sided units; the units with both sides informed per data set (what `U4` can learn from). These counts are upper bounds: a failed `U0` fit takes a data set's units away. **A level with fewer than 10 such bases or fewer than 200 one-sided units is a stop S-C2**: its row U would read `open (counts)` whatever the fits do | after C.10, before the main fit arrays |
| Realised coupling at the majors, after the fits (r3, review M3) | Stage 1's M3 on stage 1's unit list (with its rule 4, from the `U0` fits of stage C), per level, set beside `M3pre`. It is the realised coupling that the curve is read against (section 8.6). If it fails one of the two conditions that `M3pre` passed: **stop S-C2**, before any word, row or curve is issued | at C.15 |

### 8.5 Fits on the new landscapes

- Library `lib_l2d_form3` and the stage-6 plug-in, unchanged. **No fit of stage C runs before
  `log/gate_l2d_s6_checks.txt` reads `PASS`** (step 6.9): the checks of the form come first.
- Variants `L2d-U0`, `L2d-U2`, `L2d-U3`, `L2d-U4a`, `L2d-U4b`; fit id
  `<dataset_id>__fit__karst__<arm>__<variant>`; the data-set
  id holds the level. Seed key: one per data set, `fit|<dataset_id>|karst|default`, for all five forms
  (the route of plug-in note 3.4), so that the forms share random numbers.
- The cross-check's fits use the same library, plug-in, variants and gate file, on stored data sets, with a
  purpose of their own (`L2d-cpl-xw`). Where a stored default fit serves as `U0`, the fit keeps that stored
  fit's seed key, as in stage 6. (r3, review S10) Where stage 4's `U2` record of a data set exists, it is
  read and `U2` is not fitted again there; stage 6's `U2` control (R3) is what shows that the new plug-in
  gives the same `U2` fits.
- `xval = FALSE`, as in every fit of this line. Memory tiers and failed fits as amendment 2, 3.3.
- The comparator `U0` is fitted in the same array as the forms. A data set whose `U0` fit fails has no
  units; it is counted per level and reported (the frame of stage C is then conditioned on `U0`'s
  success, as stage 1's was).

**The order of the fits, and the two gate files of stage C (r3, review M3 and M4).** (1) The first fit
array: the first base seed, all five forms, both arms (1,800 fits), for timing. It needs step 6.9's gate
file, the audit of C.6 and the data sets of the timing unit (C.9), so it may run beside the population
arrays of C.10. (2) The mode check of `U4` on that base seed (below). (3) The rest of the curve's fits. They
need `log/gate_l2d_cpl_fits.txt`, which the main session writes after the realised-coupling gate and the
count gate of section 8.4 have passed on the pre-fit unit list, and `log/gate_l2d_cpl_u4modes.txt`, which it
writes after the mode check. (4) The cross-check's fits need step 6.9's gate file and the audit of C.6 only;
they wait for neither gate file of stage C, because their data sets are stored.

**A mode check of `U4` on the new landscapes (r3, review M4).** Stage 6's mode check runs on stage 1's data
sets, where the total is expected below `U4a`'s threshold. It does not test the regime of stage C. So, after
the first fit array and before the rest: `U4a` and `U4b`, 4 extra seeded starts each (D8, D12; where the
prior has two modes at the fitted total, at least one start on each side of the saddle), on the 90
event-free data sets of the first base seed (5 levels × 2 simulators × 9 designs), oracle arm: **720 fits**,
purpose `L2d-cpl-modes`. A start is "lower" as in section 5.3: its final objective is below the standard
start's by more than 0.01. Read per setting and level (18 data sets): the count of data sets with a lower
start; the count in which the best start ends on another branch than the standard start; the medians of T̂
and the counts per flag, against what the notes predicted.

**Stop S-C2**, before the rest of the fits, if for a setting at any level 6 or more of the 18 data sets have
a lower start (one third: the share of section 5.3's stop, 5 of 15), or fewer than 15 of the 18 give a
reading (the share of section 5.3's 12 of 15). Tao then sees the counts and decides how to go on; for
example, the readings of π̂ are dropped at the levels concerned while `U4`'s rows U are kept, or the fits
wait for a revised note. Without a stop the main session writes `log/gate_l2d_cpl_u4modes.txt`. A fitted
total on the other side of a threshold than the notes predicted is no stop: the flags carry each fit to the
reading that fits its regime (section 8.6), and the report sets the prediction beside what was found. No fit
of record is ever chosen among starts: the fit of record is the standard start's, as in stage 6.

### 8.6 The reading rule of the curve, fixed by Tao's approval of this file, before any fit of stage C

The note of step C.1 may tighten it, never loosen it.

**Per level**, row U exactly as section 6.4 (same words, same tolerances 0.05 and 0.02, same row table,
S-3's ruling with the strict reading beside, the sign words beside), one row for each new form against
`U0`, and for `U2` against `U0`. Main cell
of a level: oracle arm, the event-free condition, both simulators pooled per base, all designs, all
majors, the common set of the five forms (section 6.2; Q19), raw fitted steps; median over the 15 bases with
a 95%
interval from 10,000 resamples of whole bases. The condition with events is a full row beside, and so is
the default arm.

**The curve.** For each form, the five (or as many as Tao chooses) values of Cu and of Ci with their
intervals, words and sign words, set against the set level and, beside, against the realised coupling at
the majors (r3: stage 1's M3 on stage 1's unit list after the fits, with `M3pre` beside it; sections 8.2,
8.4). Five things are read from it, each fixed here:

1. **The words along the curve.** The report lists, from the most negative level upwards, the word of Cu
   and of Ci at each level. "Uncoupling pays from level x" is said only when the word is `help` at x and
   at every level above x. "Uncoupling costs up to level y" is said only when the word is `cost` at y and
   at every level below y. Between them the report says `none` or `open`, level by level. It names no
   single break-even number beyond that. For `U4a` and `U4b` the same sentences are used with "the form"
   in the place of "uncoupling".
   **Beside the words, the sign words along the curve (r2).** "The sign of Cu changes between level a and
   level b" is said only when the sign word is `higher` at a and at every level below a, and `lower` at b
   and at every level above b. The same for Ci. A sign word is not a word of row U: it says that a
   difference is shown, not that it is material.
2. **The trend within base.** Per base, the slope of log Cu on the set level over the levels (a least
   squares line through that base's values); the median slope over bases with its interval from
   resamples of whole bases. Words: "falls with weaker coupling" (interval below 0), "rises" (above 0),
   else "no trend shown". The same for Ci. This uses the pairing of L3.
3. **`U0`'s own adaptation.** The fitted coupling of `U0` (stage 1's M2) at each level, beside the
   realised true coupling. If `U0`'s fitted coupling follows the truth, the report says so: the default
   then adapts by itself through its scales, at the hinge.
4. **Does `U4` follow the set coupling? (r2; rewritten in r3 after review M4)** Per level and setting: the
   median over bases of the per-base median of π̂, of T̂ and of the displacement π̂ − π°(T̂), with
   intervals, and the counts of fits per flag, beside the set level and the realised coupling at the majors.
   Two readings are fixed here. Each is made only on the fits it can be made on.
   - **The displacement**, on fits flagged `one` (the prior has one mode at the fitted total). Per base, the
     slope of the displacement on the set level over the levels at or below 0: a least squares line through
     that base's per-level medians; a base needs a median from at least 3 data sets at 3 or more levels. The
     median slope over bases, with its interval from resamples of whole bases. Words: "follows" (the
     interval lies below 0: π̂ lies higher against its silent-data reference where the coupling is
     stronger), "goes the other way" (above 0), else "no trend shown"; "too little to tell" with fewer than
     5 bases. Under the assumption of section 3.6 the prior alone gives a displacement of 0 at every level,
     whatever T̂ does between levels. So this word cannot be met by the prior alone.
   - **The branch**, on `U4a` fits flagged `upper` or `lower` (the prior has two modes), and on `U4b` fits
     so flagged if there are any. Per base and level: the share of these fits on the upper branch, towards
     straight-line dosage. Per base, its slope on the set level, as above. Words: "the branch follows"
     (interval below 0: more fits on the upper branch where the coupling is stronger), "goes the other way",
     "no trend shown", "too little to tell". The prior does not say which branch a fit takes. If the start
     sets the branch, the share is the same at every level and the word is "no trend shown". So this word
     cannot be met by the prior alone either. It can be missed that way; the mode check of section 8.5
     measures how often the start sets the branch. On a branch the size of π̂ is largely the prior's (0.83
     or 0.17 at T = 0.030). So "the branch follows" says that the data hold the direction of the answer, not
     its size, and the report uses these words.
   - Beside, without a word: the slope of the plain π̂ on the set level (r2's statistic), and the slope of
     π°(T̂) on the set level, which is what the prior alone would give through the totals. The note of step
     6.1 writes, before any fit, what π̂, T̂ and the flags should be at each level with the background
     present. A level above 0 is outside `U4`'s range and is reported beside.
   - (r3, review S3) Both words are read on `U4`'s own ground: for φ from 0 to 1 the layer is of `U4`'s
     shape (section 4.4). The report says so beside them.
5. **How much of the silent-data gap remains (r2; rewritten in r3)**, per level: R as section 6.4 defines
   it, with the counts per flag. Items 4 and 5 are read together. "`U4` reads the data" is said for a
   setting only where a word of item 4 is "follows" or "the branch follows" and R's interval lies wholly
   below 1; R is given with it. "Data of this kind do not hold the answer" is said only where no word of
   item 4 shows a trend for either setting and R's interval includes 1. Anything else is reported reading by
   reading, with no summary sentence.

**Read beside every level:** the hinge split of 5.1; Tao's point in the condition with events; M4 per
form; fit health (row `fail` per level and form); the fitted scales; the forms against each other
directly (6.2), with section 4.4's sentence wherever `U3` stands beside `U2`; the count of units with
both sides informed per data set; package D's measures with sign words; the
note's predictions of step 6.1 for that level against what was found; the pure-GRF cross-check (per
wavelength: the rows of the five forms, π̂, and the realised coupling; never pooled with a level); the
hinge-layer condition, if Tao added it, as a row of its own.

**Every level is equally reportable.** A curve that is flat, that never crosses 1, or that crosses where
the formula did not put it, is a result. No level is called realistic. The first lines of the report
repeat caution 2 in these words: "Each level is an assumption about how chromosomes behave. The curve
says how each form does under that assumption. It does not say which assumption holds." They also say:
"The landscapes are a GRF background plus an additive layer that is not a GRF. The layer's share of the
one-step variance is [the fixed value] at every level; it is a second assumption." (r3, review S3) And:
"Between the levels −1 and 0 the layer has the shape of `U4`'s own prior, and at the level 0 that of `U3`'s.
On these landscapes `U4` and `U3` are fitted to a truth of their own kind."

**Checks of the scorer and re-computation**, as section 6.6: for all five forms every summary
number, word, sign word, row, slope, flag, silent-data reference, displacement, R and count recomputed from
the per-unit and fits tables by other
code, with all seed keys given. A failure is stop S-C2.

### 8.7 Steps of stage C

| Step | Content | Model · effort |
|---|---|---|
| C.1 | Definition note `design/D2d_COUPLING.md` (8.2): the measure; the candidates weighed; the family made exact (formula, evaluation order, fields passed to `landscape.h`, seeds and keys, pairing); the layer's share, fixed for all levels, with its reason; which levels can be reached; the additive share (L9) made exact; the hinge layer `fam-H` weighed, with a recommendation; the cross-check on the pure GRFs (its data sets counted, its selection rule, which fits and unit tables exist, its price); the gates of 8.4 with tolerances and their power; counts; the reading rule made exact; the code as requirements; prototypes on truth only, run by the author on calibration seeds. (r3) Also: the background with its measured coupling, and what stage 1's blend means for the comparisons (review M2); the table of reachable levels by share and a recommendation for Q17 (review S2); which construction the layer has and what that means for `U4` (review S3); whether φ and the layer's scale are solved per base landscape, and what each gate of 8.4 then tests (review S11); the pre-fit unit list and `M3pre`, with the rules of stage 1's list that need a fit and the test of step C.5 (review M3); the projection of bases with a value per level and per wavelength, the size of the cross-check by bases, and a recommendation for Q18 (review S6); the fitted total and flag of `U4` predicted per level and setting (review M4); how often r_c is the founder's copy number (review R6); which of slope and correlation each gate uses (review R3). Reads: this amendment sections 2, 4, 8; the landscape definition; the design note sections 1 to 3, 6 to 9; the stage-1 report 3.2 and the profile note's definition of M3; the landscape code under `landscape/code/` and the simulators' landscape header; stage M1's design note only for the mechanics of new populations, tables and the split guard; `design/RECORD_SPEC.md`; (r3) the plug-in note sections 7.1 to 7.3 for the unit rules and the base rule, and the part of the note of step 6.1 on `U4`'s totals when it exists. No fit, no population result besides | Fable 5.2 · high |
| C.2 | Review: the algebra derived again; can a gate or a level be met or missed by construction; is anything but the coupling changing between levels; is every tolerance stated with its power; are the counts right. Fix round by the author; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| S-C0 | **Stop.** Tao approves the note by its sha256: the family, the layer's share, the levels (Q9), the number of base landscapes (Q10), the events (Q11), the hinge-layer condition (Q14), the size and price of the cross-check (Q15), what gives way if the level −0.9 is out of reach (Q17), any enlargement (Q18), the tolerances of the gates and what each gate tests. No landscape code before | Tao |
| C.3 | Code A: the landscape patch (`R/kn_l2d_cpl_landscape.patch` against a copy of the study's landscape code and of each simulator's header), the R constructor of the family, the build scripts, the old-path and law gates, tests | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| C.4 | Code B, after C.3: design tables for the new base seeds; population, data-set and truth tasks (marked copies of stage M1's task files); the truth-only qualification; tests | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| C.5 | Code C, after stage 6's audit (6.5) and C.4: fit task tables and submit scripts for the new data sets (marked copies of stage 6's); the task table of the cross-check from the stored design tables, and stage 1's unit step for its data sets where it is missing; the scorer of the curve (stage 6's scorer with the level as a key, the slopes, M2 and M3 per level, π̂, the sign words, the cross-check's table); (r3) the pre-fit unit step `R/kn_l2d_cpl_prefit.R` (the pre-fit unit list, `M3pre`, the counts of 8.4) with its test against stage 1's stored unit list and stored M3; the task table of the mode check of `U4` (8.5); the flags, π°, the displacement and R in the scorer; tests | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| C.6 | Code audit of C.3 to C.5 before anything is synced: the patch against the note; nothing of the study's landscape code, simulators, tables or stored populations changed; the old path cannot be reached by the new one; ids, seeds and pairing; the guard; the gates' tests; the scorer against the reading rule. Fix round; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| C.7 | RED: sync; builds of the patched simulators and landscape library by sbatch; the old-path gates and the law gate; hashes | Sonnet 5.5 · low |
| C.8 | Truth-only qualification of all landscapes by sbatch (8.4): set against measured coupling, step size, the study's measures; a second computation of the coupling by other code | Sonnet 5.5 · low; second computation Sonnet 5.5 · medium |
| C.9 | **Timing unit**: one base seed, all levels and both event conditions, both simulators: 20 populations, 180 data sets, 180 truth objects. (r3) Then, by sbatch, the pre-fit unit list of its 180 data sets and its counts per level (8.4). Estimate logged before at the top of the range (11.3); sacct after; from it the estimate of the other 14 base seeds | Sonnet 5.5 · low |
| S-C1 | **Stop.** Main session reads C.7 to C.9. A gate fails: stop S-C2 instead. Else Tao sees: the measured coupling per level, the realised coupling at the majors of the timing unit (`M3pre`; one base seed, so it is no gate), its counts of units against what a row needs (8.3; r3), the measured price of the rest, the price of forecasts (Q12), and says go | main session; Tao |
| C.10 | Arrays (label `l2d_cpl_<date>`), in order: populations; data sets and truth objects. One monitor per array; sacct. Then, by sbatch (r3): the pre-fit unit lists, `M3pre` per level, the data-set qualification and the counts of 8.4 | Sonnet 5.5 · low |
| C.11 | Main session reads C.10 and checks that step 6.9's gate file reads `PASS`. (r3) `M3pre` fails its gate, or a level has too few bases or one-sided units (8.4): **stop S-C2**. Else it writes `log/gate_l2d_cpl_fits.txt` | main session |
| C.12 | Fit arrays, in the order of section 8.5 (r3). (a) The first array: the first base seed (1,800 fits: 180 data sets × 5 forms × 2 arms), for timing; it needs step 6.9's gate file, the audit of C.6 and the timing unit's data sets, so it may run beside C.10. (b) The mode check of `U4` on that base seed (720 fits), with its own estimate; the main session reads it and writes `log/gate_l2d_cpl_u4modes.txt`, or calls **stop S-C2**. (c) The rest of the curve's fits; they need both gate files of stage C. (d) The cross-check's array, with its own estimate; it needs step 6.9's gate file and the audit of C.6 only, not the new populations, so it may run at any time after them. Reruns at the next memory tier; sacct | Sonnet 5.5 · low; the reading of (b): main session |
| C.13 | Scoring by sbatch: units, the rows per level, the curve; stage 1's M3 on stage 1's unit list per level, beside `M3pre` (r3) | Sonnet 5.5 · low |
| C.14 | Independent re-computation of every row, word, slope and count | Sonnet 5.5 · medium |
| C.15 | Main session reads the defect checks and the realised coupling after the fits (8.4; r3). One fails: **stop S-C2**; no word, row or curve is issued before | main session |
| C.16 | Report `report/REP_L2d_coupling.md` (section 9.2). Number check by another agent; a fix round gives `_Ver2` | Opus 5.5 · high; check Sonnet 5.5 · medium |
| C.17 | Gate note `log/G-L2d-3b.md`, from the two reports only | main session |
| C.18 | **Gate G-L2d-3b** | Tao |

## 9. Reports and gates

### 9.1 Stage 6: the report and gate G-L2d-3a

**The report** holds, in this order: the four cautions and a plain-words key to every code, before the
outcome; where `U2` uncouples and where `U3` does (section 3.1), with the counts of step 6.0, and what
`U4` is (section 3.6); **outcome
first:** rows U and F for each new form (`U3`, `U4a`, `U4b`), each with word, sign word, median,
interval, counts and sentence, how each row was
reached, the strict reading beside, and `U2` and `U0` side by side on the same data sets; π̂ of `U4` per
setting, read against its silent-data reference (the totals, the flags, the displacement and R; r3); the
checks of
5.3 with their tables; fit health and compute used against the estimates; everything "beside"; what
drives each number in the simulator and in the form; the note's predictions against what was found; the
limits (the frame's condition on `U0`'s success; a pilot of 476 data sets; the rule reused from stages 3
and 4 after `U2`'s values on these data sets were seen, with nothing chosen anew; S-3's ruling and the
strict reading; D1 and D4 as Tao decided them, and what each leaves in; p of the two settings as Tao
set it, and caution 4; the accepted gradient control;
the forecast limits; landscapes whose main cell has a true coupling near −0.53 (a blend of two backgrounds;
r3) and no general direction; the common set of five forms as the unit set (Q19; r3); development
evidence, not confirmation); the re-computation's verdict with every reservation; the measured price of
a run on the whole frame.

**Gate G-L2d-3a.** Tao decides, or defers to G-L2d-3b:

- (a) whether a run of a new form on all of stage 1's data sets follows, like stage 4 (4,576 fits per
  form, forecasts, scoring), and of which of `U3`, `U4a` and `U4b`, at the price the report gives from
  the pilot's measured costs. For orientation only, at
  `U2`'s measured costs that run would be about 225 CPU-h per form (stage 4 used about 242, of which
  about 17 were
  set aside or diagnostics). It would need an amendment of its own;
- (b) whether anything of stage C should change in the light of the pilot. Stage C does not wait for
  this gate.

### 9.2 Stage C: the report and gate G-L2d-3b

**The report** holds: the cautions in the words of 8.6 and the key; what was built (the family, the
layer's share, the levels) and the qualification of 8.4, with the set, the measured and the realised
coupling and the additive share per level;
**the curve first:** per level the rows of the new forms and of `U2`, the words and sign words along the
curve, the trend within
base, `U0`'s own adaptation, whether `U4` follows the set coupling (the displacement and the branch), and
how much of the silent-data gap between its two settings remains (R); then everything beside, the pure-GRF
cross-check among it; the predictions against what was
found; counts,
fit health, compute against the estimates; the limits (every level an assumption; the layer's share a
second assumption; a GRF background plus a layer that is not a GRF; a family that leans to `U3` against
`U2`, and a layer of `U4`'s own shape between the levels −1 and 0 (r3); the most negative level as Q17 left
it, and how near the family is to an additive truth (r3); one family of
landscapes; one generating rate; 15 base seeds; the realised coupling at majors differs from the set
one; `U4`'s prior where the data are silent, with the totals and the flags (r3); no forecasts unless Tao
released them; development
evidence); the re-computation's verdict.

**Gate G-L2d-3b.** Tao decides:

- (a) the line's conclusion on `U3` and on `U4`: each dropped, or kept beside `U2` as an optional form
  for the later
  implementation plan, for `U4` with the p Tao names. `U0` stays the default in either case;
- (b) whether forecasts on the new landscapes are wanted, at the measured price;
- (c) whether more levels, more base seeds or another family are wanted;
- (d) anything deferred from G-L2d-3a.

No row and no curve decides (a). Combining a form with an outcome of O-L1e stays for later (Tao's
decision (c) of section 1). Combining a form with a rate per chromosome stays with gate G-L2d-2b.

## 10. Order and concurrency

Stage M1 is running: its core forecasts are on RED now; then its scoring and re-computation, its report
(step M1.17, Opus 5.5 at high effort) and gate G-L2d-2b. Rules (plan section 2; amendment 2 section 8):
one Opus or Fable agent at high effort or above at a time in this line; a Sonnet or Haiku agent may run
beside it when the two write different new files; steps that write code other steps source or run go one
after another, never two at once (6.0a, 6.3, 6.4, C.3, C.4, C.5, and every fix round of a code step or of
an audit; a fix round of stage M1 that writes code takes the code slot first); an independent
re-computation may run beside a code step; arrays of all stages may run on RED at the same time, each
with its own estimate, monitor and sacct line.

Stage C has the longest chain (note, code, builds, qualification, populations, data sets, truths, then
fits). Stage 6 must reach step 6.9 before stage C's fits. So the two notes go first, one after the other.

| Slot | The one high-effort agent | Beside it (code steps one at a time) |
|---|---|---|
| 1 | 6.1 design note of `U3` and `U4` | 6.0a code of the re-reading; M1's core forecasts and scoring on RED |
| 2 | 6.0b audit of the re-reading (short), then 6.2 review of the note of `U3` and `U4`, fix round, re-check | 6.0c the re-reading job and its re-computation |
| 3 | C.1 definition note of the landscapes | **S-6a** goes to Tao; after his word, 6.3 code A of stage 6 |
| 4 | C.2 review of the landscape note, fix round, re-check; then **S-C0** goes to Tao | 6.4 code B of stage 6 |
| 5 | 6.5 audit of stage-6 code, fix round | after S-C0: C.3 code A of stage C (after 6.5's fix round, if that writes code) |
| 6 | M1.17 report of stage M1, when its inputs are complete | C.4, then C.5; 6.6 to 6.9 of stage 6 (build, tables, checks) |
| 7 | C.6 audit of stage-C code, fix round | 6.10 to 6.15: pilot array, scoring, forecasts, re-computation |
| 8 | 6.16 report of stage 6; then **G-L2d-3a** (Tao) | C.7 to C.9: builds, gates, qualification, timing unit; then **S-C1** (Tao) |
| 9 | none | C.10 to C.15: populations, data sets, truths, fits, scoring, re-computation |
| 10 | C.16 report of stage C | |
| 11 | **G-L2d-3b** (Tao) | |

Rule for a clash: when two high-effort steps are ready at the same moment, the one whose inputs were
complete first runs; the other waits. M1.17 is under the same rule. No stage waits for a stop or a gate
of another, with one exception that is a gate file and not a decision: stage C's fits wait for step 6.9.
Waiting for Tao at S-6a, S-C0 or S-C1 costs the other stages nothing. Tao may ask for a strict sequence,
or for the landscape note before the `U3` note, at approval (Q7).

(r3, review R5) Two points on the slots. M1.17 will probably be ready long before slot 6: it takes the first
free high-effort slot once its inputs are complete, by the rule above. And the Mac runs one heavy R process
for this line: the truth-only prototypes of C.1 and the unit tests of steps 6.3 and 6.4 (and of C.3 to C.5)
never run at the same time; the main session orders them. In slot 9 the rest of stage C's fits wait for the
two gate files of section 8.5; that is a reading by the main session, not a decision of Tao, unless a gate
fails.

## 11. Costs

### 11.1 Agent steps

| Stage | High effort (Fable or Opus) | Sonnet | Haiku |
|---|---|---|---|
| 6 | 5: 6.1 (Fable), 6.0b (Opus, short), 6.2, 6.5, 6.16 (Opus); fix rounds beside | about 14: three code steps, three re-checks, six runner steps, two re-computations, the number check | 4 |
| C | 4: C.1 (Fable), C.2, C.6, C.16 (Opus); fix rounds beside | about 13: three code steps, two re-checks, six runner steps, the second coupling computation, the re-computation, the number check | 3 |

Stage 6 without forecasts (Q2 = no): one code step, two runner steps and part of the audit less.

(r2) The steps are the draft's. With `U4`, the note of step 6.1, its review, the code of step 6.3 and the
audit of step 6.5 cover two forms: they are larger steps, not more steps. The cross-check on the pure
GRFs adds one runner step to stage C and a part to the code of step C.5.

(r3) The fix round adds no agent step. The pre-fit unit step is a part of code step C.5 and of runner step
C.10. The mode check of `U4` on stage C is a part of runner step C.12, and its reading is the main
session's. The two notes (6.1, C.1) and their reviews are larger by the points that sections 5.2 and 8.7
add.

### 11.2 Stage 6, HPC CPU-hours

Basis: stage 3 measured 0.0189 CPU-h per pilot fit, post-fit work included (20.63 CPU-h for 1,092 fits);
1.78 CPU-h for its first array of 90 fits with checks; 2.70 CPU-h for 180 mode fits; 0.71 CPU-h for the
rebuild array and comparisons; 1.11 CPU-h for units and summary. Stage 4 measured 120.05 CPU-h for 4,576
forecast runs (0.0262 CPU-h per run), 3.13 CPU-h for 104 runs of item R and the probe, 13.20 CPU-h for
2,828 forecast unit tasks, 0.39 CPU-h for the forecast tables. **Assumption, marked:** a fit of a new
form costs what a `U2` fit costs. `U3` has more coefficients in data sets whose majors differ in copy
number, and `U4` has 22 more coefficients and a second free scale, so the
upper column takes twice the cost per fit of a new form. The first array's sacct use replaces the
assumption.

(r2) The table is the draft's with three new forms in the place of one.

| Item | Tasks | Expected CPU-h | Upper CPU-h | Basis |
|---|---|---|---|---|
| 6.0c re-reading and its checks | 1 job | 0.5 | 1 | assumption (it reads stored tables; stage 4's unit step, which built them, took 3.90) |
| Build of `lib_l2d_form3` | 1 job | 0.2 | 0.5 | assumption |
| First array | 150 fits with checks | 3.0 | 4.8 | measured, stage 3: 1.78 for 90 fits of the same shape; upper: the 90 fits of the new forms twice |
| Rebuild array and comparisons | 150 tasks | 1.2 | 1.7 | measured, stage 3: 0.71 for 90 tasks |
| Mode check | 180 fits | 2.7 | 5.4 | measured, stage 3: 0.015 per fit |
| Pilot array | 1,638 fits (546 per new form) | 31.0 | 61.9 | measured, stage 3: 0.0189 per fit |
| Scoring of the fits | units in parts, one summary | 2.2 | 3.3 | measured, stage 3: 1.11 for two new forms on the same data sets; scaled to three new forms and `U2` read again (assumption) |
| **Fits and their scoring** | | **about 41** | **about 79** | |
| Item R and the probes | 120 forecast runs (30 + 90) | 3.6 | 4.5 | measured, stage 4: 0.030 per run; upper + 25% |
| Forecasts of the new forms | 1,728 runs (576 per form) | 45.3 | 56.6 | measured, stage 4: 0.0262 per run; upper + 25% |
| Forecast unit tasks and tables | 1,428 unit tasks (476 per form), tables | 7.8 | 9.9 | measured, stage 4: 0.0047 per unit task and 0.39 for the tables, scaled |
| **Forecasts** | | **about 57** | **about 71** | |
| Small jobs (tables, counts, hashes, comparisons) | about 30 jobs | 1.5 | 3 | stage 4: under 1 in all |
| **Total without `hng`** | | **about 99** | **about 153** | |
| Stratum `hng`, only by the rule of 5.1 | up to 300 fits, 300 forecast runs, 300 unit tasks (100 per new form) | 15 | 23 | the same unit costs |
| **Total with `hng`** | | **about 114** | **about 176** | |

Without forecasts (Q2 = no) the expected total is about 42 CPU-h. A second export and forecast of the
pilot rows under rule (b) of D4, if Tao asks for it at S-6a, is about 15 CPU-h per form. For comparison,
stage 3 used 26.9 CPU-h and stage 4 about 242. The draft's total for `U3` alone was about 36 CPU-h (55
upper).

(r3) The fix round changes no item of this table: stage 6 stays at about 99 CPU-h expected and 153 upper
(114 and 176 with `hng`). The review recomputed every sum of the table and found them right (its remark R4).
Not priced, here and in 11.3: reruns at a higher memory tier (stage 3's pilot array and stage M1's fit array
had none). An assumption that stays: a `U4` fit costs what a `U2` fit costs, twice that in the upper column.

### 11.3 Stage C, HPC CPU-hours

**What is measured (r2; sources corrected in r3, review M1).** The cost per fit is measured in this line
(0.0189 CPU-h, stage 3; 0.0181 for stage 4's main array). Stage M1's unit costs, which the draft's author
did not have, are in `log/L2D_hpc_actual.md`, the line's record of sacct use (entries of step M1.16, parts B
to D, 19 December 2026): the ABM-alfak timing unit, job 25518727, 3 populations, 0.06 CPU-h, longest 74 s
(72 to 74 s each by `log/L2D_M1.16.md`); populations, job 25518731, 192 in 2.09 CPU-h; data-set tasks, job
25518934, 1,755 in 12.46 CPU-h; truth tasks, job 25518936, 1,755 in 12.33 CPU-h; fits, array 25522448, 5,265
COMPLETED, 0 failed, **157.25 CPU-h** (the sum of sacct's CPUTimeRAW), longest 00:10:20, MaxRSS 1.13G. r2
had the five figures from the start prompt of the discussion, with 157.2 for the fits. The review checked
four of them against the records and found that the fit array's CPU-h was not recorded; the main session
took sacct and added the line on 19 December, 23:47 EST. No figure of this section changes by it. Per unit:
0.0109 CPU-h per population (0.0200 to 0.0206 for ABM-alfak's timing unit); 0.0071 per data-set task; 0.0070
per truth task; 0.0299 per fit of stage M1 (157.25 / 5,265). Amendment 1's planning assumption of 1 CPU-h
per population (range 0.25 to 3.53) is no longer used.

**Two unit costs for a fit.** Stage 3's 0.0189 CPU-h is for the forms of this line on stage 1's data
sets. Stage M1's 0.0299 CPU-h is for its own fits on its own new data sets, which have the nine designs
that stage C uses. Which of the two is nearer to a fit on stage C's data sets is not known, so the table
gives both. The timing unit of step C.9 and the first fit array replace them before the main arrays;
their own estimate is logged at the top of the range.

With the defaults of 8.3 (5 levels, 15 base seeds, both event conditions, one rate, 9 designs, 5 forms,
2 arms):

| Item | Tasks | Expected CPU-h | Upper CPU-h | Basis |
|---|---|---|---|---|
| Truth-only prototypes of the note (C.1), on the Mac | — | 0 | 0 | landscape evaluation only |
| Builds, old-path and law gates (C.7) | a few jobs; 2 populations rerun for the old path | under 5 | 5 | assumption |
| Truth-only qualification (C.8) | 150 landscapes (5 × 2 × 15), two simulator styles | under 5 | 5 | assumption |
| Populations | 200 (150 ABM-Karst, 50 ABM-alfak) | 2.2 | 8.2 | measured, stage M1: 0.0109 per population. Upper: every population at twice ABM-alfak's timing unit (2 × 0.0206), an assumption for the cost of evaluating the new layer; ABM-alfak evaluates the landscape for every clone at every step (landscape definition 11) |
| Data-set tasks | 1,800 | 12.8 | 19.2 | measured, stage M1: 0.0071 per task; upper + 50% |
| Truth-object tasks | 1,800 | 12.6 | 19.0 | measured, stage M1: 0.0070 per task; upper + 50% |
| Realised coupling before the fits, data-set qualification, counts (r3: on the pre-fit unit list) | a few jobs | under 5 | 16 | assumption for the expected value (stage 4's unit step took 3.90 CPU-h for 2,828 data sets); upper: stage 1's 25 CPU-h for 2,828 data sets, by proportion |
| Fits | 18,000 (3,600 per form) | 340 to 538 | 861 | measured: 0.0189 per fit (stage 3) to 0.0299 per fit (stage M1). Upper: stage M1's unit cost, and the 10,800 fits of the new forms at twice the cost |
| Mode check of `U4` on the first base seed (r3) | 720 fits (90 data sets × 2 settings × 4 starts) | 14 to 22 | 43 | the same two unit costs; upper: twice stage M1's |
| Scoring | units in parts, rows, curve | 6 | 12 | measured, stage 4: 3.90 for the units of 2,828 data sets and two forms; scaled to 1,800 data sets and five forms |
| **Total of the curve** |  | **about 400 to 610** | **about 990** | the items "under 5" counted as 5. r2: 390 to 590, and 935 |
| Pure-GRF cross-check at r2's size (the lower end) | at most 1,200 fits on 240 stored data sets; unit step and scoring | 23 to 36 for the fits; under 3 for the rest | 60 | the same two unit costs; upper: the 720 fits of the new forms at twice 0.0299 |
| Pure-GRF cross-check with all stored data sets (the upper end; r3) | about 1,200 stored data sets (an assumption: about 300 per wavelength; the note counts them); 4,500 fits if every stored `U0` fit serves and the 0.8 control's `U2` records are read (3,600 of the new forms, 900 of `U2`), at most 6,000; unit step and scoring | 85 to 135 for the fits; about 10 for the rest | 302 | the same two unit costs; upper: 6,000 fits at 0.0299, the 3,600 fits of the new forms once more, and 15 for the rest |
| **Total with the cross-check** |  | **about 430 to 645 at r2's size; about 495 to 755 with all stored data sets** | **about 1,050; about 1,290** | the size is the definition note's, by bases (8.3), and Tao confirms it with its price at S-C0 (Q15). r2: 415 to 625, and 995 |
| of it, the timing unit (C.9), the first fit array and the mode check of `U4` | 20 populations, 180 + 180 tasks, 1,800 fits, 720 mode fits | 50 to 78 | logged at the top: about 134 | r2's 39 to 59 was one tenth of the curve; item by item the timing unit and the first array are 37 to 57 (review R4), and the mode check adds 14 to 22. Top: 0.8 for the populations, 3.8 for the tasks, 1,800 fits at 0.0299, the 1,080 fits of the new forms once more, and 43 for the mode check |

Price of each alternative of 8.3, by the same arithmetic on the curve's arrays (r2's figures; they leave out
the mode check of `U4`, 14 to 22 CPU-h, which changes only with the number of levels): each level is one
fifth of the populations, tasks and fits (four levels: about 310 to 470); 10 base seeds with ABM-alfak still
on 5: three quarters (about 290 to 440); without events: one half (about 195 to 295); oracle arm only: half
of the fits (about 220 to 320); without `U4b`: one fifth of the fits less (about 320 to 480); with the
hinge-layer condition (Q14): one fifth more (about 465 to 705). The populations are under 1% of the price;
the fits are about nine tenths. (r3) The remedies of Q18, if a level has too few bases: all three literature
rates, three times the arrays (about 1,165 to 1,760); ABM-alfak on all 15 base seeds, one half more (about
585 to 880); 23 base seeds with ABM-alfak on 5, two fifths more (about 545 to 820). None is in the totals.

**Forecasts on the new landscapes (not released; Q12).** 18,000 forecast runs at stage 4's 0.0262 CPU-h
are 472 CPU-h. On top come package E's references for 1,800 new data sets in two arms (the forecast from
the true landscape, the neutral forecast, the target records). Their unit costs are stage M1's and are not
measured yet (r3, review R4): stage M1's reference arrays were submitted on 19 December at 20:20
(`log/L2D_hpc_actual.md`), and their sacct use will give them; the main session writes them in before S-C1.
The whole is priced at S-C1.

**Stated plainly for Tao's approval (r3):** stage 6 is about 99 CPU-h expected (153 upper; 114 and 176 with
`hng`), unchanged from r2. Stage C is about 400 to 610 CPU-h expected for the curve (about 990 upper). With
the pure-GRF cross-check it is about 430 to 645 at r2's size of the cross-check and about 495 to 755 if the
cross-check takes all stored data sets (upper: about 1,050 and about 1,290); the definition note fixes the
size by bases and Tao confirms it at S-C0. A hinge-layer condition, if Tao adds it at S-C0, is one fifth of
the curve more. A remedy of Q18, if Tao chooses one at S-C0, is priced above. Still assumptions, not
measurements: the builds, the truth-only qualification and the unit step before the fits ("under 5" each),
the number of stored data sets of the cross-check, and the cost of a fit of a new form. The real price is
known after the timing unit and the first fit array. No CPU cap applies. Every estimate is logged before its
submission and the sacct use after. An estimate exceeded by more than half is a standing stop.

**Disk.** Stage 6: 1,968 new fit records (150 + 180 + 1,638) at stage 3's median of 0.18 MB and largest
0.72 MB: about 0.35 GB, at most 1.4 GB. Stage C (r3): at most 24,720 fit records (18,000; 720 of the mode
check; at most 6,000 of the cross-check), about 4.4 GB at the median and at most 17.8 GB (r2: 19,200
records, 3.5 and 13.8 GB); populations, data
sets and truth objects at stage M1's sizes, which the timing unit measures before the arrays.
Everything stays on RED. The Mac mirrors summaries only, under 20 MB per label.

## 12. Stops, and what Tao is asked

**Stops.**

| Stop | When | What Tao decides |
|---|---|---|
| Approval | before steps 6.0a and 6.1 | this file by its sha256; Q1 to Q19 below (a default stands unless he changes it) |
| **S-6a** | after 6.2 and 6.0c, before any code of the forms | D1 confirmed (the same step seen from two ends; ruled in principle as (a), candidate I); D4 (copy numbers outside the fitted set); D13 (p of `U4a` and `U4b`); the design note by its sha256; `hng` as the rule gives it; (r3, review S8) a change in C++ or a path that cannot follow a variable design, if the note found one (R6, D5) |
| **S-6b** | step 6.9, only if a check before the pilot fails (5.3) or a count differs from 6.1. (r3, review S8) And at once, at any time during steps 6.3 to 6.5, if a change in C++ or a path that cannot follow a variable design turns up that the note did not find (R6, D5) | how to go on, with the failing rows listed |
| **S-6c** | step 6.13, only if item R or a probe fails, or more than 5% of the fits of a new form failed | how to go on; for failed fits, whether a defect is at work (if none is found the failures stand and row `fail` is read for that form) |
| **S-6d** | step 6.15, only if a defect check of 6.6 fails | whether the defect is fixed by a new code version with its own audit and the scoring is done again, or the reading goes into the report with the reservation named |
| **G-L2d-3a** | after step 6.17 | section 9.1 |
| **S-C0** | after C.2, before any landscape code | the definition note by its sha256: the family, the layer's share, the levels, the base seeds per level, the events, the hinge-layer condition (Q14), the size and price of the pure-GRF cross-check (Q15), what gives way if the level −0.9 is out of reach (Q17), any enlargement (Q18), the gates' tolerances and what each gate tests |
| **S-C1** | after C.9, before the population arrays | go or not, with the measured coupling per level, the realised coupling (`M3pre`) and the counts of units of the timing unit, and the measured price; forecasts (Q12) |
| **S-C2** | only on a failed gate of 8.4 (old path; law; a level whose measured coupling misses its set value; step size; (r3, review S9) the layer's share; the realised coupling before the fits; the counts a row needs; the realised coupling after the fits), a failed mode check of `U4` (8.5; r3), the guard cannot serve the new tables without an edit, or a failed defect check of the scoring | how to go on. A level that cannot be reached is dropped or replaced only on Tao's word |
| **G-L2d-3b** | after step C.17 | section 9.2 |

Standing stops of plan section 11 apply: a forbidden read; a guard or isolation failure; a start check
answered yes; a hash that differs; a frozen definition that would have to change; an estimate exceeded by
more than half; free disk below 300 MiB. At a stop: an entry in `log/L2D_MAIN.md`, one phone push as
`RELAY.md` section 3 says, the same in chat, then wait. Outcome rows and levels of the curve are not
stops.

**Open questions, each with a proposed default.**

| # | Question | Proposed default | Why |
|---|---|---|---|
| Q1 | Does S-3's ruling ("no material difference" judged at sides without data) hold for row U of every new form, in the pilot and at every level of the curve? | Yes, unchanged; the strict reading beside in every table | It is the rule in force in stages 3 and 4. All forms and levels are then read by one rule. A material cost at sides with data still gives row `cost` |
| Q2 | Does the pilot of stage 6 include forecasts? | Yes | Section 6.3: a forecast is how a user meets the form; `U3` differs most outside the domain; `K0` and `U2`'s forecasts exist, so it costs about 57 CPU-h for the three new forms; it may spare a whole-frame run. Against: one more code step and a larger audit |
| Q3 | Is the re-reading of the stored stage-4 tables by hinge (step 6.0) run? | Yes | It is the only way to know where `U2` is already uncoupled; it costs no fit and under 1 CPU-h; it answers on 2,828 data sets what the pilot answers on 476 |
| Q4 | Does the work wait for Tao after step 6.0, before the design note? | No. Its numbers go to Tao in chat when they exist and formally at S-6a | Tao decided (b) already; the note runs beside the re-reading; no code of the form is written before S-6a in any case |
| Q5 | Is the stratum `hng` drawn when the rule of 5.1 says so? | Yes | Without it the pilot might hold too few units off the hinge to say anything about the one place where `U3` differs from `U2`. It costs about 15 CPU-h and is read beside |
| Q6 | Which `U2` fits stand beside `U3` in the pilot: stage 4's records or stage 3's? | Stage 4's | They are identical in all 576 rows (stage 4's carry-over check), and stage 4's forecasts name them |
| Q7 | Order | Section 10: the `U3` note first, then the landscape note; no strict sequence of the stages | The `U3` note's predictions for every level are wanted before the landscapes are fitted; stage C's fits need stage 6's checks anyway |
| Q8 | Does the stage-6 pilot on the study's own landscapes still run, now that stage C exists? | Yes | It is the one reading on the study's full landscapes, with stored `U0` and `U2` fits and forecasts, for about 99 CPU-h; and its checks are what releases stage C's fits |
| Q9 | Which levels of the set coupling? | Five: −0.9, −0.5, −0.25, 0, +0.25; the most negative one as Q17 leaves it (r3) | Section 8.3. Confirmed or changed at S-C0, after the note has shown which levels the family can reach |
| Q10 | How many base landscapes per level? | 15 base seeds shared by all levels; ABM-alfak on the first 5 | Section 8.3 |
| Q11 | With driver events? | Both: without events, and with one chromosome event (×2) | Section 8.3 |
| Q12 | Forecasts on the new landscapes? | Not now; priced at S-C1 and asked again at G-L2d-3b | Section 8.3 and 11.3 |
| Q13 (r2) | Which values of p do the two settings of `U4` have? | `U4a`: 0.5. `U4b`: 0.1. Confirmed or changed at S-6a (D13) | Section 3.6. 0.5 is the reading of "not known". 0.1 is a preset near "no continuation" that the data can still overrule. Their difference is what measures how much the preset decides |
| Q14 (r2) | Is a hinge-layer condition added to stage C? | Decided at S-C0 on the definition note's recommendation. Not in the defaults and not in the totals | Sections 4.4 and 8.2. It is `U2`'s home ground where r_c is the founder's copy number. One fifth of the curve more |
| Q15 (r2; default changed in r3) | How large is the pure-GRF cross-check? | Sized by bases: per wavelength the smallest seeded selection, spread over bases, that the definition note projects to give at least 10 bases with a value; all stored data sets where even all give fewer. Between 240 data sets (r2's size) and all stored ones (about 1,200, an assumption). Oracle arm, rates lit1 to lit3. Confirmed with its count and price at S-C0 | Section 8.3. The cross-check itself is firm (default 5 of 23:15 EST); only its size is asked. r2's 60 data sets per wavelength would be likely to leave fewer than 5 bases with a value, and the reading would be "too little to tell" whatever the fits do (review S6). Price: about 26 to 39 CPU-h at r2's size, about 95 to 145 with all stored data sets (11.3) |
| Q16 (r2) | Do both settings of `U4` run wherever `U3` runs (both arms, the pilot's forecasts, every level)? | Yes | One rule for every new form keeps the tables and the audits simple, and no CPU cap applies. Cheaper: `U4b` in the oracle arm only, or without forecasts |
| Q17 (r3, new) | On the proposed background (measured coupling −0.284) the level −0.9 needs a layer share of about 0.86 or more, which leaves at most 14% of the one-step variance to anything not additive. Which gives way: the level −0.9 (L1), one share for all levels (L2), or "not additive" (L4)? | **(b) The level gives way.** L2 and L4 hold. The definition note recommends the share; the most negative level is the strongest coupling the family reaches at that share (φ = 1; for example −0.79 at a share of 0.7), and it takes the place of −0.9. Still five levels; counts and prices unchanged. Confirmed or changed at S-C0 with the note's numbers | Section 8.2. One share for all levels is default 3 of 23:15 EST. Tao accepted the construction knowing that a large share comes near an "additive part plus random part" landscape; how large is his to say. A near-additive truth is the home ground of every trend form and leaves the residual term little to do, at every level, not only at −0.9. The strong end is also read on the pure-GRF cross-check at the wavelengths 0.8 and 1.6. Alternatives: (a) keep −0.9 with a share of 0.86 or more, and say in every report that the family is near-additive; (c) the level −0.9 on the smooth background `G-w0p8` alone, read beside (L2 fails for that level); (d) drop the level: four levels, one fifth cheaper |
| Q18 (r3, new) | If the definition note projects fewer than 10 bases with a value at a level (row U would then read `open (counts)` whatever the fits do), what is enlarged? | Decided at S-C0 on the note's projection and recommendation. Nothing is enlarged in the defaults or in the totals. The counts are seen again on the timing unit (S-C1) and are a gate before the main fit arrays (8.4) | Section 8.3. In stage 4, with three rates, `bg-G` had a value on 7 bases and `bg-MG` on 12; a level here has one rate. Remedies and the price of the curve with each: all three literature rates (about 1,165 to 1,760 CPU-h); ABM-alfak on all 15 base seeds (about 585 to 880); 23 base seeds (about 545 to 820). No CPU cap applies, but each remedy changes the design, so the choice is Tao's |
| Q19 (r3, new) | Which unit set carries the main reading of row U: the common set of the five forms, or the pair set of each form with `U0`? | The common set of the five forms, with the pair set beside; a word that differs between the two sets is said in the report's first lines | Sections 6.2 and 6.4. r2 called the rule "unchanged", but stage 3 read its rows on the common set of its three forms and stage 4 on the pair set, which was its common set of two forms. With five forms the two differ. The common set keeps all forms on the same units; it also lets a failed fit of one form take units from the rows of the others. The pair set keeps the rows apart. Alternative: the pair set as the main reading, the common set beside |

Decided by Tao later and not now: D4 and D13 at S-6a, where D1 is confirmed (the note gives the facts
first); the layer's share, the levels with Q17, the hinge-layer condition, the cross-check's size, any
enlargement (Q18) and the gates' tolerances at S-C0. Not asked of Tao (technical, settled by the notes): D2,
D3, D5 to D12, and the points of 8.2, unless a note finds a reason to ask. (r3, review S1) The reviser's and
the fixer's own proposals are listed in section 1's fourth table; Tao's approval of this file by its sha256
is what makes them part of the plan.

## 13. Reuse, and how the new stages are kept apart

**Reused unchanged (read or sourced, never edited, never written):**

- the stored `U0` fits of stage 2; stage 3's selection lists, node-kinds table (70 nodes) and stored
  times; stage 4's `U2` records and `U2` forecasts of the pilot's rows, its per-unit, fits and base
  tables, and its presence table of `K0`, `T` and the target records; package E's `K0`, `N`, `T`, target
  records, stored scores and its forecast cells file; the pinned engine library `lib_alfak_dev_f93b2d2`;
- the runner library, the guards, stage 1's library, the measures libraries of packages D and E, and the
  one file of stage F's code that stage 4 sourced (`R/kn_l1e_fc_lib.R`);
- `hpc/l2d_form_sacct.sh` and `hpc/l2d_form_nodekinds.sh`, which take job ids or any file with a `node`
  column (stage-4 note 3.2);
- `R/kn_l2d_fc_lib_Ver2.R`, if the note finds that none of its functions is bound to the name `U2`;
  else a marked copy;
- for stage C: the study's landscape code, simulators, constructors, driver layer, truth and
  qualification code, as the base of the study copy and as the unchanged path for everything but the
  new family.

**Marked copies** (each a copy of the named file with every change marked; the audits of steps 6.5 and
C.6 show that it differs only where marked). They are needed because the stage-3, stage-4 and stage-M1
files refuse every label, variant and library but their own (their headers; stage-4 note 3.2).

| New file | Copy of | Changes |
|---|---|---|
| `R/kn_l2d_form3.patch` | `R/kn_l2d_form.patch` | `U3` and `U4` added; `KnL2dBuild: form3` |
| `hpc/l2d_s6_build.sh` | `hpc/l2d_form_build_Ver2.sh` | the new patch; library `lib_l2d_form3`; refuses to overwrite |
| `R/kn_l2d_s6_plugins.R` | `R/kn_l2d_form_plugins_Ver2.R` | library `lib_l2d_form3` and its build; variants `L2d-U0`, `L2d-U2`, `L2d-U3`, `L2d-U4a`, `L2d-U4b`, and the mode variants `-m1` to `-m4` of each new form; the new fields of `extra` (for `U4`: p, the prior medians, π̂); the gate file of stage 6; the purposes of stages 6 and C |
| `R/kn_l2d_s6_checks.R` | `R/kn_l2d_form_checks_Ver3.R` | the structure, gradient, rebuild and mode checks for `U3` and `U4`; the check of R10 |
| `R/kn_l2d_s6_tasks.R` | `R/kn_l2d_s4_tasks.R` | rows from stage 3's lists; purposes and label of stage 6 |
| `R/kn_l2d_s6_score.R` | `R/kn_l2d_s4_score_Ver2.R` | forms `U0`, `U2`, `U3`, `U4a`, `U4b`; one row U per new form; stage 3's strata; the hinge split; the forms against each other; M2 and M3 per form; π̂, the fitted total, the flags, π°, the displacement and R (r3), the sign words |
| `hpc/l2d_s6_submit.sh`, `hpc/l2d_s6_array_task.sh`, `hpc/l2d_s6_job.sh`, `hpc/l2d_s6_job_submit.sh` | the four stage-4 scripts in force | label `l2d_s6_*`; the stage-6 tables, jobs and gate; logs under `log/L2d_s6/` |
| `R/kn_l2d_s6_fc_plugins.R`, `R/kn_l2d_s6_fc_task.R`, `R/kn_l2d_s6_fc_make_tasks.R`, `R/kn_l2d_s6_fc_units.R`, `R/kn_l2d_s6_fc_score.R`, `hpc/l2d_s6_fc_*.sh` | the stage-4 forecast files in force | variants `F-L2d-U3`, `F-L2d-U4a`, `F-L2d-U4b` and, for item R, `F-L2d-U0`; fit ids that end in `__L2d-U3`, `__L2d-U4a` or `__L2d-U4b`; one row F per new form; label `l2d_s6_*`; `U2`'s stored forecasts read as a further member |
| `R/kn_l2d_cpl_tables.R`, `R/kn_l2d_cpl_population_task.R`, `R/kn_l2d_cpl_dataset_task.R`, `R/kn_l2d_cpl_truth_task.R`, `hpc/l2d_cpl_*.sh` | stage M1's table and task files and scripts in force | the new family and its level in the ids and keys; no rate rule; label `l2d_cpl_*` |
| `R/kn_l2d_cpl_fit_tasks.R`, `R/kn_l2d_cpl_score.R`, `hpc/l2d_cpl_fit_*.sh` | stage 6's task-table, scorer and fit scripts | the new data sets' folder; five forms fitted; the level as a key; the curve with its five readings; the task table, purpose (`L2d-cpl-xw`) and table of the pure-GRF cross-check; (r3) the task table and purpose (`L2d-cpl-modes`) of the mode check of `U4`; the two gate files of stage C; stage 1's M3 after the fits; the flags, π°, the displacement and R |

**New:** `R/kn_l2d_s6_hinge.R` and its job script (step 6.0); `R/kn_l2d_s6_recompute.R`;
`R/kn_l2d_cpl_landscape.patch` and the R constructor `R/kn_l2d_cpl_landscape.R`;
`R/kn_l2d_cpl_qualify.R`; `R/kn_l2d_cpl_prefit.R` (r3: the pre-fit unit list, `M3pre` and the counts of
8.4; it calls stage 1's functions and edits none); `R/kn_l2d_cpl_recompute.R`; the tests `R/tests/test_kn_l2d_s6*.R` and
`R/tests/test_kn_l2d_cpl*.R`; the notes `design/D2d_U3U4.md` and `design/D2d_COUPLING.md`.

**How the stages are kept apart.**

| Thing | Stage 6 | Stage C | Never |
|---|---|---|---|
| Label | `l2d_s6_<date>` (the date of the first array). The re-reading of 6.0 writes under `results_hpc/l2d/l2d_s6r_<date>/` | `l2d_cpl_<date>`: populations, data sets, truths, fits and tables under `results_hpc/l2d/l2d_cpl_<date>/` | `l2d_s3_*`, `l2d_s4_*`, stage M1's labels, the stage-2 folders; a label is never overwritten |
| Library | `lib_l2d_form3`, by its path, with its build hash in every record | the same for fits; the patched simulators and landscape library in folders of their own (`lib_l2d_cpl_*`) | `lib_l2d_form`, stage M1's libraries, the study's own simulator builds |
| Ids | fit `<dataset_id>__fit__karst__<arm>__L2d-U3`, `…__L2d-U4a`, `…__L2d-U4b`; controls `…__L2d-U0`, `…__L2d-U2`; mode fits `…__L2d-U3-m1` to `-m4` and the same for `U4a` and `U4b`. The control ids equal stage 3's strings and are kept apart by the label folder | the level and the family are in the condition id, so in every landscape, population and data-set id; fit ids as stage 6's; (r3) the mode fits of `U4` on the first base seed `…__L2d-U4a-m1` to `-m4` and `…__L2d-U4b-m1` to `-m4` | an id of the design's 75 conditions |
| Seeds | fit: the stored default fit's key, `fit\|<dataset_id>\|karst\|default`, for every form; the plug-in stops otherwise. Mode starts have a key of their own with the form and its setting in it | landscape, population and data-set keys by the study's rules (`karst_next\|` prefix, base seed and level in the key; the keys shared between levels listed in the note); new base seeds from an unused range; fit key one per data set for all five forms | a form in the seed key of a fit; a base seed of the design |
| Forecasts | `<dataset_id>__fc__karst__<arm>__F-L2d-U3`, `…__F-L2d-U4a`, `…__F-L2d-U4b`; package E's 5 replicate seeds, `E1\|forecast_abm\|<dataset_id>\|<i>` | none in this amendment | package E's folder is read only |
| Resample seed keys | `d1\|table\|l2d_s6\|…` for the fits; `L2F\|boot\|…` with the new form of the pair and the label in it for the forecasts. `U2`'s intervals are computed again under stage 6's keys; stage 3's and stage 4's own intervals are quoted beside | `d1\|table\|l2d_cpl\|…`, the level in the key | reuse of a key of another stage |
| Purposes | `L2d-s6-check`, `L2d-s6-modes`, `L2d-s6-pilot`, `L2d-s6-fc` | `L2d-cpl-fit`, `L2d-cpl-modes` (the mode check of `U4`; r3), `L2d-cpl-xw` (the pure-GRF cross-check) and the population, data-set and truth purposes the note names | |
| Slurm job names | `kn2_l2d_s6_fit_<check\|modes\|pilot>`, `kn2_l2d_s6_<job>`, `kn2_l2d_s6_fc_*`, `kn2_l2d_s6r_*` | `kn2_l2d_cpl_<pop\|ds\|truth\|qual\|prefit\|fit\|modes\|job>_*` | a job this line did not submit is never cancelled or changed |
| Gate files | `log/gate_l2d_s6_checks.txt`, `log/gate_l2d_s6_fc.txt`, each with the build hash and the label | `log/gate_l2d_cpl_fits.txt`, `log/gate_l2d_cpl_u4modes.txt` (r3), and stage 6's checks file | |
| Logs | `log/L2d_s6/`; `log/L2D_6.*.md` | `log/L2d_cpl/`; `log/L2D_C.*.md` | `log/MAIN.md`, any file of O-L1e |

## 14. Numbers this amendment fixes or uses, and their kind of evidence

| Number | Value | Kind |
|---|---|---|
| Tolerances of row U; row `fail`; row `open` (counts) | 0.05 and 0.02; more than 5%; fewer than 10 bases or 200 one-sided units | amendment 1's choice, fixed before stage 3's pilot; reused unchanged, in the pilot and at every level of the curve |
| Row `none` of row U | Cu none, Ci neither cost nor help | Tao's ruling at S-3, kept at Q1 of amendment 2; reused (Q1 here) |
| Margin and word pattern of row F; smallest number of bases | 0.10 of the headroom; 6 | amendment 2's (the margin is O-L1e's judgement); reused unchanged |
| Gradient, rebuild, mode check | 1e-3, 1e-4, 1e-4 · max(1, \|g\|); 1e-8; 4 starts, 0.01, stop at 3 above `U0` | amendment 1's choices; reused |
| Mode counts reused; stop for a new form | 2 of 15 (`U0`), 1 of 15 (`U2`); 5 or more, or fewer than 12 readings | simulation (stage-3 report 4.1); arithmetic 2 + 3; the plug-in note's tightening T5 |
| Rule for stratum `hng` | fewer than 200 one-sided units off the hinge, or fewer than 10 bases; up to 100 data sets | this amendment's choice, after row `open` (counts) and the size of `evt` |
| Re-reading: agreement with stage 4; sums | 1e-10; 34,801 one-sided units, 68,793 informed sides, counted on the per-unit table before the base rule (r3, review S5; after it the cells can sum to less, as 34,784 and 34,677 do in the stage-4 report 3.4) | stage 4's agreement; simulation (stage-4 report, outcome; its 3.4 as the review quotes it) |
| Near-bound words | within 0.005 of a bound; 200,000 resamples | stage 4's practice (its report 6.2) |
| Item R and probes of the pilot | item R 30 runs; a probe of 30 runs per new form (90): the check set in both arms | this amendment's choice |
| Pilot rows | 368, 100, 40; 476 oracle and 100 default; 576 = 546 + 30; 1,104 = 368 × 3; 2,828 / 476 = 5.9 | simulation (stage-3 report 4.2); arithmetic |
| New fits of stage 6 | 150 in the first array (30 of each of five forms); 180 mode fits (60 per new form); 1,638 in the pilot array (546 per new form); 1,968 in all: 636 of each new form (576 + 60), 30 `U0`, 30 `U2`. Forecast runs: 1,728 (576 per new form), 30 of item R, 90 of the probes | arithmetic |
| Stage 6 totals (r2) | 40.8 = 0.5 + 0.2 + 3.0 + 1.2 + 2.7 + 31.0 + 2.2; 56.7 = 3.6 + 45.3 + 7.8; about 99 = 40.8 + 56.7 + 1.5; upper about 153 = 78.6 + 71.0 + 3; `hng` 15 = 300 × 0.0189 + 300 × 0.0262 + 300 × 0.0047; 31.0 = 1,638 × 0.0189; 45.3 = 1,728 × 0.0262 | arithmetic on stage 3's and stage 4's unit costs |
| Share of one-sided units at the reference karyotype | 24.1% (8,375 of 34,801) | simulation (stage-4 report 2.1) |
| True coupling; fitted coupling of `U0`; λ | −0.531 [−0.618, −0.385]; −0.700 [−0.743, −0.643]; 0.149 | simulation (stage-1 report 3.2; form note A5); the last a reading, not a measurement. (r3) −0.531 is `m3_split`, a slope, in a main cell that pools landscapes on two backgrounds (review M2, R3); −0.700 is `m2_slope`, and `m2_split` is −0.708 |
| True coupling by cell | `bg-G` −0.981; `chr` −0.675; `iso` −0.637; `ctx` −0.448; `bg-MG` −0.284 | simulation (stage-1 report 3.2, `m3_split`; `bg-G` on 2 to 7 bases, `bg-MG` on 4 to 9; their `m3_slope` −1.022 and −0.413; (r3) `iso`, `chr` and `ctx` each pool landscapes on both backgrounds) |
| Cu of `U2` by cell | 1.127 [1.017, 1.199]; 1.021; 1.021; 1.015; 1.006 [0.993, 1.045] | simulation (stage-4 report 3.1) |
| 0.350; 0.2534; 1.019; 3.5% | half of 0.700; 2 · 0.700 · 0.531 − 0.700²; 1 / 0.981; √(1 + 0.149 · 0.49) − 1 | arithmetic on the rows above (form note A5) |
| 0.062; 0.995; 0.969 | 2 · 0.531 − 1; √(1 − 0.062 · 0.15); √(1 − 0.062) | arithmetic: the formula of form note A5 with slope −1. New in the draft; the review found it right (R1); its premise, the true coupling at these units, stays unmeasured |
| Coupling of one sine wave | −cos δ | derived by the draft's author; the reviser and the review derived it again (R1: right, for one wave with uniform phase) |
| M4 of `U0` and `U2`; Cu and Ci of `U2` | 0.981, 0.999; 1.0227 [1.0137, 1.0474], 1.0157 [1.0081, 1.0282]; 1.0275 on the units of M4 | simulation (stage-4 report) |
| Forecast row of `U2` | D −0.00025 [−0.0060, +0.0020]; margin 0.134 | simulation (stage-4 report) |
| Stage 3's 19 wrongly low units of `U0` | all at majors other than the reference, 17 at a distance of 0.25 or more from the centre | simulation (stage-3 report 2.1) |
| Levels of the set coupling | −0.9, −0.5, −0.25, 0, +0.25 | this amendment's proposal (Q9); −0.5 after the measured −0.531; −0.25 and 0 around the formula's break-even; (r3) −0.9 only if the family reaches it (Q17) |
| Base seeds per level; simulators | 15; ABM-Karst 15, ABM-alfak 5 | the study's development half (design note 3.2, 3.3); proposal (Q10) |
| Designs; rate; driver multiplier | 9 (11, 26, 70 days × 65, 220, 640 cells); 4.9e-4; ×2 | design note 7.6 and 2.6; proposals |
| Counts of stage C | 200 = 5 × 2 × 20; 150 landscapes; 1,800 = 200 × 9; 18,000 = 1,800 × 5 × 2, 3,600 per form, 10,800 of the new forms; timing unit 20, 180, 1,800 (of them 1,080 of the new forms). A hinge-layer condition: 40, 360, 3,600. (r3) Mode check of `U4`: 720 = 90 event-free data sets of the first base seed (5 × 2 × 9) × 2 settings × 4 starts | arithmetic |
| Size of the pure-GRF cross-check | (r3) by bases: the smallest selection projected to give 10 bases with a value per wavelength. Lower end, r2's size: at most 60 data sets per wavelength, 240, at most 1,200 fits = 240 × 5, of them 720 of the new forms. Upper end: all stored data sets, about 1,200 (about 300 per wavelength), 4,500 fits = 1,200 × 3 + 900 of `U2`, at most 6,000 = 1,200 × 5 | the reviser's and the fixer's proposals (Q15); arithmetic; 300 per wavelength is an **assumption** after the 0.8 control's 293 data sets (review S6), replaced by the note's count |
| Gates of 8.4 | coupling within 0.05 of the set level (r3: for every base landscape if φ is solved per base, where the gate tests the code only; for the median over the 15 base landscapes if φ is one value per level); step size within 0.9 to 1.1 of the level −0.5; the layer's share within the note's tolerance of its fixed value (r2); (r3) `M3pre` rises with the set level and spans the note's bound; at least 10 bases meeting the base rule and 200 one-sided units per level on the pre-fit unit list; stage 1's M3 after the fits passes the same two conditions | this amendment's proposals; the note fixes them with their power, Tao approves at S-C0. The counts are row `open (counts)`'s |
| Cost per fit; first array; modes; rebuild; scoring | 0.0189 CPU-h; 1.78 for 90; 2.70 for 180; 0.71; 1.11 | HPC record (stage-3 report 4.5, 7) |
| Cost per fit, stage 4's main array | 0.0181 CPU-h (71.74 / 3,960) | HPC record (stage-4 report 7); arithmetic |
| Cost per forecast run; item R and probe; unit tasks; tables | 0.0262 CPU-h (120.05 / 4,576); 3.13 for 104; 13.20 for 2,828; 0.39 | HPC record (stage-4 report 7); arithmetic |
| A fit of a new form costs a `U2` fit; upper: twice | | **assumption**, replaced by the first array's sacct use |
| Stage M1's measured costs (r2; source corrected in r3) | 192 populations in 2.09 CPU-h; 1,755 data-set tasks in 12.46; 1,755 truth tasks in 12.33; 5,265 fits in 157.25 (longest 10 min 20 s; MaxRSS 1.13G; 0 failed); ABM-alfak's timing unit 72 to 74 s per population (3 tasks, 0.06 CPU-h) | HPC record: `log/L2D_hpc_actual.md` (jobs 25518731, 25518934, 25518936, 25522448, 25518727) and `log/L2D_M1.16.md`. The review checked four against the records; the fit array's line was added by the main session on 19 December, 23:47 EST (review M1) |
| Cost per population | 0.0109 CPU-h (2.09 / 192); 0.0200 to 0.0206 for ABM-alfak's timing unit (72 / 3,600, 74 / 3,600) | arithmetic on the row above. Amendment 1's assumption (1 CPU-h, range 0.25 to 3.53) is no longer used |
| Cost per data-set task and per truth task | 0.0071 CPU-h (12.46 / 1,755); 0.0070 CPU-h (12.33 / 1,755) | arithmetic on the same row |
| Cost per fit of stage M1 | 0.0299 CPU-h (157.25 / 5,265) | arithmetic on the same row |
| Stage C totals (r3) | 340 = 18,000 × 0.0189; 538 = 18,000 × 0.0299; 861 = 538 + 10,800 × 0.0299; mode check 13.6 = 720 × 0.0189, 21.5 = 720 × 0.0299, upper 43.1 = 720 × 2 × 0.0299; about 400 = 5 + 5 + 2.2 + 12.8 + 12.6 + 5 + 340 + 13.6 + 6 (402.2); about 610: the same with 538 and 21.5 (608.1); about 990 = 5 + 5 + 8.2 + 19.2 + 19.0 + 16 + 861 + 43.1 + 12 (988.5); 16 = 25 × 1,800 / 2,828; cross-check at r2's size 23 = 1,200 × 0.0189, 36 = 1,200 × 0.0299, upper 60 = 36 + 720 × 0.0299 + 3; with all stored data sets 85 = 4,500 × 0.0189, 135 = 4,500 × 0.0299, upper 302 = 6,000 × 0.0299 + 3,600 × 0.0299 + 15; totals with the cross-check 428 to 647 and 497 to 753, upper 1,049 and 1,291; timing unit, first array and mode check 50 to 78 = (0.2 + 2.5 + 34.0 + 13.6) to (0.2 + 2.5 + 53.8 + 21.5), top about 134 = 0.8 + 3.8 + 1,800 × 0.0299 + 1,080 × 0.0299 + 43.1; `U0` fits alone 68 = 3,600 × 0.0189, 108 = 3,600 × 0.0299; remedies of Q18 on r2's curve total of 388.6 to 586.8: × 3, × 1.5, × 1.4 | arithmetic |
| Forecasts on the new landscapes, runs alone | 472 CPU-h = 18,000 × 0.0262 | arithmetic; not released |
| Whole-frame run of one new form, for orientation | about 225 CPU-h per form | arithmetic on stage 4's use (242 less about 17 set aside or diagnostics); priced anew at the gate |
| A second export and forecast under rule (b) of D4 | about 15 CPU-h per form = 576 × 0.0262 | arithmetic; only if Tao asks at S-6a |
| Stage 3 and stage 4 totals | 26.9 CPU-h; about 242 CPU-h | HPC record (the two reports) |
| Record size | median 0.18 MB, largest 0.72 MB; 1,968 × these = 0.35 GB and 1.4 GB; (r3) 24,720 × these = 4.4 GB and 17.8 GB (r2: 19,200; 3.5 and 13.8) | HPC record (stage-3 report 7); arithmetic |
| `U4`: prior medians of the two scales (r2) | p = 0.5: 0.0100 and 0.0100; p = 0.1: 0.0045 and 0.0134; a first step 0.0141 at both | this revision's proposal (Q13); arithmetic: 0.01·√2·√p and 0.01·√2·√(1 − p) |
| `U4`: coupling before data (r2) | −σd² / (σd² + σs²); −p at the prior medians | derived in the discussion; derived again by the review (R1: right) |
| Threshold of the equal split for `U4a`; stage 1's typical total (r2) | 0.0233 = 0.01·√2·e^½, whatever the prior's standard deviation is; 0.0174 | form note A1.6, derived there for `U0`. Its transfer to `U4` was derived again by the review (R1, S12, M4): right for `U4a`, and completed in r3 (section 3.6) |
| Units per data set in the main cell (r2) | about 11 with both sides informed (16,996 / 1,502); about 23 one-sided (34,801 / 1,502) | simulation (stage-4 report, outcome); arithmetic |
| `U0`'s fitted coupling against the true one, by group (r2) | fit −0.877, −0.841, −0.590, −0.783, −0.681; truth −0.981, −0.675, −0.637, −0.448, −0.284 (`bg-G`, `chr`, `iso`, `ctx`, `bg-MG`) | simulation (stage-1 report 3.2, columns `m2_split` and `m3_split`; the two backgrounds on few bases) |
| Coupling as minus the correlation of successive steps (r2) | L(n) = −G(n − 1) | derived in the discussion; derived again by the review (R1): right, for any landscape and not only for a sum over chromosomes |
| Expected error ratio of a level-only form against `U0` (r2) | 1.063 at −0.9; 1.016 at −0.5; 0.990 at −0.25; 0.965 at 0; 0.943 at +0.25 | arithmetic: 1 / √(1 − λ · (2κρ − κ²)) with λ = 0.149 and κ = −0.70 (form note A5). New in r2; the review found it right (R1). The premise, κ and λ held at stage 1's values, is unmeasured; with `m2_split` −0.708 the ratios change in the third decimal (R3) |
| Rough guide to the reachable levels (r2; numbers replaced in r3) | w · (−φ) + (1 − w) · ρ_b. With the measured ρ_b = −0.284: most negative level −0.64, −0.71, −0.79, −0.86, −0.90 and most positive +0.36, +0.49, +0.61, +0.74, +0.82 at w = 0.5, 0.6, 0.7, 0.8, 0.86; the level −0.9 needs w of 0.86 (0.616 / 0.716) or more; the level +0.25 needs w of 0.42 (0.534 / 1.284) or more | the guide: derived by the reviser, derived again by the review (R1: right; exact for a variance-pooled correlation when layer and background are independent and each has equal gain and loss variance). The numbers: the fixer's arithmetic on stage 1's `m3_split` of `bg-MG` (review S2). r2's example (w = 0.8, ρ_b = −0.4) is dropped |
| Rough coupling of a single wave field by wavelength (r2; values replaced in r3) | −0.976 at 1.6; −0.906 at 0.8; −0.658 at 0.4; −0.047 at 0.2 (r2: −0.98, −0.93, −0.7, −0.1). Correlation lengths 113, 28, 7 and 1.8 steps | the couplings: the review's arithmetic (R1), weighted by variance, direction at random in 22 dimensions; not checked again by the fixer. The correlation lengths: landscape definition section 2. Measured at the majors of the 0.8 control: −0.981 (stage-1 report 3.2) |
| Sign words (r2) | interval wholly above 1; wholly below 1; else no difference shown; below 5 bases too little to tell | stage 4's practice (its report's key); reused |
| Readings of `U4`'s fitted share (r3; r2's gap reading replaced) | R = the sum of the observed gaps over the sum of the silent-data gaps, per base; a base needs 3 data sets and a mean silent-data gap of 0.1; fewer than 5 bases: too little to tell. The displacement and the branch: slopes within base over the levels at or below 0, a base needs medians from 3 data sets at 3 levels. r2's G / 0.4 beside, for comparison | the fixer's proposals after review M4; no word and no row for R; the note of step 6.1 may tighten, never loosen |
| Silent-data reference π° of `U4` (r3) | `U4a`: 0.50 up to T = 0.0233, then two modes: 0.83 or 0.17 at 0.030, 0.95 or 0.05 at 0.050. `U4b`: 0.17 at 0.0100, 0.10 at 0.0141, 0.068 at 0.0174, 0.038 at 0.0233, 0.023 at 0.030, 0.008 at 0.050; a second mode between 0.05 and 0.08. Silent-data gap: 0.33, 0.40, 0.43, 0.46, then 0.81 or 0.14, 0.95 or 0.04 | the review's arithmetic (M4), computed again by the fixer (the largest value of the prior of the two log scales on the curve σd² + σs² = T²; bounds left out); the second mode of `U4b` and the gaps are the fixer's. The note of step 6.1 derives it again |
| Flags of a `U4` fit (r3) | `one`, `upper`, `lower`, `edge`, `bound`; band of `edge` for `U4a`: T̂ from 0.021 to 0.026 | the fixer's proposal; the note fixes the band for both settings |
| Mode check of `U4` on stage C (r3) | 90 data sets, 2 settings, 4 extra starts: 720 fits; "lower" by more than 0.01; stop at 6 or more of 18 per setting and level, or fewer than 15 of 18 readings | the fixer's proposal after review M4; the shares are section 5.3's (5 of 15; 12 of 15) |
| Bases with a value in stage 4, by background (r3) | `bg-G`: 7 bases from 293 data sets; `bg-MG`: 12 bases from 313 | simulation (stage-4 report), as the review quotes it in its finding S6; not read again by the fixer |
| Coupling of the proposed background (r3) | −0.284 (`m3_split`); −0.413 (`m3_slope`); 4 to 9 bases | simulation (stage-1 report 3.2, row `bg-MG`) |

## 15. Files this amendment will create

Stage 6: `briefs/L2D_6.*.md`, `log/L2D_6.*.md`; `design/D2d_U3U4.md` (and `_r2` after its fix round);
`R/kn_l2d_s6_hinge.R`, `R/kn_l2d_form3.patch`, `R/kn_l2d_s6_plugins.R`, `R/kn_l2d_s6_checks.R`,
`R/kn_l2d_s6_tasks.R`, `R/kn_l2d_s6_score.R`, `R/kn_l2d_s6_recompute.R`, `R/kn_l2d_s6_fc_plugins.R`,
`R/kn_l2d_s6_fc_task.R`, `R/kn_l2d_s6_fc_make_tasks.R`, `R/kn_l2d_s6_fc_units.R`,
`R/kn_l2d_s6_fc_score.R`, `R/tests/test_kn_l2d_s6*.R`; `hpc/l2d_s6_build.sh`, `hpc/l2d_s6_submit.sh`,
`hpc/l2d_s6_array_task.sh`, `hpc/l2d_s6_job.sh`, `hpc/l2d_s6_job_submit.sh`, `hpc/l2d_s6_fc_*.sh`,
`hpc/l2d_s6_hinge_job.sh`; the library `lib_l2d_form3` on RED (and a temporary one on the Mac for unit
tests, removed after them); `log/gate_l2d_s6_checks.txt`, `log/gate_l2d_s6_fc.txt`; `log/L2d_s6/`;
`results_hpc/l2d/l2d_s6r_<date>/` and `results_hpc/l2d/l2d_s6_<date>/` (fits, forecasts, units, tables,
protocol hash file; summaries mirrored), `results_local/l2d_s6_*/`; `report/REP_L2d_stage6.md`; gate note
`log/G-L2d-3a.md`.

Stage C: `briefs/L2D_C.*.md`, `log/L2D_C.*.md`; `design/D2d_COUPLING.md` (and `_r2`), its prototypes
under `results_local/l2d_cpl_proto/`; `design/tables/l2d_cpl_*.tsv`; `R/kn_l2d_cpl_landscape.patch`,
`R/kn_l2d_cpl_landscape.R`, `R/kn_l2d_cpl_tables.R`, `R/kn_l2d_cpl_population_task.R`,
`R/kn_l2d_cpl_dataset_task.R`, `R/kn_l2d_cpl_truth_task.R`, `R/kn_l2d_cpl_qualify.R`,
`R/kn_l2d_cpl_prefit.R` (r3),
`R/kn_l2d_cpl_fit_tasks.R`, `R/kn_l2d_cpl_score.R`, `R/kn_l2d_cpl_recompute.R`,
`R/tests/test_kn_l2d_cpl*.R`; `hpc/l2d_cpl_*.sh`; the patched simulator and landscape libraries
`lib_l2d_cpl_*` on RED; `log/gate_l2d_cpl_fits.txt`, `log/gate_l2d_cpl_u4modes.txt` (r3); `log/L2d_cpl/`;
`results_hpc/l2d/l2d_cpl_<date>/` (the pure-GRF cross-check's fits and tables in a folder of their own
inside it), `results_local/l2d_cpl_*/`; `report/REP_L2d_coupling.md`; gate note
`log/G-L2d-3b.md`.

Both: new rows in `isolation/LEDGER_L2d.tsv` (one per number of section 14), entries in
`log/L2D_MAIN.md`, `log/L2D_hpc_estimates.md`, `log/L2D_hpc_actual.md`. Slurm job names begin with
`kn2_l2d_s6` or `kn2_l2d_cpl`. A later version of any file is a new file (`_Ver2`, `_r2`). No existing
file is edited.
