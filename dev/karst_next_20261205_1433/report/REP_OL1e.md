# REP_OL1e: closing report of O-L1e, short form (PLAN_OL1e step 5.1; Amendment 1 section 7.3)

Revision r1 (after `log/REP_OL1e_numcheck.md`; r0 kept as `report/REP_OL1e_r0.md`): identity (a) and item N's 2.20e-16
cited to their real sources; section 5's closing sentence rewritten (labels as they are, the cost reading attributed to the
gate note); 6.65 %, "about 3 of 50" and 9.3 marked second-hand one by one; omitted stage 1 and stage F limits added.

Agent OL1E_5_1 (claude-opus-5-5), 2026-12-17. Simulated and development data only; no real data was read. No new
computation. Log: `log/OL1E_5_1.md`.

## 1. Header

**What the study asked.** O-L1e asked whether the KARST default prior holds back the recovery of large fitness steps.
Stage 1 measured, on the stored L1 fits, the recovery slope R of large steps for the KARST default and for alfak-dev and
alfak-main (family C1), and whether oracle widenings of the prior (O-L1, O-L1b, chosen with the truth) recover more
without a cost in error (family C2; C3 with the B7b start). Stage 2 asked, in a toy, whether a prior form exists that
raises recovery in the weak classes without cost. Stage F asked whether the oracle variants of stage 1 forecast better
or worse than the default (`report/REP_OL1e_profile.md` sections 1-3; `log/G-L1e-1.md` sections 2-4).

**Plans and rules in force** (hashes as the gate note and the two reports state them):

| Document | sha256 (prefix) | Source |
|---|---|---|
| `PLAN_OL1e.md` | fce47255 | `log/G-L1e-1.md` header |
| `PLAN_OL1e_AMENDMENT_1.md` | 758b0052 | `log/G-L1e-1.md` header |
| `design/D1e_PROFILE.md` rev 1 (stage 1) | 018c1952 | `report/REP_OL1e_profile.md` header |
| `design/D1e_FORM.md` r5 (stage 2) | 6fb3c15a | `log/G-L1e-1.md` section 3 |
| `design/D1e_FORECAST.md` rev 1 (stage F) | 3729bc3a | `report/REP_OL1e_forecast.md` header |
| Sources of this report | `REP_OL1e_profile.md` dcc8c813, `REP_OL1e_forecast.md` 790dc244, `G-L1e-1.md` 7b4de31d | checked, `log/OL1E_5_1.md` |

**Tao's decisions at G-L1e-1** (2026-12-17 23:25:47 EST; `isolation/LEDGER.tsv` rows 519-524, key `id`):

| id | Decision |
|---|---|
| 519 | Stage 1 reading accepted as the run states it: row 1 with row 4 beside |
| 520 | Route **(2): the default stays** (Gaussian prior, single start); route (1) T ν = 6 + R3-D not taken; H-κ 1 not taken |
| 521 | Part B decisions 2-6: not applicable (route 2) |
| 522 | Forecast no-harm (vi) enters the evaluation rule of plan 7.2 item 9 |
| 523 | RECORD_SPEC's seed key kept; no shared `as_alfak` sub-seed departure |
| 524 | Stage 3 not released; stage 4 not released |

**Not in this report, and why.** There is no prior form (route 2, ledger 520), so no form result, no stage 3 or stage 4
result and no cost of a form (ledger 524). This report closes stages 1, 2 and F.

## 2. Stage 1: the large-step profile

Main reading: group iso, arm oracle, rate set lit1-3 (the only cells with `decides_reading = TRUE`; profile report
"Main reading"). Labels in `results_hpc/l1e/l1e_20261217b/iso/l1e_labels.tsv`, key (family, group, arm, rate_set, a, b,
edges, stratum, level).

**Outcome of note 7.6, as accepted (ledger 519): row 1, with row 4 beside.** Source: `results_hpc/l1e/l1e_20261217b/iso/checks.txt`
lines 51-52; profile report section 8.

| Plan row | Holds | Labels that make it |
|---|---|---|
| 1. some 5+ class or major-odd-end type suppressed | yes | O-L1b `suppressed` at info 5-19 (G 0.128 [0.071, 0.354], Q 0.931) and T2 (G 0.322 [0.144, 0.404], Q 0.971) |
| 2. only trade-off, removed by B7b | no | other labels present; no `trade-off` has the sub-label `through the start` |
| 3. every level bottleneck or insufficient | no | |
| 4. default behind alfak in a stratum | yes, beside | `behind` alfak-dev at T4 (G -0.793 [-2.056, -0.021]); `behind` alfak-main at T5 (G -28.436 [-48.756, -1.412]) |

Source of G and Q: profile report section 3 (C2, O-L1b against default, rel-O-L1b edges) and section 2 (C1).
`trade-off` levels: O-L1b info 0, 1, 2-4, T1; O-L1 T2, T5; none with the sub-label. `not released`: O-L1b T5 (checks.txt
line 52). Other labels: O-L1 `suppressed` at info 0 (G 0.252, Q 0.995; not a row-1 level), `bottleneck` at info 1, 2-4,
5-19, `unclear` at T1; both families `insufficient` at 20+, T3, T4 (profile report section 3, section 8).

**C1: KARST default against alfak, by stratum** (family C1, arm oracle, lit1-3, edges all, support pair; G = R_default - R_alfak;
profile report section 2):

| Level | vs alfak-dev: G [95% interval] | label | vs alfak-main: G [95% interval] | label |
|---|---|---|---|---|
| info 0 | 0.361 [-0.240, 0.684] | tie | -13.002 [-46.298, 0.182] | tie (low_coverage) |
| info 1 | 0.491 [-0.880, 0.855] | tie | 0.937 [-0.089, 4.490] | tie |
| info 2-4 | 0.826 [0.636, 1.833] | ahead | 1.050 [0.676, 6.526] | ahead |
| info 5-19 | 0.650 [0.344, 1.194] | ahead | 0.615 [0.135, 0.764] | ahead |
| info 20+ | NA (0 bases) | insufficient | NA (0 bases) | insufficient |
| type T1 | 0.614 [0.158, 0.788] | ahead | -7.473 [-22.890, 0.451] | tie |
| type T2 | 0.637 [0.303, 0.749] | ahead | 0.128 [-4.608, 0.576] | tie |
| type T3 | 0.534 [0.190, 0.850] | ahead | 0.074 [-0.890, 0.228] | tie (low_coverage) |
| type T4 | -0.793 [-2.056, -0.021] | behind | -0.895 [-14.515, 0.129] | tie (low_coverage) |
| type T5 | 0.328 [-2.433, 1.348] | tie | -28.436 [-48.756, -1.412] | behind |

Reading: the default is `ahead` of both alfak builds at 2-4 and 5-19, `behind` alfak-dev at T4 and alfak-main at T5; at
T5 the alfak-main slope is 28.843 with Q 0.004, a slope far above 1 that the rule counts as more recovery (profile report
section 2 reading). In the default arm (β = 5e-5) the default recovers 0.01 to 0.10 of a large step at classes 0 to 5-19,
against 0.58 to 0.75 in the oracle arm (profile report section 1, `report/OL1e_fig/l1e_iso_R_by_info_data.tsv`).

**Checks of stage 1.** Per-fit reproduction: 6,445 KARST fits with a score record reproduced, 0 failed (iso `checks.txt`
line 8). Reproduction targets: all PASS (line 50; gate note section 2: P1-P9). Independent number check
`log/L1e_numbers.md`: every label and the 7.6 outcome identical, largest difference 7.9e-13 (gate note section 2).
Report number check `log/REP_OL1e_profile_numcheck.md`: 0 wrong of 2,711 (gate note section 2).

## 3. Stage 2: the prior form (toy)

**Verdict of the frozen rule, verbatim** (toy v1, protocol `L1E_TOY_v1`, protocol hash a800e2c0;
`results_local/l1e_toy/toy_rule.tsv` row `VERDICT`, column `verdict`; hash in `results_local/l1e_toy_supp/protocol_hash.txt`
key `v1_protocol_hash_sha256`):

> no log-concave form qualifies and T or C1 does: the remaining route is a non-log-concave prior with a fixed multi-start
> search whose instability is measured, not removed; that route is Tao's decision at the gate (within Monte Carlo error:
> Hk2, Ha10, S2, C1)

**T against the default** (T6 = T, ν = 6, best of 40 starts; σ0 = 0.01). Source: `results_local/l1e_toy/toy_summary.tsv`,
key (sigma0, n, R_star, form, est, measure, group); as quoted in gate note section 3.

| Measure | n = 50 | n = 200 | n = 1,000 | Key (sigma0 0.01, form T6) |
|---|---|---|---|---|
| Gain in `non_major/5-19` (diff) | 0.130 | 0.227 | 0.446 | est best40, measure slope, group non_major/5-19, contrast |
| Pooled RMSE ratio, other states | 0.617 | 0.734 | 0.942 | est best40, measure rmse_pooled, group all, contrast |
| k = 0 RMSE ratio (limit 1.02) | 1.002 | 1.000 | 1.001 | est best40, measure rmse_k0, group all, contrast |
| Second mode at the fitted scale, share of data sets | 0.025 | 0.096 | 0.147 | est default, measure p_second_mode_40, value |
| Non-zero optimiser codes, share | 0.016 | 0.027 | 0.027 | est default, measure share_code_nonzero, value |

R_star is 80 at n = 50 and 200, 30 at n = 1,000. The default (form G) has 0 second modes and 0 non-zero codes in the same
rows. Margin at n = 50 over 0.10: 2.03 SE with the search (mcse 0.0149 in the gain row); 1.4 SE at the native start
(gain 0.121, est default, mcse 0.0151). Gains at n = 50 in the other four classes: 0.044 (major/2-4), 0.050 (major/5-19),
0.015 (20+), 0.055 (non_major/2-4) (same file, est best40, measure slope).

**Supplement** (protocol `L1E_TOY_SUPP_v1`, 9ad5d2e0 as the gate note states; `results_local/l1e_toy_supp/`, row `VERDICT`):

| Set | Verdict (column `verdict`) | File |
|---|---|---|
| n = 10 | "no form qualifies: the default Gaussian stays (within Monte Carlo error: Ha10, S2, C1)" | `toy_rule_n10.tsv` |
| n = 20 | "no log-concave form qualifies and T or C1 does: ... (within Monte Carlo error: S2, T6)"; T6 qualifies, gain 0.107 | `toy_rule_n20.tsv` (row T6, column gain) |
| pooled | "no form qualifies: the default Gaussian stays (within Monte Carlo error: Ha10, S2, T6, C1)" | `toy_rule.tsv` |

Each supplement verdict begins "SUPPLEMENTARY (L1E_TOY_SUPP_v1; the verdict of L1E_TOY_v1 is unchanged)".

**What weighed against reading much into the route** (gate note section 3, quoting part B and the peer review): T
qualifies on one thin class, `non_major/5-19`, 6.65 % of states (**second-hand**, part B via the gate note), about 3 of 50
at n = 50 (**second-hand**, same); n = 50 is already far above a development data set (about 9.3 eligible states per data
set; **second-hand**, peer note via the gate note); a clause-2 pass in the toy is no evidence of no cost in
KARST fits: in stage 2b's KARST fits, O-L1b raised RMSE 29-42 % (10-20 % with the true start) — **second-hand**, as the peer
note quotes REP_2b_Ver2, not re-read; stage F adds that raising large-step recovery with O-L1 made forecasts worse.

**H-κ 1, post-hoc sensitivity only** (not a route): log-concave, no second mode, passes at 1.2 SE on the same class
(`toy_rule.tsv` row Hk1, kind `sensitivity`, gain 0.115; mcse 0.0128 in `toy_summary.tsv`, sigma0 0.01, n 50, Hk1, default,
slope, non_major/5-19); at σ0 = 0.05 its k = 0 ratio is 1.0188 against 1.02 (`toy_summary.tsv`, sigma0 0.05, n 200, Hk1,
default, rmse_k0). Only the primary of a family counts; taking it would be a deviation from the frozen rule (gate note
section 3).

**Tao's route: (2), the default stays** (ledger 520: "Choose route 2 and keep the default"; no stage 2 form goes on).

## 4. Stage F: forecasts of the stage 1 fits

Cell: iso, view oracle, lit1-3, horizons pooled, log score; 23 base landscapes, 1,560 units. Source:
`results_hpc/l1e_fc/l1e_fc_20261217b/l1e_fc_labels.tsv`, key (pair, iso, oracle, lit1-3, all, all); forecast report section 1.

| Pair | First member, baseline | Label | D [95% interval] | Γ [interval] | D / Γ [interval] | ±0.10·Γ̂ | within_margin |
|---|---|---|---|---|---|---|---|
| P1 | F-O-L1, default | **worse** | -0.0386 [-0.0750, -0.00734] | 1.12 [0.837, 1.74] | -0.0344 [-0.0912, -0.00654] | ±0.112 | TRUE |
| P2 | F-O-L1b, default | no change | -0.00209 [-0.00547, 0] | 1.12 [0.837, 1.74] | -0.00186 [-0.00656, 0] | ±0.112 | TRUE |
| P3 | F-B7b, default | no change | 0.0147 [-0.00463, 0.0550] | 1.12 [0.837, 1.88] | 0.0131 [-0.00265, 0.0490] | ±0.112 | TRUE |
| P4 | F-O-L1+B7b, F-B7b | **worse** | -0.166 [-0.193, -0.0543] | 1.10 [0.905, 1.68] | -0.150 [-0.210, -0.0375] | ±0.110 | FALSE |
| P5 | F-O-L1b+B7b, F-B7b | no change | -0.00398 [-0.0138, 0] | 1.10 [0.905, 1.68] | -0.00360 [-0.0138, 0] | ±0.110 | TRUE |

Reading: every pair has headroom (Γ's interval above 0); P1 and P4 are `worse`, P1's loss inside the margin, P4's not.

**Outcome** (`l1e_fc_outcome.tsv`, row reading = main): issued TRUE; **row 2**, "none better, one worse: forecast no-harm
is recommended as criterion (vi); Tao decides"; variants P1, P4; `also_worse` P1, P4; seed reading "confirmed (item N)".

**Where the option acted** (`l1e_fc_labels.tsv`, key (pair, iso, oracle, lit1-3, all, all), column label_acted; D from
key (..., acted, yes)): P1 worse, D -0.0389 [-0.0984, -0.0139]; P2 no change, -0.00293 [-0.0270, 0.000311]; P4 worse,
-0.166 [-0.193, -0.0543]; **P5 worse**, -0.00892 [-0.0186, -0.000287], inside the margin (forecast report section 4).

**Noise floors and item N** (`l1e_fc_floor.tsv`, key (pair, scope); forecast report section 2): P1, P2, P4, P5 all pass;
D0 = 0 [0, 0], share of units with q identical 1, A0 = 0; n_base0 9 (scope pooled) for P1, P4 and 13 (scope cell) for P2,
P5. Item N: 1,140 noise-floor pairs with maps, 0 above 1e-12 or with a differing frame hash (`checks.txt` line 10).

**References and alfak beside** (`l1e_fc_labels.tsv`, same key; forecast report section 7.1):

| Pair (first, baseline) | Label | D [interval] | Γ [interval] |
|---|---|---|---|
| R-N (default, N) | unclear | 0.0510 [-0.295, 0.188] | 1.22 [1.04, 1.42] |
| R-NC (default, NC) | better | 0.341 [0.0999, 0.443] | 1.42 [1.15, 1.59] |
| A1 (default, A-dev) | better | 1.53 [1.19, 2.46] | 2.88 [2.58, 3.31] |
| A2 (default, A-main) | better | 1.30 [1.09, 2.93] | 3.34 [2.35, 3.85] |

**O-L1c side pairs** (same file; forecast report section 6): P6 (F-O-L1c, default) no change, 0 [-0.00453, 0.00273];
P7 (F-O-L1c+B7b, F-B7b) no change, -0.00252 [-0.00925, 0.00161]; P7 at iso oracle lit2 `worse` within the margin,
-0.00925 [-0.0264, -0.00337].

## 5. Both measures side by side

Stage 1 label: C2 (or C3-C2 for the `+B7b` pairs), iso oracle lit1-3, from `results_hpc/l1e/l1e_20261217b/iso/l1e_labels.tsv`
(profile report sections 3-5). Stage F label: main cell and `acted = yes`, from `l1e_fc_labels.tsv` (forecast report
sections 1, 4, 6).

| Oracle variant, against | Stage 1 recovery labels (levels) | Stage F forecast label (main; acted) |
|---|---|---|
| O-L1, default | suppressed: info 0; bottleneck: 1, 2-4, 5-19; trade-off: T2, T5; unclear: T1 | P1 **worse**; worse |
| O-L1b, default | suppressed: 5-19, T2; trade-off: 0, 1, 2-4, T1; not released: T5 | P2 no change; no change |
| B7b, default | no labelled family (C3 compares B7b with alfak); R oracle 0.61-0.79 against 0.58-0.75 at info 0 to 5-19 | P3 no change; no acted row |
| O-L1+B7b, B7b | trade-off: 0, T2; bottleneck: 1, 2-4, 5-19; unclear: T1, T5 | P4 **worse**; worse |
| O-L1b+B7b, B7b | trade-off: 0, 1, 2-4, 5-19, T1, T2; not released: T5 | P5 no change; **worse** |
| O-L1c, default (and +B7b) | no recovery label in the stage 1 report | P6, P7 no change |

All variants are `insufficient` at 20+, T3 and T4 in stage 1. As the labels stand: O-L1 is `suppressed` only at info 0,
`trade-off` at T2 and T5, `bottleneck` (G below 0) at info 1, 2-4 and 5-19, and its forecast is `worse` (P1); O-L1b is
`suppressed` at 5-19 and T2 and its forecast is `no change` (P2, also where it acted); O-L1b+B7b is `trade-off` at every
released level and its forecast is `no change` in the main cell, `worse` where it acted (P5). No variant forecasts
`better`. The reading that raising the recovery of large steps cost forecast accuracy is the gate note's, as Amendment 6.2's
reading of outcome row 2 (`log/G-L1e-1.md` section 4; also section 3: "raising large-step recovery with O-L1 made forecasts
worse"); the labels above pair the two measures descriptively and give no test of that reading.

## 6. The evaluation rule of plan 7.2 item 9, as it now stands

Recorded for any later form; not applied to anything here. Source: `log/G-L1e-1.md` section 3 (criteria (i)-(v)) and
ledger 522 (criterion (vi)).

| Criterion | Statement |
|---|---|
| (i) | R-large gain median above 0 with its interval above 0 |
| (ii) | RMSE ratio at most 1.02 at distances 0, 1, 2 |
| (iii) | N-d on driver-free and flat sets |
| (iv) | fit health N-c |
| (v) | native against wide search on the 12 pilot data sets |
| (vi) | forecast no-harm: in the main reading the paired log-score difference to the default is not worse, and not worse on the null sets; gain reported with interval, not thresholded |

The readings of part B section 14 points 1 to 5 were tied to route (1) and lapsed with it (ledger 521).

## 7. Numerical health and procedure

| Item | Fact | Source |
|---|---|---|
| Stage 1 per-fit reproduction | 6,445 KARST fits reproduced (tolerance 1e-10), 0 failed; alfak: 0 of 495 (alfak-dev), 0 of 379 (alfak-main) compared, no score record | iso `checks.txt` lines 8-10 |
| Stage 1 number checks | `log/L1e_numbers.md` PASS, largest difference 7.9e-13; report check 0 wrong of 2,711 | gate note section 2 |
| Stage 2 recomputation | toy `log/L1e_toy_recheck.md` PASS (largest difference 5e-15); supplement `log/L1e_toy_supp_recheck.md` PASS | gate note section 3 |
| Stage F identity | (a) 0 failures, every baseline is package E's K0 (n_default_F 0) | `l1e_fc_counts.tsv`, status_class n_fail_a and n_default_F (0 in every row), summed; forecast report section 9 |
| | (b) 17,073 pairs, 0 failed; (c) 11,864 pairs, 0 failed | fc `checks.txt` lines 8-9 |
| Item R | 24 reproductions, all identical | fc `checks.txt` line 7 |
| Item D | 27 pairs compared, 27 equal | fc `checks.txt` line 4 |
| Item S | option A (ledger 517): K0, A-dev, A-main, N, T each 6,666 compared, 6,666 equal; 194 tie rows, 2 decided by the tie rule | fc `checks.txt` lines 5-6 |
| Item N | 1,140 pairs, 0 above 1e-12 | fc `checks.txt` line 10 |
| | largest relative map difference 2.20e-16 (P1, P2), 1.96e-16 (P4), 2.14e-16 (P5) | `l1e_fc_identity.tsv`, item N, key P1, P2, P4, P5, column largest; forecast report section 9 |
| Library fix | first label `l1e_fc_20261217` loaded the image's alfakR; library fixed to `lib_alfak_dev_f93b2d2`, label `l1e_fc_20261217b`, item R 24 of 24 identical | forecast report section 9 (from `log/MAIN.md` 2026-12-17 19:36:51 to 20:23:25) |
| Cells file rerun | first table job refused (86,658 units without a consequence-4 cell); rerun with cells file cc84881a | forecast report section 9; fc `checks.txt` line 1 |
| Stage F recomputation | independent, PASS: 584 values, labels identical; report number check 0 wrong of 628 | forecast report section 9; gate note section 4 |
| Compute | stage F forecast arrays 11,650 tasks, 0 failed, 438.5 CPU-h (estimate 430); unit array 2,340 tasks, 11.1 CPU-h; item R 3,184 CPU-s. Stage 1 compute: not stated in the sources read | forecast report section 9 (from `log/MAIN.md`) |

## 8. Limits

- **Stage 1** (profile report section 9): development data reused; intervals descriptive, no multiplicity correction
  (3,052 iso, 2,824 chr, 2,776 ctx labelled cells; `checks.txt` lines 53, 37, 37); a far-end class is made from the counts
  the fit used, it is not a dose of information; the proxy index I uses no prior and no fit; alfak per-fit reproduction is
  NA; the number check fixed four silent points by reading and is not wholly independent of the resampling code.
  J20: the default, alfak-dev and alfak-main records hold no fitted scale (`held` = 0); the default prior's σ4 is seen only
  through oracle-build fits that do not act, a selected subset (profile report section 7). alfak's common support is a
  complete-case set; profile report sections 1 and 2 show its size (limit 2). Not checked by the number checker: headroom,
  support, counts, selection, per-data-set cells and scales; profile report sections 6, 7 and its limit 2 rest on the run's
  tables alone (limit 5).
- **Stage F** (forecast report section 10, note 8.3): O-L1 and O-L1b choose the widened states with the truth; oracle arm
  only, nothing learnt about β = 5e-5; one engine (alfak-dev's `predict_evo`), so Γ is a ceiling in name only where it is
  not the generator; a prior acting off the map or only on uncertainty cannot show; main D includes not-acted data sets
  (D ≈ 0) and is pulled toward `no change`; `better` / `worse` have no smallest size, the 0.10 margin is a judgement;
  complete cases; coarse intervals (23 base landscapes); for P4, P5, P7 the baseline already uses the true start; P6, P7
  partly reuse other forecasts; three counts of the recomputation were aligned after it saw the mirror.
  Limit 8: development data reused; intervals descriptive; many cells, no correction for multiplicity. Limit 10: the noise
  floor is measured where the oracle did not act and assumed the same for the other data sets, because the map is made by
  the same code; this holds only while item N finds 0 pairs above 1e-12 (it found 0). Limit 13: q is the mean of 5
  replicates; the log score is of that mean, with ε = 0.01.
- **Toy** (gate note section 3): one thin class (6.65 % of states, second-hand); n far above a development data set; a toy
  pass is no evidence of no cost in KARST fits; the 29-42 % RMSE figures are second-hand.
- **Development data reused** throughout; stage F is a further look at stage 1's data, not a confirmation.
- **Oracle variants use the truth**; their labels show what widening those states does, not what a usable prior does.
