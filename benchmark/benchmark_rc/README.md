# benchmark_rc: every result of the review round, regenerated with seeds

Started 2026-12-03. Plan: [doc/plan/benchmark_rc_plan.md](../../doc/plan/benchmark_rc_plan.md)
(copy in `PLAN.md`). Decision log: [DECISIONS.md](DECISIONS.md).

**Why.** The alfak fits of `benchmark/review_2026_12` cannot be reproduced:
they ran without a seed, so alfak's bootstrap drew from a state set by time
and process. The same holds for the paper benchmark's fits in the rc freeze.
Here every result that a report panel uses is regenerated:
- with seeds;
- with the three fixed builds:
  - KARST 50e5889;
  - alfak-dev, alfakR f93b2d2 (in the image);
  - alfak-main, alfakR 4ad82b0;
- from inputs only.

Nothing is read from `review_2026_12` or from the rc freeze's `results_rc`.

## How reproducibility is enforced

| Mechanism | Where |
|---|---|
| Every R process is seeded from its task key, before the script runs, through the R profile | `Code/common/rprofile.R`, `Code/common/repro.R` |
| The task key is the script, its arguments and the alfak build: a task keeps its seed whatever its row number | `Code/env/env.sh`, `Code/rc/rc_env.sh`, `Code/review/env/round_env.sh` |
| Each fit draws from its own sub-seed (`rc_set_seed("alfak/…")`, `"as_alfak/…"`, `"fit_sparse_joint"`) | `Code/review/lib/methods.R`, `Code/rc/paper/R/fit.R`, `Code/rc/kester/R/paper/fit.R`, `Code/rc/own/benchmark/sparse_two_timepoint/methods.R` |
| One thread for OMP, OpenBLAS, MKL; fixed `RNGkind` | the container calls, `rc_task_init()` |
| Fit records carry the task key, seed, sub-seeds, builds, node and CPU (`run.Rds$prov`) | `rc_task_info()` |
| Static check before every launch: no `seed = -1`, no clock seeds, no container call that skips the profile | `Code/common/check_rng.R` → `Results/00_provenance/check_rng.tsv` |
| Only `benchmark_rc` is mounted in the container; old results are not visible | the container calls |
| Replay gate before every array: discrete fields equal, numbers within abs 1e-10 or rel 1e-8 | `rc_compare()`; results in `Results/00_provenance/replay/` |

## Layout

| Folder | Contents |
|---|---|
| `Code/common` | reproducibility helpers, R profile, static check |
| `Code/env` | `env.sh` (paths, container call), `build_libs.sh`, `copy_rc_data.sh`, `setup_workspaces.sh` |
| `Code/hpc` | `job.sh`, `submit.sh` for benchmark_rc's own jobs |
| `Code/rc` | the rc freeze's code, mirrored (`RUN.md` is its run book); `rc_env.sh` points at benchmark_rc |
| `Code/review` | the review round's code (lib, sim, wp1–wp7, env, hpc) |
| `Code/report` | the comparison report's build code, for Ver9 |
| `Code/ORIGIN.tsv` | every copied code file with its origin and sha256 at copy time |
| `Data/rc` | the rc freeze's inputs, every file checked against its manifest (`Results/00_provenance/data_rc_check.tsv`) |
| `Data/software` | source archives with `SHA256SUMS` |
| `Results/00_provenance` | builds, checks, replay gates, `jobs.tsv`, logs |
| `Results/rc` | `RC_RESULTS`: the rc freeze's studies, regenerated, in the layout of `results_rc` |
| `Results/review` | `ROUND_HOME` of the review round: code folders are links into `Code/review`; `.rc_view` gives the round the rc layout (Code, data, results_rc = `Results/rc`) |
| `Results/expansion` | the expansion's new parts |
| `Results/report` | Ver9 and its panel ledger |

`Data/` and `Results/` are not in git (only READMEs). Full results live on RED
(`/share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc`). The Mac keeps
the code, compact tables, figures and reports.

## Setting up (RED)

```bash
cd /share/lab_crd/taoli/Project/karst/benchmark/benchmark_rc
export BENCH_HOME=$PWD
bash Code/env/setup_workspaces.sh
sbatch --export=ALL,BENCH_HOME=$BENCH_HOME Code/env/copy_rc_data.sh
for t in karst alfak_main extra_r; do sbatch --export=ALL,BENCH_HOME=$BENCH_HOME Code/env/build_libs.sh $t; done
sbatch --export=ALL,BENCH_HOME=$BENCH_HOME Code/env/build_libs.sh rvsim     # after alfak_main
```
