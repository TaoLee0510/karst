# Note for gate G2A1: how stage 2A-2 starts

For Tao. Line UA, 26 December 2026. Author: agent `UA_2A.8`. Numbers and sources: `report/REP_UA_stage2A1_Ver1.md` ("the report"). This note recommends nothing beyond the plan and the spec.

## Where the ladder ended

**On KARST at the model's own growth level, without the missing starting cells.** The growth level is the mean division rate; the model's own level is that of KARST's fit. Three forms of letting every starting cell take part were tested on top. All three were stopped.

Log score in nat per cell, above 0 = better; [ ]: 95% interval; own landscapes 12 bases, coupled ones 6.

| | Own landscapes | Coupled landscapes |
| --- | --- | --- |
| KARST at the model's level minus default KARST | +0.101 [+0.053, +0.153] ahead | +0.115 [+0.075, +0.137] better |
| minus neutral (all equally fit, true level) | −0.094 [−0.304, +0.104] not decided (not known) | −0.526 [−0.589, −0.392] worse |
| minus the true landscape | −0.954 [−1.564, −0.701] | −0.911 [−1.058, −0.836] |
| First form minus KARST at the model's level | +0.205 [+0.068, +0.406] better | +0.402 [+0.303, +0.429] better |
| Second form | +0.169 [+0.067, +0.337] better | +0.419 [+0.296, +0.441] better |
| Third form | +0.178 [+0.068, +0.341] better | +0.413 [+0.302, +0.443] better |
| **Selection signal** minus default KARST, line −0.03: first form | −0.344 [−0.510, −0.186] **broken** | −0.267 [−0.400, −0.140] **broken** |
| Second form | −0.193 [−0.370, −0.052] **broken** | −0.011 [−0.092, +0.063] holds |
| Third form | −0.181 [−0.346, −0.051] **broken** | −0.007 [−0.069, +0.060] holds |

- **First form:** starting karyotypes off the map get one constant, the mean of those on it. **Second:** the fit's own value, and one common level for those the fit left out. **Third:** as the second, but those left out get different values, from KARST's trend by chromosome copy number.
- **Selection signal** (Fig. 2d): over the data sets, does the forecast move far from the start where the truth moves far? A rank correlation. The line is read on the point value.
- **The log score and the selection signal point in different directions.** Neither is the truth, and the cause is not known.
- On the coupled landscapes the first form also breaks a second guardrail: its selection signal is not shown to be above neutral.

**What the plan's table for this gate says**

| Row of the plan | Seen? | What the plan proposes |
| --- | --- | --- |
| No longer below neutral, and the error of the relative values is small | Coupled: no. Own: the order against neutral is not known | 2A-2 shrinks to one run each of shrinkage and posterior draws, for the record |
| **Still below neutral, and that error is large** | **Coupled: below neutral, yes.** Own: not known. The plan sets no line for "large"; on day 70 the error is 0.93 (coupled) and 0.79 (own) of that of equal values | "errors of values are the main cause; 2A-2 as planned, and stage 3 gains weight" |
| The model's level worse than default on both sets | No | |
| The propagator disagrees with the simulation in sign | No: same sign in 8 of 8 | |
| The check sheet finds "no effect" for shrinkage | No | |

## Decisions

1. **Is KARST at the model's own growth level the base of stage 2A-2?** The spec's ladder ends there.
   - *Yes:* shrinkage and posterior draws are tested on it. Its map holds 61 [49, 95] % (own) and 52 [42, 65] % (coupled) of the starting cells; the others stay out.
   - *No:* you name another base. The spec has no rule for that, so it needs a change of the spec before 2A-2.
2. **Do the three forms of the start stay out?** The spec: every guardrail must hold on both main sets, "otherwise the simpler configuration stays". The spec leaves you a choice only for a guardrail that could not be read, or that KARST at the model's level breaks alone. Neither happened.
   - *Yes:* they stay out of 2A-2. Their gain in log score is not used.
   - *No:* a form enters by your word, against the frozen rule, and later reports have to say so. You would also name the form: they were not compared with each other. On the coupled landscapes alone, the second and third form hold every guardrail.
3. **Is shrinkage of uncertain values tested, with its weights and with no kind of karyotype set to neutral?** This is what the check sheet's rule gives.
   - *Yes:* it runs on the propagator first, then once on the 5-run simulation if it passes.
   - *No:* this step is skipped, against the rule, which skips it only for "no effect".
   - The two main sets differ on the karyotypes that the fit left out: 100% (coupled) and 75% (own) get weight 0; the line is 95% on both. The spec: tell both and use the weights. On the base of decision 1, those off the map have no value to shrink.
4. **Are forecasts from posterior draws tested?** The plan: 20 draws on the propagator, against the point estimate. The propagator passed its checks, so it may be used.
   - *Yes:* if the draws are "better" on one main set and neither "worse" nor "behind" on the other, the 20-run simulations come up, and you confirm their cost then.
   - *No:* the uncertainty of the map stays out of the forecast in stage 2A.
5. **Which landscape set leads, own or coupled?** Open since G1. The spec gives both the same weight.
   - *If one leads:* the spec needs a rule for what the other may still stop. It matters now: the second and third form are stopped by the own landscapes alone.
   - *If neither leads:* both must hold, as now.
6. **Is stage 2A-2 released?** The plan's price: 150 to 300 CPU-hours; 750 to 1,000 more if the 20-run simulations are triggered, confirmed separately. Measured now, for all 338 data sets: one form at the model's level in 5-run simulation 36 to 39 hours; on the propagator 0.8 to 1.4, so 20 draws roughly 20 to 30. There is no limit; the numbers are for information.
   - *Yes:* the spec's part on 2A-2 is audited again, then the work starts. *No:* the line waits here.

## To know before deciding

- **One guardrail state hangs on the resampling draws:** KARST at the model's level, selection signal above neutral, coupled landscapes (+0.174 [+0.002, +0.373]). If it counted as broken, the spec would let no form move up on the ladder's word, and you would decide on the forms (decision 2).
- **Made after the results were seen:** the main session is computing one more reading of the selection signal. It is not in the spec, decides nothing, and is not in this version.
- **Pre-diagnostic P3** (does KARST's fast approximation of one integral at sparse karyotypes cause errors) ended undecided: the check itself is off by more than its own line on all 12 data sets. It is used at gate G2B, not here.
- **Line L2d has two questions open with you:** whether this stage carries the test of its repair in place of a separate plan, and whether its confirmation run waits until this gate. Its repair is the first form at default KARST's level; it was scored here beside the ladder.
- **The held-out bases** (11 own, 9 coupled) stay closed until stage 2B. Everything here is a choice on development data, not a confirmation.
