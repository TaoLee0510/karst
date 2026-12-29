# Pre-fitting pretreatment v2: abnormal fluctuations and their structure

User 2026-11-20 (after 12:10) confirms:
- The envelope of β ∈ [5e-5, 1e-2] is assumed;
- Choose to dominate and follow the normal process for the time being;
- Add the structured noise of "sampling by region" in the verification to measure how big this limit is;
- The direction of the noise process (P5) is "external estimation φ + negative binary fitting".

This document is written in 2026-11-20 12:30 EST, before any calculation. Don't change it after that; if you need to correct it, write it in the "Correction" section at the end of the text.

## The user's idea

When there are only two time points, do pre-processing first.
- Mismatch and other factors cannot be distinguished: follow the normal process, β is fixed as the default value.
- Can be separated: follow the noise process.

**See:** At the second point in time (especially during the short interval), the proportion of karyotypes increases or decreases far beyond the expectation of "neutral + only relying on mismatch". The reason is either a strong change in fitness or a sampling error.

**Discinming basis:**
- Assuming that the missegregation rate is extremely high, there are still a large number of abnormal fluctuations in the karyotype, which is likely to be a sampling problem.
- The real choice will produce a group of new karyotoids with similar fitness and continuous in the karyotype space, and the abnormality is fragmented.
- The sampling error is isolated.

## P1 ABNORMAL (EACH Dataset, TWO TIME POINTS t0, t1)

**Expectations of neutral + mismatch:**
- **Single split:** The probability of subcell transfer of each chromosome is the same as KARST (`chromosome_transition_probability`): m ~ Binomial (c, β) in the copies of c, and each copy of the wrong score enters the subcell with the probability of 1/2.
- **The number of splits in the interval:** When it grows exponentially, the number of divisions of the ancestral lineage of a random cell in the time t is approximately Poisson (2ρt). So the transfer of the interval Δt is

  P = Σ_m Pois(m; 2ρΔt) · K^m

  Here, it is calculated independently according to the type of chromosome and multiplied (ignoring the correlation of the time of division shared by different chromosomes), and the upper limit of the number of copies is taken from the maximum observed value + 4.
- **Splitting rate ρ:** 1/ days for simulation (same as fit); Salehi uses 1/ days, and reports 0.141/ days; NUMBAT uses 0.141/ days.
- **β Grid:** β Take the logarithmic equidistant 13 values on [5e-5, 1e-2].
- **Expected proportion:** For each β, q_k (β) = Σ_j p0_j · P (j → k), p0 is the frequency of t0 sample; q The variance caused by t0 sampling is (Σ_j p0_j P_jk ² − q_k ²) / n0.
- **Envelosage:** q_max_k = max_β q_k(β), q_min_k = min_β q_k(β).
  - The karyotype that is not in the t0 sample, q_max plus 3/n0, that is, the 95% upper bound of zero count, represents the possibility that it exists in t0 but has not been measured.

**Standardized residual z:**
- **Raise:** WHEN x1_k ≥ 5 AND x1_k > n1 · q_max, z = (x1 − n1 · q_max) / √(n1 · q_max (1 − q_max) + n1 ²· Var (q) at β of q_max at ZX).
- **Reduce:** When k appears in t0, n1·q_min ≥ 5 and x1_k < n1·q_min, the ratio is the same as q_min.
- **The rest:** z = 0 (in the envelope).

**Abnormality and excess:**
- Abnormality:|z| > 3.
- Excess ratio A = [Σ increased (x1 − n1·q_max) + Σ decreased (n1·q_min − x1)] ÷ n1.

## P2 structure (whether adjacent karyotypes are in the same direction)

- **Node T:** The testable karyotype, that is, x1 ≥ 5, or appears in t0 and n1 · q_min ≥ 5.
- **Edge: ** A karyotype pair with a copy number of L1 distance of 1 in T.
- **Statistics:** Moran's I = (|T| / |Edge|) · Σ_ EDGE z_a · z_b ÷ Σ_T z².
- **Zero distribution:** z randomly replaces 999 times in T, p = (1 + replacement I ≥ the number of observations I) / 1000. The seeds are fixed.
- **Report only:** Among the abnormal karyotypes, there is another proportion of co-directional abnormal karyotypes within 2 steps, and its replacement expectations.

## P3 judgment (predetermined threshold)

| results | Condition | Process |
|---|---|---|
| No obvious abnormality | Abnormal karyotype < 3, or A < 0.05 | Normal process, default β |
| Can't judge | Edge < 10; or the following two are not satisfied | Normal process, default β |
| Choose to dominate | p < 0.05 | Normal process (temporarily) |
| Sampling dominates | p ≥ 0.20 and abnormal karyotype ≥ 5 | Noise flow (P5) |

## P4 Simulation Verification

**Basic data:** The two time point inputs of β research (the first and last two time points of the e group, C2), a total of 1344 datasets.

**Inject noise:** Each dataset is injected once, and the seed is determined by the name of the dataset. The two Time points are injected independently, and then multiple samples are re-sampled according to the number of original cells.
- **Independent excessive discrete:** p' ~ Dirichlet(α·p_obs), α = (n − 1)/(φ − 1) − 1, φ = 5, 20.
- **Sample by region:**
  - Each observed karyotype is attributed to t0, t1 the closest one of the 5 karyotypes with the most total L1, forming a "clone family";
  - Each family is multiplied by a common factor exp(N (0, σ ²)), σ = 0.5, 1.0, and then normalize.
- **Inject the object:**
  - e3 Inject all four types;
  - e1 and C2 inject φ = 20 and σ = 1.0, only report.

**All must be satisfied through:**
1. e3 (neutral, no injection): judged to be sampling-dominated ≤ 10%.
2. Selective e1, e2, e4, C2 (no injection) merger: judged to be sampling-dominated ≤ 10%.
3. e3 + independent excessive discrete φ = 20: judged as sampling-dominated ≥ 70%.

**Report only:**
- The result of φ = 5;
- When sampling by region, it is judged as a selection, sampling, and the ratio that cannot be judged (this is the limit to be measured by the user);
- The results of e1 and C2 injected with noise;
- According to the number of cells at each time point (200 / 1000), interval, and the results of each set.

## The Day After

- **P4 through:** Use Salehi (277 track; 1/ day mainly, 0.141/ day also report) and NUMBAT, report:
  - The determination and distribution of each cell line and each cancer type;
  - Determine whether the parallel spectralogy is consistent;
  - What are the sampling-dominated datasets?

  Then write the P5 scheme: estimate φ with the residual of the unstructured part, and then fix φ with negative two-term fitting.
- **P4 does not pass:** Write a report and stop.

## rules

- The code is in `dev/realdata/noise/`, do not commit; the package is not changed, only read data.
- HPC: xxlarge, overtime monitoring for small QOS, 3 days; additional parameters are separated by colons.
- After writing `report_v2.md`, stop and wait for the user.

## Pre-explained restrictions

- **Sampling by region may be misjudged as a choice.** A region is usually a whole clone family, and its sampling error is also fragmented in the karyotype space. P4 will measure the proportion of this situation judged as "choice".
- **The missegregation rate of simulation is low, and the new karyotype caused by selection has few close relatives.** In the simulation, β is mostly 5e-5, a new clone with selective amplification. Its kin-nucleotype rarely reaches 5 cells. The abnormality may appear isolated and be judged as "sampling". This is exactly what the 2 standard needs to be tested. C2 (β_sim 1.5e-4–1.5e-3) is closer to the high CIN situation imagined by the user, and it is reported separately.
- **The rest of the effects:**
  - Splitting rate affects envelope width: overestimating ρ will make the envelope wider, judging that there are more "no obvious abnormalities", which is conservative.
  - It is approximate to calculate the transfer independently according to chromosomes.

## Correct
