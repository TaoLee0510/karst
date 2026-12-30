# L4: one fixed-rate fit and paired forecasts on the original Study B list E.
# Arguments: SOURCE INPUT DESIGN HALF TRUE_BETA MULTIPLE [OUTPUT_ROOT]
# For Salehi, DESIGN is the frozen map filename and TRUE_BETA is NA.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) %in% c(6L, 7L))
home <- Sys.getenv("ROUND_HOME")
rc <- Sys.getenv("RC_HOME")
Sys.setenv(RC_UPSTREAM = Sys.getenv("RC_FROZEN"))
study <- file.path(rc, "Code", "patch", "forecast_rate")
for (file in c("common.R", "engine.R", "fr.R")) source(file.path(study, "R", file))
source(file.path(rc, "Code", "patch", "rc_paths.R"))
source(rc_abm_R)
source(file.path(home, "lib", "methods.R"))
k <- od_karst(use_package = TRUE)

dataset <- args[[1L]]
id <- args[[2L]]
design <- args[[3L]]
half <- args[[4L]]
true_beta <- if (dataset == "salehi") NA_real_ else as.numeric(args[[5L]])
multiple <- as.numeric(args[[6L]])
stopifnot(dataset %in% c("abm", "misseg", "salehi"), multiple %in% c(0.5, 0.25))
default_beta <- 5e-5
rate <- default_beta * multiple
label <- if (multiple == 0.5) "x1_2" else "x1_4"
out <- if (length(args) == 7L) args[[7L]] else file.path(home, "scores", "wp5", "forecast_rate_low", "rows")
output <- file.path(out, dataset, label, paste0(id, "__", design, ".rds"))
if (file.exists(output)) quit(save = "no")
started <- proc.time()[["elapsed"]]
meta <- list(source = dataset, input = id, design = design, half = half, true_beta = true_beta, multiple = multiple,
             beta = rate, karst = as.character(utils::packageVersion("karst")))
finish <- function(status, ...) {
  seconds <- proc.time()[["elapsed"]] - started
  rv_save_atomic(c(meta, list(status = status, seconds = seconds, peak_mb = rv_peak_mb()), list(...)), output)
  cat(sprintf("L4 %s %s %s %s: %s in %.2f s (peak %.1f MB)\n", dataset, id, design, label, status, seconds, rv_peak_mb()))
  quit(save = "no")
}
read_base <- function(path) {
  if (!file.exists(path)) finish("no default-rate fit")
  fit <- readRDS(path)
  stopifnot(inherits(fit, "karst_sparse_joint_fit"), fit$data$beta == default_beta)
  fit
}
positive <- function(v) v[v > 0]

if (dataset == "salehi") {
  baseline <- read_base(file.path(rc_round, "fits", "salehi", id, "ends", "karst", "minobs_10", "karst_fit.Rds"))
  map <- readRDS(file.path(rc_shared_parent, "maps", design))
  stopifnot(identical(map$window, id))
  input_dir <- file.path(rc_paper_data, "processed", "salehi", "alfak_inputs")
  y <- readRDS(file.path(input_dir, paste0(id, ".Rds")))
  time <- as.numeric(colnames(y$x)) * y$dt
  train <- as.matrix(y$x[, c(1L, ncol(y$x)), drop = FALSE])
  dt <- diff(range(time))
  parent <- map$parent_counts
  start <- map$allocated
  horizon <- map$day
  support <- map$keys
  pairs <- utils::read.delim(file.path(rc_shared_parent, "daughter_angles.tsv"), stringsAsFactors = FALSE)
  pairs <- pairs[pairs$window == id, ]
  metadata <- utils::read.csv(file.path(rc_paper_data, "raw", "salehi", "metadata.csv"))
  inputs <- list.files(input_dir, pattern = "[.]Rds$")
  daughters <- lapply(pairs$daughter_uid, function(uid) {
    j <- match(uid, metadata$uid)
    stem <- paste(metadata$datasetname[j], metadata$timepoint[j], "l", sep = "_")
    hit <- inputs[startsWith(inputs, paste0(stem, "_"))]
    if (!length(hit)) stop("no frozen daughter count table for ", uid)
    counts <- readRDS(file.path(input_dir, hit[1L]))$x
    positive(stats::setNames(as.numeric(counts[, ncol(counts)]), rownames(counts)))
  })
  names(daughters) <- pairs$daughter
} else {
  path <- if (dataset == "abm") file.path(rc_fig2d_truth, "step2") else file.path(rc_fig2d_misseg, "beta_fixed")
  baseline <- read_base(file.path(path, "fits", dataset, id, design, "karst", "minobs_10", "karst_fit.Rds"))
  raw_dir <- file.path(rc_paper_data, "raw", if (dataset == "abm") "ABM" else "ABM_varyMisseg")
  sim <- readRDS(file.path(raw_dir, paste0(id, ".Rds")))
  full <- as.matrix(sim$abm_output$x)
  time <- as.numeric(colnames(full))
  window <- c(w2_ends = 2L, w4_ends = 4L, w8_ends = 8L)[[design]]
  tt <- abm_window_times(time, window, TRUE, 120)
  cells <- utils::read.delim(file.path(rc_fig2d_truth, "salehi_cells.tsv"))$cells
  train <- as.matrix(abm_subsample_x(sim$abm_output$x, id, cells))[, match(tt, time), drop = FALSE]
  train <- train[rowSums(train) > 0, , drop = FALSE]
  dt <- diff(tt)
  parent <- start <- positive(train[, 2L])
  t2 <- time[time > tt[2L]][2L]
  horizon <- t2 - tt[2L]
  observed <- k$format_karyotypes(k$parse_karyotypes(rownames(train)))
  support <- fr_list_e(observed)
  daughter <- positive(stats::setNames(as.numeric(full[, time == t2]), rownames(full)))
  daughter <- tapply(daughter, k$format_karyotypes(k$parse_karyotypes(names(daughter))), sum)
  daughters <- list(second_after_parent = stats::setNames(as.numeric(daughter), names(daughter)))
}
train <- train[rowSums(train) > 0, , drop = FALSE]
actual <- baseline$data$counts
repro_counts <- setequal(rownames(train), rownames(actual)) &&
  isTRUE(all.equal(unname(train[rownames(actual), , drop = FALSE]), unname(actual))) &&
  isTRUE(all.equal(as.numeric(dt), as.numeric(baseline$data$dt)))
if (!repro_counts) finish("default-rate fit input mismatch", reproduced_counts = FALSE)
stopifnot(length(horizon) == 1L, is.finite(horizon), horizon > 0, length(daughters) > 0L)

eng <- engine_build(support)
n0 <- stats::setNames(numeric(length(support)), support)
n0[match(names(start), support)] <- start
division <- function(fit) {
  p <- k$predict.karst_sparse_joint_fit(fit, support)
  p$fitness_mean / (2 * k$sparse_joint_self_probability(eng$cn, fit$data$beta) - 1)
}
at_default <- division(baseline)
if (dataset == "salehi") {
  reproduce <- max(abs(at_default / map$karst_native - 1))
  if (!is.finite(reproduce) || reproduce > 1e-6) finish("default-rate map check failed", reproduce_max_rel = reproduce)
}

fit_started <- proc.time()[["elapsed"]]
refit <- tryCatch(karst::fit_sparse_joint(train, dt = dt, beta = rate, min_cn = baseline$settings$min_cn,
                                         max_cn = baseline$settings$max_cn), error = identity)
fit_seconds <- proc.time()[["elapsed"]] - fit_started
run <- function(map) engine_run(eng, n0, map, rate, dt = 0.1, steps = as.integer(round(horizon * 10)))[, 1L]
fc <- list(forecast_only = run(at_default))
if (!inherits(refit, "error")) fc$fit_and_forecast <- run(division(refit))
distance <- function(labels) {
  if (dataset == "salehi") return(od_distance(k, dom, labels))
  result <- numeric(length(labels))
  outside <- !labels %in% baseline$summary$karyotype
  if (any(outside)) result[outside] <- k$sparse_joint_major_distance(od_parse(labels[outside]), baseline$trend$major)
  result
}
if (dataset == "salehi") dom <- od_domain(k, train)
dist_e <- distance(support)
rows <- do.call(rbind, lapply(seq_along(daughters), function(i) {
  cbind(daughter = names(daughters)[i], lineage = if (dataset == "salehi") pairs$lineage[i] else NA_character_,
        fr_score(fc, parent, daughters[[i]], rownames(train), dist_e, distance), stringsAsFactors = FALSE)
}))
finish(if (inherits(refit, "error")) "low-rate fit failed" else "ok", rows = rows, horizon = horizon,
       fit_seconds = fit_seconds, support_size = length(support), reproduced_counts = repro_counts,
       reproduce_max_rel = if (dataset == "salehi") reproduce else NA_real_,
       fit_error = if (inherits(refit, "error")) conditionMessage(refit) else NA_character_)
