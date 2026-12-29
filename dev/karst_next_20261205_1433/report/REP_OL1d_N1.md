# O-L1d-N1 | Is a common solver stable enough for the prior comparison?

15 December 2026 · Development simulations only · Numerical review complete

**Recommendation — keep the formal comparison on hold.** A broader search improves the number of verified endpoints from 331 to 359 of 372. It also changes observed relative fitness by more than 0.01/day on 30 inputs from eight datasets. Eight of the 329 pairs that pass both endpoint checks still change materially. A cheaper restart policy misses six such verified discrepancies. No strategy meets the [prespecified stability rule](../design/D1d_N1.md). This experiment cannot rank the A–D prior families.

[Approved five steps](../PLAN_OL1d_N1.md) · [Mathematical design](../design/D1d_N1.md) · [Pre-launch corrections](../design/D1d_N1_audit_addendum.md) · [Strata, cases and misses](REP_OL1d_N1_tables.md) · [Verified output](../log/N1_20261215/all_verified.log) · [Independent decision](../log/N1_decision.md)

## 1. Reproduction and the original anomalies

We used the unchanged isolated R1 study build based on KARST 1.1.4 at `db9893c1fbe507201d1d0c5adc1b0d039f932b31`. The new solver runs outside the production package. Each comparison keeps the observations, ordered states, major membership, prior, eligibility, kernel, initial population model, bounds and history grid of the same physical input. No fitted result was replaced. Controls shared by multiple prior settings count once.

The 372 pilot fits cover 12 development datasets, 33 controls, 240 Oracle candidates and 99 Adaptive B/C/D candidates. Seven priority fits and seven distinct controls were checked before expanding to the other 358. The [earlier W2 review](REP_OL1d_warning_review.md) reproduced for all seven priority fits, each with 42 probes and 84 fields. The largest scaled discrepancy was 2.27 × 10⁻¹⁵. S0 reproduced the stored 2,204 history records and all 372 choices. One original inner failure recurred in a nonwinning history of input 249. We retained its incomplete profile. The largest absolute gap of 3.729 between the original posterior and optimizer-reported objectives across histories is a within-fit diagnostic. The original record and its replay agree.

Relative fitness is the fitted per-day rate after subtracting the count-weighted major-state mean. Observed states have positive total count. A material shift exceeds 0.01/day on any observed or major state. A material sign reversal also requires opposite signs. Rank sensitivity uses Spearman below 0.99 where defined. These are numerical diagnostics. They do not measure accuracy against biological truth.

| Pilot | Setting | Full S0 to S3 max observed /day | Max major /day | S3 verified | Finding |
|---|---|---:|---:|:---:|---|
| 21 | Oracle B2 | 0.104890 | 0.104890 | Yes | Major sign reversal. A rival at S3 scales moves a major state from −0.05025 to +0.14735/day. |
| 270 | Adaptive C1 | 0.004179 | 0.000746 | No | Projected gradient 0.430. Rank 0.948. A late rival at S3 scales changes an observed state by 0.24774/day and reverses its sign. |
| 301 | Adaptive B1 | 0.000869 | 0.000218 | Yes | A lower objective has little effect on observed states. The unobserved maximum reaches 0.06783/day. |
| 268 | Adaptive D2 | 0.255644 | 0.054965 | Yes | Original minimum eigenvalue 2.48 × 10⁻⁷. History changes from 11 to 1,000. Higher search budgets matter at the original history. |
| 339 | Adaptive B1 | 0.268054 | 0.033550 | Yes | Same history, budget reached. A fixed-scale rival at the S3 endpoint differs by 0.59876/day. |
| 138 | Oracle A4 | 0.000320 | 0.000250 | Yes | Original objective-reproduction warning. Small selected movement. |
| 294 | Adaptive D2 | 0.002278 | 0.000921 | Yes | Original objective-reproduction warning. Small selected movement. |

The first three rows are the previously unexplained warnings. All three had a better inner joint solution from an alternative start. Only 21 crosses the threshold when comparing the two full selections. Case 270 shows why a small selected change alone cannot clear a warning.

## 2. Four strategies and the conditional restart policy

S0 is native R1. S1 challenges its fitted scales with four latent starts per history. S2 uses four starting points for the scale search with ordinary latent optimization. S3 combines the scale search with multiple latent starts and tracks up to two modes. R begins with S0 and a four-start check at its selected history. It restarts across all histories using the first two S3 paths on a warning, failed verification, failed start, distinct cluster, sufficient joint improvement, or movement or rank flag. R is reconstructed from the same runs. The common search budget is 150 proposed scale points per path, allowing the final sweep to finish.

| Method | Verified /372 | Ambiguous winner | Winner at cap | History differs from S0 | CPU hours alone | Cost / S0 | Material vs S3, all /372 | Material vs S3, both verified |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| S0 | 331 | 44 | 0 | 0 | 3.46 | 1.00× | 30 | 8/329 |
| S1 | 343 | 42 | 0 | 13 | 6.36 | 1.84× | 21 | 7/339 |
| S2 | 357 | 91 | 14 | 18 | 40.00 | 11.57× | 14 | 5/356 |
| S3 | 359 | 75 | 10 | 22 | 135.16 | 39.08× | Reference | Reference |
| R | 358 | 32 | 3 | 17 | 16.31 | 4.72× | 8 | 6/356 |

All methods returned 372 full selections. Verification, ambiguity, budget and profile completeness are separate indicators and can overlap. The ambiguity diagnostic uses the paths each strategy actually checks. A narrower search can reveal fewer competitors. Costs include each standalone method's shared prerequisites. Summing these costs double-counts shared work. The matched instrumented S0 baseline is 3.46 CPU-hours. The earlier pilot used 3.66 CPU-hours.

## 3. What additional search resolves

At a fixed history and fixed log scales we select the qualified latent solution with lowest joint negative log density J. Across scales we compare replayed Laplace objectives L, preferring verified endpoints. L adds half the log determinant of the observed latent Hessian to J and subtracts the dimension constant. At 21 a competitor at S3 scales has ΔJ = +1.912 and a half-log-determinant change of −2.011, giving ΔL = −0.099. The two rankings can differ. The competitor remains diagnostic under the fixed-scale rule.

Endpoint checks include native acceptance, maximum latent gradient below 10⁻⁶, minimum eigenvalue at least 0.002, latent return distance below 0.001, projected scale gradient at most 0.05, and objective and determinant replay gaps at most 0.001. All 13 unverified S3 winners exceed the projected gradient threshold. No S3 winner fails the minimum eigenvalue or determinant threshold. Four S3 winners are on a scale boundary, compared with five for S0. Qualification does not establish a global optimum.

* **Latent starts.** At the original history and scales, 40 starts improve J by more than 0.001 on 18 inputs and move 13 winners materially. At S3's common winners there are zero lower-J or materially changed winners at 40 starts. Distinct material competitors within ΔL < 3 occur on 13, 15, 22 and 30 inputs at 4, 8, 16 and 40 starts. At 40, 17 show observed sign reversals. Fifteen inputs received eight additional starts. Two reveal further late discoveries, with no material winner changes.
* **Scale budgets.** Only the 14 anchors were checked at caps 300 and 600 at the original history. Both S2 and S3 change winning paths twice from 150 to 300. Only input 268 changes materially, by 0.18956/day observed and 0.02948/day major, with both endpoints verified. All paths have already terminated by 300, so 600 reuses them. The 358 other inputs have no such higher-budget test. Across all S3 cap-150 paths, 639 of 8,816 show a branch switch and 1,475 reach the budget. Path counts include histories that do not win.
* **Alternative histories and scale paths.** S3 has material alternatives on 142 inputs across histories and on 99 across starting paths within a history. The union is 179, with both competing endpoints verified on 147. These checks include nonwinning histories and use the common ΔL window or a qualifying same-point J improvement. They cannot be read as 179 changes of the final estimate, or as 179 distinct latent multimodal fits.

**The two counts of 30 describe different inputs.** Only seven inputs have both a material S0-to-S3 change and a material fixed-scale competitor at the S3 solution. Of 342 that agree within the movement threshold, 23 still have such a competitor. Thirteen of the 30 fixed-scale competitors occur on inputs where S3 verifies without a budget or endpoint ambiguity flag. These are reasons to investigate how much support the alternatives carry.

## 4. Sensitivity across the pilot

| Original group | Inputs | S3 verified | Material | Major | Observed reversals | Major reversals |
|---|---:|---:|---:|---:|---:|---:|
| Candidate-only warning | 22 | 13 | 8 | 6 | 4 | 2 |
| Candidate and control warned, candidates only | 12 | 11 | 8 | 8 | 7 | 4 |
| Warned control, counted once | 7 | 6 | 4 | 1 | 1 | 1 |
| Candidate without warning | 305 | 303 | 9 | 8 | 4 | 3 |
| Control without warning | 26 | 26 | 1 | 1 | 0 | 0 |
| Total | 372 | 359 | 30 | 24 | 16 | 10 |

In the 22 new warnings, the eight full changes are 21, 140, 267, 268, 278, 304, 330 and 339. Of these, 267, 278 and 330 remain unverified under S3. W2 reported four sensitive cases using challenges at the original history. N1 compares selected endpoints after all histories and a wider search. The two counts answer different questions.

The median maximum observed shift is 8.06 × 10⁻¹³/day. The maximum reaches 0.26805/day observed, 0.12796/day major, 0.28871/day unobserved and 5.29 original SD on the standardized measure. All 30 material changes also alter an observed pairwise contrast by more than 0.01/day, up to 0.30597/day. A common offset cancels out of a contrast. Observed rank falls below 0.99 in 29 inputs, including six outside the 30.

There are 20/41 shifts among warned fits and 10/331 among unflagged fits. All warned S0 endpoints fail verification. The observed differences describe sensitivity without establishing which solution is closer to truth. Eight of 329 jointly verified comparisons shift, two with sign reversal. Of all 30 shifts, 24 have a verified S3 endpoint. The 372 inputs share 12 datasets. These frequencies do not estimate prevalence in new datasets.

R triggers on all 41 warnings and 11 of 331 unflagged inputs. It has no material discrepancies versus S3 in those 52 triggered inputs, of which 38 verify under both strategies. Among 320 nontriggers, eight differ materially, including six of 318 jointly verified pairs. The eight are 13, 20, 80, 240, 243, 311, 326 and 349. At 326, a 0.05021/day difference persists even with both endpoints verified and neither a budget nor an ambiguity flag on S3. See the [case table](REP_OL1d_N1_tables.md) for all eight.

## 5. Complete workflow and decision

**History.** At the original history, S1, S2 and S3 move 11, 19 and 24 endpoints materially versus S0. Reopening history choice within S3 moves 17 endpoints relative to S3 at the original history. Of the 30 full S0-to-S3 changes, 18 coincide with a history switch and 12 retain the same history. These are overlapping contrasts. The native choice keeps the lowest eligible finite posterior L, including warnings. Restricting S3 to verified histories gives an eligible choice on 365 inputs and changes six selections. Seven have no verified history. This sensitivity analysis never replaces a native choice.

**Uncertainty and Adaptive A.** Conditional covariance and relative SD checks passed for all 1,860 method-input combinations. Independent block solves had maximum reported error 3.57 × 10⁻¹⁰ against a 10⁻⁷ tolerance. The largest absolute S3-to-S0 SD change was 0.264/day. These calculations condition on one history, scale vector and mode. They leave uncertainty between competing solutions unresolved.

For each of 33 controls, we recomputed the maximum absolute standardized residual M across all states with an infinite threshold. Across S0 and S3, five of 33 controls show an absolute change in M above 0.01 as a descriptive count. The maximizing state changes for controls 345 and 349. In 349, the same history yields two verified endpoints, L falling from 144.310 to 143.560 and M from 2.920 to 0.098. Its maximum observed fitness shift is 0.18459/day and its pairwise maximum is 0.23997/day. R does not trigger. The larger anchor budget changes the winning path but moves the endpoint only 0.000048/day. A numerical change can therefore affect the statistic used for future screening. No calibrated threshold or actual detection change was inferred.

**Next decision for Tao.** Keep L1 in development. Prioritize an isolated investigation that distinguishes competing latent modes at fixed scales from scale and history alternatives. Check whether a multimode Laplace calculation gives stable relative contrasts and uncertainty for genuine distinct modes. Examine scale and history sensitivity separately, including the nontriggered cases, before reconsidering the restart policy. Use the same checks on unflagged controls and candidates. More starts alone cannot resolve competing solutions with similar support. No follow-up experiment, 3,177 null screens, threshold freeze, 33 Adaptive A decisions, formal comparison, forecast or production change was initiated.

## Provenance and reproduction

The original design, rulings and plan were frozen before pilot access. Synthetic tests caught an extra-start trigger omission and incomplete rival reporting. Both were addressed in N1b before launch. The local summary was separately corrected and verified. See [audit](../log/N1_audit_b.md), [local check](../log/N1_audit_local2.md), [numerical controls](../log/N1_numerical.md), [anchor ruling](../log/N1_anchor_review.md), [analysis](../log/N1_analysis.md) and [RED accounting](../log/N1_RED.md).

All compute and collection jobs completed successfully. The three paired monitors were stopped after their arrays finished. Plan 25447385, first input 25447397, anchors 25449616, first collection 25450420, remaining 25450463 and final collection 25452423. Monitors 25447398, 25449617 and 25450464 ended after their arrays. The first input used 29.07 GiB of 32 GiB and exceeded its three-hour estimate. Independent [resource review](../log/N1_resource_review.md) raised later worker allocations to 128 GiB with no change to solver code. Peak measured memory was 29.66 GiB. Measured work inside the 372 task bodies was 187.65 CPU-hours. Scheduler CPU usage was 188.21 hours, including diagnostic work and collections. Worker allocation was 191.46 hours plus 10.12 separate monitor hours. Zero execution failures. The single unavailable history is a model outcome.

The independent review reconciled all 1,012 tabulated values and replayed the complete output byte for byte, SHA-256 `a18f28e9d16a515106cafb699520f45595c6acb651085f599c85f904240a560f`. All [31 public source fingerprints](../log/N1_20261215/public_after.log) matched the [prior manifest](../log/OL1d_20261215/production.sha256) before and after N1. The [main log](../log/MAIN.md) records the coordinator and role assignments. The planned model and effort allocations were used for the named reviews, solver implementation, validation, RED operation and analysis. The coordinator also implemented the transport, scheduler, local summary and report tables.

The [study release](../log/N1_20261215/N1b.sha256), [local pins](../log/N1_20261215/N1b2.local), [transfer rules](../log/N1_transport.md) and [site command](../log/N1_20261215/resource_command.sh) document the unchanged compute environment and releases. Only the verified six-file summary was mirrored. Raw traces remain on RED. Reproduce the local output from the study root using the signed artifacts already present. The commands below perform no submissions.

```sh
set -e
for manifest in N1b.sha256 N1b2.local design.sha256; do
  shasum -a 256 -c "log/N1_20261215/$manifest"
done
Rscript --vanilla R/kn_n1_run.R read 6f5f822e1c60a1b7c9b4a3fbec8cd36c8b09af2fbe4fe62b0774754fbe5abe91 8db77d1e7c8a3111acd6a2cd24fef335ea25b078e2e08c44f8215de6350bcba0 8872e89975360da9d1e7880745435a61b3883165e7b38c2bfce80ac3d02bebc1 d7b80898ad057197a898b0a5d41fab298fc88fce991357c52be46b2b2f6d7888 all 3ec43bcc5ae92beb5d3e8273a7eafdcabfc7aff7579559b62dec59fc32023933 | cmp - log/N1_20261215/all_verified.log
python3 log/N1_20261215/tabulate_report.py | cmp - report/REP_OL1d_N1_tables.md
shasum -a 256 -c log/OL1d_20261215/production.sha256
```
