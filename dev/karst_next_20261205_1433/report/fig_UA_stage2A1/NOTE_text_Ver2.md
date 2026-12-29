# Note for gate G2A1: how stage 2A-2 starts

For Tao. Line UA, 26 December 2026. Author: agent `UA_2A.8`. Numbers and sources: `report/REP_UA_stage2A1_Ver2.md` ("the report"). This note recommends nothing beyond the plan and the spec.

Version 2, against version 1: the forms against neutral, the controls and the reading made after the results were seen are added; wording is corrected. No number of version 1 changed.

## Where the ladder ended

**On KARST at the model's own growth level, without the missing starting cells.** The growth level is the mean division rate; the model's own level is that of KARST's fit. Three forms of letting every starting cell take part were tested on top. All three were stopped.

Log score in nat per cell, above 0 = better; [ ]: 95% interval; own landscapes 12 bases, coupled ones 6.

| | Own landscapes | Coupled landscapes |
| --- | --- | --- |
| KARST at the model's level minus default KARST | {{DW("own","K0m","K0")}} | {{DW("cpl","K0m","K0")}} |
| minus neutral (all equally fit, true level) | {{DW("own","K0m","N")}} | {{DW("cpl","K0m","N")}} |
| minus the true landscape | {{D("own","K0m","T")}} | {{D("cpl","K0m","T")}} |
| First form minus KARST at the model's level | {{DW("own","F1a-m","K0m")}} | {{DW("cpl","F1a-m","K0m")}} |
| Second form, the same | {{DW("own","F1b-m","K0m")}} | {{DW("cpl","F1b-m","K0m")}} |
| Third form, the same | {{DW("own","F1c-m","K0m")}} | {{DW("cpl","F1c-m","K0m")}} |
| First form minus neutral | {{DW("own","F1a-m","N")}} | {{DW("cpl","F1a-m","N")}} |
| Second form minus neutral | {{DW("own","F1b-m","N")}} | {{DW("cpl","F1b-m","N")}} |
| Third form minus neutral | {{DW("own","F1c-m","N")}} | {{DW("cpl","F1c-m","N")}} |
| **Selection signal** minus default KARST, line −0.03: first form | {{R("own","F1a-m","K0")}} **broken** | {{R("cpl","F1a-m","K0")}} **broken** |
| Selection signal, second form | {{R("own","F1b-m","K0")}} **broken** | {{R("cpl","F1b-m","K0")}} holds |
| Selection signal, third form | {{R("own","F1c-m","K0")}} **broken** | {{R("cpl","F1c-m","K0")}} holds |

- **First form:** starting karyotypes off the map get one constant, the cell-weighted mean value of the starting cells on the map. **Second:** the fit's own value, and one common level for those the fit left out. **Third:** as the second, but those left out get different values, from KARST's trend by chromosome copy number.
- **Selection signal** (Fig. 2d): over the data sets, does the forecast move far from the start where the truth moves far? A rank correlation. The line is read on the point value.
- **The forms against neutral, own landscapes:** in the simulation they score above it; with the propagator (a calculation of expected cell numbers) that is not known.
- **The log score and the selection signal point in different directions,** except for the second and third form on the coupled landscapes, where a loss of signal is not shown (and not excluded). Neither measure is the truth, and the cause is not known.
- On the coupled landscapes the first form also breaks a second guardrail: its selection signal is not shown to be above neutral.
- **Controls:** the guardrail on the log score holds for KARST at the model's level and for all three forms.

**What the plan's table for this gate says**

| Row of the plan | Seen? | What the plan proposes |
| --- | --- | --- |
| No longer below neutral, and the error of the relative values is small | On the log score, coupled: no. Own: the order against neutral is not known | 2A-2 shrinks to one run each of shrinkage and posterior draws, for the record |
| Still below neutral, and that error is large | Coupled: below neutral on the log score, yes. Own: not known. The plan sets no line for "large"; on day 70 the error is {{khr("cpl","K0m","day70")}} (coupled) and {{khr("own","K0m","day70")}} (own) of that of equal values | "errors of values are the main cause; 2A-2 as planned, and stage 3 gains weight" |
| The model's level worse than default on both sets | No (log score) | |
| The propagator disagrees with the simulation in sign | No: same sign in 8 of 8 | |
| The check sheet finds "no effect" for shrinkage | No | |

No row of this table is shown to hold for both main sets.

## Decisions

1. **Is KARST at the model's own growth level the base of stage 2A-2?** The spec's ladder ends there.
   - *Yes:* shrinkage and posterior draws are tested on it. Its map holds {{v1(SS,"own","K0m",0,k=100)}} % (own) and {{v1(SS,"cpl","K0m",0,k=100)}} % (coupled) of the starting cells; the others stay out.
   - *No:* you name another base. The spec has no rule for that, so it needs a change of the spec before 2A-2.
2. **Do the three forms of the start stay out?** The spec: every guardrail must hold on both main sets, "otherwise the simpler configuration stays". The spec leaves you a choice only for a guardrail that could not be read, or that KARST at the model's level breaks alone. Neither happened.
   - *Yes:* they stay out of 2A-2. Their gain in log score is not used.
   - *No:* a form enters by your word, against the frozen rule. You would also name the form: they were not compared with each other. On the coupled landscapes alone, the second and third form hold every guardrail.
   - *What the reading made after the results were seen can be used for* (below; report, section 4): it may be a reason for you to set the guardrail on the selection signal anew. That would change a frozen rule after the results were seen, and only you can do that. It cannot be used to say that a form passed, or that the forms are right.
3. **Is shrinkage of uncertain values tested, with its weights and with no kind of karyotype set to neutral?** This is what the check sheet's rule gives.
   - *Yes:* it runs on the propagator first, then once on the 5-run simulation if it passes.
   - *No:* this step is skipped, against the rule, which skips it only for "no effect".
   - The two main sets differ on the karyotypes that the fit left out: {{num(100*zs("cpl","dropped")$node_w0,0)}}% (coupled) and {{num(100*zs("own","dropped")$node_w0,0)}}% (own) get weight 0; the line is 95% on both. The spec: tell both and use the weights. On the base of decision 1, those off the map have no value to shrink.
4. **Are forecasts from posterior draws tested?** The plan: 20 draws on the propagator, against the point estimate. The propagator passed its checks, so it may be used.
   - *Yes:* if the draws are "better" on the log score on one main set and neither "worse" nor "behind" on the other, the 20-run simulations come up, and you confirm their cost then.
   - *No:* the uncertainty of the map stays out of the forecast in stage 2A.
5. **Which landscape set leads, own or coupled?** Open since G1. The spec gives both the same weight.
   - *If one leads:* the spec needs a rule for what the other may still stop. It matters now: the second and third form are stopped by the own landscapes alone.
   - *If neither leads:* both must hold, as now.
6. **Is stage 2A-2 released?** The plan's price: 150 to 300 CPU-hours; 750 to 1,000 more if the 20-run simulations are triggered, confirmed separately. Measured now, for all 338 data sets: one form at the model's level in 5-run simulation 36 to 39 hours; on the propagator 0.8 to 1.4, so 20 draws roughly 20 to 30. There is no limit; the numbers are for information.
   - *Yes:* the spec's part on 2A-2 is audited again, then the work starts. *No:* the line waits here.

## To know before deciding

- **One guardrail state hangs on the resampling draws:** KARST at the model's level, selection signal above neutral, coupled landscapes ({{R("cpl","K0m","N")}}). If it counted as broken, the spec would let no form move up on the ladder's word, and you would decide on the forms (decision 2).
- **Made after the results were seen** (report, section 4): default KARST begins without the starting cells off its map. On the own landscapes, the distance this makes at day 0 has by itself a signal of {{XR("own","jump_alone",11)}}, {{XR("own","jump_alone",26)}} and {{XR("own","jump_alone",70)}} on days 11, 26 and 70; default KARST has {{XR("own","K0",11)}}, {{XR("own","K0",26)}} and {{XR("own","K0",70)}}. Measured from its own start, the signal of KARST at the model's level minus that of default KARST is {{XD("own","own","K0")}}; against that, the first form is lower ({{XD("own","F1a-m","own")}}), and for the second and third a difference is not known ({{XD("own","F1b-m","own")}}, {{XD("own","F1c-m","own")}}). These forecasts begin with different cells, so the difference also holds the starting cells. The reading compares rankings, splits nothing into parts, and decides nothing; it does not clear the second or third form.
- **The check of the fast approximation** (does KARST's fast approximation of one integral at sparse karyotypes cause errors; `design/D_UA_P3_RESULT.md`) ended undecided: the check itself is off by more than its own line on all 12 data sets. It is used at the gate after stage 2B, not here.
- **The line on the repair of the gap (L2d) has two questions open with you:** whether this stage carries the test of its repair in place of a separate plan, and whether its confirmation run waits until this gate. Its repair is the first form at default KARST's level; it was scored here beside the ladder.
- **The held-out bases** (11 own, 9 coupled) stay closed until stage 2B. Everything here is a choice on development data, not a confirmation.
