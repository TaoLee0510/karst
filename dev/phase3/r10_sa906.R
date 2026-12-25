#!/usr/bin/env Rscript
# R10, WGD part, W3 (dev/phase3/r10_spec.md; reported for information only,
# the WGD part being 不可评估 after the ABM admissibility rule failed):
# SA906a "ends" trajectories whose last passage holds >= 20% cells of mean
# copy number >= 3 and that have descendants; minobs 10; base against the WGD
# fit at omega 1e-4 and 1e-3; forecasts and ll_fc_e2 per descendant as
# validation/sparse_joint/salehi_horizon/forecast_score.R (depth <= 4).
#   Rscript dev/phase3/r10_sa906.R tasks
#   Rscript dev/phase3/r10_sa906.R TASK_FILE ID
#   Rscript dev/phase3/r10_sa906.R score
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
for (f in c("config.R", "salehi.R")) source(file.path(dev_repo, "benchmark", "paper", "R", f))
Sys.setenv(BENCH_RESULTS = Sys.getenv("BENCH_RESULTS", file.path(dev_results, "phase3", "r10", "bench_unused")))
paths <- bench_paths()
out <- file.path(dev_results, "phase3", "r10", "w3")
meta <- utils::read.csv(paths$salehi_meta, stringsAsFactors = FALSE)
lineages <- readRDS(paths$salehi_lineages)
inputs <- sub("\\.Rds$", "", list.files(paths$salehi_inputs, pattern = "\\.Rds$"))
p4_share <- function(x) {
  k <- do.call(rbind, lapply(strsplit(rownames(x), ".", fixed = TRUE), as.numeric))
  sum(x[rowMeans(k) >= 3, ncol(x)]) / sum(x[, ncol(x)])
}
descendants <- function(parent) {
  out <- list(); frontier <- parent
  for (depth in 1:4) {
    frontier <- meta$uid[!is.na(meta$parent) & meta$parent %in% frontier]
    if (!length(frontier)) break
    out[[depth]] <- data.frame(uid = frontier, depth = depth)
  }
  if (length(out)) do.call(rbind, out) else NULL
}

if (identical(commandArgs(TRUE)[[1]], "tasks")) {
  ids <- inputs[startsWith(inputs, "SA906a_")]
  keep <- vapply(ids, function(id) {
    yi <- salehi_input(id, ends = TRUE, paths)
    p4_share(as.matrix(yi$x)) >= 0.2 && !is.null(descendants(utils::tail(lineages[[id]]$ids, 1)))
  }, logical(1))
  ids <- ids[keep]
  tasks <- do.call(rbind, lapply(list(c("base", "karst_base", NA), c("o4", "karst_r10w", 1e-4), c("o3", "karst_r10w", 1e-3)),
                                 function(m) data.frame(id = ids, method = m[1], lib = m[2], omega = as.numeric(m[3]))))
  dir.create(file.path(dev_repo, "dev", "phase3", "tasks"), showWarnings = FALSE)
  for (m in unique(tasks$method)) utils::write.table(tasks[tasks$method == m, ], file.path(dev_repo, "dev", "phase3", "tasks",
                                                     paste0("r10_w3_", m, ".tsv")), sep = "\t", quote = FALSE, row.names = FALSE)
  print(ids); quit(save = "no")
}
if (identical(commandArgs(TRUE)[[1]], "score")) {
  rows <- do.call(rbind, lapply(list.files(out, recursive = TRUE, full.names = TRUE), function(f) {
    r <- readRDS(f); if (!identical(r$status, "ok")) return(NULL); r$rows
  }))
  w <- stats::reshape(rows[c("id", "uid", "method", "ll_fc_e2")], idvar = c("id", "uid"), timevar = "method",
                      direction = "wide")
  for (m in c("o4", "o3")) {
    d <- w[[paste0("ll_fc_e2.", m)]] - w$ll_fc_e2.base
    cat(sprintf("omega %s: paired rows %d, mean difference %.4f (sd %.4f) -> %s\n", m, sum(is.finite(d)),
                mean(d, na.rm = TRUE), stats::sd(d, na.rm = TRUE), if (mean(d, na.rm = TRUE) >= 0) "not lower" else "lower"))
  }
  quit(save = "no")
}
a <- commandArgs(TRUE)
tasks <- utils::read.delim(a[[1]], stringsAsFactors = FALSE)
task <- tasks[as.integer(a[[2]]), , drop = FALSE]
lib <- Sys.getenv("DEV_LIBDIR", file.path(dev_results, "lib", task$lib))
.libPaths(c(lib, .libPaths()))
loadNamespace("karst")
path <- file.path(out, task$method, paste0(task$id, ".rds"))
if (file.exists(path)) quit(save = "no")
yi <- salehi_input(task$id, ends = TRUE, paths)
x <- as.matrix(yi$x); storage.mode(x) <- "double"
times <- as.numeric(colnames(yi$x)) * yi$dt
k_all <- do.call(rbind, lapply(strsplit(rownames(x), ".", fixed = TRUE), as.numeric))
args <- list(x, dt = diff(times), beta = 5e-5, min_cn = 0, max_cn = max(10L, max(k_all) + 1L))
if (!is.na(task$omega)) args$wgd <- task$omega
fit <- tryCatch(suppressWarnings(do.call(karst::fit_sparse_joint, args)), error = function(e) e)
if (inherits(fit, "error")) { dev_save_rds(list(task = task, status = "failed", detail = conditionMessage(fit)), path); quit(save = "no") }
al <- tryCatch(karst::as_alfak(fit, minobs = 10, nboot = 50, n0 = 1e5, nb = 1e7, correct_efflux = TRUE,
                               first_time = times[1]), error = function(e) e)
if (inherits(al, "error")) { dev_save_rds(list(task = task, status = "failed", detail = conditionMessage(al)), path); quit(save = "no") }
lscape <- al$landscape
k <- as.character(lscape$k)
x0 <- stats::setNames(numeric(length(k)), k)
last <- x[rownames(x) %in% k, ncol(x)]
x0[names(last)] <- last
x0 <- x0 / sum(x0)
parent <- utils::tail(lineages[[task$id]]$ids, 1)
desc <- descendants(parent)
tp <- function(uid) as.numeric(sub("X", "", meta$timepoint[match(uid, meta$uid)]))
desc$days <- (tp(desc$uid) - tp(parent)) * 5
s <- bench_settings$forecast_salehi
fc <- lapply(seq_len(s$reps), function(rep) {
  y <- alfakR::predict_evo(lscape = lscape, p = 5e-5, times = seq(0, max(desc$days), by = 1), x0 = x0,
                           prediction_type = "ABM", abm_pop_size = s$abm_pop_size, abm_delta_t = s$abm_delta_t,
                           abm_max_pop = 1e7, abm_record_interval = s$abm_record_interval,
                           abm_culling_survival = s$abm_culling_survival, abm_seed = rep)
  m <- as.matrix(y[, -1, drop = FALSE]); m <- m[, match(k, colnames(m)), drop = FALSE]; m[is.na(m)] <- 0
  list(time = y$time, m = m)
})
counts_of <- function(uid) {
  stem <- paste(meta$datasetname[match(uid, meta$uid)], meta$timepoint[match(uid, meta$uid)], sep = "_")
  hit <- inputs[startsWith(inputs, paste0(stem, "_l_"))]
  if (!length(hit)) return(NULL)
  xx <- readRDS(file.path(paths$salehi_inputs, paste0(hit[[1]], ".Rds")))$x
  v <- stats::setNames(xx[, ncol(xx)], rownames(xx)); v[v > 0]
}
loglik <- function(yv, q, eps) sum(yv * log((1 - eps) * q + eps / length(q))) / sum(yv)
rows <- do.call(rbind, lapply(seq_len(nrow(desc)), function(i) {
  y <- counts_of(desc$uid[i]); if (is.null(y)) return(NULL)
  yl <- stats::setNames(numeric(length(k)), k); inl <- names(y)[names(y) %in% k]; yl[inl] <- y[inl]
  if (sum(yl) <= 0) return(NULL)
  f <- Reduce(`+`, lapply(fc, function(z) z$m[which.min(abs(z$time - desc$days[i])), ])) / length(fc); f <- f / sum(f)
  data.frame(id = task$id, uid = desc$uid[i], method = task$method, days = desc$days[i],
             ll_fc_e2 = loglik(yl, f, 1e-2), ll_p0_e2 = loglik(yl, x0, 1e-2))
}))
dev_save_rds(list(task = task, status = "ok", rows = rows), path)
