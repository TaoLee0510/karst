# Does KARST's option for a free cloud level give fewer wrong signs? A small reading

For Tao. Line UA, 29 December 2026. Author: main session. Development simulations, stored fits, nothing fitted. **No rule is attached: this describes, it decides nothing.** Recomputed by another agent's program without a difference.

## Result

A user usually does not know the missegregation rate and lets KARST use its default, 5e-5. The fit then often calls a large harmful step beneficial, or the reverse: a **wrong sign**. The option `balance_level = "free"` lets the size of the cloud of rare karyotypes adjust to the data.

**With the option, wrong signs on the own landscapes fall by more than half: from 30.6% to 13.2% of large steps, −17.4 points, 95% interval −29.9 to −5.1** (9 base landscapes, 68 data sets, 577 large steps). The fall grows with the distance between the true rate and the default. Where the two are close, there is none.

| Own landscapes, true missegregation rate | Bases / data sets / large steps | Default setting | With the option | New trend, default setting | True rate given, default setting |
| --- | --- | ---: | ---: | ---: | ---: |
| 1.1e-4 (about 2 times the default) | 3 / 26 / 128 | 9.4% | 13.8% | 10.8% | 5.0% |
| 4.9e-4 (about 10 times) | 3 / 22 / 170 | 32.1% | 15.9% | 36.3% | 5.7% |
| 2.2e-3 (about 44 times) | 3 / 20 / 279 | 50.4% | 10.1% | 62.5% | 0.0% |
| **All** | **9 / 68 / 577** | **30.6%** | **13.2%** | **36.5%** | **3.6%** |

*Percent of truly large steps with the wrong sign, one side of the chromosome without cells; mean over base landscapes. Three bases per rate are too few for an interval.*

- **By base landscape:** the share falls in 7 of 9 bases. It rises in two, both at 1.1e-4: 9.4% to 15.1%, and 9.7% to 19.4% (31 large steps).
- **Coupled landscapes: not known.** The pilot holds 32 such large steps in all, and no base has enough. Counted over all of them: 20 wrong with the default setting, 12 with the option.

## Is it bought with other errors?

| Steps off by at least the threshold, default rate given | Bases / data sets / steps | Default setting | With the option | Difference |
| --- | --- | ---: | ---: | --- |
| Own landscapes | 12 / 91 / 1,532 | 51.2% | 46.6% | −4.5 [−10.1, −0.5]; median −0.5 |
| of these too high | the same | 51.2% | 46.5% | −4.6 [−10.2, −0.6] |
| of these too low | the same | 0.0% | 0.1% | +0.1 [0.0, +0.3] |
| Coupled landscapes | 5 / 37 / 419 | 16.5% | 10.4% | −6.1; too few bases for an interval |

- **Not in this reading.** Nearly all of these errors are steps fitted too high, and they become fewer, not more.
- **The size of large steps is still not recovered.** Stage 2A-2 found about 5% recovery with the option, against none without it. So the option mostly mends the direction, not the size.
- **The forecast** on the default trend was about as good with the option as without it in stage 2A-2. The two were not compared with each other.

## What this does and does not say

- It is a reason to test the option by a rule. It is no reason to switch it on now.
- **The option was never fitted together with the new trend,** which is now the fit behind the forecast. Under the default setting the new trend has more wrong signs than the default trend, here too.
- Few base landscapes, all used before. One reading, no correction for having looked at several rows.
- KARST's help page says that the option gives up part of what the data say and was about a fifth less accurate on KARST's own development landscapes. This reading does not test that.
- "True rate given" shows what knowing the rate is worth: 3.6%. The option goes part of the way.

## Sources

Design, written before the reading: `design/D_UA_BAL.md`. Tables: `results_local/ua/ua_bal_20261229/bal_table.tsv` (1f5ad172…), `bal_changes.tsv` (f908d3de…), `bal_counts.tsv` (d15c31a4…; the values by base are made from it). Recomputation: `log/UA_B.2.md`, `second_compare.tsv`: 1,394 rows, 0 different. Checks before it: all 338 default fits gave their stored values again bit for bit; 1,014 rows equal those of module M2. Stage 2A-2: `report/REP_UA_stage2A2_Ver3.md` section 7. Compute: 0.56 CPU-hours, the recomputation 0.26.
