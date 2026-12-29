# Note for gate G2B: the forecast side, and what comes next

For Tao. Line UA, 27 December 2026. Author: the main session of the line. Numbers and sources: `report/REP_UA_stage2B_Ver1.md` ("the report").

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

**What this does not say.** Route 2 is not shown to beat neutral on the coupled landscapes, and at the default rate it is behind neutral there. About two thirds of the distance to the true landscape is left.

## Decisions

1. **Is route 2 the forecast side from now on?**
   - *Yes:* it is frozen as tested. Every later change of the model is read through it. The KARST package itself does not change by this. The plan puts the draft of a package change at the end (gate G4), for your separate approval.
   - *No, stay with default KARST:* later changes would be read through a forecast that leaves out starting cells (median share in the forecast: 88% [73, 96] own, 68% [59, 84] coupled).
   - *No, take route 1:* this would be your word, not the test's. Route 1 was not judged. It would have been named, and verified, if the selection signal were still measured from all starting cells: there route 2 loses against default KARST by −0.056 [−0.141, −0.009] (own) and −0.057 [−0.091, −0.027] (coupled), and more than 0.03 counts as a loss.
   - *Main recommends yes.* The rule you set on 27 December, before these landscapes were opened, decides for route 2.
2. **Which changes of the model (stage 3) are released, and in which order?** Each is its own project with its own stop for you. The plan's price: 150 to 350 CPU-hours each. The findings are those of stage 1 and of the pre-checks, for default KARST's fit.

   | Change, in the plan's default order | What was found | Main recommends |
   | --- | --- | --- |
   | Starting numbers of frequent karyotypes that were absent at the first time point | They carry 4.4% (own) and 2.4% (coupled) of the size of all large steps, and their steps are not shown to be recovered worse than the others | not now |
   | Chromosome trend that treats gain and loss apart | Opposite a driver event, on the side without cells, the fit is wrongly low in 15 [1, 31] % of the cases (own); on coupled landscapes there was no case to count. Fits of this form exist already, so less has to be computed | **release, first** |
   | Prior for large steps, so that they are shrunk less | Of the large steps to karyotypes without a training cell, only 20% (own) and 5% (coupled) of the size is recovered | connect it once its own line has passed its gate. I do not read that line's results, so its state is for you to say |
   | Trend for karyotypes outside KARST's map | The plan's condition: this form joined the forecast, or these karyotypes hold a material share of the error. It did not join, and they hold 2.4% (own) and 5.2% (coupled) of the squared error over all karyotypes | not now |
   | More exact average at karyotypes with few cells | The pre-check ended undecided; an exact check would be needed first, and its cost is not known | not now |

   - *None:* the line ends with the forecast repair, and goes to the final audit and the two drafts (stage 4).
   - *To expect:* every development landscape has now been used, so readings of stage 3 are development readings. Confirmation happens once, on the sealed data, after stage 4 and only with your approval.
   - *Against the trend:* by an earlier record of the plan, this form forecast below neutral on the own landscapes with the old forecast side. Whether that came from the lost starting cells is what the test would show.
3. **When does the waiting confirmation "KARST forecasts better than alfak" run?** It was on hold until this gate.
   - *Wait until stage 3 is finished:* one confirmation then covers fit and forecast together.
   - *Now:* its plan has to be written anew for route 2, and its five open questions answered. If stage 3 changes the fit, it has to be repeated.
   - *Main recommends waiting.* If you release nothing of stage 3, it can come next.

## To know before deciding

- **The word "verified" hangs on two readings of the rules.** One is the way the selection signal is measured (decision 1). The other: each guardrail keeps the reference it was defined with. If every guardrail had to be met against neutral too, neither route would pass. You were told of the second before the landscapes were opened; no ruling of yours stands.
- **The result covers only data sets where default KARST gives a forecast.** 16% of the own and 22% of the coupled ones have none.
- **"New" means not used to choose the routes.** Default KARST, neutral and the true landscape had been scored on these landscapes before.
- **By landscape:** against default KARST route 2 has a gain in every class. Against neutral, on the own landscapes, only the isolated-karyotype event has an interval above 0. On the coupled landscapes the interval lies below 0 at coupling −0.50, and, with a driver event, at the strongest coupling and at −0.25.
- **These 20 bases are used up.** A further change of the forecast cannot be verified on them.
- **Nothing starts without your word:** stage 3, the sealed data, the confirmation, any commit or push.
