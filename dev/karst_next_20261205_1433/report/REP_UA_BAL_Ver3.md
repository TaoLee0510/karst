# Does KARST's option for a free cloud level give fewer wrong signs? A small reading

For Tao. Line UA (improving the forecast), 29 December 2026. Author: main session. Development simulations, all with two time points; stored fits, nothing fitted. **No rule is attached: this describes, it decides nothing.** Recomputed by another agent's program without a difference; numbers and sentences checked. Version 3: one wording made exact; replaces versions 1 and 2.

## Result

A user usually does not know the missegregation rate and lets KARST use its default, 5e-5. The fit then often calls a harmful step beneficial, or the reverse: a **wrong sign**. The option `balance_level = "free"` lets the size of the cloud of rare karyotypes adjust to the data by one common factor.

**With the option, wrong signs on the own landscapes fall by more than half: from 30.6% to 13.2% of the large steps, −17.4 points, 95% interval −29.9 to −5.1** (9 base landscapes, 68 data sets, 577 large steps). The whole gain comes from true rates about 10 times the default and more. **At the rate nearest the default the option does not help: there wrong signs go up, from 9.4% to 13.8%** (2 of 3 bases; of all 136 large steps at that rate, 2 repaired and 7 newly wrong).

| Own landscapes, true missegregation rate | Bases / data sets / large steps | Default setting | With the option | New trend, default setting | True rate given, default setting |
| --- | --- | ---: | ---: | ---: | ---: |
| 1.1e-4 (about 2 times the default) | 3 / 26 / 128 | 9.4% | 13.8% | 10.8% | 5.0% |
| 4.9e-4 (about 10 times) | 3 / 22 / 170 | 32.1% | 15.9% | 36.3% | 5.7% |
| 2.2e-3 (about 44 times) | 3 / 20 / 279 | 50.4% | 10.1% | 62.5% | 0.0% |
| **All** | **9 / 68 / 577** | **30.6%** | **13.2%** | **36.5%** | **3.6%** |

*Percent of large steps with the wrong sign; mean over base landscapes. Three bases per rate are too few for an interval. Counted are steps from a frequent karyotype to a neighbour without cells, where the neighbour on the other side of the same chromosome has cells. A step is large if its true size reaches the threshold of its data set.*

- **By base landscape:** the share falls in 7 of 9 bases and rises in 2, both at 1.1e-4 (9.4% to 15.1%; 9.7% to 19.4%).
- **Coupled landscapes: not known.** They hold 32 such large steps in all, and no base has enough. Over all of them, 20 are wrong with the default setting and 12 with the option.
- **Controls** go the same way but are too thin to read: 3 to 1 of 47 large steps, and 18 to 2 of 35.

## Is it bought with other errors?

Not in this reading: steps that miss the truth by at least the threshold do not become more frequent. But their fall is not a broad one.

| Steps off by at least the threshold, default rate given | Bases / data sets / steps | Default setting | With the option | Difference |
| --- | --- | ---: | ---: | --- |
| Own landscapes | 12 / 91 / 1,532 | 51.2% | 46.6% | −4.5 [−10.1, −0.5]; median −0.5 |
| of these too high | the same | 51.2% | 46.5% | −4.6 [−10.2, −0.6] |
| of these too low | the same | 0.0% | 0.1% | +0.1 [0.0, +0.3] |
| Coupled landscapes | 5 / 37 / 419 | 16.5% | 10.4% | −6.1; too few bases for an interval |

- **Two of the 12 own bases carry most of the fall** (−18 and −28 points). Five do not change, one rises by 1 point. Without the two the mean fall is under 1 point.
- **The size of large steps is still hardly recovered:** about 5% to 6% with the option on the own and coupled landscapes, none without it (medians, from the earlier pilot of this option). So the option mostly mends the direction, not the size.
- **Forecast:** in that pilot the repaired forecast gained similar amounts over default KARST with the option and without it (own +0.34 and +0.38; coupled +0.52 and +0.51 in log score). The two were not compared with each other.

## What this does and does not say

- It is a reason to test the option by a rule, with the rates near the default as a guardrail. It is no reason to switch it on now.
- **The option was never fitted together with the new trend,** which is now the fit behind the forecast. Under the default setting the new trend has more wrong signs than the default trend, here at every rate.
- Few base landscapes, all used before for choices. One reading, no correction for having looked at several rows.
- KARST's help page says that the option made fits about a fifth less accurate on KARST's own development landscapes. This reading does not test that.
- "True rate given" shows what knowing the rate is worth: 3.6%. The option goes part of the way.

## Sources

Design, written before the reading: `design/D_UA_BAL.md`. Tables: `results_local/ua/ua_bal_20261229/bal_table.tsv` (1f5ad172…), `bal_changes.tsv` (f908d3de…), `bal_counts.tsv` (d15c31a4…; the values by base are made from it). Recomputation: `log/UA_B.2.md`, `second_compare.tsv`: 1,394 rows, 0 different. Checks: `log/UA_B.2_check.md` (version 1), `log/UA_4.4.md` (version 2). Checks before it: all 338 default fits gave their stored values again bit for bit; 1,014 rows equal those of the earlier reading of the new trend (module M2). Earlier pilot of the option (stage 2A-2): `report/REP_UA_stage2A2_Ver3.md` section 7. Compute: 0.56 CPU-hours, the recomputation 0.27.
