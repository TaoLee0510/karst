# After the test on new landscapes: the forecast side, and what comes next

For Tao. Line UA, 27 December 2026. Author: the main session of the line. This is the stop G2B of the plan. Numbers and sources: `report/REP_UA_stage2B_Ver2.md` ("the report"); for decision 2: `report/REP_UA_stage1_supplement_Ver2.md`, `design/D_UA_P3_RESULT.md`, `report/NOTE_UA_G2A1_Ver2.md`. Version 3: corrected twice after the number check by another agent.

## Where the line stands

**The repaired forecast holds on landscapes not used to choose it.** Route 2 (KARST at the model's own growth level, every starting cell takes part) is better than default KARST on both main sets and keeps every guardrail: "verified on development data".

| Log score, nat per cell | Own landscapes (11 new bases) | Coupled landscapes (9 new bases) |
| --- | --- | --- |
| Route 2 minus default KARST | +0.381 [+0.342, +0.523] better | +0.446 [+0.393, +0.677] better |
| Route 2 minus route 1 (cells on KARST's map only) | +0.264 [+0.160, +0.434] better | +0.291 [+0.265, +0.500] better |
| Route 2 minus neutral (all karyotypes equally fit) | +0.156 [+0.013, +0.381] better | −0.087 [−0.229, +0.106] not decided (not known) |
| Route 2 minus the true landscape | −0.801 [−1.356, −0.635] | −0.779 [−1.250, −0.536] |
| **At KARST's default missegregation rate:** route 2 minus default KARST | +0.430 [+0.360, +0.628] ahead | +0.466 [+0.406, +0.713] ahead |
| Route 2 minus neutral, both at the default rate | −0.074 [−0.104, +0.104] not decided (not known) | −0.106 [−0.291, −0.051] behind |

*First four rows: true missegregation rate given. Above 0: the first forecast is better. Medians over base landscapes, [ ]: 95% interval. At the default rate "ahead" is the strongest word possible.*

**What this does not say.** Route 2 is not shown to beat neutral on the coupled landscapes. At the default rate it is not shown to beat neutral on either set, and on the coupled landscapes it is behind. About two thirds of the distance to the true landscape is left.

## Decisions

1. **Is route 2 the forecast side from now on?**
   - *Yes:* it is frozen as tested. Every later change of the model is read through it. The KARST package itself does not change by this. The plan puts the draft of a package change at its very end, for your separate approval.
   - *No, stay with default KARST:* later changes would be read through a forecast that leaves out starting cells (median share in the forecast: 88% [73, 96] own, 68% [59, 84] coupled).
   - *No, take route 1:* this would be your word, not the test's. Route 1 was not judged, so it would not carry "verified on development data", and later changes would be read through a forecast that leaves out the starting cells off KARST's map. For it speaks: if the selection signal were still measured from all starting cells, route 1 would have been named, and verified. Measured so, the signal of route 2 is −0.056 [−0.141, −0.009] (own) and −0.057 [−0.091, −0.027] (coupled) against default KARST, and a loss of more than 0.03 counts.
   - *Main recommends yes.* The rule you set on 27 December, before these landscapes were opened, decides for route 2.
2. **Which changes of the model (stage 3) are released, and in which order?** Each is its own project with its own stop for you. The plan's price: 150 to 350 CPU-hours each. The findings are those of stage 1 and of the pre-checks, with one from stage 2A where it is named. They are medians over base landscapes for default KARST's fit, first with the true missegregation rate given, then with KARST's default rate.

   | Change, in the plan's default order | What was found | Main recommends |
   | --- | --- | --- |
   | Starting numbers of frequent karyotypes that were absent at the first time point | They carry 4.4% (own) and 2.4% (coupled) of the size of all large steps, the same at both rates; more on own landscapes with a low missegregation rate (13% at 1.1e−4, 10% at the lowest). Their steps are not shown to be recovered worse than the others | not now |
   | Chromosome trend that treats gain and loss apart | **True rate:** opposite a driver event, on the side without cells, the fit is wrongly low in 15 [1, 31] % of the cases (own). By rate this is 1, 16 and 93 %, from 5, 4 and 2 bases: not read. On coupled landscapes there was no case to count. **Default rate:** 0 [0, 3] % (own). There the fault is another one: where cells are missing on one side, large steps have the wrong sign in 28% (own, over the rates together; 8% at 1.1e−4, 56% at 2.2e−3) and 58% (coupled) of the cases, against 0.4% and 17% with the true rate | **first, but only its design note for now** (below) |
   | Prior for large steps, so that they are shrunk less | Of the large steps to karyotypes without a training cell, 20% (own) and 5% (coupled) of the size is recovered with the true rate. With the default rate no recovery is shown over the rates together (own landscapes at 1.1e−4 alone: 9%) | connect it once its own line has passed its gate. I do not read that line's results, so its state is for you to say |
   | Trend for karyotypes outside KARST's map | The plan's condition: this trend joined the forecast, or these karyotypes hold a material share of the error; it sets no line for "material". The trend did not join. Observed karyotypes that the fit leaves out hold 58% (own, over the rates together; 32% at 1.1e−4) and 78% (coupled) of the squared error among karyotypes with cells, but 2.4% and 5.2% of that over all karyotypes scored (default rate: 1.4% and 3.4%). Stage 2A: on the pilot landscapes the forecast with this trend and route 2 had close values: +0.178 and +0.169 (own), +0.413 and +0.419 (coupled), each minus route 1; the two were not compared by a test | not now |
   | More exact average at karyotypes with few cells | The pre-check ended undecided; an exact check would be needed first, and its cost is not known | not now |

   - *Why only the design note for the chromosome trend:* the evidence is mixed, and half of the plan's pass line can show nothing at the default rate. That line asks that the wrongly low cases become fewer, and that the forecast does not get worse. At the default rate there are almost no wrongly low cases. The note would set out what is built and propose a pass line that also counts wrong signs. You decide on it before anything is fitted.
   - *All of the chromosome trend at once:* faster, but with the plan's pass line as it is. Fits of this form exist already, so less has to be computed.
   - *None:* the line ends with the forecast repair, and goes to the final audit and the two drafts (stage 4).
   - *To expect:* every development landscape has now been used, so readings of stage 3 are development readings. Confirmation happens once, on the sealed data, after stage 4 and only with your approval.
   - *Against the trend:* by an earlier record of the plan, this form forecast below neutral on the own landscapes with the old forecast side. Whether that came from the lost starting cells is what the test would show.
3. **When does the waiting confirmation "KARST forecasts better than alfak" run?** It was on hold until this stop.
   - *Wait until stage 3 is finished:* one confirmation then covers fit and forecast together.
   - *Now:* its plan has to be written anew for route 2, and its five open questions answered. If stage 3 changes the fit, it has to be repeated.
   - *Main recommends waiting.* If you release nothing of stage 3, it can come next.

## To know before deciding

- **The word "verified" hangs on two readings of the rules.** One is the way the selection signal is measured (decision 1). The other: each guardrail keeps the reference it was defined with. If every guardrail had to be met against neutral too, neither route would pass. You were told of the second before the landscapes were opened; no ruling of yours stands.
- **The result covers only data sets where default KARST gives a forecast.** 16% of the own and 22% of the coupled ones have none.
- **"New" means not used to choose the routes.** Default KARST, neutral, the true landscape and an early form of the repair had been scored on these landscapes before.
- **By landscape:** against default KARST route 2 has a gain in every class. Against neutral, on the own landscapes, only the isolated-karyotype event has an interval above 0. On the coupled landscapes the interval lies below 0 at coupling −0.50, and, with a driver event, at the strongest coupling and at −0.25.
- **These 20 bases, and the 9 new ones of the controls, are used up.** A further change of the forecast cannot be verified on them.
- **Nothing starts without your word:** stage 3, the sealed data, the confirmation, any commit or push.
