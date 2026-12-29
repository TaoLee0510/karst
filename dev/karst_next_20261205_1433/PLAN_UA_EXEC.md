# Line UA: execution plan for the forecast-improvement plan of 2026-12-25

Written for Tao by a planning session (Opus 5.6, high), 2026-12-25. **Status: proposed. Not approved.** No agent is dispatched, no job is submitted, no code is written.

- **What it executes:** `../PLAN_FORECAST_IMPROVEMENT_CLAUDE_20261225.md`, sha256 `eb232735a22692db676938a93bb33abd7e19ea83b08f27bb7fef5a6a9f15cec9` ("the plan"). Definitions, rules, gates and pass lines stand there and are not repeated. This file says who does what, in which order, what is taken over from work already running, and where every file goes. Where the two differ, section 3 says so and why.
- **Paths:** relative to STUDY = `/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433` on the Mac. `<H>` = `/share/lab_crd/taoli/Project/karst_dev/karst_next_20261205_1433_main` on RED.
- **Read for it:** the plan; `PLAN_L2d_GAP.md`, its hand-off, briefs, code and logs; the transcript of the session "KARST-next L2d start prompt" (started 2026-12-25 02:06); parts of Amendment 4 and of `log/L2D_MAIN.md`; folder names on RED. No score table, no table with a `split` column and no stored record was opened.

Names: **GAP** = the approved plan `PLAN_L2d_GAP.md`, now being run by that session. **UA** = the work of this file.

---

## 1. What the plan asks for

Raise three accuracies of KARST on data with two sparse time points: direction, size of fitness differences, forecast. Order: measure where the forecast is lost (stage 1); repair the forecast side without tuning (2A-1); try the two forecast factors that need judgement (2A-2); verify on base landscapes not used for choosing (2B); only then change the model, module by module (3); recompute and audit (4). The plan's own approval releases stage 0, stage 1, P1 to P3 and steps 2A.1 to 2A.4.

---

## 2. What is already being done, and how UA joins it

The running session executes GAP. **GAP is the core of the plan's stage 1**: the same four new forecasts, the same exact split of the gap, the same 50% line.

State at 2026-12-25 02:14 EST: code written; tests passed except one job still running (25934205, no failure so far); the independent audit started at 02:07 and has no verdict yet. No new forecast of GAP exists and nothing is scored.

| Step of the plan | Already covered by | State | What UA does |
|---|---|---|---|
| 1.1 spec, the four members | `PLAN_L2d_GAP.md`, `briefs/L2D_GAP_1.1.md` | frozen | takes it over; writes a supplement only |
| 1.2 code: `T-start`, `T-map`, `N-map`, `K-filled`, split, scorer | `R/kn_l2d_gap_*.R`, `hpc/l2d_gap_*.sh` | written, code list v2 | sources it unchanged after the freeze |
| 1.3 audit | GAP 1.3 | running | nothing |
| 1.4 pilot of 80 sets, stored `T`, `N`, `K0` come out again | GAP 2.1 (80 sets, 24 × 3 remakes) | waits for test and audit | nothing |
| 1.5 main run, about 3,300 sets × 4 | GAP 2.2 (3,308 × 4 = 13,232) | not started | nothing |
| 1.5 missing `N` of `stage C` | **Amendment 4, done 2026-12-24**: 3,960 of 3,960 | done | nothing; 540 CPU-hours fall away |
| 1.6, 1.7 score, recomputation, report, number check | GAP 3.1 to 3.4 | not started | nothing |
| G1 | GAP 3.5 | not started | one joint stop: GAP's report and UA's supplement together |

**Not covered by GAP, so UA makes it (the "stage 1 supplement"):**

1. `N-g0` and `N-map-g0` on the 360 pilot sets, and the second identity (level + support + values).
2. `K_h` and `C_M` for `K0`, `N`, `T` and the new members, from stored records.
3. The two side tables: nine designs; horizon over training interval.
4. The axis-I error profile, six items. Item 2 decides whether `F1c` enters.
5. `K-filled` for the 179 data sets whose map holds no starting cell (the plan's edge rule). GAP leaves them out. Shown beside; they cannot enter the split, because `K0` has no forecast there.
6. The reading "`stage C`, 15 old bases, five levels pooled". GAP reads each level apart; the plan's ladder uses the pooled set.

### Rules for working beside GAP

| Rule | Reason |
|---|---|
| UA never edits a GAP file, never writes under label `l2d_gap_20261224`, never submits through `hpc/l2d_gap_*` | GAP's code is hash-locked and its scorer runs once |
| UA code that sources GAP code is written only after GAP's freeze and names the final code list (v2, or v3 if the audit asks for changes) | otherwise UA would build on code that may still change |
| **The supplement's spec is frozen before GAP step 3.1 (scoring)** | afterwards its readings would be chosen with the scores in sight |
| One agent at high effort at a time over both sessions. GAP has the slot for 1.3 and later for 3.3; UA uses it in between | plan 4.1 |
| UA's main session reads the last entry of `log/L2D_MAIN.md` before each dispatch; GAP's session need not read UA's files | one direction is enough |
| Steps that write code form one queue over both sessions; GAP's fix round goes first | plan 4.1 |
| UA tells no number of GAP before GAP's recomputation agrees | GAP's rule |

---

## 3. Corrections to the plan from the check of files

| # | The plan says | Found | Consequence |
|---|---|---|---|
| C1 | `stage C` lacks `N` and the default arm (K16, Q4) | Both were made by Amendment 4 (closed 2026-12-24 22:59) | nothing to make; Q4 is settled |
| C2 | ten new coupled bases are "planned" (Q10) | They exist: 900 sets, all forecasts. Amendment 4 has scored `K0`, `N`, `T`, alfak and the decoupled forms on them, and GAP runs `K-filled` there | still usable for 3.S, but **not unseen** for `M2` (the decoupled forms) or `K-filled`; the 3.S report must say so |
| C3 | fit objects are not stored, everything must be refitted | True for the own landscapes. For the coupled sets the plug-in that made `K0` keeps the fit object (`keep_state = TRUE`, `R/kn_l2d_form_plugins_Ver2.R` line 48); the decoupled forms too, own and coupled. By the code; step 0.2 checks the records | 2A.2 refits only `pool3`, `bg-G`, `bg-MG`; `stage C` and most of `M2` start from stored fits |
| C4 | whether stored forecasts keep single runs is not known | They do: field `replicates` | adding 15 seeds to the stored 5 works |
| C5 | `pool3` may hold 4- and 8-point series | Very likely not: the counts of the frame divide by 9 designs and not by 11 | the 1,502 stands; step 0.2 checks it |
| C6 | 8, 7, 8 bases by rate not verified | Confirmed in `report/REP_L2d_stage4_Ver2.md` line 41 | none |
| C7 | DET's rules come from `sideline_alfak_lit4/speed/src/` on RED | Not found there. That folder holds alfak's *data simulator*; the forecast engine is `alfakR::predict_evo` at `f93b2d2` | source for DET: `<H>/build/alfak_src/alfakR_dev_f93b2d2.tar` (`src/abm_core.cpp`, `R/prediction_functions.R`) and the pinned library `lib_alfak_dev_f93b2d2` |
| C8 | an array above 1.5 times its estimate stops; ceilings per stage (4.1, 13, 14 item 9) | Tao's ruling of 2026-12-24: no CPU-hour limit and no such stop (`log/ruling_l2d_no_cpu_stop_20261224.txt`) | estimate before, record actual use after, tell Tao, go on. The numbers of section 13 stay as estimates |
| C9 | price of the `T-start` members 0.27 | GAP's tests measured 0.3 and 0.9 CPU-hours on two coupled sets, 0.07 to 0.1 on own sets | the GAP run may need several thousand CPU-hours; GAP's pilot gives the figure |
| C10 | the pilot draws 360 sets from the frame | Of 4,202 sets in the six main sets, 693 have no fitted map and 179 a map without a starting cell. At the strongest coupling 287 of 540 have a usable `K0` forecast | drawing rule needed: question E3 |

---

## 4. Order of work

Model and effort are the tier used **if** a step is delegated; short steps stay in the main session (Opus 5.6, high). "Slot" = needs the single high-effort slot.

### Wave 0. Starts on approval, beside GAP's audit, pilot and main run

| Step | Content | Model · effort | Waits for |
|---|---|---|---|
| 0.1 | Hashes, static check, split-guard check, sealed register, Mac disk; constants of plan section 17 into the ledger; start check | Haiku 5.5 · low; main session checks | approval |
| 0.2 | Inventory: the plan's list, plus C3, C5, and where O-L1d's 12 pilot fits are | write Sonnet 5.6 · medium; audit Opus 5.6 · high (slot); run Haiku 5.5 · low | 0.1 |
| 0.3 | Split into pilot and held-out; `ua_pilot_360.tsv` | write Sonnet 5.6 · medium; audit with 0.2 in one commission | 0.2, E3 |
| 0.4 | Note on existing options | write Sonnet 5.6 · medium; audit with P2 | 0.1 |
| 1.1s | **Spec of the stage 1 supplement; frozen before GAP 3.1** | Opus 5.6 · high (slot); second agent audits, Opus 5.6 · high | 0.2 |
| P2 | Mathematical note, initial state of risen majors | Opus 5.6 · high (slot); second agent audits | 1.1s frozen |

### Wave 1. After GAP's code is frozen; HPC runs beside GAP

| Step | Content | Model · effort | Waits for |
|---|---|---|---|
| 1.2s | Code and tests of the supplement | Sonnet 5.6 · high | 1.1s, 0.3, GAP freeze |
| 1.3s | Audit, freeze by hash | Opus 5.6 · high (slot) | 1.2s |
| 1.5s | Run: 720 pilot forecasts, 179 edge forecasts, `K_h` and axis-I readings. Nothing is scored | Haiku 5.5 · low | 1.3s; `K_h` of the new members waits for GAP 2.2 |
| P1 | Validity table of the first-order model | spec Opus 5.6 · high (slot); code Sonnet 5.6 · high; recomputation Sonnet 5.6 · medium | code queue free |
| P3 | Local quadrature on 12 fits | design Opus 5.6 · high (slot); code Sonnet 5.6 · high; run Haiku 5.5 · low | 0.2, code queue |
| 2A.1 | Spec of stage 2A | Opus 5.6 · high (slot); second agent audits | 0.2, 0.3 |

### Wave 2. Joint result of stage 1; preparation of 2A

| Step | Content | Model · effort | Waits for |
|---|---|---|---|
| 1.6s | Score the supplement once; recomputation by other code | Sonnet 5.6 · low; Sonnet 5.6 · medium | GAP 3.2 agrees |
| 1.7s | Supplement report and G1 note; number check | Opus 5.6 · high (slot, after GAP 3.3); Sonnet 5.6 · medium | 1.6s |
| 2A.2 | Code: fit export, `F1`, DET, propagation, scorer add-on | Sonnet 5.6 · high | 2A.1, code queue |
| 2A.3 | Audit, freeze | Opus 5.6 · high (slot) | 2A.2 |
| 2A.4 | Timing batch of 40 sets out of the 360; DET checks V1, V2. V2 prints only "20 runs closer: n of 40", no score | Haiku 5.5 · low; Sonnet 5.6 · medium | 2A.3 |
| **G1** | **Stop. Tao gets GAP's report and the supplement together and releases the main run of 2A-1** | Tao | all above |

### Waves 3 to 6. Each part only on Tao's release

| Wave | Steps of the plan | Changes against the plan | Ends at |
|---|---|---|---|
| 3 | 2A.5 to 2A.8 | none | G2A1 |
| 4 | 2A.9 to 2A.15 | 2A.13: default-arm `K0` and `N` are already there for all 360 sets; new are the two fits with other settings and the forecasts of the chosen configuration | G2A2 |
| 5 | 2B.1 to 2B.4 | default-arm references exist | G2B |
| 6 | 3.x per module, 3.S; 4.1 to 4.3 | `M2` uses stored fits; 3.S carries the limit of C2 | module gates, G3, G4 |

A new session starts after G1, G2A1, G2A2, G2B and each module gate, with a hand-off and a start prompt.

---

## 5. Where everything goes

### 5.1 Principles

1. **Everything of UA carries `ua` in its name.** Code `kn_ua_*`, shell `ua_*`, design notes `D_UA_*`, briefs and logs `UA_*`, reports `REP_UA_*`. No existing file is edited.
2. **Mac and RED use the same relative path.** Code and tables are written on the Mac and copied to `<H>` add-only (`rsync --ignore-existing`, dry run first). Records are written on RED and stay there.
3. **The Mac holds only** code, notes, reports and summary tables under 20 MB (2.4 GB free now).
4. **One label per run**, `ua_<part>_<date of first submission>`. A label is never overwritten; changed code means a new label.
5. **A delivered note or report is never edited**; the next version is a new file, `_r2` for notes and `_Ver2` for reports.
6. **The pilot/held-out column is called `ua_half`, never `split`.** The guard reserves `split` for development against sealed.
7. **Git:** no commit, no push without Tao's word. Under `dev/.gitignore` only code and `PLAN*.md` could be tracked; the rest stays local.

### 5.2 Plans, notes, briefs, logs (Mac; design notes and code lists also on RED)

| What | Path |
|---|---|
| The plan (unchanged) | `../PLAN_FORECAST_IMPROVEMENT_CLAUDE_20261225.md` |
| This file | `PLAN_UA_EXEC.md` |
| Design notes | `design/D_UA_STAGE1.md` (supplement), `D_UA_TRACK0.md`, `D_UA_P1.md`, `D_UA_INIT0.md` (P2), `D_UA_P3.md`, `D_UA_STAGE2A.md`, `D_UA_STAGE2B.md`, `D_UA_M4.md`, `D_UA_M2.md`, `D_UA_M3.md`, `D_UA_M1.md`, `D_UA_M5.md`, `D_UA_STACK.md` |
| Drafts of step 4.3 | `design/D_UA_CONFIRM_DRAFT.md`, `design/D_UA_PACKAGE_DRAFT.md` |
| Split tables | `design/tables/ua_split_bases.tsv` (base, group, stratum, `ua_half`), `ua_pilot_360.tsv`, `ua_cross_pilot.tsv`, `ua_cross_heldout.tsv`, `ua_tables_manifest.tsv` (sha256) |
| Briefs | `briefs/UA_<step>.md`, for example `briefs/UA_0.2.md` |
| Main log; log per agent | `log/UA_MAIN.md`; `log/UA_<step>.md` |
| Gate notes; Tao's answers | `log/G-UA-1.md`, `G-UA-2A1.md`, `G-UA-2A2.md`, `G-UA-2B.md`, `G-UA-M4.md` …; `log/G-UA-<n>_answers.md` |
| Machine-read gate files (PASS and hash) | `log/gate_ua_<part>.txt` |
| HPC estimates; actual use | `log/UA_hpc_estimates.md`; `log/UA_hpc_actual.md` |
| Constants | `isolation/LEDGER_UA.tsv` |
| Hand-offs; start prompts | `HANDOFF_<date>_<time>_UA.md`; `START_PROMPT_<date>_<time>_UA.md` |

### 5.3 Code (Mac, copied to the same path on RED)

| Part | Files |
|---|---|
| Shared | `R/kn_ua_lib.R` (labels, paths, readers through the guard), `R/kn_ua_score_lib.R` (words, side tables, `K_h`) |
| Stage 0 | `R/kn_ua_inventory.R`, `R/kn_ua_split.R` |
| Stage 1 supplement | `R/kn_ua_s1_tables.R`, `kn_ua_s1_task.R`, `kn_ua_s1_units.R`, `kn_ua_s1_score.R`, `kn_ua_kh.R`, `kn_ua_axis1_profile.R` |
| P1, P3 | `R/kn_ua_p1_validity.R`, `R/kn_ua_p3_quadrature.R` |
| Stage 2A | `R/kn_ua_fit.R`, `kn_ua_f1c.R`, `kn_ua_propagate.R`, `kn_ua_zsheet.R`, `kn_ua_shrink.R`, `kn_ua_s2a_tables.R`, `kn_ua_s2a_units.R`, `kn_ua_s2a_score.R`; `src/kn_ua_det.cpp` (new folder `src/` of the study, not the package's) |
| Stage 2B | `R/kn_ua_s2b_tables.R`; everything else is the frozen code of 2A |
| Stage 3 | `R/kn_ua_<module>_plugins.R`, `R/kn_ua_stack.R`; package changes only as `patches/ua_<module>.patch` |
| Recomputation (other author) | `R/kn_ua_recompute_s1.R`, `_s2a.R`, `_s2b.R`, `_s3.R` |
| Report figures and tables | `R/kn_ua_report_<part>.R` |
| Tests | `R/tests/test_ua_<part>.R`, `R/tests/kn_ua_test_lib.R` |
| Wrappers | `hpc/ua_settings.sh`, `ua_submit.sh`, `ua_array_task.sh`, `ua_job.sh`, `ua_test_submit.sh`: marked copies of `hpc/l2d_gap_*`, sha256 of the originals in the headers |
| Code lists with sha256 | `results_local/ua/code/code_set_ua_<part>_v<n>.txt` |

### 5.4 Results on RED: `<H>/results_hpc/ua/`

```
results_hpc/ua/
  ua_s0_<date>/      inventory/  missing_rows.tsv  level_ratio.tsv
  ua_s1_<date>/      tables/  forecasts/{Ng0,Nmapg0,Kfilledge}/<rate>/  kh/  axis1/  units_u1/  score_u1/  recompute_r1/
  ua_p1_<date>/      grid/  tables/
  ua_p3_<date>/      fits/  quadrature/  verdict.tsv
  ua_s2a_<date>/     tables/  fits/  maps/  draws/  forecasts/<arm>/<rate>/  det/<arm>/<rate>/  det_checks/{V1,V2,V3}/
                     zsheet/  units_u1/  score_u1/  recompute_r1/
  ua_s2a2_<date>/    as ua_s2a; plus abm20/  default_arm/
  ua_s2b_<date>/     as ua_s2a
  ua_<module>_<date>/  tables/  fits/  forecasts/  units_u1/  score_u1/  recompute_r1/
  ua_stack_<date>/   as a module
  ua_s4_<date>/      recompute_r1/
```

- Every label also holds `protocol_sha256.txt` (code list, tables, sources), `state/`, `usage/`, `failed/` and, where a stored number must come out again, `checks/`.
- One record per data set and arm: `<dataset_id>__fc__ua__<oracle|default>__<arm>.rds` with `.run.tsv` beside it (inputs and result by sha256), as in the study's `design/RECORD_SPEC.md`.
- Builds: `<H>/build/ua_det/`, `<H>/build/ua_<module>/{src,lib}/`. Slurm output: `<H>/log/ua/slurm/`; job list: `<H>/log/ua/jobs.tsv`.

### 5.5 Results on the Mac

| What | Path |
|---|---|
| Copied summary tables (under 20 MB in all) | `results_local/ua/<label>/` |
| Tables of a recomputation; audits; tests | `results_local/ua/recompute/<part>/`; `results_local/ua/audit/<step>/`; `results_local/ua/tests/` |
| Reports | `report/REP_UA_stage1_Ver1.md`, `REP_UA_stage2A1_Ver1.md`, `REP_UA_stage2A2_Ver1.md`, `REP_UA_stage2B_Ver1.md`, `REP_UA_<module>_Ver1.md`, `REP_UA_stack_Ver1.md`, `REP_UA_final_Ver1.md` |
| Figures (PDF and PNG) | `report/fig_UA_<part>_Ver<n>/` |

### 5.6 Stored records UA reads (read only, on RED)

| Records | Own landscapes | Coupled, 15 old bases | Coupled, 10 new bases |
|---|---|---|---|
| Fit of default KARST | `results/run2/fits/karst` (map only) | `results_hpc/l2d/l2d_cpl_20261220/fits/karst` (`L2d-U0`) | `results_hpc/l2d/l2d_a4new_20261224/fits/karst` |
| `K0` forecast, true rate | `results/run2/forecasts/karst` | `l2d_cpl_20261220/forecasts/karst` | `l2d_a4new_20261224/forecasts/karst` |
| `K0` forecast, default rate | `results/run2/forecasts/karst` | `l2d_a4cpl_20261223/forecasts/karst` | as above |
| `N` | `results/run2/forecasts/ref_neutral` | `l2d_a4cpl_20261223/forecasts/ref_neutral` | as above, `ref_neutral` |
| `T` | `results/run2/forecasts/ref_true_landscape` | `l2d_cpl_20261220/forecasts` | as above, `ref_true_landscape` |
| Truth and node tables | `results/run2/truths` | `l2d_cpl_20261220/truths` | `l2d_a4new_20261224/truths` |
| Fits of the decoupled forms (`M2`) | `l2d_s4_20261219`, `l2d_a4own_20261223` | `l2d_cpl_20261220`, `l2d_a4cpl_20261223` | `l2d_a4new_20261224` |
| The four GAP members, units, score | `results_hpc/l2d/l2d_gap_20261224/{forecasts,units_u1,score_u1}` for all three | | |

Where a stored unit record names a replacement for a record, the replacement is used, as GAP does. Step 0.2 confirms every path of this table.

---

## 6. Running on RED

- Every submission: qos `xxlarge`, at most 12:00:00, one CPU, one row per task, no throttle, and its own add-hours monitor (qos `small`, 3 days). Memory 8G first, then the study's tiers up to 1000G. A NODE_FAIL is not resubmitted.
- Login node: only `sbatch`, `squeue`, `sacct`, checks of seconds and copies.
- Estimate into `log/UA_hpc_estimates.md` before, `sacct` use into `log/UA_hpc_actual.md` after; Tao is told what was submitted.
- Job names start with `kn2_ua_`. Jobs named `gap-confirm-precision-wave-*`, `sum159-*` and `kn2_l2d_gap_*` are never touched.

**Estimate of what the plan's approval releases** (the plan's prices; not measured):

| Part | CPU-hours | Against the plan |
|---|---:|---|
| Four members on 3,308 sets (GAP; approved already) | 1,500 to 3,600, possibly more | see C9 |
| `N` of `stage C` | 0 | 540 less |
| Two pilot members, 360 sets | about 120 | same |
| Edge `K-filled`, 179 sets | about 20 | new |
| Stage 0, reading jobs, P1 to P3, 2A.4 | about 40 | same |

---

## 7. Stops for Tao

The plan's section 14, without the two cost stops (C8). For wave 0 to 2 that means: a guard refuses; a stored `T`, `N`, `K0` or map does not come out again; the parts do not add up; more than 5% failures of one member; DET check V1 or V2 cannot be made to pass; Mac disk below 300 MiB; a frozen definition would have to change; G1. GAP's own stops stay with its session.

Added: **if GAP's audit or test leads to a change of what a member means**, UA stops coding until the new code list is frozen.

---

## 8. For Tao to decide

**Q1 to Q10 of the plan.** I would take the plan's recommended answers. Q4 is settled by C1. Q10 stands with the limit of C2.

| No. | Question | Recommended | Alternative |
|---|---|---|---|
| E1 | How does UA join GAP? | GAP's session runs on unchanged to its end; UA adds the supplement; one joint stop G1 | stop GAP and run all of stage 1 under UA: the audit and tests would have to be made again |
| E2 | May GAP's session be asked to hold before scoring (3.1) until the supplement's spec is frozen? | yes: one message, no other change | no: if the spec comes later, the supplement is marked "written after the scores were seen" |
| E3 | From which sets are the 360 pilot sets drawn? | only sets where `K0` has a forecast, known from the counts and the fit alone. If a wanted depth has none, the next depth in rotation; an empty cell is recorded | from the whole frame: about a fifth of the 360 would have no comparison |
| E4 | When does the waiting confirmation of b1 (V1 to V5) run? | after G2B: if the forecast step changes, a confirmation of today's step would have to be made again | right after G1 |

## 9. What I did not verify

- No stored record was opened: C3 is read from the code, C5 is derived from counts.
- The paths of 5.6 were checked by folder name only.
- GAP's audit is still running; its log lists draft findings and no verdict. A fix round is possible.
- Whether O-L1d's 12 pilot fits kept their fit objects. If not, P3 starts with 12 refits.
