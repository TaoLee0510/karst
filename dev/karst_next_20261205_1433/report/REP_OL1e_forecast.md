# REP_OL1e_forecast: stage F, forecast check of the existing L1 fits (PLAN_OL1e Amendment 1, step F.8)

Author: agent OL1E_F_8 (claude-opus-5-5, effort high, developer), 2026-12-17. Log: `log/OL1E_F_8.md`.
Rules: `design/D1e_FORECAST.md` revision 1 (sha256 3729bc3a0db9b0e8e79a5daf2f89974a1dfa9b12e264a35d2a984ee64213e4d4,
checked; "the note"). Plan: `PLAN_OL1e_AMENDMENT_1.md` section 6 and step F.8.
Data: the mirrored summaries `results_hpc/l1e_fc/l1e_fc_20261217b/` (label `l1e_fc_20261217b`; `mirror.sha256`
10 of 10 OK, checked before reading). No unit table, no pair table, nothing on RED, no real data was read.

**How to trace a number.** Every number below is from one mirrored file, named in the line "Source" under each
table, with the key columns of the row. Numbers are rounded to 3 significant digits; the files hold 12. Intervals
are 95% percentile intervals over 10,000 resamples of whole base landscapes (note 7.2). D > 0 means the first member
of the pair scores better (log score, nat). Γ is the same statistic for the true-landscape reference `T` against the
pair's baseline. Short names: `labels` = `l1e_fc_labels.tsv`, `floor` = `l1e_fc_floor.tsv`, `outcome` =
`l1e_fc_outcome.tsv`, `cells` = `l1e_fc_cells.tsv`, `position` = `l1e_fc_position.tsv`, `fig2d` = `l1e_fc_fig2d.tsv`,
`counts` = `l1e_fc_counts.tsv`, `identity` = `l1e_fc_identity.tsv`, `checks` = `checks.txt`.

## 1. Main reading: labels of P1 to P5

Cell: group iso, view `oracle`, rate set lit1-3, horizons pooled, log score (note 2.3).

| Pair | First member, baseline | Label | D [interval] | Γ [interval] | D / Γ [interval] | Margin ±0.10·Γ̂ | within_margin | headroom | n_base | n_units | label_wide |
|---|---|---|---|---|---|---|---|---|---|---|---|
| P1 | F-O-L1, default | **worse** | -0.0386 [-0.0750, -0.00734] | 1.12 [0.837, 1.74] | -0.0344 [-0.0912, -0.00654] | ±0.112 | TRUE | TRUE | 23 | 1560 | worse |
| P2 | F-O-L1b, default | **no change** | -0.00209 [-0.00547, 0] | 1.12 [0.837, 1.74] | -0.00186 [-0.00656, 0] | ±0.112 | TRUE | TRUE | 23 | 1560 | neither |
| P3 | F-B7b, default | **no change** | 0.0147 [-0.00463, 0.0550] | 1.12 [0.837, 1.88] | 0.0131 [-0.00265, 0.0490] | ±0.112 | TRUE | TRUE | 23 | 1560 | neither |
| P4 | F-O-L1+B7b, F-B7b | **worse** | -0.166 [-0.193, -0.0543] | 1.10 [0.905, 1.68] | -0.150 [-0.210, -0.0375] | ±0.110 | FALSE | TRUE | 23 | 1560 | worse |
| P5 | F-O-L1b+B7b, F-B7b | **no change** | -0.00398 [-0.0138, 0] | 1.10 [0.905, 1.68] | -0.00360 [-0.0138, 0] | ±0.110 | TRUE | TRUE | 23 | 1560 | neither |

Source: `labels`, key (pair, iso, oracle, lit1-3, all, all); columns label, D, D_low, D_high, gamma, gamma_low,
gamma_high, ratio (= D / Γ), ratio_low, ratio_high, within_margin, headroom, n_base, n_units, label_wide. Margin: `floor`
column margin (P1, P2: 0.112284415361; P4, P5: 0.110351626345); P3 has no floor row, its margin is 0.10 × its Γ̂
1.12284415361 from `labels`. All five rows have `issued` TRUE and `D_interval_degenerate` FALSE.

Reading. The interval of Γ lies above 0 in all five cells, so every pair has headroom. P1 and P4 are `worse`: D's
interval lies below 0. For P1 the whole interval also lies inside ±0.10·Γ̂ (`within_margin` TRUE): the loss is certain
by the rule but smaller than the margin. For P4 it is not (`within_margin` FALSE). P2 and P5 are `no change`; the upper
end of D's interval is exactly 0, so the label is not `worse` by the rule ("below 0" asks upper end < 0). P3 (the
start alone) is `no change`.

## 2. Noise floors (note 4.3)

| Pair | D0 source | D0 [interval] | n_base0 (scope used) | n_ds0 | n_units0 | share q identical | share \|d\| ≤ 1e-9 | A0 | Margin | Verdict |
|---|---|---|---|---|---|---|---|---|---|---|
| P1 | pooled (cell has 3 base landscapes) | 0 [0, 0] | 9 | 40 | 120 | 1 | 1 | 0 | 0.112 | pass |
| P2 | cell | 0 [0, 0] | 13 | 520 | 1560 | 1 | 1 | 0 | 0.112 | pass |
| P4 | pooled (cell has 3 base landscapes) | 0 [0, 0] | 9 | 40 | 120 | 1 | 1 | 0 | 0.110 | pass |
| P5 | cell | 0 [0, 0] | 13 | 520 | 1560 | 1 | 1 | 0 | 0.110 | pass |

Source: `floor`, key (pair, scope); P1 and P4 from scope `pooled` (scope `cell` has n_base0 3 and D0 NA), P2 and P5
from scope `cell`. n_ds0, n_units0, the shares and A0 are of the pair's whole noise-floor set (equal in both scopes).
Verdicts also in `outcome` (floor_P1, floor_P2, floor_P4, floor_P5) and `labels` column D0_source.

Reading. On every data set where the option did not act, the stage F forecast equals the baseline's forecast bit for
bit (share of units with q identical = 1, A0 = 0). All four floors pass, so the five main labels are issued
(`outcome` column issued TRUE; `checks`: "floors (main reading): P1=pass P2=pass P4=pass P5=pass; labels issued: TRUE").
The column D0_inside_0p01 applies only to a floor `not judged`; none is.

## 3. Outcome row (amendment 6.2, note 8.2)

| reading | issued | outcome | outcome_text | variants | also_worse | seed_reading | rmse_cost |
|---|---|---|---|---|---|---|---|
| main | TRUE | 2 | none better, one worse: forecast no-harm is recommended as criterion (vi); Tao decides | P1,P4 | P1,P4 | confirmed (item N) | from stage 1, not computed in stage F |

Source: `outcome`, row reading = main, copied as stated. Labels in the same row: label_P1 worse, label_P2 no change,
label_P3 no change, label_P4 worse, label_P5 no change.

Reading. No main pair is `better` and two are `worse` (P1, P4), so outcome row 2 of 6.2 holds. `also_worse` names the
same two pairs. The seed question reads `confirmed (item N)`. Outcome 2 hands the no-harm question to the gate; this
report recommends nothing.

## 4. Where the option acted (not-acted / acted readings, information only)

| Pair | n_ds_acted | n_base_acted | label_acted | D, `acted = yes` [interval] (n_base, n_units) | `acted = no` cell: label, D [interval] (n_base, n_units) | counts: n_acted / n_not_acted |
|---|---|---|---|---|---|---|
| P1 | 516 | 23 | worse | -0.0389 [-0.0984, -0.0139] (23, 1548) | not evaluable (3, 12) | 529 / 6 |
| P2 | 426 | 21 | no change | -0.00293 [-0.0270, 0.000311] (21, 1278) | no change, 0 [0, 0] (13, 282) | 436 / 99 |
| P4 | 516 | 23 | worse | -0.166 [-0.193, -0.0543] (23, 1548) | not evaluable (3, 12) | 529 / 6 |
| P5 | 426 | 21 | **worse** | -0.00892 [-0.0186, -0.000287] (21, 1278) | no change, 0 [0, 0] (13, 282) | 436 / 99 |

Source: `labels`, key (pair, iso, oracle, lit1-3, all, all) for n_ds_acted, n_base_acted, label_acted; key (pair, iso,
oracle, lit1-3, acted, yes|no) for the stratum rows; `counts`, key (iso, oracle, lit1|lit2|lit3, pair, all,
n_acted|n_not_acted), summed over the three rate levels. The two counts differ by definition: `labels` counts acted data
sets with at least one unit in the evaluable set E; `counts` counts all kept data sets (see section 9, recomputation).

Reading. P5 is `no change` in the main cell but `worse` where the option acted; that cell's loss lies inside the margin
(`within_margin` TRUE in `labels`, key (P5, iso, oracle, lit1-3, acted, yes)). This is limit 5 of the note: the
not-acted data sets (D = 0 by construction) pull the main D toward 0. P2 stays `no change` where it acted.
`D_interval_degenerate` is FALSE for all four main cells.

## 5. Beside: horizons, generators, other groups and views (information only)

### 5.1 Horizons, main view (iso, oracle, lit1-3)

| Pair | 11 days | 26 days | 70 days |
|---|---|---|---|
| P1 | worse, -0.0162 [-0.0228, -0.00341] | worse, -0.0370 [-0.0645, -0.0139] | worse, -0.0652 [-0.126, -0.00860] |
| P2 | no change, -0.000311 [-0.00523, 0.00257] | no change, -0.00231 [-0.00690, 0] | no change, -0.00349 [-0.0117, 0] |
| P3 | no change, 0.00568 [-0.000131, 0.0193] | no change, 0.0183 [-0.000756, 0.0352] | no change, 0.000741 [-0.0147, 0.0332] |
| P4 | worse, -0.0432 [-0.0480, -0.0223] | worse, -0.107 [-0.169, -0.0590] | worse, -0.223 [-0.364, -0.0596] |
| P5 | no change, 0 [-0.00126, 0.00231] | no change, -0.00233 [-0.0168, 0.00223] | no change, -0.00270 [-0.0173, 0.000403] |
| Γ̂ (P1-P3; P4, P5) | 0.435; 0.442 | 0.951; 0.885 | 1.98; 1.92 |

Source: `labels`, key (pair, iso, oracle, lit1-3, horizon, 11|26|70): label, D, D_low, D_high, gamma. Each cell has 23
base landscapes and 520 units. Figure 1 shows these cells and the iso r1 cells.

Reading. The labels of every horizon equal the pooled labels. The size of the P1 and P4 losses grows with the horizon,
as Γ̂ does.

### 5.2 Generator stratum, main view

| Pair | abm_alfak (7 base landscapes) | abm_karst (23 base landscapes) |
|---|---|---|
| P1 | no change, 0.00265 [-0.0211, 0.0951] | worse, -0.0423 [-0.0984, -0.0301] |
| P2 | no change, 0.0321 [-0.00540, 0.0859] | worse, -0.00254 [-0.0125, -0.000839] |
| P3 | no change, 0.0527 [-0.00193, 0.129] | no change, 0.00916 [-0.0340, 0.0387] |
| P4 | no change, -0.0255 [-0.0774, 0.00349] | worse, -0.175 [-0.290, -0.0457] |
| P5 | no change, 0.00182 [-0.0708, 0.00676] | no change, -0.00830 [-0.0138, 0] |

Source: `labels`, key (pair, iso, oracle, lit1-3, generator, abm_alfak|abm_karst): label, D, D_low, D_high, n_base.

Reading. P1, P2 and P4 are `worse` in the abm_karst stratum; no pair is `worse` in abm_alfak, which has 7 base
landscapes (limit 9: coarse). Where
the engine is not the generator, Γ is a ceiling in name only (limit 3).

### 5.3 Other groups and views, horizons pooled

| Pair | iso, r1 (both) | chr, lit1-3 | chr, r1 | ctx, lit1-3 | ctx, r1 |
|---|---|---|---|---|---|
| P1 | worse, -0.0241 [-0.0838, -0.00268] | worse, -0.0171 [-0.126, -0.00336] | unclear, -0.143 [-0.631, 0.0186] | worse, -0.0537 [-0.0859, -0.0133] | unclear, -0.0219 [-0.273, 0.000544] |
| P2 | no change, 0 [-4.21e-05, 0.000191] | worse, -0.0768 [-0.315, -0.00923] | worse, -0.505 [-0.683, -0.0163] | worse, -0.117 [-0.246, -0.0256] | unclear, -0.369 [-0.967, 0] |
| P3 | no change, 0.00155 [-0.0120, 0.0380] | no change, 2.97e-05 [-0.0114, 0.0426] | unclear, -0.0975 [-0.251, 0.0577] | no change, -0.000656 [-0.0142, 0.0235] | no change, 0.0608 [-0.101, 0.101] |
| P4 | worse, -0.0180 [-0.143, -0.00439] | worse, -0.0875 [-0.177, -0.0434] | worse, -0.211 [-0.518, -0.135] | worse, -0.134 [-0.361, -0.0162] | worse, -0.198 [-0.408, -0.0546] |
| P5 | no change, 0 [-5.04e-05, 3.77e-06] | worse, -0.324 [-0.743, -0.0287] | worse, -0.607 [-1.25, -0.0882] | worse, -0.290 [-0.539, -0.0255] | unclear, -0.498 [-1.50, 0] |

Source: `labels`, key (pair, group, oracle|both, lit1-3|r1, all, all): label, D, D_low, D_high. Every cell has headroom
(Γ's interval above 0). Base landscapes: iso r1 30; chr lit1-3 21, chr r1 15; ctx lit1-3 22, ctx r1 15 (column n_base).

Reading. No cell of P1, P2, P4 or P5 is `better` in any group or view. In chr and ctx, P2 and P5 are `worse` at
lit1-3, where they are `no change` in iso. These are beside cells; they do not change the outcome row.

## 6. Side pairs P6, P7 (O-L1c, iso only, beside)

| Pair | Cell | Label | D [interval] | Γ̂ |
|---|---|---|---|---|
| P6 (F-O-L1c, default) | iso, oracle, lit1-3, all | no change | 0 [-0.00453, 0.00273] | 1.12 |
| P7 (F-O-L1c+B7b, F-B7b) | iso, oracle, lit1-3, all | no change | -0.00252 [-0.00925, 0.00161] | 1.10 |
| P6 | iso, both, r1, all | no change | 0 [0, 0] | 0.829 |
| P7 | iso, both, r1, all | no change | 0 [0, 0] | 0.788 |
| P7 | iso, oracle, lit2, all | worse (within_margin TRUE) | -0.00925 [-0.0264, -0.00337] | 1.13 |

Source: `labels`, key (pair, iso, view, rate set, all, all). O-L1c groups in the main view: A 226, B 76, C 233 data sets
(`counts`, key (iso, oracle, lit1|lit2|lit3, P6, all, ol1c_A|ol1c_B|ol1c_C), summed).

Reading. P6 and P7 reuse another member's forecast in groups A and B (limit 12); only group C carries an O-L1c
forecast of its own. In the main view both are `no change`.

## 7. References and alfak beside

### 7.1 Default against the references and against alfak (main view)

| Pair (first, baseline) | Label | D [interval] | Γ [interval] | D / Γ [interval] | n_base | n_units |
|---|---|---|---|---|---|---|
| R-N (default, N) | unclear | 0.0510 [-0.295, 0.188] | 1.22 [1.04, 1.42] | | 23 | 1560 |
| R-NC (default, NC) | better | 0.341 [0.0999, 0.443] | 1.42 [1.15, 1.59] | | 23 | 1560 |
| A1 (default, A-dev) | better | 1.53 [1.19, 2.46] | 2.88 [2.58, 3.31] | 0.531 [0.398, 0.882] | 23 | 1470 |
| A2 (default, A-main) | better | 1.30 [1.09, 2.93] | 3.34 [2.35, 3.85] | 0.389 [0.350, 0.822] | 22 | 1134 |

Source: `labels`, key (pair, iso, oracle, lit1-3, all, all). Across the other groups and views (same file, stratum
all): A1 and A2 are `better` in all six (group, view) cells; R-NC is `better` in all six; R-N is `unclear` in iso
(both views), chr r1 and ctx r1, and `worse` in chr lit1-3 (-0.482 [-0.639, -0.177]) and ctx lit1-3 (-0.360 [-0.582,
-0.146]).

Reading. In the main view the default forecast scores better than both alfak builds and better than "no change"; its
difference from the neutral reference is `unclear`. A1 and A2 use fewer units because alfak fits failed on some data
sets (`counts`, iso oracle: A-dev 123 and A-main 465 units with outcome "fit failed", summed over lit1 to lit3).

### 7.2 Position between the references (note 7.3)

Common unit set C of the cell iso, oracle, lit1-3, horizons pooled: 1134 units, 22 base landscapes. G_T = 1.38
[1.07, 1.63] nat.

| Member | pos [interval], lit1-3 (view oracle) | pos [interval], r1 (view both; 600 units, 27 base landscapes) |
|---|---|---|
| default | 0.145 [-0.0578, 0.239] | 0.102 [-0.0387, 0.179] |
| F-B7b | 0.177 [-0.142, 0.267] | 0.0820 [0.00845, 0.226] |
| F-O-L1 | 0.0717 [-0.108, 0.152] | 0.0246 [-0.142, 0.120] |
| F-O-L1+B7b | 0.0693 [-0.105, 0.159] | 0.0631 [-0.149, 0.176] |
| F-O-L1b | 0.134 [-0.0551, 0.227] | 0.0832 [-0.0411, 0.179] |
| F-O-L1b+B7b | 0.138 [-0.118, 0.274] | 0.118 [0.0496, 0.216] |
| A-dev | -1.15 [-2.02, -0.573] | -1.04 [-1.94, -0.0832] |
| A-main | -1.28 [-2.27, -0.645] | -1.14 [-2.97, -0.0683] |
| NC | -0.0363 [-0.122, 0.0161] | -0.276 [-0.529, -0.0269] |
| N, T | 0, 1 (by definition) | 0, 1 |

Source: `position`, key (iso, oracle|both, lit1-3|r1, all, all, member, log_score): pos, pos_low, pos_high, n_units,
n_base; G_T from member T, columns G, G_low, G_high. Figure 2 shows all horizons.

Reading. pos = 0 is the neutral reference, 1 the true-landscape reference. Every KARST forecast lies close to the
neutral reference, with intervals that reach below 0 in the main view; both alfak builds lie below the neutral
reference. pos is a position on a common unit set, not a paired label.

### 7.3 Fig. 2d (note 7.4)

ρ per member, iso, oracle, lit1-3 (units: KARST members 520 per horizon, A-dev 490, A-main 378, N and T 534):

| Member | 11 days | 26 days | 70 days |
|---|---|---|---|
| default | 0.924 | 0.873 | 0.827 |
| F-B7b | 0.946 | 0.874 | 0.841 |
| F-O-L1 | 0.931 | 0.867 | 0.791 |
| F-O-L1+B7b | 0.945 | 0.860 | 0.764 |
| F-O-L1b | 0.926 | 0.873 | 0.826 |
| F-O-L1b+B7b | 0.948 | 0.877 | 0.838 |
| F-O-L1c | 0.929 | 0.875 | 0.826 |
| F-O-L1c+B7b | 0.947 | 0.875 | 0.833 |
| A-dev | 0.560 | 0.457 | 0.479 |
| A-main | 0.391 | 0.345 | 0.440 |
| N | 0.305 | 0.214 | 0.212 |
| T | 0.970 | 0.974 | 0.927 |

Paired, mean over horizons of ρ_first − ρ_baseline [interval]: P1 -0.0116 [-0.0304, 0.00549]; P2 0.000498 [-0.00451,
0.00664]; P3 0.0124 [-0.0123, 0.0361]; P4 -0.0305 [-0.0637, 0.00465]; P5 0.00102 [-0.0109, 0.0190]; P6 0.00240
[-0.00253, 0.00868]; P7 -0.00185 [-0.00523, 0.00170]; A1 0.377 [0.275, 0.483]; A2 0.464 [0.309, 0.633]; R-N 0.657
[0.510, 0.899]; R-NC 0.875 [0.817, 0.917].

Source: `fig2d`, member rows key (member, iso, oracle, lit1-3, horizon): rho, n_units; pair rows key (pair, iso, oracle,
lit1-3, horizon all): diff, ci_low, ci_high. All status ok. Figure 3 shows iso lit1-3 and r1.

Reading. The note gives Fig. 2d no label rule; the rows are information. Every paired interval of P1 to P7 contains 0.

## 8. Figures

All in `report/OL1e_fc_fig/` (PDF, PNG, and `<name>_data.tsv` with the plotted rows; hashes in `sha256.txt`). Made by
`R/kn_l1e_fc_fig.R` from the mirrored tables only. All methods in one panel; panels by horizon (pooled, 11, 26, 70 days)
and rate set (lit1-3 in view `oracle`, r1 in view `both`), group iso.

| File | Content |
|---|---|
| `fig1_pairs_D_iso` | D with interval for P1 to P7, the ±0.10·Γ̂ band of each cell and its label. x axis shared within a column |
| `fig2_position_iso` | pos with interval for the 11 members of 7.2. Axis cut at -4: six alfak intervals reach further (full values in the data file) |
| `fig3_fig2d_iso` | ρ of Fig. 2d per member and horizon (point estimates; the table gives no interval per member) |

## 9. Procedure facts

| Item | Fact | Source |
|---|---|---|
| Data sets | planned 2,340, kept 2,222 (default fit record ok); main cell kept 535 of 540 | `checks`; `cells`, key (P1, iso, oracle, lit1-3, all, all, log_score), n_ds_planned, n_ds_kept |
| Main-cell units | 1,620 planned, 1,560 evaluable for first member, baseline and T; 42 lost for several members | same row: n_units_planned, n_units, n_lost_several |
| Identity (a) | 0 failures; every baseline is package E's `K0` (n_default_F 0) | `counts`, status_class n_fail_a, n_default_F, summed |
| Identity (b), (c) | (b) 17,073 pairs asked, 0 failed (main reading 0); (c) 11,864 pairs asked, 0 failed | `checks` |
| Item R | 24 reproductions, all identical, node of each run recorded | `checks`; `identity`, item R (24 rows, pass TRUE) |
| Item D | 27 pairs compared, 27 equal | `checks`; `identity`, item D |
| Item N | 1,140 noise-floor pairs with maps, 0 above 1e-12 or with a differing frame hash; largest relative map difference 2.20e-16 (P1, P2), 1.96e-16 (P4), 2.14e-16 (P5); reading `confirmed (item N)` | `checks`; `identity`, item N, key P1, P2, P4, P5 (compared 44, 526, 44, 526) |
| Item S | run under the parameter set "option A, Tao 2026-12-17, ledger 517": K0, A-dev, A-main, N, T each 6,666 compared, 6,666 equal, 0 not compared; 194 `win_wasserstein` tie rows, 2 of which would have differed without the tie rule; 33,330 `ratio_consistency` rows judged | `checks`; `identity`, item S |
| Library fix | first label `l1e_fc_20261217`: item R found the build id of the alfakR library different from package E's (the image's older build had loaded); Tao's approved step: the library fixed to package E's `lib_alfak_dev_f93b2d2`, new label `l1e_fc_20261217b`, item R rerun with it: 24 of 24 identical; the identity rule unchanged | `log/MAIN.md` 2026-12-17 19:36:51, 19:45:52, 20:23:25 |
| Cells file | first table job refused (86,658 units had no consequence-4 cell: wrong cells file given); rerun with the cells file package E's map step used, sha256 cc84881a96a2258c1e7cf07b865ba5b0b3cd194c2b21b937bd51c259a5e19d6d (named in `checks` line 1) | `log/MAIN.md` 2026-12-17 22:05:52, 22:59:32; `checks` |
| Cells table | 7,945 rows, 11 pairs, 5,710 with status ok | `checks` |
| Compute | item R (label b) 3,184 CPU-s; forecast arrays 25461700, 25463919, 25464379: 11,650 tasks, all COMPLETED, 0 failed, 438.5 CPU-h (estimate 430, stop 645); unit array 25473457: 2,340 tasks, 11.1 CPU-h | `log/MAIN.md` 2026-12-17 20:23:25, 21:49:32, 22:59:32 (not in a mirrored table) |
| Recomputation | independent, PASS: 584 values (labels 130, floor 88, outcome 28, cells 338), 0 outside 1e-9 · max(1, \|value\|); every label, flag, verdict and count identical | `log/L1E_FC_recompute.md` |

Note on item S: the note (3.7) asked for equality within 1e-12; Tao's ruling of 2026-12-17 (option A, ledger 517)
replaced that parameter set before the run. The largest absolute differences in `identity` item S are 5.78e-08 to
1.05e-07; they pass under option A.

## 10. Limits

Section 8.3 of the note, in full:

1. O-L1 and O-L1b choose the widened states with the truth. Their forecasts show what a residual prior could do, not
   what a usable prior does.
2. Oracle arm only (fit β = forecast β = the generating level). Nothing is learnt about β = 5e-5.
3. The engine is one engine, alfak-dev's `predict_evo`. Where it is not the population's generator the true-landscape
   reference is a ceiling in name only (E1 3); `no headroom` can come from this alone.
4. A forecast reads `map$k`, `map$mean` and the parent. A prior that changes values off the map (outside R_d), or only
   the uncertainty, cannot show. Cells of the parent off the map are dropped (`start_share`).
5. D of the main reading includes the data sets where the oracle did not act; their difference is about 0 by
   construction and pulls D toward `no change`. The stratum `acted = yes` stands beside.
6. `better` and `worse` do not ask for a smallest size; `within_margin` shows it. The margin 0.10 is a judgement.
7. Complete cases: units lost to recorded outcomes or to an invalid truth are counted, not imputed. "Missing as no
   change" (E1 6, beside) is not computed in stage F.
8. Development data reused; intervals descriptive; many cells, no correction for multiplicity.
9. The median over base landscapes of per-base means: iso has 23 base landscapes at lit1-3 and 30 at r1, so intervals
   are coarse and a horizon or generator stratum can fall below 6.
10. The noise floor is measured where the oracle did not act. For the other data sets it is assumed the same, because
    the map is made by the same code. This limit holds only while item N finds 0 pairs above 1e-12; if it finds any,
    the floor of the acting data sets is not covered and the gate note says so. (Item N found 0.)
11. For P4, P5, P7 the baseline `F-B7b` already uses the true start; Γ is the gap that is left after it.
12. P6, P7 are logical variants: in group A and B they reuse another member's forecast (group B: d = 0 exactly).
13. q is the mean of 5 replicates; the log score is of that mean, with ε = 0.01.

Further limits of this report:

- **Reuse of development data.** The data sets are the development rows of stage 1, already used to build and judge the
  L1 variants. Stage F is a further look at the same data, not a confirmation.
- **The recomputation's three count definitions.** The recomputation's estimates existed before it read the mirror and
  none differed. Three counts (n_ds0 and n_units0 of the floor file, and n_ds_acted / n_base_acted) were defined
  differently in its first run (per scope; over all kept data sets: 529 / 436 against 516 / 426) and were aligned to the
  note's wording after it saw the mirror (`log/L1E_FC_recompute.md`). Those counts are therefore not independent checks.
- The compute figures of section 9 come from `log/MAIN.md`, not from a mirrored table.
- The figures show group iso only; chr and ctx are in the tables of section 5.3 and 7.1.
