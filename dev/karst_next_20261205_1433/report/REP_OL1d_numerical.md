# O-L1d numerical review | 15 December 2026

**Decision. Start the formal comparison after reporting these five steps.** The cache defect was corrected in the isolated study diagnostic. C2 exposed a real, correctly flagged optimizer failure in a sensitivity configuration. Its two returned fields have been traced to separate evaluations. The impact on relative fitness is small in this fixture, and no alternative procedure restored convergence. Keep every failure and the original optimizer. B-family alternative modes warrant attention during the registered study. No family has passed a scientific criterion at this stage.

## RED results

### 1. Repeated Hessian diagnostics

The [endpoint summary](../log/OL1d_20261215/modes_red.log) covers 50 fits and 2,000 inner starts. There were 48 code-0 fits, two code-1 fits, 1,983 finite search endpoints and 17 retained failures. The following counts are overlapping checks on the finite endpoints.

| Comparison of minimum eigenvalues | Absolute differences above 1e−7 |
|---|---:|
| Original vs fresh matrix using the original iteration | 38 |
| Fresh matrix with original iteration vs dense | 949 |
| Original vs dense | 984 |
| Fresh matrix with bracket refinement vs dense | 0 |

Maximum absolute error fell from 0.21761 to 1.999e−8. Reversing the evaluation order gave zero change. All 50 fit fingerprints, search coordinates, memberships, classes and stored relative fitness values were unchanged. There were 44 single, three minor, two comparable and one better classification. Counts differ across machines. The comparison above is within RED.

The same convergence helper occurs in the frozen D2 and package source. Calling it repeatedly on one changing tape can expose the factor cache, including optional convergence restarts. Restarts were off. Review of the ordinary D2b, D2c, D4b, D4c and E2 call paths found no repeated diagnostic search in those scoring paths. The separate D5 mode checker uses that search. Historical scores have not been rerun here. The 50-case checks give no basis to revise them and cannot certify every historical diagnostic. Use the detached version for the study's repeated mode diagnostics and retain the legacy comparison. The production package is unchanged.

### 2. C2 false convergence at order 16

RED job 25443906 ended with the review code 42. Its Hessian phase passed. The trace counted 2,484 callback executions, including repeats over the six histories and two seeds. There were 82 calls per order-16 history and 125 per order-24 history. All 48 nonfinite calls were at order 24. Replay from the recorded input on RED reproduced finite values, latent vectors and the nonfinite status. The worst scaled direct Laplace error on the finite calls was 4.76e−11. Reconciliation passed 122 of 128 assertions. The six failures are three dependent tests at order 16 under each of the two seeds. They remain failures.

| Order 16 event | Rebuilt objective | Minimum eigenvalue | Maximum absolute inner gradient |
|---|---:|---:|---:|
| Call 73 supplied the returned objective | 20.0198429271 | 0.00399541 | 1.276e−4 |
| Call 74, gradient at the scales of call 73 | 22.117427986 | 0.262720 | 6.92e−12 |
| Calls 81 and 82 supplied the returned scales, also the stored point | 22.1174279848 | 0.262720 | 8.28e−12 |

The [independent PORT replay](../log/D2d_ext_independent_red.md) explains the mismatch. On false convergence, PORT kept its objective slot at the earlier value and returned the final parameters separately. The two log-scale vectors differ by at most 6.395e−14. There is no single recorded call with both outputs. The unique bitwise scalar match is call 73. It fails the 1e−6 inner stationary-point check. The gradient call at those same scales resumed the inner solve from that state and ended within 1.27e−12 of the stored latent vector. This is evidence of an incomplete inner solve. It does not establish a second stationary point at call 73. The stored fit was never replaced.

Call 73 minus stored is −2.09758506 in the Laplace objective. The joint term changes by only +9.25e−8. The half log of the weakest eigenvalue contributes −2.092970 and all other eigenvalues together about −0.004615. The precision and fixed-coordinate checks support a curvature explanation. At order 24 the objective and recorded scales match, but curvature and projected gradient still fail. In both orders the original KARST diagnostics gave code 1.

Independent exact integer determinants with 256-bit final logarithms yielded 20.019842927125, 22.117427984820 and 17.882930184242 at the three relevant points. Maximum absolute change from quadrature at common coordinates was 7.51e−10 in the exact re-evaluation. Comparing the selected solutions at 16 and 24 instead, the maximum latent difference was 0.002926, beyond the 0.001 mode threshold. At order 16 only one stored scale direction retained both finite-difference neighbors within that threshold, with error below 1e−4. No direction did so at order 24. No claim of a verified outer derivative is made where the inner state switched.

### 3. Matched relative fitness and uncertainty

RED job 25443931 continued from the four site-local synthetic trace records after their checksums and prior failures were verified. It reproduced every on-site callback input and optimizer return exactly, including the mismatch. Independent playback of the RED order-24 stream on the Mac differed at a single internal input by one unit in the last place and reproduced the returned object. No cross-machine bitwise identity claim is needed.

| Input to the inner solve at 16 | Scales of call 73 | Returned scales |
|---|---:|---:|
| Warm start supplied to call 73 | 20.01984 | 20.01466 |
| Warm start supplied to the last call | 22.11743 | 22.11743 |

The crossed replay shows a dominant warm-start effect. The difference between the scale vectors also matters on the incomplete branch. The original joint-match requirement stays failed.

| Compared with stored order 16 | States | Fitness RMSE | Pair RMSE | Max fitness change | Max pair change | Spearman | Max movement in SD |
|---|---:|---:|---:|---:|---:|---:|---:|
| Objective call 73 | 12 | 0.00008575 | 0.00007329 | 0.00011432 | 0.00020112 | 1 | 0.00657 |
| Objective call 73, observed | 3 | 0.00008938 | 0.00014492 | 0.00009432 | 0.00018113 | 1 | 0.00657 |
| Stored order 24 | 12 | 0.00026592 | 0.00022454 | 0.00035396 | 0.00061659 | 1 | 0.01986 |
| Stored order 24, observed | 3 | 0.00027326 | 0.00044195 | 0.00029335 | 0.00055598 | 1 | 0.01986 |

The all-state comparison has 66 distinct pairs and the observed comparison has three. For call 73 vs stored, maximum model SD change was 0.00004473 and maximum calibrated SD change 0.00011880. For stored 24 vs stored 16 these were 0.00013879 and 0.00036868. Changes are small on this fixture and no state moved by 0.01 per day. SD is a descriptive scale for the size of a change. No confidence statement about a failed optimization is implied.

For example, stored relative fitness for 2.2.2, 3.2.2 and 2.1.2 was −0.009473, +0.009473 and −0.284860. At call 73 it was −0.009386, +0.009386 and −0.284954. The first two contrasts changed in opposite directions. A pure common shift would cancel from every contrast.

R-large is unavailable. The conditional bounds defined below are 0.0371 for call 73 vs stored and 0.1137 for the two stored orders. The latter exceeds the 0.10 gain criterion. The bound is conservative, and the actual recovery score remains unknown. Success of a family cannot be inferred from these checks.

### 4. Fixed starts and multistart

Both ensembles, 40 starts at each order, yielded zero code-0 fits and zero accepted candidates. All 80 attempts are retained. There were no missing records or execution errors. The smallest projected gradient was 8.286 against a 0.05 criterion. Relative to each stored fit, maximum all-state movements were 0.001780 and 0.001419 per day at 16 and 24 respectively, at most 0.095 calibrated SD. Observed ranks stayed unchanged. Across all states the minimum Spearman correlation was 0.979. No failed alternative was chosen for its lower objective.

The [native checks](../log/OL1d_20261215/native_port_red.log) recorded 79 false-convergence messages and one evaluation limit. All 80 failed the gradient test. Of these, 71 also failed curvature, one had a better inner mode and two failed objective reproduction. Those last two are order-16 starts 23 and 28, with absolute gaps 0.45330 and 0.53603 at stored minimum eigenvalues 0.49237 and 1.00382. These two gaps concern the optimization path. The fixed-start panel retained their returns and same-point checks but no full per-callback history for either start. Their precise callback origin is unverified. Fixed starts therefore do not reliably prevent a mismatch, even with healthy final curvature.

All 80 TMB evaluations matched fresh sparse factorization. Six disagreed with dense assembly beyond 1e−7, maximum 1.738e−6. Across **all** 80 comparisons against 128- and 224-bit reference values, three TMB and two dense results exceeded 1e−7. The maximum scaled TMB error was 9.57e−7 and the maximum scaled dense error 7.81e−7. The six cases in the union had minimum eigenvalue at most 6.43e−8. At minimum eigenvalue ≥0.002 the maximum scaled TMB error was 6.12e−13. Relative factor reconstruction residuals were below 6e−16 even in the failing set. Extremely poor conditioning amplifies small perturbations in the determinant. These direct failures stand. None supplied an accepted estimate.

See [matched results](../log/OL1d_20261215/portstats_red.log), [full precision summary](../log/OL1d_20261215/checkport_red.log) and [per-candidate values](../log/OL1d_20261215/checkport_red.tsv).

### Sensitivity to alternate solutions

The largest fitness differences in the mode diagnostics occurred in B. At fitted scales and an all-state frame, the alternative solutions changed the sparsely observed state 2.1.2 (counts 0 and 1). The last column is Spearman correlation across the three observed states. The hit counts describe a structured set of starts and are not estimated probabilities.

| Setting | Alternative hits out of 40 | Alternative minus stored objective | Stored relative fitness | Alternative | Observed rank correlation |
|---|---:|---:|---:|---:|---:|
| B1 ordinary | 2 | +7.970 | −0.39432 | −0.45621 | 1 |
| B1 B7b | 1 | +3.284 | −0.28898 | +0.00511 | 0.5 |
| B2 ordinary | 1 | +1.852 | −0.39364 | −0.10475 | 1 |
| B2 B7b | 1 | +1.747 | −0.28785 | +0.00699 | 0.5 |

B1 is primary. Both of its alternatives are outside the registered ΔL < 3 band for comparable solutions. B2 is a sensitivity analysis and has two comparable alternatives. The maximum observed shift for B2 B7b was 0.29484 per day, 1.078 calibrated SD. This is a material sensitivity of a rare state. Neither the repaired check nor any diagnostic alternative selected a different fitted landscape. Keep the registered primary fit, report alternate-mode frequencies and examine rare-state sensitivity in the formal mode panel. Do not choose a fit by how it scores.

C2 at order 16 also has three inner starts with a lower diagnostic objective (ΔL −2.414) than the stored solution. At order 24, 27 starts give the alternative at ΔL +4.234. A flat shoulder can satisfy finite search tolerances without a distinct exact stationary point. The largest observed shift across those two alternative comparisons was 0.000295 per day. These are separate from call 73 and from the 80 fixed-start outer optimizations.

### 5. Independent decision

The separate reviewer reproduced the 808 RED pair-comparison rows to within 5.7e−14. An independent expected-information calculation used adaptive integration, a dense inverse and explicit covariance projection to reproduce model and calibrated SD across the 28 recorded point sets and 80 fixed attempts to within 1.19e−12. Both the reviewer and coordinator judge the findings non-blocking for starting the registered comparison. The original computational failures and 42 exits remain visible.

The trigger for pausing was an unexplained mismatch. The original callback history now establishes both returned fields independently. The optimizer explicitly rejected the solution, the direct numerical checks at its actual points pass, and the larger arithmetic discrepancies are confined to additional rejected and ill-conditioned alternatives. No primary result, estimator, quadrature rule, cutoff, exclusion or scoring rule changed. This is sufficient to start the formal comparison under the original safeguards. It does not justify using code 1 as evidence of convergence.

The first formal release is the independently [reviewed D2 plan and preflight](../log/D2d_R1_audit_rev1.md). Verify historical IDs and inputs, freeze the manifest and check matched-build identities before fitting the 12-ID pilot. The pilot measures health and cost. No tuning against scores. Report convergence, rare states and alternative-mode results by family. Reopen review if a mismatch affects an accepted fit or if a registered stop or evidence of systematic failure appears.

## What was tested

The [approved extension](../design/D1d_numerical_extension.md) uses the isolated R1 builds and the [same synthetic counts](../R/tests/ol1d_validation/toy.R) throughout. The counts at days 0 and 11 are (55, 45, 0) and (45, 55, 1) for 2.2.2, 3.2.2 and 2.1.2. There are 12 modelled states, three observed states and two major states tied on total counts. The primary C prior has τ = 0.05. The anomalous case uses sensitivity C2, τ = 0.10, only the tied reference designated and B7b. The two quadrature orders use 16 or 24 nodes per panel. The two frozen seeds are 1282968436 and 177696886. Repeated seeds and candidate histories control reproducibility. They do not provide independent estimates of the frequency of failures.

1. The [study diagnostic](../R/kn_d2d_modes_fresh.R) copies the numeric slots of each sparse Hessian and starts with no cached factors. A factor stored for the preceding values of a matrix is invalid when TMB changes those values. A separate issue occurs when the original inverse iteration stops early in a tight eigenvalue cluster. Test the Rayleigh upper estimate by Cholesky on a freshly shifted matrix and bracket by bisection as needed. Check all endpoints against dense eigenvalues, reversed order and an indefinite control. Keep all starts and failed searches. No change to the optimizer or its convergence criteria.
2. The [callback recorder](../R/tests/ol1d_ext/trace_calls.R) does no extra evaluation on the live tape. It records calls to the actual optimizer, the current best state, the input to the next inner solve and exact output. Match objective AND scales exactly. Verify six histories, an uninstrumented fit and warnings. Replay on new tapes from the recorded input. An unsuccessful return cannot identify a new endpoint. Rebuild the joint objective J, derivatives and random-effect Hessian H at identical coordinates. For 33 random coordinates the negative Laplace objective is J + log(det H)/2 − 33 log(2π)/2.
3. The [comparison](../R/tests/ol1d_ext/relative_lib.R) uses the original fitness transformation, matched state labels and the original count-weighted major reference, with weights 0.5 and 0.5. It verifies the conditional model SD by covariance projection and reports the calibrated SD separately. Pairwise RMSE uses the difference of two solutions' predicted contrasts across all unordered pairs. The comparison is in inverse days. It tests stability of relative fitness and removes any common shift. It does not measure accuracy against a generator or forecast performance.
4. For C2 history 11, the [fixed-start checks](../R/tests/ol1d_ext/compare.R) use 40 independent outer searches per order, including a stored start, an initial start and 38 further starts. Each objective call in a search starts from the same assigned latent vector. The registered optimization uses warm starts. Use the same data, search box and convergence rules. The 40 inner starts in step 1 hold the scales fixed and answer a different question.
5. [High precision](../log/OL1d_20261215/checkall.R) re-evaluates the determinant by symmetric elimination at 128 and 224 bits. Its input is the exact binary64 matrix and joint objective at each recorded point. This isolates the effect of factorization and accumulation. It cannot restore precision already lost in the entries of H or J. Direct error is |value − reference| / max(1, |reference|). The 1e−7 check remains separate from the optimizer's absolute 0.001 objective check, the 0.001 latent-mode distance and the 0.01 fitness displacement flag.

D1 R-large requires true generating fitness at both ends of at least five qualifying steps. These hand-constructed counts have no such truth. Conditional on an identical in-domain qualifying set, the change in the recovery slope is bounded by the RMS of the five largest absolute changes in predicted one-copy contrasts with an observed end divided by 0.005. This follows from Cauchy–Schwarz and the minimum true step in [D1 §3](../design/D1_MEASURES.md). No bound is asserted for unseen nodes or changing edge sets. Neither a fitted solution nor a bound serves as the true score.

### Local control on the Mac

The isolated build digest starts with `dae5498b`. The underlying DLL starts with `aa39deb0`. Both the Mac and RED runners used the same [11-file release](../log/OL1d_20261215/ext02_add.sha256), digest `0226805c`. All 159 local entries passed verification against [the text manifest](../log/OL1d_20261215/extension.NyBmVoAU/evidence.sha256) and its nested binary manifest. Use the verified text digest `f76eebb2`. The short prefix in the audit narrative is a transcription discrepancy. Re-running the two checks yielded exactly the auditor's 159-line [check log](../log/OL1d_20261215/audit/rev1/local_hash.log).

* 1,984 of 2,000 inner searches were finite. 64 minimum eigenvalues moved by over 1e−7 when the cached factors were removed. A further comparison of the detached original iteration with the dense result found 949 differences above 1e−7, largely in clusters. Those two counts can overlap. The largest legacy absolute error was 0.21761. After refinement the maximum was 1.9993e−8, with exact order reversal. Class counts were 44 single, four minor and two comparable. No fit or classification changed.
* All 128 trace checks passed. There were 2,916 optimizer callbacks across six histories per fit, two orders and two seeds. 180 calls were nonfinite, including repeated histories. Every replay reproduced the return status. The largest normalized same-point objective discrepancy was 8.73e−11. Both selected fits returned code 1. Their optimizer and stored latent points coincided at each order. Comparing stored 16 with 24, the maximum movement across all 12 states was 2.50e−8 per day. The pairwise RMSE was 1.59e−8 per day and Spearman correlation was 1.
* No independent fixed-start optimization passed the native checks. Six of 80 sparse versus dense objectives differed beyond tolerance. A separate check of all 80 against 128- and 224-bit arithmetic found six TMB results over tolerance. The union has seven points. At order 16 start 29 both binary64 calculations were off despite their mutual agreement. Start 3 showed the reverse pattern. All six TMB discrepancies had minimum eigenvalue below 2.3e−8 and all six were rejected natively. The largest scaled TMB error was 3.63e−6. The largest scaled dense error was 5.61e−6. At the original stored and optimizer points the largest scaled difference between dense and high precision was 7.60e−11. The shell diagnostic retained exit 42.
* [Local matched differences](../log/OL1d_20261215/quickread_mac.log), [trace attribution](../log/OL1d_20261215/attribution_mac2.log) and [precision results](../log/OL1d_20261215/checkall_mac.log) are supplementary controls. The release decision also requires reproduction of the original RED discrepancy on RED.

## Reproduction and audit trail

The study R1 library on RED starts with `8601093a`. The release checks verify the actual library, pinned inputs, manifests and image. Public package code was read only. All 31 files in the [initial source manifest](../log/OL1d_20261215/production.sha256) were verified after the checks. Nothing was installed into the public library.

| RED job | Task | Slurm state | Elapsed | CPU seconds | Peak RSS in K | Evidence |
|---|---|---|---:|---:|---:|---|
| 25443906 | Repeated diagnostics and callback trace | FAILED 42:0 | 242 s | 190.953 | 475080 | [56 text entries](../results_hpc/ol1d/ol1d_20261214/extension/log/OL1d_20261215/extension.AczkwBsO/evidence.sha256) |
| 25443931 | PORT replay, matched comparisons and fixed starts | FAILED 42:0 | 56 s | 54.574 | 356452 | [93 text entries](../results_hpc/ol1d/ol1d_20261214/port/log/OL1d_20261215/extension.rzD8DnR5/evidence.sha256) |

Each used one CPU, xxlarge, 8 GiB and a one-hour limit. The two 42 exits are intentional review stops, not infrastructure failures. They preserve the original unsuccessful comparisons. The second job used eight previously hashed synthetic in-memory record sets saved on RED. All 16 original binary digests were verified on site. No binary records were transferred. The second job created no binaries. The empty binary manifest emitted a checksum utility warning, verified separately against the inventory.

* [Study-only implementation and scope](../log/D2d_extension.md), [trace verification](../log/D2d_trace.md), [first review findings](../log/D2d_ext_audit.md) and [revised release review](../log/D2d_ext_audit_rev1.md).
* [Continuation procedure](../log/D2d_port.md), [continuation review](../log/D2d_port_audit.md), [RED trace receipt](../log/D2d_ext_RED.md) and [RED continuation receipt](../log/D2d_port_RED.md).
* Independent reviews of [the Mac](../log/D2d_ext_independent.md), [the RED trace](../log/D2d_ext_independent_red.md) and [the RED continuation](../log/D2d_port_independent.md). Independent R checks use exact integer elimination on the dyadic inputs as a second reference for high precision.
* [Earlier handoff and prior failures](../HANDOFF_20261215_0026_OL1d_codex.md) and [execution log](../log/MAIN.md). The original scoring plan and criteria remain in [D1d](../design/D1d_OL1D.md).
