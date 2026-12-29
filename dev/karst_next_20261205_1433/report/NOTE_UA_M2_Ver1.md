# The chromosome trend that treats gain and loss apart: test it or close it?

For Tao. Line UA, 28 December 2026. Author: the main session of the line. This is the stop after the design note you released at G2B. Nothing was fitted, forecast or submitted. The note with the mathematics, the proposed test and all sources: `design/D_UA_M2_r2.md`. Another agent audited its first draft and asked for four corrections, all made (`log/UA_M2.1_audit.md`).

## In short

**Main recommends closing this change without a run. The choice is close.** There is little to win for the forecast. If you want the map itself repaired opposite an event, the first step of the test is cheap, and you should take it.

**One thing I should have told you at G2B:** line L2d had already measured most of what this change does. I had not read those reports when I recommended the design note.

## What is known

Today KARST ties the effect of gaining a copy to the effect of losing one. The change unties them. Its fits already exist, from line L2d.

"Next to an event": one of the two neighbours is a driver-event karyotype. "Wrongly low": the fitted value is too low by at least the size of a large step. All rows: own landscapes unless said, true missegregation rate given.

| Question | Result | Speaks |
| --- | --- | --- |
| Fewer karyotypes without cells put wrongly low next to an event? | In a pilot 76 → 53 of 1,507 cases in one set of data, 19 → 26 of 881 in another. A close relative of the form, on all 23 base landscapes: 200 → 162 of 5,488. No difference shown per base landscape in any of the three | for, weakly |
| Error at karyotypes without cells, all of them | 2.4% [1.5, 3.9] larger (pilot) | against |
| The same on coupled landscapes | from 11.5% larger where gain and loss are tied most strongly to 5.4% smaller where they are not | both ways |
| Forecast, with the old forecast side | changes by −1.1% to +2.9% of what could be gained at most | little to win |

**The larger fault is another one, and this change does not aim at it.** At KARST's default missegregation rate, large steps to karyotypes without cells often get the wrong sign: a harmful change is called beneficial.

| Wrong signs among large steps, one side without cells | True rate given | KARST's default rate |
| --- | ---: | ---: |
| Own landscapes, missegregation rate 1.1e−4 (8 base landscapes) | 1% | 8% |
| Own, 4.9e−4 (7) | 4% | 28% |
| Own, 2.2e−3 (8) | 0% | 56% |
| Coupled landscapes, 4.9e−4 (13) | 17% | 58% |

*Medians over base landscapes, for today's KARST.* On own landscapes the wrong rate brings this fault about. On coupled ones it adds to it. The wrong rate shifts the common level of all neighbours, and that level is part of every form of the trend. How many wrong signs the untied form makes is not known. I did not look, so that the pass line could be written without knowing it.

## Decisions

**1. The change itself**

| Option | Price | For | Against |
| --- | ---: | --- | --- |
| **A. Close it now (main recommends)** | 0 | Even a pass is not expected to change the forecast. The form stays in KARST-next as an option beside the default, as you ruled on 24 December | The plan promised it a test |
| B. Read the map once from the stored fits; forecasts only if that passes | 6 to 20 CPU-hours | A rule decides, not an argument; the wrong signs become known | I expect no clear pass |
| C. Map and forecasts at once | about 600 CPU-hours | Faster if the map passes | Pays for forecasts that are not expected to differ |

*The pass line for B:* one fault falls clearly (wrongly low next to an event, or wrong signs at the default rate), no fault rises, and the plan's guardrails hold. I propose the mean over base landscapes, not the median: most of them have so few cases that the median can hardly move.

**2. If A: what comes next?** No change of the model is then left that you have released. The confirmation "KARST forecasts better than alfak" was waiting for this.
   - *Write its plan anew for the repaired forecast, then stop for you (main recommends).* Only a plan; no run, no sealed data.
   - *Wait for the prior for large steps.* It has its own line, and its state is for you to say. If it later changes the fit, the confirmation would have to be repeated.

**3. A small reading outside the plan: does a setting KARST already has make fewer wrong signs at the default rate?** The setting (`balance_level = "free"`) lets the size of the cloud of rare karyotypes adjust. Fits with it are stored for 338 pilot data sets.
   - *Yes (main recommends):* under 5 CPU-hours, one table, no rule attached. It is the cheapest look at the larger fault. The coupled landscapes may have too few cases to read.
   - *No:* the fault stays described, not followed up.
   - *To know:* KARST's help page warns that this setting made fits about a fifth less accurate on its own development landscapes.

Nothing starts without your word, and nothing is committed.
