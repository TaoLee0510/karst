# R/kn_l2d_a4n_dataset_task.R -- L2D-A4n change: marked copy of R/kn_l2d_cpl_dataset_task_Ver2.R (sha256 dcb4c3a7493af393a5d00c04b5f047dd07068489f7cef8431a6ff8d776f5da14), step L2D_A4_3.1a.
# L2D-A4n change: the original is unchanged. Every changed line is marked `L2D-A4n change`.
# L2D-A4n change: the comments below are the original's; where they name a file or table of stage C, the l2d_a4n copy is meant in this file.
# kn_l2d_cpl_dataset_task_Ver2.R -- one data set (one observation design on one true population of stage C) per task (step C.4; design/D2d_COUPLING_r2.md 916a25e4..., sections 15.3, 15.5).   # [L2D_C.4] L2D_C.6afix
# Marked copy of R/kn_l2d_m1_dataset_task_Ver2.R (sha256 8b24bca40fe1ed279b3460336070f5b402f489681ff26d6c6169331f58bb1e5d); the original is unchanged. It differs from it ONLY where a line   # [L2D_C.4] L2D_C.6afix
# carries the marker `[L2D_C.4]`: the file, function and table names of stage C; the patched library and code (R/kn_l2d_cpl_task_common_Ver2.R); no rate rule; the fields that stage C adds to   # L2D_C.6afix
# the row (landscape id, group, level, event) are copied into the data set. The drawing rules are the original's (design/DESIGN.md 7.4: 640 cells per day, nested depths); the keys   # [L2D_C.4] L2D_C.6afix
# hold the NEW population id, so the draws are new.   # [L2D_C.4] L2D_C.6afix
#
#   Rscript R/kn_l2d_a4n_dataset_task.R TABLE ROW   # L2D-A4n change
#
#   TABLE  l2d_cpl_datasets.tsv (R/kn_l2d_cpl_tables_Ver2.R), relative to the study folder (or an absolute path); ROW = its `dataset_task` number. The depths come from observation_designs.tsv   # [L2D_C.4] L2D_C.6afix
#          beside the table. The population is read from <KN_L2D_CPL_POPULATIONS, else <KN_OUT>/l2d_cpl_populations>/<generator>/.   # [L2D_C.4] L2D_C.6afix
#   Output <root>/<generator>/<dataset_id>.rds (+ .run.tsv); root = KN_L2D_CPL_DATASETS, else <KN_OUT>/<table stem>.   # [L2D_C.4] L2D_C.6afix
# Sampling (as R/kn_dataset_task.R): on every needed day the D_3 cells are drawn with rmultinom on the true frequencies, seed kn_seed("obs|<population_id>|<day>|<D_3>");
# depths are nested (D_2 a subsample of the D_3 draw, D_1 of D_2), seed kn_seed("obs_sub|<population_id>|<day>|<D_b>"). Nothing here fits anything.
# Setup order (rule 1): R/kn_l2d_cpl_task_common_Ver2.R; the sources; kn_split_guard_start(<task table>) LAST. The population file is read after the guard started.   # [L2D_C.4] L2D_C.6afix

if (nzchar(Sys.getenv("KN_STUDY")) && !exists("kn_l2d_cpl_population_id", mode = "function")) source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_tables.R"))   # L2D-A4n change

# The whole of the old task between "pop <- readRDS(...)" and the result list, as a function of objects already read.
#   t: the data-set row (one row); pop: the population file's object; designs: observation_designs.tsv; returns the data-set object.
kn_l2d_cpl_dataset_build <- function(t, pop, designs, started = proc.time()[["elapsed"]], startup_seconds = NA_real_) {   # [L2D_C.4] L2D_C.6afix
  stopifnot(identical(t$dataset_id, kt_dataset_id(t$population_id, t$design_id)), identical(pop$row$population_id, t$population_id))
  depths <- sort(unique(designs$depth))
  if (length(depths) != 3L || !isTRUE(all.equal(max(depths), t$depth_max))) stop("the design table's depths do not match the table row", call. = FALSE)
  train <- kt_num(t$train_days); target <- kt_num(t$target_days)
  D3 <- t$depth_max
  dkey <- function(d) format(d, scientific = FALSE, trim = TRUE)
  draw_full <- function(day) {
    p <- pop$snapshots[[dkey(day)]]
    if (is.null(p) && !(day %in% pop$missing_days))
      stop("DEFECT: the population has no snapshot on day ", day, ", which the table lists as a record day (no_snapshot is not an extinction): ", t$population_id, call. = FALSE)
    if (is.null(p) || !length(p) || sum(p) <= 0) return(list(status = "extinct", counts = NULL))
    kn_set_seed(sprintf("obs|%s|%s|%d", t$population_id, dkey(day), as.integer(D3)))
    x <- stats::rmultinom(1L, D3, p / sum(p))[, 1L]
    names(x) <- names(p)
    x <- x[x > 0]
    list(status = "ok", counts = x[order(names(x))])
  }
  # depths are nested D1 in D2 in D3: D2 is a subsample of the D3 draw, D1 a subsample of D2 (seed of the depth being drawn)
  draw_depth <- function(full, day, depth) {
    if (is.null(full$counts)) return(NULL)
    if (depth >= D3) return(full$counts)
    parent <- draw_depth(full, day, depths[which(depths > depth)[1L]])
    kn_set_seed(sprintf("obs_sub|%s|%s|%d", t$population_id, dkey(day), as.integer(depth)))
    cells <- sample(rep(names(parent), parent), depth)
    x <- table(cells)
    stats::setNames(as.numeric(x), names(x))[order(names(x))]
  }
  all_days <- sort(unique(c(train, target)))
  full <- stats::setNames(lapply(all_days, draw_full), dkey(all_days))
  status <- data.frame(day = all_days, role = ifelse(all_days %in% train, "train", "target"), status = vapply(full, function(z) z$status, ""), stringsAsFactors = FALSE)
  cols <- lapply(train, function(d) draw_depth(full[[dkey(d)]], d, t$depth))
  usable <- !any(vapply(cols, is.null, TRUE))
  counts <- NULL
  if (usable) {
    labs <- unique(unlist(lapply(cols, names)))
    m <- vapply(cols, function(x) { o <- stats::setNames(numeric(length(labs)), labs); o[names(x)] <- x; o }, numeric(length(labs)))
    m <- matrix(m, nrow = length(labs), dimnames = list(labs, as.character(train - train[1L])))
    m <- m[order(-rowSums(m), rownames(m)), , drop = FALSE]
    counts <- m
  }
  targets <- lapply(target, function(d) stats::setNames(lapply(depths, function(b) draw_depth(full[[dkey(d)]], d, b)), paste0("d", seq_along(depths))))
  names(targets) <- dkey(target)
  # realised divisions per interval between consecutive training days: trapezoid of the mean true rate over the records, / ln 2
  tl <- pop$timeline
  divisions <- vapply(seq_len(length(train) - 1L), function(i) {
    w <- tl[tl$day >= train[i] & tl$day <= train[i + 1L], ]
    if (nrow(w) < 2L || anyNA(w$mean_rate) || !(train[i] %in% w$day) || !(train[i + 1L] %in% w$day)) return(NA_real_)
    sum(diff(w$day) * (w$mean_rate[-1L] + w$mean_rate[-nrow(w)]) / 2) / log(2)
  }, 1)
  tv <- NA_real_
  a <- pop$snapshots[[dkey(train[1L])]]; b <- pop$snapshots[[dkey(t$cutoff_day)]]
  if (!is.null(a) && !is.null(b) && length(a) && length(b)) {
    k <- union(names(a), names(b)); pa <- stats::setNames(numeric(length(k)), k); pb <- pa
    pa[names(a)] <- a / sum(a); pb[names(b)] <- b / sum(b); tv <- 0.5 * sum(abs(pa - pb))
  }
  reasons <- character(0)
  if (!usable) reasons <- c(reasons, "a training day has no cells (extinct)")
  if (any(status$status[status$role == "target"] != "ok")) reasons <- c(reasons, "a target day has no cells (extinct)")
  # DESIGN 11, consequence 3: a data set or forecast that uses a day on or after the first truth-invalid day is not scored
  fi <- pop$first_invalid_day
  scored_fit <- usable && (is.na(fi) || all(train < fi))
  scored_forecast <- stats::setNames(vapply(target, function(d) status$status[status$day == d] == "ok" && scored_fit && (is.na(fi) || d < fi), TRUE), dkey(target))
  if (!is.na(fi) && any(c(train, target) >= fi)) reasons <- c(reasons, sprintf("first truth-invalid day %g is at or before a used day", fi))
  list(dataset_id = t$dataset_id, row = t, counts = counts, days = train, days_rel = train - train[1L], depth = t$depth, depths = depths,
       status = status, targets = targets, divisions = divisions, tv_t0_cutoff = tv, scored_fit = scored_fit, scored_forecast = scored_forecast,
       reasons = reasons, first_invalid_day = fi, cutoff_day = t$cutoff_day, t0 = t$t0,
       # [L2D_C.4] note 15.3: the landscape, its group, level and event, as whole strings (no rate rule in stage C)
       landscape_id = as.character(t$landscape_id), group = as.character(t$group), cpl_family = as.character(t$cpl_family), cpl_level_id = as.character(t$cpl_level_id),   # [L2D_C.4] L2D_C.6afix
       cpl_level = as.numeric(t$cpl_level), cpl_event = as.character(t$cpl_event), purpose = KL2DC$purposes[["ds"]],   # [L2D_C.4] L2D_C.6afix
       seconds = proc.time()[["elapsed"]] - started, startup_seconds = startup_seconds, seconds_process = proc.time()[["elapsed"]], peak_memory_mb = kn_peak_memory_mb())
}

# ---- the script ----------------------------------------------------------------------------------------------------------------------------
if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 2L) stop("usage: kn_l2d_a4n_dataset_task.R TABLE ROW", call. = FALSE)   # L2D-A4n change
  this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
  Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
  source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_l2d_a4n_task_common.R"))                # (1) kn_guard, patched code and library, simulators, kn_guard again   # L2D-A4n change
  source(file.path(KN_STUDY, "R", "kn_split_guard.R"))                                       # (2) sources
  source(file.path(KN_STUDY, "R", "kn_l2d_cpl_landscape.R"))   # [L2D_C.4] L2D_C.6afix
  source(file.path(KN_STUDY, "R", "kn_l2d_a4n_tables.R"))   # L2D-A4n change
  table_rel <- args[[1L]]; row_n <- as.integer(args[[2L]])
  table_file <- if (grepl("^/", table_rel)) table_rel else file.path(KN_STUDY, table_rel)
  if (!file.exists(table_file)) stop("no such task table: ", table_rel, call. = FALSE)
  tab_dir <- dirname(table_file)
  script <- file.path(KN_STUDY, "R", "kn_l2d_a4n_dataset_task.R")   # L2D-A4n change
  design_tabs <- Sys.getenv("KN_CPL_DESIGN_DIR", "")                                         # [L2D_C.4] tests point the guard's lookup at synthetic design tables; empty = the study's own
  ds <- kn_split_guard_start(table_file, tables_dir = if (nzchar(design_tabs)) design_tabs else NULL)   # (3) kn_split_guard_start(): LAST setup step   # [L2D_C.4] L2D_C.6afix
  if (is.na(row_n) || !(row_n %in% ds$dataset_task)) stop("no task ", args[[2L]], " in ", table_rel, call. = FALSE)
  t <- ds[ds$dataset_task == row_n, , drop = FALSE]
  stem <- paste0(kt_dry_prefix(tab_dir), sub("[.]tsv$", "", basename(table_file)))
  out <- file.path(Sys.getenv("KN_L2D_CPL_DATASETS", file.path(KN_OUT, stem)), t$generator, paste0(t$dataset_id, ".rds"))   # [L2D_C.4] L2D_C.6afix
  kn_l2d_a4n_assert_out(out)   # L2D-A4n change
  designs <- utils::read.delim(file.path(tab_dir, "observation_designs.tsv"), stringsAsFactors = FALSE)
  pop_root <- Sys.getenv("KN_L2D_CPL_POPULATIONS", file.path(KN_OUT, paste0(kt_dry_prefix(tab_dir), "l2d_a4n_populations")))   # L2D-A4n change
  pop_file <- file.path(pop_root, t$generator, paste0(t$population_id, ".rds"))
  if (!file.exists(pop_file) || !file.exists(paste0(pop_file, ".run.tsv"))) stop("the population is missing or has no completed run record: ", pop_file, call. = FALSE)
  pop <- readRDS(pop_file)
  stopifnot(identical(pop$row$population_id, t$population_id))
  info <- kn_run_info(t$dataset_id, NA, script = script, inputs = character(0),
                      extra = list(row_md5 = digest::digest(paste(unlist(t), collapse = "|"), algo = "md5", serialize = FALSE),
                                   designs_md5 = digest::digest(paste(unlist(designs), collapse = "|"), algo = "md5", serialize = FALSE),
                                   population_content_md5 = digest::digest(pop$digests, algo = "md5"),   # the snapshots, not the file (seconds differ between runs)
                                   population_code_hash = pop$code_hash,
                                   tables_sha256 = digest::digest(file = file.path(KN_STUDY, "R", "kn_l2d_a4n_tables.R"), algo = "sha256")))   # L2D-A4n change
  info <- rbind(info, data.frame(item = c("table", "row"), value = c(table_rel, row_n)))
  if (kn_run_begin(out, info) == "exists") { cat(sprintf("EXISTS, not rerun (record matches): %s\n", t$dataset_id)); quit(status = 0L) }
  startup_seconds <- proc.time()[["elapsed"]]
  res <- kn_l2d_cpl_dataset_build(t, pop, designs, started = startup_seconds, startup_seconds = startup_seconds)   # [L2D_C.4] L2D_C.6afix
  res$code_hash <- kn_code_hash(script)
  kn_atomic_rds(res, out)
  kn_run_complete(out)
  cat(sprintf("%s: %d time points, %s karyotypes, scored_fit %s, forecasts scored %d of %d%s\n", t$dataset_id, length(res$days), if (is.null(res$counts)) "NA" else nrow(res$counts),
              res$scored_fit, sum(res$scored_forecast), length(res$scored_forecast), if (length(res$reasons)) paste0(" (", paste(res$reasons, collapse = "; "), ")") else ""))
}
