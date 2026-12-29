# O-L1d-N4 | Small residual scales in B1

**Keep the lower bound at 0.0001.** Broad-component switching explains much of the conditional peak structure on these fixtures. Independent search still changes the bank. Current joint estimates cannot certify the integrated contribution of those additional peaks. All quantities below are artificial and specific to the stated settings.

## M2 and M3. Conditional mechanism and restart coverage

Use the [B1 responsibility and corrected proposals](../R/kn_n4_modes.R) and the [physical target](../R/kn_n4_sparse.R). For each residual r, divide 0.05 times the broad density by the complete two-component mixture density at r. At a mode, classify a state as broad when its responsibility exceeds 0.5. Keep the continuous responsibility for integration. This binary pattern is a diagnostic. Broad residuals are not a new latent population.

R3-D used 4, 8, 16, 40 and 80 nested starts per bank, two construction banks A and B and an independently seeded challenge C at seven locations for each size. See [210 nested search records](../log/N4_20261216/final/starts.tsv), [14 unions](../log/N4_20261216/final/modes.tsv) and [individual modes and backward links](../log/N4_20261216/modes/run.log). The four problem locations reproduce N3 exactly. Each maximizer qualified at its own scale triplet.

| States | Location | log σ₄ | A/B plus forward continuation | With C | Distinct broad patterns | Largest fitness range across modes per day |
|---|---|---:|---:|---:|---:|---:|
| 12 | 2 | −9.19616 | 19 | 26 | 26 | 0.35579 |
| 12 | 3 | −8.64479 | 32 | 38 | 38 | 0.35579 |
| 32 | 2 | −9.20824 | 29 | 43 | 43 | 0.20521 |
| 32 | 3 | −9.08963 | 37 | 52 | 52 | 0.17959 |

There were 3 or 4 modes at each of the ten other locations and no C additions there. Of 145 single reverse transports, 13 at size 12 and 8 at size 32 returned outside the preceding bank on the 3-to-2 step. These are unmatched **returns**, potentially duplicating each other or C. Do not add them to the union as unique discoveries. The one-to-one patterns among found modes support discrete switches as a mechanism. They do not identify all possible allocations or their probabilities.

The main non-centered block SMC used five moves after each nonterminal reset. It rotated the fifth move across single, pair and bank proposals. At 4,096, the 12-state B1 streams had one reset each. The 32-state B1 streams had 1, 2, 1 and 1. Consequently the four-stream runs attempted 16,384 single switches per size, zero pairs at 12, 4,096 pairs at 32 and **no bank switches at either size**. Accepted moves changed the broad pattern 70 and 28 times for singles and 11 times for pairs at 32. None switched multiple labels at once. The main AIS runs used the fitted-anchor bank. Out of 32,768 bank proposals per size, 187 and 255 changed a pattern, including 14 and 11 multi-label changes. Pair selection used fixed residual correlations under the reference. Some were nearly zero. The [attempt and flip counts](../log/N4_20261216/final/flips.tsv) distinguish an idle mechanism from a rejected proposal. The fixed-triplet AIS probes did reach the bank at all four locations but changed patterns only three times in 131,072 bank proposals.

### Same targets, different visited regions

Each [fixed-triplet run](../R/tests/kn_n4_fixed.R) uses the same triplet and physical density as the corresponding N3 diagnostic. The latent reference centers on the first retained mode and the corrected bank proposals can use all A/B plus transported modes there. C never enters proposal construction. Restore log depth by a conditional gamma draw. Allocate softly with the N3 full-coordinate Hessians and local-volume weights. Repeat the allocation with equal center weights. The [32 stream records](../log/N4_20261216/final/fixed.tsv) preserve soft mass vectors, ambiguous mass (largest responsibility below one half), evidence, conditional removal effects, component ESS and founder concentration. The conditional tests are single-dose diagnostics.

* N4 estimated just one mode at or above 1% in **every** stream. The 32 C-only estimates spanned 0.0131%–0.1895%, or 0.2478%–0.8674% with equal center weights. Nineteen streams met the terminal weight and represented-component ESS tests. A nearly exclusive assignment can still miss another basin.
* The [N3 union proposal](../log/N3_20261215/final/challenge.tsv), which deliberately drew around C as well, estimated 8.05%–34.33% at 4,096. Only 1/32 passed those weight and component tests. Neither range is a confidence interval or a reference truth.
* To isolate arithmetic, [replay](../R/tests/kn_n4_same_draw.R) N3 stream 8 at each location, making the same draws in the same increments at 256, 1,024 and 4,096. Evaluate them using N4. The maximum [scaled log-density discrepancy](../log/N4_20261216/final/matched_levels.tsv) was 6.36 × 10⁻¹¹. The relative fitness differences were zero at the saved precision. [All twelve sets of diagnostics](../log/N4_20261216/final/common.tsv) reproduce the N3 results within tolerance. At 4,096 the four conditional C-only estimates were 11.09%, 11.59%, 21.67% and 22.90%. Only the first passed the weight checks. Removing C there shifted a 95% endpoint by 0.01393/day, above tolerance. This flags potential conditional sensitivity. It does not quantify integrated bias.

These results localize the conflict to sampling support on the tested draws. A conditional coverage bound is unresolved. No weighted sum of four fixed locations represents the continuous joint posterior. Unvisited mass cannot be set to zero.

## M1 and M4. Regional and lower-bound sensitivity

All main estimates retain the full box. In a separate [stratified check](../R/tests/kn_n4_regions.R), draw within each σ₄ band from its normalized conditional reference. Keep the original unnormalized target and sum the four estimated regional integrals. Normalize those integrals to obtain regional probabilities. Combine the weighted CDFs and invert once for the mixture endpoints. The same pooling reconstructs first and second moments, checked on every supported decomposition. These tests used 1,024 and 4,096 particles **per band per stream**, four streams. They have four times the raw particle count of an unrestricted run at the listed N.

| States and arm | 0.0001–0.0002 | 0.0002–0.001 | 0.001–0.01 | 0.01–0.5 | Four-stream log-integral range | Endpoint range/day |
|---|---:|---:|---:|---:|---:|---:|
| 12 block SMC | 0.337% | 5.663% | 44.517% | 49.483% | 0.0699 | 0.0345 |
| 12 AIS | 0.341% | 5.889% | 43.451% | 50.320% | 0.0915 | 0.0326 |
| 32 block SMC | 0.269% | 4.924% | 37.470% | 57.338% | 0.0694 | 0.0171 |
| 32 AIS | 0.257% | 4.293% | 36.958% | 58.492% | 0.0803 | 0.0750 |

These [stratified estimates](../log/N4_20261216/final/stratified.tsv) all fail the 0.005 log and 0.01 endpoint spread gates. Under the four pooled estimates at 4,096, restricting the original joint density to higher lower bounds yields the following descriptive maxima over three observed states and both sizes and methods.

| σ₄ floor | Estimated excluded mass | Max mean shift/day | Max sign-probability shift | Max endpoint shift/day |
|---|---:|---:|---:|---:|
| 0.0001 | 0 | 0 | 0 | 0 |
| 0.0002 | 0.257%–0.341% | 0.0000312 | 0.000584 | 0.000119 |
| 0.0005 | 1.569%–2.202% | 0.000153 | 0.003329 | 0.000138 |
| 0.001 | 4.550%–6.229% | 0.000626 | 0.009912 | 0.000582 |

A small observed change within a sampled population cannot exclude bias shared by both restricted and unrestricted estimates. In particular, raising the floor to 0.001 removes an appreciable probability in these runs. Preserve all original prior boundaries.

[Regional output](../log/N4_20261216/final/regions.tsv) uses 1–4 for individual bands, 5–8 for increasing floors, and 9–12 for removing one entire band. Each supported row reports within-subset fitness mean, variance, positive probability and endpoints, weight ESS, founder ESS and shifts. Missing conditional statistics indicate absence of observed support. Also see [individual band runs](../log/N4_20261216/final/stratum.tsv) and [state-wise broad probabilities](../log/N4_20261216/final/broad.tsv).
