# KARST defaults and real data: follow-up plan

- **Status:** draft 1, written 2026-12-05 by the main session (Opus 5.5). It waits for Tao's
  confirmation; nothing in it has been run.
- **Evidence:** `REPORT.md` of this folder, the read-only provenance audit (Opus 5.5, 10:56).
  - The subagent's Write was refused by the harness.
  - The main session saved its returned text unchanged.

## 1. Tao's request, restated

Tao's rule (2026-12-05, 10:4x): real data (Salehi, GBM, HNSC, ovarian, melanoma, Kester, any other) are
only for testing the method. KARST must not be developed, tuned or chosen on any of them.

Tao asked how many current defaults would change if every real-data influence were removed, and asked
for a separate plan once the audit was in (about 10:50).

## 2. What the audit found

**The defaults.** 44 defaults were audited:

| Class | Meaning | Count |
|---|---|---|
| C | Convention, inherited from alfakR or the paper, or a mathematical choice | 18 |
| S | Chosen on simulations only | 12 |
| U | No record of where the value came from | 5 |
| R | Real data among the evidence | 9 |

- **No default value was set by tuning on real data.**
- **Of the 9 R rows:**
  - 6 are minor: simulations alone gave the same decision. These are β, `initial_state`, the
    calibration constants (two rows), `series` and the Poisson model.
  - 1 is contributing: `auto_level`, the threshold of an opt-in option.
  - 2 are deciding, but only against one alternative each, which was never tested on simulations:
    - the history rule: averaging over histories was dropped on Salehi fit profiles alone;
    - the model domain: larger domains were judged on Salehi alone.
- **Expected changes if everything were re-derived on simulations:** 0 known. 2 open (history rule,
  domain), one simulation test each.
- **U rows:** `shell_power` 0.85, `shell_sd` 0.5, `initial_frequency` (1e-5, 3), the scale bounds
  [1e-4, 0.5], and `balance_level_sd` 3.
  - Four date from the first commit of the model (2026-11-10), before any recorded real-data fit.
  - `balance_level_sd` (2026-11-16) belongs to an opt-in option.

**Beyond the values: the test beds were partly matched to real data.**

- The development benchmark (TB-O here) was built "to resemble real two-timepoint tumour samples",
  with the 20 GBM inputs as reference: the first time point at day 1440, the wavelengths, the cell
  counts and the intervals. Most S values were tuned on it.
- The `diverse` set was levelled to Salehi passage diversity.
- The `e2` set was gated on the Salehi sweep frequency.
- The C2 set and the varyMisseg runs used Salehi cell counts.

**Options and features that exist because of Salehi:**
- `initial_state = "auto"` with `auto_level`, and `balance_level = "free"` with `balance_level_sd`;
- the multi-time-point extension;
- the domain-coverage error;
- `as_alfak(xval_target = "own")`.

All are opt-in or diagnostics. None is on the default path.

**Real data are no longer clean as test data.**
- Salehi was used as development data by many earlier studies, including the "development lines"
  SA609 and SA039.
- GBM was the reference for the benchmark's design and was used in real-data studies.
- Kester was read once (the handoff's exposure record, section 17.2).

## 3. Plan

### A. Two open tests on simulations (folded into the beyond-prior study)

These answer the two "deciding" rows. Both fit step 1 of
`../beyond_prior_20261205_0433/PLAN_Ver3.md`, which runs after the HPC maintenance.

| Id | Variant | Place | Question |
|---|---|---|---|
| B8 | History averaged over the candidates, weights exp(−objective), in place of rule B | P1 | Does averaging beat the single chosen history on simulations? Until now this was judged on Salehi only. Step 1 runs it as a variant, whether or not P1 passes; candidate K1c of step 3 stays as it is. |
| E2 | Larger domain: majors plus two-step neighbours ("wide") | P3 | Does a larger domain help on simulations? |
| E3 | Observed karyotypes outside the domain in the likelihood, each with its own residual ("observed") | P3 | The same |

- The definitions of "wide" and "observed" are not in the repository; the audit could not recover
  them.
- W1.1 of the beyond-prior study writes them from the descriptions in `cloud_level/README.md` and
  `salehi/analyse.R`, and states that they are reconstructions.
- Measures and statistics are those of beyond-prior step 1, on TB-D and the TB-O development
  landscapes.

**Rule (fixed now).** A default is reported as "would change" only if all three hold:
- the alternative passes the beyond-prior criteria;
- it passes N-a to N-c on TB-O;
- it is then confirmed with the beyond-prior configuration.

Otherwise the default stands, now on simulation evidence.

### B. Sensitivity of the constants with no recorded origin

Again as step-1 variants of the beyond-prior study, on A0 only (default chromosome prior), TB-D and the
TB-O development landscapes:

| Id | Constant | Values | Note |
|---|---|---|---|
| H1 | `shell_power` | 0.5, 0.85, 1.2 | |
| H2 | `shell_sd` | 0.25, 0.5, 1 | |
| H3 | `initial_frequency` level | covered by B5 (1e-4 to 1e-7) | sd 3 also at 1 and 5 |
| H4 | Scale bounds [1e-4, 0.5] | no refit: the share of fits with a scale at a bound, from the stored fits of the driver study and the beyond-prior step-1 fits | A bound that is never hit needs no study |

`balance_level_sd` is used only with `balance_level = "free"` (opt-in); it is listed and not studied.

**Output.** For each constant: is the default within 0.02 RMSE ratio of the best value tried, on every
TB-O core scenario and on TB-D? That is a description, not a choice. A change would need its own
confirmation.

### C. The test beds

Decision D-R1 below. Depending on Tao's answer:

- **(a)** Design-level matching (cell counts, intervals, time of the first time point, wavelength range)
  is allowed. Outcome-level matching (levelling diversity, gating on sweep frequency) is not:
  - the `diverse` and `e2` sets are not used for any further choice;
  - the beyond-prior study already uses neither.
- **(b)** No matching at all: new test beds with design values taken from the ALFA-K paper and the
  literature, not from our real data. That is a new benchmark: a separate, large study.

### D. Options born from Salehi

`initial_state = "auto"`, `auto_level`, `balance_level = "free"`, `balance_level_sd`,
`xval_target = "own"`, and the multi-time-point methods `pairwise` and `state_space`. Decision D-R2.

### E. A record that real data were not used

A short appendix in this folder, one row per default: value, class, and the simulation evidence that now
carries it, with the real-data sentences removed.
- It is written after A and B report.
- It goes into the package documentation only through a later package plan.

### F. What the final real-data test can claim

A read-only inventory, one row per real data set, of every earlier use: studies, the kind of use
(design reference, development, check), and dates. It decides the wording of the final real-data test
of the beyond-prior study.
- A data set used in development can still be a test.
- Its result then has to be stated as a test on data seen during development.
- Kester is the only set with a single recorded read.

## 4. Decisions for Tao

| Id | Decision | Options | Recommended |
|---|---|---|---|
| D-R1 | Test beds matched to real data | (a) design-level matching allowed, outcome-level not; (b) no matching, new test beds | (a): cell counts and intervals are properties of an experiment, known before any fit. They do not tell the model what the answer is. Levelling diversity or gating on sweeps does |
| D-R2 | The options born from Salehi | (a) keep them opt-in, and mark them in the documentation as developed with Salehi in view, at the next package plan; (b) remove them at the next package plan; (c) no change | (a): none is on the default path, and removing working code gains nothing for the test |
| D-R3 | Where A and B run | (a) as extra step-1 variants of the beyond-prior study (one set of arrays, the same audits); (b) a separate study | (a) |
| D-R4 | The final real-data test | (a) every real data set, each labelled by its inventory row (F); (b) only data with no development use (Kester), the rest descriptive | (a), with Kester reported first and apart |

## 5. Resources and order

- **A and B add 9 variants** to beyond-prior step 1:
  - B8, E2, E3 on A0 and A1;
  - H1 and H2 with 2 new values each, H3 with 2 sd values, on A0 only.
- **Size:** about 1,200 TB-D and 168 TB-O data sets each, about 15,000 fits in all.
- **Cost:** about 130 CPU-hours central, about 900 upper. The beyond-prior total becomes about 1,150
  central and 6,850 upper; the ask line at 3,000 stays.
- **C, D, E and F** are local and read-only, or decisions.
- **Order:**
  - F and the code for A and B go now, with step 0 and step-1 code of the beyond-prior study;
  - the runs go with the step-1 arrays, after 2026-12-11 18:00;
  - E follows A and B.

## 6. Rules

The rules of `../beyond_prior_20261205_0433/PLAN_Ver3.md`, section 2, apply:
- patch form, nothing in the package changed;
- β fixed;
- no cohort fits, no RMF;
- HPC approval per submission;
- no real data in development;
- no Claude attribution.

## 7. Log

- 2026-12-05 10:56: provenance audit done (`REPORT.md`, Opus 5.5; text saved by the main session after
  the harness refused the subagent's Write).
- 2026-12-05 11:00: this draft written. Waiting for Tao (D-R1 to D-R4).
- 2026-12-05 11:10: **Tao confirmed** ("Confirmed"): D-R1 (a) design-level matching allowed, outcome-level not (the `diverse` and `e2` sets are not used for any further choice); D-R2 (a) options born from Salehi kept opt-in, marked in the documentation at the next package plan; D-R3 (a) A and B run as step-1 variants of the beyond-prior study; D-R4 (a) every real data set in the final test, labelled by its inventory row, Kester first and apart. F (inventory) started now.
- 2026-12-05 11:13: **Tao's rule for all HPC work** ("For future HPC jobs, estimate core-hours and record actual usage without imposing a cap. Resource reports do not require my approval"): no CPU-hour cap and no ask line; resource reports are estimates written into the log before submission and are not approved by Tao; jobs are submitted without waiting; actual use (sacct CPU-hours, wall time, failures) is recorded after each array and in the reports. Amends PLAN_Ver3 sections 2 (HPC: "Tao approves each submission"), 11 (ask line), 13 (stop rule "the CPU total would pass the ask line" removed) and this plan's section 5. The other HPC rules stay (qos xxlarge, ≤ 12 h, one fit per task, no throttle, add-hours monitor, NODE_FAIL, memory tiers, maintenance).
- 2026-12-05 11:19: Inventory F done (`../realdata_provenance_20261205/INVENTORY.md`, Sonnet 5.5): every real data set has been seen by KARST. Salehi (all six lines), GBM (also the benchmark's design reference), ovarian, HNSC and melanoma were used in development (HNSC and melanoma at candidate level only); Kester was fitted descriptively on 2026-11-26 (476 fits, rc β grid) and rescanned on 12-03 and 12-05, so "sealed" in D4 means only that no decision was taken on it; Curtis gastric organoids (108 fits, 12-01 to 12-03) descriptive. No real data set is unseen. Per D-R4 the final test labels each data set by its inventory row; a test on unseen real data would need a new data set.
