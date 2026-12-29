# O-L1d-N2 | Conditional restart feasibility

**Synthetic policy mechanics only.** No new firing rates, accuracy or costs have been measured on the pilot. The [N1 benchmark](REP_OL1d_N1.md) found eight material misses in 320 nontriggers, six in 318 jointly verified nontriggers. The eight regression indices remain 13, 20, 80, 240, 243, 311, 326 and 349. They are already known and cannot be used as a fresh validation set.

## Policies under the frozen design

| Rule | Initial evidence | Additional action when triggered |
|---|---|---|
| R0 | Existing N1 R trigger | Preserve its original two-path response |
| R-H | R0 plus an incomplete or competing history or material movement | 16-start check and two paths, escalating if risk remains |
| R-HZ | R-H plus six clipped scale perturbations and qualification checks | Same escalation |
| R-HZM | R-HZ plus eight-start mode, interval, sign and rank diagnostics | Same escalation |

The latter three rules each use a history gap threshold of 1, 3 or 5. Ten policies result. For the nine new policies escalation to the full method requires a separately verified N2-7 result. R0 retains its own response. Every cheap rule receives only the observations and computations available at its decision. Screening and action costs are additive measured CPU seconds for nonoverlapping work. The offline reference is charged separately when used only for assessment.

## What was tested

The [pure functions](../R/kn_n2_restart.R) implement dispatch, triggers and grouped selection on supplied in-memory diagnostics. The [synthetic test](../R/tests/kn_n2_restart_test.R) exercised ten policies, strict gap and movement thresholds, missing probes, ten escalation reasons, unavailable expensive actions, synthetic held-out errors, unknown outcomes and refusal of a shared control assigned to a different fold. All passed. See [output](../log/N2_20261215/restart.log). These functions do not generate the probe fits or validate their individual scientific quantities.

Each generated dataset had one control and two candidate inputs. The regression test withheld a dataset containing the only R0 error. The training folds correctly had no access to that error when choosing R0, and the held-out report retained it. Training with no eligible candidate retained the full unknown denominator. A coverage check rejects a missing grid row, and unverified outcomes contribute to uncertainty bounds. Counts of nontrigger misses and residual errors after action are separate.

## Empirical work still on hold

The measured N1 data are used only to reproduce original records and estimate computational prices. N2 has no validated full reference, no completed empirical 12-fold test, no calibrated screening and no winning policy. For future evaluation, create one row per input and policy with the cost of every accessed probe, the actual action and its verification status. Count unverified risks explicitly. Group all priors and matched controls for each original dataset in the same fold. Select on training folds only. Report errors after intervention and nontrigger misses separately, with known and worst-case totals. The full cohort remains exploratory because the N1 anomalies have already been examined.
