# Fig. 2c two-time-point chain (benchmark_rc)

This folder ports the Fig. 2c sub-analyses of paper round 6ae2a24 into
benchmark_rc so that they run on RED, in the image, from this round's seeded
fits. The old code was stored next to its outputs in
`rc_1.1.4/results_rc/part1_paper/round_6ae2a24/analysis/fig2c_two_timepoints/`
(`alfak_windows`, `native_full_population`, `shared_full_parent`). Only that
code was copied; no old result was read.

Decision (DECISIONS.md, 2026-12-03 10:34): the full chain is ported and the
windows are **re-selected** from the seeded A1 fits. The set of windows and
daughters may therefore differ from the old 35 windows and 44 daughters.

The chain feeds three later studies:
- C4 `fr_salehi` and C6 `od_step0` read `shared_full_parent/{daughter_angles.tsv, maps/, forecasts.rds}`
  (`Code/rc/patch/rc_paths.R`, `rc_shared_parent`);
- C7 `mp_salehi` reads the KARST fits linked by `link_c7`.

Nothing here has been run. Every R file was parse-checked and every shell
file was checked with `bash -n`. The static check `Code/common/check_rng.R`
passes on this folder.

## Layout

| File | Role |
|---|---|
| `run_chain.sh` | Driver: submits steps with afterok dependencies (see below) |
| `R/common.R` | Paths from the environment, strict inputs, atomic writes, completion markers, centroid and angle, endpoint of archived forecasts, reference curves, plot saving |
| `R/selection.R` | Port of Ver10's `doc/report/versions/Ver10/build/salehi_selection.R` (sources `Code/rc/paper/R/{labels,select}.R`) |
| `audit/build_audit.R` | Step `audit` (new; the old producer was never saved) |
| `alfak_windows/{read_support,score,plot}.R` | Steps `support`, `alfak_windows_score`, `alfak_windows_plot` |
| `native_full_population/{read_archives,forecast,abm_one,collect_abm,score,plot}.R` | Steps `nfp_forecast` (with `read_archives.R`), `nfp_abm`, `nfp_collect`, `nfp_score`, `nfp_plot` |
| `shared_full_parent/{build,prepare,simulate,verify_stock,score,plot}.R` | Steps `sfp_build`, `sfp_prepare`, `sfp_simulate`, `sfp_verify`, `sfp_score`, `sfp_plot` |
| `shared_full_parent/abm_input_lookup.cpp`, `prepare_abm_source.py` | The analysis-only ABM input loader and how it was derived (sha256 values in `build.R` and below) |
| `link_c7/link_c7.R` | Step `link_c7` |

Outputs go to
`RC_RESULTS/part1_paper/round_6ae2a24/analysis/fig2c_two_timepoints/`
(`ROOT` below), in the subfolders `audit`, `alfak_windows`,
`native_full_population`, `shared_full_parent` and `status`. `status` holds
the completion markers. The one exception is `link_c7`, which writes under
`RC_RESULTS/part4_rate_choice/marginal_pl/upstream/`.

## Running

On the RED login node, from benchmark_rc:

```bash
bash Code/rc/fig2c_chain/run_chain.sh check        # static check in the image (before every launch)
bash Code/rc/fig2c_chain/run_chain.sh select       # audit -> support -> alfak_windows_score -> plot, link_c7
# wait until `run_chain.sh status` shows alfak_windows_score complete, then
bash Code/rc/fig2c_chain/run_chain.sh downstream   # nfp_* and sfp_* (arrays sized from the task tables)
```

**Upstream requirements:**
- A1 (`brc_paper.sh analysis`) must be complete before `audit`: `round_6ae2a24/tables/`
  needs `salehi_scores.Rds`, `salehi_inputs.Rds`, `ksets.Rds` and `salehi_reference.Rds`,
  and the fits and forecasts must be under `fits/salehi`.
- A4 (`submit_align.sh tasks`) must be complete before `sfp_prepare`: `round_6ae2a24/align_karst/fits/salehi`.
- To chain on running A1/A4 jobs instead, set `DEPEND=<ids>`. The ids are added to every step submitted.

**Behaviour of `run_chain.sh`:**
- Steps given together are submitted in order with afterok dependencies.
- A prerequisite that is not given must already be complete.
- Array sizes are read from the task tables, so `downstream` waits for `select`.
- Resources can be overridden with `CPUS_<step>`, `MEM_<step>` and `TIME_<step>`.
  `TIME` is at most 12:00:00 (qos xxlarge); `submit_rc*.sh` adds the add-hours monitor.
- The defaults are guesses: the old chain recorded no resources, and no timing pilot has run.
- `run_chain.sh` adds this folder to the image's mirror of `Code/rc`
  (`RC_RESULTS/work/Code`, built once by `rc_container_rscript`) if the mirror predates it.
  It only adds links; it never removes the mirror.

**Rerun rules:**
- A non-array step writes `status/<step>.done.tsv` last. The marker holds the md5 of its table inputs and outputs.
- A rerun skips a complete step.
- It stops instead if an input changed since the step completed (stale outputs) or an output changed.
- To rerun, remove the outputs and the marker.
- An array task skips an output that exists and belongs to it. It stops on an output that belongs to another task (stale).

## Steps

| Step | Kind | Reads | Writes (under ROOT) | Prerequisites |
|---|---|---|---|---|
| `audit` | job | A1 `tables/salehi_scores.Rds`, `salehi_inputs.Rds`; A1 `fits/salehi/*/ends/{alfak,karst}/minobs_*/landscape.Rds`, ALFA-K `abm_preds/`; Salehi inputs | `audit/daughter_angles.tsv`, `audit/excluded_rows.tsv` | A1 |
| `support` | job | audit; A1 KARST `run.Rds`, `landscape.Rds` (minobs 5, 10, 20) | `alfak_windows/observed_support.rds`, `support_fits.tsv` | audit |
| `alfak_windows_score` | job | A1 `salehi_scores.Rds`, `ksets.Rds`; audit; support | `alfak_windows/aligned_daughters.tsv`, `aligned_summary.tsv`, `windows.tsv`, `tasks/{nfp_abm,sfp_windows,sfp_sim}.tsv` | audit, support |
| `alfak_windows_plot` | job | aligned daughters, audit, `salehi_reference.Rds` | `alfak_windows/fig2c_alfak_windows.{pdf,png}` | alfak_windows_score |
| `link_c7` | job | `windows.tsv`; A1 `fits/salehi/<w>/ends/karst/minobs_10/{run,karst_fit}.Rds` | `RC_RESULTS/part4_rate_choice/marginal_pl/upstream/outside_rank_salehi_fits/<w>.Rds` (links) and `outside_rank_salehi_fits.tsv` | alfak_windows_score |
| `nfp_forecast` | job | `windows.tsv`; A1 KARST fits (all minobs copies), ALFA-K and KARST `abm_preds` at ALFA-K's minobs | `native_full_population/archived_inputs.rds`, `native_forecasts.rds` | alfak_windows_score |
| `nfp_abm` | array (windows x 2 policies x 5 seeds) | the two files above | `native_full_population/abm_reps/rep_<id>.rds` | nfp_forecast |
| `nfp_collect` | job | `tasks/nfp_abm.tsv`, all replicates | `native_full_population/abm_forecasts.rds` | nfp_abm |
| `nfp_score` | job | aligned daughters, support, audit, archives, native and ABM forecasts | `native_full_population/daughter_angles.tsv`, `summary.tsv` | nfp_collect |
| `nfp_plot` | job | nfp daughter angles, `salehi_reference.Rds` | `native_full_population/fig2c_full_population.{pdf,png}` | nfp_score |
| `sfp_build` | job | `abm_input_lookup.cpp` (Code) | `shared_full_parent/cpp_cache/`, `cpp_driver.txt` | none |
| `sfp_prepare` | array (windows) | `tasks/sfp_windows.tsv`; A1 landscapes and KARST fit at ALFA-K's minobs; A4 `align_karst/.../{alfak,karst}/minobs_<m>/landscape.Rds` | `shared_full_parent/maps/map_<i>.rds`, `window_audits/window_<i>.rds` | alfak_windows_score, A4 |
| `sfp_simulate` | array (windows x 5 seeds) | maps, `cpp_driver.txt`, A4 ALFA-K `abm_preds/rep_<seed>.Rds` | `shared_full_parent/reps/rep_<id>.rds` | sfp_prepare, sfp_build |
| `sfp_verify` | job | window audits, smallest map | `shared_full_parent/stock_check.rds` | sfp_prepare |
| `sfp_score` | job | task tables, aligned daughters, nfp `archived_inputs.rds` and `daughter_angles.tsv`, reps, audits, stock check | `shared_full_parent/forecasts.rds`, `window_audit.tsv`, `stock_check.tsv`, `seed_sensitivity.tsv`, `daughter_angles.tsv`, `summary.tsv`, `fr_salehi_tasks.tsv` | sfp_simulate, sfp_verify, nfp_score |
| `sfp_plot` | job | sfp daughter angles, `salehi_reference.Rds` | `shared_full_parent/fig2c_shared_full_parent.{pdf,png}` | sfp_score |

The names and formats that C4, C6 and C7 read are kept:
- `shared_full_parent/daughter_angles.tsv` (columns `window`, `daughter`, `daughter_uid`, `lineage`,
  `alfak_angle`, `karst_native_angle`, ...);
- `maps/map_NN.rds` (`window`, `day`, `minobs`, `keys`, `allocated`, `parent_counts`, `alfak`,
  `karst_native`, `karst_export`);
- `forecasts.rds` (`[[window]][[method]]$mean_freq`, `centroid`, `per_seed`);
- the C7 folder of `<window>.Rds` fits.

## The audit (step 0)

The old chain started from `fig2c_two_timepoints/daughter_angles.tsv`, a
"daughter UID audit" whose producer was never saved. `audit/build_audit.R`
rebuilds what its consumers need.

1. **Selection.** Ver10's rule (`R/selection.R`) is applied to the two "2 time points" fits.
   The two fits are `alfak dev2@f93b2d2` and `KARST` (design `ends`). Inputs marked not analysable
   in `salehi_inputs.Rds` are left out for both methods.
   - `select_paper()` keeps the best minobs per trajectory by CV score, requiring xv > 0.
   - It then keeps the best trajectory per forecast origin. The origin is `clean_id`, the
     trajectory's last passage.
   - `eval_rows()` keeps the evaluation day: 25 for the p53 lines, 15 otherwise.
   - Then metric `euclidean` with a finite angle, which are the Fig. 2c values. Rows with a
     non-finite angle go to `excluded_rows.tsv`.
2. **Daughter of each row.** The score rows carry no daughter id.
   - The scorer (`Code/rc/paper/R/metrics_salehi.R`) scores each uid of `lineages[[fi]]$dec1`.
     It uses the last two columns of the first input file whose name contains the daughter's
     `<datasetname>_<timepoint>`, restricted to the fit's landscape list.
   - The audit recomputes, for every daughter on that list, three values: the
     parent-to-daughter centroid distance (`base`), the daughter entropy (`entropy_true`) and its
     treatment (`test_treat`).
   - It requires exactly one matching daughter per row (tolerance 1e-7), and no daughter matched
     twice.
   - It also checks that the scorer's file holds the same parent and daughter counts as the
     daughter's two-passage edge, which the consumers use.
3. **Rows.** There is one row per held-out daughter of either selection. `selection` is
   `both`, `ALFA-K only` or `KARST only`. The columns are:
   - identity: `parent_uid`, `daughter_uid`, `parent` and `daughter` (as "datasetname
     timepoint"), `group` (lineage type), `origin`, `forecast_day`, `edge`;
   - per method: `window_*`, `minobs_*`, `cv_*`, `plotted_angle_*`, `observed_change_on_list_*`;
   - for ALFA-K-selected daughters only:
     - `angle_KARST_on_ALFAK_selection` and `cv_KARST_on_ALFAK_selection`: KARST's row at
       ALFA-K's window, minobs and day, matched the same way;
     - `full_population_angle_ALFAK`: ALFA-K's archived forecast, the mean of 5 replicates at the
       day, from the full parent to the full daughter;
     - `parent_fraction_in_list_ALFAK` and `daughter_fraction_in_list_ALFAK`: on ALFA-K's list.

**Uncertainties of the reconstruction:**
- The old audit's exact column set and row order are unknown, and the `selection` labels are
  new. Only the columns its consumers read were reconstructed:
  - `alfak_windows/score.R`: `window_ALFAK`, `minobs_ALFAK`, `daughter_uid`, `parent_uid`,
    `forecast_day`, `group`, `parent`, `daughter`, `plotted_angle_ALFAK`,
    `angle_KARST_on_ALFAK_selection`;
  - `native_full_population/score.R`: `full_population_angle_ALFAK`,
    `parent_fraction_in_list_ALFAK`, `daughter_fraction_in_list_ALFAK`.
- Any further columns of the old file (for example other KARST diagnostics marked "..." in the
  task) are not rebuilt.
- The old `training_endpoints_by_origin.tsv` and `paired_summary.tsv` of the same folder have no
  known producer and are not rebuilt.
- Whether the old audit used metric `euclidean` rows (its angle is the same for all four metrics)
  and dropped non-finite angles is inferred from Ver10's `extract_data.R`, which builds Fig. 2c
  that way.
- The identification assumes no two daughters of one parent share `base`, `entropy_true` and
  treatment to 1e-7. The step stops if they do.
- On the local copy of the Salehi inputs, every daughter with an input file is scored from its
  own edge's counts; 8 daughters have no input file and get no row.

## Changes from the old code, and why

**Paths and environment:**
- Every path comes from `RC_HOME`, `RC_RESULTS`, `RC_UPSTREAM` and `PAPER_DATA`. There are no
  `/share`, `../ALFA-K`, `benchmark/paper`, `results_6ae2a24` or `rc_1.1.4` paths. Code is read
  only; outputs and the compile cache go under `RC_RESULTS`.
- Every step runs in the image through `rc_job.sh`. The old chain ran several steps on the Mac:
  `forecast.R`, `collect_abm.R`, the scorers and the plots, plus `fetch_archives.sh` and the
  stdin/stdout streaming of `read_*_red.R`.
- `fetch_archives.sh`, `abm_job.sh` and `job.sh` are dropped. `submit_rc.sh`/`submit_rc_args.sh`
  and `rc_job.sh` replace them, including their retry of image start failures.

**Builds:**
- KARST is 50e5889 (`KARST_LIB`) instead of 6ae2a24. The internals used
  (`parse_karyotypes`, `format_karyotypes`, `karst_pij_cpp`, `sparse_joint_self_probability`,
  `closed_form_forward_r`, `sparse_division_kernel`, `predict()`) exist in 50e5889.
- alfakR is the image's f93b2d2, as before.

**Selection:**
- The windows and daughters come from the new audit, not from the hard-coded 35 windows of
  `read_support_red.R`.
- Every check of 44 daughters, 35 windows, 350 or 175 tasks, or 50 KARST values is replaced by
  consistency checks: unique daughters, one minobs, day and parent per window, task tables
  matching `windows.tsv`, every seed 1-5 present, and the audit's angles reproduced.

**Task tables:**
- The array tasks read their row from the tables written by `alfak_windows_score`, instead of
  index arithmetic over 35 windows. The order is unchanged:
  - `nfp_abm`: window fastest, then policy (domain, full), then seed;
  - `sfp_sim`: window fastest, then seed.
- `windows.tsv` was a result in the old folders. It is now written by `alfak_windows_score`:
  `index`, `window`, `minobs_alfak`, `day`, ordered by lineage, then window.

**Reference curves:**
- The plots took the reference curves and the "Ver10 original" panel from report Ver10's
  `data.json`, which is a result. They now come from this round:
  - sister and unrelated angles from `tables/salehi_reference.Rds` (`collect_salehi.R`);
  - the random-direction curve as exact quantiles of `acos(2B - 1)`, B ~ Beta(21/2, 21/2), where
    Ver10 used 1e5 seeded draws;
  - the first panel of `fig2c_alfak_windows` from the audit's own two selections.
- Labels are English only. The PNG is written by `ggsave`; the old chain used `pdftoppm` and the
  PingFang SC font, which are not in the image.

**Strictness:**
- A missing input, replicate, map, audit or fit stops the step. Before:
  - `read_support_red.R` skipped missing landscapes;
  - `native_full_population/score.R` scored without the ABM forecasts if `abm_forecasts.rds` was
    absent.
- All writes are atomic, through a hidden temporary file and a rename. Step markers prevent
  stale reruns.
- `nfp_score` and `sfp_score` keep the old cross-checks: ALFA-K full-population angle against
  the audit, list-scored angles against `alfak_windows`, observed lengths against
  `native_full_population`, stock simulator against the compiled loader, and daily replay of
  A4's archived forecasts.
  - Two of them are no longer independent: `full_population_angle_ALFAK` and
    `parent_fraction_in_list_ALFAK` are checked against values the rebuilt audit computed from
    the same files with the same code. They now confirm only consistency between steps.

**Known limitations (stage-1 audit, 2026-12-03; AUDIT_STAGE1.md F6, F7, F9, F11):**
- Step markers record the input tables, not every fit file a step reads (landscapes,
  `abm_preds`, `run.Rds`); `sfp_build`'s marker has no inputs. A changed upstream fit is not
  detected by a marker: rerun a step after its upstream is regenerated.
- Markers, `fr_salehi_tasks.tsv` and the C7 manifest hold absolute paths: moving benchmark_rc
  makes a rerun stop with "output changed or missing" (never a wrong result).
- No provenance sidecar per output; each fit's `run.Rds` carries the task key, seeds and the
  code and image hashes (`rc_task_info()`).
- Outside the drivers, `paper/scripts/fig2c_ploidy_census.R` (reads `shared_full_parent/windows.tsv`,
  35 windows), `Code/report/rate/90_b8_composition.R` (reads `oracle_both`, not ported) and
  `patch/forecast_rate/diag/info_check.R` (as-run path) still refer to the old window set; none
  is run by a driver.

**Seeds and hashes:**
- The ABM seeds stay 1-5 (`abm_seed`, and `seed` of the compiled simulator).
- `rc_set_seed("simulate/seed_<s>")` is called before each simulation as well. The R stream is
  not used by the ABMs, but this satisfies the plan's rule of a sub-seed before every
  stochastic call.
- No other step draws random numbers.
- The window audit's `seed_population_hash` and `key_hash` now use `rc_sha256` of the pasted
  values. They were `digest::digest` md5 of the serialized objects.

**ABM input loader:**
- `abm_input_lookup.cpp` is still derived from alfakR f93b2d2 `src/abm_core.cpp` by
  `prepare_abm_source.py`. The source was taken from the local alfakR git checkout. Neither the
  image (installed package, no `src/`) nor `Data/software` holds the f93b2d2 source;
  `Data/software` has only alfakR 4ad82b0.
- Besides the original positional lookup, two replacements remove the `std::random_device`
  branch and the `seed = -1` default. `check_rng.R` rule F3 fails on the first and rule F2 on the
  second. The default is now `NA_INTEGER`, and a missing or negative seed stops the call.
- Locally, the derived file compiled with Rcpp and gave results identical to the unpatched
  f93b2d2 source for seeds 1-3 on a test map.
- `build.R` checks the derived file's sha256 before compiling. The recorded value is
  88b300ec8e4fa4cc26aa980f5aab018a96b47c184643750f2a829b8b1f11f054. The original is
  `src/abm_core.cpp`: blob e179c7aa703b095f2cdf0dfd0b86989f649cc4d7, sha256
  8bf1d368fff620136b0bebefb195a322d56eba169a0fb7c25fe932d8f3543cad. The hashes are kept in code and
  Markdown because the repository ignores `.tsv` files under `benchmark/`. `sfp_build` also runs a
  smoke test against the image's stock simulator.
- The old folder's `align.R` is byte-identical to `Code/rc/paper/R/align.R`, which is sourced
  instead.

**C4 task table:**
- `sfp_score` writes `shared_full_parent/fr_salehi_tasks.tsv` (`window`, `map`). Use it as
  C4's TASK_FILE for `fr_salehi` instead of `Code/rc/patch/forecast_rate/tasks/salehi.tsv`,
  which lists the old 35 windows with `/share/.../map_NN.rds` paths.
- `salehi_task.R` reads the map by basename but names its output after the task's window, so
  the old table would mislabel outputs if the window order changed.

## Not ported, not verified, open points

**Not run:**
- Nothing here has been run, in the image or anywhere else. The audit's matching, the KARST 50e5889
  internals and the resources are unverified on real data.

**Resources and portability:**
- The resource defaults in `run_chain.sh` are guesses. A timing pilot of one task per array
  should set them.
- The compiled loader is built once (`sfp_build`) and loaded on other nodes. If the image's R
  compiles with host-specific flags, a node with an older CPU could fail to load it. That failure
  would stop the task; it would not change results.

**Old analyses not ported:**
- `earliest_full_parent`, `forward_validation`, `oracle_both` and `forward_all_starts` in the
  old folder are not part of this chain.

**Downstream changes to make:**
- C7's `salehi_pl.R` skips `SA000_X6_l_6_d1_4_d2_0` by name. Other C4/C6/C7 texts mention
  35/34 windows and 41/44 daughters; with re-selected windows these counts can change.
- Submit C4 `fr_salehi` with `fr_salehi_tasks.tsv` (see above). C6 `od_step0` lists `maps/` and
  needs no change.
- The `alfak_paper` arm, the published fits, is not used here.
