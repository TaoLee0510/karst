# Driver-chromosome landscapes: KARST when a few chromosomes have large one-step effects

**Version 2**, written 2026-12-04 16:17 for Tao's confirmation. It replaces
`PLAN.md` (draft 2, 16:10), which is kept unchanged. Not approved yet.
Nothing has been run.

## 0. Tao's decisions on draft 2 (2026-12-04, about 16:12)

- **Main session:** Opus 5.5, reasoning effort high. It writes the briefs,
  starts the subagents and talks to Tao.
- **Gate reviews:** Opus 5.5, effort xhigh.
- **Resource reports:** Haiku 5.5, effort high.
- **D1 (timing): both.** (a) The driver term is switched on at the first
  time point. (b) The driver term is on from the founder, and the data are
  sampled early.
- **D4: alfak is fitted in step 1.**
- **Everything else as recommended:** arms A1–A6 (D2); code in this folder
  (D3); the models and efforts of draft 2 where not overridden above (D5);
  packages run by subagents that the main session starts (D6).

Changes made to draft 2 because of these decisions are listed in
section 12.

## 1. Question

KARST's landscape prior gives every chromosome the same small scale for the
effect of one copy more or less. What happens when one to three chromosomes
have a large effect (up to a doubling of the division rate for one extra
copy) and the others have small ones?

1. Does the default KARST fit underestimate the large effect?
2. If it does, is the cause the prior (it can be changed) or the data (they
   cannot identify the effect, and no prior helps)?
3. Does a large effect on one chromosome make the estimates for the other
   chromosomes worse?
4. How does alfak do on the same data? This is a reference only and does
   not enter the verdict.

Step 1 answers these. Step 2 (changing the prior) is only outlined here and
needs a separate confirmation.

## 2. What "patch study" means here

- Everything of this study lives in this folder
  (`dev/driver_landscape_20261204_1610/`): plans, briefs, code, builds,
  local results, logs and reports.
- No existing file of karst is edited: not `R/`, `src/`, `benchmark/`
  (including `benchmark/benchmark_rc/`), `validation/`, `doc/`, `patch/`,
  nor any other study folder. Existing code is read or sourced; a changed
  rule is written again in this folder.
- A change to model code exists only as a patch file in `patches/`. It is
  applied to an exported copy of the package (`git archive db9893c1`) and
  installed into this folder's own library. The installed karst of the
  machine and the HPC clone are not touched.
- No commits, no pushes.
- HPC results go to
  `/share/lab_crd/taoli/Project/karst_dev/driver_landscape_20261204_1610/`,
  outside the karst clone. The clone, benchmark_rc and earlier results are
  read only.
- Fixed by earlier decisions and not reopened here: β = 5e-5 (not
  estimated), no cohort fits, no RMF landscapes, input karyotypes taken as
  correct.

## 3. Facts checked in the code (2026-12-04, db9893c)

- **Trend.** The log birth rate of a karyotype is a trend plus an
  independent residual. The trend has, for each chromosome, a dosage
  coefficient and a curvature coefficient, plus a term in the distance to
  the nearest major karyotype (`R/sparse-joint.R`, `sparse_joint_design()`).
- **Shared scales.** All dosage coefficients share one normal prior
  N(0, σ_d²), all curvature coefficients N(0, σ_c²), all residuals
  N(0, σ_r²) (`src/sparse_joint_model.h`, lines 71–81). The model does not
  use the identity of a chromosome.
- **Scale prior and box.** log σ ~ N(log 0.01, 1.5²); the fitted scales are
  kept in [1e-4, 0.5] (`sparse_joint_optimise_scales()`).
- **Unused group.** The model has a fourth coefficient group
  ("interaction") with its own scale. No coefficient is in it, and its scale
  is fixed (`sparse_joint_problem()`: `free_scale <- c(TRUE, TRUE, FALSE,
  TRUE)`). Step 1 uses this group for the "driver known" fit.
- **Benchmark simulator.** `benchmark/sparse_two_timepoint/abm.cpp`:
  - in a step of 0.1 day a cell divides with probability fitness × 0.1;
  - a copy missegregates with probability β;
  - daughters with a copy number outside [1, 8] die;
  - the population is thinned above 2e6 cells.

  Populations divide about 0.9 times per day (comment in `config.R`).
- **Restart with a changed landscape.** `generate.R` already restarts the
  simulation from the day-1440 population on changed centroids (the "shift"
  scenarios). Timing (a) restarts the same way with a driver term.
- **alfak in the own benchmark** (`benchmark/benchmark_rc`, read only):
  - build: alfak-dev, alfakR f93b2d2 in the rc image;
  - acceptance reference: `alfak_minobs20`, with nboot 45, n0 5e4, nb 2e6,
    `nn_prior = "empirical"`, run at 16G;
  - seeds: from `Code/common/repro.R` (`rc_task_init()`,
    `rc_set_seed()`), keyed by what the fit is.
- **All truth landscapes so far are isotropic.** Fitness is a sum of sine
  waves of the Euclidean distance to random centroids (`landscape.R`), so
  every chromosome plays the same role. A landscape with a few strong
  chromosomes has never been tested.

## 4. The driver landscape

### 4.1 Definition

    f(k) = f_GRF(k) × exp( Σ_{c ∈ D} s × h(u_c(k)) ),   u_c(k) = d_c (k_c − r_c)

- `f_GRF`: the benchmark's landscape, unchanged (10 waves, the benchmark's
  wavelength classes and generator). It is the background.
- `D`: the driver chromosomes of the landscape, 1 or 3 of the 22.
- `r_c`: the reference copy number of chromosome c (section 4.2; it depends
  on the timing).
- `d_c`: the favoured direction, +1 (gain) or −1 (loss).
- `u_c(k)`: how many copies karyotype k is away from the reference in the
  favoured direction. `u_c ≥ 1` is the **favoured state** of chromosome c;
  the step from `u_c = 0` to `u_c = 1` is the **favoured step**.
- `s = log m`: the log effect of the favoured step; m is 1.1, 1.3 or 2.
- `h`: the shape.
  - **Step** (main): h(u) = 1 if u ≥ 1, else 0. The first copy in the
    favoured direction gives the whole effect; further copies add nothing.
  - **Linear** (control): h(u) = u. Every copy multiplies again, in both
    directions. This is exactly the form of KARST's dosage term.
- A karyotype with f_GRF ≤ 0 keeps f ≤ 0 and does not divide, as in the
  benchmark.

### 4.2 Two timings

A large effect is short-lived in the data. With about 0.9 divisions per day,
a clone in the favoured state rises from 0.1% to 50% in about:

- 9 days at ×2;
- 28 days at ×1.3;
- 84 days at ×1.1.

These are estimates; step 0 measures them. If the effect acted unchanged
for years, the sweep would be over long before any sample. Both timings
therefore sample during the sweep.

**Timing (a), switched on at the first time point** (like a treatment that
starts then):

- The population grows on the background alone to day 1440, the
  benchmark's first time point.
- `r_c` is the cell-weighted modal copy number of chromosome c at day 1440
  (ties: the lower one).
- The driver term is switched on at day 1440, and the run restarts from the
  day-1440 population.
- Every arm of a landscape has the same population at the first time point,
  so arms and controls are compared in strict pairs.

**Timing (b), on from the founder and sampled early** (like a cell line
whose advantage has been there all along):

- The run starts from the diploid founder with the driver term already on.
- `r_c = 2`, the founder's copy number.
- The first time point is placed early, when the favoured state of c1 first
  reaches 1% (section 5.3).
- The population is young and has little diversity.
- Driver arm and control share the landscape, founder, seed and sampling
  days. Their populations differ from day 0, because the driver acts from
  the start, so pairs are looser than in (a).

### 4.3 Considered and not used

- **Anisotropic GRF** (a shorter wavelength along driver chromosomes): large
  steps, but their sign changes with the background. It cannot give
  "gaining this chromosome always helps".
- **Single-peak models** (Fisher's geometric model with weights): one
  summit, which Tao has ruled out for karyotype landscapes.
- **RMF:** ruled out on 2026-11-20.

## 5. Data design

### 5.1 Landscapes

- **New landscapes.** 15 landscapes, 3 per wavelength class (0.4, 0.8, 1.2,
  1.6, 0.2), ids `drv_L01`–`drv_L15`, landscape seeds 93001–93015.
  - They do not overlap the benchmark's development seeds (71001–71015) or
    held-out seeds (82001–82500).
  - No benchmark data set is read.
  - Seeds 94001 onward are reserved for the confirmation of step 2 and are
    not generated in step 1.
- **Benchmark settings** (`config.R`): 22 chromosomes, 5e4 starting cells,
  limit 2e6, thinning 0.01, copy numbers 1–8, β = 5e-5, step 0.1 day.
- **Simulation seeds** come from the SHA-256 of a key that names the
  landscape, timing, arm and run. Keys hold no absolute path.

### 5.2 Drivers and arms

Per landscape, drawn once with a seed derived from the landscape id and used
by both timings:

1. a random order of the 22 chromosomes;
2. a direction for each chromosome, +1 or −1 with probability 1/2.

Then, per timing:

- c1, c2, c3 are the first three chromosomes in that order that are valid.
- A chromosome is valid when its favoured state lies inside [1, 8]. If it
  does not, the direction is flipped.
- In timing (a), the chromosome must also have less than 10% of the cells
  in its favoured state at day 1440. If it does not, the direction is
  flipped; if it still does not, the chromosome is skipped.

Arms with one driver use c1; arms with three use c1, c2, c3.

| Arm | Shape | Drivers | Effect m |
|---|---|---|---|
| A0 | none (control) | 0 | 1 |
| A1 | step | 1 | 1.1 |
| A2 | step | 1 | 1.3 |
| A3 | step | 1 | 2 |
| A4 | step | 3 | 1.1 |
| A5 | step | 3 | 1.3 |
| A6 | linear | 1 | 1.1 |

- ×2 is run with one driver only: three doublings at once would give an
  8-fold division rate.
- The linear shape is run at ×1.1 only: with a larger effect the population
  runs to the copy-number limit.
- Step 0 also measures the background's own one-step differences in each
  landscape, so that each effect can be read as a multiple of them.

### 5.3 Time points

1. **Trace run.** Each driver arm is run while the fraction of cells in each
   driver's favoured state is recorded daily, together with the number of
   cells, the mean fitness and the largest division probability.
   - (a): from the day-1440 population for 300 days.
   - (b): from the founder for 600 days.
2. **First time point.**
   - (a): day 1440.
   - (b): t0, the first day on which the favoured-state fraction of c1
     reaches 1%.
3. **Sweep days.** T15, T50 and T85 are the first days on which the
   favoured-state fraction of c1 reaches 15%, 50% and 85%. Tfin is the first
   time point plus twice the time from it to T50. Equal days are moved one
   day apart.
4. **Second time points.** One data set for each T in {T15, T50, T85,
   Tfin}. The population at the first time point plus twice the interval to
   T is stored as the truth for the forecast.
5. **Snapshot run.** The arm is run again with the same seed, storing the
   full populations at those days only. The simulator is deterministic for a
   seed, so this is the same trajectory (checked in step 0).
6. **No sweep.** If c1 does not reach 50% within the trace, the arm gets no
   data sets in that landscape and timing. Such arms are counted in the
   report.
7. **Controls.** A0 is run once per landscape and timing:
   - (a): restarted from day 1440;
   - (b): started from the founder.

   It is stored at every day used by an arm of that landscape and timing.
   Each driver data set so has a control with the same landscape, timing,
   days and depth.

### 5.4 Cells sampled

- **Main depth:** 500 cells at the first time point and 700 at the second
  (the benchmark's "typical" depths), at all four second time points.
- **Sparse depth:** 100 and 100 cells, at T50 only.
- **Sample at the first time point:**
  - (a): drawn once per landscape and depth, shared by all arms, intervals
    and controls of the landscape;
  - (b): drawn once per arm, depth and its t0, and the same draw is used for
    the paired control at that day.
- **Format.** A data set has the benchmark's format (`counts`, `interval`,
  `beta`, `truth`) plus the driver specification and the scored karyotypes
  (section 7). The benchmark's fit wrappers and scorer therefore run on it
  unchanged.

### 5.5 Size

- Per landscape and timing: 6 driver arms × 4 time points + 6 sparse = 30
  driver data sets, and at most 30 control data sets.
- In all (15 landscapes × 2 timings): 900 driver and at most 900 control
  data sets, at most 1,800.

## 6. Methods fitted

| Fit | Build | On | What it is |
|---|---|---|---|
| KARST default | `lib_base` (db9893c, unchanged) | all data sets | the benchmark's `karst_sparse_joint_balance`: `fit_sparse_joint(counts, dt, beta = 5e-5, birth_rate = 1, min_cn = 1, max_cn = 8, initial_state = "balance")` |
| KARST driver known | `lib_known` (db9893c + `patches/driver_known.patch`) | driver data sets | the same call; the dosage and curvature coefficients of the arm's driver chromosomes are moved to the unused coefficient group, whose scale is fixed at 1 |
| alfak | the rc image's alfakR f93b2d2 (alfak-dev) | all data sets | the own benchmark's acceptance reference `alfak_minobs20` (minobs 20, nboot 45, n0 5e4, nb 2e6, `nn_prior = "empirical"`), through the benchmark's alfak wrapper, seeded with benchmark_rc's `repro.R` |

- **"Driver known" is a ceiling, not a method.** It is told which
  chromosomes are drivers and puts almost no shrinkage on them (prior sd 1
  on the log scale; a doubling is 0.69). Nobody knows the drivers in real
  data.
- **The two KARST fits separate the causes.** Default against "driver
  known" measures what the shared small scale costs. "Driver known" against
  the truth measures what the data cannot identify.
- **alfak** is fitted on exactly the same data and scored on exactly the
  same karyotypes. A failed alfak fit (for example, too few karyotypes seen
  at least 20 times, which is likely at the sparse depth) is recorded as
  failed and counted, as in the benchmark.
- **Size:** at most 1,800 (KARST default) + 900 (driver known) + 1,800
  (alfak) = 4,500 fits.

### The patch (`patches/driver_known.patch`, R code only, no C++)

- An option names the driver chromosomes. When it is set:
  - `sparse_joint_design()` gives group 3 to their dosage and curvature
    columns;
  - `sparse_joint_problem()` sets the fixed scale of group 3 to 1.
- It applies to the two-time-point template only. Any other template stops
  with an error when the option is set.
- Every use of the coefficient groups, the scale names and `free_scale` in
  `R/` and `src/` is read and listed in `log/W1.1.md`.

**Gates of the patch:**

- **I1.** With the option unset, `lib_known` gives the same fits as
  `lib_base` on the pilot data sets (every number within abs 1e-10 or rel
  1e-8).
- **I2.** With the option set, at the same parameter vector, the model's
  objective in `lib_known` minus that in `lib_base` equals the difference of
  the prior terms of the moved coefficients, computed by hand, within 1e-8.
  This shows that nothing else changed.

## 7. Metrics

**Truth and prediction.**

- Truth is the benchmark's effective growth rate under the arm's landscape,
  `log1p(max(f, 0) × 0.1) / 0.1`.
- The prediction is the method's fitness for each scored karyotype:
  - KARST: `relative_fitness` from `predict()`;
  - alfak: the fitness of the benchmark's alfak wrapper (fitted values,
    then kriging).
- Both are centred by the benchmark's scorer, as in the benchmark.

**Scored karyotypes**, fixed per data set before any fit:

- the benchmark's set (`stt_scoring_nodes()`: observed karyotypes, up to
  2,000 one-step and 2,000 two-step neighbours);
- every partner of an observed karyotype across a favoured step, flagged and
  used for M1 and M3 only.

In control data sets the same partners are added for the chromosomes
c1–c3.

**Edge table.** One row for every pair of scored karyotypes one copy apart
with at least one observed end. The columns are:

- the chromosome;
- whether it is a favoured step;
- whether both ends are observed;
- the true difference Δr;
- the predicted difference Δp of each method.

**Metrics.**

- **M1, recovery of the favoured step.**
  - Over the favoured-step edges of a data set: M1 = Σ Δp Δr / Σ Δr². 1 is
    exact; 0 means no effect was estimated.
  - Reported for all edges (M1_all), for edges with both ends observed
    (M1_obs) and for edges from an observed to an unobserved karyotype
    (M1_unobs).
  - At least 5 edges, else missing.
  - Computed for all three methods.
- **M2, accuracy against the paired control.**
  - The benchmark's scores at distances 0, 1 and 2: RMSE, RMSE relative to
    predicting zero, Spearman, edge RMSE, edge sign accuracy and 95%
    coverage (coverage for KARST only).
  - Each is taken as the driver data set minus its control.
  - Within driver data sets, also for karyotypes in a favoured state and
    for the others.
- **M3, where the effect was credited** (KARST only).
  - For favoured-step edges with both ends in the fitted domain, Δp is split
    into the part from the trend and the part from the residuals. Each part
    is expressed like M1, and the two add up to M1.
  - Recorded for each KARST fit:
    - the scales;
    - the drivers' dosage and curvature coefficients with their standard
      errors;
    - the rank of the driver's dosage coefficient among the 22;
    - the convergence record.
- **M4, cost for the other chromosomes.**
  - Edge RMSE relative to zero and the Spearman correlation at distance 1,
    on edges of non-driver chromosomes and karyotypes in the reference
    state.
  - Compared as driver data set minus control, and as "driver known" minus
    default.
- **M5, forecast (secondary, not part of the verdict).**
  - Starting from the sample at the second time point, a deterministic
    expected-value engine runs to the forecast day on the observed
    karyotypes and their one- and two-step neighbours.
  - The engine follows `patch/forecast_rate/R/engine.R`, rewritten for the
    benchmark simulator's rules (copy numbers 1–8, growth 1 + f × 0.1 per
    step).
  - Rates: each of the three fits, the truth, and equal rates.
  - Scores against the true population: W1, the angle of the centroid
    change, and the error of the favoured-state fraction.
  - The truth arm shows how good the engine itself is.

**Visibility.** For each data set and driver chromosome, the true
favoured-state fraction at the second time point gives a class:

- not yet: below 5%;
- visible: 5–95%;
- finished: above 95%.

The fraction at the first time point is recorded too.

**Unit and uncertainty.**

- The landscape is the independent unit (15 per timing).
- A cell's statistic is the median over landscapes, with a 95% interval
  from 10,000 bootstrap resamples of landscapes (fixed seed).
- Differences between methods are paired within data set, then summarised
  per landscape.
- The report shows each landscape's value beside the pooled one.

## 8. Decision rules (fixed before any result)

**Primary cells.** For each timing (a, b) and each effect (×1.1, ×1.3, ×2),
two tests, twelve in all:

- **P-A:** arms A1–A3, main depth. Per landscape, the mean M1 over T15, T50
  and T85, using data sets in the visible class only.
- **P-B:** arms A1–A3, sparse depth, T50.

A test needs at least 10 landscapes with a value; otherwise it is "not
enough data".

**Classes** (KARST fits only):

| Class | Condition |
|---|---|
| shrinkage deficit | median M1_all(default) < 0.70 with interval below 1, and median M1_all(driver known) ≥ 0.85, and the paired difference (driver known − default) has an interval above 0 |
| credited to residuals | median M1_obs(default) ≥ 0.85 and median M1_unobs(default) < 0.70 with interval below 1 |
| not identifiable | median M1_all < 0.70 with interval below 1 for both KARST fits |
| no deficit | median M1_all(default) ≥ 0.85 and median M1_unobs(default) ≥ 0.85 |
| intermediate | none of the above |

**Verdict:**

- **Propose step 2** if at least one test is "shrinkage deficit" or
  "credited to residuals". The report says in which timing; a deficit in
  one timing only is stated as such.
- **Close the line** if all twelve tests are "no deficit".
- **Otherwise** report without a proposal; Tao decides.

**Reported beside the verdict, not changing it:**

- the arms A4–A6, the finished time point, M2, M4 and M5;
- alfak on M1, M2, M4 and M5, as paired differences to KARST default with
  landscape-bootstrap intervals, and alfak's failure count.

No threshold is changed after results are seen. Anything examined beyond
this section is labelled exploratory.

**Stop rules.** In each of these cases: stop, report, wait.

- A check of step 0 fails.
- Gate I1 or I2 fails.
- More than 10% of the KARST fits of a primary cell fail or do not
  converge. alfak failures do not stop the study; they are reported.

## 9. Executors

### 9.1 Roles

| Role | Model | Effort | Does |
|---|---|---|---|
| Main session | Opus 5.5 | high | Writes the briefs, starts each package as a subagent, reads the logs and check outputs, keeps the log in section 13, talks to Tao. Writes no study code. |
| Gate reviewer | Opus 5.5 | xhigh | One subagent per gate (G0, G1a, G1; G2a, G2 in step 2). Reads the code, the check outputs and the logs, not the authors' summaries; writes `log/G<id>.md` with pass or fail for each criterion and the evidence. |
| Resource reporter | Haiku 5.5 | high | One subagent per resource report. Runs `R/dl_resources.R` and writes `report/RESOURCES_<id>.md` from its output: task counts, memory, time limit, CPU-hours, disk, expected end time against the maintenance, monitors. It computes no number by hand. |
| Package authors and auditors | as in 9.4–9.6 | as in 9.4–9.6 | One subagent per work package. |

**How a subagent is started:**

- with the Agent tool, `model` = `opus`, `fable`, `sonnet` or `haiku`, and
  `effort` as in the tables. Tao's instruction is what allows the effort to
  be set.
- Each subagent writes the model id it runs on into its log. If the id is
  not the planned model (Opus 5.5, Fable 5.2, Sonnet 5.5, Haiku 5.5), the
  main session stops and tells Tao.

Tao sets the main session itself (`/model opus`, effort high).

### 9.2 Principles of the assignment

1. **Changing or interpreting the statistical model** (the patch, the design
   of step 2): Fable 5.2, high or xhigh. An error here changes the
   conclusion and may not show in any test.
2. **Statistical code whose silent error changes the conclusion** (metrics,
   independent audits, the report draft): Opus 5.5 or Fable 5.2, high.
3. **Well-specified code with executable acceptance checks** (simulator
   copy, generator, task runner, HPC scripts, figures): Sonnet 5.5, medium
   or high.
4. **Scripted or read-only operations** (setup, job status, fetching):
   Sonnet 5.5 low, or Haiku 5.5 low.
5. **Gates and resource reports:** as Tao set them (9.1).
6. **The author and the auditor of a package are never the same model.**
   Where an audit was the main session's in draft 2 and the main session is
   now the author's model, the audit goes to a Fable 5.2 subagent.
7. **Escalation.** A package that fails its acceptance checks twice goes up
   one level (the model first, then the effort). Each escalation is logged.

The assignment is a judgment of difficulty and of the cost of an error, not
a measurement.

### 9.3 Handover

- **Brief.** Each package gets a written brief, `briefs/W<id>.md`: goal,
  inputs, files to write, acceptance checks, and the rules of sections 2
  and 10.
- **Log.** Each package returns `log/W<id>.md`: the model id, what was
  done, the output of every check, deviations from the brief.
- **Order of work.** Packages without a dependency between them run at the
  same time (at most 2 heavy local workers in all, section 10).
- **Gates.** At a gate the reviewer works from the code and the check
  outputs. The main session relays the reviewer's result to Tao in chat,
  with the path of `log/G<id>.md`.

### 9.4 Step 0: generator and feasibility

| Id | Package | Output and acceptance | Model | Effort | Checked by |
|---|---|---|---|---|---|
| W0.1 | Folder tree; export db9893c; install `lib_base`; record the build | `log/build.md`; a smoke fit runs | Sonnet 5.5 | low | main session |
| W0.2 | Driver simulator `src/abm_driver.cpp` (the benchmark's `abm.cpp` plus the driver term and the daily trace); `R/dl_landscape.R` (driver draw, fitness, true rate); `R/dl_generate.R` (trajectories of both timings, trace run, snapshot run, sampling, data set with scored karyotypes); `R/dl_design.R` (design table, seeds from SHA-256 of task keys) | code, and checks C1–C7 passing | Sonnet 5.5 | high | W0.3 |
| W0.3 | Independent audit of W0.2 against sections 4 and 5. The auditor gets the code and this plan, not the author's summary | `log/audit_step0.md`; every finding fixed or answered | Opus 5.5 | high | G0 |
| W0.4 | Measurements: 15 trajectories to day 1440; trace runs of all arms in both timings; first and second time points; the background's one-step differences; the design table | `results/step0/`, sweep curves (PDF + PNG), design table | Sonnet 5.5 | medium | main session, then G0 |
| W0.5 | Pilot: 8 data sets (timings a and b; wavelengths 0.4 and 1.6; arms A0 and A3 at T50), each fitted with KARST default and alfak; time, peak memory, states, convergence, alfak status | `report/PILOT.md` | Sonnet 5.5 | low | main session, then G0 |
| G0 | Gate review of step 0: checks C1–C7, the audit closed, the stop rule below, the pilot's numbers | `log/G0.md` | Opus 5.5 | xhigh | main session relays to Tao |

**Checks of W0.2:**

- **C1.** With no driver, `abm_driver.cpp` returns exactly the counts of the
  benchmark's `abm.cpp` (3 landscapes × 2 seeds, every recorded day).
- **C2.** The R fitness function equals the simulator's fitness on 10,000
  random karyotypes (abs ≤ 1e-12).
- **C3.** Step shape: the favoured step multiplies fitness by exactly m,
  further steps by 1. Linear shape: every step by m or 1/m.
- **C4.** Timing (a): all arms of a landscape share the identical
  population and sample at the first time point.
- **C5.** The largest division probability is below 1 in every run.
- **C6.** The snapshot run reproduces the trace run day by day; a repeated
  data set is identical.
- **C7.** Timing (b): a driver arm with m = 1 reproduces its control
  exactly; driver arm and control share the founder, seed and sample at t0.

**G0 stops the study** if:

- a check fails; or
- in either timing, at ×1.3 or ×2, the favoured state of c1 fails to reach
  50% within the trace in more than 5 of the 15 landscapes.

If G0 passes, the main session posts a short summary in chat and goes on to
step 1 without waiting.

**Where step 0 runs:** locally, at most 2 workers. If the first trajectory
takes more than 20 minutes, W0.4 moves to the HPC. That needs a resource
report (R0, Haiku 5.5 high) and Tao's go-ahead first.

### 9.5 Step 1: diagnosis of KARST, with alfak as reference

W1.1, W1.2 and W1.3 are independent and may run at the same time.

| Id | Package | Output and acceptance | Model | Effort | Checked by |
|---|---|---|---|---|---|
| W1.1 | `patches/driver_known.patch`; `lib_known`; the list of every code path that uses the groups or scales; gates I1 and I2 | patch, `log/W1.1.md`, I1 and I2 passing | Fable 5.2 | xhigh | W1.4a |
| W1.2 | Task table and runner (`R/dl_task.R`: one task = one data set × one fit, for the three fits of section 6; alfak through the benchmark's wrapper; seeds from benchmark_rc's `repro.R`, keyed by data set and fit; one thread; a sidecar with build, options, time, memory and host; never overwrites); `R/dl_resources.R` (resource table from the pilot and the task table); HPC scripts adapted from `dev/multimode_20261204_1520/hpc/` with the guards of section 10 | scripts; a dry run of 3 tasks per fit type | Sonnet 5.5 | medium | W1.4b |
| W1.3 | Metrics and analysis: `R/dl_score.R`, `R/dl_edges.R`, `R/dl_forecast.R`, `R/dl_analyse.R`; unit tests on a toy lattice with known answers (M1 = 1 for the truth, 0.5 for halved predictions, pairing, the bootstrap by landscape, the decision table, a failed alfak fit) | code, tests passing | Opus 5.5 | high | W1.4b |
| W1.4a | Independent audit of the patch (code and gates, not the author's conclusion) | `log/audit_patch.md` | Opus 5.5 | high | G1a |
| W1.4b | Independent audit of W1.2 and W1.3 against sections 6–8; replay of the pilot through the runner | `log/audit_step1.md` | Fable 5.2 | high | G1a |
| R1 | Resource report for all step-1 HPC arrays | `report/RESOURCES_R1.md` | Haiku 5.5 | high | G1a |
| G1a | Gate review before any submission: I1 and I2, both audits closed, dry runs, R1 against the task table and the pilot | `log/G1a.md` | Opus 5.5 | xhigh | main session; then R1 goes to Tao, **wait for Tao's go-ahead** |
| W1.5a | HPC after the go-ahead: sync; builds in the image; local-against-HPC identity on the pilot fits; data-set array; fit arrays (KARST default, driver known, alfak); monitors; failure handling by section 10; replay of 2% of the tasks of each fit type (at least 10) | completed tasks; `log/hpc.md` with job ids | Sonnet 5.5 | medium | main session |
| W1.5b | Read-only job status, the `sacct` table of ended tasks, light fetch of results | status notes, fetched tables | Haiku 5.5 | low | W1.5a |
| W1.6 | Run the analysis; tables; figures (PDF + PNG), each landscape beside the pooled value, KARST and alfak in the same panel | `results/step1/`, `report/figures/` | Sonnet 5.5 | medium | W1.7 |
| W1.7 | Verdict by section 8; English `report/REPORT_step1.md` (every number from this run's tables) | report draft | Opus 5.5 | high | W1.8 |
| W1.8 | Independent check of the report: every number and each class against the tables | `log/check_report.md` | Fable 5.2 | high | G1 |
| G1 | Gate review of step 1. Then stop and report to Tao | `log/G1.md` | Opus 5.5 | xhigh | Tao |

W1.5b never resubmits or cancels a job. Any decision on a failed task goes
back to W1.5a.

### 9.6 Step 2: changing the prior (outline; separate confirmation)

This step runs only if the verdict proposes it. Its thresholds are written
after Tao has read the step 1 report and before any step 2 run.

| Id | Package | Model | Effort |
|---|---|---|---|
| W2.1 | Design: candidates, criteria, non-regression thresholds | Fable 5.2 | xhigh |
| G2a | Gate review of the design | Opus 5.5 | xhigh |
| W2.2 | Implementation as patch files on an exported copy (model code) | Opus 5.5 | xhigh |
| W2.3 | Audit of W2.2 | Fable 5.2 | high |
| R2 | Resource report | Haiku 5.5 | high |
| W2.4 | Development runs on `drv_L01`–`L15`; choice of at most one candidate | Sonnet 5.5 medium (runs); Opus 5.5 high (analysis) | |
| W2.5 | Confirmation on new landscapes (seeds 94001 onward) and non-regression, with alfak | as W2.4 | |
| W2.6 | Report | Opus 5.5 | high |
| W2.7 | Check of the report | Fable 5.2 | high |
| G2 | Gate review of step 2 | Opus 5.5 | xhigh |

- **Candidates:**
  - a heavy-tailed (Student-t) prior on the dosage coefficients;
  - one scale per chromosome;
  - screening, which moves a chromosome to the wide group when that clearly
    raises the marginal likelihood (the mechanism of the "driver known" fit,
    without being told the drivers).
- **A candidate must also not regress** on isotropic landscapes (the own
  benchmark's held-out set) and on sparse two-time-point data.

## 10. Resources and HPC rules

**Provisional numbers** (replaced by R1, which uses the pilot):

- **Simulations:**
  - timing (a): 15 trajectories to day 1440; per landscape, 7 trace runs and
    7 snapshot runs of at most 600 days;
  - timing (b): per landscape, 7 trace runs and 7 snapshot runs of at most
    600 days from the founder.
- **Fits:** at most 4,500.
  - KARST: a few minutes each, at most 8 GB. The multi-start pilot of
    2026-12-04 measured 24–207 s and at most 1.7 GB per KARST fit.
  - alfak: 16G as in the own benchmark; time to be measured.
- **Forecasts:** at most 1,800 × 5 engine runs.
- **Rough bound:** about 1,200 CPU-hours in all, mostly alfak. This is a
  guess until the pilot.

**Rules for every executor:**

- **Before submitting.** Nothing goes to the HPC before the resource report
  has passed its gate, has been shown to Tao, and Tao has agreed.
  Resubmissions within the memory tiers below need no new report; anything
  else does.
- **Granularity.** One fit per Slurm task; no array throttle;
  `--qos=xxlarge` on the sbatch command line; `--time` at most 12:00:00.
- **Monitors.** With every array, the add-hours monitor in qos small for 3
  days. After the array ends, `sacct` is checked for TIMEOUT and reported.
- **NODE_FAIL.** Slurm requeues these tasks; they are never resubmitted.
- **Out of memory.**
  - Resubmit at double the memory.
  - From 128G on, use Tao's tiers: 128G → 256G → 512G → 1000G.
  - A failed-fit record is written only at the top tier.
- **Maintenance.** All work must end before the maintenance (2026-12-09
  06:00 to 2026-12-11 18:00). An array that cannot finish before it is
  submitted after it.
- **Reproducibility.** One thread per task. Every stochastic call takes its
  seed from the SHA-256 of its task key; keys hold no absolute path.
- **Local work.** At most 2 workers for this study.
- **Running scripts.** A script that is running is never edited.
- **Language and terms.** Files, figures and code comments are in English.
  Input columns are called time points.
- **Git.** No commits. No Claude attribution anywhere.

## 11. Files

    PLAN.md                 draft 2 (kept)
    PLAN_Ver2.md            this plan
    briefs/                 one brief per work package
    log/                    package notes, audits, gate reviews, build and HPC records
    src/abm_driver.cpp      simulator copy with the driver term and the trace
    R/                      dl_landscape.R, dl_generate.R, dl_design.R, dl_task.R,
                            dl_resources.R, dl_score.R, dl_edges.R, dl_forecast.R,
                            dl_analyse.R
    patches/                driver_known.patch
    build/                  exported sources (src_base, src_known)
    lib_base/, lib_known/   the two installed builds
    checks/                 C1–C7, I1, I2 and unit tests, with their outputs
    hpc/                    env.sh, array_task.sh, submit.sh
    results/step0, step1    local results (light copies of HPC results)
    report/                 PILOT.md, RESOURCES_*.md, REPORT_step1.md, figures/

## 12. Changes from draft 2, and the points I filled in

**Changes required by Tao's decisions:**

1. **Roles.**
   - Main session: Opus 5.5 high.
   - Gate reviews: Opus 5.5 xhigh subagents.
   - Resource reports: Haiku 5.5 high subagents.
   - G0 and G1 were the main session's (Fable 5.2) in draft 2.
2. **Timing (b) added throughout** (4.2, 5.2–5.5, C7, the stop rule of G0).
   Data sets and decision tests double.
3. **alfak added to step 1** (sections 6–8). It is in the pilot, the
   runner, the metrics and the figures, and it is a reference only, outside
   the verdict.

**Points I filled in** (please confirm or change):

4. **alfak setting:** the own benchmark's acceptance reference only
   (alfak-dev f93b2d2, minobs 20, nboot 45, `nn_prior = "empirical"`, 16G).
   minobs 5 and 10 are not run.
5. **First time point of timing (b):** the day c1's favoured state first
   reaches 1%. Trace up to 600 days.
6. **Timing (a), driver selection:** a chromosome is used only if less than
   10% of cells are in its favoured state at day 1440, so that the sweep is
   still ahead.
7. **Author ≠ auditor kept.** W1.3 (Opus) is now audited by Fable 5.2
   (W1.4b), not by the main session. The report (W1.7, Opus) gets an
   independent number check by Fable 5.2 (W1.8) before the gate.
8. **A pre-submission gate G1a** with resource report R1. It is the one
   point in steps 0–1 where the study waits for Tao, apart from G1 and any
   stop rule. G0 no longer waits for Tao when it passes.
9. **The resource reporter runs a script and computes no number by hand,**
   because a wrong figure in a resource report would mislead Tao's
   go-ahead.
10. **Bound raised.** The provisional bound rises from about 150 to about
    1,200 CPU-hours, because of alfak and timing (b).

## 13. Log

- 2026-12-04 15:56: first plan in chat (short form).
- 2026-12-04 16:10: `PLAN.md` (draft 2), with a model and reasoning effort
  for each package. Correction to the chat plan: the sweep times assumed 0.6
  divisions per day; the benchmark's populations divide about 0.9 times per
  day, giving about 9, 28 and 84 days instead of 12, 40 and 120.
- 2026-12-04 16:12: Tao's decisions on draft 2 (section 0).
- 2026-12-04 16:17: this plan (version 2) written; waits for Tao's
  confirmation.
- 2026-12-04 17:17: Tao confirmed version 2 ("Confirmed. Begin execution"). The study
  follows this plan from now on. Step 0 started: W0.1 and W0.2 briefed.
- 2026-12-04 17:17, reading of section 5.4 (not a change): in timing (b)
  the driver arm and its control have different populations at t0, so "the
  same draw" means the same sampling seed. The control's t0 sample is drawn
  from the control's own population with the arm's sampling seed; with
  m = 1 the two samples are identical (check C7).
- 2026-12-04 ~17:32: W0.2 done (Sonnet 5.5 high): C0–C7 PASS
  (`checks/out/step0_checks.txt`); a founder run to day 1440 takes 0.4–1.8 s,
  so W0.4 stays local. Author's open questions (log/W0.2.md): node
  subsamples of arm and control differ at distances 1–2; Tfin from the
  unmoved T50; very fast sweeps in timing (a) in one sanity run (T50 at
  +10 days for ×1.3). W0.3 audit (Opus 5.5 high) started.
- 2026-12-04 17:41: W0.3 audit done (Opus 5.5 high, `log/audit_step0.md`):
  0 blocker, 1 major, 4 minor, 6 notes. F1 (major): the simulator's random
  draws depend on the platform (Mac libc++ vs HPC libstdc++; benchmark
  README). Decision (main session, implementation only, no design change):
  every simulation and data set is made on the Mac and copied to the HPC;
  the HPC only fits. So W1.5a has no data-set array. Guards: platform
  fingerprint, hash of each day-1440 background, threshold assertion on the
  T days. F2–F5 and notes sent back to the W0.2 author for fixes.
- 2026-12-04 17:42: alfak for the local pilot: the installed alfakR is
  25a92cb, not alfak-dev f93b2d2. W0.5 installs f93b2d2 from the local
  clone `~/Documents/GitHub/alfakR` (git archive) into `lib_alfak/`.
- Open for G0 (design, Tao decides): the 10% rule leaves c1's favoured
  share at day 1440 at 0.06–7.9% (audit survey), so timing (a) intervals at
  ×2 are 1–3 days in 3 of 5 landscapes. W0.4 reports the numbers under the
  plan's rule and, labelled exploratory, under a 1% ceiling.
- 2026-12-04 ~17:50: W0.2 fixes for F1–F5 done; all 15 checks (C0–C7,
  X1–X7) PASS after the last edit (`checks/out/step0_checks.txt`, 17:46).
  W0.1: the install is done; the smoke fit is slow (> 5 min on 52
  karyotypes, dt 10); an orphaned first attempt (PID 50837, 27 min) was
  stopped by the main session; W0.1 told to cap it. W0.4 (Sonnet 5.5
  medium) started.
- 2026-12-04 17:55: W0.4 done (Sonnet 5.5 medium, `log/W0.4.md`,
  `results/step0/summary.md`). G0 stop rule not triggered (no-50% counts at
  ×1.3/×2: a 2/1/2, b 0/0/0 of 15). Timing (a) median T50 intervals 70.5,
  25, 8 days for A1–A3; 5 data sets with an interval ≤ 3 days (L07, L10).
  Background one-step |Δ|: ×1.1 ≈ the 99% quantile for w0.8–1.6, below the
  median for w0.4; for w0.2 even ×2 lies inside the background's
  distribution. Exploratory 1% ceiling: c1 changes in 3 landscapes, sweeps
  unchanged, the ≤ 3-day intervals disappear. W0.5 pilot (Sonnet 5.5 low)
  started, with 2 extra short-interval data sets (L07 A3 T15 and control).
- 2026-12-04 17:57: W0.1 done (Sonnet 5.5 low, `log/W0.1.md`): karst
  1.1.4 (db9893c) in `lib_base`, version and path verified. Smoke fit: on
  karst's own simulator at 22 chromosomes the fits did not finish in
  400–500 s (dt 5–10); the package simulator itself stalls at dt 60. A
  5-chromosome case fits in 2 s (convergence 0, 56 states). The build runs;
  the study's fit times come from the W0.5 pilot on study data, not from
  this smoke case.
- 2026-12-04 18:10: W0.5 pilot done (Sonnet 5.5 low, `report/PILOT.md`):
  10 data sets, 20 fits, no failures. KARST default median 39 s (max
  255 s), 606 MB (max 1.8 GB); alfak_minobs20 median 4 s (max 19 s),
  588 MB (max 1.1 GB). Cost follows observed karyotypes (24–244). alfak
  fits even the 1-day interval; on w0.4 it has 1–4 frequent karyotypes and
  relies on Kriging. KARST convergence code 1 in 3 of 10 fits (predictions
  finite). The benchmark's `stt_run_method()` re-seeds with its own key.
  G0 gate review (Opus 5.5 xhigh) started.
- 2026-12-04 18:29: G0 (Opus 5.5 xhigh, `log/G0.md`): PASS WITH
  DECISIONS. G0-1 to G0-5 pass. Corrections: code 1 in 4 of 10 pilot fits
  (not 3). Step-1 size from design.tsv: 719 driver + 695 control data sets;
  fits 1,414 KARST default, 719 driver known, 1,414 alfak; projected
  450–650 HPC CPU-h at the worst residual. Seeding: use stt_run_method's
  own_fit key (path-free); driver chromosomes as a fit argument; assert
  repro.R loaded. Questions for Tao: Q1 how the stop rule counts KARST
  convergence code 1 (blocks step 1); Q2 10% vs 1% ceiling in timing (a)
  (before data sets); Q3 secondary driver-part M1; Q4 the ×1.1 tests have
  exactly 10 landscapes.
- 2026-12-04 18:30: W1.1 (Fable 5.2 xhigh) started; it depends on none of
  Q1–Q4. W1.2 and W1.3 wait for Tao's answers.
- 2026-12-04 18:40: **Tao's decisions on G0** ("Follow the recommendations except for Q2, where I choose C").
  These amend sections 5, 7 and 8 before any step-1 data set exists:
  - **Q1 = B** (changes the stop rule of section 8). A KARST fit counts as
    failed only with no usable prediction: an error, convergence code 99, or
    a non-finite prediction on a favoured-step edge. Code-1 fits stay in the
    main analysis; their rate is reported per cell, for driver data sets and
    controls separately; the classes are also computed on code-0 fits only,
    as a labelled sensitivity analysis.
  - **Q2 = C** (adds to section 5). The 10% ceiling stays the main rule.
    The landscapes whose drivers change under a 1% ceiling (L07, L08, L10,
    timing a) are also generated with the 1% rule and fitted with all three
    methods, as a labelled sensitivity set "sens1pct". It does not enter
    the verdict.
  - **Q3 = B** (adds to section 7). M1 stays primary. Secondary outputs:
    the split of each favoured-step true difference into driver part and
    background part, and the paired driver-part recovery, i.e.
    (Δp_arm − Δp_ctl) against (Δr_arm − Δr_ctl), on edges present in both
    the arm and its control.
  - **Q4 = A.** No change. The report states that ×1.1 results cover only
    the landscapes where a ×1.1 driver sweeps.
- 2026-12-04 18:42: W1.2 (Sonnet 5.5 medium: all step-1 data sets made on
  the Mac incl. sens1pct, task tables, runner, resource script, HPC scripts;
  nothing submitted) and W1.3 (Opus 5.5 high: metrics M1–M5, Q3
  secondary outputs, Q1 fit status, decision table, unit tests) started, in
  parallel with W1.1.
- 2026-12-04 19:11: W1.3 done (Opus 5.5 high, `log/W1.3.md`): 29/29 unit
  tests pass; chain runs end to end on the pilot ("not enough data", as
  expected). M5 about 2.2 CPU-h for the whole step. Main-session rulings on
  its questions (implementation readings, no rule change):
  (1) the driver part of Δr is Δr minus the same difference without the
  driver (equal to Δr_arm − Δr_ctl), s·Δh reported beside it;
  (2) alfak M5 needs alfak predictions on the forecast list: added to
  W1.2's runner (scored predictions must stay identical; otherwise alfak
  M5 is left out);
  (3) KARST forecast rate = exp(log_birth), the division rate the
  simulator uses;
  (4) P-B without a visibility filter, literally as section 8; the count
  of non-visible P-B data sets is reported.
- 2026-12-04 19:29: W1.1 done (Fable 5.2 xhigh, `log/W1.1.md`): patch
  `fit_sparse_joint(..., driver_chromosomes = NULL)`, R only. I1 PASS
  (10/10 identical with the option unset), I2 PASS (5/5, max error 2.4e-12;
  constant 4.712798 from the fixed scale's prior), I3 PASS (wrapper
  identical to stt_run_method on 10/10). Ruling (main session, within the
  plan): "driver known" fits bend down on the far side of the reference
  (dosage and curvature both freed), so "driver known" is read only
  through M1, M3 and M4 (its role in section 6: a ceiling for M1); its
  all-karyotype M2 and M5 are not interpreted. W1.4a audit (Opus 5.5 high)
  started.
- 2026-12-04 19:38: W1.4a patch audit (Opus 5.5 high, `log/audit_patch.md`):
  patch correct (I1, I2 recomputed; constant 4.712798 = (log 0.01)²/(2·1.5²)).
  0 blocker, 1 major, 1 minor, 4 notes. A1 (major, interpretation): "driver
  known" removes only the driver's shrinkage; in pilot L10_a A3 T50 the raw
  counts give the true growth difference (0.82/day) but "driver known" M1 is
  0.29. So the class "not identifiable" may be wrong and "shrinkage
  deficit" may be blocked. Main-session response, no threshold or class
  condition changed: the class is relabelled "not recovered with drivers
  known" with a footnote, and an exploratory raw-count estimate of the
  favoured step is added beside M1 (outside the verdict). A2: karst_known
  M2/M5 rows tagged "not interpreted". A5: whether default and known fits
  chose the same balance history is recorded. Sent to the W1.3 author.
  A6: after the HPC build, replay one I1 pair and the 5 pilot
  "driver known" fits on the HPC (for W1.5a).
- 2026-12-04 19:43: W1.3 changes after the patch audit done (33/33 unit
  tests, pilot rerun after the last edit). A1: label "not recovered with
  drivers known" + class_note; exploratory raw-count step `dl_raw_step()`
  (pilot L10 a: 0.825 vs truth 0.819, KARST default M1 0.19; L07 a: 0.509
  vs 0.842, M1 0.02). A2: known-fit M2/M5 rows tagged. A5: history pairs
  recorded from `extract$history`. W1.4b (Fable 5.2 high) waits for W1.2.
- 2026-12-04 20:00: W1.2 done (Sonnet 5.5 medium, `log/W1.2.md`): main set
  719 driver + 695 control data sets (= G0 projection), sens1pct 90 + 84
  (L07, L08, L10; ids drvs1_*, keys |sens1pct); 49 min on the Mac. Runner
  identical to the pilot for KARST and alfak; alfak prediction_forecast
  added with `prediction` unchanged. Dry run worst case: KARST 367 s /
  1.9 GB, alfak 23 s / 4.0 GB (424 observed karyotypes). Resources at
  speed ratio 1: main 31 CPU-h central, 211 upper; with sens1pct 37 / 256.
  Requests kept: KARST 8G 04:00:00, alfak 16G 01:00:00. Ruling: sens1pct
  stays at the three landscapes Tao approved (L06 and L12 change only c2/c3,
  i.e. only the three-driver arms). W1.4b audit (Fable 5.2 high) started.
- 2026-12-04 21:44: W1.4b had stopped on the API usage limit (reset 21:40);
  resumed from where it stopped on Tao's "Continue".
- 2026-12-04 22:14: W1.4b audit (Fable 5.2 high, `log/audit_step1.md`): 0
  blocker, 3 major, 10 minor, 12 notes; data sets, runner fits and M1–M5
  formulas recomputed and correct. Majors: S1 missing fits not counted as
  failures; S3 container isolation weaker than benchmark_rc; S4 alfak M5
  not wired. Main-session rulings: S1, a missing fit counts as failed and
  no verdict is written unless every expected fit (from the manifest) is
  present or recorded failed; S10, alfak and KARST M5 reported raw and
  level-aligned to the truth (report only, precedent patch/forecast_rate
  f1a); S11 noted for the report (credited-to-residuals evaluable in only
  4 of 12 tests, a consequence of the pre-registered thresholds). Fixes
  sent: S3, S5–S8, S12 to the W1.2 author; S1, S2, S4, S9, S10, S13 to the
  W1.3 author.
- 2026-12-04 22:37: W1.2 fixes after the step-1 audit done (S3 container
  isolation as benchmark_rc, S5 time guard, S6 latest start 2026-12-09
  05:28, S7 build job + 6 arrays + 6 monitors in the resource output, latest
  monitor submission 2026-12-06 06:00, S8 sidecar ids and hashes, S12
  monitor-failure path). Dry run and identity rerun from scratch: pass;
  worst case KARST 372 s / 1.7 GB, alfak 21 s / 4.1 GB. Waiting for the
  W1.3 fixes.
- 2026-12-04 22:39: W1.3 fixes after the step-1 audit done (40/40 unit
  tests; S1 completeness gate writes INCOMPLETE unless every expected fit
  exists or is recorded failed; S2 input hashes; S4 alfak M5 wired; S9; S10
  raw and aligned M5, report only; S13). Dry-run chain: first history
  difference seen (drv_L13_a_A2_Tfin_main: default 1,000, known 588); alfak
  mean rate on L12 controls 0.04 vs truth 0.88. M5 tasks up to 3.3 GB. R1
  resource report (Haiku 5.5 high) started.
- 2026-12-04 22:42: R1 done (Haiku 5.5 high, `report/RESOURCES_R1.md`):
  main set 3,547 tasks (1,414 / 719 / 1,414), sens1pct 174 / 90 / 174;
  main CPU-h 30.6 central, 211 upper at speed ratio 1 (634 upper at ratio
  3); requests KARST 8G 04:00:00, alfak 16G 01:00:00; latest start before
  maintenance 12-09 05:28; latest monitor submission 12-06 06:00. Flags:
  factor 7.3 vs refit 7.5, monitor resources, array order, excluded nodes,
  analysis step not in the script.
- 2026-12-04 22:43: G1a gate review (Opus 5.5 xhigh) started.
- 2026-12-04 23:03: G1a (Opus 5.5 xhigh, `log/G1a.md`): PASS WITH FIXES.
  G1a-1 to G1a-8 hold (1,588 data sets re-hashed; 40/40 unit tests; dry
  run made by the current code hash 55970575…; HPC scripts correct; R1
  right, none of its flags changes the approval). Fixes: F1
  `hpc/replay.sh` (safe pre-array replay into replay/), F2
  `scripts/g1a_replay_compare.R` (bands A/B/C, controls). HPC sequence in
  G1a.md section 4: sync → build → pre-array replay (I1 pair on the HPC
  within 1e-10/1e-8; cross-platform bands; speed ratio ≤ 3, else R1
  rerun) → 6 arrays + monitors before 2026-12-06 06:00 → sacct → 2% replay.
- 2026-12-04 23:04: F1/F2 sent to the W1.2 author. R1 shown to Tao; waiting
  for Tao's go-ahead before anything goes to the HPC.
- 2026-12-04 23:07: G1a fixes done (W1.2 author): `hpc/replay.sh` (safe
  NAME/LIB/TABLE/ROW guards, writes only replay/) and
  `scripts/g1a_replay_compare.R` (positive control 5/5 band A, negative
  control band C, max diff 0.377). Code hash unchanged (55970575…).
  Ready for the HPC sequence; waiting for Tao's go-ahead.
- 2026-12-05 00:09: Tao agreed to the HPC submission ("Submission approved"). W1.5a
  (Sonnet 5.5 medium) started on G1a section 4, steps 1–4 (sync, build,
  pre-array replay, six arrays with monitors); it stops and returns at any
  stop rule of step 3 before an array is sent.
- 2026-12-05 00:29: W1.5a (Sonnet 5.5 medium) stopped at G1a step 3, no array sent
  (`log/hpc.md`). Steps 1–2 passed (hashes, build 23391328). Replay J1–J4
  (23391510–13): provenance 0/208 failures, image TMB/Matrix/RcppEigen as
  on the Mac, HPC I1 pair identical, smoke test passed, speed ratio median
  0.83, MaxRSS ≤ 1.01 GB. Bands: KARST default 8A/1C, known 3A/2B/1C,
  alfak 11C. KARST C fits are code 1 on at least one side
  (drv_L01_b_A0 history 30 vs 14, code 1 both; drv_L12_a_A1_T15 known
  code 0→1, Δ 0.024) = section 5 case (i). Main session: the 10 alfak
  pilot references were fitted under the old key "drv_fit|…"
  (`scripts/w05_fit.R`:16), not the step-1 key "own_fit|…", so they
  compare different seeds (alfak's own seed sensitivity, ΔM1 up to 2.8),
  not platforms; the only same-key alfak comparison is row 1 (dry run):
  Δ 0.012, ΔM1_all 0.023, Spearman 0.972 = case (iii). Recommendation to
  Tao: send all six arrays, HPC as the platform of record. Waiting for
  Tao.
- 2026-12-05 01:39: Tao: "Continue", read as option A (send all six arrays; HPC is the
  platform of record; replay differences go into the report). W1.5a
  resumed for G1a step 4.
- 2026-12-05 01:44: six arrays and six monitors sent 01:40 (W1.5a, `log/hpc.md`):
  karst_default 23447929 (+mon 23447930), karst_known 23447931
  (23447932), alfak 23447933 (23447934), sens1pct default 23447935
  (23447936), known 23448401 (23448402), alfak 23448403 (23448404).
  Main session checked: a finished known task (23447931_21) loaded
  lib_known, ok, convergence 0, done. 6 NODE_FAIL in 23447929 at 01:43
  (requeued by Slurm; not resubmitted). Next: G1a steps 5–6 when the
  arrays end.
- 2026-12-05 02:00: all six arrays ended by 02:00, every task COMPLETED; fits on the
  HPC 1,588 / 809 / 1,588. W1.5a resumed for G1a steps 5–6 (sacct with
  -D for the 6 NODE_FAIL, sidecar checks, failed/convergence counts,
  cancel our six monitors, 2% replay, end check, fetch).
- 2026-12-05 02:22: Tao asked whether to include the nlminb-failure patch
  (`../nlminb_fix_20261205/`, started 02:2x, not yet evaluated). Main
  session count on the step-1 HPC fits: "nlminb failed" (the only case the
  patch changes) in the chosen history of 1 of 1,588 default fits
  (drv_L08_a_A6_Tfin_main, A6 Tfin, outside the primary cells) and 0 of
  809 known fits. Code-1 reasons (default / known): gradient not small
  439/225, near-singular inner Hessian 347/176, objective not reproduced
  248/127, better inner mode 176/103, objective not finite next to the
  point 8/5, nlminb failed 1/0; the patch touches none but the last. One
  known fit (drv_L07_b_A5_Tfin_main) sits at its start scales after
  "false convergence (8)" (stage first), not the patched path. Decision:
  step 1 stays on db9893c as pre-registered; the patch is not added. The
  one fit is flagged in the report. Limit: failures in non-chosen history
  candidates are not recorded, so a patched build could in principle change
  a history choice; if the nlminb_fix study adopts the patch, a rerun of
  the step-1 KARST fits with it (about 30 CPU-h) is a possible
  sensitivity check, only on Tao's word.
- 2026-12-05 02:23: Tao confirmed: the nlminb-failure patch is not added to this study.
- 2026-12-05 03:01: W1.5a G1a steps 5–6 done (`log/hpc.md`): all 3,985 tasks
  COMPLETED; 10 NODE_FAIL records on 23447929 requeued by Slurm (one fit
  each); 3,985 sidecars pass; failed: KARST 0, alfak 99 (90 colinear, 9 no
  frequent karyotype); KARST code 1: default 469/1,588, known 241/809;
  monitors cancelled 02:04. 2% replay: 81/81 identical() (same CPU model,
  AMD EPYC 75F3). Replay row 1202 died at container start (unknown userid
  on the node) and was rerun alone (23502429), a container failure, not a
  fit; accepted by the main session. F2 post mode crashes on status-failed
  alfak fits; comparison done by an equivalent scratch script
  (`results/step1/hpc_replay/post_compare_scratch.R`). Karst clone
  unchanged. Fits on the Mac (1.1 GB, 20 sha256 checked). Main session
  computing a preliminary M1 table (scratch, no M5) for Tao's question on
  the prior.
- 2026-12-05 03:31: PRELIMINARY (main session, scratch
  /private/tmp/claude-107865/s/229659456413/scratchpad/prelim, no M5, not
  audited; W1.6 redoes it): main-set decision table: 1 shrinkage deficit
  (b ×2 P-A: default 0.58, known 0.88, diff 0.27), 2 intermediate (b ×1.3
  P-A, b ×2 P-B), 9 not recovered with drivers known; rule verdict
  "propose step 2" (timing b only); code-0 sensitivity: no proposal (8
  tests not enough data). Known − default paired diff 0.04–0.27, interval
  above 0 in 11/12. Residual part of M3 ≈ 0 (trend carries the step).
  Raw-count ratio ≈ 1 in every cell (exploratory).
- 2026-12-05 03:51: Tao: "Continue". W1.6 (Sonnet 5.5 medium, `briefs/W1.6.md`) started: analysis tasks with M5 (at most 2 at a time), collect main and sens1pct, figures.
- 2026-12-05 04:01: Tao asked why the analysis is not on the HPC; main session: about 2 h locally (4–6 s per data set, 2 at a time) against about 1 h of new HPC setup and checks; Tao agreed to keep it local.
- 2026-12-05 04:44: Tao asked (04:05) for a survey and plan on where KARST can gain beyond the prior. Written in `../beyond_prior_20261205_0433/` (SURVEY.md, PLAN.md draft 1, pilot/); it reads this study's step-1 fits and the preliminary scratch tables only, and changes nothing here. Waiting for Tao. W1.6 still running.
- 2026-12-05 08:22: W1.6 (Sonnet 5.5 medium) handed back PARTIAL: main set complete (1,414 tasks with M5, 0 failed; 03:52–08:16, slower than projected because the Mac was shared), collect main 08:17: verdict "propose step 2" (timing b; test b/×2/P-A "shrinkage deficit", default 0.581, driver known 0.876, paired gain 0.266), stop rule FALSE; code-0 sensitivity "report without a proposal" (8 of 12 tests not enough data). Same classes as the preliminary table of 03:31. Figures 1–7 drawn. sens1pct tasks still running (33 of 174); the main session will run its collect and figure 8 with W1.6's commands (no code change). Briefs W1.7, W1.8 and G1 written.
- 2026-12-05 08:53: W1.6 complete (`log/W1.6.md`; its completion section carries a time written two minutes ahead of the clock). sens1pct: 174 tasks, 0 failed; collect: 12 of 12 tests "not enough data" (3 landscapes, timing a only, as designed), "report without a proposal", stop rule FALSE. Figures 1–8 with captions in `report/figures/`; main session looked at figure 1. W1.7 (Opus 5.5 high, `briefs/W1.7.md`) started: verdict and `report/REPORT_step1.md`.
- 2026-12-05 09:13: W1.7 done (Opus 5.5 high, `log/W1.7.md`): verdict "propose step 2", timing (b) only (b ×2 P-A "shrinkage deficit"); `scripts/w17_numbers.R` and 39 tables in `report/tables/`. The harness refused the subagent's Write of `report/REPORT_step1.md` ("Subagents should return findings as text, not write report files"); the author did not work around it and returned the full texts. The main session read the report in full and saved the report and the log from the returned text, unchanged apart from the typo the author named ("driter" → "driver"). Author's findings: (1) a third fit at its start scales, `drv_L11_a_A2_T85_main` (driver known, code 1), enters test a ×1.3 P-A; not named in any earlier log; (2) `drv_L08_a_A6_Tfin_main` (the "nlminb failed" fit) is also at its start scales; (3) figure 6 caption has the rows reversed; (4) figure 8 title says "depth variant"; (5) figures 5a/5b pool several arms per panel; (6) `caveats.tsv` has no S11 row (counts taken from the decision table). Main session: (3)–(5) sent back to W1.6 (5a/5b restricted to arms A1–A3); (1) added to W1.8 as an exploratory sensitivity check of a ×1.3 P-A without that data set; the stored verdict stands.
- 2026-12-05 09:14: W1.6 fixed the figures (`log/W1.6.md`, "Fixes after W1.7"): figure 6 rows reordered (W1 on top) and caption agreeing; figure 8 title and caption corrected (1% ceiling, not a depth); figures 5a/5b: the repeated black markers were main and sparse depth, not pooled arms (the panels already held A1–A3 only), now main depth only (n 266 and 154). Main session looked at figure 5a. Main-session edits to `report/REPORT_step1.md`, three sentences made false by the fixes: 6.6 (caption order note removed), 7 (title note removed), 8.7 ("a panel holds more than one arm" replaced by "arms A1–A3 at main depth only, one arm per panel"). No number changed. W1.8 (Fable 5.2 high, `briefs/W1.8.md`) started: every number, the classes and verdict recomputed, the start-scale sensitivity of a ×1.3 P-A.
- 2026-12-05 09:34: W1.8 done (Fable 5.2 high, `log/check_report.md`): FIXES NEEDED, 0 blocker, 2 major, 11 minor. Recomputed with its own code from `m1.tsv`: the twelve per-landscape values, medians, intervals (to 2.4e-15 with the plan's seed), classes, the verdict ("propose step 2", timing b, test b ×2 P-A), the code-0 sensitivity, the stop rule and sens1pct all equal the stored ones; no class changes under its own bootstrap. 2,385 table numbers, 0 mismatches; the 39 derived tables byte-identical on rerun. Majors, both outside the verdict: F1, in arms A4/A5 M1 pools the three drivers' edges and the report called it "of c1"; F2, a count of four that should be five. Exploratory check of the start-scale fit: test a ×1.3 P-A without `drv_L11_a_A2_T85_main` keeps its class (driver known 0.528 [0.476, 0.668]); only three fits at start scales in both sets. F8: 22 of 120 interval bounds move by more than 0.02 under other seeds (medians over 10–15 landscapes); no class condition affected. F9: `log/W1.3.md` describes the bootstrap's resampled set loosely (every landscape with a data set is resampled); no code change. Main-session rulings: F11, the report does not quote sens1pct's own verdict string (audit N6); F13, the cause is cited to the step-0 log; F12 no change. Fixes sent to the W1.7 author (Opus 5.5), including c1-only M1 for A4/A5 as a derived table.
- 2026-12-05 09:37: W1.7 author revised the report for F1–F8, F10, F11, F13 (with the Edit tool, which the harness accepted; `log/W1.7.md`, "Revision after W1.8"): M1 in A4/A5 described as over the three drivers; new derived table `report/tables/T15c_M1_c1_only_A4_A5.tsv` (c1 alone; agrees with the checker's values in all 20 default cells); the interval note with the checker's exact bounds for b ×2 P-A; no decision-table number, class or verdict changed. Main session rebuilt the checked version (md5 e3d3b40e…, as the checker recorded) and its diff to the revision (80 changed lines) in scratch; W1.8 resumed to re-check the revision against the diff.
- 2026-12-05 09:43: W1.8 re-check of the revision (`log/check_report.md`, "Re-check of the revision"): F1–F8, F10, F11, F13 resolved; T15c equals the checker's own values (20 rows, 8 columns); nothing changed outside the diff; three points in the newly added text: N2 (major by definition, platform caveat only: one of the two band-B replay fits has code 1 on both sides, an error that came from the checker's own F6), N1 and N3 (minor wording). The W1.7 author fixed N1–N3 with the Edit tool (`log/W1.7.md`, "Fixes after the re-check"); report md5 f01d49e7…. W1.8 resumed for the second re-check.
- 2026-12-05 09:44: W1.8 second re-check: CLEAN (`log/check_report.md`; report md5 f01d49e7e24bdf2ac392d548597acca8, 872 lines; N1–N3 resolved; second revision confined to the header, section 8.9 and the closing time stamp; 40 derived tables byte-identical on rerun). G1 (Opus 5.5 xhigh, `briefs/G1.md`) started.
- 2026-12-05 10:09: G1 (Opus 5.5 xhigh, `log/G1.md`): PASS WITH FIXES (five wording fixes, no number, class or verdict changed). Gate recomputed from the files: fit provenance and sidecars of all 3,985 fits, the 81 replay fits identical, M1 of all 719 main driver data sets × 3 fits (to 5e-12), the truth, the twelve classes, the verdict, the code-0 analysis and the stop rule; no class depends on a seed-dependent bound; repository outside dev/ unchanged. Main session applied G1-F1 to G1-F5 (code-1 counts of the deciding test in the summary; the driver-known median's margin and the uneven T15/T50/T85 values; the L11 sensitivity result in 3.4; T15c labelled exploratory; sources line) after checking the cited numbers against `tables/T08b` and `tables/T03`. Step 1 complete; the study stops here and waits for Tao (step 2 needs separate confirmation).
- 2026-12-05 10:28: Tao confirmed the beyond-prior plan with D1–D8 as recommended. D3: this study's step 2 (changing the chromosome-effect prior) is folded into `../beyond_prior_20261205_0433/PLAN_Ver2.md` (candidates K0a–K0c, criterion G-c, developed crossed with the initial-state candidates). This study ends with its step 1.
- 2026-12-05 10:59: Main-session check of the seed overlap (Tao asked): base 93000 was used only by the short-interval diagnosis set (`validation/sparse_joint/short_interval/setup.R`, si_L01–L20, seeds 93001–93020; `cloud_level` reuses it). Both studies draw GRF centroids with `stt_generate_centroids()` after `set.seed(landscape_seed)`, but every one of the 15 shared seeds has a different wavelength in the two studies, and the first centroid draw was rejected in at least one study for all 15, so no landscape has the same centroids. Correlation of the two studies' fitness on the diploid, its 44 one-step neighbours and 500 random karyotypes: median 0.187 (0.106–0.283), against 0.194 (0.122–0.333) for unrelated seeds. **The driver landscapes do not repeat the short-interval landscapes**; TB-D is independent of them. Scripts in `../beyond_prior_20261205_0433/w03/seed93000_overlap_*.R`.
