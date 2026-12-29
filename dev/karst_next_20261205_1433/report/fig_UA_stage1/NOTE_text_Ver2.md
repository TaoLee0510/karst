# Stop G1: does the main run of stage 2A-1 start, and in which form?

For Tao. Line UA, 25 December 2026. Author: agent `UA_1.7s`, who wrote none of the code, the scoring or the recomputation. Version 2: sentences corrected after the number check; no number in the tables changed. It rests on `report/REP_L2d_gap_Ver2.md` ("the gap report") and `report/REP_UA_stage1_supplement_Ver2.md` ("the supplement"). Development simulations only.

**In short.** The own and the coupled landscapes fall into different rows of the plan's table. Both rows keep stage 2A-1 as planned. The row on the growth level holds through the coupled landscapes only. The row that lets in the extra form of the start holds in both sets. Nothing of stage 2A-1 has been scored. Four decisions are yours; they stand in section 4.

**Words.** *Stage 2A-1:* fixes of the forecast that need no new fit and no tuning: the start of the forecast and its growth level. *Bases:* simulated base landscapes. *Pilot data sets:* the 338 simulated data sets, on the pilot bases, that were drawn for trying things out; the held-out bases are kept for a later check. *Gate:* a stop where you decide.

## 1. The rows of the plan's table

| Row | Own landscapes | Coupled landscapes, read together (15 old bases) |
| --- | --- | --- |
| 1. Mainly lost cells, and the repair is better | {{HOLD("own_pool3",1)}} | {{HOLD("cpl_old15",1)}} |
| 2. Mainly lost cells, but the repair is no better | {{HOLD("own_pool3",2)}} | {{HOLD("cpl_old15",2)}} |
| 3. Mainly values | {{HOLD("own_pool3",3)}} | {{HOLD("cpl_old15",3)}} |
| 4. Both | {{HOLD("own_pool3",4)}} | {{HOLD("cpl_old15",4)}} |
| *rests on: share of lost cells ("reach"), % of the gap* | {{GO(3)}}: {{GO(4)}} | {{IV("split","main","share_ab","p1")}}: {{V("split","main","word")}} |
| *rests on: repair minus default KARST, nat per cell* | {{GO(5)}} | {{cw("main","Kfill-K")}} |
| 5. The growth level is above 10% of neutral's lead (pilot sets) | {{if (G$r5[[1]]) "**yes**" else "no"}}: {{IV("part2","pilot_own_pool3|p2:main","share_level","p1")}} %, {{V("part2","pilot_own_pool3|p2:main","word")}}, {{V("part2","pilot_own_pool3|p2:main","n_bases")}} bases | {{if (G$r5[[2]]) "**yes**" else "no"}}: {{IV("part2","pilot_cpl_old15|p2:main","share_level","p1")}} %, {{V("part2","pilot_cpl_old15|p2:main","word")}}, {{V("part2","pilot_cpl_old15|p2:main","n_bases")}} bases |
| 6. Of the lost starting cells, at least 10% sit on karyotypes that the fit leaves out | {{if (G$r6[1]) "**yes**" else "no"}}: median {{V("rule","own_pool3","median","p1")}} % | {{if (G$r6[2]) "**yes**" else "no"}}: median {{V("rule","cpl_old15","median","p1")}} % |

*[ ]: 95% interval over base landscapes. The repair: default KARST with the missing starting cells added. By the spec, rows 5 and 6 hold if they hold in one of the two sets. Sources: own landscapes, rows 1 to 4: gap report, first page; the rest: supplement, first page and sections 2, 4 and 6.2. The rows were worked out again from the words and agree with the scorer's table. The two control sets do not count for row 5: one is above 10%, the other is not known.*

- **Own landscapes, by rate and day (reach, word):** 1.1e-4: {{GR("rate 1.1e-4")}}; 4.9e-4: {{GR("rate 4.9e-4")}}; 2.2e-3: {{GR("rate 2.2e-3")}}. Day 11: {{GR("day 11")}}; days 26 and 70: "both, not separated".
- **Coupled landscapes, day 70:** reach {{IV("split","day70","share_ab","p1")}} %, "{{V("split","day70","word")}}", with an interval that ends just below the line of 50%; the repair is only "ahead, size open", {{IV("comp","day70|Kfill-K","D","s3")}}; the level part is not known, {{IV("part2","pilot_cpl_old15|p2:day70","share_level","p1")}} % of the lead.

**The two sets fall into different rows, 4 and 1. This note does not settle which one leads.**

## 2. What the plan proposes for the rows that hold, in its words

| Row | Set | The plan's words |
| --- | --- | --- |
| 1 | coupled | "`F1` is the main lever; 2A-1 as planned" |
| 4 | own | "as planned: the start first (no refit needed), then the values" |
| 5 | coupled | "`F4` matters; the level readings of 2A-1 go into the first lines of the report" |
| 6 | both | "`F1c` enters 2A-1" |

`F1` = the forms of the start: all starting cells take part in the forecast. `F4` = the growth level of the forecast. `F1c` = the extra form of the start: the karyotypes that the fit leaves out get different values, from KARST's trend by chromosome copy number, instead of one common value. By the 10% rule **it enters**. The spec expected this line to be met. It shows that the form has cells to act on, not that it helps.

## 3. State and price of stage 2A-1

- **Ready.** The code is frozen and audited by agents who wrote none of it; all made-up tests pass. A timing batch of 40 of the 338 pilot data sets is complete without a failure, and its records count in the main run. Default KARST came out again bit for bit. The extra form of the start has run in tests only, not on pilot data.
- **The propagator** computes expected cell numbers directly instead of by random runs. It passed the check of its rules (5 of 5 toy maps), agrees with a second program by another author (24 of 24 rows), and is closer to the mean of 20 simulation runs than to that of 5 in 39 of 40 data sets, at both growth levels (line: 30); the median ratio of the two distances is 0.49 to 0.52 by day (line for the largest: 0.65). **The third check, same sign as the simulation wherever the simulation separates, is open.** It can only be made at the scoring. If it fails, the plan makes the propagator a side reading that triggers nothing; work then stops, and you decide how a later factor, the forecast averaged over many draws of the fit, is tested and at what cost. If the simulation separates nowhere, the check counts as "not tested", and the propagator stands beside until you decide at gate G2A1.
- **Cells that fall off the map** are reported per form and never put back: median 0.6% to 1.5% of all daughters by day 70, at most 9.2%, in the 40 data sets of the timing batch.
- **Price of the rest:** about 180 CPU-hours for the other 298 data sets; about 250 with the extra form on all 338. About one hour of wall time plus the queue. For information; there is no limit.

## 4. Decisions

1. **Release the main run of stage 2A-1 as planned?**
   - *Yes:* it runs on the pilot data sets, is scored once, recomputed by other code and reported; work then stops at gate G2A1, the stop after this stage.
   - *No:* nothing more is run or scored. Known is then only the repair at KARST's present growth level. Whether the other forms of the start, or the fit's own growth level, score higher stays unknown.
2. **Let the extra form of the start in, as the 10% rule says?**
   - *Yes:* two more arms, one per growth level, on all 338 data sets, for about 66 of the 250 CPU-hours.
   - *No:* this departs from the plan's rule. The form then waits for `M1` in stage 3, the stage that changes the model itself; `M1` is the model module that would put this trend into the package. `M1` is done only if this form joined the configuration or stage 1 shows a material share of the error on those karyotypes, so after a "no" the trend may never be tried.
3. **Put the growth-level readings into the first lines of the 2A-1 report, as the plan says, although only one of the two sets is above the line?**
   - *Yes:* they stand there for both sets, apart.
   - *No:* this departs from the plan: by the spec the row holds when one of the two sets is above 10%. The readings then stand further down; the runs are the same.
4. **Leave open until gate G2A1 which of the two sets leads?** See the two lines under the table of section 1: the reading of both sets changes by day, that of the own landscapes also by rate.
   - *Yes:* both are reported apart, and you decide with the new numbers.
   - *No:* you name the leading set now. Its row then guides what comes after 2A-1: the start as main lever (coupled), or the start and then the values (own).

## 5. To know before deciding

- **Over all days the repair was not shown to beat neutral.** On coupled landscapes it is below ({{IV("comp","main|Kfill-N","D","s3")}}); on own ones it is not known which scores higher ({{trimws(sub("not shown to differ","",GO(6)))}}). Where KARST's map holds no starting cell it is below neutral in both. The all-days reading against neutral differs by rate, kind of event and design: on own landscapes at 2.2e-3 the repair reads "above", and at depth 3 (one of the three numbers of cells per time point) the difference lies above 0 on own landscapes and, at the 11-day interval, on coupled ones (supplement, section 5.1).
- **Few bases.** The coupled and both control pilot sets have exactly 6, the least that can be read. One base without valid values makes a set unreadable. On own landscapes the level share ends close to the 10% line, and 7 of 120 data sets are missing from it.
- **Coupled pilot data:** every KARST map there misses at least one starting karyotype. "Unchanged where nothing is missing" cannot be seen on them.
- **One stop can come during the run (a) and two at its scoring ((b) and the third check of section 3); all go to you.** (a) A mean level not above 0 counts as a failure: 9 of 338 data sets have it at KARST's present level (2.7%; the stop is at 5%), and a form that adds such data sets could reach the stop without a fault of the engine. (b) At the fit's own level the population grows about 3 to 19 times faster than at KARST's present level. Default KARST may score lower at 70 days; if the spec's reversal condition comes true (KARST at the fit's own level reads "worse" than at its present level on both the own and the coupled pilot sets), the program stops.
- **All three forms of the start are tested in turn;** a failed one is skipped (your word of 25 December).
- **All choices of 2A-1 rest on the pilot data sets.** The held-out bases (11 own, 9 coupled) stay closed until stage 2B, the check on them that ends at the stop G2B. All data have been used in development.
- **Recomputed:** another author's program recomputed all 28 tables of the supplement; all compared numbers and words agree. A few columns, counts mostly, were compared with the score tables only. Rows 1 to 4 for own landscapes rest on the gap experiment, which has its own recomputation; it agrees too (`log/gate_l2d_gap_recompute.txt`).

*Section 3, and in section 5 the numbers on failures, growth and held-out bases: `briefs/UA_1.7s_facts_2A.md`, sha256 {{sha("briefs/UA_1.7s_facts_2A.md")}}. Section 5, the repair against neutral: supplement, sections 3 to 5, and gap report, first page and section 3; the own data sets missing from the level share: supplement, first page. The plan's words: `../PLAN_FORECAST_IMPROVEMENT_CLAUDE_20261225.md`, section 6. The supplement: sha256 {{sha("report/REP_UA_stage1_supplement_Ver2.md")}}. Codes for the reader of the tables: KARST's present level = `mean_g0`, the fit's own level = `mean_model`, the propagator = `DET`, its third check = V3.*
