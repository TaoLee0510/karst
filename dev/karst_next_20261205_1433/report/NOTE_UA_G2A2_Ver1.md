# Note for gate G2A2: what goes into the test on new landscapes

For Tao. Line UA, 26 December 2026. Author: the main session of the line. Numbers and sources: `report/REP_UA_stage2A2_Ver1.md` ("the report").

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

**At KARST's default missegregation rate** the picture is the same: route 1 +0.137 [+0.100, +0.176] (own) and +0.123 [+0.089, +0.135] (coupled), route 2 +0.377 [+0.221, +0.509] and +0.510 [+0.419, +0.572], each minus default KARST. The guardrail for that rate holds for both.

All of this was chosen on landscapes used in development. **Stage 2B tests it once on landscapes never used so far:** 11 own and 9 coupled bases.

## Decisions

1. **Does stage 2B run, and with both routes?**
   - *Both routes:* about 1,120 to 1,200 CPU-hours (derived from earlier runs, not measured). The rule of decision 3 names one of them.
   - *One route:* about 600 to 645. You name it.
   - *No:* the forecast step stays as it is, and the line goes on to the fit itself (stage 3 of the plan).
   - *The plan:* 2B follows this gate. *Main recommends both routes:* route 2 has the higher score in all four sets, but it is stopped by the present rule for the selection signal; one test with both shows how each does on new data.
2. **Which rule for the selection signal?** (Report, section 8.) The selection signal asks whether the forecast moves far where the true population moves far.
   - *The rule so far* measures the movement from all starting cells. Route 1 leaves cells out, and this gap counts as movement. Route 1 passes, route 2 is stopped on the own landscapes.
   - *The proposed rule* measures from the cells the forecast starts with. Route 2 passes, route 1 is stopped on the coupled landscapes (−0.097 [−0.232, +0.069] against neutral).
   - **Against the proposal:** it was written after the results were known, and it turns round which route passes. The two readings made for this gate point the same way on the coupled landscapes, but they are not independent of it.
   - *The mildest other choice:* ask only that the signal, from all starting cells, is above neutral. Both routes pass; a loss against default KARST is then not looked at.
   - *Main recommends the proposed rule.* A forecast should get credit only for the movement it predicts.
3. **If route 2 wins the score but breaks a guardrail, may route 1 still be judged?**
   - *Yes (proposed):* the order is fixed beforehand, and exactly one route is named and judged. The added risk of a false "verified" is at most 0.07%.
   - *No:* then the stage ends without a verdict on route 1.
   - *Main recommends yes.*

## To know before deciding

- **Stage 2B can be used once.** After it these 20 bases are no longer unused.
- **Route 2 is not sure to pass.** If the values seen so far were the truth, its selection signal would pass the proposed rule on both sets with a chance of about 0.6; route 1 with a chance near 0.
- **For route 1 the word "verified" is hard to reach:** it needs "better than default KARST" on both sets, and on the own landscapes it was only "ahead".
- **Most of the gap to the true landscape is left** on both routes. These two ways of handling uncertainty did not close it. Whether a better fit can is the question of stage 3.
- **At the lowest missegregation rate (1.1e-4) both changes gained** 0.05 to 0.12 nat per cell on the own landscapes. These are 4 bases without an interval. It is not enough to bring a change back; a separate test could be planned.
- **The repair of line L2d** and its confirmation run still wait until after stage 2B.
