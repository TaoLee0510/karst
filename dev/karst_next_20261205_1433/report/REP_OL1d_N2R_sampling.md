# O-L1d-N2R | P0-R2 dense synthetic sampling

**Hold.** No fixed arm passed all ten original conditional comparisons. On the randomized sequence, M2-A with conditional CDFs where available passed eight of ten original targets and both added targets. The weak Gaussian and 1.1 overlap case remain unresolved for this combination. There is no empirical clearance. See the [error report](REP_OL1d_N2R_error.md) for the two-step decisions and the independent discovery failure.

## Reproduction and scope

Implementation and scoring used gpt-6.3-astra high. The single authorized [sample_v1 run](../log/N2R_20261215/sample_v1/run.log) charged the entire combined R2/R4 calculation to R2. The [ledger](../log/N2R_20261215/cpu.tsv) records 4.820037 + 0.275657 CPU seconds for the scans and 47.748182 CPU seconds for R, 48.513 seconds elapsed for R and 564,084,736 bytes peak RSS. R 4.4.2, digest 0.6.37, Mersenne-Twister, Inversion, Rejection. Both scans passed. No worker, record or site access. Executed from the study directory as follows.

```
python3 log/N2R_20261215/run.py R2 sample_v1 R/tests/kn_n2r_sampling.R R/kn_n2r_sampling.R R/kn_n2r_error.R
```

Use a fresh tag for an authorized repeat. [Manifest](../log/N2R_20261215/sample_v1/code.sha256) pins the [entry](../R/tests/kn_n2r_sampling.R), [sampling kernel](../R/kn_n2r_sampling.R), [scoring kernel](../R/kn_n2r_error.R) and original N2 dependencies. The entry and library share a basename, so use the distinct source paths in this manifest. The runner also has a separately preserved entry.R. START, PROFILE, FROZEN, PILOT and DRAW give starts, brackets, proposals, seeds and SHA-256 replay checks. Every draw enters the log sum and the ordered pooled CDF. No truncation, weight cap, resampling or nonfinite replacement. Draw vectors and log weights are reproducible from the archived source and seeds, with full-object digests in the log. They were retained in memory through scoring and are not stored as separate raw files.

The 12 cases are T1 Gaussian, T2 symmetric, T3 asymmetric, T4 overlaps 0.9 and 1.1, T5 quartic and weak Gaussian, T6 three original conditional profiles, T7 rotated quartic and T8 hidden mode. This run did not re-estimate the T6 outer integral. Both bivariate cases include the two coordinates and their difference. The Gaussian variance of the difference is 1.8. T7 has variances 0.88335216, 0.79262606 and 1.98703913, and upper endpoints 1.83631742, 1.71655933 and 2.76279692. Independent positive quadrature at 192 and 256 nodes on [−6,6] agrees with the adaptive marginal checks on [−8,8]. Scalar quartic mass and endpoints were repeated with cutoff 16. These are double-precision checks. Separate high-precision verification is outside this run.

## Proposals and tests

At each qualified mode use the Hessian eigenbasis, weakest direction first. Search A/B uses the four original fixed starts, 36 standard Gaussian starts and 40 fresh alternating unit/triple Gaussian starts from separate keys per bank. The T8 common bank also includes an independently seeded wider search. Symmetric and overlap11 each rejected two zero starts in 160 attempts. Every other union had zero failed starts. M1 weak mass is one for quartic, rotated and weak, with no strong-only fallback. Other unions had zero weak mass. Every arm uses the same normalized soft partition from that union. Equal-prior allocation and overlap are also logged. For example the asymmetric soft masses are 0.80008004 and 0.19991996 from separate integration, distinct from the generating probabilities 0.8 and 0.2.

* M2-0 uses 0.8 times Laplace mass plus 0.2/K per mode and a 90% normal, 10% Student t7 scale mixture. Validation uses equal mode weights, 75% normal and 25% t5. Both use the complete normalized density over all terms. The original N2 density was checked at displaced points, along with numerical normalization for every scalar proposal.
* M2-A replaces only widths with Hessian eigenvalue below 0.002. For both signs and each rise 0.5, 2 and 4.5, double the upper radius from 0.125 until bracketed. Use the median radius divided by the corresponding square root of twice the rise, taken over all six ratios. Both quartics gave radii 1.189207, 1.681793 and 2.059767. The weak Gaussian gave 3162.278, 6324.555 and 9486.833. All brackets succeeded. Eigenaxis profiling does not exclude an oblique ridge or an unseen mode.
* M2-B splits the normal part into scale multipliers 0.7, 1 and 1.7 with proportions 0.2, 0.6 and 0.2. Tail scale is doubled. M2-C separately pilots each estimator with 2,048 IID B draws per case. For component ESS above 50, fit a soft weighted RMS about its mode in each eigenaxis, limiting the pilot scale ratio to [0.5,2]. Preserve defensive tails and freeze before all estimation streams. No reference value selects a proposal, start or scale.

First-coordinate uniforms identify a component by its actual probability interval, then rescale within it to sample its normal or t quantile. In two dimensions, for standardized first coordinate y and Student degrees ν, the second has a t with ν+1 degrees scaled by sqrt((ν+y²)/(ν+1)). This preserves the elliptical density. For the single-mode T1 and T7, the second eigenaxis is exactly conditional Gaussian. Q1 divides the joint evaluated at its conditional mean by the conditional density there and uses the full first-coordinate marginal proposal. It restores the Gaussian projection for every contrast before CDF inversion. The Student marginal retains ν. No other fixture in this run has a remaining coordinate to integrate conditionally.

## Joint pass counts

Each cell gives original passes out of ten followed by passes out of twelve including T7/T8. Q1 where available is a uniform reporting convention for both bivariate cases. All scalar cases retain Q2 in those columns. No casewise choice of the best arm.

| Proposal | IID Q0 | Stratified Q2 | Randomized Q2 | Stratified Q1 where available | Randomized Q1 where available |
|---|---:|---:|---:|---:|---:|
| M2-0 | 0 / 0 | 6 / 6 | 7 / 8 | 7 / 7 | 8 / 9 |
| M2-A | 0 / 0 | 6 / 7 | 7 / 8 | 7 / 8 | 8 / 10 |
| M2-B | 0 / 0 | 5 / 5 | 6 / 6 | 6 / 6 | 7 / 7 |
| M2-C | 0 / 0 | 5 / 5 | 7 / 8 | 6 / 6 | 8 / 9 |

The IID conditional variant also cleared zero. All four randomized proposals passed Gaussian with Q1. Only A passed rotated with Q1. Original failures for the randomized conditional convention were quartic and weak under M2-0, overlap11 and weak under A and C, and asymmetric, overlap11 and weak under B. M2-0 and A are identical densities on overlap11 and have independent randomizations, so that difference cannot be attributed to profiling.

For quartic, randomized primary stream 1 at 16,384 improved from ESS 5.67 and maximum weight 0.20943 under M2-0 to ESS 15,494.56 and maximum weight 0.0000831 under A. The M1 log mass was 9.97124 against reference 1.93470. In the same A stream M2 returned 1.93470068. This is a geometry correction with actual energy evaluations. A genuine broad Gaussian remains broad under this rule.

Illustrative measured M2-A randomized CPU seconds for generation and full evaluation were 0.066 and 0.129 for quartic, 0.097 and 0.169 for hidden, 0.127 and 1.012 for Gaussian and 0.141 and 1.055 for rotated. Each total includes the generation time, digest checks, summaries and diagnostics. Bivariate totals include both interval methods. Bank creation, freezing, pilot and independent reference work are in the overall process cost. Dense prices do not establish sparse R1 cost or a routine speedup.
