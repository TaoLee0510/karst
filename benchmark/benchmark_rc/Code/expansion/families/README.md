# E1: landscape families of the expansion

Work item E1 of [PLAN_E.md](../../../PLAN_E.md). The approved plan's
definitions are in `doc/plan/review_2026_12_standalone_forecasting_plan.md`,
section 3 (Experiments A and B).

All families live in the round's shared landscape code, which both simulators
and the scorer use:
- `Code/review/sim/landscape/landscape.h`;
- `Code/review/sim/landscape/landscape.R`.

`landscape_eval.cpp` is unchanged. The families G, A, E, D and N (codes 0–4)
and both simulators behave exactly as before; the regression below proves it.

**Approved by Tao, 2026-12-03 14:09.** The design choices that the plan left
open are frozen as described below:
- P geometry: peaks 4 changes from the founder, width 1.25, near/far = 2/0
  shared changes;
- T size: b equal to E's pair effect;
- K: U(0,1) lookups, random neighbours, ratio rate map with founder rate 0.5;
- S: 8 complexes of sizes 2,2,2,3,3,3,3,4, demand 4, "shared" = 11 chromosomes
  each supplying 2 complexes;
- fitness 0 outside copy numbers 1–8 for K and S.

## Files

| File | What it is |
|---|---|
| `params/nk.tsv`, `params/subunit.tsv` | Parameter files of the Experiment B families (read with `rv_read_family_params()`) |
| `targets.R` | Computes the four reference strengths → `Results/expansion/families/family_targets_4w.tsv` |
| `baseline/` | `landscape.h`, `landscape_eval.cpp` and `landscape.R` as they were before E1 (sha256 equal to `Code/ORIGIN.tsv`), compiled by the regression check |
| `Code/review/sim/checks/g3_expansion.R` | Gate G3 for E1 and the regression |

## Families and calls

`rv_landscape_new(family, level, seed, targets, n_chr = 22, params = NULL)`.
Each constructor draws only from `seed` (and `seed + 1` for T, as E does).

| Code | Family | Levels | Call |
|---|---|---|---|
| 0 G | GRF, native (as U0: centroids drawn per wavelength) | `"0.2"` `"0.4"` `"0.8"` `"1.6"` | `rv_landscape_new("G", w, seed)` |
| 1 A, 2 E, 3 D | as the review round | `"3"` `"8"`; `"10"` `"40"`; `"weak"` `"strong"` | `rv_landscape_at_strength(f, level, seed, targets_table, w)` |
| 5 P | competing peaks | `"near"` `"far"` | `rv_landscape_at_strength("P", level, seed, targets_table, w)` |
| 6 T | three-way epistasis | `"4"` `"12"` | `rv_landscape_at_strength("T", level, seed, targets_table, w)` |
| 4 N | flat | `"flat"` | `rv_landscape_new("N", "flat", seed, targets_0.8)` |
| 7 K | discrete multistate NK | `"k1"` `"k4"` | `rv_landscape_new("K", level, seed, NULL, params = rv_read_family_params("params/nk.tsv"))` |
| 8 S | limiting-subunit dosage saturation | `"disjoint"` `"shared"` | `rv_landscape_new("S", level, seed, NULL, params = rv_read_family_params("params/subunit.tsv"))` |

Notes on the calls:
- `targets_table` is `family_targets_4w.tsv`.
- Every constructor except G needs the compiled landscape evaluator (`rv_fitness`, through `rv_load_simulators()`: rvsim or sourceCpp), as A, E and D already did.

### P, competing peaks (Experiment A)

- **Peaks:** two, each 4 single-copy changes from the diploid founder, on
  distinct chromosomes, gain or loss with probability 1/2 each.
  - `near`: the peaks share 2 of their changes (separation 4).
  - `far`: they share none (separation 8).

  Both levels keep the founder-to-peak distance at 4, so only the separation
  differs.
- **Fitness:** `f0 + h * sum_r exp(-|k - r|^2 / (2 * 1.25^2))`, with a fixed
  width of 1.25 copy changes.
- **Scaling:** h and f0 are set as for A: the founder's fitness and the SD of
  its 44 one-step effects equal the 0.8 targets.
- **Fixed per level:** every landscape of a level is the same up to
  chromosome labels and directions. Height, width and valley are therefore
  the same for all of them.
- **Verification:** `rv_peaks_geometry()` checks the landscape and the
  constructor stops if a check fails:
  - **valley:** the bottleneck over every shortest path between the peaks lies
    below both peaks;
  - **access:** every shortest path from the founder to each peak rises at
    every step;
  - both peaks are local maxima.

| Strength (w) | near: h, f0, peak, valley | far: h, f0, peak, valley |
|---|---|---|
| 0.2 | 1.760, −0.519, 1.731, 0.393 | 2.167, −0.745, 1.590, 1.130 |
| 0.4 | 1.005, −0.099, 1.185, 0.224 | 1.237, −0.228, 1.105, 0.645 |
| 0.8 | 0.523, 0.169, 0.838, 0.117 | 0.644, 0.101, 0.796, 0.336 |
| 1.6 | 0.257, 0.317, 0.645, 0.057 | 0.316, 0.284, 0.625, 0.165 |

- The valley is 2.09 (near) and 6.00 (far) one-step SDs at every strength.
- At w 0.2 and 0.4 the background f0 is negative: karyotypes far from both
  peaks have f ≤ 0.

### T, three-way epistasis (Experiment A)

- **Background:** A with an optimum 3 changes away (the same background as E).
- **Triplets:** 4 or 12, drawn without replacement from the 1,540 sets of 3
  chromosomes.
  - Each event is a gain or a loss with probability 1/2.
  - b = ±(target median absolute one-step effect), with random sign, as E's
    pairs.
- **When a triplet acts:** it adds b only when all three events are present
  (copy number ≥ 3 for a gain, ≤ 1 for a loss). Otherwise it adds nothing.
- **One-step effects:** the founder's one-step effects are those of A.

### Strengths (Experiment A)

`rv_scale_strength(x, ratio, w)`:
- multiplies by `ratio = one_step_sd(w) / one_step_sd(0.8)`:
  - the difference parameters: `scale`, E's `pair_b`, D's `bonus`, T's
    `trip_b`;
  - so every fitness difference from the founder is multiplied by `ratio`;
- then resets f0 so that the founder's fitness stays at the 0.8 value;
- leaves the optima, chromosomes, signs and D's lethal monosomies unchanged;
- at 0.8 (`ratio` exactly 1), returns the parameters of the 0.8 construction
  unchanged;
- records `strength_ratio` and `reference_grf_wavelength`.

`rv_landscape_at_strength()` builds a landscape at the 0.8 row of the table,
then scales it. The existing 0.8 constructors are unchanged.

### K, discrete multistate NK (Experiment B; `params/nk.tsv`)

- **Neighbours:** each chromosome has 1 (`k1`) or 4 (`k4`) neighbour
  chromosomes, distinct and other than itself, drawn at random.
- **Lookup tables:** one table of 8^(K+1) values per chromosome, drawn from
  U(0, 1), indexed by its own copy number and its neighbours' (states 1–8).
- **Score and rate:** the score is the mean of the 22 looked-up values. The
  division rate is `0.5 * score / founder score` (`rate_map = ratio`; founder
  0.5 per day).
- **Object size:** `k4` holds 720,896 lookup values (5.5 MB per landscape
  object, also stored in each truth file).

### S, limiting-subunit dosage saturation (Experiment B; `params/subunit.tsv`)

- **Complexes:** 8, with sizes 2, 2, 2, 3, 3, 3, 3, 4 (22 subunits) and equal
  weights summing to 1.
- **Supply and output:**
  - each subunit has one source chromosome, and its supply is the source's
    copy number (table 1..8);
  - a complex's output is `min(scarcest supply, demand 4)`;
  - the score is `sum_j w_j * output_j / 4`;
  - the division rate is `0.5 * score / founder score`, so the founder is 0.5
    and the maximum is 1.0.
- **Conditions:** within a complex the sources are distinct in both.
  - `disjoint`: every chromosome is the source of exactly one subunit.
  - `shared`: 11 chromosomes are the sources, each of 2 subunits in different
    complexes; the other 11 supply nothing.
- **Consequence:** every single gain from the founder is neutral.

### Viability of K and S (decision D1)

- **Rule:** copy numbers 1–8 are viable; 0 and > 8 are not (landscape
  `min_cn = 1` and the new `max_cn = 8`). Fitness is 0 outside 1–8.
- **ABM-alfak:** kills 0 copies itself and now gets > 8 from the landscape.
- **ABM-Karst:** already keeps copy numbers in 1..8.

### Native GRF: no shared centroid set (Tao, 2026-12-03)

The plan's option of one centroid set evaluated at all four wavelengths was
dropped. The reason is this measurement (400,000 independent draws, local):
- the founder condition (fitness > 0.4) holds in 3.7–3.9% of draws at each
  wavelength;
- the four pass indicators are uncorrelated (|r| ≤ 0.001);
- so a draw that passes at 0.8 passes at all four with probability 5.5e-5:
  - about 18,500 candidate seeds per accepted base landscape;
  - the joint rate is about 2e-6 per draw;
- the coordinator confirmed this on 2,000 draws: across wavelengths, both the
  one-step effects (median r ≈ 0) and the founder fitness (r ≈ 0) are
  uncorrelated.

Native GRF conditions are therefore U0's per-wavelength family G, and the E4
bridge at 0.8 holds by construction.

## Reference strengths (`targets.R`, run locally 2026-12-03, about 2 s)

`rv_family_targets(n = 200, wavelength = w, seed = 20261201)`:

| w | founder fitness | one-step SD | median abs. one-step | ratio to 0.8 | plan's historical SD |
|---|---|---|---|---|---|
| 0.2 | 0.47820 | 0.188222 | 0.225025 | 3.3632 | 0.1882 |
| 0.4 | 0.48176 | 0.107437 | 0.088624 | 1.9197 | 0.1074 |
| 0.8 | 0.45989 | 0.055966 | 0.040272 | 1 | 0.0560 |
| 1.6 | 0.47057 | 0.027435 | 0.018992 | 0.4902 | 0.0274 |

- All four match the historical values to four decimals.
- 0.8 equals the round's `family_targets.tsv` (0.05597).

## Checks

```bash
export ROUND_HOME=$BENCH_HOME/Results/review   # unset RVSIM_LIB to compile with sourceCpp
Rscript Code/review/sim/checks/g3_expansion.R OUT_DIR    # about 40 s locally
```

### Local result (macOS arm64, R 4.4.2, 2026-12-03): 50 of 50 pass

The output is in `Results/expansion/families/checks_local/`.

**Regression (families G, A, E, D, N and both simulators):**
- **Baseline:** the baseline sources match ORIGIN's sha256, and the baseline
  build rejects family code 5, so it is the pre-E1 code.
- **Evaluator:** 22 landscapes (U0 and U2 seeds; G at 4 wavelengths; A, E, D
  at 2 levels; N) on 5,045 karyotypes (copy numbers 0–10), both GRF styles.
  The following are identical:
  - the constructor objects and the C++ lists;
  - fitness and viability;
  - the current evaluator on lists made by the old code (stored landscapes).
- **Simulators:** both simulators over 30 days at β 2e-3, on G, A, E, D and N,
  and on their original path without a landscape. The populations, passage
  records and passage logs are identical.

**Formulas:** P, T, K and S at both levels equal independent R formulas on
6,345 karyotypes (max |Δ| ≤ 1.4e-14).

**Strengths:** A-8, E-40, D-strong, P-far and T-12 at w 0.2 and 1.6:
- the founder stays at 0.459895;
- differences are multiplied by 3.3632 or 0.4902 (relative deviation
  ≤ 5.6e-15);
- the one-step-SD ratio equals the reference ratio;
- at 0.8 the parameters are unchanged.

**Subunit:**
- **Toy example:** f(2,2) = f(3,2) = 0.5 (no gain), and f(2,3) = 0.5 →
  f(3,3) = 0.75; saturation f(4,4) = f(5,5).
- **22-chromosome landscapes:** all 22 single gains are neutral, and losses
  are harmful exactly on source chromosomes. In both conditions, raising both
  sources of a 2-subunit complex adds +0.031.

**Peaks:** valley by full enumeration (24 or 40,320 paths); founder paths all
rise; peaks are local maxima; this holds at w 0.8, 0.2 and 1.6.

**Three-way:** for every triplet, each single event and each pair adds 0 and
all three add b. Random karyotypes with no complete triplet add exactly 0.

**Viability:**
- K and S: 0, 9 and 10 copies are not viable and have fitness 0.
- In one step from 8.8.8.1.1.1.2…, with β 0.05 and KARST's own bounds
  relaxed, both simulators give only 1–8 on K-k4 and S-shared, about 20,000
  karyotypes each. The flat landscape for contrast gives up to 12.

**Simulators use the new fitness:** for all 8 new conditions, growth over 10
steps is within 0.1% of (1 + f dt)^10.

The existing `g3_closed_form.R` also passes with the changed sources.

## Before running on RED

- **rvsim:** `landscape.h` has changed, so `rv_load_simulators()` with
  `RVSIM_LIB` refuses the existing rvsim. Rebuild it (`sim/build_rvsim.R`),
  then run `rvsim_consistency.R` and `g3_expansion.R` there.
- **Running tasks:** syncing the code while review-round simulation tasks are
  pending makes their rvsim check fail, and changes RC_CODE_HASH.

## Not done here

- E2 qualification (only the founder's one-step summary, `g3_expansion_summary.tsv`).
- Design tables and seeds (E3; E3 assigns every landscape seed).
