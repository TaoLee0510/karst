# How often is a KARST fit reported after "nlminb failed"?

Approved by Tao 2026-12-05 ("Confirmed"). Patch study: nothing in karst is changed.
Follows the side finding of `../multimode_20261204_1520/report/REPORT.md`.

## Question

How often does the scale optimisation of a reported KARST fit fail
("nlminb failed")? What causes it, and does it matter?

## What a failure is (karst 50e5889, `R/sparse-joint-convergence.R`)

- `sparse_joint_optimise_scales()` wraps nlminb in `tryCatch(..., error = NULL)`. When nlminb throws, the
  error message is dropped. The fit is then reported at the prior-centred scales, `log(0.01)` for every free
  scale.
- The record: `diagnostics$optimisation$stage = "none"`, `nlminb_message = "nlminb failed"`, `reasons`
  starting with "nlminb failed", `convergence = 1`. A failure is therefore always a convergence = 1 fit.
- History candidates: a failed candidate takes part in the choice, because its objective is finite. It is
  chosen when its posterior objective is the lowest. `history_profile` keeps each candidate's convergence,
  not the reason.

## Build and locations

- karst 50e5889, the build that made the benchmark_rc fits:
  `benchmark_rc/Code/env/lib/karst_50e5889` on the HPC.
- Image: `rc_1.1.4/Code/env/cancer_kfl_r44_hpc_amd64_alfakr_dev2_f93b2d2.sif`.
- Code: `dev/nlminb_failed_20261205/` (local) and
  `/share/lab_crd/taoli/Project/karst_dev/nlminb_failed_20261205/` (HPC). benchmark_rc is read only.

## Step 1: scan the records (1 HPC job, 8G, at most 2 h, qos xxlarge)

- **Paper round** (`part1_paper/round_6ae2a24`): every KARST fit, i.e. karst, karst_pairwise and
  karst_state_space on ABM, varyMisseg and Salehi; one copy per fit (the lowest minobs). From `run.Rds` and
  `karst_fit.Rds`, per fit:
  - status and, for a failed run, the error class;
  - stage, nlminb message, reasons, evaluations;
  - whether every free scale is at `log(0.01)`;
  - the history profile: candidates, objectives, convergence; whether another candidate converged.
- **Kester** (`part3_kester`): the same, one copy per fit.
- **Own round** (`part2_own/round_6ae2a24`): from all 14,000 KARST records (karst_sparse_joint_balance and
  karst_sparse_joint, 7,000 each), the status, convergence (from `detail`) and fit seconds.
- **Output:** `scan/paper_kester.tsv`, `scan/own_records.tsv`. Shares of failed fits by source × method ×
  design, with Wilson 95% intervals.

## Step 2: sampled refits of the own round (HPC array, one fit per task, 16G, at most 12 h, xxlarge)

- A failure is a convergence = 1 fit, so only those are refitted:
  - all of them if there are at most 600;
  - otherwise a seeded random 400 (seed 20261205), allocated to method × design strata in proportion.
- **Refit:** the round's settings (`Code/rc/own/benchmark/sparse_two_timepoint`, `config.R` and
  `methods.R`): `fit_sparse_joint(counts, dt = interval, beta = dataset beta, birth_rate = 1, min_cn = 1,
  max_cn = 8, initial_state = "balance" | "free")`. The fit draws no random numbers.
- **Check:** the refit's predictions must reproduce the round's record (abs ≤ 1e-10 or rel ≤ 1e-8);
  otherwise the task is an error.
- **Kept:** the diagnostics of every refit. The fit itself is kept only when it failed, for step 3.
- **Estimate:** P(failed) = P(convergence = 1), known exactly from the records, × P(failed | convergence =
  1), from the sample.
- **Ceiling:** if the records' fit seconds put the refits above 100 CPU-h, stop and ask Tao.
- Add-hours monitor in qos small for 3 days. Check sacct for TIMEOUT and OOM after the run.

## Step 3: only if failed fits are found (at most 60, seeded; first L338 locally)

For each failed fit:
- **(a) Cause:** rerun nlminb of the chosen candidate from the same start, keeping the error message, the
  number of evaluations before it and the last scales evaluated.
- **(b) Reachable objective:** re-optimise the scales from the stored mode (inner start fixed there; as
  `../multimode_20261204_1520/R/step3.R`). This counts as usable only if the end point is stationary (inner
  gradient ≤ 1e-6) and healthy (smallest inner eigenvalue ≥ 2e-3, karst's tolerance).
- **(c) Effect:** the change of relative fitness (majors, all karyotypes) between the reported fit and a
  usable re-optimised one. Each is compared with truth where it exists: ABM, varyMisseg and own (Spearman,
  RMSE).
- **(d) Existing rescue:** refit with karst's internal option `karst.convergence_restarts = TRUE` (off by
  default). Record whether the fit is then accepted, and its objective.

Resources are reported to Tao before any HPC submission of step 3.

## Decision rules (fixed in advance)

1. **Close the line** (note in the handoff) if both hold:
   - the failed share is < 1% in every source × method with at least 100 fits;
   - no usable re-optimisation moves a major's relative fitness by ≥ 0.01.
2. **Otherwise:** a separate plan for a karst fix, not done in this study. Possible directions: a retry
   when nlminb throws; not choosing a failed candidate when another candidate converged. It needs Tao's
   approval.
3. **If re-optimisation always ends at degenerate points** (near-singular inner Hessian): the failures
   mark data without a healthy optimum, and the recommendation is a flag, not a fix.

## Files

- `R/scan.R`: step 1.
- `R/sample_own.R`: step 2 manifest.
- `R/refit_task.R`: one step 2 task.
- `R/analyse.R`: tables.
- `R/step3.R`: step 3.
- `hpc/`: env, submit, array task.
- `report/REPORT.md`: the report.

## Log

- 2026-12-05 00:14: plan approved, with the HPC submissions of step 1 (1 job) and step 2 (≤ 600 tasks).
- 2026-12-05 00:23: step 1 scan, HPC job 23391766 (4 min).
  - Paper round: 5,546 reported KARST fits, 1 failed (Salehi SA906b_X50_l_5 all, karst, history 100 chosen
    while 3 other candidates converged). Kester: 119 fits, 0 failed. 70 Salehi runs stopped earlier with a
    domain coverage error (not reported fits).
  - Own round: 14,000 records, 2,844 with convergence = 1 (karst_sparse_joint 883, balance 1,961).
- 2026-12-05 00:27: step 2 array 23394193 (400 tasks, seeded sample, 13.3 CPU-h by the records), monitor
  23394194.
- 2026-12-05 ~01:30: step 2 array 23394193 done. 400/400 COMPLETED, no task error, 16.4 CPU-h. Every refit
  reproduced the round's predictions; monitor 23394194 cancelled.
  - Failed among the convergence = 1 refits: karst_sparse_joint (free) 10/125, balance 1/275.
  - Estimated share of all fits: free 1.02% (se 0.30%, about 72 of 7,000); balance 0.10% (se 0.09%, about
    7 of 7,000).
  - None of the 11 had another converged history candidate (free fits have one candidate).
- 2026-12-05 01:39: step 3 pilot on L338, local (Mac), 716 s, 2 GB.
  - (a) The nlminb error did not reproduce locally: nlminb ran 113 evaluations, NaN objective values on the
    way, and ended without error. The HPC refit does reproduce it, so the failure depends on the
    floating-point path; (a) must run on the HPC platform.
  - (b) From the stored mode, the scales reach 889 (from 1040). The end point is usable (gradient 7e-8,
    smallest eigenvalue 9e-3).
  - (d) With karst.convergence_restarts the objective is 887, still "not converged: gradient not small".
  - Majors move 0.008, all karyotypes 0.019. Against truth, majors' Spearman goes 0.79 → 0.91 while RMSE
    goes 0.0159 → 0.0170.
- step3_manifest.tsv on the HPC: 12 fits (1 paper Salehi, 11 own). Step 3 HPC array waits for Tao's
  go-ahead.
- 2026-12-05 01:48: step 3 array 23454983 (12 tasks, approved by Tao after 01:41), all COMPLETED, 0.82 CPU-h; monitor
  23454984 cancelled.
  - All 12 failures reproduce on the HPC: "NA/NaN gradient evaluation".
  - (b) is usable in 2 of 12. (d) gives a healthy point in 12 of 12, accepted in 1. Majors move ≤ 0.0088.
- 2026-12-05 02:04: `report/REPORT.md` written. Literal verdict: rule 2 (fix plan), because the own free
  method is at 1.02%. Waits on Tao.
