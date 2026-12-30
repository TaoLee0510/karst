# Implementation plan for part E (the expansion) in benchmark_rc

Status: **confirmed by Tao, 2026-12-03 13:00**, with the recommended options
of section 6 (D1 a, D2 a, D3 a, D4 a, D5 a) and at most 10 observation points.

**Tao, 2026-12-03 12:59: at most 10 observation points per series.** This
replaces every 20-point element of the approved expansion plan:
- the rolling design has 10 points;
- the training-count subsets are 4, 8 or 10;
- the age and phase series have 10 visits.

## 0. The request

Part E is the review expansion of
`doc/plan/review_2026_12_standalone_forecasting_plan.md` (the approved plan;
the ProCESS project is separate and finished). Its new experiments have no
code. They are to be written and run inside `benchmark/benchmark_rc`, under
the same rules as the rest of the rerun:
- strict reproducibility (seeds from each fit's identity);
- the three fixed builds;
- gates before arrays;
- strict completeness checks.

The aim is to answer the expansion's three questions:
1. Under which observable data conditions does each KARST mode improve on
   each ALFA-K build, across the four targets:
   - landscape recovery;
   - retrospective fit;
   - interpolation;
   - descendant and sister forecasts?
2. How much do intermediate samples add to KARST's endpoint-only workflow, at
   the same cutoff, origin and target?
3. How does accuracy change with these, and up to which distances does any
   method beat persistence?
   - training observation count;
   - cell budget;
   - span;
   - spacing;
   - population age and phase;
   - forecast horizon.

## 1. Starting point

| Exists (review round, `Code/review`) | Missing (E) |
|---|---|
| Two generators with one interface (`sim/`): ABM-alfak (alfakR 4ad82b0 + extensions patch) and ABM-Karst (own benchmark's ABM + the same extensions); gates G1–G3 passed in the predecessor round | Experiment A: competing peaks, three-way epistasis; A, E, D at four reference strengths; native GRF at four wavelengths (independent draws, Tao 2026-12-03) |
| Families G (GRF), A (additive optimum), E (pairwise epistasis), D (dosage balance), N (flat) in `landscape/landscape.h`, scaled at wavelength 0.8 only | Experiment B: discrete multistate NK, limiting-subunit dosage saturation |
| Records at requested days and at passages, restarts, per-chromosome rates | 20-day and day-820–1,000 record schedules (10-point series) with the random-stream check |
| Sets U0–U4 (design in `sim/design/10_design.R`), U2 sealed split (L501–L515) | 49 conditions × 2 generators × (15 explore + 15 sealed) replicates |
| Seeded fits of every method (`lib/methods.R` `rv_fit_method`, keyed by identity) | 10-point rolling-cutoff design, forecast-design table, the observation questions of section 5 (at most 10 points) |
| Scoring views of the review round (paper view, common view) | Log score per cell with gain over persistence, common support with target-only states, neutral spread, true-landscape forecast |
| `Karst-pairwise` / `Karst-state-space` on part of the ≥3-point inputs | All three KARST modes on every ≥3-point input used in a panel |
| — | Primary endpoints PE1–PE3, frozen before the sealed split is opened |

Codex's standalone layout (`benchmark/review_2026_12/Code`) holds only
migration and rebuild checks; nothing of it is reused. Results go to
`Results/expansion`, code to `Code/expansion`.

## 2. Rules carried over

- **Builds:** KARST 50e5889 (`Karst`, `Karst-anchored`, `Karst-pairwise`,
  `Karst-state-space`), alfak-dev f93b2d2, alfak-main 4ad82b0.
- **Rates:** generating, fitting and forecasting rates are kept distinct. The
  default is 5e-5. No rate is chosen from the data.
- **Seeds:**
  - every random step is seeded from an identity key, built from:
    - the condition, base landscape, replicate and generator;
    - the schedule, cutoff and method;
  - simulation seeds are append-only (new ids, new seed ranges); existing
    U-set ids and seeds never change.
- **Strictness and runs:**
  - one fit per task;
  - no silent skip;
  - a failed fit stays visible with its reason;
  - atomic writes;
  - fresh replay roots;
  - ≥2% post replays;
  - the code hash in every `run.Rds`.
- **Reference data:** the published ALFA-K fits are never read.
- **Slurm:**
  - qos xxlarge at most 12 h, with the add-hours monitor;
  - memory tiers from pilots that include the largest inputs (10-point series;
    alfak-dev exceeded 32 GB at 8 time points);
  - no CPU budget.

## 3. Work items

Each item lists code, checks and outputs. E1–E4 are the generators' side, E5–E9
the inference side, E10–E12 analysis and report.

**E0. Layout and driver.**
- `Code/expansion/{design,families,schedules,forecast,score,analysis,hpc}`.
- `Code/expansion/brc_expansion.sh`, jobs through the review round's
  submitter. This reuses `round_rscript`, the `rvsim` build and
  `lib/methods.R` from `Results/review`, so E inherits the review round's
  seeding and isolation.

**E1. Landscape families** (`Code/review/sim/landscape/landscape.h` is shared
by both engines and the scorer; new families are added there and in
`landscape.R`, `landscape_eval.cpp`):
- **Competing peaks** (Experiment A): two accessible peaks at nearer or
  farther separation, fixed height and width, a verified valley between them.
- **Three-way epistasis** (Experiment A): an additive background plus 4 or 12
  prespecified triplets, active only when all three designated events are
  present.
- **A, E, D at four strengths:**
  - viable-state differences are anchored at the 0.8 definition and scaled by
    the wavelength-specific reference SD ratio, with the founder baseline held
    fixed;
  - reference values are recomputed with `rv_family_targets(n = 200,
    wavelength = w, seed = 20261201)` for w = 0.2, 0.4, 0.8, 1.6.
- **Native GRF** (changed by Tao, 2026-12-03 13:17; was: one set of
  centroids evaluated at all four wavelengths, accepted only if the founder
  condition holds at all four):
  - each wavelength is drawn independently, exactly as U0
    (`rv_landscape_new("G", w, seed)`, founder fitness > 0.4 at that
    wavelength), with its own 30 base landscapes;
  - reason: with shared centroids the four wavelengths give unrelated
    landscapes (median correlation of the founder's one-step effects between
    wavelengths ≈ 0, 10–90% −0.47 to +0.45, over 2,000 draws; founder-fitness
    correlation ≈ 0), so the pairing was nominal, and passing the founder rule
    at all four selects about 1 in 18,500 of the draws that pass at 0.8;
  - the 0.8 bridge to U0 holds by construction (same constructor).
- **Discrete multistate NK** (Experiment B):
  - per chromosome, a lookup value of its own copy state and the states of
    its 1 or 4 designated neighbours;
  - contributions are averaged;
  - the family has its own parameter file, seed and score-to-rate map.
- **Limiting-subunit dosage saturation** (Experiment B):
  - chromosome dosage maps to subunit supplies;
  - each complex is limited by its scarcest subunit and saturates at demand;
  - disjoint against shared subunit sources;
  - fixed complex count, sizes and total weight.
- **Copy-number coverage:**
  - lookup and supply tables cover every copy number either engine reaches:
    - ABM-Karst: 1–8;
    - ABM-alfak: 0 is lethal, with no upper cap;
  - the rule above 8 is decision D1.
- **Checks:**
  - G3 is extended: each new family's fitness against an independent R
    formula;
  - the subunit example (2,2)→(3,2) gives no gain, and (2,3)→(3,3) gives an
    increase;
  - competing peaks: the valley is verified;
  - three-way epistasis: zero contribution unless all three events are
    present.

**E2. Family qualification (truth only, before any fit).**
- Per condition and generator, report:
  - the achieved one-step effect distribution;
  - the viable-neighbour fraction;
  - the shares of one- and two-step neighbours with f ≤ 0;
  - correlation by karyotype distance;
  - local peaks and plateaus (Experiment B).
- **Informative-condition rule:**
  - written down first, decided from true populations only;
  - a condition is informative if, in at least half of its exploration
    replicates, a non-founder karyotype reaches 1% by the last training day of
    the core design;
  - a condition that fails stays in the matrix, labelled selection-poor.
- Gate: a failed qualification stops E (stop-and-ask, plan section 10).

**E3. Design tables** (append-only, in `Results/expansion/design`; first
written into the review workspace's `data/sim/design/expansion`, moved on
2026-12-03 because the review round's own design step refuses a non-empty
`data/sim/design`):
- The condition matrix:
  - Experiment A: 4 native GRF + 5 families × 2 levels × 4 strengths, plus 1
    flat = 45 conditions;
  - Experiment B: 4 conditions;
  - 49 per generator, 98 generator–condition pairs.
- Replicates:
  - 15 explore + 15 sealed per condition;
  - all strengths, generators, schedules and cutoffs of a base landscape on
    one side of the split.
- **Sealed-split status check** of U2 (L501–L515; `tables/wp4/sealed_U2.tsv`):
  - search DECISIONS.md, the job registries and every fit, score and summary
    registry;
  - if anything was computed on them, U2's sealed set counts as exploration,
    and 15 new sealed replicates are made per affected condition;
  - recorded either way.

**E4. Populations.**
- Each required population is simulated once by each generator and reused.
- Record days:
  - the design days of the core designs and the day-120 bridge;
  - every 20 days to day 200;
  - days 820–1,000 every 20 days;
  - every 100 days to day 1,000.
- **Random-stream gate:**
  - rerun a stratified set of existing U0 trajectories with the extended
    record days;
  - the snapshot digests on the shared days must equal the stored truth;
  - a difference stops E.
- **Bridge at 0.8:** E's population code with U0's landscapes, seeds and
  design must reproduce U0's populations. Since E's GRF is drawn as U0 with
  new seeds (13:17), the bridge is the random-stream gate's 0.8 U0 replicas
  (same constructor, same code path).

**E5. Observations and the forecast-design table** (shared R sampling code,
identical sampled counts for every method).
- **Schedules (at most 10 observation points):**
  - the six core designs;
  - the day-120 bridge;
  - the 10-point rolling schedule.
- **The observation questions of section 5:**
  - training count: endpoints vs 4, 8 or 10 total observations;
  - visits vs cells: fixed depth per visit vs a fixed total budget;
  - span: move the first observation;
  - spacing: uniform, early-dense, late-dense, gapped;
  - age and phase:
    - days 20, 40, …, 200 against days 820, 840, …, 1,000 (10 visits each,
      20-day intervals, a 180-day span);
    - days 100, 200, …, 1,000 (10 visits) to compare a short and a long
      history at the same final date;
  - horizon: score every later observation.
- **The forecast-design table**, one row per training arm × explicit training
  points × cutoff × target, recording:
  - the elapsed horizon and passage distance;
  - the depth budget;
  - the trajectory, biological unit and split.
- **Rolling rule:**
  - the cutoff j runs from 2 to n−1;
  - every later k is forecast from the same observed composition at j;
  - refit when the cutoff advances;
  - nothing after j enters a forecast.
- **Verification (before any fit):**
  - the five-point example gives all six cutoff–target pairs;
  - the 10-point example gives:
    - 8 cutoffs and 36 cutoff–target pairs;
    - 29 KARST fits: 1 at cutoff 2, and 4 at each of the other 7 cutoffs (1
      endpoint-only + 3 modes);
    - 15 fits per ALFA-K build (1 + 2 × 7);
    - 59 fits per population and configuration.
  The same formula at 20 points gives the approved plan's 18/171/69/35/139, a
  check of the counting code.

**E6. Fits (dispatch rule).**
- **Two training time points:**
  - one `Karst` fit;
  - `alfak-dev` and `alfak-main` on the same counts.
- **Three or more:**
  - `series = "anchored"`, `"pairwise"` and `"state_space"`, plus both ALFA-K
    builds, on the same input, batched by dataset with all three modes kept.
- Each fit is keyed by its identity and reused across all its targets.
- minobs: as the review round (10; 5 and 20 on the paper-design inputs).
- Every fit records:
  - requested and retained time points;
  - likelihood contributions and coverage;
  - failures with their reasons.

**E7. Forecasts.**
- One forecasting implementation and setting per comparison (engine:
  decision D2).
- Every forecast:
  - starts from the cutoff's observed composition;
  - stays frozen at its origin;
  - reports at every later target.
- References, from the same engine:
  - persistence;
  - neutral spread;
  - the true-landscape forecast (simulations).

**E8. Scoring.**
- **Primary score:** held-out log probability per cell and gain over
  persistence.
- **Support:**
  - a prespecified common support rule that includes target-only states, with
    documented smoothing;
  - missing predictions and support coverage are reported.
- **Landscape recovery** (rank correlation, one-step direction on the common
  node set) is reported separately from:
  - retrospective fit;
  - interpolation;
  - descendant forecasts;
  - sister transfer.
- The paper's metrics stay as labelled bridge results.

**E9. Three-mode backfill.**
- `Karst-pairwise` and `Karst-state-space` are fitted on every ≥3-point input
  used in a panel:
  - the review round's U sets fitted them on 10 landscapes per level;
  - here they cover all.
- Fit tables are generated from the panel inputs, so nothing is missed.

**E10. Real data.**
- **Salehi:**
  - rolling forecasts along parent links to all traceable observed
    descendants;
  - shared prefixes and repeated cutoff–target pairs deduplicated, while
    distinct training histories are kept;
  - the historical four-level definition kept as a bridge.
- **Curtis** (the WP3 pilot running now):
  - baseline availability per transfer;
  - methods against persistence on all rows, against neutral spread only
    where it exists;
  - within-lineage rolling forecasts only where later observations exist.
- **Trajectory table:** groups of 2, 3, 4–5 and ≥6 observations, with
  elapsed-day ranges.

**E11. Analysis and primary endpoints.**
- **Before the sealed split is opened**, write
  `Code/expansion/config/primary_endpoints.*` with:
  - PE1, forecast gain over persistence by elapsed-day bin;
  - PE2, gain from intermediate observations, fixed-budget and fixed-depth
    arms separately;
  - PE3, landscape recovery;
  - the bins, the comparisons and the applicability rule (features observable
    by the cutoff).
- **Statistics:**
  - bootstrap over base landscapes, keeping the nesting;
  - Holm within each endpoint;
  - everything else descriptive.
- **Order:** exploration is analysed first; the sealed split is opened only
  after the freeze and with Tao's approval.

**E12. Figures and tables for Ver9.**
- The five required figures of plan section 7.
- Every panel registered in the Ver9 panel ledger: build, source, score table.

## 4. Order and dependencies

| Step | Needs | Runs alongside |
|---|---|---|
| E0, E1, E3 code | the review simulators (`Code/review/sim`) | everything now running |
| E1 checks, E2 qualification | rvsim build (exists on RED) | A, B, C, D, review |
| E4 random-stream gate and bridge | U0 trajectories of the review round, which need C1's `c1_setup` (A1's tables) | after A1's collect |
| E4 populations, E5 observations | E2 and E4 gates passed | — |
| E6–E8 pilots (4, 8, 10 time points) | E5 | — |
| E6–E9 exploration | pilots sized | — |
| E10 Salehi rolling | A1's tables; review WP2 | after A1 |
| E11 freeze, sealed evaluation | exploration analysed; Tao's approval | — |
| E12 | all of the above | Ver9 report |

E0–E3 can start at once; they do not depend on A1.

## 5. Scale (before pilots)

- Populations: 49 conditions × 2 generators × 30 replicates = 2,940 (each
  reused by every schedule).
- 10-point rolling design: 59 fits per population and configuration:
  - 2,940 × 59 ≈ 173,000 fits for one configuration;
  - each further schedule or condition multiplies this.
- The ALFA-K fits on many time points are the largest (memory above 32 GB at
  8 points). The pilots of step 5 set the tiers.
- Proposed staging (decision D3):
  1. the rolling design on the exploration replicates of a subset of
     conditions (native GRF at four strengths and the flat control, both
     generators);
  2. then the full matrix.

## 6. Decisions needed from Tao

| ID | Question | Options |
|---|---|---|
| D1 | Copy numbers above 8 for the NK and limiting-subunit tables (ABM-alfak has no upper cap) | (a) treat >8 as lethal for these families (landscape viability, as family D's `min_cn`); (b) clamp to the value at 8; (c) extend the tables to a cap read from ABM-alfak's runs |
| D2 | Forecasting engine for the rolling forecasts | (a) alfak-dev `predict_evo` ABM, 5 replicates, as the paper benchmark; (b) the deterministic engine of the forecast-rate study (one evaluation per forecast, cheaper at many horizons) |
| D3 | Scale of the rolling design | (a) staged: a subset of conditions first, then the full matrix; (b) the full matrix at once |
| D4 | minobs for E's ALFA-K fits | (a) 10 everywhere, plus 5 and 20 on paper-design inputs (as the review round); (b) 5, 10, 20 everywhere |
| D5 | Salehi rolling forecasts | (a) every traceable descendant (as planned); (b) the historical four-level definition only |

Stop-and-ask points of the approved plan stay in force:
- a failed gate (random stream, family qualification, the 0.8 bridge);
- a change to a frozen design, split or endpoint;
- opening the sealed split;
- deleting historical artifacts;
- anything touching `Data/real/` beyond reading it on RED.

## 7. Not in E

The ProCESS project (finished, separate).
