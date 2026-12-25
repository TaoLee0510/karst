# Driver-chromosome landscapes: KARST when a few chromosomes have large one-step effects

**Status:** draft 2, written 2026-12-04 16:10 for Tao's confirmation. Not
approved. Nothing has been run.

## 1. Question

KARST's landscape prior gives every chromosome the same small scale for the
effect of one copy more or less. What happens when one to three chromosomes
have a large effect (up to a doubling of the division rate for one extra
copy) and the others have small ones?

1. Does the default fit underestimate the large effect?
2. If it does, is the cause the prior (it can be changed) or the data (they
   cannot identify the effect, and no prior helps)?
3. Does a large effect on one chromosome make the estimates for the other
   chromosomes worse?

Step 1 answers these. Step 2 (changing the prior) is only outlined here and
needs a separate confirmation.

## 2. What "patch study" means here

- Everything of this study lives in this folder
  (`dev/driver_landscape_20261204_1610/`): plan, code, builds, local
  results, reports.
- No existing file of karst is edited: not `R/`, `src/`, `benchmark/`,
  `validation/`, `doc/`, `patch/`, nor any other study folder. Existing code
  is read or sourced; a changed rule is written again in this folder.
- A change to model code exists only as a patch file in `patches/`, applied
  to an exported copy of the package (`git archive db9893c1`) and installed
  into this folder's own library. The installed karst of the machine and the
  HPC clone are not touched.
- No commits, no pushes.
- HPC results go to
  `/share/lab_crd/taoli/Project/karst_dev/driver_landscape_20261204_1610/`,
  outside the karst clone. The clone and earlier results are read only.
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
- **Benchmark simulator.** `benchmark/sparse_two_timepoint/abm.cpp`: in a
  step of 0.1 day a cell divides with probability fitness × 0.1; a copy
  missegregates with probability β; daughters with a copy number outside
  [1, 8] die; the population is thinned above 2e6 cells. Populations divide
  about 0.9 times per day (comment in `config.R`).
- **Restart with a changed landscape.** `generate.R` already restarts the
  simulation from the day-1440 population on changed centroids (the "shift"
  scenarios). This study restarts the same way with a driver term.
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
- `r_c`: the reference copy number of chromosome c, the cell-weighted modal
  copy number in the day-1440 population (ties: the lower one).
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

### 4.2 Why the effect is switched on at the first time point

A large effect is short-lived in the data. With about 0.9 divisions per day,
a clone in the favoured state rises from 0.1% to 50% in about 9 days at ×2,
28 days at ×1.3 and 84 days at ×1.1 (estimates; step 0 measures them).

- If the effect were always present, it would be fixed long before day 1440,
  and no data set would show it.
- If the interval were long (GBM-like, 360 days or more), the sweep would be
  seen only after it has finished. The data then give a lower bound of the
  effect, whatever the prior.

So the driver term is switched on at day 1440, the first time point, as when
a treatment starts, and the second time point is placed inside the sweep
(section 5.3). A second benefit: every arm of a landscape has the same
population at the first time point, so arms are compared in pairs.

### 4.3 Considered and not used

- **Anisotropic GRF** (a shorter wavelength along driver chromosomes): large
  steps, but their sign changes with the background. It cannot give
  "gaining this chromosome always helps".
- **Single-peak models** (Fisher's geometric model with weights): one
  summit, which Tao has ruled out for karyotype landscapes.
- **RMF:** ruled out on 2026-11-20.

## 5. Data design

### 5.1 Landscapes

- 15 new landscapes, 3 per wavelength class (0.4, 0.8, 1.2, 1.6, 0.2), ids
  `drv_L01`–`drv_L15`, landscape seeds 93001–93015. These do not overlap
  the benchmark's development seeds (71001–71015) or held-out seeds
  (82001–82500). Held-out data are not read.
- Seeds 94001 onward are reserved for the confirmation of step 2 and are not
  generated in step 1.
- One trajectory per landscape from the diploid founder to day 1440, with
  the benchmark's settings (`config.R`: 22 chromosomes, 5e4 starting cells,
  limit 2e6, thinning 0.01, copy numbers 1–8, β = 5e-5, step 0.1 day) and
  simulation seed `landscape_seed × 100 + 1`.

### 5.2 Drivers and arms

Per landscape, drawn once with a seed derived from the landscape id:

- three distinct chromosomes c1, c2, c3, uniformly from 1–22;
- a direction for each, +1 or −1 with probability 1/2 (flipped if the
  favoured state would leave [1, 8]).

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

×2 is run with one driver only: three doublings at once would give an
8-fold division rate. The linear shape is run at ×1.1 only: with a larger
effect the population runs to the copy-number limit.

Step 0 also measures the background's own one-step differences in each
landscape, so that each effect can be read as a multiple of them.

### 5.3 Time points

Every arm of a landscape restarts from the same day-1440 population with the
same restart seed.

1. **Trace run.** The arm is run for 300 days. Every day it records the
   fraction of cells in the favoured state of each driver chromosome, the
   number of cells, the mean fitness and the largest division probability.
2. **Sweep days.** T15, T50 and T85 are the first days on which the
   favoured-state fraction of c1 reaches 15%, 50% and 85%. Tfin = 2 × T50.
   Equal days are moved one day apart.
3. **Second time points.** One data set for each T in {T15, T50, T85, Tfin}:
   the first time point is day 1440 and the second day 1440 + T. The
   population at day 1440 + 2T is stored as the truth for the forecast.
4. **Snapshot run.** The arm is run again with the same seed, storing the
   full populations at those days only. The simulator is deterministic for a
   seed, so this is the same trajectory (checked in step 0).
5. **No sweep.** If c1 does not reach 50% within 300 days, the arm of that
   landscape gets no data sets. Such arms are counted in the report.
6. **Controls.** A0 is run once per landscape and stored at every day used
   by an arm of that landscape. Each driver data set so has a control with
   the same landscape, interval and depth.

### 5.4 Cells sampled

- **Main depth:** 500 cells at the first time point, 700 at the second (the
  benchmark's "typical" depths), at all four second time points.
- **Sparse depth:** 100 and 100 cells, at T50 only.
- The sample of the first time point is drawn once per landscape and depth
  and used by every arm and interval of that landscape.
- A data set has the benchmark's format (`counts`, `interval`, `beta`,
  `truth`) plus the driver specification, so the benchmark's fit wrapper and
  scorer run on it unchanged.

### 5.5 Size

Per landscape: 6 driver arms × 4 time points + 6 sparse = 30 driver data
sets, and at most 30 control data sets. For 15 landscapes: 450 driver and at
most 450 control data sets.

## 6. Fits

| Fit | Build | On | What it is |
|---|---|---|---|
| default | `lib_base` (db9893c, unchanged) | all data sets | the benchmark's `karst_sparse_joint_balance`: `fit_sparse_joint(counts, dt, beta = 5e-5, birth_rate = 1, min_cn = 1, max_cn = 8, initial_state = "balance")` |
| driver known | `lib_known` (db9893c + `patches/driver_known.patch`) | driver data sets | the same call; the dosage and curvature coefficients of the arm's driver chromosomes are moved to the unused coefficient group, whose scale is fixed at 1 |

- The "driver known" fit is told which chromosomes are drivers and puts
  almost no shrinkage on them (prior sd 1 on the log scale; a doubling is
  0.69). It is a ceiling, not a method: nobody knows the drivers in real
  data.
- Default against "driver known" measures what the shared small scale costs.
  "Driver known" against the truth measures what the data cannot identify.
- At most 450 × 2 + 450 = 1,350 fits.

### The patch (`patches/driver_known.patch`, R code only, no C++)

- An option names the driver chromosomes. When it is set,
  `sparse_joint_design()` gives group 3 to their dosage and curvature
  columns, and `sparse_joint_problem()` sets the fixed scale of group 3 to 1.
- It applies to the two-time-point template only. Any other template stops
  with an error when the option is set.
- Every use of the coefficient groups, the scale names and `free_scale` in
  `R/` and `src/` is read and listed in `log/W1.1.md`.

**Gates of the patch:**

- **I1.** With the option unset, `lib_known` gives the same fits as
  `lib_base` on the six pilot data sets (every number within abs 1e-10 or
  rel 1e-8).
- **I2.** With the option set, at the same parameter vector, the model's
  objective in `lib_known` minus that in `lib_base` equals the difference of
  the prior terms of the moved coefficients, computed by hand, within 1e-8.
  This shows that nothing else changed.

## 7. Metrics

Truth is the benchmark's effective growth rate under the arm's landscape,
`log1p(max(f, 0) × 0.1) / 0.1`. The prediction is `relative_fitness` from
`predict()`, as in the benchmark.

**Scored karyotypes.** The benchmark's set (`stt_scoring_nodes()`: observed
karyotypes, up to 2,000 one-step and 2,000 two-step neighbours), plus every
partner of an observed karyotype across a favoured step (flagged; used for
M1 and M3 only). In control data sets the same partners are added for the
chromosomes c1–c3.

**Edge table.** Every pair of scored karyotypes one copy apart with at
least one observed end: chromosome, whether it is a favoured step, whether
both ends are observed, true difference Δr, predicted difference Δp of each
fit.

- **M1, recovery of the favoured step.** Over the favoured-step edges of a
  data set: M1 = Σ Δp Δr / Σ Δr². 1 is exact, 0 means no effect was
  estimated. Reported for all edges (M1_all), for edges with both ends
  observed (M1_obs) and for edges from an observed to an unobserved
  karyotype (M1_unobs). At least 5 edges, else missing.
- **M2, accuracy against the paired control.** The benchmark's scores (RMSE,
  RMSE relative to predicting zero, Spearman, edge RMSE, edge sign accuracy,
  95% coverage) at distances 0, 1 and 2, for the driver data set minus its
  control. Within driver data sets, also for karyotypes in a favoured state
  and for the others.
- **M3, where the effect was credited.** For favoured-step edges with both
  ends in the fitted domain, Δp is split into the part from the trend and
  the part from the residuals; each is expressed like M1, and the two add up
  to M1. Also recorded for each fit: the scales, the drivers' dosage and
  curvature coefficients with their standard errors, the rank of the
  driver's dosage coefficient among the 22, and the convergence record.
- **M4, cost for the other chromosomes.** Edge RMSE relative to zero and the
  Spearman correlation at distance 1, on edges of non-driver chromosomes and
  karyotypes in the reference state: driver data set minus control, and
  "driver known" minus default.
- **M5, forecast (secondary, not part of the verdict).** From the sample at
  the second time point, a deterministic expected-value engine runs to day
  1440 + 2T on the observed karyotypes and their one- and two-step
  neighbours. The engine follows `patch/forecast_rate/R/engine.R`, rewritten
  for the benchmark simulator's rules (copy numbers 1–8, growth 1 + f × 0.1
  per step). Rates: default fit, "driver known" fit, the truth, and equal
  rates. Scores against the true population: W1, the angle of the centroid
  change, and the error of the favoured-state fraction. The truth arm shows
  how good the engine itself is.

**Visibility.** For each data set and driver chromosome, from the true
favoured-state fraction at the second time point: not yet (< 5%), visible
(5–95%), finished (> 95%). The fraction at the first time point is recorded
too.

**Unit and uncertainty.** The landscape is the independent unit (15). A
cell's statistic is the median over landscapes, with a 95% interval from
10,000 bootstrap resamples of landscapes (fixed seed); differences between
fits are paired within landscape. The report shows each landscape's value
beside the pooled one.

## 8. Decision rules (fixed before any result)

**Primary cells**, each for the three effects ×1.1, ×1.3, ×2 (six tests):

- **P-A:** arms A1–A3, main depth; per landscape, the mean M1 over T15, T50
  and T85, using data sets in the visible class only.
- **P-B:** arms A1–A3, sparse depth, T50.

A test needs at least 10 landscapes with a value; otherwise it is "not
enough data".

| Class | Condition |
|---|---|
| shrinkage deficit | median M1_all(default) < 0.70 with interval below 1, and median M1_all(driver known) ≥ 0.85, and the paired difference (driver known − default) has an interval above 0 |
| credited to residuals | median M1_obs(default) ≥ 0.85 and median M1_unobs(default) < 0.70 with interval below 1 |
| not identifiable | median M1_all < 0.70 with interval below 1 for both fits |
| no deficit | median M1_all(default) ≥ 0.85 and median M1_unobs(default) ≥ 0.85 |
| intermediate | none of the above |

**Verdict:**

- **Propose step 2** if at least one test is "shrinkage deficit" or
  "credited to residuals".
- **Close the line** if all six tests are "no deficit".
- **Otherwise** report without a proposal; Tao decides.

The arms A4–A6, the finished time point, M2, M4 and M5 are reported beside
the verdict and do not change it. No threshold is changed after results are
seen. Anything examined beyond this section is labelled exploratory.

**Stop rules:** a check of step 0 fails; gate I1 or I2 fails; more than 10%
of the fits of a primary cell fail or do not converge. In each case: stop,
report, wait.

## 9. Work packages, gates and executors

### 9.1 How models and effort were assigned

The main session runs on Fable 5.2 (Tao's choice, 2026-12-04). It briefs
each package, reviews at the gates and talks to Tao. Each package is done by
a subagent with the model and reasoning effort below.

1. **Changing or interpreting the statistical model** (the patch, the design
   of step 2, checking the verdict): Fable 5.2, high or xhigh. An error here
   changes the conclusion and may not show in any test.
2. **Statistical code whose silent error changes the conclusion** (metrics,
   independent audits, the report draft): Opus 5.5, high.
3. **Well-specified code with executable acceptance checks** (simulator
   copy, generator, task runner, HPC scripts, figures): Sonnet 5.5, medium
   or high.
4. **Scripted or read-only operations** (setup, job status, fetching):
   Sonnet 5.5 low, or Haiku 5.5 low.
5. **The author and the auditor of a package are never the same model.**
6. **Escalation:** a package that fails its acceptance checks twice goes up
   one level (the model first, then the effort). Each escalation is logged.

The assignment is a judgment of difficulty and of the cost of an error, not
a measurement.

### 9.2 Handover

- Each package gets a written brief, `briefs/W<id>.md`: goal, inputs, files
  to write, acceptance checks, and the rules of sections 2 and 10.
- Each package returns `log/W<id>.md`: what was done, the output of every
  check, deviations from the brief.
- At a gate the main session reads the code and the check outputs, not the
  summary alone.

### 9.3 Step 0: generator and feasibility

| Id | Package | Output and acceptance | Model | Effort | Checked by |
|---|---|---|---|---|---|
| W0.1 | Folder tree; export db9893c; install `lib_base`; record the build | `log/build.md`; a smoke fit runs | Sonnet 5.5 | low | main session |
| W0.2 | Driver simulator `src/abm_driver.cpp` (the benchmark's `abm.cpp` plus the driver term and the daily trace); `R/dl_landscape.R` (driver draw, fitness, true rate); `R/dl_generate.R` (trajectory, trace run, snapshot run, sampling, data set); `R/dl_design.R` (design table, seeds from SHA-256 of task keys) | code, and checks C1–C6 passing | Sonnet 5.5 | high | W0.3 |
| W0.3 | Independent audit of W0.2 against sections 4 and 5. The auditor gets the code and this plan, not the author's summary | `log/audit_step0.md`; every finding fixed or answered | Opus 5.5 | high | main session |
| W0.4 | Measurements: 15 trajectories to day 1440; trace runs of all arms; sweep days; the background's one-step differences; the design table with all time points | `results/step0/`, sweep curves (PDF + PNG), design table | Sonnet 5.5 | medium | main session |
| W0.5 | Pilot: six data sets (wavelengths 0.4 and 1.6; arms A0, A1, A3 at T50), default fit; time, peak memory, states, convergence | `report/PILOT.md` | Sonnet 5.5 | low | main session |
| G0 | Gate review; resource report to Tao | chat report; go-ahead needed for the HPC | Fable 5.2 (main) | high | Tao |

**Checks of W0.2:**

- **C1.** With no driver, `abm_driver.cpp` returns exactly the counts of the
  benchmark's `abm.cpp` (3 landscapes × 2 seeds, every recorded day).
- **C2.** The R fitness function equals the simulator's fitness on 10,000
  random karyotypes (abs ≤ 1e-12).
- **C3.** Step shape: the favoured step multiplies fitness by exactly m,
  further steps by 1. Linear shape: every step by m or 1/m.
- **C4.** All arms of a landscape share the identical population and sample
  at the first time point.
- **C5.** The largest division probability is below 1 in every run.
- **C6.** The snapshot run reproduces the trace run day by day; a repeated
  data set is identical.

**G0 stops the study** if a check fails, or if at ×1.3 or ×2 the favoured
state fails to reach 50% within 300 days in more than 5 of the 15
landscapes.

**Where step 0 runs:** locally, at most 2 workers (the Mac allows about 3
heavy workers, and other studies share them). If the first trajectory takes
more than 20 minutes, W0.4 moves to the HPC, after a resource report and
Tao's go-ahead.

### 9.4 Step 1: diagnosis of the current KARST

W1.1, W1.2 and W1.3 are independent and may run at the same time.

| Id | Package | Output and acceptance | Model | Effort | Checked by |
|---|---|---|---|---|---|
| W1.1 | `patches/driver_known.patch`; `lib_known`; the list of every code path that uses the groups or scales; gates I1 and I2 | patch, `log/W1.1.md`, I1 and I2 passing | Fable 5.2 | xhigh | W1.4a |
| W1.2 | Task table and runner (`R/dl_task.R`: one task = one data set × one fit; seed from the task key; one thread; sidecar with build, options, time, memory, host; never overwrites); HPC scripts adapted from `dev/multimode_20261204_1520/hpc/` with the guards of section 10 | scripts; a dry run of 3 tasks | Sonnet 5.5 | medium | W1.4b |
| W1.3 | Metrics and analysis: `R/dl_score.R`, `R/dl_edges.R`, `R/dl_forecast.R`, `R/dl_analyse.R`; unit tests on a toy lattice with known answers (M1 = 1 for the truth, 0.5 for halved predictions, pairing, bootstrap by landscape, the decision table) | code, tests passing | Opus 5.5 | high | W1.4b |
| W1.4a | Independent audit of the patch (code and gates, not the author's conclusion) | `log/audit_patch.md` | Opus 5.5 | high | main session |
| W1.4b | Independent audit of W1.2 and W1.3 against sections 6–8; replay of the pilot through the runner | `log/audit_step1.md` | Fable 5.2 (main) | high | — |
| W1.5a | HPC: resource report → Tao's go-ahead → sync, builds in the image, local-against-HPC identity on the pilot fits, data-set array, fit array, monitors, failure handling by the rules, replay of 2% of the tasks (at least 10) | completed tasks; `log/hpc.md` with job ids | Sonnet 5.5 | medium | main session |
| W1.5b | Read-only job status, the `sacct` table of ended tasks, light fetch of results | status notes, fetched tables | Haiku 5.5 | low | W1.5a |
| W1.6 | Run the analysis; tables; figures (PDF + PNG), each landscape beside the pooled value | `results/step1/`, `report/figures/` | Sonnet 5.5 | medium | W1.7 |
| W1.7 | Verdict by section 8; English `report/REPORT_step1.md` (every number from this run's tables) | report draft | Opus 5.5 | high | Fable 5.2 (main), high: every number and each class against the tables |
| G1 | Stop. Report to Tao. | — | Fable 5.2 (main) | high | Tao |

W1.5b never resubmits or cancels a job. Any decision on a failed task goes
back to W1.5a.

### 9.5 Step 2: changing the prior (outline; separate confirmation)

Only if the verdict proposes it. The thresholds are written after Tao has
read the step 1 report and before any step 2 run.

| Id | Package | Model | Effort |
|---|---|---|---|
| W2.1 | Design: candidates, criteria, non-regression thresholds | Fable 5.2 | xhigh |
| W2.2 | Implementation as patch files on an exported copy (model code) | Opus 5.5 | xhigh |
| W2.3 | Audit of W2.2 | Fable 5.2 | high |
| W2.4 | Development runs on `drv_L01`–`L15`; choice of at most one candidate | Sonnet 5.5 (runs) medium; Opus 5.5 (analysis) high | |
| W2.5 | Confirmation on new landscapes (seeds 94001 onward) and non-regression | as W2.4 | |
| W2.6 | Report | Opus 5.5 high; checked by Fable 5.2 high | |

- **Candidates:** a heavy-tailed (Student-t) prior on the dosage
  coefficients; one scale per chromosome; screening, which moves a
  chromosome to the wide group when that clearly raises the marginal
  likelihood (the mechanism of the "driver known" fit, without being told
  the drivers).
- **A candidate must also not regress** on isotropic landscapes (the own
  benchmark's held-out set) and on sparse two-time-point data.
- **alfak** enters as a reference at the confirmation only.

## 10. Resources and HPC rules

**Provisional numbers** (replaced by the pilot's at G0):

- Simulations: 15 trajectories to day 1440; per landscape 7 trace runs and
  7 snapshot runs of at most 600 days.
- Fits: at most 1,350, each a few minutes (the multi-start pilot of
  2026-12-04 measured 24–207 s and at most 1.7 GB per KARST fit).
- Forecasts: at most 900 × 4 engine runs.
- In all: at most about 150 CPU-hours, 8 GB per task.

**Rules for every executor:**

- Nothing is submitted to the HPC before the task count, memory, time limit
  and CPU estimate have been reported to Tao and Tao has agreed.
- One fit per Slurm task; no array throttle; `--qos=xxlarge` on the sbatch
  command line; `--time` at most 12:00:00.
- With every array, the add-hours monitor in qos small for 3 days. After the
  array ends, `sacct` is checked for TIMEOUT and reported.
- NODE_FAIL tasks are requeued by Slurm and are never resubmitted.
- Out of memory: resubmit at double the memory; from 128G on, Tao's tiers
  (128G → 256G → 512G → 1000G); a failed-fit record only at the top tier.
- All work must end before the maintenance (2026-12-09 06:00 to 2026-12-11
  18:00); an array that cannot is submitted after it.
- One thread per task. Every stochastic call takes its seed from the SHA-256
  of its task key; keys hold no absolute path.
- Locally at most 2 workers for this study.
- A script that is running is never edited.
- Files, figures and code comments are in English. Input columns are called
  time points.
- No commits. No Claude attribution anywhere.

## 11. Files

    PLAN.md                 this plan
    briefs/                 one brief per work package
    log/                    one note per work package, audits, build and HPC records
    src/abm_driver.cpp      simulator copy with the driver term and the trace
    R/                      dl_landscape.R, dl_generate.R, dl_design.R, dl_task.R,
                            dl_score.R, dl_edges.R, dl_forecast.R, dl_analyse.R
    patches/                driver_known.patch
    build/                  exported sources (src_base, src_known)
    lib_base/, lib_known/   the two installed builds
    checks/                 C1–C6, I1, I2 and unit tests, with their outputs
    hpc/                    env.sh, array_task.sh, submit.sh
    results/step0, step1    local results (light copies of HPC results)
    report/                 PILOT.md, REPORT_step1.md, figures/

## 12. Decisions for Tao

| | Question | Recommended | Alternatives |
|---|---|---|---|
| D1 | When the driver term is on | (a) switched on at the first time point | (b) always on, sampled early after the founder; (c) both |
| D2 | Arms | A1–A6 as in section 5.2 | other effects or numbers of drivers |
| D3 | Where the code lives | (a) this folder in `dev/`, as the multi-start study | (b) code in `patch/driver_landscape/`, only the plan here |
| D4 | alfak as a reference | (a) not in step 1; at the confirmation of step 2 | (b) in step 1 (much more memory and time) |
| D5 | Models and effort | (a) section 9 | (b) one level up or down for named packages |
| D6 | Who runs the packages | (a) subagents started by the main session | (b) Tao switches the model by hand for each package |

With the recommended options, steps 0 and 1 run to G1 without further
questions, apart from the resource report before any HPC submission.

## 13. Log

- 2026-12-04 15:56: first plan in chat (short form).
- 2026-12-04 16:10: this plan written at Tao's request (detailed, with a
  model and reasoning effort for each package). Correction to the chat
  plan: the sweep times assumed 0.6 divisions per day; the benchmark's
  populations divide about 0.9 times per day, which gives about 9, 28 and
  84 days instead of 12, 40 and 120.
