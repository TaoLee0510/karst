# Stop G1: does the main run of stage 2A-1 start, and in which form?

For Tao. Line UA, 25 December 2026. Author: agent `UA_1.7s`, who wrote none of the code, the scoring or the recomputation. It rests on `report/REP_L2d_gap_Ver2.md` ("the gap report") and `report/REP_UA_stage1_supplement_Ver1.md` ("the supplement"). Development simulations only.

**In short.** The own and the coupled landscapes fall into different rows of the plan's table. Both rows keep stage 2A-1 as planned. The row on the growth level holds through the coupled landscapes only. The row that lets in the extra form of the start holds in both sets. Nothing of stage 2A-1 has been scored. Four decisions are yours; they stand in section 4.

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

**The two sets fall into different rows, 4 and 1. This note does not settle which one leads.**

## 2. What the plan proposes for the rows that hold, in its words

| Row | Set | The plan's words |
| --- | --- | --- |
| 1 | coupled | "`F1` is the main lever; 2A-1 as planned" |
| 4 | own | "as planned: the start first (no refit needed), then the values" |
| 5 | coupled | "`F4` matters; the level readings of 2A-1 go into the first lines of the report" |
| 6 | both | "`F1c` enters 2A-1" |

`F1` = the forms of the start: all starting cells take part in the forecast. `F4` = the growth level of the forecast. `F1c` = the extra form of the start: the karyotypes that the fit leaves out get a trend by chromosome copy number instead of one common value. By the 10% rule **it enters**. The spec expected this line to be met. It shows that the form has cells to act on, not that it helps.

## 3. State and price of stage 2A-1

- **Ready.** The code is frozen and audited by agents who wrote none of it; all made-up tests pass. A timing batch of 40 of the 338 pilot data sets is complete without a failure, and its records count in the main run. Default KARST came out again bit for bit. The extra form of the start has run in tests only, not on pilot data.
- **The propagator** computes expected cell numbers directly instead of by random runs. It passed the check of its rules (5 of 5 toy maps), agrees with a second program by another author (24 of 24 rows), and is closer to the mean of 20 simulation runs than to that of 5 in 39 of 40 data sets, at both growth levels (line: 30). **The third check, same sign as the simulation wherever the simulation separates, is open.** It can only be made at the scoring. If it fails, the plan makes the propagator a side reading that triggers nothing.
- **Cells that fall off the map** are reported per form and never put back: median 0.6% to 1.5% of all daughters by day 70, at most 9.2%.
- **Price of the rest:** about 180 CPU-hours for the other 298 data sets; about 250 with the extra form on all 338. About one hour of wall time plus the queue. For information; there is no limit.

## 4. Decisions

1. **Release the main run of stage 2A-1 as planned?**
   - *Yes:* it runs on the pilot data sets, is scored once, recomputed by other code and reported; work then stops at gate G2A1.
   - *No:* nothing more is run or scored. Known is then only the repair at KARST's present growth level. Whether the other forms of the start, or the fit's own growth level, do better stays unknown.
2. **Let the extra form of the start in, as the 10% rule says?**
   - *Yes:* two more arms, one per growth level, on all 338 data sets, for about 66 of the 250 CPU-hours.
   - *No:* this departs from the plan's rule. The form then waits for the module `M1` in stage 3.
3. **Put the growth-level readings into the first lines of the 2A-1 report, although the row holds in one set only?**
   - *Yes:* they stand there for both sets, apart.
   - *No:* they stand further down. The runs are the same.
4. **Leave open until gate G2A1 which of the two sets leads?**
   - *Yes:* both are reported apart, and you decide with the new numbers.
   - *No:* you name the leading set now. Its row then guides what comes after 2A-1: the start as main lever (coupled), or the start and then the values (own).

## 5. To know before deciding

- **The repair was not shown to beat neutral.** On coupled landscapes it is below ({{IV("comp","main|Kfill-N","D","s3")}}); on own ones it is not known which is better ({{trimws(sub("not shown to differ","",GO(6)))}}). Where KARST's map holds no starting cell it is worse than neutral in both.
- **Day 70:** the coupled landscapes read "{{V("split","day70","word")}}" there, with an interval that ends just below the line of 50% ({{IV("split","day70","share_ab","p1")}} %).
- **Few bases.** The coupled and both control pilot sets have exactly 6, the least that can be read. One base without valid values makes a set unreadable. On own landscapes the level share ends close to the 10% line, and 7 of 120 data sets are missing from it.
- **Coupled pilot data:** every KARST map there misses at least one starting karyotype. "Unchanged where nothing is missing" cannot be seen on them.
- **Two stops can come during the run, and both go to you.** (a) A mean level not above 0 counts as a failure: 9 of 338 data sets have it at KARST's present level (2.7%; the stop is at 5%), and a form that adds such data sets could reach the stop without a fault of the engine. (b) At the fit's own level the population grows about 3 to 19 times faster than at KARST's present level. Default KARST may get worse at 70 days; if the spec's reversal condition comes true, the program stops.
- **All three forms of the start are tested in turn;** a failed one is skipped (your word of 25 December).
- **All choices of 2A-1 rest on the pilot data sets.** The held-out bases (11 own, 9 coupled) stay closed until gate G2B. All data have been used in development.
- **Recomputed:** another author's program gives the same numbers and words for every table of the supplement.

*Sections 3 to 5, numbers without a source: `briefs/UA_1.7s_facts_2A.md`, sha256 {{sha("briefs/UA_1.7s_facts_2A.md")}}. The plan's words: `../PLAN_FORECAST_IMPROVEMENT_CLAUDE_20261225.md`, section 6. The supplement: sha256 {{sha("report/REP_UA_stage1_supplement_Ver1.md")}}. Codes for the reader of the tables: KARST's present level = `mean_g0`, the fit's own level = `mean_model`, the propagator = `DET`, its third check = V3.*
