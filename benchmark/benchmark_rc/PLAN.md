# benchmark_rc: reproducible regeneration of every result of the review round

Approved by Tao on 2026-12-03 (00:29 plan; decisions confirmed the same
night). **Executed by Claude**, not Codex. The Codex sessions on
`review_2026_12` must not write anything into `benchmark/benchmark_rc/`.

## 1. Why

Codex's isolated rebuild (`review_2026_12/DECISIONS.md`, 2026-12-02 22:50
and 2026-12-03 00:03) found:
- the alfak fits of the round cannot be reproduced. Each fit ran in a new R
  process without `set.seed()`, so alfak's bootstrap drew from a state set by
  time and process ID, and no fit record holds that state;
- on 15,265 states, the largest difference from the archived fits was
  1.4e-17 for KARST, 0.026 for alfak-dev and 0.072 for alfak-main;
- with seed 20261202, both alfak builds repeat exactly in fresh R processes.

## 2. What is affected (assessment of 2026-12-03, from the code)

| Random source | Seeded | Affects |
|---|---|---|
| `alfakR::alfak()` (both builds): `rmultinom` bootstrap of the counts, `sample()` in the Kriging bootstrap, cross-validation on those | no | every alfak fit of the round (Salehi WP2, Curtis WP3, U0–U4 WP4, L1–L3b WP5, WP6) and every forecast, score, contrast and figure built on them |
| `karst::as_alfak()` posterior draws (`solver$draw`, `rnorm`) | no; the means are exact by the symmetric pairs, the single draws are not | everything that uses KARST draws or bootstrap columns (e.g. WP2 forecasts per bootstrap replicate) |
| `alfakR::predict_evo(prediction_type = "ABM", abm_seed = rep)` | yes | reproducible itself; inherits the fit's randomness through the landscape |
| simulations, datasets, landscapes, profiles, summary bootstraps | yes | Codex matched 2 trajectory and 3 observation digests |
| rc freeze, paper benchmark round 6ae2a24 (`Code/paper/R/fit.R`, `scripts/run_task.R`), Salehi rate grid, Kester; the alfak fits of the paper round came from the alfak2-era round | no | the Salehi and paper-ABM fits used by WP1, WP2 and WP5, and the Ver7 panels built on them |
| rc freeze, own benchmark (`run_task.R`: `set.seed(dataset$seed)`), own rate grid (`rc/own_task.R`) | yes | probably reproducible, never verified |
| the ALFA-K authors' published alfak-main fits | unknown | used as alfak-main's all-time-point Salehi fits in WP1 and WP2 |

The Ver8 panel ledger (`review_2026_12/archive/Ver8/panel_ledger.tsv`) has
141 panels:
- 108 involve alfak fits: 86 carried over from Ver7 (Salehi 42, the paper's
  ABM main and varyMisseg sets, the own benchmark, the paired landscapes,
  patient data, and others) and 22 new in Ver8;
- 11 involve KARST only.

The alfak side of nearly every comparison panel is affected. Whether a
conclusion changes is known only after regeneration.

## 3. Decisions (Tao, 2026-12-03)

1. **New folder** `benchmark/benchmark_rc/`, locally and on RED
   (`/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc/`).
2. **Old folder** `benchmark/review_2026_12/`: left as it is for now (not
   made read-only, not deleted). No new step reads its results; its code is
   copied.
3. **Floating-point differences are allowed.** A replay must agree exactly
   on discrete fields and within a fixed tolerance on continuous ones
   (section 5); no node pinning.
4. **Everything is redone:**
   - the round's work packages (WP0–WP7) and the low-rate plan (L1–L5);
   - the expansion (Experiments A/B, the rolling design, the observation
     questions);
   - every rc freeze study that a Ver7 or Ver8 panel used: paper benchmark,
     own benchmark, rate studies, Kester, patient data.
5. **Published alfak-main fits:** no longer used as results; only the
   external reference of the alfak-main reproduction check.
6. **Claude executes.**
7. **The report is Ver9**, built only from `benchmark_rc` results; Ver8 is
   superseded and kept.

## 4. Layout

**Layout (revised 2026-12-03 during M0).** The rc freeze's code was built for
a full rerun: every path comes from `rc_env.sh`, and its output root
`RC_RESULTS` has the layout of `results_rc`. The review round's code takes
code and result paths from one root, `ROUND_HOME`. Both are therefore run
**as they are**, each in its own workspace. Changing their path logic would
risk errors and would make the outputs harder to compare with the old
layouts. The numbered steps of the standalone layout are kept as an index:
`Results/report/panel_ledger.tsv` maps each Ver9 panel to its step, script,
build and inputs.

```text
benchmark/benchmark_rc/
  README.md  DECISIONS.md  PLAN.md (copy of this file)  Code/ORIGIN.tsv (copied files, origin, sha256)
  Code/
    common/  repro.R (seeds, RNG, sidecars, comparisons, input guard),
             rprofile.R (seeds every R process from its task key), check_rng.R (static check)
    env/     env.sh (paths, container call), build_libs.sh, builds.tsv
    hpc/     job.sh, submit.sh (with the add-hours monitor), replay tools
    rc/      the rc freeze's Code/, mirrored (paper, own, rc, kester, patch, dev_repo, hpc, monitor);
             rc_env.sh points at benchmark_rc
    review/  the review round's code (lib, sim, wp1–wp7, env, hpc)
    report/  the comparison report's build code (Ver7 Comp code), to build Ver9
  Data/
    rc/        the rc freeze's data/ (inputs only; reference/ = the ALFA-K paper's
               published outputs, read only by the reproduction check and labelled panels)
    software/  source archives (karst 50e5889, alfakR 4ad82b0) with sha256
    real/      Curtis pilot inputs (RED only)
  Results/
    00_provenance/  environment probe, static checks, replay gates, jobs.tsv, logs
    rc/             RC_RESULTS: parts 0–4 of the rc freeze, regenerated (layout of results_rc)
    review/         ROUND_HOME workspace of the review round (code folders are links into
                    Code/review; data/, fits/, scores/, tables/, figures/ are its results)
    expansion/      the expansion's new parts
    report/         Ver9 and its panel ledger
```

**Git.** Only code and English Markdown are tracked. `.gitignore` ignores
`Data/` and everything in `Results/` except READMEs before anything is
written there.

**Inputs (`Data/`)** are copies with SHA-256:
- Salehi counts, lineages and metadata;
- the ALFA-K paper's ABM and varyMisseg simulations (fixed external inputs);
- the own benchmark's datasets: regenerated by their seeded generator and
  compared with the frozen copies;
- Kester count tables;
- the pancan inputs;
- the Curtis pilot counts, regenerated from the Numbat outputs by the v0 rule
  (RED only);
- the paper's published outputs (`reference/`), read only by the
  reproduction check and by panels that show the paper's own numbers as a
  labelled reference.

## 5. Reproducibility standard

**Seeds.**
- Each task's seed is the first 31 bits of SHA-256 of
  `benchmark_rc|<study>|<task key>`, stored in its task table.
- Each random stage draws from a sub-seed derived the same way from the task
  seed and the stage name:
  - `fit`;
  - `as_alfak`;
  - `xval`;
  - `forecast/<replicate>`;
  - `bootstrap/<analysis>`;
  - `simulate`;
  - `sample`.
- Every R process starts with
  `RNGkind("Mersenne-Twister", "Inversion", "Rejection")` and the task seed.
  Each stochastic call is preceded by its sub-seed.
- `predict_evo` and the simulators never get `seed = -1`.

**Threads.** OMP, OpenBLAS and MKL run with 1 thread; TMB runs with 1 thread.

**Environment.** Every output records:
- the image SHA-256;
- the library builds, with commit and source SHA-256:
  - KARST 50e5889;
  - alfak-dev f93b2d2 (in the image);
  - alfak-main 4ad82b0;
  - rvsim;
- the code-tree hash of `Code/`.

**Sidecars.** Each output object keeps scientific fields apart from
provenance (host, times, CPU model). A sidecar records the task key, seed,
sub-seeds, builds, `RNGkind`, `sessionInfo`, node and CPU model. Digests
cover the scientific fields only.

**Static check (`check_rng.R`).** It must pass before every launch. It fails
on:
- a stochastic call without a preceding sub-seed;
- `seed = -1`;
- `random_device`;
- a time-based seed.

**Path guard (`guard.R`).** Inputs may come only from `Data/` and `Results/`
of `benchmark_rc`. A path into `review_2026_12/`, `rc_1.1.4/results_rc/` or
`Data/reference/` (outside the reproduction check and the labelled
reference panels) stops the task.

**Replay gate.** Before every production array, and once more on the
finished results:
- rerun at least one task per method × data type × memory tier, and no fewer
  than 2% of tasks, in fresh processes on other nodes;
- discrete fields must be identical: frequent sets, domains, karyotype
  lists, counts, success or failure;
- continuous fields must agree within absolute 1e-10 or relative 1e-8;
- one full chain (a landscape or input to a report panel) is replayed as well;
- a failure stops the work (section 8).

## 6. Order of work

| Milestone | Content |
|---|---|
| M0 | Plan, skeleton, `.gitignore`, reproducibility layer, static check, path guard, library builds on RED, replay of small seeded fits of every method |
| M1 | Inputs into `Data/` with checksums; own benchmark datasets regenerated and compared; Curtis counts regenerated on RED; alfak-main reproduction check redone with seeded refits |
| M2 | Simulations: the round's sets (U0–U4, L3a/L3b), the expansion's sets (Experiments A/B, new schedules), and the paper-ABM inputs as fixed data. Digests compared with the old trajectories as a check of the seeded generators |
| M3 | Fits: real data first, in Noemi's order: the Salehi worked example and ledger, every Salehi design, Curtis. Then simulations: paper benchmark, own benchmark, round sets, expansion sets. Then rate studies (paper rate grid, own rate grid, fig2d_truth, fig2d_misseg, forecast rate, the noise and dispersion studies shown in Ver7, L1–L5) and Kester |
| M4 | Forecasts, scores, contrasts, profiles, summaries; exploration, freeze of primary endpoints, then the sealed split (with Tao's approval) |
| M5 | Ver9, built only from `benchmark_rc` results, with a panel ledger; Ver8 marked superseded |

Every study keeps the settings of its original plan, with three differences:
- the seeds;
- the three fixed builds (rate studies that used KARST 6ae2a24 are refitted
  with 50e5889);
- the published alfak-main fits are replaced by seeded alfak-main refits.

## 7. HPC

- No CPU budget. Each array gets a timing pilot that sets its memory tier and
  time limit.
- One fit or one simulation per task, no array throttle.
- qos `xxlarge`, with the add-hours monitor in qos `small` for 3 days.
- Check for TIMEOUT after each array. NODE_FAIL tasks are left to Slurm's
  requeue.
- The node exclusions of the round apply.
- Every array is recorded in `DECISIONS.md` with timing evidence, resources
  and job IDs.
- Routine choices proceed under this approval.

## 8. Stop and ask Tao

- the replay gate or the static check fails in a way not explained by a code
  bug in `benchmark_rc` itself;
- a library cannot be rebuilt from its source archive, or a build differs
  from its recorded SHA-256;
- an input differs from its recorded checksum, or a seeded regeneration of
  frozen simulated data differs from the frozen copy;
- any change to a frozen design, split or primary endpoint after exploration
  has started;
- opening the sealed split;
- deleting or overwriting anything outside `benchmark_rc`.
