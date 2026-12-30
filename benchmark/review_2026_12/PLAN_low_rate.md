# Plan: missegregation rates below the default (0.5× and 0.25×)

Date: 2026-12-01. **Status: approved 2026-12-01 ~02:15 EST** (every recommendation:
R1 KARST and alfak-dev only; R2 L3b yes; R3 budget line 7,500 CPU-hours).
Execution handed to Codex (`doc/plan/review_2026_12_codex_handoff.md`). Part of
round `review_2026_12` (WP5); KARST is not changed.

## 1. The request

Every rate analysis so far starts at the default rate (×1 = 5e-5 per
chromosome copy and division) and goes up. Add ×0.5 (2.5e-5) and ×0.25
(1.25e-5) to each of them, so that every rate curve covers both sides of the
default, and fill the gap with results, tables and figures.

## 2. What exists, and what each new point answers

| # | Analysis (frozen) | Rates now | What 0.5× and 0.25× add |
|---|---|---|---|
| L1 | Salehi refits, KARST and alfak-dev, both designs, Fig. 2c / 2d (`part1_paper/salehi_rate_grid`; WP5 panels A1–A4) | ×1–×64, fitting and forecasting at the same rate | whether a rate below the default helps or hurts each method on real data (true rate unknown) |
| L2 | KARST's ABM simulator, 500 held-out landscapes, true rate ×1, refits (`part2_own/rate_grid`; panels B1–B4) | ×1–×64 (only overstated) | an **understated** rate: KARST's documentation says it shrinks the deficits of rare and unobserved karyotypes towards zero; never measured |
| L3 | true rate varied: the paper's varied-rate simulations, fitted at 5e-5 and at the true rate (Supp. Fig. 3; `fig2d_misseg`; panels C1–C4) | true ×1–×16 | true rates **below** the default, so that fitting at 5e-5 overstates them (×2, ×4) |
| L4 | rate for fitting against rate for forecasting (`forecast_rate`; panels D1–D4) | ×1–×16 | fitting and/or forecasting below the truth |
| L5 | this round's U3 (both simulators, rate conditions r1–r4) | 5e-5, 2e-4 (uniform and chromosome-length) | uniform 2.5e-5 and 1.25e-5 |

## 3. Work

**L1. Salehi at ×0.5 and ×0.25.**
- KARST and alfak-dev refitted at 2.5e-5 and 1.25e-5, both designs (first and
  last; all time points), minobs 5, 10, 20, exactly as `x02`–`x64`.
- Forecasts at the same rate, then Fig. 2c without selection and by the paper's
  rule, Fig. 2d raw and with noise held fixed, and failure rates.
- The freeze's code is used read only (`Code/paper/hpc/submit_rate_grid.sh`,
  `scripts/beta_grid_compare.R`). Output goes to
  `review_2026_12/scores/wp5/salehi_rate_grid/x1_2`, `x1_4`, with the frozen
  `x01`–`x64` read beside them.
- alfak-main is not added: the grid has no alfak-main at any multiple
  (decision R1).

**L2. KARST's ABM simulator at ×0.5 and ×0.25.**
- The own benchmark's held-out split, as `rate_grid`: KARST default on all
  7,000 datasets, alfak-dev minobs 10 on the 4,000 core datasets.
- Scores as the grid: error ratio, bias, direction, Spearman, coverage, by
  distance.

**L3. True rate below the default.** New simulations, made with the unified
ABM.
- **L3a, both simulators** (set U3, rate conditions r5 = 2.5e-5 and
  r6 = 1.25e-5, uniform):
  - U0's wavelength-0.8 landscapes L001–L015;
  - the 6 core designs;
  - KARST, alfak-dev and alfak-main, each fitted at 5e-5 and at the true rate.
- **L3b, the paper's design** (decision R2):
  - alfak's ABM simulator, as the paper's varied-rate set: 25 landscapes per
    rate at wavelength 0.8, the windows of 2, 4 and 8 passages before day 120,
    1,000 cells and Salehi-sized cells;
  - KARST and alfak-dev at minobs 10, fitted at 5e-5 and at the true rate;
  - landscape r (Supp. Fig. 3) and Fig. 2d against the next passage
    (`fig2d_misseg` code).
- The design is extended by a new script that **appends** rows. Existing ids
  and seeds do not change, and new seeds start at 940000.

**L4. Fitting against forecasting below the truth.**
- The forecast-rate study at ×0.5 and ×0.25:
  - true ×1: fit and forecast at the multiple; forecast only at it, fitted at ×1;
  - true ×16: the same;
  - Salehi daughters (41): KARST fit and forecast; forecast only.
- The freeze's patch code, read only. Output to `scores/wp5/forecast_rate_low`.

**L5. Figures, tables, text.**
- WP5's sensitivity figure and table with the x axis ×0.25–×64. The default is
  marked; the true rate is marked where known.
- `rate_sensitivity_notes.md`, the brief for Fabio and the report pages (Ver8)
  updated.
- The principle stays on every page: no rate is chosen by these results.

## 4. Cost (CPU-hours; a timing pilot of each array replaces these before it is submitted)

| Item | Estimate |
|---|---|
| L1 Salehi, 2 multiples (KARST ~30, alfak-dev ~150, forecasts and scores ~20 per multiple) | ~400 |
| L2 own benchmark, 2 multiples (~216 per multiple, as `rate_grid`) | ~430 |
| L3a U3 r5, r6 (60 trajectories, 360 datasets, 2,160 fits) | ~250 |
| L3b paper design at low true rates (alfak-dev at nboot 500, as the frozen varied-rate fits) | ~700 |
| L4 forecast-rate study, 2 multiples | ~40 |
| **Total with L3b** | **~1,800** |
| **Total without L3b** | **~1,100** |

The round is at about 5,600 CPU-hours (the line is 6,500). With these items
it would reach about 6,700 without L3b, or 7,400 with it.

## 5. Order

L4 first (small), then L2 and L3a, then L1, then L3b. Each array is reported
before it is submitted. L5 follows as the results come in.

## 6. Decisions

| # | Decision | Recommended |
|---|---|---|
| R1 | L1 with KARST and alfak-dev only (as the frozen grid), or also alfak-main at ×0.25, ×0.5 and ×1 | KARST and alfak-dev only |
| R2 | L3b (the paper's design at low true rates, ~700 CPU-hours) yes or no | yes: without it panels C1–C4 stay one-sided |
| R3 | budget line | raise it to 7,500 |
