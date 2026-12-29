# Retry the 2 item: test on v8 according to the robustness judgment of the e3 noise level threshold

**Write down:** 2026-11-21, before calculating any threshold.

**User confirmation:** 2026-11-21 about 00:55, "Confirm, all according to your suggestions". The content of confirmation:
1. The threshold takes the 95% quale of e3 noise;
2. Two candidates P ′ and Z ′ are selected on v7;
3. Standard A, B, C;
4. Automatic execution: v7 set the threshold and select the candidate → if passed, generate v8 and test → stop writing the report; stop the report directly if you don't pass on v7.

**Reason:** The 1 time (`../report.md`) used the fixed threshold 0.02/ days, and half of the development did not pass. The node of 72% in e3 exceeds this threshold, indicating that it is much smaller than the estimated noise; the upper limit of 10% is also unrealistic.

**Rules:**
- Do not change the package, do not commit, library karst_6ae2a24 (1.1.3).
- Each task is fit once, xxlarge, and each array is equipped with extra-time monitoring.
- The results are placed in HPC `results/improve/t2b/` and `results/improve/v8/`.

## Data division of labor

- **v7 (development):** The existing 36000 sub-fitting (`results/improve/fits/sim/`) is used for both halves, which is only used to determine the threshold and select candidates.
- **v8 (Inspection):** New simulation, only judge once.
  - 10 landscape (λ 0.2, 0.4, 0.8, 1.2, 1.6 each 2), seeds 141001–141010;
  - Missegregation rate ×1, ×4, ×16, all crossed with e1, e2, e3, C2, 5 species cell number combination;
  - e set 4800, C2 1200 dataset;
  - Three-speed β, a total of 18000 times fit, set the same as 1 times;
  - The script is in `../v8/`, which has been prepared in the 1 subprogram.
  - The isolation check is the same as v7, and v7 is counted as past data; there should be 90 truth files in this round.

## Threshold (calculated from e3 and ×1 fitting of v7)

**Data:** The dataset of e3 and the real multiple ×1 in v7 (both half are used) is the node in the ×1 fitting: the distance from 0–2, and `available` is true.

**Layered:**
- Distance: 0, 1, 2;
- Cell number file: take the smaller end of the two time points and return it to the nearest file according to the logarithmic scale.
  - 50（< 70.7）、100（70.7–141）、200（141–316）、500（≥ 316）。
  - The 5 combinations of v7 and v8 are respectively: 50/50 → 50, 200/200 → 200, 500/700 → 500, 100/3000 and 3000/100 → 100.
- Interval: ≤ 60 days are short, > 60 days are long.

**Two candidates:**
- **P′: ** δ_s = s layer \|Estimated value\| The 95% quinox, s is distance × cell number file × interval file, with a total of 24 layers. Judging conditions \|Estimated value\| ≥ δ_s. When there is no node in a layer in e3, use another interval with the same distance and the same cell number.
- **Z′: ** c_d = distance d on \|Estimated value\| The 95% pertial of ÷ sd is only used for sd finite nodes greater than 0. Judging conditions \|Estimated value\| ÷ sd ≥ c_d.

## Judgment rules

- **Benchmark:** Just look at the ×1 fitting, and the nodes that exceed the threshold are judged according to the symbol of the estimated value.
- **Steady:** ×1, ×4 and ×16 all three-speed fittings exceed the threshold, and the symbols are the same. There is a fitting failure in any of the three gears, and the dataset has no robust judgment.
- **Right or wrong:** The direction is the same as the ground truth, and \|Ground truth\| ≥ 0.005/ days, the calculation is correct; otherwise the calculation is wrong. The judgment of e3 is wrong.
- **Indicators:** Add up the nodes according to the grid of "source × real multiple".
  - Misclassification ratio = misclassification ÷ judgment number (when the judgment number is 0, it is written as 0);
  - Check power = in \|Ground truth\| ≥ 0.02/ The ratio of the right in the nodes of the day;
  - e3 judgment ratio = number of judgments ÷ number of nodes.

## Standard

| Standard | Demand |
|---|---|
| A | e, C2 respectively: when real ×4, ×16, the misclassification rate of steady judgment ≤ the misclassification ratio of the benchmark judgment of the same source ×1 + 0.05 |
| B | e and C2 respectively: when real ×1, the detection power of stable judgment ≥ 0.8 × the detection power of the benchmark |
| C | The ratio of stable judgment in e3 ≤ 5% (total real multiples of three gears) |

**v7 Selected candidates:**
- P ′, Z ′ use A, B, C respectively.
- When both pass, take ×1 with high detection power (the two categories combined); when it is the same, take P ′.
- Don't pass, stop and report, don't do v8.

**Judged on v8:**
- The threshold and selected candidates are frozen and will not be recalcued on v8.
- e and C2 must pass A, B, and e also need to pass through C.

## Only report

- The 1 form P (0.02/ day) is the control on v7 and v8;
- Grid according to design, number of cells and wavelength;
- Interval: landscape whole group bootstrap, 2000 times;
- Salehi parallel spectrum (`results/improve/fits/salehi/`, observation karyotype, according to the threshold of distance 0): direction consistency rate and judgment number.

## Output

- Code: `dev/improve/t2b/`.
- Progress: `dev/improve/t2b/README.md`.
- Report: `dev/improve/t2b/report.md`.
