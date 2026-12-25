# PLAN_TRJ_AMENDMENT_2: two added numbers and a second report, by landscape and missegregation rate

Drafted by main session 4 of line TRJ (claude-opus-5-5), 2026-12-21, after stop G-TRJ, on Tao's rulings TRJ-43 to TRJ-46. In force when
Tao sends the start prompt that names its sha256. `PLAN_TRJ.md` (fea4984f…), amendment 1 (03ef7eb5…) and the note `design/DT_TRJ.md` (058ab639…)
are not edited. No new fit, no new forecast, no new simulation; simulated development data only. `report/REP_TRJ.md` (9844c848…) is kept.

## B1. What is wrong with the first report (Tao, 2026-12-21)
1. Too many short names ("case C", "M-G", "lit2"): a reader cannot tell what they are.
2. It does not show where KARST is better than alfak, where it is worse, and whether that differs between landscapes. Counts of cells
   summed over landscapes and rates do not answer this. Tao wants the statistics **per landscape and per missegregation rate**.

## B2. Names used in the second report, its tables and its figures
Short names appear only in one appendix table (plain name, short name, key in the files).

| In the files | In the report |
|---|---|
| `M-G controls` (without `N-flat`) | random landscape, one length scale |
| `M-G global` | random landscape, mixed length scales, the same mixture everywhere |
| `M-G patchy` | random landscape, mixed length scales in patches (smooth and rugged regions) |
| `M-G variants` | three variants of the patchy landscape |
| `M-F` (A, E, D, P, K) | structured landscapes: additive optimum; pairwise epistasis; dosage balance; competing peaks; multistate NK |
| `M-D` (chr, ctx, iso) | landscapes with drivers: a chromosome event; a context-dependent event; isolated karyotypes |
| `N-flat` | flat landscape (all karyotypes equally fit) |
| r1, lit1, lit2, lit3, lit4 | the missegregation rate itself: 5e-5, 1.1e-4, 4.9e-4, 2.2e-3, 1e-2 |
| case A / B / C | input: time points 1 and 2 / time points 1 to 4 / time points 1 and 4 |
| default arm / oracle arm | rate assumed to be 5e-5 / true rate given to the method |
| `rmse_rel_zero_d0`, `_d1` | fitness error at observed karyotypes / at karyotypes one step away (1 = as good as assuming no differences) |
| `sign_acc_01` | share of fitness differences with the right sign (0.5 = chance) |
| `pearson_*`, `spearman_*` | correlation of fitted and true fitness (values / order) |
| `cosine_pred`, `log_score`, `change_cor` | similarity of forecast and later data / log score of the forecast / agreement in the direction of change |
| `ratio` | distance the forecast moves, divided by the distance the data moved (above 1 = too far, below 1 = too little) |

## B3. Added numbers (from `trj_units.tsv.gz` and `trj_fits.tsv.gz` of `score/full1` on RED; nothing else is read)
All per landscape type x missegregation rate x input x arm, with the note's rules (at least 6 base landscapes; 10,000 resamples of whole base
landscapes; seed key `TRJ|levels|…` as in the scorer). Also for the sub-types of the structured (5) and driver (3) landscapes.
- **(a) Forecast too far or too little.** Per method: `ratio` as E1 2.6 defines it (median per base landscape over its scored forecast points,
  then the median over base landscapes), with its interval; the share of forecast points with ratio above 1; the same per trajectory point.
  Methods: KARST (default, and pairwise and state-space for input 1 to 4), alfak-dev, alfak-main, the flat- and true-landscape forecasts. Reading: above 1 =
  too far, below 1 = too little, when the whole interval lies on that side; else "about right or unclear".
- **(b) Correlation with the true fitness.** Per method: the level (note 8.2) of `pearson_d0`, `pearson_d1`, `spearman_d0`, `spearman_d1` (distance 2 beside)
  on the method's own nodes. For KARST this is the whole node table. Reading: above 0 when the whole interval is above 0.
- **(c) Both methods on the same populations.** For KARST against each alfak build, on the pair's complete cases (and common karyotypes for the
  landscape measures): the level of each method, the number of populations, and in how many of them KARST is better, equal, worse. Measures: the six
  primaries, `ratio`, and the four correlations of (b). No new test: D, its interval and its label stay those of `trj_cells.tsv` and `trj_cells_beside.tsv`.
  (c) is there because the levels of the first report rest on different populations for each method, so "0.80 against 0.65" could not be written.
- **Check in the job:** the unit differences behind (c) give the published D and `n_eval` of every published cell (1e-9 x max(1, |value|)).

## B4. The second report: `report/REP_TRJ_Ver2.md` (English, figures in `report/TRJ_fig_Ver2/`)
1. **Answer page.** One matrix for the landscape and one for the forecast: rows = the 7 landscapes, columns = the 5 rates; in each field, against alfak-dev and
   against alfak-main: KARST better, worse, mixed, unclear, or not evaluable, by input. The rule of a field is written down before it is
   filled: per input, the note's summary of the three primary labels (note 8.5). Then two lists with numbers: where KARST is better and
   by how much; where it is worse and by how much. Then: does it differ between landscapes, yes or no, and how.
   Tao's judgement that the result counts as relatively correct (TRJ-43) is quoted as his, beside the fields that do not pass.
2. **One section per landscape,** always in the same form: what it is, in one sentence; one table, rate x input, with KARST and alfak on the same
   populations (B3 c), the difference with its interval, the label, the number of populations; KARST by itself (error, sign, correlation, forecast against
   the flat landscape, too far or too little); three to six sentences: strengths, weaknesses, from which rate on it fails. For the structured and driver
   landscapes also the sub-types.
3. **One section per missegregation rate** (short): what changes from rate to rate, over all landscapes.
4. Inputs compared (only 1 to 4 against 1 and 4 is a clean contrast); the three KARST series methods; what the true rate changes; limits; procedure.
5. Appendix: names (B2), sources and keys.
A sum over landscapes or rates never stands without the table by landscape and rate it comes from. A small field (few populations) says so.

## B5. Steps
| Step | What | Check | Model · effort |
|---|---|---|---|
| 7.1 | Script and RED job for B3; mirrored to `results_hpc/trj/trj_20261219_main_sup3/` with `mirror.sha256` | the check of B3; no id, no `split` column | Sonnet 5.5 · medium |
| 7.2 | Independent recomputation of B3 (a), (b), (c) from the same two tables, own code, given B3 and the note but not 7.1's script | equal (1e-9); labels and counts identical | Sonnet 5.5 · medium |
| 7.3 | Figures in plain names, one page per landscape (rates as columns, inputs as rows, all methods in one panel), and the two matrices | plotted values equal the tables; every PNG opened | Sonnet 5.5 · medium |
| 7.4 | Report `REP_TRJ_Ver2.md` | B4 | Opus 5.5 · high |
| 7.5 | Number check, own scripts | 0 wrong after the fix round | Sonnet 5.5 · medium |
| 7.6 | Independent review by an agent that wrote nothing of this line. First it reads only the answer page and writes down, per landscape, where KARST is better and worse and from which rate it fails; then it compares that with the tables. A name it had to look up is a finding | verdict in `log/TRJ_7_6.md` | Opus 5.5 · xhigh (TRJ-42) |
| 7.7 | **Stop G-TRJ-2:** Tao reads the second report | | Main: Opus 5.5 · high; Tao |

Stops of plan section 7 hold. 7.2 different from 7.1 after the author's fix round: stop. Compute: a few single jobs, estimated under 2 CPU-hours.
