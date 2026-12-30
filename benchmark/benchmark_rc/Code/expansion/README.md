# Part E: the expansion

Code of part E of benchmark_rc. The plan is `PLAN_E.md` (a copy of
`doc/plan/benchmark_rc_expansion_E_plan.md`), confirmed by Tao on 2026-12-03
with at most 10 observation points per series and options D1–D5 (a).

## Layout

| Folder | Step | Content |
|---|---|---|
| `families/` | E1 | Landscape-family helpers: the four-wavelength targets, the K/S parameter files (`params/`), the G3 checks. The constructors themselves are in `Code/review/sim/landscape` (shared by both generators and the scorer) |
| `design/` | E3 | `10_conditions.R`: conditions, base landscapes, split, seeds, landscapes, trajectories, record days; `20_landscapes.R`: the landscape objects |
| `qualify/` | E2 | `10_landscape_metrics.R`: qualification from the true landscapes (exploration replicates); the informative-condition rule (`config/informative_rule.md`) is applied after E4 |
| `populations/` | E4 | `20_population.R`: population histories with the expansion record days; `30_stream_gate.R`: the random-stream gate (its 0.8 U0 replicas are the 0.8 bridge) |
| `schedules/` | E5 | Observation schedules (at most 10 points) and the forecast-design table |
| `forecast/`, `score/` | E6–E9 | Fits, forecasts, scoring |
| `config/` | E2, E11 | Frozen rules: `informative_rule.md` (before any population); primary endpoints (before the sealed split is opened) |
| `analysis/` | E10–E12 | Real data, analysis, figures |
| `lib/` | all | `ex_lib.R`: paths, rvsim requirement, atomic writes, provenance sidecars |
| `brc_expansion.sh` | E0 | Driver: every job through `Results/review/hpc/submit.sh` |

## How it runs

- `Code/env/setup_workspaces.sh` links `Results/review/expansion` to this
  folder, so the review round's submitter and `round_rscript` run its scripts
  with the review round's seeding and container isolation.
- Everything goes to `Results/expansion` (design tables in
  `Results/expansion/design`, outside the review round's `data/sim/design`,
  whose own design step refuses a non-empty folder). The driver
  sets `ROUND_BIND_RW=Results/expansion` so that folder is writable inside the
  container (`Code/review/env/round_env.sh`).
- Seeds: base landscapes 3,000,000 + 10 × base index; ABM 3,500,000 + 10 ×
  base index (shared by the two generators and the four strengths of a base);
  observation draws identity-keyed (`rc_seed_of` of trajectory, day and
  depth). Native GRF is drawn per
  wavelength as U0 (Tao, 2026-12-03).
- Every E script runs on the prebuilt simulators only (`RVSIM_LIB`) and writes
  a provenance sidecar (`<file>.prov.tsv`: task key, code hash, builds, input
  sha256). Every range lies outside the review round's
  (below 1,100,000).
- Split: replicates 1–15 explore, 501–515 sealed, by base landscape. The
  sealed split is opened only after the primary endpoints are frozen and with
  Tao's approval.
