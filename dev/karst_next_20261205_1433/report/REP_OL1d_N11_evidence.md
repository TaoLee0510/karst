# N11 screening and numerical evidence

The [approved plan](../PLAN_OL1d_N11.md), [mathematical specification](../design/D1d_N11.md), [known-truth protocol](../design/D1d_N11_dense.md) and [sparse protocol](../log/N11_20261216/protocol.md) define the tests. The purpose is to decide whether a numerical method is ready for a later prior comparison. All targets are artificial. No empirical accuracy or prior ranking follows from these results.

## 1. Historical controls and known truth

The [independent review](../log/N11_20261216/num_review.md) reproduces lower-tail concentrations of 99.4241%, 83.5813% and 99.1986% for founders 3735, 1554 and 2792 in their original runs. In the last example 50 descendants carrying 5.875% of the stream weight supplied almost the entire tail. Counting descendants cannot certify independent tail information. N9 site-specific conditional ESS required the original stream logs. Its stored particles support direct verification of raw assignments only. N10 stored both.

T43–T46 isolate correlated pairs, founder collapse, competing rare assignments and the combined correlated tiny-scale problem. All 240 development truth rows agreed with independent 160-bit convolution, to within 1.50e−13 for log evidence and 2.47e−12 for fitness summaries. In the forced T44 control, particle ESS 471.35 coexisted with founder ESS 1.00075. This deliberately concentrated control is outside the scored paths. See [dense results](REP_OL1d_N11_dense.md).

One development B screen stopped when squaring tiny positive weights caused a zero denominator in ESS. The N11 helper now scales such a column by its positive maximum before computing the ratio. The original failure and its cost are retained. After review, A, B, C and consistency checks ran with the same seeds. A and C choices held, and the corrected B screen supplied the B choice. Independent physical density calculations at 192 bits gave ESS 1 at reporting precision for both affected extreme columns, whose masses were about 8.83e−174 and 1.74e−318. The change concerns the ESS diagnostic. All 3,720 path records and 288 candidate stream records compared in the reconciliation agreed outside the affected ESS entries and timing. [Independent tests](../log/N11_20261216/num_review.md) include reciprocal moves, auxiliary and resampling weights, layout, CDF and ancestry checks.

## 2–4. Sparse selection

Each row below aggregates the 12- and 32-state joint development screens. Four independent streams were used per problem and variant. A and B used 1,024 particles per stream and C used 4,096 to allow splits. Each control has independent screen draws. Failures count tails failing ESS or ancestry out of 48, and streams failing weight or component checks out of eight. The last column is the worst between-stream endpoint range after substituting common region masses. The score includes cost, stability and losses on material assignments. Lower is better within family. Bold identifies the best active variant under the frozen rule. The N8-6 reference remains arm 0 even when it wins a screen.

| Screen | Candidate | Score | Tail failures | Stream failures | Fixed range /day |
|---|---|---:|---:|---:|---:|
| A0 | Control | 16.138 | 39 | 8 | .0732 |
| A1 | Elliptical slice | 21.255 | 41 | 8 | .1719 |
| **A2** | **Block Metropolis** | **16.984** | 39 | 8 | .0397 |
| A3 | Both | 17.038 | 41 | 8 | .0518 |
| B0 | Control | 16.934 | 41 | 8 | .0377 |
| B1 | Pre-move at .25 | 21.091 | 48 | 8 | .0622 |
| B1 | Pre-move at .35 | 16.431 | 45 | 8 | .0519 |
| B1 | Pre-move at .50 | 15.987 | 42 | 8 | .0511 |
| B2 | Corrected founder-aware draw | 19.235 | 46 | 8 | .0806 |
| B3 | 10% auxiliary | 16.143 | 48 | 8 | .0251 |
| **B3** | **20% auxiliary** | **15.839** | 47 | 8 | .0295 |
| B3 | 30% auxiliary | 16.772 | 43 | 8 | .0624 |
| B4 | Combined | 18.261 | 47 | 8 | .0530 |
| C0 | Control | 15.179 | 5 | 8 | .1233 |
| C1 | Feasible floors | 16.451 | 11 | 8 | .0686 |
| C2 | Variance and cost | 15.457 | 9 | 8 | .0769 |
| C3 | Targeted whole path | 14.704 | 9 | 5 | .0530 |
| **C4** | **Conditional choice** | **12.406** | 7 | 7 | .0202 |

[Scores and costs](../log/N11_20261216/final/screen.tsv) · [Selection](../log/N11_20261216/final/selection.tsv) · [Frozen implementation](../log/N11_20261216/primary.sha256)

The sparse screen picked A2 despite a better control score, and B3 despite 47 tail failures. A composite screening score can trade a tail failure for gains in evidence or endpoints. The final gates allow no such trade. The dense screens selected A1, B1 at .50 and C1 independently. An arm number describes the same set of intervention families across experiments, with different implementations.

### How each intervention works

* A2 cycles through three blocks at each scored power, using pilot covariance shrunk 20% toward identity. The other valid transitions and support checks remain in place. Nearest-center changes in physical coordinates are a descriptive proxy. A return does not establish equilibrium.
* B3 starts two independent populations. The auxiliary path uses a full-support mixture with shifted innovations. Each population carries its initial density correction and its realized fraction of the child's particle count. The unnormalized contributions add on the linear scale. The original population limit is .75. An 80% main allocation can exceed this limit even when both paths are accurate. Report founder-only and population checks separately.
* C4 examines a risk-ranked prefix of up to three assignments. Each selected assignment and its exact complement require a budget of at least ceil(50/η), with η set to .85 times the worst pilot founder efficiency among pilots with at least two occurrences. At least two such pilots are required. The surplus uses the C2 variance and cost proxy. With no feasible split, a region with at least 20 slots and targets uses a half ordinary and half targeted label proposal in the second population with density correction. Other regions remain whole. A budget based on estimated efficiency gives no lower bound on realized ESS.

The historical independent temperature estimates remain excluded from qualification because of their mixing failures. R3-D diagnostic search C also stays separate from the sampling bank. Assignment intervention C is distinct from that search.
