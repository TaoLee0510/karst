# kn_trj_lib.R -- pure functions of line TRJ (trajectory and landscape check of the KARST default against alfak;
# PLAN_TRJ.md + PLAN_TRJ_AMENDMENT_1.md step 2.1; design/DT_TRJ.md revision 1,
# sha256 058ab6397cd858b5695eca0ecf7ecc599272aad92bfc94719aa3db16c84407f4).
#
# This file reads no file and runs no engine. The scripts that source it (R/kn_trj_make_tasks.R, and later the truth, task, unit and
# score scripts) read records, each behind the split guard (PLAN_Ver5 section 5, rules 1 to 10).
# Needs, sourced by the caller before the functions are CALLED (the top level below uses nothing but base R and KR2):
#   R/kn_run2_lib.R (KR2, ids, kn_run2_rows, kn_run2_finish), R/kn_measures.R (km_*), R/kn_forecast_measures.R (fm_*).
# Sections:  1 constants   2 names, ids, keys   3 days, views, the rebuilt draw   4 identity checks (R2, R5, R1 to R4, identity (e))
#            5 the target entry   6 new measures of analysis 1   7 unit values   8 direction and paired differences
#            9 analysis 2 (landscape)   10 cells, statistic, labels, counts, combined table   11 samples and task tables   12 writers
# Numbers of the note are cited as "N 6.3" (section 6.3 of design/DT_TRJ.md). E1 = design/E1_FORECAST_MEASURES.md, D1 = design/D1_MEASURES.md.
# Marked copies (the note allows exactly two):
#   [M1] ktrj_regen_draw: the writer's draw_full and draw_depth (R/kn_dataset_task.R lines 54-75 as described in N 5.2 and F16)
#   [M2] ktrj_landscape_extra: the first part of km_whole_landscape (R/kn_measures.R lines 383-445, D1) (N 7.4)

# ---- 1. Constants ----------------------------------------------------------------------------------------------------------------

KTRJ <- list(
  version = "TRJ code Ver1 (design/DT_TRJ.md revision 1, 058ab639)",
  note_sha256 = "058ab6397cd858b5695eca0ecf7ecc599272aad92bfc94719aa3db16c84407f4",
  rule_version = "DT_TRJ rev 1",
  purpose = "TRJ",
  designs = c(A = "T2-i2-d2", B = "S4-d2", `8` = "S8-d2"),                 # the three data sets of a population (N 2.1)
  n_tp = 8L, step_days = 26,                                              # tp1..tp8, 26 days apart (N 0, words)
  cases = list(A = list(base = "A", cols = 1:2, parent = 2L, horizons = 26 * (1:6)),
               B = list(base = "B", cols = 1:4, parent = 4L, horizons = 26 * (1:4)),
               C = list(base = "B", cols = c(1L, 4L), parent = 4L, horizons = 26 * (1:4))),
  fit_variants = c("TRJ-C", "TRJ-B-pairwise", "TRJ-B-state_space", "TRJ-B-default", "TRJ-A-default"),
  fc_variants = c("TRJ-A", "TRJ-B", "TRJ-B-pairwise", "TRJ-B-state_space", "TRJ-C", "TRJ-BC", "TRJ-A-repro"),
  new_fit_variants = c("TRJ-C", "TRJ-B-pairwise", "TRJ-B-state_space"),   # "new fits of the plan" (N 11.3)
  refit_variant = "TRJ-B-default",                                        # prediction refits (N 4.3, amendment A1)
  repro_fit_variant = "TRJ-A-default",
  repro_fc_variant = "TRJ-A-repro", repro_horizons = c(11, 26, 70),
  r_methods = c("karst", "alfak-dev", "alfak-main", "ref_neutral", "ref_true_landscape"),
  members = c("K", "K-pw", "K-ss", "A-dev", "A-main", "N", "T", "NC"),
  main_levels = KR2$main_levels, rate_ids = c("lit1", "lit2", "lit3", "lit4", "r1"),
  types = c("M-G controls", "N-flat", "M-G global", "M-G patchy", "M-G variants", "M-F", "M-D"),     # the 7 report types (N 8.1)
  primary1 = c("change_cor", "cosine_pred", "log_score"),                  # the three primaries of analysis 1 (N 6.5)
  primary2 = c("rmse_rel_zero_d0", "rmse_rel_zero_d1", "sign_acc_01"),     # of analysis 2 (N 7.4)
  primary_target = "(i)",                                                 # N 6.5, O1: only a failed R5 opens the fallback
  # numbers the note fixes (N 13); every one is a judgement value of the ledger rows there
  tol_zero_change = 1e-20,                                                # a squared change length (N 6.3)
  tol_const_rel = 1e-12,                                                  # a "constant vector" test of the frequency Pearson, relative to 1/N (rounding)
  tol_refit = 1e-9,                                                       # identity (e) (N 4.3)
  refit_stop_share = 0.05,                                                # stop S-T2 (N 4.3)
  tol_recompute = 1e-9,                                                   # recomputation (N 11.2)
  min_base = 6L, min_units_rho = 20L, n_boot = 10000L, conf = 0.95,       # E1 7, unchanged
  min_nodes = 5L, min_pairs = 5L,                                         # D1 6; N 7.4
  engine_replicates = 5L,
  numeric_digits = 12L, mirror_max_bytes = 20e6,
  n_r_sample = 30L, n_pilot = 60L,                                        # N 9.1
  repro_prefix = "karst_next|trj|repro|",                                 # N 9.1 order of the sample
  # N 11.3 expected counts of the full design (log/TRJ_counts_dev.tsv): 1,600 populations, 1,220 main (lit1 327, lit2 295, lit3 302, lit4 296), 380 at r1
  expected_full = list(main = c(lit1 = 327L, lit2 = 295L, lit3 = 302L, lit4 = 296L), r1 = 380L)
)

# ---- 2. Names, ids, keys ---------------------------------------------------------------------------------------------------------

# A defect of line TRJ's code or inputs: a stop of the standing rules, never a recorded outcome (class ktrj_defect).
ktrj_defect <- function(msg) stop(structure(class = c("ktrj_defect", "error", "condition"), list(message = msg, call = NULL)))
`%||%` <- function(a, b) if (is.null(a)) b else a
# A label (run label or score label): letters, digits, _ . - ; not beginning with a dot (so `.` and `..` can never be one).
ktrj_label_ok <- function(x) is.character(x) && length(x) == 1L && grepl("^[A-Za-z0-9_][A-Za-z0-9_.-]*$", x)
# A path with its longest existing prefix resolved (symbolic links, the macOS /var alias); a `.` or `..` component is refused.
ktrj_norm <- function(p) {
  parts <- strsplit(p, "/", fixed = TRUE)[[1L]]
  if (any(parts %in% c(".", ".."))) ktrj_defect(paste0("a path with a . or .. component is refused: ", p))
  rest <- character(0); q <- p
  while (nzchar(q) && !file.exists(q) && dirname(q) != q) { rest <- c(basename(q), rest); q <- dirname(q) }
  paste(c(normalizePath(q, mustWork = FALSE), rest), collapse = "/")
}

# Arm key of a TRJ row: r1 and the true-landscape reference are filed "both" (N 2.2).
ktrj_arm_key <- function(arm, rate_id, method) kn_run2_arm_key(arm, rate_id, method)
# Fit and forecast ids: kn_run2_fit_id / kn_run2_fc_id with the TRJ variant name (N 2.2, 2.5).
ktrj_fit_id <- function(dataset_id, method, arm_key, variant) kn_run2_fit_id(dataset_id, method, arm_key, variant)
ktrj_fc_id <- function(dataset_id, method, arm_key, variant) kn_run2_fc_id(dataset_id, method, arm_key, variant)
ktrj_targets_id <- function(dataset_id) paste0(dataset_id, "__trj_targets")                          # N 2.5
ktrj_units_id <- function(population_id) paste0(population_id, "__trj_units")                        # N 2.5
ktrj_truth_row_id <- function(ds_b) paste0(ds_b, "__trj_truth")                                       # the truth task (one per population, two objects)
ktrj_truth_obj_id <- function(ds_b, case) paste0(ds_b, "__trjtruth_", case)                          # N 2.5
ktrj_nodes_file <- function(ds_b, case) paste0(ds_b, "__trjnodes_", case, ".tsv")                    # N 2.5
ktrj_truth_file <- function(root, rate_id, ds_b, case) file.path(root, "truths", "trj", rate_id, paste0(ktrj_truth_obj_id(ds_b, case), ".rds"))
ktrj_units_file <- function(root, rate_id, population_id) file.path(root, "units", rate_id, paste0(ktrj_units_id(population_id), ".rds"))

# Seed keys (N 10). A new fit: its own key; the two prediction/reproduction refits keep package E's key.
ktrj_fit_seed_key <- function(dataset_id, method, variant) {
  v <- if (variant %in% c(KTRJ$refit_variant, KTRJ$repro_fit_variant)) "default" else variant
  kn_run2_fit_seed_key(dataset_id, method, v)
}
ktrj_node_seed_key <- function(ds_a, ds_b, case) switch(case, A = paste0("nodes|", ds_a), B = , C = paste0("nodes|", ds_b, "|trj|", case), ktrj_defect(paste("unknown case", case)))
ktrj_regen_keys <- function(population_id, day) list(full = sprintf("obs|%s|%s|%d", population_id, ktrj_day_key(day), 640L), sub = sprintf("obs_sub|%s|%s|%d", population_id, ktrj_day_key(day), 220L))
ktrj_sample_key <- function(population_id) paste0(KTRJ$repro_prefix, population_id)
# Bootstrap key of a cell (N 8.2 item 4). `support` is "-" for analysis 1.
ktrj_boot_key <- function(analysis, pair, case, arm, type, rate_set, points, generator, support, measure)
  paste("TRJ|boot", analysis, pair, case, arm, type, rate_set, points, generator, support %||% "-", measure, sep = "|")

# The members of each case and the records they come from (N 2.3). Returns a data frame case, member, method, fc_variant.
ktrj_member_table <- function() {
  x <- data.frame(
    case = c("A", "A", "A", "A", "A", "B", "B", "B", "B", "B", "B", "C", "C", "C", "C", "C"),
    member = c("K", "A-dev", "A-main", "N", "T", "K", "K-pw", "K-ss", "A-dev", "A-main", "N", "K", "A-dev", "A-main", "N", "T"),
    method = c("karst", "alfak-dev", "alfak-main", "ref_neutral", "ref_true_landscape", "karst", "karst", "karst", "alfak-dev", "alfak-main", "ref_neutral",
               "karst", "alfak-dev", "alfak-main", "ref_neutral", "ref_true_landscape"),
    fc_variant = c(rep("TRJ-A", 5), "TRJ-B", "TRJ-B-pairwise", "TRJ-B-state_space", "TRJ-B", "TRJ-B", "TRJ-BC", rep("TRJ-C", 3), "TRJ-BC", "TRJ-BC"),
    stringsAsFactors = FALSE)
  x <- rbind(x, data.frame(case = "B", member = "T", method = "ref_true_landscape", fc_variant = "TRJ-BC", stringsAsFactors = FALSE))
  x[order(x$case, match(x$member, KTRJ$members)), , drop = FALSE]
}

# The comparisons (N 2.4): first member minus second. `support`: the analysis 2 support id; `analysis`: which analyses read it.
ktrj_pairs <- function() {
  rows <- list()
  add <- function(family, pair, first, second, case_first, case_second, cases, role, confounded, support, analysis)
    rows[[length(rows) + 1L]] <<- data.frame(family = family, pair = pair, first = first, second = second, case_first = case_first, case_second = case_second,
                                            cases = cases, role = role, confounded = confounded, support = support, analysis = analysis, stringsAsFactors = FALSE)
  add("M", "M-dev", "K", "A-dev", NA, NA, "A,B,C", "main", FALSE, "dev", "1,2")
  add("M", "M-main", "K", "A-main", NA, NA, "A,B,C", "main", FALSE, "main", "1,2")
  add("S", "S-pw", "K-pw", "K", NA, NA, "B", "beside", FALSE, "all", "1,2")
  add("S", "S-ss", "K-ss", "K", NA, NA, "B", "beside", FALSE, "all", "1,2")
  for (v in c("pw", "ss")) for (b in c("dev", "main"))
    add("S", paste0("S-", v, "-", b), paste0("K-", v), paste0("A-", b), NA, NA, "B", "beside", FALSE, b, "1,2")
  for (m in c("K", "A-dev", "A-main")) {
    add("C", paste0("C-BC:", m), m, m, "B", "C", "B,C", "beside", FALSE, paste0("common:", m), "1,2")
    add("C", paste0("C-BA:", m), m, m, "B", "A", "B,A", "beside", TRUE, paste0("common:", m), "1,2")
    add("C", paste0("C-CA:", m), m, m, "C", "A", "C,A", "beside", TRUE, paste0("common:", m), "1,2")
  }
  for (m in c("K", "A-dev", "A-main", "K-pw", "K-ss")) {
    cs <- if (m %in% c("K-pw", "K-ss")) "B" else "A,B,C"
    add("R", paste0("R-NC:", m), m, "NC", NA, NA, cs, "beside", FALSE, NA_character_, "1")
    add("R", paste0("R-N:", m), m, "N", NA, NA, cs, "beside", FALSE, NA_character_, "1")
    add("R", paste0("R-T:", m), "T", m, NA, NA, cs, "beside", FALSE, NA_character_, "1")
  }
  do.call(rbind, rows)
}

# ---- 3. Days, views, the rebuilt draw ---------------------------------------------------------------------------------------------

# Days are keyed as the writers do (N 5.2).
ktrj_day_key <- function(day) format(day, scientific = FALSE, trim = TRUE)
ktrj_tp_days <- function(T0, n = KTRJ$n_tp) T0 + KTRJ$step_days * (seq_len(n) - 1L)
# The day of the target at horizon h after the cutoff (the cutoff is the parent's day: tp2 for A, tp4 for B and C).
ktrj_case_days <- function(case, T0) {
  cs <- KTRJ$cases[[case]]; days <- ktrj_tp_days(T0)
  data.frame(h = cs$horizons, tp = cs$parent + as.integer(cs$horizons / KTRJ$step_days), stringsAsFactors = FALSE) -> x
  x$day <- days[x$tp]; x
}

# Positive entries of a count vector as a plain named numeric, in radix order of the names (the form compared with identical(); N 3.2).
ktrj_norm_counts <- function(x) {
  if (is.null(x) || !length(x)) return(stats::setNames(numeric(0), character(0)))
  v <- as.numeric(x); names(v) <- names(x)
  v <- v[!is.na(v) & v > 0]
  v[order(names(v), method = "radix")]
}
ktrj_same_counts <- function(a, b) identical(ktrj_norm_counts(a), ktrj_norm_counts(b))
# One column of a counts matrix (karyotype x time point) as a named vector of positive counts.
ktrj_col_counts <- function(counts, k) {
  if (is.null(counts)) return(NULL)
  v <- counts[, k]; names(v) <- rownames(counts); ktrj_norm_counts(v)
}

# N 3.1: the derived view of case C (no new draw). `train`: list(counts, days, days_rel, depth, cutoff_day, t0, ...). cols = NULL: the data set as it is.
ktrj_view <- function(train, cols = NULL) {
  if (is.null(cols)) return(train)
  cn <- as.matrix(train$counts)[, cols, drop = FALSE]
  keep <- rowSums(cn) > 0
  out <- train
  out$counts <- cn[keep, , drop = FALSE]
  out$days <- train$days[cols]
  if (!is.null(train$days_rel)) out$days_rel <- train$days_rel[cols]
  out
}

# [M1] N 5.2 (F16): the 640-cell draw of a day and its 220-cell subsample, rebuilt from the stored true population with the writer's seed keys.
#   snapshot  the true population of the day exactly as stored (a named numeric; same order, nothing dropped); NULL or empty = extinct
#   set_seed  the writer's `kn_set_seed(key)` of R/kn_task_common.R (taken as it is by step 2.2; a test passes a stub)
#   order_fn  the order of the karyotype names; the writer's own (locale) order is `order(n)`; item R5 decides whether it is the writer's (O18)
# Returns list(status = "ok"|"extinct", draw640, draw220) (draws as named numeric vectors, positive entries, ordered by name).
ktrj_regen_draw <- function(snapshot, population_id, day, set_seed = NULL, order_fn = function(n) order(n)) {
  if (is.null(set_seed)) {
    if (!exists("kn_set_seed", mode = "function")) ktrj_defect("ktrj_regen_draw needs the writer's kn_set_seed (R/kn_task_common.R) or a set_seed function")
    set_seed <- get("kn_set_seed", mode = "function")
  }
  if (is.null(snapshot) || !length(snapshot) || !isTRUE(sum(snapshot) > 0)) return(list(status = "extinct", draw640 = NULL, draw220 = NULL))
  keys <- ktrj_regen_keys(population_id, day)
  set_seed(keys$full)
  x <- stats::rmultinom(1L, 640L, as.numeric(snapshot) / sum(snapshot))[, 1L]
  names(x) <- names(snapshot)
  x <- x[x > 0]
  draw640 <- x[order_fn(names(x))]
  set_seed(keys$sub)
  cells <- sample(rep(names(draw640), draw640), 220L)
  tb <- table(cells)
  d220 <- stats::setNames(as.numeric(tb), names(tb))
  list(status = "ok", draw640 = draw640, draw220 = d220[order_fn(names(d220))])
}

# F18 (the writer's rules), written as functions of plain inputs.
#   scored_fit: every training day has cells and (no first truth-invalid day, or every training day is before it)
ktrj_scored_fit <- function(train_has_cells, train_days, first_invalid_day) {
  isTRUE(all(train_has_cells)) && (is.na(first_invalid_day) || all(train_days < first_invalid_day))
}
#   scored_forecast of the writer: the day has cells and scored_fit and (no first truth-invalid day, or the day is before it)
ktrj_scored_forecast <- function(day, day_has_cells, scored_fit, first_invalid_day) {
  isTRUE(day_has_cells) && isTRUE(scored_fit) && (is.na(first_invalid_day) || day < first_invalid_day)
}
# N 5.3: a trajectory day is scored when all three hold: (1) before the first truth-invalid day (or none), (2) scored_fit of the base data set,
# (3) the true population of the day has cells. A day without cells is `extinct`. Returns list(scored, day_status, reason).
ktrj_day_scored <- function(day, first_invalid_day, scored_fit, day_has_cells) {
  if (!isTRUE(day_has_cells)) return(list(scored = FALSE, day_status = "extinct", reason = "the true population of the day has no cells"))
  if (!isTRUE(scored_fit)) return(list(scored = FALSE, day_status = "ok", reason = "scored_fit of the base data set is FALSE"))
  if (!is.na(first_invalid_day) && !(day < first_invalid_day)) return(list(scored = FALSE, day_status = "ok", reason = "the day is not before the first truth-invalid day"))
  list(scored = TRUE, day_status = "ok", reason = "")
}

# ---- 4. Identity checks -----------------------------------------------------------------------------------------------------------

# One row of a check table: part, ok (TRUE, FALSE, NA = not applicable), detail.
.ktrj_chk <- function(part, ok, detail = "") data.frame(part = part, ok = ok, detail = detail, stringsAsFactors = FALSE)
.ktrj_bind <- function(rows) { rows <- Filter(Negate(is.null), rows); if (!length(rows)) NULL else { x <- do.call(rbind, rows); rownames(x) <- NULL; x } }
ktrj_checks_pass <- function(chk) !is.null(chk) && !any(chk$ok %in% FALSE)

# N 3.2 R2 a: the counts of dsA (2 time points), dsB (4) and ds8 (8) agree; 220 cells in each column; days[k] = T0 + 26 (k - 1).
# `A`, `B`, `E` (=ds8): list(counts = matrix or NULL, days = numeric). Where a data set has no counts (extinct day), its parts are NA.
ktrj_r2_a <- function(A, B, E, T0) {
  rows <- list()
  colk <- function(ds, k) ktrj_col_counts(ds$counts, k)
  for (nm in c("A", "B", "E")) {
    ds <- get(nm); n <- c(A = 2L, B = 4L, E = 8L)[[nm]]
    rows[[length(rows) + 1L]] <- .ktrj_chk(paste0("a_days_", nm), isTRUE(all(ds$days[seq_len(n)] == ktrj_tp_days(T0, n)) && length(ds$days) == n),
                                           paste("days of", nm))
    if (is.null(ds$counts)) { rows[[length(rows) + 1L]] <- .ktrj_chk(paste0("a_220_", nm), NA, "no counts (extinct day)"); next }
    rows[[length(rows) + 1L]] <- .ktrj_chk(paste0("a_220_", nm), isTRUE(ncol(ds$counts) == n && all(colSums(ds$counts) == 220)), "each column holds 220 cells")
  }
  if (!is.null(A$counts) && !is.null(B$counts))
    rows[[length(rows) + 1L]] <- .ktrj_chk("a_A_in_B", all(vapply(1:2, function(k) ktrj_same_counts(colk(A, k), colk(B, k)), NA)), "columns 1, 2 of dsB equal dsA")
  else rows[[length(rows) + 1L]] <- .ktrj_chk("a_A_in_B", NA, "no counts")
  if (!is.null(B$counts) && !is.null(E$counts))
    rows[[length(rows) + 1L]] <- .ktrj_chk("a_B_in_8", all(vapply(1:4, function(k) ktrj_same_counts(colk(B, k), colk(E, k)), NA)), "columns 1..4 of ds8 equal dsB")
  else rows[[length(rows) + 1L]] <- .ktrj_chk("a_B_in_8", NA, "no counts")
  .ktrj_bind(rows)
}
# R2 b: case C's view equals columns 1, 4 of dsB without the rows that are 0 in both; the parents equal the columns of ds8.
# The number of all-zero rows of each stored matrix is recorded as information (the row `b_zero_rows`, ok = NA).
ktrj_r2_b <- function(A, B, E, view_C) {
  rows <- list()
  if (!is.null(B$counts) && !is.null(view_C)) {
    m <- as.matrix(B$counts)[, c(1L, 4L), drop = FALSE]; m <- m[rowSums(m) > 0, , drop = FALSE]
    vm <- as.matrix(view_C$counts)
    ok <- identical(rownames(vm), rownames(m)) && identical(dim(vm), dim(m)) && isTRUE(all(vm == m))
    rows[[1L]] <- .ktrj_chk("b_view_C", ok, "the view equals columns 1, 4 of dsB without all-zero rows")
  } else rows[[1L]] <- .ktrj_chk("b_view_C", NA, "no counts")
  if (!is.null(A$counts) && !is.null(E$counts)) rows[[2L]] <- .ktrj_chk("b_parent_A", ktrj_same_counts(ktrj_col_counts(A$counts, 2L), ktrj_col_counts(E$counts, 2L)), "column 2 of dsA equals column 2 of ds8")
  else rows[[2L]] <- .ktrj_chk("b_parent_A", NA, "no counts")
  if (!is.null(B$counts) && !is.null(E$counts)) rows[[3L]] <- .ktrj_chk("b_parent_B", ktrj_same_counts(ktrj_col_counts(B$counts, 4L), ktrj_col_counts(E$counts, 4L)), "column 4 of dsB equals column 4 of ds8")
  else rows[[3L]] <- .ktrj_chk("b_parent_B", NA, "no counts")
  nz <- function(ds) if (is.null(ds$counts)) NA_integer_ else sum(rowSums(as.matrix(ds$counts)) == 0)
  rows[[4L]] <- .ktrj_chk("b_zero_rows", NA, sprintf("all-zero rows: dsA %s, dsB %s, ds8 %s (information)", nz(A), nz(B), nz(E)))
  .ktrj_bind(rows)
}
# R2 c: where a 640-cell draw exists it holds 640 cells and every karyotype's 220-cell count is at most its 640-cell count.
# `draw640`, `draw220`: named count vectors of one day.
ktrj_r2_c <- function(draw640, draw220) {
  if (is.null(draw640) || is.null(draw220)) return(.ktrj_chk("c_nesting", NA, "no draw"))
  d6 <- ktrj_norm_counts(draw640); d2 <- ktrj_norm_counts(draw220)
  ok <- sum(d6) == 640 && sum(d2) == 220 && all(names(d2) %in% names(d6)) && all(d2 <= d6[names(d2)])
  .ktrj_chk("c_nesting", ok, "640 cells; the 220 are nested in them")
}
# R2 d: at the day package E also holds, the TRJ target entry equals package E's target record in these fields. `trj`, `e`: the entry of the day
# (draw, truth_on_U, truth_out_cells, truth_out_karyotypes, S_size, truth_cells) and the header (parent, U, ref_set, f0), as lists.
KTRJ$r2_d_entry_fields <- c("draw", "truth_on_U", "truth_out_cells", "truth_out_karyotypes", "S_size", "truth_cells")
KTRJ$r2_d_header_fields <- c("parent", "U", "ref_set", "f0")
ktrj_r2_d <- function(trj_entry, e_entry, trj_header, e_header) {
  if (is.null(e_entry)) return(.ktrj_chk("d_vs_E", NA, "package E keeps no entry at this horizon (RS 12)"))
  bad <- c(KTRJ$r2_d_entry_fields[!vapply(KTRJ$r2_d_entry_fields, function(f) identical(trj_entry[[f]], e_entry[[f]]), NA)],
           KTRJ$r2_d_header_fields[!vapply(KTRJ$r2_d_header_fields, function(f) identical(trj_header[[f]], e_header[[f]]), NA)])
  .ktrj_chk("d_vs_E", !length(bad), if (length(bad)) paste("differ:", paste(bad, collapse = ", ")) else "equal")
}
# R2 e: the scored flag of this note equals scored_forecast of the base data set at that day; first_invalid_day is the same in dsA, dsB, ds8 and
# the population; scored_fit of dsA and dsB equal the writer's rule (F18).
#   ds: list(first_invalid_day, scored_fit, scored_forecast = named logical by day key, train_days, train_has_cells)
ktrj_r2_e <- function(A, B, E, pop_first_invalid, trj_scored_by_day, base = c("A", "B")) {
  rows <- list()
  # (fix round, audit 2.6 finding 13) every object keeps its place, whatever it holds: a NULL or a vector of another length is its own value ("0:" or "2:..."), never dropped
  fi_key <- function(x) paste0(length(x), ":", paste(ifelse(is.na(x), "NA", format(x)), collapse = ","))
  fi <- vapply(list(A$first_invalid_day, B$first_invalid_day, E$first_invalid_day, pop_first_invalid), fi_key, "")
  rows[[1L]] <- .ktrj_chk("e_first_invalid", length(unique(fi)) == 1L, "first_invalid_day equal in dsA, dsB, ds8 and the population")
  for (nm in c("A", "B")) {
    ds <- get(nm)
    rule <- ktrj_scored_fit(ds$train_has_cells, ds$train_days, ds$first_invalid_day)
    rows[[length(rows) + 1L]] <- .ktrj_chk(paste0("e_scored_fit_", nm), identical(isTRUE(ds$scored_fit), rule), "scored_fit equals the writer's rule (F18)")
  }
  # the scored flag at the days the base data set holds: `trj_scored_by_day` is a list(A = named logical by day key, B = ...)
  for (nm in base) {
    ds <- get(nm); tr <- trj_scored_by_day[[nm]]
    common <- intersect(names(ds$scored_forecast), names(tr))
    ok <- if (length(common)) all(vapply(common, function(d) identical(isTRUE(ds$scored_forecast[[d]]), isTRUE(tr[[d]])), NA)) else NA
    rows[[length(rows) + 1L]] <- .ktrj_chk(paste0("e_scored_", nm), ok, sprintf("%d day(s) compared", length(common)))
  }
  .ktrj_bind(rows)
}

# N 5.2 item R5 (identity of the rebuilt draw), every population, before any fit or value.
#   snapshots   named list by day key of the true population (named counts); a missing day is extinct
#   population_id, T0, set_seed, order_fn   as ktrj_regen_draw
#   E, A, B     list(counts, days); `stored`: list(A = list(draw640, draw220) at tp3, B = list(draw640, draw220) at tp5) (the `d3`, `d2` of the stored targets), NULL parts allowed
# Returns list(checks, rebuilt = list by tp of the rebuilt draws). Parts a (every tp k against column k of ds8), b (the stored draws at tp3 and tp5),
# c (the columns of dsA and dsB against the rebuilt draw220 of their days).
ktrj_r5 <- function(snapshots, population_id, T0, E, A, B, stored = list(), set_seed = NULL, order_fn = function(n) order(n)) {
  days <- ktrj_tp_days(T0)
  reb <- lapply(seq_along(days), function(k) ktrj_regen_draw(snapshots[[ktrj_day_key(days[k])]], population_id, days[k], set_seed, order_fn))
  rows <- list()
  for (k in seq_along(days)) {
    r <- reb[[k]]
    if (is.null(E$counts)) { rows[[length(rows) + 1L]] <- .ktrj_chk(sprintf("R5a_tp%d", k), NA, "ds8 has no counts (an extinct tp day)"); next }
    col <- ktrj_col_counts(E$counts, k)
    ok <- if (r$status == "ok") ktrj_same_counts(r$draw220, col) else length(col) == 0L
    rows[[length(rows) + 1L]] <- .ktrj_chk(sprintf("R5a_tp%d", k), ok, "rebuilt 220-cell draw equals column k of ds8")
  }
  for (spec in list(list(nm = "A", tp = 3L), list(nm = "B", tp = 5L))) {
    st <- stored[[spec$nm]]; r <- reb[[spec$tp]]
    nm_b <- sprintf("R5b_%s_tp%d", spec$nm, spec$tp)
    if (is.null(st) || is.null(st$draw640)) { rows[[length(rows) + 1L]] <- .ktrj_chk(nm_b, NA, "no stored 640-cell draw at this day"); next }
    # (fix round, audit 2.6 finding 12) a stored draw exists but the rebuilt day is extinct: a failure, not "not applicable"
    if (r$status != "ok") { rows[[length(rows) + 1L]] <- .ktrj_chk(nm_b, FALSE, "a draw is stored but the rebuilt day is extinct"); next }
    rows[[length(rows) + 1L]] <- .ktrj_chk(sprintf("R5b_%s_tp%d", spec$nm, spec$tp), ktrj_same_counts(r$draw640, st$draw640) && ktrj_same_counts(r$draw220, st$draw220),
                                           "rebuilt draw640 and draw220 equal the stored d3 and d2")
  }
  for (spec in list(list(nm = "A", ds = A, n = 2L), list(nm = "B", ds = B, n = 4L))) {
    if (is.null(spec$ds$counts)) { rows[[length(rows) + 1L]] <- .ktrj_chk(paste0("R5c_", spec$nm), NA, "no counts"); next }
    ok <- all(vapply(seq_len(spec$n), function(k) ktrj_same_counts(reb[[k]]$draw220, ktrj_col_counts(spec$ds$counts, k)), NA))
    rows[[length(rows) + 1L]] <- .ktrj_chk(paste0("R5c_", spec$nm), ok, sprintf("columns 1..%d equal the rebuilt draw220 of their days", spec$n))
  }
  list(checks = .ktrj_bind(rows), rebuilt = reb)
}

# Identity (e) of a refit (N 4.3): map$k identical and max |mean - mean'| / max |mean'| <= 1e-9, or both without a map; the status equal.
#   new, stored: list(status, map = data frame k, mean or NULL)
ktrj_identity_e <- function(new, stored, tol = KTRJ$tol_refit) {
  out <- list(ok = FALSE, status_equal = identical(as.character(new$status), as.character(stored$status)), bit_identical = FALSE, max_rel = NA_real_, reason = "")
  if (!out$status_equal) { out$reason <- "status differs"; return(out) }
  if (is.null(new$map) && is.null(stored$map)) { out$ok <- TRUE; out$bit_identical <- TRUE; out$max_rel <- 0; return(out) }
  if (is.null(new$map) || is.null(stored$map)) { out$reason <- "one fit has no map"; return(out) }
  if (!identical(as.character(new$map$k), as.character(stored$map$k))) { out$reason <- "map$k differs"; return(out) }
  a <- as.numeric(new$map$mean); b <- as.numeric(stored$map$mean)
  den <- max(abs(b))
  out$max_rel <- if (!length(b)) 0 else if (den > 0) max(abs(a - b)) / den else if (all(a == b)) 0 else Inf
  out$bit_identical <- identical(a, b)
  out$ok <- is.finite(out$max_rel) && out$max_rel <= tol
  if (!out$ok) out$reason <- "map$mean differs beyond the tolerance"
  out
}
# Stop S-T2 of N 4.3: more than 5% `refit_differs` in a method x arm x rate group. `df`: data frame method, arm, rate_id, refit_differs (logical).
ktrj_refit_groups <- function(df, share = KTRJ$refit_stop_share) {
  g <- paste(df$method, df$arm, df$rate_id, sep = "|")
  out <- do.call(rbind, lapply(split(df, g), function(x) data.frame(method = x$method[1L], arm = x$arm[1L], rate_id = x$rate_id[1L], n = nrow(x),
                                                                  n_differs = sum(x$refit_differs %in% TRUE), share = mean(x$refit_differs %in% TRUE), stringsAsFactors = FALSE)))
  if (is.null(out)) return(data.frame(method = character(0), arm = character(0), rate_id = character(0), n = integer(0), n_differs = integer(0), share = numeric(0), stop = logical(0)))
  rownames(out) <- NULL; out$stop <- out$share > share; out
}

# Fields compared by the identity items (N 9.2). Each getter takes a record.
KTRJ$fit_fields <- list(status = function(r) r$status, convergence = function(r) r$convergence, map = function(r) r$map, domain = function(r) r$domain,
                        prediction = function(r) r$prediction, minobs = function(r) r$minobs, beta_given = function(r) r$beta_given, seed = function(r) r$seed,
                        as_alfak_seed = function(r) r$extra$as_alfak_seed)
KTRJ$fc_fields <- list(x0 = function(r) r$x0, replicates = function(r) r$replicates, q = function(r) r$q, status = function(r) r$status,
                       start_share = function(r) r$start_share, beta_forecast = function(r) r$beta_forecast,
                       map = function(r) if (is.null(r$map)) NULL else r$map[, c("k", "mean")], fit_ids = function(r) r$fit_ids,
                       engine_settings = function(r) r$engine$settings, abm_seeds = function(r) r$engine$abm_seeds, build_id = function(r) r$engine$build$build_id)
KTRJ$r3_fit_fields <- c("map", "prediction", "status")
KTRJ$r3_fc_fields <- c("x0", "replicates", "q", "status")
KTRJ$r4_fit_fields <- c("status", "convergence", "map", "domain")
# The names of the fields that differ (character(0): the record pair passes).
ktrj_compare <- function(a, b, getters) names(getters)[!vapply(getters, function(g) identical(g(a), g(b)), NA)]
ktrj_item_r1a <- function(refit, stored) { d <- ktrj_compare(refit, stored, KTRJ$fit_fields); list(ok = !length(d), differ = d) }
ktrj_item_r1b <- function(rec, stored) { d <- ktrj_compare(rec, stored, KTRJ$fc_fields); list(ok = !length(d), differ = d) }
# R1 c: the TRJ target record equals package E's in the fields of N 9.2 R1 c, per kept horizon too. Records are lists as written by the plug-in.
ktrj_item_r1c <- function(trj, e) {
  hdr <- c("parent", "U", "ref_set", "f0", "unscored_horizons")
  bad <- hdr[!vapply(hdr, function(f) identical(trj[[f]], e[[f]]), NA)]
  for (h in names(e$horizons)) {
    th <- trj$horizons[[h]]; eh <- e$horizons[[h]]
    f <- c("target_day", KTRJ$r2_d_entry_fields)
    bh <- if (is.null(th)) f else f[!vapply(f, function(x) identical(th[[x]], eh[[x]]), NA)]
    if (length(bh)) bad <- c(bad, paste0("h", h, ":", bh))
  }
  list(ok = !length(bad), differ = bad)
}
# R3: the same run again under a second label: map, prediction, status of a fit; x0, replicates, q, status of a forecast; every field of a target record.
ktrj_item_r3 <- function(a, b, kind = c("fit", "forecast", "target")) {
  kind <- match.arg(kind)
  d <- switch(kind,
              fit = ktrj_compare(a, b, KTRJ$fit_fields[KTRJ$r3_fit_fields]),
              forecast = ktrj_compare(a, b, KTRJ$fc_fields[KTRJ$r3_fc_fields]),
              target = { f <- union(names(a), names(b)); f[!vapply(f, function(x) identical(a[[x]], b[[x]]), NA)] })
  list(ok = !length(d), differ = d)
}
# R4: TRJ-B-default (karst) against package E's record of dsB: status, convergence, map, domain; `extra$series_e2_literal` is "anchored".
ktrj_item_r4 <- function(refit, stored) {
  d <- ktrj_compare(refit, stored, KTRJ$fit_fields[KTRJ$r4_fit_fields])
  if (!identical(refit$extra$series_e2_literal, "anchored")) d <- c(d, "series_e2_literal")
  list(ok = !length(d), differ = d)
}

# N 5.3: the `trajectory` table of a target record: h, tp, day, scored, day_status, reason. `has_cells`: a named logical by day key (a day that is not named has no cells).
ktrj_trajectory <- function(case, T0, first_invalid_day, scored_fit, has_cells) {
  x <- ktrj_case_days(case, T0)
  st <- lapply(x$day, function(d) ktrj_day_scored(d, first_invalid_day, scored_fit, isTRUE(unname(has_cells[ktrj_day_key(d)]))))
  x$scored <- vapply(st, function(z) z$scored, NA); x$day_status <- vapply(st, function(z) z$day_status, ""); x$reason <- vapply(st, function(z) z$reason, "")
  x
}
# I1 (information, N 9.2): the forecast of the trajectory run at +26 days against package E's record at the same day. q: named frequency vectors (NULL = extinct).
# Returns identical, max_abs (largest absolute difference over the union of karyotypes; NA when only one is extinct) and, with the target, the difference of the
# log score (trajectory minus package E).
ktrj_i1_compare <- function(q_trj, q_e, truth_on_U = NULL, truth_out = 0, S_size = NULL) {
  ks <- union(names(q_trj), names(q_e))
  d <- if (is.null(q_trj) && is.null(q_e)) 0 else if (is.null(q_trj) || is.null(q_e)) NA_real_ else max(abs(fm_on(q_trj, ks) - fm_on(q_e, ks)))
  ls <- if (is.null(truth_on_U) || is.null(q_trj) || is.null(q_e)) NA_real_ else fm_log_score(truth_on_U, q_trj, S_size, truth_out) - fm_log_score(truth_on_U, q_e, S_size, truth_out)
  list(identical = identical(q_trj, q_e), max_abs = d, d_log_score = ls)
}

# ---- 5. The target entry ----------------------------------------------------------------------------------------------------------

# One scored day of the trajectory target record (N 5.3), from the stored true population of the day, the rebuilt draws and U.
#   snapshot: the true population (named counts); U: the support; draw640, draw220: named counts (target (i), (ii)); `cn_fn`: karyotype labels -> matrix
# Returns the entry: draw, draw_source, draw220, truth_on_U, truth_out_cells, truth_out_karyotypes, truth_out_sumsq, truth_out_hist, truth_centroid,
# truth_cells, S_size, draw_in_truth. (target_day, tp, scored_forecast, draw220_source, draw_stored_identical are set by the plug-in.)
ktrj_target_entry <- function(snapshot, U, draw640, draw220, cn_fn = fm_cn) {
  T_ <- ktrj_norm_counts(snapshot)
  on <- T_[names(T_) %in% U]; out <- T_[!(names(T_) %in% U)]
  tab <- table(count = as.numeric(out))
  hist <- if (length(out)) data.frame(count = as.numeric(names(tab)), n_karyotypes = as.integer(tab), stringsAsFactors = FALSE) else data.frame(count = numeric(0), n_karyotypes = integer(0))
  cen <- if (length(T_)) fm_centroid(cn_fn(names(T_)), as.numeric(T_)) else rep(NA_real_, 22L)
  list(draw = draw640, draw_source = "rebuilt", draw220 = draw220, truth_on_U = on, truth_out_cells = sum(out), truth_out_karyotypes = length(out),
       truth_out_sumsq = sum(out^2), truth_out_hist = hist, truth_centroid = cen, truth_cells = sum(T_),
       S_size = length(unique(c(U, names(T_), names(draw640), names(draw220)))), draw_in_truth = all(names(draw640) %in% names(T_)))
}
# N 5.3: the checks of a trajectory target record. `target`: list(U, horizons = list by h of entries). Stops (ktrj_defect) with the first failure.
ktrj_check_target <- function(target) {
  fields <- c("draw", "draw_source", "draw220", "truth_on_U", "truth_out_cells", "truth_out_karyotypes", "truth_out_sumsq", "truth_out_hist", "truth_centroid",
              "truth_cells", "S_size", "draw_in_truth")
  for (h in names(target$horizons)) {
    e <- target$horizons[[h]]
    miss <- setdiff(fields, names(e)); if (length(miss)) ktrj_defect(sprintf("horizon %s of the target record lacks: %s", h, paste(miss, collapse = ", ")))
    if (!all(names(e$truth_on_U) %in% target$U)) ktrj_defect(sprintf("horizon %s: truth_on_U has a karyotype outside U", h))
    if (abs(sum(e$truth_on_U) + e$truth_out_cells - e$truth_cells) > 1e-6) ktrj_defect(sprintf("horizon %s: truth_on_U + truth_out_cells differs from truth_cells", h))
    if (sum(e$draw220) != 220) ktrj_defect(sprintf("horizon %s: draw220 does not hold 220 cells", h))
    if (sum(e$draw) != 640 || !identical(e$draw_source, "rebuilt")) ktrj_defect(sprintf("horizon %s: draw does not hold 640 rebuilt cells", h))
    if (!ktrj_r2_c(e$draw, e$draw220)$ok) ktrj_defect(sprintf("horizon %s: the 220 cells are not nested in the 640", h))
    hh <- e$truth_out_hist
    if (abs(sum(hh$count^2 * hh$n_karyotypes) - e$truth_out_sumsq) > 1e-6 * max(1, e$truth_out_sumsq) || sum(hh$n_karyotypes) != e$truth_out_karyotypes)
      ktrj_defect(sprintf("horizon %s: truth_out_hist disagrees with truth_out_sumsq or truth_out_karyotypes", h))
    if (e$S_size < length(union(target$U, names(e$draw)))) ktrj_defect(sprintf("horizon %s: S_size is smaller than U and the draw", h))
  }
  invisible(TRUE)
}

# ---- 6. New measures of analysis 1 (N 6.3, 6.4) -------------------------------------------------------------------------------------

.ktrj_clamp <- function(x) if (is.na(x)) x else max(-1, min(1, x))
# Frequency vector of counts or frequencies, normalised to sum 1.
.ktrj_freq <- function(v) { v <- v[!is.na(v) & v > 0]; v / sum(v) }

# Change correlation of aligned vectors p, q, y over K (N 6.3). NA when the observed change is zero; 0 when only the forecast change is zero.
ktrj_change_cor <- function(p, q, y, tol = KTRJ$tol_zero_change) {
  dp <- q - p; dy <- y - p
  sy <- sum(dy^2); sq <- sum(dp^2)
  if (sy <= tol) return(NA_real_)
  if (sq <= tol) return(0)
  .ktrj_clamp(sum(dp * dy) / sqrt(sq * sy))
}
# Frequency Pearson (N 6.3): (sum q y - 1/N) / sqrt((sum q^2 - 1/N)(sum y^2 - 1/N)); NA for N < 3 or a constant vector.
ktrj_freq_pearson <- function(q, y, N, tol_rel = KTRJ$tol_const_rel) {
  if (N < 3L) return(NA_real_)
  a <- sum(q^2) - 1 / N; b <- sum(y^2) - 1 / N
  if (a <= tol_rel / N || b <= tol_rel / N) return(NA_real_)
  .ktrj_clamp((sum(q * y) - 1 / N) / sqrt(a * b))
}
# Average ranks of weighted elements (every element stands for w copies): the rank of x in the expanded vector, ties averaged.
ktrj_wrank <- function(x, w) {
  o <- order(x); xs <- x[o]; ws <- w[o]
  grp <- cumsum(c(TRUE, xs[-1L] != xs[-length(xs)]))
  gw <- as.numeric(tapply(ws, grp, sum)); gend <- cumsum(gw); gstart <- gend - gw + 1
  r <- numeric(length(x)); r[o] <- ((gstart + gend) / 2)[grp]
  r
}
# Spearman of weighted pairs (x_i, y_i) with weights w_i (the same as stats::cor(method = "spearman") of the expanded vectors); NA when a rank vector is constant.
ktrj_spearman_w <- function(x, y, w) {
  if (sum(w) < 3) return(NA_real_)
  rx <- ktrj_wrank(x, w); ry <- ktrj_wrank(y, w)
  W <- sum(w); mx <- sum(w * rx) / W; my <- sum(w * ry) / W
  vx <- sum(w * (rx - mx)^2); vy <- sum(w * (ry - my)^2)
  if (vx <= 0 || vy <= 0) return(NA_real_)
  .ktrj_clamp(sum(w * (rx - mx) * (ry - my)) / sqrt(vx * vy))
}
# Frequency Spearman over S_h (N 6.3): the values on K, then N - |K| pairs (0, 0).
ktrj_freq_spearman <- function(q, y, N) {
  if (N < 3L) return(NA_real_)
  pad <- N - length(q); if (pad < 0) ktrj_defect("S_size is smaller than the number of karyotypes of K")
  ktrj_spearman_w(c(q, 0), c(y, 0), c(rep(1, length(q)), pad))
}
# The parent mass on the member's map and the forecast with the off-map start held (N 6.3, change_cor_onmap): q'_k = start_share * q_k on the map,
# p_k off it; q' sums to 1 when q lies on the map (the normal case; where q has mass off the map it is dropped and the rest renormalised).
ktrj_qprime <- function(p, q, onmap) {
  ss <- sum(p[onmap])
  qm <- q * onmap; s <- sum(qm); if (s > 0) qm <- qm / s
  out <- ifelse(onmap, ss * qm, p); names(out) <- names(p)
  out
}
# All the new measures of one unit against the draw `Y` (a count or frequency vector). P, Q, Y: named vectors (Q NULL = no change); map_k: karyotypes of the
# member's map (NULL = every karyotype, as for `NC`); N = S_size. Returns a list of change_cor, change_cor_onmap, freq_pearson, freq_spearman, start_share,
# obs_change_zero.
ktrj_new_measures <- function(P, Q, Y, N, map_k = NULL) {
  p0 <- .ktrj_freq(P); q0 <- if (is.null(Q)) p0 else .ktrj_freq(Q); y0 <- .ktrj_freq(Y)
  K <- sort(unique(c(names(p0), names(q0), names(y0))))
  p <- fm_on(p0, K); q <- fm_on(q0, K); y <- fm_on(y0, K)
  onmap <- if (is.null(map_k)) rep(TRUE, length(K)) else K %in% map_k
  qp <- ktrj_qprime(p, q, onmap)
  list(change_cor = ktrj_change_cor(p, q, y), change_cor_onmap = ktrj_change_cor(p, qp, y), freq_pearson = ktrj_freq_pearson(q, y, N),
       freq_spearman = ktrj_freq_spearman(q, y, N), start_share = sum(p[onmap]), obs_change_zero = sum((y - p)^2) <= KTRJ$tol_zero_change)
}

# The measures against target (iii), the whole true population (N 6.4), exact from the target entry. W1 and what rests on it are not computed (V1).
#   P, Q: parent and forecast (named; Q NULL = no change), both on U; entry: a target entry; U: the support; map_k: the member's map karyotypes
ktrj_true_measures <- function(P, Q, entry, U, map_k = NULL, cn_fn = fm_cn) {
  p0 <- .ktrj_freq(P); q0 <- if (is.null(Q)) p0 else .ktrj_freq(Q)
  if (!all(names(p0) %in% U) || !all(names(q0) %in% U)) ktrj_defect("the parent or the forecast has mass outside U")
  tt <- fm_on(entry$truth_on_U, U) / entry$truth_cells
  o <- entry$truth_out_sumsq / entry$truth_cells^2
  p <- fm_on(p0, U); q <- fm_on(q0, U)
  N <- entry$S_size
  onmap <- if (is.null(map_k)) rep(TRUE, length(U)) else U %in% map_k
  qp <- ktrj_qprime(p, q, onmap)
  ccor <- function(qq) {
    dp <- qq - p; dy <- tt - p
    sy <- sum(dy^2) + o; sq <- sum(dp^2)
    if (sy <= KTRJ$tol_zero_change) return(NA_real_)
    if (sq <= KTRJ$tol_zero_change) return(0)
    .ktrj_clamp(sum(dp * dy) / sqrt(sq * sy))
  }
  yy <- sum(tt^2) + o
  cosine <- function(qq) { d <- sum(qq^2) * yy; if (d <= 0) NA_real_ else sum(qq * tt) / sqrt(d) }
  fpear <- function(qq) {
    if (N < 3L) return(NA_real_)
    a <- sum(qq^2) - 1 / N; b <- yy - 1 / N
    if (a <= KTRJ$tol_const_rel / N || b <= KTRJ$tol_const_rel / N) return(NA_real_)
    .ktrj_clamp((sum(qq * tt) - 1 / N) / sqrt(a * b))
  }
  hist <- entry$truth_out_hist
  pad <- N - length(U) - sum(hist$n_karyotypes)
  if (pad < 0) ktrj_defect("S_size is smaller than U plus the true karyotypes outside U")
  fspear <- function(qq) ktrj_spearman_w(c(qq, rep(0, nrow(hist)), 0), c(tt, hist$count / entry$truth_cells, 0), c(rep(1, length(U)), hist$n_karyotypes, pad))
  ks <- sort(unique(c(names(p0), names(q0))))
  cn <- cn_fn(ks)
  kb <- fm_centroid(cn, fm_on(p0, ks)); kp <- fm_centroid(cn, fm_on(q0, ks)); kt <- entry$truth_centroid
  ov_p <- sum(pmin(q, tt)); ov_b <- sum(pmin(p, tt))
  cs_p <- cosine(q); cs_b <- cosine(p)
  eu_p <- sqrt(sum((kp - kt)^2)); eu_b <- sqrt(sum((kb - kt)^2))
  list(change_cor_true = ccor(q), change_cor_onmap_true = ccor(qp), cosine_true = cs_p, freq_pearson_true = fpear(q), freq_spearman_true = fspear(q),
       overlap_true = ov_p, euclidean_true = eu_p, angle_true = fm_angle(kt - kb, kp - kb),
       overlap_base_true = ov_b, cosine_base_true = cs_b, euclidean_base_true = eu_b,
       win_overlap_true = ov_p > ov_b, win_cosine_true = isTRUE(cs_p > cs_b), win_euclidean_true = eu_p < eu_b)
}

# ---- 7. Unit values (N 6.2 to 6.4) ------------------------------------------------------------------------------------------------

# All the columns of one unit and one member: E1's measures against target (i) (E1's names) and against target (ii) (suffix `_220`), the new measures
# against both (change_cor, change_cor_onmap, freq_pearson, freq_spearman and the same with `_220`), the `_true` columns, start_share, S_size,
# obs_change_zero. `parent`: the parent counts; `q`: the forecast (NULL = no change); `entry`: a target entry; `U`: the support; `map_k`: the member's map
# karyotypes (NULL for `NC`); `w1`: the W1 function (a test may pass another, as for fm_unit_measures).
ktrj_unit_values <- function(parent, q, entry, U, map_k = NULL, w1 = fm_w1) {
  S <- entry$S_size
  u1 <- fm_unit_measures(parent, entry$draw, q, entry$truth_on_U, entry$truth_out_cells, S, w1 = w1)
  u2 <- fm_unit_measures(parent, entry$draw220, q, entry$draw220, 0, S, w1 = w1)
  names(u2) <- paste0(names(u2), "_220")
  n1 <- ktrj_new_measures(parent, q, entry$draw, S, map_k)
  n2 <- ktrj_new_measures(parent, q, entry$draw220, S, map_k)
  tr <- ktrj_true_measures(parent, q, entry, U, map_k)
  nm <- c("change_cor", "change_cor_onmap", "freq_pearson", "freq_spearman")
  out <- cbind(u1, u2, as.data.frame(n1[nm]), stats::setNames(as.data.frame(n2[nm]), paste0(nm, "_220")), as.data.frame(tr), stringsAsFactors = FALSE)
  out$start_share <- n1$start_share; out$S_size <- S
  out$obs_change_zero <- n1$obs_change_zero; out$obs_change_zero_220 <- n2$obs_change_zero
  out
}

# ---- 8. Direction and paired differences (N 6.5, 7.5) ------------------------------------------------------------------------------

# The base measure behind a column: `_220` stripped; `_true` mapped to the column without it (cosine_true -> cosine_pred, etc.).
ktrj_base_measure <- function(measure) {
  m <- sub("_220$", "", measure)
  if (grepl("_true$", m)) {
    m <- sub("_true$", "", m)
    m <- switch(m, cosine = "cosine_pred", overlap = "overlap_pred", euclidean = "euclidean_pred", m)
  }
  m
}
# THE one table of directions (used everywhere). rule: higher = a - b; lower = b - a (flip); near1 = |R_b - 1| - |R_a - 1| (flip; r_large);
# near1log = |log ratio_b| - |log ratio_a| (flip; ratio, needs ratio > 0); none = a - b shown as it is (start_share).
KTRJ$direction <- data.frame(
  pattern = c("^(change_cor|change_cor_onmap|cosine_pred|log_score|freq_pearson|freq_spearman|overlap_pred)$",
              "^win_(overlap|cosine|euclidean|wasserstein)$",
              "^(euclidean_pred|wasserstein_pred|angle)$",
              "^ratio$",
              "^start_share$",
              "^fig2d_rho$",
              "^(pearson|spearman|edge_sign_accuracy)_d[012]$",
              "^(sign_acc_01|sign_acc_01_half)$",
              "^(rmse|rmse_rel_zero|edge_rmse_rel_zero)_d[012]$",
              "^r_large_(all|obs|unobs|event)$"),
  rule = c("higher", "higher", "lower", "near1log", "none", "higher", "higher", "higher", "lower", "near1"),
  role = c("analysis 1", "analysis 1", "analysis 1", "analysis 1", "beside", "analysis 1", "analysis 2", "analysis 2", "analysis 2", "analysis 2"),
  stringsAsFactors = FALSE)
ktrj_direction <- function(measure) {
  m <- ktrj_base_measure(measure)
  i <- which(vapply(KTRJ$direction$pattern, function(p) grepl(p, m), NA))
  if (length(i) != 1L) ktrj_defect(paste("no direction for the measure", measure))
  list(rule = KTRJ$direction$rule[i], flip = KTRJ$direction$rule[i] %in% c("lower", "near1", "near1log"))
}
# d(a, b): positive means a is better (N 6.5, 7.5). Vectorised; NA where a value is not finite (ratio: also not > 0).
ktrj_paired_d <- function(measure, a, b) {
  r <- ktrj_direction(measure)$rule
  a <- as.numeric(a); b <- as.numeric(b)
  switch(r,
         higher = , none = a - b,
         lower = b - a,
         near1 = abs(b - 1) - abs(a - 1),
         near1log = { ok <- is.finite(a) & is.finite(b) & a > 0 & b > 0; d <- rep(NA_real_, length(a)); d[ok] <- abs(log(b[ok])) - abs(log(a[ok])); d })
}
# A pair is evaluable at a unit for a measure when both values are finite (ratio: also > 0).
ktrj_pair_evaluable <- function(measure, a, b) is.finite(ktrj_paired_d(measure, a, b))
# The orientation checks (a table of hand-made cases with known answers). `d_fn` is the function under test; a mutated function must fail them.
# Returns the names of the failed cases (character(0): all hold).
ktrj_check_orientation <- function(d_fn = ktrj_paired_d) {
  cases <- list(
    list("change_cor", 0.5, 0.2, 0.3), list("cosine_pred", 0.2, 0.5, -0.3), list("log_score", -3, -4, 1), list("freq_pearson", 0.1, 0.4, -0.3),
    list("freq_spearman", 0.9, 0.1, 0.8), list("overlap_pred", 0.6, 0.5, 0.1), list("change_cor_onmap", 0.5, 0.1, 0.4), list("start_share", 0.9, 0.6, 0.3),
    list("euclidean_pred", 1, 3, 2), list("euclidean_pred", 3, 1, -2), list("wasserstein_pred", 1, 4, 3), list("angle", 10, 40, 30),
    list("angle", 40, 10, -30), list("ratio", exp(0.1), exp(1), 0.9), list("ratio", exp(-1), exp(0.5), -0.5), list("win_cosine", 1, 0, 1),
    list("rmse_d0", 0.2, 0.5, 0.3), list("rmse_rel_zero_d1", 0.9, 0.5, -0.4), list("edge_rmse_rel_zero_d0", 0.5, 0.75, 0.25),
    list("pearson_d1", 0.7, 0.2, 0.5), list("spearman_d2", 0.1, 0.4, -0.3), list("edge_sign_accuracy_d0", 0.8, 0.6, 0.2), list("sign_acc_01", 0.8, 0.6, 0.2),
    list("sign_acc_01_half", 0.5, 0.7, -0.2), list("r_large_all", 0.9, 0.5, 0.4), list("r_large_all", 1.2, 2.0, 0.8), list("r_large_obs", 0.5, 0.9, -0.4),
    list("euclidean_pred_220", 1, 3, 2), list("angle_220", 40, 10, -30), list("cosine_true", 0.5, 0.2, 0.3), list("euclidean_true", 1, 3, 2), list("change_cor_true", 0.1, 0.4, -0.3),
    list("angle_true", 40, 10, -30), list("change_cor_220", 0.5, 0.2, 0.3))
  bad <- character(0)
  for (cs in cases) {
    got <- tryCatch(d_fn(cs[[1L]], cs[[2L]], cs[[3L]]), error = function(e) NA_real_)
    if (!isTRUE(abs(got - cs[[4L]]) < 1e-9)) bad <- c(bad, sprintf("%s(%g, %g)", cs[[1L]], cs[[2L]], cs[[3L]]))
  }
  # a ratio that is not positive is not evaluable
  if (!is.na(d_fn("ratio", 0, 1))) bad <- c(bad, "ratio(0, 1) must be NA")
  if (!is.na(d_fn("change_cor", NA_real_, 1))) bad <- c(bad, "change_cor(NA, 1) must be NA")
  bad
}

# ---- 9. Analysis 2: landscape (N 7) ------------------------------------------------------------------------------------------------

# N 7.2: the own values of a fit at the nodes. `prediction`: data frame karyotype, fitness, (source for alfak). Returns a named logical by karyotype.
ktrj_own_value <- function(prediction, method) {
  if (is.null(prediction)) return(stats::setNames(logical(0), character(0)))
  fin <- is.finite(as.numeric(prediction$fitness))
  src <- if ("source" %in% names(prediction)) as.character(prediction$source) else NULL
  ok <- switch(method,
               karst = fin,
               `alfak-dev` = { if (is.null(src)) ktrj_defect("an alfak-dev prediction without a `source` column"); fin & src %in% c("table", "kriging") },
               `alfak-main` = { if (is.null(src)) ktrj_defect("an alfak-main prediction without a `source` column"); fin & src == "table" },
               ktrj_defect(paste("unknown method", method)))
  stats::setNames(ok, as.character(prediction$karyotype))
}
# N 7.3: the support of a comparison: the nodes of the node table where every member has an own value. `members`: list of (prediction, method) lists.
ktrj_support <- function(nodes, members) {
  s <- nodes$karyotype
  for (m in members) { ov <- ktrj_own_value(m$prediction, m$method); s <- s[s %in% names(ov)[ov]] }
  s
}
# Support share (N 7.3, r1): the support's nodes at distance d over the node table's benchmark nodes with a finite rate at distance d.
ktrj_support_share <- function(nodes, support, distances = 0:2) {
  b <- nodes[nodes$in_benchmark & is.finite(nodes$rate), , drop = FALSE]
  stats::setNames(vapply(distances, function(d) { x <- b[b$distance == d, , drop = FALSE]; if (!nrow(x)) NA_real_ else mean(x$karyotype %in% support) }, 0), paste0("support_share_d", distances))
}
# N 7.3 common table: the karyotypes that are benchmark nodes at the same distance d in the node tables of all the cases given, with count_t0 = the count at
# tp1 and count_t1 = 0. `node_list`: list of node tables (each with karyotype, distance, count_t0, in_benchmark, rate, ...). Truth columns are the first table's.
# The count at tp1 must be the same in every table (a defect otherwise).
ktrj_common_table <- function(node_list) {
  nb <- lapply(node_list, function(n) { n <- n[n$in_benchmark %in% TRUE, , drop = FALSE]; stats::setNames(n$distance, n$karyotype) })
  common <- Reduce(intersect, lapply(nb, names))
  common <- common[vapply(common, function(k) length(unique(vapply(nb, function(z) z[[k]], 0))) == 1L, NA)]
  out <- node_list[[1L]][match(common, node_list[[1L]]$karyotype), , drop = FALSE]
  for (n in node_list[-1L]) {
    c1 <- n$count_t0[match(common, n$karyotype)]
    if (!identical(as.numeric(c1), as.numeric(out$count_t0))) ktrj_defect("the count at tp1 differs between the node tables of the common table")
  }
  out$count_t1 <- 0
  rownames(out) <- NULL; out
}

# [M2] N 7.4: the first part of km_whole_landscape (benchmark nodes with a finite rate; km_reference_weights; the centred truth t and prediction p; a missing
# prediction 0; the pairs one copy apart with their distance, true difference, predicted difference), and the new columns of analysis 2 on them.
# Returns list(per_distance = data frame (distance, n_nodes, rmse, rmse_rel_zero, spearman, pearson, n_pairs, edge_sign_accuracy, n_sign), sign01 = list(...)).
ktrj_landscape_extra <- function(nodes, prediction, rules = km_rules) {
  nodes <- nodes[nodes$in_benchmark, , drop = FALSE]
  nodes <- nodes[is.finite(nodes$rate), , drop = FALSE]
  na_d <- data.frame(distance = rules$distances, n_nodes = 0L, rmse = NA_real_, rmse_rel_zero = NA_real_, spearman = NA_real_, pearson = NA_real_,
                     n_pairs = 0L, edge_sign_accuracy = NA_real_, n_sign = 0L, stringsAsFactors = FALSE)
  na_s <- list(sign_acc_01 = NA_real_, n_sign_01 = 0L, zero_share_01 = NA_real_, sign_acc_01_half = NA_real_)
  if (!nrow(nodes) || !any(nodes$distance == 0L)) return(list(per_distance = na_d, sign01 = na_s))
  weights <- km_reference_weights(nodes)
  if (is.null(prediction)) prediction <- data.frame(karyotype = character(0), fitness = numeric(0), sd = numeric(0))
  m <- match(nodes$karyotype, as.character(prediction$karyotype))
  fitness <- as.numeric(prediction$fitness)[m]
  available <- is.finite(fitness)
  reference_ok <- all(available[weights > 0])
  truth_rel <- nodes$rate - sum(weights * nodes$rate)
  if (reference_ok) { pred_rel <- fitness - sum((weights * fitness)[weights > 0]); pred_rel[!available] <- 0 } else pred_rel <- rep(0, nrow(nodes))
  k <- km_parse_karyotypes(nodes$karyotype)
  index_of <- stats::setNames(seq_len(nrow(nodes)), nodes$karyotype)
  e <- do.call(rbind, lapply(seq_len(ncol(k)), function(chr) {
    moved <- k; moved[, chr] <- moved[, chr] + 1
    child <- index_of[km_format_karyotypes(moved)]
    keep <- which(!is.na(child))
    cbind(from = keep, to = unname(child[keep]))
  }))
  edge_distance <- pmax(nodes$distance[e[, "from"]], nodes$distance[e[, "to"]])
  edge_truth <- truth_rel[e[, "to"]] - truth_rel[e[, "from"]]
  edge_pred <- pred_rel[e[, "to"]] - pred_rel[e[, "from"]]
  per <- do.call(rbind, lapply(rules$distances, function(d) {
    use <- nodes$distance == d; n <- sum(use)
    row <- na_d[na_d$distance == d, , drop = FALSE]; row$n_nodes <- n
    if (n >= rules$min_nodes) {
      t <- truth_rel[use]; p <- pred_rel[use]
      row$rmse <- sqrt(mean((p - t)^2)); rz <- sqrt(mean(t^2))
      row$rmse_rel_zero <- if (rz > 0) row$rmse / rz else NA_real_
      row$spearman <- km_rank_correlation(p, t)
      # Pearson: missing when t is constant; 0 when p is constant and t is not (as km_rank_correlation for Spearman)
      row$pearson <- if (stats::sd(t) == 0) NA_real_ else if (stats::sd(p) == 0) 0 else stats::cor(p, t)
    }
    eu <- edge_distance == d; row$n_pairs <- sum(eu)
    inf <- eu & edge_truth != 0; row$n_sign <- sum(inf)
    if (sum(inf) >= rules$min_edges) row$edge_sign_accuracy <- mean(sign(edge_pred[inf]) == sign(edge_truth[inf]))
    row
  }))
  s01 <- edge_distance %in% c(0L, 1L) & edge_truth != 0
  n01 <- sum(s01)
  sg <- if (n01 >= KTRJ$min_pairs) list(
    sign_acc_01 = mean(sign(edge_pred[s01]) == sign(edge_truth[s01])), n_sign_01 = n01,
    zero_share_01 = mean(edge_pred[s01] == 0),
    sign_acc_01_half = mean(ifelse(edge_pred[s01] == 0, 0.5, as.numeric(sign(edge_pred[s01]) == sign(edge_truth[s01]))))) else
    list(sign_acc_01 = NA_real_, n_sign_01 = n01, zero_share_01 = NA_real_, sign_acc_01_half = NA_real_)
  list(per_distance = per, sign01 = sg)
}

# The measures of one fit on the support of a comparison (N 7.3, 7.4): D1's functions unchanged on the support, plus the new columns. One-row data frame.
#   truth: a truth object (km_check_truth); prediction: the fit's prediction; support: karyotypes; edges: km_edge_truth(truth) taken on the whole truth
ktrj_fit_on_support <- function(truth, prediction, support, edges = km_edge_truth(truth)) {
  km_check_prediction(prediction)
  nodes <- truth$nodes[truth$nodes$karyotype %in% support, , drop = FALSE]
  wl <- km_whole_landscape(nodes, prediction)
  ex <- ktrj_landscape_extra(nodes, prediction)
  ps <- prediction; ps$fitness[!(as.character(ps$karyotype) %in% support)] <- NA_real_
  rl <- km_r_large(edges, km_edge_dp(edges, ps))
  out <- data.frame(dataset_id = truth$dataset_id, n_support = length(support), stringsAsFactors = FALSE)
  for (i in seq_len(nrow(wl))) {
    d <- wl$distance[i]
    for (nm in c("n_nodes", "rmse", "rmse_zero", "rmse_rel_zero", "spearman", "n_edges", "edge_rmse_rel_zero", "edge_sign_accuracy", "prediction_fraction"))
      out[[paste0(nm, "_d", d)]] <- wl[[nm]][i]
    out[[paste0("pearson_d", d)]] <- ex$per_distance$pearson[ex$per_distance$distance == d]
  }
  for (nm in names(ex$sign01)) out[[nm]] <- ex$sign01[[nm]]
  for (i in seq_len(nrow(rl))) { out[[paste0("r_large_", rl$version[i])]] <- rl$value[i]; out[[paste0("n_edges_large_", rl$version[i])]] <- rl$n_edges[i] }
  out$left_out_nonpositive <- wl$left_out_nonpositive[1L]
  out
}

# ---- 10. Cells, statistic, labels, counts, combined table (N 8) ----------------------------------------------------------------------

# Unit value of a pooled or tp5-8 cell (N 8.2 item 1): per data set, the mean of d(a, b) over its points that are evaluable for both members; the number of
# points is kept. `d`: the paired values of the points (NA where a member is not evaluable); `unit`: the data set (or population) of each point.
ktrj_pooled_unit_values <- function(unit, d) {
  ok <- is.finite(d)
  u <- sort(unique(as.character(unit)), method = "radix")
  data.frame(unit = u, value = vapply(u, function(z) { v <- d[ok & as.character(unit) == z]; if (length(v)) mean(v) else NA_real_ }, 0),
             n_points = vapply(u, function(z) sum(ok & as.character(unit) == z), 0L), stringsAsFactors = FALSE)
}
# The statistic of a cell (N 8.2 items 2 to 5): per base landscape the mean of the unit values (km_landscape_means), the median over base landscapes, a 95%
# percentile interval from 10,000 resamples of whole base landscapes (km_boot_median, seed km_seed(key)); fewer than 6 base landscapes: not evaluable.
ktrj_cell_stat <- function(base_id, value, key, n_boot = KTRJ$n_boot, min_base = KTRJ$min_base) {
  lm <- km_landscape_means(base_id, value)
  out <- list(n_units = sum(lm$n_datasets), n_base = nrow(lm), status = "not evaluable", D = NA_real_, D_low = NA_real_, D_high = NA_real_, key = key, seed = km_seed(key))
  if (nrow(lm) < min_base) return(out)
  b <- km_boot_median(lm$base_id, lm$value, key, n_boot, KTRJ$conf)
  out$status <- "ok"; out$D <- b[["median"]]; out$D_low <- b[["ci_low"]]; out$D_high <- b[["ci_high"]]
  out
}
# N 8.4: the label of a cell, in this order: not evaluable, better (lower end > 0), worse (upper end < 0), unclear.
ktrj_label <- function(st) {
  if (!identical(st$status, "ok") || is.na(st$D_low) || is.na(st$D_high)) return("not evaluable")
  if (st$D_low > 0) return("better")
  if (st$D_high < 0) return("worse")
  "unclear"
}
# The log score beside the label (N 8.2, as D1e-F 7.2): on the set E of units evaluable for the first member, the second member and T together,
# D_E = the cell statistic of d(first, second); Gamma = the same of d(T, second); one index matrix for both; D_E / Gamma with its interval where Gamma's
# interval lies above 0; the number of resamples with Gamma* <= 0. `s`: d(first, second), `g`: d(T, second), both on E. No label changes.
ktrj_dg <- function(base, s, g, key, n_boot = KTRJ$n_boot, min_base = KTRJ$min_base) {
  ids <- sort(unique(as.character(base)), method = "radix")
  out <- list(n_base = length(ids), status = "not evaluable", D_E = NA_real_, D_E_low = NA_real_, D_E_high = NA_real_, gamma = NA_real_, gamma_low = NA_real_, gamma_high = NA_real_,
              ratio = NA_real_, ratio_low = NA_real_, ratio_high = NA_real_, n_boot_gamma_nonpos = NA_integer_, headroom = NA)
  if (length(ids) < min_base) return(out)
  bm <- function(v) as.numeric(tapply(v, factor(as.character(base), levels = ids), mean))
  bi <- fm_boot_indices(ids, key, n_boot)
  rowmed <- function(m) if (requireNamespace("matrixStats", quietly = TRUE)) matrixStats::rowMedians(m) else apply(m, 1L, stats::median)
  sb <- bm(s); gb <- bm(g)
  Ds <- rowmed(matrix(sb[bi$idx], nrow = n_boot)); Gs <- rowmed(matrix(gb[bi$idx], nrow = n_boot))
  ci <- fm_interval(Ds); cg <- fm_interval(Gs)
  out$status <- "ok"; out$D_E <- stats::median(sb); out$D_E_low <- ci[1L]; out$D_E_high <- ci[2L]
  out$gamma <- stats::median(gb); out$gamma_low <- cg[1L]; out$gamma_high <- cg[2L]; out$n_boot_gamma_nonpos <- sum(Gs <= 0)
  out$headroom <- isTRUE(out$gamma_low > 0)
  if (out$headroom) { pos <- Gs > 0; out$ratio <- out$D_E / out$gamma; q <- fm_interval((Ds / Gs)[pos]); out$ratio_low <- q[1L]; out$ratio_high <- q[2L] }
  out
}
# N 8.3: complete-case counts of a cell. `u`: data frame, one row per unit (a trajectory point, or a data set), columns unit, base_id, scored (logical),
# truth_valid (logical), ev_first, ev_second (logical: the member is evaluable for the measure). Returns the counts as a one-row data frame.
ktrj_cell_counts <- function(u) {
  tv <- u$scored %in% TRUE & u$truth_valid %in% TRUE
  ef <- u$ev_first %in% TRUE; es <- u$ev_second %in% TRUE
  e <- tv & ef & es
  data.frame(n_planned = nrow(u), n_not_scored = sum(!(u$scored %in% TRUE)), n_truth_valid = sum(tv), n_eval = sum(e),
             n_lost_first = sum(tv & !ef & es), n_lost_second = sum(tv & ef & !es), n_lost_both = sum(tv & !ef & !es),
             n_base = length(unique(as.character(u$base_id[e]))), stringsAsFactors = FALSE)
}
# The same for a pooled or tp5-8 cell, where the unit is a data set: `n_eval` = the data sets with at least one trajectory point evaluable for both members;
# point counts beside (N 8.3, r1). `pts`: one row per trajectory point: unit, base_id, scored, truth_valid, ev_first, ev_second.
ktrj_cell_counts_pooled <- function(pts) {
  p <- ktrj_cell_counts(pts)
  tv <- pts$scored %in% TRUE & pts$truth_valid %in% TRUE
  ev <- tv & pts$ev_first %in% TRUE & pts$ev_second %in% TRUE
  units <- unique(as.character(pts$unit))
  ds_eval <- units[vapply(units, function(z) any(ev[as.character(pts$unit) == z]), NA)]
  # (fix round, audit 2.6 finding 6) n_lost_* count DATA SETS, as n_planned and n_eval do. A data set with a truth-valid point that is not evaluated is lost
  # to the first member when only the second member evaluates a truth-valid point of it, to the second when only the first does, and to both otherwise (neither
  # does, or each does but never at the same point); n_eval + the three = n_truth_valid. The point counts stay in n_points_*.
  ds_tv <- units[vapply(units, function(z) any(tv[as.character(pts$unit) == z]), NA)]
  ds_lost <- setdiff(ds_tv, ds_eval)
  any_ev <- function(z, col) any(tv[as.character(pts$unit) == z] & pts[[col]][as.character(pts$unit) == z] %in% TRUE)
  f_ok <- vapply(ds_lost, any_ev, NA, col = "ev_first"); s_ok <- vapply(ds_lost, any_ev, NA, col = "ev_second")
  data.frame(n_planned = length(units), n_not_scored = sum(vapply(units, function(z) !any(pts$scored[as.character(pts$unit) == z] %in% TRUE), NA)),
             n_truth_valid = length(ds_tv), n_eval = length(ds_eval),
             n_lost_first = sum(!f_ok & s_ok), n_lost_second = sum(f_ok & !s_ok), n_lost_both = sum(f_ok == s_ok),
             n_base = length(unique(as.character(pts$base_id[as.character(pts$unit) %in% ds_eval]))),
             n_points_planned = p$n_planned, n_points_eval = p$n_eval, n_points_lost_first = p$n_lost_first, n_points_lost_second = p$n_lost_second,
             n_points_lost_both = p$n_lost_both, n_points_not_scored = p$n_not_scored, stringsAsFactors = FALSE)
}

# One row of trj_cells.tsv (N 8.1, 11.2) from the key fields, the statistic, the counts and the measure: the cell key columns, `role`, `confounded`, `direction`, `flip`,
# the counts of N 8.3, D with its interval, the label, the bootstrap key and its seed, the rule version.
#   keys: a list with analysis, family, pair, case, arm, type, rate_set, points, generator, support (NULL or NA for analysis 1), role, confounded
ktrj_cell_row <- function(keys, measure, st, counts) {
  dr <- ktrj_direction(measure)
  key <- ktrj_boot_key(keys$analysis, keys$pair, keys$case, keys$arm, keys$type, keys$rate_set, keys$points %||% "-", keys$generator %||% "all", if (is.null(keys$support) || is.na(keys$support)) "-" else keys$support, measure)
  if (!identical(st$key, key)) ktrj_defect("the statistic of a cell was made with another bootstrap key than its cell key")
  cbind(data.frame(analysis = keys$analysis, family = keys$family, pair = keys$pair, case = keys$case, arm = keys$arm, type = keys$type, rate_set = keys$rate_set, points = keys$points %||% NA_character_,
                   generator = keys$generator %||% NA_character_, support = if (is.null(keys$support)) NA_character_ else keys$support, measure = measure, role = keys$role, confounded = isTRUE(keys$confounded),
                   direction = dr$rule, flip = dr$flip, stringsAsFactors = FALSE),
        counts, data.frame(n_units = st$n_units, status = st$status, D = st$D, D_low = st$D_low, D_high = st$D_high, label = ktrj_label(st), key = st$key, seed = st$seed, rule_version = KTRJ$rule_version, stringsAsFactors = FALSE))
}
# N 8.5: the summary of the three primary labels of one analysis.
ktrj_summary3 <- function(labels) {
  b <- sum(labels == "better"); w <- sum(labels == "worse"); u <- sum(labels == "unclear")
  if (b > 0 && w > 0) "mixed" else if (b > 0) "better" else if (w > 0) "worse" else if (u > 0) "unclear" else "not evaluable"
}
# `agree` of the two summaries (analysis 1, analysis 2).
ktrj_agree <- function(s1, s2) {
  if (identical(s1, "better") && identical(s2, "better")) "both better"
  else if (identical(s1, "worse") && identical(s2, "worse")) "both worse"
  else if ((identical(s1, "better") && identical(s2, "worse")) || (identical(s1, "worse") && identical(s2, "better"))) "opposite"
  else "other"
}
# The combined table (N 8.5) from the cells table. `cells`: columns analysis, pair, case, arm, type, rate_set, points, generator, support, measure, label, D, D_low,
# D_high, and optionally label_onmap, d_start_share, support_share_d0, support_share_d1. One row per type x rate_set x case x build (dev, main) for the arm;
# main reading: points = "pooled", generator = "all"; analysis 2 on the support of the build. A cell that is missing counts as `not evaluable`.
ktrj_combined <- function(cells, arm = "default") {
  builds <- c(dev = "M-dev", main = "M-main")
  cells <- cells[cells$arm == arm, , drop = FALSE]
  keys <- unique(cells[cells$pair %in% builds, c("type", "rate_set", "case")])
  rows <- list()
  for (i in seq_len(nrow(keys))) for (b in names(builds)) {
    k <- keys[i, ]
    sel <- cells$pair == builds[[b]] & cells$type == k$type & cells$rate_set == k$rate_set & cells$case == k$case
    get <- function(analysis, measure) {
      x <- cells[which(sel & cells$analysis == analysis & cells$measure == measure & (if (analysis == 1L) cells$points == "pooled" & cells$generator == "all" else cells$support == b)), , drop = FALSE]
      if (nrow(x) > 1L) ktrj_defect("a cell of the combined table is not unique")
      if (!nrow(x)) data.frame(label = "not evaluable", D = NA_real_, D_low = NA_real_, D_high = NA_real_, stringsAsFactors = FALSE) else x[1L, , drop = FALSE]
    }
    r <- list(arm = arm, type = k$type, rate_set = k$rate_set, case = k$case, build = b)
    labs <- list(character(0), character(0))
    for (an in 1:2) for (m in if (an == 1L) KTRJ$primary1 else KTRJ$primary2) {
      x <- get(an, m)
      r[[paste0("label_", m)]] <- x$label; r[[paste0("D_", m)]] <- x$D; r[[paste0("low_", m)]] <- x$D_low; r[[paste0("high_", m)]] <- x$D_high
      labs[[an]] <- c(labs[[an]], x$label)
    }
    xc <- get(1L, "change_cor")
    r$label_onmap_change_cor <- if ("label_onmap" %in% names(xc)) xc$label_onmap else NA_character_
    r$d_start_share_change_cor <- if ("d_start_share" %in% names(xc)) xc$d_start_share else NA_real_
    xs <- get(2L, KTRJ$primary2[1L])
    r$support_share_d0 <- if ("support_share_d0" %in% names(xs)) xs$support_share_d0 else NA_real_
    r$support_share_d1 <- if ("support_share_d1" %in% names(xs)) xs$support_share_d1 else NA_real_
    r$summary_1 <- ktrj_summary3(labs[[1L]]); r$summary_2 <- ktrj_summary3(labs[[2L]]); r$agree <- ktrj_agree(r$summary_1, r$summary_2)
    rows[[length(rows) + 1L]] <- as.data.frame(r, stringsAsFactors = FALSE)
  }
  if (!length(rows)) return(NULL)
  out <- do.call(rbind, rows); rownames(out) <- NULL; out
}
# Below the combined table: per build and case, the number of rows of each `agree` value.
ktrj_agree_counts <- function(comb) {
  if (is.null(comb) || !nrow(comb)) return(data.frame(build = character(0), case = character(0), agree = character(0), n = integer(0)))
  a <- as.data.frame(table(build = comb$build, case = comb$case, agree = comb$agree), stringsAsFactors = FALSE)
  names(a)[names(a) == "Freq"] <- "n"; a[a$n > 0L, , drop = FALSE]
}

# ---- 11. Samples and task tables (N 9.1, 11.3) --------------------------------------------------------------------------------------

# The order of a population in a sample cell (N 9.1): radix order of the hex string of sha256("karst_next|trj|repro|<population_id>").
ktrj_sample_hash <- function(population_id) vapply(population_id, function(d) digest::digest(enc2utf8(ktrj_sample_key(d)), algo = "sha256", serialize = FALSE), "", USE.NAMES = FALSE)
# The R sample (the first eligible population of each cell: `set` x rate id) and the pilot (the R sample and, in each cell, the first other population
# of the order, whatever its eligibility). `pops`: population_id, set, rate_id; `eligible`: population ids that are eligible (NULL: all, PROVISIONAL).
# Returns list(r = ids, pilot = ids, cells = data frame of the cells with n, n_eligible, in_r, in_pilot, short).
ktrj_samples <- function(pops, eligible = NULL) {
  pops <- pops[!duplicated(pops$population_id), , drop = FALSE]
  pops$hash <- ktrj_sample_hash(pops$population_id)
  pops$cell <- paste(pops$set, pops$rate_id, sep = "|")
  r <- character(0); pil <- character(0); info <- list()
  for (cl in sort(unique(pops$cell), method = "radix")) {
    x <- pops[pops$cell == cl, , drop = FALSE]; x <- x[order(x$hash, method = "radix"), , drop = FALSE]
    el <- if (is.null(eligible)) rep(TRUE, nrow(x)) else x$population_id %in% eligible
    first_e <- if (any(el)) x$population_id[which(el)[1L]] else NA_character_
    rr <- if (is.na(first_e)) character(0) else first_e
    other <- setdiff(x$population_id, rr)
    pp <- c(rr, if (length(other)) other[1L] else character(0))
    r <- c(r, rr); pil <- c(pil, pp)
    info[[length(info) + 1L]] <- data.frame(cell = cl, n = nrow(x), n_eligible = sum(el), in_r = length(rr), in_pilot = length(pp), short = length(pp) < 2L, stringsAsFactors = FALSE)
  }
  list(r = r, pilot = pil, cells = do.call(rbind, info))
}

# One row per population from the data-set rows of the three designs (N 2.1): population_id, dsA, dsB, ds8 and the id fields of dsB. Stops if a population
# lacks one of the three or has more than one.
ktrj_population_table <- function(ds) {
  d <- ds[ds$design_id %in% KTRJ$designs, , drop = FALSE]
  by <- function(design) { x <- d[d$design_id == design, , drop = FALSE]; if (anyDuplicated(x$population_id)) ktrj_defect(paste("a population has two", design, "data sets")); x }
  a <- by(KTRJ$designs[["A"]]); b <- by(KTRJ$designs[["B"]]); e <- by(KTRJ$designs[["8"]])
  ids <- sort(unique(d$population_id), method = "radix")
  for (x in list(a, b, e)) if (!setequal(x$population_id, ids)) ktrj_defect("a population lacks a data set of one of the three designs")
  out <- b[match(ids, b$population_id), c(KR2$id_fields, "n_tp", "beta_own"), drop = FALSE]
  out$ds_t2 <- a$dataset_id[match(ids, a$population_id)]; out$ds_s4 <- b$dataset_id[match(ids, b$population_id)]; out$ds_s8 <- e$dataset_id[match(ids, e$population_id)]
  rownames(out) <- NULL; out
}

# Data-set rows of one design with the TRJ columns' source (ds_t2, ds_s4, ds_s8) joined from the population table.
.ktrj_ds_rows <- function(ds, pops, design) {
  x <- ds[ds$design_id == design, , drop = FALSE]
  m <- match(x$population_id, pops$population_id)
  x$ds_t2 <- pops$ds_t2[m]; x$ds_s4 <- pops$ds_s4[m]; x$ds_s8 <- pops$ds_s8[m]
  x
}
# A block of rows (kn_run2_rows) with the TRJ columns.
.ktrj_block <- function(dsx, kind, method, arm, variant, fit_variant = "default", trj_case, item = "main", cols = NA_character_, series = NA_character_,
                        node_case = NA_character_, fit_root = NA_character_, horizons = NA_character_, r_ids = character(0), pilot_ids = character(0), seed_variant = NULL) {
  if (!nrow(dsx)) return(NULL)
  x <- kn_run2_rows(dsx, kind, KTRJ$purpose, method, arm, variant, fit_variant = fit_variant)
  if (kind == "fit" && !is.null(seed_variant)) x$seed_key <- kn_run2_fit_seed_key(x$dataset_id, method, seed_variant)
  x$trj_case <- trj_case; x$item <- item
  x$ds_t2 <- dsx$ds_t2; x$ds_s4 <- dsx$ds_s4; x$ds_s8 <- dsx$ds_s8
  x$cols <- cols; x$series <- series; x$node_case <- node_case; x$fit_root <- fit_root; x$horizons <- horizons
  x$r_sample <- x$population_id %in% r_ids; x$pilot <- x$population_id %in% pilot_ids
  x
}
.ktrj_hz <- function(h) paste(h, collapse = ";")

# The task tables (N 11.3), pure on data frames. `ds`: the development rows of the data-set table with `beta_own` joined (kn_run2_join_rates);
# `r_ids`, `pilot_ids`: population ids of the item R sample and the pilot. Returns list(truth, fit, forecast, targets, units, pops).
ktrj_task_tables <- function(ds, r_ids = character(0), pilot_ids = character(0)) {
  if (!all(ds$split == "development")) ktrj_defect("a data-set row is not development")
  pops <- ktrj_population_table(ds)
  dA <- .ktrj_ds_rows(ds, pops, KTRJ$designs[["A"]]); dB <- .ktrj_ds_rows(ds, pops, KTRJ$designs[["B"]])
  mainB <- dB[dB$rate_id %in% KTRJ$main_levels, , drop = FALSE]; mainA <- dA[dA$rate_id %in% KTRJ$main_levels, , drop = FALSE]
  hz <- function(case) .ktrj_hz(KTRJ$cases[[case]]$horizons); cl <- function(case) paste(KTRJ$cases[[case]]$cols, collapse = ",")
  fits <- list(); fcs <- list()
  addf <- function(...) fits[[length(fits) + 1L]] <<- .ktrj_block(..., kind = "fit", r_ids = r_ids, pilot_ids = pilot_ids)
  addc <- function(...) fcs[[length(fcs) + 1L]] <<- .ktrj_block(..., kind = "forecast", r_ids = r_ids, pilot_ids = pilot_ids)
  for (arm in c("default", "oracle")) {
    b <- if (arm == "default") dB else mainB; a <- if (arm == "default") dA else mainA
    for (m in KR2$fit_methods) {
      addf(b, method = m, arm = arm, variant = "TRJ-C", trj_case = "C", cols = "1,4", series = NA_character_, node_case = "C")
      addf(b, method = m, arm = arm, variant = "TRJ-B-default", trj_case = "B", cols = cl("B"), series = "anchored", node_case = "B", seed_variant = "default")
    }
    for (v in c("pairwise", "state_space"))
      addf(b, method = "karst", arm = arm, variant = paste0("TRJ-B-", v), trj_case = "B", cols = cl("B"), series = v, node_case = "B")
    for (m in KR2$fit_methods) {
      addc(a, method = m, arm = arm, variant = "TRJ-A", fit_variant = "default", trj_case = "A", fit_root = "E", horizons = hz("A"))
      addc(b, method = m, arm = arm, variant = "TRJ-B", fit_variant = "default", trj_case = "B", fit_root = "E", horizons = hz("B"))
      addc(b, method = m, arm = arm, variant = "TRJ-C", fit_variant = "TRJ-C", trj_case = "C", fit_root = "TRJ", horizons = hz("C"))
    }
    for (v in c("pairwise", "state_space"))
      addc(b, method = "karst", arm = arm, variant = paste0("TRJ-B-", v), fit_variant = paste0("TRJ-B-", v), trj_case = "B", fit_root = "TRJ", horizons = hz("B"))
    addc(a, method = "ref_neutral", arm = arm, variant = "TRJ-A", trj_case = "A", horizons = hz("A"))
    addc(b, method = "ref_neutral", arm = arm, variant = "TRJ-BC", trj_case = "BC", horizons = hz("B"))
  }
  addc(dA, method = "ref_true_landscape", arm = "default", variant = "TRJ-A", trj_case = "A", horizons = hz("A"))     # filed "both" (kn_run2_arm_key)
  addc(dB, method = "ref_true_landscape", arm = "default", variant = "TRJ-BC", trj_case = "BC", horizons = hz("B"))
  # item R (N 9.1, 9.2): TRJ-A-default fits (karst on dsA) and TRJ-A-repro forecasts (five methods at 11, 26, 70), default arm, the R sample only
  rA <- dA[dA$population_id %in% r_ids, , drop = FALSE]
  addf(rA, method = "karst", arm = "default", variant = "TRJ-A-default", trj_case = "A", item = "repro", cols = "1,2", node_case = "E", seed_variant = "default")
  for (m in KR2$fit_methods) addc(rA, method = m, arm = "default", variant = "TRJ-A-repro", fit_variant = "default", trj_case = "A", item = "repro", fit_root = "E", horizons = .ktrj_hz(KTRJ$repro_horizons))
  for (m in KR2$references) addc(rA, method = m, arm = "default", variant = "TRJ-A-repro", trj_case = "A", item = "repro", horizons = .ktrj_hz(KTRJ$repro_horizons))
  fit <- .ktrj_finish_tbl(fits); fc <- .ktrj_finish_tbl(fcs)
  # the truth step: one task per population (N 11.3), two TRJ truth objects each (cases B and C)
  tr <- data.frame(task = NA_integer_, row_id = ktrj_truth_row_id(pops$ds_s4), kind = "truth", purpose = KTRJ$purpose, pops[, KR2$id_fields], n_tp = pops$n_tp, method = "truth",
                   arm = "none", variant = "none", beta_own = pops$beta_own, beta_fit = NA_real_, beta_forecast = NA_real_, fit_ids = "", seed_key = "", stringsAsFactors = FALSE)
  tr$dataset_id <- pops$ds_s4; tr$design_id <- KTRJ$designs[["B"]]
  tr$trj_case <- "B,C"; tr$item <- "main"; tr$ds_t2 <- pops$ds_t2; tr$ds_s4 <- pops$ds_s4; tr$ds_s8 <- pops$ds_s8; tr$cols <- NA_character_; tr$series <- NA_character_
  tr$node_case <- "B,C"; tr$fit_root <- NA_character_; tr$horizons <- NA_character_; tr$r_sample <- tr$population_id %in% r_ids; tr$pilot <- tr$population_id %in% pilot_ids
  tr$node_seed_key_B <- ktrj_node_seed_key(pops$ds_t2, pops$ds_s4, "B"); tr$node_seed_key_C <- ktrj_node_seed_key(pops$ds_t2, pops$ds_s4, "C")
  tr <- tr[order(tr$row_id, method = "radix"), , drop = FALSE]; tr$task <- seq_len(nrow(tr)); rownames(tr) <- NULL
  # the target records (N 5.1): beside the true-landscape forecast of dsA and of dsB
  tw <- fc[fc$method == "ref_true_landscape" & fc$item == "main", , drop = FALSE]
  tg <- data.frame(task = seq_len(nrow(tw)), row_id = ktrj_targets_id(tw$dataset_id), kind = "targets", dataset_id = tw$dataset_id, population_id = tw$population_id, rate_id = tw$rate_id,
                   split = tw$split, trj_case = tw$trj_case, written_by = tw$row_id, stringsAsFactors = FALSE)
  tg <- tg[order(tg$trj_case, tg$row_id, method = "radix"), , drop = FALSE]; tg$task <- seq_len(nrow(tg)); rownames(tg) <- NULL
  # the unit step: one task per population (N 11.3)
  un <- data.frame(task = NA_integer_, row_id = ktrj_units_id(pops$population_id), kind = "units", purpose = KTRJ$purpose, pops[, KR2$id_fields], n_tp = pops$n_tp, method = "units",
                   arm = "none", variant = "none", beta_own = pops$beta_own, beta_fit = NA_real_, beta_forecast = NA_real_, fit_ids = "", seed_key = "", stringsAsFactors = FALSE)
  un$ds_t2 <- pops$ds_t2; un$ds_s4 <- pops$ds_s4; un$ds_s8 <- pops$ds_s8; un$r_sample <- un$population_id %in% r_ids; un$pilot <- un$population_id %in% pilot_ids
  un <- un[order(un$row_id, method = "radix"), , drop = FALSE]; un$task <- seq_len(nrow(un)); rownames(un) <- NULL
  out <- list(truth = tr, fit = fit, forecast = fc, targets = tg, units = un, pops = pops)
  ktrj_check_task_tables(out)
  out
}
.ktrj_finish_tbl <- function(rows) {
  x <- kn_run2_finish(Filter(Negate(is.null), rows), order_by = c("method", "variant", "rate_id", "arm"))
  x
}

# The checks of a set of TRJ task tables (also run by the maker): ids, kinds, variants, arms, seeds, fit references, development only.
ktrj_check_task_tables <- function(tt) {
  for (nm in c("truth", "fit", "forecast", "units")) {
    x <- tt[[nm]]
    if (anyDuplicated(x$row_id)) ktrj_defect(paste(nm, "table: duplicate row id", x$row_id[duplicated(x$row_id)][1L]))
    if (!all(kn_run2_id_ok(x$row_id))) ktrj_defect(paste(nm, "table: a row id breaks the id rules"))
    if (!all(x$split == "development")) ktrj_defect(paste(nm, "table: a row is not development"))
    if (!all(x$purpose == KTRJ$purpose)) ktrj_defect(paste(nm, "table: a purpose is not TRJ"))
    if (!all(x$task == seq_len(nrow(x)))) ktrj_defect(paste(nm, "table: task numbers are not 1..n"))
    own <- if (nm == "units") x$population_id else x$dataset_id
    if (!all(startsWith(x$row_id, paste0(own, "__")))) ktrj_defect(paste(nm, "table: a row id does not begin with its own id"))
  }
  f <- tt$fit
  if (!all(f$variant %in% KTRJ$fit_variants)) ktrj_defect("fit table: a variant outside KTRJ$fit_variants")
  if (!all(f$arm == ifelse(f$rate_id == "r1", "both", f$arm)) || !all(f$arm %in% c("default", "oracle", "both"))) ktrj_defect("fit table: an arm is wrong")
  if (any(f$arm == "oracle" & f$rate_id %in% c("r1"))) ktrj_defect("fit table: an r1 row in the oracle arm")
  want_seed <- ifelse(f$variant %in% c(KTRJ$refit_variant, KTRJ$repro_fit_variant), sprintf("fit|%s|%s|default", f$dataset_id, f$method), sprintf("fit|%s|%s|%s", f$dataset_id, f$method, f$variant))
  if (!identical(f$seed_key, want_seed)) ktrj_defect("fit table: a seed key is not the note's (N 10)")
  if (!all(f$row_id == kn_run2_fit_id(f$dataset_id, f$method, f$arm, f$variant))) ktrj_defect("fit table: a row id is not the fit id of its variant")
  c_ <- tt$forecast
  if (!all(c_$variant %in% KTRJ$fc_variants)) ktrj_defect("forecast table: a variant outside KTRJ$fc_variants")
  if (!all(c_$arm == ifelse(c_$rate_id == "r1" | c_$method == "ref_true_landscape", "both", c_$arm))) ktrj_defect("forecast table: an arm is wrong")
  if (any(c_$arm == "oracle" & c_$rate_id == "r1")) ktrj_defect("forecast table: an r1 row in the oracle arm")
  if (!all(c_$seed_key == paste0("E1|forecast_abm|", c_$dataset_id))) ktrj_defect("forecast table: a seed key is not E1|forecast_abm|<base data set id>")
  if (!all(c_$row_id == kn_run2_fc_id(c_$dataset_id, c_$method, c_$arm, c_$variant))) ktrj_defect("forecast table: a row id is not the forecast id of its variant")
  trjfit <- c_$fit_root %in% "TRJ"
  if (!all(c_$fit_ids[trjfit] %in% f$row_id)) ktrj_defect("forecast table: a TRJ fit named by a forecast row is not in the fit table")
  if (any(c_$fit_root %in% "E" & !grepl("__default$", c_$fit_ids))) ktrj_defect("forecast table: a package E fit is not the default fit")
  if (any(c_$fit_root %in% "E" & !startsWith(c_$fit_ids, paste0(c_$dataset_id, "__fit__")))) ktrj_defect("forecast table: a package E fit is of another data set")
  if (any(c_$method %in% KR2$references & nzchar(c_$fit_ids))) ktrj_defect("forecast table: a reference row names a fit")
  if (any(c_$variant == "TRJ-BC" & !(c_$method %in% KR2$references))) ktrj_defect("forecast table: a TRJ-BC row that is not a reference")
  if (anyDuplicated(tt$targets$row_id)) ktrj_defect("target table: duplicate id")
  if (!all(tt$targets$written_by %in% c_$row_id)) ktrj_defect("target table: a target record is not written by a forecast row")
  invisible(TRUE)
}

# N 11.3: expected counts from the number of populations. `n_main`: named integer (lit1..lit4); `n_r1`: the r1 populations.
ktrj_expected_counts <- function(n_main, n_r1) {
  M <- sum(n_main); P <- M + n_r1
  list(populations = P, main_populations = M, r1_populations = n_r1,
       reused_default = 6L * P, reused_oracle = 6L * M, reused_total = 6L * (P + M),
       new_fits_default = 5L * P, new_fits_oracle = 5L * M, new_fits_total = 5L * (P + M),
       new_fits_pairwise_state_space_default = 2L * P, new_fits_trjc_default = 3L * P,
       refits_default = 3L * P, refits_oracle = 3L * M, refits_total = 3L * (P + M),
       truth_tasks = P,
       forecast_default = 15L * P, forecast_oracle = 13L * M, forecast_total = 15L * P + 13L * M,
       forecast_beta_5e5 = 13L * P + 2L * n_r1,
       forecast_beta_level = stats::setNames(15L * n_main, names(n_main)),
       target_records = 2L * P, unit_tasks = P,
       population_arms = 2L * M + n_r1, trajectory_units = 14L * (2L * M + n_r1), unit_rows_planned = 92L * (2L * M + n_r1), fits_scored = 11L * (2L * M + n_r1))
}
# The same counts read off the task tables (the main tables: item "main"; the default arm column holds the rows filed default or both).
ktrj_count_tables <- function(tt) {
  f <- tt$fit[tt$fit$item == "main", , drop = FALSE]; c_ <- tt$forecast[tt$forecast$item == "main", , drop = FALSE]
  dflt <- function(x) x$arm %in% c("default", "both"); orc <- function(x) x$arm == "oracle"
  lvl <- KR2$main_levels
  list(new_fits_default = sum(dflt(f) & f$variant %in% KTRJ$new_fit_variants), new_fits_oracle = sum(orc(f) & f$variant %in% KTRJ$new_fit_variants),
       refits_default = sum(dflt(f) & f$variant == KTRJ$refit_variant), refits_oracle = sum(orc(f) & f$variant == KTRJ$refit_variant),
       truth_tasks = nrow(tt$truth), forecast_default = sum(dflt(c_)), forecast_oracle = sum(orc(c_)), forecast_total = nrow(c_),
       forecast_beta_5e5 = sum(abs(c_$beta_forecast - KR2$beta_default) < 1e-15),
       forecast_beta_level = stats::setNames(vapply(lvl, function(l) sum(c_$rate_id == l & abs(c_$beta_forecast - KR2$beta_levels[[l]]) < 1e-15 & abs(c_$beta_forecast - KR2$beta_default) > 1e-15), 0L), lvl),
       target_records = nrow(tt$targets), unit_tasks = nrow(tt$units))
}
# Compare the counts read off the tables with the formulas (and the note's literal numbers where the design is the full one). Returns a data frame
# item, expected, actual, ok.
ktrj_check_counts <- function(tt, n_main, n_r1) {
  ex <- ktrj_expected_counts(n_main, n_r1); ac <- ktrj_count_tables(tt)
  items <- c("new_fits_default", "new_fits_oracle", "refits_default", "refits_oracle", "truth_tasks", "forecast_default", "forecast_oracle", "forecast_total", "forecast_beta_5e5",
             "target_records", "unit_tasks")
  rows <- lapply(items, function(i) data.frame(item = i, expected = ex[[i]], actual = ac[[i]], ok = identical(as.integer(ex[[i]]), as.integer(ac[[i]])), stringsAsFactors = FALSE))
  for (l in names(n_main)) rows[[length(rows) + 1L]] <- data.frame(item = paste0("forecast_beta_", l), expected = ex$forecast_beta_level[[l]], actual = ac$forecast_beta_level[[l]],
                                                                  ok = ex$forecast_beta_level[[l]] == ac$forecast_beta_level[[l]], stringsAsFactors = FALSE)
  do.call(rbind, rows)
}
# The literal numbers of N 11.3 for the full design (1,600 populations): used by the maker when the design is the full one.
KTRJ$literal_full <- c(new_fits_default = 8000L, new_fits_oracle = 6100L, refits_default = 4800L, refits_oracle = 3660L, truth_tasks = 1600L,
                       forecast_default = 24000L, forecast_oracle = 15860L, forecast_total = 39860L, forecast_beta_5e5 = 21560L,
                       target_records = 3200L, unit_tasks = 1600L)

# ---- 12. Writers (N 11.2) ----------------------------------------------------------------------------------------------------------------

# Numbers are written with 12 significant digits; NA as "NA"; strings without tab or newline.
ktrj_fmt <- function(x, digits = KTRJ$numeric_digits) {
  for (cn in names(x)) {
    v <- x[[cn]]
    if (is.double(v)) x[[cn]] <- ifelse(is.na(v), "NA", ifelse(is.finite(v), formatC(v, digits = digits, format = "g"), as.character(v)))
    else if (is.character(v)) { v[is.na(v)] <- "NA"; x[[cn]] <- gsub("[\t\r\n]+", " ", v) }
  }
  x
}
ktrj_write_tsv <- function(x, file, gz = FALSE) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(file, ".tmp", Sys.getpid())
  con <- if (gz) gzfile(tmp, "w") else file(tmp, "w")
  utils::write.table(ktrj_fmt(x), con, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  close(con)
  if (!file.rename(tmp, file)) stop("could not write ", file, call. = FALSE)
  invisible(file)
}
# The mirrored summaries hold no population id, data set id, split or record id (N 11.2), by column name and by value against the ids given.
ktrj_check_mirror <- function(tables, ids = character(0)) {
  bad <- character(0)
  for (nm in names(tables)) {
    x <- tables[[nm]]
    if (any(c("dataset_id", "population_id", "split", "forecast_id", "fit_id", "record_id") %in% names(x))) bad <- c(bad, paste0(nm, ": a column that must not be mirrored"))
    if (length(ids)) for (cn in names(x)) if (is.character(x[[cn]]) && any(x[[cn]] %in% ids)) bad <- c(bad, paste0(nm, ": column ", cn, " holds an id"))
  }
  if (length(bad)) ktrj_defect(paste(bad, collapse = "; "))
  invisible(TRUE)
}
# Recomputation (N 11.2): two tables are equal when every estimate and interval end agrees within 1e-9 * max(1, |value|) and every label, flag and count is identical.
ktrj_compare_tables <- function(a, b, tol = KTRJ$tol_recompute) {
  if (!identical(names(a), names(b)) || nrow(a) != nrow(b)) return(list(equal = FALSE, n_bad = NA_integer_))
  nbad <- 0L
  for (cn in names(a)) {
    u <- as.character(a[[cn]]); v <- as.character(b[[cn]])
    nu <- suppressWarnings(as.numeric(u)); nv <- suppressWarnings(as.numeric(v))
    isn <- !is.na(nu) & !is.na(nv)
    nbad <- nbad + sum(isn & abs(nu - nv) > tol * pmax(1, abs(nu))) + sum(!isn & !((is.na(u) & is.na(v)) | (!is.na(u) & !is.na(v) & u == v)))
  }
  list(equal = nbad == 0L, n_bad = nbad)
}
