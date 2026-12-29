# O-L1d-N3 | Dense restart development controls

**R3-D covered all 34 regular case-locations by 40 starts per bank.** The original search missed five at 80. Two further locations were singular and remain unresolved for Gaussian initialization. This is a conditional mode search on artificial scalar objectives. There is no empirical restart validation.

## Frozen test and scope

gpt-6.3-astra high implementation. The guarded [denseRestart1 run](../log/N3_20261215/denseRestart1/run.log) used [these sources](../log/N3_20261215/denseRestart1/code.sha256) and [this invocation](../log/N3_20261215/denseRestart1/invocation.txt). It used 83.902798 CPU seconds and 84.314 elapsed seconds for R, 173,555,712 bytes peak RSS and 4.696728 + 0.266676 CPU seconds for the scans. This includes repeated prefix scoring, transport and references. Reserved settings were excluded.

Three settings each of T11 through T14 were tested at z = −0.75, 0 and 0.75. All searches were one-dimensional, including T14 after exact conditional elimination. Only one coordinate and one eigenvector were available, so block and whole-vector normalizations coincide. No evidence for 2, 4, 8 or 16 distinct search directions follows from this toy test. A and B supply the search. Challenge bank C has a distinct seed and contributes no proposal information. Fixed starts coincide. Some radial banks have identical support, even with independent randomization.

The [restart implementation](../R/kn_n3_restart.R) derives each seed from the N3 dense key, case, scale, rule, bank and purpose. START records the actual inputs. Exact repeated positions within a bank share evaluations. R3-0 retains four deterministic starts (−3, 3, 0 and 0.5), then 36 standard Gaussian starts and 40 alternating unit/triple Gaussian starts. R3-A uses random signs at cyclic standardized radii 0.5, 1, 2, 4, 8 and 16. R3-B traverses both signs on the sole axis. Local width is inverse square-root curvature after central replay when available. R3-C uses independent standard Gaussian model innovations. The artificial conditional mixtures do not provide a separate proper prior over component locations. No component label or generating location is used. R3-D starts with four original inputs, four moderate radii, eight signed axial positions, then completes the axial sweep and adds radial, broad and innovation starts. Prefixes are nested.

Every retained candidate undergoes N2 optimization and self-return with the observed Hessian. The same-scale checks compare both Hessian distances, position, objective and half log determinant. PATH records segment barriers and midpoint destinations for distinct nearby modes. TRACK uses forward and reverse refits at adjacent locations. An unresolved midpoint or a singular transition supplies no automatic branch correspondence. T13 at a=2 illustrates the split. From −0.75 to 0 the old central solution does not return as a qualified peak and both new peaks map back to the original solution. From 0 to 0.75 the two branches return mutually. The barrier at 0 is 1.30719 with squared distance 15.89226.

## Coverage results

Each cell counts locations where the union of A and B covered every independently verified conditional mode. The denominator is 34 at every dose. Excluded separately are T13 with a=1 at z=0 and a=4 at z=−0.75. At those two points the central Hessian is mathematically zero. Floating-point positive curvatures near the peak produced apparent replay candidates with different determinants. All singular rows were explicitly scored unavailable by the independent transition check, irrespective of the nominal optimizer failure count. Any transport involving these singular rows is unresolved.

| Search | 4 | 8 | 16 | 40 | 80 | A / B / C separately at 80 | A+B+C at 80 |
|---|---:|---:|---:|---:|---:|---|---:|
| R3-0 | 25 | 25 | 25 | 25 | 29 | 27 / 28 / 30 | 31 |
| R3-A | 27 | 34 | 34 | 34 | 34 | 34 / 34 / 34 | 34 |
| R3-B | 25 | 27 | 34 | 34 | 34 | 34 / 34 / 34 | 34 |
| R3-C | 25 | 25 | 25 | 25 | 25 | 25 / 25 / 25 | 25 |
| R3-D | 25 | 27 | 27 | 34 | 34 | 34 / 34 / 34 | 34 |

These results score independent stationary roots against the replayed banks. For T12 the roots are bracketed using derivative sign changes. Conditional soft masses are independently integrated with the observed-H Gaussian partition over split x intervals. The 1% generating component counts even if its soft allocation rounds differently. For T13 the stationary equation is solved independently, retaining a joined branch below the transition and separate left and right branches above it. Known misses through known misses plus unresolved locations are [5,7] for the original A+B search at 80, [9,11] for the innovation-only rule, and [0,2] for A, B and D. These are counts within 36 artificial locations.

## Consequences of missing a peak

Only R3-0 gained modes exclusively from challenge C. At 80 starts the two recovered T12 locations had b=9 and p=0.03. At z=−0.75 and 0.75 the recovered common soft mass was 0.03 each. Restoring it shifted the covered mean by 0.2475 and 0.2925, positive probability by 0.015 in both cases, and upper endpoint by 5.70958 and 7.20958. These exceed the permitted movements. C still missed the same case at z=0 and both off-centre 1% cases. Thus challenge agreement leaves residual risk.

A separate 80-copy zero-start omission at z=0 kept the full target for scoring. The table gives full minus covered soft-partition summaries. The covered law conditions on the retained partition and renormalizes it. A proposal with a missing centre can still draw from the omitted region.

| T12 generating p | Missing soft mass | Mean | Positive probability | Lower endpoint | Upper endpoint |
|---:|---:|---:|---:|---:|---:|
| 0.10 | 0.100000000378 | 0.6000 | 0.050 | 0.04546 | 4.44473 |
| 0.03 | 0.030000000000 | 0.2700 | 0.015 | 0.01306 | 6.45958 |
| 0.01 | 0.010000000000 | 0.1200 | 0.005 | 0.00430 | 0.20614 |

For independently established missing mass δ, covered CDF F gives envelopes (1−δ)F and (1−δ)F+δ. The lower quantile bound inverts the upper envelope and the upper bound inverts the lower envelope. Missing mass of 3% or 10% permits an unbounded upper 97.5% endpoint from the covered law alone. With unknown missing mass retain probability bounds [0,1] and no finite generic endpoint or mean guarantee. Scalar ranks are undefined. These results cannot establish the cost or coverage of high-dimensional restarts.
