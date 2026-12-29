# Multi-start check of KARST's posterior mode

Approved by Tao on 2026-12-04 (15:19 plan, "Confirmed"). Patch study: the code in
this folder calls karst's internal functions and changes nothing in the
package (`R/`, `src/`), `benchmark/`, `validation/` or any existing file.

## Question

KARST's Laplace approximation expands the posterior around one mode of the
latent variables at the fitted scales. How often does a second mode of
similar height exist? Which karyotypes does it involve, and how much does it
move fitness?

## Build and locations

- karst 50e5889 (1.1.4 rc, the build that made the benchmark_rc fits).
  - Locally: `lib/` (installed from `git archive 50e58898`).
  - On the HPC: the benchmark_rc library `Code/env/lib/karst_50e5889`, read only.
- HPC results go to `/share/lab_crd/taoli/Project/karst_dev/multimode_20261204_1520/`, outside the karst clone.
- benchmark_rc fits are read only. No commits.

## Sample (about 190 fits)

- **Positive controls:** the 1.1.3 scan's fits whose rebuild failed at the stored mode (TMB) or moved on from it.
  - The scan is `benchmark/paper/build/rebuild_scan_cd342db` on the HPC.
  - 9 of these fits are in the main round. The tenth (free root) is not in benchmark_rc.
- **Flagged fits:** `convergence = 1`, `posterior_restart`, or rebuild gradient > 1e-6. Up to 40.
- **Random fits:**
  - Paper ABM 40, varyMisseg 20, Salehi 40 (method `karst`, both window types).
  - Own benchmark held out 40 (`karst_sparse_joint_balance`). The own round stored predictions only, so these fits are redone with the same build and seed. Their predictions must match the stored ones (abs ≤ 1e-10 or rel ≤ 1e-8) before use.
- Truth exists for ABM, varyMisseg and the own benchmark. Salehi has none.
- pairwise and state_space fits appear only among the positive controls.

## Starts (40 per fit)

- **Reference starts:**
  - the stored mode (1), which must return to itself;
  - the problem's initial latent values (1), the start of the convergence check.
- **Posterior draws:** 12 around the stored mode at 1× the posterior covariance, and 12 at 3×. The posterior is the solver of `sparse_joint_rebuild()`, which uses the expected information.
- **Flattest directions:** the 4 flattest eigen-directions of the inner (observed) Hessian at the stored mode, one step each way (8 starts).
  - Step: 3 posterior sd along the direction, with no latent variable moved by more than 5.
  - The directions come from block inverse iteration with Rayleigh–Ritz.
- **Targeted flips:** the initial abundance (`zeta`) of non-major states with ≤ 2 cells over all time points, lowered ("absent") or raised ("present") by 4 log units. Three random halves, each lowered and raised (6 starts).
- **Fill:** where a fit has fewer directions or no such states, wide draws fill up to 40.

## Per search

- **Method:** TMB's inner Newton with the fit's `inner_control`, scales fixed at the fitted values. Up to 3 polishing runs from the end point while the largest latent gradient is > 1e-6.
- **Recorded:**
  - the Laplace objective L;
  - the joint objective J (the negative log density at the point);
  - the largest latent gradient;
  - the smallest eigenvalue of the inner Hessian;
  - all latent variables.
- **What counts as a mode:** finite L, gradient < 1e-6, positive definite inner Hessian. Two end points are the same mode when every latent variable differs by < 1e-3.
- **Classes**, with Δ = L − L(stored mode):
  - better peak: Δ < 0;
  - comparable second peak: 0 ≤ Δ < 3 (mass ratio > 5%);
  - minor peak: Δ ≥ 3;
  - flat ridge: smallest eigenvalue < 1e-6, or a non-finite objective.
- **For each comparable or better peak, also recorded:**
  - the karyotypes that move most (cells per time point, major or not);
  - the largest |Δg| and |Δ relative fitness| on majors and on non-majors;
  - the Spearman correlation of g between the two peaks;
  - where truth exists, which peak is closer to it.

## Steps and gates

1. **Local pilot (about 6 fits, including the worst two 1.1.3 cases).**
   - A start at the stored mode returns to it.
   - The two cases reach their known other mode (Δ ≈ +14.1 and +10.3).
   - Measure time and memory.
   - Stop and report to Tao if any of this fails.
2. **Main run (HPC).**
   - One fit per task, qos xxlarge, time limit ≤ 12 h, add-hours monitor.
   - Before submitting, report the task count, resources and the CPU estimate from step 1, and wait for Tao's go-ahead.
   - Finish before the 2026-12-09 06:00 maintenance.
3. **Comparable second peaks only:** re-optimise the scales from that peak. Comparing at the fitted scales may favour the stored peak.
4. **Report:** English `report/REPORT.md`, with shares per stratum and 95% Wilson intervals.

## Decision rules (fixed in advance)

- **One peak is enough** if both hold; the line then closes and the result goes into the handoff document:
  - fewer than 5% of random-stratum fits have a comparable or better peak;
  - those peaks involve only non-major karyotypes with ≤ 2 cells, and majors' relative fitness moves by < 0.01.
- **Otherwise:** a separate plan for a Laplace mixture weighted by exp(−Δ), evaluated on the data sets with truth.
- **Better peaks more than sporadic:** a separate issue (the fit is not at the best mode found). Report only; no package change.

## Files

- `R/mm_engine.R`: setup, starts, search, mode grouping, comparison.
- `R/run_fit.R`: one fit → one result `.rds`.
- `fits/`: local copies of fits (pilot).
- `results/`: local results.
- `lib/`: karst 50e5889.
- `report/`: reports.

## Log

- 2026-12-04 15:20: folder created, 50e5889 installed in `lib/`, plan copied here.
- 2026-12-04 15:45: step 1 pilot on 5 fits (`report/PILOT.md`). Gates pass: self-return wherever TMB can search from the stored mode, and both known modes reached (Δ 13.88, 10.34). 24–207 s and ≤ 1.7 GB per karst fit; the state-space control is still running. Finding: 3 of 4 stored modes are flat (smallest eigenvalue 1e-8 to 2e-7). There ΔL is unstable, and the other modes have ΔJ < 0, so ΔJ and a flat flag are reported next to ΔL (proposed to Tao). HPC scripts are written (`hpc/`, `R/scan_frame.R`, `R/sample.R`, `R/task.R`, `R/analyse.R`) and not submitted.
- 2026-12-04 15:44: Tao confirmed the handling of flat stored modes (ΔJ, flat flag, "undetermined by Laplace") and the HPC submission (sync, frame job, array with monitor).
- 2026-12-04 19:07: the state-space pilot ended. It took 3.7 h (one start 63 min) and 3.4 GB, and all starts reached a single mode 0.397 from the non-stationary stored point. In the analysis, the reference for a non-stationary stored point is now the nearest mode. Results also keep `self`, `weight`, `cells` and the mode values.
- 2026-12-04 19:10: frame job 23224970 (16:56–16:58) found no misseg fits: misseg keeps only minobs_10 copies. Its outputs were moved to `superseded/`. The scan now takes each fit's lowest minobs copy. The frame was resubmitted as 23314668.
- 2026-12-04 19:12–19:48: array 23314677 ran 189 tasks, all completed with no errors (6.6 CPU-h, ≤ 1.3 GB). Monitor 23314678 was cancelled after the array ended. Results copied to `results/main/`.
- 2026-12-04 21:44: step 3 done (local, two runs; the second adds end-point eigenvalues, gradients and nlminb messages). Report: `report/REPORT.md`.
  - Literal verdict: "one peak is enough" is not met, because the better peak of ABM rep_02 moves a major by 0.047. The rule's outcome is a separate mixture plan.
  - Better peaks are sporadic (2/140).
  - Side finding: own L338 is reported at its starting scales after "nlminb failed".
