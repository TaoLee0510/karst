# N7 | When ancestry disappears

[Protocol](../log/N7_20261216/sparse_protocol.md) · [Original seed replay](../log/N7_20261216/ancestor/run.log) · [Independent calculation](../log/N7_20261216/numericLocal2/run.log) · [Diagnostics](../log/N7_20261216/final/screens.tsv) · [Screen summary](../log/N7_20261216/final/sensitivity.tsv)

## A controlled regression

The N6-3 all-narrow group in the first 1,024-particle stream started with 256 particles. At t=.394 its weighted founder ESS was 41.17 and by t=.613 it was 3.90. Ten initial ancestors remained at the end. One supplied 96.79% of that cell's terminal weight. Ordinary ESS was 255.90 within that group. Founder ESS was 1.067. At the whole-population level the corresponding ESS values were 267.21 and 1.115. The concentration arose before the last quarter of weighting.

The ten single-population stress paths deliberately start with identical random numbers. The original .80 schedule is reproduced. Adaptive paths use different numbers of steps and consume later draws differently. These runs are a sensitivity experiment with one common start, excluded from independent precision estimates. K=0 means every site is assigned to the narrow component. The top share is conditional on that group.

| Setting | Schedule | Sweeps from .25 | Resampling | Trigger | Log evidence | P(K=0) | K=0 founder ESS | Top share |
|---|---|---:|---|---:|---:|---:|---:|---:|
| 1 | .80 | 1 | systematic | .50 | −27.7976 | .9785 | 1.07 | .968 |
| 2 | .90 | 1 | systematic | .50 | −30.6671 | .6034 | 154.49 | .026 |
| 3 | A2 | 1 | systematic | .50 | −27.6623 | .9820 | 1.08 | .963 |
| 4 | A3 | 1 | systematic | .50 | −30.6464 | .5990 | 168.90 | .021 |
| 5 | A2 | 3 | systematic | .50 | −28.0221 | .9719 | 1.10 | .954 |
| 6 | A2 | 5 | systematic | .50 | −28.2939 | .9650 | 1.14 | .938 |
| 7 | A2 | 3 | stratified | .50 | −27.8886 | .9761 | 1.10 | .954 |
| 8 | A2 | 3 | residual-stratified | .50 | −28.1767 | .9674 | 1.11 | .950 |
| 9 | A2 | 3 | residual-stratified | .30 | −30.5911 | .6448 | 71.28 | .092 |
| 10 | A2 | 3 | residual-stratified | .70 | −30.6542 | .5900 | 183.50 | .016 |

A2 uses .80/.95/.98 and A3 uses .90/.98/.99. Both cut at .25 and .75. The early .80 sequence can place the stream on a trajectory that extra later sweeps do not repair. Both lowering and raising the reset trigger disrupted this one trajectory. The result does not establish a monotone threshold response or identify a correct posterior probability.

## Fresh four-stream screens

The following independent 256-particle screens use the same total N. Runs with 4, 8 and 16 islands split each island into four count groups. The 16-island example has only four particles per group on initialization. Independent streams have distinct seeds.

| Setting | Islands | Log evidence range | P(K=0) range | Minimum K=0 founder ESS | Maximum island share |
|---|---:|---:|---:|---:|---:|
| 1 | 1 | .17608 | .10073 | 14.63 | 1 |
| 2 | 1 | .82237 | .20294 | 2.46 | 1 |
| 3 | 1 | .58658 | .16099 | 5.52 | 1 |
| 4 | 1 | .15945 | .02441 | 45.59 | 1 |
| 5 | 1 | .08909 | .05128 | 37.48 | 1 |
| 8 | 1 | .15591 | .05722 | 36.54 | 1 |
| 11 | 4 | .20664 | .08139 | 25.15 | .295 |
| 12 | 8 | .09386 | .07107 | 33.76 | .185 |
| 13 | 16 | 1.05553 | .21221 | 1.83 | .657 |

The .90 schedule rescued the historical stress run yet had a founder ESS of 2.46 in one fresh stream. With 16 islands, one island carried 65.68% of the total evidence and one ancestor had 73.80% of the K=0 mass. None of the 13 screened strategies met the .005 log range. The complete table includes the other triggers and sweep counts. No search over this table was used to change the prespecified primary comparison.

A weighted lineage ESS describes concentration of related descendants. It cannot by itself certify the accuracy of a normalizer, effective independence of moved states or completeness of the posterior.
