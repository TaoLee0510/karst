# Amendment 1 to the KARST sparse landscape accuracy plan v1.3.1

**29 December 2026.** Parent: [the plan](PLAN_KARST_SPARSE_ACCURACY_20261229_v1.3.1.md) (sha256 in `config/refs.tsv` of the code tree). The parent file is not edited. Where the two differ, this page holds.

## 1. Decisions by Tao, 29 December 2026

| No. | Decision | Consequence |
|---|---|---|
| A1 | **The baseline is commit `db9893c1fbe507201d1d0c5adc1b0d039f932b31`**, not `6e8167c4` | `BASE` in section 1.1 and everywhere else. `R/`, `src/`, `DESCRIPTION` and `NAMESPACE` of the checkout equal it. Against `6e8167c4` only `R/alfak-compat.R` differs within `R/` and `src/`: the argument `seed` of `as_alfak()` and `alfak_compat()` and the record `rng`. No fitted value depends on it. The KARST-next builds used for old records are made from it |
| A2 | **The candidate of line UA joins as a comparator** (method `UAC`): the repaired forecast on the new trend, code `G3` in that line | Same inputs, seeds, engine and scoring as `R2`. It is never ranked, selected or part of the 136 confirmatory hypotheses. Stored records are used where their input hash agrees; missing ones are computed |
| A3 | The two drafts of line UA (one-time test, package change) are on hold | Nothing of this study reads or changes them. The separate reading of `balance_level = "free"` is dropped; arms M10, M11, M10s and M11s cover the option |
| A4 | G0 runs by the step table given to Tao on 29 December 2026 (stages 1 to 5) | Stop at the end of G0; Tao then decides on G1 |

**Limits of `UAC`.** The patch of its trend accepts two time points only. With more time points its rows carry `unsupported_K` and are not extended. Its forecast exists only where a map can be made, as for `R2`. It was chosen by Tao against the verdict "does not pass" of its module; every table that names it says "comparator".

## 2. Corrections of the parent plan

| Place | Parent says | Read instead | Source |
|---|---|---|---|
| Section 0, row 1 | 119/754 and 237/1,080 missing K0 predictions | 119 of 754 is right. Of the 237 coupled data sets, **223** have no default forecast; for **14** it exists, but the true population was not kept on any forecast day | `ERRATA_UA_20261229_Ver3.md`, row 9 |
| Section 0, row 1 | losses of 0.074 and 0.106 against the neutral reference | The intervals decide: own landscapes −0.074 is **not decided**; coupled −0.106 is behind | `REP_UA_stage2B_Ver2.md` |
| Section 2.1, inventory invariant | an analogue may be made where the partition permits | **No analogue is made.** The 14 `sealed_only` conditions (8 T and S rows, 6 M-X rows) get the disposition `blocked_by_split`. At most 61 of the 75 conditions of the constructor can be run, and no statement "all historical landscapes" is made | Tao, 29 December 2026 |

## 3. Additions

1. **Results by rate.** G1 to G5 judge group A over the rates lit1, lit2 and lit3 together. Every gate table also lists each rate alone, above all lit1 (1.1e-4), the rate nearest the default. Reason: in line UA a free cloud level lowered wrong signs on large steps from 30.6% to 13.2% over the own landscapes but raised them from 9.4% to 13.8% at lit1 (`REP_UA_BAL_Ver3.md`; 3 base landscapes, development data already used). These rows inform; they add no pass rule before G1 is planned.
2. **Not independent evidence.** The numbers of line UA rest on families that are also in E and D. They are shown as earlier evidence and never counted as a confirmation.
3. **Compute rules in force** (Tao): no CPU-hour limit and no approval of resource reports; estimate before, record actual use after, tell Tao what was submitted. One fit per task, no array throttle, qos xxlarge, one CPU, an add-hours monitor in qos small for every job. On the login node only submission, queue queries, short single-core checks and file sync.
4. **Bundling of short tasks** in the all-landscape comparison needs Tao's word before that stage.
5. **Models.** No Fable agent; Opus 5.6 at high effort takes that tier.
6. **Place on RED.** The two folders of the study stand beside the KARST-next folders in `/share/lab_crd/taoli/Project/karst_dev/`, outside the karst clone, which is of 21 November 2026 and is not touched. `OLD` on RED is `karst_next_20261205_1433_main`, read only.
7. **Git.** Code, configuration tables and `PLAN*.md` can be tracked; results stay out. Commit and push only on Tao's word, without Claude attribution.

## 4. Unchanged

All other sections of the parent plan, in particular the scoring contract (section 3), the guards and endpoints (section 12), the fixed missegregation rate and the ban on the historical sealed set and on real data.
