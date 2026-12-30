# Stage-1 code audit of part E (2026-12-03)

An independent reviewer audited all new and changed code of part E. It was
read-only and had not taken part in writing the code. It received the code,
PLAN_E.md, the approved plan and DECISIONS.md, but not the operator's
conclusions. The audit covered:
- `Code/expansion/**`;
- the E1 landscape families in `Code/review/sim/landscape` against the pre-E1
  baseline;
- `g3_expansion.R`;
- `round_env.sh`, `setup_workspaces.sh` and `build_libs.sh`.

It reported 15 findings: no blockers, 2 major, 10 minor, 3 notes. The table
gives each finding and what was done about it.

| # | Severity | Finding | Disposition |
|---|---|---|---|
| 1 | major | E's design tables were written into `Results/review/data/sim/design/expansion`, and the review round's `10_design.R` refuses a non-empty `data/sim/design`. Pre-existing: `10_design.R` also refused once any fit existed, and WP3 writes `fits/curtis` | **Fixed.** E's design moved to `Results/expansion/design`; the misplaced 13:27 tables were moved to `Results/00_provenance/discarded/2026-12-03_expansion_design_misplaced`. `10_design.R`'s guards now check only its own outputs and the simulation fits `fits/U0`–`fits/U4`, so real-data fits (WP2, WP3) no longer freeze the simulation design. The collision check against the review tables is recorded in `design_meta.tsv` (`review_tables_checked`). The ranges are disjoint by construction |
| 2 | major | The random-stream gate could reuse stale replicas: `--gate` skipped existing files, and compare checked no provenance and no count | **Fixed.** `--gate` stops on an existing replica. `tasks` refuses a gate folder that holds replicas or results. `compare` requires 24 distinct trajectories, one code hash across replicas, and the replica's rvsim sources equal to the build in use |
| 3 | minor | Gate coverage: extra days and `missing_days` not compared; extinct trajectories pass trivially; nothing replays E's new-family populations | **Fixed in part.** `missing_days` is compared on the stored record days, and trajectories with no passages or with extinction are reported. **Pending:** a post-run replay of at least 2% of E's populations, stratified by family, into a fresh root (E4 step, before any fit) |
| 4 | minor | Sealed outcomes in logs (`20_landscapes.R` medians over both splits; population log lines) | **Fixed.** Sealed rows go to `landscapes_built_sealed.tsv`, which is written but not read. Screen output shows exploration rows only. Population log lines of sealed trajectories carry no outcome |
| 5 | minor | P's stored `valley_depth` was not scaled with the strength | **Fixed.** `rv_scale_strength` scales it by the ratio (nothing read it) |
| 6 | minor | Design writes were not staged; `--force` left old landscape objects; consumers checked only the id | **Fixed.** `10_conditions.R` writes to a staging folder and renames it into place after all checks; `--force` replaces the whole folder. Every landscape object carries `landscape_seed` and `design_sha256`, and the qualification and population scripts check both |
| 7 | minor | The `ROUND_BIND_RW` guard was a string-prefix check (`../` or a link could open a read-only input) | **Fixed.** The path is resolved with `realpath -e`, must lie under `Results` outside `Results/review`, and must contain no `..`. Tested on RED: `Results/expansion` accepted; `Results/../Data/rc`, `.rc_view/data`, `Results/review`, `Data/rc` and a missing folder refused |
| 8 | minor | Unsafe window when rvsim is swapped; a task would silently compile with other flags | **Fixed for E.** Every E script requires the prebuilt simulators (`ex_require_rvsim`); swaps were done while no job that loads rvsim was queued or running |
| 9 | minor | Provenance of rule files and design outputs | **Fixed in part.** Every E output has a `.prov.tsv` sidecar (task key, seed, code hash, image, builds, rvsim source md5, sha256 of every input). **Pending:** the consumer of `config/informative_rule.md` (after E4) records the rule's sha256 |
| 10 | minor | E2 had no written pass/fail criterion; NA correlations without a reason | **Fixed.** `qualify/11_summary.R` states the structural failures that stop E (missing rows, non-finite values, founder fitness ≤ 0, A/E/P/T one-step SD off the reference by more than 1%); everything else is reported, not judged. A `cor_note` column gives the reason for each NA correlation |
| 11 | minor | `targets.R` ignored a failed rename; Mac outputs sat at the production path | **Fixed.** The rename is checked; the local file was moved to `Results/expansion/families/checks_local/` |
| 12 | minor | `landscape.h` relied on R for K/S viability bounds and non-empty complexes | **Fixed.** `landscape_from_list` requires `min_cn` ≥ 1 and `max_cn` = `n_states` on every chromosome for K and S, and at least one subunit per complex. rvsim rebuilt (job 22852672), G3 rerun: pass |
| 13 | note | The 0.8 bridge cannot use E's own GRF seeds since 13:17 | **Fixed.** PLAN_E E4 now says the bridge is the gate's 0.8 U0 replicas |
| 14 | note | README text was stale; the gate tasks table lacks the `--gate` flag | **Fixed.** README updated; the driver's `e4_gate` step writes the flag into its task table |
| 15 | note | Seeds by index (frozen table); P landscapes of one level identical up to labels; record days limit E5 schedules | **Kept as design properties.** E5 schedules must use the 51 record days |

## Found while running on RED

- **G3 regression mismatch.** G3's regression failed on RED for A, E and D
  fitness (job 22839910): it compared the pre-E1 sources compiled by
  sourceCpp with the rebuilt rvsim (other compiler flags).
  - Fix: G3 now compiles the old and the current sources the same way, and
    reports the in-use build's largest difference separately (≤ 1.4e-14).
  - A separate check compares the production builds directly
    (`families/check_rvsim_old_new.R`). The pre-E1 rvsim and the rebuilt
    rvsim, both made by `build_libs.sh`, give identical fitness, viability
    and populations of both simulators for G, A, E, D and N (jobs
    22853394–22853396: PASS).
  - G3 on RED with the final build: 50 of 50 pass (job 22853137).

# Stage-1 code audit of E5–E8 (2026-12-03, second reviewer)

A second independent read-only reviewer audited:
- `schedules/10_forecast_design.R` and `schedules/20_observations.R`;
- `fits/20_fit_task.R` and `fits/10_make_tasks.R`;
- `forecast/30_forecast_task.R`;
- the new driver steps.

It ran local tests, including an alfak f93b2d2 build in scratch. It reported:
1 blocker, 6 major findings, 6 minor findings and 3 notes. All were fixed before
any fit. No E5–E8 job had run on RED.

| # | Severity | Finding | Disposition |
|---|---|---|---|
| 1 | blocker | Fit columns were calendar days. ALFA-K is not invariant to the time origin: with relative vs absolute labels the fitted landscapes correlate 0.05–0.47, against 0.92–0.94 between seeds. KARST's `as_alfak(first_time)` shifted the efflux constant | **Fixed.** Columns are days since the first visit, as in the review round's datasets. Absolute days are kept in `settings$expansion$absolute_days` |
| 2 | major | The true-landscape and neutral references and the scoring support were built from each input's own fitted maps. With failed fits the references collapsed to the start's karyotypes, and arms at one start got different references | **Fixed.** One support per (population, start), independent of any fit: the start's karyotypes, up to 2,000 one-step and 2,000 two-step neighbours (the own benchmark's node rule, identity seed), and every fitted map at that start. The references run once on it, and every arm's scores at a target use it |
| 3 | major | The old and long series (ending at day 1,000) had no record days between 1,000 and 1,440 | **Fixed.** Record days 1,020–1,200 every 20 days, 1,300 and 1,400 added (63 record days). Post-series forecast targets are the record days up to 400 days after the cutoff, for all three series (matched horizons, no forecast longer than 400 days outside the rolling series). The design is regenerated on RED and the random-stream gate reruns with these days (its first replicas were cancelled before they ran) |
| 4 | major | The header claimed passage distance, realised depth and the day-120 passage bridge, but none was implemented | **Fixed in part.** Scores carry `passages_elapsed` (passages between start and target, from the truth's passage log); realised depths are the arm's `depths`. The header now says the passage-based day-120 bridge (D4: minobs 5, 10, 20) is **pending** |
| 5 | major | Fixed-budget arms started from, and were baselined on, a separate small draw | **Fixed.** Budget visits are nested subsamples (without replacement) of the 1,000-cell draws; every arm at a start starts from the same 1,000-cell draw and shares persistence |
| 6 | major (operational) | Forecast tasks were one per population (days of CPU), not checkpointed; the monitor could expire during a long afterok wait | **Fixed.** One task per (population, start visit), one output file each. `e7_forecasts` is submitted by hand only when every fit of the stage has run, with no afterok wait. Cost per task is sized by the pilot before stage 1 (D2 may be revisited with the measured numbers) |
| 7 | minor | The count verification re-implemented the rule; mutations of the builder passed | **Fixed.** The builder itself runs on synthetic 5-, 10- and 20-visit series and the three real series. It asserts the exact (cutoff, target) pairs, that endpoint and full arms share first day, cutoff and targets, and that full arms train on visits 1..j and endpoint arms on {1, j}. The design's rolling arms must equal a fresh builder run. All checks pass |
| 8 | minor | Driver and provenance pitfalls: afterok deadlock, no retry, no check of observations before fits, positional fit ids, unchecked md5s | **Fixed.** `e6_retry` (fits without `run.Rds`, at more memory; `FINAL=1` sets `RC_FINAL_MEMORY`). `e6_fits` refuses while any observation file of the stage is missing. The forecast task stops on a fit made for another input or method, or from other observations (md5), and on observations drawn from another truth file (md5) |
| 9 | minor | Interpolation only for rolling endpoint arms; retrospective only for full arms | **Fixed.** Interpolation for every two-visit arm with held-out visits of its series (rolling endpoint arms, count m02, core n2g42 on the n8g6 visits). Retrospective for every arm |
| 10 | minor | Scored against the latent truth only; no support coverage; failed fits without their reason | **Fixed.** Each row is also scored against the drawn 1,000-cell target sample (`log_score_sample`, `log_gain_sample`). `coverage` is the share of the target's cells on karyotypes the forecast reaches. A failed fit's message is carried into its rows |
| 11 | minor | No node set for landscape recovery (alfak-main keeps no kriging object) | **Fixed.** Each fit saves `predictions.rds` on its input's scored nodes: the review round's rule, identity seed, the same for every method of the input |
| 12 | minor | The design meta said observation seeds ≥ 4,000,000 | **Fixed.** It now states the identity-keyed seeds |
| 13 | minor | `ex_sha256` returned NA for a missing input; the sidecar was written after the result | **Fixed.** A missing input stops. Observations and forecasts write the sidecar first, and count as existing only with it |
| 14 | note | `set.seed` before `predict_evo` had no effect; every forecast used `abm_seed` 1..5 | **Fixed.** Replicate i's `abm_seed` is keyed by identity (population, start, i), and shared by every method and reference at that start (common random numbers within a comparison) |
| 15 | note | About 23 expected seed collisions over 317,000 observation seeds | Kept: they fall on different populations |
| 16 | note | The review's `sim/20_trajectory.R` logged outcomes of sealed U2 trajectories | **Fixed.** Log lines of sealed trajectories carry no outcome |

Also found in the local forecast test: the log score saturates once the true
population has left the forecasts' reach. 160 days after the start every
method, including the true landscape, scored exactly as persistence, while W1
still separated them. The new `coverage` column identifies such rows.
