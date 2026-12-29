# The chromosome trend that treats gain and loss apart: test it or close it?

For Tao. Line UA, 28 December 2026. Author: the main session of the line. This is the stop after the design note you released at G2B. Nothing was fitted, forecast or submitted. The note with the mathematics, the proposed test and all sources: `design/D_UA_M2_r3.md`. Another agent audited its first draft and asked for four corrections, all made (`log/UA_M2.1_audit.md`). A third agent checked the numbers of this note (`log/UA_M2.2_check.md`, `log/UA_M2.2_check_round2.md`); this version has its last corrections.

## In short

**Main recommends closing this change without a run. The choice is close.** There is little to win for the forecast. That rests on the forecast as it was before the repair; this change was never run through the repaired one. If you want the map itself repaired opposite an event, the first step of the test is cheap, and you should take it.

**One thing I should have told you at G2B:** line L2d had already measured most of what this change does. I had not read those reports when I recommended the design note.

## What is known

Today KARST ties the effect of gaining a copy to the effect of losing one. The change unties them. Its fits already exist, from line L2d.

- *Case:* a chromosome of a frequent karyotype where the neighbour with one copy more has cells in the data and the one with one copy less has none, or the other way round.
- *Large step:* a true fitness difference to a neighbour above the data set's threshold. *Wrongly low:* the fitted value is too low by at least that much.
- *Base landscape:* one simulated landscape, used for many data sets. *Coupled:* we set how strongly gain and loss are tied. *Own:* the study's other landscapes.
- *Pilot:* 476 data sets, line L2d's first test of this form. *Close relative:* a form that unties gain and loss for 86% of the cases.

All rows: own landscapes unless said, true missegregation rate given.

| Question | Result | Speaks |
| --- | --- | --- |
| The fault this change is meant for: a driver event only on the side with cells, the side without cells put wrongly low | Close relative, all own landscapes: 163 → 122 of 863 cases (42 repaired, 1 new). The form itself, pilot: 19 → 18 of 93. No difference shown per base landscape | for |
| The same, event on the side with cells, with or without one on the other side | Close relative: 200 → 162 of 5,488 (51 repaired, 13 new). The form itself, pilot: 76 → 53 of 1,507 in one set of data, 19 → 26 of 881 in another. No difference shown per base landscape | for, weakly |
| Error at the side without cells, all cases, not only next to an event | 2.4% [1.5, 3.9] larger (pilot) | against |
| The same on coupled landscapes | 11.5% larger where gain and loss are tied most strongly, 0.3% smaller where they are unrelated (no gain shown), 5.4% smaller at the opposite end. At the side with cells: from 5% larger to up to 10% smaller | both ways |
| Forecast, before the repair | Own landscapes, pilot: −0.02% of what could be gained at most. Coupled: −1.1% to +2.9%, over all forms tried | little to win |

**The larger fault is another one, and this change does not aim at it.** At KARST's default missegregation rate, large steps to karyotypes without cells often get the wrong sign: a harmful change is called beneficial.

| Wrong signs among large steps, one side without cells | True rate given | KARST's default rate |
| --- | ---: | ---: |
| Own landscapes, missegregation rate 1.1e−4 (8 base landscapes) | 1% | 8% |
| Own, 4.9e−4 (7) | 4% | 28% |
| Own, 2.2e−3 (8) | 0% | 56% |
| Coupled landscapes, 4.9e−4 (13) | 17% | 58% |

*Medians over base landscapes, for today's KARST.* On own landscapes the wrong rate brings this fault about. On coupled ones it adds to it. By the model's equations the wrong rate shifts the common level of all neighbours, and that level is part of every form of the trend; this was calculated, not read from fits. How many wrong signs the untied form makes is not known. I did not look, so that the pass line could be written without knowing it.

## Decisions

**1. The change itself**

| Option | Price | For | Against |
| --- | ---: | --- | --- |
| **A. Close it now (main recommends)** | 0 | Even a pass is not expected to change the forecast. The form stays in KARST-next as an option beside the default, as you ruled on 24 December | The plan promised it a test |
| B. Read the map once from the stored fits; forecasts only if that passes | 6 to 20 CPU-hours | A rule decides, not an argument; the wrong signs become known | I expect no clear pass |
| C. Map and forecasts at once | about 600 CPU-hours | Faster if the map passes | Pays for forecasts that are not expected to differ |

*The pass line for B:* one fault falls clearly (wrongly low opposite an event at the true rate, or wrong signs at the default rate), no fault is shown to rise, and the plan's limits on what may get worse hold. I propose the mean over base landscapes, not the median: most have so few wrongly low cases that the median can hardly move. I chose this after seeing that the median showed no change for the close relative, so for this fault the line is not blind. For wrong signs it is.

**2. If A: what comes next?** No other change of the model can be started now.
   - *Go to the plan's last stage (main recommends):* an independent recomputation (done for stage 2B) and a final audit of the line, then two drafts for you. One is the plan for a one-time test on the sealed data, which could also carry the waiting confirmation "KARST forecasts better than alfak" (its five open questions would come to you then). The other is the specification of the package change. Price: under 20 CPU-hours. Neither draft is carried out without your separate approval.
   - *Wait for the prior for large steps.* It has its own line, and its state is for you to say. Waiting lets the one-time test include it. If the test is made first and the prior then changes the fit, the test cannot be repeated on the same data.

**3. A small reading outside the plan: does a setting KARST already has make fewer wrong signs at the default rate?** The setting (`balance_level = "free"`) lets the size of the cloud of rare karyotypes adjust. Fits with it are stored for 338 pilot data sets.
   - *Yes (main recommends):* under 5 CPU-hours, one table, no rule attached. It is the cheapest look at the larger fault. The coupled landscapes may have too few cases to read. Do not expect a full repair: even with this setting only about 5% of the size of the large steps is recovered.
   - *No:* the fault stays described, not followed up.
   - *To know:* KARST's help page warns that this setting made fits about a fifth less accurate on its own development landscapes.

Nothing starts without your word, and nothing is committed.
