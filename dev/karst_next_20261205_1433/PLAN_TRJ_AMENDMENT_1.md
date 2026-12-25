# PLAN_TRJ_AMENDMENT_1 (draft, not in force until Tao approves)

Drafted by the main session of line TRJ (claude-opus-5-5), 2026-12-18, at stop S-T1. It changes `PLAN_TRJ.md`
(sha256 fea4984f…, not edited) only as below. Source: `design/DT_TRJ.md` revision 1 (058ab639…), section 0 and
sections 4.1, 4.3, 6.4, 11.3, 15; `log/G-TRJ-1.md`.

## A1 (N2): prediction refits of case B
Plan 3.4 "reused, not refitted" holds for the forecasts of case B. For analysis 2 of case B, package E's `S4-d2` fit
records hold no node prediction. Added: the three methods of case B (KARST anchored, alfak-dev, alfak-main) are
refitted on `S4-d2` with package E's call and seed key, as variant `TRJ-B-default`, for their node prediction only:
8,460 fits (4,800 default arm, 3,660 oracle arm), about 150 CPU-hours. Each refit's map is checked against the
stored record (note 4.3, identity (e)); a refit that differs is `refit_differs`, counted and left out of analysis 2;
more than 5% in a method × arm × rate group is stop S-T2.

## A2 (N3): a truth step
Added to phase 2 (written with step 2.2, tested in 2.5, audited in 2.6): `R/kn_trj_truth.R`, which makes the node
tables and truth objects of cases B and C with the function that wrote package E's (note 7.1) and carries identity
item R5 (the 640-cell draw of every tp day rebuilt from the stored true population, checked bit for bit). Added to
phase 3: its array (1,600 tasks, one per population) runs with step 3.2, before the pilot and before any fit of
this line. An R5 failure is stop S-T2.

## A3 (V1): measures not computed against the whole true population
Plan 3.6 "the same measures against targets (ii) and (iii)": against target (iii), W1(Q, T_h) and the measures that
rest on it (the distance ratio, the Fig. 2d rank correlation, the W1 win against "no change") are not computed. They
are computed against targets (i) and (ii). Every other measure of 3.6 is computed against (iii).

## A4 (count, for the record): forecast runs
Cases B and C share one parent (tp4), one target record and one pair of reference runs (note T1). Forecast runs:
39,860 (24,000 default arm, 15,860 oracle arm), not 44,280. r1 populations are run once (arm "both").
