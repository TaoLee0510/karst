# The unified ABM of round review_2026_12

Two simulators, one interface, one design. Each simulator keeps the rules of
its origin and gains what it lacks, so that both can run every simulation of
the round. Every simulation set is run once by each, with the same landscapes
and seed numbers, and every dataset of one simulator has a paired dataset of
the other (same id without the simulator prefix).

| | alfak's ABM simulator (`abm_alfak`) | KARST's ABM simulator (`abm_karst`) |
|---|---|---|
| source | alfakR 4ad82b0 `src/abm_core.cpp` (the ALFA-K paper's simulations), from `env/src/alfakR_4ad82b0.tar.gz`, with `abm_alfak/extensions.patch` applied at build time | `abm_karst/abm.cpp`, a copy of `benchmark/sparse_two_timepoint/abm.cpp` (the own benchmark's simulator) with the same extensions |
| divisions per clone and step | Poisson(n f dt), capped at n | Binomial(n, f dt) |
| clone with fitness <= 0 | dies in that step | does not divide; survives until thinned |
| copy numbers | a daughter with a zero copy dies; no upper limit | a daughter outside 1..8 dies |
| extra loss per step | Binomial(divisions, beta) cells of the dividing clone (see below) | none |
| GRF formula | `acc * (1 / (3.14159 * sqrt(n)))` | `acc / (M_PI * sqrt(n))` |
| random numbers | `std::mt19937`, 32-bit seed | `std::mt19937_64` |

**alfak's extra loss.** In alfakR 4ad82b0 each dividing clone loses, per
step, a further Binomial(n_divisions, p_missegregation) cells: the code draws
a number of "missegregating divisions" that it subtracts from the parent but
then simulates every division again one by one. The mean growth per step is
therefore 1 + f dt (1 - beta) rather than 1 + f dt. At beta = 5e-5 this is a
death rate of 5e-5 f per day, negligible; it is kept because it is the
original's rule, and gate G3 measures it (growth factor 11.214 against 11.198
with the loss and 11.467 without, over 50 steps at beta 0.01).

## Extensions (both simulators, each off by default)

| Extension | alfak's ABM | KARST's ABM |
|---|---|---|
| landscape families G, A, E, D, N (`landscape/landscape.h`) | `landscape_r` | `landscape_r` |
| records at requested days, after that day's thinning | `record_steps` (names `s<step>`) | had it |
| records at every passage, just before thinning, up to a day | had it (`record_interval = -1`, the paper's setting); limited by `cull_record_max_step`, names `c<step>` | `record_passages`, `passage_record_max_step` |
| passage log (step, cells before and after) | attribute `passages` | element `passages` |
| restart from a stored population | had it (initial population) | had it |
| missegregation rate per chromosome | `beta_chr`: each copy of chromosome c missegregates with `beta_chr[c]` | `beta_chr`: the same law, drawn exactly by the first chromosome with an error, then the rest |
| viability per chromosome (`min_cn` of the landscape, family D) | on top of the zero-copy rule | on top of 1..8 |

`sim_api.R` compiles both (and `landscape/landscape_eval.cpp`, the same
fitness for scoring) and runs either through `rv_sim_run()`.

## Gates (`checks/`)

| Gate | Test | Result |
|---|---|---|
| G1 | alfak's ABM, extensions off, equals `run_karyotype_abm()` of alfakR 4ad82b0, draw for draw, on 10 settings (paper's settings, other wavelengths and seeds, beta 1e-3, interval records, many passages, the fitness-table mode); the GRF given as a landscape; requested and passage records against the original's | local (macOS, 60 days): 10/10 identical. HPC (300 days): see `work/checks/g1` |
| G2 | KARST's ABM, extensions off, reproduces 10 stored truth populations of the own benchmark (held-out L16-L500, 5 wavelengths, days 60-600), on the HPC; also with the GRF as a landscape and with passage records on | HPC: 10/10 identical in every variant |
| G3 | both against closed form: the missegregation kernel (uniform and per chromosome), growth per step, viability, passages, and each family's fitness against an independent R formula | local: all pass; alfak's extra loss confirmed |
| G4 | each simulator on its original design reproduces its original set | KARST's: G2. alfak's: the paper's simulations were made with seed 42 from the stored landscapes; checked on the HPC with their passage days |
| G5 | the same landscapes and designs, both simulators: how far the dynamics differ | a result of set U0, not a gate |

## Landscape families (`landscape/landscape.R`)

22 chromosomes, diploid founder. Families A, E, D and N are scaled from the
truth alone, before any fit: the founder's fitness and the standard deviation
of its 44 one-step effects equal the medians over 200 GRF landscapes at
wavelength 0.8 (`data/sim/design/family_targets.tsv`: 0.460 and 0.056; median
absolute one-step effect 0.040).

| Family | Definition | Levels |
|---|---|---|
| G | Gaussian random field, 10 waves, centroids -10..20, founder fitness > 0.4 (the paper's and the own benchmark's) | wavelength 0.2, 0.4, 0.8, 1.6 |
| A | f0 - s sum_c w_c (k_c - o_c)^2; optimum o: n distinct chromosomes one copy up or down; w: relative gene content | n = 3 or 8 copy changes |
| E | A with n = 3, plus sum over pairs b_ij (k_i - 2)(k_j - 2), b = +-(median absolute one-step effect); four-corner epistasis at any background equals b_ij for chromosomes i, j and 0 otherwise | 10 or 40 pairs |
| D | f0 - s sum_c w_c (k_c / p - 1)^2 + sum_c bonus_c (k_c / p - 1), p the weighted mean ploidy; two favoured gains and two favoured losses; monosomy of five chromosomes lethal | imbalance cost of one average gain 0.5 or 2 times the target sd |
| N | flat: f0 for every viable karyotype | - |

Uncorrelated random landscapes are not used (decision of 2026-11-20).

## Simulation sets (`design/10_design.R`)

| Set | Question | Landscapes | Designs |
|---|---|---|---|
| U0 bridge | does a conclusion depend on the simulator, or on when and how the population is sampled? | G, 4 wavelengths x 25 | the paper's 5 (last 2, 4, 8 passage records before day 120; all or first and last; 1,000 cells) and the own benchmark's 8 core designs from day 1,440 |
| U1 sampling and dynamics | number, spacing and span of time points, depth, and when sampling starts | 30 of U0's (wavelength 0.4, 0.8, 1.6; L001-L010) | 6 start days (60, 120, 240, 480, 960, 1,440) x 12 variants: N2/N4/N8 over 126 days; S2/S4 18 days apart; P4 6 or 60 days apart; C2/C4/C8 at 200 cells; T4/T8 sharing 2,000 cells |
| U2 families | do conclusions survive other landscape structures? | A, E, D x 2 levels x 15 explore + 15 sealed (sealed: generated, never fitted) | 6 core |
| U3 rate | what a wrong or chromosome-specific missegregation rate costs | U0's wavelength-0.8 L001-L015 at r1 uniform 5e-5 (U0's own trajectories), r2 uniform 2e-4, r3 proportional to chromosome length (mean 5e-5), r4 the same (mean 2e-4) | 6 core; fitted at 5e-5 and at the true mean rate |
| U4 flat | false positives | N x 15 | 6 core |

Core designs: start at day 60 or 1,440; 2 time points 42 days apart, 8 time
points over 42 days, 2 time points 336 days apart; 1,000 cells each.

Every trajectory runs from 5e4 diploid founders to day 2,520 (thinning to 1%
above 2e6 cells, steps of 0.1 day) and keeps the population every 30 days and
at every day a design or forecast needs, plus every passage record up to day
300. Datasets draw cells multinomially from those populations with the
dataset's seed; the own benchmark's bottleneck design regrows 200 survivors of
the day-1,440 population with the same simulator.

## Files

| File | What it does |
|---|---|
| `sim_api.R` | builds the simulators; `rv_sim_run()`; `rv_apply_patch()` (the image has no `patch`) |
| `landscape/landscape.h`, `landscape_eval.cpp`, `landscape.R` | the families; fitness for scoring; constructors and scaling |
| `abm_alfak/extensions.patch` | the extensions to alfakR 4ad82b0's `abm_core.cpp` (alfakR is MIT-licensed, Richard Beck) |
| `abm_karst/abm.cpp` | KARST's simulator |
| `design/10_design.R` | writes `data/sim/design/` once, before any fit |
| `20_trajectory.R` | one trajectory per task: populations, passages, a timeline of cells, clones, dominant share, mean fitness, diversity and 30-day turnover |
| `30_datasets.R` | the datasets of one trajectory: counts, the populations at the time points and forecast days, measured dynamics, scored karyotypes (the own benchmark's frozen `stt_scoring_nodes()`) |
| `checks/g1_alfak_identity.R`, `g2_karst_identity.R`, `g3_closed_form.R` | gates |
