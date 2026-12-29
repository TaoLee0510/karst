# Gate of module M2: should gains and losses get trends of their own?

For Tao. Line UA, 29 December 2026. Author: UA_M2.10; version 2 by the main session after the number check. Report: `report/REP_UA_M2_Ver2.md`. Development simulations only; scored once; recomputed by a second program without a difference.

## The result

**The question.** KARST's default pulls every chromosome step toward one trend per chromosome, the same line for a gain and a loss. The new trend lets gain and loss differ.

Differences are new minus default trend, mean over base landscapes, 99.5% intervals; "rate given" is the missegregation rate told to the fit. *Wrong sign:* a truly large fitness step fitted as beneficial although harmful, or the reverse. *Threshold:* the size from which a true step counts as large in a data set. *Own landscapes:* the study's landscapes with a driver event, true rates 1.1e-4, 4.9e-4, 2.2e-3; *coupled:* the effects of gaining and losing a copy are tied, true rate 4.9e-4; *controls A:* no driver event. *Default rate:* KARST's 5e-5. *Repaired forecast:* the one verified on development data on 27 December.

1. **Verdict: "{{verdict}}".** Five readings of the map are broken; the forecast keeps its rule.
2. **Worse, KARST's default rate given:** wrong signs on large steps, own landscapes {{d1(mp(2,"S","own_pool3","default"))}} points (from {{pc(mp(2,"S","own_pool3","default")$share_default,0)}}), coupled {{d1(mp(2,"S","cpl_old15","default"))}} (from {{pc(mp(2,"S","cpl_old15","default")$share_default,0)}}). Steps off by at least the threshold: own {{d1(mp(2,"W","own_pool3","default"))}}, coupled {{d1(mp(2,"W","cpl_old15","default"))}}. True rate given, own: {{d1(mp(2,"W","own_pool3","true"))}}.
3. **Better by the rule, only with the true rate given, own landscapes:** large steps fitted too low, where a driver event lies only on the side with cells, {{pt(mp(1,"E","own_pool3","true")$diff_mean)}} points, 98.3% interval {{iv(mp(1,"E","own_pool3","true")$lo,mp(1,"E","own_pool3","true")$hi,2)}}. The median is 0: 4 of 11 base landscapes gain, one of them by a single case; the others do not change. This helps a user who knows the rate.
4. **Guardrails:** all hold, two of them just: failed fits are equal in number, which is the bound, and the one-step error in controls A holds by 0.0005 ({{sprintf("%.4f",gr("N-d","one-step error relative to zero, G3 / default","bg-G",dist=1)$value)}}, bound 1.02).
5. **Forecast** (log score, nat per cell, medians, 95%): true rate: no difference, own {{f3(fc("own_pool3","true")$D,fc("own_pool3","true")$lo,fc("own_pool3","true")$hi)}}, coupled {{f3(fc("cpl_old15","true")$D,fc("cpl_old15","true")$lo,fc("cpl_old15","true")$hi)}}. Default rate: own not decided, so not known, {{f3(fc("own_pool3","default")$D,fc("own_pool3","default")$lo,fc("own_pool3","default")$hi)}}; coupled ahead, {{f3(fc("cpl_old15","default")$D,fc("cpl_old15","default")$lo,fc("cpl_old15","default")$hi)}}. "No difference": within 10% of the possible gain, even where the interval does not hold 0; "ahead": above 0, how much is not shown. **A new trend that changes nothing would also pass this rule: it shows no harm, not a benefit.**

## Decisions

**1. Does the new trend become the fit behind the forecast?** The rules stop the module here in every case and leave this to you.

- *Yes:* this goes against the verdict. The repaired forecast then runs on the new trend. With the default rate given, the map has more wrong signs and more steps off by at least the threshold, on own and coupled landscapes; with the true rate given it still has more steps off on the own ones (line 2).
- *No:* the default trend stays behind the repaired forecast. The design note says for a broken reading of this kind: "the module closes; the report names both sides". By your ruling of 24 December the form stays in KARST-next as an option beside the default.
- **Main recommends: no.** With the default rate given, wrong signs become more frequent, and lowering them was one of the hopes for this form. With the true rate given, the forecast's rule finds no difference.

**2. What comes next: does the line go to the plan's last stage now?** For a module that does not pass, neither the frozen rules nor the part of `PLAN_UA_EXEC.md` on the modules names a next module. The plan lists further module steps, then the stack of modules, then the last stage, each only on your release, with a new session after each module gate. `NOTE_UA_M2_Ver3.md` said on 28 December, for the case that this module is closed, that no other change of the model could be started then (the others were set aside at the gate of 27 December, or wait on another line), and named two ways:

- *Yes, the last stage:* recomputation and a final audit of the line, then two drafts for you: the plan for a one-time test on the sealed data, and the specification of the package change. Under 20 CPU-hours. The plan for the test can also carry the waiting confirmation "KARST forecasts better than alfak"; its five open questions would come to you then. Neither draft is carried out without your separate approval.
- *No, wait for the prior for large steps:* it has its own line, and its state is for you to say. The one-time test could then include it. If the test is made first and the prior then changes the fit, the test cannot be repeated on the same data.
- **Main recommends: yes, the last stage,** if the prior for large steps is not close to done. That is the one thing you know better than this line.

**3. Still open from before: a small reading of wrong signs with the package's option `balance_level = "free"`?** The option lets the size of the cloud of rare karyotypes adjust.

- *Yes:* one table from fits already stored for 338 pilot data sets, default rate, under 5 CPU-hours, no rule attached. The coupled landscapes may have too few cases to read. No full repair is to be expected, and KARST's help page warns that the option made fits about a fifth less accurate on its own development landscapes.
- *No:* the fault stays described, not followed up. The new trend does not lower it (line 2).
- **Main recommends: yes.** It is a cheap look at a large fault that is left, and this form of the trend does not lower it.

*Decisions 2 and 3 quote `report/NOTE_UA_M2_Ver3.md`; decision 1 `design/D_UA_M2_RUN_r4.md` part 5 and `design/D_UA_M2_r3.md` part 5.1. Lines "Main recommends" are the main session's, not the rules'.*

Nothing starts without your word.
