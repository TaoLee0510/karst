# Round review_2026_12: answering the review of 30 November 2026

This round answers the review of the comparison report Ver7 (plan:
`PLAN.md`, approved 2026-11-30). It changes nothing in KARST. It reorganises
the frozen results of the rc freeze (`../rc_1.1.4`, read only) and adds new
analyses, so that every point of the review is answered with results,
figures and tables.

## Methods

| Name | Package and commit | Where it comes from | Settings |
|---|---|---|---|
| KARST | karst 50e5889 (tag `v1.1.4-rc1`) | the freeze's library (`../rc_1.1.4/Code/env/lib/karst_50e5889`) | `fit_sparse_joint()` defaults; more than two time points: anchored unless "KARST pairwise" or "KARST state space" is named; alfak's files by `as_alfak()` (nboot 500, correct_efflux TRUE) |
| alfak-dev | alfakR f93b2d2 (branch `alfakR_dev2`) | installed in the image | as the paper benchmark (PANcanKFLs): correct_efflux TRUE, passage_times NULL; nboot 500 on the paper's design and Salehi, 45 on the simulators' other designs (decision of 2026-12-01, to keep the fits at about 4,800 CPU-hours instead of 7,500; 45 is the own benchmark's setting for alfak) |
| alfak-main | alfakR 4ad82b0, the version of the ALFA-K paper | `env/lib/alfak_main_4ad82b0`, built by `env/build_alfak_main.sh` from `env/src/alfakR_4ad82b0.tar.gz` (sha256 in `env/src/alfakR_4ad82b0.sha256`) | the paper's own calls: simulated data as its `S02_fit_alfak_abm_sims.R` (passage_times = the column times, nboot 45), Salehi as its `02_run_alfak.R` (passage_times = min:max, nboot 100) |

Population sizes n0 / nb: the paper's ABM design 2e5 / 2e7 (as the paper);
other simulated designs 5e4 / 2e6 (the simulators' founders and cap); Salehi
1e5 / 1e7. The missegregation rate is 5e-5 unless a panel names another.
One forecaster for every method: `alfakR::predict_evo()` of alfak-dev with the
paper's settings.

**The two alfak builds count "frequent" differently** (found by the
inclusion accounting, WP1): alfak-dev takes karyotypes with at least `minobs`
cells over all time points (`rowSums >= minobs`), alfak-main those with more
than `minobs` (`rowSums > minobs`). At the same minobs, alfak-main has fewer
frequent karyotypes in 60% of the paper's ABM fits, 59% of the Salehi fits
and 98% of the varied-rate fits; every published landscape follows the
strict rule. "The same settings" therefore do not give the same frequent set,
and tables say which rule a column used.

alfak-main and alfak-dev are both called `alfakR` and cannot be loaded in
one R session: `ALFAK=main` puts alfak-main's library first
(`env/round_env.sh`, `round_rscript`).

**Check of the alfak-main build** (`env/check_alfak_main.R`, 2026-11-30): 30
inputs the paper fitted (20 ABM, 10 Salehi; minobs 10) were refitted twice
with the paper's calls. Rule fixed beforehand: identical frequent karyotypes,
and median d_pub / d_rep at most 1.5 (d_pub: RMSE of landscape means against
the published fit; d_rep: between the two refits). Result: 29 inputs
comparable; frequent karyotypes identical in all 29; median ratio 0.817. The
30th (ABM `w_0p2_m_5e-05_rep_88`) has no published fit at minobs 10 and 4
time points; it was chosen without checking that (the Salehi inputs were
checked). The initial check failed on completeness. The user approved the
same-stratum replacement `w_0p2_m_5e-05_rep_87`. The second check (RED job
22650254) passed: 30 comparable inputs, identical frequent sets on all 30,
and median ratio 0.821. The replacement alone had a ratio of 2.380.

## Layout

| Folder | Contents | In git |
|---|---|---|
| `env/` | `round_env.sh` (paths, builds, `round_rscript`, `round_monitor`), alfak-main build and check | code only |
| `hpc/` | `job.sh` (one task in the image), `submit.sh` (job or array with its add-hours monitor, logged in `logs/jobs.tsv`) | yes |
| `lib/` | shared R: `methods.R` (one wrapper per method, the same outputs), `fit_task.R` (one fit of a simulated dataset) | yes |
| `sim/` | the unified ABM: two simulators, one interface (`sim/README.md`) | yes |
| `wp1_ledger/` | panel ledger, inclusion accounting, worked example | yes |
| `wp2_realdata/` | the reconciled real-data summary | yes |
| `wp3_curtis/` | Curtis data: inventory, counts, pilot | yes (code holds paths and logic only) |
| `wp4_robustness/`, `wp5_rate/`, `wp6_uncertainty/` | WP4-WP6 | yes |
| `wp7_report/` | standalone Ver8 assembler and compact archive builder | code only |
| `data/` | simulated designs, trajectories, datasets; real-data pointers and the Curtis counts (controlled-derived, HPC and this machine only) | no |
| `fits/` | `<set>/<method>__b<rate>/<dataset_id>/`: `run.Rds`, `minobs_<m>/` (alfak's files), `predictions.rds`, `karst_fit.Rds` | no (HPC only) |
| `scores/`, `tables/`, `figures/`, `ledger/` | long score tables; compact tables the panels read; PDF and PNG figures; panel ledger and inclusion tables | no (archived, D6) |
| `logs/`, `tasks/`, `work/` | job logs and registry; task tables; scratch, checks, builds | no |

The complete copy is on the HPC
(`/share/lab_crd/taoli/Project/karst/benchmark/review_2026_12`); this machine
holds the code, scores, tables, figures and ledger, no fits.

**Dataset ids**: `<simulator>__<set>__<family>-<level>__L<nnn>__<rate condition>__<design>`,
e.g. `abm_alfak__U1__G-w0p8__L012__r1__D-s0480-N4`. The same id without the
simulator prefix names the paired dataset of the other simulator.

## Running

From the round folder on the HPC, with `ROUND_HOME` set to it:

```sh
export ROUND_HOME=$PWD
# a single job
NO_MONITOR=1 MEM=8G TIME=01:00:00 RV_ARGS="arg1 arg2" bash hpc/submit.sh NAME path/to/script.R
# an array: one task per data row of a TSV with a header line
MEM=8G TIME=12:00:00 bash hpc/submit.sh NAME path/to/script.R tasks/table.tsv
# alfak-main
ALFAK=main ... bash hpc/submit.sh ...
```

Time each array before submission and record the task count, requested
resources and estimated CPU-hours in `DECISIONS.md`. Under the user's
standing approval of 2026-12-01, execute the recommended options and use
the full array index list without a concurrency throttle.

**Simulations** (`sim/README.md`): the existing design was generated once.
Keep its IDs, seeds and files. Extend it through the append-only overlay
`sim/design/11_design_low_rate.R`. Use the prebuilt `env/lib/rvsim` library,
then run `sim/20_trajectory.R` and `sim/30_datasets.R` per appended
trajectory, and `lib/fit_task.R` per fit.

**Accounting and provenance.** See `DECISIONS.md` for presubmission estimates,
timing checks, resource requests and job IDs. The cumulative Slurm usage is in
`ledger/slurm_accounting.tsv`. The user approved a 15,000 CPU-hour cap on
2026-12-01. Build identities and hashes are in
`env/builds.tsv`. RED writes the task and monitor IDs to `logs/jobs.tsv`.

**Report.** Prepare the terminology-only figure copies with
`python3 -B wp7_report/legacy_labels.py` using pypdf, ReportLab and Poppler. Run
`python3 -B wp7_report/build.py --preview` while analyses are in progress.
The completed build writes `archive/Ver8/`. The preserved Ver7
page and source archive are under `archive/Ver7/`. Build the final compact
table archive with `python3 -B wp7_report/archive_results.py --version 2` after
the panel ledger and all required result tables exist. The builder writes
`MANIFEST_v2.tsv` with paths, byte counts, SHA-256 hashes and local availability
for the compact inputs. Version 2 includes the
[calling-error supplement](tables/wp4/calling_error_summary.md). Keep the
archives on institute systems.

## Work packages and status

| WP | What | Status |
|---|---|---|
| WP0 | builds, panel ledger, outputs outside git, archive | alfak-main built and checked. The output audit covers 114 citations, with 29 frozen, 37 only in the alfak2-era backup, 34 unfrozen on both systems, 9 HPC only, 2 local only, 2 missing and 1 in git. |
| WP1 | design of every panel; what each fit used; worked example | 112 historical panels in `ledger/panel_ledger_ver7.tsv`. Inclusion accounting and both the constructed and Salehi examples are available under `tables/wp1/` and `figures/wp1/`. |
| WP2 | reconciled real-data summary | Registry, evidence build and seven figures completed on RED. The matched comparisons and their non-overlapping sensitivity are recorded in `tables/wp2/evidence_matrix.tsv` and `tables/wp2/evidence_summary.md`. |
| WP3 | Curtis data | The inventory and all 108 fits are complete. Aggregate transfers using existing Numbat calls are in `tables/wp3/pilot/`. Three D2C2 sisters and D1C3 provide the transfer comparison. |
| WP4 | simulations against real data | Profiles, paired design effects, U2 family recovery, U0 and U1 forecasts, U4 scores and the calling-error sensitivity are complete. The matching table connects 105 profile rankings to 387 recovery estimates at the original fitting depths. |
| WP5 | missegregation rate | L1, L2, L3a, L3b and L4 are complete. The consolidated analysis includes both prespecified low rates and all 300 L3b forecast records. |
| WP6 | uncertainty of contrasts | The covariance check passed. The complete collection has 3,860 simulated datasets, 12,380 fit-attempt records and 210,384 contrast-count rows. The U4 collection includes 539 successful fits and one recorded alfak-main collinearity result. |
| WP7 | comparison report Ver8 | The report, its panel ledger and checksum are under `archive/Ver8/`. The compact archive and its member list are in `archive/`. |
