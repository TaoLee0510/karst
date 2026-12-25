# kn_pilot_lib.R -- the pilot's reports and rules as functions (package C5b follow-up; DESIGN.md 8.2, 8.3, 10, 11).
# Truth only: no fit, no real data. The span check reads the pooled Salehi summary (cards/salehi_timepoint_summary.tsv) as
# RULES.md 6.9 allows (the 10% and 90% quantiles of each column over all rows); the tests use a synthetic file.
# Needs R/kn_tables_lib.R (KT, kt_end_day, kt_pilot_spec, kn_seed). Rules are applied by code; no judgment enters.

# Side line (design/RATE_PILOT_AMENDMENT_1.md): the 42 rows with generator abm_alfak at rate lit4 are not part of the main report. The one rule,
# used by both reports, applied to table rows, to loaded populations and to file names before a file is read.
KN_SIDE_LINE <- list(generator = "abm_alfak", rate_id = "lit4")
KN_SIDE_FILE_RE <- "^abm_alfak__.*__lit4[.]rds"   # <population_id>.rds and its .run.tsv / .run.tsv.started records
kn_is_side_line <- function(generator, rate_id) generator == KN_SIDE_LINE$generator & rate_id == KN_SIDE_LINE$rate_id
kn_is_side_file <- function(path) grepl(KN_SIDE_FILE_RE, basename(path))
kn_main_line_pops <- function(pops) Filter(function(p) !kn_is_side_line(p$row$generator, p$row$rate_id), pops)

# ---- merged mode (design/RATE_PILOT_AMENDMENT_2.md): the 42 ABM-alfak lit4 rows are the fast simulator's results from a second input root ----
# The table is read the way R/kn_population_task.R reads it (population_id as text), so that the md5 of a table row is the one a run record holds (cmp:row_md5).
kn_row_md5 <- function(tab_row) digest::digest(paste(unlist(tab_row), collapse = "|"), algo = "md5", serialize = FALSE)
# files: the result files found for the side line (.rds). tbl: the side-line rows of the table. Problems are returned as text; none = the side line is complete and unique.
kn_side_check_ids <- function(files, tbl) {
  ids <- sub("[.]rds$", "", basename(files)); pr <- character(0)
  if (anyDuplicated(ids)) pr <- c(pr, paste("duplicate result for", paste(unique(ids[duplicated(ids)]), collapse = ", ")))
  if (length(x <- setdiff(ids, tbl$population_id))) pr <- c(pr, paste("not a row of the table:", paste(x, collapse = ", ")))
  if (length(x <- setdiff(tbl$population_id, ids))) pr <- c(pr, sprintf("%d row(s) of the table have no result: %s", length(x), paste(utils::head(x, 5L), collapse = ", ")))
  pr
}
# The run record of every file (<file>.run.tsv, written when the task completed): the patch hash, the seed and the row of the table, as the simulator task wrote them.
kn_side_check_records <- function(files, tbl, patch_sha256, patch_item = "patch_sha256") {
  pr <- character(0)
  for (f in files) {
    id <- sub("[.]rds$", "", basename(f)); i <- match(id, tbl$population_id); if (is.na(i)) next
    rf <- paste0(f, ".run.tsv")
    if (!file.exists(rf)) { pr <- c(pr, paste(id, ": no completed run record")); next }
    rec <- utils::read.delim(rf, stringsAsFactors = FALSE); g <- function(item) if (item %in% rec$item) rec$value[rec$item == item][1L] else NA_character_
    if (!identical(g(patch_item), patch_sha256)) pr <- c(pr, sprintf("%s: the record's %s is %s, not the patch hash given", id, patch_item, g(patch_item)))
    if (!identical(g("seed"), as.character(tbl$pop_seed[i]))) pr <- c(pr, sprintf("%s: the record's seed is %s, the table's %s", id, g("seed"), tbl$pop_seed[i]))
    if (!identical(g("cmp:row_md5"), kn_row_md5(tbl[i, ]))) pr <- c(pr, sprintf("%s: the record's row hash differs from the table row's", id))
    if (!identical(g("task_id"), id)) pr <- c(pr, sprintf("%s: the record belongs to %s", id, g("task_id")))
  }
  pr
}
# The loaded populations: their own row (settings of the run: generator, condition, seeds, rate, beta, end day, record-day set) must equal the table's.
kn_side_check_rows <- function(pops, tbl) {
  pr <- character(0)
  for (p in pops) {
    i <- match(p$row$population_id, tbl$population_id); if (is.na(i)) { pr <- c(pr, paste(p$row$population_id, ": not a row of the table")); next }
    cols <- intersect(names(tbl), names(p$row)); bad <- cols[!vapply(cols, function(cn) identical(as.character(p$row[[cn]][1L]), as.character(tbl[[cn]][i])), TRUE)]
    if (length(bad)) pr <- c(pr, sprintf("%s: the stored row differs from the table in %s", p$row$population_id, paste(bad, collapse = ", ")))
  }
  pr
}

# A report writes into a new folder only (SL3 m6): a second run into the same folder would leave the tables of the first beside the new ones. The one tolerated file is
# STOPPED_missing_alfak.tsv of a main report that stopped before it wrote anything else.
kn_require_fresh_out <- function(out, tolerated = "STOPPED_missing_alfak.tsv") {
  have <- if (dir.exists(out)) setdiff(list.files(out, all.files = TRUE, no.. = TRUE), tolerated) else character(0)
  if (length(have)) stop("the output folder is not empty (", out, "): use a new folder; a second run must not leave the tables of the first beside its own", call. = FALSE)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  invisible(out)
}
# skip: "none" (default, every result), "side" (leave out the side-line files before they are read: the main report) or "only_side" (read only them)
kn_result_files <- function(dir, skip = c("none", "side", "only_side")) {
  skip <- match.arg(skip)
  fs <- list.files(dir, pattern = "[.]rds$", recursive = TRUE, full.names = TRUE)
  if (skip == "side") fs <- fs[!kn_is_side_file(fs)] else if (skip == "only_side") fs <- fs[kn_is_side_file(fs)]
  if (!length(fs)) stop("no results in ", dir, call. = FALSE)
  fs
}
kn_read_pop <- function(f) { x <- readRDS(f); x$snapshots <- NULL; x$passage_snapshots <- NULL; x$file <- f; x$file_mb <- file.size(f) / 2^20; x }   # one population: row, timeline, first_invalid_day, record_days, seconds, ... (snapshots dropped)
kn_load_pops_serial <- function(dir, skip = c("none", "side", "only_side")) lapply(kn_result_files(dir, match.arg(skip)), kn_read_pop)   # the reading of earlier versions, in one process (reference for the tests)

# Reading every result file in its own forked process (SL3 B1): reading a big result in one long R process gets slower with every file (the string table of the karyotype labels
# keeps growing), a fresh child per file frees it. Workers at a time: options(kn.report.cores) (the reports' --cores), else KN_REPORT_CORES, else SLURM_CPUS_PER_TASK, else 1
# (one worker still forks one child per file). The results are returned in the order of the files, so the output is the same as the serial reading. A child that fails or is
# killed gives no value: the whole read stops, naming the files; a missing value is never taken for a missing population. Every random draw in the functions run here is seeded
# from its own key, so the order of the workers does not matter.
kn_report_cores <- function() {
  n <- getOption("kn.report.cores")
  if (is.null(n)) { v <- c(Sys.getenv("KN_REPORT_CORES"), Sys.getenv("SLURM_CPUS_PER_TASK")); v <- v[nzchar(v)]; n <- if (length(v)) v[1L] else "1" }
  n <- suppressWarnings(as.integer(n))
  if (is.na(n) || n < 1L) stop("the number of workers must be a positive integer", call. = FALSE)
  n
}
kn_by_file <- function(fs, fun, cores = kn_report_cores()) {
  wrap <- function(f) list(ok = TRUE, value = fun(f))
  r <- if (cores > 1L) parallel::mclapply(fs, wrap, mc.cores = cores, mc.preschedule = FALSE, mc.set.seed = FALSE)
       else lapply(fs, function(f) { j <- parallel::mcparallel(wrap(f), mc.set.seed = FALSE, silent = TRUE); z <- parallel::mccollect(j, wait = TRUE)[[1L]]; if (is.null(z)) NULL else z })
  bad <- !vapply(r, function(z) is.list(z) && isTRUE(z$ok), TRUE)
  if (length(r) != length(fs) || any(bad)) {
    why <- vapply(which(bad), function(i) if (inherits(r[[i]], "try-error")) sub("\\s+$", "", as.character(r[[i]])) else "no result (the worker was killed or failed)", "")
    stop("a file could not be read, the report is stopped (never counted as a missing population): ", paste(sprintf("%s [%s]", basename(fs[bad]), why), collapse = "; "), call. = FALSE)
  }
  lapply(r, `[[`, "value")
}
kn_load_pops <- function(dir, skip = c("none", "side", "only_side")) kn_by_file(kn_result_files(dir, match.arg(skip)), kn_read_pop)

# ---- DESIGN 11: the runaway rule ----------------------------------------------------------------------------
# candidates: possible days T; I: the three intervals. A pilot cell = condition x generator x rate. Part 1 (validity): at most
# floor(10% of n) populations of a cell are truth-invalid by END(T). Part 2 (speed): in every cell at r1 without a driver layer
# the median speed ratio s is <= 2 at day T and at day T + I_2 (both must be record days; nothing is interpolated).
kn_runaway <- function(pops, candidates, I, conditions, s_max = 2, rate_id = "r1") {   # rate_id: the rate at which Part 2 is judged (r1, or lit1..lit4 in the rate pilot)
  cell <- vapply(pops, function(p) paste(p$row$condition_id, p$row$generator, p$row$rate_id, sep = "|"), "")
  kind <- conditions$kind[match(vapply(pops, function(p) p$row$condition_id, ""), conditions$condition_id)]
  so <- conditions$sealed_only[match(vapply(pops, function(p) p$row$condition_id, ""), conditions$condition_id)]
  rows <- list()
  for (T in candidates) {
    end <- kt_end_day(T, I)
    ran <- vapply(pops, function(p) max(p$record_days), 1)
    if (any(ran < end)) stop(sprintf("the pilot did not run to END(%g) = %g for %d populations: run the second pilot (pilot_populations_ext) first", T, end, sum(ran < end)), call. = FALSE)
    for (cl in unique(cell)) {
      idx <- which(cell == cl); n <- length(idx)
      inv <- sum(vapply(pops[idx], function(p) !is.na(p$first_invalid_day) && p$first_invalid_day <= end, TRUE))
      rows[[length(rows) + 1L]] <- data.frame(day = T, part = 1L, cell = cl, n = n, value = inv, limit = floor(0.1 * n), pass = inv <= floor(0.1 * n),
                                              sealed_only = so[idx[1L]], stringsAsFactors = FALSE)
      if (grepl(paste0("\\|", rate_id, "$"), cl) && kind[idx[1L]] != "driver") {
        s_at <- function(d) { v <- vapply(pops[idx], function(p) { w <- p$timeline$speed_ratio[p$timeline$day == d]; if (!length(w)) NA_real_ else w }, 1)
                              # a day that is not a record day of any population of the cell: nothing is interpolated (stop). A record day on which every
                              # population is extinct (no snapshot, no timeline row, or NA) has no median: Part 2 is not met (pass = FALSE), no crash (version after C6 R2, M1)
                              if (!any(vapply(pops[idx], function(p) d %in% p$record_days, TRUE)))
                                stop(sprintf("day %g is not a record day of the pilot (cell %s): nothing is interpolated", d, cl), call. = FALSE)
                              if (all(is.na(v))) NA_real_ else stats::median(v, na.rm = TRUE) }
        s1 <- s_at(T); s2 <- s_at(T + I[2])
        rows[[length(rows) + 1L]] <- data.frame(day = T, part = 2L, cell = cl, n = n, value = if (all(is.na(c(s1, s2)))) NA_real_ else max(s1, s2, na.rm = TRUE), limit = s_max,
                                                pass = isTRUE(s1 <= s_max) && isTRUE(s2 <= s_max), sealed_only = so[idx[1L]], s_at_T = s1, s_at_T_I2 = s2, stringsAsFactors = FALSE)
      }
    }
  }
  d <- do.call(rbind, lapply(rows, function(z) { if (is.null(z$s_at_T)) { z$s_at_T <- NA_real_; z$s_at_T_I2 <- NA_real_ }; z }))
  d$s_at_T[d$sealed_only] <- NA; d$s_at_T_I2[d$sealed_only] <- NA
  d$value[d$sealed_only] <- NA     # sealed-only families: only the pass flag is shown (DESIGN 10)
  d
}
kn_runaway_days <- function(d) tapply(d$pass, d$day, all)

# ---- RULES.md 6.5: statistics of one time point -----------------------------------------------------------------------
kn_timepoint_stats <- function(counts) {   # counts: named integer vector (names = karyotype labels)
  counts <- counts[counts > 0]; n <- sum(counts); K <- length(counts); p <- counts / n
  cn <- do.call(rbind, lapply(strsplit(names(counts), ".", fixed = TRUE), as.integer))
  H <- -sum(p * log(p))
  modal <- which(counts == max(counts))
  cls <- function(d) pmin(d, 5L)
  steps <- rowMeans(vapply(modal, function(m) { d <- cls(rowSums(abs(cn - rep(cn[m, ], each = nrow(cn))))); vapply(0:5, function(b) sum(p[d == b]), 1) }, numeric(6)))
  S <- rowSums(cn)
  pl <- c(sum(p[S <= 32]), sum(p[S >= 33 & S <= 54]), sum(p[S >= 55 & S <= 76]), sum(p[S >= 77 & S <= 98]), sum(p[S >= 99]))
  v <- c(karyotypes_per_cell = K / n, largest_clone_share = max(p), singleton_karyotype_share = sum(counts == 1) / K,
         evenness = if (K == 1L) 1 else H / log(K),
         step_share_0 = steps[1], step_share_1 = steps[2], step_share_2 = steps[3], step_share_3 = steps[4], step_share_4 = steps[5], step_share_ge5 = steps[6],
         "ploidy_share_lt1.5" = pl[1], "ploidy_share_1.5to2.5" = pl[2], "ploidy_share_2.5to3.5" = pl[3], "ploidy_share_3.5to4.5" = pl[4], ploidy_share_ge4.5 = pl[5])
  round(v, 2)
}

# ---- DESIGN 8.2: the span pre-check ----------------------------------------------------------------------------------
# Simulated time points: for every ABM-Karst population at r1 of pilot rows 1-12 and every day in `days_of(T)` for T in `active`:
# D_3 cells drawn with rmultinom (key pilot_obs|<population_id>|<day>|<D_3>), D_2 and D_1 nested subsamples (same prefix, depth in
# the key). The three depths are pooled. Card range: 10% and 90% quantiles over all rows of the summary. Reached: the 5% quantile of
# the simulated bag <= the low end; the 95% quantile >= the high end. Judged: columns 4-13.
kn_sim_timepoints_serial <- function(files, active, I, D, exclude_invalid = FALSE) {   # the loop over files of earlier versions, in one process (reference for the tests; used per file by kn_sim_timepoints)
  out <- list(); n_missing <- 0L; left_out <- list()
  for (f in files) {
    x <- readRDS(f); pid <- x$row$population_id
    for (T in active) for (d in c(T, T + I)) {
      # rate pilot (RATE_PILOT 4.1, ruling R2): a population truth-invalid by END(T) gives no time point of that T to any bag
      if (exclude_invalid && !is.na(x$first_invalid_day) && x$first_invalid_day <= kt_end_day(T, I)) { left_out[[length(left_out) + 1L]] <- data.frame(population_id = pid, T0 = T, day = d, stringsAsFactors = FALSE); next }
      pop <- x$snapshots[[format(d, scientific = FALSE, trim = TRUE)]]
      if (is.null(pop) && !(d %in% x$missing_days)) stop("day ", d, " is not a record day of ", pid, " (nothing is interpolated)", call. = FALSE)
      if (is.null(pop) || !length(pop)) { n_missing <- n_missing + 1L; next }
      kn_set_seed(sprintf("pilot_obs|%s|%s|%d", pid, format(d, scientific = FALSE, trim = TRUE), as.integer(D[3])))
      full <- stats::rmultinom(1L, D[3], pop / sum(pop))[, 1L]; names(full) <- names(pop); cur <- full[full > 0]
      for (b in 3:1) {
        if (b < 3) { kn_set_seed(sprintf("pilot_obs|%s|%s|%d", pid, format(d, scientific = FALSE, trim = TRUE), as.integer(D[b])))
                     cells <- sample(rep(names(cur), cur), D[b]); tb <- table(cells); cur <- stats::setNames(as.numeric(tb), names(tb)) }
        out[[length(out) + 1L]] <- data.frame(population_id = pid, T0 = T, day = d, role = if (d == T) "first" else "second", depth = D[b], as.list(kn_timepoint_stats(cur)), check.names = FALSE, stringsAsFactors = FALSE)
      }
    }
  }
  res <- do.call(rbind, out)
  if (is.null(res)) res <- data.frame()   # every time point left out: an empty bag (the outcome is C, not evaluable)
  attr(res, "n_missing_timepoints") <- n_missing
  lo <- if (length(left_out)) do.call(rbind, left_out) else data.frame(population_id = character(0), T0 = integer(0), day = numeric(0))
  attr(res, "left_out") <- lo   # time points (population x T x day) left out as truth-invalid; x 3 depths in the bag
  res
}
# One forked process per file (kn_by_file); the bags of the files are joined in the order of the files, as the serial loop did, so the result is identical.
kn_sim_timepoints <- function(files, active, I, D, exclude_invalid = FALSE) {
  p <- kn_by_file(files, function(f) kn_sim_timepoints_serial(f, active, I, D, exclude_invalid))
  res <- do.call(rbind, Filter(nrow, p))
  if (is.null(res)) res <- data.frame()
  attr(res, "n_missing_timepoints") <- sum(vapply(p, function(z) attr(z, "n_missing_timepoints"), 1L))
  los <- lapply(p, function(z) attr(z, "left_out")); attr(res, "left_out") <- if (length(los)) do.call(rbind, los) else data.frame(population_id = character(0), T0 = integer(0), day = numeric(0))
  res
}
# Ruling (G-A note): the three columns that depend on the number of cells (karyotypes_per_cell, singleton_karyotype_share, evenness)
# use only simulated time points at depths >= min_depth (100 cells, the smallest bin of the summary); D_1 = 62 is below it. The other
# columns pool all three depths. The quantiles by depth are written beside (kn_span_by_depth).
KN_DEPTH_COLS <- c("karyotypes_per_cell", "singleton_karyotype_share", "evenness")
KN_JUDGED_COLS <- c("karyotypes_per_cell", "largest_clone_share", "singleton_karyotype_share", "evenness", "step_share_0", "step_share_1", "step_share_2", "step_share_3", "step_share_4", "step_share_ge5")
kn_span_table <- function(sim, card_file, min_depth = 100) {
  card <- utils::read.delim(card_file, stringsAsFactors = FALSE, check.names = FALSE)
  cols <- names(card)[4:18]
  if (!identical(cols[1:10], KN_JUDGED_COLS)) stop("the ten judged columns (card columns 4-13) are not the expected names: ", paste(cols[1:10], collapse = ", "), call. = FALSE)
  do.call(rbind, lapply(seq_along(cols), function(j) {
    lo <- stats::quantile(card[[cols[j]]], 0.1, na.rm = TRUE); hi <- stats::quantile(card[[cols[j]]], 0.9, na.rm = TRUE)
    use <- if (cols[j] %in% KN_DEPTH_COLS) sim$depth >= min_depth else rep(TRUE, nrow(sim))
    v <- sim[[cols[j]]][use]; q <- stats::quantile(v, c(0.05, 0.95), na.rm = TRUE)
    data.frame(column = cols[j], judged = j <= 10, depths_used = if (cols[j] %in% KN_DEPTH_COLS) paste0(">=", min_depth) else "all", n_timepoints = length(v),
               card_q10 = unname(lo), card_q90 = unname(hi), sim_q05 = unname(q[1]), sim_q50 = stats::median(v, na.rm = TRUE), sim_q95 = unname(q[2]),
               median_inside = isTRUE(stats::median(v, na.rm = TRUE) >= lo && stats::median(v, na.rm = TRUE) <= hi),
               reached_low = unname(q[1] <= lo), reached_high = unname(q[2] >= hi), spanned = unname(q[1] <= lo && q[2] >= hi), stringsAsFactors = FALSE)
  }))
}
kn_span_by_depth <- function(sim, card_file) {   # beside the check, no rule: the simulated 5% and 95% points by depth
  card <- utils::read.delim(card_file, stringsAsFactors = FALSE, check.names = FALSE); cols <- names(card)[4:18]
  do.call(rbind, lapply(sort(unique(sim$depth)), function(dp) do.call(rbind, lapply(cols, function(cl) {
    q <- stats::quantile(sim[[cl]][sim$depth == dp], c(0.05, 0.95), na.rm = TRUE)
    data.frame(depth = dp, column = cl, n_timepoints = sum(sim$depth == dp), sim_q05 = unname(q[1]), sim_q95 = unname(q[2]), stringsAsFactors = FALSE) }))))
}
# DESIGN 8.3 (ruling m2): any judged column not spanned -> add day 30 and day 3840 (each only if it passes the runaway rule),
# repeat the check once. Returns the final active set and a log.
kn_widen <- function(files, active, I, D, card_file, runaway_pass) {
  first <- kn_span_table(kn_sim_timepoints(files, active, I, D), card_file)
  bad <- first$column[first$judged & !first$spanned]
  added <- integer(0); log <- data.frame(day = c(30L, 3840L), added = FALSE, reason = "", stringsAsFactors = FALSE)
  second <- NULL
  if (length(bad)) {
    for (i in 1:2) { d <- log$day[i]
      ok <- isTRUE(unname(runaway_pass[as.character(d)]))
      log$added[i] <- ok; log$reason[i] <- if (ok) "passes the runaway rule" else "fails (or has no record in) the runaway rule: not added"
      if (ok && !(d %in% active)) added <- c(added, d) }
    final <- sort(unique(c(active, added)))
    if (length(added)) second <- kn_span_table(kn_sim_timepoints(files, final, I, D), card_file)
  } else final <- active
  list(first = first, second = second, not_spanned_first = bad, log = log, active = final,
       still_not_spanned = if (is.null(second)) bad else second$column[second$judged & !second$spanned])
}

# ---- identity of shared snapshots (DESIGN 8.3 point 2, section 10) ----------------------------------------------------
kn_shared_snapshots <- function(dir_a, dir_b) {
  fa <- list.files(dir_a, pattern = "[.]rds$", recursive = TRUE); fb <- list.files(dir_b, pattern = "[.]rds$", recursive = TRUE)
  common <- intersect(fa, fb)
  if (!length(common)) stop("no population in both folders", call. = FALSE)
  do.call(rbind, lapply(common, function(f) {
    a <- readRDS(file.path(dir_a, f)); b <- readRDS(file.path(dir_b, f))
    shared <- intersect(names(a$snapshots), names(b$snapshots))
    last <- min(max(a$record_days), max(b$record_days))
    pa <- a$passages[a$passages$day <= last, ]; pb <- b$passages[b$passages$day <= last, ]
    data.frame(population_id = a$row$population_id, shared_days = length(shared),
               snapshots_identical = identical(a$snapshots[shared], b$snapshots[shared]),
               passages_identical = isTRUE(all.equal(pa, pb, check.attributes = FALSE, tolerance = 0)), only_a = length(setdiff(names(a$snapshots), names(b$snapshots))),
               only_b = length(setdiff(names(b$snapshots), names(a$snapshots))), stringsAsFactors = FALSE)
  }))
}

# ---- K1 replay ids (seeded, stratified) -----------------------------------------------------------------------------------
# tab: a copy of the review round's trajectories design table with the columns trajectory_id, simulator, family, set (design only, no
# result). Per stratum simulator x family x set: max(1, ceiling(2%)) ids, seeded by kn_seed("k1_pick").
kn_k1_pick <- function(tab, fraction = 0.02) {
  stopifnot(all(c("trajectory_id", "simulator", "family", "set") %in% names(tab)), !anyDuplicated(tab$trajectory_id))
  kn_set_seed("k1_pick")
  tab <- tab[order(tab$simulator, tab$family, tab$set, tab$trajectory_id), ]
  strata <- split(tab$trajectory_id, list(tab$simulator, tab$family, tab$set), drop = TRUE)
  sort(unlist(lapply(strata, function(ids) ids[sample.int(length(ids), max(1L, ceiling(fraction * length(ids))))]), use.names = FALSE))
}

# ---- the literature-rate pilot (design/RATE_PILOT.md 4) -----------------------------------------------------------------
# Step 1, validity at every level. level_pops: a named list (lit1..lit4) of lists of loaded populations (kn_load_pops). For each level the
# runaway rule (DESIGN 11, Part 2 judged AT THE LEVEL) on each candidate day; A_lit = the days that pass at ALL levels; extinction: a level
# fails when more than 12 of its 120 ABM-Karst populations of pilot rows 1-12 (10%) have no cells or no record at a bag record day on the days of A_lit; A_lit must hold at least 2 days (version 1.1).
kn_rate_validity <- function(level_pops, days, I, conditions, extinction_limit = 0.10, min_days = 2L, expected = NULL) {   # expected: data frame population_id, rate_id, generator, condition_id (the 728 table): a missing deciding population counts as died out
  spec <- kt_pilot_spec(); dev_cond <- spec$condition_id[spec$row <= 12]
  run <- do.call(rbind, lapply(names(level_pops), function(L) { d <- kn_runaway(level_pops[[L]], days, I, conditions, rate_id = L); d$rate_id <- L; d }))
  by_level <- tapply(run$pass, list(run$day, run$rate_id), all)
  A_lit <- as.integer(rownames(by_level))[apply(by_level, 1L, all)]
  ext <- do.call(rbind, lapply(names(level_pops), function(L) {
    pp <- Filter(function(p) p$row$generator == "abm_karst" && p$row$condition_id %in% dev_cond, level_pops[[L]])
    bag_days <- sort(unique(unlist(lapply(A_lit, function(T) T + c(0, I)))))
    # died out (RATE_PILOT 4.2 point 4): no cells, or no record, at any bag record day of any T in A_lit
    dead <- vapply(pp, function(p) any(vapply(bag_days, function(d) !(d %in% p$record_days) || d %in% p$missing_days || { w <- p$timeline$cells[p$timeline$day == d]; length(w) == 1L && w == 0 }, TRUE)), TRUE)
    n_missing <- 0L
    if (!is.null(expected)) {   # a deciding population with no result counts as died out (RATE_PILOT 4.2 point 4: "no record")
      want <- expected$population_id[expected$rate_id == L & expected$generator == "abm_karst" & expected$condition_id %in% dev_cond]
      n_missing <- length(setdiff(want, vapply(pp, function(p) p$row$population_id, "")))
    }
    n <- length(pp) + n_missing; nd <- sum(dead) + n_missing
    limit <- floor(extinction_limit * n)   # 12 of 120
    data.frame(rate_id = L, n_populations = n, n_without_cells = nd, n_missing_results = n_missing, limit = limit, share = if (n) nd / n else NA_real_,
               fails = n > 0L && nd > limit, stringsAsFactors = FALSE) }))
  list(runaway = run, by_level = by_level, A_lit = A_lit, extinction = ext,
       ok = length(A_lit) >= min_days && !any(ext$fails),
       reason = if (length(A_lit) < min_days) sprintf("A_lit holds %d day(s), fewer than %d", length(A_lit), min_days) else if (any(ext$fails)) paste("extinction fails at", paste(ext$rate_id[ext$fails], collapse = ", ")) else "")
}

# Step 2 and the outcome. sim_r1, sim_levels: bags (kn_sim_timepoints) on A_lit. E_miss = the judged ends the r1 bag does not reach; n_new = those the
# pooled literature bag (union of the level bags) reaches. A: validity, pooled spans all 10 judged columns, every pooled median inside the card range,
# and E_miss not empty; B: validity and n_new = 0 (E_miss not empty); C: every other result (including an empty E_miss).
kn_rate_outcome <- function(validity, sim_r1, sim_levels, card_file) {
  if (!validity$ok) return(list(outcome = "C", reason = paste("step 1 failed:", validity$reason), step2 = NULL))
  if (is.null(sim_r1) || !nrow(sim_r1) || any(vapply(sim_levels, function(z) is.null(z) || !nrow(z), TRUE))) return(list(outcome = "C", reason = "a bag is empty after the truth-invalid populations are left out (not evaluable)", step2 = NULL))
  pooled <- do.call(rbind, sim_levels)
  st_r1 <- kn_span_table(sim_r1, card_file); st_pool <- kn_span_table(pooled, card_file)
  st_lv <- lapply(sim_levels, kn_span_table, card_file = card_file)
  j <- st_r1$judged
  ends <- function(st) data.frame(column = rep(st$column[j], 2L), end = rep(c("low", "high"), each = sum(j)), reached = c(st$reached_low[j], st$reached_high[j]), stringsAsFactors = FALSE)
  e1 <- ends(st_r1); ep <- ends(st_pool)
  miss <- e1[!e1$reached, ]; reached_new <- ep$reached[match(paste(miss$column, miss$end), paste(ep$column, ep$end))]
  n_miss <- nrow(miss); n_new <- sum(reached_new)
  all_spanned <- all(st_pool$spanned[j]); all_median <- all(st_pool$median_inside[j])
  outcome <- if (n_miss == 0L) "C" else if (all_spanned && all_median) "A" else if (n_new == 0L) "B" else "C"
  reason <- if (n_miss == 0L) "E_miss is empty: the r1 bag already spans every judged column on A_lit (the premise of the pilot is gone)" else
    if (outcome == "A") "pooled bag spans all 10 judged columns and every pooled median is inside the card range" else
    if (outcome == "B") "no end that r1 misses is reached by the pooled bag" else
    sprintf("n_new = %d of %d ends; pooled spans %s; medians inside %s", n_new, n_miss, if (all_spanned) "all columns" else "not all columns", if (all_median) "in every column" else "not in every column")
  list(outcome = outcome, reason = reason, step2 = list(E_miss = miss, n_miss = n_miss, n_new = n_new, ends_reached_new = cbind(miss, reached_by_pooled = reached_new),
       all_spanned = all_spanned, all_medians_inside = all_median, span_r1 = st_r1, span_pooled = st_pool, span_levels = st_lv,
       lost_vs_r1 = ep[ep$column %in% e1$column[e1$reached] & !ep$reached & paste(ep$column, ep$end) %in% paste(e1$column, e1$end)[e1$reached], ]))
}
# the quantiles of every column by a grouping (depth, T, first/second time point), beside the check and with no rule
kn_span_groups <- function(sim, card_file, by) {
  card <- utils::read.delim(card_file, stringsAsFactors = FALSE, check.names = FALSE); cols <- names(card)[4:18]
  do.call(rbind, lapply(split(sim, sim[by]), function(z) do.call(rbind, lapply(cols, function(cl) { q <- stats::quantile(z[[cl]], c(0.05, 0.5, 0.95), na.rm = TRUE)
    data.frame(group = paste(unlist(z[1L, by]), collapse = "|"), column = cl, n_timepoints = nrow(z), sim_q05 = unname(q[1]), sim_q50 = unname(q[2]), sim_q95 = unname(q[3]), stringsAsFactors = FALSE) }))))
}

# Completeness (after C6 R2, B1). expected: the task table (population_id, generator, condition_id, rate_id). Deciding = ABM-Karst of pilot rows 1-12.
# The r1 reference is expected for every deciding lit population (same condition and seed, rate r1). A missing deciding population (lit or r1) makes the
# pilot "not evaluable": outcome C with the list of ids (RATE_PILOT 4.5); a missing non-deciding population is listed only.
kn_rate_missing <- function(level_pops, r1_pops, expected, r1_expected = NULL) {
  dev_cond <- kt_pilot_spec()$condition_id[kt_pilot_spec()$row <= 12]
  exp_lit <- expected[expected$rate_id %in% names(level_pops), ]
  exp_lit$deciding <- exp_lit$generator == "abm_karst" & exp_lit$condition_id %in% dev_cond
  have <- unlist(lapply(level_pops, function(pp) vapply(pp, function(p) p$row$population_id, "")))
  m <- exp_lit[!(exp_lit$population_id %in% have), c("population_id", "rate_id", "generator", "condition_id", "deciding")]
  r1_ids <- if (!is.null(r1_expected)) r1_expected else unique(sub("__lit[0-9]$", "__r1", exp_lit$population_id[exp_lit$deciding]))
  r1_have <- vapply(r1_pops, function(p) p$row$population_id, "")
  r1m <- setdiff(r1_ids, r1_have)
  m1 <- if (length(r1m)) data.frame(population_id = r1m, rate_id = "r1", generator = "abm_karst", condition_id = sub("^abm_karst__(.*)__S[0-9]+__r1$", "\\1", r1m), deciding = TRUE, stringsAsFactors = FALSE) else m[0, ]
  out <- rbind(m, m1)
  list(missing = out, n_missing_deciding = sum(out$deciding), n_missing_other = sum(!out$deciding))
}
# Extinction per cell (condition x generator x level) beside the level totals (section 5 item 4): deciding populations only
kn_rate_extinction_cells <- function(level_pops, A_lit, I) {
  dev_cond <- kt_pilot_spec()$condition_id[kt_pilot_spec()$row <= 12]
  bag_days <- sort(unique(unlist(lapply(A_lit, function(T) T + c(0, I)))))
  do.call(rbind, lapply(names(level_pops), function(L) { pp <- Filter(function(p) p$row$generator == "abm_karst" && p$row$condition_id %in% dev_cond, level_pops[[L]])
    if (!length(pp)) return(NULL)
    cl <- vapply(pp, function(p) p$row$condition_id, "")
    dead <- vapply(pp, function(p) any(vapply(bag_days, function(d) !(d %in% p$record_days) || d %in% p$missing_days || { w <- p$timeline$cells[p$timeline$day == d]; length(w) == 1L && w == 0 }, TRUE)), TRUE)
    data.frame(rate_id = L, condition_id = names(tapply(dead, cl, sum)), n = as.integer(tapply(dead, cl, length)), n_without_cells = as.integer(tapply(dead, cl, sum)), stringsAsFactors = FALSE) }))
}
