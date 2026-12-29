# O-L1d-N1 | Numerical sensitivity tables

These tables accompany the [N1 report](REP_OL1d_N1.md) and derive from the [verified text summary](../log/N1_20261215/all_verified.log) and the 22 anonymous pilot indices in the [earlier review](REP_OL1d_warning_review.md). Each input is one physical pilot fit. The same dataset can contribute many fits. Changes describe solver sensitivity within a prior. These counts cannot establish which prior recovers truth.

## All inputs by stratum

V3 means S3 passed the endpoint checks. V03 means both S0 and S3 passed. Shift means an absolute change above 0.01/day for at least one observed or major state from S0 to S3. V shift is the subset with V03. Flip requires opposite signs and a change above 0.01/day in an observed state. H counts changes in selected history. Cap and Amb refer to the S3 winner. Rival counts an alternative scale path or history with a material difference in the common objective window, including unverified alternatives. Fixed counts a material competitor at the chosen S3 history and scales in the held-out checks. Miss counts a material R versus S3 difference. All such differences occurred without a restart. Arm, setting and experiment are separate dimensions. Groups overlap across dimensions.

| Group | N | V3 | V03 | Shift | V shift | Flip | H | Cap | Amb | Rival | Fixed | Miss |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| All | 372 | 359 | 329 | 30 | 8 | 16 | 22 | 10 | 75 | 179 | 30 | 8 |
| New candidate warnings | 22 | 13 | 0 | 8 | 0 | 4 | 4 | 2 | 14 | 16 | 5 | 0 |
| Other warnings | 19 | 17 | 0 | 12 | 0 | 8 | 11 | 0 | 6 | 15 | 1 | 0 |
| old 0 | 331 | 329 | 329 | 10 | 8 | 4 | 7 | 8 | 55 | 148 | 24 | 8 |
| old 1 | 41 | 30 | 0 | 20 | 0 | 12 | 15 | 2 | 20 | 31 | 6 | 0 |
| trigger FALSE | 320 | 318 | 318 | 8 | 6 | 3 | 5 | 8 | 49 | 141 | 18 | 8 |
| trigger TRUE | 52 | 41 | 11 | 22 | 2 | 13 | 17 | 2 | 26 | 38 | 12 | 0 |
| exp Adaptive | 99 | 91 | 84 | 12 | 3 | 6 | 7 | 2 | 24 | 58 | 16 | 2 |
| exp Control | 33 | 32 | 26 | 5 | 1 | 1 | 3 | 1 | 11 | 20 | 1 | 1 |
| exp Oracle | 240 | 236 | 219 | 13 | 4 | 9 | 12 | 7 | 40 | 101 | 13 | 5 |
| rate lit1 | 96 | 92 | 76 | 11 | 0 | 8 | 9 | 1 | 17 | 54 | 6 | 0 |
| rate lit2 | 96 | 91 | 84 | 12 | 5 | 8 | 5 | 3 | 27 | 46 | 14 | 5 |
| rate lit3 | 96 | 93 | 88 | 4 | 2 | 0 | 5 | 6 | 28 | 48 | 8 | 2 |
| rate r1 | 84 | 83 | 81 | 3 | 1 | 0 | 3 | 0 | 3 | 31 | 2 | 1 |
| start B7b | 168 | 163 | 152 | 7 | 3 | 3 | 0 | 5 | 35 | 23 | 11 | 4 |
| start plain | 204 | 196 | 177 | 23 | 5 | 13 | 22 | 5 | 40 | 156 | 19 | 4 |
| arm both | 84 | 83 | 81 | 3 | 1 | 0 | 3 | 0 | 3 | 31 | 2 | 1 |
| arm default | 36 | 35 | 31 | 4 | 2 | 2 | 3 | 0 | 9 | 28 | 5 | 0 |
| arm oracle | 252 | 241 | 217 | 23 | 5 | 14 | 16 | 10 | 63 | 120 | 23 | 7 |
| method A1 | 24 | 24 | 22 | 0 | 0 | 0 | 0 | 0 | 3 | 8 | 0 | 0 |
| method A2 | 24 | 24 | 24 | 0 | 0 | 0 | 0 | 0 | 2 | 8 | 0 | 0 |
| method A3 | 24 | 24 | 24 | 0 | 0 | 0 | 0 | 0 | 3 | 10 | 0 | 0 |
| method A4 | 24 | 24 | 22 | 1 | 0 | 1 | 1 | 1 | 0 | 10 | 0 | 0 |
| method B1 | 57 | 54 | 47 | 10 | 4 | 5 | 8 | 3 | 15 | 35 | 18 | 2 |
| method B2 | 24 | 24 | 20 | 4 | 1 | 3 | 3 | 1 | 9 | 14 | 7 | 1 |
| method C1 | 57 | 53 | 52 | 2 | 0 | 1 | 1 | 0 | 11 | 22 | 3 | 0 |
| method C2 | 24 | 21 | 21 | 1 | 0 | 1 | 2 | 2 | 5 | 11 | 0 | 1 |
| method D1 | 24 | 24 | 22 | 2 | 1 | 1 | 1 | 1 | 1 | 9 | 0 | 1 |
| method D2 | 57 | 55 | 49 | 5 | 1 | 3 | 3 | 1 | 15 | 32 | 1 | 2 |
| method control | 33 | 32 | 26 | 5 | 1 | 1 | 3 | 1 | 11 | 20 | 1 | 1 |

## All 22 prior candidate-only warnings and every additional material S0 to S3 change

The asterisk marks the 22 prior warnings. Original code is the S0 convergence code. Status is the S3 endpoint check. Observed, major, unobserved and pairwise columns are maxima in units per day. Pairwise is the largest absolute change in a contrast between two observed states. Flip and rank refer to observed states. A dash denotes a false indicator. Values use six significant digits. The decision threshold uses full precision.

| Pilot | Original | Experiment | Setting | V3 | H | Observed | Major | Unobserved | Pairwise | Flip | Spearman | R triggered | Miss |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 13 | 0 | Oracle | C2 | – | Y | 0.115707 | 0.0482589 | 0.148869 | 0.151274 | Y | 0.770486 | – | Y |
| 20 | 0 | Oracle | B1 | Y | Y | 0.106731 | 0.0938404 | 0.109546 | 0.200571 | Y | 0.866396 | – | Y |
| 21\* | 1 | Oracle | B2 | Y | – | 0.10489 | 0.10489 | 0.0546375 | 0.163476 | Y | 0.96612 | Y | – |
| 39 | 1 | Oracle | A4 | Y | Y | 0.0711367 | 0.0121339 | 0.0722438 | 0.0717491 | Y | 0.143229 | Y | – |
| 41 | 1 | Oracle | B2 | Y | Y | 0.0709775 | 0.0125647 | 0.0721512 | 0.0716147 | Y | 0.0976562 | Y | – |
| 44 | 1 | Oracle | D1 | Y | Y | 0.0710744 | 0.0124317 | 0.0721738 | 0.0717059 | Y | 0.0976562 | Y | – |
| 45 | 1 | Oracle | D2 | Y | Y | 0.0710784 | 0.0124285 | 0.0721757 | 0.0717097 | Y | 0.097561 | Y | – |
| 52 | 1 | Oracle | C1 | Y | Y | 0.107299 | 0.0412609 | 0.120986 | 0.119416 | Y | 0.865165 | Y | – |
| 70 | 1 | Oracle | B1 | Y | Y | 0.124852 | 0.124852 | 0.207288 | 0.234337 | – | 0.601857 | Y | – |
| 80 | 0 | Oracle | B1 | Y | Y | 0.177444 | 0.0249525 | 0.148416 | 0.236028 | – | 0.934492 | – | Y |
| 83\* | 1 | Oracle | C2 | – | Y | 0.00804587 | 0.00804587 | 0.00583318 | 0.00920771 | – | 0.996658 | Y | – |
| 138\* | 1 | Oracle | A4 | Y | – | 0.000320106 | 0.000249524 | 0.000266135 | 0.000603916 | – | 0.999969 | Y | – |
| 140\* | 1 | Oracle | B2 | Y | – | 0.0933872 | 0.0933872 | 0.0619054 | 0.144868 | Y | 0.884528 | Y | – |
| 144\* | 1 | Oracle | D2 | Y | – | 3.93621e-05 | 1.63747e-05 | 4.69284e-05 | 7.33545e-05 | – | 1 | Y | – |
| 165\* | 1 | Oracle | A1 | Y | – | 7.6952e-05 | 6.63389e-05 | 0.00022665 | 9.90654e-05 | – | 1 | Y | – |
| 169\* | 1 | Oracle | B1 | Y | – | 0.00250066 | 0.00102549 | 0.00482956 | 0.00461444 | – | 0.999676 | Y | – |
| 173\* | 1 | Oracle | D1 | Y | – | 2.59886e-05 | 1.89433e-05 | 3.33611e-05 | 3.78016e-05 | – | 1 | Y | – |
| 174\* | 1 | Oracle | D2 | Y | – | 4.05811e-05 | 3.85805e-05 | 7.15156e-05 | 6.04167e-05 | – | 1 | Y | – |
| 222\* | 1 | Oracle | C2 | – | – | 0.00378547 | 0.00378547 | 0.00107017 | 0.00403274 | – | 1 | Y | – |
| 240 | 0 | Oracle | B2 | Y | – | 0.111976 | 0.0122395 | 0.288709 | 0.124216 | – | 0.894608 | – | Y |
| 243 | 0 | Oracle | D1 | Y | – | 0.0609867 | 0.00991954 | 0.247997 | 0.0952718 | – | 0.980392 | – | Y |
| 248\* | 1 | Adaptive | B1 | – | – | 0.00383821 | 0.00383821 | 0.00395452 | 0.00531909 | – | 0.999625 | Y | – |
| 257 | 1 | Adaptive | B1 | Y | Y | 0.0705529 | 0.0429525 | 0.0485555 | 0.0771817 | Y | 0.902439 | Y | – |
| 259 | 1 | Adaptive | D2 | Y | Y | 0.0517933 | 0.0193531 | 0.053936 | 0.0556252 | Y | 0.964833 | Y | – |
| 267\* | 1 | Adaptive | C1 | – | – | 0.0874553 | 0.00750704 | 0.0240319 | 0.0908097 | – | 0.996658 | Y | – |
| 268\* | 1 | Adaptive | D2 | Y | Y | 0.255644 | 0.0549651 | 0.100484 | 0.268193 | – | 0.951203 | Y | – |
| 270\* | 1 | Adaptive | C1 | – | – | 0.00417867 | 0.000746229 | 0.00282459 | 0.0049249 | – | 0.947858 | Y | – |
| 278\* | 1 | Adaptive | B1 | – | Y | 0.042261 | 0.0188806 | 0.0196798 | 0.0611416 | – | 0.925473 | Y | – |
| 281 | 0 | Adaptive | B1 | Y | Y | 0.0800638 | 0.0280682 | 0.0781665 | 0.108132 | – | 0.895112 | Y | – |
| 283 | 0 | Adaptive | B1 | Y | – | 0.0197497 | 0.0197497 | 0.011385 | 0.0350618 | Y | 0.99071 | Y | – |
| 294\* | 1 | Adaptive | D2 | Y | – | 0.00227817 | 0.000920833 | 0.00305571 | 0.0034139 | – | 0.999514 | Y | – |
| 301\* | 1 | Adaptive | B1 | Y | – | 0.000868912 | 0.000218273 | 0.0678297 | 0.00133062 | – | 0.997825 | Y | – |
| 304\* | 1 | Adaptive | B1 | Y | Y | 0.178007 | 0.12796 | 0.0935228 | 0.305966 | Y | 0.34618 | Y | – |
| 311 | 0 | Adaptive | D2 | – | – | 0.14216 | 0.0552296 | 0.00783374 | 0.157178 | Y | 0.994292 | – | Y |
| 320\* | 1 | Adaptive | D2 | – | – | 0.00087479 | 0.00087479 | 0.000473292 | 0.00100909 | – | 1 | Y | – |
| 326 | 0 | Adaptive | D2 | Y | – | 0.0502124 | 0.0306283 | 0.0548499 | 0.0770711 | – | 1 | – | Y |
| 328\* | 1 | Adaptive | C1 | – | – | 4.68849e-10 | 2.03814e-11 | 1.12236e-10 | 4.8923e-10 | – | 1 | Y | – |
| 330\* | 1 | Adaptive | B1 | – | – | 0.0574712 | 0.00402679 | 0.0201055 | 0.061498 | – | 0.994737 | Y | – |
| 339\* | 1 | Adaptive | B1 | Y | – | 0.268054 | 0.03355 | 0.039053 | 0.301604 | Y | 0.968137 | Y | – |
| 345 | 1 | Control | control | Y | Y | 0.0710884 | 0.0124202 | 0.0721805 | 0.0717194 | Y | 0.097561 | Y | – |
| 346 | 1 | Control | control | Y | – | 0.0185426 | 0.00697422 | 0.0250911 | 0.0292853 | – | 0.994976 | Y | – |
| 348 | 1 | Control | control | Y | Y | 0.0848538 | 0.00773265 | 0.100666 | 0.0925864 | – | 0.832455 | Y | – |
| 349 | 0 | Control | control | Y | – | 0.184586 | 0.026263 | 0.154578 | 0.23997 | – | 0.930481 | – | Y |
| 359 | 1 | Control | control | – | Y | 0.0121014 | 0.00449093 | 0.0129207 | 0.0165923 | – | 1 | Y | – |

## Nontriggered R versus S3 material discrepancies

V denotes both endpoints verified. Cap and Amb refer to S3. In every row R retained S0. All original convergence codes are zero. No missing history, failed verification or budget flag has been used to filter this table.

| Pilot | Setting | Rate | Start | V | Cap | Amb | H | Observed | Major | Flip |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 13 | C2 | lit2 | plain | – | Y | Y | Y | 0.115707 | 0.0482589 | Y |
| 20 | B1 | lit2 | plain | Y | – | Y | Y | 0.106731 | 0.0938404 | Y |
| 80 | B1 | lit3 | plain | Y | Y | Y | Y | 0.177444 | 0.0249525 | – |
| 240 | B2 | lit2 | B7b | Y | – | Y | – | 0.111976 | 0.0122395 | – |
| 243 | D1 | lit2 | B7b | Y | Y | Y | – | 0.0609867 | 0.00991954 | – |
| 311 | D2 | lit2 | B7b | – | – | Y | – | 0.14216 | 0.0552296 | Y |
| 326 | D2 | r1 | B7b | Y | – | – | – | 0.0502124 | 0.0306283 | – |
| 349 | control | lit3 | plain | Y | Y | Y | – | 0.184586 | 0.026263 | – |
