# Note for gate G2A2: what goes into the test on new landscapes

For Tao. Line UA, 26 December 2026. Author: the main session of the line. Numbers and sources: `report/REP_UA_stage2A2_Ver1.md` ("the report").

## Where the line stands

**Neither shrinkage nor averaging over possible landscapes makes KARST's forecast better.** Both routes go on without them:

| Log score, nat per cell | Own landscapes (12 bases) | Coupled landscapes (6 bases) |
| --- | --- | --- |
| **Route 1** (KARST at the model's own growth level, cells on its map only) minus default KARST | {{d own abm5 K0m K0}} | {{d cpl abm5 K0m K0}} |
| **Route 2** (the same, every starting cell takes part) minus default KARST | {{d own abm5 F1b-m K0}} | {{d cpl abm5 F1b-m K0}} |
| Route 2 minus route 1 | {{d own abm5 F1b-m K0m}} | {{d cpl abm5 F1b-m K0m}} |
| Route 1 minus neutral (all karyotypes equally fit) | {{d own abm5 K0m N}} | {{d cpl abm5 K0m N}} |
| Route 2 minus neutral | {{d own abm5 F1b-m N}} | {{d cpl abm5 F1b-m N}} |
| Route 2 minus the true landscape | {{dn own abm5 F1b-m T}} | {{dn cpl abm5 F1b-m T}} |

**At KARST's default missegregation rate** the picture is the same: route 1 {{dd own 1 default}} (own) and {{dd cpl 1 default}} (coupled), route 2 {{dd own 2 default}} and {{dd cpl 2 default}}, each minus default KARST. The guardrail for that rate holds for both.

All of this was chosen on landscapes used in development. **Stage 2B tests it once on landscapes never used so far:** 11 own and 9 coupled bases.

## Decisions

1. **Does stage 2B run, and with both routes?**
   - *Both routes:* about 1,120 to 1,200 CPU-hours (derived from earlier runs, not measured). The rule of decision 3 names one of them.
   - *One route:* about 600 to 645. You name it.
   - *No:* the forecast step stays as it is, and the line goes on to the fit itself (stage 3 of the plan).
   - *The plan:* 2B follows this gate. *Main recommends both routes:* route 2 has the higher score in all four sets, but it is stopped by the present rule for the selection signal; one test with both shows how each does on new data.
2. **Which rule for the selection signal?** (Report, section 8.) The selection signal asks whether the forecast moves far where the true population moves far.
   - *The rule so far* measures the movement from all starting cells. Route 1 leaves cells out, and this gap counts as movement. Route 1 passes, route 2 is stopped on the own landscapes.
   - *The proposed rule* measures from the cells the forecast starts with. Route 2 passes, route 1 is stopped on the coupled landscapes ({{s cpl abm5 K0m N own}} against neutral).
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
