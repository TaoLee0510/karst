# L2d, Amendment 2 | Stage 4 (`U2` on all of stage 1's data sets, with forecasts) and stage 5 (report, gate G-L2d-2)

Written by agent `L2D_A2` (claude-fable-5-2, high effort) on 18 December 2026. Status: **proposed**.
Nothing in it starts until Tao approves this file by its sha256.

STUDY = `/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433`. Paths are relative to it.
The package is `/Users/4482173/Documents/GitHub/karst`, HEAD `db9893c1`. It is not changed.

It amends `PLAN_L2d.md` (sha256 `16103433…d2`, "the plan") and `PLAN_L2d_AMENDMENT_1_r2.md`
(`ff4d9830…`, "amendment 1"). Neither is edited. It details stage 4 and stage 5 of plan section 10.
Stage M1 (amendment 1 section 4) is not changed; section 8 below only orders the two stages.

**What the author read.** The plan (sections 2, 5, 10 to 14); amendment 1; `briefs/COMMON.md`; the gate
note `log/G-L2d-2a.md`; `report/REP_L2d_stage3_Ver2.md` (`f784df87…`, "the stage-3 report");
`design/D2d_PLUGIN_r3.md` (`6b0fd873…`, "the plug-in note") sections 0 to 3, 7 to 10, 12, 13;
`report/REP_L2d_profile_Ver2.md` sections 1, 7, 8; `design/D1e_FORECAST.md` (`3729bc3a…`, "the forecast
note"); `design/E1_FORECAST_MEASURES.md` (`73ca67c7…`, "E1"); comment headers and argument lists of the
stage F code and of the stage-3 code set; file names under `R/`, `hpc/`, `design/`, `results_hpc/`.
No result table, no fit record, no table with a `split` column, no log or report of O-L1e was opened.
Every stage-3 number below comes from the stage-3 report or the gate note.

Words used below, once:

- **Trend forms.** `U0`: the package's default trend. Data at one side of a chromosome (one copy more
  or one copy less) also move the fitted value at the other side. `U2`: one coefficient for copies
  above a reference karyotype and one for copies below it, per chromosome, so that the two sides are
  not tied **at that reference**. The reference is the karyotype with the most cells. `U1` (one shared
  scale) was tested in stage 3 and does not go on.
- **Arms.** Oracle arm: the fit is given the population's own missegregation rate. Default arm: 5e-5.
  Arm `both`: a data set whose own rate is 5e-5, so the two arms are one fit.
- **Rate sets.** lit1, lit2, lit3: the generating rates 1.1e-4, 4.9e-4, 2.2e-3. r1: the control rate
  5e-5. r1 is never pooled with lit1 to lit3.
- **Groups.** `iso`, `chr`, `ctx` (`chr` with chromosome events, `ctx` with context events); `pool3`
  = the three pooled per base landscape. `bg-G`, `bg-MG`: the two background conditions.
- **Base**: one simulated base landscape. **Unit**: one data set, one major karyotype (a karyotype
  with many cells), one chromosome, with its two one-step neighbours. **Side**: one neighbour;
  informed = it has at least one cell. **One-sided unit**: exactly one informed side.
- **Cu, Ci**: root mean square error of `U2`'s fitted steps over that of `U0`, at sides without data
  (Cu) and at sides with data (Ci). Above 1 means `U2` is further from the truth.
- **M4 to M7**: stage 1's measures. M4: the fit against "level only" at the side without data. M5:
  wrong-way shares there. M6: event chromosomes at the founder. M7: karyotypes without cells at the
  fit that reach 1% later. **Wrongly low**: fitted step minus true step at most −θ, θ the data set's
  large-step threshold.
- **Package D's measures**: the study's landscape scores per fit (`km_fit_measures`). **Package E**:
  the study's forecast package; its engine is alfak-dev's `predict_evo` in ABM mode, 5 replicates.
- **Stage F**: O-L1e's forecast check; its code is `R/kn_l1e_fc_*.R`, `hpc/l1e_fc_*.sh`.
- **`K0`**: package E's stored forecast of the stored default (`U0`) fit. **`T`**: the stored forecast
  from the true landscape. **`N`**: the stored neutral forecast. **Target record**: package E's stored
  truth of a data set at the three horizons (11, 26, 70 days).
- **Stored `U0` fit**: the stage-2 record with method `karst`, variant `default`, of the same data set
  and arm. It is never run again, apart from an identity check.
- **RED**: the HPC `red.moffitt.org`. **CPU-h**: Slurm's CPU time from sacct.
- **S-3**: the stop of stage 3 after its sizing, where Tao ruled on row "no material difference".

## 1. Tao's decisions that this amendment carries out

From `log/G-L2d-2a.md` section 4 (2026-12-18 20:38 EST):

| Item | Decision |
|---|---|
| (a) | Stage 4 with **`U2` only, with forecasts** (option A). `U1` does not go on. The fold follower of `as_alfak` (the package's export of a fit to alfak's file format) is not built |
| (b) | No larger pilot first |
| (c) | The price is approved: about 89 CPU-h for fits and scoring, about 248 CPU-h with forecasts, plus about 159 CPU-h for `U0` forecasts if no stored ones can be paired. No cap; estimate before, actual use after |

## 2. What stays fixed

- **Everything of plan section 2.** The package is not changed. No commit, no push. Development
  simulations only; no real data and no result on real data; no sealed input. The line is exploratory
  and its intervals are not confirmation. The residual prior is the default Gaussian. O-L1e's files
  are not written and its gates are not waited for. Stage 4 reads **no result of O-L1e**: not its
  forecasts, not its tables. Of stage F it sources code only.
- **Amendment 1's rules**, unless changed here: the author rule (briefs from this text only; agents
  start clean; author is never auditor); the split guard; new files only, add-only sync; the compute
  rules of `briefs/COMMON.md` (sbatch only; nothing multi-core or longer than 15 minutes on a login
  node; one fit or one forecast run per task; no throttle; `--qos=xxlarge`; `--time` at most 12:00:00;
  one add-hours monitor in qos small for 3 days per array; NODE_FAIL never resubmitted); every task
  loads exactly one study library by its path; at most one heavy R process on the Mac for this line.
- **Stage 3's results stand.** Rows `U2`: none, `U1`: none (the stage-3 report). `U1` is not fitted
  again. `xval = FALSE` stays; the patch refuses held-out folds under `U2`.
- **The library and the plug-in.** `lib_l2d_form` (build_sha256 `45c76b1b…`), `R/kn_l2d_form.patch`
  (`9ce8d30c…`) and `R/kn_l2d_form_plugins_Ver2.R` (`4025969a…`) are used as they are. The library is
  not rebuilt. Stage M1's libraries (`lib_l2d_rate*`, `lib_l2d_engine*`) are never loaded in stage 4.
- **Three cautions.** They go into every brief, note and report of stages 4 and 5.
  1. No form is expected to win. The outcome rows of sections 4.3 and 5.5 are equally reportable;
     none is a failure of the stage.
  2. The simulations hold no general asymmetry between loss and gain. They can show what `U2` costs.
     They cannot show that `U2` helps.
  3. Whether a rule is true is a question of biology. A row describes the simulator.
- **The limit the gate note flagged.** `U2` uncouples the two sides **only at its reference
  karyotype**. In stage 3 the 19 event units that `U0` put wrongly low all lay at other majors, 17 of
  them far from the centre. Stage 4 uses the same form, so it cannot show what an uncoupling at every
  major would do. That would be a different form. It is not built here (section 7.3, item (b)).
- **The rule is fixed after the pilot was seen.** 476 of the 2,828 data sets were in the pilot. So no
  tolerance is chosen anew: every tolerance below is one that was fixed before the pilot (0.05, 0.02)
  or one that O-L1e fixed for its forecasts (0.10 of the headroom). The readings on the data sets
  outside the pilot are given beside (section 4.4).
- **Names.** Stops **S-4a** (before the main fit array) and **S-4b** (before the forecast arrays).
  Gate **G-L2d-2** (after stage 5; the trend form). Stage M1 keeps **S-M1** and **G-L2d-2b**.
- **Models** as plan section 5. The main session is Opus 5.5 at high effort.

## 3. Stage 4, fits

### 3.1 Frame and counts

The frame is every development data set stage 1 kept: 2,828 of 2,970 planned (`iso` 895, `chr` 669,
`ctx` 658, `bg-G` 293, `bg-MG` 313; lit1 693, lit2 565, lit3 490, r1 1,080). Arms as stage 1 read
them: lit1 to lit3 in the oracle and the default arm, r1 once (arm `both`).

| Quantity | Count | Kind |
|---|---|---|
| `U2` fits | 2 × 1,748 + 1,080 = **4,576** | arithmetic (stage-3 report section 7) |
| of these already fitted in stage 3 | 576 (476 oracle, 100 default): 546 pilot rows and the 30 `U2` rows of its check array | stage-3 report 4.2 (arithmetic: 461 + 15, 85 + 15) |
| `pool3`, lit1 to lit3 (the main cell) | 1,502 data sets, derived: 1,620 planned − 118 dropped | arithmetic from the forecast note section 9 and stage 1's drops; step 4.6 counts it |
| `bg-G` and `bg-MG`, lit1 to lit3 | 246, derived: 1,748 − 1,502 | arithmetic; step 4.6 counts it |

The comparator is the stored `U0` fit of each row. **The frame is conditioned on `U0`'s success**:
stage 1 dropped 142 data sets whose default oracle fit ended in error (140 at lit3). The report says
so in its limits. Section 12, Q5 asks whether `U2` is also tried on those 142.

### 3.2 Library, plug-in, purposes and the gate-file rule

| Piece | Stage 4 |
|---|---|
| Library | `lib_l2d_form` as built in stage 3. Step 4.6 hashes its four files again and compares with `build_sha256` `45c76b1b…`. The plug-in refuses any other `karst` at every task and writes the hash into every record; the scorer stops on a record with another hash |
| Plug-in | `R/kn_l2d_form_plugins_Ver2.R`, not edited. Variant `L2d-U2` for the fits, `L2d-U0` for the identity set of 3.4. Both are in its variant list |
| Label | one label for all of stage 4: `l2d_s4_<date>` (the date of the first array). Fits go to `results_hpc/l2d/l2d_s4_<date>/fits/karst/<rate_id>/`, never to the stage-2 folder and never to stage 3's label |
| Purposes | `L2d-s4-identity` (the `L2d-U0` rows of 3.4), `L2d-s4-first` (the `U2` rows of the first array), `L2d-s4-fit` (the other `U2` rows) |
| Task tables | made by new code with `kn_run2_rows()` and `kn_run2_finish()` of the runner library (sourced, not edited), from stage 1's kept list and the stage-2 baseline fit task table, through the guard. One row per data set and arm. The manifest holds the build hash and the sha256 of the stage-3 gate file |
| Fit id | `<dataset_id>__fit__karst__<arm>__L2d-U2`, `<arm>` = `oracle`, `default` or `both`. The comparator is `<dataset_id>__fit__karst__<arm>__default` |
| Seed | the stored default fit's (plug-in note 3.4, route 1): the table writes the key `fit|<dataset_id>|karst|default` into `seed_key`; the plug-in stops unless the runner hands it that key and its seed. The form is in the fit id, never in a seed key |
| Records | as stage 3: `extra$l2d` with the form, the reference, the objective, the scales, the structure check, the stopwatch; `keep_state = TRUE`. No gradient or Laplace check per fit |

**The gate-file rule (plug-in note 3.1, tightening T7) for stage-4 rows.** T7 says: no pilot fit
before the checks were read. The plug-in enforces it for rows of purpose `L2d-s3-pilot` through
`log/gate_l2d_s3_checks.txt`, which reads `PASS` for build `45c76b1b…` with one accepted limit named
in it (one `U0` control of the finite-difference gradient check). Stage 4 keeps the rule in two parts:

1. Every stage-4 fit runs on the build that file names. The submit step refuses when the file does
   not read `PASS` for `45c76b1b…`.
2. Rows of purpose `L2d-s4-fit` need a second file, `log/gate_l2d_s4_start.txt`, which the main
   session writes in step 4.8 after it has read the start checks of 3.4.

Where part 2 is enforced is settled by the note of step 4.1 from the plug-in's code, in this order:

- **Route A (preferred): no file of stage 3 changes.** The plug-in runs a row whose purpose it does
  not name, and names no gate for it. Then the stage-4 submit script enforces both parts before
  sbatch: it refuses a table with rows of purpose `L2d-s4-fit` while `log/gate_l2d_s4_start.txt` does
  not read `PASS`.
- **Route B: the plug-in refuses a purpose it does not name, or the note finds that the rule must
  hold inside each task.** Then a new file `R/kn_l2d_form_plugins_Ver3.R` is written. It differs from
  Ver2 in the purposes it names and in the gate file it asks for per purpose, and in nothing else.
  It is audited in step 4.5. The array's code hash then differs from stage 3's; the carry-over check
  of 3.4 shows that the fits do not.
- If neither route works without a change of the library or of the patch: **stop S-4a**.

Whether stage 3's scripts `hpc/l2d_form_submit_Ver2.sh`, `hpc/l2d_form_array_task_Ver2.sh` and
`hpc/l2d_form_job_Ver4.sh` take a stage-4 label and table unchanged is settled the same way. If not,
marked copies `hpc/l2d_s4_*.sh` are written, with every change marked.

### 3.3 Memory tiers and failed fits

- **Tier.** A row runs at the `memory_tier` of its stored default fit (stage 3: 8G and 16G, no
  out-of-memory; `U2`'s peak memory was 0.87 of the stored fit's). A task killed for memory is rerun
  at the next tier of Tao's ladder 128G, 256G, 512G, 1000G. A failed row is recorded only at 1000G
  (`--final`).
- **Time-out.** After every array sacct is read for TIMEOUT. A fit takes about 68 CPU-s, so a task
  that reaches 12:00:00 is final. NODE_FAIL tasks are requeued by Slurm and are not resubmitted.
- **Failed fit** (plug-in note T6): a recorded status `error`, or no completed record that is final
  (out of memory at 1000G, time-out, crash), where the stored `U0` fit succeeded. Both kinds are
  counted and given apart. An error in the post-fit work is not a fit error (plug-in note 3.5).
- **Share of failed fits above 5% in the first array:** stop S-4a. A defect is more likely than a
  property of the form (stage 3: 0 of 1,362).

### 3.4 Which stage-3 checks are repeated, and why

| Check of stage 3 | In stage 4 | Why |
|---|---|---|
| Build of the library | not repeated; hashes compared (step 4.6) | the library is used unchanged |
| Source and node check of the stored fits (30 records) | **extended to all rows, as a table**: `library_hash`, `method_hash`, `runner_hash`, `code_hash` of the stored default record of each of the 4,576 rows. Pass: one value of each, equal to what stage 3's source check found. Another value on any row: stop S-4a, with the rows listed | stage 3 showed "`U0` through the plug-in equals the stored fit" for one build of the stored fits. If some stored fits came from another build, the pair `U2` against stored `U0` would mix a build difference with the form |
| Identity (`U0` through the plug-in equals the stored fit) | **repeated on a small set of rows the pilot never held** (the identity set): 40 rows, variant `L2d-U0`. r1 (arm `both`): 4 per group, 20 rows. `bg-G` and `bg-MG` at lit1 to lit3: 5 per background in each arm, 20 rows. Drawn by a seeded order among data sets that were not in the pilot and whose stored fit has `convergence == 0` (Tao's ruling (a) of stage 3). Pass: the ten fields of stage 3's identity equal with `identical()` in all 40, on nodes of the stored fits' kind. One difference: stop S-4a | stage 3's 30 identity fits were `iso`, `chr`, `ctx` at lit1 to lit3. Arm `both` and the two backgrounds have not been through the plug-in. The check costs 40 fits |
| Carry-over (new) | the 576 `U2` rows that stage 3 fitted are in the frame and are fitted again under the stage-4 label, in the first array. Compared with the stage-3 records: `status`, `convergence`, `domain`, `seed`, `seed_key`, the `as_alfak` seed, the reference and the build hash must be identical. `map` and `prediction` must be identical where both runs were on the same kind of node; on another kind a difference up to 1e-8 is listed and passes. Otherwise: stop S-4a | it shows that stage 4's tables, label and scripts give stage 3's fits. The 576 fits are part of the 4,576 and cost nothing extra |
| Structure check | on every new fit, as in stage 3; the scorer stops on a record whose check is not TRUE | it does not depend on the optimiser and is part of the plug-in's post-fit work |
| Gradient, Laplace | not repeated | they test the model's code, which is unchanged. One `U0` control failed the finite-difference check in stage 3 and Tao accepted it as a limit of that check; the limit is carried into the report |
| Rebuild | not repeated | no step of stage 4 rebuilds a fit in a new session. A forecast reads the record's stored `map` |
| Modes | not repeated | same model. Stage 3's counts (a lower extra start in 2 of 15 data sets for `U0`, 1 of 15 for `U2`) are carried into the report as a limit |
| Sizing | none | stage 4 uses every data set of the frame; there is no size to choose |

### 3.5 Arrays and timing

1. **First array**, 656 tasks: the 576 carry-over rows, the 40 `U2` rows of the identity
   set's data sets and arms (all are among the 4,576), and the 40 `L2d-U0` identity rows. Estimate
   logged before: 656 × 0.0189 CPU-h = 12.4 CPU-h (the pilot's measured cost per fit, post-fit work
   included; r1 rows were never timed, so the estimate assumes they cost the same).
2. After it, a timing table per group, rate set and arm: the fit's own seconds against the stored
   fit's, peak memory, record size. From it the estimate of the main array is written into
   `log/L2D_hpc_estimates.md`, per row: stored seconds × the measured ratio + the measured post-fit
   seconds.
3. **Main array**: the other 3,960 `U2` rows (purpose `L2d-s4-fit`), after step 4.8. One add-hours
   monitor per array. Missing rows are rerun at the next tier. sacct into `log/L2D_hpc_actual.md`.

## 4. Stage 4, scoring of the fits

### 4.1 Measures (stage 3's, on the whole frame)

All as the plug-in note sections 7.1 to 7.7 define them, with these differences only:

- **Forms:** `U0` (the stored default record of every row) and `U2`. The set of units with a value
  under both is "the pair set". It takes the place of stage 3's common set of three forms. (In stage
  3 no unit was dropped under any form, so the two sets were equal there.)
- **Units:** stage 1's unit list of every kept data set; no selection. Base rule as stage 1: a base
  has a value with at least 20 sides from at least 3 data sets. Cell: the median over bases, 95%
  interval from 10,000 resamples of whole bases; no interval below 5 bases; flagged below 10.
- **Cu, Ci** as plug-in note 7.2. **M4 to M7** per form as 7.4. **Fit health** as 7.5. **Where the
  form can act** as 7.6: the unit's major is `U2`'s reference, or another major. **Package D's
  measures** as 7.7: all columns of `km_fit_measures()`, paired by `km_pair()` (type `difference`;
  type `rmse_gain` = 1 − `U2` / `U0` for the `rmse_d` columns).
- **Tao's point** (a karyotype without data put wrongly low next to an event): the share wrongly low
  at the side without data, on the one-sided units whose informed side is an event neighbour, by
  stage 3's definition (event mark at the informed side, or at both sides) and stage 1's base rule.
  No stratum is drawn: all such units of the frame are read (stage 3's selection counted 5,488 in 701
  data sets; 863 with the mark at the informed side alone).

### 4.2 Strata that exist on the whole frame

Stage 3's strata `avg`, `evt` and `bkg` were draws for the pilot. They are not strata of stage 4.

| Kind | Levels |
|---|---|
| Group set | `pool3` (main); `iso`, `chr`, `ctx`, `bg-G`, `bg-MG`, each alone |
| Arm | `oracle` (main), `default`, and `both` for r1 |
| Rate set | lit1 to lit3 pooled (main); lit1, lit2, lit3, r1, each alone |
| Where `U2` can act | the unit's major is the reference; another major |
| Distance from the centre | stage 1's three bins of \|x\| (below 0.05; 0.05 to 0.25; 0.25 and above) |
| Event mark of a one-sided unit | none; at the informed side alone; at both sides |
| Pilot | data sets that were in the pilot; data sets that were not |
| Simulator | ABM-Karst, ABM-alfak (the study's two simulators) |

### 4.3 Reading rule, fixed by Tao's approval of this file, before any stage-4 fit

The note of step 4.1 may tighten it, never loosen it. Its hash goes into the protocol hash file
before the main fit array (step 4.6). Two rows are read. They are given side by side and are not
combined into one verdict. No row decides the form.

**Words, for a ratio with tolerance t** (plug-in note 8.1, unchanged, symmetric about 1):

| Word | Condition on (median, lo, hi) |
|---|---|
| cost | median above 1 + t and lo above 1 |
| help | median below 1 − t and hi below 1 |
| none | lo at least 1 − t and hi at most 1 + t |
| open | none of the three; also every ratio with fewer than 5 bases |

**Row U, the units row.** Main reading: `pool3`, oracle arm, lit1 to lit3, all majors, the pair set,
raw fitted steps. Ratios Cu (t = 0.05) and Ci (t = 0.02). The row is the table of plug-in note 8.2 in
its revision 3, **unchanged**, tested from the top:

| Row | Condition | Sentence |
|---|---|---|
| `fail` | more than 5% of the planned `U2` fits of the main cell failed where `U0` succeeded (3.3) | "`U2` fails to fit in x% of the data sets where `U0` fits. That is a cost of the form or of its plug-in. The accuracy rows are not read." |
| `open` (counts) | fewer than 10 bases with a value for Cu or for Ci, or fewer than 200 one-sided units | "Too little to tell." |
| `cost` | Cu or Ci is cost, and neither is help | "`U2` costs. On these simulations uncoupling has a material price at [sides without data / sides with data]. The other ratio: [word]." |
| `help` | Cu or Ci is help, and neither is cost | "`U2` helps at [..] on these simulations. The other ratio: [word]. The simulator holds no general direction, so this is a property of its landscapes." |
| `mixed` | one is cost and the other is help | "`U2` costs at [..] and helps at [..] on these simulations." |
| `none` | Cu is none, and Ci is neither cost nor help | Ci none: "No material difference. On accuracy `U0` stays. `U2` is within the tolerance at sides without data and at sides with data: it could be taken for another reason at no measured cost." Ci open: "No material difference at sides without data: `U2` is within the tolerance there. Sides with data are within no tolerance band but show no material cost: the ratio is m [lo, hi]. On accuracy `U0` stays. `U2` could be taken for another reason at no measured cost at sides without data." |
| `open` | anything else | "Too little to tell. Stage 4 does not fix the cost of `U2` within the tolerance." |

**Row L, the landscape row (package D).** Plan section 10 scores stage 4 "with package D's measures";
amendment 1 (3.5) says they become primaries in stage 4. This amendment gives them a row of their own
with the same words and the same two tolerances. Ratios: R_d = `U2`'s root mean square error of the
fitted fitness over `U0`'s, on the karyotypes at distance d from the observed ones (`rmse_d`, paired
per data set as 1 − `rmse_gain`, base means, median over bases). R_0 is on karyotypes with data
(t = 0.02). R_1 and R_2 are on karyotypes one and two copy steps from the data (t = 0.05). Same main
cell. Tested from the top: `fail` (as row U); `open` (counts): fewer than 10 bases for one of the
three; `cost`: one of the three is cost and none is help; `help`: the mirror; `mixed`; `none`: R_1 and
R_2 are none and R_0 is neither cost nor help; `open`: anything else. The sentences are row U's, with
"karyotypes without data / with data" in place of "sides". Section 12, Q2 asks Tao whether this row
stands or whether package D's measures stay beside, as in stage 3.

**Symmetry.** In both rows `cost` and `help` are mirror images. `none` is judged where there is no
data (section 4.5). The report names this.

### 4.4 Read beside every row, each with median, interval and its own count

1. Row U and row L filled again, by the same rule, for: the default arm (`pool3`, lit1 to lit3); r1
   (`pool3`, arm `both`); `bg-G` and `bg-MG` (oracle arm); each group; each rate; the data sets that
   were not in the pilot; the data sets that were. None of them is the row of the stage.
2. **The strict reading** of row U (the rule as first approved: `none` needs Cu and Ci both none),
   so that the reader sees what S-3's ruling changes.
3. **Tao's point**, as 4.1: shares under `U0` and `U2`, the per-base paired difference, the words
   "lower", "higher", "no difference shown" (interval of the difference below 0, above 0, else);
   "too little to tell" with fewer than 100 units or 5 bases; the four pooled counts. Also apart: the
   mark at the informed side alone; the mark at both sides; **the units at `U2`'s reference**, which
   is the only place where the form can act on Tao's point. The reading with 10 units per base beside.
4. M4, M5, M6, M7 per form. The splits of 4.2. Fit health; the fitted scales.
5. Package D's other scores (`r_large_*`, `r_small`, `det_auc`, `spearman_d`, `coverage95_d`): the
   paired difference with its interval and the word "lower", "higher" or "no difference shown". No
   tolerance is set for them.
6. Cu and Ci with the kernel term taken out of every fitted step ("net"); Cu on the one-sided units
   with a level (the set of M4). If a word differs from the main reading's, the report says so in its
   first lines.
7. What drives each number in the simulator, as the stage-3 report did (its section 3).

### 4.5 How S-3's ruling carries over

At S-3 Tao ruled: run the pilot at its cap, and judge "no material difference" on the sides without
data only. The reason then was the pilot's size: at 16 data sets per base the interval at sides with
data could not fit its band. Stage 4 has no cap, so that reason is gone. Two readings are possible:

- (i) **The rule in force carries over unchanged** (row `none` needs Cu none and a Ci that is neither
  cost nor help). This is the rule Tao approved last, and it is the default here.
- (ii) The rule as first approved comes back (`none` needs both none).

**Proposed default: (i), with (ii) reported beside in every table (4.4, item 2).** Why: changing the
rule now would be a change made after the pilot's value at sides with data was seen (1.016
[0.9999, 1.024], 0.004 past the band). Under (i) a material cost at sides with data is still never
read as "no material difference": a Ci that is `cost` gives row `cost` before row `none` is tested,
and when Ci is `open` the sentence gives its median and interval. Tao confirms or changes this with
his approval (section 12, Q1). Row L follows the same choice.

What to expect, so that no one is surprised: stage 3's sizing put the half-width of Cu's stand-in on
**all** frame data sets at 0.0162, and the pilot realised 0.0164 at 16 per base. The interval is set
by the spread over 23 bases. So stage 4 will not narrow Cu's interval much. What it adds: every data
set instead of a draw, the default arm on all of them, r1, the backgrounds with enough data sets per
base to be read, and the forecasts.

### 4.6 Checks of the scorer and independent re-computation

- **Scorer check on stage 3's numbers.** Restricted to the 368 data sets of stage 3's stratum `avg`
  (read from stage 3's own list), stage 4's per-base Cu and Ci must equal stage 3's `U2` values
  (`l2d_s3_base.tsv`) to 1e-10 where the carry-over fits are bit-identical. A larger difference is a
  defect stop.
- For `U0`, the error at the side without data equals stage 1's value of the same unit to 1e-12.
- Every new record: `domain`, `seed`, `seed_key` and the `as_alfak` seed equal the stored record's.
- **Independent re-computation** of every summary number, word and row from the per-unit table, the
  table of later karyotypes, the fits table and the D scores alone, by other code and another agent.
  This time the brief gives the bootstrap's seed rule, so that the interval ends can be compared and
  not only bracketed (stage 3's reservation 1). Words with an interval end within 0.005 of a bound
  are listed and checked against a 200,000-resample reference.

## 5. Stage 4, forecasts

### 5.1 Do stored `U0` forecasts exist, and can they be paired?

What this amendment could establish (design notes and file names only):

- **By design, yes, in every arm stage 4 uses.** Package E planned the forecast of the default KARST
  fit (`K0`: method `karst`, variant `none`) in the default arm for all development data sets and in
  the oracle arm for the lit data sets; an r1 run is filed once under arm `both` (E1 sections 3, 4).
  In the default arm the engine gets 5e-5, in the oracle arm the population's own rate.
- **Its outputs exist.** `results_hpc/e4_tables/map_1/` holds package E's tables (names such as
  `status_counts_baseline.tsv`, `baseline__missing.tsv`). Stage F read `K0` for `iso`, `chr`, `ctx` in
  the oracle view (2,340 planned data sets, 2,222 kept, the forecast note 2.1; 2,222 = 895 + 669 + 658).
- **They can be paired.** Every forecast of a data set uses the same 5 replicate seeds
  (`E1|forecast_abm|<dataset_id>|<i>`), whatever the method, arm or variant (E1 section 3). A new
  forecast of the `U2` map through the same engine call is then on common random numbers with `K0`,
  if the engine build is the same. Item R of 5.3 tests that.
- **Not established here:** the presence per data set. Stage F did not cover `bg-G` and `bg-MG` (606
  kept data sets) or the default arm, and package E's missing table was not opened. Step 4.6 counts
  `K0`, `N`, `T` and the target record per group, rate set and arm.

So: **`U0` forecasts are not run again where `K0` exists and passes identity (a) of 5.3.** They are
run through the wrapper, as member `F-L2d-U0`, for item R (70 runs) and for every data set and arm
where `K0` is absent or fails identity (a). Expected beyond item R: none. Upper bound: 4,576 runs,
158.9 CPU-h at 125 CPU-s per run, which Tao approved. A data set without a target record or without
`T` has no forecast reading and is counted. Stage 4 makes no reference run (it needs the truth and is
package E's task). If more than 10% of a group's data sets lack them, Tao is told, with the price.

### 5.2 The wrapper

Stage F's own task cannot run stage-4 rows: it takes only its own variant names and plug-in file, and
writes only below package E's folder `run2/l1e_fc/` (headers of `R/kn_l1e_fc_task.R` and
`hpc/l1e_fc_submit.sh`). L2d may not write there (plan section 2). So a wrapper of L2d's own is
needed. Stage F's and package E's files are sourced or copied, never edited.

| New file | Content |
|---|---|
| `R/kn_l2d_fc_plugins.R` | registers one plug-in: `kn_e2_forecast_fit_plugin("karst")` of package E with the variant names `F-L2d-U2`, `F-L2d-U0`. Its `run` is package E's own function: the engine call is not rewritten |
| `R/kn_l2d_fc_task.R` | a marked copy of `R/kn_l1e_fc_task.R` (itself a marked copy of the runner). Changes only: the variant list, purpose and plug-in file; the fit root is given per array (`F-L2d-U2`: the stage-4 label; `F-L2d-U0`: package E's `run2` folder, read only); every write goes under `results_hpc/l2d/l2d_s4_<date>/` and the task stops otherwise; `KN_SUPERSEDE=1` is refused |
| `R/kn_l2d_fc_lib.R` | sources `R/kn_l1e_fc_lib.R` for its pure functions (identity (b) and (c), items R, D, S, the unit measures, D, Γ and their intervals, stage F's label). What that file binds to O-L1e's own pairs and members is written anew here from the forecast note sections 3, 6 and 7, and tested against the sourced function on synthetic records where both apply. The note of step 4.1 lists which is which |
| `R/kn_l2d_fc_make_tasks.R`, `R/kn_l2d_fc_units.R`, `R/kn_l2d_fc_score.R` | task tables (through the guard); one unit task per data set; presence check, item R and the tables |
| `R/tests/test_kn_l2d_fc.R`, `hpc/l2d_fc_*.sh` | tests on synthetic records with mutation tests; submit and job scripts after stage F's pattern |

The forecast tasks run in package E's environment for KARST forecasts (the image's alfakR `f93b2d2`
as the engine), which the main session names in the runner's brief. They load no library of stage M1.

### 5.3 Members, the pair, and the checks before any measure is read

Per data set d and arm a (`oracle`, `default`, or `both` at r1):

| Member | Record |
|---|---|
| `F-L2d-U2` | new: the forecast of the fit `d__fit__karst__a__L2d-U2` of the stage-4 label, at the arm's forecast rate |
| default | `K0` (`d__fc__karst__a__none`) when identity (a) holds for it, else `F-L2d-U0` |
| `T`, `N`, target | stored (package E), read only. "No change" needs no record |

**The pair** is (`F-L2d-U2`, default). Both fits use the default residual prior, and package E's
forecast is the baseline (plan section 10). alfak's forecasts are not read: they are another line's
question. The checks are those of the forecast note section 3, applied to this pair:

- **(a)** the default member is the forecast of the stored default fit (fit id and sha256 of the fit
  file now). Else `F-L2d-U0` is made.
- **(b)** forecast rate, engine settings, the 5 seeds, the engine build and the parent are equal in
  both members. A pair that fails is excluded and counted. One such pair in the main cell: stop.
- **(c)** the two maps hold the same karyotypes in the same order and the start is equal bit for bit.
  A KARST map's karyotypes follow the counts only (the forecast note, fact 3), so (c) should hold for
  every pair with two maps. A failing pair is counted and kept out of the main cell.
- **Item R.** The wrapper reproduces package E: `F-L2d-U0` against `K0` on 2 data sets in each of 35
  cells (5 groups × lit1, lit2, lit3 in two arms and r1 once), 70 runs, drawn by a seeded order among
  data sets whose `K0` run completed. Pass: `identical()` on the eleven fields of the forecast note
  3.4. One difference: **stop S-4b**.
- **Item D.** Two members of a data set with identical maps and rate have identical forecasts.
- **Item S.** The unit measures of `K0`, `N` and `T` equal package E's stored scores within the
  tolerances stage F uses. The stored values are compared, never used.

No noise floor is measured (stage F's item N). It has no counterpart here: `U2` changes the map
itself, and the `U2` fit and the stored fit share the `as_alfak` seed. The report states it as a limit.

### 5.4 Measures and cells

Unit: one data set, one arm, one horizon (11, 26, 70 days). The measures are E1's, unchanged, through
package E's own functions:

- **Log score per cell** against the true population (E1 2.1): the primary. Paired difference
  d = log score of `F-L2d-U2` − log score of the default member, in nat per cell. Higher is better.
- Beside: the Wasserstein distance to the target draw, the angle, the four "beats no change" wins,
  the ratio of forecast to observed distance moved, start share, coverage, and the rank correlation
  of the distance moved per horizon (E1 2.2 to 2.7).
- **Evaluable units** of a cell: the truth is valid at the horizon and `F-L2d-U2`, the default member
  and `T` all have status `ok` and a finite value. Lost units are counted by cause, not imputed.
- **D** = the median over bases of the per-base mean of d. **Γ** (the headroom) = the same for the
  log score of `T` minus that of the default member, on the same units. Intervals: the 2.5% and 97.5%
  points of 10,000 resamples of whole bases, one set of resamples for both (the forecast note 7.2).
  Fewer than 6 bases: not evaluable (E1 7). Seed key
  `L2F|boot|<pair>|<group set>|<arm>|<rate set>|<stratum>|<level>|<measure>`.

**Main cell:** `pool3`, oracle arm, lit1 to lit3, horizons pooled, log score. It is the cell of row U
(1,502 data sets and 4,506 units planned, by the arithmetic of 3.1).

### 5.5 Reading rule for the forecasts, fixed here

Row F. With m = 0.10 · Γ̂ (Γ̂ = Γ's estimate), where Γ's interval lies above 0:

| Word | Condition |
|---|---|
| cost | D below −m and the upper end of D's interval below 0 |
| help | D above +m and the lower end of D's interval above 0 |
| none | D's whole interval inside [−m, +m] |
| open | none of the three. Also every cell where Γ's interval does not lie above 0: no margin exists there |

Tested from the top:

| Row | Condition | Sentence |
|---|---|---|
| `fail` | among the main cell's units with a valid truth and an `ok` default member, more than 5% have no `ok` forecast under `U2` (failed fit, no map, a recorded forecast outcome, or missing) | "`U2` gives no forecast in x% of the cases where `U0` does. The forecast row is not read." |
| `open` (counts) | fewer than 6 bases | "Too little to tell." |
| `cost` | the word is cost | "`U2` costs in forecasts: the log score falls by D [lo, hi] nat per cell, which is x% of the headroom." |
| `help` | the word is help | "`U2` helps in forecasts on these simulations: D [lo, hi], x% of the headroom. The simulator holds no general direction, so this is a property of its landscapes." |
| `none` | the word is none | "No material difference in forecasts: the change is within one tenth of the headroom." |
| `open` | the word is open | "Too little to tell within the margin: D [lo, hi] nat per cell; its interval lies [below 0 / above 0 / across 0]; headroom [Γ, or: none measured]." |

- The margin is the one O-L1e fixed for its own forecasts (the forecast note 8.1 and 12: a judgement).
  It is reused so that the two lines use one scale. The pattern (a material size **and** a resolved
  sign for `cost` and `help`; the whole interval inside the margin for `none`) is stage 3's. It
  differs from stage F's own label, which calls any resolved difference `better` or `worse`. **Stage
  F's label is written beside every word**, with D / Γ and its interval, and never changes it.
- **Beside**, each with the same rule or with the sign words of 4.4: the default arm (`pool3`,
  lit1 to lit3: the fit and the engine both get 5e-5, which is what a user meets); r1; each group,
  the two backgrounds included; each horizon; each simulator; each rate; the other measures of 5.4;
  the position of `U0` and of `U2` between the neutral forecast (0) and the true-landscape forecast
  (1); the data sets outside the pilot. And map facts: per pair, the share of map values that differ
  and the largest difference inside and outside the fit's domain, so that the report can say where
  `U2` changed the map.
- Whether `none` can be reached is not known before the run: this line has not read stage F's
  widths. If D's interval is wider than the margin, the word is `open` and the sentence shows it.

**Limits the report repeats** (from the forecast note 8.3, as far as they apply): one engine, which
is not the generator of the ABM-Karst populations, so the true-landscape forecast is a ceiling in
name only; a forecast reads the map's karyotypes and values and the parent, nothing else; complete
cases; development data reused; many cells and no correction for multiplicity; the forecast is the
mean of 5 replicates.

### 5.6 Timing and arrays

1. **Timing unit = item R**: its 70 runs go first, as one array. They are estimated at 125 CPU-s per
   run (2.4 CPU-h), the planning assumption; the forecast note's own base is 115 CPU-s, longest task
   449 s, largest memory 1,039 MB. Memory tier 4G.
2. From their sacct use the estimate of the forecast arrays is written into
   `log/L2D_hpc_estimates.md` (tasks, tier, wall time, CPU-h) before they are submitted. The `U2`
   runs use the same engine on maps with the same karyotypes, so they are priced at item R's cost.
3. **Forecast arrays**, after step 4.11: `F-L2d-U2` (one run per `U2` fit, 4,576 rows; a failed fit
   or a fit without a map gives a recorded outcome, not a missing row), and `F-L2d-U0` where 5.1 asks
   for it. One run per task, one monitor per array, sacct after.
4. Then one unit task per data set, the table step, and the re-computation of the main cell's D, Γ,
   intervals, word and row by other code, from the unit and pair tables alone.

## 6. Steps of stage 4

| Step | Content | Model · effort |
|---|---|---|
| 4.1 | Note `design/D2d_STAGE4.md`: the route of 3.2 (from the plug-in's and the scripts' code); the task tables; the identity set of 3.4 with its seeded order; the carry-over and identity comparisons; the scorer's changes against stage 3's; rows U and L made exact; the wrapper of 5.2 file by file, with what is sourced and what is written anew; members, checks, cells and row F made exact; the tables and their columns; the timing plan. It may tighten sections 4.3 and 5.5, never loosen them. Reads: this amendment; the plug-in note; the forecast note; E1; the stage-3 code set and the stage F code; `design/RECORD_SPEC.md`; `design/D1_MEASURES.md` for the meaning of `rmse_d`. No result | Fable 5.2 · high |
| 4.2 | Review: can a row or a check be met or missed by construction; is every tolerance one that was fixed before; does any step read a result of O-L1e or write outside L2d's files; are the counts right. Fix round by the author; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| 4.3 | Code A, fits and their scoring: `R/kn_l2d_s4_tasks.R`, `R/kn_l2d_s4_checks.R`, `R/kn_l2d_s4_score.R` (a marked copy of the stage-3 scorer), `hpc/l2d_s4_*.sh` if 3.2 asks for them, and under route B `R/kn_l2d_form_plugins_Ver3.R`; tests | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| 4.4 | Code B, the forecast wrapper of 5.2, after 4.3 (never two code steps at once); tests | Sonnet 5.5 · high; tests Haiku 5.5 · low |
| 4.5 | Code audit of 4.3 and 4.4 before anything is synced: against the note; no existing file changed; the marked copies differ only where marked; guard and isolation; ids and seeds; nothing is written under package E's or O-L1e's folders; the engine call is package E's. Fix round; re-check | Opus 5.5 · high; re-check Sonnet 5.5 · medium |
| 4.6 | RED: add-only sync, dry run first. By sbatch: library hashes; counts of the frame per group, rate set and arm against 3.1; the stored records' hash table of 3.4; the task tables; the presence check of 5.1. Protocol hash file (this amendment, the note, the tables, the code) with a second check | Sonnet 5.5 · low; second check Haiku 5.5 · low |
| 4.7 | First fit array (3.5): estimate logged; identity and carry-over comparisons; timing table; sacct; estimate of the main array logged | Sonnet 5.5 · low |
| 4.8 | Main session reads 4.6 and 4.7. All pass: it writes `log/gate_l2d_s4_start.txt`. One fails: **stop S-4a** | main session |
| 4.9 | Main fit array, 3,960 rows; monitor; reruns at the next tier; sacct | Sonnet 5.5 · low |
| 4.10 | Item R and timing of the forecasts (70 runs; may run beside 4.9); sacct; estimate of the forecast arrays logged | Sonnet 5.5 · low |
| 4.11 | Main session reads item R, the presence counts and the fit array's health. Pass: go on. Item R differs, or more than 5% of the `U2` fits failed: **stop S-4b** | main session |
| 4.12 | Forecast arrays (5.6); sacct | Sonnet 5.5 · low |
| 4.13 | Scoring by sbatch: the units and the summary of the fits (section 4); the unit step and the table step of the forecasts (section 5); sacct | Sonnet 5.5 · low |
| 4.14 | Independent re-computation of sections 4 and 5 by other code | Sonnet 5.5 · medium |

Judged by: the frozen rules of 4.3 and 5.5, on the main cell only. Checked by: the review, the audit,
the identity set, the carry-over, item R, the scorer check, the re-computation, the protocol hash.

## 7. Stage 5: report and gate G-L2d-2

### 7.1 Steps

| Step | Content | Model · effort |
|---|---|---|
| 5.1 | Report `report/REP_L2d_stage4.md` (7.2). Number check against the tables by another agent; a fix round gives `_Ver2` | Opus 5.5 · high; check Sonnet 5.5 · medium |
| 5.2 | Gate note `log/G-L2d-2.md`, from the report only | main session |
| 5.3 | **Gate G-L2d-2**: Tao | Tao |

### 7.2 What the report holds

- The three cautions and a plain-words key to every code, before the outcome.
- **Outcome first:** rows U, L and F with their words, medians, intervals, counts and sentences; how
  each row was reached; the strict reading of row U beside.
- **Fits:** counts planned, run, failed, by group, rate set and arm; the checks of 3.4 with their
  tables; fit health; the fitted scales; compute used against the estimates.
- **Scoring:** everything "beside" of 4.4, each with its source file and column. Tao's point with the
  units at the reference apart.
- **Forecasts:** presence and how many `U0` forecasts were made anew; items R, D, S; row F and
  everything beside of 5.5; the map facts.
- **What drives each number** in the simulator and in the form (as the stage-3 report sections 3.1
  and 3.2), and whether the forecast difference follows the map change inside or outside the domain.
- **Limits:** the frame's condition on `U0`'s success; the rule fixed after the pilot, and the
  readings outside the pilot; S-3's ruling and the strict reading; the reference-only uncoupling; the
  accepted gradient control and the mode counts of stage 3; the forecast limits of 5.5; no noise
  floor; simulations with no general loss-gain asymmetry; development evidence, not confirmation.
- The re-computation's verdict with every reservation.

### 7.3 Gate G-L2d-2 (the trend form)

Tao decides:

- (a) the line's conclusion on the trend form: `U0` stays and the form question closes; or `U2` is
  kept as an optional form for a later implementation plan (the package is not changed in this line
  in either case);
- (b) whether a form that uncouples at **every** major is wanted. It would be a new form and would
  start again at a design note, not at stage 4;
- (c) whether a trend form is ever combined with an outcome of O-L1e. Plan section 10: this is asked
  only after both lines have passed their gates.

No row decides (a): rows U, L and F say what `U2` costs in the simulator. Tao's reason for `U2` is
biological. Whether rate and trend form are combined stays with G-L2d-2b (amendment 1, 4.7).

## 8. Order and concurrency with stage M1

Stage M1 is running. Its next steps are M1.10 (main session reads the gates), M1.11 (timing unit),
M1.12 (pilot arrays), M1.13 (scoring and re-computation), M1.14 (pilot report, Opus) and stop S-M1.
Rules (plan section 2; amendment 1 section 5): one Opus or Fable agent at high effort or above at a
time in this line; a Sonnet or Haiku agent may run beside it when the two write different new files;
code steps one after another, never two at once; arrays of the two stages may run on RED at the same
time, each with its own estimate, monitor and sacct line, under job names `kn2_l2d_s4_*`,
`kn2_l2d_fc_*` and stage M1's own.

| Slot | The one high-effort agent | Beside it |
|---|---|---|
| 1 | 4.1 note of stage 4 | M1.10, M1.11 timing unit |
| 2 | 4.2 review, fix round | M1.12 pilot arrays of stage M1 |
| 3 | none, or M1.14 if M1.13 is done | 4.3 code A, then 4.4 code B |
| 4 | 4.5 audit of stage-4 code, fix round | M1.13 scoring and re-computation |
| 5 | M1.14 pilot report of stage M1 (if not done in slot 3) | 4.6, 4.7, then 4.8, 4.9, 4.10 |
| 6 | S-M1 (Tao) | 4.11, 4.12, 4.13, 4.14 |
| 7 | 5.1 report of stage 4 | M1.16 core arrays, if Tao released them |
| 8 | G-L2d-2 (Tao) | |
| 9 | M1.17 report of stage M1, after M1.16 | |

Rule for a clash: when M1.14 and a high-effort step of stage 4 are ready at the same moment, the one
whose inputs were complete first runs; the other waits. Neither stage waits for a stop or a gate of
the other. A fix round of stage M1 that writes code takes the code slot before 4.3 or between 4.3 and
4.4, never beside them. Tao may ask for a strict sequence at approval.

## 9. Costs

### 9.1 Agent steps

| Stage | High-effort steps (Fable or Opus) | Sonnet steps | Haiku steps |
|---|---|---|---|
| 4 | 3: 4.1, 4.2, 4.5; fix rounds beside | about 11: two code steps, two re-checks, six runner steps, the re-computation | 3: two test runs, the second hash check |
| 5 | 1: 5.1 | 1: the number check | none |

### 9.2 HPC CPU-hours

| Item | Tasks | CPU-h | Basis |
|---|---|---|---|
| `U2` fits | 4,576 (first array 616 of them, main array 3,960) | 84.9 | measured: 0.0186 CPU-h (rounded) per `U2` fit in the pilot, post-fit work included; the 84.9 is the stage-3 report's own figure (its section 7). r1 and default-arm background rows assumed to cost the same |
| Identity set | 40 `L2d-U0` fits | 0.8 | measured cost per fit; **not in the gate note's price** |
| Scoring of the fits | units in parts, one summary | 4.4 | measured: 1.11 CPU-h for 1,152 new fits in stage 3, scaled |
| **Fits and scoring** | | **about 90** | gate note: 89 |
| Item R and forecast timing | 70 `F-L2d-U0` runs | 2.4 | **assumption**: 125 CPU-s per run (the forecast note gives 115 CPU-s as its base) |
| `U2` forecasts | 4,576 runs | 158.9 | assumption, 125 CPU-s; replaced by item R's sacct before the arrays (146.2 at 115 CPU-s) |
| Forecast scoring | 2,828 unit tasks, tables, re-computation | under 20 | **assumption**: the forecast note's bound of 15 CPU-h for 2,340 unit tasks, scaled; not a measurement. **Not in the gate note's price** |
| **Expected total** | | **about 271** | gate note: 248 |
| `U0` forecasts beyond item R | 0 expected; at most 4,506 | 0 expected; at most 156.5 | only where `K0` is absent or fails identity (a) (5.1); approved as "about 159" |
| **Upper total** | | **about 428** | gate note: 248 + 159 = 407 |

No CPU cap applies. Every estimate is logged before its submission and the sacct use after. An
estimate exceeded by more than half is a standing stop.

**Disk.** Fit records with their kept fit objects: about 0.81 GB for 4,576 `U2` records, at most
3.3 GB (stage-3 report section 7). The size of a forecast record is measured on item R and the space
of all forecast records is written before the arrays. Everything stays on RED. The Mac mirrors
summaries only, under 20 MB per label.

## 10. Numbers this amendment fixes or uses, and their kind of evidence

| Number | Value | Kind |
|---|---|---|
| Tolerances of rows U and L | 0.05 without data, 0.02 with data | amendment 1's choice, fixed before the pilot; reused |
| Row `fail`; row `open` (counts) of rows U and L | more than 5%; fewer than 10 bases or 200 one-sided units | amendment 1's choice; reused |
| Margin of row F | 0.10 of the headroom Γ̂ | judgement of O-L1e's plan (the forecast note 12); reused |
| Smallest numbers of row F | 6 bases | mathematics (E1 section 7) |
| Tao's point: "too little" | fewer than 100 units or 5 bases | amendment 1's choice; reused |
| Identity set | 40 rows: 20 at r1, 20 on the backgrounds, none from the pilot | this amendment's choice |
| Carry-over tolerance on another kind of node | 1e-8 | amendment 1's rebuild tolerance; reused |
| Scorer check against stage 3 | 1e-10 | the agreement stage 3's re-computation reached |
| Item R set | 70 = 2 × 35 cells | this amendment's choice, after the forecast note 3.4 (2 per cell) |
| Told to Tao: data sets of a group without references | more than 10% | this amendment's choice (information only) |
| Share of failed fits that stops the stage | more than 5% in the first array, or before the forecasts | this amendment's choice, the bound of row `fail` |
| Frame | 2,828 = 895 + 669 + 658 + 293 + 313; 693, 565, 490, 1,080; 142 dropped | simulation (stage 1 report section 7; stage-3 report section 7) |
| Fits | 4,576 = 2 × 1,748 + 1,080; 576 fitted in stage 3; first array 656 = 576 + 40 + 40; main array 3,960 = 4,576 − 616 | arithmetic |
| Main cell | 1,502 data sets; 4,506 forecast units | arithmetic, to be counted in step 4.6 |
| Cost per fit | 0.0189 CPU-h (both forms), 0.0186 (`U2`) | HPC record (stage-3 report section 7) |
| Cost per forecast run | 125 CPU-s (planning); 115 CPU-s, 449 s longest, 1,039 MB | assumption (amendment 1); HPC record of package E as the forecast note cites it |
| Stage 3: Cu, Ci of `U2` | 1.025 [1.007, 1.039]; 1.016 [0.9999, 1.024] | simulation (gate note) |
| Stage 3: half-width of Cu's stand-in on all data sets; realised at 16 per base | 0.0162; 0.0164 | simulation (stage-3 report 4.3) |
| Stage 3: event units | 5,488 in 701 data sets; 863 with the mark at the informed side alone | simulation (stage-3 report 2.1) |
| Stage 3: modes | 2 of 15 (`U0`), 1 of 15 (`U2`) | simulation (stage-3 report 4.1) |

## 11. Files this amendment will create

`briefs/L2D_4.*.md`, `briefs/L2D_5.*.md`, `log/L2D_4.*.md`, `log/L2D_5.*.md`; `design/D2d_STAGE4.md`;
`R/kn_l2d_s4_tasks.R`, `R/kn_l2d_s4_checks.R`, `R/kn_l2d_s4_score.R`, `R/kn_l2d_s4_recompute.R`,
`R/kn_l2d_fc_lib.R`, `R/kn_l2d_fc_plugins.R`, `R/kn_l2d_fc_task.R`, `R/kn_l2d_fc_make_tasks.R`,
`R/kn_l2d_fc_units.R`, `R/kn_l2d_fc_score.R`, `R/tests/test_kn_l2d_s4.R`, `R/tests/test_kn_l2d_fc.R`;
`hpc/l2d_fc_*.sh`; only if section 3.2 asks for them: `hpc/l2d_s4_*.sh`,
`R/kn_l2d_form_plugins_Ver3.R`; `log/gate_l2d_s4_start.txt`; `results_hpc/l2d/l2d_s4_<date>/` (fits,
forecasts, units, tables, protocol hash file; summaries mirrored); `report/REP_L2d_stage4.md`; gate
note `log/G-L2d-2.md`. New rows in `isolation/LEDGER_L2d.tsv` (one per number of section 10), entries
in `log/L2D_MAIN.md`, `log/L2D_hpc_estimates.md`, `log/L2D_hpc_actual.md`. Slurm job names begin with
`kn2_l2d_`. A later version of any file is a new file (`_Ver2`, `_r2`). No existing file is edited.

## 12. Stops, and what Tao is asked

**Stops.**

| Stop | When | What Tao decides |
|---|---|---|
| Approval | before step 4.1 | this file by its sha256; Q1 to Q6 below (a default stands unless he changes it) |
| **S-4a** | step 4.8, only if a start check fails: the library hash; more than one build among the stored fits; the identity set; the carry-over; no route of 3.2 without a change of the library; more than 5% failed fits in the first array | how to go on, with the failing rows listed |
| **S-4b** | step 4.11, only if item R differs, a pair of the main cell fails check (b), or more than 5% of the `U2` fits failed | how to go on |
| **G-L2d-2** | after step 5.2 | section 7.3 |

Standing stops of plan section 11 apply: a forbidden read; a guard or isolation failure; a start
check answered yes; a hash that differs; a frozen definition that would have to change; an estimate
exceeded by more than half; free disk below 300 MiB. At a stop: an entry in `log/L2D_MAIN.md`, one
phone push as `RELAY.md` section 3 says, the same in chat, then wait. Outcome rows are not stops:
`fail`, `cost`, `help`, `none` and `open` all go to the report.

**Open questions, each with a proposed default.**

| # | Question | Proposed default | Why |
|---|---|---|---|
| Q1 | Does S-3's ruling ("no material difference" judged where there is no data) hold in stage 4? | Yes, unchanged; the strict reading is reported beside in every table | it is the rule Tao approved last; a change now would be made after the pilot's value was seen; a material cost at sides with data still gives row `cost` (section 4.5) |
| Q2 | Do package D's measures get a row of their own (row L, on the error ratio at karyotypes with and without data, tolerances 0.02 and 0.05)? | Yes, beside row U, not combined with it | plan section 10 scores stage 4 with them; the two tolerances are the ones already fixed, used by the same analogy (with data, without data). The alternative: they stay beside as in stage 3 |
| Q3 | Is the forecast row read with the margin of one tenth of the headroom and stage 3's pattern (size and sign for `cost` and `help`)? | Yes; stage F's own label beside | one scale with O-L1e's forecasts; one pattern for all three rows. The alternative: stage F's label as it is, where any resolved difference is `worse` or `better` |
| Q4 | Which arm is the main cell of the forecast row? | The oracle arm, as in stage 1 and stage 3; the default arm (what a user meets) is a full row beside | the main cell was fixed before the pilot; in the pilot the default arm read `none` on every ratio, so moving the main cell there now would be a choice made with a result in view |
| Q5 | Is `U2` also fitted on the 142 data sets where the default fit failed (284 fits, about 5.3 CPU-h, fit health only: they have no comparator, no units and no paired forecast)? | No | Tao approved 4,576 fits; these rows can only say whether `U2` runs where `U0` did not. It would close limit 1 of the stage-3 report in part; Tao may add it |
| Q6 | Does G-L2d-2 wait for S-M1 or G-L2d-2b? | No | the two stages are independent (amendment 1 section 5); the combination of rate and form stays with G-L2d-2b |

Not asked of Tao (technical, each with a default in the text): the route of section 3.2; reuse of
stage 3's submit scripts; which functions of stage F's library are sourced (step 4.1).
