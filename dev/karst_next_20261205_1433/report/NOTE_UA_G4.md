# Gate G4: one last test of the forecast, and what goes into the package

For Tao. Line UA, 29 December 2026. Author: main session. Nothing below is carried out without your approval; the two drafts are approved separately.

- **Draft 1, the one-time test:** `design/D_UA_CONFIRM_DRAFT_r2.md`
- **Draft 2, the package change:** `design/D_UA_PACKAGE_DRAFT_r2.md`

## Where the line stands

*Repaired forecast: KARST at the model's own growth level, every starting cell taking part. Candidate: the repaired forecast on the new trend, by your decision of 29 December, against the verdict "does not pass". New trend: every one-copy step of a chromosome has a coefficient of its own. Default rate: KARST's 5e-5, given to the fit when the user does not know the missegregation rate. Own landscapes: the study's, with a driver event; coupled: the effects of gaining and losing a copy are tied. Log score in nat per cell, medians over base landscapes, 95% intervals.*

| Default rate given, development landscapes | Own | Coupled |
|---|---|---|
| Candidate minus default KARST | **+0.389** [+0.332, +0.545] | **+0.513** [+0.430, +0.606] |
| Repaired forecast on the default trend, minus default KARST | **+0.391** [+0.360, +0.465] | **+0.469** [+0.428, +0.552] |
| New trend minus default trend, both repaired | +0.0040 [−0.0052, +0.0113], not decided | +0.0099 [+0.0036, +0.0212], ahead |
| Candidate minus "all karyotypes equally fit" | −0.035 [−0.084, 0.000], not decided | −0.066 [−0.131, −0.044], **behind** |

- **The gain comes from the repair, hardly from the trend.** It stands against default KARST. Against assuming equal fitness there is none when the rate is unknown.
- **The final audit found no conclusion that falls.** Some sentences in delivered reports said too much; the right wordings are in `report/ERRATA_UA_20261229_Ver2.md`. One of them bears on your decision for the new trend: at the default rate no harm to the forecast is shown, but on own landscapes none is excluded.

## Decision 1: the one-time test

**Do we test the repaired forecast once more, on 24 own and 16 coupled base landscapes made new, about 5,000 CPU-hours?** Main recommends **yes**, with one doubt that only you can settle (below).

- **First claim:** the candidate forecasts better than default KARST at the default rate. **Second claim, read after it:** so does the repaired forecast on the default trend. It runs anyway and costs nothing more.
- **Pass line:** on both sets the interval above 0 and the value above 0.12, a third to a quarter of what development showed. The claim itself will probably pass. The chance that all conditions hold as well is not known.
- **It does not settle** whether the new trend helps the forecast. No size of test can show a gain that matters; the difference is too small.
- **The doubt: is the prior for large steps close to done?** It has its own line, and I do not see its state. If it changes the fit after this test, the result no longer speaks for the package's fit, and another test needs new landscapes again. If it is close, wait.

| # | Question | Recommended |
|---|---|---|
| T1 | Make the test? | Yes, unless the prior for large steps is close |
| T2 | New landscapes, or the study's sealed half? | New. The sealed half has no coupled landscapes and stays closed |
| T3 | Size? | 24 own + 16 coupled |
| T4 | Join it with the waiting test "KARST forecasts better than alfak"? | No. Joining saves little and mixes two sets of rules; that test stays on hold |
| **T5** | **Which trend does the package advise for forecasts afterwards?** | **The default trend, unless the new one is shown above 0 on both sets** |

**T5 needs a careful look.** The chance that the new trend is shown above 0 on both sets is about one in ten. **So a yes to T5 will probably take back, for the package's advice, your decision to forecast on the new trend.** The reason for it: the default trend has the better map at the default rate, and one fit then serves map and forecast. If you want the new trend advised in any case, say no to T5; the test stays the same.

## Decision 2: the package change

**Does the package get the repair and the new trend as options, with today's behaviour unchanged bit for bit?** Main recommends **yes, coded only after the test**, because the help page must quote its result. You approve the final specification then.

| # | Question | Recommended |
|---|---|---|
| P1 | Which map is shown beside a forecast on the new trend? | The default map. At the default rate the new one has more large steps with the wrong sign: 38.6% against 32.0% (own), 74.0% against 62.0% (coupled) |
| P2 | Code now, or after the test? | After |
| P3 | A forecast engine inside KARST? | No. KARST cannot run a forecast itself; a helper and an example lead to alfakR |
| P4 | Ship the repair without the new trend, if the test speaks against the trend? | Yes, if the second claim is confirmed |
| P5 | Version? | 1.2.0, after 1.1.4 |

## Decision 3: the option for a free cloud level

**T6: do we read `balance_level = "free"` by a fixed rule on the 23 own development landscapes, at most about 45 CPU-hours?** Main recommends **yes**. It can start at once and does not wait for the test.

- **Why:** in the small reading (`report/REP_UA_BAL_Ver2.md`) it cut wrong signs among large steps from 30.6% to 13.2% (own landscapes, default rate).
- **Why not straight into the test:** where the true rate is near the default, wrong signs rose from 9.4% to 13.8%, on 3 landscapes. The development landscapes hold 8 at that rate, enough to look first.
- **What it can change:** only which map a user sees, not the forecast. If it holds near the default rate too, it joins the test for about 100 CPU-hours.

## How to answer

"All as recommended" is enough; else name the numbers that differ. For T1 please say how far the prior for large steps is. After a yes to T1 the final test plan is written and audited, and **you approve it by its hash before anything runs**. Not asked for: a reading of the candidate on the ten coupled landscapes it has not seen (the test would answer it), any commit, any push.
