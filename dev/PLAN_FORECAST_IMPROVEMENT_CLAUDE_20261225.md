# Plan to improve KARST's accuracy on two-time-point data

- **Author** Claude (main session), 2026-12-25, at Tao's request
- **Status** Proposed, not approved. No step is dispatched, no job submitted, no experiment code written, the production package untouched.
- **Basis** Neon's r3 and three review rounds. If approved it replaces r3.
- **Plan text rule** Developers, run agents and auditors read this file only. r1, r2, r3 and the reviews are not briefing material (precedent: [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) line 555).
- **Evidence** Only this study's simulations, the package source (`../R/`, `../src/`), plans and code inside `dev/karst_next_20261205_1433/`, and mathematics. No real-data finding.
- **What approval releases** Stage 0, stage 1, the pre-diagnostics P1–P3, and the spec, code, unit tests and timing batch of stage 2A-1 (steps 2A.1–2A.4). From the main run of 2A-1 onward, each part needs Tao's own release at the gate before it.

---

## 1. Goal



To raise three kinds of accuracy of KARST on count data with only two sparse time points. Two time points are the nature of the data and the design premise of this study ([PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) line 282): no candidate may trade two-time-point accuracy for a gain elsewhere.

| Accuracy | The question | How it is measured |
|---|---|---|
| **Direction** | which karyotype is fitter: are signs and ranks right | Spearman; sign accuracy of one-step pairs; wrongly-low rate on the unobserved opposite side of a one-sided event; AUC of large-step detection |
| **Numerical** | are the sizes of fitness differences right | centred RMSE at distances 0, 1, 2; large-step recovery `R-large`; small-step error `R-small`; coverage of 95% intervals |
| **Forecast** | is the karyotype distribution right after 11, 26 and 70 days | per-cell log score `LS`; Fig. 2d; `W1`; per-major frequency error |



The first two together are "axis I" (the landscape itself); the third is "axis II" (extrapolation forward from the landscape). The measures are those of the study's existing scorers: [kn_measures.R](karst_next_20261205_1433/R/kn_measures.R) for axis I and [kn_forecast_measures.R](karst_next_20261205_1433/R/kn_forecast_measures.R) for axis II.

---

## 2. What is known



Everything below comes from development simulations or the package source, with sources inside the allowed roots.

| # | Fact | Size | Source |
|---|---|---|---|
| K1 | forecast gap, true landscape minus default KARST | own 1.25; coupled 0.61–1.44 nat per cell | [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) 20 lines |
| K2 | default KARST minus the neutral forecast | −0.28; −0.42 to −0.66. Default KARST forecasts worse than "all karyotypes equally fit" | Same as above 21 line |
| K3 | starting cells the default's map holds | 43%–72% (15 old coupled bases, no event); true landscape and neutral 100% | Same as above 22 line |
| K4 | large steps recovered | 0.33; 0.42 where both karyotypes have data | Same as above 23 line |
| K5 | small-step error against "no difference" | 1.225: on small steps, predicting "no difference" beats KARST | Same as above 24 line |
| K6 | the unobserved opposite side of a one-sided event wrongly called low | 0.147 against 0.029; 612 of 22,594 one-sided units, 11 bases | [PLAN_L2d_AMENDMENT_1_r2.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_1_r2.md) 157 lines |
| K7 | true expected count at the first time point of majors unseen there | 0 for 33%, median 0.04, below 3.1 for 99%; the default centres it at about 5–10 cells | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) 230–233 lines |
| K8 | ceiling with the true initial state | recovery of the fitness difference among majors +0.322 (selection changes at the first time point), +0.137 (from the founder) | Same as above 190–192 line |
| K9 | a tried initial-state form, `K1a_wide` | gains 0.179 but raises the error by 2.3%–3.7% on stationary data, over the 2% limit | Same as above 199–201 line |
| K10 | the model's own intervals are too narrow | 95% intervals cover about 3/4 of observed and 1/2 of unobserved karyotypes; calibration adds `floor = 0.009` and `deficit = 0.6 / 1.1` | [../R/sparse-joint.R](../R/sparse-joint.R) 337–346, 362 lines |
| K11 | division-rate level the fit assumes | `birth_rate = 1` (the default; the call passes none) | [kn_e2_fit.R](karst_next_20261205_1433/R/kn_e2_fit.R) 43 lines; [../R/sparse-joint.R](../R/sparse-joint.R) 992 lines |
| K12 | division-rate level of the forecast map | `log(nb / n0) / Δt` with `n0 = 5e4`, `nb = 2e6`: 0.335, 0.142, 0.053 per day at training intervals of 11, 26, 70 days, a 6.4-fold range | [../R/alfak-compat.R](../R/alfak-compat.R) 439 lines; [kn_e2_lib.R](karst_next_20261205_1433/R/kn_e2_lib.R) 24 lines |
| K13 | prediction for observed karyotypes outside the fit domain | all take one value, `observed_level` | [../R/sparse-joint.R](../R/sparse-joint.R) 1453–1456 lines |
| K14 | observation designs | nine two-time-point designs: intervals 11, 26, 70 days × depths 65, 220, 640 cells; plus one 4-point and one 8-point series | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) 699–700 lines |
| K15 | development data | own `pool3`: 23 bases (8, 7, 8 by rate), 1,502 sets; coupled `stage C`: 15 old bases (5 with the ABM-alfak simulator), 1,800 main sets, plus 180 hinge twins outside every main comparison; driver-free controls `bg-G` 9 and `bg-MG` 12 bases | [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md) 16, 79, 261, 296, 436, 547 lines |
| K16 | stored records | own: `K0`, `N`, `T` all there; coupled: `K0` and `T` of the oracle arm there, `N` and the default-rate arm missing. Maps store means only, no uncertainty | as above 15–16 lines; [kn_e2_fit.R](karst_next_20261205_1433/R/kn_e2_fit.R) 65–67 lines |
| K17 | prices (one forecast = 5 runs) | `T` 0.27, `N` 0.30 and `K0` 0.03 CPU-hours | [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) 118–123 lines |



Names: `K0` is default KARST, `N` the neutral forecast, `T` the forecast from the true landscape. `R_d` is the default map (karyotypes with 10 or more training cells and those up to two copy steps from them), `P0` all karyotypes with cells at the cutoff, `U` the reference set of the scorer. The oracle arm gives the methods the true missegregation rate; the default arm gives `5e-5`.

---

## 3. Problems and remedies



The known facts sort into nine problems. Each has one factor or module in the plan; the steps below refer back to this table.

| Id | Problem | Accuracy it hurts | Remedy | Where |
|---|---|---|---|---|
| **A** | starting cells are dropped: cells off the map take no part in the forecast (K3) | forecast | `F1` extends the map to every starting karyotype | Stage 1, 2A-1 |
| **B** | the division-rate level changes 6.4-fold with the training interval and disagrees with what the fit assumed (K11, K12) | forecast | `F4` forecasts at the fit's own division-rate level | Stage 2A-1 |
| **C** | small steps are mostly noise (K5) | numerical, forecast | `F2` shrinks by signal-to-noise. Also test `M3` | Stage 2A-2, 3 |
| **D** | large steps are shrunk to about a third (K4) | numerical | `M3` (residual prior), `M4` (initial state) | Stage 3 |
| **E** | wrong direction: opposite side wrongly low (K6); karyotypes outside the domain flattened (K13) | direction | `M2` (decoupled trend); `F1c`, `M1` (trend outside the domain) | Stage 3; 2A-1 |
| **F** | the initial state of risen majors is set too high (K7–K9) | numerical, direction | `M4` (`INIT-0`) | P2, Stage 3 |
| **G** | uncertainty is too narrow and is not carried into the forecast (K10) | forecast, coverage | `F3` (posterior-averaged forecast); `M5` | Stage 2A-2; P3, 3 |
| **H** | measurement: references on another engine or replicate count; zero-probability cells drive the score; the deterministic propagator is unvalidated | every reading | matched references; the diagnostic `K_h`; three checks of DET | Stage 2A-1 |
| **I** | the forward model is first order in missegregation flux; its range of validity at high rates and long intervals is unknown | numerical | `M6.1`: a table of validity, no new kernel | P1 |



Why this order: measure first (stage 1); then fix the forecasting stage where no tuning is needed (2A-1); then try the forecast-side factors that need judgement (2A-2); verify on bases not used so far (2B); change the model last (stage 3). Forecast-side changes need no refit, are cheap, and a user can have them at once; model changes are dear, and their real effect on forecasts shows only through a repaired forecasting stage.

---

## Roadmap

```

Stage 0  guards · inventory · split · note on existing options
   │
║ P1 P2 P3 pre-diagnostics
Stage 1 splitting the gap (no refit) ║ 2A.1–2A.4 spec, code and timing batch
   │
  G1 ───── Tao
   │

Stage 2A-1  F4 level · F1 support · DET checks · matched references · z check sheet
   │
 G2A1 ──── Tao
   │

Stage 2A-2  F2 shrinkage · F3 posterior average · default arm · (conditional) 20-run ABM
   │
 G2A2 ──── Tao
   │

Stage 2B  verification on held-out bases
   │
  G2B ──── Tao
   │

Stage 3  model modules M4 · M2 · M3 · M1 · M5, released one by one → stack and leave-one-out
   │
  G3 ───── Tao
   │

Stage 4  independent recomputation · final audit · two drafts
   │
  G4 ───── Tao
```



What runs beside stage 1 in the right-hand column is HPC runs and read-only work only. Steps that write code still form one queue, each finished before the next starts.

---

## 4. Rules

### 4.1 Isolation and roles














- **No real data.** Development reads this study's simulations, the package source, plans and code inside the study, and the literature. A finding from real data, whatever report, plan, handoff or memory file it comes from, is not admissible ([PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) line 288).
- **Folders.** New files go inside `dev/karst_next_20261205_1433/` with the prefixes `kn_ua_*`, `ua_*`, `D_UA_*`. Add only; no existing file is edited. To change existing logic, copy the file and record the original's SHA-256 in the header. No commit, no push.
- **Guards.** Every table with a `split` column is read only through `R/kn_split_guard.R`. A script that reads a population, data set, fit or forecast is audited by another agent before it is synced or reads anything.
- **Blind methods.** Every fit and forecast plug-in declares `needs_truth = FALSE`: no population object, no true fitness, no future target counts, and not the scorer's reference set `U` or its seed. Only the scorer and the reference arms (`T`, `N` and the like) read the truth.
- **Two things not done.** No estimate of the missegregation rate or of a noise term from the counts; `beta` is `5e-5` by default ([PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) line 293). Package S is closed; recorded divisions do not enter a fit (line 294).
- **Roles.** The author is never the auditor. At most one high-effort agent at a time. Steps that change code run one after another; read-only research may run in parallel. No agent opens memory notes; each agent checks at its start whether the memory index in its context holds a real-data finding and records "yes" or "no".
- **HPC.** Fits, propagation and recomputation run by `sbatch` on RED: estimate registered first, `sacct` checked at 25% and at the end, stop above 1.5 times the estimate. The Mac keeps code, notes and summary tables under 20 MB only.
- **Model tiers.** By the order of 2026-12-20 this study uses no Fable ([PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) line 69): design, mathematics and audit on Opus 5.6 · high; hard implementation across many files on Opus 5.6 · xhigh; well-specified implementation and tests on Sonnet 5.6 · high or medium; running jobs, checking hashes and collecting tables on Haiku 5.5 · low; the main session on Opus 5.6 · high, which splits tasks, writes handoffs, checks and talks to Tao. Delegation passes the model and effort given in the tables. This plan uses no iOS or Mac simulator and starts no app.

### 4.2 Main readings use two-time-point designs only



Every main reading and gate is judged on datasets of the nine two-time-point designs (`T2-i<a>-d<b>`) only. Datasets of the 4-point and 8-point series, where a set holds them, are shown beside and enter no verdict. The pilot is drawn from the nine designs only.

### 4.3 Verdict words



| Word | Condition |
|---|---|
| `better` | the whole interval above 0 and the difference above 10% of `Γ` |
| `worse` | the mirror image of `better` |
| `no difference` | the whole interval within ±10% of `Γ` |
| `ahead`, `behind` | the interval wholly on one side of 0, size open |
| `not decided` | anything else |
| `not read` | fewer than 6 base landscapes |

The study's existing words are used ([PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md) lines 20–24, 89). A difference is averaged within base landscapes, then the median over bases is taken; the interval comes from 10,000 resamples of whole bases, 95%. The **possible gain** `Γ` is the score of the true landscape minus the comparator's. `better`, `worse` and `no difference` are given only where the forecast from the true landscape is itself shown to beat the comparator; otherwise there is no possible gain to measure by, and only the last three words are used.

### 4.4 Matched references



For any difference, for `Γ`, and for "above or below neutral", both sides use the same engine and the same number of replicates. A 5-run ABM arm is compared with the 5-run `K0`, `N`, `T`; a deterministic (DET) arm with DET `K0`, `N`, `T`; a 20-run arm with 20-run comparators. **Reason:** the score is `log((1 − eps)·q + eps / S)` ([kn_forecast_measures.R](karst_next_20261205_1433/R/kn_forecast_measures.R) lines 154–160); the more runs are averaged, the fewer zero-probability cells there are, and the score rises by itself.

### 4.5 Side tables and the diagnostic `K_h`















- **Side tables.** Every main reading of axis I and axis II gets two more tables: by the nine designs (interval × depth); and by "forecast horizon over training interval" in three bins (< 1, 1–3, > 3). Descriptive only: no verdict word, no gate. **Reason:** with two time points the estimate of a fitness difference is the change of a log ratio divided by the training interval, so its error grows as the interval shrinks; a forecast multiplies that error by the horizon and exponentiates it. This ratio decides whether a landscape can beat neutral.
- **`K_h`.** For a forecast arm let `M` be its map, `f̂` the values on it, `f` the truth and `w` the true frequencies at horizon `h`. With `S = M ∩ {w > 0}`, `w̃ = w / Σ_S w` and `e = f̂ − f`:

  `K_h = log Σ_S w̃·exp(h·e) − h·Σ_S w̃·e`, `C_M = Σ_S w`

  If truth and forecast both evolve by selection alone, from the same start and on the same set, `K_h` is exactly their KL divergence; for small `h·e` it is about `½·h²·Var(e)`. `C_M` is the true mass the map covers.
- **Use.** If `LS` moves and `K_h` does not, the change does not come from more accurate relative fitness but from coverage, zero-probability cells or the division-rate level. `K_h` barely moves under a shift of the overall level and does not see missegregation flux, so it is blind to `F4`.
- **Comparability.** For two arms with different maps, report `K_h` of each on their common set and another on the added nodes. For a posterior-averaged arm, `f̂` is the effective rate `(1/h)·log mean_m exp(h·f^(m))`.
- `K_h` is a diagnostic computed by the scorer from the truth; it carries no verdict word.

### 4.6 Guardrails



A candidate that fails any one is out. The first four are the study's existing no-harm criteria ([PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) lines 941–944).

| Id | Guardrail | Applies to |
|---|---|---|
| N-a | RMSE ratio to the default ≤ 1.02 at distances 0, 1, 2; Spearman at distance 0 not lower by more than 0.01; coverage not lower by more than 0.02 | model modules |
| N-b | at the shortest interval (11 days): RMSE ratio ≤ 1.02; one-step sign accuracy not lower by more than 0.01 | model modules |
| N-c | Fit health. No additional failures, increase in the share of convergence code 1 ≤0.05, median time ≤2 times the baseline | model modules |
| N-d | no invented large steps on driver-free controls: one-step edge RMSE relative to zero ≤ 1.02 times the default's; share called large at most 0.01 higher. `bg-G` and `bg-MG` judged apart, never pooled | model modules |
| F-a | node RMSE after `F2` shrinkage (distances 0, 1, 2) relative to `K0` ≤ 1.02 | `F2` |
| F-b | on driver-free controls the 95% lower bound of the `LS` difference to the matched `K0` is ≥ −0.02 nat per cell; `bg-G`, `bg-MG` apart | forecast factors |
| F-c | Fig. 2d above the matched `N` (interval > 0) and at most 0.03 below the matched `K0`; per-major error at most 5% worse | forecast factors |
| F-d | at most 5% of valid units missing; all pass `fm_check_run()`; on the default arm neither `worse` nor `behind` the matched `K0` | forecast factors |

### 4.7 The selection ladder



| Rung | What is chosen | Rule |
|---|---|---|
| level) | `K0` (`R_d`, `mean_g0`) or `K0m` (`R_d`, `mean_model`)| take `K0m` on grounds of consistency, not of score. **Reversal:** if `K0m` is `worse` than `K0` on both the `pool3` pilot and the `stage C` pilot, stop and let Tao set the base |
| support) | none < `F1a` < `F1b` < `F1c` (by complexity) | start at "none"; move up one level only if the step-up condition holds |
| shrinkage) | with or without the primary setting of `F2` | the check sheet finds it has an effect, and the step-up condition and guardrail F-a hold |
| posterior) | with or without the primary setting of `F3` | the step-up condition holds; on the ABM also against the same configuration as "point estimate × 20 runs" |

**Rising condition / Step-up condition:** With reference to the same definition, the new configuration is relative to the current configuration of `pool3` pilot (8 base landscape) and `stage C` pilot (6 base landscape): one is `better`, the other is at least `ahead`, and all guardrails are established. If it is not established, stay in the simpler configuration. / Under matched references the new configuration, against the current one, is `better` on one of the `pool3` pilot (8 bases) and the `stage C` pilot (6 bases) and at least `ahead` on the other, with every guardrail holding. Otherwise the simpler configuration stays.

The forecast-side configuration is chosen rung by rung in a fixed order, and the rule is frozen before any result is seen. **Reason:** there are many arms and only 14 pilot bases; without a fixed rule a chance winner gets picked.



Sensitivity settings (other denominators, other `c`, calibrated draws) run on DET only, are shown beside and cannot be promoted. One ABM configuration is promoted to 2B; DET is a tool for screening and diagnosis, and its readings stand beside in 2B.

### 4.8 The cycle of every part that has code



| Link | Problem it solves | Model · effort |
|---|---|---|
| ① spec note | unclear definitions, code that diverges | Opus 5.6 · high |
| ② spec audited by another agent, frozen by hash | design errors caught before code | Opus 5.6 · high |
| ③ code and unit tests | implementation | Sonnet 5.6 · high |
| ④ code and isolation audited by another agent, frozen by hash | reading the wrong split, reading truth, editing an existing file | Opus 5.6 · high |
| ⑤ pilot or timing batch | broken plumbing, wrong price | Haiku 5.5 · low |
| ⑥ main run (`sbatch`, estimate before, check after) | — | Haiku 5.5 · low |
| ⑦ score, once | changing definitions while watching results | Sonnet 5.6 · low |
| ⑧ recomputation by other code; no number is told before both agree | errors of arithmetic and of reading | Sonnet 5.6 · medium |
| ⑨ report; every number checked | numbers in the report that do not match the tables | Opus 5.6 · high; check Sonnet 5.6 · medium |
| ⑩ gate: stop for Tao | the next step is a person's decision | person (Tao) |

The table above holds for every part below; a stage's own table names only what is specific to it.

---
## 5. Stage 0: guards, inventory, split



**What this stage solves:** every later reading rests on what the data are, which records are stored, and which bases are kept untouched. So far these three things stand in plans only and have not been checked against the records.

| Step | Content | Model · effort |
|---|---|---|
| 0.1 | guard and environment checks; this plan's hash into the ledger | Haiku 5.5 · low, checked by the main session |
| 0.2 | inventory of stored records (read-only script) | Compile Sonnet 5.6 · medium; Audit Opus 5.6 · high; Run Haiku 5.5 · low |
| 0.3 | stratified split into pilot and held-out | Compile Sonnet 5.6 · medium; Audit Opus 5.6 · high |
| 0.4 | Note on existing options `D_UA_TRACK0.md` | Compile Sonnet 5.6 · medium; Audit Opus 5.6 · high |

### 0.1 Guards and environment










- **Problem.** One step that reads the wrong split or a sealed path makes the study's conclusions unusable.
- **Method.** Record `git rev-parse HEAD`; run `scripts/kn_static_check.sh` and `R/kn_split_guard_check.R`; find where the sealed register really is and record it (I did not find it within three levels of the study folder on this Mac); check free disk on the Mac; write this plan's SHA-256 into the ledger; every agent does its start check.
- **Expected.** All pass; the sealed register is on RED.
- **Done when / stop.** Any failure stops the work. Free disk on the Mac below 300 MiB stops the work.

### 0.2 Inventory of stored records














- **Problem.** The counts in section 2 come from plans, not from records. Four things are unclear: whether the 1,502 sets of `pool3` include the 4-point and 8-point series; which `N` and default-arm rows `stage C` lacks; whether stored forecasts keep single runs (needed to add seeds); whether fit objects are stored (I plan as if they are not).
- **Method.** Write a read-only script `R/kn_ua_inventory.R`, audited before it runs. By group × base × rate × simulator × design it lists: number of data sets; whether `K0`, `N`, `T` forecasts and node tables exist; whether single-run results exist; `K0`'s `start_share`; the ratio of the start-weighted mean level of the `K0` map to the true mean rate `f0`.
- **Expected.**
  - Counts agree with section 2 (1,502; 1,800; 606).
  - `stage C` lacks `N` and the default arm.
  - The level ratio at the 11-day designs is about 6.4 times that at the 70-day designs. This follows from the construction `log(nb / n0) / Δt`; if the ratio does not change with the interval, my reading of K12 is wrong and the work stops to find out why.
  - How far the ratio itself is from 1 I do not presume. It answers directly how serious problem B is.
- **Done when / stop.** Stored `K0` and `T` counts of `pool3` and `stage C` equal the original reports exactly, else stop. Output: a list of missing rows.

### 0.3 Stratified split into pilot and held-out






  | Set | Pilot | Held out | Pilot sets |
  |---|---|---|---:|
  | `pool3` (23 base)| 8 = `lit1` 3 + `lit2` 2 + `lit3` 3 | 15 = 5 + 5 + 5 | 8 × 15 = 120 |
  | `stage C` (15 base)| 6 = 2 with ABM-alfak + 4 others | 9 = 3 + 6 | 6 × 30 = 180 |
  | `bg-G` (9 base)| 6 | 3 (2B uses all 9) | 6 × 5 = 30 |
  | `bg-MG` (12 base)| 6 | 6 (2B uses all 12) | 6 × 5 = 30 |
  | Total | | | **360** |







- **Problem.** Two. First, picking a winner among many arms on some bases and then confirming it on the same bases inflates the gain. Second, an unstratified split can leave a rate or a simulator almost absent from one half (K15: 8, 7, 8 by rate; only 5 of 15 bases carry ABM-alfak).
- **Method.** Sort within strata by the SHA-256 of the key `UA|split|<group>|<stratum>|<base_seed>` and draw as in the table above. Within a base, draw from the nine two-time-point designs only, a third from each interval, rotating the three depths. The 30 sets of a `stage C` base are 5 coupling levels × 2 event conditions × 3 designs (one per interval). The two pilot bases that have both simulators take half from each. `iso`, `chr`, `ctx` are spread as evenly as possible in `pool3`.
- **Expected.** Every stratum is non-empty in both the pilot and the held-out half.
- **Done when / stop.** `design/tables/ua_pilot_360.tsv` (hash locked) and two cross-tables (one for the pilot, one for the held-out half: base × rate × group × simulator × design); every cell non-empty in the full set is non-empty in both; every row is confirmed development by `kn_dev_rows()` and none is a hinge twin.

### 0.4 Note on existing options










- **Problem.** The package already has options that need no code change. Before new code is written, it should be known how far they go.
- **Method.** Write `design/D_UA_TRACK0.md`: under two time points, `balance_level = "free"`, `initial_state = "free"` and `fit_sparse_joint_rates()` (one fit at each of a set of assumed rates, to see whether a conclusion is stable). Multi-time-point and cohort fits get one line, "outside this round". A place is kept for the validity table of P1.
- **Expected.** A note of two or three pages. The first two options enter the default-arm comparison of 2A-2.
- **Done when.** Frozen after review.

---

## 6. Stage 1: splitting the gap



**What this stage solves:** "default KARST forecasts worse than neutral" (K2) mixes three causes: starting cells lost (problem A), wrong values on the map (C, D, E), and a wrong division-rate level (B). How the gap divides has not been measured. Acting without measuring may spend the effort on the small part. This stage refits no model; it makes new forecasts and reads stored tables.

| Step | Content | Model · effort |
|---|---|---|
| 1.1 | Specification `D_UA_STAGE1.md`, audited by another agent | Opus 5.6 · high (two agents) |
| 1.2 | code and tests: four new forecast members, two pilot members, the axis-I profile, `K_h` and the side tables | Sonnet 5.6 · high |
| 1.3 | audit of code and isolation, frozen by hash | Opus 5.6 · high |
| 1.4 | pilot of 80 sets: do the stored `T`, `N`, `K0` come out again; measured price | Haiku 5.5 · low |
| 1.5 | main run: about 3,300 sets × 4 members; the missing `N` of `stage C`; two pilot members on 360 sets. Nothing is scored | Haiku 5.5 · low |
| 1.6 | score once; recomputation by other code | Sonnet 5.6 · low; recomputation Sonnet 5.6 · medium |
| 1.7 | report and number check | Opus 5.6 · high; check Sonnet 5.6 · medium |
| **G1** | **stop: Tao reads the gap report and releases the main run of 2A-1** | People (Tao)|

### 1.1–1.5 The exact split of the forecast gap






  | Member | Map | Start | State |
  |---|---|---|---|
  | `T` | ground truths, all reference karyotypes | all cells | stored |
  | `T-start` | as `T` | only cells on the `K0` map | new |
  | `T-map` | ground truths on `K0`'s karyotypes only | Same as `T-start` | new |
  | `K0` | Default KARST | Same as `T-start` | stored |
  | `N` | equal fitness, all reference karyotypes | all cells | stored; to be made for `stage C` |
  | `N-map` | equal fitness on `K0`'s karyotypes only | Same as `T-start` | new |
  | `K-filled` | `K0` plus every starting karyotype off the map, at the mean fitted value of the starting cells on the map | all cells | new |
  | `N-g0` (pilot) | equal fitness at the mean level of the `K0` map | all cells | new |
  | `N-map-g0` (pilot / pilot)| as `N-g0`, on `K0`'s karyotypes only | Same as `T-start` | new |
















- **Problem.** What share of the forecast gap comes from A, from B and from "wrong values".
- **Method.** Engine, seeds, horizons (11, 26, 70 days) and missegregation rate are those of the stored `T`, `N`, `K0`; only the map or the start differs. The members are in the table above. Two identities hold exactly, unit by unit:

  `T − K0 = (T − T-start) + (T-start − T-map) + (T-map − K0)` = starting cells lost + cells lost on the way + wrong values

  `N − K0 = (N − N-g0) + (N-g0 − N-map-g0) + (N-map-g0 − K0)` = level + support + values (pilot only)

  Three readings beside: `K0 − N-map` (on the same karyotypes and start, do KARST's values beat equal fitness); `K-filled − K0` (does repairing the start help; it uses counts and the fit only, so a user could have it); `N − N-map` (the cost of support when all values are equal, which shows how much the order of the split matters).
- **Edge rules.** `K0` has no map (no karyotype reaches 10 cells): every member takes the status `K0 fit has no map`. `K0` has a map but no starting cell on it: `T-start`, `T-map`, `N-map`, `N-map-g0` take `no start cell on K0 map`; `K-filled` and `N-g0` use the equal-weight mean of the frequent karyotypes on the map and are flagged. The main split uses only units where all seven members exist.
- **Shares.** Each part is averaged within base, then over bases, and divided by the mean gap, so that the shares add up to exactly 100%; the interval comes from 10,000 resamples of whole bases. Medians stand beside.
- **One word per set.** "Mainly lost cells": the interval of the share of the first two parts lies wholly above 50%; "mainly values": wholly below 50%; else "both, not separated".
- **Expected.** Neither cause is small: the map holds only 43%–72% of the starting cells (K3), and large steps are recovered to a third (K4). Which is larger I do not know; that is what is measured. The level part should be largest at the 70-day designs, where the level is pushed lowest (K12).
- **Done when / stop.** With a map that holds every karyotype, `T-start` and `T-map` equal `T` bit for bit, `N-map` equals `N`, and `K-filled` equals `K0`; the three parts add up to the gap within 1e-12. Stop if a stored `T`, `N` or `K0` does not come out again, or if more than 5% of one new member fail.

### Step 1.2 (continued): the axis-I error profile
















- **Problem.** What share of the landscape error each of C–F in section 3 holds; this decides which module of stage 3 goes first. Also, whether `F1c` is worth doing depends on a number that does not exist yet.
- **Method.** A read-only script `R/kn_ua_axis1_profile.R` reads six items from the stored node tables and records, with no simulation:
  1. The share of nodes that are observed karyotypes outside the domain (`dropped`), and their share of the RMSE (problem E).
  2. Per data set, the share of the start mass on `P0` outside `R_d` that lies on `dropped`. **This number decides whether `F1c` enters 2A-1.**
  3. The wrongly-low rate and the sign-reversal rate on the opposite side of one-sided events (problem E, K6).
  4. The share of all large-step size carried by risen majors unseen at the first time point, and their `R-large` deficit (problem F).
  5. `R-large` and `R-small` by the number of cells at the far end (0, 1, 2–4, 5–19, ≥ 20) (problems C, D).
  6. The one-step neighbourhood residual against "rate × interval" (problem I).
- **Expected.** In item 5 the strata with 0 and 1 cells should carry most of the small-step noise, since the great majority of in-domain states have no cell. Item 2 has no prior number.
- **Done when.** Independent recomputation agrees to 1e-12.

### Gate G1: what each outcome means

| Outcome | What I would propose next |
|---|---|
| mainly lost cells, and `K-filled` is `better` than `K0` | `F1` is the main lever; 2A-1 as planned |
| mainly lost cells, but `K-filled` no better | cells are lost on the way, not at the start: repairing the start does not help and a wider map is needed. Stop; a new design question |
| mainly values | the forecast-side `F1` does little; 2A-1 shrinks to `F4` plus references, and the weight moves to `F2` and stage 3 |
| both | as planned: the start first (no refit needed), then the values |
| the level part is above 10% of `N − K0` | `F4` matters; the level readings of 2A-1 go into the first lines of the report |
| median share of item 2 ≥ 10% | `F1c` enters 2A-1; otherwise it waits for `M1` in stage 3 |

---

## 7. Pre-diagnostics P1–P3



**What these solve:** for three modules of stage 3 it can be told at very small cost, before any work, whether they are worth doing. They run beside stage 1, need under 10 CPU-hours in all, and change no TMB code.

| Step | Content | Model · effort |
|---|---|---|
| P1 | validity table of the first-order forward model (`M6.1`) | Specification Opus 5.6 · high; realize Sonnet 5.6 · high; compound calculation Sonnet 5.6 · medium |
| P2 | Mathematical note `D_UA_INIT0.md` on the initial state of rising majors | Mathematics and independent audit, each Opus 5.6 · high |
| P3 | feasibility of local quadrature at sparse nodes (`M5.0`) | Design Opus 5.6 · high; realize Sonnet 5.6 · high; run Haiku 5.5 · low |

### P1 Validity of the first-order forward model










- **Problem (I).** The forward model is first order in missegregation flux ([../src/sparse_joint_model.h](../src/sparse_joint_model.h) lines 9–11). `beta` is the missegregation rate per chromosome copy and division ([../R/sparse-joint.R](../R/sparse-joint.R) line 824); a diploid has about 44 copies, so at `lit3` (0.0022) about 9.2% of daughters differ from the parent per division, and at `lit4` (0.01) about 36%. After tens of divisions a lineage has more than one missegregation, and the first-order formula loses mass.
- **Method.** On the grid `r1`, `lit1`–`lit4` × intervals 11, 26, 70 days, compare the first-order formula with an exact multi-step recursion that carries a two-step buffer shell. Two tables: (a) the expected share of cells at the second time point that lie outside the fit domain; (b) the bias of one-step fitness when the first-order formula is inverted.
- **Expected.** Very small bias from `r1` to `lit2`; visible at `lit3` with 70 days; large at `lit4`.
- **Use.** The tables go into `D_UA_TRACK0.md` and the user documentation, telling users at which (rate, interval) combinations the result is unreliable. **They do not trigger a new kernel.** Reason: a one-step edge joins karyotypes that differ by 1 in total copy number, and a two-step path can only return or reach distance 2; so without new Hessian non-zeros a second-order correction is left with return flow only and the leading terms cannot be added, while at high rates an order-by-order expansion does not converge anyway.

### P2 Initial state of risen majors: the mathematical note















- **Problem (F).** For a karyotype with no cell at the first time point that later becomes a major, the default centres its first-time-point state on "the later count scaled by depth", about 5–10 cells; the true expected count has a median of 0.04 (K7). With the start set too high, a smaller fitness suffices to explain the later count, so the fitness is underestimated. With the true initial state the recovery rises by +0.322 and +0.137 (K8). The tried form `K1a_wide` gains but harms stationary data (K9).
- **Method.** Write `design/D_UA_INIT0.md`, with a mathematical audit by another agent. All four candidates act only on states with `y0 = 0` and `y1 > 0`; every other state stays bitwise unchanged.
  - `M4a(i)`: treat it as a karyotype unseen at the first time point, with the existing prior `log(depth) + log(1e-5)`, sd 3 ([../R/sparse-joint.R](../R/sparse-joint.R) lines 183–196, 1001). R side only.
  - `M4a(ii)`: keep the existing centre but cap it at `log 3`, independent of depth. Basis: `P(y0 = 0 | λ) = exp(−λ)` gives a 95% upper bound near 3; the 99% quantile of K7 is 3.1. R side only.
  - `M4b`: cut what a risen major "feeds" to its neighbours over the long history.
  - `M4c`: let neighbouring majors that have cells at the first time point feed it. At present the balance prior skips every edge whose target is a major ([../src/sparse_joint_model.h](../src/sparse_joint_model.h) line 114), so its initial state is constrained by the R-side prior only.
- **The mathematical problem `M4c` must solve first.** The original balance formula grows exponentially with the history for a mutant fitter than its parent. A risen major is exactly that; applied directly, the formula predicts many cells at the first time point, contradicts `y0 = 0`, and pushes its fitness down. A workable form assumes the mutant was no fitter than its parent before the first time point, which makes the feed linear in the history. The note must give this form and prove that it adds no Hessian non-zero.
- **Expected.** Both forms of `M4a` are well posed and cheap; whether `M4c` is depends on the proof. The risk common to all four is harm to stationary data as in K9, so guardrails N-a and N-d are their main hurdle in stage 3.
- **Done when.** The mathematical audit says `PASS`. Whether an isolated build follows is decided at gate G2B.

### P3 Feasibility of local quadrature at sparse nodes










- **Problem (G).** The model uses the Laplace approximation. At nodes with counts of 0, 1 or 2 the posterior is skewed, the mode is not the mean, and the interval is not symmetric.
- **Method.** On the 12 frozen pilot fits of line O-L1d ([PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md) line 298), take the joint log density from `objective$env$f(full_par, order = 0L)`. For nodes with `y0 + y1 ≤ 2`, hold the other latent variables on the conditional Gaussian given by the precision matrix at the mode, and integrate the node's own two latent variables by 5 × 5 Gauss–Hermite quadrature (7 × 7 as a check), giving a corrected posterior mean and standard deviation. Global importance sampling is not done: with thousands of latent dimensions the weights must degenerate.
- **Expected.** I expect a small gain. The package's own note puts the narrow intervals down to "scales held fixed" and "the model taken as true" ([../R/sparse-joint.R](../R/sparse-joint.R) lines 337–341), not to the Laplace step; local quadrature repairs only that step. Coverage may improve in part; squared error will most likely not move.
- **Done when (numbers fixed in advance).** All three must hold for `M5` to be eligible at G2B: time per set ≤ 0.5 times the original fit; squared error at sparse nodes falls in at least 10 of the 12 sets (one-sided sign test, p ≈ 0.019); coverage at sparse nodes is closer to 95% in at least 10 sets. Otherwise `M5` closes.

---
## 8. Stage 2A-1: forecast-side fixes that need no tuning



**What this stage solves:** problems A (lost starting cells), B (level) and H (measurement). None of the three has a tunable parameter: each either supplies something plainly missing, or makes two ends consistent, or makes a comparison fair. Doing them first and then looking at what is left of `K0 − N` shows whether the two factors that need judgement (`F2`, `F3`) are needed at all.

| Step | Content | Model · effort |
|---|---|---|
| 2A.1 | Specification `D_UA_STAGE2A.md` (refit bundle, `F1`, `F4`, DET mathematics, matched references, `z` checklist, `K_h` and selection ladder), audited by another agent | Opus 5.6 · high (two agents) |
| 2A.2 | Implement and unit-test `kn_ua_fit.R`, `kn_ua_f1c.R`, `kn_ua_det.cpp`, `kn_ua_propagate.R` and supplementary scoring scripts one at a time | Sonnet 5.6 · high |
| 2A.3 | audit of code and isolation, frozen by hash | Opus 5.6 · high |
| 2A.4 | timing batch of 40 sets (no score is looked at); DET checks V1, V2 | Run Haiku 5.5 · low; test table Sonnet 5.6 · medium |
| — | **the steps below follow the release at G1** | |
| 2A.5 | main run on 360 sets: refit bundle, arms, DET references | Haiku 5.5 · low |
| 2A.6 | score once; independent recomputation; DET check V3 | Sonnet 5.6 · low; recomputation Sonnet 5.6 · medium |
| 2A.7 | the `z` check sheet (no propagation) | Haiku 5.5 · low; recomputation Sonnet 5.6 · medium |
| 2A.8 | report and number check | Opus 5.6 · high; check Sonnet 5.6 · medium |
| **G2A1** | **stop: Tao reads `K − N` after the parameter-free fixes, the level readings, the DET checks and the `z` check sheet, and releases 2A-2** | People (Tao)|

### Refit and export








  






- **Problem.** The stored maps hold means only (K16). Predictions at the starting karyotypes, the model's own level and its uncertainty all require a refit. A refit can drift from the stored result.
- **Method.** `R/kn_ua_fit.R` calls `fit_sparse_joint()` with exactly the seed, counts, times and `beta` of the stored `K0`. On the map `R_d ∪ P0` it exports:
  - means at two levels: `mean_g0` (`n0 = 5e4`, `nb = 2e6`, as the stored `K0` does) and `mean_model` (`n0 = NULL`, `nb = NULL`, the fit's own level);
  - 50 joint posterior draws (25 mirrored pairs), in two sets: `draws_model` without the calibration's inflation term, `draws_cal` with it;
  - flags per node: in the fit domain or not, `dropped` or not, with cells or not, distance to the nearest major, efflux divisor.

  `R_d ∪ P0` is fixed by the training counts and the starting counts alone and does not read `U`. The efflux divisor is `max(2·P_ii − 1, 0.05)`; hitting the floor is logged.
- **Expected.** On the original `R_d`, `mean_g0` equals the stored `K0` bit for bit on the same kind of node, and within 1e-8 across kinds of node.
- **Done when / stop.** Any difference stops the work.

### Factor F4: the division-rate level















- **Problem (B).** Counts at two time points fix relative growth only; the absolute level of the division rate cannot be found from them, and it acts only through "how many missegregations happen per day". The fit assumes `birth_rate = 1` (K11). The forecast uses another level, `log(nb / n0) / Δt` (K12): for the same population the division rate in the forecast engine differs 6.4-fold, and with it the supply of missegregations, merely because the training interval was 11 or 70 days. This is an inconsistency, and a difference made by the sampling interval alone.
- **Method.** Rung L of the ladder takes `mean_model` (consistent with the fit) with `mean_g0` as the contrast. Four readings:
  1. The ratio of each level to the true mean rate `f0`, by the nine designs. This is the most direct reading.
  2. The neutral forecast at three levels: `N` (true level), `N-g0`, `N-gm` (the level of `mean_model`), on DET. With all values equal, any difference comes from the level alone.
  3. `K0m` (original map at `mean_model`) against `K0`, once on 5-run ABM and once on DET.
  4. All of these by the nine designs.
- **Expected.** The ratio of `mean_g0` falls 6.4-fold with the interval, by construction. The ratio of `mean_model` does not change with the interval. Which is closer to 1 depends on the true division rate of the simulations and I do not presume it; reading 1 answers it. With two time points and no record of divisions the level cannot be had from the counts, and consistency is all that can be achieved; if both levels are far from `f0`, that is a limit only a user-supplied division rate can lift, and it goes into the user documentation.
- **Not chosen by score.** `F4` is decided on grounds of consistency. Only the reversal condition (section 4.7) stops the work for Tao.
- **Relation to a closed route.** An earlier study examined "the level of the division rate" as a possible place where landscape accuracy is lost, and closed it ([PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) lines 154–158, 188–189). That concerned the effect of the fit on the landscape; this concerns the effect of the forecast side on the extrapolation and does not reopen that route.

### Factor F1: the starting support






  | Option | Value at starting karyotypes off `R_d` |
  |---|---|
  | `F1a` | one constant: the mean fitted value of the starting cells on the map (the `K-filled` of stage 1) |
  | `F1b` | the existing `predict()`: model prediction inside the fit domain; `observed_level` for every one outside it (`dropped`) |
  | `F1c` | as `F1b`, but `dropped` karyotypes take `observed_level` plus an offset from the per-chromosome dosage and curvature trend |












- **Problem (A, part of E).** Starting cells off the map take no part in the forecast. The `K0` map holds only 43%–72% of the starting cells (K3), while the neutral forecast and the forecast from the true landscape use all of them.
- **Method.** All three options have the map `R_d ∪ P0` and start with all cells; they differ only in the value given to karyotypes of `P0` that are off `R_d`, as in the table above. `F1c` is defined by `η(k) = Σ_c β1_c·(k_c − x̄_c) + Σ_c β2_c·(k_c − x̄_c)²`, with coefficients and centre from the fitted trend (design matrix at [../R/sparse-joint.R](../R/sparse-joint.R) line 170); the offset is `η(k_i)` minus its mean over the `dropped` karyotypes at the cutoff, weighted by their starting cells. The weighted mean value of those cells is then the same as under `F1b`, and `F1c` differs from `F1b` only in which of them is higher or lower. With at most one `dropped` karyotype at the cutoff, `F1c` equals `F1b`. Across draws the offset is added as a fixed amount to the draws of `F1b`, with no extra variance. Predict-side R code only, in a new file; with the switch off it equals `F1b` bit for bit.
- **Whether `F1c` enters.** Only if the median share of item 2 of stage 1 is ≥ 10% (gate G1).
- **Expected.**
  - All three options raise `start_share` to 100%, by construction.
  - `F1a` at `mean_g0` is the `K-filled` of stage 1; its result is known at G1 and is reused here, not run again.
  - `F1b` differs from `F1a` only at starting karyotypes that are inside the fit domain but off `R_d`. If item 2 shows that most start mass off `R_d` is `dropped`, the two will be nearly the same.
  - Whether `F1c` beats `F1b` I am not confident: the dosage coefficients are estimated on majors and one-step neighbours and are shrunk hard by the prior, so they carry limited information for karyotypes two or more steps away. It is cheap, which is why it is worth one try.
- **Done when.** Judged by rung S of the ladder (section 4.7), with guardrails F-b, F-c, F-d holding.

### The deterministic propagator DET and its three checks







  | Check | Method | Passes if |
  |---|---|---|
  | V1 one step | on toy cases of 3–5 karyotypes, DET's one-step expectation against the ABM mean over many seeds | within 3 Monte Carlo standard errors |
  | V2 convergence | on the 40 timing sets with the `K0` map: ABM means of 5 and of 20 runs, each against DET in `LS` and `W1` | in at least 30 sets the 20-run mean is closer to DET than the 5-run mean |
  | V3 agreement | for every ladder comparison of 2A-1 on both pilot sets: the sign of the difference under DET against that under 5-run ABM | the same sign wherever the ABM interval excludes 0 |






- **Problem (H).** ABM forecasts carry random noise and are dear. The variants to be tried later are many (sensitivity settings of `F2`, 20 draws for `F3`) and cannot be afforded on the ABM. A propagator that computes the expectation directly is needed. But it is an approximation of the ABM: agreement of the one-step expectation says nothing about a 70-day trajectory with culling and a population cap. **Until it passes its checks, DET decides nothing.**
- **Method.** Every rule of `src/kn_ua_det.cpp` is derived from the ABM's own definition: the copy of the simulator source inside the study (`sideline_alfak_lit4/speed/src/`, hash recorded; not on this Mac, on RED) and the engine settings ([kn_e2_lib.R](karst_next_20261205_1433/R/kn_e2_lib.R) line 29: population 2e5, cap 2e7, step 0.1, culling survival 0.01). The spec names source file and line for each rule. Daughters outside the map are treated as the ABM treats them and their mass is reported, with no silent renormalisation. The missegregation kernel is built once per (data set, map, `beta`) and reused across draws. The spec's author and the implementer read only this plan and sources inside the study folder; nobody opens propagator code outside it.
- **The three checks** are in the table above.
- **Expected.** V1 and V2 pass. DET has no zero-probability cells among reachable karyotypes, so on one map its `LS` is generally above that of 5-run ABM; this is the very reason section 4.4 asks for matched references. V3 should pass for effects as large as `F1`.
- **If a check fails.** V1 or V2: DET is wrong and is repaired until they pass. V3: DET is a side reading and never a trigger; `F2` runs its primary setting on 5-run ABM only, and the test of `F3` with its cost goes to Tao. Stop.

### The arms of 2A-1

| Arm | Map | Level | 5-run ABM | DET |
|---|---|---|---|---|
| `K0` | `R_d` | `mean_g0` | stored | new |
| `K0m` | `R_d` | `mean_model` | new | new |
| `F1a·g0` | `R_d ∪ P0` | `mean_g0` | the `K-filled` of stage 1 | new |
| `F1a·m`, `F1b·g0`, `F1b·m` | `R_d ∪ P0` | each | new | new |
| `F1c·g0`, `F1c·m` (if entered) | `R_d ∪ P0` | each | new | new |
| `N`, `T` | `U` | truth | stored (`N` of `stage C` from stage 1) | new |
| `N-g0`, `N-gm` | `U` | the two levels | `N-g0` from stage 1 | new |



`K0m`, the original map at `mean_model`, is required: without it "adding `F1`" can only be compared with the stored `K0`, and `F1` is then mixed with `F4`.

### 2A.7 The `z` check sheet






  | Denominator | Definition | Role |
  |---|---|---|
  | `s_floor` | `sqrt(s_model² + (floor·birth_rate·(1 + shell) / v)²)`, `floor = 0.009` ([../R/sparse-joint.R](../R/sparse-joint.R) 362 lines), `v` It's an outflow divisor. / `v` the efflux divisor | **primary** |
  | `s_model` | the pure model posterior sd | sensitivity |
  | `s_cal` | the calibrated sd | check sheet only |














- **Problem.** `F2` shrinks by a signal-to-noise ratio `z`. Which standard deviation is in the denominator of `z` decides whether `F2` over-shrinks, does not shrink, or really tells noise from signal. This can be judged before any propagation, from the distribution of `z` alone.
- **Method.** On the scale of the map, `δ_i` is the node's value minus the start-weighted mean, `z_i = |δ_i| / s_i`, `w_i = max(0, 1 − c / z_i²)`, `c = 2`. The three denominators are in the table above. Nodes fall into four strata: majors; non-majors in the domain with cells; neighbours in the domain without cells; outside the domain. For each denominator and stratum the sheet gives the shares with `w = 0`, `0 < w < 0.9` and `w ≥ 0.9`: weighted by start mass and by equal node weight for strata with cells; by equal node weight only for strata without cells (their start mass is zero).
- **Rules fixed in advance.**
  - **No effect:** ≥ 95% of start mass has `w ≥ 0.9`, **and** in every stratum without cells ≥ 95% of nodes by equal weight have `w ≥ 0.9`. `F2` under that denominator is not propagated.
  - **Stratum set to neutral:** in a stratum ≥ 95% of nodes have `w = 0`. `F2` then equals "everything at the start mean" in that stratum and is run under that name as an arm without `z`. Where both rules hold, this one takes precedence.
  - If the primary `s_floor` is "no effect", rung Z of the ladder is skipped.
- **Expected.**
  - `s_cal`: `z` is roughly bounded by `1 / deficit` (about 1.67 with cells, about 0.91 without), so weights are at most about 0.28 or simply 0. It pushes everything to neutral and cannot be used.
  - `s_model`: the model's intervals are too narrow (K10); under a normal approximation its sd is too small by about 1.7 and 2.9 times, `z` is inflated, and `F2` does almost nothing at nodes with cells.
  - `s_floor`: between the two. It is not proportional to the effect, so it has no bound; it carries the "error per division" floor, so it is not too narrow. I expect graded weights at non-major nodes with few cells, which is where the noise of K5 sits.
- **Done when.** The sheet and its independent recomputation agree.

### Gate G2A1

| What is seen | What I would propose next |
|---|---|
| after the parameter-free fixes the configuration is no longer below the matched `N` and what is left of `K_h` is small | 2A-2 shrinks: `F2` and `F3` each run their primary setting once on DET, for the record |
| still below `N`, `K_h` large | errors of values are the main cause; 2A-2 as planned, and stage 3 gains weight |
| the reversal condition holds (`K0m` `worse` on both) | stop. Tao decides which level is the base of the ladder |
| V3 fails | stop. DET becomes a side reading; Tao decides how `F3` is tested and at what cost |
| the `z` checklist finds `s_floor` has no effect | `F2` is skipped |

---

## 9. Stage 2A-2: the forecast-side factors that need judgement



**What this stage solves:** problems C (small steps are noise) and G (uncertainty is not carried into the forecast), and one practical question: a user usually does not know the true missegregation rate.

| Step | Content | Model · effort |
|---|---|---|
| 2A.9 | `kn_ua_shrink.R` and the per-draw propagation code, tests, audit | Realize Sonnet 5.6 · high; Audit Opus 5.6 · high |
| 2A.10 | `F2` on DET: primary and sensitivity settings; guardrail F-a; `K_h` | Run Haiku 5.5 · low; recomputation Sonnet 5.6 · medium |
| 2A.11 | the primary `F2` on 5-run ABM (only if 2A.10 passed) | Run Haiku 5.5 · low |
| 2A.12 | `F3` on DET: 20 draws, primary and contrast; the check of 50 against 20 draws | Run Haiku 5.5 · low; recomputation Sonnet 5.6 · medium |
| 2A.13 | the default arm and the existing options | Run Haiku 5.5 · low; recomputation Sonnet 5.6 · medium |
| 2A.14 | conditional: three references and two arms at 20 ABM runs (after Tao confirms the cost) | Run Haiku 5.5 · low; recomputation Sonnet 5.6 · medium |
| 2A.15 | one configuration fixed by the ladder; report and number check | Opus 5.6 · high; check Sonnet 5.6 · medium |
| **G2A2** | **stop: Tao releases 2B** | People (Tao)|

### Factor F2: shrinkage by signal-to-noise













- **Problem (C).** On small steps, predicting "no difference" is 22% more accurate than KARST (K5): small fitness differences are mostly noise. A forecast multiplies that noise by the horizon and exponentiates it.
- **Method.** The shrunk value is `f̃_i = f̄_0 + w_i·δ_i`, with `f̄_0` the start-weighted mean and `w_i` from the primary setting of the check sheet (`s_floor`, `c = 2`). Used with `F3`, the spread of the draws shrinks with it: `f̃_i^(m) = f̃_i + sqrt(w_i)·(f_i^(m) − f̂_i)`. It runs on DET first (2A.10) and, if it passes, once on 5-run ABM (2A.11); rung Z of the ladder is judged on the ABM result. Sensitivity settings run on DET only: `s_model` as the denominator; `c = 1` and `c = 4`; and a tiered version with `c = 4` at nodes without cells and the downward offset limited to `max(2·s_i, 0.05)`. They cannot be promoted.
- **Expected.**
  - Numerically: if `z` really picks out the small steps, node RMSE at distance 1 should fall, since K5 says there is 22% of room there.
  - Risk: large steps are recovered to a third only (K4) and shrinkage lowers them further. `F2` is therefore not judged on `R-large`, but it must pass guardrail F-a (node RMSE ratio ≤ 1.02).
  - For forecasts: the direction is uncertain. One false gain needs watching: pulling neighbours without cells from "penalised" back to "average" spreads mass wider and removes zero-probability cells, so `LS` rises while the landscape is no more accurate. In that case `K_h` does not improve and RMSE rises; guardrail F-a is there to stop it.
- **Done when.** It joins the configuration only if the step-up condition of rung Z and guardrail F-a both hold.

### Factor F3: the posterior-averaged forecast














  





- **Problem (G).** Today's forecast uses one point estimate of the landscape. The landscape is uncertain, and under exponential growth "the forecast of the mean landscape" is not "the mean of the forecasts of the possible landscapes".
- **Method.** Take 20 joint posterior draws (10 mirrored pairs), propagate each once and average the 20 frequency vectors. The primary setting uses `draws_model` (the model's own posterior); the contrast uses `draws_cal` (with the calibration's inflation). "20 draws" is first compared with "point estimate" on DET. On 60 sets, 50 draws are checked against 20: the `LS` difference must not exceed 0.005.
- **Expected.**
  - The size of the effect is set by the term `h²σ²/2`: for a log-normal, `E[exp(h·f)] = exp(h·μ + h²σ²/2)`. So it is very small at 11 days and visible only at 70.
  - Under the primary setting `σ` is too small (K10), and the effect may be very small.
  - Under the contrast `σ` is about `deficit × |δ|`. When `|δ|·h > 2 / deficit²` (1.65 for `deficit = 1.1`) this term exceeds the mean term: a karyotype judged "worse" gets a net bonus. A node at −0.03 per day of relative fitness at 70 days is inside that range (`|δ|·h = 2.1`). So if the contrast "wins" at 70 days only, and the `K_h` of its effective rate gets worse, it is a false winner and not a merit of propagating uncertainty. Showing this is what the contrast is for.
  - Twenty draws estimate a log-normal mean poorly when `h·σ` is large; hence the check of 50 against 20.
- **Confirmation on the ABM (2A.14, conditional).** Trigger: on DET the primary setting is `better` than the point estimate on one pilot set and neither `worse` nor `behind` on the other; V3 has passed; Tao confirms the cost. On the 300 pilot sets of `pool3` and `stage C`:
  - 15 seeds are added to each of three references to make 20: `K0`, `N`, `T`;
  - the current configuration as "point estimate × 20 seeds";
  - the current configuration with `F3` as "20 draws × 1 seed each".

  Rung P compares the last two. **Reason:** `F3` averages 20 runs while the point-estimate arm averages 5; unless the point estimate is also run 20 times, the effect of posterior averaging cannot be told from the effect of "averaging more runs".
- **Done when.** It joins the configuration only if the step-up condition of rung P holds for this pair on the ABM.

### 2A.13 The default arm and the existing options










- **Problem.** The oracle arm gives the methods the true missegregation rate. In real use the rate is usually unknown and a method gets the default `5e-5`. A configuration that helps only when the rate is known does little for a user of two-time-point data.
- **Method.** On the 360 sets in the default arm: three fits (default settings; `balance_level = "free"`; `initial_state = "free"`), read on axis I; four forecasts (the original configuration on the default fit; the chosen forecast-side configuration on the default fit; the same on the `balance_level = "free"` fit; the neutral forecast of the default arm), 5-run ABM, read on axis II. The default-arm fits and neutral forecasts missing for the `stage C` pilot are made here.
- **Expected.** There is no prior number. By mechanism, `balance_level = "free"` should help most when the rate given is wrong, since the level of the balance prior depends on `beta`; `initial_state = "free"` gives a reading on problem F at no code cost, for P2 and `M4`.
- **Done when.** Guardrail F-d: on the default arm the chosen configuration is neither `worse` nor `behind` the matched `K0`. The first lines of the report give the readings of both arms, and say so plainly if their words differ.

---

## 10. Stage 2B: verification on bases not used so far



**What this stage solves:** 2A picked one configuration among many arms on 14 pilot bases. Whatever is picked always looks better on the data that picked it. 2B takes the frozen configuration unchanged to the held-out bases and sees how much of the gain is left.

| Step | Content | Model · effort |
|---|---|---|
| 2B.1 | task tables (held-out bases, two-time-point designs, both arms), audit | Compile Sonnet 5.6 · medium; Audit Opus 5.6 · high |
| 2B.2 | run the frozen configuration; make missing references | Haiku 5.5 · low |
| 2B.3 | score once; independent recomputation | Sonnet 5.6 · low; recomputation Sonnet 5.6 · medium |
| 2B.4 | report and number check | Opus 5.6 · high; check Sonnet 5.6 · medium |
| **G2B** | **stop: Tao fixes the final forecast-side configuration and decides which modules of stage 3 are released** | People (Tao)|












- **Data.** Main readings: the 15 held-out bases of `pool3` (about 980 sets) and the 9 held-out bases of `stage C` (1,080 sets), the nine two-time-point designs, oracle and default arms. Guardrails: all 9 bases of `bg-G` and all 12 of `bg-MG`, judged apart. The pilot bases and the lowest rate `r1` stand beside.
- **Nothing is tuned.** Configuration, constants and rules are those frozen at G2A2. A need to change any of them stops the work.
- **Verdict.** If the frozen configuration is `better` than the matched `K0` on both the held-out `pool3` and the held-out `stage C`, with every guardrail holding, it is recorded as "verified on development data". The first lines also give its position against the matched `N` (above, below, not shown to differ), since the whole matter began with "default KARST is worse than neutral" (K2). The comparison with alfak stands beside, on sets that have alfak forecasts.
- **If the configuration contains `F3`.** Matched references mean 20-run comparators. Bringing all of the roughly 2,060 held-out sets to 20 runs costs about 3,700 CPU-hours (1.8 per set); the default is 15 sets per held-out base, 360 sets, about 650 CPU-hours. Tao chooses at G2A2.
- **Expected.** The gain on the held-out bases is smaller than on the pilot; that is the effect of selection and is normal. One item can be compared beforehand: `F1a` at `mean_g0` is the `K-filled` of stage 1, which stage 1 has run on every base. That is not selection, because it is a single arm named in advance; every choice of the ladder uses pilot bases only.
- **Stop.** If the configuration is not `better` on the held-out bases: stop and report it as it is. No second try with another configuration.

---
## 11. Stage 3: the model modules



**What this stage solves:** what is left once the forecasting stage is repaired is the error of the landscape itself: large steps shrunk (D), wrong direction (E), the initial state of risen majors (F), skewness at sparse nodes (G). Only a change of the model can move these. Each module is its own project with its own gate, and only those that pass are combined.



**What kind of reading this stage gives.** By now every base of the development data has been used. All readings of stage 3 are development readings, not confirmation. Confirmation happens once, on the sealed confirmation split, as work approved separately after stage 4.

| Step | Content | Model · effort |
|---|---|---|
| 3.0 | order of modules: by the axis-I profile of stage 1, fixed by Tao at G2B. Default order `M4`, `M2`, `M3`, `M1`, `M5` | Main conversation Opus 5.6 · high; people (Tao)|
| 3.x.1 | design note; mathematical audit by another agent | Opus 5.6 · high (two agents) |
| 3.x.2 | Isolated build `build/ua_<module>/` and unit tests. With the switch off, match the current version bitwise | see the table below |
| 3.x.3 | audit of code and isolation, frozen by hash | Opus 5.6 · high |
| 3.x.4 | the 360 pilot sets: refit, axis I; axis II through the frozen forecasting stage; both arms | Run Haiku 5.5 · low; recomputation Sonnet 5.6 · medium |
| 3.x.5 | **gate note of the module; stop: Tao decides whether it joins the stack** | Opus 5.6 · high; People (Tao)|
| 3.S | stack the modules that passed and compare with each one left out | Run Haiku 5.5 · low; recomputation Sonnet 5.6 · medium; report Opus 5.6 · high |
| **G3** | **stop: Tao fixes the one candidate stack** | People (Tao)|

### The modules

| Module | Problem | What changes | Pass criterion (beyond guardrails N-a to N-d) | Tier of the implementation |
|---|---|---|---|---|
| `M4` initial state of rising majors | F (K7–K9) | the candidates of the P2 note that passed the mathematical audit. `M4a` changes the R side only; `M4b`, `M4c` change the TMB model | recovery of the fitness difference among risen majors: paired gain with a median ≥ 0.10 and its interval above 0; datasets without a risen major bitwise unchanged; error on stationary data up by at most 2% | `M4a` Sonnet 5.6 · high; `M4b`, `M4c` Opus 5.6 · xhigh |
| `M2` decoupled chromosome trend | E (K6) | nothing new is built: the fits of the decoupled forms the L2d line already has are connected | the wrongly-low rate falls with an interval that excludes 0; on axis II neither `worse` nor `behind` "frozen forecasting stage + default fit" | Sonnet 5.6 · high |
| `M3` residual prior | D (K4) | not developed here: line O-L1e has its own plan and gates ([PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md)). Its form is connected only after that line passes its gates | paired gain of `R-large` with a median ≥ 0.10 and its interval above 0 (the study's existing G-1) | Sonnet 5.6 · high |
| `M1` outside-domain trend in the package | E (K13) | add `dropped_mode` to `predict()`, with the default `"level"` bitwise equal to the current version; the trend's covariance enters the draws. Done only if `F1c` joined the configuration, or stage 1 shows a material share of RMSE on karyotypes outside the domain | on observed karyotypes outside the domain, the interval of the Spearman gain above 0 and RMSE not worse | Sonnet 5.6 · high |
| `M5` local quadrature at sparse nodes | G | only if all three conditions of P3 held | RMSE at sparse nodes falls and coverage is closer to 95% | Sonnet 5.6 · high |

### What to expect of each module











- **`M4`.** The ceiling is on record: +0.322 and +0.137 with the true initial state (K8). No form that does not read the truth can have all of it. The tried `K1a_wide` got 0.179 but harmed stationary data (K9). So the expectation is: the gain can pass the 0.10 line, and the hard part is "error on stationary data up by at most 2%". The candidates act only on states with `y0 = 0` and `y1 > 0` precisely to confine any harm to those states. The reading of `initial_state = "free"` in 2A.13 gives an early reference.
- **`M2`.** The default trend ties "the effect of one more copy" to "the effect of one fewer", which is why the other side of a one-sided event is wrongly called low at 0.147 against 0.029 (K6). Decoupling should bring that rate down. But the earlier record is that these forms, with the old forecast side, forecast below neutral on the own landscapes ([PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md) line 56). Only with the repaired forecast side can it be told whether that came from lost starting cells or from the forms themselves.
- **`M3`.** The bar is high: the earlier Student-t form gained 0.091 and did not pass 0.10 ([PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) lines 197–198). This plan does not judge for that line; it only connects the forecast side once the line has passed.
- **`M1`.** A small effect is expected: karyotypes outside the domain are at least two steps from a major, where the trend coefficients carry limited information.
- **`M5`.** It will most likely close at P3.

### 3.S Stacking and leave-one-out











- **Problem.** Modules that help alone need not all help together: two may repair the same thing, or cancel each other.
- **Method.** Switch on every module that passed, then switch one off at a time, and compare "all on" with "one off". A module with no net gain on either axis is removed.
- **Data.** If the ten new coupled bases that Amendment 4 plans (900 sets) exist by then, they are kept for this step: they were not used in 2A or 2B. The held-out bases of 2B are read as well, with the note that they have already served once to verify the forecast side.
- **Expected.** `M3` and `M4` both act on large steps and may overlap in part; `M2` acts on direction and should complement them.
- **Done when.** Independent recomputation agrees to 1e-12. Then G3.

---

## 12. Stage 4: recomputation, final audit, two drafts



**What this stage solves:** in a long chain (records → scores → words → conclusion) an error in any link undoes the conclusion. And a reading on development data, however good, is not confirmation.

| Step | Content | Model · effort |
|---|---|---|
| 4.1 | another agent, with other code, recomputes every verdict table of 2B and 3.S from the raw records, tolerance 1e-12 | Sonnet 5.6 · medium |
| 4.2 | final audit: isolation logs, the chain of hashes, missing rates, whether any rule fixed in advance was changed | Opus 5.6 · high |
| 4.3 | two drafts for Tao: (a) a one-time evaluation protocol of the frozen stack on the sealed confirmation split; (b) a backward-compatible spec of the package change (default behaviour bitwise equal to today's) | Opus 5.6 · high |
| **G4** | **stop: both drafts need Tao's separate approval before anything is done** | People (Tao)|



**Expected.** 4.1 should agree exactly with the original results; a disagreement is a found error, and no conclusion is told before it is explained. This plan ends at G4: it opens no confirmation split and changes no production package.

---

## 13. Compute budget



Prices are the study's own measurements (K17): per forecast (5 runs) `T` 0.27, `N` 0.30, `K0` 0.03 CPU-hours; new members with maps of a size in between are put at 0.10. The table is my estimate, not a measurement; each stage starts with a timing batch whose result replaces it.

| Stage | What is counted | Expected | Ceiling | Released |
|---|---|---:|---:|---|
| 0 | read-only scripts | < 2 | 5 | this approval |
| 1 | Four new members about 1,500, `N` of `stage C` 1,800 × 0.30 = 540, two pilot members 360 × 0.34 ≈ 120 | about 2,200 | 4,300 | this approval |
| P1–P3 | three pre-diagnostics | < 10 | 20 | this approval |
| 2A.1–2A.4 | timing batch of 40 sets; V1, V2 | < 20 | 40 | this approval |
| 2A-1 main run | Refit 360 sets, six new ABM arms × 360 × 0.03–0.10, plus DET | 150–400 | 700 | G1 |
| 2A-2 (without 20-run ABM) | One ABM arm for `F2`, default-arm fits and forecasts, plus DET | 150–300 | 450 | G2A1 |
| 2A-2 (conditional 20-run ABM) | 300 sets × 1.8 (15 seeds added to three references) = 540; two arms about 210 | 750–1,000 | 1,500 | Tao confirms after the trigger |
| 2B | the frozen configuration on about 2,060 held-out sets and 606 control sets, both arms; missing default-arm references | 900–1,200 | 1,800 | G2A2 |
| 2B add-on if the configuration has `F3` | the 360-set subsample about 650 plus two arms; or all held-out sets about 3,700 plus two arms | 900 or 4,500 | 1,400 or 5,500 | G2A2 (Q9) |
| 3 | per module: refit of 360 sets and forecasts on both arms | 150–350 each | set per gate | G2B, one by one |
| 4 | recomputation and audit | < 20 | 50 | G3 |



What this approval releases adds up to about 2,230 CPU-hours, with a ceiling of about 4,365. The ceiling of stage 1 follows the study's own rule: each of the four new members at the price of `T`, 0.27 ([PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md) lines 121–123).

---

## 14. Where work stops for Tao


















1. Now: approval of this plan and rulings on Q1–Q10 of section 15.
2. Gates: G1, G2A1, G2A2, G2B, the gate of each module of stage 3, G3, G4.
3. Any refusal by a guard; any path that is not development data, or a real-data path.
4. A failed regression: a stored `T`, `N` or `K0` does not come out again; a refit drifts from the stored map; a switch that is off is not bitwise equal; the parts of the split do not add up to the gap.
5. More than 5% failures of one member or one array.
6. V1 or V2 of DET cannot be made to pass; V3 fails.
7. The reversal condition of rung L holds.
8. The trigger of the 20-run ABM is met: Tao confirms the cost before it runs.
9. A timing batch gives an estimate above the ceiling of section 13; or an array is above 1.5 times its own estimate at 25% or at its end.
10. Free disk on the Mac below 300 MiB.
11. A need to change any frozen definition, constant, split table or rule.
12. In 2B the frozen configuration is not `better` on the held-out bases.

---

## 15. For Tao to rule

| No. | Question | Recommended | Alternative |
|---|---|---|---|
| Q1 | does this plan go on without Fable (order of 2026-12-20)? | yes: design and audit on Opus 5.6 · high | lift it: specs, mathematical notes and the final audit 4.2 on Fable 5.2 · high |
| Q2 | main readings on the nine two-time-point designs only, series designs beside? | yes | all designs together |
| Q3 | how widely do the two level members of stage 1 run? | on the 360 pilot sets only (about 120 CPU-hours) | all of about 3,300 sets (about 1,000 more); or not at all |
| Q4 | where do the missing `N` and default arm of `stage C` come from? | reuse what Amendment 4 has made, make the rest here | wait for Amendment 4 to finish |
| Q5 | `F4`: take the fit's own level on grounds of consistency, stopping only on the reversal condition? | yes | choose between the two levels by score on the pilot |
| Q6 | freeze these settings: 95% and 0.9 of the check sheet; 10% for `F1c`; `s_floor` with `c = 2` as the primary of `F2`; `draws_model` as the primary of `F3`? | freeze as given. These numbers are my judgement, with no data behind them | other values of yours, fixed before any result |
| Q7 | what is DET's role? | a tool for screening and diagnosis; the promoted configuration must be an ABM one | a DET configuration may be promoted too, which means a new forecast engine for the package later |
| Q8 | how is the 20-run ABM done? | conditional, on 300 sets | unconditional; or not at all, `F3` read on DET only |
| Q9 | if the configuration of 2B has `F3`, how wide are the 20-run comparators? | 15 sets per held-out base, 360 in all | all of about 2,060 held-out sets |
| Q10 | what are the ten new coupled bases of Amendment 4 used for? | kept for the stack reading of stage 3 | added to 2B, making the held-out set 15 + 19 bases |

---

## 16. Not in this plan

| Route | Why not | Source |
|---|---|---|
| any analysis of real data | the study's isolation rule | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) 288 lines |
| improvements for multi-time-point and cohort fits | the main case is two time points | Same as above 282 line |
| estimating the missegregation rate or a noise term from the counts | ruled out | Same as above 293 line |
| recorded divisions or a lower bound on the start (package S) | closed | Same as above 294 line |
| chromosome screening (`K0c`) | failed the short-interval no-loss criterion | Same as above 195–197 line |
| local scale (L3) | closed | Same as above 872 line |
| parent–child centring (L4) | closed; the record says explicitly that this is no evidence that it has no potential | Same as above 873 line |
| second-order terms in the forward model under kept sparsity | no two-step path lands on an existing edge, so only return flow is left; at high rates the expansion does not converge. See P1 | mathematics |
| global importance sampling over thousands of latent dimensions | the weights must degenerate. See P3 | mathematics |
| external biological features as a prior | that a synthetic feature built from the truth "helps" is true by construction; real features are outside this study | — |
| global scalar shrinkage; linear mixing after the forecast | not pursued here. I found no simulation evidence on them inside the study folder, so they are not called "falsified" | — |
| two-stage empirical Bayes on own-count estimates | those estimates exist only for in-domain karyotypes with cells and carry no standard error, so they cannot replace `F2` where nodes have no cell | [../R/sparse-joint-own.R](../R/sparse-joint-own.R) 265–303 lines |

---

## 17. Table of constants



Every row enters the ledger in step 0.1. Rows marked "judgement" are chosen numbers with no data behind them; changing one falls under item 11 of section 14.

| Constant | Value | Kind | Source |
|---|---|---|---|
| `floor` (for `s_floor`)| 0.009 | package value | [../R/sparse-joint.R](../R/sparse-joint.R) 362 lines |
| sd of the initial-state prior | 3 | package value | Same as above 1001 line |
| cap of `M4a(ii)` | `log 3` | mathematics: 95% bound for a zero count | P2 |
| floor of the efflux divisor | 0.05 | judgement | 2A.2 |
| `c` of `F2` | 2 (sensitivity 1, 4) | judgement | 2A.7 |
| thresholds of the check sheet | 95%; 0.9 | judgement | 2A.7, Q6 |
| entry line of `F1c` | 10% | judgement | G1, Q6 |
| number of draws | 50 exported, 20 propagated; check tolerance 0.005 | judgement | `F3` |
| pass line of V2 | 30 of 40 sets | judgement | DET |
| P3 passing threshold | 10 of 12 sets and time ≤0.5 times | judgement | P3 |
| the line for "mainly" | 50% | judgement | Stage 1 |
| margin of the words | 10% of `Γ` | study value | 4.3 section |
| fewest bases | 6 | study value | [kn_forecast_measures.R](karst_next_20261205_1433/R/kn_forecast_measures.R) 53 lines |
| bounds of the guardrails | 1.02, 0.01, 0.02, 0.05, 2 times | study value | [PLAN_Ver6.md](karst_next_20261205_1433/PLAN_Ver6.md) 941–944 lines |
| bounds of F-b, F-c | −0.02 nat per cell; 0.03; 5% | judgement, kept from r3 | 4.6 section |
| pass line of `M3`, `M4` | 0.10 | study value | Same as above 940 line |
| failure rate; overrun factor; disk | 5%; 1.5; 300 MiB | study value | [PLAN_L2d_AMENDMENT_4_r4.md](karst_next_20261205_1433/PLAN_L2d_AMENDMENT_4_r4.md) 303 lines; [PLAN_OL1e.md](karst_next_20261205_1433/PLAN_OL1e.md) 366 lines |

---

## Appendix A: changes from r3 (for Neon)



The staging, governance, split and most factors of r3 are kept. The changes are these.

| # | Change | Reason | Where |
|---|---|---|---|
| A1 | one more arm: the original map at `mean_model` (`K0m`) | without it the effects of `F1` and `F4` cannot be separated | Section 8 |
| A2 | DET decides nothing before it passes three checks | agreement of the one-step expectation says nothing about a 70-day trajectory | Section 8 |
| A3 | DET's rules are derived from the ABM source inside the study, with sources named in the spec; the step formula written in r3 is not taken over | code outside the study folder is not a source | Section 8 |
| A4 | `B_h` replaced by the exact `K_h`; stated blind to level and flux; compared on a common set; an effective rate defined for posterior-averaged arms | the second-order form fails at 70 days; a different map gives a different set | 4.5 section |
| A5 | the "no effect" rule gains a clause: every stratum without cells must meet it by equal node weight too | nodes without cells have zero start mass, so the old rule did not see them | 2A.7 |
| A6 | `F2` gets a primary, `s_floor` with `c = 2`; the rest is sensitivity that cannot be promoted; `s_scaled` is dropped | `s_scaled` equals `s_model` with `c = 5.8` and `16.8` and is no new denominator; choosing among a dozen variants picks a chance winner | 2A.7, `F2` |
| A7 | `F3` gets a primary, `draws_model`; `draws_cal` is a contrast only | calibrated draws turn penalised nodes into favoured ones at long horizons | `F3` |
| A8 | `F3` that level plus comparison: the current configuration of "point estimate × 20 grain"/ a comparator for the `F3` rung: the current configuration as "point estimate × 20 seeds" | otherwise posterior averaging cannot be told from averaging more runs | `F3` |
| A9 | the 2B budget includes the 20-run comparators, by default on a 15-per-base subsample | the 2B budget of r3 left it out | Section 10, 13 |
| A10 | the centring of `F1c` is weighted by starting cells at the cutoff; the offset is fixed across draws | r3 did not say | `F1` |
| A11 | the ladder is written out: rung L with a reversal condition; rung S moves up through "none, a, b, c"; only one ABM configuration is promoted | r3 did not say how to choose among the three `F1` options and had no "without `F1`" starting point | 4.7 section |
| A12 | direct readings for `F4`: the ratio of each level to `f0`; the neutral forecast at three levels | a score is indirect, the ratio is direct | `F4` |
| A13 | main readings on the nine two-time-point designs only | the design table also holds a 4-point and an 8-point series | 4.2 section |
| A14 | side tables by the nine designs (interval × depth), not by interval alone | depth runs from 65 to 640, nearly tenfold, and decides the information just as much | 4.5 section |
| A15 | the acceptance of P3 as a number: 10 of 12 sets | "significant improvement" is not a criterion fixed in advance | P3 |
| A16 | readings of stage 3 are labelled development readings; the ten new coupled bases are kept for the stack reading | by stage 3 every development base has been used | Section 11 |
| A17 | the pass line of `M4` is the study's existing 0.10, with "error on stationary data up by at most 2%" added | this is the line `K1a_wide` failed | Section 11 |
| A18 | `M2` without per-chromosome rates; `M3` explicitly not developed here | I could not verify the build of the former on this machine; the latter has its own plan and gates | Section 11 |
| A19 | 2B stops if it does not pass, with no second try; the first lines give the position against `N` | a held-out set can be used once | Section 10 |
| A20 | the default-arm reading goes into the first lines | in real use the rate is usually unknown | 2A.13 |
| A21 | two-stage empirical Bayes (T4 of last round) withdrawn | see section 16 | Section 16 |
| A22 | this approval does not release the main run of 2A-1, only its spec, code and timing batch | whether `F1c` enters and whether `F1` is needed must wait for G1 | header |

---

## Appendix B: what I did not verify
















- This plan ran no code. The counts of section 2 are copied from plans inside the study and were not checked against records; step 0.2 is there to do that.
- "Fit objects are not stored" and "whether stored forecasts keep single-run results": I did not check the records. The first decides whether a refit is needed, the second how seeds are added.
- Whether the 1,502 sets of `pool3` include the 4-point and 8-point series I do not know. There are about 65 sets per base, close to 11 designs × 6, so I infer that they do. In that case the two-time-point sets are about 9/11 of 1,502 (about 1,230), and the `pool3` counts and compute of sections 10 and 13 come down accordingly.
- That the 23 bases of `pool3` divide 8, 7, 8 by rate is a statement of r3; I did not find it in a plan inside the study. Step 0.2 checks it.
- The copy of the simulator source inside the study and the design table (`observation_designs.tsv`) are not on this Mac and I did not read them. DET's rules must therefore be derived from the source on RED by the spec's author.
- I do not know the true division rate of the simulations, or whether the level of `mean_model` is close to it.
- Of the decoupled forms of line L2d and the progress of Amendment 4 I read plans only, not results.
- The budget of section 13 is an estimate. The price of 0.10 for new members is the value "assumed" in [PLAN_L2d_GAP.md](karst_next_20261205_1433/PLAN_L2d_GAP.md).
- That `s_model` is too small by 1.7 and 2.9 times is derived from the package's coverage statement under a normal approximation and was not measured on this study's data.
- Whether `M4c` adds Hessian non-zeros awaits the proof of P2.
