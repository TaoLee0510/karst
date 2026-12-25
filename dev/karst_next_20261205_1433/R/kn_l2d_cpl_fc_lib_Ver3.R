# L2D_C.F3 (begin; replaces lines 1-12 of the original; header)
# kn_l2d_cpl_fc_lib.R -- pure functions of the forecast side of stage C of line L2d (step C.F3; design/D2d_COUPLING_FC_r4.md (sha256 729bae6a1673bcb300721c178d30c513ff9a2138d58ac6e8a445994955907ac2), sections 2 to 9).
# A MARKED COPY of R/kn_l2d_s6_fc_lib.R (stage 6's forecast library, sha256 1e3e47a6c33fa2d12e263fd728bc37fdd9c3badaa4e708eb501137de86f9d911, the version in code_set_s6_v6.txt). Every change is marked `L2D_C.F3` (one line, or a block
# between `L2D_C.F3 (begin; ...)` and `L2D_C.F3 (end)`); every other line is the original's. The names KL2F / kl2f_ are kept (no script of stage C sources the library of stage 6 as well).
# What stage C's forecast side is: five forms (U0 the default, U2, U3, U4a, U4b) forecast from their stage-C fits in the oracle arm (option B), the forecast from the true landscape T (one record for both arms), "no change" NC,
# read per level of realised coupling (the axis of the note: five constants) with row F per form, both trends, the headroom per level, the classes of 5.3 and the numbers of 5.6 on karyotypes without data.
# This file reads no file and runs no engine. It sources ONE file of O-L1e, R/kn_l1e_fc_lib.R (code only), and uses from it, as they are, the functions the original used.
# Needs, sourced by the caller before the functions are CALLED: R/kn_run2_lib.R (KR2, ids), R/kn_measures.R (km_*), R/kn_forecast_measures.R (fm_*), R/kn_e4_lib.R (KE4, ke4_*), R/kn_e2_lib.R (KE2), and for the numbers of 5.6
# R/kn_l2d_cpl_prefit_Ver2.R (kn_cpl_domain, kn_cpl_one_step: the one definition of the majors that the fits themselves use).
# Sections:  1 constants   2 names, ids, the plan   3 task tables   4 identity (b), unit measures, map facts   5 the record of one data set   6 row F (words, rows, sentences)   7 cells, assembly, trends   8 writers, the protocol check
# L2D_C.F3 (end)
# L2D_C.F4_fix (begin; header of the fix round)
# kn_l2d_cpl_fc_lib_Ver3.R is the fix round of step L2D_C.F4_fix on kn_l2d_cpl_fc_lib.R (the first version stays unchanged). Every changed line carries `L2D_C.F4_fix` (one line, or a block between   # L2D_C.F4_fix2
# `L2D_C.F4_fix (begin; ...)` and `L2D_C.F4_fix (end)`); the marks of C.F3 stay. What changed: the axis label of the event readings and the event condition's own medians (audit 9), the numbers of 5.6 outside the support and
# without a map value in a table of their own (10), the share of one member in the triggers is in the score script, the kept data sets in the cells, planned counts and row F (13), trend 1 against the set level per base (15),
# the sentences of 5.2 and 5.6 made by the code (21), the units left out for a start mean at or below 0 counted per level (remark 31), the node bound floor(2%) (7), the build constant and the gate files of stage C's own form (3).
# L2D_C.F4_fix (end)
# L2D_C.F4_fix2 (begin; header of the second fix round)
# kn_l2d_cpl_fc_lib_Ver3.R: the second fix round (step L2D_C.F4_fix2) on kn_l2d_cpl_fc_lib_Ver2.R (Ver2 stays unchanged). Every changed line carries `L2D_C.F4_fix2`. What changed: the names of the Ver3 files; the fixed list of the protocol file is
# hpc/l2d_cpl_fc_protocol_list_Ver3.txt; the exit codes of the cases that are neither a pass nor a stop (10 node kinds are needed, 11 only rows that wait, 12 tables written but a check is incomplete); the helpers of the node look-up (N1):
# kl2f_rel (a path relative to the study folder, N2), kl2f_nodes_missing, kl2f_nodes_missing_report.
# L2D_C.F4_fix2 (end)

if (!exists("KL1F", inherits = FALSE)) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l1e_fc_lib.R"))

# ---- 1. Constants ----------------------------------------------------------------------------------------------------------

# L2D_C.F3 (begin; replaces lines 18-79 of the original; the constants of stage C)
# The names of the forms: `U0` is the default; the forecasts of the four others are the members that are compared with it (note 2).
.kl2f_fit_members <- c("F-L2d-U2", "F-L2d-U3", "F-L2d-U4a", "F-L2d-U4b")
KL2F <- list(   # L2D_C.F3
  version = "L2d cpl forecast Ver3 (design/D2d_COUPLING_FC_r4.md 729bae6a)",   # L2D_C.F4_fix   # L2D_C.F4_fix2
  note_sha256 = "729bae6a1673bcb300721c178d30c513ff9a2138d58ac6e8a445994955907ac2",
  rule_version = "D2d_COUPLING_FC_r4 2 to 9",
  label_re = "^l2d_cpl_[A-Za-z0-9_.-]+$",
  purpose = "L2d-cpl-fc", purpose_ref = "L2d-cpl-fc-ref", purpose_check = "L2d-cpl-fc-check", purpose_units = "L2d-cpl-fc-units",
  rate = "lit2", beta_default = 5e-5,
  # the five levels and the axis of the note (TERMS): the realised coupling at the majors, one value per level, measured without events; five constants, never replaced by a value measured after the fits
  levels = c("str", "m0p50", "m0p25", "p0p00", "p0p25"), twin = "hng",
  axis = c(str = -0.593, m0p50 = -0.537, m0p25 = -0.314, p0p00 = -0.152, p0p25 = 0.054),
  axis_event = c(m0p50 = -0.650, m0p25 = -0.079, p0p00 = -0.098, p0p25 = -0.018),      # the condition with the event has medians of its own; shown beside, no trend is read on them
  axis_twin = -0.396,                                                                  # the twin's own median: not a level of the axis
  span_asked = 0.743, span_got = 0.647,
  condition_re = "^CPL-J3P4g-(str|m0p50|m0p25|p0p00|p0p25|hng)(-chr-x2)?$",
  groups = c("cpl", "cpl-chr", "cpl-hng"),
  forms = c("U2", "U3", "U4a", "U4b"), fit_members = .kl2f_fit_members, u4_members = c("F-L2d-U4a", "F-L2d-U4b"), u2_member = "F-L2d-U2", xb_members = character(0),
  default_member = "F-L2d-U0", k0_member = "F-L2d-K0",
  fc_variants = c("F-L2d-K0", "F-L2d-U0", .kl2f_fit_members),
  fit_variant_of = c(`F-L2d-K0` = "default", `F-L2d-U0` = "L2d-U0", `F-L2d-U2` = "L2d-U2", `F-L2d-U3` = "L2d-U3", `F-L2d-U4a` = "L2d-U4a", `F-L2d-U4b` = "L2d-U4b"),
  fit_id_end = c(`F-L2d-K0` = "__default", `F-L2d-U0` = "__L2d-U0", `F-L2d-U2` = "__L2d-U2", `F-L2d-U3` = "__L2d-U3", `F-L2d-U4a` = "__L2d-U4a", `F-L2d-U4b` = "__L2d-U4b"),
  members = c("default", .kl2f_fit_members, "T", "NC"),
  baseline = "default",   # L2D_C.F3
  # the pairs of the cells: a form against the default (the rows F) and the direct comparisons (D only, no word): U3 - U2, U4a - U3, U4b - U4a (note 5.7)
  pairs = data.frame(first = c(.kl2f_fit_members, "F-L2d-U3", "F-L2d-U4a", "F-L2d-U4b"),
                     baseline = c(rep("default", 4L), "F-L2d-U2", "F-L2d-U3", "F-L2d-U4a"),
                     kind = c(rep("vs_default", 4L), rep("direct", 3L)), stringsAsFactors = FALSE),
  generators = c("abm_alfak", "abm_karst"), horizons = c(11, 26, 70),   # L2D_C.F3
  # the options of note 4: the data sets and members of each. A (the full option) needs the neutral forecast N, which this code does not make: it is refused
  options = list(
    B = list(name = "B", events = TRUE, twin = TRUE, forms = c("U2", "U3", "U4a", "U4b"), arms = "oracle", n_datasets = 1980L, n_timing = 198L, neutral = FALSE),
    B0 = list(name = "B0", events = FALSE, twin = TRUE, forms = c("U2", "U3"), arms = "oracle", n_datasets = 1080L, n_timing = 108L, neutral = FALSE),
    C = list(name = "C", events = FALSE, twin = FALSE, forms = c("U2", "U3", "U4a", "U4b"), arms = "oracle", n_datasets = 900L, n_timing = 90L, neutral = FALSE),
    D = list(name = "D", events = FALSE, twin = FALSE, forms = "U3", arms = "oracle", n_datasets = 900L, n_timing = 90L, neutral = FALSE),
    A = list(name = "A", events = TRUE, twin = TRUE, forms = c("U2", "U3", "U4a", "U4b"), arms = c("oracle", "default"), n_datasets = 1980L, n_timing = 198L, neutral = TRUE)),
  tables = c(check = "tasks_l2d_cpl_fc_check.tsv", ref_first = "tasks_l2d_cpl_fc_ref_first.tsv", ref_main = "tasks_l2d_cpl_fc_ref_main.tsv", probe = "tasks_l2d_cpl_fc_probe.tsv",
             fc_first = "tasks_l2d_cpl_fc_fc_first.tsv", fc_first_u4 = "tasks_l2d_cpl_fc_fc_first_u4.tsv", fc_main = "tasks_l2d_cpl_fc_fc_main.tsv", fc_main_u4 = "tasks_l2d_cpl_fc_fc_main_u4.tsv",
             units = "tasks_l2d_cpl_fc_units.tsv"),
  manifest = "tasks_l2d_cpl_fc_manifest.tsv", protocol = "protocol_fc_sha256.txt",
  gate_ref = "log/gate_l2d_cpl_fc_ref.txt", gate_fc = "log/gate_l2d_cpl_fc.txt", gate_u4 = "log/gate_l2d_cpl_u4modes.txt",
  repro_prefix = "karst_next|l2d|cpl_fc|repro|", probe_prefix = "karst_next|l2d|cpl_fc|probe|",
  n_repro_per_cell = 2L, check_groups = c("bg-MG", "chr"),
  fail_share = 0.05, s6d_share = 0.05, default_gap = 0.10, min_ds_per_base = 3L, trend_loss_share = 0.05, node_rerun_share = 0.02, min_levels_trend1 = 3L, min_bases_trend = 6L, min_levels_trend2 = 3L,
  mirror_names = c("l2d_cpl_fc_cells", "l2d_cpl_fc_diff", "l2d_cpl_fc_rowF", "l2d_cpl_fc_levels", "l2d_cpl_fc_commonmargin", "l2d_cpl_fc_trend", "l2d_cpl_fc_sentences", "l2d_cpl_fc_missing", "l2d_cpl_fc_missing_beside",
                   "l2d_cpl_fc_parts", "l2d_cpl_fc_position", "l2d_cpl_fc_fig2d", "l2d_cpl_fc_mapfacts", "l2d_cpl_fc_counts", "l2d_cpl_fc_default_share", "l2d_cpl_fc_identity", "l2d_cpl_fc_missing_counts", "l2d_cpl_fc_f0_left_out"),   # L2D_C.F4_fix: two tables more (audit 10, remark 31)
  main_reading = "main",   # L2D_C.F3
  status_pending = c("oom", "cancelled", "active", "not_submitted"),   # L2D_C.F3
  status_final = c("failed_crash", "failed_missing_file", "failed_timeout", "failed_oom_top", "guard_refusal"),   # L2D_C.F4_fix
  # L2D_C.F4_fix (begin; the constants of the fix round)
  axis_label = "coupling of the level, measured without events",                 # the label of the axis wherever a reading with the event stands on it (note, Words; audit 9)
  axis_plain = "realised coupling at the frequent karyotypes",
  gate_fits = "log/gate_l2d_cpl_fits.txt",                                       # stage C's own form (line 1 PASS; build_sha256=; label=; free text): never rewritten (audit 3, brief ruling 2)
  form3_build = "c6a5380954188a7b814b8c174779086cce6fff0c9372de6c282060d0d8e2f938",   # the build constant of lib_l2d_form3 (G1), the one hpc/l2d_cpl_fc_job_Ver3.sh holds   # L2D_C.F4_fix2
  protocol_list = "hpc/l2d_cpl_fc_protocol_list_Ver3.txt",                            # the one fixed list of the protocol file (audit 5); the writer, the gate and every job and task compare against it   # L2D_C.F4_fix2
  # L2D_C.F4_fix2 (begin; the exit codes of a script that is neither a pass (0) nor a stop (1): the runner reads them in the job's exit line and in sacct)
  exit_nodekinds = 10L, exit_waiting = 11L, exit_incomplete = 12L,
  # L2D_C.F4_fix2 (end)
  node_rerun_pct = 2L,                                                           # the bound of the node rule: floor(2% of all T checked, all parts together) (note 6; audit 7e)
  axis_tol = 5e-4,                                                               # the axis check against the pre-fit table: within rounding (audit 11)
  check_sub = "r2rerun",                                                         # the folder of the rerun of R2 under <label>/fc_check/ and the tag of its reading
  n_check_sets = 8L, probe_per_level = 2L,                                       # R1, R2 and S on 8 stored data sets (2 per cell of 4); the probe takes 2 per event-free level, 1 with the event, 1 of the twin (audit 16)
  prefit_axis_file = "prefit_axis.tsv", prefit_cell_file = "prefit_cell.tsv", prefit_spans_file = "prefit_gate_spans.tsv"
  # L2D_C.F4_fix (end)
)   # L2D_C.F3
# the sets (a level without the event, with it, the twin) and their groups; and the splits of a cell: none, each horizon, each simulator, and the data sets the fit curve kept (only when a list of them is given)
KL2F$sets <- data.frame(set = c(KL2F$levels, paste0(KL2F$levels, "_chr"), "hng"), level = c(KL2F$levels, KL2F$levels, "hng"), event = c(rep(FALSE, 5L), rep(TRUE, 5L), FALSE),
                        group = c(rep("cpl", 5L), rep("cpl-chr", 5L), "cpl-hng"), stringsAsFactors = FALSE)
KL2F$sets$axis <- c(unname(KL2F$axis), unname(KL2F$axis), KL2F$axis_twin)
KL2F$splits <- data.frame(split_by = c("none", rep("horizon", 3L), rep("generator", 2L)), at = c("all", "11", "26", "70", "abm_karst", "abm_alfak"), stringsAsFactors = FALSE)
KL2F$measures <- c("log_score", "wasserstein_pred", "angle", "win_overlap", "win_cosine", "win_euclidean", "win_wasserstein")
# L2D_C.F3 (end)

`%||%` <- function(a, b) if (is.null(a)) b else a

# A defect of stage 6's forecast code or inputs; `stop` names the stop of the plan that it is ("S-6b" .. "S-6d"), or NULL.   # L2D-S6 change
kl2f_defect <- function(msg, stop = NULL)
  base::stop(structure(class = c("kl2f_defect", "kl1f_defect", "error", "condition"), list(message = if (is.null(stop)) msg else sprintf("stop %s: %s", stop, msg), call = NULL, stop = stop)))
kl2f_label_ok <- function(x) is.character(x) && length(x) == 1L && !is.na(x) && grepl(KL2F$label_re, x)
# L2D_C.F4_fix (begin; helpers of the fix round)
# The bound of the node rule (note 6; audit 7e): floor(2% of all T checked, all parts together): 3 of 198, 39 of 1,980 (B0: 2 of 108, 21 of 1,080). Integer arithmetic, no rounding of a product.
kl2f_node_bound <- function(n_t) (KL2F$node_rerun_pct * as.integer(n_t)) %/% 100L
# The kind of a node as the node script gives it: `unknown` (a node that Slurm no longer knows) is NOT a kind but a stop (note 6; audit 7f). `kinds`: data frame node, kind (or NULL).
kl2f_kind_of <- function(kinds, n) {
  if (is.null(kinds) || is.null(n) || is.na(n)) return(NA_character_)
  k <- kinds$kind[kinds$node == n]
  if (!length(k) || is.na(k[1L]) || !nzchar(k[1L]) || identical(k[1L], "unknown")) NA_character_ else k[1L]
}
# L2D_C.F4_fix2 (begin; N1 and N2)
# A path relative to the study folder (the index files and every line a runner copies from hold such paths; the job submitter refuses an absolute argument). A path that does not lie below the study folder is returned as it is.
kl2f_rel <- function(study, p) { p <- as.character(p); pre <- paste0(sub("/+$", "", study), "/"); ifelse(!is.na(p) & startsWith(p, pre), substring(p, nchar(pre) + 1L), p) }
# The nodes among `n` that the kinds table does not hold AT ALL (not even as `unknown`, which is a node Slurm no longer knows and a stop): the nodes hpc/l2d_form_nodekinds.sh must be asked about. NA and empty names are no nodes.
kl2f_nodes_missing <- function(kinds, n) { n <- unique(as.character(n[!is.na(n) & nzchar(as.character(n))])); if (is.null(kinds)) n else setdiff(n, as.character(kinds$node)) }
# The look-up step: writes the missing nodes (one name per line, the form hpc/l2d_form_nodekinds.sh reads) to `file`, says which command to run next and returns the exit code of its own (KL2F$exit_nodekinds).
# Nothing of the reading is written before this (a reading is never overwritten, so it must not be written half).
kl2f_nodes_missing_report <- function(missing, file, kinds_file, study, what) {
  missing <- sort(unique(missing), method = "radix"); writeLines(missing, file)
  cat(sprintf("NODE KINDS NEEDED: %d node(s) of %s are not in the kinds file %s: %s. Written to %s. Next command (login node, seconds, asks Slurm only): bash hpc/l2d_form_nodekinds.sh %s | tail -n +2 >> %s   -- then run this reading again (nothing of it was written)\n",
              length(missing), what, kl2f_rel(study, kinds_file), paste(missing, collapse = ", "), kl2f_rel(study, file), kl2f_rel(study, file), kl2f_rel(study, kinds_file)))
  KL2F$exit_nodekinds
}
# L2D_C.F4_fix2 (end)
# The label of the axis of a set and the event condition's own median (note, Words): a reading with the event stands on the axis "coupling of the level, measured without events"; the event condition's own medians stand
# beside, not in the order of the levels, and no trend is read on them. Returns data frame set, axis_label, axis_own_event (NA where there is none: the event-free sets, the twin and `str_chr`).
kl2f_axis_info <- function(set) {
  s <- as.character(set); ev <- grepl("_chr$", s); lv <- sub("_chr$", "", s)
  data.frame(set = s, axis_label = ifelse(ev, KL2F$axis_label, KL2F$axis_plain), axis_own_event = ifelse(ev, unname(KL2F$axis_event[lv]), NA_real_), stringsAsFactors = FALSE)
}
# The counts the checks of section 6 ask for, for an option (audit 6, 16): R1 16 runs, R2 8, S 24 (8 stored data sets), C2 one per condition and simulator (22 with B, 12 with B0), the probe 12 data sets (10 + 1 with the event + 1 of the
# twin) times the forms of the option (60 with B, 33 with B0).
kl2f_expected_counts <- function(option) {
  o <- kl2f_option(option); n_conds <- length(KL2F$levels) * (1L + as.integer(isTRUE(o$events))) + as.integer(isTRUE(o$twin))
  n_probe_ds <- length(KL2F$levels) * KL2F$probe_per_level + as.integer(isTRUE(o$events)) + as.integer(isTRUE(o$twin))
  list(R1 = 2L * KL2F$n_check_sets, R2 = KL2F$n_check_sets, S = 3L * KL2F$n_check_sets, C2 = n_conds * length(KL2F$generators), probe_data_sets = n_probe_ds, probe = n_probe_ds * (1L + length(o$forms)),
       n_datasets = o$n_datasets, n_timing = o$n_timing)
}
# The tables a classification must name for an option (audit 17): the planned ones, not only those that exist.
kl2f_planned_tables <- function(option) {
  o <- kl2f_option(option); u4 <- any(paste0("U", c("4a", "4b")) %in% o$forms)
  c("ref_first", "ref_main", "fc_first", "fc_main", if (u4) c("fc_first_u4", "fc_main_u4"))
}
# L2D_C.F4_fix (end)

# ---- 2. Names, ids, planned rows -------------------------------------------------------------------------------------------

# The arm key of a record (RECORD_SPEC 1): both at r1 (and always for the true-landscape reference), else the arm. `arm` may already be "both".
kl2f_arm_key <- function(arm, rate_id, method = "karst") ifelse(arm == "both", "both", kn_run2_arm_key(ifelse(arm == "both", "default", arm), rate_id, method))
kl2f_fit_id <- function(dataset_id, arm, rate_id, variant) kn_run2_fit_id(dataset_id, "karst", kl2f_arm_key(arm, rate_id), variant)
kl2f_fc_id <- function(dataset_id, arm, rate_id, fc_variant) kn_run2_fc_id(dataset_id, "karst", kl2f_arm_key(arm, rate_id), fc_variant)
# package E's records (N 9.1): K0 = the forecast of the stored default fit (variant none); N the neutral forecast; T the true-landscape forecast (the same record for every arm)
kl2f_e_fc_id <- function(dataset_id, arm, rate_id, member) {
  switch(member,
         K0 = kn_run2_fc_id(dataset_id, "karst", kl2f_arm_key(arm, rate_id), "none"),
         N = kn_run2_fc_id(dataset_id, "ref_neutral", kl2f_arm_key(arm, rate_id, "ref_neutral"), "none"),
         T = kn_run2_fc_id(dataset_id, "ref_true_landscape", "both", "none"),
         stop("not a package E member: ", member, call. = FALSE))
}
kl2f_e_method <- function(member) c(K0 = "karst", N = "ref_neutral", T = "ref_true_landscape")[[member]]
kl2f_units_id <- function(dataset_id) paste0(dataset_id, "__l2d_cpl_fc_units")   # L2D-S6 change   # L2D_C.F3
kl2f_units_file <- function(root, rate_id, dataset_id) file.path(root, "fc_units", rate_id, paste0(kl2f_units_id(dataset_id), ".rds"))
kl2f_score_file <- function(run2_root, member, rate_id, forecast_id) file.path(run2_root, "scores", kl2f_e_method(member), rate_id, paste0(forecast_id, "__score.rds"))
kl2f_target_file <- function(run2_root, rate_id, dataset_id) file.path(run2_root, "forecasts", "ref_true_landscape", rate_id, paste0(dataset_id, "__fc_targets.rds"))
# the forecast rate of a row (N 9.1): oracle the population's own rate; default and both 5e-5
kl2f_beta_row <- function(arm, beta_own) ifelse(arm == "oracle", beta_own, KL2F$beta_default)
# The arms of a data set: oracle and default at lit1 to lit3, both at r1
kl2f_arms_of <- function(rate_id) if (identical(rate_id, "r1")) "both" else c("oracle", "default")

# L2D_C.F3 (begin; replaces lines 112-270 of the original; the plan, the task tables, the manifest)
# ---- the plan: conditions, levels, options -----------------------------------------------------------------------------------------------
# The condition id of stage C (CPL 15.3) read into its level, event flag, set and group; any other id is a defect.
kl2f_cond <- function(condition_id) {
  cid <- as.character(condition_id)
  m <- regmatches(cid, regexec(KL2F$condition_re, cid))
  if (!all(lengths(m) == 3L)) kl2f_defect(sprintf("a condition id is not one of stage C's (CPL 15.3): %s", cid[lengths(m) != 3L][1L]))
  lv <- vapply(m, `[`, "", 2L); ev <- vapply(m, `[`, "", 3L) == "-chr-x2"
  if (any(ev & lv == "hng")) kl2f_defect("the hinge twin has no event condition")
  data.frame(level = lv, event = ev, twin = lv == "hng", set = ifelse(ev, paste0(lv, "_chr"), lv), group = ifelse(lv == "hng", "cpl-hng", ifelse(ev, "cpl-chr", "cpl")), stringsAsFactors = FALSE)
}   # L2D_C.F3
# An option of note 4 by name; A needs the neutral forecast, which this code does not make (refused, not guessed).
kl2f_option <- function(name) {
  o <- KL2F$options[[name]]
  if (is.null(o)) kl2f_defect(sprintf("unknown option %s (B, B0, C or D)", name))
  if (isTRUE(o$neutral)) kl2f_defect(sprintf("option %s needs the neutral forecast N and the default arm: this code makes neither (open point for Tao)", name))
  o
}   # L2D_C.F3
# The planned data sets of an option, from the development rows of l2d_cpl_datasets.tsv (`ds`) and l2d_cpl_populations.tsv (`pops`; read through the guard by the caller). One row per data set (the arm is the option's one):
# the id fields, n_tp, beta_own, group, stage, level, event, twin, set. `assert_counts`: the counts of note 4 (a difference is a stop S-CF).
kl2f_frame <- function(ds, pops, option = "B", assert_counts = TRUE) {
  opt <- kl2f_option(option)
  need <- c("dataset_id", "population_id", "base_seed", "condition_id", "set", "rate_id", "generator", "design_id", "split", "cutoff_day", "n_tp", "stage", "group")
  miss <- setdiff(need, names(ds)); if (length(miss)) kl2f_defect(sprintf("the data-set table lacks: %s", paste(miss, collapse = ", ")), "S-CF")
  if (!all(ds$n_tp == 2L)) kl2f_defect("a data set of the table is not a two-time-point data set", "S-CF")
  if (!all(ds$rate_id == KL2F$rate)) kl2f_defect("a data set of the table has another rate than lit2 (stage C has one rate)", "S-CF")
  if (!all(ds$stage %in% c("timing", "main"))) kl2f_defect("a data set has a stage that is not timing or main", "S-CF")
  if (anyDuplicated(ds$dataset_id)) kl2f_defect("a data set id is in the table twice", "S-CF")
  x <- kn_run2_join_rates(ds, pops)
  cn <- kl2f_cond(x$condition_id)
  if (!identical(as.character(x$group), cn$group)) kl2f_defect("a data set's group is not the one of its condition id (G1)", "S-CF")
  x <- cbind(x, cn[, c("level", "event", "twin")], set_id = cn$set, stringsAsFactors = FALSE)
  x <- x[(!x$event | opt$events) & (!x$twin | opt$twin), , drop = FALSE]
  x <- x[order(x$dataset_id, method = "radix"), , drop = FALSE]; rownames(x) <- NULL
  if (!nrow(x)) kl2f_defect("the option plans no data set", "S-CF")
  if (assert_counts) {
    if (nrow(x) != opt$n_datasets) kl2f_defect(sprintf("option %s plans %d data sets, the table holds %d", opt$name, opt$n_datasets, nrow(x)), "S-CF")
    if (sum(x$stage == "timing") != opt$n_timing) kl2f_defect(sprintf("option %s plans %d data sets of the timing stage, the table holds %d", opt$name, opt$n_timing, sum(x$stage == "timing")), "S-CF")
  }   # L2D_C.F3
  x   # L2D_C.F3
}   # L2D_C.F3
# The fit root of a forecast row's variant (note 3.3): the forms' fits (the default's too: its fit id ends in __L2d-U0) lie under stage C's label folder `fc_root`; F-L2d-K0 reads package E's `out_root` (id ends in __default); anything else stops.
kl2f_fit_root <- function(variant, fc_root, out_root) {   # L2D_C.F3
  if (identical(variant, KL2F$k0_member)) out_root else if (variant %in% c(KL2F$default_member, KL2F$fit_members)) fc_root else stop(sprintf("no fit root for variant %s", variant), call. = FALSE)
}   # L2D_C.F3
# TRUE where the karyotype label (copy numbers joined by `.`) has every copy number inside the fitted set `levels` (the p x 2 matrix of the lowest and highest copy number of each chromosome); NA when `levels` is NULL.   # L2D_C.F3
kl2f_in_set <- function(labels, levels) {   # L2D_C.F3
  if (is.null(levels)) return(rep(NA, length(labels)))   # L2D_C.F3
  lv <- matrix(as.integer(levels), ncol = 2L)   # L2D_C.F3
  vapply(as.character(labels), function(l) { cn <- as.integer(strsplit(l, ".", fixed = TRUE)[[1L]]); length(cn) == nrow(lv) && all(cn >= lv[, 1L] & cn <= lv[, 2L]) }, NA, USE.NAMES = FALSE)   # L2D_C.F3
}   # L2D_C.F3
# The short name of a member in a key and in a table: F-L2d-U3 -> U3, default -> U0.
kl2f_token <- function(member) ifelse(member == "default", "U0", sub("^F-L2d-", "", member))
# The sorted hex digests of a draw: the first `n` per cell in radix order of the digest of prefix + cell + data set id (note 6: the eight data sets of R1, R2 and S; the probe).
.kl2f_hash <- function(txt) vapply(txt, function(t) digest::digest(enc2utf8(t), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)
# The check data sets of R1, R2 and S: per (group, generator) the first `n` eligible ones by the digest of `karst_next|l2d|cpl_fc|repro|<group>|<generator>|<dataset_id>`. `elig`: dataset_id, group, generator.
kl2f_draw <- function(elig, n = KL2F$n_repro_per_cell, prefix = KL2F$repro_prefix) {
  if (!nrow(elig)) return(elig[0, , drop = FALSE])
  elig$hash <- .kl2f_hash(paste0(prefix, elig$group, "|", elig$generator, "|", elig$dataset_id))
  out <- list()
  for (g in KL2F$check_groups) for (gen in KL2F$generators) {
    e <- elig[elig$group == g & elig$generator == gen, , drop = FALSE]; e <- e[order(e$hash, method = "radix"), , drop = FALSE]
    k <- e[seq_len(min(n, nrow(e))), , drop = FALSE]   # L2D_C.F3
    if (nrow(k)) { k$rank <- seq_len(nrow(k)); out[[length(out) + 1L]] <- k }   # L2D_C.F3
  }   # L2D_C.F3
  if (length(out)) do.call(rbind, out) else elig[0, , drop = FALSE]
}   # L2D_C.F3
# The probe's data sets (note 6): two per event-free level, one with the event in all, one of the twin, each the first by the digest of `karst_next|l2d|cpl_fc|probe|<set>|<dataset_id>`. `elig`: dataset_id, set (the data
# set's own set id: a level, a level with _chr, or hng); a fit with a map and a completed T are the caller's eligibility.
kl2f_probe_pick <- function(elig, prefix = KL2F$probe_prefix) {
  if (!nrow(elig)) return(elig[0, , drop = FALSE])
  elig$hash <- .kl2f_hash(paste0(prefix, elig$set, "|", elig$dataset_id))
  elig <- elig[order(elig$hash, method = "radix"), , drop = FALSE]
  pick <- c(unlist(lapply(KL2F$levels, function(l) head(elig$dataset_id[elig$set == l], 2L))), head(elig$dataset_id[grepl("_chr$", elig$set)], 1L), head(elig$dataset_id[elig$set == KL2F$twin], 1L))
  elig[elig$dataset_id %in% pick, , drop = FALSE]
}   # L2D_C.F3
# L2D_C.F3
# ---- 3. Task tables ---------------------------------------------------------------------------------------------------------   # L2D_C.F3
.kl2f_task_cols <- c(.kn_run2_cols, "fit_variant", "group")   # L2D_C.F3
# Forecast rows of one variant on the data sets `ds` (kl2f_frame form, or the check set) in the arm `arm`: oracle rows carry the population's own rate in fit and forecast, default rows 5e-5 (note 2).
kl2f_rows <- function(ds, variant, purpose = KL2F$purpose, arm = "oracle") {
  if (!nrow(ds)) return(NULL)   # L2D_C.F3
  if (!(variant %in% KL2F$fc_variants)) kl2f_defect(sprintf("not a stage-C forecast variant: %s", variant))
  fv <- KL2F$fit_variant_of[[variant]]   # L2D_C.F3
  x <- kn_run2_rows(ds, "forecast", purpose, "karst", arm, variant, fit_variant = fv)
  x$fit_variant <- fv; x$group <- ds$group[match(x$dataset_id, ds$dataset_id)]   # L2D_C.F3
  x[, .kl2f_task_cols]   # L2D_C.F3
}   # L2D_C.F3
# The reference rows (the forecast from the true landscape T, one record for both arms: arm key `both`, the population's own rate).
kl2f_ref_rows <- function(ds, purpose = KL2F$purpose_ref) {
  if (!nrow(ds)) return(NULL)   # L2D_C.F3
  x <- kn_run2_rows(ds, "forecast", purpose, "ref_true_landscape", "oracle", "none")
  x$fit_variant <- "none"; x$group <- ds$group[match(x$dataset_id, ds$dataset_id)]
  x[, .kl2f_task_cols]   # L2D_C.F3
}   # L2D_C.F3
# The finished table (task numbers 1..n, ids checked by the runner's own kn_run2_finish) and its checks.   # L2D_C.F3
kl2f_finish <- function(rows, kind) {   # L2D_C.F3
  x <- kn_run2_finish(Filter(Negate(is.null), rows))   # L2D_C.F3
  x <- x[, .kl2f_task_cols]   # L2D_C.F3
  kl2f_check_task_table(x, kind)   # L2D_C.F3
  x   # L2D_C.F3
}   # L2D_C.F3
# The checks of a stage-C forecast task table, per kind (note 7): check (R1 and R2 on stored data sets), ref_first and ref_main (T), fc_first and fc_main (U0, U2, U3), fc_first_u4 and fc_main_u4 (U4a, U4b), probe (any form).
kl2f_check_task_table <- function(x, kind) {   # L2D_C.F3
  if (!(kind %in% names(KL2F$tables)) || kind == "units") kl2f_defect(sprintf("unknown table kind %s", kind))
  is_ref <- kind %in% c("ref_first", "ref_main") || (kind == "check" && all(x$method == "ref_true_landscape"))
  want_v <- switch(kind, check = c(KL2F$k0_member, "none"), ref_first = , ref_main = "none", fc_first = , fc_main = c(KL2F$default_member, "F-L2d-U2", "F-L2d-U3"),
                   fc_first_u4 = , fc_main_u4 = KL2F$u4_members, probe = c(KL2F$default_member, KL2F$fit_members))
  want_p <- if (kind == "check") KL2F$purpose_check else if (kind %in% c("ref_first", "ref_main")) KL2F$purpose_ref else KL2F$purpose
  if (anyDuplicated(x$row_id)) kl2f_defect(paste("duplicate forecast id", x$row_id[duplicated(x$row_id)][1L]))   # L2D_C.F3
  if (!all(x$kind == "forecast" & x$purpose == want_p)) kl2f_defect(sprintf("a row of the %s table is not a stage-C forecast row (kind forecast, purpose %s)", kind, want_p))
  if (!all(x$method %in% if (kind == "check") c("karst", "ref_true_landscape") else if (is_ref) "ref_true_landscape" else "karst")) kl2f_defect(sprintf("a row of the %s table has a method it must not have", kind))
  if (!all(x$variant %in% want_v)) kl2f_defect(sprintf("a row of the %s table has a variant other than %s", kind, paste(want_v, collapse = ", ")))   # L2D_C.F3
  if (!all(kn_run2_id_ok(x$row_id)) || !all(startsWith(x$row_id, paste0(x$dataset_id, "__")))) kl2f_defect("a forecast id breaks the id rules")   # L2D_C.F3
  if (!all(x$split == "development")) kl2f_defect("a row of the task table is not development")   # L2D_C.F3
  if (!all(x$seed_key == paste0("E1|forecast_abm|", x$dataset_id))) kl2f_defect("a seed key is not E1|forecast_abm|<data set id>")   # L2D_C.F3
  ref <- x$method == "ref_true_landscape"
  if (any(ref)) {
    r <- x[ref, , drop = FALSE]
    if (!all(r$variant == "none" & r$arm == "both" & r$fit_ids == "" & r$row_id == kn_run2_fc_id(r$dataset_id, "ref_true_landscape", "both", "none"))) kl2f_defect("a reference row is not the true-landscape record of its data set (variant none, arm both)")
    if (!all(abs(r$beta_forecast - r$beta_own) <= 1e-12 * r$beta_own)) kl2f_defect("a reference row's forecast rate is not the population's own rate")
  }   # L2D_C.F3
  fr <- x[!ref, , drop = FALSE]
  if (nrow(fr)) {
    if (!all(fr$fit_variant == unname(KL2F$fit_variant_of[fr$variant])) || !all(endsWith(fr$fit_ids, unname(KL2F$fit_id_end[fr$variant])))) kl2f_defect(sprintf("a fit id of the %s table does not end as its variant's fit does (__default, __L2d-U0 to __L2d-U4b)", kind))
    if (!all(fr$arm %in% c("oracle", "default"))) kl2f_defect("a form row's arm is not oracle or default (stage C has one rate)")
    if (!all(fr$row_id == kn_run2_fc_id(fr$dataset_id, "karst", fr$arm, fr$variant))) kl2f_defect("a row id is not the forecast id of its variant")
    if (!all(fr$fit_ids == kn_run2_fit_id(fr$dataset_id, "karst", fr$arm, fr$fit_variant))) kl2f_defect("a row's fit id is not the fit of its variant")
    br <- kl2f_beta_row(fr$arm, fr$beta_own)
    if (!all(abs(fr$beta_fit - br) <= 1e-12 * br) || !all(abs(fr$beta_forecast - br) <= 1e-12 * br)) kl2f_defect("a beta is not the row's forecast rate (oracle: the own rate; default: 5e-5)")
  }   # L2D_C.F3
  if (!all(x$task == seq_len(nrow(x)))) kl2f_defect("the task numbers are not 1..n")   # L2D_C.F3
  invisible(TRUE)   # L2D_C.F3
}   # L2D_C.F3
# The probe table (note 6): rows taken from a forecast table, equal to their rows in every column but `task`; `task` runs 1..n.
kl2f_probe_table <- function(src, ids) {
  p <- src[src$row_id %in% ids, , drop = FALSE]   # L2D_C.F3
  if (length(ids) != nrow(p)) kl2f_defect("a probe row is not a row of the forecast tables")
  p <- p[match(ids, p$row_id), , drop = FALSE]; p$task <- seq_len(nrow(p)); rownames(p) <- NULL   # L2D_C.F3
  m <- src[match(p$row_id, src$row_id), setdiff(names(src), "task"), drop = FALSE]; rownames(m) <- NULL   # L2D_C.F3
  if (!identical(m, p[, setdiff(names(p), "task"), drop = FALSE]) && !isTRUE(all.equal(m, p[, setdiff(names(p), "task"), drop = FALSE], check.attributes = FALSE)))   # L2D_C.F3
    kl2f_defect("a probe row differs from its parent row in a column other than task")   # L2D_C.F3
  kl2f_check_task_table(p, "probe")
  p   # L2D_C.F3
}   # L2D_C.F3
# The units table: one row per data set of the option (one unit task each; note 7). `ds`: kl2f_frame rows. The column `forms` lists the forms of the option, `;`-joined.
kl2f_units_table <- function(ds, option = "B") {
  opt <- kl2f_option(option)
  d <- ds[order(ds$dataset_id, method = "radix"), , drop = FALSE]   # L2D_C.F3
  d <- d[!duplicated(d$dataset_id), , drop = FALSE]   # L2D_C.F3
  out <- data.frame(task = seq_len(nrow(d)), chunk = seq_len(nrow(d)), row_id = kl2f_units_id(d$dataset_id), kind = "units", purpose = KL2F$purpose_units,   # L2D_C.F3
                    d[, c(KR2$id_fields, "n_tp", "beta_own", "group", "stage", "level", "event", "set_id")], option = opt$name, forms = paste(opt$forms, collapse = ";"), stringsAsFactors = FALSE)
  if (anyDuplicated(out$row_id)) kl2f_defect("duplicate units row id")   # L2D_C.F3
  if (!all(out$split == "development")) kl2f_defect("a row of the units table is not development")   # L2D_C.F3
  rownames(out) <- NULL   # L2D_C.F3
  out   # L2D_C.F3
}   # L2D_C.F3
# The manifest of the forecast tables (the form the submit script reads: role, file, sha256). `old`: the manifest so far or NULL; `new`: rows to add or replace (same form).
kl2f_manifest_update <- function(old, new) {   # L2D_C.F3
  cols <- c("role", "file", "sha256")   # L2D_C.F3
  if (!is.null(old) && nrow(old)) { old <- old[, cols]; keep <- !(paste(old$role, old$file) %in% paste(new$role, new$file)) & old$role != "provisional"; old <- old[keep, , drop = FALSE] } else old <- NULL   # L2D_C.F3
  x <- rbind(old, new[, cols], data.frame(role = "provisional", file = "no", sha256 = "NA", stringsAsFactors = FALSE))   # L2D_C.F3
  rownames(x) <- NULL   # L2D_C.F3
  x   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3 (end)

# ---- 4. Identity (b), unit measures, map facts ------------------------------------------------------------------------------

# L2D_C.F3 (begin; replaces lines 274-290 of the original; check (b) with T's own rate)
# Check (b) of note 6: the forecast rate equal in both members and equal to the row's (relative 1e-12); engine settings, 5 replicates, test_override FALSE, the abm seeds, the build and the parent of both members and of T are equal; and T runs
# at the population's own rate with the same settings, seeds and build (the original compares only T's parent). NA when a member has no engine (a recorded outcome: the pair is not evaluable, not a difference).
# `beta_row`: the row's forecast rate; `Trec`: T's record (NULL when T is not a completed record); `beta_own`: the population's own rate.
kl2f_id_b <- function(x, y, d, beta_row, parent_x, parent_y, parent_T, T_done = TRUE, Trec = NULL, beta_own = NA_real_) {
  if (is.null(x$engine) || is.null(y$engine)) return(list(ok = NA, reason = ""))   # L2D_C.F3
  bad <- character(0)   # L2D_C.F3
  if (!identical(x$beta_forecast, y$beta_forecast) || !isTRUE(abs(x$beta_forecast - beta_row) <= 1e-12 * beta_row)) bad <- c(bad, "b1: beta_forecast")   # L2D_C.F3
  if (!identical(x$engine$settings, y$engine$settings) || !identical(x$engine$settings, KE2$abm) ||   # L2D_C.F3
      !identical(as.integer(x$engine$replicates), KL1F$engine_replicates) || !identical(as.integer(y$engine$replicates), KL1F$engine_replicates) ||   # L2D_C.F3
      !identical(x$engine$test_override, FALSE) || !identical(y$engine$test_override, FALSE)) bad <- c(bad, "b2: engine settings")   # L2D_C.F3
  want <- as.integer(kn_run2_seed(kn_run2_fc_seed_keys(d)) %% 2147483646L + 1L)   # L2D_C.F3
  if (!identical(x$engine$abm_seeds, y$engine$abm_seeds) || !identical(as.integer(x$engine$abm_seeds), want)) bad <- c(bad, "b3: abm_seeds")   # L2D_C.F3
  if (!identical(x$engine$build$build_id, y$engine$build$build_id)) bad <- c(bad, "b4: engine build")   # L2D_C.F3
  # the parent of T is compared only when T is a completed record; without T the two members are compared with each other (T is then a lost unit of the cell, not a failure of the pair)
  if (!(identical(parent_x, parent_y) && !is.na(parent_x) && (!isTRUE(T_done) || identical(parent_x, parent_T)))) bad <- c(bad, "b5: parent")   # L2D_C.F3
  # L2D_C.F3: the true-landscape record is held to the same engine, seeds and build, and to the population's own rate (the default arm needs no new T: T never takes the arm's rate)
  if (isTRUE(T_done) && !is.null(Trec) && !is.null(Trec$engine)) {
    if (!isTRUE(abs(Trec$beta_forecast - beta_own) <= 1e-12 * beta_own)) bad <- c(bad, "b1T: T's rate is not the population's own")
    if (!identical(Trec$engine$settings, KE2$abm) || !identical(as.integer(Trec$engine$replicates), KL1F$engine_replicates) || !identical(Trec$engine$test_override, FALSE)) bad <- c(bad, "b2T: T's engine settings")
    if (!identical(as.integer(Trec$engine$abm_seeds), want)) bad <- c(bad, "b3T: T's abm_seeds")
    if (!identical(Trec$engine$build$build_id, x$engine$build$build_id)) bad <- c(bad, "b4T: T's engine build")
  }   # L2D_C.F3
  list(ok = !length(bad), reason = paste(bad, collapse = "; "))   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3 (end)

# The unit rows of one record against the target (N 9.5; E1 6): the checks of the scorer, then package E's ke4_units_of_run. `run` NULL = no change. Returns a data frame by horizon.
# Written anew: kl1f_units_of stops on a variant outside stage F's and package E's lists, so on F-L2d-U2.
kl2f_units_of <- function(run, target, scored, no_target = NULL, w1 = kl1f_w1) {
  hz <- KE4$horizons
  blank <- function(status, scored_h) {
    u <- data.frame(horizon = hz, scored = scored_h, status = status, stringsAsFactors = FALSE)
    for (v in KE4$unit_values) u[[v]] <- NA_real_
    u$w1_failed <- NA; u$truth_out_share <- NA_real_
    u
  }
  if (!is.null(no_target)) return(blank(no_target, NA))
  if (!is.null(run)) {
    if (!(run$variant %in% c(KL2F$fc_variants, KL2F$u2_member) || run$variant %in% fm_rules$variants)) kl2f_defect(paste("unknown variant in a record:", run$variant))   # L2D-S6 change
    r2 <- run; if (run$variant %in% c(KL2F$fc_variants, KL2F$u2_member)) r2$variant <- "none"   # L2D-S6 change
    d <- ke4_run_defect(r2, target$U)
    if (nzchar(d)) kl2f_defect(paste0(run$dataset_id, ": ", d))
  }
  th <- ke4_target_horizons(target)
  ke4_units_of_run(run, th$target, th$scored, w1 = w1)
}
kl2f_units_of_missing <- function(scored, why = "missing") {
  u <- data.frame(horizon = KE4$horizons, scored = unname(scored), status = why, stringsAsFactors = FALSE)
  for (v in KE4$unit_values) u[[v]] <- NA_real_
  u$w1_failed <- NA; u$truth_out_share <- NA_real_
  u
}

# L2D-S6 change (begin; replaces lines 266-292 of the original: T-f, the facts are written inside the domain, outside it within the fitted set, and outside the fitted set)
# U 14.4 T-f and 15.3: the facts of two maps of one pair (x: a member, y: the member it is read against). Over the karyotypes both maps hold: inside the fit's domain (in_domain, asserted identical in both maps), outside
# the domain but within the fitted set `levels` (the p x 2 matrix of the lowest and highest copy number per chromosome, from the fit record, NULL when unknown), and outside the fitted set; and outside the domain as a whole (the
# original's `out`). For each class: the number, the share of values that differ, the largest absolute difference and the largest difference relative to the largest absolute value of y. NA when a map is missing or the karyotypes differ.
kl2f_map_facts <- function(x, y, levels = NULL) {
  cls <- c("in", "out_in", "out_out", "out")
  na <- list(n_map = NA_integer_, same_keys = NA, in_domain_equal = NA, map_identical = NA)
  for (k in cls) { na[[paste0("n_", k)]] <- NA_integer_; na[[paste0("share_diff_", k)]] <- NA_real_; na[[paste0("max_abs_", k)]] <- NA_real_; na[[paste0("max_rel_", k)]] <- NA_real_ }
  if (is.null(x$map) || is.null(y$map)) return(na)
  kx <- as.character(x$map$k); ky <- as.character(y$map$k)
  out <- na; out$n_map <- length(kx)
  out$same_keys <- identical(kx, ky)
  if (!out$same_keys) return(out)
  dx <- x$map$in_domain; dy <- y$map$in_domain
  out$in_domain_equal <- !is.null(dx) && !is.null(dy) && identical(as.logical(dx), as.logical(dy))
  mx <- as.numeric(x$map$mean); my <- as.numeric(y$map$mean)
  out$map_identical <- identical(mx, my)
  if (!isTRUE(out$in_domain_equal)) return(out)
  dif <- mx != my; ab <- abs(mx - my)
  one <- function(sel) {
    if (!any(sel)) return(c(NA_real_, NA_real_, NA_real_))
    sc <- max(abs(my[sel]))
    c(mean(dif[sel]), max(ab[sel]), if (isTRUE(sc > 0)) max(ab[sel]) / sc else NA_real_)
  }
  d <- as.logical(dx); ins <- kl2f_in_set(kx, levels)
  sel <- list(`in` = d, out_in = !d & ins %in% TRUE, out_out = !d & ins %in% FALSE, out = !d)
  for (k in cls) {
    r <- one(sel[[k]])
    out[[paste0("n_", k)]] <- if (k %in% c("out_in", "out_out") && is.null(levels)) NA_integer_ else sum(sel[[k]])
    out[[paste0("share_diff_", k)]] <- r[1L]; out[[paste0("max_abs_", k)]] <- r[2L]; out[[paste0("max_rel_", k)]] <- r[3L]
  }
  out
}
# L2D-S6 change (end)

# ---- 5. The record of one data set and arm (the unit step's result) ------------------------------------------------------------

.kl2f_run_value <- function(info, item) if (is.null(info$run)) NA_character_ else kn_run2_record_value(info$run, item)

# L2D_C.F3 (begin; replaces lines 358-454 of the original; places, the karyotypes without data, the unit record)
# The place a record must have (a record that claims another variant, method or arm is a defect). `arm`: the arm key of the pair (oracle).
kl2f_places <- function(arm, rate_id) {   # L2D_C.F3
  ak <- kl2f_arm_key(arm, rate_id)   # L2D_C.F3
  x <- list(T = c(method = "ref_true_landscape", variant = "none", arm = "both"))
  for (v in c(KL2F$default_member, KL2F$fit_members)) x[[v]] <- c(method = "karst", variant = v, arm = ak)
  x   # L2D_C.F3
}   # L2D_C.F3
# The recorded outcome of a horizon as a category: a map that does not exist, a parent with no cell on the map, or neither (note 5.3: the first two depend on the counts alone, so they hit a form and the default together).
.kl2f_cat <- function(rec) {
  if (is.null(rec) || is.null(rec$status) || !length(rec$status)) return(NA_character_)
  s <- unname(rec$status)[1L]
  if (grepl("^fit has no map", s)) "no map" else if (grepl("^no start cell on the map", s)) "no start cell" else ""
}   # L2D_C.F3
# The cause of a status text, for the classes of 5.3.
kl2f_cause <- function(status) {
  s <- as.character(status)
  ifelse(is.na(s), "missing record", ifelse(grepl("^fit has no map", s), "no map", ifelse(grepl("^no start cell on the map", s), "no start cell", ifelse(grepl("^no positive population", s), "extinct",
         ifelse(grepl("^fit failed", s), "fit failed", ifelse(grepl("^engine error caught and recorded", s), "engine error", ifelse(grepl("^map empty or not finite", s), "map empty", ifelse(s == "missing", "missing record", "other"))))))))
}   # L2D_C.F3
# L2D_C.F3
# ---- the karyotypes without data (note 5.6) -------------------------------------------------------------------------------------------------
# The kind of every karyotype of the support set `U` by the training counts alone: `seen` (a cell at either time point), `missing` (a side without data: one copy step from a major, no cell at either time point, and for at least one
# such major the side opposite on that chromosome has cells: there the default infers one side from the other), `side` (any other unseen karyotype one copy step from a major), `far` (the rest). ONE definition of the majors:
# kn_cpl_domain() on the data set's training counts, the rule the fits themselves use (note 5.6). `counts`: the training counts (rows karyotypes, one column per time point).
# L2D_C.F4_fix (begin; audit 10a: the missing sides of the whole data set, not only those in the support, so that the ones outside it can be counted)
.kl2f_k_parts <- function(counts) {
  counts <- as.matrix(counts)
  seen <- rownames(counts)[rowSums(counts) > 0]
  dom <- kn_cpl_domain(counts)
  K <- km_parse_karyotypes(dom$majors)
  nb <- list()
  for (chr in seq_len(ncol(K))) for (dl in c(-1, 1)) {
    k <- K; k[, chr] <- k[, chr] + dl
    o <- K; o[, chr] <- o[, chr] - dl
    keep <- k[, chr] >= 1 & k[, chr] <= dom$max_cn
    if (any(keep)) nb[[length(nb) + 1L]] <- data.frame(k = km_format_karyotypes(k[keep, , drop = FALSE]), opp = km_format_karyotypes(o[keep, , drop = FALSE]), stringsAsFactors = FALSE)
  }   # L2D_C.F3
  nb <- if (length(nb)) do.call(rbind, nb) else data.frame(k = character(0), opp = character(0), stringsAsFactors = FALSE)
  unseen <- nb[!(nb$k %in% seen), , drop = FALSE]
  miss_k <- unique(unseen$k[unseen$opp %in% seen]); side_k <- setdiff(unique(unseen$k), miss_k)
  list(seen = seen, miss_k = miss_k, side_k = side_k)
}
kl2f_k_kinds <- function(U, counts) {
  p <- .kl2f_k_parts(counts); seen <- p$seen; miss_k <- p$miss_k; side_k <- p$side_k
  stats::setNames(ifelse(U %in% seen, "seen", ifelse(U %in% miss_k, "missing", ifelse(U %in% side_k, "side", "far"))), U)
}   # L2D_C.F4_fix (end of the block; the original function body above is split in two)
# L2D_C.F4_fix (end)
# L2D_C.F4_fix (begin; the missing sides counted for the unit record)
# The missing sides counted for the unit record (note 5.6, "Missing sides outside it are counted"; audit 10): in the support, outside it, with and without a map value, good and poor. One row per data set.
kl2f_miss_counts <- function(U, counts, mf) {
  p <- .kl2f_k_parts(counts); in_sup <- p$miss_k[p$miss_k %in% U]; out_sup <- setdiff(p$miss_k, U)
  data.frame(n_missing_all = length(p$miss_k), n_missing_support = length(in_sup), n_missing_outside = length(out_sup), n_with_map = if (is.null(mf)) NA_integer_ else sum(mf$in_map), n_without_map = if (is.null(mf)) NA_integer_ else sum(!mf$in_map),
             n_good = if (is.null(mf)) NA_integer_ else sum(mf$good), n_poor = if (is.null(mf)) NA_integer_ else sum(!mf$good), stringsAsFactors = FALSE)
}   # L2D_C.F4_fix
# L2D_C.F4_fix (end)
# The missing sides of one data set, split twice (note 5.6): by the TRUTH (good: true fitness above the start mean f0; poor: at or below it) and by the map (with a map value, or without). The split never uses an error of a
# forecast. `target`: the target record (ref_set, f0, U); `kinds`: kl2f_k_kinds(); `map_k`: the karyotypes of the default's map. NULL when f0 is not positive (the unit is left out and counted).
kl2f_miss_frame <- function(target, kinds, map_k) {
  f0 <- target$f0
  if (!is.numeric(f0) || !is.finite(f0) || f0 <= 0) return(NULL)
  k <- names(kinds)[kinds == "missing"]
  rs <- target$ref_set
  fit <- rs$fitness[match(k, rs$karyotype)]
  data.frame(karyotype = k, good = is.finite(fit) & fit > f0, in_map = k %in% as.character(map_k), stringsAsFactors = FALSE)
}   # L2D_C.F3
# The numbers of 5.6 for one forecast `q` (named, on the map; NULL: no forecast) at one horizon on the missing sides `mf`: p the true share of a karyotype at the horizon (cells of the truth on it over all cells of the truth), q the
# forecast's share. "too little on the good ones" = sum over the good of max(0, p - q); "too much" = sum over the good and the poor of max(0, q - p); the total error is their sum. Only sides with a map value
# enter the numbers; the true share on sides without one is told beside (n_nomap_*, p_nomap_*).
kl2f_miss_numbers <- function(th, q, mf) {
  p <- as.numeric(fm_on(th$truth_on_U, mf$karyotype)) / th$truth_cells
  qv <- if (is.null(q)) rep(NA_real_, nrow(mf)) else as.numeric(fm_on(q, mf$karyotype))
  w <- mf$in_map; g <- mf$good
  s <- function(sel, v) if (any(sel)) sum(v[sel]) else 0
  c(n_with = sum(w), n_good = sum(w & g), n_poor = sum(w & !g),
    p_good = s(w & g, p), p_poor = s(w & !g, p), q_good = s(w & g, qv), q_poor = s(w & !g, qv),
    little_good = s(w & g, pmax(0, p - qv)), little_poor = s(w & !g, pmax(0, p - qv)), much_good = s(w & g, pmax(0, qv - p)), much_poor = s(w & !g, pmax(0, qv - p)),
    n_nomap_good = sum(!w & g), n_nomap_poor = sum(!w & !g), p_nomap_good = s(!w & g, p), p_nomap_poor = s(!w & !g, p))
}   # L2D_C.F3
# The parts of d (note 5.6): the log score is a sum over karyotypes, so d = score(x) - score(y) is the exact sum of its parts over the karyotypes seen in training, the missing sides, the other unseen sides of a major, all other
# karyotypes of the support, and the true cells outside it (this part is 0: both forecasts have the same floor there). A part is not a score of its own.
kl2f_parts_one <- function(th, qx, qy, kinds, eps = fm_rules$eps) {
  t <- th$truth_on_U; total <- sum(t) + th$truth_out_cells
  lq <- function(q) { q <- q[q > 0] / sum(q[q > 0]); log((1 - eps) * fm_on(q, names(t)) + eps / th$S_size) }
  contrib <- t * (lq(qx) - lq(qy)) / total
  kk <- kinds[names(t)]
  c(seen = sum(contrib[kk == "seen"]), missing = sum(contrib[kk == "missing"]), side = sum(contrib[kk == "side"]), far = sum(contrib[kk == "far"]), out = 0, d = sum(contrib))
}   # L2D_C.F3
# L2D_C.F3
# ---- 5. The record of one data set (the unit step's result) ------------------------------------------------------------------
# One data set of the unit step (the oracle arm of option B). Everything it needs is in memory; the script reads the files.
#   id      one-row data frame: dataset_id, base_id, group, condition_id, set (the set id), level, event, rate_id, generator, design_id, stage, beta_own
#   arm     the arm key of this pair (oracle)
#   recs    named list of record infos (kl1f_done): F-L2d-U0, the forms' forecasts (F-L2d-U2 ...), T (NULL where absent). An info is list(rec, status, result_sha, parent_sha, forecast_id, run)
#   fits    list by fit variant (L2d-U0, L2d-U2, ...), each list(id, sha_now, result_sha)
#   target  the target record (NULL when none) and no_target its recorded reason (a data set that is usable but has no target record is a class of its own: note 5.3)
#   dsi     what the DATA SET says (note 5.3 reads the first and the third class from the data set, not from the target record): list(no_cells, scored (named logical by horizon), counts (matrix or NULL))
# Returns members (one row per member and horizon), pair (one row per form against the default: identity (a) to (c) and the map facts), item_d, miss (the numbers of 5.6 per member and horizon), parts (the parts of d).
kl2f_unit_record <- function(id, arm, recs, fits, target, no_target = NULL, dsi, fit_members = KL2F$fit_members) {
  d <- id$dataset_id; rate <- id$rate_id   # L2D_C.F3
  cn <- kl2f_cond(id$condition_id)                 # the level, the set and the condition id of a data set belong together, and the data set's own id names the condition (a level swapped between two data sets is a defect)
  if (!identical(cn$set, as.character(id$set_id)) || !identical(cn$level, as.character(id$level)) || !isTRUE(cn$event == id$event) || !grepl(id$condition_id, d, fixed = TRUE))
    kl2f_defect(sprintf("%s: the data set's level, set and condition id do not belong together", d), "S-CF")
  beta_row <- kl2f_beta_row(arm, id$beta_own)   # L2D_C.F3
  no_cells <- isTRUE(dsi$no_cells)
  if (is.null(target) && is.null(no_target)) kl2f_defect(paste0(d, ": neither a target record nor its recorded reason"))   # L2D_C.F3
  th <- NULL   # L2D_C.F3
  if (!is.null(target)) { th <- ke4_target_horizons(target); fm_check_target(th$target) }
  hzn <- as.character(KE4$horizons)
  scored <- if (is.null(th)) stats::setNames(rep(NA, 3L), hzn) else th$scored
  ds_scored <- stats::setNames(vapply(hzn, function(h) isTRUE(unname(dsi$scored[h])), NA), hzn)
  if (!is.null(th) && !identical(unname(scored), unname(ds_scored))) kl2f_defect(sprintf("%s: the horizons kept by the target record differ from the data set's scored_forecast (C3)", d), "S-CF")
  places <- kl2f_places(arm, rate)   # L2D_C.F3
  for (nm in names(recs)) {   # L2D_C.F3
    info <- recs[[nm]]; if (!kl1f_done(info)) next   # L2D_C.F3
    rc <- info$rec; w <- places[[nm]]   # L2D_C.F3
    if (!identical(as.character(rc$dataset_id), d) || !identical(as.character(rc$method), w[["method"]]) || !identical(as.character(rc$variant), w[["variant"]]) || !identical(as.character(rc$arm), w[["arm"]]))   # L2D_C.F3
      kl2f_defect(sprintf("%s: the record of %s is not the record of its place (data set %s, method %s, variant %s, arm %s; wanted %s, %s, %s)", d, nm, rc$dataset_id, rc$method, rc$variant, rc$arm, w[["method"]], w[["variant"]], w[["arm"]]))   # L2D_C.F3
  }   # L2D_C.F3
  ida <- function(m) kl1f_id_a(recs[[m]], fits[[KL2F$fit_variant_of[[m]]]])
  ida_default <- if (kl1f_done(recs[[KL2F$default_member]])) ida(KL2F$default_member) else list(ok = NA, reason = "a: the planned F-L2d-U0 has no completed record")
  ida_x <- stats::setNames(lapply(fit_members, ida), fit_members)
  mem <- list(default = list(info = recs[[KL2F$default_member]], source = KL2F$default_member))
  for (m in fit_members) mem[[m]] <- list(info = recs[[m]], source = m)
  mem$T <- list(info = recs[["T"]], source = "T"); mem$NC <- list(info = NULL, source = "NC")
  cache <- list()   # L2D_C.F3
  units_of_info <- function(info) {   # L2D_C.F3
    key <- info$forecast_id %||% paste(info$rec$method, info$rec$arm, info$rec$variant, sep = "|")   # L2D_C.F3
    if (!is.null(cache[[key]])) return(cache[[key]])   # L2D_C.F3
    u <- kl2f_units_of(info$rec, target, scored, no_target)   # L2D_C.F3
    cache[[key]] <<- u   # L2D_C.F3
    u   # L2D_C.F3
  }   # L2D_C.F3
  rows <- lapply(names(mem), function(m) {   # L2D_C.F3
    x <- mem[[m]]   # L2D_C.F3
    u <- if (m == "NC") kl2f_units_of(NULL, target, scored, no_target) else if (is.null(x$info) || !kl1f_done(x$info)) kl2f_units_of_missing(scored, "missing") else units_of_info(x$info)   # L2D_C.F3
    u$member <- m; u$source_member <- x$source %||% NA_character_   # L2D_C.F3
    u$forecast_id <- if (m == "NC") paste(d, "fc", "no_change", "both", "none", sep = "__") else if (is.null(x$info)) NA_character_ else x$info$forecast_id %||% NA_character_   # L2D_C.F3
    u$start_share <- if (m == "NC") 1 else if (!is.null(x$info) && kl1f_done(x$info)) as.numeric(x$info$rec$start_share) else NA_real_   # L2D_C.F3
    u$ds_no_cells <- no_cells; u$has_target <- !is.null(target); u$ds_scored <- unname(ds_scored[as.character(u$horizon)])
    u$truth_valid <- (!no_cells && !is.null(target)) & u$ds_scored
    u   # L2D_C.F3
  })   # L2D_C.F3
  members <- do.call(rbind, rows); rownames(members) <- NULL   # L2D_C.F3
  pair <- do.call(rbind, lapply(fit_members, function(m) kl2f_pair_row(id, arm, beta_row, mem, recs, ida_default, ida_x[[m]], m)))
  phys <- recs[intersect(c(KL2F$default_member, fit_members), names(recs))]
  item_d <- kl1f_item_d(lapply(phys, function(i) if (kl1f_done(i)) i$rec else NULL))   # L2D_C.F3
  # the numbers of 5.6 and the parts of d: only where the data set has cells, a target and a default map; a unit whose start mean fitness is not positive is left out and counted
  miss <- list(); parts <- list(); f0_left_out <- FALSE; miss_counts <- NULL   # L2D_C.F4_fix
  dmap <- if (kl1f_done(recs[[KL2F$default_member]])) recs[[KL2F$default_member]]$rec$map else NULL
  if (!is.null(th) && !no_cells && !is.null(dsi$counts) && !is.null(dmap)) {
    kinds <- kl2f_k_kinds(target$U, dsi$counts)
    mf <- kl2f_miss_frame(target, kinds, dmap$k)
    if (is.null(mf)) f0_left_out <- TRUE
    miss_counts <- kl2f_miss_counts(target$U, dsi$counts, mf)   # L2D_C.F4_fix: the missing sides outside the support and without a map value are counted (audit 10)
    for (h in hzn[scored %in% TRUE]) {
      thh <- target$horizons[[h]]
      P <- target$parent[target$parent > 0]
      ls_of <- function(m) { u <- members[members$member == m & members$horizon == as.numeric(h), , drop = FALSE]; if (nrow(u) == 1L && identical(u$status, "ok")) u$log_score else NA_real_ }
      qs <- list(default = mem$default$info, T = mem$T$info)
      for (m in fit_members) qs[[m]] <- mem[[m]]$info
      q_of <- function(m) { i <- qs[[m]]; if (is.null(i) || !kl1f_done(i) || !identical(unname(i$rec$status[h]), "ok")) NULL else i$rec$q[[h]] }
      if (!is.null(mf)) {
        r <- list(truth = kl2f_miss_numbers(thh, NULL, mf), NC = kl2f_miss_numbers(thh, P / sum(P), mf))
        for (m in names(qs)) { q <- q_of(m); if (!is.null(q)) r[[m]] <- kl2f_miss_numbers(thh, q, mf) }
        miss[[length(miss) + 1L]] <- do.call(rbind, lapply(names(r), function(m) data.frame(member = m, horizon = as.numeric(h), as.list(r[[m]]), stringsAsFactors = FALSE)))
      }   # L2D_C.F3
      qd <- q_of("default")
      if (!is.null(qd)) for (m in c(fit_members, "T")) {
        qx <- q_of(m); if (is.null(qx)) next
        pp <- kl2f_parts_one(thh, qx, qd, kinds)
        dd <- ls_of(m) - ls_of("default")
        if (is.finite(dd) && abs(pp[["d"]] - dd) > 1e-9) kl2f_defect(sprintf("%s: the parts of d do not add up to d at horizon %s for %s (%g against %g)", d, h, m, pp[["d"]], dd), "S-CF")
        parts[[length(parts) + 1L]] <- data.frame(member = m, horizon = as.numeric(h), as.list(pp), stringsAsFactors = FALSE)
      }   # L2D_C.F3
    }   # L2D_C.F3
  }   # L2D_C.F3
  miss <- if (length(miss)) do.call(rbind, miss) else NULL
  parts <- if (length(parts)) do.call(rbind, parts) else NULL
  list(id = id, arm = arm, members = members, scored = scored, pair = pair, item_d = item_d, miss = miss, parts = parts, f0_left_out = f0_left_out,   # L2D_C.F4_fix
       miss_counts = miss_counts, n_scored_horizons = sum(scored %in% TRUE))   # L2D_C.F4_fix
}   # L2D_C.F3
# L2D_C.F3 (end)

.kl2f_q_same <- function(x, y, h) if (is.null(x) || is.null(y)) NA else identical(x$q[[h]], y$q[[h]])

# L2D_C.F3 (begin; replaces lines 458-481 of the original; the pair row)
# The pair row of (form, default) (note 6): identity (a) of both records, (b) with T's own rate, (c), the map facts against the default, and `one_sided`: a no-map or no-start-cell outcome in ONE member of the pair only, which
# cannot happen in a correct run (the map depends on the counts alone, note 5.3) and is a stop. `ida_x`: identity (a) of the form's record against its fit.
kl2f_pair_row <- function(id, arm, beta_row, mem, recs, ida_default, ida_x, member) {
  fx <- mem[[member]]$info; fy <- mem[["default"]]$info   # L2D_C.F3
  row <- data.frame(dataset_id = id$dataset_id, base_id = id$base_id, group = id$group, set = id$set_id, level = id$level, event = id$event, generator = id$generator, arm = arm, member = member,
                    id_a = NA, id_b = NA, id_c = NA, one_sided = FALSE, reason = "", stringsAsFactors = FALSE)
  why <- character(0)   # L2D_C.F3
  a_ok <- c(ida_default$ok, if (kl1f_done(fx)) ida_x$ok)                       # NA entries are members that do not exist   # L2D_C.F3
  row$id_a <- if (any(a_ok %in% FALSE)) FALSE else if (kl1f_done(fx) && isTRUE(ida_default$ok) && isTRUE(ida_x$ok)) TRUE else NA   # L2D_C.F3
  if (isFALSE(ida_default$ok)) why <- c(why, ida_default$reason)   # L2D_C.F3
  if (kl1f_done(fx) && isFALSE(ida_x$ok)) why <- c(why, sub("^a:", "a (first member):", ida_x$reason))   # L2D_C.F3
  mf <- kl2f_map_facts(list(map = NULL), list(map = NULL))   # L2D_C.F3
  if (kl1f_done(fx) && kl1f_done(fy)) {   # L2D_C.F3
    x <- fx$rec; y <- fy$rec   # L2D_C.F3
    tdone <- kl1f_done(recs[["T"]])
    b <- kl2f_id_b(x, y, id$dataset_id, beta_row, fx$parent_sha, fy$parent_sha, recs[["T"]]$parent_sha %||% NA_character_, T_done = tdone, Trec = if (tdone) recs[["T"]]$rec else NULL, beta_own = id$beta_own)
    row$id_b <- b$ok; if (isFALSE(b$ok)) why <- c(why, b$reason)   # L2D_C.F3
    cc <- kl1f_id_c(x, y); row$id_c <- cc$ok; if (isFALSE(cc$ok)) why <- c(why, cc$reason)   # L2D_C.F3
    cx <- .kl2f_cat(x); cy <- .kl2f_cat(y)
    row$one_sided <- (cx %in% c("no map", "no start cell") || cy %in% c("no map", "no start cell")) && !identical(cx, cy)
    if (row$one_sided) why <- c(why, sprintf("a no-map or no-start-cell outcome in one member only (%s: %s, default: %s)", member, cx, cy))
    mf <- kl2f_map_facts(x, y, x$fit_info$levels)   # L2D_C.F3
    for (h in c("11", "26", "70")) row[[paste0("q_identical_", h)]] <- .kl2f_q_same(x, y, h)   # L2D_C.F3
  } else for (h in c("11", "26", "70")) row[[paste0("q_identical_", h)]] <- NA   # L2D_C.F3
  row$reason <- paste(why, collapse = "; ")   # L2D_C.F3
  cbind(row, as.data.frame(mf, stringsAsFactors = FALSE))   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3 (end)

# ---- 6. Row F (N 10) -----------------------------------------------------------------------------------------------------------

# N 10.1: the word of a cell. `st`: a cell row with n_base, D, D_low, D_high, gamma, gamma_low. Tested in this order; the first rule that holds gives the word:
# "no word" (fewer than 6 bases), "open" (gamma's lower end not above 0: no margin exists), "cost", "help", "none", "open".
kl2f_word <- function(st, margin = KL1F$margin) {
  if (!isTRUE(st$n_base >= KL1F$min_base) || !identical(as.character(st$status), "ok") || !isTRUE(is.finite(st$D_low))) return("no word")
  if (!isTRUE(st$gamma_low > 0)) return("open")
  m <- margin * st$gamma
  if (isTRUE(st$D < -m) && isTRUE(st$D_high < 0)) return("cost")
  if (isTRUE(st$D > m) && isTRUE(st$D_low > 0)) return("help")
  if (isTRUE(st$D_low >= -m) && isTRUE(st$D_high <= m)) return("none")
  "open"
}
.kl2f_num <- function(x) if (is.finite(x)) formatC(x, digits = 3, format = "g", width = 1L) else "NA"
.kl2f_where <- function(lo, hi) if (isTRUE(hi < 0)) "below 0" else if (isTRUE(lo > 0)) "above 0" else "across 0"
# The sentences of A 5.5, word for word (N 10.2); "x% of the headroom" is 100 * D / gamma with the interval of D* / gamma*.
kl2f_sentence <- function(row, st, reading = "", form = "U2") {   # L2D-S6 change
  d <- sprintf("%s [%s, %s]", .kl2f_num(st$D), .kl2f_num(st$D_low), .kl2f_num(st$D_high))
  # L2D-FC fix1 (begin; finding 10): `cost` states the fall as a positive size, with its interval [-D_high, -D_low]; x% of the headroom is 100 * D / gamma with the interval of D* / gamma* (N 10.2), for cost as its magnitude
  pctx <- function(r, lo, hi) if (isTRUE(is.finite(r))) sprintf("%s%% [%s%%, %s%%]", .kl2f_num(100 * r), .kl2f_num(100 * lo), .kl2f_num(100 * hi)) else "NA%"
  fall <- sprintf("%s [%s, %s]", .kl2f_num(-st$D), .kl2f_num(-st$D_high), .kl2f_num(-st$D_low))
  s <- switch(row,
    fail = sprintf("`%s` gives no forecast in %s%% of the cases where `U0` does. The forecast row is not read.", form, .kl2f_num(100 * st$share_no_forecast)),   # L2D-S6 change
    `open (counts)` = "Too little to tell.",
    cost = sprintf("`%s` costs in forecasts: the log score falls by %s nat per cell, which is %s of the headroom.", form, fall, pctx(-st$ratio, -st$ratio_high, -st$ratio_low)),   # L2D-S6 change
    help = sprintf("`%s` helps in forecasts on these simulations: %s, %s of the headroom. The simulator holds no general direction, so this is a property of its landscapes.", form, d, pctx(st$ratio, st$ratio_low, st$ratio_high)),   # L2D-S6 change
  # L2D-FC fix1 (end)
    none = "No material difference in forecasts: the change is within one tenth of the headroom.",
    open = sprintf("Too little to tell within the margin: %s nat per cell; its interval lies %s; headroom %s.", d, .kl2f_where(st$D_low, st$D_high),
                   if (isTRUE(st$gamma_low > 0)) .kl2f_num(st$gamma) else "none measured"),
    not_readable = "",
    "")
  if (identical(reading, "default_arm") && row != "not_readable") s <- paste(s, KL2F$default_arm_caveat)
  s
}
# N 10.2: the row of a cell, tested from the top.
#   st      the cell's statistics (kl1f_cell_stat on log_score) plus n_fail_den, n_fail_num (the denominator and numerator of `fail`)
#   ready   list(class_table = TRUE/FALSE, s6d_open = TRUE/FALSE, n_not_complete = integer): the state of the classification of N 9.7 for this cell   # L2D-S6 change
# Returns list(row, word, sentence, share_no_forecast).
kl2f_row <- function(st, ready, reading = "", margin = KL1F$margin, form = "U2") {   # L2D-S6 change
  share <- if (isTRUE(st$n_fail_den > 0)) st$n_fail_num / st$n_fail_den else NA_real_
  st$share_no_forecast <- share
  if (!isTRUE(ready$class_table) || isTRUE(ready$s6d_open) || isTRUE(ready$n_not_complete > 0))   # L2D-S6 change
    return(list(row = "not_readable", word = NA_character_, sentence = "", share_no_forecast = share))
  if (isTRUE(share > KL2F$fail_share)) return(list(row = "fail", word = NA_character_, sentence = kl2f_sentence("fail", st, reading, form), share_no_forecast = share))   # L2D-S6 change
  w <- kl2f_word(st, margin)
  if (w == "no word") return(list(row = "open (counts)", word = w, sentence = kl2f_sentence("open (counts)", st, reading, form), share_no_forecast = share))   # L2D-S6 change
  list(row = w, word = w, sentence = kl2f_sentence(w, st, reading, form), share_no_forecast = share)   # L2D-S6 change
}

# ---- 7. Cells and assembly of the tables (N 9.5, 9.6) ------------------------------------------------------------------------

.kl2f_ev <- function(M, member, ms) M[[member]]$status == "ok" & is.finite(as.numeric(M[[member]][[ms]]))
# L2D_C.F3 (begin; replaces lines 536-549 of the original; the cells of stage C)
kl2f_boot_key <- function(pair, set, arm, split, at, measure) paste("L2F|boot", pair, "l2d_cpl", set, arm, KL2F$rate, split, at, measure, sep = "|")   # note 5.8: the key of D and Gamma of a cell
# The units of one cell: the set (a level, a level with the event, the twin) and the split (none, one horizon, one simulator, the data sets the fit curve kept).
.kl2f_in_cell <- function(UF, set, split_by, at, kept = NULL) {
  sel <- UF$set == set
  switch(split_by, none = sel, horizon = sel & UF$horizon == as.numeric(at), generator = sel & UF$generator == at,
         kept = sel & !is.null(kept) & UF$dataset_id %in% kept, stop("unknown split ", split_by, call. = FALSE))
}   # L2D_C.F3
# The same for the planned data sets (one per data set; every horizon is planned, so the unit count is three per data set, one for a horizon split).
.kl2f_plan_cell <- function(planned, set, split_by, at, kept = NULL) {   # L2D_C.F4_fix: `kept` (audit 13): the planned counts of the kept split are those of the kept data sets, not of the whole set
  sel <- planned$set_id == set
  if (split_by == "generator") sel <- sel & planned$generator == at
  if (split_by == "kept") sel <- sel & !is.null(kept) & planned$dataset_id %in% kept   # L2D_C.F4_fix
  sel   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3 (end)

# The position (N 9.5) of one cell: G_m = median over bases of the per-base mean of the member's log score minus N's, on the units evaluable for default, F-L2d-U2, N and T together;
# pos = G_m / G_T where G_T's interval lies above 0. 0 is the neutral forecast, 1 the true-landscape forecast. Written anew: the original names O-L1e's member list.
kl2f_position_cell <- function(UF, M, keep, key, members = c("default", "F-L2d-U2", "NC", "T")) {   # L2D-S6 change   # L2D_C.F3
  all_m <- members   # L2D-S6 change
  ok <- keep & UF$truth_valid %in% TRUE
  for (m in all_m) ok <- ok & .kl2f_ev(M, m, "log_score")
  base <- UF$base_key[ok]
  ids <- sort(unique(as.character(base)), method = "radix")
  rows <- lapply(all_m, function(m) data.frame(member = m, n_units = sum(ok), n_base = length(ids), mean_level = NA_real_, G = NA_real_, G_low = NA_real_, G_high = NA_real_,
                                               pos = NA_real_, pos_low = NA_real_, pos_high = NA_real_, ratio_median = NA_real_, ratio_low = NA_real_, ratio_high = NA_real_, stringsAsFactors = FALSE))
  names(rows) <- all_m
  if (length(ids) < KL1F$min_base) return(do.call(rbind, rows))
  bi <- fm_boot_indices(ids, key, KL1F$n_boot)
  ls_of <- function(m) as.numeric(M[[m]][["log_score"]])[ok]
  lsn <- ls_of("NC")   # L2D_C.F3
  gstar <- list()
  for (m in all_m) {
    v <- ls_of(m) - lsn
    b <- .kl1f_base_means(base, v, ids)
    gstar[[m]] <- .kl1f_rowmed(matrix(b[bi$idx], nrow = KL1F$n_boot))
    ci <- fm_interval(gstar[[m]])
    rows[[m]]$G <- stats::median(b); rows[[m]]$G_low <- ci[1L]; rows[[m]]$G_high <- ci[2L]
    rows[[m]]$mean_level <- stats::median(.kl1f_base_means(base, ls_of(m), ids))
    r <- as.numeric(M[[m]][["ratio"]])[ok]
    rb <- vapply(ids, function(bb) { z <- r[as.character(base) == bb & is.finite(r)]; if (length(z)) stats::median(z) else NA_real_ }, 0)
    if (any(is.finite(rb))) {
      rs <- fm_interval(.kl1f_rowmed(matrix(rb[bi$idx], nrow = KL1F$n_boot), na_rm = TRUE))
      rows[[m]]$ratio_median <- stats::median(rb, na.rm = TRUE); rows[[m]]$ratio_low <- rs[1L]; rows[[m]]$ratio_high <- rs[2L]
    }
  }
  gt <- rows[["T"]]
  if (isTRUE(gt$G_low > 0)) for (m in all_m) {
    pos <- gstar[["T"]] > 0
    q <- fm_interval((gstar[[m]] / gstar[["T"]])[pos])
    rows[[m]]$pos <- rows[[m]]$G / gt$G; rows[[m]]$pos_low <- q[1L]; rows[[m]]$pos_high <- q[2L]
  }
  do.call(rbind, rows)
}

.kl2f_bind <- function(rows) { rows <- Filter(Negate(is.null), rows); if (!length(rows)) NULL else { x <- do.call(rbind, rows); rownames(x) <- NULL; x } }

# L2D_C.F3 (begin; replaces lines 592-614 of the original; the unit tables)
# The unit table and the unit frame from the records of all data sets (note 5.3): one row per (data set, horizon, member); the unit frame `UF` is the "no change" rows (one per data set and horizon), `M` the members' rows aligned to it.
# No cells file: truth validity is read from the data set (note 3.4): `truth_valid` is set by the unit record.
kl2f_unit_tables <- function(recs) {
  if (!length(recs)) kl2f_defect("no unit record")   # L2D_C.F3
  U <- .kl2f_bind(lapply(recs, function(r) {   # L2D_C.F3
    i <- r$id; m <- r$members   # L2D_C.F3
    base <- data.frame(dataset_id = i$dataset_id, base_id = as.character(i$base_id), group = i$group, condition_id = i$condition_id, set = i$set_id, level = i$level, event = i$event,
                       rate_id = i$rate_id, generator = i$generator, design_id = i$design_id, stage = i$stage, arm = r$arm, stringsAsFactors = FALSE)
    cbind(base[rep(1L, nrow(m)), , drop = FALSE], m)   # L2D_C.F3
  }))   # L2D_C.F3
  U$unit_id <- paste(U$dataset_id, U$arm, U$horizon, sep = "|")   # L2D_C.F3
  U <- U[order(U$dataset_id, U$arm, U$horizon, match(U$member, KL2F$members), method = "radix"), , drop = FALSE]; rownames(U) <- NULL   # L2D_C.F3
  UF <- U[U$member == "NC", , drop = FALSE]; rownames(UF) <- NULL   # L2D_C.F3
  UF$base_key <- UF$base_id   # L2D_C.F3
  M <- lapply(KL2F$members, function(mm) {   # L2D_C.F3
    x <- U[U$member == mm, , drop = FALSE]   # L2D_C.F3
    x <- x[match(UF$unit_id, x$unit_id), , drop = FALSE]   # L2D_C.F3
    x$status[is.na(x$status)] <- "missing"   # L2D_C.F3
    x   # L2D_C.F3
  }); names(M) <- KL2F$members   # L2D_C.F3
  list(U = U, UF = UF, M = M)   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3 (end)

# L2D_C.F3 (begin; replaces lines 616-811 of the original; cells, row F, the headroom, the trends, the numbers of 5.6, the assembly)
# ---- the classes of 5.3, the counts, the default's share --------------------------------------------------------------------------------------
# Every unit (data set, horizon) of a form is put into exactly one class, tested from the top (note 5.3). The first and the third class are read from the DATA SET (no cells; scored_forecast), the second from the missing
# target record. A missing reference must never pass as "truth not valid". `UF`, `M`: kl2f_unit_tables(); `usable`: TRUE where the pair of the form and the default passed identity (a) to (c).
# Returns a data frame (one row per unit): class (no_cells, no_target, truth_invalid, none_both, form_only_missing, default_only_missing, lost_T, unit) and cause.
kl2f_class_units <- function(UF, M, form, usable = rep(TRUE, nrow(UF))) {
  ev <- function(m) .kl2f_ev(M, m, "log_score")
  dok <- ev("default"); fok <- ev(form) & usable; tok <- ev("T")
  cls <- rep(NA_character_, nrow(UF)); cause <- rep("", nrow(UF))
  put <- function(sel, k, ca = "") { sel <- sel & is.na(cls); if (!any(sel)) return(invisible()); cls[sel] <<- k; cause[sel] <<- if (length(ca) == 1L) ca else ca[sel] }
  put(UF$ds_no_cells %in% TRUE, "no_cells")
  put(!(UF$has_target %in% TRUE), "no_target", sub("^no target record: ?", "", as.character(M[["NC"]]$status)))
  put(!(UF$ds_scored %in% TRUE), "truth_invalid")
  put(!dok & !fok, "none_both", kl2f_cause(ifelse(!ev(form), M[[form]]$status, M[["default"]]$status)))
  put(dok & !fok, "form_only_missing", ifelse(ev(form), "pair failed (b) or (c)", kl2f_cause(M[[form]]$status)))
  put(!dok & fok, "default_only_missing", kl2f_cause(M[["default"]]$status))
  put(dok & fok & !tok, "lost_T")
  put(dok & fok & tok, "unit")
  data.frame(class = cls, cause = cause, stringsAsFactors = FALSE)
}   # L2D_C.F3
KL2F$classes <- c("no_cells", "no_target", "truth_invalid", "none_both", "form_only_missing", "default_only_missing", "lost_T", "unit")
# The counts of the classes per form, set, simulator and horizon; they add up to the planned units (asserted by the caller); `cause` is kept for the classes that name one.
kl2f_unit_class_counts <- function(UF, M, forms, usable) {
  out <- lapply(forms, function(f) {
    k <- kl2f_class_units(UF, M, f, usable[[f]])
    d <- data.frame(form = kl2f_token(f), set = UF$set, generator = UF$generator, horizon = UF$horizon, class = k$class, cause = ifelse(k$class %in% c("no_target", "none_both", "form_only_missing", "default_only_missing"), k$cause, ""), stringsAsFactors = FALSE)
    a <- stats::aggregate(list(n = rep(1L, nrow(d))), d, sum)
    a[order(a$form, a$set, a$generator, a$horizon, match(a$class, KL2F$classes), a$cause, method = "radix"), , drop = FALSE]
  })   # L2D_C.F3
  x <- do.call(rbind, out); rownames(x) <- NULL; x
}   # L2D_C.F3
# The default's own share per set (note 5.3): units with a valid truth where the default has no ok forecast, over all units with a valid truth. It gives no row; it says for which part of the data a forecast exists.
kl2f_default_share <- function(UF, M) {
  tv <- UF$truth_valid %in% TRUE; dm <- tv & !.kl2f_ev(M, "default", "log_score")
  x <- do.call(rbind, lapply(unique(UF$set), function(s) { i <- UF$set == s; data.frame(set = s, n_valid = sum(tv & i), n_default_missing = sum(dm & i), share = if (sum(tv & i)) sum(dm & i) / sum(tv & i) else NA_real_, stringsAsFactors = FALSE) }))
  ef <- x[x$set %in% KL2F$levels & is.finite(x$share), , drop = FALSE]
  x$gap_event_free <- if (nrow(ef) >= 2L) max(ef$share) - min(ef$share) else NA_real_
  x$gap_over_bound <- isTRUE(x$gap_event_free[1L] > KL2F$default_gap)
  x   # L2D_C.F3
}   # L2D_C.F3
# L2D_C.F3
# ---- statistics by base --------------------------------------------------------------------------------------------------------------------
# The median over bases of the per-base mean of `v`, with the interval of whole-base resamples under `key` (note 5.1; fewer than KL1F$min_base bases: no interval).
.kl2f_base_stat <- function(base, v, key) {
  ids <- sort(unique(as.character(base)), method = "radix")   # L2D_C.F3
  out <- list(n_base = length(ids), median = NA_real_, low = NA_real_, high = NA_real_)
  if (!length(ids)) return(out)
  b <- .kl1f_base_means(base, v, ids)
  out$median <- stats::median(b)
  if (length(ids) >= KL1F$min_base) {
    bi <- fm_boot_indices(ids, key, KL1F$n_boot)
    ci <- fm_interval(.kl1f_rowmed(matrix(b[bi$idx], nrow = KL1F$n_boot)))
    out$low <- ci[1L]; out$high <- ci[2L]
  }   # L2D_C.F3
  out   # L2D_C.F3
}   # L2D_C.F3
# D_all (note 5.3, beside, no word): a missing forecast is scored as "no change" (E1 6), so a unit missing in both gives d = 0.
kl2f_cell_all <- function(UF, M, first, baseline, keep, key) {
  tv <- keep & UF$truth_valid %in% TRUE & .kl2f_ev(M, "NC", "log_score")
  ls <- function(m) { v <- as.numeric(M[[m]][["log_score"]]); ifelse(.kl2f_ev(M, m, "log_score"), v, as.numeric(M[["NC"]][["log_score"]])) }
  s <- ls(first) - ls(baseline)
  st <- kl1f_dg(UF$base_key[tv], s[tv], NULL, key)
  list(D_all = st$D, D_all_low = st$D_low, D_all_high = st$D_high, n_base_all = st$n_base)
}   # L2D_C.F3
# L2D_C.F3
# ---- cells, row F per form and level, the headroom per level, the common margin (note 5.1, 5.2, 5.5) --------------------------------------------------
# The cells: every pair x set x split x measure. A form against the default gives the seven measures (D and Gamma by kl1f_cell_stat), the direct pairs the log score only (D, no word). `usable`: per form a logical per unit (the
# pair held identity (a) to (c)); `forms`: the forms the option plans. Returns a data frame, one row per cell.
kl2f_cells <- function(UF, M, forms, usable, planned, kept = NULL) {
  rows <- list(); n <- 0L
  splits <- KL2F$splits; if (!is.null(kept)) splits <- rbind(splits, data.frame(split_by = "kept", at = "in", stringsAsFactors = FALSE))
  sets <- KL2F$sets[KL2F$sets$set %in% UF$set, , drop = FALSE]
  ai <- kl2f_axis_info(sets$set)   # L2D_C.F4_fix (audit 9)
  for (ip in seq_len(nrow(KL2F$pairs))) {   # L2D_C.F3
    pr <- KL2F$pairs[ip, ]   # L2D_C.F3
    if (!(pr$first %in% forms) || !(pr$baseline == "default" || pr$baseline %in% forms)) next
    tok <- paste0(kl2f_token(pr$first), "-", kl2f_token(pr$baseline))   # L2D_C.F3
    ok_pair <- usable[[pr$first]] & (if (pr$baseline == "default") TRUE else usable[[pr$baseline]])   # L2D_C.F3
    for (si in seq_len(nrow(sets))) for (k in seq_len(nrow(splits))) {
      sp <- splits[k, ]
      keep <- .kl2f_in_cell(UF, sets$set[si], sp$split_by, sp$at, kept) & ok_pair
      pl <- .kl2f_plan_cell(planned, sets$set[si], sp$split_by, sp$at, kept)   # L2D_C.F4_fix
      for (ms in if (pr$kind == "vs_default") KL2F$measures else "log_score") {
        key <- kl2f_boot_key(tok, sets$set[si], "oracle", sp$split_by, sp$at, ms)
        keyW <- kl2f_boot_key(tok, sets$set[si], "oracle", paste0(sp$split_by, "_wide"), sp$at, ms)
        cs <- kl1f_cell_stat(UF, M, pr$first, pr$baseline, ms, keep, key, keyW, acted = NULL)   # L2D_C.F3
        cs <- cs[setdiff(names(cs), c("n_ds_acted", "n_base_acted", "w1ratio_first", "w1ratio_first_low", "w1ratio_first_high", "D_interval_degenerate", "n_base_wide", "label_wide"))]   # L2D_C.F3
        ca <- if (ms == "log_score") kl2f_cell_all(UF, M, pr$first, pr$baseline, keep, kl2f_boot_key(tok, sets$set[si], "oracle", paste0(sp$split_by, "_all"), sp$at, ms))
              else list(D_all = NA_real_, D_all_low = NA_real_, D_all_high = NA_real_, n_base_all = NA_integer_)
        n <- n + 1L
        rows[[n]] <- c(list(pair = tok, member = pr$first, baseline = pr$baseline, kind = pr$kind, set = sets$set[si], group = sets$group[si], level = sets$level[si], axis = sets$axis[si],
                            axis_label = ai$axis_label[si], axis_own_event = ai$axis_own_event[si],   # L2D_C.F4_fix (audit 9)
                            split_by = sp$split_by, at = sp$at, measure = ms,
                            main = pr$kind == "vs_default" && sets$set[si] %in% KL2F$levels && sp$split_by == "none" && ms == "log_score",
                            n_ds_planned = sum(pl), n_units_planned = sum(pl) * (if (sp$split_by == "horizon") 1L else length(KL2F$horizons)),
                            fewer_than_10_bases = isTRUE(cs$n_base < 10L && cs$n_base >= KL1F$min_base)),
                       cs, ca, list(key = key, seed = km_seed(key)))
      }   # L2D_C.F3
    }   # L2D_C.F3
  }   # L2D_C.F3
  .kl2f_rows_df(rows)
}   # L2D_C.F3
# Row F: one row per form, set and split reading (note 5.2): the rule of r3 6.5, unchanged: not_readable, fail, open (counts), then the word. `ready`: list(class_table, checks_open, stop_open, pending) (pending: dataset_id, variant).
kl2f_rowF <- function(C, UF, M, usable, ready, kept = NULL) {   # L2D_C.F4_fix: `kept` (audit 13)
  vs <- C[C$kind == "vs_default" & C$measure == "log_score", , drop = FALSE]
  out <- lapply(seq_len(nrow(vs)), function(i) {
    x <- vs[i, , drop = FALSE]
    in_cell <- .kl2f_in_cell(UF, x$set, x$split_by, x$at, kept)   # L2D_C.F4_fix: the kept split needs its list, else `fail`'s denominator is 0 and `fail` can never be met (audit 13)
    tv <- in_cell & UF$truth_valid %in% TRUE
    den <- tv & .kl2f_ev(M, "default", "log_score")
    num <- den & (!.kl2f_ev(M, x$member, "log_score") | !usable[[x$member]])
    pend <- ready$pending
    n_nc <- if (is.null(pend) || !nrow(pend)) 0L else sum(pend$dataset_id %in% unique(UF$dataset_id[in_cell]) & (!("variant" %in% names(pend)) | pend$variant %in% c(x$member, KL2F$default_member, "none")))
    st <- as.list(x[1L, ]); st$n_fail_den <- sum(den); st$n_fail_num <- sum(num)
    rd <- list(class_table = isTRUE(ready$class_table) && !isTRUE(ready$checks_open), s6d_open = isTRUE(ready$stop_open), n_not_complete = n_nc)
    rw <- kl2f_row(st, rd, if (x$set %in% KL2F$levels && x$split_by == "none") "main" else "", form = kl2f_token(x$member))
    data.frame(form = kl2f_token(x$member), member = x$member, set = x$set, group = x$group, level = x$level, axis = x$axis, axis_label = x$axis_label, axis_own_event = x$axis_own_event, split_by = x$split_by, at = x$at, main = x$main,   # L2D_C.F4_fix
               n_fail_den = st$n_fail_den, n_fail_num = st$n_fail_num, share_no_forecast = rw$share_no_forecast, n_not_complete = n_nc,
               n_base = x$n_base, fewer_than_10_bases = x$fewer_than_10_bases, D = x$D, D_low = x$D_low, D_high = x$D_high, gamma = x$gamma, gamma_low = x$gamma_low, gamma_high = x$gamma_high, margin = KL1F$margin * x$gamma,
               ratio = x$ratio, ratio_low = x$ratio_low, ratio_high = x$ratio_high, word = rw$word, row = rw$row, sentence = rw$sentence,
               label_F = kl1f_label(x), within_margin = kl1f_margin_holds(x), headroom = isTRUE(x$gamma_low > 0), stringsAsFactors = FALSE)
  })   # L2D_C.F3
  .kl2f_bind(out)
}   # L2D_C.F3
# The median over bases of the per-base mean of a unit value of a member on the units of a cell that are evaluable for the form, the default and T (the start share and the coverage of T and of the default stand beside Gamma, note 3.5).
kl2f_member_level <- function(UF, M, member, value, keep) {
  ok <- keep & UF$truth_valid %in% TRUE & .kl2f_ev(M, "default", "log_score") & .kl2f_ev(M, "T", "log_score") & .kl2f_ev(M, member, "log_score")
  v <- as.numeric(M[[member]][[value]])
  if (!any(ok)) return(NA_real_)
  ids <- sort(unique(UF$base_key[ok]), method = "radix")
  stats::median(.kl1f_base_means(UF$base_key[ok], v[ok], ids), na.rm = TRUE)
}   # L2D_C.F3
# The headroom per level (note 5.5, 1): D, Gamma with its interval, the margin, D / Gamma, and the start share and coverage of T and of the default, for each form at each level of the main cell.
kl2f_level_table <- function(RF, UF, M, forms, usable) {
  mn <- RF[RF$split_by == "none" & RF$set %in% c(KL2F$levels, paste0(KL2F$levels, "_chr")), , drop = FALSE]
  out <- lapply(seq_len(nrow(mn)), function(i) {
    x <- mn[i, , drop = FALSE]
    keep <- .kl2f_in_cell(UF, x$set, "none", "all") & usable[[x$member]]
    data.frame(form = x$form, set = x$set, level = x$level, axis = x$axis, axis_label = x$axis_label, axis_own_event = x$axis_own_event, n_base = x$n_base, fewer_than_10_bases = x$fewer_than_10_bases, D = x$D, D_low = x$D_low, D_high = x$D_high,   # L2D_C.F4_fix
               gamma = x$gamma, gamma_low = x$gamma_low, gamma_high = x$gamma_high, margin = x$margin, ratio = x$ratio, word = x$word, row = x$row,
               start_share_T = kl2f_member_level(UF, M, "T", "start_share", keep), start_share_default = kl2f_member_level(UF, M, "default", "start_share", keep),
               coverage_T = kl2f_member_level(UF, M, "T", "coverage", keep), coverage_default = kl2f_member_level(UF, M, "default", "coverage", keep), stringsAsFactors = FALSE)
  })   # L2D_C.F3
  .kl2f_bind(out)
}   # L2D_C.F3
# The common margin (note 5.5, 3 to 5), beside, no row: m0 = 0.10 times the median of Gamma over the event-free levels whose Gamma interval lies above 0, per form (fewer than 3 such levels: not formed). A level whose own
# Gamma interval reaches 0 has no common-margin word ("no headroom at this level"). Returns list(table, sentences).
kl2f_common_margin <- function(LT) {
  tab <- list(); sen <- list()
  for (f in unique(LT$form)) {
    x <- LT[LT$form == f & LT$set %in% KL2F$levels, , drop = FALSE]
    x <- x[order(x$axis), , drop = FALSE]
    used <- x$n_base >= KL1F$min_base & is.finite(x$gamma_low) & x$gamma_low > 0
    g0 <- if (sum(used) >= 3L) KL1F$margin * stats::median(x$gamma[used]) else NA_real_
    w0 <- vapply(seq_len(nrow(x)), function(i) {
      if (!is.finite(g0)) return("m0 not formed")
      if (!isTRUE(x$gamma_low[i] > 0)) return("no headroom at this level")
      st <- as.list(x[i, ]); st$status <- "ok"; st$gamma <- g0 / KL1F$margin
      kl2f_word(st)
    }, "")
    tab[[length(tab) + 1L]] <- data.frame(form = f, set = x$set, axis = x$axis, word_own = x$word, margin_own = x$margin, m0 = g0, word_m0 = w0, D = x$D, stringsAsFactors = FALSE)
    if (nrow(x) >= 2L) for (a in seq_len(nrow(x) - 1L)) for (b in seq(a + 1L, nrow(x))) {
      wa <- x$word[a]; wb <- x$word[b]; ma <- w0[a]; mb <- w0[b]
      if (any(c(wa, wb) %in% c(NA, "no word")) || any(c(ma, mb) %in% c("m0 not formed", "no headroom at this level", "no word"))) next
      if (wa != wb && ma == mb)
        sen[[length(sen) + 1L]] <- data.frame(form = f, kind = "different words, one word under m0", set_a = x$set[a], set_b = x$set[b], text = sprintf("Under one common margin both levels have the word %s. D is %s and %s nat per cell; their own margins are %s and %s. Nothing is said about D being equal.",
                                                                                                                                  ma, .kl2f_num(x$D[a]), .kl2f_num(x$D[b]), .kl2f_num(x$margin[a]), .kl2f_num(x$margin[b])), stringsAsFactors = FALSE)
      if (wa == wb && ma != mb)
        sen[[length(sen) + 1L]] <- data.frame(form = f, kind = "one word, different words under m0", set_a = x$set[a], set_b = x$set[b], text = sprintf("The same word stands for different differences here: D is %s and %s nat per cell against margins of %s and %s.",
                                                                                                                                  .kl2f_num(x$D[a]), .kl2f_num(x$D[b]), .kl2f_num(x$margin[a]), .kl2f_num(x$margin[b])), stringsAsFactors = FALSE)
    }   # L2D_C.F3
  }   # L2D_C.F3
  list(table = .kl2f_bind(tab), sentences = .kl2f_bind(sen))
}   # L2D_C.F3
# L2D_C.F3
# ---- the trend along the levels (note 5.4) ---------------------------------------------------------------------------------------------------
# The sets of a group in the order of the axis: `cpl` (the levels), `cpl-chr` (the same with the event).
kl2f_group_sets <- function(group) { s <- KL2F$sets[KL2F$sets$group == group, , drop = FALSE]; s[order(s$axis), , drop = FALSE] }
.kl2f_slope <- function(x, y) { xc <- x - mean(x); sum(xc * (y - mean(y))) / sum(xc^2) }
# The word of a slope: "in favour of the form" (interval above 0), "against the form" (below 0), "no trend shown"; fewer than 6 bases with a slope: "too little to tell". Codes: tl, fav, ag, none.
.kl2f_slope_word <- function(n_base, low, high) if (!isTRUE(n_base >= KL2F$min_bases_trend) || !is.finite(low)) "tl" else if (low > 0) "fav" else if (high < 0) "ag" else "none"
.kl2f_word_text <- c(tl = "too little to tell", fav = "in favour of the form", ag = "against the form", none = "no trend shown")
# The evaluable units of a form (note 5.1): truth valid; the form, the default and T all ok with a finite score; the pair passed the identity checks. Returns list(E, s = d of the form against the default, g = d of T against the default).
.kl2f_eval_units <- function(UF, M, form, usable) {
  ls <- function(m) as.numeric(M[[m]][["log_score"]])
  E <- (UF$truth_valid %in% TRUE) & .kl2f_ev(M, form, "log_score") & .kl2f_ev(M, "default", "log_score") & .kl2f_ev(M, "T", "log_score") & usable[[form]]
  list(E = E, s = ls(form) - ls("default"), g = ls("T") - ls("default"))
}   # L2D_C.F3
# Trend 1 (nat per cell, within base): per base and level D_b = the mean of d over the base's evaluable units of the level's main cell (at least 3 data sets); per base with 3 or more levels the least-squares slope of D_b on the axis
# value; then the median slope over bases with its interval from resamples of whole bases (at least 6 bases with a slope). `paired`: only the combinations (base, simulator, design, horizon) evaluable at all levels of the group.
# `axis`: the axis value of each set (named by set). `key`: the resample key.
kl2f_trend1 <- function(UF, M, form, group, usable, key, paired = FALSE, axis = NULL) {
  gs <- kl2f_group_sets(group); sets <- gs$set   # L2D_C.F4_fix
  # L2D_C.F4_fix (begin; audit 15: against the set level the axis is a table with one value per BASE and level (for `str` the landscape's own measured coupling); a named vector is the axis of the note, one value per level)
  per_base <- is.data.frame(axis)
  ax <- if (is.null(axis)) stats::setNames(gs$axis, gs$set) else if (per_base) NULL else axis[sets]
  axb <- function(b, ok) if (per_base) as.numeric(axis$axis[match(paste(b, gs$level[ok]), paste(as.character(axis$base_id), as.character(axis$level_id)))]) else ax[ok]
  # L2D_C.F4_fix (end)
  u <- .kl2f_eval_units(UF, M, form, usable)
  cmb <- paste(UF$base_key, UF$generator, UF$design_id, UF$horizon, sep = "|")
  use <- stats::setNames(lapply(sets, function(s) u$E & UF$set == s), sets)
  if (paired) {
    in_all <- Reduce(intersect, lapply(sets, function(s) cmb[use[[s]]]))
    use <- lapply(use, function(z) z & cmb %in% in_all)
  }   # L2D_C.F3
  bases <- sort(unique(UF$base_key[Reduce(`|`, use)]), method = "radix")
  Db <- matrix(NA_real_, nrow = length(bases), ncol = length(sets), dimnames = list(bases, sets))
  for (s in sets) for (b in bases) {
    i <- use[[s]] & UF$base_key == b
    if (length(unique(UF$dataset_id[i])) >= KL2F$min_ds_per_base) Db[b, s] <- mean(u$s[i])
  }   # L2D_C.F3
  sl <- vapply(seq_along(bases), function(j) { ok <- is.finite(Db[j, ]); xj <- axb(bases[j], ok); ok2 <- is.finite(xj); if (sum(ok2) >= KL2F$min_levels_trend1) .kl2f_slope(xj[ok2], Db[j, ok][ok2]) else NA_real_ }, 0)   # L2D_C.F4_fix
  names(sl) <- bases
  ids <- bases[is.finite(sl)]
  out <- list(n_base = length(ids), slope = NA_real_, low = NA_real_, high = NA_real_, word = "tl", key = key, seed = km_seed(key), paired = paired, change = NA_real_, change_low = NA_real_, change_high = NA_real_)
  if (!length(ids)) return(out)
  out$slope <- stats::median(sl[ids])
  if (length(ids) >= KL2F$min_bases_trend) {
    bi <- fm_boot_indices(ids, key, KL1F$n_boot)
    ci <- fm_interval(.kl1f_rowmed(matrix(sl[ids][bi$idx], nrow = KL1F$n_boot)))
    out$low <- ci[1L]; out$high <- ci[2L]
  }   # L2D_C.F3
  out$word <- .kl2f_slope_word(out$n_base, out$low, out$high)
  span <- if (per_base) stats::median(vapply(ids, function(b) { x <- axb(b, rep(TRUE, length(sets))); diff(range(x[is.finite(x)])) }, 0)) else max(ax) - min(ax)   # the change this slope implies from the first to the last level   # L2D_C.F4_fix
  out$change <- out$slope * span; out$change_low <- out$low * span; out$change_high <- out$high * span
  out   # L2D_C.F3
}   # L2D_C.F3
# Trend 2 (on the scale of the headroom, from level values): D and Gamma of each level are the medians over bases of the per-base means of d and of g; the levels used have at least 6 bases and a Gamma interval above 0 (`lv`:
# rows of the level table: set, axis, n_base, D, gamma, gamma_low); at least 3 are needed. The slope of D / Gamma on the axis; its interval from resamples of whole bases, ONE draw serving all levels: in each draw D and Gamma of every
# used level are formed again from the drawn bases; a draw in which a used level has no drawn base or a Gamma at or below 0 is left out and counted; with more than 5% left out: too little to tell.
kl2f_trend2 <- function(UF, M, form, group, usable, lv, key) {
  gs <- kl2f_group_sets(group)
  lv <- lv[lv$set %in% gs$set, , drop = FALSE]
  used <- lv[lv$n_base >= KL1F$min_base & is.finite(lv$gamma_low) & lv$gamma_low > 0, , drop = FALSE]
  out <- list(n_used = nrow(used), slope = NA_real_, low = NA_real_, high = NA_real_, word = "tl", lost_share = NA_real_, lost_by_level = "", n_draws = 0L, key = key, seed = km_seed(key))
  if (nrow(used) < KL2F$min_levels_trend2) return(out)
  u <- .kl2f_eval_units(UF, M, form, usable)
  ids_all <- sort(unique(UF$base_key[u$E & UF$set %in% used$set]), method = "radix")
  vals <- lapply(used$set, function(s) {
    i <- u$E & UF$set == s
    list(d = .kl1f_base_means(UF$base_key[i], u$s[i], ids_all), g = .kl1f_base_means(UF$base_key[i], u$g[i], ids_all))
  })   # L2D_C.F3
  out$slope <- .kl2f_slope(used$axis, used$D / used$gamma)
  bi <- fm_boot_indices(ids_all, key, KL1F$n_boot)
  Dm <- Gm <- matrix(NA_real_, nrow = KL1F$n_boot, ncol = nrow(used))
  for (j in seq_len(nrow(used))) {
    Dm[, j] <- suppressWarnings(.kl1f_rowmed(matrix(vals[[j]]$d[bi$idx], nrow = KL1F$n_boot), na_rm = TRUE))
    Gm[, j] <- suppressWarnings(.kl1f_rowmed(matrix(vals[[j]]$g[bi$idx], nrow = KL1F$n_boot), na_rm = TRUE))
  }   # L2D_C.F3
  bad <- !is.finite(Dm) | !is.finite(Gm) | Gm <= 0
  valid <- !apply(bad, 1L, any)
  out$n_draws <- sum(valid); out$lost_share <- 1 - mean(valid)
  out$lost_by_level <- paste(sprintf("%s=%d", used$set, colSums(bad)), collapse = ";")
  if (out$lost_share > KL2F$trend_loss_share || !any(valid)) return(out)
  R <- Dm[valid, , drop = FALSE] / Gm[valid, , drop = FALSE]
  xc <- used$axis - mean(used$axis)
  ss <- as.numeric(R %*% xc - rowMeans(R) * sum(xc)) / sum(xc^2)             # the least-squares slope of every draw on the axis
  ci <- fm_interval(ss)
  out$low <- ci[1L]; out$high <- ci[2L]
  out$word <- .kl2f_slope_word(KL2F$min_bases_trend, out$low, out$high)
  out   # L2D_C.F3
}   # L2D_C.F3
# The rule of the sentence table of 5.4: every combination of the words of trend 1, the paired slope and trend 2 meets exactly one rule (1 to 10).
kl2f_trend_rule <- function(w1, wp, w2) {
  if (w1 == "tl") return(1L)
  if (wp == "tl") return(2L)
  if (wp != w1) return(3L)
  if (w1 %in% c("fav", "ag")) {
    if (w2 == "tl") return(4L)
    if (w2 == w1) return(5L)
    if (w2 %in% c("fav", "ag")) return(6L)
    return(7L)
  }   # L2D_C.F3
  if (w2 == "tl") return(8L)
  if (w2 %in% c("fav", "ag")) return(9L)
  10L
}   # L2D_C.F3
.kl2f_dstate <- function(lo, hi) if (isTRUE(lo > 0)) "above 0" else if (isTRUE(hi < 0)) "below 0" else "not resolved"
# The sentence of 5.4 for one form and group. `t1`, `tp`, `t2`: the three results; `Dend`: list(first = row of the first level, last = row of the last level) with D, D_low, D_high. "Gains" only when the change is in favour of the
# form and D's interval lies above 0 at the last level; "loses" only when against and the interval lies below 0 there; no margin applies to a slope. Returns list(rule, text).
kl2f_trend_sentence <- function(form, t1, tp, t2, Dend, group = "cpl") {   # L2D_C.F4_fix: `group` (audit 9)
  r <- kl2f_trend_rule(t1$word, tp$word, t2$word)
  ev <- identical(group, "cpl-chr")   # L2D_C.F4_fix
  span <- if (ev) sprintf("as the %s weakens from about -0.6 to about +0.05", KL2F$axis_label) else "as the realised coupling weakens from about -0.6 to about +0.05"   # L2D_C.F4_fix: with the event the axis is labelled (note, Words)
  X <- function(w) if (w == "fav") "in favour of" else "against"
  nm <- function(t) sprintf("%s [%s, %s] nat per cell per unit of coupling", .kl2f_num(t$slope), .kl2f_num(t$low), .kl2f_num(t$high))
  body <- switch(as.character(r),
    `1` = sprintf("Too little to tell in nat per cell. Relative to the headroom: %s.", .kl2f_word_text[[t2$word]]),
    `2` = sprintf("The trend cannot be checked on the same data sets. No direction is stated. Trend 1: %s.", nm(t1)),
    `3` = sprintf("The trend depends on which data sets are compared. No direction is stated. Trend 1: %s; on the same data sets: %s.", nm(t1), nm(tp)),
    `4` = sprintf("In nat per cell the difference changes %s the form %s. Relative to the headroom it is too little to tell.", X(t1$word), span),
    `5` = sprintf("The difference changes %s the form, in nat per cell and relative to the headroom, %s.", X(t1$word), span),
    `6` = "The two scales disagree. No direction is stated.",
    `7` = sprintf("The difference in nat per cell changes with the level. Relative to the headroom no trend is shown."),
    `8` = "In nat per cell no trend is shown. Relative to the headroom it is too little to tell.",
    `9` = sprintf("Relative to the headroom the difference changes %s the form %s. In nat per cell no trend is shown.", X(t2$word), span),
    `10` = "No trend is shown.")
  dends <- sprintf("D is %s at `%s` (about %+.2f) and %s at `%s` (about %+.2f).", .kl2f_dstate(Dend$first$D_low, Dend$first$D_high), Dend$first$set, Dend$first$axis,
                   .kl2f_dstate(Dend$last$D_low, Dend$last$D_high), Dend$last$set, Dend$last$axis)
  dir <- if (r %in% c(4L, 5L, 7L)) t1$word else if (r == 9L) t2$word else "none"
  gl <- if (dir == "fav" && isTRUE(Dend$last$D_low > 0)) " The form gains." else if (dir == "ag" && isTRUE(Dend$last$D_high < 0)) " The form loses." else ""
  # L2D_C.F4_fix (begin; audit 9: the label and the event condition's own medians beside, no trend read on them)
  if (ev) {
    own <- KL2F$axis_event
    dends <- paste0(dends, sprintf(" The axis is the %s; the event condition's own medians stand beside, not in the order of the levels (%s; str none), and no trend is read on them.", KL2F$axis_label,
                                   paste(sprintf("%s %+.3f", names(own), own), collapse = ", ")))
  }
  # L2D_C.F4_fix (end)
  list(rule = r, text = paste0("`", kl2f_token(form), "`: ", body, gl, " ", dends))
}   # L2D_C.F3
# L2D_C.F4_fix (begin; audit 21: the sentences that the note fixes are made by the code, so that the re-computation covers them)
# Note 5.2, "Along the curve": "helps in forecasts from level x" is said only when the word is `help` at x and at every level above (towards the weak-coupling end); "costs in forecasts up to level y" only when it is `cost` at y and at every
# level below. x and y are named by id and realised coupling, for example "`m0p25` (about -0.31)". A single level in between (a run that touches neither end) is reported as it is and gives no such sentence. `RF`: the rows of row F
# (form, set, level, axis, word, row, main); the main reading only (event-free levels, no split). Returns a data frame form, group, kind, rule, text (rule: 11 for `helps from`, 12 for `costs up to`).
kl2f_curve_sentences <- function(RF) {
  out <- list()
  for (f in unique(RF$form)) {
    x <- RF[RF$form == f & RF$main %in% TRUE & RF$set %in% KL2F$levels, , drop = FALSE]
    x <- x[order(x$axis), , drop = FALSE]; if (!nrow(x)) next
    w <- ifelse((x$row == x$word) %in% TRUE, x$word, NA_character_)
    nm <- function(i) sprintf("`%s` (about %+.2f)", x$set[i], x$axis[i])
    n <- nrow(x); i <- n; while (i >= 1L && identical(w[i], "help")) i <- i - 1L
    if (i < n) out[[length(out) + 1L]] <- data.frame(form = f, group = "cpl", kind = "curve", rule = 11L, text = sprintf("`%s` helps in forecasts from level %s.", f, nm(i + 1L)), stringsAsFactors = FALSE)
    j <- 1L; while (j <= n && identical(w[j], "cost")) j <- j + 1L
    if (j > 1L) out[[length(out) + 1L]] <- data.frame(form = f, group = "cpl", kind = "curve", rule = 12L, text = sprintf("`%s` costs in forecasts up to level %s.", f, nm(j - 1L)), stringsAsFactors = FALSE)
  }
  .kl2f_bind(out)
}
# Note 5.6, "The sentences of the report, per level", word for word: one per form, set and split (none = the horizons pooled, or one horizon). `MT`: kl2f_miss_tables(); p, l and m are the medians over bases of the tables.
kl2f_miss_sentences <- function(MT, forms) {
  if (is.null(MT$missing) || is.null(MT$pairs)) return(NULL)
  out <- list(); M <- MT$missing; P <- MT$pairs
  for (s in unique(M$set)) for (sp in unique(paste(M$split_by[M$set == s], M$at[M$set == s]))) {
    spl <- strsplit(sp, " ", fixed = TRUE)[[1L]]
    v <- function(m, g, q) { z <- M$median[M$set == s & M$split_by == spl[1L] & M$at == spl[2L] & M$member == m & M$group == g & M$quantity == q]; if (length(z)) z[1L] else NA_real_ }
    p <- v("truth", "good", "p"); if (!is.finite(p)) next
    h <- if (spl[1L] == "none") "11, 26 and 70 (the horizons pooled)" else spl[2L]
    for (f in forms) {
      tk <- kl2f_token(f)
      wd <- P$sign_word[P$set == s & P$split_by == spl[1L] & P$at == spl[2L] & P$pair == paste0(tk, "-U0") & P$group == "all" & P$quantity == "total"]
      wd <- if (length(wd) && nzchar(wd[1L])) wd[1L] else "too little to tell"
      wd <- if (wd == "no difference shown") "not shown to differ" else wd
      txt <- sprintf("`%s`: Good karyotypes without data beside a frequent one hold %s of the true population %s days on. On them the default's forecast puts %s too little and the form's %s; on all karyotypes of this kind they put %s and %s too much. The forecast from the true landscape itself is off by %s and %s. In total the form's error on them is %s.",
                     tk, .kl2f_num(p), h, .kl2f_num(v("U0", "good", "little")), .kl2f_num(v(tk, "good", "little")), .kl2f_num(v("U0", "all", "much")), .kl2f_num(v(tk, "all", "much")), .kl2f_num(v("T", "good", "little")), .kl2f_num(v("T", "all", "much")), wd)
      out[[length(out) + 1L]] <- data.frame(form = tk, group = KL2F$sets$group[match(s, KL2F$sets$set)], kind = paste0("missing_sides|", s, "|", spl[1L], "|", spl[2L]), rule = 13L, text = txt, stringsAsFactors = FALSE)
    }
  }
  .kl2f_bind(out)
}
# The missing sides counted in one table (note 5.6; audit 10): per set and simulator, the data sets, those with a missing side, the missing sides in the support, outside it, with and without a map value, good and poor.
kl2f_missing_counts_table <- function(recs) {
  x <- .kl2f_bind(lapply(recs, function(r) if (is.null(r$miss_counts)) NULL else cbind(data.frame(set = r$id$set_id, generator = r$id$generator, stringsAsFactors = FALSE), r$miss_counts)))
  if (is.null(x)) return(NULL)
  s <- function(v) sum(v, na.rm = TRUE)
  key <- paste(x$set, x$generator, sep = "|")
  do.call(rbind, lapply(sort(unique(key), method = "radix"), function(k) {
    d <- x[key == k, , drop = FALSE]
    data.frame(set = d$set[1L], generator = d$generator[1L], n_data_sets = nrow(d), n_data_sets_with_missing = sum(d$n_missing_all > 0L), n_data_sets_with_missing_outside = sum(d$n_missing_outside > 0L),
               n_missing_all = s(d$n_missing_all), n_missing_support = s(d$n_missing_support), n_missing_outside = s(d$n_missing_outside), n_with_map = s(d$n_with_map), n_without_map = s(d$n_without_map),
               n_good = s(d$n_good), n_poor = s(d$n_poor), stringsAsFactors = FALSE)
  }))
}
# The units left out of the numbers of 5.6 because the start mean fitness is not positive (note 5.6; remark 31): counted per set (a level), not in one total.
kl2f_f0_table <- function(recs) {
  x <- .kl2f_bind(lapply(recs, function(r) data.frame(set = r$id$set_id, generator = r$id$generator, left_out = isTRUE(r$f0_left_out), n_units = r$n_scored_horizons %||% NA_integer_, stringsAsFactors = FALSE)))
  if (is.null(x)) return(NULL)
  key <- paste(x$set, x$generator, sep = "|")
  do.call(rbind, lapply(sort(unique(key), method = "radix"), function(k) {
    d <- x[key == k, , drop = FALSE]
    data.frame(set = d$set[1L], generator = d$generator[1L], n_data_sets = nrow(d), n_data_sets_left_out = sum(d$left_out), n_units_left_out = sum(d$n_units[d$left_out], na.rm = TRUE), stringsAsFactors = FALSE)
  }))
}
# L2D_C.F4_fix (end)
# The first lines of the report (note 5.4), before any result; the default's gap between levels adds a sentence (note 5.3).
kl2f_first_lines <- function(default_share = NULL) {
  l <- c(sprintf("The readings below go by the realised coupling at the frequent karyotypes: medians %s at the five levels. The levels were to span %.3f and span %.3f: this condition was missed. The work went on with Tao's consent of 20 December 2026. Nothing is said about couplings outside about -0.6 to +0.05.",
                 paste(sprintf("%+.3f", KL2F$axis), collapse = ", "), KL2F$span_asked, KL2F$span_got))
  if (!is.null(default_share) && isTRUE(default_share$gap_over_bound[1L])) l <- c(l, sprintf("The share of units where the default has no forecast differs by %.3f between event-free levels (more than %.2f): it can happen by chance with 20 populations per level, and it decides no row.", default_share$gap_event_free[1L], KL2F$default_gap))
  l
}   # L2D_C.F3
# L2D_C.F3
# ---- Tao's point, read directly (note 5.6): too little and too much on karyotypes without data -------------------------------------------------------
# The numbers of every unit record in one long table: one row per (data set, horizon, member), joined to the data set's base, set and simulator, with the derived sums. No cause is named for a difference.
.kl2f_miss_long <- function(recs) {
  x <- .kl2f_bind(lapply(recs, function(r) {
    if (is.null(r$miss) || !nrow(r$miss)) return(NULL)
    i <- r$id
    cbind(data.frame(dataset_id = i$dataset_id, base_key = as.character(i$base_id), set = i$set_id, generator = i$generator, stringsAsFactors = FALSE)[rep(1L, nrow(r$miss)), , drop = FALSE], r$miss)
  }))   # L2D_C.F3
  if (is.null(x)) return(NULL)
  for (q in c("p", "q", "little", "much")) x[[paste0(q, "_all")]] <- x[[paste0(q, "_good")]] + x[[paste0(q, "_poor")]]
  x$total_good <- x$little_good + x$much_good; x$total_poor <- x$little_poor + x$much_poor; x$total_all <- x$total_good + x$total_poor
  x   # L2D_C.F3
}   # L2D_C.F3
.kl2f_mtoken <- function(m) ifelse(m == "default", "U0", ifelse(m %in% c("truth", "T", "NC"), m, sub("^F-L2d-", "", m)))
.kl2f_sign_word <- function(n_base, low, high) if (!isTRUE(n_base >= KL1F$min_base) || !is.finite(low)) "too little to tell" else if (low > 0) "higher" else if (high < 0) "lower" else "no difference shown"
# The medians over bases of the per-base means, with the interval, of the numbers of 5.6 per set, split (none, each horizon), member and group; the form minus the default (and T minus the default) on the units where both exist,
# with one sign word on the TOTAL error only; the parts of d. `MS`: .kl2f_miss_long(); `parts`: the unit records' parts bound to the same keys.
kl2f_miss_tables <- function(recs, forms) {
  MS <- .kl2f_miss_long(recs)
  if (is.null(MS)) return(list(missing = NULL, pairs = NULL, parts = NULL))
  PS <- .kl2f_bind(lapply(recs, function(r) {
    if (is.null(r$parts) || !nrow(r$parts)) return(NULL)
    i <- r$id
    cbind(data.frame(dataset_id = i$dataset_id, base_key = as.character(i$base_id), set = i$set_id, stringsAsFactors = FALSE)[rep(1L, nrow(r$parts)), , drop = FALSE], r$parts)
  }))   # L2D_C.F3
  splits <- KL2F$splits[KL2F$splits$split_by %in% c("none", "horizon"), , drop = FALSE]
  sets <- unique(MS$set)
  specs <- rbind(expand.grid(group = c("good", "poor", "all"), quantity = c("p", "q", "little", "much", "total"), stringsAsFactors = FALSE),
                 data.frame(group = c("good_nomap", "poor_nomap"), quantity = "p", stringsAsFactors = FALSE))
  col_of <- function(g, q) if (g == "good_nomap") "p_nomap_good" else if (g == "poor_nomap") "p_nomap_poor" else paste0(q, "_", g)
  members <- c("truth", "default", forms, "T", "NC")
  miss_rows <- list(); pair_rows <- list(); part_rows <- list()
  stake <- function(who, s, sp, g, q) paste("L2F|stake", who, "l2d_cpl", s, "oracle", sp$split_by, sp$at, g, q, sep = "|")
  for (s in sets) for (k in seq_len(nrow(splits))) {
    sp <- splits[k, ]
    hz_of <- function(h) if (sp$split_by == "none") rep(TRUE, length(h)) else h == as.numeric(sp$at)
    sel_s <- MS$set == s & hz_of(MS$horizon)
    for (m in members) {
      d <- MS[sel_s & MS$member == m, , drop = FALSE]
      if (!nrow(d)) next
      for (j in seq_len(nrow(specs))) {
        g <- specs$group[j]; q <- specs$quantity[j]
        if (m != "truth" && q != "p" && g %in% c("good_nomap", "poor_nomap")) next
        if (m == "truth" && q != "p") next
        key <- stake(.kl2f_mtoken(m), s, sp, g, q)
        st <- .kl2f_base_stat(d$base_key, d[[col_of(g, q)]], key)
        miss_rows[[length(miss_rows) + 1L]] <- data.frame(set = s, split_by = sp$split_by, at = sp$at, member = .kl2f_mtoken(m), group = g, quantity = q, n_units = nrow(d), n_base = st$n_base, median = st$median, low = st$low, high = st$high, key = key, seed = km_seed(key), stringsAsFactors = FALSE)
      }   # L2D_C.F3
    }   # L2D_C.F3
    dd <- MS[sel_s & MS$member == "default", , drop = FALSE]
    for (m in c(forms, "T")) {
      x <- MS[sel_s & MS$member == m, , drop = FALSE]
      i <- match(paste(x$dataset_id, x$horizon), paste(dd$dataset_id, dd$horizon)); x <- x[!is.na(i), , drop = FALSE]; y <- dd[i[!is.na(i)], , drop = FALSE]
      if (!nrow(x)) next
      pair <- paste0(.kl2f_mtoken(m), "-U0")
      for (gq in list(c("good", "little"), c("all", "much"), c("all", "total"), c("good", "total"), c("poor", "total"))) {
        key <- stake(pair, s, sp, gq[1L], gq[2L])
        v <- x[[col_of(gq[1L], gq[2L])]] - y[[col_of(gq[1L], gq[2L])]]
        st <- .kl2f_base_stat(x$base_key, v, key)
        pair_rows[[length(pair_rows) + 1L]] <- data.frame(set = s, split_by = sp$split_by, at = sp$at, pair = pair, group = gq[1L], quantity = gq[2L], n_units = nrow(x), n_base = st$n_base, median = st$median, low = st$low, high = st$high,
                                                          sign_word = if (gq[1L] == "all" && gq[2L] == "total") .kl2f_sign_word(st$n_base, st$low, st$high) else "", key = key, seed = km_seed(key), stringsAsFactors = FALSE)
      }   # L2D_C.F3
      if (!is.null(PS)) {
        pp <- PS[PS$set == s & PS$member == m & hz_of(PS$horizon), , drop = FALSE]
        if (nrow(pp)) for (g in c("seen", "missing", "side", "far", "out", "d")) {
          key <- stake(pair, s, sp, g, "d")
          st <- .kl2f_base_stat(pp$base_key, pp[[g]], key)
          part_rows[[length(part_rows) + 1L]] <- data.frame(set = s, split_by = sp$split_by, at = sp$at, pair = pair, part = g, n_units = nrow(pp), n_base = st$n_base, median = st$median, low = st$low, high = st$high, key = key, seed = km_seed(key), stringsAsFactors = FALSE)
        }
      }   # L2D_C.F3
    }   # L2D_C.F3
  }   # L2D_C.F3
  list(missing = .kl2f_bind(miss_rows), pairs = .kl2f_bind(pair_rows), parts = .kl2f_bind(part_rows))
}   # L2D_C.F3
# L2D_C.F3
# ---- position and the distance moved (note 5.7), beside -------------------------------------------------------------------------------------------
# The position of each form between "no change" (0) and T (1) per set and split, and the rank correlation of the distance moved on the cells with no split (Fig. 2d); no word.
kl2f_position_fig <- function(UF, M, forms, usable) {
  Ps <- list(); Fg <- list()   # L2D_C.F3
  sets <- KL2F$sets[KL2F$sets$set %in% UF$set, , drop = FALSE]
  for (f in forms) {
    tok <- kl2f_token(f)
    for (si in seq_len(nrow(sets))) for (k in seq_len(nrow(KL2F$splits))) {
      sp <- KL2F$splits[k, ]
      keep <- .kl2f_in_cell(UF, sets$set[si], sp$split_by, sp$at) & usable[[f]]
      key <- kl2f_boot_key(paste0(tok, "-U0-position"), sets$set[si], "oracle", sp$split_by, sp$at, "nc")
      p <- kl2f_position_cell(UF, M, keep, key, members = c("default", f, "NC", "T"))
      Ps[[length(Ps) + 1L]] <- cbind(data.frame(form = tok, set = sets$set[si], split_by = sp$split_by, at = sp$at, stringsAsFactors = FALSE), p[, "member", drop = FALSE], measure = "log_score", p[, setdiff(names(p), "member")], key = key, seed = km_seed(key))
      if (sp$split_by != "none") next
      for (m in c("default", f)) for (h in KL2F$horizons) {
        r <- kl1f_rho_member(UF, M, m, keep, h)   # L2D_C.F3
        Fg[[length(Fg) + 1L]] <- data.frame(form = tok, set = sets$set[si], member = m, horizon = as.character(h), n_units = r$n, rho_first = NA_real_, rho_default = NA_real_, rho = r$rho, diff = NA_real_, ci_low = NA_real_, ci_high = NA_real_,
                                            status = if (is.finite(r$rho)) "ok" else "not evaluable", stringsAsFactors = FALSE)
      }   # L2D_C.F3
      key2 <- paste("L2F|boot", paste0(tok, "-U0"), "l2d_cpl", sets$set[si], "oracle", KL2F$rate, "all", "all", "fig2d", sep = "|")
      z <- kl1f_rho_pair(UF, M, f, KL2F$baseline, keep, key2)
      Fg[[length(Fg) + 1L]] <- data.frame(form = tok, set = sets$set[si], member = "pair", horizon = "all", n_units = z$stat$n_units, rho_first = NA_real_, rho_default = NA_real_, rho = NA_real_, diff = z$stat$estimate, ci_low = z$stat$ci_low, ci_high = z$stat$ci_high, status = z$stat$status, stringsAsFactors = FALSE)
      if (!is.null(z$by)) for (j in seq_len(nrow(z$by))) Fg[[length(Fg) + 1L]] <- data.frame(form = tok, set = sets$set[si], member = "pair", horizon = as.character(z$by$horizon[j]), n_units = z$by$n_units[j], rho_first = z$by$rho_a[j], rho_default = z$by$rho_b[j],
                                                                                          rho = NA_real_, diff = z$by$diff[j], ci_low = NA_real_, ci_high = NA_real_, status = if (z$by$n_units[j] >= KL1F$min_units_rho) "ok" else "below 20 units", stringsAsFactors = FALSE)
    }   # L2D_C.F3
  }   # L2D_C.F3
  list(position = .kl2f_bind(Ps), fig2d = .kl2f_bind(Fg))
}   # L2D_C.F3
# L2D_C.F3
# ---- the assembly (note 5, 6) --------------------------------------------------------------------------------------------------------------
# The map facts of T-f beside (note 5.7): per form and set, over the pairs with two maps: how many pairs, how many share the karyotypes, and the medians of the facts inside the domain, outside it within the fitted set, and outside it.
kl2f_mapfacts_table <- function(PT) {
  fcols <- names(kl2f_map_facts(list(map = NULL), list(map = NULL)))   # L2D_C.F3
  rows <- list()
  for (m in unique(PT$member)) for (s in unique(PT$set[PT$member == m])) {
    p <- PT[PT$member == m & PT$set == s, , drop = FALSE]
    f <- function(v, fun) { z <- v[is.finite(v)]; if (length(z)) fun(z) else NA_real_ }   # L2D_C.F3
    row <- data.frame(member = kl2f_token(m), set = s, n_pairs = nrow(p), n_with_maps = sum(!is.na(p$same_keys)), n_keys_differ = sum(p$same_keys %in% FALSE), stringsAsFactors = FALSE)
    for (cl in c("in", "out_in", "out_out", "out")) {   # L2D_C.F3
      sh <- p[[paste0("share_diff_", cl)]]   # L2D_C.F3
      row[[paste0("n_", cl)]] <- f(p[[paste0("n_", cl)]], sum)   # L2D_C.F3
      row[[paste0("median_share_diff_", cl)]] <- f(sh, stats::median)   # L2D_C.F3
      row[[paste0("max_abs_", cl)]] <- f(p[[paste0("max_abs_", cl)]], max)
    }   # L2D_C.F3
    rows[[length(rows) + 1L]] <- row
  }   # L2D_C.F3
  .kl2f_bind(rows)
}   # L2D_C.F3
# Everything of the unit step's records into the tables of the note (5.1 to 5.8). `recs`: the unit records (kl2f_unit_record), one per planned data set; `planned`: kl2f_frame rows; `ready`: list(class_table, checks_open, stop_open,
# pending) (the state of the classification and of the checks of section 6; a row F is `not_readable` while one is open); `kept`: the data sets the fit curve kept (an optional split); `set_axis`: the set level of each level
# (named by level id; optional, for trend 1 against the set level, beside). Stops (class kl1f_defect, "S-CF"): item D, a failed (a), (b), (c), a no-map or no-start-cell outcome in one member of a pair only, a data set
# without a target record, a planned data set without a unit record: no table is made then.
kl2f_assemble <- function(recs, planned, ready = list(class_table = TRUE, checks_open = FALSE, stop_open = FALSE, pending = NULL), kept = NULL, set_axis = NULL) {
  checks <- character(0); note <- function(...) checks <<- c(checks, sprintf(...))   # L2D_C.F3
  T0 <- kl2f_unit_tables(recs); U <- T0$U; UF <- T0$UF; M <- T0$M
  if (!all(planned$dataset_id %in% UF$dataset_id)) kl2f_defect(sprintf("%d planned data set(s) have no unit record (first: %s)", sum(!(planned$dataset_id %in% UF$dataset_id)), planned$dataset_id[!(planned$dataset_id %in% UF$dataset_id)][1L]), "S-CF")
  if (!all(UF$dataset_id %in% planned$dataset_id)) kl2f_defect("a unit record lies outside the plan", "S-CF")
  note("planned data sets %d, unit records %d, units %d", nrow(planned), length(recs), nrow(UF))
  PT <- .kl2f_bind(lapply(recs, function(r) r$pair))   # L2D_C.F3
  forms <- intersect(KL2F$fit_members, unique(PT$member))
  idD <- do.call(rbind, lapply(recs, function(r) data.frame(n_compared = r$item_d$n_compared, n_equal = r$item_d$n_equal)))
  if (sum(idD$n_compared - idD$n_equal) > 0L) kl2f_defect(sprintf("item D: %d pair(s) of forecasts with equal maps and rate differ (a wrapper that is not deterministic); no table is made", sum(idD$n_compared - idD$n_equal)), "S-CF")
  note("item D: %d pairs compared, %d equal", sum(idD$n_compared), sum(idD$n_equal))   # L2D_C.F3
  for (nm in c("id_a", "id_b", "id_c")) if (any(PT[[nm]] %in% FALSE)) kl2f_defect(sprintf("check (%s) fails for %d pair(s) (first: %s)", sub("id_", "", nm), sum(PT[[nm]] %in% FALSE), PT$reason[PT[[nm]] %in% FALSE][1L]), "S-CF")
  if (any(PT$one_sided)) kl2f_defect(sprintf("%d pair(s) have a no-map or no-start-cell outcome in one member only (first: %s)", sum(PT$one_sided), PT$reason[PT$one_sided][1L]), "S-CF")
  note("checks (a): %d pairs asked, 0 failed; (b): %d asked, 0 failed; (c): %d asked, 0 failed; one-sided no-map or no-start-cell outcomes: 0", sum(!is.na(PT$id_a)), sum(!is.na(PT$id_b)), sum(!is.na(PT$id_c)))
  usable <- stats::setNames(lapply(forms, function(m) { pm <- PT[PT$member == m, , drop = FALSE]; i <- match(paste(UF$dataset_id, UF$arm), paste(pm$dataset_id, pm$arm)); !is.na(i) & !(pm$id_a %in% FALSE | pm$id_b %in% FALSE | pm$id_c %in% FALSE)[i] }), forms)
  Cn <- kl2f_unit_class_counts(UF, M, forms, usable)
  tot <- stats::aggregate(n ~ form, Cn, sum)
  if (!all(tot$n == nrow(UF))) kl2f_defect("the classes of 5.3 do not add up to the planned units", "S-CF")
  note("the classes of 5.3 add up to the planned units for every form (%d units each)", nrow(UF))
  nt <- Cn[Cn$class == "no_target", , drop = FALSE]
  if (nrow(nt)) kl2f_defect(sprintf("%d unit(s) of a usable data set have no target record (a reference ended with an error; never `truth not valid`): %s", sum(nt$n[nt$form == nt$form[1L]]), paste(unique(nt$cause), collapse = " | ")), "S-CF")
  C <- kl2f_cells(UF, M, forms, usable, planned, kept)
  note("cells: %d rows (%d with status ok)", nrow(C), sum(C$status == "ok"))   # L2D_C.F3
  RF <- kl2f_rowF(C, UF, M, usable, ready, kept)   # L2D_C.F4_fix (audit 13)
  note("row F (main reading): %s", paste(sprintf("%s %s=%s", RF$form[RF$main %in% TRUE], RF$set[RF$main %in% TRUE], RF$row[RF$main %in% TRUE]), collapse = " "))
  LT <- kl2f_level_table(RF, UF, M, forms, usable)
  CM <- kl2f_common_margin(LT)
  # trends along the levels: trend 1 (nat per cell), the paired slope, trend 2 (on the scale of the headroom), and their sentence, per form and per condition (event-free `cpl`, with the event `cpl-chr`)
  TR <- list(); SN <- list()
  for (f in forms) for (g in c("cpl", "cpl-chr")) {
    gs <- kl2f_group_sets(g); if (!all(gs$set %in% UF$set)) next
    base <- paste0("L2F|slope|", kl2f_token(f), "-U0|l2d_cpl|", g, "|oracle|log_score")
    lv <- LT[LT$form == kl2f_token(f), , drop = FALSE]
    t1 <- kl2f_trend1(UF, M, f, g, usable, base); tp <- kl2f_trend1(UF, M, f, g, usable, paste0(base, "|paired"), paired = TRUE)
    t2 <- kl2f_trend2(UF, M, f, g, usable, lv, sub("log_score$", "ratio", base))
    ts <- if (!is.null(set_axis)) kl2f_trend1(UF, M, f, g, usable, paste0(base, "|set"), axis = set_axis) else NULL   # L2D_C.F4_fix: `set_axis` is a table base_id, level_id, axis (one value per base and level, audit 15)
    tr_row <- function(nm, t, n) data.frame(form = kl2f_token(f), group = g, trend = nm, axis_label = if (nm == "trend1_set_level") "set level of the landscape (for str the base landscape's measured coupling)" else if (g == "cpl-chr") KL2F$axis_label else KL2F$axis_plain,   # L2D_C.F4_fix
                                            axis_own_event_medians = if (g == "cpl-chr" && nm != "trend1_set_level") paste(sprintf("%s %+.3f", names(KL2F$axis_event), KL2F$axis_event), collapse = "; ") else "",   # L2D_C.F4_fix (audit 9)
                                            n = n, slope = t$slope, low = t$low, high = t$high, word = unname(.kl2f_word_text[t$word]), code = t$word,   # L2D_C.F4_fix
                                            change_first_to_last = t$change %||% NA_real_, change_low = t$change_low %||% NA_real_, change_high = t$change_high %||% NA_real_,
                                            lost_share = t$lost_share %||% NA_real_, lost_by_level = t$lost_by_level %||% "", key = t$key, seed = t$seed, stringsAsFactors = FALSE)
    TR[[length(TR) + 1L]] <- do.call(rbind, c(list(tr_row("trend1", t1, t1$n_base), tr_row("paired", tp, tp$n_base), tr_row("trend2", t2, t2$n_used)), if (!is.null(ts)) list(tr_row("trend1_set_level", ts, ts$n_base))))
    Dend <- list(first = lv[lv$set == gs$set[1L], , drop = FALSE], last = lv[lv$set == gs$set[nrow(gs)], , drop = FALSE])
    s <- kl2f_trend_sentence(f, t1, tp, t2, Dend, g)   # L2D_C.F4_fix
    SN[[length(SN) + 1L]] <- data.frame(form = kl2f_token(f), group = g, kind = "trend", rule = s$rule, text = s$text, stringsAsFactors = FALSE)
  }   # L2D_C.F3
  trend <- .kl2f_bind(TR)
  MT <- kl2f_miss_tables(recs, forms)   # L2D_C.F4_fix: before the sentences, which read it
  sen <- .kl2f_bind(c(SN, if (!is.null(CM$sentences)) list(data.frame(form = CM$sentences$form, group = "cpl", kind = CM$sentences$kind, rule = NA_integer_, text = CM$sentences$text, stringsAsFactors = FALSE)),   # L2D_C.F4_fix
                      list(kl2f_curve_sentences(RF), kl2f_miss_sentences(MT, forms))))   # L2D_C.F4_fix (audit 21)
  PF <- kl2f_position_fig(UF, M, forms, usable)
  DS <- kl2f_default_share(UF, M)
  n_f0 <- sum(vapply(recs, function(r) isTRUE(r$f0_left_out), NA))
  note("5.6: %d data set(s) left out of the numbers because the start mean fitness is not positive", n_f0)
  idr <- data.frame(item = c("D", "a", "b", "c", "one_sided", "classes_add_up"), compared = c(sum(idD$n_compared), sum(!is.na(PT$id_a)), sum(!is.na(PT$id_b)), sum(!is.na(PT$id_c)), nrow(PT), length(forms)),
                    failed = c(sum(idD$n_compared - idD$n_equal), sum(PT$id_a %in% FALSE), sum(PT$id_b %in% FALSE), sum(PT$id_c %in% FALSE), sum(PT$one_sided), 0L), stringsAsFactors = FALSE)
  idr$pass <- idr$failed == 0L
  list(units = U[, c("dataset_id", "base_id", "group", "set", "level", "event", "generator", "design_id", "stage", "arm", "horizon", "member", "source_member", "forecast_id", "status", "scored", "truth_valid", KE4$unit_values, "w1_failed", "truth_out_share", "start_share")],
       pairs = PT, cells = C[C$kind == "vs_default", , drop = FALSE], diff = C[C$kind == "direct", , drop = FALSE], rowF = RF, levels = LT, commonmargin = CM$table, trend = trend, sentences = sen,
       missing = MT$missing, missing_beside = MT$pairs, parts = MT$parts, position = PF$position, fig2d = PF$fig2d, mapfacts = kl2f_mapfacts_table(PT), counts = Cn, default_share = DS, identity = idr,
       missing_counts = kl2f_missing_counts_table(recs), f0_left_out = kl2f_f0_table(recs),   # L2D_C.F4_fix (audit 10, remark 31)
       first_lines = kl2f_first_lines(DS), checks = checks)
}   # L2D_C.F3
# L2D_C.F3 (end)
.kl2f_rows_df <- function(rows) {                     # a list of equal named lists of scalars -> a data frame
  nm <- names(rows[[1L]])
  out <- lapply(nm, function(n) unlist(lapply(rows, function(r) r[[n]]), use.names = FALSE)); names(out) <- nm
  as.data.frame(out, stringsAsFactors = FALSE)
}

# ---- 8. Writers, the cells file, the protocol check ---------------------------------------------------------------------------

# No mirrored file holds a data set id, a forecast id, a fit id, a population id or a split (N 9.6): by column name and by value against the ids given.
kl2f_check_mirror <- function(tables, ids = character(0)) {
  bad <- character(0)
  for (nm in names(tables)) {
    x <- tables[[nm]]
    if (any(c("dataset_id", "split", "forecast_id", "population_id", "fit_id", "row_id") %in% names(x))) bad <- c(bad, paste0(nm, ": a column that must not be mirrored"))
    if (length(ids)) for (cn in names(x)) if (is.character(x[[cn]]) && any(x[[cn]] %in% ids)) bad <- c(bad, paste0(nm, ": column ", cn, " holds an id"))
  }
  if (length(bad)) kl2f_defect(paste(bad, collapse = "; "))
  invisible(TRUE)
}
# L2D_C.F3 (begin; replaces lines 831-855 of the original; the writer of stage C; the cells file of package E is not used (note 3.4))
# The files of a score label: the unit and pair tables (gz, stay on RED), the mirrored summaries, the first lines and checks.txt. Returns the file names. A table the data did not give (NULL) is written as an empty note, so that every mirrored file exists.
kl2f_write_outputs <- function(res, dir, ids = character(0)) {   # L2D_C.F3
  mirror <- list(l2d_cpl_fc_cells = res$cells, l2d_cpl_fc_diff = res$diff, l2d_cpl_fc_rowF = res$rowF, l2d_cpl_fc_levels = res$levels, l2d_cpl_fc_commonmargin = res$commonmargin, l2d_cpl_fc_trend = res$trend,
                 l2d_cpl_fc_sentences = res$sentences, l2d_cpl_fc_missing = res$missing, l2d_cpl_fc_missing_beside = res$missing_beside, l2d_cpl_fc_parts = res$parts, l2d_cpl_fc_position = res$position,
                 l2d_cpl_fc_fig2d = res$fig2d, l2d_cpl_fc_mapfacts = res$mapfacts, l2d_cpl_fc_counts = res$counts, l2d_cpl_fc_default_share = res$default_share, l2d_cpl_fc_identity = res$identity,   # L2D_C.F4_fix
                 l2d_cpl_fc_missing_counts = res$missing_counts, l2d_cpl_fc_f0_left_out = res$f0_left_out)   # L2D_C.F4_fix
  mirror <- lapply(mirror, function(x) if (is.null(x) || !nrow(x)) data.frame(note = "no rows", stringsAsFactors = FALSE) else x)
  stopifnot(identical(sort(names(mirror)), sort(KL2F$mirror_names)))
  kl2f_check_mirror(mirror, ids)   # L2D_C.F3
  f <- character(0)   # L2D_C.F3
  f <- c(f, kl1f_write_tsv(res$units, file.path(dir, "l2d_cpl_fc_units.tsv.gz"), gz = TRUE), kl1f_write_tsv(res$pairs, file.path(dir, "l2d_cpl_fc_pairs.tsv.gz"), gz = TRUE))
  for (nm in names(mirror)) f <- c(f, kl1f_write_tsv(mirror[[nm]], file.path(dir, paste0(nm, ".tsv"))))   # L2D_C.F3
  ff <- file.path(dir, "l2d_cpl_fc_first_lines.txt"); writeLines(res$first_lines, ff); f <- c(f, ff)
  cf <- file.path(dir, "checks.txt"); writeLines(res$checks, cf); f <- c(f, cf)   # L2D_C.F3
  size <- sum(file.info(f[!grepl("\\.gz$", f)])$size)   # L2D_C.F3
  if (size > KL1F$mirror_max_bytes) kl2f_defect(sprintf("the mirrored summaries are %g bytes, above the 20 MB limit", size))   # L2D_C.F3
  f   # L2D_C.F3
}   # L2D_C.F3
# O9 of the note: the five axis values of the code against the pre-fit table's (`level_id`, `value`: the realised coupling per level, read by the caller), within rounding (0.0005). Returns a data frame with the difference per level;
# a difference beyond rounding goes to the main session (this code never replaces a constant by a value measured after the fits).
kl2f_check_axis <- function(level_id, value) {
  m <- match(KL2F$levels, as.character(level_id))
  d <- data.frame(level = KL2F$levels, code = unname(KL2F$axis), table = as.numeric(value)[m], stringsAsFactors = FALSE)
  d$difference <- d$table - d$code; d$beyond_rounding <- is.na(d$difference) | abs(d$difference) > 5e-4
  d
}   # L2D_C.F3
# L2D_C.F3 (end)
# L2D_C.F4_fix (begin; audit 11: the five axis values and the two spans against the stored pre-fit table, within rounding)
# `cell`: prefit_cell.tsv (columns measure, group, level_id, median; measure m3_split; group cpl for the five levels and cpl-chr for the event condition); `spans`: prefit_gate_spans.tsv (the columns `difference` = the span
# the levels got and `required` = the span asked, as kn_cpl_gate_m3() of R/kn_l2d_cpl_prefit_Ver2.R writes them). Returns a data frame what, code, table, difference, beyond_rounding; the values are the ones measured BEFORE the fits and
# the axis stays as the note gives it (a difference beyond rounding goes to the main session; nothing is replaced).
kl2f_axis_check_tables <- function(cell, spans) {
  need <- c("measure", "group", "level_id", "median"); miss <- setdiff(need, names(cell))
  if (length(miss)) kl2f_defect(sprintf("the pre-fit cell table lacks: %s", paste(miss, collapse = ", ")), "S-CF")
  if (!all(c("difference", "required") %in% names(spans))) kl2f_defect("the pre-fit spans table lacks difference or required", "S-CF")
  m <- cell[cell$measure == "m3_split", , drop = FALSE]
  one <- function(g, lv) { z <- suppressWarnings(as.numeric(m$median[m$group == g & m$level_id == lv])); if (length(z) == 1L) z else NA_real_ }
  chk <- function(what, want, got) data.frame(what = what, code = unname(want), table = got, difference = got - unname(want), beyond_rounding = is.na(got) | abs(got - unname(want)) > KL2F$axis_tol, stringsAsFactors = FALSE)
  rows <- c(lapply(KL2F$levels, function(lv) chk(paste0("axis ", lv), KL2F$axis[[lv]], one("cpl", lv))),
            lapply(names(KL2F$axis_event), function(lv) chk(paste0("axis with the event ", lv), KL2F$axis_event[[lv]], one("cpl-chr", lv))),
            list(chk("span got", KL2F$span_got, suppressWarnings(as.numeric(spans$difference[1L]))), chk("span asked", KL2F$span_asked, suppressWarnings(as.numeric(spans$required[1L])))))
  do.call(rbind, rows)
}
# L2D_C.F4_fix (end)

# N 12: the protocol hash file lists `<sha256>  <path>`; today's sha256 of every file named must equal the listed one. `listed`: data frame sha256, path; `now`: named character path -> sha256 today.
# Stops on a difference or on a file that is sourced and not listed. Returns the number of files compared.
kl2f_protocol_compare <- function(listed, now) {
  miss <- setdiff(names(now), listed$path)
  if (length(miss)) kl2f_defect(sprintf("a sourced file is not in the protocol hash file: %s", paste(miss, collapse = ", ")))
  bad <- names(now)[now != listed$sha256[match(names(now), listed$path)]]
  if (length(bad)) kl2f_defect(sprintf("a hash that differs from the protocol hash file: %s", paste(bad, collapse = ", ")))
  length(now)
}
kl2f_protocol_parse <- function(lines) {
  m <- regmatches(lines, regexec("^([0-9a-f]{64})[ \t]+([^ \t]+)[ \t]*$", lines))
  m <- Filter(function(z) length(z) == 3L, m)
  data.frame(sha256 = vapply(m, `[`, "", 2L), path = vapply(m, `[`, "", 3L), stringsAsFactors = FALSE)
}
