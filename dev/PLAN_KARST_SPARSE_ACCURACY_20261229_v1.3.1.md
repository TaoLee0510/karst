# KARST sparse landscape accuracy | Research and execution plan v1.3.1

**29 December 2026 · Implementation handoff to Claude · Design only**

Start from the immutable KARST package at `6e8167c4964ac25f5490eabeb311630d154f9a3c` on `dev`. This document specifies a new experiment. All target values, sample sizes and tolerances below are design decisions. No v1.3.1 result has been measured. Use this document alone for decisions. Historical files supply code, fixtures and evidence. Never run a superseded plan to fill a gap.

**Question.** Given two sparse karyotype count samples, can one fixed, deployable method recover the *values* and *signs* of local fitness differences and predict the *future population* more accurately? Does that same method work with four or eight samples? Compare with unchanged KARST, simple forecasts and both historical ALFA-K builds on the same inputs across the complete landscape inventory. A fitted landscape, its predictions at unseen karyotypes and its forward predictions are three different outputs. No extrapolation to a changing fitness law is implied.

**First action for Claude.** Implement W01–W03 and run the G0 checks. Generate the full expected-row manifest and resource estimate before requesting any runs on RED. Freeze the split and scoring definitions before fitting candidates. Use the compute authorization in force for this study. A plan or a prior run receipt grants no new cluster, release, data-access or publication privileges. Use simulation development data only. Never open the historical confirmation split, patient data or private real-data exports. No automatic package promotion, change to production defaults, new dependency in KARST, or experiment run in the current checkout.

## 0. Decisions carried forward and changed

| Decision | Implementation consequence | Evidence or falsification |
|---|---|---|
| Protect sparse T2 across three axes | Separate A and B verdicts, low depth, short window and 70-day guards. Require native and all-input performance | [Stage 2B](karst_next_20261205_1433/report/REP_UA_stage2B_Ver2.md) gave R2 gains of 0.430 and 0.466 nat/cell over K0 under the default rate, yet losses of 0.074 and 0.106 against the historical neutral reference. There were 119/754 and 237/1,080 missing K0 predictions. Reproduce denominators first |
| Separate wrong signs, shrinkage, amplitude and missingness | Retain M2 and recovery slopes. Test symmetric trend regularization, one-sided initial level and interval increments separately | [M2](karst_next_20261205_1433/report/REP_UA_M2_Ver2.md), [2A-2](karst_next_20261205_1433/report/REP_UA_stage2A2_Ver3.md) and [coupling](karst_next_20261205_1433/report/REP_L2d_coupling_Ver6.md). Earlier large-step slopes near 0.055/0.054 justify measuring magnitude |
| Remove independent quadratic columns from Ui05 **and** Uh05 | Remove the design columns, coefficient parameters and active curvature scale. Use one dosage scale. Add Ulin-noQ, rank checks, prior covariance tests and a diagnostic +Q variant | §9. A rank deficiency alone does not establish nonidentifiability of marginal variance components. Measure design and marginal curvature separately |
| Use an outer bounded initial log level | L2/L3 use L-OUT by default. Keep the original inner-u construction only for the twelve-case diagnostic. Add an independent scalar integral | §5. Distinguish a coordinate mode, a constrained marginal MAP and an integrated posterior |
| Fix β throughout | No Ca in the fit, no Cb, no rate learning, no automatic rate choice. Report the high-CIN limitation by measured counts, direction and horizon | §5.5. The size and cause of any remaining error require data |
| Treat graph expansion and dropped values separately | Reuse U0 for the first prediction experiment. Cross the retained fit and map in D | [Stage 1 supplement](karst_next_20261205_1433/report/REP_UA_stage1_supplement_Ver2.md). Dropped nodes contributed 57.7%/78.2% of observed squared error at true β and 2.4%/5.2% on the wider benchmark |
| Expand coverage beyond v1.3 | A/B remain primary. Run a separate, mandatory all-landscape comparison with K=2/4/8, D/O and both ALFA-K builds. Give every historical ID an explicit disposition | [TRJ](karst_next_20261205_1433/report/REP_TRJ_Ver2_r4.md) used six nonflat groups and flat. Its 1+2, 1–4 and 1+4 views do not supply an eight-input forecast |
| Isolate the study | Store patches and driver code in one new tree, all outputs in another. Keep old scripts, package, records and libraries immutable | §1 and T01. Rollback means selecting the unchanged build in a fresh process |

Lineage includes [the December 25 plan](PLAN_FORECAST_IMPROVEMENT_CLAUDE_20261225.md), [the December 29 review](REVIEW_AND_SUGGESTIONS_KARST_ACCURACY_20261229.md), [v1.2](PLAN_KARST_SPARSE_ACCURACY_20261229_v1.2.md) and [v1.3](PLAN_KARST_SPARSE_ACCURACY_20261229_v1.3.md). The Chinese v1.3 source before translation had SHA-256 `f560f54970ef3a3294a8013c307b19f3c263a8e500adc5f6a04ccdf902233f21`. Historical hashes identify the original bytes. Record hashes of the English files separately.

### Release sequence

| Gate | Work | May advance when | On failure |
|---|---|---|---|
| G0 | W01–03, P0 | Clean baseline, complete registry, valid guards, replay and blind tests | Isolate the failing input, build or scorer. No candidate ranking |
| G1 | P1 fit route and prior checks | At least one safe fit signal, or record U0 as the parent for P4 | Drop failing L or S independently. Keep P2 available |
| G2 | P2 map and engine | Fixed-fit maps and comparison engine qualified | Revert to Q0, or run matched ABM directly |
| G3 | P3A values and conditional P3B dynamics | Select at most one dropped rule and a validated dynamics rule if triggered | Keep D0 and original dynamics where evidence fails |
| G4 | P4 dosage, spatial and tail experiments | Stable representative with incremental evidence | Revert affected switches independently |
| G5-D and G5-K | Factorial, simplification, portability, all-type benchmark | Unique frozen method, sufficient support, no formal guard failure, three-axis signal | Publish the development matrix and limitations, stop before V if ineligible |
| G6 | Power, one independent verification V, second calculation | Correct universe, coverage, inference and claim-specific gates | Keep the outcome, including negative or inconclusive results. No V retuning |

Even a negative development result needs the landscape-by-K comparisons. If no new arm survives, evaluate the best technically valid prespecified research arm as exploratory, label it rejected, and show the unchanged control. Do not promote it or open V. A technical, authorization or data-integrity block takes precedence over this reporting rule.

## 1. Workspace, patch build and interfaces

### 1.1 Physical roots and ownership

All paths below are relative to the repository root. Export absolute canonical paths once. Reproduce the same relative layout on RED.

```sh
set -eu
ROOT=$(git rev-parse --show-toplevel)
BASE=6e8167c4964ac25f5490eabeb311630d154f9a3c
OLD="$ROOT/dev/karst_next_20261205_1433"
CODE="$ROOT/dev/karst_sparse_accuracy_20261229_v1.3.1_code"
RESULTS="$ROOT/dev/karst_sparse_accuracy_20261229_v1.3.1_results"
export ROOT BASE OLD CODE RESULTS
git cat-file -e "$BASE^{commit}"
git diff --exit-code "$BASE" -- R src DESCRIPTION NAMESPACE
```

- Write new R, C++, test, configuration, job and patch sources **only** under CODE. Never write in ROOT/R, ROOT/src, ROOT/tests, OLD, dev/patches or an existing library. Read approved reference source by hash. A copied helper carries source commit, path, digest, changes and license notice. Do not vendor third-party simulator sources.
- Use `RESULTS/<run_id>/` for `manifest,checks,build,logs,attempts,train,truth,fits,maps,forecasts,scores,tables,figures,report,audit`. Set `TMPDIR`, compiler cache, package install location and worker working directory below that run. Move only permitted small summaries to the same new results tree on the Mac. No output in old result, log or design directories. Reject path traversal, symlink escapes, a reused run ID and output paths equal to or nested under source roots. Build directories are disposable copies.
- Code should be reviewable in Git. Results, libraries, generated patches of external dependencies, stdout, job receipts and local source backups stay out of Git. The two README files are the directory entry points. Deliver a result index and checksums on disk. A future decision to track selected aggregate reports is separate.

### 1.2 Files Claude must create

| Work order | Under CODE | Inputs, changes and outputs |
|---|---|---|
| W01 | `scripts/bootstrap.sh`, `scripts/build.sh`, `R/guard.R`, `R/manifest.R`, `config/patches.tsv` | Baseline archive and package digest, patch stack, version signatures, write guard, split guard, process isolation, input/output SHA-256 and attempt ledger |
| W02 | `R/registry.R`, `R/lineage.R`, `R/designs.R`, `R/generate.R`, `config/{sources,conditions,views,arms,thresholds}.tsv` | Census all designs, seed graph, timings, exact eligibility and sample manifest. Separate generator, sampler, truth writer and blind train writer |
| W03 | `R/{base,alfak,export,support,score_landscape,score_forecast,aggregate}.R` | U0, K0, R2, ALFA-K, common targets, truth transforms, independent references, retrieval and failure classification |
| W04 | `patches/010-config.patch`, `020-level.patch`, `030-trend.patch`, `R/fit.R` | Research settings and serialization, M/L, S1, optimizer, covariance, TMB data, prior-only and boundary tests |
| W05 | `R/{graph,rescue,forecast,bridge}.R`, `patches/040-domain.patch`, `050-outside.patch` | Expansion, rescued domain, dropped estimates, deterministic and ABM checks, unchanged package fallback |
| W06 | `R/toy.R`, `patches/060-dynamics.patch`, `070-dose.patch`, `080-spatial.patch`, `090-tail.patch` | Toy generator and inverse, optional integration, U/K/P design, priors and native prediction. Skip untriggered patches in the manifest |
| W07 | `patches/100-series.patch`, `R/{series,factorial,select,power}.R` | Anchored primary and sensitivity templates, factorial analysis, removals, stability, power and sealed candidate |
| W08 | `scripts/run.R`, `hpc/{submit,worker,monitor}.sh`, `tests/T01…T15.R`, `audit/{independent,verify}.R`, `R/report.R` | Dry run, scheduler adapter, immutable receipts, independent recomputation and complete English report |

The named files are implementation targets. Only the plan and directory entry points are supplied in this handoff. Use `ua_acc_` as the function prefix and `acc131` as the schema version. Load a single arm by its manifest row. Avoid ambient switches that can change a saved fit.

### 1.3 Build protocol

**Hard boundary for every patch command.** Resolve the absolute sandbox directory under the run's build root and require a private marker containing the run ID and baseline digest. Clear inherited `GIT_DIR`, `GIT_WORK_TREE` and `GIT_INDEX_FILE`. Set `GIT_CEILING_DIRECTORIES` to the absolute parent of the disposable package copy and change into that copy in a subshell. Verify that Git cannot discover the enclosing KARST checkout from there. If a work tree is discovered, abort before applying any diff. Use absolute paths to the patch files. Do not run a patch command at the checkout root. Test this guard with an intentionally wrong directory and a disposable marker pointing to a different run.

1. Hash production paths, the old study source, Git status and installed KARST paths before building. Check package version, compiler, TMB, Matrix, R, BLAS, OS, loaded library paths, threads, seeds, lockfile and image digest. Any difference from BASE in package code is a preflight discrepancy. Preserve user changes. Resolve the discrepancy before comparing versions.
2. In a new run unpack `git archive "$BASE"` to a temporary tree under `build` using a package-only allowlist derived from the tracked package and `.Rbuildignore`. Include configure files, headers, R, src, man, inst, data and tests when present. Exclude dev and any untracked bytes. Verify package inputs by tree manifest. Create independent `baseline`, `patched-off` and `research` copies with private libraries. Make edits to disposable copies and generate ordered unified diffs with paths relative to package root. Store the diffs under CODE/patches. Never apply them to ROOT.
3. For each patch in ordinal order verify its SHA and prerequisite digest. Reject absolute paths, renames outside the allowlist, symlinks and undeclared files. In the disposable copy run `git apply --check` then `git apply` on that patch before checking the next. Record old/new tree digests. A second build from an empty root must regenerate identical source bytes. Reverse the stack on a fourth disposable copy and recover BASE. A disabled switch must take the old code path.
4. Use `R CMD INSTALL --preclean --library=<private-lib> <copy>`. Launch fresh `Rscript --vanilla` processes, pin `.libPaths()`, check `find.package("karst")`, version and normalized DLL path, and record the binary digest. Keep baseline, patch, alfak-dev and alfak-main separate. A namespace already loaded from the wrong library is fatal. Compare outputs across processes with canonical node ordering. Never attach two builds of the same package to a session.
5. Run package regressions in the disposable trees. Check disabled-mode U0 including graphs, statuses, solutions, predictions, random seeds, posterior and saved-object reconstruction. Require identical discrete outputs, bitwise numerical equality on the same deterministic build where specified, and a separately reported maximum absolute drift ≤1e−10 for cross-build floating-point output. Recheck protected digests at each gate and final close. Roll back by selecting the recorded prior build, never by resetting the user's checkout.

### 1.4 Separation of duties and input contract

Run guarded readers following [boot guard](karst_next_20261205_1433/R/kn_boot_guard.R) and [split guard](karst_next_20261205_1433/R/kn_split_guard.R). Set the approved paths before launch. Source the strict boot guard before any other R code, then import dependencies. Install the split guard last and assert that no later source replaced it. Read split-bearing tables only via approved development readers. Test direct read, non-development row, mixed split, path alias/symlink and unregistered root. All five must fail closed. Preserve original access rules. A new output root needs a narrow write allowlist in the new wrapper.

- The generator alone knows seeds, condition, simulator, truth and original dates. Write a masked train record with opaque random ID, ordered karyotype labels, counts, relative times, allowed β, declared controls and independent method seed. Validate integer nonnegative counts, finite strictly increasing times, consistent dimensions and unique keys. Reject entirely empty columns. Preserve singleton rows and all positive final counts.
- `fit(train,spec,seed)`, `map(fit,train,spec)` and `forecast(map,start,beta,horizons,seeds)` declare `needs_truth=FALSE`. No condition, rate ID, generator, true landscape, future samples, held-out day labels, reference map, truth-derived query list or study directory access. O receives β as an input only. Use distinct restricted directories for generation, fitting, scoring and audit. Blind the filenames and identifiers too.
- Freeze the fit, map, ordered keys, selected history, forecast and seeds before any query of evaluation nodes. A read-only `predict_saved(state,keys)` must be invariant to order, duplicates, batching and unrelated queries. Training features and knots cannot expand at query time. Hash objects before and after query. Change hidden labels, future targets and truth in a test copy and demand identical method outputs. Score in a separate process. Record which outputs are native, interpolated, outside-domain, uncovered or recovered.

## 2. Sampling and the full historical landscape census

### 2.1 Build the registry before taking a sample

Create `conditions.tsv` with one row per distinct historical generator setting and `aliases.tsv` with one row per historical name/source. Resolve the union of historical plans, generator functions, code-generated design tables, development manifests and published report row labels. Record lineage even when records cannot be reused. Reconcile both anti-joins. Compare the implementation with [kt_conditions](karst_next_20261205_1433/R/kn_tables_lib.R#L49), [component definitions](karst_next_20261205_1433/landscape/code/sim/landscape/landscape.R), [gating and driver code](karst_next_20261205_1433/landscape/code/sim/landscape/kn_landscape.R), [coupling](karst_next_20261205_1433/R/kn_l2d_cpl_landscape.R) and the versioned condition builders used by later runs. Do not rely on a hand-typed list or the six TRJ display labels.

| Source block | Expected expansion | Required detail |
|---|---|---|
| M-G single scale and flat | 4 + 1 | `G-w0p2, G-w0p4, G-w0p8, G-w1p6, N-flat`. Keep 0.8 distinct from the other three L2d wavelength checks |
| M-G global | 3 | J=2,3,4 components with a global mixture |
| M-G patchy | 18 | J=2,3,4 × patch length 2,4,8 × gradual/sharp boundary. Retain gating, scaling and heights |
| M-G variants | 3 | `MG-cont-P4-g`, `MG-J3-P4-g-eqh`, `MG-J3-P4-g-match`. Continuous scales, matched heights and matched strength are separate mechanisms |
| M-F structured | 7 × 4 = 28 | A additive optimum, E pairwise epistasis, D dosage balance, P competing peaks, K multistate NK, T three-way epistasis, S limiting-subunit saturation. Per family retain c1 and c2 and their gradual and sharp P4 mixtures |
| M-D drivers | 2 × 3 × 2 = 12 | Background G-w0p8 or MG-J3-P4-g, chromosome, context or isolated effect, multiplier 1.3 or 2. Track positive and negative realized effects |
| M-X cross-family | 6 | Every unordered pair of G,T,K,S with the specified component levels, P4 gradual. Preserve the registered ID order |
| L2d coupling | Separate extension | `cpl` with straight and four calibrated levels, matching `cpl-chr` event variants and the `cpl-hng` hinge twin built at −0.25. No invented event twin for hng. Include the pure GRF cross-check and original non-event/event denominators |
| TRJ and UA | Linked views | Single scale, global mixture, patches, three variants, structured, drivers and flat. Retain own chr/ctx/iso, bg-G and bg-MG, and every additional driver combination in the actual UA tables. Map every display row to its conditions |
| Earlier sparse and own rounds | Separate extension | [Sparse two-point GRF](../benchmark/sparse_two_timepoint/landscape.R) including λ=0.2,0.4,0.8,1.2,1.6. Reconcile all eight core and six stress scenarios including short 30/60, two shifted and two turned cases. Include [driver and paired background](driver_landscape_20261204_1610/PLAN_Ver2.md) with each original timing, control and multiplier, and [beyond-prior](beyond_prior_20261205_0433/PLAN.md) aliases |
| D1 non-GRF | Independent historical extension | [D1 family generator](R/families.R) and [D1 runner](phase0/d1_families.R). Retain rough Mount Fuji (RMF) set 2 with top 1.0, slope 0.015, noise SD 0.02 and eight summit steps. Show the earlier set 1 with slope 0.05, SD 0.06 and four steps as a saturation stress. Include integer-lattice NK set 1 with mean 0.55, SD 0.25 and K=2. Its interaction order and the time count are different fields. Keep this constructor distinct from the later multistate NK |
| Remaining historical simulations | Enumerate, never infer from a nickname | Reconcile paper ABM, varyMisseg, e1 passage, e2 replacement, e3 neutral, e4 rate mismatch, historical non-GRF, altered-founder and any simulated noise or ploidy branches that actually have a defined map. Preserve scenario, observation error and rate as separate factors. An analysis of patient data is ineligible. Simulations requiring forbidden material stay blocked |

For M-F validate the exact parameter pairs A `3@1.6 / 8@0.4`, E `10@1.6 / 40@0.4`, D `weak@0.8 / strong@0.8`, P `near@1.6 / far@0.4`, K k1/k4, T `4@1.6 / 12@0.4` and S disjoint/shared. Use the original level files and scaling constants. Preserve M-X G:0.4, T:12@0.4, K:k4, S:shared. For coupling check variance share 0.6, solve and qualification draws 4,000 each, original founder, selection, independent qualification, hinge location and calibrated slopes. Reproduce a known development fixture per constructor. Never reuse truth to tune a fitted trend.

**Census tests.** Check the [eleven coupling IDs](karst_next_20261205_1433/R/kn_l2d_cpl_tables_Ver2.R#L64) as five event-free settings, the five matching chromosome ×2 settings and one hinge twin. Reconcile [v4 allocation](karst_next_20261205_1433/R/kn_tables_v4.R) including active t0 days 30 and 60 and the original r1 subset. Keep its seed-dependent rate draw intact when reproducing history. The crossed-rate expansion below is a new experiment.

Read the [earlier benchmark configuration](../benchmark/sparse_two_timepoint/config.R#L101) to enumerate the eight core depth/time designs. They are 50/50 at 180 days, 200/200 at 180 and 360, 500/700 at 360, 100/3000 and 3000/100 at 360, 500/700 at 1080, and 500/700 at 360 with bottleneck 200. The six stresses are 500/700 at 30 and 60, plus 500/700 and 3000/100 at 360 for both shift=0.5 and turned=1. For the changed landscapes use the post-change map as training-period truth. Check the D1 original six landscapes × eight core designs per active family before constructing a larger independent supplement. This historical timing panel does not replace the harmonized two-, four- and eight-input tests.

**Inventory invariant.** The referenced constructor has 75 unique conditions, including 14 flagged `sealed_only` (eight T/S rows and six M-X). Verify by code. Archive expected names and flags. No reading or regenerating the protected split, guessing its seeds, changing a flag or relabelling a condition to bypass a guard. Where the governing partition permits an independently generated development analogue of a public mechanism, register it under a fresh namespace with exclusion evidence and report it as an analogue. Otherwise retain `blocked_by_split`. A missing authorized generator, missing parameter file, insufficient family count or unsupported truth formula has a different reason code. Block an unqualified “all historical landscapes evaluated” statement while any required type lacks an actual authorized test. Continue the allowed rows and report both the original and analogue coverage counts.

### 2.2 Expected rows and roles

Freeze a long table keyed by `source_id,condition_id,scenario_id,generator,rate_id,family_id,population_id,design_id,view_id,replicate,K,cutoff,horizon,method,beta_input,endpoint`. Materialize planned failure rows before running. Append the historical design and an explicit harmonized design separately. Identify identical aliases with a shared `experiment_key` and one computational record.

| Panel | Population and rates | Use |
|---|---|---|
| A | Historical own driver set, chr/ctx/iso × lit1 1.1e−4, lit2 4.9e−4, lit3 2.2e−3. Keep all historical backgrounds and effect sizes in the census. Preserve the original UA subset for primary weighting | Independent primary group A |
| B | Historical no-event coupled panel at lit2. Within one base, generator and design keep str, −0.50, −0.25, 0 and +0.25 together | Independent primary group B. Show each level and on/off hinge |
| C1, C2 | Background G and background MG separately, lit1–3 | False effects and forecast safety. Keep apart from genuinely flat controls |
| r1 | A, C1, C2 at 5e−5 | No-mismatch guard. Identical D/O runs count once |
| X | Every distinct allowed condition/scenario from §2.1, including historical extensions and all TRJ groups | Mandatory breadth comparison, locked before examining its results. No extra votes for overlaps with A/B/C |
| Stress | r4=2e−4, r16=8e−4 where defined, lit4=1e−2 and other historical rates where defined, plus original observation/selection stressors | Explicit safety and failure tables. Do not pool with lit1–3 or silently exclude extinction |

For X, first reproduce each original supported rate/generator setup. For the common comparison generate every supported type at lit2 and also r1/lit1/lit3 where the generator supports them. Keep B's historical five-level series at lit2. Run both `abm_karst` and `abm_alfak` whenever defined by that constructor. Unsupported combinations require documentation from the source or an explicit failed compatibility test. Do not confuse the ABM generating the data with the estimator or forecast engine. For an older generator with different units, derive its growth transform from its source and verify it independently on a one-node example. Use its native target in a separate panel if no common G exists.

**Required X design per supported condition × rate × generator.** Target at least 12 independent development families, selected or generated before inspecting scores. Use all nine T2 cells plus S4-d2 and S8-d2 on the same populations, both β inputs, both ALFA-K builds and all frozen controls. Include the window, budget and irregular designs of §11 at least at lit2 or the historical base rate if lit2 is undefined. If an old trajectory ends too early, create a fresh development population with the original mechanism and a sufficient record schedule, clearly labelled extension. Never manufacture a future by reusing a training snapshot. Preserve original-only designs in parallel. At least six usable families are needed for an interpretable descriptive interval. Twelve planned families do not establish universal superiority. Show `planned / attempted / native / common / use / analyzable` on every row. Present high-level summaries with equal weight per distinct condition within group. Keep flat, incompatible targets and stress panels separate.

### 2.3 Train, cutoff and target calendar

Take times in days relative to the first retained training sample. Keep absolute dates only for scoring audits. Use the historical [design formulas](karst_next_20261205_1433/R/kn_tables_lib.R#L186) and check the actual table.

| Training inputs | Days | Cells per date | Forecast target days relative to first training date |
|---|---|---|---|
| T2-i1-d1/d2/d3 | 0,11 | 65 / 220 / 640 | 22,37,81 |
| T2-i2-d1/d2/d3 | 0,26 | 65 / 220 / 640 | 37,52,96 |
| T2-i3-d1/d2/d3 | 0,70 | 65 / 220 / 640 | 81,96,140 |
| S4-d2 | 0,26,52,78 | 220 | 89,104,148 |
| S8-d2 | 0,26,52,78,104,130,156,182 | 220 | 193,208,252 |

Use the union of actual requested record days, including §11. Extend the original coupling generator's 140-day schedule in the new wrapper to at least 252 days after t0 for K8. Preserve t0 selection, population dynamics, cutoffs, passage conventions and RNG streams. Verify the shared prefix under extended scheduling. Split simulation, sampling and forecast random streams. Store complete future populations T_h and independent 640-cell draws Y_h according to the historical sampler at cutoff + 11/26/70. Flag invalid draws separately. Never replace a missing T with Y. For the historical TRJ replay use its own later sampled dates to point eight and its original seeds. Report TRJ separately.

### 2.4 Family allocation and sample freeze

1. Create edges linking a common underlying random field, seed or seed stream, ancestor, driver/control, transformed landscape, simulator, rate, trajectory, training draw, budget replicate or derived view. Use generator hashes and realized field fingerprints to detect aliases across seed namespaces. Connected components are `family_id`. Link before splitting, bootstrapping or fold assignment. Record one reason per link. Never count a different dataset ID as independence.
2. Mark all used UA, M2, L2d, TRJ, 2B and earlier development families, including derivatives. Verify exclusions with authorized metadata and guard receipts. E may overlap D and X with flags and deduplication. V must have zero overlap with all of them. Unproven provenance excludes a family from V.
3. Freeze E at 96 datasets. A takes 4 rates × 9 cells, cycling chr/ctx/iso. B takes six complete five-level groups at i1-d1, i2-d2, i3-d1, i1-d3, i2-d1, i3-d3. C1 and C2 each take nine cells cycling r1,lit1,lit2,lit3, offset the second by one. Reserve 12 TRJ stress rows for patchy and structured × lit1–3 × two. UA forecast E has 84 planned rows. Match constraints first, maximize distinct families next, balance available generators, break ties by SHA-256 of `acc131|E|` plus sorted dataset IDs. Log eligibility and every exclusion. Never split a quintet.
4. Separately freeze twelve **optimizer stress datasets** from authorized development inputs with no candidate scores. Use four A including low depth and lit3, one full B quintet, one C1, one C2 and one high-domain-size case. Include a short window and an off-hinge example. Resolve collisions by the same constrained hash order. These are distinct from the twelve TRJ rows. Add at most five failures per route for unit tests only.
5. D starts with the historical 338 pilot IDs and adds the remaining eligible used families, including no-map cases. Lock a fresh D supplement before scores to cover missing cells, minimum 20 effective families per A/B and six per formal guard. X uses a fixed expansion and the frozen candidate. No choosing replacements by performance. V is a separately registered fresh development verification batch under §12, never the historical sealed set.
6. For new populations use guarded adapters to [population](karst_next_20261205_1433/R/kn_population_task.R), [sampling](karst_next_20261205_1433/R/kn_dataset_task.R), [coupled population](karst_next_20261205_1433/R/kn_l2d_cpl_population_task_Ver2.R) and [coupled sampling](karst_next_20261205_1433/R/kn_l2d_cpl_dataset_task_Ver2.R). Record changed namespace, paths, IDs and days. Keep biological assumptions, viability, caps, step and sampling unchanged. Verify separate stream hashes and replay one permitted fixture per generator before expansion.

### 2.5 Frozen methods and ALFA-K parity

| Method | Contract |
|---|---|
| U0 | [Unmodified fit](../R/sparse-joint.R#L989), `birth_rate=1, birth_rate_log_sd=0.05, major_frequency=0.01, major_count=3, max_states=5000, min_cn=1, max_cn=NULL, shell_power=0.85, shell_sd=0.5, initial_state="balance", balance_sd=1, balance_level="fixed", balance_level_sd=3, history=NULL`. Retain original initial-frequency prior, calibration, outer limits 200/100 and inner maxit 200, tol 1e−10. Check the derived training maximum + 1. Automatic histories are dt plus allowed longer members of 30,100,300,1000,3000 divided by b0 using the package helper |
| K0 | U0 plus original [as_alfak](../R/alfak-compat.R#L367) with minobs=10, nboot=500, n0=5e4, nb=2e6, correct_efflux=TRUE, first_time=times[1], xval=FALSE and original sub-seed. Test a separate package-default call |
| R2 | U0 plus [F1b-m](karst_next_20261205_1433/R/kn_ua_fit.R#L61). Use `R_d ∪ supp(P0)` and all starting cells. `b_fc=(relative_fitness + fit$trend$reference$fitness)/max(2Pkk−1,0.05)` per node. Flag the floor. Keep original no-map failures. Apply this export to other fits as R2map(FIT) |
| NC, N0 | NC returns the final training composition P0. N0 uses unit division rates on `R_d ∪ supp(P0)` and the same engine, given β and full P0 even if R_d is empty |
| Nmatch | The candidate's exact ordered graph, start, β, engine, time step and paired seeds. Use constant b equal to the start-weighted candidate b_fc. Nonpositive mean invalidates the pair |
| N and T | [Historical informed controls](karst_next_20261205_1433/R/kn_e2_forecast.R#L124). N uses viable graph and true initial average division rate, with the arm's forecast β. T uses the true landscape, O only. Restricted reference process |
| AD and AM | Native alfak-dev and alfak-main estimates, predictions and forecasts as specified below. Neither an ALFA-K-format KARST map nor the ALFA-K ABM alone qualifies as an ALFA-K fit |
| Candidate | One recorded fit plus one map/export policy, including any deterministic rescue and fallback. Record the contribution of each component |

P0 is the normalized positive final training column. Compute R_d with [kn_e2_Rd](karst_next_20261205_1433/R/kn_e2_lib.R#L39) from total counts ≥10 and its first and second neighbours. Use exact copy-number limits and canonical ordering from that helper.

**ALFA-K protocol.**

1. Use [the fit adapters](karst_next_20261205_1433/R/kn_e2_fit.R#L93), [build and kriging helpers](karst_next_20261205_1433/R/kn_e2_lib.R) and [forecast adapter](karst_next_20261205_1433/R/kn_e2_forecast.R). Resolve `f93b2d2` to the verified full alfak-dev build from the historical image. Pin alfak-main `4ad82b0c1a3a3d246222f4e910d79c51fededf61`. Require provenance, binary/library paths and formal signature checks. Missing builds block their comparisons. Do not substitute a newer release or collapse the two.
2. Pass identical training counts, day-valued column names, masked input, β, K and dates. Construct `yi=list(x=data.frame(counts,check.names=FALSE),dt=1)`. Both use minobs=10, nboot=45, n0=5e4, nb=2e6, pm=beta. AD calls `alfakR::alfak(yi,dir,passage_times=NULL,...,correct_efflux=TRUE,landscape_data_output=TRUE)`. AM passes the times vector as third argument, with neither extra option. Use a unique empty task directory and seed. Archive warnings, successful table rows, excluded karyotypes and fit failures.
3. Use native finite landscape means first. For missing queries use the saved AD kriging mean or AM's documented reconstruction from `bootstrap_res.Rds` with fixed seed. Keep `table / kriging / kriging_reconstructed / unavailable` flags. Report table-only and table-plus-interpolation results, coverage and core frequent nodes. Never use KARST to complete ALFA-K. Never assign zero SD to an interpolated point.
4. Verify each build's scale by tracing the reference adapter through table, efflux handling and ABM consumption. Keep a native historical H replay and a separate map-as-deployed comparison. For the latter use the actual division-rate map fed to the common engine for **all** methods, including R2 and the candidate. Apply §3 G to this map on matched evaluable keys and label it `G_map`. Compare native KARST G to U0 separately. Do not infer a missing latent ALFA-K log birth or undo an unknown correction. If a scale cannot be justified, mark that comparison unavailable and retain documented historical metrics and forecasts.
5. For K4/K8 prove that all columns and their actual times enter each fit by tracing the adapter, inspecting intermediate records and perturbing an informative internal column in a disposable fixture. Include an irregular gap test. If the build cannot consume a view, record `unsupported_K`. Run a separately labelled first/last-only ALFA-K comparison against both KARST first/last and full K, keeping cutoff fixed. It cannot pass a same-K claim.
6. For forecasts run every method's native map with its retained starting cells under the **same** verified AD `predict_evo` ABM engine, seed list, β, schedule and replicate count. Also run a common-start, common-key diagnostic with rates held fixed. Report lost mass and map coverage. Refit or repropagate every mismatched historical artifact. Never reuse a different design's predictions. Check matched budgets as a sensitivity if bootstrap effort affects ranking. Document actual CPU per fit and forecast.

## 3. Scoring contract

### 3.1 Native, historical and delivered landscapes

Save per node `key, observed, in_domain, major, dropped, log_birth, b_native, P_self, net_native, b_fc, floor_flag, prediction_source` with a unit dictionary. Keep the native posterior-mode estimate `b_native=exp(log_birth_mean)` apart from bootstrap averages and floored forecast exports. Never invert a floored rate to infer latent birth. Use [the transition kernel](../src/karst_core.h#L101), [truth construction](karst_next_20261205_1433/R/kn_run2_truth_lib.R#L106) and [historical transform](karst_next_20261205_1433/R/kn_l2d_m1_score_Ver3.R#L130) for separate checks.

```text
Pkk(k,β) = product_c chromosome_transition_probability(k_c,k_c,β_c)
v(k,β,generator) = 2 Pkk − 1 − I(generator == abm_alfak) mean_c(β_c)
G(b,β) = log1p(δ b v) / δ
netPkg = b (2 Pkk − 1)
H = historical prediction and nodes$rate on the historical centering convention
B = b_native versus nodes$fitness
G_native = G(b_native,β_given) versus G(b_true,β_true)
G_map = G(b_fc,β_given) versus G(b_true,β_true)
```

Use the same applicable generator transform on both sides. δ is the generator's physical step, never the selected forecast step. Check vector rates explicitly. Record model-native `log1p(δ netPkg)/δ` separately. H compatibility uses the old adapter and old missingness treatment only in the replay. G_native is the primary KARST numerical and directional score, including the locked native outside-domain rule. G_map measures what is actually delivered to the propagation engine and is compulsory against AD and AM. A graph-only gain leaves the native score unchanged. Invalid truth is a target exclusion with reason. Illegal predicted rates or log arguments are method failures.

On the scoring side decompose G error into `G(bhat,βgiven)−G(btrue,βgiven)` and `G(btrue,βgiven)−G(btrue,βtrue)`. Difference each term across an edge. Store both squared terms and twice the product. Check exact reconstruction to 1e−12. A 22-chromosome all-2 parent and one 2→3 change, b=1→1.002, β=0.0022, δ=0.1, abm_karst, should show a positive historical rate difference near 0.001818 and negative G near −0.002184 per day. Compute full precision independently.

Use a fixed benchmark per training view from [Run 2](karst_next_20261205_1433/R/kn_run2_truth_lib.R#L43). Retain all observed d0 and up to 2,000 d1 and 2,000 d2 nodes under the original deterministic sampler. Include the same truth-valid benchmark keys for all methods. At d0 use total training counts ≥5 as reference weights proportional to count, else all positive counts. For each side subtract its own weighted mean on those identical keys. Use all training times for same-K comparisons and the common endpoint subsets of §11 for across-K comparisons. Never silently renormalize around a missing positive-weight key. Report uncentered level errors separately.

### 3.2 Numerical and directional accuracy

1. Use [km_edges and km_edge_truth](karst_next_20261205_1433/R/kn_measures.R#L237). Require both endpoints in the benchmark, both truth-valid, at least one observed endpoint and L1 distance one. Canonical direction hi minus lo, unique unordered pair. Compute U0 domain and major flags once from training, including on U0 failure. Keep candidate tags separately. The paired mirror diagnostic does not add edges to the main score.
2. Write truth step t and estimate p. Primary error is `sqrt(mean((p−t)^2))` per dataset. Also report d0/d1/d2 node RMSE, MAE, signed bias, P90 absolute error, ratio to a constant map, d0 Spearman, last-count-weighted error, major ranking, 70(p−t), SSE share and positive/negative slope. Separate inside/outside fitted domain, seen/unseen, dropped, driver type, hinge distance, major status, depth and true effect size. Report unweighted errors and denominators alongside weighted summaries.
3. Define BA as half the sum of recalls for true positive and true negative edges. Zero prediction or abstention misses a nonzero edge. Missing estimates remain failures. Show raw sign accuracy, coverage, abstention, positive and negative recalls, confusion matrix, balanced accuracy at |t| ≥0.005/day, and always-positive, always-negative and zero baselines. Report favourable alternative recall oriented major→neighbour on edges with exactly one U0 major. Keep both-major edges once in the main table and both orientations at half weight in a sensitivity.
4. Derive the true large-step threshold per dataset and target via `km_theta` as max(3 median |t|, 0.005/day), inclusive. Use [km_detection](karst_next_20261205_1433/R/kn_measures.R#L349) for declared large effects. Report recall, precision, PR curve, under- and overestimation, zeros, sign reversal and `R_large=sum(pt)/sum(t²)`, plus the same slope on small steps. Keep `wrong = pt<0` and `wrong_or_zero = pt≤0` distinct. Show H/B/G sign-transition tables.
5. Replay [M2](karst_next_20261205_1433/report/REP_UA_M2_Ver2.md#L64) on the unobserved member of an opposite gain/loss pair around a major where only one side has training cells. Require ≥20 qualifying cases from ≥3 datasets per base, pool within base then average bases equally. Preserve old H verdict. Repeat on fixed cases with G-derived large effects. Report all-edge family results separately. Never infer benefit from a shift from wrong to zero alone.
6. For flat and any zero-variance target report absolute error versus its actual truth, estimated spread, false large signals and forecast loss. A constant b may yield nonconstant G through Pkk. Determine flatness per target. With no true positive or negative class BA is NA, never 0.5 or 1. A zero reference error gives NA ratio and an absolute difference, with an equality branch only if both are zero within 1e−12.
7. For ALFA-K publish fixed-universe completeness, paired finite-key results, historical missing-value conventions and a prespecified usable-landscape sensitivity. For the latter substitute a centered constant map for unavailable estimates, flag all substitutions and score missing directions as missed. Do not manufacture native success. Use a common reference set or mark a centered comparison unavailable. Show matched coverage so different extrapolation domains cannot buy a win.

### 3.3 Uncertainty

Rebuild [the posterior](../R/sparse-joint.R#L270) at fitted scales with expected observations, zero balance residual via saved offsets and appropriate series offsets. Keep mode, factorization, solver indices and linear functionals. H has both original model and original [calibrated](../R/sparse-joint.R#L382) intervals with floor 0.009 b0(1+shell) and relative deficits 0.6 observed and 1.1 unobserved. Do not transplant these numbers onto G.

For latent vector z let J_i be the derivative of log b_i including trend, anchor and outside-domain terms. Let `a_i=b_i v_i/(1+δ b_i v_i)`. A centered G row uses `l_i=a_i J_i−sum_j w_j a_j J_j` and variance `l_i Σ l_i'` plus unobserved innovations propagated through the same contrast. Use the difference of two rows for an edge. Reuse innovations by node and interval, include cross-covariances and self-centering, and use blocked sparse solves. No dense full-domain inverse. Report conditional model intervals ±1.959964 SD, coverage, width and computable fraction at d0/d1/d2 and by large effect. For L-OUT label them conditional on fitted ℓ and add §5.4 sensitivity. No symmetric Wald interval for a level at zero.

Verify small cases against dense inversion and finite differences to absolute 1e−8 or relative 1e−5. Stop interval claims for nonpositive information, unexplained negative variance or missing covariance in a primary stratum. In a separate rate sensitivity refit at r1 and lit1–3 independently, sort by sign consistency, minimum absolute standardized effect then key, and plot error at 25/50/75/100% coverage. These curves cannot select β or be called confidence intervals.

### 3.4 Predictive accuracy, support and failure flows

- Before opening targets enumerate all allowed maps and references, including potential Q4, rescue, ablations, AD/AM, both β arms and the [old support](karst_next_20261205_1433/R/kn_e2_lib.R#L60). Let U* be their union with U_old. On the scoring side form `S_h=U* ∪ supp(T_h) ∪ supp(Y_h)` per dataset. Match and hash identical S_h for all comparisons. If D adds a map, increment the support version and rescore every stored q. Lock V before outcomes. An undeclared nonzero prediction key is an integrity error. Old aggregate outside-mass counts cannot reconstruct the full support.
- Use the actual final training composition and each map's prescribed retained start. Normalize each surviving replicate separately, then average frequencies to q. Track extinction and surviving replicate count at each horizon. All extinct means no native prediction there. With complete target frequencies p, `qs_i=0.99 q_i+0.01/|S_h|` and `LS_h=sum_i p_i log(qs_i)` in natural log units per cell. Higher is better. Repeat using Y_h. Never average replicate log scores. Verify [fm_log_score](karst_next_20261205_1433/R/kn_forecast_measures.R#L154).
- Partition keys into original R2, newly included and remaining. For each group g let P_g and Q_g be total p and qs. The mass contribution is Σ P_g log Q_g, the within-group contribution Σ p_i log(qs_i/Q_g). Empty groups contribute zero. Reconstruct LS within 1e−12. Report target mass on graph, retained initial mass, W1, TV, similarity, change-vector angle/cosine, predicted/observed movement ratio, major absolute frequency error, and `K_h=log sum_i w_i exp(h e_i)−h sum_i w_i e_i` using stable log-sum-exp, common truth-frequency weights and b error e on ≥2 comparable nodes. Keep units explicit.
- Add a held-out landscape view by evaluating the saved predictor on karyotypes absent from **all** training samples but present in T_h. Report truth-weighted and unweighted native/map G errors, coverage and signs on valid edges to observed nodes. Split d1/d2/farther and future-only high-frequency nodes. Treat an empty set as undefined. This measures generalization to new karyotypes. Predicting future population composition is a different endpoint. For a known time-varying scenario report effective date and the specific future truth, with no static-law extrapolation claim.

| Flow | Denominator and rule |
|---|---|
| Legacy | Original IDs, support, starts and settings, used only to reproduce a stated historical number |
| Common native | Both methods native at all three horizons. Also give per-horizon intersections and a common intersection across candidate, R2, AD, AM. Lock memberships before comparing scores |
| Rescue | Neither, old only, new only, both. Report new-only gain against available N0 and NC, plus native landscape and sign errors |
| Use | Every legal dataset-horizon. On a scientific forecast failure use N0 then NC, identically for each deployable method. Keep original status and fallback rate. A forbidden read, missing target, incompatible build, unsupported K or software error cannot be converted into a successful fallback |

**Movement checks.** FC-H replays the [historical algorithm](karst_next_20261205_1433/R/kn_ua_2a2_score_Ver2.R#L160) with W1(P0,Y_h) and W1(x_method,q_h). Preserve its old N lower bound >0 and K0 rejection only if upper <0 and estimate <−0.03. FC-C first freezes eligible O K0 IDs. Set `J=supp(P0) ∩ keys(K0) ∩ keys(candidate) ∩ keys(N)`. Repropagate all three from xC=P0[J]/sum(P0[J]) with fixed maps, including the original N level, and paired seeds. Compare W1(xC,Y_h) with W1(xC,q_h). Also report W1(P0,Y_h). Use U0 majors in J and complete future frequencies for [major error](karst_next_20261205_1433/R/kn_ua_s2a_units_Ver2.R#L11). Compute S as weighted midrank Spearman per horizon, equal total weight per family, then average horizons. Recompute ranks on every family draw. Require ≥6 families, ≥20 usable units per horizon, ≤5% missing and nonconstant distances. Empty J is unavailable. FC-U reports full-start, actual-start, rescued and fallback movements and excluded mass. Run pairwise common-start diagnostics for AD and AM separately from FC-C.

### 3.5 Aggregation and readability

Pair on immutable input/target hashes, family, population, view, design, K, cutoff, horizon, generator, rate, seed block, engine, step, replicate count, start convention, support and metric. A contrast manifest explicitly identifies fields allowed to vary. Reject many-to-many joins. Inside a dataset require at least five eligible nodes or edges for the corresponding main statistic. Preserve tiny groups as descriptive counts. Average the three horizons within dataset first for common native. Use all legal horizons for use and give the complete-triple sensitivity. Take dataset RMSE before averaging. Average equally over population repeats within design, designs within driver or coupling, then driver/level, rate and simulator within family. Require complete B quintets. Remove unmatched cells symmetrically, expose lost weights and give complete-block sensitivity.

For BA allocate each edge its dataset weight divided by eligible edge count. Accumulate weighted hits and totals per class inside family, requiring ≥5 distinct edges in each sign class. Missing classes remain NA. For ratios use `exp(median_f(log(error_candidate,f/error_reference,f)))`. For differences use `median_f(score_candidate,f−score_reference,f)`. Keep exact zero ratios separate for a zero numerator and positive denominator. Never subtract marginal medians. State whether a table uses family counts or target-unit counts.

Freeze 10,000 stratified whole-family draws with common multiplicities across methods, generators, rates, shared groups and horizons. Stratify by design coverage pattern, merge singleton patterns into an explicit remainder. Recompute nonlinear statistics, assigning distinct instance IDs to resampled copies. Use R type 7 two-sided 95% percentile intervals, log ratios before back-transform, ≥9,900 valid draws. E needs ≥3 paired families for screening, ≥6 for intervals. D/V require ≥20 and ≥80% of planned families per primary endpoint in each A/B group, ≥6 per guard and all extra M2/FC criteria. Report NA, count and reason before a threshold decision. Insufficient evidence cannot pass.

## 4. P0 — baseline and error localization

1. Inventory every historical dataset, record, build, hash, training view, fit source, map, start, truth, forecast and warning. Select at least one successful, no-map, no-start, D, O and coupling case. Reproduce legacy U0/K0/R2/N/T where applicable with original library and seeds. Compare counts, keys, LS, movement S, major errors and verdicts. Preserve missing artifacts with reasons. Bridge old builds to the current pinned baseline separately.
2. For the 338 pilot datasets enumerate at most 1,014 default, balance_free and initial_free references. Follow [the old routing](karst_next_20261205_1433/R/kn_ua_2a2_fit.R#L108), `state$fit`, `fit_source` and [refit branch](karst_next_20261205_1433/R/kn_ua_2a2_lib.R#L166). Only some paths persisted a separate file. Read the prior SD from settings, never the posterior diagnostic of the same name. No silent refit in this inventory. Record reconstruction depth, selected history and actual prior.
3. Pair each alternative with default then intersect all three. Store full right/wrong/zero/missing 4×4 transitions by A/B, rate, cell, observed-side sign and true large-step sign. Show wrong→right, right→wrong, zero transfers and amplitude. Skip G with explicit reason if native inputs are missing.
4. Recompute E U0, K0, R2, N0, NC, Nmatch and AD/AM sanity fixtures. For every major star let e_mj=p_mj−t_mj, a_m=mean_j e_mj, shift_m=a_m², within_m=mean_j(e_mj−a_m)² and `F_shift=Σ n_m shift_m / Σ n_m(shift_m+within_m)`. Reproduce MSE within 1e−12. Denominator zero gives NA. Show symmetric half-sums and half-differences, both-major overlap, rank, near-null directions, shell support, low counts, dropped starting mass and β error decomposition. A star decomposition does not establish a causal mechanism.

**G0.** Produce `inventory, lineage, missing, replay, m2_transitions, shift, baseline` tables and pass T01–03, T08, T10–12. Allow cited-only legacy evidence if records are genuinely absent. Stop for a mismatch on identical inputs, unresolved support/timing, an invalid baseline or split ambiguity.

**Common E screen.** For each D-input A/B group compare to the direct parent and show total change versus U0/R2. A signal is edge G RMSE ratio ≤0.98, ΔBA ≥0.02, common-native ΔLS ≥0.02 or the specified rescue criterion in at least one group. Reject severe harm in either readable group versus baseline if ratio >1.05, ΔBA <−0.02, favourable recall drop >0.03, native ΔLS <−0.04, native failure increase >5 percentage points (pp), background false large increase >3 pp, or O/r1 edge ratio >1.05. Reject new numerical defects independently. Unreadable secondary M2 cells go on the D checklist with raw counts, never a pass. One support supplement is allowed only if prelisted before results. Rank passing fits by worst-group RMSE ratio, then worst BA, then complexity. Rank map policies by worst ΔLS, then worst 70-day ΔLS, then graph size. Ties within 0.005 go to fewer modules, lower cost and lexical arm ID. Retain at most one simple and one demonstrably complementary combination per route.

## 5. P1 — initial state, trend and the fixed-rate boundary

### 5.1 Baseline invariants and fit matrix

Patch only the private versions of [domain selection](../R/sparse-joint.R#L35), [problem construction](../R/sparse-joint.R#L560), [fit entry](../R/sparse-joint.R#L989), [convergence](../R/sparse-joint-convergence.R) and [pair template](../src/sparse_joint_model.h#L58) as specified. Hold counts, major set, domain, β, daughter kernel, edge ordering, depth offsets, b0, observation likelihood and forward equation fixed. Record `Pii + r_kept + L = 1` per daughter and column sum `b_i(1−2L_i)` of `(2Pᵀ−I)diag(b)`. L includes excluded transitions. Validate this separately from finite-time approximation error.

| Arm | History | Balance level | shell_sd | Added penalty |
|---|---|---|---|---|
| M00 | auto | fixed | 0.50 | none |
| M10 | auto | signed free SD 3 | 0.50 | none |
| M01 | auto | fixed | 0.10 | none |
| M11 | auto | signed free SD 3 | 0.10 | none |
| M10s, M11s | auto | signed free SD 1 | 0.50, 0.10 | none |
| S | auto | fixed | 0.50 | S1 |
| M*+S1 | auto | best passing non-S M settings | inherited | S1 |
| L0, L1 | max(dt,1000/b0) | fixed | 0.50 | off, on |
| L2, L3 | same as L0 | one outer ℓ ≥0 | 0.50 | off, on |

Run on E UA T2 at both D and O, deduplicating r1. TRJ uses U0 and shortlisted fits only. Store every attempted history, objective, convergence, iterations, restarts and selector. Preserve the public SD=3 even though a missing internal setting can fall back to 1. For each auto arm also compare at M00's selected history on the same input and β. Reuse an already evaluated history. Estimate M10−M00, M01−M00, M11−M10, M11−M01 and the difference-in-differences on log ratios or differences. Fit M*+S1 when M* differs from M00 even if S alone is weak. Compare long-history L0 to M00, L1−L0, L2−L0, L3−L1, L3−L2 and interaction. Do not stack signed and one-sided levels. Initial-free stays a replay only.

Use §8's validated history mask **before** fitting L. An unsafe long-history cell takes M00 under a fixed rule based on supplied β, b0 and duration. Report trigger and fallback counts. Unverified cells retain the original branch, marked unverified. Disable L if no applicable cell remains. Test 3000/b0 only as sensitivity.

### 5.2 Soft trend constraint S1

Build the entire current design X first. For each training major m and chromosome enumerate both ±1 neighbours. Require both legal, in domain and non-major, irrespective of observed counts. Form C_m as the mean design row over all retained neighbour endpoints minus X_m. Omit empty majors. If no row survives, add exactly zero. Pass `n_s1,C_s1,s1_tau,s1_epsilon` to each template.

```text
u_m = C_m coef
s(u) = 0.002 log(1+exp(u/0.002))
penalty = 0.5 mean_m [(s(u_m)/0.02)^2]
```

Use AD-safe log-space addition. Add once per landscape as a fixed auxiliary observation, after coefficient priors. Save the paired counts, C rank, u and penalty. Rebuild C for every changed basis and fold. Check the single-major symmetric U0 case against shell plus mean eligible curvature. Multiple majors and no-Q designs use the actual matrix. This constrains mean trend, with no hard bound on any realized residual edge. Do not rank different penalties on their raw objectives. Test τ=0.015 and 0.03 only on the twelve locked stress inputs.

### 5.3 L-OUT is the primary L2/L3 estimator

For fed non-major j use the existing log-sum over parents and replace the balance residual by `zeta_j−log_start_j−ℓ−balance_offset_j`. Share **one** scalar across all eligible initial residuals of a fit. Never shift an unfed prior, net, self probability, mutation kernel, forward log_n1, observed column, graph or forecast β. If there are no fed states fix ℓ=0 and omit its parameter and density. Signed M arms retain the legacy random level. Reject combinations of both.

For fixed scale vector λ, let F(λ,ℓ) be the original Laplace negative log marginal objective over the remaining latent variables, including the original scale penalties but excluding any prior on ℓ. Optimize `F(λ,ℓ)+ℓ²/2` jointly over active λ and ℓ≥0 by `nlminb`. Use the half-normal constant log(sqrt(π/2)) once if normalized densities are stored. No transform or Jacobian. This is a penalized marginal MAP conditional on the chosen history. With likelihood exactly flat in ℓ the unique optimum is zero. Weak but nonconstant information can move it above zero. No guarantee of zero false activation in noisy samples.

**Implementation checklist.**

1. In `sparse_joint_problem` introduce an explicit level role `fixed / signed_random / nonnegative_outer / transformed_stress`. Reuse the scalar `balance_level` for L-OUT. Leave it free in TMB map and remove it from `random`. Keep zeta, g, coef and the applicable depth/state terms in the inner problem. Add half-normal cost once via the template or the outer wrapper, never both. Check that the signed normal prior is disabled only on L-OUT. Report random dimension and sparse Hessian nonzeros. Removing the scalar can change factorization cost. Measure it.
2. Create an indexed parameter layout from the actual TMB outer vector, including repeated `log_scale` names and free-scale positions. Save unique slot labels, groups and order. Assert one-to-one correspondence. [Scale bounds and optimization](../R/sparse-joint-convergence.R#L211) use the old log-scale limits only on their own slots. Set the level lower bound to 0 and upper bound to +Inf. Start at 0. Adapt restarts, fallback, compass search, finite differences, convergence diagnostics, report labels and bounds to the mixed vector. Use finite proposal lengths for an unbounded coordinate. No blanket clipping into the log-scale interval.
3. At the lower bound require right derivative ≥−tolerance, compare a forward finite difference and the projected gradient `x−project(x−grad)`. Use the original scale checks and a normalized projected residual ≤1e−5 for ℓ. Verify outward infeasible steps are never evaluated. Compare against a scalar constrained search at fixed scales. Re-evaluate the final objective to refresh the conditional mode before saving.
4. Replace [the whole-vector assignment](../R/sparse-joint.R#L1320) with `log_scale[free_scale] <- optimum$par[layout$scale]`. Store `ell_hat,exp_ell,ell_boundary,kkt,level_role,outer_layout,outer_values` separately. Rebuild [saved problems](../R/sparse-joint.R#L636), expected-count posterior, xval, calibration and prediction with the correct ℓ and offsets. Fix the fitted level when computing the conditional Hessian. In a genuine held-out refit re-estimate it from training only. Never extract ℓ from a random-mode vector. Test profiles, no-free-scale and no-fed fixtures and serialized round trips.
5. Expose only the frozen estimator in ranked arms. Store the profile, objective components, boundary hit and signed free comparison in the stress ledger. No substitution of a sample-dependent L-IN winner.

### 5.4 Boundary and integration experiments T04-L

- **L-IN diagnostic.** Transform ℓ=softplus(u). In the u density add `ℓ²/2 + log(sqrt(π/2)) − log(sigmoid(u))`. A flat likelihood gives `ℓ(exp(ℓ)−1)=1`, ℓ≈0.80647 and exp(ℓ)≈2.24 at the u mode. Reproduce it to 1e−6 against an independent root solver. This coordinate effect does not imply the same numerical bias in a fully integrated posterior or in every fit. Never identify the transformed mode with a posterior mean or median.
- **L-INT reference.** At common fixed λ, refit the remaining random mode and Laplace correction at each fixed ℓ. Integrate exp(−F−ℓ²/2) in ℓ with stable subtraction of the minimum objective. No second Jacobian. Start [0,8], double upper limit to 16 and at most 32 until relative normalizer and absolute median changes are each <1e−5. Record tail mass and quadrature error. Check the flat-prior median 0.67448975 and mean sqrt(2/π) independently. Use a dense grid plus scalar minimizer for the **mode**, separate quadrature for posterior moments and quantiles. Compare mode to mode and median to median only.
- **Stress design.** On both L2 and L3 run L-OUT starts 0,0.01,0.5,2.5, L-IN starts inverse-softplus of the three positive values, and L-INT on the same twelve datasets. Include analytically flat F, a near-flat slope of both signs, zero and nonzero known-level convex likelihoods. For a quadratic likelihood with center a and variance v the target mode is max(0,a/(1+v)). Require flat ℓ≤1e−8, analytic-mode error ≤1e−6 and fixed-scale profile-mode error ≤1e−4 on identifiable cases. Reject unresolved KKT failures or a missing boundary solution. Compare approximate L-IN posterior medians with L-INT, median absolute gap ≤0.05 and P90 ≤0.15 for a usable approximation. A failed diagnostic approximation cannot replace or by itself disqualify a valid L-OUT estimator.
- **Uncertainty sensitivity.** At quadrature points store edge and centered-node conditional means m(ℓ) and variances V(ℓ). Compute E[V]+Var[m] including between-mode variation. Show integrated quantiles or mixture intervals beside the conditional intervals. Never add variability twice. Check against a small dense calculation. Profile or integrate the boundary level instead of a symmetric Wald approximation. Report the fraction of true-zero cases with positive activation, ℓ>log 2, calibration and recovery for known nonzero signals. Separate D, O and r1. Do not label a positive conditional median automatic activation.

**L stop.** A broken reference integral, irreproducible saved fit, substantial near-optimum sign instability, or unexplained nonpositive inner information blocks L. O or r1 favourable-recall loss >1 pp or edge RMSE ratio >1.02 excludes the route. An unreadable check waits for the registered D supplement. Keep M and S independently testable.

### 5.5 Fixed β and the low-count limitation

D always supplies 5e−5. O supplies the known external generating rate. Keep `beta_given,beta_kernel,beta_forecast`, scalar/vector convention and hashes. Do not estimate rates from counts or use generator information to select a model. No `learn_beta`, `beta_eff`, Cb, noise estimator, known division totals, true population cap or inferred initial-state bound. Unsupported vector propagation is explicitly unavailable. Never replace a vector with its mean to make the engine run.

Use Ca only for a probability counterexample. For an all-2 parent, 22 chromosomes and β=5e−5 let s=(1−β)²+β²/2 and t=β(1−β). Then s²²+44ts²¹≈0.9999976658. Doubling just the retained neighbour inflow gives ≈1.0021929408. Reject the invalid kernel.

| Cell | Fitted map | Propagation | Paired interpretation |
|---|---|---|---|
| DD | D | D | Operational default |
| DO | D | O | Change propagation alone relative to DD |
| OD | O | D | Change fitted map alone relative to DD |
| OO | O | O | Matched-rate reference |

Run for U0 and F1 in E and U0 and the locked candidate in D/V. Keep each fitted graph, division rates, initial keys and seeds fixed across its propagation swap. Never back-solve a new b from a fixed net when changing β in this experiment. Log LS in all four cells on the common intersection. Compute DO−DD, OO−OD, OD−DD, OO−DO and OO−OD−DO+DD. Negative changes are possible. Fit errors depend only on the fitting arm. Do not count four independent landscape estimates. An alternative fixed-net inversion is a labelled diagnostic only.

**Mandatory `ua_acc_beta_ceiling.tsv`.** Split by rate, A/B/C/X, K, fit, sign, single/double major, observed endpoint, training depth, interval and horizon. For a node use total used training count, for an edge use the smaller endpoint count. Give 0, 1, 2–4, 5–19, ≥20 and a collapsed 0 versus 1–4 table. Preserve (y0,y1) including (0,0), (0,1–4), (1–4,0) and persistent low counts. For K>2 add any-intermediate-only and endpoint totals. Save n, share, predicted and true step, signed overestimate, RMSE, SSE fraction, favourable recall, M2 eligible counts, wrong and wrong-or-zero, trend/shell/residual terms, ℓ, P0 mass, future mass and LS contribution by the **same** key partition.

At lit2 and lit3 the supplied rate is smaller than truth by factors 9.8 and 44. Exact inflow depends on parent abundance and transition probabilities. Test the hypothesis that weak deleterious neighbours with a few cells retain an upward bias under fixed β. Compare D and O at matched histories and counts, and report any residual under O. Zero-count neighbours may respond mainly to trend changes. Measure the fraction directly. Never assume 90%, infer origin from (0,2), equate DO−DD to a physical upper bound, or start a learned-rate experiment in this run.

**G1.** Require T04 and §4. In one primary group edge ratio ≤0.98 or BA gain ≥0.02, in the other ratio ≤1.02 and BA loss ≤1 pp. In both require favourable-recall loss and M2 wrong-sign increase ≤1 pp. Strong signal requires both groups to meet both improvement thresholds and reduce wrong-or-zero by ≥2 pp. Select one F1 or use U0. Pending T07, rankings are provisional until matched ABM confirms forecast safety. Require K4 anchored smoke on each finalist. Deliver `p1_factorial, history, prior_check, level_profile, sign_transition, beta_cross, ua_acc_beta_ceiling` and the failure ledger.

## 6. P2 — fixed-fit maps, rescue and forecast engine

### 6.1 Expand the graph without changing the fit

Start with U0, then repeat the selected comparison on F1 and F4. Reuse the saved state. Rank distinct P0 parents by descending count then byte-sorted key. Enumerate chromosomes in order, loss then gain, CN≥1. Never export a truth-only viability or scoring cap to the method. Deduplicate at first occurrence and remove existing keys before the cap. Store ordered parent, child, distance, reason and rank. Freeze old b_fc, P0 and seeds.

| Arm | Keys added to R2map(FIT) | Value only on new non-dropped nodes |
|---|---|---|
| Q0 | None | Original |
| Q1 | One step from top 8 parents, cap 512 new | Constant start-weighted mean b_fc |
| Q2 | Same keys and order as Q1 | Saved model extrapolation |
| Q3f, Q3m | One step from top 32 parents, cap 2,048 new | Flat and model respectively |
| Q4f, Q4m | Q3 plus two-step additions from top two parents, cap 512 further | Flat and model respectively |

Keep training-observed dropped additions at D0 in all Q arms. A contrast without eligible non-dropped additions is undefined. Q1−Q0 measures expansion with flat additions. Q2−Q1 isolates their values. Repeat at larger caps and compare like with like. Each graph gets its own Nmatch. Include potential Q4 keys in U* in advance. Test Q4 only if median family target mass at 70 days in potential distance-two additions is ≥10% for either E primary group. Lock that batch-level decision before D. No truth-based routing at prediction time.

### 6.2 Rescue routes

1. **A, missing required in-domain column.** Intercept before [coverage precheck](../R/sparse-joint.R#L1105). The original training column must be nonempty. For each uncovered required time select the highest count node, tie by greater total then key. Union as additional majors and rebuild the one-step domain once. Use one `domain_override` in preflight, fitting, reconstruction, posterior and export. Stop at 5,000 states or a still-uncovered column with `anchor_cap / uncovered_after_anchor`. Preserve legacy optional intermediate exclusions.
2. **R, minobs-only no-map.** On a valid fit with no karyotype reaching total 10 and the specific [adapter failure](../R/alfak-compat.R#L396), export directly on `D_fit ∪ supp(P0)` plus retained Q additions. Other errors remain distinct. Original successes must be bitwise unchanged.
3. Route original → A when eligible → R when eligible → N0 → NC. Distinguish A, R, A+R, previous successes and terminal failures. Report G, signs, forecast gain against N0 and NC, costs and lost mass. No blanket exception catcher.
4. E needs ≥3 rescued families, unchanged old successes, ΔLS≥0 versus N0 in rescues and no overall use loss. D requires ≥20 eligible failures in the class, ≥6 rescued families, native rescue ≥50%, positive net coverage, rescued ΔLS≥0 and lower bound ≥−0.02 versus N0. Remove an unsupported rescue independently.

### 6.3 DET qualification, step and G2

Reuse [the deterministic kernel](karst_next_20261205_1433/src/kn_ua_det.cpp#L37) in a private build. Cache by ordered keys, β, chromosome transition table, cutoff 1e−12, boundary and source digest. Preserve simultaneous changes of multiple coordinates. Prune only if even remaining factors of one cannot reach the threshold. Preserve multiplication and accumulation order and lost mass. Use atomic writes. Record nonzeros, construction and propagation time and peak memory. Use the same AD ABM settings as KE2, population 2e5, cap 2e7, survival 0.01, initial step 0.1 day, record interval 10 steps.

| Check | Acceptance | Failure action |
|---|---|---|
| T07a, static and V1 | Test ±1, ±2, simultaneous changes, boundaries, near-cutoff, permutation, all extinct, zero start and clipping. Two all-2 coordinates changing to 3 have joint full-karyotype probabilities near 2.495e−9 at r1 and 4.413e−6 at lit3. Retain both. Same nonzero keys, probability and normalized one-step mass identity error ≤1e−12, horizon TV ≤1e−10. Reuse [V1](karst_next_20261205_1433/R/kn_ua_det_checks_Ver2.R#L47) with 2,000/8,000 seed counts and ≤3 MCSE, zero-variance relative tolerance 1e−9 | Drop an optimization that disagrees. A broken original bridge blocks DET |
| T07b, V2 | Lock 40 development cases, A 20 across the nine cells and B four whole quintets. For Q0 and the largest retained graph and each retained step, ABM20 includes ABM5 as its first five. Require 40 × 3 complete and mean-horizon TV20<TV5 for ≥30 cases. Maximum over horizons of median TV20/TV5 ≤0.65 | TV5=0 follows historical unavailable rule. Median TV20≤0.02 at all days is supportive only. Incomplete or failed bridge forces ABM |
| T07c, V3 | For Q increments, assignment and Nmatch contrasts use ≥6 development families per group including registered E/D contrasts. DET agrees in sign wherever ABM5 interval excludes zero and cannot reverse a decisive ABM20 contrast. Absolute paired ΔLS drift versus ABM20 ≤0.01 overall and at 70 days, ≥1 decisive contrast per group | If undecidable or discordant, rerank affected arms with matched ABM. The four B quintets alone cannot supply six families |

Compare propagation steps 0.1, 0.05, 0.025 with 10, 20, 40 steps per recording day. Log warning mass where b·dt>0.1 and clipping mass where ≥1. Require median TV and absolute LS change ≤0.01 between 0.05 and 0.025 at every horizon and group. Switch from 0.1 to 0.05 only when stable, both ΔLS≥0, one ≥0.02 and bridge and costs pass. Otherwise retain 0.1. Rerun all controls at one step and preserve historical-step R2 sensitivity. Never change the truth step.

**G2.** Require §4 signal. Model additions must yield ΔLS≥−0.01 in each group and ≥0.01 in one against flat additions on the same keys. In D require matched ABM gains at the same fit versus Q0 ≥0 in both, ≥0.02 in one and day-70 gains ≥−0.02 in both to attribute a standalone benefit. Rescue-only coverage and interactions get separate verdicts. Deliver `support_index, ls_parts, det_bridge, step_size, rescue, coverage_flow`.

## 7. P3A — dropped observations

A dropped node has positive training count and lies outside the final fit domain. [Selection](../R/sparse-joint.R#L35) uses maximum single-time frequency ≥1% and total ≥3, a largest-count fallback and adaptive thresholds for the state cap. In-domain low counts stay in the likelihood. T05 must cover a different eligible major at distance ≥2, no raised threshold and equal depths. At depth 65 totals 1 and 2 can drop, at 220 the pair (2,2) can drop and at 640 (6,6) can drop. Test exactly 1% with total three, neighbour inclusion, unequal depths, nobody eligible and threshold escalation. Store raw counts, per-time shares, effective threshold, distance and reason. No truncated-binomial fit or zero selection-bias claim.

In the private [outside prediction branch](../R/sparse-joint.R#L1446) separate `left_out` from ordinary unseen queries. On log birth let t_k=X_k γ, r_j=g_j−t_j and c be [observed_level](../R/sparse-joint.R#L426). Exponentiate once and compute each node's own net and export.

| Rule | Estimate and uncertainty |
|---|---|
| D0 | Package constant c, or original trend when c absent. Replay H exactly |
| D1 | t_k with trend covariance and unobserved innovation |
| D2 | 0.75c+0.25t_k. Fall back to D0 if c unavailable. Differentiate the whole combination including cross-terms |
| D3-2, D3-4 | Up to five nearest in-domain training-observed majors or minors. Tie by descending used count and key. For L=2 or 4, `w_j=exp(−d_kj/L)min(n_j,20)`, `estimate=t_k+Σw_j r_j/(5+Σw_j)`. No eligible parents gives D0. Include trend and residual covariance plus original innovation variance. Label a local-mean approximation |
| D4-GP | Use the same fitted GP, parents and conditional innovation as §9.3. Compare with GP+D0. Never apply D3 or the constant override again |

Cross each rule with Q0 and the fixed shortlisted Q. Freeze fit, keys, non-dropped values, starts and seeds. Verify exactly zero change in raw log b, net and fixed-reference relative values on common non-dropped nodes. Record any scoring recentering separately. For each rule report P0 dropped mass 0, (0,10%], (10%,30%], >30%, nearest-major distance 2,3,≥4, uncertainty and held-out accuracy. Datasets without dropped nodes stay in overall forecasts.

**G3A.** Against D0 require dropped G RMSE ratio ≤1 in both groups, ≤0.95 in one, P0-weighted d0 ratio ≤1 and use ΔLS at 70 days ≥0 in both. Require weighted ratio ≤0.98 or 70-day gain ≥0.01 in one. Check §4 and uncertainty guards. A purely local gain remains descriptive. Default to D0. Deliver `domain_selection, dropped_nodes, dropped_errors, dropped_fc, dropped_uncertainty`.

## 8. P3B — distinguish initial history, interval dynamics and graph truncation

Run the history safety part before L. Use a small exact-state study for mechanism checks. Do not route by unknown true β.

1. Nodes in order are (2,2),(3,2),(2,3),(3,3),(1,2). Use log(b/b0) vectors (0,−.05,−.05,−.10,−.05), (0,−.05,−.05,0,−.05), (0,.05,−.05,0,−.20) and all zero. Cross parent-only and (.7,.1,.1,.05,.05), four r1/lit rates, b0=.5,1,2 and T=11,26,70. This gives 288 core cells before history and variant factors. Add no-inflow β=0 analytic limits, near-neutral 0.001/day, opposite parents and 22-dimensional all-2 radius 1/2/3 truncated or symmetry-reduced checks. Fix peak indices, distance penalty −.05 per step and mixed first-coordinate +.05.
2. Form A=(2Pᵀ−I)diag(b). Hold n0, P, graph and boundary constant for first order versus exp(AT)n0. Then add multi-coordinate transitions, expand the boundary to allow return, and compare discrete expectations at the original δ. Keep closed, absorbing and explicit-return variants separate. Use shifted/rescaled exponentiation or uniformization, accumulating log mass. Two independent small references must agree to TV≤1e−10 and log-total error ≤1e−8.
3. For history truth start with parent only at −h, propagate to the exact initial state, then reconstruct nonparents by the balance formula with exact initial parent counts. For interval error start both calculations at the same exact state. Save TV, log abundance, loss, inversion roots, signs and magnitude. [The old inversion](karst_next_20261205_1433/R/kn_ua_p1_validity.R#L281) used birth-scaled bias and selected the truth-nearest root. Save `bias_scaled, bias_cont_day=birth*bias_scaled, bias_G_day, n_roots, root_range, sign_split`. Scaled 0.004 at b0=.5 and 2 must give .002 and .008/day. A missing or multiple root counts as bad. Analytically uninformative zero-mass limits get separate rows. No truth-selected root for a gate.
4. Flag a supplied β, b0, duration or history cell if >10% of equally weighted prespecified cases have |bias_G_day|>0.005/day or unresolved roots. Distinguish initial-only and interval-only experiments. Investigate nonidentifiability before changing the approximation. H1 removes unsafe auto histories only if a safe candidate remains. All unsafe means original branch flagged unreliable. H1 and fixed L are mutually exclusive. H2, balance_sd=1.5, is diagnostic.
5. T1 is eligible for demonstrated interval error at lit3 long windows. Try 2,4,8,16 synchronous substeps with 32 as a numerical reference. Use the original stable log-phi1 operation from the previous complete vector, renormalize by a common log offset and add it back at the observation. Never add observations, latent states, repeated priors or additional drift. Lock the smallest step count with worst toy TV≤0.01, P90 absolute G bias≤0.005/day and further-refinement TV change≤0.005. Stop T1 where 16 fails. Fix the lookup outside optimization.

**G3B.** Test H0, triggered H1, T1 and H1+T1 if both applicable. Require active O lit3 26–70 day G edge ratio ≤0.95, readable D and low-rate ratios ≤1.02, BA drop ≤1 pp, 70-day ΔLS≥−0.02, median fit CPU ≤2× and no severe harm. Inactive D must replay bitwise. Label O-only gains. Deliver `toy_cases, units_check, history_mask, substeps, approximation_error, trigger_coverage`.

## 9. P4 — dosage coupling, spatial residuals and tails

### 9.1 Parent

Use the passing F1 plus compatible approved P3B changes as Fbase. Keep an unchanged U0 bridge, a fixed Q0 isolation comparison and the preselected map as a secondary view. Record actual major count, per-chromosome support, interval counts, singular spectrum, Hessian checks, same-sign and opposite-sign steps, location relative to hinge, and large/small-step recovery. Keep dosage, trend, residual, rate and total effects distinct.

### 9.2 Single-scale dosage designs — binding correction

| Arm | Basis | Independent quadratic | Role |
|---|---|---|---|
| U0 or original Fbase | Original centered linear, squared deviations, shell | Present as in package | Baseline |
| Ulin-noQ | Original linear and shell, no independent curvature | Absent | Separates curvature removal from changed coupling |
| Uh05 | One centered hinge pair per chromosome | Absent | Mechanism comparator |
| Ui05 | Shared linear plus centered adjacent-interval steps, π=0.5 | Absent | Primary dosage candidate |
| Ui05+Q, Uh05+Q | Restore legacy quadratic solely in the twelve-case stress study | Present | Ineligible diagnostic |

**Reason.** On {m−1,m,m+1}, `(x−m)²=1−I[x>m−1]+I[x>m]`. Changing the quadratic center adds linear and constant terms. The two centered steps span the centered function space on those three values. The same step basis can represent any function on a finite integer grid. Retaining an additional curvature variance changes the prior and can weaken separation of scales. A proper coefficient prior can regularize a redundant design. Report the measured fraction of three-value chromosomes and the marginal sensitivity instead of assuming a percentage or a guaranteed optimizer ridge.

**Ui05.** For each chromosome c and unit interval [k,k+1] set

```text
a_c, e_c,k independent N(0, σ_dos²)
s_c,k = sqrt(π) a_c + sqrt(1−π) e_c,k
h_c(x) = sum over k=min_cn,…,x−1 of s_c,k
dose_c(x) = h_c(x) − sum_i w_i h_c(x_i)
X_shared = sqrt(π) (x−centre_c)
X_step,k = sqrt(1−π) (I[x>k]−sum_i w_i I[x_i>k])
```

Use the same training counts and normalized weights as the legacy center. All dosage columns use group 1L and the original shared dosage scale and log prior. No second variance for the interval deviations. Different chromosomes have independent coefficients conditional on that common scale. Each legal interior gain s_c,m and loss −s_c,m−1 has variance σ_dos² and covariance −πσ_dos². Their **dosage-only prior** correlation is −0.5 at every interior position. Shell, residuals, conditioning on training and nonlinear rate conversion alter total or posterior correlations. Flat, missing-side or invalid support is undefined. The remaining shared linear column can itself be a linear combination of step columns. Keep its intended covariance contribution. Never QR-drop it without an equivalent prior transformation.

**Uh05.** Let m0 be the copy count at the training major with most used cells, ties by key. Center `max(x−m0,0)` and `max(m0−x,0)` by the same weights. Right-multiply this pair by the lower Cholesky factor of the unit-diagonal matrix with off-diagonal −0.5, then use independent group-1 coefficients. Verify the implied covariance directly. Only at m0 is the opposite-step correlation −0.5. At m0=2 and m=3 the two changes are −a and +a and correlation −1. Report off-hinge failures explicitly.

**Implementation.**

1. Change [sparse_joint_design](../R/sparse-joint.R#L168) in the copy to return `X,coef_group,column_id,chromosome,knot,range,center,weights,pi,basis_version`. Preserve intercept 0L and shell 4L. Omit *all* independent squared columns, their coefficients and group 2L in every no-Q branch. Freezing a scale while retaining those columns still adds curvature. Set `free_scale[2]=FALSE` and map its slot to NA in every affected builder. Preserve group indexing of interaction, residual and drift. For the pair inheriting the original four slots expect `c(TRUE,FALSE,FALSE,TRUE)` where dose is active. If a slot is retained for layout compatibility, leave it fixed at its recorded prior center with no influence on the predictor and report it inactive. Omit or consistently isolate its constant prior contribution. Never shrink or reorder the vector without updating the template.
2. Fit only varying training-domain intervals. At an unseen value extend the shared slope and give each newly crossed unobserved interval its prior zero mean and innovation variance, reusing the same innovation for overlapping intervals and accounting for direction. Never add fitted columns or recenter from query data. Persist training knots, weighted means, domain bounds, orientation and the original design group table. No independent interval at π=1, which must reproduce **Ulin-noQ**. At π=0 omit the shared component. π=0,0.25,0.75,1 are predeclared stress comparisons only.
3. Update problem construction, `ncol(X)` initialization, latent labels, free-scale map, outer indexing, all four templates, S1, [fit serialization](../R/sparse-joint.R#L1312), `sparse_joint_rebuild`, posterior solver, outside prediction, [adapter draws](../R/alfak-compat.R#L51), xval and per-series constructors. Find hard-coded 46-column, 22+22 and group assumptions. A no-Q saved fit must reconstruct with no group-2 coefficient or active scale. Unchanged package arms keep their original curvature.
4. In T04-U construct explicit matrices on one, two, three and ≥4 copy values, gaps, x=1, distant extrapolation, two majors and missing sides. Check direct accumulated values, covariance, step variance and analytic correlations within 1e−10. For identical inputs compare expanded coefficient covariance projected into node space. At m0=2, m=3 require Ui05 −0.5 and Uh05 −1. Verify π=1 equals no-Q linear and differs from quadratic U0 on a known-curvature fixture. Log raw and centered ranks, minimum singular values, weak directions, profile curvature and variance-component sensitivity. Test round-trip and order/batch invariance. A spurious active curvature slot or covariance drift stops the affected arm.
5. On B under O away from the hinge require Ui05 versus Fbase unobserved-side edge ratio ≤0.98 or ΔBA≥0.02. For str and −0.50 separately require ratio ≤1.03 and BA loss ≤1 pp. Show Ui05 versus Uh05 and Ulin-noQ on the same cases. Without these checks no coupling-repair claim. D must still pass the main rules.

### 9.3 K, sparse conditional Gaussian residuals

Replace the independent residual density once. Set r=g−Xγ. Select at most 50 distinct training majors by descending used counts then key as anchors A. Use K(x,y)=ρ raised to L1 distance, ρ=0.25 or 0.45. For lower Cholesky L of K_AA add `nA log σ_r + sum log diag(L) + ||solve(L,r_A)||²/(2σ_r²) + nA log(2π)/2`. For every other node, including omitted majors, choose nearest ≤3 anchors, tie by key. Use `w=solve(K_PP,k_Pj)`, `v=1−k_jP w`, conditional mean wᵀr_P and variance σ_r²v. No parents gives v=1 and mean zero. With ρ=0 take the independent branch.

Precompute Cholesky, log determinant, parent mask, zero-based indices, weights and variances in R. Pass fixed data to TMB, avoid a full kernel. Stop on duplicate anchors after deduplication, Cholesky failure or v≤1e−10. No silent jitter. At prediction use identical parent selection, including for D4, and propagate trend, anchor and innovation covariance. Test one parent at distance two, no parents, all anchors, remote queries, a changed unused fourth anchor with fitted values frozen and the ρ=0 Gaussian regression. Dense small-case means and variances must agree within 1e−8.

### 9.4 P, tail versus variance

Keep the anchor block Gaussian. For independent residuals use v=1 and no parents. For non-anchor conditional innovations implement the normalized pseudo-Huber density

```text
z = (r_j−wᵀr_P)/(s sqrt(v))
loss(z) = z² / (sqrt(1+z²/κ²)+1)
Z(κ) = 2κ exp(κ²) K1(κ²)
nll_j = loss(z) + log Z(κ) + log s + 0.5 log v
```

Use scaled Bessel K constants and independently integrate. Require variances 2.69948394 at κ=1 and 1.71922066 at 1.5 within 1e−6. P0g and P15g are Gaussian with log-scale centers log(0.01), log(0.015) and SD 1.5. Pκ-core uses s=σ_r and the two fixed κ values. Core 0.015 is stress-only. Eligible Pκ-var uses `s=σ_r/sqrt(Var(z))`, σ_r prior center 0.01, anchors unchanged. For Gmatch freeze fitted anchor and actual innovation SDs, refit conditional Gaussian modes with other scales fixed. Also show freely refitted Gaussian results.

Use exact curvature `(1+z²/κ²)^(−3/2)/(s²v)` for primary information. Rebuild IRLS exponent −1/2 only as a sensitivity at the same mode. Use s²v Var(z) for new innovations. If draws are requested, validate the symmetric numerical inverse CDF at fixed κ. Reject an unimplemented draw or xval path. Do not produce Gaussian innovations labelled PH.

### 9.5 Factorial and G4

Screen Uh05, Ui05, Ulin-noQ, K25, K45, P15g, P1-var and P15-var individually. Include core and matched controls. Fix Ui05 as U representative if eligible and retain one safe K and P each. Run all available corners of the 2³ U/K/P factorial, caching identical fits. Test complementarity even for safe weak main effects. Drop a failed axis entirely. Report main effects, two-way interactions, full combination versus each deletion and map interactions with Q/D.

On the twelve stress datasets use fresh objectives, original and half/double residual-scale starts, dosage perturbations and §5 L starts. Scan central differences at 1e−4, 1e−5 and 1e−6. Require maximum normalized error `abs(AD−FD)/max(1,abs(AD),abs(FD))≤1e−5` at two consecutive steps for smooth joint objectives. Check the actual Laplace outer objective separately, one-sided at bounds. Preserve package replay and restart tolerances. Compare healthy solutions within objective difference 1e−5 per node. Stop if sign disagreement >1% on either true or declared large sets, no healthy solution, illegal variance or unexplained nonpositive information. Investigate condition number >1e12 or solve residual >1e−7. Production ranking uses the fixed original start/restart policy.

G4 needs §4 safety, one group with edge ratio ≤0.98, BA gain ≥0.02 or unobserved-side large RMSE ratio ≤0.95, the other with edge ratio ≤1.02 and BA loss ≤1 pp. Both require favourable-recall drop and wrong-or-zero increase ≤1 pp and readable N-a checks. Apply §9.2 to Ui05. PH must beat Gmatch by large ratio ≤0.98 or BA gain ≥0.01 in one group without harming the other. Subgroup-only gains need at least one pooled primary signal before D. If none pass, F4=Fbase. Deliver `trend_hinge, dose_covariance, kernel_parents, tail_variance, information_check, multistart, p4_factorial, p4_shortlist`.

## 10. P5-D — choose one development candidate

### 10.1 Lock and cross the finalists

Freeze D sources, planned rows, eligibility, scoring code, support, parent choices and dependency masks before reading D comparison scores. FIT may include signed M **or** bounded L, shell, S1, eligible H1/T1, U/K/P and domain rescue A. MAP includes Q, D and R. The engine step and replicate count are global. A selected D4 needs GP. Use D0 on the non-GP parent and also run a fully crossed common-rule factorial. Test D4 within GP separately. Never infer a pure factorial interaction from a structurally missing corner.

| Corner | Fit | Export | Contrast |
|---|---|---|---|
| 00 | U0 | R2map(U0) | Reference |
| 10 | FIT* | R2map(FIT*) | 10−00, fit only |
| 01 | U0 | MAP*(U0) | 01−00, map only |
| 11 | FIT* | MAP*(FIT*) | 11−10, 11−01, 11−00 and 11−10−01+00 |

Use common eligible keys for effects and the full use table for deployment. Break out graph-only movement, changed b on old keys, added keys, removed mass, lost outputs and rescues. Show both default and known-rate results. Use matched ABM for final selection.

### 10.2 Replicates, ranking and removal

- On the 40 locked bridge datasets compare paired ΔLS from ABM5 versus ABM20 using the same first five seeds. Check A/B, DD/OO, against R2 and Nmatch, averaged and at day 70. For absolute drift >0.01, a sign reversal with difference ≥0.02, a changed major guard verdict or a persistently missing bridge use ABM20 throughout D selection, ablations, K, X, ALFA-K, power inputs and V. Otherwise use ABM5 throughout. Refresh every stale control. Reuse trajectories for all horizons.
- Remove combinations failing §12 safety or readability. Preserve first and all failure reasons. On survivors compute `(1−ratio)/0.05`, `ΔBA/0.03` and each of four `ΔLS/0.02` per group. Maximize the minimum of these 12 standardized gains. For a difference ≤0.05 prefer fewer modules, stronger worst-group day-70 ΔLS versus R2, lower median CPU then lexical ID. Keep raw effects. If empty, stop selection and finish the §0 negative-result report.
- Starting from the winner remove in order R, A, dropped rule, Q one level at a time, PH, GP, dosage, T1, H1, S1, level and shell. Remove D4 before GP, label joint removals and skip absent switches. Deduplicate identical arms. Remove if all groups have |error ratio−1|<0.01, |ΔBA|<0.005 and each |ΔLS|<0.01 relative to the current winner, with no unique rescue, claim or guard lost. Also remove a dominated switch when every endpoint is no worse and at least one is better beyond the band. A claimed interaction needs a meaningful incremental gain over its deletion. Restart the list on each accepted removal. Compare cumulative losses to the original winner and roll back to the last safe within-band version if necessary.
- Run five family folds stratified by source and coverage pattern. With scores for the frozen pool, select on four folds and summarize the fifth, once per fold. Show selection frequencies, held-out gains and results excluding E. If fewer than five supported families, mark insufficient. This measures selection stability. It does not replace V.
- Freeze one simplified specification and hash its dependency closure. Apply §11 once to that specification. Do not switch to a runner-up after seeing K or X. Run the complete X matrix and identify loss concentrations against U0/R2, AD and AM. Keep X out of hyperparameter selection. A failure in an X stratum limits the corresponding scope claim even when primary groups pass.

**G5-D.** All applicable formal guards pass, the 12 D point estimates favour the candidate, valid families meet minima and G5-K passes. Otherwise retain a limited result and stop before V. Deliver `factorial_D, drop_one, repeat_drift, selection, fold_stability, candidate_lock, breadth_coverage`.

## 11. P5-K — multiple time points on the same method

### 11.1 Porting requirements

Extract shared `ua_acc_design, ua_acc_prior_data, ua_acc_balance, ua_acc_propagate_mean, ua_acc_report` helpers in the private copy. Propagate `acc_spec` through all recursive calls, serialization, intermediate-column removal, held-out fits, forecast adapter and rebuilding. Recompute elapsed times after any permitted removal. Maintain a table of `requested,implemented,effective,reason` for every switch × template. An unsupported switch must fail explicitly.

| Entry | Required implementation | Test |
|---|---|---|
| K=2 [template dispatcher](../R/sparse-joint.R#L475) and [pair](../src/sparse_joint_model.h) | All three series choices use the pair constructor at two points. Preserve old objects with switches off | dt and equivalent dated-input paths, node order, parameters, signs, maps and fixed-seed predictions agree bitwise on the same build |
| K>2 [anchored](../src/sparse_joint_series_model.h#L60), primary | Replace the [pair-only guard](../R/sparse-joint.R#L560) in the copy only when the level has been implemented. One shared landscape, prior, S1 and level. One initial state and first count likelihood. Evaluate each later time from t0 at its actual τ with sample_weight. T1 resets at t0 for each τ | Rebuild balance_offset, level map and solver. Keep original intermediate=majors, automatic weights, preliminary fit, dropped_samples and warnings. Include intermediate=all sensitivity |
| [Pairwise R](../R/sparse-joint-series-methods.R#L76) and [C++](../src/sparse_joint_pairwise_model.h#L57) | Preserve adjacent domains and their union, member masks, per-pair zeta, local balance offsets and history+age. One shared level with one prior, random for signed M or bounded outer for L. T1 uses each actual gap | Report each observation's reuse count. Separate the original weighting and an inverse-reuse sensitivity. Check coverage by pair |
| [State-space R](../R/sparse-joint-series-methods.R#L122) and [C++](../src/sparse_joint_state_space_model.h#L77) | Preserve latent states, drift scale and transition offsets. T1 changes only the adjacent conditional mean | Each observation and interval drift counted once. Reproduce [expected-data reconstruction](../R/sparse-joint-series-methods.R#L174) and check that drift is never applied per substep |

Keep intermediate-only karyotypes marked as seen. An optional intermediate time with no in-domain counts is different from a raw zero column. R_d uses the complete training input. P0 always uses the original final column. Never advance or retreat the forecast cutoff to obtain a successful fit. No K-specific retuning. Apply a signed or bounded level exactly once, including the scalar prior. Port no-Q mapping and dormant scales to all constructors.

### 11.2 Four paired studies

1. **Same K.** On identical populations, samples and β compare locked candidate, same-K U0/R2, K0, AD and AM, neutral and informed controls. Use §2.3 K4/K8 schedules, primary anchored in D and V, with other templates in D. Show all three axes at each K for each group. The X study must give individual condition rows. Retain K2 as the primary study.
2. **Same endpoints.** For day 78 compare 0/78 versus 0/26/52/78. For day 182 compare 0/182, 0/52/130/182 and the eight equally spaced dates. Use identical endpoint samples, shared scoring center, nodes and edges, forecast start and cutoff per window. A day-78 K4 versus day-182 K8 difference includes a window change and cannot identify the effect of adding samples.
3. **Equal cell budget.** Day 182, 2×220, 4×110 and 8×55 each total 440. For each population/date/repeat take nested prefixes of one fixed without-replacement random ordering. Five repeats averaged inside family. Common endpoint 55-cell subsets define the evaluation center and edges. Report natural starts and a shared 55-cell final-start repropagation. Do not expose withheld cells during fitting.
4. **Irregular and robustness.** Remove K8 samples 3 and 6, retaining days 0/26/78/104/156/182. Translate all dates by +100 and check identical elapsed times and relative target days. Include a clone seen only at intermediate times, an intermediate sample entirely outside domain, repeated and disordered dates and a zero final column. Reject the last three explicitly. Keep all missing-snapshot and unsupported-input rows.

**G5-K.** For each K=4 and 8 × A/B × D/O require same-K G edge and d0/d1/d2 error ratios ≤1.02, BA loss ≤1 pp, common-native and use ΔLS lower bounds ≥−0.02 versus same-K unchanged KARST, no increase in fit or native forecast failures and readable support. Require exact K2 routing and date-shift agreement within 1e−8 with identical graph and routing. Report incremental K effects separately. Failure restricts findings to T2 and stops V. Deliver `series_support, series_use_counts, series_compat, series_window, series_budget, series_irregular`.

## 12. Acceptance, ALFA-K claims and one independent verification

### 12.1 Formal guards

Apply the following on unrounded estimates in D and V. Keep original K0 eligible IDs per group and β locked before candidate joins. For V run K0 on the full planned cohort first. Use the current support with [fm_check_run](karst_next_20261205_1433/R/kn_forecast_measures.R#L664) or an audited equivalent. Validate any old replay separately. Code-1 objects that remain scoreable stay visible including a sensitivity dropping all code-1 fits. A missing object, invalid parameters, unreconstructable mode or unusable posterior is a fit failure. Count all legal target units and complete triples separately.

| ID | Required result |
|---|---|
| N-a | A and B separately, H and G node RMSE ratios ≤1.02 at d0/d1/d2 versus U0. d0 Spearman loss ≤0.01. H raw, H calibrated and G conditional 95% coverage drop ≤2 pp, paired median width ratio ≤1.10 and computable fraction drop ≤1 pp for each distance |
| N-b | T2 11-day training windows combined and i1-d1 alone. H/G edge RMSE ratios ≤1.02 and raw sign accuracy and BA drops ≤1 pp in each group |
| N-c | No additional fit failures. Code-1 proportion increase ≤5 pp. Median paired complete-fit CPU ratio ≤2 on comparable hardware including history searches. No unexplained new nonpositive information. Account separately for failures, peak memory and end-to-end cost |
| N-d | C1 and C2 separately. H/G root mean squared estimated step against zero ≤1.02×U0 and declared large-step increase ≤1 pp. Also compare to actual nonflat background truth |
| F-b | C1 and C2 separately, matched β and engine common-native ΔLS lower bound ≥−0.02 versus K0. Show N0 and N |
| F-c | O in A and B, FC-C lower bound for S(candidate)−S(N)>0, point difference versus K0 ≥−0.03, median over family means of fixed-major absolute error ≤1.05×K0. Preserve FC-H verdict separately |
| F-d | Missing candidate forecasts ≤5% among original eligible K0 units in each group, all scored runs valid. Under D versus K0 require both ΔLS upper bound ≥0 and lower bound ≥−0.02. The former alone cannot establish noninferiority |
| ACC | A and B native forecast success does not fall. G favourable recall drop ≤1 pp. H/G M2 large wrong and wrong-or-zero increases ≤1 pp. Day 70 and i1-d1 each have ΔLS point ≥−0.02 versus R2 for both native and use |
| K | Entire G5-K, including same-K native and use checks |
| X | No unexplained missing expected row, duplicate alias votes, silent library substitution or missing K label. Show each failed/blocked stratum. Any unsupported required type or missing comparator prevents a complete-coverage claim |

Apply the applicable fit guards in D and O unless explicitly arm-specific. For A-r1 rerun N-a/b/c, ACC and F-c/d. For C1-r1 and C2-r1 rerun N-c/d and F-b/d. B has no primary r1 design. List structural nonapplicability before scoring. Report relative improvement only if a method remains worse than a constant map or BA≤0.5. Do not promise a use-case accuracy tolerance that has never been specified.

### 12.2 Primary T2 endpoints

A and B are separate. Use the nine T2 cells, primary lit rates, D input and equal horizon weights. The 12 required results form an intersection. A Level 1 result requires the estimate and the indicated two-sided 95% bound strictly on the favourable side. Level 2 is an effect-size target for the point estimate after Level 1. For a claim of *at least* the target magnitude the entire interval must clear it.

| ID | Metric | Level 1 | Level 2 |
|---|---|---|---|
| E1 | Native G one-step RMSE ratio versus U0 | Upper <1 | ≤0.95 |
| E2 | Native G BA difference versus U0 | Lower >0 | ≥0.03 |
| E3 | Common-native ΔLS versus R2 | Lower >0 | ≥0.02 |
| E4 | Same-map, same-start ΔLS versus Nmatch | Lower >0 | ≥0.02 |
| E5 | All legal inputs with fallback ΔLS versus R2 with fallback | Lower >0 | ≥0.02 |
| E6 | All legal inputs ΔLS versus N0 with uniform fallback | Lower >0 | ≥0.02 |

**Claims.** C-DEFAULT needs all applicable guards, independent audit and all 12 Level 1 results. C-SIZE additionally needs all 12 Level 2 targets. C-BOTH adds O E3/E4/E5 lower bounds >0 in both groups. Show O E1/E2/E6 without extrapolating significance. C-70 requires A/B × D/O day-70 E3/E4/E5 lower bounds >0. A lower bound only ≥−0.02 is noninferiority. C-ALL requires C-DEFAULT, C-BOTH and C-70, with C-SIZE and C-NEUTRAL separately labelled. C-NEUTRAL requires positive lower bounds in A/B × D/O against both N and Nmatch plus day-70 Nmatch lower bounds ≥0. A claim against deployable neutral additionally requires E6 in both arms. These statements concern the specified primary distribution only.

Use a fixed joint testing sequence C-DEFAULT → C-BOTH → C-70. Apply a one-sided Holm procedure at α=0.025 to individual confirmatory results. Keep the historical 40 hypotheses, D/O × A/B × (E1–E6, mean-horizon gain against N, day-70 E3/E4/E5). Add the ALFA-K hypotheses below in the same correction family. Write the ordered unique IDs before V. Transform E1 to negative log ratio, retain zero differences as non-successes, and use the exact one-sided family sign-test p=Pr[Binomial(n,0.5)≥number of positive gains]. Unreadable hypotheses remain in the list with p=1. Order ties by ID, stop rejecting at the first p above 0.025/(m−rank+1). Require the interval and corrected test for an individual significant claim. Do not use the sign test as a test for a different estimand such as a pooled correlation.

### 12.3 Explicit comparison with both ALFA-K versions

For **each** AD and AM, report paired absolute metrics and differences per historical condition, group, rate, generator, K, design, β, horizon, estimator coverage and common/native/use denominator. Retain A/B independently of ALFA-K failures. Include unchanged KARST against the same comparator on the identical matched rows. Publish programmatic anti-joins for failed or unmatched IDs. State where no comparison is possible.

| Endpoint | Matched comparison | Evidence required for that claim |
|---|---|---|
| A1 | Candidate versus comparator G_map one-step RMSE on common finite keys | Upper ratio <1, practical target ≤0.95. Show node d0/d1/d2, held-out error and native H beside it |
| A2 | Candidate minus comparator G_map BA on identical edges | Lower >0, practical target ≥0.03. Report raw sign, favourable recall, large wrong and abstention |
| A3 | Candidate minus comparator LS, native three-horizon intersection | Lower >0, practical target ≥0.02. Show day 70 and common-start diagnostics |
| A4 | Candidate minus comparator LS, all eligible inputs with identical fallback | Lower >0, practical target ≥0.02. Give native coverage and gain/loss accounting |

The extra confirmatory family is 2 builds × 2 primary groups × 3 same-K views (T2, S4, S8) × 2 β inputs × 4 endpoints = 96 slots. Combined Holm m=136. Do not recycle power by dropping unsupported slots. An AD or AM superiority statement for a specified group/K/rate-input requires all four corrected results there, both methods' required support, no decline in candidate native coverage versus that comparator, and nonnegative point changes on the constant-completion direction and use sensitivities. Require both builds for a generic ALFA-K claim. For known flat targets restrict the statement to estimable errors and forecasts. X condition rows, budgets, special timings and alternate target scales are descriptive unless separately preregistered. An A/B win cannot establish superiority on every historical type.

### 12.4 Power and V

1. Use fresh, independent simulation-development families with exclusion evidence. Candidate n=24,36,48,72 **per A and B**. C1 and C2 each get max(12,ceil(n/2)). A families cover three drivers and four rates, B five coupled conditions at one rate, each C background four rates. Per generator/population before extra controls, A T2=108, B=45 and C=36 datasets per family. Add K4/K8 separately. Keep the D-supported generator matrix fixed. Use the same one registered population replicate per combination. Deduplicate r1. Count extra propagations separately. Include AD/AM for all V rows. X is a separate breadth report. No old TRJ, D, tuning or sealed families in V.
2. Draw 2,000 outer pseudo-batches per n and scenario from D whole-family joint outcome vectors and failure masks. Preserve design hierarchy, endpoints, cross-group links, horizons and missingness. Optimistic effect equals D. Conservative positive gain is the smaller of half the observed gain and the five-fold held-out estimate. Never improve a nonpositive effect. Center and resample whole residual vectors, shift back in log space for ratios and check probability bounds. Rebuild FC-C from distance records. If support is inadequate to model joint outcomes report power unavailable.
3. Apply the exact final decision code with 10,000 inner family resamples per pseudo-batch. Check any accelerated count-matrix implementation against ≥20 direct batches within 1e−12. Register cost of 20 million inner resamples per n/scenario. Give MCSE, 12-endpoint joint pass rate, guard-inclusive C-DEFAULT rate, conditional and unconditional C-BOTH/C-70, ALFA-K endpoint/claim power, missingness and failure contributions.
4. Run all-null and twelve single-necessary-endpoint boundary-null scenarios, plus concentrated failures/sign errors. Check calibration of any additional confirmatory ALFA-K claims under their nulls. Block V if the one-sided 95% lower binomial bound on the erroneous joint pass probability exceeds 0.025. Report error rates and uncertainty even when the gate passes.
5. Choose the smallest n with conservative C-DEFAULT **including guards and readability** ≥80%, ≥20 and ≥80% effective families per A/B endpoint and ≥6 per guard. Prefer the smallest n also achieving C-ALL ≥80% when feasible. List underpowered claims, especially the 96 external comparisons. If no size qualifies, resources cannot be secured or calibration fails, stop at D. No pilot on V.
6. Before V seal the candidate hash, patches, library digests, designs, IDs, population and sampling schedules, replicate/step choices, model and reference seeds, mask rules, scoring support recipe, tests, contrasts, power receipt, thresholds and claim IDs. Generate the exact registered rows once. Blind predictions, freeze raw outputs, then score. Preserve failed runs. Repair only a documented technical defect under §13, without viewing effects to choose a fix. A changed estimand or model invalidates that verification. No second look, adaptive additions or repurposing V as development evidence for the same claim.

## 13. Execution contract for Claude

### 13.1 Required manifests and immutable records

All TSVs use UTF-8, an explicit schema and units, decimal points, full numerical precision and a separate NA reason. Preserve original warnings and raw files. Use canonical byte order for keys and SHA-256 for every artifact. Prefix the following stems with `ua_acc_` exactly once. Use subdirectories per run, stage and attempt to avoid overwriting a prior receipt.

| Record | Mandatory fields in addition to §2.2 keys |
|---|---|
| `sources, conditions, aliases, lineage` | source commit/path/hash, constructor, condition parameters, historical ID, parent/field digest, namespace, seed keys, family, use history, split proof, allowed status, blocked reason |
| `designs, train_index, target_index` | t0, relative days, absolute cutoff held on scoring side, depths, observation view, input hash, used count hash, day offsets, δ, target hashes, viability, target validity, split and sampler version |
| `arms, patches, outer_layout` | method build and adapter, ordered patches, package and executable hash, fit/map switches and dependencies, level role, scale slots, active flag, bounds, starts, basis version, β input, β kernel and forecast, engine and step |
| `tasks, attempts, receipts` | task digest, input ancestors, stage, purpose, expected output, scheduler ID, attempt, exit code, technical status, scientific status, reason, actual package path, RNG, seeds, CPU, memory, start/end UTC, hashes and supersession link |
| `fit_index, fit_nodes, map_nodes` | saved state, status, convergence/restart diagnostics, profile and prior settings, Hessian checks, domain/major/member flags, original and used counts, solver labels, ℓ, b_native, P_self, net, b_fc, source, graph level and cap |
| `forecast_index, support, flows` | ordered map and start hashes, start mass, lost mass, prediction step, per-replicate seed, survivors, extinction, raw q, full support hash, native/rescue/fallback, legal horizon and exclusion reason |
| `edges, node_scores, future_nodes, forecast_scores` | target/estimate units, keys, center weights, H/B/G_native/G_map, target day, source, distance, counts, t,p, signs, threshold, uncertainty, p and qs mass, LS terms, TV/W1 and movement |
| `pairing, family_effects, bootstrap, claims` | contrast ID, comparison fields allowed to vary, unmatched IDs, n planned/valid, hierarchy weights, draw hash, estimate, bounds, threshold, corrected p, readability, first and all failed tests, decision |
| `landscape_by_K, alfak_by_K, completeness` | every condition, K, β, rate, design and method including missing rows, all three axis summaries and CIs, paired N, native/use denominators, failure type, effect and applicable claim |

Separate manifest, method and scoring views physically. Do not expose a master joined key to a blind worker. Use a data dictionary for labels that collide, particularly `D` cohort versus β arm D, `K` time count versus K spatial module, A group versus A rescue, P0 composition versus phase P0 and P1 stage versus PH κ=1.

### 13.2 Commands to implement and run in order

Build the command dispatcher, task validator and receipt writer from W08 alongside W01. At G0 implement only the baseline, census, replay, ALFA-K compatibility fixture and their tests. A zero-patch research profile at this point is an explicit baseline alias, never a candidate result. Add subsequent switches and their tests gate by gate. Each stack change creates a new build ID and must repeat T01 and the relevant disabled-mode checks. Keep the existing run manifest immutable and append a versioned stage manifest that points to its parent. An arm cannot enter a task list until all required switches exist and pass their fixtures.

The commands below define the required CLI **after W01–W08 have created it**. Execute one released gate at a time. Every command accepts a frozen run manifest. The driver must refuse missing predecessors, dangling switches, stale receipts, a wrong build and an unregistered cohort. Source the strict boot guard first in each R entry. Set `KN_STUDY=$OLD`, a narrow `KN_OUT` per worker, the verified simulator library when applicable, and only the required extra roots before process launch. Reassert split protection after sourcing helpers. No recursive scan of raw study results.

```sh
# Set ROOT, BASE, OLD, CODE and RESULTS as in 1.1.
export RUN_ID=acc131_d001
export RUN="$RESULTS/$RUN_ID"
export KN_STUDY="$OLD"
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1
bash "$CODE/scripts/bootstrap.sh" --run "$RUN" --base "$BASE" --new
bash "$CODE/scripts/build.sh" --run "$RUN" --profiles baseline,patched-off,research
# Make run.R dispatch manifest-only operations locally and compute tasks on RED.
acc131_run() { Rscript --vanilla "$CODE/scripts/run.R" --run "$RUN" "$@"; }
acc131_run preflight --tests T01,T02,T03,T08,T10,T11,T12
acc131_run census --include historical,ua,coupling,trj --check-anti-joins
acc131_run freeze --panels E,D,X --include-failures
acc131_run plan --stage P0 --dry-run
# For each compute stage use the job protocol below before its gate.
acc131_run gate --stage P0 --require G0
acc131_run plan --stage P3B-toy --dry-run
acc131_run plan --stage P1 --tests T04,T13 --dry-run
acc131_run plan --stage P2 --tests T05,T07 --dry-run
acc131_run plan --stage P3A --tests T06 --dry-run
acc131_run plan --stage P3B --if-triggered --dry-run
acc131_run plan --stage P4 --tests T04,T13 --dry-run
acc131_run plan --stage D --tests T09,T14 --dry-run
acc131_run lock --candidate one --from D
acc131_run plan --stage K --tests T09,T12,T14 --dry-run
acc131_run plan --stage X --all-conditions --methods U0,K0,R2,AD,AM,CAND,NC,N0,Nmatch,N,T --dry-run
acc131_run coverage --require-planned-rows --by condition,K,method,beta_input
acc131_run plan --stage power --if-eligible --dry-run
acc131_run seal --panel V --require G5-D,G5-K,power
acc131_run plan --stage V --locked-v-manifest --dry-run
acc131_run audit --tests T15 --independent
acc131_run report --include-negative --verify-links
```

Here `--locked-v-manifest` means the **newly locked V manifest**. It must reject any original sealed population or ID. Keep the exploration and V task roots separate. Run the following sequence for each approved compute stage after its dry run. Repeat per substage when needed, with immutable receipts. Do not issue a blanket submission for all stages.

```sh
stage=P0
acc131_run validate --stage "$stage" --require-input-hashes
bash "$CODE/hpc/submit.sh" --run "$RUN" --stage "$stage" --timing-only
bash "$CODE/hpc/monitor.sh" --run "$RUN" --stage "$stage" --reconcile
acc131_run cost --stage "$stage" --use-timing
# After clearance within the approved scope, submit only unstarted task hashes.
bash "$CODE/hpc/submit.sh" --run "$RUN" --stage "$stage" --pending-only
bash "$CODE/hpc/monitor.sh" --run "$RUN" --stage "$stage" --reconcile
acc131_run verify --stage "$stage" --no-refit
acc131_run gate --stage "$stage" --write-receipt
```

Run compute, fitting, propagation, independent statistical recomputation and simulation on authorized RED compute nodes under the active scheduler policy. A local dry run can validate schemas, patches, paths and counts. The monitor must wait for terminal scheduler records and completed output hashes before any downstream release. For V derive timing estimates from D, never a scored V timing subset. Use a second clean process for verification.

### 13.3 Minimum automated tests

| Test | Required fixture and pass rule |
|---|---|
| T01 | BASE digests, workspace containment, ordered patch application, reverse and fresh replay, wrong DLL rejection, unchanged disabled arm |
| T02 | All five split/access negatives, blind payload schema, hidden truth and filename permutation, invariant fit/map hashes |
| T03 | Family transitive closure, reused seeds, complete quintets, E count 96, T2 and K8 calendars, unique paired joins, no V overlap |
| T04 | Prior and gradient suite. S1 empty and symmetric cases, invalid Ca, no Cb, L-OUT lower bound and saved reconstruction, L-IN reference, L-INT, no-Q group map and exact dose covariance, GP and PH normalization |
| T05 | Domain thresholds at depths 65/220/640, per-time 1%, fallback and raised threshold, A/R exclusions and one rebuild cap |
| T06 | D0 equivalence, D1–4 derivatives, GP innovation sharing, unchanged non-dropped values, order and extrapolation invariance |
| T07 | Static kernel, V1/V2/V3, matched ABM and step-size checks of §6.3 |
| T08 | Historical and G sign-flip fixture, centering, SSE and LS identities, M2 denominators, flat and missing classes, d1/d2 sampler and future-only query isolation |
| T09 | Three pair routing paths, anchored/pairwise/state-space counts and offsets, irregular dates, fixed-cutoff budgets, no hidden switch loss and no artificial observations |
| T10 | Complete support, outside mass, extinction, no-map, N0 then NC fallback, missing targets refused, shared seeds, movement midranks and technical failure separation |
| T11 | Hand-constructed unequal families, missing cells, zero ratios, ties and sign tests, same-family bootstrap multiplicity, exact threshold boundaries and empty ranking |
| T12 | Constructor census of 75 with 14 restricted, all extensions reconciled, AD/AM library signatures, time-column perturbation, kriging source, native scale and unsupported-K routing |
| T13 | Twelve stress cases, multistart/KKT checks, coefficient layout, ℓ-only toy boundary and known signal, prior variance, shift decomposition and conditional/integrated covariance |
| T14 | End-to-end authorized small fixture for every active constructor class and K with both ALFA-K builds. Delete one target or alter a hash in a disposable test and require a blocked join. Prove idempotent resume |
| T15 | Independent raw-to-verdict recomputation, completeness grid, no training leakage, unchanged protected paths, reproducible report hashes and explicit claim scope |

### 13.4 Resource and failure protocol

Estimate each stage by tasks × measured runtime for its class. Report median and P90 CPU, peak RSS, scratch, return volume, queue and uncertainty. For E P1 the 11 base configurations on 84 UA inputs at two rates give an upper count of 1,848 calls before r1 deduplication, M*+S1, common histories and stress restarts. Each history search contains multiple inner fits. T07b costs 40×20=800 trajectories per graph/step, each providing three horizons. Enumerate X and the ALFA-K bootstrap burden explicitly before allocation.

Follow [UA execution record C8](karst_next_20261205_1433/PLAN_UA_EXEC.md#L70) and current RED rules. The 1.5× estimate is an alert for re-estimation. N-c is a method-cost guard. Use one CPU per task, prefix `kn2_ua_acc131_`, confirm queue, memory tier, time, array concurrency and image. Reconcile `squeue` and `sacct` before submission, near 25% and at completion, recording JobID, state, exit, elapsed, total CPU, CPUs and MaxRSS. Manage only this study's jobs. Retain large outputs on RED. Return permitted summaries <20 MB each and stop transfers below 300 MiB free on the Mac.

- Use atomic temporary files, fsync where available, rename and a final receipt with content hash. A task key covers source, patch stack, config, training, target version where applicable, RNG, engines and ancestor hashes. On resume inspect receipts, scheduler and attempt ownership before any retry. Never resubmit an ambiguous job. Preserve every failed attempt.
- Exit 0 means technically completed, including a classified scientific failure. Exit 1 denotes implementation or consistency error, 3 missing input, 4 unavailable resources, 5 guard refusal. Halt affected batches for 1/5, quarantine a rejected read, repair 3 from approved references only and diagnose 4 before any new allocation. Scientific failure remains in the denominator. Record the parent attempt, technical cause and exact repair. No automatic model or seed replacement.
- Reconcile `planned = scientific successes + scientific failures + terminal technical failures + unexecuted` at each gate, with superseded attempts counted separately. A partial output is never evidence of success. Content drift invalidates only dependent work, with a new immutable manifest and explicit impact assessment.

## 14. Delivery and final stop

### 14.1 Independent calculation

Implement the second scorer directly from frozen raw records without importing the primary metric, aggregation, selection or verdict functions. Recompute all primary and ALFA-K confirmatory estimates, guard decisions, sign transitions, completeness and claim families, with representative full node and forecast rows from each historical type, every failure category, all three K values and both β inputs. Reproduce integer counts, IDs, labels, selected arms and decisions exactly. Require absolute error ≤1e−12 for deterministic scalar summaries and bootstrap bounds given identical draws. Reconcile numeric order before relaxing any comparison. A discrepancy blocks the associated claim. Preserve both outputs, error trace and independent review receipt.

### 14.2 Required results under the new results tree

| File or directory within the run | Content |
|---|---|
| `report/INDEX.md` and `report/DECISION.md` | Status by gate and claim, scope, first blocker, winning switches, observed uncertainty, rejected options, limitations and exact commands to reproduce |
| `report/01_inventory.md` | Historical coverage reconciliation, blocked originals versus analogues, families, design matrix, rate and generator definitions, complete flow |
| `report/02_landscape.md` | H, B, G_native, G_map, centered and uncentered error, calibration, signs, favourable recall, M2, large amplitudes, no-Q and boundary diagnostics |
| `report/03_forecast.md` | Native, common-start, rescue and use LS, TV, W1, movement and held-out karyotypes at 11/26/70 days, contribution by map support |
| `report/04_alfak.md` | AD and AM separately, original KARST and candidate on identical inputs, stage failures, extrapolation coverage, engine control and paired effects |
| `report/05_series.md` | Same-K, equal-window, equal-budget and irregular comparisons, all templates and unsupported cases |
| `report/06_fixed_beta.md` | DD/DO/OD/OO and 0 versus 1–4 cells at lit2/lit3, signed residuals, recovery and remaining limitations |
| `report/07_verification.md` | Development selection versus independent V, power, exclusions, full claim ledger, adjusted tests, negative results and second computation |
| `tables/` and `figures/` | Machine-readable complete grid, linked source rows and plot data. Heatmaps by condition × K for error ratios, BA and LS, split by β, comparator and horizon. Include uncertainty, n, coverage and visible missing cells. Add paired effect plots, amplitude curves, calibration, resource and failure plots |
| `audit/` | Source and output digests, split and leakage tests, fit and scheduler receipts, independent comparisons, rollback and clean-checkout proofs |

At the top of the report present a table for **each K=2,4,8** with rows for all landscape groups and drill-down to every condition. Columns include n planned, families usable, coverage, G RMSE, MAE, BA, favourable recall, large wrong-or-zero, held-out RMSE, LS at all three horizons, use LS, uncertainty, CPU and failure reasons for unchanged KARST, candidate, AD and AM. Include differences versus each named comparator and do not use one overall mean to hide a losing landscape. A failure, a lack of evidence, an inapplicable metric and an inaccessible split have distinct labels.

### 14.3 Closeout checklist

- [ ] The checkout, original package, prior study and previous libraries match the preflight digest. The selected method can be reproduced from BASE plus CODE alone and the recorded authorized dependencies.
- [ ] Every historical landscape label maps to a constructor and a result or an exact reason. K8 has a genuine future. Native AD and AM were independently verified wherever claimed.
- [ ] The no-quadratic and bounded-level tests passed. Default β remained fixed. Low-count residuals and adverse results are visible.
- [ ] All three axes, comparators, coverage, denominators, uncertainty and cost are independently checked. No trial is relabelled confirmation. An unavailable V remains visibly unavailable.
- [ ] Return the absolute CODE and run paths, selected patch stack, command log, top-level decision, failed gates and limitations to Tao. Stop after the report. A production integration would require a separate decision.
