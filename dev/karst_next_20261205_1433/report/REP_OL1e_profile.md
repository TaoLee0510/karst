# REP_OL1e_profile: the stage 1 large-step profile (PLAN_OL1e step 1.12)

Agent OL1E_1_12 (claude-opus-5-5), 2026-12-17. Run label `l1e_20261217b`, groups iso, chr, ctx. Rules: `design/D1e_PROFILE.md`
(sha256 018c1952..., checked; rule version `D1e 7.1-7.6 rev 1` in every label row). Simulated data only.

## 0. Sources and how to find a number

| Item | File (relative to the study folder) | Check |
|---|---|---|
| Profile cells | `results_hpc/l1e/l1e_20261217b/<group>/l1e_profile_cells.tsv.gz` | sha256 of the .gz and of its content match `mirror.sha256` (all six .gz files) |
| Pair cells | `results_hpc/l1e/l1e_20261217b/<group>/l1e_pair_cells.tsv.gz` | same |
| Labels, headroom, scales, per data set, selection, checks | `results_hpc/l1e/l1e_20261217b/<group>/l1e_*.tsv`, `checks.txt` | `shasum -c mirror.sha256`: OK for every plain file |
| Figures | `report/OL1e_fig/l1e_<group>_R_by_<info,type>.{pdf,png}` and `_data.tsv` | `report/OL1e_fig/sha256.txt` |
| Number check | `log/L1e_numbers.md` (verdict PASS) | |

Keys. A profile number has the key `d1|table|l1e|profile|<group>|<arm>|<rate set>|<variant>|<support>|R|<stratum>|<level>`
(column `key` of the profile file; note 5.4). A label row is keyed by (`family`, `group`, `arm`, `rate_set`, `a`, `b`, `edges`, `stratum`,
`level`) in `l1e_labels.tsv`. Each table below names its file and the fixed part of the key; row and column headers give the rest.
Rounding: R to 2 decimals; G, Q, R medians and shares to 3 decimals; scales to 3 significant digits. Intervals are 95% percentile
intervals over whole bases (10,000 resamples). `insufficient (k bases)`: fewer than 10 bases with a value (note 5.1); no median is written.

**Main reading.** Only iso, arm `oracle`, rate set `lit1-3` carries `decides_reading = TRUE` (80 label rows in `results_hpc/l1e/l1e_20261217b/iso/l1e_labels.tsv`;
0 in chr and ctx, `log/L1e_numbers.md` line 15-17). Everything else is beside.

## 1. Primary profile: recovery slope R (support `own`)

Variants default, alfak-dev, alfak-main, O-L1, O-L1b, plain start. Key: `profile|iso|<arm>|<rate set>|<variant>|own|R|<stratum>|<level>`.
The three panels are those of the figures (note 7.5: a single lit level never reaches 10 bases in iso, so rate level is shown as `lit1-3`
against `r1`). O-L1 and O-L1b are not planned in the default arm. chr and ctx are in Appendix A.
Statistic in each cell (as in the figures): the slope R pooled over the large edges of all data sets of a base landscape (weighted by
Δr²), the median over base landscapes, and a 95% interval from resampling whole bases (note 5.1).

#### iso, info (`report/OL1e_fig/l1e_iso_R_by_info_data.tsv`)

| Variant | Level | default arm, lit1-3 | oracle arm, lit1-3 | both arms, r1 |
|---|---|---|---|---|
| default | 0 | 0.06 [-0.03, 0.16] | 0.58 [0.55, 0.65] | 0.34 [0.30, 0.43] |
| default | 1 | 0.10 [-0.00, 0.10] | 0.65 [0.60, 0.76] | 0.47 [0.42, 0.67] |
| default | 2-4 | 0.09 [-0.01, 0.12] | 0.75 [0.64, 0.91] | insufficient (0 bases) |
| default | 5-19 | 0.01 [0.00, 0.08] | 0.65 [0.41, 0.87] | insufficient (0 bases) |
| default | 20+ | insufficient (0 bases) | insufficient (0 bases) | insufficient (0 bases) |
| alfak-dev | 0 | 0.03 [-0.05, 1.17] | 0.09 [0.00, 0.80] | 0.04 [-0.05, 0.10] |
| alfak-dev | 1 | 0.05 [-0.08, 2.62] | 0.13 [-0.06, 1.71] | 0.07 [-4.46, 0.36] |
| alfak-dev | 2-4 | -0.02 [-0.94, 0.16] | -0.01 [-1.26, 0.16] | insufficient (0 bases) |
| alfak-dev | 5-19 | 0.10 [-0.05, 0.42] | 0.01 [-0.34, 0.25] | insufficient (0 bases) |
| alfak-dev | 20+ | insufficient (0 bases) | insufficient (0 bases) | insufficient (0 bases) |
| alfak-main | 0 | 13.65 [0.38, 45.74] | 13.58 [0.36, 44.65] | 1.74 [0.11, 11.29] |
| alfak-main | 1 | -0.10 [-3.83, 0.46] | -0.09 [-3.82, 0.57] | insufficient (6 bases) |
| alfak-main | 2-4 | -0.23 [-5.84, 0.03] | -0.23 [-5.77, 0.04] | insufficient (0 bases) |
| alfak-main | 5-19 | 0.29 [0.02, 1.04] | 0.04 [-0.01, 0.50] | insufficient (0 bases) |
| alfak-main | 20+ | insufficient (0 bases) | insufficient (0 bases) | insufficient (0 bases) |
| O-L1 | 0 | not planned | 0.76 [0.67, 0.86] | 0.51 [0.40, 0.71] |
| O-L1 | 1 | not planned | 0.51 [0.42, 0.59] | 0.19 [0.15, 0.27] |
| O-L1 | 2-4 | not planned | 0.52 [0.38, 0.69] | insufficient (0 bases) |
| O-L1 | 5-19 | not planned | 0.50 [0.30, 0.61] | insufficient (0 bases) |
| O-L1 | 20+ | not planned | insufficient (0 bases) | insufficient (0 bases) |
| O-L1b | 0 | not planned | 0.68 [0.59, 0.84] | 0.48 [0.34, 0.94] |
| O-L1b | 1 | not planned | 1.06 [0.92, 1.37] | 1.12 [0.61, 1.22] |
| O-L1b | 2-4 | not planned | 1.25 [0.81, 1.74] | insufficient (0 bases) |
| O-L1b | 5-19 | not planned | 0.85 [0.50, 1.62] | insufficient (0 bases) |
| O-L1b | 20+ | not planned | insufficient (0 bases) | insufficient (0 bases) |

Reading: in the oracle arm KARST default recovers 0.58 to 0.75 of a large step at classes 0 to 5-19; in the default arm (β = 5e-5) it
recovers 0.01 to 0.10. In this info table alfak-dev stays near 0 (-0.02 to 0.13 in the lit1-3 panels); by type it does not (next table). alfak-main has slopes far above 1 at class 0 (13.58 oracle) with very wide intervals.
O-L1b is at or above 1 at classes 1 and 2-4 (oracle 1.06, 1.25). Class 20+ is `insufficient` (0 bases) for every variant and panel.

#### iso, type (`report/OL1e_fig/l1e_iso_R_by_type_data.tsv`)

| Variant | Level | default arm, lit1-3 | oracle arm, lit1-3 | both arms, r1 |
|---|---|---|---|---|
| default | T1 | 0.09 [0.00, 0.18] | 0.72 [0.63, 0.83] | 0.42 [0.31, 0.59] |
| default | T2 | 0.06 [-0.01, 0.12] | 0.67 [0.53, 0.78] | insufficient (9 bases) |
| default | T3 | 0.04 [-0.04, 0.12] | 0.56 [0.37, 0.62] | insufficient (2 bases) |
| default | T4 | -0.00 [-0.02, 0.01] | -0.01 [-0.07, 0.01] | 0.00 [-0.02, 0.08] |
| default | T5 | 0.04 [-0.11, 0.13] | 0.69 [0.58, 0.94] | 0.47 [0.33, 0.55] |
| alfak-dev | T1 | 0.13 [-0.01, 0.36] | 0.13 [0.01, 0.48] | -0.68 [-2.11, 0.17] |
| alfak-dev | T2 | -0.01 [-0.16, 0.06] | 0.01 [-0.15, 0.14] | insufficient (7 bases) |
| alfak-dev | T3 | -0.01 [-0.12, 0.47] | -0.01 [-0.27, 0.47] | insufficient (2 bases) |
| alfak-dev | T4 | 0.38 [-0.02, 1.35] | 0.72 [-0.00, 2.06] | 0.43 [0.08, 2.78] |
| alfak-dev | T5 | 0.30 [-0.05, 7.01] | 0.46 [-0.36, 3.36] | 0.04 [-0.12, 0.18] |
| alfak-main | T1 | 7.72 [0.07, 23.80] | 8.18 [0.20, 23.69] | 95.85 [11.70, 176.30] |
| alfak-main | T2 | 0.35 [0.10, 5.40] | 0.41 [0.09, 5.26] | insufficient (6 bases) |
| alfak-main | T3 | 0.08 [0.02, 3.63] | 0.08 [0.03, 8.83] | insufficient (1 bases) |
| alfak-main | T4 | 1.21 [-0.08, 15.17] | 0.82 [-0.08, 14.56] | 0.07 [-5.34, 41.46] |
| alfak-main | T5 | 28.45 [2.61, 49.17] | 28.84 [1.89, 49.15] | 0.42 [0.10, 22.98] |
| O-L1 | T1 | not planned | 0.80 [0.64, 0.92] | 0.80 [0.72, 0.87] |
| O-L1 | T2 | not planned | 0.92 [0.77, 0.99] | insufficient (9 bases) |
| O-L1 | T3 | not planned | 0.70 [0.42, 0.77] | insufficient (2 bases) |
| O-L1 | T4 | not planned | -0.02 [-0.09, 0.07] | 0.01 [-0.06, 0.19] |
| O-L1 | T5 | not planned | 0.77 [0.63, 1.06] | 0.53 [0.40, 0.65] |
| O-L1b | T1 | not planned | 1.35 [1.12, 1.58] | 1.18 [1.13, 1.78] |
| O-L1b | T2 | not planned | 0.95 [0.72, 1.18] | insufficient (9 bases) |
| O-L1b | T3 | not planned | 0.38 [0.20, 0.58] | insufficient (2 bases) |
| O-L1b | T4 | not planned | -0.00 [-0.05, 0.06] | 0.00 [-0.03, 0.19] |
| O-L1b | T5 | not planned | 0.53 [0.43, 0.59] | 0.40 [0.31, 0.48] |

Reading: T4 (odd end unobserved) is the one type where KARST default, O-L1 and O-L1b all recover nothing (oracle: -0.01, -0.02, -0.00).
O-L1b is above 1 at T1 (1.35) and below default at T3 and T5. alfak-dev is not near 0 here: 0.72 at T4 and 0.46 at T5 (oracle lit1-3;
rows `alfak-dev | T4` and `alfak-dev | T5` of `l1e_iso_R_by_type_data.tsv`, keys `profile|iso|oracle|lit1-3|alfak-dev|own|R|type|T4` and `...|type|T5`). In `both r1`, T2 and T3 are `insufficient` for the KARST variants (9 and 2 bases).

**The B7b start** (`results_hpc/l1e/l1e_20261217b/iso/l1e_profile_cells.tsv.gz`, key `profile|iso|<arm>|<rate set>|<variant>|own|R|<stratum>|<level>`):

| Variant | Level | oracle arm, lit1-3 | both arms, r1 |
|---|---|---|---|
| B7b | info 0 | 0.61 [0.52, 0.67] | 0.44 [0.35, 0.53] |
| B7b | info 1 | 0.71 [0.56, 0.80] | 0.55 [0.39, 0.60] |
| B7b | info 2-4 | 0.79 [0.65, 0.96] | insufficient (0 bases) |
| B7b | info 5-19 | 0.74 [0.48, 0.93] | insufficient (0 bases) |
| B7b | info 20+ | insufficient (0 bases) | insufficient (0 bases) |
| O-L1+B7b | info 0 | 0.67 [0.50, 0.81] | 0.55 [0.43, 0.67] |
| O-L1+B7b | info 1 | 0.47 [0.39, 0.64] | 0.36 [0.24, 0.71] |
| O-L1+B7b | info 2-4 | 0.60 [0.40, 0.77] | insufficient (0 bases) |
| O-L1+B7b | info 5-19 | 0.51 [0.40, 0.64] | insufficient (0 bases) |
| O-L1+B7b | info 20+ | insufficient (0 bases) | insufficient (0 bases) |
| O-L1b+B7b | info 0 | 0.61 [0.45, 0.76] | 0.46 [0.38, 0.76] |
| O-L1b+B7b | info 1 | 0.96 [0.80, 1.29] | 0.90 [0.58, 1.21] |
| O-L1b+B7b | info 2-4 | 1.20 [0.77, 1.55] | insufficient (0 bases) |
| O-L1b+B7b | info 5-19 | 0.84 [0.43, 1.44] | insufficient (0 bases) |
| O-L1b+B7b | info 20+ | insufficient (0 bases) | insufficient (0 bases) |
| B7b | type T1 | 0.77 [0.64, 0.88] | 0.72 [0.54, 0.77] |
| B7b | type T2 | 0.73 [0.58, 0.83] | insufficient (9 bases) |
| B7b | type T3 | 0.52 [0.36, 0.59] | insufficient (2 bases) |
| B7b | type T4 | -0.03 [-0.07, 0.00] | -0.00 [-0.05, 0.11] |
| B7b | type T5 | 0.66 [0.45, 0.96] | 0.49 [0.40, 0.64] |
| O-L1+B7b | type T1 | 0.79 [0.63, 0.89] | 0.82 [0.71, 0.96] |
| O-L1+B7b | type T2 | 0.91 [0.72, 1.04] | insufficient (9 bases) |
| O-L1+B7b | type T3 | 0.57 [0.17, 0.73] | insufficient (2 bases) |
| O-L1+B7b | type T4 | -0.04 [-0.10, 0.05] | -0.01 [-0.05, 0.20] |
| O-L1+B7b | type T5 | 0.72 [0.53, 1.04] | 0.52 [0.44, 0.66] |
| O-L1b+B7b | type T1 | 1.28 [0.96, 1.49] | 1.22 [1.04, 1.38] |
| O-L1b+B7b | type T2 | 0.87 [0.69, 1.11] | insufficient (9 bases) |
| O-L1b+B7b | type T3 | 0.32 [0.22, 0.46] | insufficient (2 bases) |
| O-L1b+B7b | type T4 | -0.04 [-0.07, -0.01] | 0.02 [-0.04, 0.25] |
| O-L1b+B7b | type T5 | 0.49 [0.33, 0.57] | 0.42 [0.35, 0.47] |

Reading: the B7b start raises default's slope a little at every info class (oracle: 0.61 to 0.79 against 0.58 to 0.75), not at T3 and T5 (0.52, 0.66 against 0.56, 0.69); O-L1b+B7b follows O-L1b.

**Supports** (iso, oracle, lit1-3; medians of R; same file; key `profile|iso|oracle|lit1-3|<variant>|<support>|R|<stratum>|<level>`; `ins. (k)` = insufficient, k bases):

| Level | default own | default common-dev | default common-main | default scorer | alfak-dev own | alfak-dev common-dev | alfak-main own | alfak-main common-main |
|---|---|---|---|---|---|---|---|---|
| info 0 | 0.58 | 0.58 | 0.56 | 0.58 | 0.09 | 0.09 | 13.58 | 13.58 |
| info 1 | 0.65 | 0.66 | 0.67 | 0.65 | 0.13 | 0.13 | -0.09 | -0.09 |
| info 2-4 | 0.75 | 0.75 | 0.71 | 0.75 | -0.01 | -0.01 | -0.23 | -0.23 |
| info 5-19 | 0.65 | 0.65 | 0.65 | 0.65 | 0.01 | 0.01 | 0.04 | 0.04 |
| info 20+ | ins. (0) | ins. (0) | ins. (0) | ins. (0) | ins. (0) | ins. (0) | ins. (0) | ins. (0) |
| type T1 | 0.72 | 0.72 | 0.66 | 0.72 | 0.13 | 0.13 | 8.18 | 8.18 |
| type T2 | 0.67 | 0.67 | 0.71 | 0.67 | 0.01 | 0.01 | 0.41 | 0.41 |
| type T3 | 0.56 | 0.56 | 0.17 | 0.56 | -0.01 | -0.01 | 0.08 | 0.08 |
| type T4 | -0.01 | -0.01 | 0.05 | -0.01 | 0.72 | 0.72 | 0.82 | 0.82 |
| type T5 | 0.69 | 0.74 | 0.56 | 0.69 | 0.46 | 0.48 | 28.84 | 28.84 |

Reading: KARST default changes little between its own and the alfak-dev common support; on the alfak-main common support it changes at
T3 (0.56 own, 0.17 common-main) and T5 (0.69, 0.56). This is the size of the complete-case selection (note 10 item 3).

## 2. C1: KARST default against alfak (main reading)

File `results_hpc/l1e/l1e_20261217b/iso/l1e_labels.tsv`, family C1, arm oracle, rate set lit1-3, edges all, support pair. G = R_default - R_alfak; Q = NE_default / NE_alfak.
Label rule note 7.1 (`ahead`: G interval above 0; `behind`: below 0; else `tie`).

**C1, default against alfak-dev** (a = default, b = alfak-dev)

| Level | G median [95% interval] | Q median | R_a median | R_b median | bases | label | share R>1, a | share R>1, b | low_coverage |
|---|---|---|---|---|---|---|---|---|---|
| info 0 | 0.361 [-0.240, 0.684] | 0.016 | 0.579 | 0.085 | 23 | tie | 0.000 | 0.304 | FALSE |
| info 1 | 0.491 [-0.880, 0.855] | 0.012 | 0.659 | 0.128 | 21 | tie | 0.000 | 0.333 | FALSE |
| info 2-4 | 0.826 [0.636, 1.833] | 0.023 | 0.752 | -0.011 | 19 | ahead | 0.000 | 0.105 | FALSE |
| info 5-19 | 0.650 [0.344, 1.194] | 0.109 | 0.652 | 0.010 | 12 | ahead | 0.083 | 0.083 | FALSE |
| info 20+ | NA | NA | NA | NA | 0 | insufficient | NA | NA | FALSE |
| type T1 | 0.614 [0.158, 0.788] | 0.035 | 0.720 | 0.134 | 21 | ahead | 0.000 | 0.238 | FALSE |
| type T2 | 0.637 [0.303, 0.749] | 0.083 | 0.671 | 0.012 | 17 | ahead | 0.000 | 0.118 | FALSE |
| type T3 | 0.534 [0.190, 0.850] | 0.026 | 0.559 | -0.011 | 20 | ahead | 0.000 | 0.250 | FALSE |
| type T4 | -0.793 [-2.056, -0.021] | 0.034 | -0.009 | 0.716 | 21 | behind | 0.000 | 0.333 | FALSE |
| type T5 | 0.328 [-2.433, 1.348] | 0.014 | 0.737 | 0.484 | 23 | tie | 0.261 | 0.435 | FALSE |

**C1, default against alfak-main** (a = default, b = alfak-main)

| Level | G median [95% interval] | Q median | R_a median | R_b median | bases | label | share R>1, a | share R>1, b | low_coverage |
|---|---|---|---|---|---|---|---|---|---|
| info 0 | -13.002 [-46.298, 0.182] | 0.008 | 0.558 | 13.576 | 22 | tie | 0.000 | 0.636 | TRUE |
| info 1 | 0.937 [-0.089, 4.490] | 0.008 | 0.665 | -0.087 | 20 | tie | 0.000 | 0.300 | FALSE |
| info 2-4 | 1.050 [0.676, 6.526] | 0.014 | 0.710 | -0.227 | 18 | ahead | 0.000 | 0.111 | FALSE |
| info 5-19 | 0.615 [0.135, 0.764] | 0.109 | 0.652 | 0.042 | 12 | ahead | 0.000 | 0.083 | FALSE |
| info 20+ | NA | NA | NA | NA | 0 | insufficient | NA | NA | FALSE |
| type T1 | -7.473 [-22.890, 0.451] | 0.008 | 0.660 | 8.184 | 20 | tie | 0.000 | 0.600 | FALSE |
| type T2 | 0.128 [-4.608, 0.576] | 0.052 | 0.713 | 0.413 | 16 | tie | 0.000 | 0.375 | FALSE |
| type T3 | 0.074 [-0.890, 0.228] | 0.081 | 0.171 | 0.083 | 16 | tie | 0.000 | 0.312 | TRUE |
| type T4 | -0.895 [-14.515, 0.129] | 0.014 | 0.052 | 0.817 | 20 | tie | 0.000 | 0.500 | TRUE |
| type T5 | -28.436 [-48.756, -1.412] | 0.004 | 0.555 | 28.843 | 22 | behind | 0.182 | 0.727 | FALSE |

Reading: default is `ahead` of both alfak versions at 2-4 and 5-19, and of alfak-dev also at T1 to T3; `behind` alfak-dev at T4 and alfak-main at T5. At T5 the alfak-main slope
is 28.843 (share of bases with R above 1: 0.727) and Q is 0.004: the rule labels `behind` because a slope far above 1 counts as more recovery
(the case of note 7.1, OP3). This is read by no rule. `low_coverage` holds for alfak-main at info 0, T3 and T4. alfak-main+rec carries no
label (computed beside, RECORD_SPEC 12).

**C1 on the beside supports** (G medians; `results_hpc/l1e/l1e_20261217b/iso/l1e_pair_cells.tsv.gz`, key `pair|iso|oracle|lit1-3|default|<alfak>|<support>|all|G|<stratum>|<level>`):

| Level | alfak-dev: pair | alfak-dev: scorer | alfak-dev: own | alfak-main: pair | alfak-main: scorer | alfak-main: own |
|---|---|---|---|---|---|---|
| info 0 | 0.36 | 0.36 | 0.36 | -13.00 | -4.55 | -12.99 |
| info 1 | 0.49 | 0.49 | 0.49 | 0.94 | 0.92 | 0.92 |
| info 2-4 | 0.83 | 0.83 | 0.83 | 1.05 | 1.05 | 1.05 |
| info 5-19 | 0.65 | 0.65 | 0.65 | 0.61 | 0.61 | 0.61 |
| info 20+ | ins. (0) | ins. (0) | ins. (0) | ins. (0) | ins. (0) | ins. (0) |
| type T1 | 0.61 | 0.61 | 0.61 | -7.47 | -7.47 | -7.47 |
| type T2 | 0.64 | 0.64 | 0.64 | 0.13 | 0.13 | 0.12 |
| type T3 | 0.53 | 0.53 | 0.53 | 0.07 | 0.47 | 0.33 |
| type T4 | -0.79 | -0.79 | -0.79 | -0.90 | -0.42 | -0.92 |
| type T5 | 0.33 | 0.33 | 0.33 | -28.44 | -15.76 | -28.37 |

Reading: against alfak-dev the three supports agree. Against alfak-main the zero-step support (`scorer`) moves G towards 0 at info 0
(-4.55 against -13.00) and T5 (-15.76 against -28.44). alfak-main's own slope on the zero-step support is lower than on the pair support:
5.14 against 13.58 at info 0 and 16.62 against 28.84 at T5 (column `R_b_median` of `results_hpc/l1e/l1e_20261217b/iso/l1e_pair_cells.tsv.gz`,
keys `pair|iso|oracle|lit1-3|default|alfak-main|scorer|all|G|info|0`, `...|scorer|all|G|type|T5` and the same with `pair` in place of `scorer`).

## 3. C2: suppressed information (main reading, plain start)

File `results_hpc/l1e/l1e_20261217b/iso/l1e_labels.tsv`, family C2, arm oracle, rate set lit1-3, support pair. Labels by note 7.2, tried in order: not released,
insufficient, bottleneck (G < 0.05), suppressed (G >= 0.10, interval above 0, Q <= 1), trade-off (same, Q > 1; sub-label `through the start`
when the B7b row is not insufficient and has Q <= 1), unclear.

**C2, O-L1b against default on rel-O-L1b edges**

| Level | G median [95% interval] | Q median | R_a median | R_b median | bases | label | sub-label | Q median under B7b |
|---|---|---|---|---|---|---|---|---|
| info 0 | 0.473 [0.433, 0.695] | 1.360 | 1.183 | 0.650 | 21 | trade-off | none | 1.531 |
| info 1 | 0.479 [0.351, 0.803] | 1.769 | 1.318 | 0.703 | 21 | trade-off | none | 1.484 |
| info 2-4 | 0.461 [0.177, 0.872] | 2.113 | 1.417 | 0.773 | 18 | trade-off | none | 1.807 |
| info 5-19 | 0.128 [0.071, 0.354] | 0.931 | 0.694 | 0.567 | 10 | suppressed | none | 1.087 |
| info 20+ | NA | NA | NA | NA | 0 | insufficient | none | NA |
| type T1 | 0.583 [0.383, 0.872] | 1.846 | 1.353 | 0.720 | 21 | trade-off | none | 2.026 |
| type T2 | 0.322 [0.144, 0.404] | 0.971 | 0.948 | 0.668 | 18 | suppressed | none | 1.195 |
| type T3 | NA | NA | 0.395 | -0.163 | 9 | insufficient | none | NA |
| type T4 | NA | NA | 0.391 | 0.197 | 7 | insufficient | none | NA |
| type T5 | NA | NA | NA | NA | 0 | not released | none | NA |

**C2, O-L1 against default on rel-O-L1 edges**

| Level | G median [95% interval] | Q median | R_a median | R_b median | bases | label | sub-label | Q median under B7b |
|---|---|---|---|---|---|---|---|---|
| info 0 | 0.252 [0.154, 0.282] | 0.995 | 0.899 | 0.676 | 23 | suppressed | none | 1.067 |
| info 1 | -0.172 [-0.239, -0.128] | 1.738 | 0.528 | 0.703 | 21 | bottleneck | none | 1.847 |
| info 2-4 | -0.178 [-0.243, -0.128] | 1.478 | 0.567 | 0.785 | 17 | bottleneck | none | 1.530 |
| info 5-19 | -0.144 [-0.198, -0.100] | 1.337 | 0.418 | 0.608 | 11 | bottleneck | none | 1.295 |
| info 20+ | NA | NA | NA | NA | 0 | insufficient | none | NA |
| type T1 | 0.056 [0.010, 0.210] | 1.224 | 0.803 | 0.720 | 21 | unclear | none | 1.293 |
| type T2 | 0.178 [0.086, 0.458] | 1.265 | 0.929 | 0.669 | 18 | trade-off | none | 1.328 |
| type T3 | NA | NA | 0.405 | 0.017 | 3 | insufficient | none | NA |
| type T4 | NA | NA | 0.392 | 0.197 | 7 | insufficient | none | NA |
| type T5 | 0.139 [0.018, 0.197] | 1.154 | 0.794 | 0.646 | 20 | trade-off | none | 1.264 |

Reading: O-L1b gives `suppressed` at 5-19 (G 0.128, Q 0.931) and T2 (G 0.322, Q 0.971); `trade-off` at 0, 1, 2-4 and T1; T5 is
`not released`. O-L1 gives `suppressed` at class 0 (G 0.252, Q 0.995), `bottleneck` at 1, 2-4, 5-19 (G below 0), `trade-off` at T2 and T5,
`unclear` at T1. No `trade-off` carries the sub-label `through the start`: the B7b row's Q is above 1 at every such level (1.264 to 2.026).
20+, T3 and T4 are `insufficient` in both families (bases: 0, 9 or 3, 7).

## 4. C3: the B7b start (main reading)

Same file, family C3, arm oracle, rate set lit1-3. C1 with B7b in place of default; C2 with the `+B7b` variants against B7b. No sub-label (note 7.3).

**C3-C1, B7b against alfak-dev**

| Level | G median [95% interval] | Q median | R_a median | R_b median | bases | label | share R>1, a | share R>1, b | low_coverage |
|---|---|---|---|---|---|---|---|---|---|
| info 0 | 0.313 [-0.220, 0.592] | 0.017 | 0.606 | 0.085 | 23 | tie | 0.000 | 0.304 | FALSE |
| info 1 | 0.477 [-0.727, 0.862] | 0.013 | 0.714 | 0.128 | 21 | tie | 0.095 | 0.333 | FALSE |
| info 2-4 | 0.903 [0.564, 1.758] | 0.023 | 0.791 | -0.011 | 19 | ahead | 0.158 | 0.105 | FALSE |
| info 5-19 | 0.695 [0.539, 1.213] | 0.107 | 0.737 | 0.010 | 12 | ahead | 0.167 | 0.083 | FALSE |
| info 20+ | NA | NA | NA | NA | 0 | insufficient | NA | NA | FALSE |
| type T1 | 0.617 [0.129, 0.764] | 0.035 | 0.771 | 0.134 | 21 | ahead | 0.143 | 0.238 | FALSE |
| type T2 | 0.673 [0.423, 0.882] | 0.077 | 0.755 | 0.012 | 17 | ahead | 0.118 | 0.118 | FALSE |
| type T3 | 0.455 [0.175, 0.812] | 0.026 | 0.514 | -0.011 | 20 | ahead | 0.000 | 0.250 | FALSE |
| type T4 | -0.799 [-2.073, -0.023] | 0.036 | -0.035 | 0.716 | 21 | behind | 0.000 | 0.333 | FALSE |
| type T5 | 0.397 [-2.715, 1.316] | 0.014 | 0.664 | 0.484 | 23 | tie | 0.261 | 0.435 | FALSE |

**C3-C1, B7b against alfak-main**

| Level | G median [95% interval] | Q median | R_a median | R_b median | bases | label | share R>1, a | share R>1, b | low_coverage |
|---|---|---|---|---|---|---|---|---|---|
| info 0 | -12.966 [-44.087, 0.022] | 0.008 | 0.576 | 13.576 | 22 | tie | 0.045 | 0.636 | TRUE |
| info 1 | 0.898 [0.093, 4.534] | 0.008 | 0.743 | -0.087 | 20 | ahead | 0.100 | 0.300 | FALSE |
| info 2-4 | 1.055 [0.632, 6.617] | 0.012 | 0.843 | -0.227 | 18 | ahead | 0.222 | 0.111 | FALSE |
| info 5-19 | 0.623 [0.259, 0.887] | 0.121 | 0.772 | 0.042 | 12 | ahead | 0.167 | 0.083 | FALSE |
| info 20+ | NA | NA | NA | NA | 0 | insufficient | NA | NA | FALSE |
| type T1 | -7.376 [-22.786, 0.529] | 0.007 | 0.805 | 8.184 | 20 | tie | 0.200 | 0.600 | FALSE |
| type T2 | 0.445 [-5.136, 0.599] | 0.060 | 0.784 | 0.413 | 16 | tie | 0.125 | 0.375 | FALSE |
| type T3 | -0.044 [-8.645, 0.177] | 0.083 | 0.170 | 0.083 | 16 | tie | 0.000 | 0.312 | TRUE |
| type T4 | -0.910 [-14.535, 0.016] | 0.015 | 0.007 | 0.817 | 20 | tie | 0.000 | 0.500 | TRUE |
| type T5 | -28.405 [-48.720, -1.495] | 0.004 | 0.534 | 28.843 | 22 | behind | 0.227 | 0.727 | FALSE |

**C3-C2, O-L1b+B7b against B7b**

| Level | G median [95% interval] | Q median | R_a median | R_b median | bases | label | share R>1, a | share R>1, b | low_coverage |
|---|---|---|---|---|---|---|---|---|---|
| info 0 | 0.345 [0.266, 0.383] | 1.531 | 1.067 | 0.655 | 21 | trade-off | 0.571 | 0.000 | NA |
| info 1 | 0.396 [0.200, 0.484] | 1.484 | 1.121 | 0.752 | 21 | trade-off | 0.571 | 0.190 | NA |
| info 2-4 | 0.429 [0.127, 0.576] | 1.807 | 1.275 | 0.816 | 18 | trade-off | 0.611 | 0.278 | NA |
| info 5-19 | 0.133 [0.013, 0.308] | 1.087 | 0.679 | 0.667 | 10 | trade-off | 0.300 | 0.100 | NA |
| info 20+ | NA | NA | NA | NA | 0 | insufficient | NA | NA | NA |
| type T1 | 0.495 [0.257, 0.583] | 2.026 | 1.282 | 0.771 | 21 | trade-off | 0.619 | 0.143 | NA |
| type T2 | 0.180 [0.100, 0.230] | 1.195 | 0.872 | 0.732 | 18 | trade-off | 0.389 | 0.111 | NA |
| type T3 | NA | NA | 0.192 | -0.117 | 9 | insufficient | NA | NA | NA |
| type T4 | NA | NA | 0.321 | 0.252 | 7 | insufficient | NA | NA | NA |
| type T5 | NA | NA | NA | NA | 0 | not released | NA | NA | NA |

**C3-C2, O-L1+B7b against B7b**

| Level | G median [95% interval] | Q median | R_a median | R_b median | bases | label | share R>1, a | share R>1, b | low_coverage |
|---|---|---|---|---|---|---|---|---|---|
| info 0 | 0.185 [0.106, 0.248] | 1.067 | 0.861 | 0.648 | 23 | trade-off | 0.261 | 0.043 | NA |
| info 1 | -0.141 [-0.213, -0.123] | 1.847 | 0.532 | 0.754 | 21 | bottleneck | 0.048 | 0.143 | NA |
| info 2-4 | -0.181 [-0.216, -0.132] | 1.530 | 0.597 | 0.791 | 17 | bottleneck | 0.000 | 0.235 | NA |
| info 5-19 | -0.142 [-0.295, -0.014] | 1.295 | 0.515 | 0.726 | 11 | bottleneck | 0.000 | 0.182 | NA |
| info 20+ | NA | NA | NA | NA | 0 | insufficient | NA | NA | NA |
| type T1 | 0.061 [0.007, 0.122] | 1.293 | 0.788 | 0.771 | 21 | unclear | 0.286 | 0.143 | NA |
| type T2 | 0.112 [0.038, 0.300] | 1.328 | 0.901 | 0.723 | 18 | trade-off | 0.333 | 0.111 | NA |
| type T3 | NA | NA | 0.223 | 0.009 | 3 | insufficient | NA | NA | NA |
| type T4 | NA | NA | 0.340 | 0.228 | 7 | insufficient | NA | NA | NA |
| type T5 | 0.087 [-0.013, 0.185] | 1.264 | 0.705 | 0.613 | 20 | unclear | 0.200 | 0.100 | NA |

Reading: C3-C1 repeats C1 except info 1 against alfak-main (`tie` becomes `ahead`). Under B7b no C2 level is `suppressed`; O-L1b+B7b
is `trade-off` at every released level with enough bases, including 5-19 and T2 (Q 1.087, 1.195).

## 5. Labels in every panel and group (beside; letters only)

File `results_hpc/l1e/l1e_20261217b/<group>/l1e_labels.tsv`. A = ahead, B = behind, t = tie, S = suppressed, T = trade-off, b = bottleneck, u = unclear,
i = insufficient, n = not released. Only the iso oracle lit1-3 rows decide; the default arm has no C2 or C3 rows.

| Group | Comparison | Panel | 0 | 1 | 2-4 | 5-19 | 20+ | T1 | T2 | T3 | T4 | T5 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| iso | C1 default vs alfak-dev | default lit1-3 | t | t | A | t | i | t | t | t | B | t |
| iso | C1 default vs alfak-dev | oracle lit1-3 | t | t | A | A | i | A | A | A | B | t |
| iso | C1 default vs alfak-dev | both r1 | A | t | i | i | i | A | i | i | t | A |
| iso | C1 default vs alfak-main | default lit1-3 | B | t | A | t | i | B | B | t | t | B |
| iso | C1 default vs alfak-main | oracle lit1-3 | t | t | A | A | i | t | t | t | t | B |
| iso | C1 default vs alfak-main | both r1 | t | i | i | i | i | B | i | i | t | t |
| iso | C2 O-L1b vs default | oracle lit1-3 | T | T | T | S | i | T | S | i | i | n |
| iso | C2 O-L1b vs default | both r1 | T | i | i | i | i | T | i | i | i | n |
| iso | C2 O-L1 vs default | oracle lit1-3 | S | b | b | b | i | u | T | i | i | T |
| iso | C2 O-L1 vs default | both r1 | S | i | i | i | i | S | i | i | i | S |
| iso | C3 B7b vs alfak-dev | oracle lit1-3 | t | t | A | A | i | A | A | A | B | t |
| iso | C3 B7b vs alfak-dev | both r1 | A | t | i | i | i | A | i | i | t | A |
| iso | C3 B7b vs alfak-main | oracle lit1-3 | t | A | A | A | i | t | t | t | t | B |
| iso | C3 B7b vs alfak-main | both r1 | t | i | i | i | i | B | i | i | t | t |
| iso | C3 O-L1b+B7b vs B7b | oracle lit1-3 | T | T | T | T | i | T | T | i | i | n |
| iso | C3 O-L1b+B7b vs B7b | both r1 | T | i | i | i | i | T | i | i | i | n |
| iso | C3 O-L1+B7b vs B7b | oracle lit1-3 | T | b | b | b | i | u | T | i | i | u |
| iso | C3 O-L1+B7b vs B7b | both r1 | S | i | i | i | i | S | i | i | i | S |
| chr | C1 default vs alfak-dev | default lit1-3 | B | t | i | i | i | i | t | t | t | B |
| chr | C1 default vs alfak-dev | oracle lit1-3 | t | t | i | i | i | i | t | t | t | t |
| chr | C1 default vs alfak-dev | both r1 | t | i | i | i | i | i | t | t | i | t |
| chr | C1 default vs alfak-main | default lit1-3 | B | B | i | i | i | i | B | B | i | B |
| chr | C1 default vs alfak-main | oracle lit1-3 | B | t | i | i | i | i | B | B | i | B |
| chr | C1 default vs alfak-main | both r1 | B | i | i | i | i | i | t | t | i | B |
| chr | C2 O-L1b vs default | oracle lit1-3 | b | i | i | i | i | i | b | i | i | n |
| chr | C2 O-L1b vs default | both r1 | b | i | i | i | i | i | S | i | i | n |
| chr | C2 O-L1 vs default | oracle lit1-3 | S | b | i | i | i | i | S | i | i | u |
| chr | C2 O-L1 vs default | both r1 | T | i | i | i | i | i | i | i | i | T |
| chr | C3 B7b vs alfak-dev | oracle lit1-3 | t | t | i | i | i | i | t | t | t | t |
| chr | C3 B7b vs alfak-dev | both r1 | t | i | i | i | i | i | t | t | i | t |
| chr | C3 B7b vs alfak-main | oracle lit1-3 | B | t | i | i | i | i | B | B | i | B |
| chr | C3 B7b vs alfak-main | both r1 | B | i | i | i | i | i | t | B | i | t |
| chr | C3 O-L1b+B7b vs B7b | oracle lit1-3 | b | i | i | i | i | i | b | i | i | n |
| chr | C3 O-L1b+B7b vs B7b | both r1 | b | i | i | i | i | i | u | i | i | n |
| chr | C3 O-L1+B7b vs B7b | oracle lit1-3 | u | b | i | i | i | i | u | i | i | u |
| chr | C3 O-L1+B7b vs B7b | both r1 | u | i | i | i | i | i | i | i | i | T |
| ctx | C1 default vs alfak-dev | default lit1-3 | B | t | i | i | i | i | t | B | t | B |
| ctx | C1 default vs alfak-dev | oracle lit1-3 | B | t | i | i | i | i | t | t | B | t |
| ctx | C1 default vs alfak-dev | both r1 | t | i | i | i | i | i | t | t | i | t |
| ctx | C1 default vs alfak-main | default lit1-3 | B | t | i | i | i | i | B | B | t | B |
| ctx | C1 default vs alfak-main | oracle lit1-3 | B | t | i | i | i | i | t | B | t | B |
| ctx | C1 default vs alfak-main | both r1 | t | i | i | i | i | i | t | t | i | t |
| ctx | C2 O-L1b vs default | oracle lit1-3 | u | u | i | i | i | b | u | u | b | n |
| ctx | C2 O-L1b vs default | both r1 | S | i | i | i | i | i | u | i | i | n |
| ctx | C2 O-L1 vs default | oracle lit1-3 | S | b | i | i | i | S | S | S | i | S |
| ctx | C2 O-L1 vs default | both r1 | S | i | i | i | i | i | S | i | i | S |
| ctx | C3 B7b vs alfak-dev | oracle lit1-3 | B | t | i | i | i | i | t | t | B | t |
| ctx | C3 B7b vs alfak-dev | both r1 | t | i | i | i | i | i | t | t | i | t |
| ctx | C3 B7b vs alfak-main | oracle lit1-3 | B | t | i | i | i | i | t | B | t | B |
| ctx | C3 B7b vs alfak-main | both r1 | t | i | i | i | i | i | t | t | i | t |
| ctx | C3 O-L1b+B7b vs B7b | oracle lit1-3 | b | b | i | i | i | b | b | b | b | n |
| ctx | C3 O-L1b+B7b vs B7b | both r1 | b | i | i | i | i | i | b | i | i | n |
| ctx | C3 O-L1+B7b vs B7b | oracle lit1-3 | S | b | i | i | i | S | S | S | i | T |
| ctx | C3 O-L1+B7b vs B7b | both r1 | S | i | i | i | i | i | S | i | i | S |

Reading: chr and ctx have no main reading; their classes 2-4 to 20+ are `insufficient` in every comparison. KARST default is `behind`
alfak-main in more chr and ctx cells than in iso, and O-L1 is `suppressed` at class 0 in every chr and ctx panel but chr both r1.

## 6. Headroom (iso, oracle, lit1-3)

File `results_hpc/l1e/l1e_20261217b/iso/l1e_headroom.tsv` (key: group, arm, rate_set, start, family, stratum). n_all = 151720 large edges, w_all = 20436.15 (sum of
squared true steps) in every row.

| Start | Family | Stratum | share N, upper | share W, upper | share N, lower | share W, lower | suppressed levels |
|---|---|---|---|---|---|---|---|
| plain | O-L1b | info | 0.007 | 0.015 | 0.007 | 0.015 | 5-19 |
| plain | O-L1 | info | 0.905 | 0.842 | 0.192 | 0.305 | 0 |
| plain | O-L1b | type | 0.166 | 0.294 | 0.166 | 0.294 | T2 |
| plain | O-L1 | type | 0 | 0 | 0 | 0 | none |
| B7b | O-L1b | info | 0 | 0 | 0 | 0 | none |
| B7b | O-L1 | info | 0 | 0 | 0 | 0 | none |
| B7b | O-L1b | type | 0 | 0 | 0 | 0 | none |
| B7b | O-L1 | type | 0 | 0 | 0 | 0 | none |

Reading: the O-L1b `suppressed` levels hold 0.7% (info 5-19) and 16.6% (T2) of the large edges. O-L1's class 0 holds 90.5% of the edges
(upper) but only 19.2% are released edges in the pair's support (lower). Under the B7b start the headroom is 0.

## 7. Fitted scales (iso, oracle, lit1-3)

File `results_hpc/l1e/l1e_20261217b/iso/l1e_scales.tsv` (key: group, arm, rate_set, variant, scale). The default, alfak-dev and alfak-main records hold no fitted
scale (`held` = 0, J20). The default prior's σ4 is seen only through `default (oracle build, not acting)`: oracle-build fits whose options
all read `acts = FALSE`, a selected subset (data sets with nothing to widen; note 6.2). `interaction` is fixed at 0.01 and not shown.

| Variant | Scale | fits | held | q05 | q50 | q95 |
|---|---|---|---|---|---|---|
| default | residual | 535 | 0 | NA | NA | NA |
| alfak-dev | residual | 495 | 0 | NA | NA | NA |
| alfak-main | residual | 379 | 0 | NA | NA | NA |
| default (oracle build, not acting) | dosage | 204 | 204 | 0.00906 | 0.0144 | 0.0880 |
| default (oracle build, not acting) | curvature | 204 | 204 | 0.00617 | 0.00980 | 0.0263 |
| default (oracle build, not acting) | residual | 204 | 204 | 0.00645 | 0.0165 | 0.0785 |
| B7b | dosage | 535 | 535 | 0.00834 | 0.0258 | 0.118 |
| B7b | curvature | 535 | 535 | 0.00545 | 0.00981 | 0.0286 |
| B7b | residual | 535 | 535 | 0.00620 | 0.0123 | 0.131 |
| O-L1 | dosage | 535 | 535 | 0.00688 | 0.00999 | 0.101 |
| O-L1 | curvature | 535 | 535 | 0.00610 | 0.00950 | 0.0194 |
| O-L1 | residual | 535 | 535 | 0.00502 | 0.0100 | 0.137 |
| O-L1b | dosage | 535 | 535 | 0.00771 | 0.0101 | 0.0701 |
| O-L1b | curvature | 535 | 535 | 0.00560 | 0.00950 | 0.0214 |
| O-L1b | residual | 535 | 535 | 0.00546 | 0.00986 | 0.0482 |
| O-L1+B7b | dosage | 535 | 535 | 0.00758 | 0.0103 | 0.156 |
| O-L1+B7b | curvature | 535 | 535 | 0.00573 | 0.00990 | 0.0226 |
| O-L1+B7b | residual | 535 | 535 | 0.00577 | 0.0100 | 0.184 |
| O-L1b+B7b | dosage | 535 | 535 | 0.00886 | 0.0102 | 0.0705 |
| O-L1b+B7b | curvature | 535 | 535 | 0.00548 | 0.00993 | 0.0194 |
| O-L1b+B7b | residual | 535 | 535 | 0.00658 | 0.0100 | 0.0545 |

Paired σ4(a)/σ4(b) per data set (`results_hpc/l1e/l1e_20261217b/iso/l1e_perds_cells.tsv`, measure `scale_residual_ratio`, key `scale|iso|oracle|lit1-3|<a>|<b>|residual`):

| a / b | data sets | bases | median [95% interval] | few |
|---|---|---|---|---|
| O-L1b / default | 0 | 0 | NA | TRUE |
| O-L1 / default | 0 | 0 | NA | TRUE |
| O-L1c / default | 0 | 0 | NA | TRUE |
| O-L1b+B7b / B7b | 535 | 23 | 0.877 [0.773, 0.978] | FALSE |
| O-L1+B7b / B7b | 535 | 23 | 1.215 [0.960, 1.508] | FALSE |
| O-L1c+B7b / B7b | 535 | 23 | 1.010 [0.987, 1.140] | FALSE |

Reading: the plain C2 pairs have no ratio, because default holds no scale. Under B7b, O-L1b lowers the fitted residual scale (0.877,
interval below 1) and O-L1 raises it (1.215, interval spans 1). Median σ4 is 0.00986 to 0.0165 for every variant shown; the prior median is 0.01.

## 8. Outcome of note 7.6 (main reading)

As the run states it (`results_hpc/l1e/l1e_20261217b/iso/checks.txt` lines 51-52; the table `l1e_outcome.tsv` stays on RED, sha256 23b917da... in
`results_hpc/l1e/l1e_20261217b/iso/manifest.tsv`; `log/L1e_numbers.md` line 28-30 recomputed the same text):

| Plan row | Holds | From the labels of sections 2 and 3 |
|---|---|---|
| 1. some 5+ class or major-odd-end type suppressed | **yes** | O-L1b `suppressed` at info 5-19 and at T2 |
| 2. only trade-off, removed by B7b | no | other labels present; no `trade-off` has the sub-label |
| 3. every level bottleneck or insufficient | no | |
| 4. KARST default behind alfak in a stratum | **yes (beside row 1)** | `behind` alfak-dev at T4; `behind` alfak-main (table values) at T5 |

Outcome: **row 1, with row 4 beside.**
- Every `trade-off` level: O-L1b info 0, info 1, info 2-4, T1; O-L1 T2, T5. None with the sub-label `through the start`.
- `not released`: O-L1b T5 (left out of "every", J26).
- Other labels, for completeness: `suppressed` also O-L1 info 0 (not a row-1 level); `bottleneck` O-L1 info 1, 2-4, 5-19; `unclear` O-L1 T1;
  `insufficient` both families at 20+, T3, T4.
- chr and ctx: no main reading (`other`, no row-4 target; `log/L1e_numbers.md` line 30).

## 9. Limits

1. **Reuse of development data.** These data sets were used by earlier L1 tests (note 10 item 9). Intervals are descriptive, between bases
   only; no correction for multiplicity: 3052 (iso), 2824 (chr), 2776 (ctx) labelled cells (`checks.txt` last line of each group).
2. **Selection on observation.** The class of the far end is made from the counts the fit used (note 10 item 1). In iso oracle lit1-3
   (`results_hpc/l1e/l1e_20261217b/iso/l1e_selection.tsv`, rows `info_class`, `seen`), far ends seen at both time points have a prior-free estimate above their true
   step relative to r in 0.980 (2-4) and 0.979 (5-19) of states (mean error 0.447 and 0.496). A class is not a dose of information.
   alfak's common support is a complete-case set; section 1 (supports) and section 2 (beside supports) show its size.
3. **Proxy index I** (note 3.9): uses no prior and no fit; ignores missegregation inflow, the balance prior, the noise of the near end and of r,
   the domain, and is conditioned on the data. The z strata are not reported here.
4. **alfak per-fit reproduction is NA.** alfak records have no score record: 0 of 495 (alfak-dev) and 0 of 379 (alfak-main) oracle iso fits
   compared (`results_hpc/l1e/l1e_20261217b/iso/checks.txt`, "per-fit reproduction oracle / alfak-*"). KARST fits: 6445 reproduced, 0 failed (iso line 8).
5. **Number check, four silent points** (`log/L1e_numbers.md` lines 36-41; a reading fixed after seeing the run's tables, not an
   independent derivation): (1) far-end measures relative to r on the `scorer` support: no statistic (0 bases); (2) `n_ds_ok` of a pair cell:
   data sets with both fits ok and one large edge, whatever the filter; (3) member medians of a pair cell are written from each member's own
   bases even when G is `insufficient`; (4) far-end cells need a valid edge statistic besides 20 states from 3 data sets (weaker reading not
   tested). The checker read the resampling functions the note names (`log/OL1E_1_10.md`), so the intervals are not wholly independent.
   Not checked by it: headroom, support, counts, selection, per-data-set cells and scales (line 44); sections 6, 7 and limit 2 above rest
   on the run's tables alone.

## Appendix A. Profile R in chr and ctx (beside)

Same layout and key as section 1, group chr or ctx.

#### chr, info (`report/OL1e_fig/l1e_chr_R_by_info_data.tsv`)

| Variant | Level | default arm, lit1-3 | oracle arm, lit1-3 | both arms, r1 |
|---|---|---|---|---|
| default | 0 | -0.04 [-0.09, 0.04] | 0.18 [0.11, 0.27] | 0.45 [0.40, 0.51] |
| default | 1 | 0.02 [0.00, 0.09] | 0.18 [0.09, 0.22] | insufficient (8 bases) |
| default | 2-4 | insufficient (8 bases) | insufficient (8 bases) | insufficient (2 bases) |
| default | 5-19 | insufficient (3 bases) | insufficient (3 bases) | insufficient (0 bases) |
| default | 20+ | insufficient (1 bases) | insufficient (1 bases) | insufficient (0 bases) |
| alfak-dev | 0 | 0.54 [0.04, 1.75] | 0.31 [0.00, 2.36] | 0.48 [0.25, 0.95] |
| alfak-dev | 1 | 0.15 [-0.53, 0.59] | 0.06 [-0.18, 0.69] | insufficient (7 bases) |
| alfak-dev | 2-4 | insufficient (9 bases) | insufficient (9 bases) | insufficient (2 bases) |
| alfak-dev | 5-19 | insufficient (3 bases) | insufficient (3 bases) | insufficient (0 bases) |
| alfak-dev | 20+ | insufficient (1 bases) | insufficient (1 bases) | insufficient (0 bases) |
| alfak-main | 0 | 15.43 [1.83, 24.80] | 14.93 [1.52, 25.43] | 1.00 [0.69, 5.97] |
| alfak-main | 1 | 0.48 [0.03, 14.35] | 0.30 [0.03, 13.85] | insufficient (7 bases) |
| alfak-main | 2-4 | insufficient (8 bases) | insufficient (8 bases) | insufficient (2 bases) |
| alfak-main | 5-19 | insufficient (3 bases) | insufficient (3 bases) | insufficient (0 bases) |
| alfak-main | 20+ | insufficient (1 bases) | insufficient (1 bases) | insufficient (0 bases) |
| O-L1 | 0 | not planned | 0.18 [0.12, 0.31] | 0.56 [0.51, 0.63] |
| O-L1 | 1 | not planned | 0.10 [0.02, 0.22] | insufficient (8 bases) |
| O-L1 | 2-4 | not planned | insufficient (8 bases) | insufficient (2 bases) |
| O-L1 | 5-19 | not planned | insufficient (3 bases) | insufficient (0 bases) |
| O-L1 | 20+ | not planned | insufficient (1 bases) | insufficient (0 bases) |
| O-L1b | 0 | not planned | 0.14 [-0.04, 0.27] | 0.46 [0.41, 0.51] |
| O-L1b | 1 | not planned | 0.19 [0.09, 0.28] | insufficient (8 bases) |
| O-L1b | 2-4 | not planned | insufficient (8 bases) | insufficient (2 bases) |
| O-L1b | 5-19 | not planned | insufficient (3 bases) | insufficient (0 bases) |
| O-L1b | 20+ | not planned | insufficient (1 bases) | insufficient (0 bases) |

#### chr, type (`report/OL1e_fig/l1e_chr_R_by_type_data.tsv`)

| Variant | Level | default arm, lit1-3 | oracle arm, lit1-3 | both arms, r1 |
|---|---|---|---|---|
| default | T1 | insufficient (2 bases) | insufficient (2 bases) | insufficient (0 bases) |
| default | T2 | 0.04 [0.00, 0.30] | 0.20 [0.12, 0.44] | 0.54 [0.26, 0.66] |
| default | T3 | -0.05 [-0.09, 0.02] | 0.10 [0.09, 0.24] | 0.46 [0.30, 0.60] |
| default | T4 | 0.16 [0.06, 0.78] | -0.05 [-0.25, 0.13] | insufficient (7 bases) |
| default | T5 | -0.02 [-0.14, 0.13] | 0.32 [0.28, 0.41] | 0.52 [0.41, 0.57] |
| alfak-dev | T1 | insufficient (1 bases) | insufficient (1 bases) | insufficient (0 bases) |
| alfak-dev | T2 | 0.19 [-1.63, 2.21] | 0.37 [-1.48, 3.22] | 0.65 [-0.03, 1.62] |
| alfak-dev | T3 | 0.16 [0.00, 2.83] | 0.06 [-0.07, 2.81] | 0.66 [-0.02, 1.33] |
| alfak-dev | T4 | 0.33 [-0.74, 1.83] | 0.22 [-0.77, 3.57] | insufficient (6 bases) |
| alfak-dev | T5 | 0.53 [0.05, 2.19] | 0.57 [0.03, 2.63] | 0.32 [0.13, 0.72] |
| alfak-main | T1 | insufficient (1 bases) | insufficient (1 bases) | insufficient (0 bases) |
| alfak-main | T2 | 5.32 [0.29, 40.88] | 5.30 [0.27, 41.38] | 1.35 [0.27, 42.39] |
| alfak-main | T3 | 6.30 [0.24, 13.70] | 6.28 [0.24, 15.63] | 1.08 [0.13, 1.95] |
| alfak-main | T4 | insufficient (6 bases) | insufficient (6 bases) | insufficient (6 bases) |
| alfak-main | T5 | 16.62 [1.57, 83.79] | 15.96 [1.42, 83.67] | 1.20 [0.51, 6.01] |
| O-L1 | T1 | not planned | insufficient (2 bases) | insufficient (0 bases) |
| O-L1 | T2 | not planned | 0.36 [0.28, 0.48] | 0.80 [0.64, 0.91] |
| O-L1 | T3 | not planned | 0.08 [0.07, 0.22] | 0.66 [0.48, 0.78] |
| O-L1 | T4 | not planned | -0.25 [-0.39, -0.02] | insufficient (7 bases) |
| O-L1 | T5 | not planned | 0.33 [0.30, 0.41] | 0.59 [0.54, 0.75] |
| O-L1b | T1 | not planned | insufficient (2 bases) | insufficient (0 bases) |
| O-L1b | T2 | not planned | 0.26 [0.14, 0.55] | 0.62 [0.57, 0.74] |
| O-L1b | T3 | not planned | 0.09 [-0.46, 0.20] | 0.49 [0.27, 0.69] |
| O-L1b | T4 | not planned | -0.23 [-0.41, 0.09] | insufficient (7 bases) |
| O-L1b | T5 | not planned | 0.23 [-0.24, 0.30] | 0.54 [0.41, 0.62] |

#### ctx, info (`report/OL1e_fig/l1e_ctx_R_by_info_data.tsv`)

| Variant | Level | default arm, lit1-3 | oracle arm, lit1-3 | both arms, r1 |
|---|---|---|---|---|
| default | 0 | -0.04 [-0.09, 0.03] | 0.13 [0.08, 0.27] | 0.19 [0.14, 0.24] |
| default | 1 | 0.03 [-0.00, 0.06] | 0.10 [0.08, 0.18] | insufficient (4 bases) |
| default | 2-4 | insufficient (8 bases) | insufficient (8 bases) | insufficient (1 bases) |
| default | 5-19 | insufficient (3 bases) | insufficient (3 bases) | insufficient (0 bases) |
| default | 20+ | insufficient (0 bases) | insufficient (0 bases) | insufficient (1 bases) |
| alfak-dev | 0 | 0.12 [0.01, 0.80] | 0.20 [0.02, 0.83] | 0.32 [-0.01, 4.00] |
| alfak-dev | 1 | 0.09 [-0.03, 0.27] | 0.09 [-0.15, 0.19] | insufficient (3 bases) |
| alfak-dev | 2-4 | insufficient (8 bases) | insufficient (8 bases) | insufficient (0 bases) |
| alfak-dev | 5-19 | insufficient (3 bases) | insufficient (3 bases) | insufficient (0 bases) |
| alfak-dev | 20+ | insufficient (0 bases) | insufficient (0 bases) | insufficient (1 bases) |
| alfak-main | 0 | 2.40 [0.98, 4.21] | 2.35 [1.04, 4.14] | 3.28 [0.02, 7.52] |
| alfak-main | 1 | 0.07 [-1.26, 0.93] | 0.03 [-1.12, 1.57] | insufficient (3 bases) |
| alfak-main | 2-4 | insufficient (7 bases) | insufficient (7 bases) | insufficient (0 bases) |
| alfak-main | 5-19 | insufficient (3 bases) | insufficient (3 bases) | insufficient (0 bases) |
| alfak-main | 20+ | insufficient (0 bases) | insufficient (0 bases) | insufficient (1 bases) |
| O-L1 | 0 | not planned | 0.17 [0.09, 0.22] | 0.25 [0.18, 0.30] |
| O-L1 | 1 | not planned | 0.07 [0.05, 0.14] | insufficient (4 bases) |
| O-L1 | 2-4 | not planned | insufficient (8 bases) | insufficient (1 bases) |
| O-L1 | 5-19 | not planned | insufficient (3 bases) | insufficient (0 bases) |
| O-L1 | 20+ | not planned | insufficient (0 bases) | insufficient (1 bases) |
| O-L1b | 0 | not planned | 0.15 [0.02, 0.31] | 0.21 [-0.00, 0.30] |
| O-L1b | 1 | not planned | 0.16 [0.12, 0.21] | insufficient (4 bases) |
| O-L1b | 2-4 | not planned | insufficient (8 bases) | insufficient (1 bases) |
| O-L1b | 5-19 | not planned | insufficient (3 bases) | insufficient (0 bases) |
| O-L1b | 20+ | not planned | insufficient (0 bases) | insufficient (1 bases) |

#### ctx, type (`report/OL1e_fig/l1e_ctx_R_by_type_data.tsv`)

| Variant | Level | default arm, lit1-3 | oracle arm, lit1-3 | both arms, r1 |
|---|---|---|---|---|
| default | T1 | -0.01 [-0.12, 0.02] | 0.12 [0.10, 0.17] | insufficient (4 bases) |
| default | T2 | 0.02 [-0.02, 0.06] | 0.14 [0.11, 0.29] | 0.17 [0.10, 0.22] |
| default | T3 | -0.04 [-0.28, 0.03] | 0.11 [0.08, 0.26] | 0.16 [0.09, 0.23] |
| default | T4 | 0.08 [0.05, 0.48] | -0.08 [-0.14, -0.05] | insufficient (4 bases) |
| default | T5 | -0.02 [-0.26, 0.14] | 0.34 [0.26, 0.47] | 0.24 [0.19, 0.29] |
| alfak-dev | T1 | insufficient (8 bases) | insufficient (8 bases) | insufficient (3 bases) |
| alfak-dev | T2 | 0.24 [-0.30, 1.48] | 0.30 [-0.26, 1.61] | 0.81 [-0.05, 9.38] |
| alfak-dev | T3 | 0.16 [0.01, 0.72] | 0.21 [0.02, 0.76] | 2.15 [-0.05, 9.15] |
| alfak-dev | T4 | 0.06 [-0.00, 0.30] | 0.12 [-0.01, 0.26] | insufficient (4 bases) |
| alfak-dev | T5 | 0.20 [0.02, 1.14] | 0.35 [0.03, 1.71] | 0.80 [0.01, 5.84] |
| alfak-main | T1 | insufficient (7 bases) | insufficient (7 bases) | insufficient (2 bases) |
| alfak-main | T2 | 2.40 [0.14, 4.19] | 2.41 [0.12, 4.17] | 5.12 [0.07, 28.76] |
| alfak-main | T3 | 1.83 [0.40, 3.07] | 1.78 [0.38, 2.98] | 3.96 [-0.02, 21.34] |
| alfak-main | T4 | 0.00 [-0.05, 1.59] | 0.02 [-0.04, 0.68] | insufficient (4 bases) |
| alfak-main | T5 | 6.50 [1.44, 18.86] | 5.91 [1.34, 19.06] | 5.01 [0.05, 28.09] |
| O-L1 | T1 | not planned | 0.43 [0.37, 0.57] | insufficient (4 bases) |
| O-L1 | T2 | not planned | 0.37 [0.30, 0.43] | 0.29 [0.25, 0.37] |
| O-L1 | T3 | not planned | 0.12 [0.07, 0.20] | 0.19 [0.12, 0.25] |
| O-L1 | T4 | not planned | -0.16 [-0.23, -0.08] | insufficient (4 bases) |
| O-L1 | T5 | not planned | 0.37 [0.30, 0.57] | 0.29 [0.24, 0.44] |
| O-L1b | T1 | not planned | 0.15 [0.13, 0.25] | insufficient (4 bases) |
| O-L1b | T2 | not planned | 0.26 [0.16, 0.45] | 0.24 [0.18, 0.35] |
| O-L1b | T3 | not planned | 0.15 [-0.12, 0.30] | 0.15 [-0.10, 0.23] |
| O-L1b | T4 | not planned | -0.14 [-0.16, 0.06] | insufficient (4 bases) |
| O-L1b | T5 | not planned | 0.21 [0.06, 0.46] | 0.22 [0.01, 0.32] |
