# N10 | Sparse B1 results

[Plan](../PLAN_OL1d_N10.md) · [Prospective choices](../log/N10_20261216/protocol.md) · [Eight-arm results](../log/N10_20261216/final/sparse.tsv) · [Independent AIS](../log/N10_20261216/final/ais.tsv) · [Figure](REP_OL1d_N10_precision.svg)

## Scope and precision

All results are artificial. Four outer streams per cell hold N total particles each, including both internal populations. Eight arms, six settings and three doses give 144 scored cells, alongside 18 archived AIS cells. All 18 baseline replays reproduced N8-6 state hashes and evidence before refactorization. The reconstruction also checked particle identity, assignment, weights and original stream endpoints against N9 arm 1. New arms use independent seeds. Cross-arm differences are descriptive. Only the alternative regional weights reuse the exact same draws within an arm.

The table shows the maximum pairwise range across the four streams at 4,096 particles. Component ESS and tail ESS are minima. The founder column gives the largest share held by one original ancestor in any monitored tail. Endpoint units are per day. A3 preserves 75% of the N8-6 allocation before rounding and directs the balance by pilot risk. B4 imposes an adaptive 70–90% remainder floor. C3 adds blocked moves and corrected bank proposals. The independent search called C in R3-D is a separate diagnostic.

| States | Arm | Total log Z | Regional log Z | Endpoint | Component ESS | Tail ESS | Top founder |
|---|---|---:|---:|---:|---:|---:|---:|
| 12 | N8-6 | .06767 | .54662 | .01823 | 42.30 | 42.48 | 14.59% |
| 12 | A | .03771 | .61444 | .03432 | 38.64 | 34.81 | 24.00% |
| 12 | B | .07563 | 1.41531 | .03576 | 12.12 | 28.60 | 63.52% |
| 12 | C | .11222 | .52924 | .03208 | 58.86 | 27.59 | 32.59% |
| 12 | A+B+C | .10795 | .57410 | .08372 | 20.38 | 32.30 | 83.58% |
| 32 | N8-6 | .07117 | .44813 | .01117 | 17.79 | 46.14 | 14.71% |
| 32 | A | .04576 | .21032 | .02787 | 28.17 | 35.78 | 31.41% |
| 32 | B | .10175 | .49404 | .02897 | 17.42 | 31.26 | 34.97% |
| 32 | C | .04867 | .44384 | .02667 | 19.08 | 44.09 | 17.72% |
| 32 | A+B+C | .05854 | .35959 | .01911 | 16.88 | 35.15 | 22.26% |
| Limit | | .005 | .01 | .01 | ≥50 | ≥50 | ≤25% |

The smallest maximum endpoint range among all **48** cells was .011174. The smallest total log evidence range was .008469. Both exceed their limits. In the 16 joint cells, 10 met the mean fitness spread limit and none met the sign probability spread limit. Across all six settings, 36/48 met the mean limit and 1/48 met the sign limit. No known exact sparse posterior is available. Ranges test reproducibility. Agreement with one AIS estimate cannot establish accuracy.

## Tail ancestry and resources

[Allocation risks](../log/N10_20261216/final/risk.tsv) · [Independent pilots](../log/N10_20261216/final/screen.tsv) · [Per-tail reconstruction](../log/N10_20261216/final/anatomy.tsv) · [Arm-level checks](../log/N10_20261216/final/details.tsv)

Four additional 512-particle pilots per case supplied the risk and label screens. At N=1,024 the 32-state A3 pilot passed 19 of 24 tail ancestry checks with two populations and 17 with four. The 12-state counts were both 16. The prospective two-population candidate retained larger populations. Pilot ranking varied between settings. Each arm below contributes 144 tails and 24 streams at N=4,096. The tail count requires founder ESS ≥10, largest founder share ≤.25 and largest path share ≤.75. The stream count requires all six tails to pass. Component and tail columns count streams clearing the indicated separate ESS tests.

| Arm | Tails /144 | Streams /24 | Component ≥50 /24 | Tail ≥50 /24 | Material losses /36 | Weak declines >20% | Gains to ≥50 |
|---|---:|---:|---:|---:|---:|---:|---:|
| 0 N8-6 | 132 | 16 | 7 | 8 | 0 | 0 | 0 |
| 1 A | 139 | 19 | 8 | 9 | 2 | 19 | 3 |
| 2 B | 130 | 16 | 3 | 3 | 9 | 18 | 0 |
| 3 C | 135 | 17 | 9 | 9 | 2 | 19 | 0 |
| 4 A+B | 138 | 18 | 2 | 7 | 12 | 14 | 0 |
| 5 A+C | 131 | 13 | 7 | 7 | 1 | 18 | 4 |
| 6 B+C | 132 | 14 | 4 | 3 | 9 | 18 | 0 |
| 7 A+B+C | 126 | 16 | 3 | 4 | 10 | 9 | 0 |

For the 12-state joint A+B+C arm, stream 1, site 5 lower tail, parent 13, founder 1554 had 79 descendants and 4.73% of total posterior weight. It accounted for 83.58% of the lower tail. Particle ESS 47.13 fell to founder ESS 1.42 when descendants were grouped. The most concentrated tail overall was fixed2, 32 states, B only, stream 1, site 1 lower tail. Founder 2792 had 50 descendants and 99.20% of that tail, with founder ESS 1.016. These cases remained in the scores.

Sparse path rank groups a single run across child strata. The disjoint child × rank diagnostic also appears in the reconstruction with its own ESS and share, alongside region, particle and founder diagnostics. Path rank passed 1,118/1,152 tails, child × rank passed 1,140/1,152. Grouping children by path can only increase the maximum share. Dense comparisons use disjoint populations. The evidence and endpoint failures apply independently of this distinction.

## Protection of rare assignments

[Individual codes](../log/N10_20261216/final/codes.tsv) · [By split status](../log/N10_20261216/final/by_assignment.tsv) · [Pilot and material definitions](../log/N10_20261216/final/loss.tsv) · [Sites 5 and 27](../log/N10_20261216/final/probes.tsv)

Material status is the union of a ≥1% probability in the pooled result or any stream on the arm or its baseline. Compare minimum conditional assignment ESS across four streams, retaining codes that fell below 1%. Separate files include pilot and tail flags, individual stream-index losses and weak declines. The stream-index comparison uses independent paths. All 4,096 assignments are tracked for 12 states. At 32 states the monitored list and count-based residual groups cannot certify every unobserved assignment.

Across four arms using B4, 72 of 72 formerly adequate, never separated material code comparisons retained ESS ≥50, yet 56 of 307 weaker comparisons in that remainder declined by more than 20%. Of the 48 formerly adequate comparisons split in at least one region, **40 fell below 50** (28/36 split everywhere and 12/12 split in some regions). The 24 singleton comparisons stayed adequate. The denominators count repeated arm × case × code observations. Codes were deliberately selected for risk, so the split and remainder groups differ in baseline difficulty.

The single-broad-site code for site 5 in 12 states fell from 98.90 to 22.89 under B and 28.22 under A+B+C. In 32 states the same code rose from 17.79 to 31.55 and 40.59 respectively. The unsplit site 27 code went from 35.44 to 35.54 and 24.51. All three 32-state estimates for each code were below 50. A high floor can leave too few independent draws for each explicit child. The 70%, 85%, adaptive and defensive alternatives are fully recorded in the independent pilot, including both 75/25 and 50/50 linear-integral combinations.

## Mixing and matched substitutions

[Extra moves](../log/N10_20261216/final/blocks.tsv) · [Attribution](../log/N10_20261216/final/attribution.tsv) · [Reweighting](../log/N10_20261216/final/reweight.tsv) · [Evidence study](REP_OL1d_N10_evidence.md)

At N=4,096 the added linked proposals changed labels 97,703 times in 3,145,728 attempts. Additional bank proposals changed labels 6,096 times in 3,145,728 attempts. Local shared and scale updates changed sign indicators in 67,195 and 47,258 attempts respectively. These counts are dependent transitions. The separate temperature study found zero qualifying material records at this dose.

In the 12-state joint A+B+C comparison, isolating regional masses, conditional split probabilities and within-child distributions gave maximum endpoint ranges of .00704, .00445 and .08791/day, respectively. For 32 states the corresponding ranges were .00133, .00239 and .01877. A fourth interaction term is recorded. These are separate nonlinear counterfactual ranges and cannot be added.

The unqualified refined estimates were substituted on matched draws for a sensitivity analysis only. All 576 streams and eight checkpoints reproduced their replacement regional log normalizers within 1.8e−15 and conditional particle weights within 1.2e−16. At N=4,096 the largest change in total log Z over the checkpoints was .12811, the largest material regional log Z change 1.34837 and the largest probability change .06601. The largest monitored endpoint displacement was .00896/day. Changing masses alone does not resolve the observed spread within regions.

## Cost

[Equal-price comparisons](../log/N10_20261216/final/matched.tsv) · [CPU accounting](REP_OL1d_N10_budget.md)

The measured baseline price through 4,096 allowed every alternative through 1,024 only. The 42 alternatives cost 1.032–1.303 times the corresponding baseline at equal N. No alternative qualified at the baseline price. The price comparison uses observed doses only, includes cumulative draws and scoring, and charges additional pilots to new arms. The shared CDF pass includes paired columns and their preparation on all arms. Its small overhead remains in measured prices. Independent temperature generation, finer integration and independent rechecks are separately budgeted. Timing is specific to this machine.
