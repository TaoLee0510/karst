# Note for gate G2A2: what goes into the test on new landscapes

For Tao. Line UA, 26 December 2026. Author: the main session of the line. Numbers and sources: `report/REP_UA_stage2A2_Ver3.md` ("the report"). Version 3: corrected twice after the number check by another agent.

## Where the line stands

**Neither shrinkage nor averaging over possible landscapes makes KARST's forecast better.** Both routes go on without them:

| Log score, nat per cell | Own landscapes (12 bases) | Coupled landscapes (6 bases) |
| --- | --- | --- |
| **Route 1** (KARST at the model's own growth level, cells on its map only) minus default KARST | +0.101 [+0.053, +0.153] ahead | +0.115 [+0.075, +0.137] better |
| **Route 2** (the same, every starting cell takes part) minus default KARST | +0.286 [+0.214, +0.394] better | +0.506 [+0.403, +0.574] better |
| Route 2 minus route 1 | +0.169 [+0.067, +0.337] better | +0.419 [+0.296, +0.441] better |
| Route 1 minus neutral (all karyotypes equally fit) | −0.094 [−0.304, +0.104] not decided (not known) | −0.526 [−0.589, −0.392] worse |
| Route 2 minus neutral | +0.080 [+0.004, +0.252] ahead | −0.088 [−0.199, −0.064] worse |
| Route 2 minus the true landscape | −0.692 [−1.215, −0.529] | −0.549 [−0.683, −0.417] |

**At KARST's default missegregation rate** both routes also score above default KARST: route 1 +0.137 [+0.100, +0.176] (own) and +0.123 [+0.089, +0.135] (coupled), route 2 +0.377 [+0.221, +0.509] and +0.510 [+0.419, +0.572], each minus default KARST. The guardrail for that rate holds for both. No comparison against neutral was computed at that rate, and the order may differ there (report, section 7).

All of this was chosen on landscapes used in development. **Stage 2B tests it once on landscapes never used so far:** 11 own and 9 coupled bases.

## Decisions

1. **Does stage 2B run, and with both routes?**
   - *Both routes:* about 1,120 to 1,200 CPU-hours for fits and forecasts (derived from earlier runs, not measured). Score records, scoring, the independent recomputation and missing reference forecasts come on top. The rule of decision 3 names one of them.
   - *One route:* about 600 to 645, counted the same way. You name it.
   - *No:* the forecast step stays as it is, and the line goes on to the fit itself (stage 3 of the plan).
   - *The plan:* 2B follows this gate. *Main recommends both routes:* route 2 has the higher score in all four sets, but it is stopped by the present rule for the selection signal; one test with both shows how each does on new data.
2. **Which rule for the selection signal?** (Report, section 8.) The selection signal asks whether the forecast moves far where the true population moves far.
   - *The rule so far* measures the movement from all starting cells. Route 1 leaves cells out, and this gap counts as movement. Route 1 passes, route 2 is stopped on the own landscapes.
   - *The proposed rule* measures from the cells the forecast starts with. Route 2 passes, route 1 is stopped on the coupled landscapes (−0.097 [−0.232, +0.069] against neutral).
   - *Its second part* asks that no loss against default KARST is shown. A loss counts only if it is larger than 0.03 and its whole interval lies below 0. The rule so far looks at the point value alone, so this part becomes easier to pass, and "loss not shown" is not "no loss".
   - **Against the proposal:** it was written after the results were known, and it turns round which route passes. The two readings made for this gate point the same way on the coupled landscapes, but they are not independent of it.
   - *The mildest other choice:* ask only that the signal, from all starting cells, is above neutral. Both routes pass, route 1 on the coupled landscapes by 0.002 only; a loss against default KARST is then not looked at.
   - *Main recommends the proposed rule.* A forecast should get credit only for the movement it predicts.
3. **If route 2 wins the score but breaks a guardrail, may route 1 still be judged?** The rule that would be frozen:
   - Route 2 is named if its log score against route 1 is "better" on one of the two new sets and at least "ahead" on the other, and it holds every guardrail. Otherwise route 1 is named.
   - The named route is judged once. "Verified on development data" needs "better than default KARST" on both sets and every guardrail. If not, the stage stops there.
   - What cannot be read goes to you.

   Your answers:
   - *Yes (proposed):* the order is fixed beforehand, and exactly one route is named and judged. The risk of a false "verified" by this is at most 0.07% in made-up data without any true difference; in real use it is probably higher. With the proposed rule of decision 2, route 1 would by the values seen so far almost surely fail on the coupled landscapes, so this way out is weak.
   - *No:* then the stage ends without a verdict on route 1.
   - *Main recommends yes.*

## To know before deciding

- **Stage 2B can be used once.** After it these 20 bases are no longer unused.
- **Route 2 is not sure to pass.** If the values seen so far were the truth, its selection signal would pass the first part of the proposed rule on both sets with a chance of about 0.6, route 1 with a chance near 0 (rough values). The other guardrails come on top.
- **For route 1 the word "verified" is hard to reach:** it needs "better than default KARST" on both sets, and on the own landscapes it was only "ahead".
- **Most of the gap to the true landscape is left** on both routes. These two ways of handling uncertainty did not close it. Whether a better fit can is the question of stage 3.
- **At the lowest missegregation rate (1.1e-4) both changes gained** 0.05 to 0.12 nat per cell on the own landscapes. These are 4 bases without an interval. It is not enough to bring a change back.
- **The separate line on the prior of the fit** (its candidate change still needs a confirmation on unseen simulated data) keeps waiting until after stage 2B, as in the plan you approved on 25 December.
