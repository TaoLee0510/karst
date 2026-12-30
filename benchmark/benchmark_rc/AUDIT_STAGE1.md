# Stage-1 code audit: findings and fixes

Two independent read-only audits on 2026-12-03:
- **G**, all changes and new code except the Fig. 2c chain (report 11:4x);
- **F**, the Fig. 2c chain port (`Code/rc/fig2c_chain`).

Status: `fixed` (with the change), `noted` (documented, no code change), `open`. Fixes made 2026-12-03 11:50-12:00; logged in DECISIONS.md.

## G: changes and new code

| # | Severity | Finding | Status |
|---|---|---|---|
| G1 | blocker | B2 `own_score.R` / `own_direction.R` stop on ALFA-K fits that are absent by design (8 of 14 scenarios) | fixed: expected (dataset, method, multiple) set from the task tables; only expected fits must exist |
| G2 | major | WP1 Salehi alfak-main rows read the published fits (Tao 11:5x: use WP2's seeded fits) | fixed: Salehi rows from WP2 seeded fits (Tao); source label per part |
| G3 | major | `fig2d_check.R` skips fits not run / without forecast silently; A1 `fig2d_noise` jobs do not wait for the completeness check | fixed: fig2d_check stops on an expected fit (or ABM forecast) not run; fig2d_noise chunks wait for collect/analyse |
| G4 | major | review `rv_fit_method` saves out-of-memory errors as failed fits; alfak-main "all" refits sized for ends | fixed: out-of-memory re-raised in rv_fit_method; pilot sizing of alfak-main "all" fits before their array (to do at submission) |
| G5 | major | `gate_compare` b_only lower bound counts minobs folders against a number of tasks | fixed: gate_post records its rows; the replay must hold exactly the minobs folders those rows make |
| G6 | major | replay roots reused: a gate rerun compares stale replays | fixed: gate steps refuse an existing replay root (paper, own, Kester) |
| G7 | major | provenance lacks a code hash and the image sha256; code edited while arrays run | fixed: RC_CODE_HASH (code manifest kept) and RC_SIF_SHA256 in every run.Rds; code used by a running array is not synced (A1: frozen files synced after its fits) |
| G8 | minor | own `run.R` score: `zero` not expected; score does not wait for `zero` | fixed: zero expected on every scoreboard dataset; score requires its dependencies |
| G9 | minor | forked workers reseed from the clock; nothing guards new code | fixed: static check W2 lists every forked-worker call for review |
| G10 | minor | `rc_compare` skips text fields and clock classes at any depth | fixed: dates and times compared unless named as provenance; date removed from the text skips |
| G11 | minor | path guard of PLAN section 5 not enforced (`Data/rc/reference` visible everywhere) | fixed: Data/rc/reference hidden in every container unless RC_ALLOW_REFERENCE=1 (A1 analyses set it) |
| G12 | minor | fit keys miss the input (ABM_CELLS), own method arguments; review key holds the minobs list | fixed: paper key adds the cells file (ABM_CELLS); own key adds method arguments; review key without the minobs list |
| G13 | minor | nodes 0060/0007 not excluded in BENCH/ROUND; `Code/hpc/submit.sh` lacks the 12 h check | fixed: 0027/0060/0007 in every exclude list; Code/hpc/submit.sh refuses > 12 h |
| G14 | minor | `brc_dev.sh gate_inputs_check` runs in a missing working folder | fixed: rc/compare_subset.R wrapper inside Code/rc |
| G15 | minor | the Code mirror is built once; later files missing | fixed: the mirror gains links for new files at every submission (identity.sh) |
| G16 | minor | out-of-memory re-raised forever: no final record | fixed: RC_FINAL_MEMORY=1 at the top memory tier records the failure |
| G17 | minor | `forecast_score.R` header comment outdated | fixed |
| G18 | minor | registries and labels; no post gate for own/Kester/C; 2% not enforced | fixed: round-wide registry from every submitter; own and Kester gate_post; 2% floor; script labels |
| G19 | minor | review sims need C1 `c1_setup`; `job.sh` tab split collapses empty fields | fixed: job.sh keeps empty fields; noted: the review simulations need C1 c1_setup (salehi_cells.tsv) first |

## F: Fig. 2c chain

| # | Severity | Finding | Status |
|---|---|---|---|
| F1 | blocker | `build.R` smoke test keys are not distinct: `sfp_build` always stops | fixed: 30 distinct keys (6 x 5 grid) |
| F2 | major | audit stops on selected rows of lines without a Ver10 lineage type (SA609TIIDT) | fixed: group from the full lineage map; Ver10 day rule kept (no type = 15 days) |
| F3 | minor | `read_archives.R` compares another fit copy than the original | fixed: the copy at ALFA-K's minobs is used; others compared on summary, data, trend, settings |
| F4 | minor | window order depends on the locale | fixed: radix (locale-independent) ordering |
| F5 | minor | two kept cross-checks are now circular | noted in the chain README |
| F6 | minor | staleness markers miss fit files; build marker has no inputs | noted in the chain README (rerun a step after its upstream is regenerated) |
| F7 | minor | absolute paths in markers and tables | noted in the chain README (moving benchmark_rc stops, never misleads) |
| F8 | minor | `link_c7` stops when a chosen window's KARST fit failed | fixed: failed KARST fits recorded, not linked; C7 reads A1 directly |
| F9 | minor | no provenance file with the outputs | noted: run.Rds carries key, seeds, code and image hashes |
| F10 | minor | reference curves not rounded as Ver10 (plots only) | fixed: rounded to 0.1 degree |
| F11 | minor | consumers outside the drivers still tied to the old window set | noted in the chain README; none run by a driver |
