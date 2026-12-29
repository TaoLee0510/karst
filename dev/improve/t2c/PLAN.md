# The third time of the 2 item: only make a robust judgment within the scope of ×1–×4, and test on v8

**Write down:** 2026-11-21, before summarizing any data according to the new rules.

**User confirmation:** 2026-11-21 about 01:25, "Confirm, all according to your suggestions". The content of confirmation:
1. v8 plus real ×2, a total of 8000 datasets;
2. A ′ Judged According To e1, e2 And C2 Respectively, e3 Is Only Controlled By C;
3. C only total ×1, ×2, ×4, ×16 only report;
4. Automatic execution: v7 select candidates → generate v8 if passed, fit, judge → stop writing reports; stop report directly if v7 passes.

**Reason:** The after-the-fact inspection of t2b (`../t2b/report.md`) shows that β is stable when the difference of 4 is close to "known β", and the difference is invalid when the difference is 16.

**Rules:** Do not change the package, do not commit, library karst_6ae2a24 (1.1.3). Each task is fit once, xxlarge, and each array is equipped with extra-time monitoring.

## Decide

- **Threshold:** Follow the t2b frozen `results/improve/t2b/thresholds.rds`, and do not recalculate.
  - P ′: δ is divided into 24 layers according to distance × cell number file × interval file;
  - Z ′: c is divided into 3 layers according to distance.
  - The definition of cell number and interval is the same as t2b.
- **Benchmark:** Only look at ×1 (β = 5e-5) fit, and the node that exceeds the threshold is judged according to the symbol of the estimated value.
- **Steady:** ×1 and ×4 (β = 2e-4) both fits above the threshold, and the symbol is the same. ×4 The dataset that failed to fit has not been determined robustly.
- **Right or wrong:** The direction is the same as the ground truth and \|Ground truth\| ≥ 0.005/ days, the calculation is correct; otherwise the calculation is wrong. The judgment of e3 is wrong.
- **Indicators:**
  - Misclassification ratio = misclassification ÷ judgment number (when the judgment number is 0, it is written as 0);
  - Check power = in \|Ground truth\| ≥ 0.02/ The ratio of the right in the nodes of the day;
  - e3 judgment ratio = number of judgments ÷ number of nodes.
  - It is calculated after adding up the nodes.

## Standard (only within the scope of ×1–×4)

| Standard | Demand |
|---|---|
| A′ | e1, e2, C2 respectively: real ×4 (v8 also has ×2), the misclassification ratio of robust judgment ≤ the misclassification ratio of the benchmark when the same design ×1 + 0.05 |
| B | e and C2 respectively: when real ×1, the detection power of stable judgment ≥ 0.8 × benchmark |
| C | e3: Real ×1, ×2, ×4 total (only ×1 and ×4 on v7), the ratio of robust judgment ≤ 5% |

Real ×16 does not enter the standard, only report.

## v7 (Development): Select Candidate

- Use the existing ×1 and ×4 to fit (`results/improve/fits/sim/`), use both halves, and summarize the judgment of P ′ and Z ′ according to the two gears.
- When both pass, take ×1 with high detection power (the total of the two categories); take P ′ when it is the same.
- Don't pass, stop and report, don't do v8.

## v8 (inspection)

**Data:**
- The generator and structure are the same as v7; the script is in `../v8/`.
- 10 landscape: λ 0.2, 0.4, 0.8, 1.2, 1.6 each 2, seed 141001–141010.
- True missegregation rate **×1, ×2, ×4, ×16**, with e1, e2, e3, C2 all crossed, 5 kinds of cell number combination.
- e set 6400, C2 1600, a total of 8000 datasets.
- Isolation inspection: v7 is also counted as past data; there should be 120 truth files in this round (e set 40, C2 80).

**SIT:**
- All datasets are ×1 and ×4, a total of 16000 times.
- The dataset of real ×2 is fitted again in ×2, a total of 2000 times, as a reference to "known β", only reported.
- Set the same as the 1 time.

**Judge:**
- The selected form and threshold are frozen.
- e1, e2, C2 all have to go through A ′ (real ×2, ×4), e, C2 all have to go through B, and e3 need to go through C.

## Only report

- Real ×16 (out of scope) grid;
- Comparison between real ×2 and "known β" (×2 fit);
- Grid by wavelength and number of cells;
- Landscape whole group bootstrap interval, 2000 times;
- The directional consistency rate and judgment of Salehi parallel spectrum (existing ×1, ×4 fitting).

## Output

- Code: `dev/improve/t2c/`, v8 for generation and fitting `../v8/`.
- Progress: `dev/improve/t2c/README.md`.
- Report: `dev/improve/t2c/report.md`.
