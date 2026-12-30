# Gate G4: one last test of the forecast, and what goes into the package

For Tao. Line UA, 29 December 2026. Author: main session; version 4, after two checks by another agent. Nothing below is carried out without your approval; the two drafts are approved separately.

- **Draft 1, the one-time test:** `design/D_UA_CONFIRM_DRAFT_r4.md`
- **Draft 2, the package change:** `design/D_UA_PACKAGE_DRAFT_r4.md`

## Where the line stands

*Repaired forecast: KARST at the model's own growth level, every starting cell taking part. Candidate: the repaired forecast on the new trend, by your decision of 29 December, against the verdict "does not pass". New trend: every one-copy step of a chromosome has a coefficient of its own. Default rate: KARST's 5e-5, used when the user does not know the missegregation rate. Own landscapes: the study's, with a driver event; coupled: the effects of gaining and losing a copy are tied. Log score in nat per cell, medians over base landscapes, 95% intervals. "Ahead" and "behind": the interval leaves out 0. "Worse": also by more than 10% of the possible gain.*

| Development landscapes | Rate given | Own | Coupled |
|---|---|---|---|
| Candidate minus default KARST | default | **+0.389** [+0.332, +0.545] | **+0.513** [+0.430, +0.606] |
| Repaired forecast on the default trend, minus default KARST | default | **+0.391** [+0.360, +0.465] | **+0.469** [+0.428, +0.552] |
| New trend minus default trend, both repaired | default | +0.0040 [−0.0052, +0.0113], not decided | +0.0099 [+0.0036, +0.0212], ahead |
| Candidate minus "all karyotypes equally fit" | default | −0.035 [−0.084, 0.000], not decided | −0.066 [−0.131, −0.044], **behind** |
| The same | true | +0.067 [+0.024, +0.263], ahead | −0.081 [−0.170, −0.044], **worse** |

- **The gain comes from the repair, hardly from the trend.** It stands against default KARST. Against assuming equal fitness no gain is shown when the rate is unknown.
- **The final audit found no conclusion that falls.** Some sentences in delivered reports said too much; the right wordings are in `report/ERRATA_UA_20261229_Ver3.md`. One bears on your decision for the new trend: at the default rate no harm to the forecast is shown, but on own landscapes none is excluded.

## Decision 1: the one-time test

**Do we test the repaired forecast once more, on 24 own and 16 coupled base landscapes made new, about 5,000 CPU-hours?** Main recommends **yes, unless the prior for large steps is close to done.**

- **First claim:** the candidate forecasts better than default KARST at the default rate. **Second claim, read after it:** so does the repaired forecast on the default trend. It runs anyway and costs nothing more.
- **Pass line:** on both sets the interval above 0 and the value above 0.12, a third to a quarter of what development showed. The claim itself will probably pass. The chance that all conditions hold as well is not known.
- **It does not settle** whether the new trend helps the forecast. No size of test can show a gain that matters; the difference is too small.
- **What only you can say:** the prior for large steps has its own line, and I do not see its state. If it changes the fit after this test, the result no longer speaks for the package's fit, and another test needs new landscapes again.

| # | Question | Recommended |
|---|---|---|
| T1 | Make the test? | Yes, unless that prior is close |
| T2 | New landscapes, or the study's sealed half? | New. This departs from the words you approved last time, "on the sealed data": the sealed half has no coupled landscapes and stays closed for its own purpose |
| T3 | Size? | 24 own + 16 coupled |
| T4 | Join it with the waiting test "KARST forecasts better than alfak"? | No. Joining saves little and mixes two sets of rules. That test stays on hold; its five open questions stand in the draft, appendix B |
| **T5** | **Which trend does the package advise for forecasts afterwards?** | **The default trend, unless the new one is shown above 0 at the default rate on both sets** |
| T7 | Read the conditions on the controls, on frequent karyotypes and on missing scores at the default rate, like the claim? Stage 2B read them at the true rate | Yes; the true rate stands beside, without a rule |

**T5 needs a careful look.** The chance that the new trend is shown above 0 on both sets is about one in ten. **So a yes to T5 will probably take back, for the package's advice, your decision to forecast on the new trend.** The reason for it: the default trend has the better map at the default rate, and one fit then serves map and forecast. It needs the second claim confirmed; if that fails, you decide. If you want the new trend advised in any case, say no to T5 (main's reading; the draft names no such way). The test stays the same.

## Decision 2: the package change

**Does the package get the repair and the new trend as options, with today's behaviour unchanged bit for bit?** Main recommends **yes, coded only after the test**, because the help page must quote its result. You approve the final specification then.

| # | Question | Recommended |
|---|---|---|
| P1 | Which map is shown beside a forecast on the new trend? | The default map, exported as today. Price: two fits, and the forecast rests on other values than those shown. Reason: at the default rate the new map has more large steps with the wrong sign, 38.6% against 32.0% (own), 74.0% against 62.0% (coupled). If T5 leads to the default trend, the question stays only for users who ask for the new one |
| P2 | Code now, or after the test? | After |
| P3 | A forecast engine inside KARST? | No. KARST cannot run a forecast itself; a helper and an example lead to alfakR |
| P4 | Ship the repair without the new trend, if the test speaks against the trend? | Yes, if the second claim is confirmed |
| P5 | Version? | 1.2.0, after 1.1.4 |

## Decision 3: the option for a free cloud level

**T6: does KARST's option `balance_level = "free"` join the test, for the map only?** Recommended: **not yet. First read it by a fixed rule on the 23 own development landscapes,** at most about 45 CPU-hours. That reading needs your yes; it can start at once and must end before the test plan is final.

- **For it:** in the small reading (`report/REP_UA_BAL_Ver3.md`) the option cut wrong signs among large steps from 30.6% to 13.2% (own landscapes, default rate).
- **Against it:** where the true rate is near the default, wrong signs rose from 9.4% to 13.8%, on 3 landscapes. If that is the truth, the option misses its own guardrail in 8 or 9 of 10 tests, and the map shown to a user stays as it is. KARST's help page also reports fits about a fifth less accurate with it.
- **What it can change:** which map a user sees, or a line in the help page for users who expect a rate far above the default. Never the forecast. If it also holds near the default rate, it joins the test for about 100 CPU-hours.

## How to answer

"All as recommended", with one word on how far the prior for large steps is, is enough; else name the numbers that differ. After a yes to T1 the final test plan is written and audited, and **you approve it by its hash before anything runs**. Not asked for: any commit, any push, and a reading of the candidate on the ten coupled development landscapes it has not seen; the test uses new ones.
