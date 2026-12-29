# KARST against alfak, by landscape and missegregation rate

## 1. Answer

1. **Where KARST is better.** Up to a rate of 4.9e-4 KARST's fitness error is smaller than alfak's in most comparisons, in all six landscapes with fitness differences, and clearly larger nowhere. Its forecasts are better on similarity in 94 of 132 comparisons (worse in none) and on the log score in 80 of 132 (worse in 2). On the log score this mostly means that KARST loses less: up to 4.9e-4 a forecast that simply assumes no fitness differences beats alfak-dev in 42 of 54 fields and alfak-main in 37 of 51, and KARST in 20 of 54.
2. **Where KARST is worse.** *Signs of fitness differences:* at 2.2e-3 with time points 1 and 2 right less often than alfak in 9 of 10 comparisons, at 4.9e-4 worse only against alfak-main. *Direction of change:* worse in 13 of 69 comparisons at 5e-5 and 1.1e-4, in four landscapes, and in 4 at higher rates; mostly unclear. *Distance moved:* the forecast moves too little while alfak's is mostly about right; KARST is worse in every comparison up to 4.9e-4 in patches and in 8 of 17 in the three variants.
3. **Does it depend on the landscape?** The main result does not: the smaller fitness error is seen in all six. Five things do: the size of that advantage, the lead of the forecast, the direction of change, the signs at 2.2e-3, and how well fitted and true fitness agree one step away.
4. **From which rate on does KARST fail?** Judged by itself, the fitted landscape no longer shows both an error below 1 and signs above chance from 2.2e-3 on, and with time points 1 and 2 already at 4.9e-4. All methods assumed the rate 5e-5, which is 44 times too low at 2.2e-3. In separate runs that were given the true rate KARST's signs are above chance at 2.2e-3 too, but its error one step away is not shown to be below 1; the two sets of runs stand side by side without a test (section 4.4).
5. **Is KARST right by itself?** The fitted landscape is, up to that limit: at 1.1e-4 in all six landscapes, at 5e-5 in three. The forecast is not: it moves 0.31 to 0.85 of the distance that the data move, where a forecast from the true landscape moves 0.66 to 1.00. Against a forecast that assumes no fitness differences it is better only on similarity and often worse on the other two measures: on the log score in 20 of 54 fields up to 4.9e-4 and in all 14 at 2.2e-3, on the direction of change in 17 of 54 and 11 of 14.

**Landscapes.** *Random:* fitness varies by chance but smoothly, over one typical distance (length scale) or several, mixed the same everywhere or in patches (smooth and rugged regions). *Three variants of the patchy landscape:* length scales drawn at random; no height difference between regions; overall strength matched to a reference. *Structured:* fitness follows a rule: additive optimum, pairwise epistasis, dosage balance, competing peaks or multistate NK. *With drivers:* a chromosome event, a context-dependent event or isolated karyotypes change fitness by a factor of 1.3 or 2. *Flat:* no differences.

**How to read.** All data are simulated. The rate is the missegregation rate of the simulation. Each method gets time points 1 and 2, 1 to 4, or 1 and 4 (the three inputs) and forecasts the later ones, up to 8. alfak-dev and alfak-main are the development and the main branch of alfak. "0.76 against 1.41 (80)" = KARST 0.76, alfak 1.41, both on the same 80 populations. Such a value is the mean over the populations of one base landscape (one drawn fitness landscape on which several populations grow), then the median over the base landscapes. *Better* and *worse* are said only when the whole 95% interval of the paired difference is on that side, otherwise *unclear*. A *field* is one landscape, rate, input and version of alfak; in the lists also one measure; where KARST is judged by itself, without the version of alfak.

**Six measures.** Fitted landscape: *fitness error* at observed karyotypes and at karyotypes one step (one chromosome copy) away from them, lower is better, 1 = no better than assuming no differences; *right sign*, share of fitness differences between neighbouring karyotypes with the right sign, 0.5 = chance. Forecast, higher is better: *similarity* to the later data, 1 = same mixture of karyotypes; *log score*; *direction of change*, does the forecast change as the data did, 0 = no relation. Beside them: *distance moved* by the forecast, divided by that of the data; *correlation* of fitted and true fitness over the karyotypes of a population, 1 = perfect, 0 = none.

### The two matrices

**What an entry says.** Three measures are combined into one word. *better:* at least one is better, none is worse. *worse:* at least one is worse, none is better. *mixed:* both occur. *unclear:* neither occurs. *–:* fewer than 6 base landscapes left, cannot be evaluated. One word = the same for all three inputs. Three words = time points 1 and 2 · 1 to 4 · 1 and 4. (The note under the figures calls a whole box of 2 x 3 tiles a field.)

**Fitted landscape:** the two fitness errors and the right sign ([figure](TRJ_fig_Ver2/matrix_fitted_landscape.png)). They do not exist on the flat landscape; its plain errors are in section 2.7.

| Landscape | Against | 5e-5 | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|---|
| Random, one length scale | alfak-dev<br>alfak-main | better<br>better · unclear · unclear | better<br>better | better<br>unclear · better · better | better · – · –<br>– | –<br>– |
| Random, mixed length scales, same mixture everywhere | alfak-dev<br>alfak-main | better<br>– · better · better | better<br>– · better · better | better<br>unclear · unclear · better | mixed · better · better<br>**worse** · **worse** · better | –<br>– |
| Random, mixed length scales in patches | alfak-dev<br>alfak-main | better<br>better | better<br>better | better<br>mixed · better · better | mixed · better · better<br>mixed · better · mixed | –<br>– |
| Three variants of the patchy landscape | alfak-dev<br>alfak-main | better<br>– · better · better | better<br>better | better<br>unclear · better · better | mixed · – · –<br>– | –<br>– |
| Structured landscapes | alfak-dev<br>alfak-main | better<br>better | better<br>better | better<br>**worse** · better · better | mixed · better · better<br>**worse** · **worse** · better | – · **worse** · –<br>– |
| Landscapes with drivers | alfak-dev<br>alfak-main | better<br>better | better<br>better | better<br>mixed · mixed · better | mixed · unclear · better<br>mixed · unclear · better | –<br>– |
| Flat landscape | alfak-dev<br>alfak-main | –<br>– | –<br>– | –<br>– | –<br>– | –<br>– |

**Forecast:** similarity, log score, direction of change ([figure](TRJ_fig_Ver2/matrix_forecast.png)).

| Landscape | Against | 5e-5 | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|---|
| Random, one length scale | alfak-dev<br>alfak-main | better · unclear · better<br>better · unclear · better | unclear · better · better<br>better · unclear · better | better · unclear · better<br>better · unclear · better | better · – · –<br>– | –<br>– |
| Random, mixed length scales, same mixture everywhere | alfak-dev<br>alfak-main | better · **worse** · better<br>– · **worse** · better | mixed · unclear · better<br>– · unclear · unclear | better<br>better | better · unclear · unclear<br>unclear | –<br>– |
| Random, mixed length scales in patches | alfak-dev<br>alfak-main | better · mixed · mixed<br>better · **worse** · better | better<br>better | better · mixed · better<br>better | better · mixed · better<br>better | –<br>– |
| Three variants of the patchy landscape | alfak-dev<br>alfak-main | better · better · **worse**<br>– · unclear · unclear | unclear · unclear · mixed<br>unclear · unclear · better | unclear · unclear · better<br>better · unclear · better | better · – · –<br>– | –<br>– |
| Structured landscapes | alfak-dev<br>alfak-main | mixed · mixed · better<br>unclear · **worse** · better | mixed · better · better<br>better · mixed · better | better<br>better | better<br>better | – · better · –<br>– |
| Landscapes with drivers | alfak-dev<br>alfak-main | better<br>better | better<br>better | better<br>better | better · better · mixed<br>better · better · mixed | –<br>– |
| Flat landscape | alfak-dev<br>alfak-main | mixed<br>– | –<br>– | –<br>– | –<br>– | –<br>– |

### List 1: where KARST is better, and by how much

- **Fitness error:** in most fields up to 4.9e-4 in each of the six landscapes; against alfak-main only in 7 of 14 with the same mixture everywhere and 10 of 18 with one length scale. One step away at 1.1e-4, time points 1 to 4, against alfak-dev: 0.62 against 1.03 (21) one length scale, 0.54 against 1.07 (16) same mixture everywhere, 0.69 against 1.17 (93) patches, 0.70 against 1.17 (17) three variants, 0.58 against 1.18 (107) structured, 0.63 against 1.93 (66) drivers. All rates: section 2.
- **Right sign:** against alfak-dev at 5e-5 and 1.1e-4 in every field, from 0.75 against 0.65 (17) (one length scale, 5e-5, 1 and 4) to 0.88 against 0.43 (107) (structured, 1.1e-4, 1 to 4). Against alfak-main never worse there, and better in all six at 4.9e-4 with 1 and 4.
- **Similarity:** at 5e-5, time points 1 and 2, alfak-dev: 0.55 against 0.13 (91) structured, 0.40 against 0.15 (66) drivers, 0.40 against 0.19 (103) patches; with 1 to 4 the gain is smaller. With drivers better in every field up to 2.2e-3.
- **Log score,** up to 4.9e-4: better in 17 of 18 fields with drivers, 14 of 18 patches, 12 of 18 structured, 8 of 18 one length scale, 7 of 16 same mixture everywhere, 4 of 17 three variants.
- **Direction of change:** only with time points 1 and 2, mainly at 4.9e-4, for example 0.37 against 0.28 (84) in patches, alfak-dev.

### List 2: where KARST is worse, and by how much (all fields, six measures)

- **Fitness error, similarity:** nowhere.
- **Log score:** two fields, both 5e-5, time points 1 to 4, alfak-main: -1.54 against -1.37 (16) same mixture everywhere; -4.27 against -4.60 (76) structured. In the second KARST's value is the higher one, but the median of the paired differences is -0.14, and that decides.
- **Right sign and direction of change:**

| Landscape | Right sign (0.5 = chance) | Direction of change |
|---|---|---|
| Random, one length scale | nowhere | nowhere |
| Random, mixed length scales, same mixture everywhere | 2.2e-3, 1 and 2, alfak-dev: 0.32 against 0.44 (16)<br>2.2e-3, 1 and 2, alfak-main: 0.30 against 0.56 (10)<br>2.2e-3, 1 to 4, alfak-main: 0.43 against 0.52 (15) | 5e-5, 1 to 4, alfak-dev: 0.79 against 0.91 (17)<br>5e-5, 1 to 4, alfak-main: 0.83 against 0.92 (16)<br>1.1e-4, 1 and 2, alfak-dev: 0.45 against 0.74 (12) |
| Random, mixed length scales in patches | 4.9e-4, 1 and 2, alfak-main: 0.52 against 0.64 (82)<br>2.2e-3, 1 and 2, alfak-dev: 0.34 against 0.51 (78)<br>2.2e-3, 1 and 2, alfak-main: 0.34 against 0.57 (38)<br>2.2e-3, 1 and 4, alfak-main: 0.52 against 0.56 (40) | 5e-5, 1 to 4, alfak-dev: 0.52 against 0.66 (117)<br>5e-5, 1 to 4, alfak-main: 0.55 against 0.63 (110)<br>5e-5, 1 and 4, alfak-dev: 0.32 against 0.44 (111)<br>4.9e-4, 1 to 4, alfak-dev: 0.22 against 0.28 (86) †<br>2.2e-3, 1 to 4, alfak-dev: -0.09 against 0.10 (53) † |
| Three variants of the patchy landscape | 2.2e-3, 1 and 2, alfak-dev: 0.36 against 0.53 (12) | 5e-5, 1 and 4, alfak-dev: 0.26 against 0.61 (18)<br>1.1e-4, 1 and 4, alfak-dev: -0.29 against 0.46 (17) |
| Structured landscapes | 4.9e-4, 1 and 2, alfak-main: 0.52 against 0.63 (89)<br>2.2e-3, 1 and 2, alfak-dev: 0.24 against 0.51 (65)<br>2.2e-3, 1 and 2, alfak-main: 0.30 against 0.53 (32)<br>2.2e-3, 1 to 4, alfak-main: 0.42 against 0.58 (57)<br>1e-2, 1 to 4, alfak-dev: 0.17 against 0.49 (9) | 5e-5, 1 and 2, alfak-dev: 0.22 against 0.60 (91)<br>5e-5, 1 to 4, alfak-dev: 0.49 against 0.64 (92)<br>5e-5, 1 to 4, alfak-main: 0.69 against 0.72 (76)<br>1.1e-4, 1 and 2, alfak-dev: 0.31 against 0.56 (100)<br>1.1e-4, 1 to 4, alfak-main: 0.52 against 0.65 (98) |
| Landscapes with drivers | 4.9e-4, 1 and 2, alfak-main: 0.52 against 0.65 (49)<br>4.9e-4, 1 to 4, alfak-main: 0.64 against 0.66 (53)<br>2.2e-3, 1 and 2, alfak-dev: 0.40 against 0.54 (27)<br>2.2e-3, 1 and 2, alfak-main: 0.42 against 0.56 (16) | 2.2e-3, 1 and 4, alfak-dev: -0.18 against 0.22 (22)<br>2.2e-3, 1 and 4, alfak-main: -0.24 against 0.32 (19) † |

  † Becomes unclear when the starting cells whose karyotype is missing from a method's list are held fixed: this loss comes from which karyotypes a method covers, not from forecast skill. The same check turns six unclear fields into better, all with time points 1 and 2 (section 4.5, limit 3). At 2.2e-3 the direction is no reliable measure anyway. Labels are the published ones.
- **Flat landscape, direction of change,** 5e-5, alfak-dev: -0.85 against 0.69 (20), -0.75 against 0.72 (20), -0.76 against 0.63 (20) (three inputs). The population hardly changes there: KARST makes a very small change in the wrong direction and stays near the data (section 2.7).
- **Distance moved** (not one of the six), up to 4.9e-4: worse in 18 of 18 fields in patches, 8 of 17 three variants, 5 of 18 structured, 5 of 18 one length scale, 2 of 16 same mixture everywhere, 0 of 18 drivers; as 0.51 against 1.23 (103) in patches (5e-5, 1 and 2, alfak-dev).

### Does it differ between landscapes?

**In the main result no, in five points yes.** No test between landscapes exists. Three landscapes are small (one length scale, same mixture everywhere, three variants: at most 22 populations per rate); from 1.1e-4 on only 6 to 8 base landscapes are left for the comparison in every field of the variants and the drivers that can be evaluated. There "unclear" comes up more easily, which is not "no advantage".

1. **Size of the advantage.** At 4.9e-4 with time points 1 and 4 KARST's error one step away is alike in all six (0.83 to 0.88); alfak-dev's is 1.12 with one length scale, 1.67 structured, 2.40 in patches and 302 with drivers. The last value rests on 54 populations on 7 base landscapes; one alfak fit that goes far off can lift the mean of a base landscape, so do not read it as the error of a typical population. But it is a median: in at least 4 of the 7 base landscapes alfak-dev's mean error is that large. KARST's error is the smaller one in 51 of the 54.
2. **Lead of the forecast.** Firmest with drivers, weakest in the three small landscapes (log score, list 1).
3. **Direction of change at 5e-5.** Worse than alfak-dev in patches (1 to 4, 1 and 4; 111 to 117 populations) and structured (1 and 2, 1 to 4; 91 to 92). With drivers unclear (66 to 78), but worse for the chromosome event (1 to 4) and the context-dependent event (1 and 4).
4. **Signs at 2.2e-3.** KARST's own share is lowest in the structured landscapes (0.25 to 0.32); with drivers it is slightly above chance with time points 1 to 4 or 1 and 4 (0.55 each).
5. **Correlation of fitted and true fitness,** up to 4.9e-4. At observed karyotypes 0.43 to 0.86 in all six. One step away 0.62 to 0.83 with one length scale, 0.33 to 0.65 structured and with drivers, 0.20 to 0.60 in the variants, 0.14 to 0.54 with mixed length scales (lowest with the same mixture everywhere at 5e-5).

### KARST by itself

"Better than alfak" and "right" are two questions. The table names the rates at which KARST passes, with the whole interval on the good side. Star: not with time points 1 and 2. A bracket behind a rate names the only inputs for which it holds.

| Landscape | Error below 1 (both distances) | Right sign above 0.5 | Correlation one step away: up to 4.9e-4 (at 2.2e-3) | More similar than the forecast without differences | Distance moved, all rates and inputs |
|---|---|---|---|---|---|
| Random, one length scale | 5e-5\*, 1.1e-4, 4.9e-4\* | 5e-5, 1.1e-4, 4.9e-4, 1e-2\* | 0.62 to 0.83 (0.09 to 0.12) | 5e-5, 1.1e-4 | 0.49 to 0.76 |
| Random, mixed length scales, same mixture everywhere | 1.1e-4, 4.9e-4\* | 5e-5, 1.1e-4, 4.9e-4\* | 0.14 to 0.50 (0.17 to 0.34) | 5e-5\*, 1.1e-4 (1 and 2; 1 to 4), 4.9e-4\* | 0.55 to 0.83 |
| Random, mixed length scales in patches | 5e-5\*, 1.1e-4, 4.9e-4\*, 2.2e-3\* | 5e-5, 1.1e-4, 4.9e-4\*, 1e-2 | 0.24 to 0.54 (0.23 to 0.34) | 5e-5, 1.1e-4, 4.9e-4 | 0.43 to 0.67 |
| Three variants of the patchy landscape | 1.1e-4, 4.9e-4\* | 5e-5, 1.1e-4, 4.9e-4\* | 0.20 to 0.60 (0.40 to 0.53) | 5e-5, 1.1e-4 (1 and 2), 4.9e-4\* | 0.31 to 0.63 |
| Structured landscapes | 1.1e-4, 4.9e-4\* | 5e-5, 1.1e-4, 4.9e-4\* | 0.33 to 0.65 (0.07 to 0.22) | 5e-5, 1.1e-4, 4.9e-4\*, 1e-2 (1 to 4) | 0.51 to 0.85 |
| Landscapes with drivers | 5e-5, 1.1e-4, 4.9e-4\* | 5e-5, 1.1e-4, 4.9e-4\*, 2.2e-3\*, 1e-2 | 0.43 to 0.62 (0.18 to 0.29) | 5e-5, 1.1e-4 | 0.44 to 0.69 |
| Flat landscape | does not exist | does not exist | does not exist | nowhere | 0.40 · 0.55 · 0.59 (target 0.72 · 0.48 · 0.48) |

- Up to 4.9e-4 every correlation is above 0; at 2.2e-3 it is 0.06 to 0.29 at observed karyotypes. The gain in similarity over the forecast without differences is +0.008 to +0.22 where it is better; at 2.2e-3 it is worse in 3 of 14 fields.
- **At 2.2e-3** two things must be kept apart. *Failing:* with time points 1 and 2 the signs are below chance in all six. *Cannot be judged:* with one length scale and in the three variants too few populations are left with the other inputs. KARST gives no usable forecast for 80, 125 and 150 of 302 populations (three inputs).
- **At 1e-2** signs above chance in the table do not mean that KARST works again: they are 0.61 to 0.66 beside an error one step away of 1.37 to 2.33, for the 13 to 54 populations with a fit, and a forecast exists for only 4, 9, 2 of 296.
- **Which input?** At 4.9e-4 KARST passes with 1 to 4 and with 1 and 4, not with 1 and 2. The two middle time points of 1 to 4 also help the forecast (section 4.2).

**Tao's judgement** (2026-12-21, on the first report): "These results count as relatively correct" (such a result counts as relatively correct), on three reference points: fitness error below 1 at both distances, right sign above 0.5. These points concern the fitted landscape, not the forecast. All six landscapes pass at 1.1e-4, and at 4.9e-4 except with time points 1 and 2. At 5e-5 three pass: random, one length scale\*; random, mixed length scales in patches\*; landscapes with drivers. At 2.2e-3 and 1e-2 none passes. Fields that do not pass are still reported as not passing.

## 2. Landscape by landscape

Every section has the same form: what the landscape is, KARST against alfak (tables A and B), KARST by itself (tables C and D), populations left (table E), the two page figures, and a reading.

**Notes for all tables**
1. An entry of tables A and B reads "KARST / alfak; difference [95% interval] label". A level is the mean over the populations of one base landscape, then the median over the base landscapes; for forecasts the mean over a population's forecast time points comes first. (Distance moved: the median over all forecast points of a base landscape, then the median over base landscapes.) The difference is the median over base landscapes of the paired differences. It is not the difference of the two levels, and the two need not agree to the last digit; the two can even point in opposite ways: when landscapes differ widely, the middle one of the paired differences is not the difference of the two middle levels. The label follows the difference. Among the six measures this happens in three fields that carry a label: similarity, same mixture everywhere, 2.2e-3, time points 1 and 2, alfak-dev (0.111 against 0.127, difference +0.051, better); log score, structured, 1.1e-4, 1 and 2, alfak-main (-7.32 against -7.25, difference +0.79, better); log score, structured, 5e-5, 1 to 4, alfak-main (-4.27 against -4.60, difference -0.14, worse).
2. Differences are written so that **positive = KARST better**, also for the fitness error (alfak's error minus KARST's).
3. The two versions of alfak give results on different populations. So KARST's value in an alfak-dev row and in an alfak-main row may differ, and alfak-dev and alfak-main cannot be compared with each other from these tables.
4. A field is one landscape, rate, input and version of alfak. "20 (15)" = 20 populations on 15 base landscapes. The base landscape is the unit of the interval. Two numbers in one entry of table A: first for the error at observed karyotypes, then for the other two measures.
5. Tables C and D: **bold** = the whole interval is on the good side of the reference value named in the column head; (!) = the whole interval is on the bad side. Two numbers of populations in table C: first for the three columns at observed karyotypes, then for the other columns. *Value correlation* compares fitted and true fitness values, *order correlation* only their order; 0 = no relation.
6. The *flat landscape's forecast* starts from the same cells but assumes no fitness differences; only chance and missegregation act. The *true landscape's forecast* uses the true fitness and the true rate: the realistic target. *No change* repeats the starting mixture.
7. Forecasts are compared with the data at time points 3 to 8 (input 1 and 2) or 5 to 8 (inputs 1 to 4, and 1 and 4).

**Fitness error one step away, with time points 1 to 4, in all landscapes.** Upper line against alfak-dev, lower line against alfak-main; KARST is better where nothing is added.

| Landscape | 5e-5 | 1.1e-4 | 4.9e-4 | 2.2e-3 |
|---|---|---|---|---|
| Random, one length scale | 0.82 against 1.01 (19)<br>0.76 against 0.67 (19) unclear | 0.62 against 1.03 (21)<br>0.62 against 0.81 (20) | 0.74 against 1.02 (20)<br>0.77 against 0.87 (19) | –<br>– |
| Random, mixed length scales, same mixture everywhere | 0.63 against 1.06 (17)<br>0.61 against 1.02 (16) | 0.54 against 1.07 (16)<br>0.55 against 1.01 (13) | 0.80 against 1.14 (14)<br>0.80 against 0.93 (14) unclear | 1.16 against 1.19 (16) unclear<br>1.05 against 1.08 (15) unclear |
| Random, mixed length scales in patches | 0.79 against 1.13 (117)<br>0.77 against 1.01 (110) | 0.69 against 1.17 (93)<br>0.68 against 1.01 (89) | 0.83 against 1.10 (86)<br>0.84 against 0.98 (85) | 0.96 against 1.09 (62)<br>0.98 against 1.07 (52) |
| Three variants of the patchy landscape | 0.74 against 1.24 (18)<br>0.72 against 1.05 (18) | 0.70 against 1.17 (17)<br>0.68 against 1.03 (17) | 0.81 against 1.14 (16)<br>0.85 against 1.05 (16) | –<br>– |
| Structured landscapes | 0.87 against 1.15 (92)<br>0.78 against 1.04 (76) unclear | 0.58 against 1.18 (107)<br>0.57 against 1.05 (98) | 0.86 against 1.18 (99)<br>0.86 against 1.08 (99) | 1.22 against 1.11 (72) unclear<br>1.13 against 0.99 (57) unclear |
| Landscapes with drivers | 0.72 against 1.22 (78)<br>0.67 against 1.03 (75) | 0.63 against 1.93 (66)<br>0.66 against 1.82 (63) | 0.83 against 6.06 (54)<br>0.85 against 8.59 (53) | 0.94 against 1.05 (25) unclear<br>0.94 against 1.02 (22) unclear |

### 2.1 Random, one length scale

**What it is.** Fitness varies at random from karyotype to karyotype, but smoothly, with one typical distance over which it changes. 17 to 22 populations per rate: a small group.

**Table 2.1 A. Fitted landscape, KARST against alfak.**

| Rate | Time points | Against | Populations (base landscapes) | Fitness error, observed karyotypes | Fitness error, one step away | Right sign |
|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | alfak-dev | 20 (15) | 0.70 / 1.47; +0.58 [0.16, 1.68] better | 0.97 / 1.71; +0.94 [0.31, 1.45] better | 0.74 / 0.56; +0.15 [0.045, 0.21] better |
| 5e-5 | 1 and 2 | alfak-main | 18 (13) | 0.70 / 1.13; +0.32 [0.059, 0.92] better | 0.86 / 1.03; +0.23 [-0.16, 0.49] unclear | 0.78 / 0.77; +0.020 [-0.073, 0.068] unclear |
| 5e-5 | 1 to 4 | alfak-dev | 19 (14) | 0.65 / 0.65; +0.029 [-0.078, 0.23] unclear | 0.82 / 1.01; +0.26 [0.047, 0.42] better | 0.74 / 0.58; +0.13 [0.10, 0.26] better |
| 5e-5 | 1 to 4 | alfak-main | 19 (14) | 0.63 / 0.50; -0.12 [-0.21, 0.022] unclear | 0.76 / 0.67; -0.041 [-0.17, 0.015] unclear | 0.76 / 0.79; -0.019 [-0.057, 0.036] unclear |
| 5e-5 | 1 and 4 | alfak-dev | 17 (12) | 0.68 / 1.68; +1.01 [0.28, 3.28] better | 0.83 / 1.76; +0.98 [0.57, 3.10] better | 0.75 / 0.65; +0.11 [0.032, 0.18] better |
| 5e-5 | 1 and 4 | alfak-main | 16 (12) | 0.67 / 0.94; +0.24 [-0.032, 1.05] unclear | 0.81 / 1.07; +0.39 [-0.066, 0.72] unclear | 0.77 / 0.76; +0.005 [-0.032, 0.048] unclear |
| 1.1e-4 | 1 and 2 | alfak-dev | 15 (13) | 0.67 / 1.15; +0.43 [0.28, 0.65] better | 0.63 / 1.22; +0.58 [0.44, 0.90] better | 0.76 / 0.59; +0.17 [0.12, 0.25] better |
| 1.1e-4 | 1 and 2 | alfak-main | 13 (11) | 0.67 / 1.00; +0.32 [0.11, 0.36] better | 0.64 / 0.94; +0.31 [0.096, 0.37] better | 0.77 / 0.70; +0.075 [-0.0003, 0.11] unclear |
| 1.1e-4 | 1 to 4 | alfak-dev | 21 (16) | 0.63 / 0.93; +0.29 [0.095, 0.41] better | 0.62 / 1.03; +0.43 [0.28, 0.53] better | 0.76 / 0.51; +0.25 [0.18, 0.30] better |
| 1.1e-4 | 1 to 4 | alfak-main | 20 (16) | 0.61 / 0.81; +0.22 [0.037, 0.26] better | 0.62 / 0.81; +0.21 [0.086, 0.39] better | 0.78 / 0.72; +0.049 [0.027, 0.085] better |
| 1.1e-4 | 1 and 4 | alfak-dev | 20 (16) | 0.67 / 1.20; +0.51 [0.14, 0.85] better | 0.67 / 1.29; +0.57 [0.40, 0.95] better | 0.76 / 0.58; +0.20 [0.15, 0.27] better |
| 1.1e-4 | 1 and 4 | alfak-main | 19 (15) | 0.65 / 1.18; +0.51 [0.30, 1.73] better | 0.62 / 1.19; +0.47 [0.009, 1.12] better | 0.78 / 0.69; +0.10 [0.056, 0.11] better |
| 4.9e-4 | 1 and 2 | alfak-dev | 20 (15) | 0.91 / 1.18; +0.26 [-0.23, 1.39] unclear | 1.03 / 1.18; +0.16 [0.052, 0.78] better | 0.54 / 0.51; -0.040 [-0.060, 0.15] unclear |
| 4.9e-4 | 1 and 2 | alfak-main | 17 (13) | 0.90 / 1.20; +0.34 [-0.13, 0.74] unclear | 1.05 / 1.19; +0.18 [-0.25, 0.77] unclear | 0.57 / 0.62; -0.12 [-0.20, 0.068] unclear |
| 4.9e-4 | 1 to 4 | alfak-dev | 20 (15) | 0.81 / 0.98; +0.14 [-0.13, 0.33] unclear | 0.74 / 1.02; +0.22 [0.15, 0.56] better | 0.65 / 0.50; +0.13 [-0.062, 0.29] unclear |
| 4.9e-4 | 1 to 4 | alfak-main | 19 (14) | 0.76 / 0.79; +0.025 [-0.17, 0.19] unclear | 0.77 / 0.87; +0.12 [0.037, 0.19] better | 0.71 / 0.70; -0.004 [-0.049, 0.11] unclear |
| 4.9e-4 | 1 and 4 | alfak-dev | 17 (14) | 0.82 / 1.08; +0.25 [0.085, 152] better | 0.83 / 1.12; +0.43 [0.22, 137] better | 0.66 / 0.54; +0.14 [-0.064, 0.21] unclear |
| 4.9e-4 | 1 and 4 | alfak-main | 15 (12) | 0.82 / 1.77; +0.96 [0.097, 533] better | 0.85 / 1.88; +1.06 [0.16, 411] better | 0.71 / 0.59; +0.12 [0.007, 0.17] better |
| 2.2e-3 | 1 and 2 | alfak-dev | 9 (7) | 1.04 / 1.18; +0.058 [0.012, 0.55] better | 1.28 / 1.16; -0.12 [-3.35, 0.12] unclear | 0.38 / 0.43; -0.037 [-0.26, 0.009] unclear |

Not evaluable, fewer than 6 base landscapes left with both methods. 2.2e-3: alfak-main with every input, and alfak-dev with time points 1 to 4; 1 and 4 (4 to 7 populations left). 1e-2: all inputs, both versions of alfak (0 populations left). Table E shows which method is missing.

**Table 2.1 B. Forecast, KARST against alfak.**

| Rate | Time points | Against | Populations (base landscapes) | Similarity | Log score | Direction of change |
|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | alfak-dev | 20 (15) | 0.45 / 0.14; +0.30 [0.14, 0.36] better | -7.93 / -10.2; +1.83 [0.81, 3.05] better | 0.65 / 0.56; +0.031 [-0.006, 0.14] unclear |
| 5e-5 | 1 and 2 | alfak-main | 18 (13) | 0.44 / 0.24; +0.21 [0.077, 0.31] better | -8.43 / -9.36; +0.80 [0.25, 1.79] better | 0.66 / 0.59; +0.068 [0.001, 0.10] better |
| 5e-5 | 1 to 4 | alfak-dev | 19 (14) | 0.50 / 0.39; +0.095 [-0.001, 0.16] unclear | -6.61 / -5.54; -0.13 [-0.88, 1.19] unclear | 0.41 / 0.57; -0.14 [-0.42, 0.035] unclear |
| 5e-5 | 1 to 4 | alfak-main | 19 (14) | 0.50 / 0.38; +0.032 [-0.036, 0.15] unclear | -6.61 / -5.83; -0.45 [-0.97, 0.80] unclear | 0.41 / 0.49; -0.086 [-0.24, 0.096] unclear |
| 5e-5 | 1 and 4 | alfak-dev | 17 (12) | 0.42 / 0.25; +0.21 [0.063, 0.38] better | -7.36 / -8.62; +0.99 [-0.085, 3.54] unclear | 0.31 / 0.42; -0.081 [-0.28, 0.026] unclear |
| 5e-5 | 1 and 4 | alfak-main | 16 (12) | 0.42 / 0.27; +0.18 [-0.012, 0.33] unclear | -7.36 / -8.50; +0.96 [0.30, 2.94] better | 0.37 / 0.38; -0.053 [-0.21, 0.28] unclear |
| 1.1e-4 | 1 and 2 | alfak-dev | 15 (13) | 0.43 / 0.24; +0.051 [-0.040, 0.20] unclear | -9.14 / -10.6; +0.57 [-0.051, 0.85] unclear | 0.63 / 0.60; +0.018 [-0.078, 0.078] unclear |
| 1.1e-4 | 1 and 2 | alfak-main | 13 (11) | 0.43 / 0.22; +0.059 [-0.011, 0.11] unclear | -9.14 / -10.5; +0.16 [-0.32, 1.50] unclear | 0.63 / 0.46; +0.073 [0.031, 0.17] better |
| 1.1e-4 | 1 to 4 | alfak-dev | 21 (16) | 0.60 / 0.34; +0.21 [0.071, 0.31] better | -5.62 / -6.98; +1.12 [0.13, 1.81] better | 0.54 / 0.37; -0.020 [-0.11, 0.20] unclear |
| 1.1e-4 | 1 to 4 | alfak-main | 20 (16) | 0.59 / 0.52; +0.085 [-0.005, 0.15] unclear | -5.62 / -5.84; +0.075 [-0.042, 0.77] unclear | 0.54 / 0.45; -0.027 [-0.19, 0.16] unclear |
| 1.1e-4 | 1 and 4 | alfak-dev | 20 (16) | 0.60 / 0.25; +0.19 [0.098, 0.42] better | -6.28 / -8.54; +1.38 [0.20, 3.06] better | 0.42 / 0.38; +0.052 [-0.23, 0.30] unclear |
| 1.1e-4 | 1 and 4 | alfak-main | 19 (15) | 0.61 / 0.23; +0.24 [0.044, 0.61] better | -6.28 / -9.66; +1.37 [0.66, 4.07] better | 0.39 / 0.31; +0.040 [-0.25, 0.30] unclear |
| 4.9e-4 | 1 and 2 | alfak-dev | 20 (15) | 0.25 / 0.08; +0.084 [0.014, 0.30] better | -9.92 / -12.9; +0.56 [0.012, 3.28] better | 0.30 / 0.20; +0.13 [0.020, 0.20] better |
| 4.9e-4 | 1 and 2 | alfak-main | 17 (13) | 0.30 / 0.03; +0.17 [-0.002, 0.30] unclear | -9.21 / -12.8; +0.66 [0.007, 4.18] better | 0.30 / 0.26; +0.13 [0.034, 0.20] better |
| 4.9e-4 | 1 to 4 | alfak-dev | 20 (15) | 0.37 / 0.23; +0.028 [-0.003, 0.16] unclear | -8.26 / -12.4; +0.010 [-0.011, 1.09] unclear | -0.01 / 0.05; -0.057 [-0.11, 0.037] unclear |
| 4.9e-4 | 1 to 4 | alfak-main | 19 (14) | 0.39 / 0.24; +0.038 [-0.0003, 0.14] unclear | -7.64 / -7.73; +0.093 [-0.005, 0.67] unclear | 0.09 / 0.08; +0.015 [-0.10, 0.17] unclear |
| 4.9e-4 | 1 and 4 | alfak-dev | 16 (13) | 0.37 / 0.31; +0.027 [0.012, 0.24] better | -7.72 / -11.3; +0.0001 [-0.16, 0.51] unclear | 0.17 / 0.24; -0.20 [-0.22, 0.093] unclear |
| 4.9e-4 | 1 and 4 | alfak-main | 15 (12) | 0.42 / 0.32; +0.030 [0.011, 0.37] better | -7.37 / -10.2; +0.47 [-0.066, 1.94] unclear | 0.17 / 0.14; -0.16 [-0.32, 0.28] unclear |
| 2.2e-3 | 1 and 2 | alfak-dev | 9 (7) | 0.09 / 0.09; +0.004 [0, 0.041] unclear | -12.9 / -12.9; +0.096 [0.0001, 0.26] better | 0.24 / 0.05; +0.060 [-0.009, 0.24] unclear |

Not evaluable, fewer than 6 base landscapes left with both methods. 2.2e-3: alfak-main with every input, and alfak-dev with time points 1 to 4; 1 and 4 (4 to 6 populations left). 1e-2: all inputs, both versions of alfak (0 populations left). Table E shows which method is missing.

**Table 2.1 C. KARST by itself, fitted landscape.**

| Rate | Time points | Populations | Error, observed (below 1) | Error, one step (below 1) | Right sign (above 0.5) | Value correlation, observed | Value correlation, one step | Order correlation, observed | Order correlation, one step |
|---|---|---|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | 20 | **0.70 [0.50, 0.97]** | 0.97 [0.69, 1.32] | **0.74 [0.64, 0.79]** | **0.74 [0.54, 0.86]** | **0.71 [0.39, 0.83]** | **0.80 [0.60, 0.87]** | **0.72 [0.50, 0.85]** |
| 5e-5 | 1 to 4 | 20 | **0.65 [0.61, 0.71]** | **0.79 [0.76, 0.86]** | **0.75 [0.71, 0.79]** | **0.86 [0.82, 0.87]** | **0.83 [0.80, 0.85]** | **0.85 [0.83, 0.88]** | **0.82 [0.79, 0.85]** |
| 5e-5 | 1 and 4 | 20 | **0.68 [0.67, 0.76]** | **0.83 [0.80, 0.89]** | **0.75 [0.69, 0.78]** | **0.85 [0.78, 0.86]** | **0.81 [0.77, 0.83]** | **0.83 [0.80, 0.83]** | **0.81 [0.75, 0.82]** |
| 1.1e-4 | 1 and 2 | 21 | **0.73 [0.60, 0.79]** | **0.69 [0.62, 0.86]** | **0.74 [0.66, 0.78]** | **0.71 [0.60, 0.83]** | **0.62 [0.26, 0.77]** | **0.77 [0.66, 0.84]** | **0.62 [0.36, 0.76]** |
| 1.1e-4 | 1 to 4 | 21 | **0.63 [0.61, 0.65]** | **0.62 [0.58, 0.68]** | **0.76 [0.73, 0.78]** | **0.79 [0.72, 0.82]** | **0.68 [0.45, 0.81]** | **0.76 [0.70, 0.81]** | **0.68 [0.44, 0.80]** |
| 1.1e-4 | 1 and 4 | 21 | **0.67 [0.65, 0.72]** | **0.67 [0.62, 0.73]** | **0.76 [0.74, 0.78]** | **0.81 [0.71, 0.83]** | **0.71 [0.50, 0.85]** | **0.78 [0.71, 0.82]** | **0.70 [0.50, 0.82]** |
| 4.9e-4 | 1 and 2 | 20 | **0.91 [0.77, 0.98]** | 1.03 [0.91, 1.12] | **0.54 [0.50, 0.63]** | **0.63 [0.38, 0.67]** | **0.63 [0.31, 0.75]** | **0.60 [0.40, 0.64]** | **0.63 [0.33, 0.74]** |
| 4.9e-4 | 1 to 4 | 20 | **0.81 [0.77, 0.86]** | **0.74 [0.65, 0.81]** | **0.65 [0.64, 0.72]** | **0.53 [0.47, 0.69]** | **0.74 [0.33, 0.86]** | **0.52 [0.42, 0.66]** | **0.70 [0.35, 0.86]** |
| 4.9e-4 | 1 and 4 | 20 | **0.82 [0.78, 0.87]** | **0.82 [0.62, 0.85]** | **0.66 [0.53, 0.70]** | **0.58 [0.51, 0.72]** | **0.76 [0.37, 0.89]** | **0.55 [0.48, 0.69]** | **0.75 [0.40, 0.85]** |
| 2.2e-3 | 1 and 2 | 16 | 1.04 [1.00, 1.41] | 2.51 [1.13, 5.05] (!) | 0.35 [0.28, 0.43] (!) | **0.10 [0.03, 0.14]** | **0.10 [0.06, 0.35]** | 0.02 [-0.01, 0.18] | **0.15 [0.06, 0.39]** |
| 2.2e-3 | 1 to 4 | 11 | 0.99 [0.95, 1.42] | 1.21 [0.93, 1.28] | 0.61 [0.26, 0.67] | 0.13 [0.00, 0.25] | 0.09 [-0.05, 0.30] | **0.12 [0.05, 0.26]** | 0.09 [-0.05, 0.33] |
| 2.2e-3 | 1 and 4 | 11 | 0.99 [0.95, 1.33] | 1.13 [0.95, 1.26] | 0.60 [0.25, 0.69] | 0.17 [0.00, 0.31] | 0.12 [-0.13, 0.43] | 0.18 [-0.02, 0.33] | 0.11 [-0.14, 0.44] |
| 1e-2 | 1 and 2 | 10 | 1.00 [0.89, 1.37] | 3.00 [1.25, 5.27] (!) | 0.58 [0.32, 0.65] | 0.01 [-0.06, 0.47] | -0.02 [-0.08, 0.47] | 0.06 [-0.14, 0.52] | -0.02 [-0.11, 0.51] |
| 1e-2 | 1 to 4 | 13 | 1.29 [1.09, 4.24] (!) | 1.38 [1.11, 2.80] (!) | **0.61 [0.57, 0.65]** | -0.08 [-0.19, -0.03] (!) | -0.11 [-0.18, 0.00] (!) | 0.04 [-0.21, 0.09] | 0.04 [-0.21, 0.11] |
| 1e-2 | 1 and 4 | 13 | 1.00 [0.98, 1.25] | 1.37 [1.24, 3.77] (!) | **0.62 [0.55, 0.66]** | 0.05 [-0.17, 0.25] | 0.04 [-0.20, 0.24] | 0.10 [-0.35, 0.29] | 0.04 [-0.30, 0.28] |

**Table 2.1 D. KARST by itself, forecast.** The first six value columns are differences, positive = KARST better.

| Rate | Time points | Populations | Similarity, against the flat landscape's forecast | Log score, against it | Direction, against it | Similarity, against no change | Log score, against no change | Direction, against no change | Distance moved by KARST | Reading | Points too far | Distance, flat landscape's forecast | Distance, true landscape's forecast |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | 20 | +0.22 better | +0.061 unclear | -0.18 **worse** | +0.22 better | +0.88 better | +0.65 better | 0.68 [0.51, 0.82] | too little | 10% | 0.12 | 0.95 |
| 5e-5 | 1 to 4 | 20 | +0.11 better | -0.026 unclear | -0.13 **worse** | +0.11 better | +1.07 better | +0.42 better | 0.67 [0.51, 0.71] | too little | 11% | 0.14 | 0.95 |
| 5e-5 | 1 and 4 | 20 | +0.067 better | -0.29 unclear | -0.20 **worse** | +0.069 better | +0.89 better | +0.27 better | 0.49 [0.34, 0.62] | too little | 5% | 0.14 | 0.95 |
| 1.1e-4 | 1 and 2 | 21 | +0.056 better | -0.26 unclear | -0.073 unclear | +0.057 better | +0.55 better | +0.63 better | 0.71 [0.54, 0.86] | too little | 13% | 0.14 | 0.82 |
| 1.1e-4 | 1 to 4 | 21 | +0.12 better | +0.098 unclear | +0.081 unclear | +0.12 better | +1.03 better | +0.54 better | 0.76 [0.50, 0.84] | too little | 1% | 0.13 | 1.00 |
| 1.1e-4 | 1 and 4 | 21 | +0.098 better | -0.099 unclear | -0.078 unclear | +0.10 better | +0.81 better | +0.42 better | 0.56 [0.40, 0.66] | too little | 2% | 0.13 | 1.00 |
| 4.9e-4 | 1 and 2 | 20 | +0.027 unclear | -0.012 unclear | -0.20 unclear | +0.028 unclear | +0.32 unclear | +0.30 better | 0.62 [0.52, 0.81] | too little | 16% | 0.10 | 0.82 |
| 4.9e-4 | 1 to 4 | 20 | +0.021 unclear | -0.37 **worse** | -0.51 unclear | +0.019 unclear | +0.037 unclear | -0.007 unclear | 0.68 [0.54, 0.81] | too little | 10% | 0.10 | 0.89 |
| 4.9e-4 | 1 and 4 | 18 | +0.025 unclear | -0.57 **worse** | -0.47 unclear | +0.025 unclear | +0.069 unclear | +0.073 unclear | 0.60 [0.50, 0.73] | too little | 7% | 0.10 | 0.89 |
| 2.2e-3 | 1 and 2 | 10 | -0.007 unclear | -0.24 **worse** | -0.25 **worse** | -0.007 unclear | -0.048 unclear | +0.15 better | 0.75 [0.50, 1.23] | about right or unclear | 22% | 0.04 | 0.88 |

**Table 2.1 E. Populations left: KARST / alfak-dev / alfak-main.**

| Rate | Simulated | Fitted landscape, time points 1 and 2 | Fitted landscape, time points 1 to 4 | Fitted landscape, time points 1 and 4 | Forecast, time points 1 and 2 | Forecast, time points 1 to 4 | Forecast, time points 1 and 4 |
|---|---|---|---|---|---|---|---|
| 5e-5 | 20 | 20 / 20 / 18 | 20 / 19 / 19 | 20 / 17 / 16 | 20 / 20 / 18 | 20 / 19 / 19 | 20 / 17 / 16 |
| 1.1e-4 | 21 | 21 / 15 / 13 | 21 / 21 / 20 | 21 / 20 / 19 | 21 / 15 / 13 | 21 / 21 / 20 | 21 / 20 / 19 |
| 4.9e-4 | 20 | 20 / 20 / 17 | 20 / 20 / 19 | 20 / 17 / 15 | 20 / 20 / 17 | 20 / 20 / 19 | 18 / 16 / 15 |
| 2.2e-3 | 17 | 16 / 9 / 4 | 11 / 10 / 6 | 11 / 9 / 4 | 10 / 9 / 4 | 7 / 6 / 6 | 4 / 4 / 4 |
| 1e-2 | 22 | 10 / 0 / 0 | 13 / 0 / 0 | 13 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |

Figures: [fitted landscape](TRJ_fig_Ver2/page_random_one_length_scale_fitness.png), [forecast](TRJ_fig_Ver2/page_random_one_length_scale_forecast.png).

**Reading.** At 1.1e-4 KARST's fitness error is better than that of both versions of alfak with every input, for example 0.62 against 0.81 (20 populations) against alfak-main one step away with time points 1 to 4. KARST is worse on none of the six measures in any field; with so few populations many fields are unclear. It has no visible advantage over alfak-main at 5e-5 with time points 1 to 4 (error at observed karyotypes 0.63 against 0.50 (19 populations), unclear). The forecast is better mainly with time points 1 and 2 or 1 and 4, for example similarity 0.45 against 0.14 (20 populations) against alfak-dev at 5e-5 with time points 1 and 2.

**Against assuming no differences** (table D). KARST's forecast beats the one that assumes no fitness differences on similarity at 5e-5, 1.1e-4. On the log score it is worse at 4.9e-4 (1 to 4; 1 and 4), 2.2e-3 (1 and 2), on the direction of change at 5e-5, 2.2e-3 (1 and 2); it is better on neither at any rate. A rate without brackets holds for all three inputs.

**Where it fails.** With time points 1 and 2 at 4.9e-4: error one step away 1.03 [0.91, 1.12], right sign 0.54 [0.50, 0.63]. At 2.2e-3 it is wrong with time points 1 and 2 (right sign 0.35 [0.28, 0.43], error one step away 2.51 [1.13, 5.05]); with the other two inputs 11 of 17 populations have a KARST fit, its intervals contain the reference values, and only 7 and 4 have a forecast: it cannot be said. At 1e-2 the error one step away is above 1 and no method gives a forecast.

### 2.2 Random, mixed length scales, same mixture everywhere

**What it is.** Like 2.1, but several length scales are added up, in the same mixture in every part of the landscape. 13 to 20 populations per rate: a small group.

**Table 2.2 A. Fitted landscape, KARST against alfak.**

| Rate | Time points | Against | Populations (base landscapes) | Fitness error, observed karyotypes | Fitness error, one step away | Right sign |
|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | alfak-dev | 17 (12) | 1.00 / 4.17; +3.05 [2.04, 4.13] better | 0.75 / 2.19; +1.15 [0.98, 1.75] better | 0.77 / 0.55; +0.20 [0.16, 0.27] better |
| 5e-5 | 1 to 4 | alfak-dev | 17 (13) | 0.77 / 1.00; +0.13 [-0.072, 0.33] unclear | 0.63 / 1.06; +0.48 [0.25, 0.52] better | 0.77 / 0.41; +0.36 [0.27, 0.38] better |
| 5e-5 | 1 to 4 | alfak-main | 16 (12) | 0.80 / 0.98; +0.041 [-0.14, 0.25] unclear | 0.61 / 1.02; +0.35 [0.16, 0.49] better | 0.78 / 0.55; +0.22 [0.14, 0.28] better |
| 5e-5 | 1 and 4 | alfak-dev | 14 (10) | 1.12 / 1.96; +0.90 [-0.42, 6.65] unclear | 0.76 / 1.61; +1.00 [0.19, 5.89] better | 0.76 / 0.45; +0.30 [0.24, 0.36] better |
| 5e-5 | 1 and 4 | alfak-main | 10 (8) | 1.16 / 1.35; +0.40 [-0.65, 41.9] unclear | 0.72 / 1.19; +0.47 [-0.038, 39.0] unclear | 0.75 / 0.62; +0.11 [0.042, 0.17] better |
| 1.1e-4 | 1 and 2 | alfak-dev | 12 (9) | 0.72 / 2.17; +1.34 [0.32, 3.53] better | 0.61 / 1.55; +0.84 [0.51, 1.88] better | 0.78 / 0.46; +0.30 [0.24, 0.44] better |
| 1.1e-4 | 1 to 4 | alfak-dev | 16 (12) | 0.60 / 1.06; +0.47 [0.35, 0.57] better | 0.54 / 1.07; +0.59 [0.49, 0.62] better | 0.78 / 0.37; +0.36 [0.27, 0.44] better |
| 1.1e-4 | 1 to 4 | alfak-main | 13 (10) | 0.60 / 1.01; +0.42 [0.31, 0.45] better | 0.55 / 1.01; +0.48 [0.43, 0.55] better | 0.79 / 0.55; +0.23 [0.19, 0.27] better |
| 1.1e-4 | 1 and 4 | alfak-dev | 14 (11) | 0.62 / 1.21; +0.55 [0.46, 1.62] better | 0.53 / 1.19; +0.67 [0.56, 1.25] better | 0.78 / 0.40; +0.35 [0.30, 0.45] better |
| 1.1e-4 | 1 and 4 | alfak-main | 8 (7) | 0.62 / 1.01; +0.43 [0.26, 0.57] better | 0.57 / 1.00; +0.55 [0.42, 0.56] better | 0.79 / 0.59; +0.19 [0.18, 0.22] better |
| 4.9e-4 | 1 and 2 | alfak-dev | 14 (11) | 0.99 / 1.10; +0.11 [0.037, 0.24] better | 1.07 / 1.13; +0.074 [0.042, 0.25] better | 0.52 / 0.41; +0.088 [-0.002, 0.29] unclear |
| 4.9e-4 | 1 and 2 | alfak-main | 14 (11) | 0.98 / 1.02; +0.016 [-0.11, 0.15] unclear | 1.04 / 1.00; -0.052 [-0.17, 0.046] unclear | 0.53 / 0.61; -0.081 [-0.24, 0.024] unclear |
| 4.9e-4 | 1 to 4 | alfak-dev | 14 (11) | 0.82 / 1.09; +0.26 [0.20, 0.31] better | 0.80 / 1.14; +0.30 [0.24, 0.40] better | 0.72 / 0.40; +0.27 [0.21, 0.32] better |
| 4.9e-4 | 1 to 4 | alfak-main | 14 (11) | 0.82 / 0.97; +0.15 [-0.064, 0.24] unclear | 0.80 / 0.93; +0.14 [-0.041, 0.24] unclear | 0.72 / 0.65; +0.15 [-0.070, 0.20] unclear |
| 4.9e-4 | 1 and 4 | alfak-dev | 14 (11) | 0.82 / 1.27; +0.44 [0.35, 0.84] better | 0.83 / 1.31; +0.45 [0.37, 0.77] better | 0.72 / 0.49; +0.18 [0.092, 0.35] better |
| 4.9e-4 | 1 and 4 | alfak-main | 14 (11) | 0.81 / 1.18; +0.31 [0.24, 1.86] better | 0.82 / 1.08; +0.27 [0.15, 1.36] better | 0.75 / 0.62; +0.15 [0.055, 0.20] better |
| 2.2e-3 | 1 and 2 | alfak-dev | 16 (11) | 1.11 / 2.00; +0.92 [0.082, 6.04] better | 1.22 / 1.85; +0.57 [0.081, 3.30] better | 0.32 / 0.44; -0.16 [-0.23, -0.025] **worse** |
| 2.2e-3 | 1 and 2 | alfak-main | 10 (8) | 1.09 / 1.03; -0.048 [-0.15, 0.69] unclear | 1.11 / 1.06; -0.038 [-0.15, 0.21] unclear | 0.30 / 0.56; -0.28 [-0.32, -0.17] **worse** |
| 2.2e-3 | 1 to 4 | alfak-dev | 16 (12) | 1.03 / 1.16; +0.072 [0.052, 0.20] better | 1.16 / 1.19; +0.014 [-0.087, 0.18] unclear | 0.38 / 0.40; -0.041 [-0.094, 0.049] unclear |
| 2.2e-3 | 1 to 4 | alfak-main | 15 (11) | 1.04 / 1.03; -0.019 [-0.052, 0.067] unclear | 1.05 / 1.08; -0.019 [-0.050, 0.083] unclear | 0.43 / 0.52; -0.095 [-0.12, -0.034] **worse** |
| 2.2e-3 | 1 and 4 | alfak-dev | 15 (11) | 1.00 / 4.72; +3.57 [1.08, 437] better | 1.18 / 3.94; +2.55 [0.71, 342] better | 0.36 / 0.51; -0.16 [-0.25, 0.027] unclear |
| 2.2e-3 | 1 and 4 | alfak-main | 8 (6) | 1.01 / 29.7; +28.6 [0.22, 1366] better | 1.03 / 20.7; +19.7 [0.14, 1230] better | 0.45 / 0.53; -0.078 [-0.30, 0.036] unclear |

Not evaluable, fewer than 6 base landscapes left with both methods. 5e-5: alfak-main with time points 1 and 2 (1 population left). 1.1e-4: alfak-main with time points 1 and 2 (4 populations left). 1e-2: all inputs, both versions of alfak (0 populations left). Table E shows which method is missing.

**Table 2.2 B. Forecast, KARST against alfak.**

| Rate | Time points | Against | Populations (base landscapes) | Similarity | Log score | Direction of change |
|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | alfak-dev | 17 (12) | 0.72 / 0.12; +0.56 [0.32, 0.67] better | -4.01 / -9.31; +4.59 [3.38, 5.72] better | -0.09 / 0.59; -0.59 [-1.10, 0.31] unclear |
| 5e-5 | 1 to 4 | alfak-dev | 17 (13) | 0.96 / 0.95; +0.007 [-0.013, 0.026] unclear | -1.58 / -1.57; -0.26 [-0.62, 0.034] unclear | 0.79 / 0.91; -0.051 [-0.58, -0.005] **worse** |
| 5e-5 | 1 to 4 | alfak-main | 16 (12) | 0.97 / 0.96; +0.002 [-0.012, 0.011] unclear | -1.54 / -1.37; -0.28 [-0.83, -0.010] **worse** | 0.83 / 0.92; -0.033 [-0.38, -0.002] **worse** |
| 5e-5 | 1 and 4 | alfak-dev | 14 (10) | 0.92 / 0.43; +0.34 [0.079, 0.60] better | -2.28 / -3.27; +1.39 [0.57, 3.71] better | 0.68 / 0.62; -0.008 [-0.74, 0.27] unclear |
| 5e-5 | 1 and 4 | alfak-main | 10 (8) | 0.92 / 0.45; +0.27 [0.14, 0.68] better | -2.28 / -3.77; +0.95 [0.28, 8.14] better | 0.80 / 0.78; -0.018 [-1.56, 0.12] unclear |
| 1.1e-4 | 1 and 2 | alfak-dev | 12 (9) | 0.96 / 0.10; +0.35 [0.004, 0.97] better | -2.14 / -9.75; +3.26 [-0.69, 9.05] unclear | 0.45 / 0.74; -0.072 [-0.71, -0.011] **worse** |
| 1.1e-4 | 1 to 4 | alfak-dev | 16 (12) | 0.97 / 0.86; +0.0001 [-0.006, 0.40] unclear | -1.91 / -1.99; -0.025 [-0.23, 1.83] unclear | 0.48 / 0.71; -0.24 [-0.70, 0.060] unclear |
| 1.1e-4 | 1 to 4 | alfak-main | 13 (10) | 0.97 / 0.96; +0.002 [-0.066, 0.042] unclear | -1.92 / -1.85; -0.073 [-0.34, 0.076] unclear | 0.58 / 0.71; -0.12 [-0.41, 0.11] unclear |
| 1.1e-4 | 1 and 4 | alfak-dev | 14 (11) | 0.98 / 0.63; +0.19 [0.018, 0.44] better | -1.87 / -3.12; +0.63 [-0.14, 3.24] unclear | 0.36 / 0.59; -0.22 [-0.82, 0.13] unclear |
| 1.1e-4 | 1 and 4 | alfak-main | 8 (7) | 0.96 / 0.93; +0.001 [-0.004, 0.11] unclear | -2.19 / -2.19; -0.058 [-0.15, 0.93] unclear | 0.41 / 0.48; -0.088 [-0.71, 0.27] unclear |
| 4.9e-4 | 1 and 2 | alfak-dev | 14 (11) | 0.41 / 0.36; +0.14 [0.006, 0.19] better | -9.20 / -9.41; +0.28 [-0.028, 1.22] unclear | 0.45 / 0.38; +0.18 [-0.012, 0.29] unclear |
| 4.9e-4 | 1 and 2 | alfak-main | 14 (11) | 0.41 / 0.43; +0.047 [-0.042, 0.11] unclear | -9.20 / -9.56; +0.26 [0.021, 0.54] better | 0.45 / 0.24; +0.11 [0.011, 0.37] better |
| 4.9e-4 | 1 to 4 | alfak-dev | 14 (11) | 0.69 / 0.61; +0.056 [0.007, 0.16] better | -7.41 / -7.53; +0.15 [-0.031, 0.54] unclear | 0.46 / 0.57; -0.087 [-0.23, 0.17] unclear |
| 4.9e-4 | 1 to 4 | alfak-main | 14 (11) | 0.69 / 0.65; +0.024 [0.006, 0.19] better | -7.41 / -7.48; +0.10 [0.025, 0.60] better | 0.46 / 0.59; -0.039 [-0.26, 0.11] unclear |
| 4.9e-4 | 1 and 4 | alfak-dev | 14 (11) | 0.65 / 0.27; +0.17 [0.047, 0.40] better | -7.79 / -10.1; +0.61 [0.31, 2.14] better | 0.20 / 0.41; -0.075 [-1.18, 0.13] unclear |
| 4.9e-4 | 1 and 4 | alfak-main | 14 (11) | 0.65 / 0.22; +0.36 [0.017, 0.50] better | -7.79 / -9.97; +1.43 [0.28, 3.23] better | 0.20 / 0.24; -0.046 [-0.53, 0.10] unclear |
| 2.2e-3 | 1 and 2 | alfak-dev | 16 (11) | 0.11 / 0.13; +0.051 [0.001, 0.17] better | -14.1 / -14.2; +0.14 [0.013, 0.51] better | 0.19 / 0.08; +0.051 [0.001, 0.15] better |
| 2.2e-3 | 1 and 2 | alfak-main | 10 (8) | 0.15 / 0.10; +0.049 [-0.024, 0.097] unclear | -14.0 / -14.0; +0.026 [-0.022, 0.39] unclear | 0.16 / 0.08; +0.055 [-0.015, 0.21] unclear |
| 2.2e-3 | 1 to 4 | alfak-dev | 16 (12) | 0.27 / 0.16; +0.003 [-0.001, 0.10] unclear | -13.4 / -13.7; +0.0002 [-0.005, 0.077] unclear | -0.01 / -0.01; +0.0002 [-0.044, 0.023] unclear |
| 2.2e-3 | 1 to 4 | alfak-main | 15 (11) | 0.29 / 0.13; +0.005 [-0.004, 0.15] unclear | -13.1 / -13.0; +0.017 [-0.001, 0.11] unclear | -0.02 / 0.00; -0.014 [-0.040, 0.024] unclear |
| 2.2e-3 | 1 and 4 | alfak-dev | 15 (11) | 0.25 / 0.12; +0.018 [-0.023, 0.12] unclear | -13.6 / -13.6; +0.0002 [-0.17, 0.072] unclear | 0.00 / 0.04; -0.12 [-0.24, 0.037] unclear |
| 2.2e-3 | 1 and 4 | alfak-main | 8 (6) | 0.37 / 0.21; +0.048 [-0.035, 0.43] unclear | -12.8 / -13.0; +0.062 [-0.17, 1.93] unclear | -0.07 / 0.04; -0.086 [-0.17, 0.49] unclear |

Not evaluable, fewer than 6 base landscapes left with both methods. 5e-5: alfak-main with time points 1 and 2 (1 population left). 1.1e-4: alfak-main with time points 1 and 2 (4 populations left). 1e-2: all inputs, both versions of alfak (0 populations left). Table E shows which method is missing.

**Table 2.2 C. KARST by itself, fitted landscape.**

| Rate | Time points | Populations | Error, observed (below 1) | Error, one step (below 1) | Right sign (above 0.5) | Value correlation, observed | Value correlation, one step | Order correlation, observed | Order correlation, one step |
|---|---|---|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | 20 | 0.99 [0.76, 1.22] | **0.67 [0.57, 0.95]** | **0.77 [0.75, 0.77]** | **0.49 [0.40, 0.71]** | **0.14 [0.08, 0.24]** | **0.55 [0.41, 0.61]** | **0.21 [0.18, 0.35]** |
| 5e-5 | 1 to 4 | 20 | 0.77 [0.73, 1.04] | **0.63 [0.55, 0.83]** | **0.77 [0.74, 0.78]** | **0.52 [0.45, 0.72]** | **0.20 [0.14, 0.38]** | **0.61 [0.58, 0.66]** | **0.33 [0.27, 0.42]** |
| 5e-5 | 1 and 4 | 20 | 1.03 [0.82, 1.19] | **0.70 [0.60, 0.79]** | **0.77 [0.74, 0.79]** | **0.52 [0.50, 0.67]** | **0.22 [0.17, 0.33]** | **0.67 [0.63, 0.76]** | **0.32 [0.28, 0.33]** |
| 1.1e-4 | 1 and 2 | 16 | **0.73 [0.66, 0.75]** | **0.61 [0.56, 0.62]** | **0.78 [0.76, 0.80]** | **0.58 [0.44, 0.66]** | **0.34 [0.20, 0.38]** | **0.65 [0.53, 0.76]** | **0.37 [0.28, 0.47]** |
| 1.1e-4 | 1 to 4 | 16 | **0.60 [0.51, 0.70]** | **0.54 [0.45, 0.60]** | **0.78 [0.75, 0.79]** | **0.61 [0.47, 0.69]** | **0.33 [0.21, 0.41]** | **0.60 [0.48, 0.69]** | **0.35 [0.23, 0.39]** |
| 1.1e-4 | 1 and 4 | 16 | **0.62 [0.54, 0.73]** | **0.54 [0.46, 0.59]** | **0.78 [0.76, 0.81]** | **0.62 [0.52, 0.70]** | **0.32 [0.24, 0.43]** | **0.67 [0.60, 0.72]** | **0.36 [0.28, 0.43]** |
| 4.9e-4 | 1 and 2 | 14 | 0.99 [0.97, 1.03] | 1.07 [0.97, 1.11] | 0.52 [0.42, 0.61] | **0.53 [0.41, 0.57]** | **0.40 [0.21, 0.56]** | **0.55 [0.35, 0.57]** | **0.39 [0.22, 0.56]** |
| 4.9e-4 | 1 to 4 | 14 | **0.82 [0.78, 0.85]** | **0.80 [0.79, 0.86]** | **0.72 [0.61, 0.75]** | **0.57 [0.45, 0.65]** | **0.47 [0.34, 0.63]** | **0.57 [0.46, 0.59]** | **0.48 [0.35, 0.58]** |
| 4.9e-4 | 1 and 4 | 14 | **0.82 [0.81, 0.85]** | **0.83 [0.78, 0.86]** | **0.72 [0.61, 0.76]** | **0.59 [0.55, 0.70]** | **0.50 [0.36, 0.71]** | **0.60 [0.51, 0.67]** | **0.49 [0.35, 0.71]** |
| 2.2e-3 | 1 and 2 | 17 | 1.10 [1.08, 1.24] (!) | 1.22 [1.15, 1.69] (!) | 0.32 [0.25, 0.34] (!) | **0.17 [0.05, 0.26]** | **0.17 [0.07, 0.25]** | **0.18 [0.03, 0.27]** | **0.19 [0.07, 0.28]** |
| 2.2e-3 | 1 to 4 | 16 | 1.03 [0.98, 1.07] | 1.16 [1.02, 1.37] (!) | 0.38 [0.34, 0.45] (!) | **0.22 [0.13, 0.33]** | **0.28 [0.19, 0.46]** | **0.21 [0.06, 0.30]** | **0.28 [0.20, 0.48]** |
| 2.2e-3 | 1 and 4 | 16 | 1.02 [0.97, 1.10] | 1.19 [1.03, 1.36] (!) | 0.37 [0.32, 0.46] (!) | **0.24 [0.18, 0.40]** | **0.34 [0.23, 0.52]** | **0.26 [0.10, 0.37]** | **0.34 [0.24, 0.54]** |
| 1e-2 | 1 and 2 | 9 | 1.02 [1.01, 1.07] (!) | 6.60 [1.28, 12.1] (!) | 0.58 [0.34, 0.61] | 0.03 [-0.09, 0.12] | 0.10 [-0.10, 0.15] | 0.05 [-0.04, 0.18] | 0.11 [-0.13, 0.20] |

**Table 2.2 D. KARST by itself, forecast.** The first six value columns are differences, positive = KARST better.

| Rate | Time points | Populations | Similarity, against the flat landscape's forecast | Log score, against it | Direction, against it | Similarity, against no change | Log score, against no change | Direction, against no change | Distance moved by KARST | Reading | Points too far | Distance, flat landscape's forecast | Distance, true landscape's forecast |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | 20 | +0.043 unclear | -0.010 unclear | -0.55 unclear | +0.042 unclear | +0.72 better | +0.071 unclear | 0.63 [0.13, 0.83] | too little | 18% | 0.24 | 0.96 |
| 5e-5 | 1 to 4 | 20 | +0.095 better | +0.10 unclear | +0.29 unclear | +0.096 better | +0.24 unclear | +0.79 better | 0.74 [0.47, 0.87] | too little | 18% | 0.22 | 0.97 |
| 5e-5 | 1 and 4 | 20 | +0.097 better | -0.007 unclear | +0.29 unclear | +0.10 better | +0.13 unclear | +0.69 better | 0.75 [0.47, 0.84] | too little | 9% | 0.22 | 0.97 |
| 1.1e-4 | 1 and 2 | 16 | +0.19 better | -0.098 unclear | +0.10 unclear | +0.19 better | +0.52 better | +0.62 unclear | 0.72 [0.52, 0.92] | too little | 9% | 0.27 | 0.99 |
| 1.1e-4 | 1 to 4 | 16 | +0.011 better | -0.078 unclear | +0.20 unclear | +0.011 better | +0.26 better | +0.48 unclear | 0.70 [0.48, 0.85] | too little | 11% | 0.40 | 0.83 |
| 1.1e-4 | 1 and 4 | 16 | +0.002 unclear | -0.18 **worse** | -0.12 unclear | +0.002 unclear | +0.17 better | +0.21 unclear | 0.63 [0.47, 0.85] | too little | 9% | 0.40 | 0.83 |
| 4.9e-4 | 1 and 2 | 14 | +0.044 unclear | -0.17 unclear | +0.015 unclear | +0.045 unclear | +0.55 better | +0.45 better | 0.64 [0.38, 0.77] | too little | 6% | 0.10 | 0.87 |
| 4.9e-4 | 1 to 4 | 14 | +0.17 better | -0.30 unclear | +0.044 unclear | +0.17 better | +0.54 better | +0.46 better | 0.64 [0.51, 0.75] | too little | 2% | 0.08 | 0.91 |
| 4.9e-4 | 1 and 4 | 14 | +0.080 better | -0.57 **worse** | -0.22 unclear | +0.080 better | +0.33 better | +0.20 unclear | 0.59 [0.39, 0.66] | too little | 0% | 0.08 | 0.91 |
| 2.2e-3 | 1 and 2 | 17 | -0.002 unclear | -0.079 **worse** | -0.41 **worse** | -0.001 unclear | +0.11 unclear | +0.16 better | 0.55 [0.39, 0.67] | too little | 6% | 0.05 | 0.71 |
| 2.2e-3 | 1 to 4 | 16 | -0.039 **worse** | -0.34 **worse** | -0.49 **worse** | -0.038 **worse** | -0.11 unclear | -0.010 unclear | 0.81 [0.64, 0.83] | too little | 16% | 0.04 | 0.83 |
| 2.2e-3 | 1 and 4 | 16 | -0.043 **worse** | -0.68 **worse** | -0.49 **worse** | -0.042 **worse** | -0.44 unclear | -0.009 unclear | 0.83 [0.70, 0.85] | too little | 19% | 0.04 | 0.83 |

**Table 2.2 E. Populations left: KARST / alfak-dev / alfak-main.**

| Rate | Simulated | Fitted landscape, time points 1 and 2 | Fitted landscape, time points 1 to 4 | Fitted landscape, time points 1 and 4 | Forecast, time points 1 and 2 | Forecast, time points 1 to 4 | Forecast, time points 1 and 4 |
|---|---|---|---|---|---|---|---|
| 5e-5 | 20 | 20 / 17 / 1 | 20 / 17 / 16 | 20 / 14 / 10 | 20 / 17 / 1 | 20 / 17 / 16 | 20 / 14 / 10 |
| 1.1e-4 | 16 | 16 / 12 / 4 | 16 / 16 / 13 | 16 / 14 / 8 | 16 / 12 / 4 | 16 / 16 / 13 | 16 / 14 / 8 |
| 4.9e-4 | 14 | 14 / 14 / 14 | 14 / 14 / 14 | 14 / 14 / 14 | 14 / 14 / 14 | 14 / 14 / 14 | 14 / 14 / 14 |
| 2.2e-3 | 17 | 17 / 16 / 10 | 16 / 17 / 15 | 16 / 16 / 8 | 17 / 16 / 10 | 16 / 16 / 15 | 16 / 15 / 8 |
| 1e-2 | 13 | 9 / 0 / 0 | 4 / 0 / 0 | 4 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |

Figures: [fitted landscape](TRJ_fig_Ver2/page_random_mixed_length_scales_same_mixture_everywhere_fitness.png), [forecast](TRJ_fig_Ver2/page_random_mixed_length_scales_same_mixture_everywhere_forecast.png).

**Reading.** At 1.1e-4 KARST is better on all three fitness measures in every field that can be evaluated; one step away its error is 0.54 against 1.07 (16 populations) against alfak-dev with time points 1 to 4. The forecast is weakest at 5e-5 with time points 1 to 4: the direction of change is worse than both versions of alfak (0.79 against 0.91 (17), 0.83 against 0.92 (16)) and the log score worse than alfak-main's (-1.54 against -1.37 (16)), while the similarity is about equal (0.96 against 0.95 (17) alfak-dev). The direction is also worse at 1.1e-4 with time points 1 and 2 (0.45 against 0.74 (12) alfak-dev). The right sign is worse than alfak's in 3 fields: 2.2e-3, 1 and 2, alfak-dev 0.32 against 0.44 (16); 2.2e-3, 1 and 2, alfak-main 0.30 against 0.56 (10); 2.2e-3, 1 to 4, alfak-main 0.43 against 0.52 (15).

**Against assuming no differences** (table D). KARST's forecast beats the one that assumes no fitness differences on similarity at 5e-5 (1 to 4; 1 and 4), 1.1e-4 (1 and 2; 1 to 4), 4.9e-4 (1 to 4; 1 and 4), and is worse at 2.2e-3 (1 to 4; 1 and 4). On the log score it is worse at 1.1e-4 (1 and 4), 4.9e-4 (1 and 4), 2.2e-3, on the direction of change at 2.2e-3; it is better on neither at any rate. A rate without brackets holds for all three inputs.

**Where it fails.** At 5e-5 the error at observed karyotypes is not shown to be below 1 with any input (0.99 [0.76, 1.22], 0.77 [0.73, 1.04], 1.03 [0.82, 1.19]). At 4.9e-4 it fails with time points 1 and 2 (right sign 0.52 [0.42, 0.61]). At 2.2e-3 it is wrong with every input: right sign 0.32 to 0.38, error one step away above 1; all four correlations are still above 0 (0.17 to 0.34), a weak overall order, but between neighbours KARST is wrong more often than right. At 1e-2 9, 4 and 4 of 13 populations have a KARST fit, none a forecast.

### 2.3 Random, mixed length scales in patches

**What it is.** Several length scales again, but the mixture differs from region to region: smooth regions and rugged ones. 86 to 120 populations per rate: the largest random group, so its results are the firmest of the four.

**Table 2.3 A. Fitted landscape, KARST against alfak.**

| Rate | Time points | Against | Populations (base landscapes) | Fitness error, observed karyotypes | Fitness error, one step away | Right sign |
|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | alfak-dev | 101 (42), 103 (43) | 0.88 / 1.60; +0.68 [0.41, 1.11] better | 0.85 / 1.53; +0.64 [0.50, 0.93] better | 0.70 / 0.52; +0.19 [0.12, 0.22] better |
| 5e-5 | 1 and 2 | alfak-main | 66 (31), 67 (32) | 0.83 / 1.05; +0.20 [0.048, 0.40] better | 0.80 / 1.07; +0.35 [0.21, 0.44] better | 0.72 / 0.67; +0.040 [0.012, 0.071] better |
| 5e-5 | 1 to 4 | alfak-dev | 117 (45) | 0.76 / 0.92; +0.065 [0.031, 0.21] better | 0.79 / 1.13; +0.38 [0.31, 0.44] better | 0.70 / 0.48; +0.22 [0.18, 0.24] better |
| 5e-5 | 1 to 4 | alfak-main | 110 (44) | 0.76 / 0.86; +0.013 [-0.069, 0.12] unclear | 0.77 / 1.01; +0.28 [0.19, 0.32] better | 0.71 / 0.64; +0.070 [0.054, 0.088] better |
| 5e-5 | 1 and 4 | alfak-dev | 111 (44) | 0.84 / 1.60; +0.84 [0.30, 1.60] better | 0.82 / 1.46; +0.63 [0.49, 1.57] better | 0.71 / 0.52; +0.18 [0.16, 0.21] better |
| 5e-5 | 1 and 4 | alfak-main | 99 (42) | 0.81 / 1.09; +0.25 [0.14, 0.76] better | 0.78 / 1.24; +0.47 [0.30, 0.82] better | 0.72 / 0.66; +0.063 [0.019, 0.092] better |
| 1.1e-4 | 1 and 2 | alfak-dev | 80 (33) | 0.77 / 1.43; +0.68 [0.54, 0.80] better | 0.76 / 1.41; +0.67 [0.61, 0.98] better | 0.71 / 0.49; +0.20 [0.16, 0.26] better |
| 1.1e-4 | 1 and 2 | alfak-main | 63 (27) | 0.73 / 1.11; +0.44 [0.29, 0.55] better | 0.72 / 1.11; +0.40 [0.35, 0.47] better | 0.73 / 0.65; +0.074 [0.042, 0.086] better |
| 1.1e-4 | 1 to 4 | alfak-dev | 93 (36) | 0.68 / 1.02; +0.35 [0.25, 0.42] better | 0.69 / 1.17; +0.53 [0.43, 0.57] better | 0.72 / 0.46; +0.24 [0.20, 0.28] better |
| 1.1e-4 | 1 to 4 | alfak-main | 89 (35) | 0.67 / 0.89; +0.20 [0.075, 0.29] better | 0.68 / 1.01; +0.30 [0.24, 0.39] better | 0.74 / 0.63; +0.083 [0.053, 0.11] better |
| 1.1e-4 | 1 and 4 | alfak-dev | 89 (35) | 0.74 / 1.80; +1.11 [0.76, 1.54] better | 0.74 / 1.71; +0.94 [0.73, 1.53] better | 0.72 / 0.52; +0.20 [0.16, 0.25] better |
| 1.1e-4 | 1 and 4 | alfak-main | 85 (34) | 0.72 / 2.01; +1.32 [0.69, 2.75] better | 0.74 / 1.66; +1.06 [0.65, 2.65] better | 0.74 / 0.63; +0.10 [0.081, 0.13] better |
| 4.9e-4 | 1 and 2 | alfak-dev | 84 (33) | 0.93 / 1.36; +0.37 [0.27, 0.63] better | 1.02 / 1.43; +0.40 [0.22, 0.45] better | 0.50 / 0.48; +0.032 [0.017, 0.062] better |
| 4.9e-4 | 1 and 2 | alfak-main | 82 (33) | 0.94 / 1.15; +0.31 [0.14, 0.56] better | 1.03 / 1.13; +0.12 [0.058, 0.29] better | 0.52 / 0.64; -0.11 [-0.15, -0.068] **worse** |
| 4.9e-4 | 1 to 4 | alfak-dev | 86 (33) | 0.83 / 1.00; +0.14 [0.13, 0.21] better | 0.83 / 1.10; +0.28 [0.22, 0.36] better | 0.65 / 0.48; +0.16 [0.13, 0.21] better |
| 4.9e-4 | 1 to 4 | alfak-main | 85 (33) | 0.79 / 0.82; +0.026 [-0.027, 0.13] unclear | 0.84 / 0.98; +0.11 [0.041, 0.18] better | 0.69 / 0.66; +0.028 [0.005, 0.054] better |
| 4.9e-4 | 1 and 4 | alfak-dev | 86 (33) | 0.85 / 2.20; +1.40 [0.48, 38.3] better | 0.86 / 2.40; +1.54 [0.54, 30.3] better | 0.65 / 0.53; +0.13 [0.088, 0.16] better |
| 4.9e-4 | 1 and 4 | alfak-main | 83 (33) | 0.83 / 37.9; +37.0 [0.51, 612] better | 0.86 / 29.4; +28.5 [0.44, 427] better | 0.70 / 0.60; +0.092 [0.049, 0.12] better |
| 2.2e-3 | 1 and 2 | alfak-dev | 78 (29) | 1.02 / 1.82; +0.84 [0.43, 5.02] better | 1.41 / 1.64; +0.40 [0.002, 2.98] better | 0.34 / 0.51; -0.19 [-0.23, -0.16] **worse** |
| 2.2e-3 | 1 and 2 | alfak-main | 38 (20) | 1.07 / 2.44; +1.18 [0.049, 27.6] better | 1.11 / 2.05; +0.77 [0.029, 15.7] better | 0.34 / 0.57; -0.27 [-0.28, -0.22] **worse** |
| 2.2e-3 | 1 to 4 | alfak-dev | 62 (24) | 0.97 / 1.06; +0.094 [0.053, 4.83] better | 0.96 / 1.09; +0.25 [0.091, 3.59] better | 0.48 / 0.50; -0.025 [-0.17, 0.13] unclear |
| 2.2e-3 | 1 to 4 | alfak-main | 52 (22) | 0.96 / 1.03; +0.094 [0.020, 3.75] better | 0.98 / 1.07; +0.088 [0.029, 2.25] better | 0.51 / 0.56; -0.059 [-0.097, 0.001] unclear |
| 2.2e-3 | 1 and 4 | alfak-dev | 61 (23) | 0.96 / 2.02; +1.07 [0.098, 200] better | 0.94 / 1.54; +0.63 [0.15, 156] better | 0.48 / 0.53; -0.034 [-0.19, 0.067] unclear |
| 2.2e-3 | 1 and 4 | alfak-main | 40 (20) | 0.97 / 5.35; +4.41 [0.23, 441] better | 0.98 / 3.73; +2.74 [0.16, 353] better | 0.52 / 0.56; -0.036 [-0.11, -0.001] **worse** |

Not evaluable, fewer than 6 base landscapes left with both methods. 1e-2: all inputs, both versions of alfak (0 populations left). Table E shows which method is missing.

**Table 2.3 B. Forecast, KARST against alfak.**

| Rate | Time points | Against | Populations (base landscapes) | Similarity | Log score | Direction of change |
|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | alfak-dev | 103 (43) | 0.40 / 0.19; +0.16 [0.068, 0.23] better | -7.21 / -9.12; +0.91 [0.36, 1.45] better | 0.51 / 0.59; -0.045 [-0.27, 0.018] unclear |
| 5e-5 | 1 and 2 | alfak-main | 67 (32) | 0.37 / 0.24; +0.067 [0.006, 0.16] better | -7.84 / -9.15; +0.37 [-0.050, 1.14] unclear | 0.62 / 0.58; -0.057 [-0.12, 0.022] unclear |
| 5e-5 | 1 to 4 | alfak-dev | 117 (45) | 0.69 / 0.63; +0.047 [0.007, 0.071] better | -4.51 / -4.87; +0.039 [-0.21, 0.38] unclear | 0.52 / 0.66; -0.13 [-0.19, -0.013] **worse** |
| 5e-5 | 1 to 4 | alfak-main | 110 (44) | 0.68 / 0.63; +0.009 [-0.002, 0.060] unclear | -4.67 / -4.96; -0.054 [-0.17, 0.079] unclear | 0.55 / 0.63; -0.043 [-0.11, -0.006] **worse** |
| 5e-5 | 1 and 4 | alfak-dev | 111 (44) | 0.61 / 0.33; +0.18 [0.093, 0.27] better | -5.01 / -6.76; +1.27 [0.55, 2.04] better | 0.32 / 0.44; -0.067 [-0.32, -0.011] **worse** |
| 5e-5 | 1 and 4 | alfak-main | 99 (42) | 0.59 / 0.38; +0.12 [0.086, 0.24] better | -4.56 / -6.64; +1.10 [0.43, 1.73] better | 0.34 / 0.46; -0.073 [-0.24, 0.048] unclear |
| 1.1e-4 | 1 and 2 | alfak-dev | 80 (33) | 0.35 / 0.13; +0.16 [0.095, 0.24] better | -8.33 / -10.6; +1.10 [0.69, 2.21] better | 0.52 / 0.58; -0.045 [-0.091, 0.038] unclear |
| 1.1e-4 | 1 and 2 | alfak-main | 63 (27) | 0.33 / 0.22; +0.084 [0.047, 0.17] better | -8.37 / -9.86; +0.70 [0.35, 1.18] better | 0.47 / 0.49; -0.017 [-0.057, 0.090] unclear |
| 1.1e-4 | 1 to 4 | alfak-dev | 93 (36) | 0.65 / 0.47; +0.090 [0.018, 0.18] better | -5.98 / -6.87; +0.16 [0.025, 1.55] better | 0.46 / 0.53; -0.046 [-0.23, 0.062] unclear |
| 1.1e-4 | 1 to 4 | alfak-main | 89 (35) | 0.65 / 0.50; +0.046 [0.001, 0.088] better | -6.26 / -6.65; +0.16 [-0.015, 0.72] unclear | 0.45 / 0.51; -0.080 [-0.21, 0.019] unclear |
| 1.1e-4 | 1 and 4 | alfak-dev | 89 (35) | 0.61 / 0.19; +0.20 [0.10, 0.33] better | -6.10 / -9.16; +1.37 [0.50, 2.90] better | 0.26 / 0.43; -0.17 [-0.36, 0.095] unclear |
| 1.1e-4 | 1 and 4 | alfak-main | 85 (34) | 0.61 / 0.23; +0.21 [0.16, 0.29] better | -6.24 / -8.69; +1.58 [0.69, 2.90] better | 0.25 / 0.36; -0.10 [-0.43, 0.063] unclear |
| 4.9e-4 | 1 and 2 | alfak-dev | 84 (33) | 0.19 / 0.10; +0.085 [0.062, 0.11] better | -11.0 / -12.1; +0.88 [0.42, 1.17] better | 0.37 / 0.28; +0.11 [0.047, 0.13] better |
| 4.9e-4 | 1 and 2 | alfak-main | 82 (33) | 0.18 / 0.07; +0.10 [0.068, 0.14] better | -11.0 / -12.1; +1.02 [0.36, 1.73] better | 0.37 / 0.25; +0.12 [0.074, 0.15] better |
| 4.9e-4 | 1 to 4 | alfak-dev | 86 (33) | 0.62 / 0.30; +0.14 [0.081, 0.22] better | -7.79 / -9.55; +0.58 [0.29, 1.22] better | 0.22 / 0.28; -0.11 [-0.18, -0.011] **worse** |
| 4.9e-4 | 1 to 4 | alfak-main | 85 (33) | 0.46 / 0.29; +0.13 [0.070, 0.21] better | -7.79 / -9.71; +0.53 [0.23, 0.96] better | 0.26 / 0.27; -0.022 [-0.15, 0.073] unclear |
| 4.9e-4 | 1 and 4 | alfak-dev | 85 (33) | 0.44 / 0.23; +0.19 [0.095, 0.26] better | -7.79 / -9.57; +0.97 [0.60, 1.40] better | 0.14 / 0.19; -0.17 [-0.24, 0.028] unclear |
| 4.9e-4 | 1 and 4 | alfak-main | 83 (33) | 0.43 / 0.17; +0.18 [0.12, 0.28] better | -7.79 / -11.5; +0.98 [0.53, 2.30] better | 0.14 / 0.18; -0.18 [-0.26, 0.069] unclear |
| 2.2e-3 | 1 and 2 | alfak-dev | 76 (28) | 0.07 / 0.02; +0.005 [0, 0.052] unclear | -14.4 / -14.6; +0.002 [<0.0001, 0.30] better | 0.08 / 0.02; +0.055 [0.013, 0.11] better |
| 2.2e-3 | 1 and 2 | alfak-main | 38 (20) | 0.13 / 0.04; +0.037 [0.008, 0.10] better | -14.0 / -14.3; +0.18 [0.030, 0.54] better | 0.12 / 0.06; +0.080 [0.005, 0.12] better |
| 2.2e-3 | 1 to 4 | alfak-dev | 53 (22) | 0.41 / 0.13; +0.12 [0.012, 0.31] better | -13.0 / -13.9; +0.17 [0.015, 0.90] better | -0.09 / 0.10; -0.13 [-0.24, -0.034] **worse** |
| 2.2e-3 | 1 to 4 | alfak-main | 49 (21) | 0.51 / 0.11; +0.17 [0.017, 0.37] better | -11.8 / -13.6; +0.23 [-0.0001, 1.21] unclear | -0.07 / 0.07; -0.037 [-0.22, 0.007] unclear |
| 2.2e-3 | 1 and 4 | alfak-dev | 46 (19) | 0.50 / 0.30; +0.048 [0.007, 0.43] better | -12.5 / -12.4; -0.0001 [-0.048, 1.75] unclear | -0.11 / 0.04; -0.092 [-0.46, 0.018] unclear |
| 2.2e-3 | 1 and 4 | alfak-main | 37 (18) | 0.64 / 0.28; +0.086 [0.007, 0.41] better | -9.65 / -11.9; +0.19 [0.003, 1.75] better | -0.10 / 0.03; -0.11 [-0.29, 0.044] unclear |

Not evaluable, fewer than 6 base landscapes left with both methods. 1e-2: all inputs, both versions of alfak (0 populations left). Table E shows which method is missing.

**Table 2.3 C. KARST by itself, fitted landscape.**

| Rate | Time points | Populations | Error, observed (below 1) | Error, one step (below 1) | Right sign (above 0.5) | Value correlation, observed | Value correlation, one step | Order correlation, observed | Order correlation, one step |
|---|---|---|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | 118, 120 | 0.89 [0.80, 1.05] | 0.85 [0.80, 1.02] | **0.70 [0.67, 0.71]** | **0.59 [0.49, 0.61]** | **0.24 [0.14, 0.33]** | **0.61 [0.53, 0.67]** | **0.37 [0.21, 0.46]** |
| 5e-5 | 1 to 4 | 120 | **0.76 [0.74, 0.81]** | **0.78 [0.72, 0.87]** | **0.70 [0.69, 0.71]** | **0.70 [0.65, 0.74]** | **0.48 [0.39, 0.51]** | **0.73 [0.68, 0.77]** | **0.51 [0.43, 0.57]** |
| 5e-5 | 1 and 4 | 120 | **0.84 [0.80, 0.89]** | **0.82 [0.77, 0.90]** | **0.71 [0.69, 0.73]** | **0.68 [0.60, 0.73]** | **0.45 [0.33, 0.51]** | **0.72 [0.67, 0.78]** | **0.50 [0.39, 0.57]** |
| 1.1e-4 | 1 and 2 | 94 | **0.78 [0.68, 0.82]** | **0.76 [0.71, 0.83]** | **0.71 [0.68, 0.73]** | **0.63 [0.55, 0.67]** | **0.35 [0.31, 0.42]** | **0.66 [0.60, 0.69]** | **0.41 [0.36, 0.46]** |
| 1.1e-4 | 1 to 4 | 94 | **0.68 [0.66, 0.69]** | **0.69 [0.64, 0.74]** | **0.72 [0.71, 0.73]** | **0.73 [0.67, 0.78]** | **0.51 [0.43, 0.56]** | **0.75 [0.69, 0.78]** | **0.53 [0.47, 0.58]** |
| 1.1e-4 | 1 and 4 | 94 | **0.73 [0.71, 0.75]** | **0.74 [0.70, 0.80]** | **0.72 [0.71, 0.74]** | **0.75 [0.69, 0.79]** | **0.54 [0.44, 0.60]** | **0.75 [0.72, 0.77]** | **0.57 [0.49, 0.63]** |
| 4.9e-4 | 1 and 2 | 86 | **0.94 [0.90, 0.97]** | 1.04 [1.00, 1.14] | 0.50 [0.46, 0.56] | **0.49 [0.39, 0.58]** | **0.38 [0.34, 0.50]** | **0.51 [0.41, 0.57]** | **0.43 [0.34, 0.49]** |
| 4.9e-4 | 1 to 4 | 86 | **0.83 [0.79, 0.84]** | **0.83 [0.80, 0.85]** | **0.65 [0.62, 0.68]** | **0.62 [0.52, 0.66]** | **0.44 [0.35, 0.53]** | **0.52 [0.41, 0.61]** | **0.45 [0.35, 0.53]** |
| 4.9e-4 | 1 and 4 | 86 | **0.85 [0.84, 0.87]** | **0.86 [0.84, 0.88]** | **0.65 [0.62, 0.67]** | **0.68 [0.62, 0.72]** | **0.51 [0.48, 0.61]** | **0.62 [0.42, 0.65]** | **0.52 [0.44, 0.55]** |
| 2.2e-3 | 1 and 2 | 87 | 1.02 [1.00, 1.06] | 1.42 [1.23, 2.02] (!) | 0.33 [0.31, 0.35] (!) | **0.10 [0.07, 0.21]** | **0.23 [0.10, 0.40]** | 0.07 [-0.02, 0.17] | **0.26 [0.11, 0.41]** |
| 2.2e-3 | 1 to 4 | 67 | **0.97 [0.94, 0.98]** | **0.96 [0.91, 1.00]** | 0.48 [0.35, 0.57] | **0.21 [0.09, 0.28]** | **0.27 [0.12, 0.43]** | 0.03 [-0.10, 0.18] | **0.29 [0.12, 0.44]** |
| 2.2e-3 | 1 and 4 | 67 | **0.96 [0.95, 0.97]** | **0.95 [0.91, 0.97]** | 0.47 [0.38, 0.57] | **0.24 [0.10, 0.35]** | **0.34 [0.13, 0.53]** | 0.09 [-0.07, 0.20] | **0.34 [0.14, 0.52]** |
| 1e-2 | 1 and 2 | 54 | 0.98 [0.95, 1.02] | 1.98 [1.50, 2.82] (!) | **0.64 [0.63, 0.65]** | **0.26 [0.13, 0.34]** | **0.19 [0.12, 0.31]** | **0.30 [0.10, 0.42]** | **0.23 [0.13, 0.39]** |
| 1e-2 | 1 to 4 | 51 | 2.01 [1.83, 2.18] (!) | 1.45 [1.33, 1.59] (!) | **0.63 [0.62, 0.65]** | 0.04 [-0.04, 0.07] | 0.03 [-0.07, 0.06] | **0.18 [0.13, 0.21]** | **0.14 [0.10, 0.17]** |
| 1e-2 | 1 and 4 | 51 | **0.96 [0.94, 0.98]** | 1.85 [1.71, 1.98] (!) | **0.66 [0.64, 0.67]** | **0.40 [0.32, 0.66]** | **0.40 [0.23, 0.60]** | **0.45 [0.31, 0.64]** | **0.39 [0.26, 0.58]** |

**Table 2.3 D. KARST by itself, forecast.** The first six value columns are differences, positive = KARST better.

| Rate | Time points | Populations | Similarity, against the flat landscape's forecast | Log score, against it | Direction, against it | Similarity, against no change | Log score, against no change | Direction, against no change | Distance moved by KARST | Reading | Points too far | Distance, flat landscape's forecast | Distance, true landscape's forecast |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | 120 | +0.057 better | -0.24 unclear | -0.20 **worse** | +0.058 better | +0.44 better | +0.56 better | 0.53 [0.47, 0.55] | too little | 5% | 0.15 | 0.95 |
| 5e-5 | 1 to 4 | 120 | +0.15 better | -0.091 unclear | -0.004 unclear | +0.15 better | +0.69 better | +0.52 better | 0.65 [0.59, 0.72] | too little | 6% | 0.15 | 0.98 |
| 5e-5 | 1 and 4 | 120 | +0.078 better | -0.34 **worse** | -0.15 **worse** | +0.077 better | +0.41 better | +0.29 better | 0.43 [0.34, 0.52] | too little | 2% | 0.15 | 0.98 |
| 1.1e-4 | 1 and 2 | 94 | +0.071 better | -0.052 unclear | -0.18 **worse** | +0.072 better | +0.75 better | +0.50 better | 0.55 [0.47, 0.63] | too little | 7% | 0.12 | 0.92 |
| 1.1e-4 | 1 to 4 | 94 | +0.083 better | -0.085 **worse** | -0.041 unclear | +0.084 better | +0.52 better | +0.46 better | 0.59 [0.46, 0.72] | too little | 7% | 0.14 | 0.95 |
| 1.1e-4 | 1 and 4 | 94 | +0.020 better | -0.47 **worse** | -0.37 unclear | +0.021 better | +0.31 better | +0.26 better | 0.43 [0.35, 0.56] | too little | 4% | 0.14 | 0.95 |
| 4.9e-4 | 1 and 2 | 86 | +0.025 better | -0.23 **worse** | -0.21 **worse** | +0.026 better | +0.20 better | +0.37 better | 0.63 [0.55, 0.71] | too little | 6% | 0.09 | 0.86 |
| 4.9e-4 | 1 to 4 | 86 | +0.069 better | -0.30 **worse** | -0.30 unclear | +0.071 better | +0.43 better | +0.22 better | 0.56 [0.53, 0.68] | too little | 5% | 0.12 | 0.91 |
| 4.9e-4 | 1 and 4 | 85 | +0.031 better | -0.44 **worse** | -0.33 unclear | +0.029 better | +0.26 better | +0.14 unclear | 0.45 [0.40, 0.59] | too little | 3% | 0.12 | 0.91 |
| 2.2e-3 | 1 and 2 | 76 | -0.011 **worse** | -0.16 **worse** | -0.40 **worse** | -0.011 **worse** | -0.025 **worse** | +0.084 better | 0.66 [0.51, 0.72] | too little | 10% | 0.03 | 0.70 |
| 2.2e-3 | 1 to 4 | 53 | +0.002 unclear | -0.14 **worse** | -0.49 **worse** | +0.002 unclear | +0.25 unclear | -0.088 unclear | 0.64 [0.55, 0.76] | too little | 11% | 0.04 | 0.84 |
| 2.2e-3 | 1 and 4 | 46 | +0.014 unclear | -0.22 **worse** | -0.44 unclear | +0.013 unclear | +0.33 unclear | -0.11 unclear | 0.67 [0.51, 0.79] | too little | 14% | 0.04 | 0.84 |

**Table 2.3 E. Populations left: KARST / alfak-dev / alfak-main.**

| Rate | Simulated | Fitted landscape, time points 1 and 2 | Fitted landscape, time points 1 to 4 | Fitted landscape, time points 1 and 4 | Forecast, time points 1 and 2 | Forecast, time points 1 to 4 | Forecast, time points 1 and 4 |
|---|---|---|---|---|---|---|---|
| 5e-5 | 120 | 120 / 103 / 67 | 120 / 117 / 110 | 120 / 111 / 99 | 120 / 103 / 67 | 120 / 117 / 110 | 120 / 111 / 99 |
| 1.1e-4 | 94 | 94 / 80 / 63 | 94 / 93 / 89 | 94 / 89 / 85 | 94 / 80 / 63 | 94 / 93 / 89 | 94 / 89 / 85 |
| 4.9e-4 | 86 | 86 / 84 / 82 | 86 / 86 / 85 | 86 / 86 / 83 | 86 / 84 / 82 | 86 / 86 / 85 | 85 / 85 / 83 |
| 2.2e-3 | 92 | 87 / 79 / 38 | 67 / 82 / 53 | 67 / 80 / 40 | 76 / 76 / 38 | 53 / 54 / 49 | 46 / 46 / 37 |
| 1e-2 | 88 | 54 / 0 / 0 | 51 / 0 / 0 | 51 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |

Figures: [fitted landscape](TRJ_fig_Ver2/page_random_mixed_length_scales_in_patches_fitness.png), [forecast](TRJ_fig_Ver2/page_random_mixed_length_scales_in_patches_forecast.png).

**Reading.** The fitness error one step away is better than alfak's in every field from 5e-5 to 2.2e-3, against both versions and with every input. The right sign is better in every field at 5e-5 and 1.1e-4. The forecast is weak at 5e-5, where the direction of change is worse with time points 1 to 4 (0.52 against 0.66 (117) alfak-dev, 0.55 against 0.63 (110) alfak-main) and with 1 and 4 (0.32 against 0.44 (111) alfak-dev). The right sign is worse than alfak's in 4 fields: 4.9e-4, 1 and 2, alfak-main 0.52 against 0.64 (82); 2.2e-3, 1 and 2, alfak-dev 0.34 against 0.51 (78); 2.2e-3, 1 and 2, alfak-main 0.34 against 0.57 (38); 2.2e-3, 1 and 4, alfak-main 0.52 against 0.56 (40). And its forecast moves too little: 0.43 to 0.65 of the distance the data moved up to 4.9e-4, farther from 1 than both versions of alfak in every field.

**Against assuming no differences** (table D). KARST's forecast beats the one that assumes no fitness differences on similarity at 5e-5, 1.1e-4, 4.9e-4, and is worse at 2.2e-3 (1 and 2). On the log score it is worse at 5e-5 (1 and 4), 1.1e-4 (1 to 4; 1 and 4), 4.9e-4, 2.2e-3, on the direction of change at 5e-5 (1 and 2; 1 and 4), 1.1e-4 (1 and 2), 4.9e-4 (1 and 2), 2.2e-3 (1 and 2; 1 to 4); it is better on neither at any rate. A rate without brackets holds for all three inputs.

**Where it fails.** At 4.9e-4 with time points 1 and 2: right sign 0.50 [0.46, 0.56], error one step away 1.04 [1.00, 1.14]. At 2.2e-3 with every input, on the signs: 0.33 [0.31, 0.35], 0.48 [0.35, 0.57], 0.47 [0.38, 0.57]; the error is still just below 1 with time points 1 to 4 and 1 and 4 (0.96 and 0.95 one step away). At 1e-2 the sign is right in 0.63 to 0.66 of the differences, but the error one step away is 1.45 to 1.98: order partly right, size wrong. 51 to 54 of 88 populations have a KARST fit, none an alfak fit, and nobody gives a forecast.

### 2.4 Three variants of the patchy landscape

**What it is.** Three modified versions of landscape 2.3 with three length scales, taken together: length scales drawn at random (two to six of them); no difference in height between the regions; overall strength of the fitness differences matched to a reference. 12 to 20 populations per rate: a small group.

**Table 2.4 A. Fitted landscape, KARST against alfak.**

| Rate | Time points | Against | Populations (base landscapes) | Fitness error, observed karyotypes | Fitness error, one step away | Right sign |
|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | alfak-dev | 13 (9) | 0.90 / 3.41; +0.62 [0.14, 4.78] better | 0.84 / 1.73; +0.86 [0.26, 1.70] better | 0.71 / 0.55; +0.16 [0.028, 0.26] better |
| 5e-5 | 1 to 4 | alfak-dev | 18 (14) | 0.77 / 1.05; +0.32 [0.17, 1.14] better | 0.74 / 1.24; +0.51 [0.35, 0.79] better | 0.71 / 0.44; +0.28 [0.23, 0.30] better |
| 5e-5 | 1 to 4 | alfak-main | 18 (14) | 0.77 / 0.95; +0.20 [0.063, 0.32] better | 0.72 / 1.05; +0.32 [0.16, 0.46] better | 0.71 / 0.64; +0.069 [0.036, 0.13] better |
| 5e-5 | 1 and 4 | alfak-dev | 18 (14) | 0.88 / 1.34; +0.21 [-0.12, 0.81] unclear | 0.84 / 1.46; +0.49 [0.20, 0.86] better | 0.72 / 0.52; +0.18 [0.14, 0.26] better |
| 5e-5 | 1 and 4 | alfak-main | 17 (14) | 0.82 / 1.23; +0.080 [-0.18, 0.38] unclear | 0.80 / 1.15; +0.40 [0.17, 0.55] better | 0.72 / 0.63; +0.082 [0.029, 0.14] better |
| 1.1e-4 | 1 and 2 | alfak-dev | 14 (6) | 0.84 / 1.11; +0.34 [-0.19, 2.12] unclear | 0.81 / 1.34; +0.63 [0.14, 1.42] better | 0.69 / 0.49; +0.21 [0.14, 0.26] better |
| 1.1e-4 | 1 and 2 | alfak-main | 12 (6) | 0.81 / 0.99; +0.15 [-0.11, 0.70] unclear | 0.77 / 1.10; +0.35 [0.095, 0.62] better | 0.70 / 0.59; +0.080 [0.019, 0.13] better |
| 1.1e-4 | 1 to 4 | alfak-dev | 17 (8) | 0.72 / 1.04; +0.35 [0.19, 0.38] better | 0.70 / 1.17; +0.46 [0.39, 0.63] better | 0.70 / 0.45; +0.27 [0.19, 0.30] better |
| 1.1e-4 | 1 to 4 | alfak-main | 17 (8) | 0.70 / 0.92; +0.23 [0.16, 0.29] better | 0.68 / 1.03; +0.33 [0.30, 0.42] better | 0.71 / 0.61; +0.11 [0.083, 0.15] better |
| 1.1e-4 | 1 and 4 | alfak-dev | 17 (8) | 0.79 / 1.34; +0.54 [0.16, 3.53] better | 0.74 / 1.59; +0.81 [0.43, 3.40] better | 0.71 / 0.46; +0.26 [0.18, 0.27] better |
| 1.1e-4 | 1 and 4 | alfak-main | 17 (8) | 0.75 / 1.10; +0.36 [0.26, 3.28] better | 0.72 / 1.20; +0.51 [0.31, 2.62] better | 0.72 / 0.60; +0.14 [0.090, 0.16] better |
| 4.9e-4 | 1 and 2 | alfak-dev | 16 (8) | 0.97 / 1.24; +0.33 [-0.004, 1.39] unclear | 0.99 / 1.26; +0.27 [0.030, 1.15] better | 0.58 / 0.49; +0.059 [0.009, 0.22] better |
| 4.9e-4 | 1 and 2 | alfak-main | 15 (7) | 0.99 / 1.16; +0.45 [-0.010, 3.04] unclear | 1.03 / 1.08; +0.19 [-0.042, 1.83] unclear | 0.59 / 0.61; -0.039 [-0.14, 0.14] unclear |
| 4.9e-4 | 1 to 4 | alfak-dev | 16 (8) | 0.83 / 0.94; +0.11 [-0.15, 0.24] unclear | 0.81 / 1.14; +0.28 [0.20, 0.40] better | 0.65 / 0.49; +0.14 [0.090, 0.32] better |
| 4.9e-4 | 1 to 4 | alfak-main | 16 (8) | 0.81 / 0.86; -0.002 [-0.072, 0.22] unclear | 0.85 / 1.05; +0.16 [0.045, 0.35] better | 0.69 / 0.59; +0.069 [0.024, 0.14] better |
| 4.9e-4 | 1 and 4 | alfak-dev | 16 (8) | 0.82 / 1.25; +0.44 [0.10, 3.09] better | 0.84 / 1.33; +0.49 [0.32, 2.96] better | 0.64 / 0.49; +0.16 [0.007, 0.28] better |
| 4.9e-4 | 1 and 4 | alfak-main | 14 (7) | 0.81 / 1.28; +0.48 [0.23, 4.18] better | 0.85 / 1.30; +0.50 [0.27, 2.75] better | 0.70 / 0.56; +0.12 [0.072, 0.22] better |
| 2.2e-3 | 1 and 2 | alfak-dev | 12 (7) | 0.98 / 3.54; +2.58 [0.28, 4.45] better | 1.43 / 3.41; +1.92 [-0.18, 3.13] unclear | 0.36 / 0.53; -0.17 [-0.24, -0.083] **worse** |

Not evaluable, fewer than 6 base landscapes left with both methods. 5e-5: alfak-main with time points 1 and 2 (6 populations left). 2.2e-3: alfak-main with every input, and alfak-dev with time points 1 to 4; 1 and 4 (3 to 6 populations left). 1e-2: all inputs, both versions of alfak (0 populations left). Table E shows which method is missing.

**Table 2.4 B. Forecast, KARST against alfak.**

| Rate | Time points | Against | Populations (base landscapes) | Similarity | Log score | Direction of change |
|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | alfak-dev | 13 (9) | 0.42 / 0.12; +0.17 [0.15, 0.45] better | -7.12 / -9.35; +0.97 [0.28, 3.41] better | 0.42 / 0.65; -0.077 [-0.86, 0.028] unclear |
| 5e-5 | 1 to 4 | alfak-dev | 18 (14) | 0.69 / 0.36; +0.086 [0.005, 0.29] better | -4.37 / -7.26; +1.18 [-0.040, 4.08] unclear | 0.48 / 0.53; +0.044 [-0.14, 0.24] unclear |
| 5e-5 | 1 to 4 | alfak-main | 18 (14) | 0.69 / 0.46; +0.004 [-0.016, 0.18] unclear | -4.37 / -6.30; -0.002 [-0.28, 1.56] unclear | 0.48 / 0.59; -0.044 [-0.20, 0.17] unclear |
| 5e-5 | 1 and 4 | alfak-dev | 18 (14) | 0.57 / 0.50; +0.031 [-0.083, 0.098] unclear | -4.82 / -4.59; -0.015 [-0.45, 1.35] unclear | 0.26 / 0.61; -0.31 [-0.53, -0.028] **worse** |
| 5e-5 | 1 and 4 | alfak-main | 17 (14) | 0.57 / 0.57; +0.048 [-0.18, 0.22] unclear | -4.82 / -4.68; -0.074 [-0.58, 0.40] unclear | 0.35 / 0.52; -0.11 [-0.49, 0.035] unclear |
| 1.1e-4 | 1 and 2 | alfak-dev | 14 (6) | 0.26 / 0.22; +0.094 [-0.16, 0.27] unclear | -9.54 / -9.48; +0.10 [-1.15, 1.67] unclear | 0.58 / 0.65; -0.046 [-0.21, 0.024] unclear |
| 1.1e-4 | 1 and 2 | alfak-main | 12 (6) | 0.26 / 0.31; +0.003 [-0.18, 0.15] unclear | -9.47 / -8.76; -0.030 [-2.30, 0.95] unclear | 0.57 / 0.65; -0.081 [-0.31, 0.035] unclear |
| 1.1e-4 | 1 to 4 | alfak-dev | 17 (8) | 0.52 / 0.49; +0.035 [-0.014, 0.12] unclear | -7.16 / -6.96; -0.063 [-1.46, 0.44] unclear | 0.18 / 0.64; -0.39 [-0.80, 0.050] unclear |
| 1.1e-4 | 1 to 4 | alfak-main | 17 (8) | 0.52 / 0.54; -0.007 [-0.065, 0.13] unclear | -7.16 / -6.63; -0.048 [-1.55, 0.36] unclear | 0.18 / 0.68; -0.23 [-0.76, 0.010] unclear |
| 1.1e-4 | 1 and 4 | alfak-dev | 17 (8) | 0.44 / 0.22; +0.18 [0.027, 0.25] better | -7.67 / -9.54; +0.65 [-0.016, 2.46] unclear | -0.29 / 0.46; -0.63 [-0.96, -0.043] **worse** |
| 1.1e-4 | 1 and 4 | alfak-main | 17 (8) | 0.44 / 0.25; +0.12 [0.028, 0.18] better | -7.67 / -9.20; +0.35 [-0.014, 0.96] unclear | -0.29 / 0.49; -0.45 [-0.87, 0.018] unclear |
| 4.9e-4 | 1 and 2 | alfak-dev | 16 (8) | 0.24 / 0.12; +0.013 [-0.001, 0.16] unclear | -11.4 / -12.7; +0.088 [-0.016, 2.28] unclear | 0.56 / 0.52; +0.024 [-0.11, 0.17] unclear |
| 4.9e-4 | 1 and 2 | alfak-main | 15 (7) | 0.25 / 0.11; +0.020 [-0.014, 0.18] unclear | -10.2 / -11.9; +0.17 [0.009, 2.44] better | 0.54 / 0.37; +0.11 [-0.022, 0.17] unclear |
| 4.9e-4 | 1 to 4 | alfak-dev | 16 (8) | 0.54 / 0.45; +0.14 [-0.022, 0.28] unclear | -8.83 / -8.60; +0.16 [-0.60, 0.86] unclear | 0.28 / 0.37; -0.072 [-0.25, 0.42] unclear |
| 4.9e-4 | 1 to 4 | alfak-main | 16 (8) | 0.54 / 0.49; +0.008 [-0.030, 0.29] unclear | -8.83 / -9.67; +0.29 [-0.55, 1.16] unclear | 0.28 / 0.44; -0.086 [-0.27, 0.30] unclear |
| 4.9e-4 | 1 and 4 | alfak-dev | 16 (8) | 0.46 / 0.21; +0.15 [0.040, 0.31] better | -9.56 / -10.2; +0.65 [0.002, 1.70] better | 0.19 / 0.19; -0.002 [-0.29, 0.32] unclear |
| 4.9e-4 | 1 and 4 | alfak-main | 14 (7) | 0.49 / 0.21; +0.27 [0.018, 0.36] better | -8.75 / -8.89; +2.53 [0.015, 2.55] better | 0.25 / 0.25; +0.025 [-0.25, 0.25] unclear |
| 2.2e-3 | 1 and 2 | alfak-dev | 11 (7) | 0.00 / 0.00; +0.004 [0, 0.022] unclear | -15.8 / -15.8; +0.008 [<0.0001, 0.019] better | 0.02 / 0.01; +0.005 [-0.008, 0.030] unclear |

Not evaluable, fewer than 6 base landscapes left with both methods. 5e-5: alfak-main with time points 1 and 2 (6 populations left). 2.2e-3: alfak-main with every input, and alfak-dev with time points 1 to 4; 1 and 4 (2 to 4 populations left). 1e-2: all inputs, both versions of alfak (0 populations left). Table E shows which method is missing.

**Table 2.4 C. KARST by itself, fitted landscape.**

| Rate | Time points | Populations | Error, observed (below 1) | Error, one step (below 1) | Right sign (above 0.5) | Value correlation, observed | Value correlation, one step | Order correlation, observed | Order correlation, one step |
|---|---|---|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | 20 | 0.92 [0.85, 1.01] | 0.86 [0.71, 1.18] | **0.71 [0.68, 0.71]** | **0.54 [0.39, 0.61]** | **0.20 [0.10, 0.39]** | **0.67 [0.61, 0.70]** | **0.32 [0.09, 0.50]** |
| 5e-5 | 1 to 4 | 20 | **0.77 [0.69, 0.82]** | 0.74 [0.71, 1.01] | **0.71 [0.69, 0.74]** | **0.67 [0.59, 0.80]** | **0.30 [0.13, 0.57]** | **0.74 [0.64, 0.82]** | **0.46 [0.19, 0.59]** |
| 5e-5 | 1 and 4 | 20 | 0.83 [0.76, 1.16] | 0.80 [0.74, 1.01] | **0.71 [0.68, 0.73]** | **0.64 [0.55, 0.69]** | **0.22 [0.16, 0.47]** | **0.68 [0.62, 0.78]** | **0.34 [0.20, 0.53]** |
| 1.1e-4 | 1 and 2 | 17 | **0.79 [0.66, 0.88]** | **0.79 [0.60, 0.89]** | **0.69 [0.65, 0.71]** | **0.60 [0.55, 0.63]** | **0.30 [0.13, 0.39]** | **0.65 [0.55, 0.70]** | **0.30 [0.19, 0.46]** |
| 1.1e-4 | 1 to 4 | 17 | **0.72 [0.66, 0.76]** | **0.70 [0.62, 0.77]** | **0.70 [0.67, 0.72]** | **0.69 [0.47, 0.83]** | **0.42 [0.07, 0.64]** | **0.68 [0.54, 0.80]** | **0.45 [0.06, 0.66]** |
| 1.1e-4 | 1 and 4 | 17 | **0.79 [0.66, 0.83]** | **0.74 [0.65, 0.80]** | **0.71 [0.69, 0.74]** | **0.69 [0.58, 0.78]** | **0.42 [0.13, 0.60]** | **0.71 [0.51, 0.80]** | **0.43 [0.13, 0.60]** |
| 4.9e-4 | 1 and 2 | 16 | 0.97 [0.85, 1.10] | 0.99 [0.92, 1.51] | 0.58 [0.46, 0.66] | **0.45 [0.36, 0.74]** | **0.48 [0.20, 0.65]** | **0.54 [0.41, 0.71]** | **0.49 [0.20, 0.66]** |
| 4.9e-4 | 1 to 4 | 16 | **0.83 [0.78, 0.89]** | **0.81 [0.78, 0.88]** | **0.65 [0.63, 0.67]** | **0.64 [0.43, 0.72]** | **0.52 [0.21, 0.71]** | **0.52 [0.40, 0.69]** | **0.48 [0.20, 0.73]** |
| 4.9e-4 | 1 and 4 | 16 | **0.82 [0.81, 0.89]** | **0.84 [0.79, 0.88]** | **0.64 [0.59, 0.75]** | **0.67 [0.48, 0.78]** | **0.60 [0.23, 0.75]** | **0.57 [0.34, 0.71]** | **0.59 [0.23, 0.73]** |
| 2.2e-3 | 1 and 2 | 15 | 1.02 [0.89, 1.13] | 1.39 [1.10, 2.21] (!) | 0.36 [0.33, 0.40] (!) | **0.19 [0.08, 0.24]** | **0.40 [0.31, 0.57]** | **0.19 [0.01, 0.27]** | **0.40 [0.30, 0.62]** |
| 2.2e-3 | 1 to 4 | 7 | 0.94 [0.91, 1.00] | 0.94 [0.69, 1.08] | 0.39 [0.32, 0.62] | **0.26 [0.17, 0.40]** | **0.45 [0.36, 0.64]** | 0.15 [-0.28, 0.30] | **0.41 [0.34, 0.69]** |
| 2.2e-3 | 1 and 4 | 7 | **0.95 [0.90, 0.98]** | 0.95 [0.67, 1.02] | 0.37 [0.32, 0.58] | **0.29 [0.21, 0.43]** | **0.53 [0.40, 0.71]** | 0.22 [-0.21, 0.33] | **0.53 [0.36, 0.68]** |

**Table 2.4 D. KARST by itself, forecast.** The first six value columns are differences, positive = KARST better.

| Rate | Time points | Populations | Similarity, against the flat landscape's forecast | Log score, against it | Direction, against it | Similarity, against no change | Log score, against no change | Direction, against no change | Distance moved by KARST | Reading | Points too far | Distance, flat landscape's forecast | Distance, true landscape's forecast |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | 20 | +0.12 better | -0.28 unclear | -0.15 **worse** | +0.12 better | +0.26 better | +0.62 better | 0.52 [0.36, 0.79] | too little | 8% | 0.13 | 0.96 |
| 5e-5 | 1 to 4 | 20 | +0.10 better | +0.044 unclear | -0.090 unclear | +0.10 better | +0.70 better | +0.46 better | 0.56 [0.42, 0.97] | too little | 12% | 0.12 | 0.90 |
| 5e-5 | 1 and 4 | 20 | +0.082 better | -0.22 unclear | -0.24 unclear | +0.082 better | +0.23 unclear | +0.29 better | 0.44 [0.35, 0.64] | too little | 8% | 0.12 | 0.90 |
| 1.1e-4 | 1 and 2 | 17 | +0.070 better | -0.13 **worse** | -0.16 unclear | +0.070 better | +0.42 unclear | +0.64 better | 0.51 [0.43, 0.67] | too little | 3% | 0.12 | 0.90 |
| 1.1e-4 | 1 to 4 | 17 | +0.088 unclear | -0.085 unclear | -0.45 unclear | +0.088 unclear | +0.47 better | +0.18 unclear | 0.44 [0.33, 0.83] | too little | 4% | 0.12 | 0.92 |
| 1.1e-4 | 1 and 4 | 17 | +0.008 unclear | -0.45 **worse** | -0.92 unclear | +0.009 unclear | +0.35 unclear | -0.29 unclear | 0.31 [0.23, 0.71] | too little | 1% | 0.12 | 0.92 |
| 4.9e-4 | 1 and 2 | 16 | +0.028 unclear | -0.30 **worse** | -0.20 **worse** | +0.029 unclear | +0.27 unclear | +0.56 better | 0.45 [0.31, 0.67] | too little | 5% | 0.07 | 0.84 |
| 4.9e-4 | 1 to 4 | 16 | +0.15 better | -0.13 unclear | -0.17 unclear | +0.15 better | +0.97 unclear | +0.28 better | 0.63 [0.46, 0.81] | too little | 0% | 0.10 | 0.92 |
| 4.9e-4 | 1 and 4 | 16 | +0.096 better | -0.38 unclear | -0.26 unclear | +0.095 better | +0.71 unclear | +0.19 better | 0.43 [0.33, 0.61] | too little | 2% | 0.10 | 0.92 |
| 2.2e-3 | 1 and 2 | 12 | -0.001 unclear | -0.040 **worse** | -0.49 **worse** | -0.001 unclear | -0.005 **worse** | +0.025 unclear | 0.47 [0.41, 0.51] | too little | 3% | 0.02 | 0.66 |

**Table 2.4 E. Populations left: KARST / alfak-dev / alfak-main.**

| Rate | Simulated | Fitted landscape, time points 1 and 2 | Fitted landscape, time points 1 to 4 | Fitted landscape, time points 1 and 4 | Forecast, time points 1 and 2 | Forecast, time points 1 to 4 | Forecast, time points 1 and 4 |
|---|---|---|---|---|---|---|---|
| 5e-5 | 20 | 20 / 13 / 6 | 20 / 18 / 18 | 20 / 18 / 17 | 20 / 13 / 6 | 20 / 18 / 18 | 20 / 18 / 17 |
| 1.1e-4 | 17 | 17 / 14 / 12 | 17 / 17 / 17 | 17 / 17 / 17 | 17 / 14 / 12 | 17 / 17 / 17 | 17 / 17 / 17 |
| 4.9e-4 | 16 | 16 / 16 / 15 | 16 / 16 / 16 | 16 / 16 / 14 | 16 / 16 / 15 | 16 / 16 / 16 | 16 / 16 / 14 |
| 2.2e-3 | 15 | 15 / 12 / 4 | 7 / 12 / 4 | 7 / 12 / 3 | 12 / 11 / 4 | 4 / 5 / 3 | 3 / 4 / 2 |
| 1e-2 | 12 | 5 / 0 / 0 | 8 / 0 / 0 | 8 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |

Figures: [fitted landscape](TRJ_fig_Ver2/page_three_variants_of_the_patchy_landscape_fitness.png), [forecast](TRJ_fig_Ver2/page_three_variants_of_the_patchy_landscape_forecast.png).

**Reading.** At 5e-5 and 1.1e-4 the fitness error one step away and the right sign are better in every field that can be evaluated, for example 0.70 against 1.17 (17 populations) against alfak-dev at 1.1e-4 with time points 1 to 4. The right sign is worse than alfak's in one field: 2.2e-3, 1 and 2, alfak-dev 0.36 against 0.53 (12). The forecast gains are often unclear, and the direction of change is worse than alfak-dev's with time points 1 and 4, at 5e-5 (0.26 against 0.61 (18)) and at 1.1e-4 (-0.29 against 0.46 (17)). At 1.1e-4 with that input KARST also moves the least of all fields, 0.31 of the distance the data moved.

**Against assuming no differences** (table D). KARST's forecast beats the one that assumes no fitness differences on similarity at 5e-5, 1.1e-4 (1 and 2), 4.9e-4 (1 to 4; 1 and 4). On the log score it is worse at 1.1e-4 (1 and 2; 1 and 4), 4.9e-4 (1 and 2), 2.2e-3 (1 and 2), on the direction of change at 5e-5 (1 and 2), 4.9e-4 (1 and 2), 2.2e-3 (1 and 2); it is better on neither at any rate. A rate without brackets holds for all three inputs.

**Where it fails.** At 5e-5 the two errors are not both shown to be below 1 with any input: with time points 1 to 4 only the one at observed karyotypes is, with 1 and 2 and with 1 and 4 neither. At 4.9e-4 with time points 1 and 2: error one step away 0.99 [0.92, 1.51]. At 2.2e-3 it is wrong with time points 1 and 2 (right sign 0.36 [0.33, 0.40]). With the other inputs only 7 of 15 populations have a KARST fit and 4 and 3 a forecast: too few to say. The same holds for everything at 1e-2.

### 2.5 Structured landscapes

**What it is.** Fitness follows a rule instead of chance. Five sub-types: additive optimum, pairwise epistasis, dosage balance, competing peaks, multistate NK. 96 to 108 populations per rate.

**Table 2.5 A. Fitted landscape, KARST against alfak.**

| Rate | Time points | Against | Populations (base landscapes) | Fitness error, observed karyotypes | Fitness error, one step away | Right sign |
|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | alfak-dev | 91 (70) | 1.16 / 3.53; +1.85 [0.97, 3.12] better | 1.02 / 2.08; +1.06 [0.77, 1.48] better | 0.87 / 0.54; +0.31 [0.27, 0.34] better |
| 5e-5 | 1 and 2 | alfak-main | 34 (25) | 0.75 / 1.06; +0.30 [0.096, 0.67] better | 0.77 / 1.08; +0.37 [0.13, 0.49] better | 0.84 / 0.64; +0.14 [0.038, 0.27] better |
| 5e-5 | 1 to 4 | alfak-dev | 92 (71) | 0.86 / 1.04; +0.16 [0.067, 0.25] better | 0.87 / 1.15; +0.31 [0.21, 0.44] better | 0.85 / 0.46; +0.38 [0.32, 0.44] better |
| 5e-5 | 1 to 4 | alfak-main | 76 (59) | 0.80 / 0.96; +0.010 [-0.13, 0.14] unclear | 0.78 / 1.04; +0.22 [-0.018, 0.30] unclear | 0.85 / 0.60; +0.20 [0.12, 0.27] better |
| 5e-5 | 1 and 4 | alfak-dev | 90 (70) | 0.90 / 1.75; +0.68 [0.30, 1.03] better | 0.97 / 1.70; +0.65 [0.42, 0.93] better | 0.84 / 0.53; +0.32 [0.24, 0.38] better |
| 5e-5 | 1 and 4 | alfak-main | 67 (52) | 0.79 / 1.33; +0.34 [0.13, 0.71] better | 0.90 / 1.22; +0.31 [0.21, 0.45] better | 0.82 / 0.62; +0.14 [0.092, 0.23] better |
| 1.1e-4 | 1 and 2 | alfak-dev | 100 (19) | 0.66 / 3.34; +2.69 [1.02, 5.49] better | 0.61 / 2.26; +1.62 [1.07, 2.50] better | 0.88 / 0.49; +0.39 [0.33, 0.42] better |
| 1.1e-4 | 1 and 2 | alfak-main | 61 (17) | 0.63 / 1.14; +0.48 [0.37, 0.75] better | 0.60 / 1.11; +0.44 [0.35, 0.60] better | 0.88 / 0.65; +0.20 [0.10, 0.21] better |
| 1.1e-4 | 1 to 4 | alfak-dev | 107 (19) | 0.62 / 1.08; +0.47 [0.35, 0.64] better | 0.58 / 1.18; +0.59 [0.54, 0.71] better | 0.88 / 0.43; +0.46 [0.38, 0.48] better |
| 1.1e-4 | 1 to 4 | alfak-main | 98 (19) | 0.59 / 0.96; +0.40 [0.16, 0.47] better | 0.57 / 1.05; +0.43 [0.35, 0.55] better | 0.88 / 0.61; +0.21 [0.18, 0.38] better |
| 1.1e-4 | 1 and 4 | alfak-dev | 106 (19) | 0.67 / 2.10; +1.43 [0.90, 3.87] better | 0.64 / 1.88; +1.22 [0.97, 2.04] better | 0.89 / 0.47; +0.39 [0.36, 0.48] better |
| 1.1e-4 | 1 and 4 | alfak-main | 92 (19) | 0.66 / 1.58; +1.03 [0.61, 146] better | 0.64 / 1.60; +0.94 [0.66, 50.4] better | 0.90 / 0.61; +0.24 [0.18, 0.36] better |
| 4.9e-4 | 1 and 2 | alfak-dev | 99 (20) | 1.03 / 1.68; +0.61 [0.31, 1.86] better | 1.17 / 1.66; +0.51 [0.20, 0.76] better | 0.48 / 0.45; +0.045 [-0.026, 0.092] unclear |
| 4.9e-4 | 1 and 2 | alfak-main | 89 (20) | 1.06 / 1.21; +0.34 [-0.11, 3.32] unclear | 1.16 / 1.20; +0.073 [-0.092, 2.55] unclear | 0.52 / 0.63; -0.13 [-0.21, -0.044] **worse** |
| 4.9e-4 | 1 to 4 | alfak-dev | 99 (20) | 0.87 / 1.18; +0.27 [0.24, 0.32] better | 0.86 / 1.18; +0.40 [0.30, 0.42] better | 0.73 / 0.38; +0.34 [0.26, 0.42] better |
| 4.9e-4 | 1 to 4 | alfak-main | 99 (20) | 0.82 / 1.01; +0.14 [0.083, 0.38] better | 0.86 / 1.08; +0.21 [0.14, 0.27] better | 0.76 / 0.65; +0.086 [-0.010, 0.20] unclear |
| 4.9e-4 | 1 and 4 | alfak-dev | 97 (20) | 0.85 / 2.51; +1.59 [0.53, 40.3] better | 0.88 / 1.67; +0.78 [0.38, 37.3] better | 0.72 / 0.48; +0.29 [0.19, 0.36] better |
| 4.9e-4 | 1 and 4 | alfak-main | 87 (20) | 0.84 / 7.54; +6.73 [0.32, 41.0] better | 0.86 / 6.88; +6.00 [0.25, 47.5] better | 0.76 / 0.63; +0.13 [0.064, 0.18] better |
| 2.2e-3 | 1 and 2 | alfak-dev | 65 (17) | 1.12 / 3.53; +2.43 [0.22, 6.08] better | 1.29 / 2.93; +1.50 [0.096, 3.79] better | 0.24 / 0.51; -0.19 [-0.34, -0.12] **worse** |
| 2.2e-3 | 1 and 2 | alfak-main | 32 (12) | 1.04 / 1.31; +0.20 [-0.001, 21.8] unclear | 1.08 / 1.14; +0.085 [-0.053, 20.7] unclear | 0.30 / 0.53; -0.24 [-0.30, -0.17] **worse** |
| 2.2e-3 | 1 to 4 | alfak-dev | 72 (16) | 1.05 / 1.15; +0.12 [0.026, 0.32] better | 1.22 / 1.11; -0.034 [-0.13, 0.20] unclear | 0.31 / 0.43; -0.092 [-0.21, 0.095] unclear |
| 2.2e-3 | 1 to 4 | alfak-main | 57 (15) | 1.05 / 1.02; -0.060 [-0.090, 9.18] unclear | 1.13 / 0.99; -0.091 [-0.17, 6.77] unclear | 0.42 / 0.58; -0.15 [-0.21, -0.12] **worse** |
| 2.2e-3 | 1 and 4 | alfak-dev | 64 (15) | 1.05 / 3.92; +2.68 [1.84, 96.5] better | 1.14 / 3.30; +1.73 [0.74, 75.2] better | 0.30 / 0.49; -0.10 [-0.30, 0.074] unclear |
| 2.2e-3 | 1 and 4 | alfak-main | 35 (10) | 1.01 / 6.31; +5.29 [0.047, 228] better | 1.01 / 4.49; +3.48 [-0.026, 158] unclear | 0.45 / 0.53; -0.071 [-0.22, 0.022] unclear |
| 1e-2 | 1 to 4 | alfak-dev | 9 (7) | 1.02 / 1.05; +0.056 [-0.052, 0.39] unclear | 1.08 / 1.03; -0.030 [-0.20, 0.065] unclear | 0.17 / 0.49; -0.31 [-0.37, -0.27] **worse** |

Not evaluable, fewer than 6 base landscapes left with both methods. 1e-2: alfak-dev with time points 1 and 2; 1 and 4, and alfak-main with every input (0 to 4 populations left). Table E shows which method is missing.

**Table 2.5 B. Forecast, KARST against alfak.**

| Rate | Time points | Against | Populations (base landscapes) | Similarity | Log score | Direction of change |
|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | alfak-dev | 91 (70) | 0.55 / 0.13; +0.29 [0.16, 0.44] better | -5.72 / -9.86; +2.22 [0.75, 3.71] better | 0.22 / 0.60; -0.20 [-0.43, -0.056] **worse** |
| 5e-5 | 1 and 2 | alfak-main | 34 (25) | 0.29 / 0.20; +0.029 [-0.003, 0.14] unclear | -8.72 / -9.46; +0.31 [-0.019, 1.05] unclear | 0.48 / 0.60; -0.005 [-0.14, 0.068] unclear |
| 5e-5 | 1 to 4 | alfak-dev | 92 (71) | 0.83 / 0.57; +0.016 [0.003, 0.071] better | -3.42 / -4.42; -0.028 [-0.18, 0.053] unclear | 0.49 / 0.64; -0.081 [-0.22, -0.026] **worse** |
| 5e-5 | 1 to 4 | alfak-main | 76 (59) | 0.70 / 0.61; +0.009 [-0.005, 0.021] unclear | -4.27 / -4.60; -0.14 [-0.23, -0.015] **worse** | 0.69 / 0.72; -0.038 [-0.11, -0.008] **worse** |
| 5e-5 | 1 and 4 | alfak-dev | 90 (70) | 0.80 / 0.37; +0.054 [0.012, 0.22] better | -3.57 / -5.44; +0.094 [-0.12, 1.07] unclear | 0.46 / 0.53; -0.049 [-0.16, 0.010] unclear |
| 5e-5 | 1 and 4 | alfak-main | 67 (52) | 0.67 / 0.37; +0.078 [0.010, 0.21] better | -4.76 / -5.61; +0.26 [-0.19, 0.93] unclear | 0.58 / 0.56; -0.057 [-0.14, 0.030] unclear |
| 1.1e-4 | 1 and 2 | alfak-dev | 100 (19) | 0.45 / 0.21; +0.25 [0.13, 0.41] better | -6.17 / -9.33; +2.27 [1.43, 3.57] better | 0.31 / 0.56; -0.29 [-0.49, -0.036] **worse** |
| 1.1e-4 | 1 and 2 | alfak-main | 61 (17) | 0.45 / 0.30; +0.12 [-0.002, 0.14] unclear | -7.32 / -7.25; +0.79 [0.28, 2.23] better | 0.52 / 0.55; -0.062 [-0.18, 0.090] unclear |
| 1.1e-4 | 1 to 4 | alfak-dev | 107 (19) | 0.71 / 0.59; +0.12 [0.045, 0.19] better | -4.03 / -5.27; +0.58 [0.072, 1.27] better | 0.51 / 0.54; -0.050 [-0.13, 0.003] unclear |
| 1.1e-4 | 1 to 4 | alfak-main | 98 (19) | 0.71 / 0.65; +0.049 [0.012, 0.12] better | -4.03 / -4.55; +0.10 [-0.005, 0.58] unclear | 0.52 / 0.65; -0.092 [-0.13, -0.017] **worse** |
| 1.1e-4 | 1 and 4 | alfak-dev | 106 (19) | 0.68 / 0.37; +0.30 [0.24, 0.40] better | -4.42 / -7.04; +1.71 [1.20, 2.96] better | 0.43 / 0.39; +0.018 [-0.087, 0.20] unclear |
| 1.1e-4 | 1 and 4 | alfak-main | 92 (19) | 0.68 / 0.41; +0.21 [0.16, 0.33] better | -4.42 / -7.19; +1.81 [0.80, 2.52] better | 0.47 / 0.46; +0.032 [-0.14, 0.13] unclear |
| 4.9e-4 | 1 and 2 | alfak-dev | 99 (20) | 0.36 / 0.19; +0.16 [0.090, 0.24] better | -8.08 / -9.94; +1.30 [0.67, 1.99] better | 0.50 / 0.42; +0.099 [0.005, 0.15] better |
| 4.9e-4 | 1 and 2 | alfak-main | 89 (20) | 0.36 / 0.21; +0.082 [0.035, 0.18] better | -8.08 / -10.9; +0.72 [0.28, 1.76] better | 0.54 / 0.43; +0.095 [0.035, 0.16] better |
| 4.9e-4 | 1 to 4 | alfak-dev | 99 (20) | 0.78 / 0.51; +0.15 [0.092, 0.24] better | -5.47 / -7.93; +0.35 [0.22, 1.00] better | 0.43 / 0.37; +0.003 [-0.13, 0.12] unclear |
| 4.9e-4 | 1 to 4 | alfak-main | 99 (20) | 0.78 / 0.58; +0.078 [0.058, 0.16] better | -5.47 / -7.47; +0.22 [0.16, 1.08] better | 0.43 / 0.39; +0.005 [-0.12, 0.14] unclear |
| 4.9e-4 | 1 and 4 | alfak-dev | 97 (20) | 0.73 / 0.38; +0.27 [0.17, 0.36] better | -5.97 / -8.50; +1.26 [0.61, 2.42] better | 0.30 / 0.36; -0.041 [-0.15, 0.16] unclear |
| 4.9e-4 | 1 and 4 | alfak-main | 87 (20) | 0.73 / 0.50; +0.21 [0.10, 0.36] better | -6.03 / -7.68; +1.37 [0.31, 2.59] better | 0.38 / 0.38; -0.026 [-0.16, 0.21] unclear |
| 2.2e-3 | 1 and 2 | alfak-dev | 64 (17) | 0.18 / 0.05; +0.14 [0.039, 0.23] better | -13.8 / -14.4; +0.64 [0.23, 1.28] better | 0.08 / 0.10; +0.056 [-0.017, 0.11] unclear |
| 2.2e-3 | 1 and 2 | alfak-main | 32 (12) | 0.34 / 0.15; +0.18 [0.032, 0.26] better | -9.41 / -12.6; +0.93 [0.12, 1.44] better | 0.14 / 0.11; +0.057 [-0.020, 0.17] unclear |
| 2.2e-3 | 1 to 4 | alfak-dev | 68 (16) | 0.45 / 0.27; +0.095 [0.025, 0.16] better | -12.0 / -12.2; +0.18 [0.070, 0.71] better | 0.03 / 0.06; +0.003 [-0.023, 0.044] unclear |
| 2.2e-3 | 1 to 4 | alfak-main | 56 (15) | 0.50 / 0.33; +0.056 [0.0001, 0.27] better | -11.2 / -11.3; +0.14 [0.006, 1.15] better | 0.08 / 0.10; +0.034 [-0.050, 0.067] unclear |
| 2.2e-3 | 1 and 4 | alfak-dev | 56 (15) | 0.48 / 0.30; +0.10 [0.004, 0.18] better | -11.7 / -12.4; +0.15 [0.002, 0.49] better | 0.00 / 0.02; +0.001 [-0.059, 0.051] unclear |
| 2.2e-3 | 1 and 4 | alfak-main | 34 (10) | 0.78 / 0.42; +0.18 [0.093, 0.32] better | -7.58 / -9.44; +0.59 [0.14, 1.71] better | 0.07 / 0.13; -0.038 [-0.29, 0.058] unclear |
| 1e-2 | 1 to 4 | alfak-dev | 9 (7) | 0.22 / 0.03; +0.16 [0.095, 0.37] better | -13.8 / -14.9; +1.24 [0.57, 1.76] better | 0.03 / 0.02; +0.012 [-0.057, 0.036] unclear |

Not evaluable, fewer than 6 base landscapes left with both methods. 1e-2: alfak-dev with time points 1 and 2; 1 and 4, and alfak-main with every input (0 to 4 populations left). Table E shows which method is missing.

**Table 2.5 C. KARST by itself, fitted landscape.**

| Rate | Time points | Populations | Error, observed (below 1) | Error, one step (below 1) | Right sign (above 0.5) | Value correlation, observed | Value correlation, one step | Order correlation, observed | Order correlation, one step |
|---|---|---|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | 100 | 1.16 [0.97, 1.33] | 1.02 [0.92, 1.12] | **0.87 [0.82, 0.88]** | **0.52 [0.45, 0.59]** | **0.33 [0.28, 0.38]** | **0.55 [0.48, 0.60]** | **0.37 [0.32, 0.47]** |
| 5e-5 | 1 to 4 | 100 | **0.86 [0.78, 0.96]** | 0.88 [0.78, 1.06] | **0.86 [0.84, 0.88]** | **0.69 [0.63, 0.76]** | **0.50 [0.43, 0.55]** | **0.68 [0.62, 0.73]** | **0.55 [0.49, 0.61]** |
| 5e-5 | 1 and 4 | 100 | 0.88 [0.82, 1.10] | 0.96 [0.83, 1.09] | **0.84 [0.83, 0.88]** | **0.70 [0.66, 0.75]** | **0.47 [0.38, 0.57]** | **0.69 [0.65, 0.72]** | **0.57 [0.47, 0.66]** |
| 1.1e-4 | 1 and 2 | 108 | **0.66 [0.63, 0.74]** | **0.63 [0.58, 0.71]** | **0.88 [0.80, 0.89]** | **0.57 [0.49, 0.73]** | **0.47 [0.33, 0.59]** | **0.55 [0.50, 0.73]** | **0.49 [0.38, 0.61]** |
| 1.1e-4 | 1 to 4 | 108 | **0.61 [0.56, 0.66]** | **0.58 [0.53, 0.63]** | **0.88 [0.85, 0.89]** | **0.72 [0.65, 0.77]** | **0.57 [0.50, 0.62]** | **0.67 [0.59, 0.73]** | **0.58 [0.53, 0.64]** |
| 1.1e-4 | 1 and 4 | 108 | **0.67 [0.57, 0.72]** | **0.64 [0.56, 0.66]** | **0.89 [0.85, 0.90]** | **0.74 [0.68, 0.80]** | **0.58 [0.52, 0.62]** | **0.71 [0.62, 0.78]** | **0.58 [0.53, 0.65]** |
| 4.9e-4 | 1 and 2 | 100 | 1.03 [0.98, 1.11] | 1.17 [1.10, 1.36] (!) | 0.49 [0.47, 0.54] | **0.43 [0.35, 0.60]** | **0.44 [0.36, 0.57]** | **0.46 [0.37, 0.55]** | **0.50 [0.37, 0.57]** |
| 4.9e-4 | 1 to 4 | 100 | **0.87 [0.83, 0.90]** | **0.86 [0.81, 0.87]** | **0.73 [0.67, 0.79]** | **0.62 [0.54, 0.68]** | **0.61 [0.55, 0.65]** | **0.60 [0.48, 0.65]** | **0.63 [0.60, 0.75]** |
| 4.9e-4 | 1 and 4 | 100 | **0.85 [0.83, 0.88]** | **0.88 [0.84, 0.90]** | **0.74 [0.66, 0.78]** | **0.67 [0.58, 0.75]** | **0.65 [0.60, 0.71]** | **0.64 [0.58, 0.76]** | **0.67 [0.62, 0.77]** |
| 2.2e-3 | 1 and 2 | 90 | 1.12 [1.08, 1.18] (!) | 1.36 [1.25, 1.88] (!) | 0.25 [0.21, 0.33] (!) | **0.06 [0.01, 0.15]** | 0.07 [-0.01, 0.27] | **0.07 [0.02, 0.20]** | 0.05 [-0.02, 0.31] |
| 2.2e-3 | 1 to 4 | 82 | 1.05 [1.01, 1.11] (!) | 1.23 [1.08, 1.43] (!) | 0.32 [0.22, 0.48] (!) | **0.20 [0.12, 0.33]** | **0.22 [0.13, 0.39]** | **0.12 [0.06, 0.22]** | **0.24 [0.15, 0.36]** |
| 2.2e-3 | 1 and 4 | 82 | 1.06 [0.99, 1.13] | 1.25 [1.06, 1.48] (!) | 0.30 [0.19, 0.51] | **0.22 [0.15, 0.35]** | **0.22 [0.16, 0.41]** | **0.18 [0.11, 0.31]** | **0.25 [0.19, 0.37]** |
| 1e-2 | 1 and 2 | 54 | 1.07 [1.02, 1.27] (!) | 3.55 [2.44, 5.62] (!) | 0.50 [0.40, 0.57] | 0.02 [-0.01, 0.25] | 0.01 [-0.09, 0.17] | **0.10 [0.04, 0.30]** | 0.04 [-0.11, 0.15] |
| 1e-2 | 1 to 4 | 47 | 2.60 [1.26, 4.97] (!) | 1.95 [1.43, 3.26] (!) | 0.54 [0.44, 0.60] | -0.01 [-0.04, 0.15] | -0.01 [-0.11, 0.00] | **0.05 [0.02, 0.13]** | 0.03 [-0.04, 0.11] |
| 1e-2 | 1 and 4 | 47 | 1.03 [1.00, 1.16] | 2.64 [1.63, 5.19] (!) | 0.54 [0.43, 0.60] | 0.05 [-0.02, 0.27] | 0.04 [-0.13, 0.29] | **0.06 [0.02, 0.20]** | 0.05 [-0.10, 0.25] |

**Table 2.5 D. KARST by itself, forecast.** The first six value columns are differences, positive = KARST better.

| Rate | Time points | Populations | Similarity, against the flat landscape's forecast | Log score, against it | Direction, against it | Similarity, against no change | Log score, against no change | Direction, against no change | Distance moved by KARST | Reading | Points too far | Distance, flat landscape's forecast | Distance, true landscape's forecast |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | 100 | +0.008 better | -0.29 **worse** | -0.45 **worse** | +0.010 better | +0.26 better | +0.28 better | 0.51 [0.35, 0.57] | too little | 6% | 0.19 | 0.92 |
| 5e-5 | 1 to 4 | 100 | +0.088 better | +0.024 unclear | -0.019 unclear | +0.090 better | +0.67 better | +0.57 better | 0.63 [0.57, 0.72] | too little | 11% | 0.18 | 0.93 |
| 5e-5 | 1 and 4 | 100 | +0.051 better | -0.042 unclear | -0.081 unclear | +0.053 better | +0.50 better | +0.51 better | 0.54 [0.46, 0.62] | too little | 4% | 0.18 | 0.93 |
| 1.1e-4 | 1 and 2 | 108 | +0.11 better | -0.060 unclear | -0.32 **worse** | +0.11 better | +0.73 better | +0.33 better | 0.60 [0.50, 0.72] | too little | 9% | 0.14 | 0.92 |
| 1.1e-4 | 1 to 4 | 108 | +0.11 better | -0.045 unclear | +0.17 unclear | +0.11 better | +0.91 better | +0.51 better | 0.68 [0.61, 0.77] | too little | 8% | 0.15 | 0.93 |
| 1.1e-4 | 1 and 4 | 108 | +0.084 better | -0.10 **worse** | +0.027 unclear | +0.085 better | +0.65 better | +0.43 better | 0.57 [0.51, 0.66] | too little | 5% | 0.15 | 0.93 |
| 4.9e-4 | 1 and 2 | 99 | +0.029 unclear | -0.085 unclear | -0.082 **worse** | +0.031 unclear | +0.81 better | +0.50 better | 0.74 [0.59, 0.78] | too little | 15% | 0.10 | 0.87 |
| 4.9e-4 | 1 to 4 | 99 | +0.097 better | -0.005 unclear | -0.030 unclear | +0.098 better | +0.84 better | +0.43 better | 0.72 [0.61, 0.75] | too little | 10% | 0.12 | 0.90 |
| 4.9e-4 | 1 and 4 | 99 | +0.074 better | -0.21 **worse** | -0.11 unclear | +0.074 better | +0.50 better | +0.30 better | 0.67 [0.56, 0.73] | too little | 10% | 0.12 | 0.90 |
| 2.2e-3 | 1 and 2 | 75 | -0.003 unclear | -0.29 **worse** | -0.35 **worse** | -0.003 unclear | +0.091 unclear | +0.092 better | 0.62 [0.44, 0.78] | too little | 15% | 0.05 | 0.78 |
| 2.2e-3 | 1 to 4 | 69 | +0.007 unclear | -0.18 **worse** | -0.45 **worse** | +0.008 unclear | +0.71 better | +0.030 unclear | 0.68 [0.62, 0.80] | too little | 9% | 0.05 | 0.82 |
| 2.2e-3 | 1 and 4 | 56 | +0.005 unclear | -0.55 **worse** | -0.44 **worse** | +0.005 unclear | +0.36 unclear | +0.003 unclear | 0.73 [0.63, 0.99] | too little | 15% | 0.05 | 0.82 |
| 1e-2 | 1 to 4 | 9 | +0.035 better | +0.059 unclear | -0.44 **worse** | +0.035 better | +1.03 better | +0.031 unclear | 0.85 [0.79, 0.93] | too little | 14% | 0.02 | 0.81 |

**Table 2.5 E. Populations left: KARST / alfak-dev / alfak-main.**

| Rate | Simulated | Fitted landscape, time points 1 and 2 | Fitted landscape, time points 1 to 4 | Fitted landscape, time points 1 and 4 | Forecast, time points 1 and 2 | Forecast, time points 1 to 4 | Forecast, time points 1 and 4 |
|---|---|---|---|---|---|---|---|
| 5e-5 | 100 | 100 / 91 / 34 | 100 / 92 / 76 | 100 / 90 / 67 | 100 / 91 / 34 | 100 / 92 / 76 | 100 / 90 / 67 |
| 1.1e-4 | 108 | 108 / 100 / 61 | 108 / 107 / 98 | 108 / 106 / 92 | 108 / 100 / 61 | 108 / 107 / 98 | 108 / 106 / 92 |
| 4.9e-4 | 100 | 100 / 99 / 89 | 100 / 99 / 99 | 100 / 97 / 87 | 99 / 99 / 89 | 99 / 99 / 99 | 99 / 97 / 87 |
| 2.2e-3 | 96 | 90 / 65 / 32 | 82 / 77 / 58 | 82 / 69 / 35 | 75 / 64 / 32 | 69 / 68 / 56 | 56 / 56 / 34 |
| 1e-2 | 96 | 54 / 4 / 0 | 47 / 10 / 0 | 47 / 2 / 0 | 4 / 4 / 0 | 9 / 10 / 0 | 2 / 2 / 0 |

**Table 2.5 F. Sub-types, fitness error one step away against alfak-dev: number of populations in which KARST is better / equal / worse.** These are counts. For the fitness measures of a sub-type no label exists.

| Sub-type | Time points | 5e-5 | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|---|
| additive optimum | 1 and 2 | 15 / 0 / 1 | 16 / 0 / 0 | 16 / 0 / 4 | 9 / 0 / 3 | none |
|  | 1 to 4 | 16 / 0 / 1 | 20 / 0 / 0 | 20 / 0 / 0 | 9 / 0 / 9 | none |
|  | 1 and 4 | 13 / 0 / 2 | 20 / 0 / 0 | 15 / 0 / 5 | 10 / 0 / 1 | none |
| pairwise epistasis | 1 and 2 | 17 / 0 / 0 | 23 / 0 / 0 | 12 / 0 / 8 | 11 / 0 / 2 | none |
|  | 1 to 4 | 18 / 0 / 0 | 24 / 0 / 0 | 19 / 0 / 1 | 3 / 0 / 7 | none |
|  | 1 and 4 | 17 / 0 / 0 | 24 / 0 / 0 | 17 / 0 / 3 | 8 / 0 / 1 | none |
| dosage balance | 1 and 2 | 14 / 0 / 6 | 24 / 0 / 0 | 10 / 0 / 10 | 10 / 0 / 5 | 1 / 0 / 1 |
|  | 1 to 4 | 13 / 0 / 6 | 23 / 0 / 0 | 20 / 0 / 0 | 8 / 0 / 8 | 2 / 0 / 1 |
|  | 1 and 4 | 13 / 0 / 6 | 22 / 0 / 0 | 19 / 0 / 0 | 13 / 0 / 3 | none |
| competing peaks | 1 and 2 | 18 / 0 / 1 | 16 / 0 / 0 | 14 / 0 / 6 | 10 / 0 / 4 | 0 / 0 / 2 |
|  | 1 to 4 | 15 / 0 / 3 | 16 / 0 / 0 | 19 / 0 / 1 | 12 / 0 / 8 | 2 / 0 / 4 |
|  | 1 and 4 | 16 / 0 / 3 | 16 / 0 / 0 | 20 / 0 / 0 | 19 / 0 / 1 | 2 / 0 / 0 |
| multistate NK | 1 and 2 | 15 / 0 / 4 | 18 / 0 / 3 | 12 / 0 / 7 | 7 / 0 / 4 | none |
|  | 1 to 4 | 9 / 0 / 11 | 24 / 0 / 0 | 17 / 0 / 2 | 8 / 0 / 0 | none |
|  | 1 and 4 | 18 / 0 / 2 | 24 / 0 / 0 | 17 / 0 / 1 | 4 / 0 / 4 | none |

**Table 2.5 G. Sub-types, direction of change against alfak-dev: better / equal / worse.**

| Sub-type | Time points | 5e-5 | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|---|
| additive optimum | 1 and 2 | 5 / 0 / 11 | 3 / 0 / 13 | 18 / 0 / 2 | 8 / 0 / 4 | none |
|  | 1 to 4 | 4 / 0 / 13 | 7 / 0 / 13 | 13 / 0 / 7 | 9 / 0 / 9 | none |
|  | 1 and 4 | 5 / 0 / 10 | 8 / 0 / 12 | 12 / 0 / 8 | 4 / 0 / 3 | none |
| pairwise epistasis | 1 and 2 | 4 / 0 / 13 | 7 / 0 / 16 | 17 / 0 / 3 | 7 / 0 / 5 | none |
|  | 1 to 4 | 8 / 0 / 10 | 8 / 0 / 16 | 9 / 0 / 11 | 4 / 0 / 3 | none |
|  | 1 and 4 | 9 / 0 / 8 | 9 / 0 / 15 | 8 / 0 / 12 | 3 / 0 / 3 | none |
| dosage balance | 1 and 2 | 8 / 0 / 12 | 6 / 0 / 18 | 10 / 0 / 10 | 13 / 0 / 2 | 2 / 0 / 0 |
|  | 1 to 4 | 6 / 0 / 13 | 9 / 0 / 14 | 12 / 0 / 8 | 7 / 0 / 9 | 1 / 0 / 2 |
|  | 1 and 4 | 9 / 0 / 10 | 13 / 0 / 9 | 13 / 0 / 6 | 8 / 0 / 8 | none |
| competing peaks | 1 and 2 | 3 / 0 / 16 | 9 / 0 / 7 | 15 / 0 / 5 | 6 / 0 / 8 | 1 / 0 / 1 |
|  | 1 to 4 | 10 / 0 / 8 | 7 / 0 / 9 | 13 / 0 / 7 | 9 / 0 / 11 | 5 / 0 / 1 |
|  | 1 and 4 | 12 / 0 / 7 | 8 / 0 / 8 | 13 / 0 / 7 | 11 / 0 / 9 | 0 / 0 / 2 |
| multistate NK | 1 and 2 | 7 / 0 / 12 | 12 / 0 / 9 | 10 / 0 / 9 | 6 / 0 / 5 | none |
|  | 1 to 4 | 5 / 0 / 15 | 7 / 0 / 17 | 1 / 0 / 18 | 7 / 0 / 0 | none |
|  | 1 and 4 | 6 / 0 / 14 | 11 / 0 / 13 | 5 / 0 / 13 | 6 / 0 / 1 | none |

Figures: [fitted landscape](TRJ_fig_Ver2/page_structured_landscapes_fitness.png), [forecast](TRJ_fig_Ver2/page_structured_landscapes_forecast.png); sub-types: [error one step away](TRJ_fig_Ver2/subtypes_structured_fitness_error_one_step_away.png), [direction of change](TRJ_fig_Ver2/subtypes_structured_agreement_in_the_direction_of_change.png). All six measures: `TRJ_tables_Ver2/comparison_with_alfak_sub_types.tsv`.

**Reading.** KARST gets the signs right most often here: 0.84 to 0.89 at 5e-5 and 1.1e-4, and 0.88 against 0.43 (107 populations) against alfak-dev at 1.1e-4 with time points 1 to 4. At 1.1e-4 it is better on all three fitness measures in every field. At 4.9e-4 and 2.2e-3 its forecast is better on similarity and on the log score in every field, also where KARST itself is wrong. The right sign is worse than alfak's in 5 fields: 4.9e-4, 1 and 2, alfak-main 0.52 against 0.63 (89); 2.2e-3, 1 and 2, alfak-dev 0.24 against 0.51 (65); 2.2e-3, 1 and 2, alfak-main 0.30 against 0.53 (32); 2.2e-3, 1 to 4, alfak-main 0.42 against 0.58 (57); 1e-2, 1 to 4, alfak-dev 0.17 against 0.49 (9). The direction of change is worse at 5e-5 with time points 1 and 2 (0.22 against 0.60 (91) alfak-dev) and 1 to 4 (0.49 against 0.64 (92) alfak-dev, 0.69 against 0.72 (76) alfak-main), and in two fields at 1.1e-4.

**Sub-types.** At 1.1e-4 the error one step away is better in 107 of 107 populations with time points 1 to 4 (table F, all five rows). Rows of table F with more populations worse than better: multistate NK at 5e-5 with 1 to 4 (9 better, 11 worse), pairwise epistasis at 2.2e-3 with 1 to 4 (3 better, 7 worse), and competing peaks at 1e-2 (2 and 6 populations). The poorer direction of change at 5e-5 does not come from one sub-type: each of the five is labelled worse in at least one field there. At the other rates a sub-type has fewer than 6 base landscapes and no label.

**Against assuming no differences** (table D). KARST's forecast beats the one that assumes no fitness differences on similarity at 5e-5, 1.1e-4, 4.9e-4 (1 to 4; 1 and 4), 1e-2 (1 to 4). On the log score it is worse at 5e-5 (1 and 2), 1.1e-4 (1 and 4), 4.9e-4 (1 and 4), 2.2e-3, on the direction of change at 5e-5 (1 and 2), 1.1e-4 (1 and 2), 4.9e-4 (1 and 2), 2.2e-3, 1e-2 (1 to 4); it is better on neither at any rate. A rate without brackets holds for all three inputs.

**Where it fails.** At 5e-5 the errors are not shown to be below 1 at both distances with any input, although the signs are right: with time points 1 and 2 the error at observed karyotypes is 1.16 [0.97, 1.33] beside a right sign of 0.87. At 4.9e-4 with time points 1 and 2 the error one step away is above 1, 1.17 [1.10, 1.36], and the signs are at chance, 0.49 [0.47, 0.54]. At 2.2e-3 it is wrong with every input: right sign 0.25, 0.32, 0.30, the lowest of all landscapes. At 1e-2 the error one step away is far above 1, and 4, 9, 2 of 96 populations have a KARST forecast.

### 2.6 Landscapes with drivers

**What it is.** A random background plus one event that changes fitness by a factor of 1.3 or 2. Three sub-types: a chromosome event, a context-dependent event, isolated karyotypes. 54 to 80 populations per rate. From 1.1e-4 to 2.2e-3 only 6 to 8 base landscapes are left for the comparison in every field that can be evaluated.

**Table 2.6 A. Fitted landscape, KARST against alfak.**

| Rate | Time points | Against | Populations (base landscapes) | Fitness error, observed karyotypes | Fitness error, one step away | Right sign |
|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | alfak-dev | 64 (27), 66 (28) | 0.73 / 2.44; +1.63 [0.79, 3.71] better | 0.74 / 1.79; +1.15 [0.64, 2.48] better | 0.71 / 0.57; +0.15 [0.081, 0.17] better |
| 5e-5 | 1 and 2 | alfak-main | 51 (26) | 0.70 / 1.27; +0.74 [0.28, 4.24] better | 0.73 / 1.14; +0.37 [0.23, 4.05] better | 0.73 / 0.69; +0.021 [-0.005, 0.069] unclear |
| 5e-5 | 1 to 4 | alfak-dev | 76 (30), 78 (30) | 0.67 / 1.09; +0.49 [0.19, 1.07] better | 0.72 / 1.22; +0.59 [0.38, 1.08] better | 0.69 / 0.55; +0.17 [0.082, 0.22] better |
| 5e-5 | 1 to 4 | alfak-main | 74 (30), 75 (30) | 0.66 / 0.96; +0.34 [0.085, 0.83] better | 0.67 / 1.03; +0.34 [0.15, 0.91] better | 0.70 / 0.68; +0.029 [-0.021, 0.065] unclear |
| 5e-5 | 1 and 4 | alfak-dev | 72 (30), 75 (30) | 0.73 / 2.60; +1.88 [0.46, 28.3] better | 0.67 / 2.29; +1.54 [0.69, 25.4] better | 0.70 / 0.56; +0.13 [0.10, 0.19] better |
| 5e-5 | 1 and 4 | alfak-main | 70 (30), 71 (30) | 0.72 / 25.2; +24.5 [0.61, 272] better | 0.66 / 16.9; +16.3 [0.72, 202] better | 0.71 / 0.65; +0.052 [-0.019, 0.080] unclear |
| 1.1e-4 | 1 and 2 | alfak-dev | 62 (8) | 0.70 / 5.50; +4.87 [0.54, 12.1] better | 0.73 / 5.16; +4.54 [0.52, 12.0] better | 0.71 / 0.50; +0.20 [0.12, 0.26] better |
| 1.1e-4 | 1 and 2 | alfak-main | 57 (8) | 0.71 / 6.22; +5.57 [0.29, 21.0] better | 0.73 / 5.11; +4.45 [0.31, 19.1] better | 0.72 / 0.66; +0.098 [-0.006, 0.12] unclear |
| 1.1e-4 | 1 to 4 | alfak-dev | 66 (8) | 0.68 / 2.25; +1.57 [0.58, 13.3] better | 0.63 / 1.93; +1.31 [0.60, 13.1] better | 0.71 / 0.48; +0.23 [0.16, 0.26] better |
| 1.1e-4 | 1 to 4 | alfak-main | 63 (8) | 0.68 / 2.11; +1.44 [0.27, 11.1] better | 0.66 / 1.82; +1.21 [0.20, 10.8] better | 0.73 / 0.70; +0.077 [-0.016, 0.12] unclear |
| 1.1e-4 | 1 and 4 | alfak-dev | 66 (8) | 0.74 / 31.9; +31.2 [4.21, 220] better | 0.68 / 24.6; +23.9 [5.37, 167] better | 0.72 / 0.53; +0.17 [0.043, 0.25] better |
| 1.1e-4 | 1 and 4 | alfak-main | 62 (8) | 0.76 / 91.9; +91.2 [6.33, 358] better | 0.75 / 83.3; +82.6 [8.78, 261] better | 0.74 / 0.65; +0.11 [0.013, 0.16] better |
| 4.9e-4 | 1 and 2 | alfak-dev | 52 (7) | 0.91 / 14.9; +14.1 [0.79, 25.6] better | 1.00 / 9.45; +8.48 [0.51, 22.8] better | 0.48 / 0.52; -0.054 [-0.071, 0.019] unclear |
| 4.9e-4 | 1 and 2 | alfak-main | 49 (7) | 0.90 / 17.3; +16.5 [1.28, 18.7] better | 0.98 / 14.3; +13.2 [0.48, 20.4] better | 0.52 / 0.65; -0.14 [-0.19, -0.041] **worse** |
| 4.9e-4 | 1 to 4 | alfak-dev | 54 (7) | 0.85 / 6.23; +5.33 [0.40, 16.6] better | 0.83 / 6.06; +5.20 [0.36, 15.7] better | 0.57 / 0.54; +0.029 [-0.025, 0.077] unclear |
| 4.9e-4 | 1 to 4 | alfak-main | 53 (7) | 0.84 / 11.3; +10.4 [0.49, 19.7] better | 0.85 / 8.59; +7.72 [0.29, 23.3] better | 0.64 / 0.66; -0.011 [-0.053, -0.003] **worse** |
| 4.9e-4 | 1 and 4 | alfak-dev | 54 (7) | 0.88 / 341; +340 [197, 417] better | 0.85 / 302; +301 [211, 421] better | 0.56 / 0.56; +0.021 [-0.041, 0.043] unclear |
| 4.9e-4 | 1 and 4 | alfak-main | 47 (7) | 0.84 / 537; +536 [275, 689] better | 0.85 / 342; +341 [275, 603] better | 0.65 / 0.63; +0.025 [0.007, 0.038] better |
| 2.2e-3 | 1 and 2 | alfak-dev | 27 (8) | 1.02 / 11.4; +10.4 [0.15, 47.7] better | 1.20 / 11.6; +10.5 [-0.73, 41.1] unclear | 0.40 / 0.54; -0.13 [-0.23, -0.10] **worse** |
| 2.2e-3 | 1 and 2 | alfak-main | 16 (6) | 1.02 / 9.93; +8.92 [0.044, 346] better | 1.03 / 10.8; +9.82 [-0.015, 264] unclear | 0.42 / 0.56; -0.14 [-0.24, -0.076] **worse** |
| 2.2e-3 | 1 to 4 | alfak-dev | 25 (8) | 0.96 / 1.09; +0.12 [-0.046, 19.5] unclear | 0.94 / 1.05; +0.083 [-0.032, 17.6] unclear | 0.55 / 0.52; +0.053 [-0.024, 0.094] unclear |
| 2.2e-3 | 1 to 4 | alfak-main | 22 (8) | 0.95 / 1.13; +0.16 [-0.016, 11.2] unclear | 0.94 / 1.02; +0.067 [-0.064, 10.2] unclear | 0.59 / 0.59; +0.019 [-0.018, 0.045] unclear |
| 2.2e-3 | 1 and 4 | alfak-dev | 25 (8) | 0.97 / 91.0; +90.1 [0.22, 200] better | 0.94 / 87.8; +86.8 [0.11, 204] better | 0.56 / 0.51; +0.065 [0.004, 0.16] better |
| 2.2e-3 | 1 and 4 | alfak-main | 19 (7) | 0.97 / 198; +197 [0.35, 698] better | 0.95 / 192; +191 [0.38, 654] better | 0.62 / 0.54; +0.060 [-0.039, 0.084] unclear |

Not evaluable, fewer than 6 base landscapes left with both methods. 1e-2: all inputs, both versions of alfak (0 populations left). Table E shows which method is missing.

**Table 2.6 B. Forecast, KARST against alfak.**

| Rate | Time points | Against | Populations (base landscapes) | Similarity | Log score | Direction of change |
|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | alfak-dev | 66 (28) | 0.40 / 0.15; +0.20 [0.11, 0.29] better | -7.37 / -9.38; +1.51 [0.63, 2.28] better | 0.47 / 0.49; +0.028 [-0.17, 0.11] unclear |
| 5e-5 | 1 and 2 | alfak-main | 51 (26) | 0.39 / 0.19; +0.11 [0.058, 0.25] better | -7.52 / -8.74; +0.91 [0.28, 2.40] better | 0.47 / 0.49; -0.006 [-0.19, 0.064] unclear |
| 5e-5 | 1 to 4 | alfak-dev | 78 (30) | 0.66 / 0.45; +0.16 [0.081, 0.26] better | -4.18 / -6.63; +1.09 [0.27, 2.43] better | 0.58 / 0.52; +0.035 [-0.11, 0.20] unclear |
| 5e-5 | 1 to 4 | alfak-main | 75 (30) | 0.66 / 0.53; +0.071 [0.028, 0.15] better | -4.44 / -6.01; +0.52 [-0.088, 1.20] unclear | 0.58 / 0.48; +0.055 [-0.10, 0.21] unclear |
| 5e-5 | 1 and 4 | alfak-dev | 75 (30) | 0.62 / 0.48; +0.10 [0.049, 0.17] better | -4.75 / -5.77; +0.97 [0.39, 1.82] better | 0.37 / 0.38; +0.018 [-0.32, 0.25] unclear |
| 5e-5 | 1 and 4 | alfak-main | 71 (30) | 0.59 / 0.35; +0.20 [0.11, 0.24] better | -4.96 / -7.50; +1.88 [0.54, 3.18] better | 0.40 / 0.29; +0.004 [-0.23, 0.29] unclear |
| 1.1e-4 | 1 and 2 | alfak-dev | 62 (8) | 0.41 / 0.16; +0.21 [0.12, 0.26] better | -8.33 / -10.5; +1.60 [1.01, 2.07] better | 0.50 / 0.34; +0.082 [0.015, 0.26] better |
| 1.1e-4 | 1 and 2 | alfak-main | 57 (8) | 0.33 / 0.17; +0.16 [0.082, 0.32] better | -8.74 / -10.6; +1.69 [1.04, 2.49] better | 0.50 / 0.33; +0.14 [-0.055, 0.35] unclear |
| 1.1e-4 | 1 to 4 | alfak-dev | 66 (8) | 0.68 / 0.39; +0.23 [0.20, 0.38] better | -5.80 / -7.49; +2.02 [1.29, 3.06] better | 0.36 / 0.36; -0.075 [-0.17, 0.18] unclear |
| 1.1e-4 | 1 to 4 | alfak-main | 63 (8) | 0.65 / 0.38; +0.15 [0.13, 0.28] better | -6.31 / -8.12; +1.28 [0.83, 2.58] better | 0.41 / 0.38; -0.026 [-0.093, 0.050] unclear |
| 1.1e-4 | 1 and 4 | alfak-dev | 66 (8) | 0.62 / 0.43; +0.21 [0.062, 0.29] better | -5.95 / -7.11; +1.24 [0.66, 2.75] better | 0.07 / 0.24; -0.19 [-0.61, 0.19] unclear |
| 1.1e-4 | 1 and 4 | alfak-main | 62 (8) | 0.58 / 0.28; +0.28 [0.18, 0.38] better | -6.55 / -8.91; +2.27 [1.44, 3.71] better | 0.12 / 0.32; -0.19 [-0.60, 0.023] unclear |
| 4.9e-4 | 1 and 2 | alfak-dev | 52 (7) | 0.26 / 0.11; +0.13 [0.017, 0.17] better | -11.0 / -12.2; +0.97 [0.33, 2.37] better | 0.22 / 0.19; +0.040 [0.022, 0.15] better |
| 4.9e-4 | 1 and 2 | alfak-main | 49 (7) | 0.26 / 0.13; +0.11 [0.052, 0.15] better | -11.0 / -11.9; +1.11 [0.56, 1.29] better | 0.23 / 0.19; +0.089 [0.007, 0.20] better |
| 4.9e-4 | 1 to 4 | alfak-dev | 54 (7) | 0.42 / 0.29; +0.18 [0.062, 0.28] better | -9.58 / -10.5; +1.77 [0.14, 2.03] better | 0.08 / 0.14; -0.045 [-0.32, 0.003] unclear |
| 4.9e-4 | 1 to 4 | alfak-main | 53 (7) | 0.42 / 0.26; +0.20 [0.059, 0.25] better | -9.58 / -11.5; +1.90 [0.093, 2.08] better | 0.08 / 0.12; -0.082 [-0.30, 0.034] unclear |
| 4.9e-4 | 1 and 4 | alfak-dev | 54 (7) | 0.39 / 0.27; +0.12 [0.073, 0.22] better | -9.87 / -10.7; +1.38 [0.53, 1.63] better | 0.00 / 0.06; -0.041 [-0.44, 0.043] unclear |
| 4.9e-4 | 1 and 4 | alfak-main | 47 (7) | 0.44 / 0.28; +0.20 [0.10, 0.26] better | -9.10 / -10.1; +1.77 [1.04, 2.59] better | 0.00 / 0.08; -0.080 [-0.43, 0.14] unclear |
| 2.2e-3 | 1 and 2 | alfak-dev | 26 (8) | 0.26 / 0.03; +0.18 [0.018, 0.33] better | -10.9 / -13.3; +1.66 [0.31, 3.82] better | 0.22 / 0.11; +0.062 [-0.041, 0.17] unclear |
| 2.2e-3 | 1 and 2 | alfak-main | 16 (6) | 0.20 / 0.02; +0.15 [0.071, 0.34] better | -11.6 / -13.1; +1.25 [0.51, 4.80] better | 0.25 / 0.15; +0.15 [-0.065, 0.19] unclear |
| 2.2e-3 | 1 to 4 | alfak-dev | 23 (8) | 0.56 / 0.34; +0.25 [0.076, 0.35] better | -8.38 / -9.40; +1.90 [-0.023, 2.88] unclear | 0.02 / 0.16; -0.31 [-0.40, 0.097] unclear |
| 2.2e-3 | 1 to 4 | alfak-main | 22 (8) | 0.50 / 0.33; +0.18 [0.001, 0.46] better | -8.75 / -9.70; +1.08 [-0.032, 3.16] unclear | 0.02 / 0.14; -0.014 [-0.47, 0.43] unclear |
| 2.2e-3 | 1 and 4 | alfak-dev | 22 (8) | 0.55 / 0.31; +0.27 [0.049, 0.54] better | -8.36 / -11.2; +2.80 [0.50, 3.65] better | -0.18 / 0.22; -0.38 [-0.52, -0.080] **worse** |
| 2.2e-3 | 1 and 4 | alfak-main | 19 (7) | 0.43 / 0.31; +0.19 [0.056, 0.29] better | -8.85 / -12.1; +0.85 [0.45, 3.77] better | -0.24 / 0.32; -0.38 [-0.98, -0.052] **worse** |

Not evaluable, fewer than 6 base landscapes left with both methods. 1e-2: all inputs, both versions of alfak (0 populations left). Table E shows which method is missing.

**Table 2.6 C. KARST by itself, fitted landscape.**

| Rate | Time points | Populations | Error, observed (below 1) | Error, one step (below 1) | Right sign (above 0.5) | Value correlation, observed | Value correlation, one step | Order correlation, observed | Order correlation, one step |
|---|---|---|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | 78, 80 | **0.76 [0.72, 0.83]** | **0.79 [0.71, 0.95]** | **0.70 [0.67, 0.72]** | **0.71 [0.66, 0.78]** | **0.44 [0.36, 0.48]** | **0.73 [0.67, 0.76]** | **0.52 [0.40, 0.62]** |
| 5e-5 | 1 to 4 | 78, 80 | **0.67 [0.59, 0.72]** | **0.72 [0.59, 0.78]** | **0.69 [0.67, 0.72]** | **0.74 [0.73, 0.79]** | **0.47 [0.41, 0.55]** | **0.73 [0.67, 0.79]** | **0.54 [0.42, 0.59]** |
| 5e-5 | 1 and 4 | 77, 80 | **0.73 [0.69, 0.76]** | **0.71 [0.63, 0.77]** | **0.70 [0.66, 0.73]** | **0.76 [0.72, 0.80]** | **0.50 [0.37, 0.55]** | **0.71 [0.66, 0.74]** | **0.53 [0.38, 0.59]** |
| 1.1e-4 | 1 and 2 | 66 | **0.70 [0.65, 0.77]** | **0.73 [0.63, 0.79]** | **0.71 [0.67, 0.73]** | **0.66 [0.64, 0.77]** | **0.46 [0.20, 0.61]** | **0.67 [0.57, 0.72]** | **0.51 [0.17, 0.69]** |
| 1.1e-4 | 1 to 4 | 66 | **0.68 [0.62, 0.74]** | **0.63 [0.60, 0.74]** | **0.71 [0.70, 0.72]** | **0.71 [0.57, 0.79]** | **0.45 [0.19, 0.65]** | **0.63 [0.50, 0.73]** | **0.49 [0.18, 0.70]** |
| 1.1e-4 | 1 and 4 | 66 | **0.74 [0.69, 0.79]** | **0.68 [0.66, 0.79]** | **0.72 [0.69, 0.74]** | **0.75 [0.66, 0.83]** | **0.49 [0.22, 0.65]** | **0.67 [0.61, 0.73]** | **0.52 [0.20, 0.68]** |
| 4.9e-4 | 1 and 2 | 54 | 0.91 [0.80, 1.03] | 1.00 [0.97, 1.39] | 0.48 [0.46, 0.55] | **0.48 [0.44, 0.59]** | **0.43 [0.42, 0.61]** | **0.49 [0.36, 0.61]** | **0.52 [0.46, 0.63]** |
| 4.9e-4 | 1 to 4 | 54 | **0.85 [0.80, 0.88]** | **0.83 [0.77, 0.86]** | **0.57 [0.53, 0.62]** | **0.50 [0.42, 0.59]** | **0.54 [0.50, 0.60]** | **0.45 [0.30, 0.55]** | **0.58 [0.53, 0.66]** |
| 4.9e-4 | 1 and 4 | 54 | **0.88 [0.85, 0.90]** | **0.85 [0.84, 0.87]** | **0.56 [0.54, 0.61]** | **0.54 [0.51, 0.65]** | **0.62 [0.53, 0.67]** | **0.52 [0.36, 0.61]** | **0.61 [0.59, 0.65]** |
| 2.2e-3 | 1 and 2 | 51 | 1.04 [0.88, 1.09] | 1.45 [1.19, 2.45] (!) | 0.38 [0.35, 0.43] (!) | **0.10 [0.04, 0.18]** | **0.18 [0.12, 0.42]** | 0.14 [-0.06, 0.30] | **0.18 [0.11, 0.52]** |
| 2.2e-3 | 1 to 4 | 35 | 0.97 [0.95, 1.11] | 0.96 [0.93, 1.02] | **0.55 [0.50, 0.63]** | **0.24 [0.10, 0.33]** | **0.29 [0.18, 0.62]** | **0.16 [0.10, 0.40]** | **0.29 [0.17, 0.63]** |
| 2.2e-3 | 1 and 4 | 35 | 0.98 [0.96, 1.14] | 0.96 [0.93, 1.06] | **0.55 [0.52, 0.63]** | **0.29 [0.09, 0.38]** | **0.28 [0.23, 0.71]** | **0.22 [0.07, 0.44]** | **0.29 [0.20, 0.66]** |
| 1e-2 | 1 and 2 | 32 | 0.98 [0.93, 1.00] | 2.23 [1.62, 3.13] (!) | **0.65 [0.63, 0.65]** | **0.18 [0.15, 0.36]** | **0.19 [0.14, 0.37]** | **0.23 [0.16, 0.37]** | **0.23 [0.16, 0.41]** |
| 1e-2 | 1 to 4 | 29 | 2.49 [1.92, 2.75] (!) | 1.77 [1.39, 1.89] (!) | **0.63 [0.63, 0.65]** | -0.05 [-0.11, 0.11] | -0.06 [-0.08, 0.07] | **0.07 [0.06, 0.25]** | **0.07 [0.06, 0.19]** |
| 1e-2 | 1 and 4 | 29 | 0.97 [0.94, 1.00] | 2.33 [1.71, 2.52] (!) | **0.65 [0.63, 0.66]** | **0.37 [0.29, 0.50]** | **0.32 [0.27, 0.47]** | **0.35 [0.28, 0.55]** | **0.32 [0.26, 0.49]** |

**Table 2.6 D. KARST by itself, forecast.** The first six value columns are differences, positive = KARST better.

| Rate | Time points | Populations | Similarity, against the flat landscape's forecast | Log score, against it | Direction, against it | Similarity, against no change | Log score, against no change | Direction, against no change | Distance moved by KARST | Reading | Points too far | Distance, flat landscape's forecast | Distance, true landscape's forecast |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | 80 | +0.072 better | -0.11 unclear | -0.12 **worse** | +0.073 better | +0.65 better | +0.47 better | 0.60 [0.46, 0.65] | too little | 5% | 0.16 | 0.95 |
| 5e-5 | 1 to 4 | 80 | +0.11 better | -0.094 unclear | +0.087 unclear | +0.11 better | +0.64 better | +0.55 better | 0.67 [0.57, 0.72] | too little | 13% | 0.25 | 0.97 |
| 5e-5 | 1 and 4 | 80 | +0.047 better | -0.38 **worse** | -0.13 unclear | +0.046 better | +0.37 better | +0.31 better | 0.47 [0.37, 0.53] | too little | 5% | 0.25 | 0.97 |
| 1.1e-4 | 1 and 2 | 66 | +0.098 better | -0.27 unclear | -0.041 unclear | +0.099 better | +0.38 better | +0.46 better | 0.62 [0.53, 0.85] | too little | 10% | 0.13 | 0.95 |
| 1.1e-4 | 1 to 4 | 66 | +0.074 better | -0.058 unclear | -0.13 unclear | +0.075 better | +0.73 better | +0.36 better | 0.63 [0.48, 0.74] | too little | 5% | 0.18 | 0.94 |
| 1.1e-4 | 1 and 4 | 66 | +0.049 better | -0.34 **worse** | -0.39 **worse** | +0.050 better | +0.39 better | +0.070 unclear | 0.49 [0.37, 0.56] | too little | 3% | 0.18 | 0.94 |
| 4.9e-4 | 1 and 2 | 54 | +0.006 unclear | -0.24 **worse** | -0.20 **worse** | +0.007 unclear | +0.11 better | +0.25 better | 0.57 [0.56, 0.65] | too little | 8% | 0.09 | 0.79 |
| 4.9e-4 | 1 to 4 | 54 | +0.036 unclear | -0.49 unclear | -0.37 **worse** | +0.035 unclear | +0.035 unclear | +0.078 better | 0.66 [0.45, 0.75] | too little | 10% | 0.10 | 0.87 |
| 4.9e-4 | 1 and 4 | 54 | -0.017 unclear | -0.67 **worse** | -0.43 **worse** | -0.018 unclear | -0.10 **worse** | -0.001 unclear | 0.69 [0.42, 0.81] | too little | 15% | 0.10 | 0.87 |
| 2.2e-3 | 1 and 2 | 27 | -0.008 unclear | -0.60 **worse** | -0.091 **worse** | -0.009 unclear | -0.15 unclear | +0.22 better | 0.66 [0.51, 0.82] | too little | 14% | 0.05 | 0.77 |
| 2.2e-3 | 1 to 4 | 23 | +0.040 unclear | -0.23 **worse** | -0.46 unclear | +0.039 unclear | +0.30 unclear | +0.019 unclear | 0.48 [0.39, 0.70] | too little | 2% | 0.06 | 0.85 |
| 2.2e-3 | 1 and 4 | 22 | +0.001 unclear | -0.55 **worse** | -0.61 unclear | -0.0003 unclear | +0.14 unclear | -0.18 unclear | 0.44 [0.36, 0.52] | too little | 0% | 0.06 | 0.85 |

**Table 2.6 E. Populations left: KARST / alfak-dev / alfak-main.**

| Rate | Simulated | Fitted landscape, time points 1 and 2 | Fitted landscape, time points 1 to 4 | Fitted landscape, time points 1 and 4 | Forecast, time points 1 and 2 | Forecast, time points 1 to 4 | Forecast, time points 1 and 4 |
|---|---|---|---|---|---|---|---|
| 5e-5 | 80 | 80 / 66 / 51 | 80 / 78 / 75 | 80 / 75 / 71 | 80 / 66 / 51 | 80 / 78 / 75 | 80 / 75 / 71 |
| 1.1e-4 | 66 | 66 / 62 / 57 | 66 / 66 / 63 | 66 / 66 / 62 | 66 / 62 / 57 | 66 / 66 / 63 | 66 / 66 / 62 |
| 4.9e-4 | 54 | 54 / 52 / 49 | 54 / 54 / 53 | 54 / 54 / 47 | 54 / 52 / 49 | 54 / 54 / 53 | 54 / 54 / 47 |
| 2.2e-3 | 60 | 51 / 28 / 16 | 35 / 28 / 22 | 35 / 29 / 19 | 27 / 26 / 16 | 23 / 23 / 22 | 22 / 22 / 19 |
| 1e-2 | 60 | 32 / 0 / 0 | 29 / 0 / 0 | 29 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |

**Table 2.6 F. Sub-types, fitness error one step away against alfak-dev: number of populations in which KARST is better / equal / worse.** These are counts. For the fitness measures of a sub-type no label exists.

| Sub-type | Time points | 5e-5 | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|---|
| chromosome event | 1 and 2 | 13 / 0 / 5 | 21 / 0 / 0 | 13 / 0 / 4 | 3 / 0 / 0 | none |
|  | 1 to 4 | 15 / 0 / 5 | 21 / 0 / 1 | 16 / 0 / 2 | 3 / 0 / 0 | none |
|  | 1 and 4 | 16 / 0 / 3 | 18 / 0 / 4 | 17 / 0 / 1 | 2 / 0 / 1 | none |
| context-dependent event | 1 and 2 | 16 / 0 / 0 | 21 / 0 / 0 | 13 / 0 / 4 | 2 / 0 / 3 | none |
|  | 1 to 4 | 19 / 0 / 0 | 21 / 0 / 1 | 18 / 0 / 0 | 2 / 0 / 0 | none |
|  | 1 and 4 | 18 / 0 / 1 | 18 / 0 / 4 | 16 / 0 / 2 | 1 / 0 / 1 | none |
| isolated karyotypes | 1 and 2 | 31 / 0 / 1 | 20 / 0 / 0 | 17 / 0 / 1 | 10 / 0 / 9 | none |
|  | 1 to 4 | 36 / 0 / 3 | 22 / 0 / 0 | 17 / 0 / 1 | 14 / 0 / 6 | none |
|  | 1 and 4 | 35 / 0 / 2 | 22 / 0 / 0 | 18 / 0 / 0 | 18 / 0 / 2 | none |

**Table 2.6 G. Sub-types, direction of change against alfak-dev: better / equal / worse.**

| Sub-type | Time points | 5e-5 | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|---|
| chromosome event | 1 and 2 | 10 / 0 / 8 | 9 / 0 / 12 | 12 / 0 / 5 | 2 / 0 / 1 | none |
|  | 1 to 4 | 5 / 0 / 15 | 10 / 0 / 12 | 4 / 0 / 14 | 1 / 0 / 1 | none |
|  | 1 and 4 | 8 / 0 / 11 | 5 / 0 / 17 | 5 / 0 / 13 | 0 / 0 / 1 | none |
| context-dependent event | 1 and 2 | 8 / 0 / 8 | 11 / 0 / 10 | 13 / 0 / 4 | 4 / 0 / 0 | none |
|  | 1 to 4 | 4 / 0 / 15 | 8 / 0 / 14 | 4 / 0 / 14 | 0 / 0 / 2 | none |
|  | 1 and 4 | 5 / 0 / 14 | 8 / 0 / 14 | 6 / 0 / 12 | 1 / 0 / 1 | none |
| isolated karyotypes | 1 and 2 | 20 / 0 / 12 | 13 / 0 / 7 | 9 / 0 / 9 | 12 / 0 / 7 | none |
|  | 1 to 4 | 27 / 0 / 12 | 10 / 0 / 12 | 11 / 0 / 7 | 6 / 0 / 13 | none |
|  | 1 and 4 | 24 / 0 / 13 | 10 / 0 / 12 | 9 / 0 / 9 | 5 / 0 / 14 | none |

Figures: [fitted landscape](TRJ_fig_Ver2/page_landscapes_with_drivers_fitness.png), [forecast](TRJ_fig_Ver2/page_landscapes_with_drivers_forecast.png); sub-types: [error one step away](TRJ_fig_Ver2/subtypes_drivers_fitness_error_one_step_away.png), [direction of change](TRJ_fig_Ver2/subtypes_drivers_agreement_in_the_direction_of_change.png). All six measures: `TRJ_tables_Ver2/comparison_with_alfak_sub_types.tsv`.

**Reading.** This is the only landscape where KARST's forecast is more similar to the later data in every field up to 2.2e-3, for example 0.68 against 0.39 (66 populations) against alfak-dev at 1.1e-4 with time points 1 to 4. Its fitness error is better in every field up to 4.9e-4, and alfak's error can be very large: 0.85 against 302 (54 populations) against alfak-dev at 4.9e-4 with time points 1 and 4. KARST is worse on the right sign against alfak-main at 4.9e-4 with time points 1 and 2 (0.52 against 0.65 (49)) and 1 to 4 (0.64 against 0.66 (53)), on the right sign at 2.2e-3 with time points 1 and 2, and on the direction of change at 2.2e-3 with time points 1 and 4 (-0.18 against 0.22 (22) alfak-dev, -0.24 against 0.32 (19) alfak-main; the second becomes unclear on the common map, section 4.5, limit 3).

**Sub-types.** The advantage in similarity is firmest for isolated karyotypes, where all fields that can be evaluated are better. The direction of change is worse for the chromosome event, against both versions of alfak, at 5e-5 with time points 1 to 4 (0.58 against 0.71 (20) alfak-dev, 0.58 against 0.44 (20) alfak-main; for alfak-main the levels point the other way, see note 1) and at 1.1e-4 and 4.9e-4 with 1 and 4. It is worse for the context-dependent event with 1 and 4 at 5e-5 (-0.01 against 0.57 (19) alfak-dev) and at 4.9e-4 (-0.07 against 0.04 (14) alfak-main), and for isolated karyotypes at 2.2e-3 with 1 and 4 (both versions). Up to 4.9e-4 the three sub-types taken together hide this.

**Against assuming no differences** (table D). KARST's forecast beats the one that assumes no fitness differences on similarity at 5e-5, 1.1e-4. On the log score it is worse at 5e-5 (1 and 4), 1.1e-4 (1 and 4), 4.9e-4 (1 and 2; 1 and 4), 2.2e-3, on the direction of change at 5e-5 (1 and 2), 1.1e-4 (1 and 4), 4.9e-4, 2.2e-3 (1 and 2); it is better on neither at any rate. A rate without brackets holds for all three inputs.

**Where it fails.** By itself KARST passes all three reference points at 5e-5 and 1.1e-4 with every input. It fails at 4.9e-4 with time points 1 and 2 (right sign 0.48 [0.46, 0.55]). At 2.2e-3 the signs are wrong with time points 1 and 2 (0.38 [0.35, 0.43]) and slightly above chance with the others (0.55 [0.50, 0.63], 0.55 [0.52, 0.63]), but the error one step away is no longer shown to be below 1 (0.96 [0.93, 1.02], 0.96 [0.93, 1.06]). Only 27, 23, 22 of 60 populations have a forecast there. At 1e-2 the sign is right in 0.63 to 0.65 of the differences beside an error one step away of 1.77 to 2.33, and there is no forecast.

### 2.7 Flat landscape

**What it is.** All karyotypes are equally fit; any fitted difference is an error. There are 20 populations at 5e-5. Each higher rate has only 5, on fewer than 6 base landscapes, so only 5e-5 can be evaluated. The relative fitness error, the right sign and the correlations do not exist here; the plain fitness error (per day, 0 = perfect) takes their place.

**Table 2.7 A. Fitted landscape, KARST against alfak, plain fitness error.** Only alfak-dev at 5e-5 can be evaluated; alfak-main has 0, 1, 0 populations with the three inputs.

| Rate | Time points | Against | Populations (base landscapes) | Plain fitness error, observed karyotypes | Plain fitness error, one step away |
|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | alfak-dev | 20 (15) | 0.03 / 0.39; +0.37 [0.31, 0.39] better | 0.06 / 0.44; +0.35 [0.29, 0.40] better |
| 5e-5 | 1 to 4 | alfak-dev | 20 (15) | 0.03 / 0.16; +0.13 [0.083, 0.15] better | 0.05 / 0.18; +0.11 [0.071, 0.14] better |
| 5e-5 | 1 and 4 | alfak-dev | 20 (15) | 0.03 / 0.29; +0.27 [0.22, 0.33] better | 0.05 / 0.34; +0.29 [0.23, 0.34] better |

**Table 2.7 B. Forecast, KARST against alfak.**

| Rate | Time points | Against | Populations (base landscapes) | Similarity | Log score | Direction of change |
|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | alfak-dev | 20 (15) | 1.00 / 0.03; +0.97 [0.93, 0.98] better | -2.15 / -11.0; +8.62 [8.49, 8.89] better | -0.85 / 0.69; -1.58 [-1.60, -1.46] **worse** |
| 5e-5 | 1 to 4 | alfak-dev | 20 (15) | 1.00 / 0.27; +0.72 [0.56, 0.75] better | -2.39 / -7.12; +4.92 [2.22, 5.80] better | -0.75 / 0.72; -1.40 [-1.59, -1.05] **worse** |
| 5e-5 | 1 and 4 | alfak-dev | 20 (15) | 1.00 / 0.23; +0.76 [0.73, 0.79] better | -2.53 / -8.65; +6.12 [4.73, 6.87] better | -0.76 / 0.63; -1.45 [-1.64, -1.33] **worse** |

Not evaluable, fewer than 6 base landscapes left with both methods. 5e-5: alfak-main with every input (0 to 1 populations left). 1.1e-4: all inputs, both versions of alfak (0 to 5 populations left). 4.9e-4: all inputs, both versions of alfak (0 to 5 populations left). 2.2e-3: all inputs, both versions of alfak (0 populations left). 1e-2: all inputs, both versions of alfak (0 populations left). Table E shows which method is missing.

**Table 2.7 C.** KARST by itself on the fitted landscape: the plain errors of table A; no other measure exists.

**Table 2.7 D. KARST by itself, forecast.** The first six value columns are differences, positive = KARST better.

| Rate | Time points | Populations | Similarity, against the flat landscape's forecast | Log score, against it | Direction, against it | Similarity, against no change | Log score, against no change | Direction, against no change | Distance moved by KARST | Reading | Points too far | Distance, flat landscape's forecast | Distance, true landscape's forecast |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 5e-5 | 1 and 2 | 20 | -0.001 **worse** | -0.38 **worse** | -1.78 **worse** | -0.0003 **worse** | +0.49 better | -0.85 **worse** | 0.40 [0.39, 0.48] | too little | 1% | 0.72 | 0.72 |
| 5e-5 | 1 to 4 | 20 | -0.001 **worse** | -0.30 **worse** | -1.59 **worse** | -0.001 **worse** | +0.36 better | -0.75 **worse** | 0.55 [0.52, 0.60] | too little | 0% | 0.48 | 0.48 |
| 5e-5 | 1 and 4 | 20 | -0.001 **worse** | -0.45 **worse** | -1.67 **worse** | -0.001 **worse** | +0.23 better | -0.76 **worse** | 0.59 [0.52, 0.63] | too little | 0% | 0.48 | 0.48 |

**Table 2.7 E. Populations left with a forecast: KARST / alfak-dev / alfak-main.**

| Rate | Simulated | Forecast, time points 1 and 2 | Forecast, time points 1 to 4 | Forecast, time points 1 and 4 |
|---|---|---|---|---|
| 5e-5 | 20 | 20 / 20 / 0 | 20 / 20 / 1 | 20 / 20 / 0 |
| 1.1e-4 | 5 | 5 / 5 / 0 | 5 / 4 / 0 | 5 / 5 / 0 |
| 4.9e-4 | 5 | 5 / 5 / 0 | 5 / 5 / 5 | 5 / 5 / 0 |
| 2.2e-3 | 5 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |
| 1e-2 | 5 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |

Figures: [fitted landscape](TRJ_fig_Ver2/page_flat_landscape_fitness.png), [forecast](TRJ_fig_Ver2/page_flat_landscape_forecast.png).

**Reading.** KARST invents much smaller differences than alfak-dev: plain error one step away 0.06 against 0.44 (20 populations) with time points 1 and 2. Its forecast stays close to the data (similarity 1.00 against 0.03 (20)), while alfak-dev's moves 6.62 times as far as the data. On the direction of change KARST is worse with every input (-0.85 against 0.69 (20) with time points 1 and 2).

That last result needs care. The population hardly changes here, and what changes comes from chance and missegregation, not from fitness. The direction measure ignores how small the change is. So KARST gets the direction of a very small change wrong but stays near the data; alfak-dev gets the direction right and lands far away.

**Where it fails.** The flat landscape's forecast is the truth here, and KARST is behind it on all three measures (table D). KARST moves 0.40 to 0.59 of the distance; the flat landscape's own forecast, the target here, moves 0.72 with time points 1 and 2 and 0.48 with the other two inputs. Above 5e-5 nothing can be said.

## 3. Rate by rate

The three tables show KARST's own level in every landscape, for the three inputs in the order 1 and 2 · 1 to 4 · 1 and 4. Each sentence below names the table it rests on; the comparison with alfak by landscape is in the two matrices of section 1 and in tables A and B of section 2.

**Table 3.1. KARST's fitness error one step away** (1 = no better than assuming no differences).

| Landscape | 5e-5 | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|
| Random, one length scale | 0.97 · 0.79 · 0.83 | 0.69 · 0.62 · 0.67 | 1.03 · 0.74 · 0.82 | 2.51 · 1.21 · 1.13 | 3.00 · 1.38 · 1.37 |
| Random, mixed length scales, same mixture everywhere | 0.67 · 0.63 · 0.70 | 0.61 · 0.54 · 0.54 | 1.07 · 0.80 · 0.83 | 1.22 · 1.16 · 1.19 | 6.60 · – · – |
| Random, mixed length scales in patches | 0.85 · 0.78 · 0.82 | 0.76 · 0.69 · 0.74 | 1.04 · 0.83 · 0.86 | 1.42 · 0.96 · 0.95 | 1.98 · 1.45 · 1.85 |
| Three variants of the patchy landscape | 0.86 · 0.74 · 0.80 | 0.79 · 0.70 · 0.74 | 0.99 · 0.81 · 0.84 | 1.39 · 0.94 · 0.95 | – · – · – |
| Structured landscapes | 1.02 · 0.88 · 0.96 | 0.63 · 0.58 · 0.64 | 1.17 · 0.86 · 0.88 | 1.36 · 1.23 · 1.25 | 3.55 · 1.95 · 2.64 |
| Landscapes with drivers | 0.79 · 0.72 · 0.71 | 0.73 · 0.63 · 0.68 | 1.00 · 0.83 · 0.85 | 1.45 · 0.96 · 0.96 | 2.23 · 1.77 · 2.33 |

**Table 3.2. KARST's right sign** (0.5 = chance).

| Landscape | 5e-5 | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|
| Random, one length scale | 0.74 · 0.75 · 0.75 | 0.74 · 0.76 · 0.76 | 0.54 · 0.65 · 0.66 | 0.35 · 0.61 · 0.60 | 0.58 · 0.61 · 0.62 |
| Random, mixed length scales, same mixture everywhere | 0.77 · 0.77 · 0.77 | 0.78 · 0.78 · 0.78 | 0.52 · 0.72 · 0.72 | 0.32 · 0.38 · 0.37 | 0.58 · – · – |
| Random, mixed length scales in patches | 0.70 · 0.70 · 0.71 | 0.71 · 0.72 · 0.72 | 0.50 · 0.65 · 0.65 | 0.33 · 0.48 · 0.47 | 0.64 · 0.63 · 0.66 |
| Three variants of the patchy landscape | 0.71 · 0.71 · 0.71 | 0.69 · 0.70 · 0.71 | 0.58 · 0.65 · 0.64 | 0.36 · 0.39 · 0.37 | – · – · – |
| Structured landscapes | 0.87 · 0.86 · 0.84 | 0.88 · 0.88 · 0.89 | 0.49 · 0.73 · 0.74 | 0.25 · 0.32 · 0.30 | 0.50 · 0.54 · 0.54 |
| Landscapes with drivers | 0.70 · 0.69 · 0.70 | 0.71 · 0.71 · 0.72 | 0.48 · 0.57 · 0.56 | 0.38 · 0.55 · 0.55 | 0.65 · 0.63 · 0.65 |

**Table 3.3. Similarity of KARST's forecast and the later data** (1 = same mixture).

| Landscape | 5e-5 | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|
| Random, one length scale | 0.45 · 0.53 · 0.43 | 0.43 · 0.60 · 0.62 | 0.25 · 0.37 · 0.37 | 0.05 · – · – | – · – · – |
| Random, mixed length scales, same mixture everywhere | 0.75 · 0.96 · 0.95 | 0.90 · 0.97 · 0.95 | 0.41 · 0.69 · 0.65 | 0.10 · 0.27 · 0.21 | – · – · – |
| Random, mixed length scales in patches | 0.40 · 0.69 · 0.64 | 0.35 · 0.65 · 0.62 | 0.19 · 0.62 · 0.44 | 0.07 · 0.41 · 0.50 | – · – · – |
| Three variants of the patchy landscape | 0.42 · 0.73 · 0.64 | 0.37 · 0.52 · 0.44 | 0.24 · 0.54 · 0.46 | 0.00 · – · – | – · – · – |
| Structured landscapes | 0.59 · 0.85 · 0.80 | 0.49 · 0.71 · 0.68 | 0.36 · 0.78 · 0.73 | 0.15 · 0.45 · 0.48 | – · 0.22 · – |
| Landscapes with drivers | 0.40 · 0.66 · 0.62 | 0.40 · 0.68 · 0.62 | 0.25 · 0.42 · 0.39 | 0.26 · 0.56 · 0.55 | – · – · – |
| Flat landscape | 1.00 · 1.00 · 1.00 | – · – · – | – · – · – | – · – · – | – · – · – |

**Table 3.4. Populations with a forecast that could be compared at time point 5: KARST / alfak-dev / alfak-main,** all landscapes together. By landscape: tables E of section 2.

| Rate | Simulated | Time points 1 and 2 | Time points 1 to 4 | Time points 1 and 4 |
|---|---|---|---|---|
| 5e-5 | 380 | 380 / 330 / 177 | 380 / 361 / 315 | 380 / 345 / 280 |
| 1.1e-4 | 327 | 327 / 288 / 210 | 327 / 324 / 300 | 327 / 317 / 283 |
| 4.9e-4 | 295 | 294 / 290 / 266 | 294 / 294 / 291 | 291 / 287 / 260 |
| 2.2e-3 | 302 | 217 / 202 / 104 | 172 / 172 / 151 | 147 / 147 / 104 |
| 1e-2 | 296 | 4 / 4 / 0 | 9 / 10 / 0 | 2 / 2 / 0 |

**5e-5 (the rate the methods assume).** Against alfak-dev KARST's right sign and its error one step away are better in every field of the six landscapes; its error at observed karyotypes is better in 14 of 18 and unclear in the rest (tables A). KARST's signs are right in 0.69 to 0.87 of the differences (table 3.2), but its error is not always shown to be below 1 (tables C). Of the 20 losses on the direction of change 12 are here: with mixed length scales in patches and with the same mixture everywhere, in the three variants, the structured and the flat landscapes (list 2). No KARST fit is lost; alfak fits are (table 3.4).

**1.1e-4.** This is KARST's best rate. In every landscape its error one step away, with time points 1 to 4, is lower than at any other rate (table 3.1), and all six landscapes pass the three reference points with every input.

**4.9e-4.** The results differ by input. With time points 1 and 2 the signs are near chance (0.48 to 0.58) and the error one step away is about 1 (0.99 to 1.17). With time points 1 to 4 the values are 0.57 to 0.73 and 0.74 to 0.86 (tables 3.1 and 3.2). Against alfak-main the first sign losses appear, with mixed length scales in patches, in the structured landscapes and with drivers (list 2). The forecast is worse than alfak's in one field only: the direction of change with mixed length scales in patches, time points 1 to 4, alfak-dev; it is one of the three entries marked † in list 2.

**2.2e-3.** Two things happen at once. KARST is *wrong* where it can be read: with time points 1 and 2 the signs are below chance in all six landscapes (0.25 to 0.38, table 3.2); with the other inputs the whole interval is above chance only in the landscapes with drivers; with one length scale the median is above chance too (0.61 and 0.60), but the interval contains 0.5. And results are *missing*: of 302 populations 217, 172, 147 have a KARST forecast with the three inputs, and alfak-main loses even more (table 3.4). KARST itself gives no usable forecast for 80, 125 and 150 (the fit failed for 17, 76 and 76, the others have no usable map or no starting cell on it); 5 more are not scored, because the simulated truth is no longer valid. In the one-length-scale landscape and in the three variants nothing can be said about the forecast from time points 1 to 4 or 1 and 4. KARST is still often better than alfak there, on the fitness error in 33 of 52 fields and on similarity in 18 of 26 (by landscape: tables A and B): both are poor, alfak more so.

**1e-2.** Almost nothing can be evaluated against alfak: alfak-main has no fit, and the only field is the structured landscapes with time points 1 to 4 against alfak-dev, on 9 populations. KARST has a fit for about half of the populations in the larger groups (tables E). The error one step away is above 1 wherever it can be read (table 3.1), although the signs can be better than chance (table 3.2).

## 4. The rest

### 4.1 The two added numbers

**Does the forecast move too far or too little? Too little.** The table gives the distance KARST's forecast moves, divided by the distance the data moved, for the inputs 1 and 2 · 1 to 4 · 1 and 4. In all fields but one that can be evaluated the whole interval is below 1; the exception is one length scale at 2.2e-3 with time points 1 and 2 (0.75 [0.50, 1.23]).

**Table 4.1. Distance moved by KARST's forecast** (1 = right).

| Landscape | 5e-5 | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|
| Random, one length scale | 0.68 · 0.67 · 0.49 | 0.71 · 0.76 · 0.56 | 0.62 · 0.68 · 0.60 | 0.75 · – · – | – · – · – |
| Random, mixed length scales, same mixture everywhere | 0.63 · 0.74 · 0.75 | 0.72 · 0.70 · 0.63 | 0.64 · 0.64 · 0.59 | 0.55 · 0.81 · 0.83 | – · – · – |
| Random, mixed length scales in patches | 0.53 · 0.65 · 0.43 | 0.55 · 0.59 · 0.43 | 0.63 · 0.56 · 0.45 | 0.66 · 0.64 · 0.67 | – · – · – |
| Three variants of the patchy landscape | 0.52 · 0.56 · 0.44 | 0.51 · 0.44 · 0.31 | 0.45 · 0.63 · 0.43 | 0.47 · – · – | – · – · – |
| Structured landscapes | 0.51 · 0.63 · 0.54 | 0.60 · 0.68 · 0.57 | 0.74 · 0.72 · 0.67 | 0.62 · 0.68 · 0.73 | – · 0.85 · – |
| Landscapes with drivers | 0.60 · 0.67 · 0.47 | 0.62 · 0.63 · 0.49 | 0.57 · 0.66 · 0.69 | 0.66 · 0.48 · 0.44 | – · – · – |
| Flat landscape | 0.40 · 0.55 · 0.59 | – · – · – | – · – · – | – · – · – | – · – · – |

The true landscape's forecast is the realistic target. In the six landscapes with fitness differences it moves 0.66 to 1.00 of the distance at the rates up to 2.2e-3. It moves farther than KARST's in every field with two exceptions (tables D): same mixture everywhere at 2.2e-3 with time points 1 and 4 (about equal, 0.83 and 0.83), and structured at 1e-2 with 1 to 4 (0.81; KARST 0.85, 9 populations). On the flat landscape KARST moves less than the true landscape's forecast with time points 1 and 2 and more with the other inputs (table 2.7 D). The flat landscape's forecast moves less than KARST's in every field of the six landscapes, mostly less than half as far (tables D). alfak's level lies between 0.8 and 1.25 in most fields; alfak-dev moves too far mainly at 5e-5 and 1.1e-4, and by far too much on the flat landscape.

**Table 4.2. Whose forecast is nearer to the right distance? KARST against alfak** (better = KARST nearer to 1; this measure is not one of the six).

| Landscape | Against | 5e-5 | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|---|
| Random, one length scale | alfak-dev | **worse** · **worse** · unclear | unclear | unclear | unclear · – · – | – |
|  | alfak-main | unclear · **worse** · **worse** | unclear · unclear · **worse** | unclear | – | – |
| Random, mixed length scales, same mixture everywhere | alfak-dev | unclear · **worse** · unclear | unclear · unclear · better | unclear | **worse** · unclear · unclear | – |
|  | alfak-main | – · unclear · unclear | – · unclear · unclear | unclear · unclear · **worse** | unclear · **worse** · unclear | – |
| Random, mixed length scales in patches | alfak-dev | **worse** | **worse** | **worse** | unclear | – |
|  | alfak-main | **worse** | **worse** | **worse** | unclear | – |
| Three variants of the patchy landscape | alfak-dev | unclear · unclear · **worse** | unclear · unclear · **worse** | unclear · **worse** · **worse** | **worse** · – · – | – |
|  | alfak-main | – · unclear · unclear | unclear · unclear · **worse** | **worse** | – | – |
| Structured landscapes | alfak-dev | unclear · **worse** · **worse** | unclear | unclear | unclear | – · better · – |
|  | alfak-main | **worse** | unclear | unclear | unclear | – |
| Landscapes with drivers | alfak-dev | unclear | unclear · better · better | unclear | unclear | – |
|  | alfak-main | unclear | unclear | unclear | unclear · unclear · **worse** | – |
| Flat landscape | alfak-dev | better | – | – | – | – |
|  | alfak-main | – | – | – | – | – |

KARST is behind most clearly with mixed length scales in patches (18 of 24 fields). It is nearer to 1 in seven fields only: three on the flat landscape, two with drivers and one with the same mixture everywhere (all three at 1.1e-4), and one structured at 1e-2. The two with drivers are weak: with time points 1 to 4 the levels are 0.63 against 1.14 (66), KARST is nearer in 23 populations and farther in 43, and the interval of the difference is wide (0.051 to 1.79); with 1 and 4 it is the same (0.49 against 1.04 (66); 22 and 44). The label follows the median over 8 base landscapes, not the count of populations.

**Table 4.3. By time point: KARST's distance at the first → the last time point forecast** (in brackets the true landscape's forecast). The first is time point 3 with input 1 and 2, otherwise 5; the last is 8.

| Landscape | Time points | 5e-5 | 1.1e-4 | 4.9e-4 | 2.2e-3 |
|---|---|---|---|---|---|
| Random, one length scale | 1 and 2 | 0.71 → 0.62 (0.94 → 0.87) | 0.71 → 0.68 (0.88 → 0.77) | 0.59 → 0.71 (0.84 → 0.85) | 0.77 → 0.82 (0.69 → 0.89) |
|  | 1 to 4 | 0.67 → 0.60 (0.89 → 0.95) | 0.65 → 0.68 (0.86 → 1.00) | 0.70 → 0.69 (0.82 → 0.92) | – |
|  | 1 and 4 | 0.55 → 0.47 (0.89 → 0.95) | 0.53 → 0.47 (0.86 → 1.00) | 0.68 → 0.52 (0.82 → 0.92) | – |
| Random, mixed length scales, same mixture everywhere | 1 and 2 | 0.82 → 0.38 (0.82 → 0.95) | 0.67 → 0.59 (0.92 → 0.97) | 0.56 → 0.59 (0.82 → 0.80) | 0.60 → 0.49 (0.65 → 0.71) |
|  | 1 to 4 | 0.79 → 0.62 (0.90 → 1.00) | 0.64 → 0.61 (0.76 → 0.85) | 0.60 → 0.63 (0.82 → 0.89) | 0.85 → 0.70 (0.69 → 0.87) |
|  | 1 and 4 | 0.66 → 0.63 (0.90 → 1.00) | 0.58 → 0.62 (0.76 → 0.85) | 0.53 → 0.54 (0.82 → 0.89) | 0.90 → 0.71 (0.69 → 0.87) |
| Random, mixed length scales in patches | 1 and 2 | 0.63 → 0.45 (0.96 → 0.90) | 0.61 → 0.55 (0.91 → 0.87) | 0.60 → 0.63 (0.92 → 0.76) | 0.85 → 0.49 (0.84 → 0.57) |
|  | 1 to 4 | 0.66 → 0.56 (0.94 → 0.98) | 0.59 → 0.55 (0.89 → 0.95) | 0.62 → 0.58 (0.89 → 0.85) | 0.75 → 0.52 (0.80 → 0.75) |
|  | 1 and 4 | 0.45 → 0.45 (0.94 → 0.98) | 0.44 → 0.44 (0.89 → 0.95) | 0.54 → 0.47 (0.89 → 0.85) | 0.77 → 0.50 (0.80 → 0.75) |
| Three variants of the patchy landscape | 1 and 2 | 0.73 → 0.48 (0.98 → 0.92) | 0.47 → 0.52 (0.91 → 0.81) | 0.53 → 0.51 (0.87 → 0.82) | 0.68 → 0.36 (0.74 → 0.50) |
|  | 1 to 4 | 0.66 → 0.52 (0.84 → 0.98) | 0.50 → 0.44 (0.85 → 1.00) | 0.64 → 0.48 (0.91 → 0.90) | – |
|  | 1 and 4 | 0.49 → 0.42 (0.84 → 0.98) | 0.44 → 0.28 (0.85 → 1.00) | 0.51 → 0.43 (0.91 → 0.90) | – |
| Structured landscapes | 1 and 2 | 0.60 → 0.39 (0.84 → 0.91) | 0.52 → 0.61 (0.87 → 0.93) | 0.60 → 0.79 (0.81 → 0.87) | 0.71 → 0.60 (0.69 → 0.83) |
|  | 1 to 4 | 0.67 → 0.64 (0.84 → 0.98) | 0.65 → 0.69 (0.86 → 0.96) | 0.55 → 0.81 (0.73 → 0.94) | 0.63 → 0.79 (0.71 → 0.86) |
|  | 1 and 4 | 0.50 → 0.55 (0.84 → 0.98) | 0.53 → 0.61 (0.86 → 0.96) | 0.50 → 0.76 (0.73 → 0.94) | 0.67 → 0.82 (0.71 → 0.86) |
| Landscapes with drivers | 1 and 2 | 0.63 → 0.54 (0.97 → 0.91) | 0.64 → 0.61 (0.97 → 0.90) | 0.60 → 0.56 (0.81 → 0.72) | 0.67 → 0.64 (0.75 → 0.74) |
|  | 1 to 4 | 0.69 → 0.67 (0.95 → 0.93) | 0.61 → 0.61 (0.96 → 0.94) | 0.69 → 0.59 (0.80 → 0.89) | 0.53 → 0.52 (0.73 → 0.86) |
|  | 1 and 4 | 0.50 → 0.46 (0.95 → 0.93) | 0.49 → 0.49 (0.96 → 0.94) | 0.74 → 0.61 (0.80 → 0.89) | 0.49 → 0.42 (0.73 → 0.86) |
| Flat landscape | 1 and 2 | 0.37 → 0.36 (0.34 → 0.85) | – | – | – |
|  | 1 to 4 | 0.46 → 0.61 (0.25 → 0.63) | – | – | – |
|  | 1 and 4 | 0.47 → 0.62 (0.25 → 0.63) | – | – | – |

The shortfall is there at the first forecast time point already, in all but three fields of the six landscapes. Later it grows in most fields of the random landscapes and shrinks in the structured landscapes at 4.9e-4. Figures: input [1 and 2](TRJ_fig_Ver2/distance_by_time_point_time_points_1_and_2.png), [1 to 4](TRJ_fig_Ver2/distance_by_time_point_time_points_1_to_4.png), [1 and 4](TRJ_fig_Ver2/distance_by_time_point_time_points_1_and_4.png). All methods: `TRJ_tables_Ver2/distance_moved.tsv`.

**Correlation of KARST's fitted fitness with the true fitness.** Upper line at observed karyotypes, lower line one step away, for the three inputs; a question mark = the interval contains 0 or lies below it.

**Table 4.4. Value correlation, KARST by itself** (all karyotypes of the comparison table, KARST has a value for each).

| Landscape | 5e-5 | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|
| Random, one length scale | 0.74 · 0.86 · 0.85<br>0.71 · 0.83 · 0.81 | 0.71 · 0.79 · 0.81<br>0.62 · 0.68 · 0.71 | 0.63 · 0.53 · 0.58<br>0.63 · 0.74 · 0.76 | 0.10 · 0.13? · 0.17?<br>0.10 · 0.09? · 0.12? | 0.01? · -0.08? · 0.05?<br>-0.02? · -0.11? · 0.04? |
| Random, mixed length scales, same mixture everywhere | 0.49 · 0.52 · 0.52<br>0.14 · 0.20 · 0.22 | 0.58 · 0.61 · 0.62<br>0.34 · 0.33 · 0.32 | 0.53 · 0.57 · 0.59<br>0.40 · 0.47 · 0.50 | 0.17 · 0.22 · 0.24<br>0.17 · 0.28 · 0.34 | 0.03? · – · –<br>0.10? · – · – |
| Random, mixed length scales in patches | 0.59 · 0.70 · 0.68<br>0.24 · 0.48 · 0.45 | 0.63 · 0.73 · 0.75<br>0.35 · 0.51 · 0.54 | 0.49 · 0.62 · 0.68<br>0.38 · 0.44 · 0.51 | 0.10 · 0.21 · 0.24<br>0.23 · 0.27 · 0.34 | 0.26 · 0.04? · 0.40<br>0.19 · 0.03? · 0.40 |
| Three variants of the patchy landscape | 0.54 · 0.67 · 0.64<br>0.20 · 0.30 · 0.22 | 0.60 · 0.69 · 0.69<br>0.30 · 0.42 · 0.42 | 0.45 · 0.64 · 0.67<br>0.48 · 0.52 · 0.60 | 0.19 · 0.26 · 0.29<br>0.40 · 0.45 · 0.53 | – · – · –<br>– · – · – |
| Structured landscapes | 0.52 · 0.69 · 0.70<br>0.33 · 0.50 · 0.47 | 0.57 · 0.72 · 0.74<br>0.47 · 0.57 · 0.58 | 0.43 · 0.62 · 0.67<br>0.44 · 0.61 · 0.65 | 0.06 · 0.20 · 0.22<br>0.07? · 0.22 · 0.22 | 0.02? · -0.01? · 0.05?<br>0.01? · -0.01? · 0.04? |
| Landscapes with drivers | 0.71 · 0.74 · 0.76<br>0.44 · 0.47 · 0.50 | 0.66 · 0.71 · 0.75<br>0.46 · 0.45 · 0.49 | 0.48 · 0.50 · 0.54<br>0.43 · 0.54 · 0.62 | 0.10 · 0.24 · 0.29<br>0.18 · 0.29 · 0.28 | 0.18 · -0.05? · 0.37<br>0.19 · -0.06? · 0.32 |

Up to 4.9e-4 every correlation is above 0, for values and for order, in all six landscapes with every input. At 5e-5 and 1.1e-4 the value correlation at observed karyotypes is 0.49 to 0.86; one step away it is highest with one length scale. At 2.2e-3 it falls to 0.06 to 0.29 at observed karyotypes. In 16 of 85 fields the order correlation one step away is above 0 while the error one step away is above 1, both with the whole interval (tables C). This is not "order right, size wrong" everywhere. In 8 of them, all at 2.2e-3, the sign of fitness differences between neighbours is wrong more often than chance, for example with the same mixture everywhere (0.32 [0.25, 0.34], 0.38 [0.34, 0.45], 0.37 [0.32, 0.46]). Only in 6, all at 1e-2 (mixed length scales in patches and drivers, every input), are the order correlation and the signs both on the right side; the other two, structured at 4.9e-4 with 1 and 2 and at 2.2e-3 with 1 and 4, have signs at or near chance.

**Table 4.5. Value correlation one step away, KARST against alfak** (on the karyotypes for which alfak has a value of its own; not one of the six measures).

| Landscape | Against | 5e-5 | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|---|
| Random, one length scale | alfak-dev | unclear | better | unclear · unclear · better | unclear · – · – | – |
|  | alfak-main | unclear | better · unclear · better | unclear · unclear · better | – | – |
| Random, mixed length scales, same mixture everywhere | alfak-dev | unclear · **worse** · unclear | unclear · unclear · better | better | unclear | – |
|  | alfak-main | – · **worse** · unclear | – · unclear · better | unclear · better · better | **worse** · unclear · unclear | – |
| Random, mixed length scales in patches | alfak-dev | unclear | better | better | unclear · better · better | – |
|  | alfak-main | unclear | better | unclear · unclear · better | unclear · unclear · better | – |
| Three variants of the patchy landscape | alfak-dev | unclear | unclear | better · unclear · unclear | better · – · – | – |
|  | alfak-main | – · unclear · unclear | unclear · unclear · better | better · unclear · unclear | – | – |
| Structured landscapes | alfak-dev | better · unclear · better | better | better | unclear · unclear · better | – · **worse** · – |
|  | alfak-main | better · unclear · better | better | better | better · unclear · unclear | – |
| Landscapes with drivers | alfak-dev | better · unclear · better | better · better · unclear | better · unclear · better | unclear · better · better | – |
|  | alfak-main | better · unclear · unclear | better · unclear · unclear | better | unclear | – |

KARST is better mostly at 1.1e-4 and 4.9e-4. It is worse in four fields: with the same mixture everywhere at 5e-5 with time points 1 to 4 (both versions of alfak) and at 2.2e-3 with 1 and 2 (alfak-main), and in the structured landscapes at 1e-2 with 1 to 4 (alfak-dev). A field is empty (–) exactly where the fitness error cannot be compared either: fewer than 6 base landscapes are left (tables A). All four correlations: `TRJ_tables_Ver2/correlation_with_true_fitness.tsv`.

### 4.2 The inputs compared

Only time points 1 to 4 against 1 and 4 is a clean contrast: same start of the forecast, same time points forecast, only the two middle time points added. Input 1 and 2 differs in the input and in the length of the forecast at once; from the tables of section 2 nothing can be said about which of the two makes a difference.

**Table 4.6. KARST with time points 1 to 4 against KARST with 1 and 4.** Difference and label; positive = better with the two middle time points.

| Landscape | Rate | Fitness error, observed | Fitness error, one step away | Right sign | Similarity | Log score | Direction of change |
|---|---|---|---|---|---|---|---|
| Random, one length scale | 5e-5 | +0.080 better | +0.038 unclear | +0.005 unclear | +0.010 unclear | +0.21 better | +0.061 better |
| Random, one length scale | 1.1e-4 | +0.042 better | +0.026 better | +0.005 unclear | +0.005 unclear | +0.22 better | +0.048 better |
| Random, one length scale | 4.9e-4 | +0.023 better | +0.048 better | +0.007 unclear | +0.016 better | +0.066 better | +0.046 better |
| Random, one length scale | 2.2e-3 | 0 unclear | -0.002 unclear | 0 unclear | – | – | – |
| Random, mixed length scales, same mixture everywhere | 5e-5 | +0.013 unclear | +0.002 unclear | 0 unclear | +0.001 unclear | +0.008 unclear | +0.002 unclear |
| Random, mixed length scales, same mixture everywhere | 1.1e-4 | +0.003 better | +0.0003 unclear | 0 unclear | +0.005 better | +0.10 better | +0.044 better |
| Random, mixed length scales, same mixture everywhere | 4.9e-4 | +0.013 unclear | +0.021 unclear | -0.005 unclear | +0.033 better | +0.21 better | +0.25 better |
| Random, mixed length scales, same mixture everywhere | 2.2e-3 | -0.005 unclear | -0.002 unclear | +0.006 better | +0.002 unclear | +0.069 better | +0.008 unclear |
| Random, mixed length scales in patches | 5e-5 | +0.037 better | +0.014 better | +0.001 unclear | +0.038 better | +0.24 better | +0.079 better |
| Random, mixed length scales in patches | 1.1e-4 | +0.028 better | +0.002 unclear | +0.0002 unclear | +0.020 better | +0.27 better | +0.11 better |
| Random, mixed length scales in patches | 4.9e-4 | +0.014 better | +0.018 better | -0.006 unclear | +0.018 better | +0.16 better | +0.082 better |
| Random, mixed length scales in patches | 2.2e-3 | -0.009 **worse** | -0.001 unclear | 0 unclear | +0.003 better | +0.10 better | +0.018 better |
| Random, mixed length scales in patches | 1e-2 | 0 unclear | 0 unclear | 0 unclear | – | – | – |
| Three variants of the patchy landscape | 5e-5 | +0.076 better | +0.004 unclear | 0 unclear | +0.014 better | +0.27 better | +0.031 better |
| Three variants of the patchy landscape | 1.1e-4 | +0.013 unclear | -0.003 unclear | -0.002 unclear | +0.027 better | +0.18 better | +0.38 better |
| Three variants of the patchy landscape | 4.9e-4 | +0.010 unclear | +0.010 unclear | -0.001 unclear | +0.072 better | +0.31 better | +0.11 better |
| Three variants of the patchy landscape | 2.2e-3 | -0.009 unclear | +0.0003 unclear | 0 unclear | – | – | – |
| Structured landscapes | 5e-5 | +0.024 better | +0.014 better | 0 unclear | +0.003 better | +0.11 better | +0.007 better |
| Structured landscapes | 1.1e-4 | +0.037 better | +0.0001 unclear | +0.0003 unclear | +0.016 better | +0.21 better | +0.053 better |
| Structured landscapes | 4.9e-4 | +0.021 better | +0.015 better | +0.002 unclear | +0.025 better | +0.27 better | +0.074 better |
| Structured landscapes | 2.2e-3 | -0.001 unclear | -0.001 unclear | +0.001 unclear | +0.007 better | +0.35 better | +0.032 better |
| Structured landscapes | 1e-2 | 0 unclear | 0 unclear | 0 unclear | – | – | – |
| Landscapes with drivers | 5e-5 | +0.14 better | +0.049 better | +0.007 better | +0.027 better | +0.35 better | +0.11 better |
| Landscapes with drivers | 1.1e-4 | +0.073 better | +0.012 unclear | +0.002 unclear | +0.023 better | +0.22 better | +0.15 better |
| Landscapes with drivers | 4.9e-4 | +0.002 unclear | +0.027 better | +0.002 unclear | +0.038 better | +0.19 better | +0.082 better |
| Landscapes with drivers | 2.2e-3 | -0.022 **worse** | -0.007 unclear | -0.010 **worse** | +0.011 better | +0.36 better | +0.12 better |
| Landscapes with drivers | 1e-2 | 0 unclear | 0 unclear | 0 unclear | – | – | – |
| Flat landscape | 5e-5 | – | – | – | +0.0001 unclear | +0.14 better | +0.012 better |

The two middle time points help the forecast in most fields of every measure (log score 22 of 23, direction of change 21 of 23, similarity 18 of 23). They help the fitness error at observed karyotypes in 13 of 27 fields and the right sign in 2 of 27. The same table for the two versions of alfak: `TRJ_tables_Ver2/inputs_compared.tsv`; there the middle time points help the fitness error in most fields, in some by very much, while alfak-dev's right sign becomes worse in 9 of 24.

### 4.3 KARST's three methods for several time points

With time points 1 to 4 KARST can combine the time points in three ways. All results above use its default. The two others are the *pairwise* and the *state-space* method.

**Table 4.7. State-space method against the default.** Positive = state-space better.

| Landscape | Rate | Fitness error, observed | Fitness error, one step away | Right sign | Similarity | Log score | Direction of change |
|---|---|---|---|---|---|---|---|
| Random, one length scale | 5e-5 | +0.033 unclear | -0.007 unclear | +0.013 better | +0.004 unclear | -0.063 unclear | +0.056 better |
| Random, one length scale | 1.1e-4 | +0.042 better | +0.015 unclear | +0.008 unclear | -0.001 unclear | -0.004 unclear | +0.009 unclear |
| Random, one length scale | 4.9e-4 | +0.030 unclear | +0.020 unclear | +0.012 better | +0.003 unclear | +0.005 unclear | +0.056 better |
| Random, one length scale | 2.2e-3 | +0.007 unclear | -0.008 unclear | +0.024 unclear | – | – | – |
| Random, one length scale | 1e-2 | <0.0001 unclear | -0.41 unclear | 0 unclear | – | – | – |
| Random, mixed length scales, same mixture everywhere | 5e-5 | +0.040 unclear | +0.007 unclear | +0.001 unclear | +0.0004 unclear | +0.004 unclear | +0.003 better |
| Random, mixed length scales, same mixture everywhere | 1.1e-4 | -0.013 unclear | +0.003 unclear | +0.004 unclear | +0.0001 unclear | +0.073 unclear | +0.042 unclear |
| Random, mixed length scales, same mixture everywhere | 4.9e-4 | -0.002 unclear | -0.005 unclear | +0.013 unclear | -0.003 unclear | -0.033 unclear | -0.003 unclear |
| Random, mixed length scales, same mixture everywhere | 2.2e-3 | -0.011 **worse** | -0.014 unclear | -0.005 unclear | -0.0002 unclear | +0.0003 unclear | +0.007 unclear |
| Random, mixed length scales in patches | 5e-5 | +0.062 better | +0.016 unclear | +0.007 better | +0.012 better | +0.008 unclear | +0.048 better |
| Random, mixed length scales in patches | 1.1e-4 | +0.028 better | +0.016 better | +0.013 better | +0.006 better | -0.003 unclear | +0.055 better |
| Random, mixed length scales in patches | 4.9e-4 | +0.039 better | +0.017 better | +0.016 better | +0.002 unclear | +0.036 better | +0.091 better |
| Random, mixed length scales in patches | 2.2e-3 | +0.009 better | +0.011 unclear | +0.019 unclear | -0.0003 unclear | +0.003 unclear | +0.039 better |
| Random, mixed length scales in patches | 1e-2 | +0.13 better | -0.11 unclear | +0.004 unclear | – | – | – |
| Three variants of the patchy landscape | 5e-5 | +0.018 unclear | -0.037 unclear | +0.001 unclear | >-0.0001 unclear | -0.0002 unclear | +0.051 unclear |
| Three variants of the patchy landscape | 1.1e-4 | +0.028 better | +0.028 better | +0.009 better | +0.004 unclear | +0.001 unclear | +0.027 unclear |
| Three variants of the patchy landscape | 4.9e-4 | +0.050 unclear | -0.002 unclear | -0.007 unclear | +0.013 unclear | +0.026 unclear | +0.035 unclear |
| Three variants of the patchy landscape | 2.2e-3 | +0.013 unclear | +0.025 unclear | +0.024 unclear | – | – | – |
| Structured landscapes | 5e-5 | +0.013 unclear | +0.007 unclear | +0.001 unclear | +0.001 better | +0.013 unclear | +0.019 better |
| Structured landscapes | 1.1e-4 | +0.034 better | +0.028 better | -0.001 unclear | +0.002 unclear | +0.014 unclear | +0.029 unclear |
| Structured landscapes | 4.9e-4 | +0.031 better | +0.008 unclear | +0.016 unclear | +0.005 unclear | +0.020 better | +0.028 better |
| Structured landscapes | 2.2e-3 | -0.014 **worse** | +0.003 unclear | +0.006 unclear | -0.003 unclear | -0.002 unclear | +0.006 unclear |
| Structured landscapes | 1e-2 | +0.022 unclear | -0.078 unclear | +0.004 unclear | -0.003 **worse** | -0.003 unclear | +0.004 unclear |
| Landscapes with drivers | 5e-5 | +0.055 better | +0.044 better | +0.012 better | +0.005 unclear | +0.019 unclear | +0.030 better |
| Landscapes with drivers | 1.1e-4 | +0.053 better | +0.040 better | +0.014 better | +0.017 unclear | +0.021 unclear | +0.035 unclear |
| Landscapes with drivers | 4.9e-4 | +0.019 better | +0.028 better | +0.016 better | +0.011 better | +0.026 better | +0.045 better |
| Landscapes with drivers | 2.2e-3 | +0.010 unclear | +0.026 better | +0.008 unclear | -0.001 unclear | +0.014 unclear | +0.052 better |
| Landscapes with drivers | 1e-2 | +0.60 better | -0.44 **worse** | +0.010 better | – | – | – |
| Flat landscape | 5e-5 | – | – | – | -0.0001 unclear | -0.004 unclear | +0.037 better |

**Table 4.8. Pairwise method against the default.** Positive = pairwise better.

| Landscape | Rate | Fitness error, observed | Fitness error, one step away | Right sign | Similarity | Log score | Direction of change |
|---|---|---|---|---|---|---|---|
| Random, one length scale | 5e-5 | -0.004 unclear | -0.034 unclear | -0.006 unclear | -0.028 **worse** | -0.11 unclear | -0.11 **worse** |
| Random, one length scale | 1.1e-4 | -0.020 unclear | -0.009 unclear | +0.008 unclear | -0.003 unclear | -0.011 unclear | -0.030 unclear |
| Random, one length scale | 4.9e-4 | -0.002 unclear | +0.010 unclear | +0.027 better | +0.004 unclear | +0.016 better | +0.027 unclear |
| Random, one length scale | 2.2e-3 | +0.001 unclear | +0.0004 unclear | +0.033 unclear | – | – | – |
| Random, one length scale | 1e-2 | +0.003 unclear | -0.41 unclear | +0.003 unclear | – | – | – |
| Random, mixed length scales, same mixture everywhere | 5e-5 | +0.066 unclear | +0.022 unclear | <0.0001 unclear | -0.003 unclear | -0.011 unclear | -0.003 unclear |
| Random, mixed length scales, same mixture everywhere | 1.1e-4 | -0.002 unclear | +0.002 unclear | +0.006 better | -0.0002 unclear | -0.055 unclear | -0.085 **worse** |
| Random, mixed length scales, same mixture everywhere | 4.9e-4 | -0.024 **worse** | -0.018 unclear | +0.027 better | -0.012 unclear | -0.043 unclear | -0.11 **worse** |
| Random, mixed length scales, same mixture everywhere | 2.2e-3 | -0.002 unclear | +0.041 unclear | +0.001 unclear | 0 unclear | -0.002 unclear | -0.007 unclear |
| Random, mixed length scales in patches | 5e-5 | +0.066 better | +0.021 unclear | 0 unclear | -0.001 **worse** | -0.046 unclear | -0.001 unclear |
| Random, mixed length scales in patches | 1.1e-4 | +0.016 unclear | +0.017 better | +0.012 better | -0.005 unclear | -0.020 **worse** | -0.011 unclear |
| Random, mixed length scales in patches | 4.9e-4 | +0.014 better | +0.011 better | +0.023 better | +0.006 unclear | +0.015 better | +0.027 better |
| Random, mixed length scales in patches | 2.2e-3 | -0.001 unclear | +0.003 unclear | +0.011 unclear | +0.0001 unclear | +0.001 unclear | +0.009 unclear |
| Random, mixed length scales in patches | 1e-2 | +0.12 unclear | -0.11 unclear | +0.004 unclear | – | – | – |
| Three variants of the patchy landscape | 5e-5 | -0.042 unclear | -0.061 unclear | +0.001 unclear | >-0.0001 unclear | -0.002 unclear | <0.0001 unclear |
| Three variants of the patchy landscape | 1.1e-4 | +0.003 unclear | +0.023 unclear | +0.009 unclear | -0.002 unclear | -0.002 unclear | -0.009 unclear |
| Three variants of the patchy landscape | 4.9e-4 | +0.008 unclear | +0.008 unclear | +0.018 unclear | +0.007 unclear | -0.032 unclear | <0.0001 unclear |
| Three variants of the patchy landscape | 2.2e-3 | +0.019 unclear | +0.053 unclear | +0.036 unclear | – | – | – |
| Structured landscapes | 5e-5 | +0.018 unclear | -0.0003 unclear | +0.0004 unclear | -0.0001 unclear | -0.001 unclear | -0.008 unclear |
| Structured landscapes | 1.1e-4 | +0.003 unclear | +0.022 better | +0.004 unclear | +0.0003 unclear | -0.009 unclear | -0.027 unclear |
| Structured landscapes | 4.9e-4 | +0.019 better | +0.003 unclear | +0.031 better | +0.002 unclear | +0.004 unclear | -0.029 **worse** |
| Structured landscapes | 2.2e-3 | +0.007 unclear | +0.077 unclear | +0.045 better | +0.008 unclear | -0.018 **worse** | -0.009 unclear |
| Structured landscapes | 1e-2 | +0.036 better | -0.017 unclear | +0.006 unclear | +0.002 unclear | -0.017 unclear | -0.009 unclear |
| Landscapes with drivers | 5e-5 | +0.026 unclear | +0.048 unclear | +0.007 better | -0.004 unclear | -0.073 **worse** | -0.017 **worse** |
| Landscapes with drivers | 1.1e-4 | +0.046 better | +0.035 unclear | +0.017 better | +0.006 unclear | +0.006 unclear | -0.015 unclear |
| Landscapes with drivers | 4.9e-4 | +0.0004 unclear | +0.021 unclear | +0.023 better | +0.002 better | +0.006 unclear | -0.006 unclear |
| Landscapes with drivers | 2.2e-3 | -0.001 unclear | +0.015 unclear | +0.001 unclear | -0.001 unclear | +0.010 unclear | +0.009 unclear |
| Landscapes with drivers | 1e-2 | +0.64 better | -0.42 **worse** | +0.011 better | – | – | – |
| Flat landscape | 5e-5 | – | – | – | +0.001 better | +0.029 unclear | -0.014 **worse** |

The state-space method is better or unclear nearly everywhere (worse in 4 of 156 of all entries of table 4.7). It is better on the direction of change, the default's weak point, in 13 of 24 fields: among them mixed length scales in patches at every rate from 5e-5 to 2.2e-3 and with drivers at 5e-5, 4.9e-4 and 2.2e-3. These gains are 0.003 to 0.091. Against alfak the state-space method's direction of change is worse only in these fields: random, mixed length scales, same mixture everywhere at 5e-5 against alfak-dev; random, mixed length scales, same mixture everywhere at 5e-5 against alfak-main; flat landscape at 5e-5 against alfak-dev; the default's is worse in 10 fields with this input (list 2). The pairwise method gives more right signs in 11 of 28 fields and a poorer direction of change in 6 of 24. Both against alfak: `TRJ_tables_Ver2/karst_methods_for_several_time_points.tsv`.

### 4.4 The true rate given to the method

Everything above assumes the rate 5e-5, which is too low by 2.2 to 200 times at the four higher rates, for every method. The same runs were made with the true rate. There is no paired comparison between the two settings, so the tables only show levels side by side on the same number of populations.

**Table 4.9. Fitted landscape with the true rate, KARST against alfak** (words as in section 1). [Figure](TRJ_fig_Ver2/matrix_fitted_landscape_true_rate.png)

| Landscape | Against | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|
| Random, one length scale | alfak-dev<br>alfak-main | better<br>better · unclear · better | better · unclear · better<br>better · unclear · better | better · – · –<br>– | –<br>– |
| Random, mixed length scales, same mixture everywhere | alfak-dev<br>alfak-main | better<br>– · better · better | better<br>better | better<br>better | –<br>– |
| Random, mixed length scales in patches | alfak-dev<br>alfak-main | better<br>better | better<br>better | better<br>better | –<br>– |
| Three variants of the patchy landscape | alfak-dev<br>alfak-main | better<br>better | better<br>better | better · – · –<br>– | –<br>– |
| Structured landscapes | alfak-dev<br>alfak-main | better<br>better | better<br>better | better<br>better | – · better · –<br>– |
| Landscapes with drivers | alfak-dev<br>alfak-main | better<br>better | better<br>better | better<br>better | –<br>– |
| Flat landscape | alfak-dev<br>alfak-main | –<br>– | –<br>– | –<br>– | –<br>– |

**Table 4.10. Forecast with the true rate, KARST against alfak.** [Figure](TRJ_fig_Ver2/matrix_forecast_true_rate.png)

| Landscape | Against | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|
| Random, one length scale | alfak-dev<br>alfak-main | **worse** · better · better<br>better · unclear · mixed | better · better · mixed<br>better · mixed · unclear | better · – · –<br>– | –<br>– |
| Random, mixed length scales, same mixture everywhere | alfak-dev<br>alfak-main | **worse** · unclear · better<br>– · unclear · **worse** | **worse** · **worse** · mixed<br>**worse** · mixed · mixed | **worse** · **worse** · unclear<br>**worse** · **worse** · better | –<br>– |
| Random, mixed length scales in patches | alfak-dev<br>alfak-main | mixed<br>mixed · **worse** · mixed | mixed<br>mixed | better · mixed · mixed<br>better · mixed · better | –<br>– |
| Three variants of the patchy landscape | alfak-dev<br>alfak-main | **worse** · **worse** · mixed<br>**worse** · unclear · mixed | unclear · unclear · **worse**<br>**worse** · unclear · mixed | better · – · –<br>– | –<br>– |
| Structured landscapes | alfak-dev<br>alfak-main | mixed · mixed · better<br>better · mixed · better | mixed<br>mixed | better · **worse** · better<br>mixed | – · better · –<br>– |
| Landscapes with drivers | alfak-dev<br>alfak-main | better<br>better · better · mixed | mixed<br>better · mixed · mixed | better · better · mixed<br>better | –<br>– |
| Flat landscape | alfak-dev<br>alfak-main | –<br>– | –<br>– | –<br>– | –<br>– |

**Table 4.11. KARST's right sign with both settings** (inputs 1 and 2 · 1 to 4 · 1 and 4).

| Landscape | Rate assumed | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|
| Random, one length scale | 5e-5 | 0.74 · 0.76 · 0.76 | 0.54 · 0.65 · 0.66 | 0.35 · 0.61 · 0.60 | 0.58 · 0.61 · 0.62 |
|  | the true rate | 0.75 · 0.74 · 0.74 | 0.74 · 0.71 · 0.73 | 0.71 · 0.76 · 0.76 | 0.64 · 0.61 · 0.62 |
| Random, mixed length scales, same mixture everywhere | 5e-5 | 0.78 · 0.78 · 0.78 | 0.52 · 0.72 · 0.72 | 0.32 · 0.38 · 0.37 | 0.58 · – · – |
|  | the true rate | 0.78 · 0.78 · 0.78 | 0.78 · 0.78 · 0.78 | 0.75 · 0.75 · 0.76 | 0.62 · – · – |
| Random, mixed length scales in patches | 5e-5 | 0.71 · 0.72 · 0.72 | 0.50 · 0.65 · 0.65 | 0.33 · 0.48 · 0.47 | 0.64 · 0.63 · 0.66 |
|  | the true rate | 0.70 · 0.71 · 0.70 | 0.70 · 0.73 · 0.74 | 0.70 · 0.74 · 0.74 | 0.64 · 0.63 · 0.64 |
| Three variants of the patchy landscape | 5e-5 | 0.69 · 0.70 · 0.71 | 0.58 · 0.65 · 0.64 | 0.36 · 0.39 · 0.37 | – · – · – |
|  | the true rate | 0.69 · 0.70 · 0.70 | 0.67 · 0.73 · 0.73 | 0.67 · 0.70 · 0.71 | – · – · – |
| Structured landscapes | 5e-5 | 0.88 · 0.88 · 0.89 | 0.49 · 0.73 · 0.74 | 0.25 · 0.32 · 0.30 | 0.50 · 0.54 · 0.54 |
|  | the true rate | 0.88 · 0.88 · 0.88 | 0.87 · 0.88 · 0.88 | 0.85 · 0.85 · 0.87 | 0.79 · 0.75 · 0.76 |
| Landscapes with drivers | 5e-5 | 0.71 · 0.71 · 0.72 | 0.48 · 0.57 · 0.56 | 0.38 · 0.55 · 0.55 | 0.65 · 0.63 · 0.65 |
|  | the true rate | 0.70 · 0.71 · 0.71 | 0.71 · 0.70 · 0.71 | 0.70 · 0.70 · 0.70 | 0.65 · 0.63 · 0.65 |

**Table 4.12. KARST's fitness error one step away with both settings.**

| Landscape | Rate assumed | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|
| Random, one length scale | 5e-5 | 0.69 · 0.62 · 0.67 | 1.03 · 0.74 · 0.82 | 2.51 · 1.21 · 1.13 | 3.00 · 1.38 · 1.37 |
|  | the true rate | 0.65 · 0.60 · 0.71 | 0.68 · 0.63 · 0.94 | 2.23 · 1.01 · 1.05 | 1.01 · 1.00 · 1.00 |
| Random, mixed length scales, same mixture everywhere | 5e-5 | 0.61 · 0.54 · 0.54 | 1.07 · 0.80 · 0.83 | 1.22 · 1.16 · 1.19 | 6.60 · – · – |
|  | the true rate | 0.60 · 0.70 · 0.74 | 0.95 · 0.81 · 0.92 | 1.05 · 1.30 · 1.46 | 1.30 · – · – |
| Random, mixed length scales in patches | 5e-5 | 0.76 · 0.69 · 0.74 | 1.04 · 0.83 · 0.86 | 1.42 · 0.96 · 0.95 | 1.98 · 1.45 · 1.85 |
|  | the true rate | 0.86 · 0.72 · 0.76 | 0.82 · 0.78 · 0.72 | 1.49 · 0.99 · 1.18 | 1.27 · 1.00 · 1.03 |
| Three variants of the patchy landscape | 5e-5 | 0.79 · 0.70 · 0.74 | 0.99 · 0.81 · 0.84 | 1.39 · 0.94 · 0.95 | – · – · – |
|  | the true rate | 0.95 · 0.74 · 0.79 | 1.31 · 1.14 · 1.04 | 1.96 · 1.79 · 1.86 | – · – · – |
| Structured landscapes | 5e-5 | 0.63 · 0.58 · 0.64 | 1.17 · 0.86 · 0.88 | 1.36 · 1.23 · 1.25 | 3.55 · 1.95 · 2.64 |
|  | the true rate | 1.06 · 0.79 · 0.87 | 1.11 · 0.81 · 0.93 | 0.88 · 0.76 · 1.00 | 1.50 · 1.04 · 1.26 |
| Landscapes with drivers | 5e-5 | 0.73 · 0.63 · 0.68 | 1.00 · 0.83 · 0.85 | 1.45 · 0.96 · 0.96 | 2.23 · 1.77 · 2.33 |
|  | the true rate | 0.79 · 0.65 · 0.66 | 0.70 · 0.81 · 0.82 | 1.33 · 0.85 · 0.79 | 1.21 · 1.02 · 1.14 |

**Table 4.13. KARST's direction of change with both settings.**

| Landscape | Rate assumed | 1.1e-4 | 4.9e-4 | 2.2e-3 | 1e-2 |
|---|---|---|---|---|---|
| Random, one length scale | 5e-5 | 0.63 · 0.54 · 0.42 | 0.30 · -0.01 · 0.07 | 0.15 · – · – | – · – · – |
|  | the true rate | 0.56 · 0.47 · 0.34 | 0.21 · -0.08 · -0.07 | 0.09 · – · – | – · – · – |
| Random, mixed length scales, same mixture everywhere | 5e-5 | 0.62 · 0.48 · 0.21 | 0.45 · 0.46 · 0.20 | 0.16 · -0.01 · -0.01 | – · – · – |
|  | the true rate | 0.62 · 0.41 · 0.10 | 0.26 · 0.32 · -0.19 | -0.07 · -0.09 · -0.10 | – · – · – |
| Random, mixed length scales in patches | 5e-5 | 0.50 · 0.46 · 0.26 | 0.37 · 0.22 · 0.14 | 0.08 · -0.09 · -0.11 | – · – · – |
|  | the true rate | 0.43 · 0.44 · 0.01 | 0.14 · 0.08 · -0.20 | 0.00 · -0.16 · -0.14 | – · – · – |
| Three variants of the patchy landscape | 5e-5 | 0.64 · 0.18 · -0.29 | 0.56 · 0.28 · 0.19 | 0.02 · – · – | – · – · – |
|  | the true rate | 0.60 · 0.20 · -0.20 | 0.26 · 0.11 · -0.05 | -0.09 · – · – | – · – · – |
| Structured landscapes | 5e-5 | 0.33 · 0.51 · 0.43 | 0.50 · 0.43 · 0.30 | 0.09 · 0.03 · 0.00 | – · 0.03 · – |
|  | the true rate | 0.17 · 0.44 · 0.33 | 0.22 · 0.18 · 0.06 | -0.09 · 0.05 · -0.02 | – · 0.04 · – |
| Landscapes with drivers | 5e-5 | 0.46 · 0.36 · 0.07 | 0.25 · 0.08 · 0.00 | 0.22 · 0.02 · -0.18 | – · – · – |
|  | the true rate | 0.41 · 0.24 · 0.01 | 0.13 · 0.01 · -0.02 | -0.01 · 0.21 · -0.15 | – · – · – |

- **Signs.** With the true rate KARST's right sign is above 0.5 in every field that can be evaluated, and it is worse than alfak in none. At 2.2e-3 it lies at 0.67 to 0.87, beside 0.25 to 0.61 with 5e-5 assumed (table 4.11).
- **Fitness error.** Never worse than alfak's here either. KARST's own error one step away does not fall in general: it is lower than with 5e-5 assumed in 38 of 67 fields, higher in the others (table 4.12).
- **Direction of change.** KARST is now worse than alfak in many fields of all six landscapes and better in none; its own level is lower than with 5e-5 assumed in 44 of 51 fields (table 4.13). In every mixed field of table 4.10 this measure is the worse one. Why the level is lower is not shown by these tables.
- **Distance moved.** Still too little in most fields: `TRJ_tables_Ver2/distance_moved.tsv`.

### 4.5 Limits

1. **Assumed rate.** 5e-5 is wrong at all rates but the first (4.4). The true landscape's forecast uses the true rate, so its lead over a method also contains the wrong rate.
2. **Which populations.** Only populations with a result from both methods are compared. Where alfak fails often (alfak-main with time points 1 and 2, tables E) the result speaks for the remaining populations only; the tables show how the remaining ones differ. At 5e-5 with time points 1 and 2 alfak-main leaves 18 of 20 (one length scale), 1 of 20 (same mixture everywhere), 67 of 120 (patches), 6 of 20 (three variants), 34 of 100 (structured), 51 of 80 (drivers) populations. In the structured landscapes the 34 left are easier for KARST's fit than all 100 (error one step away 0.77 beside 1.02, at observed karyotypes 0.75 beside 1.16) and harder for its forecast (similarity 0.29 beside 0.59, log score -8.72 beside -5.45). In the other landscapes that can be compared KARST's level changes little (error one step away 0.86 beside 0.97, 0.80 beside 0.85 and 0.73 beside 0.79 with one length scale, in patches and with drivers). A missing alfak result is not counted as a loss for alfak.
3. **Direction of change at 2.2e-3 and 1e-2 is not a clean measure.** There the flat landscape's forecast scores above the true landscape's, in every field at 2.2e-3 and in 16 of 18 at 1e-2, so a high value is no sign of a good landscape. At 5e-5 and 1.1e-4 this does not happen. Also, the sampling of the 220 starting cells is part of the observed change and does not weigh on all methods alike. A method whose karyotype list holds fewer of the starting cells can score higher without forecasting better. When the starting cells missing from a method's list are held fixed (the common map), labels change in both ways. Three of the 20 losses become unclear: mixed length scales in patches at 4.9e-4 and at 2.2e-3 (1 to 4, alfak-dev) and drivers at 2.2e-3 (1 and 4, alfak-main); these are read as coverage of karyotypes, not as forecast skill. The 13 losses at 5e-5 and 1.1e-4 in the six landscapes, the one with drivers at 2.2e-3 (1 and 4, alfak-dev) and the three on the flat landscape stay. Six unclear fields become better, all with time points 1 and 2: one length scale at 5e-5 and 2.2e-3, same mixture everywhere at 4.9e-4, three variants and structured at 2.2e-3 (all alfak-dev), and same mixture everywhere at 2.2e-3 (alfak-main). With the true rate six of 58 losses become unclear and one unclear field becomes worse. The labels in this report are the published ones.
4. **alfak-main covers fewer karyotypes.** The fitness comparison uses only karyotypes for which alfak has a value of its own. For alfak-main these are 0.75 to 0.97 of the karyotypes one step away at 5e-5, but only 0.12 to 0.42 at 2.2e-3. For alfak-dev it is all of them. A second version of the comparison uses all karyotypes, alfak's gaps included. It changes 14 labels of the three fitness measures; KARST's error is then worse than alfak-main's with one length scale at 5e-5 with time points 1 to 4, at both distances.
5. **One forecast program for all methods,** alfak-dev's own. The comparison is one of fitted landscapes. Where that program is not the simulator of the population, the true landscape's forecast is not a true upper limit.
6. **Many fields, no correction for their number, descriptive intervals.** Some labels are chance. Many fields rest on 6 to 8 base landscapes, among them all driver fields from 1.1e-4 to 2.2e-3.
7. **Development data,** used by earlier work too. The landscape types kept back for the final test are not covered.
8. **Fitness is compared per day after one common centring;** no method's unit is converted. The set of karyotypes compared follows the observed ones, so fitness values of different inputs in section 2 are not on the same karyotypes; table 4.6 is.
9. **Late time points** are missing for a few populations at the higher rates, because the simulated truth ends there. Results for a forecast day may depend on the list of days asked for; at 26 days no difference was found.
10. **The two fitness errors** mostly move together: up to 4.9e-4 they carry the same label in 88 of 105 fields. "2 better" in a tile of the matrix figure is not double evidence.
11. **Similarity, direction and distance** are measured against 640 cells drawn from the population, not against the whole population; the log score uses the whole population. Inputs 1 to 4 and 1 and 4 are scored on one common set of karyotypes.
12. **Right sign:** a fitted difference of exactly 0 counts as wrong. Counting it as half right changes 1 of 132 labels.

### 4.6 Procedure

1,600 simulated populations on 300 base landscapes, from two simulators; 8 time points, 26 days apart, 220 cells each. 31,020 fits and 39,860 forecasts (5 repeats each). All comparisons behind this report were computed for the first report, where separate code recomputed the main comparisons and the summary words and found them equal. The added numbers (levels on the same populations, distance moved, correlations) were computed twice by separate programs written by different agents: all rows equal, and all 4,098 differences already published were found again. No new test was made. Compute: 6,455 CPU-hours for the study up to the first report, under one CPU-hour for the added numbers. Only the development half of the simulated populations was used.

## 5. Appendix

### 5.1 Names

Short names appear only in this table.

| In this report | Short name | Key in the files |
|---|---|---|
| random, one length scale | controls | `M-G controls` |
| random, mixed length scales, same mixture everywhere | global | `M-G global` |
| random, mixed length scales in patches | patchy | `M-G patchy` |
| three variants of the patchy landscape | variants | `M-G variants` |
| structured landscapes: additive optimum; pairwise epistasis; dosage balance; competing peaks; multistate NK | families | `M-F`: `M-F:A`, `M-F:E`, `M-F:D`, `M-F:P`, `M-F:K` |
| landscapes with drivers: chromosome event; context-dependent event; isolated karyotypes | drivers | `M-D`: `M-D:chr`, `M-D:ctx`, `M-D:iso` |
| flat landscape | neutral | `N-flat` |
| rate 5e-5; 1.1e-4; 4.9e-4; 2.2e-3; 1e-2 | – | `r1`; `lit1`; `lit2`; `lit3`; `lit4` |
| input: time points 1 and 2; 1 to 4; 1 and 4 | case A; B; C | `A`; `B`; `C` |
| rate assumed to be 5e-5; true rate given to the method | default arm; oracle arm | `default`; `oracle` |
| KARST; its pairwise and state-space method | – | `K`; `K-pw`; `K-ss` |
| alfak-dev; alfak-main | development and main branch of alfakR, f93b2d2 and 4ad82b0 | `A-dev`; `A-main` |
| KARST against alfak-dev; against alfak-main | – | `M-dev`; `M-main` |
| flat landscape's forecast; true landscape's forecast; no change | – | `N`; `T`; `NC` |
| KARST against the flat landscape's forecast; against no change | – | `R-N:K`; `R-NC:K` |
| 1 to 4 against 1 and 4 | B - C | `C-BC:K`, `C-BC:A-dev`, `C-BC:A-main` |
| state-space against default; pairwise against default | – | `S-ss`; `S-pw` |
| fitness error at observed karyotypes; one step away | relative RMSE, d0; d1 | `rmse_rel_zero_d0`; `rmse_rel_zero_d1` |
| plain fitness error | RMSE | `rmse_d0`; `rmse_d1` |
| right sign | sign accuracy | `sign_acc_01` |
| value correlation; order correlation | Pearson; Spearman | `pearson_d0`, `pearson_d1`; `spearman_d0`, `spearman_d1` |
| similarity | cosine similarity | `cosine_pred` |
| log score | – | `log_score` |
| direction of change | change correlation | `change_cor` |
| distance moved | ratio | `ratio` |
| difference; its interval; label | D | `D`; `D_low`, `D_high`; `label` |
| words of the first matrix; of the second | – | `summary_2`; `summary_1` |

### 5.2 Sources

All values come from result tables under `results_hpc/trj/` (checksums verified before use).

| Used for | File | Row key |
|---|---|---|
| tables A and B, lists 1 and 2, tables 4.2 and 4.5, sub-types | `trj_20261219_main_sup3/trj_same_populations.tsv` | pair, case, arm, landscape key, rate key, measure |
| the matrices, tables 4.9 and 4.10, limit 4 | `trj_20261219_main/trj_combined.tsv` | arm, type, rate_set, case, build |
| the page's table "KARST by itself", table C (error, sign), tables 3.1 to 3.3, 4.11 to 4.13, populations left | `trj_20261219_main/trj_levels.tsv` | member, case, arm, type, rate_set; `support` = `record` or `points` = `pooled` |
| correlations of table C, table 4.4 | `trj_20261219_main_sup3/trj_correlation.tsv` | member, case, arm, landscape key, rate key, measure; `nodes` = `whole table` |
| distance moved (table D, tables 4.1 and 4.3) | `trj_20261219_main_sup3/trj_ratio.tsv` | member, case, arm, landscape key, rate key, points |
| table D (against the flat landscape's forecast and no change), tables 4.6 to 4.8, populations simulated, limits 3 and 4 (`label_onmap`, `label_record`) | `trj_20261219_main/trj_cells.tsv` | pair, case, arm, type, rate_set, measure; `generator` = `all` |
| table 3.4, populations without a KARST forecast at 2.2e-3 | `trj_20261219_main/trj_counts.tsv` | `kind` = `unit`, member, case, rate_id, `point` = `tp5` |
| limit 12 | `trj_20261219_main_sup2/trj_cells_beside.tsv` | pair, case, arm, type, rate_set; `measure` = `sign_acc_01_half` |
| figures | `report/TRJ_fig_Ver2/`, captions in `CAPTIONS.md` | `*_data.tsv` beside each figure |
| what the landscapes are (sections 1 and 2) | `PLAN_TRJ.md` 3.1; `design/DESIGN.md` section 2 (the variants, with two to six length scales in one of them: 2.4) | – |
| facts of 4.5 and 4.6 not in a table | the first report, `report/REP_TRJ.md`, sections 2, 3, 9 and 10; `log/TRJ_7_1.md`, `log/TRJ_7_2.md` | – |

### 5.3 Full tables

In `report/TRJ_tables_Ver2/`, tab-separated, with the names of this report and both settings of the rate.

| File | Content |
|---|---|
| `comparison_with_alfak.tsv` | KARST against alfak: all landscapes, measures, inputs, levels with intervals, differences, labels, populations better / equal / worse |
| `comparison_with_alfak_sub_types.tsv` | the same for the eight sub-types |
| `karst_by_itself_fitted_landscape.tsv` | error and right sign of every method on its own populations |
| `karst_by_itself_forecast.tsv` | KARST's forecast against the flat landscape's, the true landscape's and no change |
| `distance_moved.tsv` | distance moved, all methods, all time points |
| `correlation_with_true_fitness.tsv` | four correlations, all methods |
| `inputs_compared.tsv` | time points 1 to 4 against 1 and 4, all methods |
| `karst_methods_for_several_time_points.tsv` | pairwise and state-space against the default and against alfak |
