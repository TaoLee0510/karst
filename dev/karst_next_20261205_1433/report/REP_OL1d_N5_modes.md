# O-L1d-N5 | Can the chain switch between broad and narrow B1 residuals?

**The moves change physical residuals in both directions. The evidence and mode masses remain unreliable.** The most important diagnostic is when movement occurs. At the four fixed scale settings below, 21,069 of 21,120 physical pattern changes occurred at the last temperature. They can improve terminal samples but cannot change already accumulated normalization increments.

## What constitutes movement

The B1 mixture remains .95 N(0,σ₄²) + .05 N(0,σ₄² + .35²). A physical pattern records which residuals have conditional broad responsibility above .5. Auxiliary Bernoulli draws help form reversible moves. An auxiliary label can change at fixed physical coordinates, as happened 2,187 times in 10,240 label-only A checks with zero pattern changes. The hard pattern is a diagnostic, distinct from posterior allocation probability and soft local-mode responsibility.

The [proposal implementation](../R/kn_n5_moves.R) uses two local Gaussian updates on the broad branch, five-point normal-expectation quadrature, a proposal probability floor and a .05 defensive density. Single B and related **two**-state C proposals include a Metropolis correction using the full target and recomputed reverse density where required. D transports between two frozen A/B charts with its Jacobian and label correction. A symmetric numerical veto on D retains the current state, with all attempts charged. See [failure review](../log/N5_20261216/numerical_review.md) and [independent verification](../log/N5_20261216/num_review.md). The construction uses no challenge C modes. The C in the move list is a pair update, independent of the C in the search protocol.

The [bridge](../R/kn_n5_bridge.R) forces .25, .50, .75, .90 and 1, including when no resampling occurs. Arm 2 uses two B attempts per checkpoint. Arm 4 and fixed-schedule AIS arm 5 use B, B, C, D. Arm 3 shares arm 2 draws. At each checkpoint we count exits and returns to the initial physical pattern within that checkpoint. No lineage-wide round-trip claim is made.

## Fixed scales at N = 4,096

The [fixed runs](../log/N5_20261216/fixed2/run.log) use the [same four N4 triplets](REP_OL1d_N4_modes.md), each with four independent streams per method. A/B with continuation is frozen before challenging with C. The disjoint extra set comprises the distinct union centers absent from the construction bank. After depth restoration, each draw has soft responsibilities under local quadratic kernels, weighted by the same local scores as N4. C-only is the sum over the extra set. Equal-center sensitivity and removal of the C-only responsibility use the same draws. All ranges cover eight streams per row.

| States, location | log σ₄ | Bank → union | C-only mass | Equal-center mass | Centers ≥1% | Min component ESS range | Weight and component passes |
|---|---:|---:|---:|---:|---:|---:|---:|
| 12, 2 | −9.19616 | 19 → 26 | 3.40–4.42% | 3.64–4.65% | 3–8 | 5.74–41.67 | 0/8 |
| 12, 3 | −8.64479 | 32 → 38 | 3.38–4.04% | 3.81–4.42% | 3–8 | 6.04–41.32 | 0/8 |
| 32, 2 | −9.20824 | 29 → 43 | 5.32–6.16% | 5.66–6.31% | 4–5 | 5.80–45.96 | 0/8 |
| 32, 3 | −9.08963 | 37 → 52 | 4.29–6.16% | 4.59–6.54% | 2–4 | 3.77–52.61 | 1/8 |

In [N4](../log/N4_20261216/final/fixed.tsv), one center exceeded the threshold in each run, 19/32 passed the weight and component checks and C-only mass was .0131%–.1895%. N5 reveals support missed or underestimated by the previous approach. The two samplers, paths and seeds differ. Neither is a reference value for the other. The new estimates fail the 1% challenge in 32/32 runs even with equal centers. Detecting more centers makes the component ESS requirement more demanding.

In [N5](../log/N5_20261216/final/fixed.tsv), discarding the extra responsibility and renormalizing moved the observed-state means by at most .00127/day, the endpoints by .00948/day and the sign probability by .00392. These changes are below the absolute thresholds **on these draws**. Small observed shifts do not certify completeness. The entire union may miss other modes. These conditional results cannot be averaged over four selected triplets to infer a joint posterior mass.

| Move | Attempts | Accepted | Pattern changes | Multiple residuals | Narrow → broad bits | Broad → narrow bits | Before t=1 |
|---|---:|---:|---:|---:|---:|---:|---:|
| B | 1,310,720 | 1,249,484 | 11,665 | 0 | 11,416 | 249 | 20 |
| C | 655,360 | 606,403 | 9,284 | 261 | 8,761 | 784 | 27 |
| D | 655,360 | 185 | 171 | 65 | 199 | 70 | 4 |

Of 655,360 particle-checkpoints, 18,888 left the starting pattern and 956 returned to it by checkpoint end. D vetoed 1,413 ordered proposals, including 822 with nonfinite diagnostic levels. All vetoes are self-loops. Counts are unweighted. See [moves](../log/N5_20261216/final/jumps.tsv), [returns](../log/N5_20261216/final/returns.tsv) and [vetoes](../log/N5_20261216/final/envelope.tsv).

## Frequency screen

The [screen](../log/N5_20261216/final/screen.tsv) compares single actions and the combined schedule at 256 particles and four streams per setting. Increasing the combined repetition count 1×, 2×, 4× gave 162, 359, 714 physical changes at 12 states and 168, 387, 786 at 32. Returns were 10, 41, 139 and 4, 25, 78. Between-stream log evidence ranges were .134, .210, .239 and .236, 1.531, .173, respectively. All exceeded .005. The schedules used distinct seeds. The main comparison retained the prespecified 1× schedule.

Keep R3-D as a discovery and challenge procedure. The immediate obstacle is broad/narrow mixing before the last importance weight, especially at tiny scales. The empirical movement counts do not establish stationary probabilities or justify raising the scale floor.
