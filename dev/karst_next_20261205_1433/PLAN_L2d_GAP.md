# Plan L2d-GAP: where does default KARST lose its forecasts?

Written for Tao by a main session of line L2d, 2026-12-24. **Status: proposed. Not approved.** Nothing is dispatched, no job is submitted.

## 1. The request, as understood

You asked where the main problem of the poor forecasts lies, and for a plan of the small experiment that separates the two causes named in the answer:

- **Reach.** A forecast from a KARST fit starts only with cells whose karyotype the fitted map holds (karyotypes with 10 or more training cells, and those up to two copy steps from them). All other starting cells are dropped, and karyotypes off the map get no share in the forecast.
- **Values.** The fitness values on the map are wrong: large steps are recovered to about a third, small steps are mostly noise.

**Question:** what share of the gap between default KARST and the forecast from the true landscape comes from each? And does a simple repair of the start help?

**Not in this plan:** a change to the karst package, a new fit, a new trend form, a comparison with alfak, a new seed, real data.

## 2. What is known (development simulations)

| Fact | Size | Source |
|---|---|---|
| Gap, true landscape minus default KARST | own landscapes 1.25, coupled 0.61 to 1.44 nat per cell | score tables s2, `a4_cells.tsv`, question C, `gamma` |
| Default KARST minus neutral (all karyotypes equally fit) | −0.28; −0.42 to −0.66 | `a4_place.tsv` |
| Starting cells the default's map holds, 15 old coupled bases, no event | 43% (strongest coupling) to 72% (+0.25); true landscape 100% | `report/REP_L2d_coupling_Ver6.md`, 8.3 |
| Large steps recovered, own landscapes | 0.33; 0.42 where both karyotypes have data | `report/REP_L2d_stage4_Ver2.md`, table of landscape scores |
| Error on small steps against "no difference" | 1.225 (22% larger) | the same table |

The neutral forecast starts with all cells. So "KARST is worse than neutral" mixes both causes. How the gap divides has not been measured.

## 3. Method

Every forecast uses the same engine, the same random seeds, the population's own missegregation rate, and days 11, 26 and 70. Only the map or the start differs.

| Name | Map | Start | State |
|---|---|---|---|
| T | true values, all reference karyotypes | all cells | stored |
| **T-start** | as T | only the cells KARST's map holds | new |
| **T-map** | true values, only on KARST's karyotypes | as T-start | new |
| K | default KARST | as T-start | stored |
| N | equal fitness, all reference karyotypes | all cells | stored |
| **N-map** | equal fitness, only on KARST's karyotypes | as T-start | new |
| **K-filled** | default KARST, plus every starting karyotype that is off the map, at the mean fitted fitness of the starting cells on the map | all cells | new |

**The gap splits exactly, unit by unit:** T − K = (T − T-start) + (T-start − T-map) + (T-map − K) = starting cells lost + cells lost on the way + wrong values.

**Three readings beside:**
- K − N-map: on the same karyotypes and the same start, are KARST's values better than equal fitness?
- K-filled − K: does the repair help? It uses counts and the fit only, no truth, so a user could have it.
- N − N-map: the cost of reach when all values are equal. The size of a part depends on the order in which the parts are taken out; this shows by how much.

**Data:** the six main sets of Amendment 4 (own landscapes with a driver event, 1,502 data sets; coupled landscapes at five strengths, 2,700). New forecasts only where default KARST has one, about 3,300 data sets. All of these data have been used in development: the result is a diagnosis, not a confirmation.

**Rules, fixed before any new forecast**
- Score, units, valid truth: as in `PLAN_L2d_AMENDMENT_4_r4.md`. A unit counts only if all seven forecasts exist.
- Shares: mean over base landscapes of each part, divided by the mean gap, so that they add up to 100%; 95% interval from 10,000 resamples of whole bases. Medians beside.
- Word per set: **mainly reach**, if the interval of (starting cells lost + cells lost on the way) lies above 50%; **mainly values**, if it lies below 50%; else **both, not separated**.
- K-filled against K, and K against N-map: the words of question C (95% interval, margin 10% of the gap). K-filled against N: above, below, not shown to differ.
- Results per landscape set, per rate or level, and per day. No summed counts of wins.

## 4. What each outcome means

| Outcome | What I would propose next |
|---|---|
| mainly reach, and K-filled is better than K | the repair as an option in the forecast step; own plan, package change only with your approval |
| mainly reach, K-filled no better | lost on the way, not at the start: a wider map; new design question |
| mainly values | the fit: large steps shrunk less, small noisy ones more. Line O-L1e works on the first; no second line without your word |
| both | the repair first, because it needs no new fit; then the values |

## 5. Steps

No Fable (your order of 2026-12-20): such steps run on Opus 5.6. The model is the tier used if a step is delegated; short steps stay in the main session.

**Stage 0. Read what is stored (no new forecast)**

| Step | Content | Model, effort |
|---|---|---|
| 0.1 | Starting cells held by KARST's map, per set, rate or level: from the stored unit records, through the split guard; one small job | Sonnet 5.6, medium |
| 0.2 | Told to Tao in chat. No stop: the share alone does not decide the question | main session |

**Stage 1. Code and test**

| Step | Content | Model, effort |
|---|---|---|
| 1.1 | Four new forecast members, task tables, scorer; copies of audited code under new names (`l2d_gap_*`) | Sonnet 5.6, high |
| 1.2 | Tests. With a map that holds everything, T-start and T-map must equal T, N-map must equal N, and K-filled must equal K, bit for bit; the three parts must add up to the gap | Sonnet 5.6, high |
| 1.3 | Audit by another agent; code frozen by hash | Opus 5.6, high |

**Stage 2. Run**

| Step | Content | Model, effort |
|---|---|---|
| 2.1 | Pilot, 80 data sets: checks of 1.2 on real tasks, measured price | Sonnet 5.6, low |
| 2.2 | All forecasts; nothing is scored | Sonnet 5.6, low |

**Stage 3. Result**

| Step | Content | Model, effort |
|---|---|---|
| 3.1 | Score, once | Sonnet 5.6, low |
| 3.2 | Re-computation by other code; no number is told before both agree | Sonnet 5.6, medium |
| 3.3 | Short report, two figures: the split per set and day; K-filled against K and N | Opus 5.6, high |
| 3.4 | Check of every number | Sonnet 5.6, medium |
| 3.5 | **Stop: Tao decides what follows** | Tao |

## 6. Where work stops for you

1. Now: approval of this plan and answers W1 to W4.
2. A test of 1.2 or 2.1 that is not met, or a stored T, N or K that does not come out again.
3. More than 5% failures of one new member.
4. The end, 3.5.

The standing stops of `PLAN_L2d.md` section 11 hold, without the one on cost.

## 7. Size (for the record, not a limit)

About 13,200 forecasts (3,300 data sets × 4).

| New member | Price per forecast, CPU-hours | Expected | Upper |
|---|---|---:|---:|
| T-start | 0.27, as measured for T | 890 | 890 |
| T-map, N-map | 0.04 each; KARST's own forecasts took 0.03 on maps of this size | 260 | 1,780 |
| K-filled | 0.10, assumed between the two | 330 | 890 |
| **All** | | **about 1,500** | **about 3,600** |

Upper: every new member at T's price. Source: `log/L2D_hpc_actual.md`, jobs 25880504 (T: 241 CPU-hours, 899 tasks), 25867965 (forms: 425, 13,780), 25865510 (neutral: 1,150, 3,880). The 400 CPU-hours told in chat on 2026-12-24 covered two members on the 1,980 old coupled data sets only, at an assumed 0.1 each.

## 8. Limits

- The split is measured with this engine, which is not KARST's simulator.
- "Values" holds everything that is wrong on the map: noise, shrinkage, and too few cells. This plan does not divide it further.
- The methods get the true missegregation rate. With the default rate the gap also holds the error of the rate.

## 9. Questions to Tao

| No. | Question | Recommended | Alternative |
|---|---|---|---|
| W1 | Which data? | all six main sets | the coupled sets only: about 60% of the price; nothing is learned for the own landscapes |
| W2 | Test the repair K-filled in the same run? | yes: it is the only part a user could have | no: saves about 330 CPU-hours |
| W3 | 50% as the line for "mainly"? | yes | another line, fixed before the run |
| W4 | Before or after the confirmation of b1 (`log/L2D_CONFIRM_plan_proposed.md`)? | before: if the forecast step is changed afterwards, a confirmation of today's step would have to be made again | after, or side by side |
