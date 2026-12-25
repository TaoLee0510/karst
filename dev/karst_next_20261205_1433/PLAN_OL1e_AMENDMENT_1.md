# PLAN_OL1e, Amendment 1: forward forecasts as a second measure (stage F; additions to stages 2, 4 and 5)

Written 17 December 2026, 13:58 EST, by the planning session (Fable 5.2 · high), on Tao's instruction
of the same day. It adds to [PLAN_OL1e.md](PLAN_OL1e.md) (sha256
`fce4725510cef36a71fc6f931ff8d38714612d29a7e6d9d5985ae4ecb433e2a7`). **That file is not edited and
stays in force with that hash.** This amendment holds for the items it names and for nothing else.
"Base plan" below means PLAN_OL1e.md; "E1" means
[design/E1_FORECAST_MEASURES.md](design/E1_FORECAST_MEASURES.md) (Version 4).

**Status.** Stage F (section 6) is released by Tao's instruction: it makes forecasts and scores, no
fit. The additions to stages 4 and 5 (section 7) are part of the plan from now on but are not
released, because stages 3 to 5 are not released.

## 1. Tao's request, restated

1. Add a second comparison between priors: whether the landscape a prior gives, run forward in the
   ABM, reproduces the later course of the karyotype population. The truth of this test is a later
   observation of the population, not the landscape.
2. Two steps. (a) First, forecasts for the L1 fits that already exist, compared with the
   default prior's forecasts that already exist; no new fit. (b) The forecast as a measure beside
   the landscape measures of stage 4.
3. The session that executes the base plan is in step 2.3. The addition must not break what is
   running, and that session must be able to execute it correctly.
4. The rules of the base plan apply: every step with what is done, its check and decision, its model
   and effort; the main session dispatches.

## 2. How this fits the work that is running

| Rule | Content |
|---|---|
| The base plan is untouched | PLAN_OL1e.md keeps its bytes and its hash. Every brief, check and log entry that cites that hash stays valid. The start prompt needs no change |
| Nothing done is redone | Stage 0, stage 1 and steps 2.1 to 2.3 stand as they are. The synthetic study of step 2.3, its frozen protocol, its runs and its re-computation are not touched, paused or re-read for this amendment |
| When stage F may start | At the main session's next free moment. Step F.1 may be dispatched while the runs of step 2.3 (Haiku) and its re-computation (Sonnet · medium) are still going, because no other Opus or Fable agent at high effort is then running and F.1 writes different new files. If step 2.4 or 2.5 is running, F.1 waits until that agent has returned |
| One high-effort agent at a time | The rule of the base plan, section 4, holds across stage 2 and stage F together. High-effort Opus or Fable steps are 2.4, 2.5, F.1, F.2, F.4 and F.8. Sonnet and Haiku steps (F.3, F.5 to F.7) may run beside one of them when they write different new files |
| Suggested order | F.1, F.2, then 2.4 with F.3 beside it, F.4, then 2.5 with F.5 and F.6 beside it, F.7, F.8, then 2.6. The main session may reorder under the two rules above; it logs the order it takes |
| The gate waits | Step 2.6 (gate note G-L1e-1) is not sent to Tao before stage F has its report (F.8) or has stopped. If stage F stops for a reason that will take long, the main session asks Tao whether the gate goes ahead without the forecast |
| If the state is later than assumed | If step 2.4 is already dispatched or done when this is read: nothing in it is redone; the two points of section 7.1 go into the gate note from this amendment. If step 2.6 is already written: it is not rewritten; the forecast part is a supplement `log/G-L1e-1_F.md` |
| The Mac | Stage F's local work is notes, code and unit tests on synthetic records. Forecasts and scoring run on RED by sbatch. Mirrored tables stay under 20 MB per label and hold no `split` column |

## 3. What changes in the base plan's fixed statements, and what does not

- **"Package E is untouched" (base plan, section 2) is kept, in this exact sense:** no record, table,
  verdict, note or code file of package E is edited, moved, rerun or re-scored. Stage F reads package
  E's forecast records and target records, sources its code files read-only, and writes its own
  forecast records under a new label in a new folder, never under package E's `forecasts/<method>/`
  folders. Package E's result ("no deficit group against alfak", REP_2_Ver2 section 4) stands.
- **The "native KARST trajectory study" stays deferred** (N11 handoff, section 3.1). Stage F is not
  that study: it uses package E's common engine and the `as_alfak` map of each fit, exactly as
  package E did. Tao's instruction of 17 December 2026 is the separate instruction for this limited
  use and for no other.
- **Unchanged:** L1 stays open; R3-D and N8-6 are archives; P1 and the formal four-family comparison
  stay on hold; no N12; no L2; no change to the production package; no commit, no push; development
  simulations only; no real data and no real-data result; every earlier verdict; the isolation,
  guard, audit, sync, HPC and token rules; the gates G-L1e-1 and G-L1e-2.
- **No new fit in stage F.** Stage 2's "no KARST fit" also holds. The first new fits remain those of
  stage 4.

## 4. What this rests on (simulated data and code only)

1. **Package E ran forward forecasts with the default prior only** (REP_2_Ver2 sections 2 and 4,
   default arm, 12 groups). Against alfak there is no deficit: all 24 estimates favour KARST, 23
   intervals above 0. Beside that table, the true-landscape reference beats KARST on the log score in
   all 12 groups (−0.30 to −1.55), and the neutral reference beats KARST on the log score in 11 of 12
   (−0.05 to −0.65) while KARST beats neutral on Fig. 2d in all 12 (finding R2-4). The cause of the gap
   to the true landscape was never examined: the attribution step ran only on a deficit against alfak.
2. **No forecast of any L1 variant exists** (N11 handoff, section 3.1: "No new forecasts were made").
   The landscape measures of the L1 line and the base plan's evaluation rule (7.2 item 9) hold no
   forward measure.
3. **Stage 1 found one stratum no tested prior reaches:** a large step whose odd end has no observed
   cell (T4) is recovered with slope −0.01 by the default, −0.02 by O-L1 and −0.00 by O-L1b
   (REP_OL1e_profile, section 1). Karyotypes that rise later are often rare or unseen now, so a
   changed prior with an unchanged forecast is a possible outcome. It is to be measured, not assumed.
4. **Code facts, read from file headers and to be verified by the note of F.1:** the default fits are
   E2's (`R/kn_e2_plugins.R`); the oracle fits extend the same fit function (`R/kn_d2_plugins.R`
   sources `R/kn_e2_fit.R`), so a two-time-point fit record holds a map on R_d (RECORD_SPEC 2 and 4);
   the map is `as_alfak(minobs = 10, nboot = 500, …)` with a sub-seed derived from the fit's seed key
   `fit|<dataset_id>|karst|<variant>`; the engine is alfak-dev's `predict_evo` in ABM mode with 5
   replicates seeded by `E1|forecast_abm|<dataset_id>|<i>`, shared by every method, arm and variant;
   the forecast plug-in accepts the variants `none`, `R_fit`, `R_forecast`, `B7b`, and
   `fm_check_run` refuses a variant outside RECORD_SPEC 1.
5. **Cost base:** package E's KARST forecast array 25180925 (`log/hpc_actual.md`): 4,180 tasks,
   480,377 CPU-seconds, longest task 449 s, largest memory 1,039 MB: about 115 CPU-seconds a forecast.

## 5. Models and efforts

**Main session: Opus 5.5 · high**, as in the base plan: it writes the briefs, dispatches, checks
receipts, hashes and counts, keeps `log/MAIN.md` and the ledger, writes the gate note and talks to
Tao. It authors no note, code, audit or number check of stage F.

| Tier | Used for in this amendment |
|---|---|
| Fable 5.2 · high | The design note of stage F (pairing and measure errors are costly); the code-and-isolation audit of every new reader |
| Opus 5.5 · high | Independent review of the note; reading the results and writing the report |
| Sonnet 5.5 · high | The forecast wrapper, the scorer and their tests |
| Sonnet 5.5 · medium | Re-checks after a fix round; independent recomputation; number check |
| Sonnet 5.5 · low | HPC runner work: estimate, sync, sbatch, squeue, sacct, receipts |
| Haiku 5.5 · low | Local tests, static checks, hashes, counts |
| Tao | The stops of section 8 |

Author is never auditor. If Fable 5.2 is not available, the substitution rule of the base plan,
section 4, applies.

## 6. Stage F: forecast check of the existing L1 fits (no new fit)

**Question.** With the data set, the start, the forecast engine, β and the random numbers held equal,
does a change of the residual prior, or of the start, change how well the forward simulation matches
the later population, and in which direction? Where do the default, the variants and alfak sit between
the neutral reference and the true-landscape reference?

### 6.1 Definitions the note must make exact (the note may tighten, not loosen)

- **Data sets:** the 2,340 two-time-point development data sets of the O-L1b task table (iso 900,
  chr 720, ctx 720; lit1 594, lit2 486, lit3 540, r1 720) that have an ok default KARST record (stage
  1 kept 2,222). **Arm:** the arm of the existing fits, oracle (generating β; r1 filed as `both`). No
  L1 variant was fitted at β = 5e-5, so none is forecast there; the note states this as a limit.
- **Fits forecast (existing records only):** `O-L1`, `O-L1b`, `B7b`, `O-L1+B7b`, `O-L1b+B7b`. Beside,
  iso only, if their records hold a map: `O-L1c`, `O-L1c+B7b`. Not forecast: the O-L1d pilot fits (12
  data sets, below the smallest numbers).
- **Baselines and references (existing package E records, read, not rerun):** the forecast of the
  default KARST fit (method `karst`, variant `none`, arm oracle or `both`), `alfak-dev`, `alfak-main`,
  `ref_neutral`, `ref_true_landscape`, the target record; "no change" from the target record's parent.
- **Horizons and engine:** 11, 26 and 70 days after the cutoff; engine settings, replicate count and
  seed keys exactly as E1 section 3. `beta_forecast` = the fit's β. Nothing of the engine is changed.
- **Identity of a pair (checked before any value is read):** (a) the baseline forecast's `fit_ids`
  name the default fit record, by id and sha256, that stage 1 used as that data set's default; where
  they do not, or the baseline is absent, the baseline is forecast anew by the same wrapper from that
  fit; (b) parent, `beta_forecast`, engine settings and the five seeds are equal in both members;
  (c) the two maps have the same karyotypes; a pair that fails (c) is counted, flagged and kept out
  of the main reading.
- **Item R, reproduction of the wrapper:** on a fixed sample (proposal: the first two data sets in
  SHA-256 order of `l1e_fc|repro|<dataset_id>` in each group × rate level, 24 data sets) the default
  fit is forecast again by the new wrapper; `x0`, `replicates`, `q` and `status` must equal the
  stored package E record bit for bit.
- **Item D, determinism:** two forecasts of one data set whose maps are equal bit for bit must have
  equal `q` bit for bit.
- **The seed question.** If the `as_alfak` sub-seed carries the variant (section 4, item 4), two maps
  of the same fit differ by `as_alfak`'s draws. The note settles from the code whether this is so,
  and defines the **noise floor**: the statistic of 6.2 on the data sets where the oracle did not act
  (`oracle$acts` all FALSE: 546 of 2,340 for O-L1b by REP_2b_Ver2), where the fit is the default fit
  and only the map's draws can differ.
- **Measures (E1, unchanged, cited by section):** primary, the log score per cell (2.1). Beside: the
  Wasserstein distance to the target draw (2.4), the angle of the centroid change (2.2), the ratio of
  forecast to observed distance moved (2.6), the wins against "no change" (2.3), and Fig. 2d's rank
  correlation per group and horizon (2.5). "Evaluable" as E1 section 6, on the units evaluable for
  both members of a pair.
- **Unit and statistic (E1 section 7, unchanged):** a unit is a data set × horizon; per base landscape
  the mean of the paired unit differences; the group statistic is the median over base landscapes with
  a 95% percentile interval from 10,000 resamples of whole bases; smallest numbers as E1 section 7 (6
  base landscapes; 20 units per horizon for Fig. 2d). Each horizon is also shown alone.
- **Strata, beside:** horizon; rate set as stage 1 (lit1-3, r1); generator (the true-landscape
  reference is a ceiling only in name where the engine is not the generator, E1 section 3); whether
  the oracle acted.
- **Outputs:** a unit table that stays on RED (it holds `dataset_id` and `split`); summary cells,
  labels, counts, checks and a manifest that are mirrored; every row with a key, as stage 1's tables.

### 6.2 Comparisons and reading rule (fixed in the note before any read)

Pairs, as stage 1's families: **P1** O-L1 against default; **P2** O-L1b against default; **P3** B7b
against default (the start alone); **P4** O-L1+B7b against B7b; **P5** O-L1b+B7b against B7b. Beside:
default against alfak-dev and against alfak-main on the same units, each build alone (package E's
comparator rule is not applied again); the references on every measure.

D = the group statistic of the log-score difference of a pair (positive: the first member is
better). Γ = the same statistic for the true landscape against the pair's baseline. D0 = D on the
data sets where the oracle did not act (the noise floor).

| Label | Rule |
|---|---|
| `better` | the interval of D lies above 0 |
| `worse` | the interval of D lies below 0 |
| `no change` | the interval of Γ lies above 0 and the interval of D lies inside ±0.10 · Γ |
| `no headroom` | the interval of Γ does not lie above 0 |
| `unclear` | none of the above |

The share of the gap closed, D / Γ, is written with its interval from the same resamples wherever
Γ's interval lies above 0. D0 with its interval stands beside every label. **Main reading:** iso,
oracle arm, lit1-3, horizons pooled, as stage 1. Everything else is beside.

| Outcome, in this order | What goes to the gate |
|---|---|
| 1. P1, P2, P4 or P5 is `better` | A residual prior can improve the forecast on these data. The variant, D / Γ, and beside it that variant's RMSE cost from stage 1 |
| 2. None is `better` and one of them is `worse` | Raising the recovery of large steps cost forecast accuracy. The main session recommends that the forecast becomes a no-harm criterion of stage 4 (section 7.2, (vi)); Tao decides |
| 3. P1, P2, P4 and P5 are all `no change` | The forecast is insensitive to the residual prior on these data at these horizons. P3's label and Γ say whether the start or something else holds the gap. Tao decides whether the landscape measures alone justify stage 3 |
| 4. Otherwise | Unclear; the labels as they are |

Limits the report must state: O-L1 and O-L1b use the truth to choose the widened states, so their
forecasts show what a residual prior could do, not what a usable prior does; the engine is common and
is alfak-dev's; oracle arm only; development data reused, intervals descriptive, no correction for
multiplicity; complete-case units.

### 6.3 Steps

| Step | What is done | Check and decision | Model · effort |
|---|---|---|---|
| F.1 | Design note `design/D1e_FORECAST.md`: makes 6.1 and 6.2 exact (keys, pairs, identity, item R sample, the seed question, formulas by E1 section, output schema, expected counts, paths on RED, the estimate). Decides how the wrapper is built from package E's code without editing it: a new plug-in and task table under the existing runner if the runner takes them unchanged, else a standalone task; and its own variant names for forecasts of oracle fits | Every definition computable from RECORD_SPEC fields and E1 sections; the note reads no record; a point that needs a choice is listed as open with a default | Fable 5.2 · high |
| F.2 | Independent review of the note by another agent, given the note, E1 sections 1 to 3, 6, 7 and 10, RECORD_SPEC sections 1, 2, 4, 6 and 7 and the header of `R/kn_e2_forecast.R` | Pairing and identity; the seed question and the noise floor; the reading rule checked for a built-in preference; complete-case selection. Verdict PASS, PASS WITH CHANGES or FAIL in `log/D1e_FORECAST_A.md`; changes go back to F.1; re-check Sonnet 5.5 · medium. An open point that is Tao's: stop S-F1 | Opus 5.5 · high |
| F.3 | Code, new files only, on the pattern of `R/kn_e4_score.R` and `R/kn_l1e.R`: `R/kn_l1e_fc_lib.R` (pure functions), the forecast task, the scorer (boot guard, split guard, run-2 assert guard before any read), `R/tests/test_kn_l1e_fc.R`, `hpc/l1e_fc_*.sh`. Package E's files are sourced, never edited | Unit tests on synthetic records, with mutation tests that fail as they should; `scripts/kn_static_check.sh` clean; file hashes recorded | Sonnet 5.5 · high (code); Haiku 5.5 · low (local tests) |
| F.4 | Code-and-isolation audit by another agent, before anything is synced or reads a record | Verdict in `log/L1E_FC_A.md`; fix round by the author of F.3; re-check | Fable 5.2 · high; Sonnet 5.5 · medium (re-check) |
| F.5 | Estimate into `log/hpc_estimates.md`. Add-only sync (`DRY=1` first, `EXPECT` list). `--check-only` on RED by sbatch: presence of every planned fit record with a map, baseline forecast and target record, and the identity of 6.1, without reading a value. Then item R as a small array | Counts equal the note's expectation; item R equal bit for bit. Missing records, a failed identity or a failed item R: stop S-F2 | Sonnet 5.5 · low |
| F.6 | Forecast arrays on RED by sbatch, one forecast a task: iso first, then chr and ctx, then the beside variants | Job states, exit codes and sacct into `log/hpc_actual.md`. More than 5% failed tasks in an array is a stop; recorded forecast outcomes of E1 section 6 are counted and are not failures | Sonnet 5.5 · low |
| F.7 | Scoring job on RED; summary tables mirrored with `mirror.sha256`. Independent recomputation of every main-reading cell and label from the unit table by another agent with its own code, on RED by sbatch | Item D holds. Noise floor: if D0's interval for any pair of the main reading lies outside ±0.10 · Γ, no label is issued: stop S-F3. Recomputation equal after the note's rounding | Sonnet 5.5 · low (run); Sonnet 5.5 · medium (recomputation) |
| F.8 | Report `report/REP_OL1e_forecast.md` with figures (PDF and PNG; all methods in one panel, panels by horizon and rate set, never by method): the labels of P1 to P5, D / Γ, D0, the references, alfak beside, the outcome row of 6.2, the limits. Number check of every value | Every value traced to a mirrored table by key; verdict in `log/REP_OL1e_forecast_numcheck.md`; wrong 0 | Opus 5.5 · high; Sonnet 5.5 · medium (check) |
| F.9 | The gate note of step 2.6 carries stage F's outcome (section 7.1) | As step 2.6. **Stop for Tao** at G-L1e-1 | Main: Opus 5.5 · high |

## 7. Additions to stages 2, 4 and 5

### 7.1 Stage 2

- **Step 2.4**, only if its brief is not yet dispatched: part B also states (item 7) that stage 4's fit
  records keep the map on R_d as RECORD_SPEC 4, made as E2 makes it, and lists proposal (vi) below
  under item 9. If 2.4 is already dispatched or done, nothing is redone and the main session puts both
  points into the gate note from this amendment.
- **Step 2.6**, the gate note, adds: the outcome row and the labels of stage F, Γ, the noise floor,
  alfak beside, the limits, and the re-priced forecast work of stage 4. At **G-L1e-1 Tao also
  decides:** (a) whether the forecast enters the evaluation rule as criterion (vi) or stays beside;
  (b) the seed question for stage 4, below; (c) the release of stage 3 in view of both measures.
- **Proposal (vi) for the rule of base plan 7.2 item 9 (Tao's decision; not in force until he says
  so):** forecast no-harm: in the main reading the paired log-score difference to the default is not
  `worse`, and it is not `worse` on the null sets. The forecast gain is reported with its interval and
  is not thresholded.

### 7.2 Stage 4 (not released)

| Step | Addition | Check and decision | Model · effort |
|---|---|---|---|
| 4.1 (added to it) | The task tables and fit records of stage 4 keep the map on R_d. The seed question: if stage F showed that the `as_alfak` draws add noise to a pair, the default and the new settings of a data set share one `as_alfak` sub-seed, which needs the default's map made again with it; this departs from RECORD_SPEC's seed key and is used only if Tao agreed at G-L1e-1 | Preflight reads one record of each setting for a map; the departure, if any, is named in the freeze entry | as step 4.1 |
| 4.8 (new, after 4.4 and 4.5) | Forecasts, by stage F's frozen wrapper, of the fits of 4.4 (every setting: 2,340 a setting) and of the null fits of 4.5 (primary setting: 2,160). Baselines from package E in the matching arm (oracle for the generating-rate fits, default for the 540 default-rate fits), or made anew if 4.1's seed departure applies | Presence, identity and item R as F.5; one forecast a task; estimate and sacct logged; more than 5% failed tasks is a stop | Sonnet 5.5 · low |
| 4.6 (added to it) | The forecasts scored by stage F's audited scorer with 6.2's labels, against the default and against alfak-dev and alfak-main, beside the rule of 7.2 item 9; part of the rule only if Tao adopted (vi) | Independent recomputation of every main-reading cell | as step 4.6 |

### 7.3 Stage 5 (not released)

Step 5.1: the report has a forecast section (labels, D / Γ, references, alfak, null sets). Step 5.2:
the audit covers the forecast chain from fit record to label. Step 5.3: the gate note states both
measures side by side and where they disagree.

## 8. Where the work stops and waits for Tao (added to the base plan's section 9)

| Stop | When | What Tao decides |
|---|---|---|
| S-F1 | After F.2, only if the review finds a definition that needs a choice | The choice |
| S-F2 | After F.5, if planned records are missing, a pair's identity fails, or item R is not equal bit for bit | How to proceed |
| S-F3 | After F.7, if the noise floor is too large for a label | Whether maps are made again with a common seed (new work, new estimate) or the result is reported without labels |
| **G-L1e-1** (extended) | After stage 1's report, stage 2's note and stage F's report | As the base plan, and items (a) to (c) of section 7.1 |

The standing stops of the base plan apply to stage F unchanged, and so does the push of RELAY
section 3. A stage F stop does not stop a running step of stage 2.

## 9. Numbers this amendment fixes, and their kind of evidence (ledger rows from the next free row)

| Number | Value | Kind |
|---|---|---|
| "No change" margin | ±0.10 of Γ, the gap from the baseline to the true landscape | judgement (0.10 is the level rule's size) |
| Noise-floor limit | D0's interval inside ±0.10 · Γ | judgement (the same margin) |
| Reproduction sample of item R | 2 data sets in each group × rate level, 24 in all | judgement |
| Smallest numbers | 6 base landscapes; 20 units a horizon for Fig. 2d | E1 section 7, unchanged |
| Horizons, replicates, engine settings | 11, 26, 70 days; 5; as E1 section 3 | design facts of package E, unchanged |
| Cost of one forecast | about 115 CPU-seconds | measured (array 25180925) |

## 10. Resources

| Part | Where | Estimate |
|---|---|---|
| Stage F, main variants | RED arrays | 5 variants × 2,222 to 2,340 data sets = 11,110 to 11,700 forecasts, about 355 to 375 CPU-hours; iso alone (4,475 to 4,500) about 145 |
| Stage F, beside variants and item R | RED | at most 1,800 + 24 forecasts, about 60 CPU-hours |
| Stage F, check, scoring, recomputation | RED single tasks | under 15 CPU-hours; to be set from package E's scoring rows in `log/hpc_actual.md` |
| Stage F, mirrored | Mac | under 20 MB per label |
| Stage 4 addition (not released) | RED arrays | 2,340 × 3 settings + 2,160 = 9,180 forecasts, about 295 CPU-hours; re-priced from stage F's sacct |

All estimates are re-priced by the runner from item R's timings before the first array. An estimate
exceeded by more than half is a standing stop.

## 11. Files this amendment will create

`briefs/OL1E_F_*.md`; `design/D1e_FORECAST.md`; `R/kn_l1e_fc_lib.R`, the forecast task and scorer
files the note names, `R/tests/test_kn_l1e_fc.R`; `hpc/l1e_fc_*.sh`; `log/D1e_FORECAST_A.md`,
`log/L1E_FC_A.md`, `log/OL1E_F_*.md`, `log/REP_OL1e_forecast_numcheck.md`;
`results_hpc/l1e_fc/<label>/`; `report/REP_OL1e_forecast.md` and its figures; if needed
`log/G-L1e-1_F.md`. Nothing existing is edited.

## 12. What the main session does first on reading this

1. Checks that PLAN_OL1e.md still has the hash above and takes this file's sha256.
2. Writes an entry in `log/MAIN.md` with the time from `date`: this file, its hash, that it came from
   the planning session on Tao's instruction, and the state of stage 2 at that moment. It does not
   interrupt a running agent or run for this.
3. If it wants Tao's own word before it starts new computation, it asks him in its chat; step 2.3 and
   the rest of stage 2 go on meanwhile.
4. Adds the ledger rows of section 9.
5. Writes the brief of F.1 (the files and sections named in F.1 and F.2, the common rules, the output
   file) and dispatches it under the rules of section 2.
