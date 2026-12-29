# N10 | Sparse regional evidence and temperature mixing

[Plan](../PLAN_OL1d_N10.md) · [Identities and exclusions](../design/D1d_N10.md) · [Temperature sampler](../R/kn_n10_thermal.R) · [Guarded run](../R/tests/kn_n10_thermal10.R) · [Reconstruction](../R/tests/kn_n10_thermalAudit2.R)

**Retain the independent temperature estimates as diagnostics only.** At the 4,096 dose, none of 455 material parent–method–stream records passed the tilt mixing checks across all temperatures. All 1,728 parent records across the three doses were arithmetically valid. None passed the complete screen. These failures apply to the six synthetic sparse cases.

## What was compared

Three controls start independently inside every count and scale region. The first uses independent temperatures on the original grid. The second adds adjacent exchanges on that grid. The third exchanges on the augmented N9 variance grid. All three use the same local moves, including the extra shared-local update and corrected endpoint moves. The original grid has fewer nodes. Comparing the two exchange schedules therefore changes cost as well as spacing. These controls are separate from the regional-mixing intervention in scored SMC arms. The R3-D search C supplies no proposal centers.

Each case, dose, method and outer stream uses two independent batches of four ladders. The three doses index 16, 32 and 64 retained sweeps, each after twice as many burn-in sweeps. The refined diagnostic files carry the same parent ordering and eight checkpoints as the matched SMC runs. All estimates include the original regional prior mass once. The independent temperature estimates never replace primary SMC normalizers.

Across neighboring powers, the lower batch A gives forward stepping stones and the upper batch B gives reverse ratios. The bridge uses both batches. Thermodynamic integration (TI) uses A. The bridge and forward estimates thus share observations. The uncertainty estimates sum influences across each full ladder before estimating their variance. The fine and coarse TI rules reuse matched nodes. Four ladders per batch provide limited precision for the error estimates. No such estimate corrects for incomplete equilibration.

## What changed at 4,096

The total range covers four independent outer estimates of terminal log evidence. Region range takes the largest four-stream range over parents flagged in any of those streams. The bridge column is the largest absolute forward–bridge difference at any node. Ladder range is the maximum difference across the eight individual forward products, across powers, on the log scale. ESS and split Rhat take the worst tilt diagnosis across powers and batches. Except for the total and regional ranges, these extrema cover each method's own material records. Different columns can attain their extrema on different records.

| Joint case | Grid and transition | Total range | Region range | Bridge | Ladder range | Min ESS | Max Rhat | CPU s |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| 12 | Original, independent | .08476 | .31081 | .23663 | 1.01504 | 3.16 | 6.04 | 43.98 |
| 12 | Original, exchange | .06366 | .29091 | .14912 | .80398 | 8.72 | 1.27 | 44.02 |
| 12 | Refined, exchange | .03738 | .26661 | .12289 | 1.03046 | 11.08 | 1.31 | 61.69 |
| 32 | Original, independent | .11854 | .31810 | .21098 | 1.22084 | 3.27 | 3.75 | 100.70 |
| 32 | Original, exchange | .06912 | .35054 | .12681 | .95488 | 12.38 | 1.26 | 96.52 |
| 32 | Refined, exchange | .03731 | .25133 | .10106 | .60565 | 11.68 | 1.16 | 146.69 |

CPU is the recorded fitting and diagnostic time across four streams at this dose. Setup, saved-file checks, compilation, the pilot and auditing are separate [ledger costs](../log/N10_20261216/cpu.tsv). The refined grids produced smaller observed total ranges on the joint cases. Neither joint range approached .01. In the fixed cases the refined regional ranges for locations 2 and 3 were .25844 and .28684 at 12 states, .14236 and .19496 at 32. At location 3 the original exchange grid gave smaller regional ranges in both dimensions. Four outer streams and changing material sets limit generalization. [All cases and doses](../log/N10_20261216/thermalAudit102/cases.tsv)

The [32-state exchange control at original spacing](../log/N10_20261216/thermal10/parents1.tsv), stream 1 parent 14, illustrates why TI remains a check. Its forward and bridge estimates were −37.25918 and −37.20433, versus TI −43.32949. The forward–TI contrast had a ladder MCSE of 5.71213. The fine-minus-coarse TI difference was 9.25978 with MCSE 8.72490. Independent reconstruction agreed with the saved arithmetic. The sample alone cannot distinguish quadrature error from variation of the sampled integrand. No result was discarded.

## Movement and convergence

A parent is flagged when its independent pilot mass, any common forward checkpoint share or any monitored terminal tail contribution reaches 1%. Thermal tail events use the pilot thresholds. If an entire tail is empty, retain every parent for review. This classification differs from the primary SMC conditional quantile calculation.

At 4,096 the joint 12 and 32 refined runs accepted 93.72% and 94.15% of attempted adjacent swaps in material records. They recorded 1,685 and 2,612 complete endpoint round trips. In 6 of 37 and 3 of 48 records respectively, at least one ladder had no complete return. Even plentiful exchanges can recirculate unrepresentative states. In the original 32-state exchange control every material record had returns in every ladder, yet the worst regional spread was .35054.

Every nonstructurally fixed statistic requires split Rhat ≤1.01 and correlation-adjusted ESS ≥100 in each batch. At 256 a batch has only 64 draws. A ladder with m powers needs at least 2(m−1) retained swap opportunities for a complete return. The case table marks both design constraints separately. At 4,096 these two lower bounds did not rule out success. The remaining failures persist at that dose.

On the refined grid 3,297 of 5,110 material tilt tests and 23,925 of 30,660 tail-indicator tests passed at 4,096. Of 266,158 assignment tests, 157,704 were unresolved, often from no observed change in a rare binary indicator. A missing visit cannot establish structural zero. A fixed scale by design, the all-narrow label in its singleton parent and a single available frozen center are recorded exclusions. The [diagnostic counts](../log/N10_20261216/thermalAudit102/panels.tsv) include repeated, dependent node-by-batch checks and cannot be interpreted as independent trials.

## Verification and limits

The [independent numerical review](../log/N10_20261216/numericThermal/run.log) checked detailed balance, round trips, point estimates and covariance-aware errors. The largest absolute MCSE discrepancy was below 1.70 × 10⁻¹¹. The first archive audit stopped at startup because the guard initialization source was missing. The [corrected audit](../log/N10_20261216/thermalAudit102/run.log) used the existing 216 files and 432 distinct batch seeds. It reconciled 23,040 nodes, 21,312 edges, eight checkpoints and 3,405,840 diagnostic tests. The largest evidence-equation residual was below 1.28 × 10⁻¹³, and the largest checked mean or probability-sum discrepancy was below 1.71 × 10⁻¹³.

Across all scored methods and doses, including burn-in, the [bank moves](../log/N10_20261216/thermalAudit102/moves.tsv) incurred 21,135 reciprocal envelope vetoes. There were 14,155 nonfinite evaluations of excluded proposals during diagnostics. The veto retained the old state in every such proposal. The veto counts reconciled with the logged events. No excluded evaluation entered any weight.

The [raw files](../log/N10_20261216/thermal10/) retain both energy batches, individual ladder estimates, indicator transitions and diagnostic summaries. Passing the arithmetic checks does not bound sparse posterior error or unvisited mass. The evidence, mixing and movement criteria remain unchanged.

