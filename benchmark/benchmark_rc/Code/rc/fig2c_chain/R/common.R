# Shared helpers of the Fig. 2c two-time-point chain (benchmark_rc,
# Code/rc/fig2c_chain). Sourced by every script of the chain:
#   chain_dir <- dirname(dirname(normalizePath(sub("^--file=", "",
#     grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))))
#   source(file.path(chain_dir, "R", "common.R"))
#
# Paths come only from the environment that Code/rc/hpc/rc_job.sh passes into
# the image: RC_HOME, RC_RESULTS, RC_UPSTREAM (default RC_RESULTS) and
# PAPER_DATA (default RC_HOME/Data/rc/paper). Upstream results (A1 round
# 6ae2a24, A4 align_karst) are read from RC_UPSTREAM; everything this chain
# writes goes under RC_RESULTS. Code/ is never written.

if (!exists("rc_task_init", mode = "function") || !exists("rc_guard", mode = "function"))
  stop("the benchmark_rc R profile is not attached: run through rc_container_rscript (Code/rc/hpc/rc_job.sh)",
       call. = FALSE)

f2c_getenv <- function(name, default = NULL) {
  v <- Sys.getenv(name, "")
  if (nzchar(v)) return(v)
  if (is.null(default)) stop(name, " is not set", call. = FALSE)
  default
}

F2C <- local({
  home <- f2c_getenv("RC_HOME")
  results <- f2c_getenv("RC_RESULTS")
  upstream <- f2c_getenv("RC_UPSTREAM", results)
  paper <- f2c_getenv("PAPER_DATA", file.path(home, "Data", "rc", "paper"))
  round_in <- file.path(upstream, "part1_paper", "round_6ae2a24")
  root <- file.path(results, "part1_paper", "round_6ae2a24", "analysis", "fig2c_two_timepoints")
  list(home = home, code = file.path(home, "Code", "rc"), results = results, upstream = upstream,
       paper = paper,
       inputs = file.path(paper, "processed", "salehi", "alfak_inputs"),
       lineages = file.path(paper, "processed", "salehi", "lineages.Rds"),
       meta = file.path(paper, "raw", "salehi", "metadata.csv"),
       round = round_in,
       fits = file.path(round_in, "fits", "salehi"),
       align_fits = file.path(round_in, "align_karst", "fits", "salehi"),
       tables = file.path(round_in, "tables"),
       root = root,
       audit = file.path(root, "audit"),
       aw = file.path(root, "alfak_windows"),
       tasks = file.path(root, "alfak_windows", "tasks"),
       nfp = file.path(root, "native_full_population"),
       sfp = file.path(root, "shared_full_parent"),
       status = file.path(root, "status"),
       c7_dir = file.path(results, "part4_rate_choice", "marginal_pl", "upstream", "outside_rank_salehi_fits"),
       c7_manifest = file.path(results, "part4_rate_choice", "marginal_pl", "upstream", "outside_rank_salehi_fits.tsv"))
})

# The Salehi settings of the paper round (Code/rc/paper/R/config.R,
# bench_settings$salehi / forecast_salehi): used by the ABM steps.
F2C_ABM <- list(pm = 5e-5, pop_size = 1e5, max_pop = 1e7, delta_t = 0.1, culling = 0.01, record_interval = 10L,
                seeds = 1:5)

## Inputs and outputs -----------------------------------------------------------

# Every input must exist and lie under benchmark_rc/Data or Results (rc_guard,
# Code/common/repro.R); a missing input stops the step.
f2c_need <- function(...) {
  p <- file.path(...)
  for (x in p) {
    if (!file.exists(x)) stop("missing input: ", x, call. = FALSE)
    rc_guard(x)
  }
  invisible(p)
}

f2c_tmp <- function(path) file.path(dirname(path), paste0(".", basename(path), ".", Sys.getpid(), ".tmp"))

# Atomic writes: a hidden temporary file in the target folder, then rename
# (list.files() does not list the hidden temporary files).
f2c_save_rds <- function(x, path, compress = TRUE) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  tmp <- f2c_tmp(path)
  saveRDS(x, tmp, compress = compress)
  if (!file.rename(tmp, path)) {
    unlink(tmp)
    stop("could not write ", path, call. = FALSE)
  }
  invisible(path)
}
f2c_write_tsv <- function(x, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  tmp <- f2c_tmp(path)
  utils::write.table(x, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  if (!file.rename(tmp, path)) {
    unlink(tmp)
    stop("could not write ", path, call. = FALSE)
  }
  invisible(path)
}
f2c_read_tsv <- function(path) utils::read.delim(f2c_need(path), stringsAsFactors = FALSE, na.strings = c("", "NA"))

# Step completion: each non-array step writes status/<step>.done.tsv last,
# with the md5 of its table inputs and of its outputs. A rerun skips a
# complete step; it stops if the inputs changed since (stale outputs: remove
# them and the marker to rerun) or if an output was changed or removed.
f2c_marker <- function(step) file.path(F2C$status, paste0(step, ".done.tsv"))
f2c_skip_if_done <- function(step) {
  m <- f2c_marker(step)
  if (!file.exists(m)) return(invisible(FALSE))
  rec <- utils::read.delim(m, stringsAsFactors = FALSE)
  now <- unname(tools::md5sum(rec$path))
  bad <- is.na(now) | now != rec$md5
  if (any(bad & rec$role == "output"))
    stop("step ", step, ": output changed or missing since it completed: ",
         paste(rec$path[bad & rec$role == "output"], collapse = ", "), "; remove ", m, " to rerun", call. = FALSE)
  if (any(bad & rec$role == "input"))
    stop("step ", step, ": input changed since it completed (stale outputs): ",
         paste(rec$path[bad & rec$role == "input"], collapse = ", "),
         "; remove this step's outputs and ", m, " to rerun", call. = FALSE)
  message("step ", step, " is complete (", m, "); nothing to do")
  quit(save = "no", status = 0)
}
f2c_mark_done <- function(step, inputs, outputs) {
  paths <- c(inputs, outputs)
  missing <- paths[!file.exists(paths)]
  if (length(missing)) stop("cannot mark ", step, " complete, missing: ", paste(missing, collapse = ", "), call. = FALSE)
  rec <- data.frame(role = rep(c("input", "output"), c(length(inputs), length(outputs))), path = paths,
                    md5 = unname(tools::md5sum(paths)), stringsAsFactors = FALSE)
  f2c_write_tsv(rec, f2c_marker(step))
}

# An array task's output: skip it when it exists and belongs to this task
# (`same(x)`), stop when it exists but belongs to another (stale output).
f2c_array_done <- function(path, same) {
  if (!file.exists(path)) return(FALSE)
  if (!isTRUE(same(readRDS(path)))) stop("stale output from another task table: ", path, "; remove it to rerun",
                                          call. = FALSE)
  message("output exists: ", path)
  TRUE
}

# The array task row: TASK_FILE ID [RC_OUT] (Code/rc/hpc/rc_job.sh).
f2c_task_row <- function(args, expected_out = NULL) {
  if (length(args) < 2L) stop("usage: Rscript <script> TASK_FILE ID [RC_OUT]", call. = FALSE)
  tab <- f2c_read_tsv(args[[1]])
  id <- as.integer(args[[2]])
  if (is.na(id) || id < 1L || id > nrow(tab)) stop("task id ", args[[2]], " outside 1..", nrow(tab), call. = FALSE)
  if (!is.null(expected_out) && length(args) >= 3L &&
      normalizePath(args[[3]], mustWork = FALSE) != normalizePath(expected_out, mustWork = FALSE))
    stop("RC_OUT ", args[[3]], " is not this step's output folder ", expected_out, call. = FALSE)
  row <- tab[id, , drop = FALSE]
  if ("id" %in% names(row) && row$id != id) stop("task table row ", id, " has id ", row$id, call. = FALSE)
  row
}

f2c_file_sha256 <- function(path) {
  if (requireNamespace("digest", quietly = TRUE)) return(digest::digest(file = path, algo = "sha256"))
  sub(" .*", "", system2("sha256sum", shQuote(path), stdout = TRUE)[[1L]])
}
f2c_hash <- function(x) rc_sha256(paste(x, collapse = "\n"))

## Salehi inputs ------------------------------------------------------------------

# Lineages, metadata and the two-passage edges (parent -> daughter). An edge
# is named after its daughter's passage; the daughter's uid identifies it.
f2c_salehi <- function() {
  lin <- readRDS(f2c_need(F2C$lineages))
  meta <- utils::read.csv(f2c_need(F2C$meta), stringsAsFactors = FALSE)
  f2c_need(F2C$inputs)
  edges <- lin[lengths(lapply(lin, `[[`, "ids")) == 2L]
  edge_uid <- vapply(edges, function(x) as.integer(x$ids[2]), integer(1))
  if (anyDuplicated(edge_uid)) stop("two edges share a daughter uid", call. = FALSE)
  files <- list.files(F2C$inputs)
  counts <- function(name) readRDS(f2c_need(F2C$inputs, paste0(name, ".Rds")))$x
  label <- function(uid) {
    j <- match(uid, meta$uid)
    if (anyNA(j)) stop("uid not in metadata: ", paste(uid[is.na(j)], collapse = ", "), call. = FALSE)
    paste(meta$datasetname[j], meta$timepoint[j])
  }
  # The edge (input file) of a daughter, NA when it has none.
  edge_of <- function(uid) {
    e <- names(edges)[match(uid, edge_uid)]
    ifelse(!is.na(e) & paste0(e, ".Rds") %in% files, e, NA_character_)
  }
  list(lin = lin, meta = meta, edges = edges, edge_uid = edge_uid, files = files, counts = counts,
       label = label, edge_of = edge_of)
}

## Geometry ---------------------------------------------------------------------------

# Frequency-weighted 22-autosome centroid of named counts or frequencies.
f2c_centre <- function(x) {
  if (anyDuplicated(names(x)) || any(!is.finite(x)) || any(x < 0) || sum(x) <= 0)
    stop("invalid distribution for a centroid", call. = FALSE)
  k <- karst:::parse_karyotypes(names(x))
  if (ncol(k) != 22L) stop("karyotypes do not have 22 chromosomes", call. = FALSE)
  drop(crossprod(as.numeric(x) / sum(x), k))
}
f2c_norm <- function(v) sqrt(sum(v * v))
f2c_angle <- function(v, w) {
  if (min(f2c_norm(v), f2c_norm(w)) <= 1e-12) stop("zero-length change vector", call. = FALSE)
  acos(pmin(1, pmax(-1, sum(v * w) / f2c_norm(v) / f2c_norm(w)))) * 180 / pi
}

# Mean endpoint frequencies of the five archived forecast replicates of a
# round fit folder (dense predict_evo() output, scripts of A1) at `day`
# (native_full_population/read_archives_red.R, endpoint()).
f2c_forecast_complete <- function(dir) {
  p <- file.path(dir, "forecast.Rds")
  file.exists(p) && identical(readRDS(p)$status, "ok")
}
f2c_endpoint <- function(dir, day) {
  if (!f2c_forecast_complete(dir)) stop("forecast not complete (forecast.Rds status ok): ", dir, call. = FALSE)
  reps <- lapply(F2C_ABM$seeds, function(r) {
    forecast <- readRDS(f2c_need(dir, "abm_preds", sprintf("rep_%d.Rds", r)))
    if (sum(forecast$time == day) != 1L) stop("day ", day, " not once in ", dir, " rep ", r, call. = FALSE)
    p <- stats::setNames(as.numeric(forecast[forecast$time == day, -1]), names(forecast)[-1])
    if (any(p < 0) || abs(sum(p) - 1) >= 1e-8) stop("replicate frequencies invalid: ", dir, " rep ", r, call. = FALSE)
    p
  })
  if (!all(vapply(reps, function(p) identical(names(p), names(reps[[1]])), logical(1))))
    stop("replicates list different karyotypes: ", dir, call. = FALSE)
  mean_freq <- Reduce(`+`, reps) / length(reps)
  mean_freq[mean_freq > 0]
}

## Reference curves of Fig. 2c ----------------------------------------------------------

# The method-independent curves of the Fig. 2c panels, from this round's
# tables/salehi_reference.Rds (collect_salehi.R): forked sister passages
# (step curve), unrelated lineages (percentiles), and random directions in 22
# dimensions (percentiles). Ver10 took the last from 1e5 draws of
# acos(2 B - 1), B ~ Beta(21/2, 21/2); here its exact quantiles (no draws).
f2c_reference_curves <- function() {
  refs <- readRDS(f2c_need(F2C$tables, "salehi_reference.Rds"))
  p <- seq(0, 1, 0.01)
  a <- 21 / 2
  forked <- sort(refs$sisters$value[refs$sisters$metric == "angle"])
  unrelated <- refs$unrelated$angle
  if (!length(forked) || !length(unrelated)) stop("salehi_reference.Rds has no reference angles", call. = FALSE)
  # rounded to 0.1 degree, as Ver10's reference curves
  lapply(list(forked = forked, unrelated = stats::quantile(unrelated, p, names = FALSE),
              theoretical = acos(2 * stats::qbeta(1 - p, a, a) - 1) * 180 / pi), round, 1)
}

# Plot helpers shared by the three figures (PDF and PNG through ggsave).
f2c_curve <- function(v, label, panel, step = TRUE) {
  v <- sort(v)
  if (step) {
    y <- seq(0, 1, length.out = length(v) + 1L)
    data.frame(angle = c(0, rep(v, each = 2), 180), fraction = rep(y, each = 2), series = label, panel = panel)
  } else {
    data.frame(angle = v, fraction = seq(0, 1, length.out = length(v)), series = label, panel = panel)
  }
}
f2c_save_plot <- function(g, stem, width, height) {
  dir.create(dirname(stem), recursive = TRUE, showWarnings = FALSE)
  for (ext in c("pdf", "png")) {
    tmp <- file.path(dirname(stem), paste0(".", basename(stem), ".", Sys.getpid(), ".tmp.", ext))
    if (ext == "pdf") ggplot2::ggsave(tmp, g, width = width, height = height, units = "in", bg = "white")
    else ggplot2::ggsave(tmp, g, width = width, height = height, units = "in", dpi = 175, bg = "white")
    if (!file.rename(tmp, paste0(stem, ".", ext))) stop("could not write ", stem, ".", ext, call. = FALSE)
  }
  paste0(stem, c(".pdf", ".png"))
}
