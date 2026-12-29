# Fix for fits reported after "nlminb failed": patch and evaluation

Approved by Tao 2026-12-05 ("Confirmed", full version, with the HPC submissions listed below). It follows
`../nlminb_failed_20261205/report/REPORT.md`.

The karst repository is not changed. The patch is applied to a copy of the 50e5889 source:
- `src_base/`: pristine;
- `src_patch/`: patched;
- `patch/nlminb_failure.diff`: the diff, which applies cleanly to dev HEAD db9893c (`git apply --check`).

Between 50e5889 and db9893c only `R/alfak-compat.R` changed. Merging into karst is a separate approval
after this study.

## The fix (`R/sparse-joint-convergence.R`, `sparse_joint_optimise_scales()`)

- **First nlminb run:** unchanged. The objective is wrapped only to record the best finite point reached
  (bookkeeping; nlminb sees the same values).
- **When nlminb throws:**
  - The error message is kept (`check$nlminb_error`).
  - Internal option `karst.nlminb_failure` then decides what happens:
    - **"fallback"** (O): the prior-centred scales, as up to 1.1.4.
    - **"restart"** (A): nlminb again from the best finite point of the failed run, up to 3 times, else
      that best point.
    - **"search"** (B): karst's guarded compass search (as with `karst.convergence_restarts`) from that best
      point, then from the prior-centred start.
  - The usual convergence check labels the result.
- **Everything else:** unchanged. The release keeps only the chosen variant.

## Checks (all must pass, otherwise stop) — on the HPC image only (the failure is platform-dependent)

1. **Bit-identity:** every fit whose first nlminb run does not throw gives exactly the round's result
   (predictions abs ≤ 1e-10 or rel ≤ 1e-8, as the earlier refits):
   - own: every non-failing refit of step 2;
   - paper: 30 fits sampled by stratum (karst, pairwise, state space × ABM, misseg, Salehi).
2. **Fallback reproduces:** with "fallback", the failed fits reproduce the round's records exactly.
3. **Failed fits:** each takes the new branch under A and B.
4. **Pilot:** the build, then the 12 known failed fits plus 8 non-failing fits, before the large
   submission.

## Evaluation

1. **Own round, all failures:** refit with the patched build the 2,444 convergence = 1 fits not refitted in
   the count study, plus the 11 known failures (one fit per task).
   - Every fit runs with A; a fit whose first run throws also runs with B and O.
   - This gives every failed fit and the exact failure share.
2. **Scores:** each failed fit is scored with the round's `stt_score_predictions()` on the round's nodes and
   truth, for O (must equal the round's `metrics_heldout.csv` rows), A and B.
   - Metrics: RMSE, skill, Spearman, AUC, coverage95, interval score; by stratum.
   - The far sweep is scored as well if its fits are the same fits (checked: O's far predictions must
     equal the far records).
3. **Round level:** the A and B rows substituted into the round's metrics; the round's summary measures
   recomputed before and after.
4. **Paper round:** the one failed Salehi fit, rerun with the patched build (A, B, O). Its fitness, and its
   paper score if the pipeline can be pointed at the patched build.
5. **Expected:**
   - per failed fit, majors move < 0.01, with mixed accuracy against truth;
   - at round level, a change of about 1/1000 or less, since failures are about 1% of free and 0.1% of
     balance fits.

## Choice and adoption rules (fixed in advance)

- **Choosing A or B:**
  1. The share of failed fits ending at a healthy point (smallest inner eigenvalue ≥ 2e-3) must be 100%;
     otherwise the higher share wins.
  2. Then the paired scores against O on the failed fits: per fit, RMSE and Spearman, all scored nodes of
     the near set.
  3. On a tie, B.
- **Recommend adopting the chosen variant into karst only if:**
  - all checks pass;
  - every end point is healthy;
  - on the failed fits it is on average no worse than O in RMSE and in Spearman.
- **If accuracy is worse:** adopt only the record of the error message, with fit results unchanged. Tao
  decides.

## Resources (approved)

| Job | Size | Resources | Estimate |
|---|---|---|---|
| HPC build | 1 job | 8G, ≤ 2 h | — |
| Pilot | about 20 tasks | 16G | about 3 CPU-h |
| Own refits | about 2,455 tasks, one fit per task | 16G, ≤ 12 h, xxlarge, add-hours monitor | about 105 CPU-h by the records |
| Paper | 31 tasks | the round's memory tiers | ≤ 20 CPU-h |
| Scoring and summary | 1 job | — | — |

## Log

- 2026-12-05 02:20: patch written; the diff applies cleanly to dev HEAD; it builds locally.
- 02:51 HPC build 23495511 (23470494 failed and 23495045 was cancelled: Mac objects from the local build had
  been synced). The patched `karst.so` is byte-identical to the round's (sha256 87060fd3...). Manifests:
  pilot 20, own 2,455, paper 31.
- 02:56 pilot 23500102. The own rows passed: 11 failed fits take the new branch and O reproduces the
  round; 4 non-failing fits are identical. The 5 paper rows failed ("RC_HOME is not set"); fit_task.R now
  sets RC_HOME and BENCH_HOME and attaches Code/common/repro.R, as the pipeline's R profile does.
- 03:28 pilot 23515062 (paper rows 12, 17-20): all pass. The Salehi failed fit: O reproduces. 4 paper fits
  (karst, pairwise, state space; ABM and Salehi) are identical. Pilot gate passed.
  - Seen in the pilot: A ends at a non-positive-definite inner Hessian in 11/11 failed own fits. B ends
    healthy in 10/11 (L134 at 2.2e-5) and is accepted in 1/11.
- 03:51 own array 23534047 (2,455 tasks), monitor 23534048; paper array 23534049 (31 tasks), monitor
  23534050.
- 05:41 own and paper arrays done (no task errors). Bit-identity 2,141/2,141 own and 28/28 paper; O reproduces
  all 317 failed fits and the round's 2,515 score rows (largest difference 5e-15). Failed fits: own 314
  (free 50 chosen; balance 17 chosen, 247 only a non-chosen candidate), paper 3.
- 06:26 summary 23548123 stopped in `R/shadow.R` B: B stops with an error in 2 free fits (L262, L76; karst's
  final inner optimisation fails). `R/shadow.R` now keeps O's record for them; 06:28 summary rerun 23552689
  (SKIP_SCORE=1 SHADOWS=B; this approved step, rerun).
- 06:35 rule measure computed locally (`R/near_all.R`, `R/analyse.R`; failed fits' datasets and nodes copied
  to `data_cache/`). Choice: B (healthy 106/107 changed, A 1/99). Adoption: NOT met (one end point at 2.2e-5,
  2 errors, RMSE worse: free +5.8% p 3e-7, balance chosen +1.6%; Spearman +0.008). Outcome by the rule:
  record of the error only; Tao decides.
- Bookkeeping fault fixed in `src_patch/`: under B the error message was lost (local `best` reassigned by the
  search); the record is now `failed_run`; `R/test_record.R` passes locally; diff regenerated, applies to db9893c.
- 10:10 Tao chose option 1 (record the error only). `patch/nlminb_error_record.diff` (src_record/): `check$nlminb_error`
  and `history_profile$nlminb_failed`, docs, tests. Local: affected tests pass; 8 fits `identical()` to 50e5889
  (L76 free fails naturally on the Mac; 2 forced). Merging into karst waits on Tao's word.
- Full test suite passes with the record build (114 tests, 971 expectations). Summary rerun 23552689 and its
  monitor cancelled after 3.7 h: with the fits unchanged, the shadow summaries decide nothing.
