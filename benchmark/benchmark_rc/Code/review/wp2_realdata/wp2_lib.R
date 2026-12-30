# WP2 (one reconciled summary of the real-data results): shared code of the
# scripts in wp2_realdata/. Sourced by every WP2 script; defines functions
# only (and reads nothing when sourced).
#
# Paths (environment, as env/round_env.sh sets them):
#   ROUND_HOME  the round's folder (benchmark/review_2026_12)
#   RC_HOME     the rc freeze (read only); RC_DATA = RC_HOME/data
#   WP2_OUT     where scores/, tables/, figures/ and tasks/ of WP2 go
#               (default ROUND_HOME; tests point it at a scratch folder)
#
# Inputs, read only:
#   RC_DATA/paper/processed/salehi/alfak_inputs/<trajectory>.Rds   counts
#   RC_DATA/paper/processed/salehi/lineages.Rds                    passages
#   RC_DATA/paper/raw/salehi/metadata.csv                          parent links
#   RC_HOME/results_rc/part1_paper/round_6ae2a24/fits/salehi/       KARST,
#       KARST pairwise and state space, alfak-dev ("alfak") fits
#   RC_DATA/reference/paper/processed/salehi/alfak_outputs/        the paper's
#       published alfak-main fits (all time points)
#   ROUND_HOME/fits/salehi/alfak_main__b5e-05/<trajectory>__ends__m<m>/   the
#       new alfak-main fits of the first and last passage (12_fit_task.R)
#   RC_HOME/Code/paper/R/*.R   the frozen as-run code of the paper benchmark
#       (coverage rule, Salehi helpers, Wasserstein, sphere test)

wp2_paths <- function() {
  home <- Sys.getenv("ROUND_HOME")
  if (!nzchar(home)) stop("ROUND_HOME is not set")
  rc <- Sys.getenv("RC_HOME", "")
  if (!nzchar(rc)) rc <- normalizePath(file.path(home, "..", "rc_1.1.4"), mustWork = FALSE)
  rc_data <- Sys.getenv("RC_DATA", "")
  if (!nzchar(rc_data)) rc_data <- file.path(rc, "data")
  out <- Sys.getenv("WP2_OUT", home)
  round <- file.path(rc, "results_rc", "part1_paper", "round_6ae2a24")
  list(home = home, rc = rc, rc_code = file.path(rc, "Code", "paper", "R"),
       salehi_inputs = file.path(rc_data, "paper", "processed", "salehi", "alfak_inputs"),
       salehi_lineages = file.path(rc_data, "paper", "processed", "salehi", "lineages.Rds"),
       salehi_meta = file.path(rc_data, "paper", "raw", "salehi", "metadata.csv"),
       round_fits = file.path(round, "fits", "salehi"), round_tables = file.path(round, "tables"),
       published = file.path(rc_data, "reference", "paper", "processed", "salehi", "alfak_outputs"),
       new_fits = Sys.getenv("WP2_FITS", file.path(home, "fits", "salehi")),
       scores = file.path(out, "scores", "wp2"), tables = file.path(out, "tables", "wp2"),
       figures = file.path(out, "figures", "wp2"), tasks = file.path(out, "tasks", "wp2"))
}

# The frozen as-run code of the paper benchmark: bench_settings (config.R),
# input_times() (fit.R), salehi_input()/salehi_trajectories() (salehi.R), the
# coverage rule (coverage.R), the lineage map, sister metrics and sphere test
# (metrics_salehi.R), wasserstein_safe() (wasserstein.R).
wp2_source_paper <- function(paths = wp2_paths(), envir = globalenv()) {
  for (f in c("config.R", "fit.R", "salehi.R", "coverage.R", "metrics_salehi.R", "wasserstein.R")) {
    sys.source(file.path(paths$rc_code, f), envir = envir)
  }
  invisible(TRUE)
}

## Methods and fits --------------------------------------------------------------

# Arms: method x design. "ends" = first and last passage of a trajectory;
# "all" = every passage (trajectories of 3 or more passages only; a 2-passage
# trajectory's "all" is its "ends" fit and is not repeated).
wp2_methods <- data.frame(
  method = c("karst", "karst_pairwise", "karst_state_space", "alfak_dev", "alfak_main"),
  label = c("KARST", "KARST pairwise", "KARST state space", "alfak-dev", "alfak-main"),
  round_folder = c("karst", "karst_pairwise", "karst_state_space", "alfak", NA),
  designs = c("ends;all", "all", "all", "ends;all", "ends;all"),
  stringsAsFactors = FALSE)
wp2_minobs <- c(5, 10, 20)
wp2_pm <- 5e-5
wp2_n0 <- 1e5
wp2_nb <- 1e7
wp2_label <- function(method) wp2_methods$label[match(method, wp2_methods$method)]
wp2_arm_label <- function(method, design) {
  paste0(wp2_label(method), ", ", ifelse(design == "ends", "first and last", "all time points"))
}

# Where the fit of (trajectory, design, method, minobs) is, and where it came
# from. benchmark_rc (decision 5, 2026-12-03): alfak-main's fits are all made
# in this round, seeded: "ends" (first and last passage) for every analysable
# trajectory, "all" (every passage, the paper's call) for trajectories of 3 or
# more passages; a 2-passage trajectory's "all" is its "ends" fit. The
# paper's published fits are read only by the reproduction check.
wp2_new_fit_dir <- function(traj, minobs, paths = wp2_paths(), design = "ends") {
  stopifnot(design %in% c("ends", "all"))
  file.path(paths$new_fits, sprintf("alfak_main__b%s", format(wp2_pm, scientific = TRUE)),
            sprintf("%s__%s__m%s", traj, design, minobs))
}
wp2_fit_location <- function(traj, design, method, minobs, passages, paths = wp2_paths()) {
  m <- paste0("minobs_", minobs)
  if (method == "alfak_main") {
    run_dir <- wp2_new_fit_dir(traj, minobs, paths, if (design == "all" && passages >= 3L) "all" else "ends")
    return(list(dir = file.path(run_dir, m), run_dir = run_dir, source = "new"))
  }
  folder <- wp2_methods$round_folder[match(method, wp2_methods$method)]
  list(dir = file.path(paths$round_fits, traj, design, folder, m), run_dir = NA_character_, source = "round_6ae2a24")
}

# Status of a fit: "ok" (it ran and left a landscape), "failed" (it ran and
# stopped, or the paper's run left no landscape), "missing" (no record: not
# run yet). Round fits: minobs folder's run.Rds; new fits: run.Rds of the
# task's folder; published fits: the landscape.
wp2_fit_status <- function(loc) {
  land <- file.exists(file.path(loc$dir, "landscape.Rds"))
  boot <- file.exists(file.path(loc$dir, "bootstrap_res.Rds"))
  if (loc$source == "published") {
    return(list(status = if (land && boot) "ok" else "failed",
                message = if (land && boot) NA_character_ else "incomplete published fit outputs"))
  }
  run_file <- if (loc$source == "new") file.path(loc$run_dir, "run.Rds") else file.path(loc$dir, "run.Rds")
  if (!file.exists(run_file)) return(list(status = "missing", message = "no run.Rds"))
  run <- readRDS(run_file)
  ok <- identical(run$status, "ok") && land && boot
  message <- if (identical(run$status, "ok")) "incomplete fit outputs" else run$message
  list(status = if (ok) "ok" else "failed",
       message = if (ok) NA_character_ else as.character(message)[1L])
}

wp2_xval_score <- function(dir) {
  f <- file.path(dir, "xval.Rds")
  if (!file.exists(f)) return(NA_real_)
  x <- readRDS(f)
  v <- if (is.list(x)) x$R2R else x
  if (is.null(v) || !length(v)) NA_real_ else as.numeric(v)[1L]
}

## Trajectories, passages, descendants --------------------------------------------

wp2_parse_traj <- function(id) {
  data.frame(traj = id, sample = sub("_X[0-9]+_l_.*$", "", id),
             start_passage = as.integer(sub("^.*_X([0-9]+)_l_.*$", "\\1", id)),
             passages = as.integer(sub("^.*_l_([0-9]+)_d1_.*$", "\\1", id)), stringsAsFactors = FALSE)
}

wp2_days_per_passage <- function(pdx) ifelse(pdx %in% c("SA906", "SA039"), 5, 15)
# The paper's evaluation day of a next-passage forecast (03/04: tt = 15, 25 in
# the p53 lines).
wp2_paper_day <- function(pdx) ifelse(pdx %in% c("SA906", "SA039"), 25, 15)

wp2_read_data <- function(paths = wp2_paths()) {
  meta <- utils::read.csv(paths$salehi_meta, stringsAsFactors = FALSE)
  list(meta = meta, lineages = readRDS(paths$salehi_lineages), inputs = list.files(paths$salehi_inputs),
       paths = paths)
}

wp2_input <- function(traj, paths = wp2_paths()) readRDS(file.path(paths$salehi_inputs, paste0(traj, ".Rds")))

wp2_tp <- function(uid, meta) as.numeric(sub("X", "", meta$timepoint[match(uid, meta$uid)]))

# Descendants of a passage within `max_depth` levels of the metadata's parent
# links (as validation/sparse_joint/salehi_horizon/forecast_score.R): depth =
# links, passages_ahead from the time point labels, days = passages x days
# per passage of the parent's PDX.
wp2_descendants <- function(parent, meta, max_depth = 4L) {
  desc <- list()
  frontier <- parent
  for (depth in seq_len(max_depth)) {
    frontier <- meta$uid[!is.na(meta$parent) & meta$parent %in% frontier]
    if (!length(frontier)) break
    desc[[depth]] <- data.frame(uid = frontier, depth = depth, stringsAsFactors = FALSE)
  }
  if (!length(desc)) return(data.frame(uid = integer(0), depth = integer(0), passages_ahead = numeric(0),
                                       days = numeric(0)))
  desc <- do.call(rbind, desc)
  pdx <- meta$PDX_id[match(parent, meta$uid)]
  desc$passages_ahead <- wp2_tp(desc$uid, meta) - wp2_tp(parent, meta)
  desc$days <- desc$passages_ahead * wp2_days_per_passage(pdx)
  desc
}

# A passage's counts: the last column of a trajectory input that ends with it
# (file names begin with the passage's data set and time point, then "_l_").
wp2_counts_of <- function(uid, d) {
  meta <- d$meta
  i <- match(uid, meta$uid)
  stem <- paste(meta$datasetname[i], meta$timepoint[i], sep = "_")
  hit <- d$inputs[startsWith(d$inputs, paste0(stem, "_l_"))]
  if (!length(hit)) return(NULL)
  x <- readRDS(file.path(d$paths$salehi_inputs, hit[[1L]]))$x
  v <- stats::setNames(as.numeric(x[, ncol(x)]), rownames(x))
  v[v > 0]
}

## Scores -------------------------------------------------------------------------

# Karyotype strings to an integer matrix (one row per karyotype).
wp2_s2m <- function(k) do.call(rbind, lapply(strsplit(k, ".", fixed = TRUE), as.numeric))

# A count or frequency vector placed on the karyotypes `ks` (zero elsewhere).
wp2_on <- function(v, ks) {
  out <- stats::setNames(numeric(length(ks)), ks)
  if (length(v)) {
    hit <- intersect(names(v), ks)
    out[hit] <- v[hit]
  }
  out
}

# Mean log-likelihood per cell of counts `y` under frequencies `q` (both on
# the same karyotypes), mixed with a uniform distribution over them with
# weight eps: a proper score, in which sampling noise of `y` enters every
# forecast alike.
wp2_loglik <- function(y, q, eps) {
  if (sum(y) <= 0 || !is.finite(sum(q)) || sum(q) <= 0) return(NA_real_)
  q <- q / sum(q)
  sum(y * log((1 - eps) * q + eps / length(q))) / sum(y)
}

# Wasserstein distance (p = 1, transport's default, as the paper benchmark)
# between two distributions given as masses on rows of the karyotype matrix
# K; masses <= 0 are left out. Uses the frozen wasserstein_safe().
wp2_wasserstein <- function(K, ma, mb) {
  a <- which(is.finite(ma) & ma > 0)
  b <- which(is.finite(mb) & mb > 0)
  if (!length(a) || !length(b)) return(NA_real_)
  wasserstein_safe(transport::wpp(K[a, , drop = FALSE], mass = ma[a] / sum(ma[a])),
                   transport::wpp(K[b, , drop = FALSE], mass = mb[b] / sum(mb[b])))
}

# Mean copy-number vector of a distribution on K (Fig. 2c works with these).
wp2_mean_cn <- function(K, m) colSums(K * (m / sum(m)))
wp2_angle <- function(a, b) {
  den <- sqrt(sum(a^2)) * sqrt(sum(b^2))
  if (!is.finite(den) || den <= 0) return(NA_real_)
  180 * acos(max(-1, min(1, sum(a * b) / den))) / pi
}

# Sampling noise of a passage: Wasserstein distance between two random
# halves of its cells, mean of `reps` splits (as forecast_score.R).
wp2_halves <- function(K, y, reps = 20L) {
  if (sum(y) < 4) return(NA_real_)
  idx <- rep(seq_along(y), y)
  mean(vapply(seq_len(reps), function(r) {
    set.seed(r)
    i <- sample.int(length(idx), length(idx) %/% 2L)
    a <- tabulate(idx[i], length(y)); b <- tabulate(idx[-i], length(y))
    wp2_wasserstein(K, a, b)
  }, numeric(1)))
}

## Lineage types, subsets, bootstrap ---------------------------------------------------

# Lineage type of a trajectory (the paper's six types, R/metrics_salehi.R's
# salehi_lineage_map; = the PDX models).
wp2_lineage_type <- function(sample) {
  map <- c(SA1035T = "SA1035", SA1035U = "SA1035", SA532 = "SA532", SA609 = "SA609", SA609UnBU = "SA609",
           SA906a = "p53 k.o", SA906b = "p53 k.o", SA039U = "p53 w.t", SA535_CISPLATIN_CombinedT = "SA535",
           SA535_CISPLATIN_CombinedU = "SA535", SA000 = "SA609", SA609R2 = "SA609",
           SA535_CISPLATIN_CombinedH = "SA535", SA001 = "SA609", SA609H2 = "SA609", SA609H1 = "SA609",
           SA609R2b = "SA609", SA609TIIDT = "SA609")
  unname(map[sample])
}

# The non-overlapping subset (fixed before any score): per sub-line (the
# data set name, e.g. SA609R2), the eligible trajectory with the most
# passages; ties by the earliest first passage, then by id. `eligible` says
# which trajectories have a row of the target.
wp2_nonoverlap <- function(tr, eligible) {
  x <- tr[eligible, , drop = FALSE]
  if (!nrow(x)) return(character(0))
  x <- x[order(x$sample, -x$passages, x$start_passage, x$traj), , drop = FALSE]
  x$traj[!duplicated(x$sample)]
}

# 95% percentile interval of a statistic under a bootstrap over clusters
# (whole lineage types resampled; 4000 draws, seed 1, as the horizon test).
wp2_boot <- function(d, statistic, cluster = "type", draws = 4000L, seed = 1L) {
  g <- split(seq_len(nrow(d)), d[[cluster]])
  if (length(g) < 2L) return(c(NA_real_, NA_real_))
  set.seed(seed)
  v <- vapply(seq_len(draws), function(i) {
    statistic(d[unlist(g[sample.int(length(g), replace = TRUE)], use.names = FALSE), , drop = FALSE])
  }, numeric(1))
  stats::quantile(v, c(0.025, 0.975), na.rm = TRUE, names = FALSE)
}

# Median of the lineage-type medians (Fig. 2c's statistic).
wp2_median_of_medians <- function(v, type) stats::median(tapply(v, type, stats::median, na.rm = TRUE), na.rm = TRUE)

wp2_save_atomic <- function(object, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  tmp <- file.path(dirname(path), paste0(".", basename(path), ".", Sys.getpid(), ".tmp"))
  saveRDS(object, tmp)
  if (!file.rename(tmp, path)) stop("Could not write ", path)
  invisible(path)
}

wp2_write_tsv <- function(d, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  utils::write.table(d, path, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  invisible(path)
}

wp2_peak_mb <- function() {
  if (!file.exists("/proc/self/status")) return(NA_real_)
  v <- grep("^VmHWM:", readLines("/proc/self/status"), value = TRUE)
  if (!length(v)) NA_real_ else as.numeric(gsub("[^0-9]", "", v)) / 1024
}
