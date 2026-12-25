#!/usr/bin/env Rscript
# B2(b) of dev/realdata/PLAN.md: 95% prediction intervals of the frequencies
# at later passages (up to 60 days), minobs 5. Fitness is drawn 20 times,
# independently per karyotype, from the landscape's mean and sd; each draw is
# run forward with alfakR::predict_evo (ODE) from the last passage, and the
# later passage's depth (its cells in the landscape) is drawn multinomially
# 10 times per draw. Descendants as in forecast_score.R.
#   Rscript dev/realdata/B/ppi_task.R TASK_FILE TASK_ID
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "realdata", "R", "realdata.R"))
args <- commandArgs(TRUE)
task <- dev_task_row(args[[1]], args[[2]])
rd_load_karst()
out <- file.path(rd_results, "B", "ppi", paste0(task$id, ".rds"))
if (file.exists(out)) quit(save = "no")
setwd(file.path(dev_repo, "benchmark", "paper"))
Sys.setenv(BENCH_RESULTS = file.path(rd_results, "salehi"))
for (f in list.files("R", full.names = TRUE)) source(f)
paths <- bench_paths()
fit_dir <- file.path(task$root, task$id, "ends", "karst", paste0("minobs_", task$minobs))
done <- function(status, rows = NULL) { dev_save_rds(list(task = task, status = status, rows = rows), out); quit(save = "no") }
run <- file.path(fit_dir, "run.Rds")
if (!file.exists(run) || !identical(readRDS(run)$status, "ok")) done("no fit")
meta <- utils::read.csv(paths$salehi_meta, stringsAsFactors = FALSE)
lineages <- readRDS(paths$salehi_lineages)
inputs <- list.files(paths$salehi_inputs)
parent <- utils::tail(lineages[[task$id]]$ids, 1)
tp <- function(uid) as.numeric(sub("X", "", meta$timepoint[match(uid, meta$uid)]))
days_per_p <- ifelse(meta$PDX_id[match(parent, meta$uid)] %in% c("SA906", "SA039"), 5, 15)
desc <- list(); frontier <- parent
for (depth in 1:4) {
  frontier <- meta$uid[!is.na(meta$parent) & meta$parent %in% frontier]
  if (!length(frontier)) break
  desc[[depth]] <- data.frame(uid = frontier, depth = depth, stringsAsFactors = FALSE)
}
if (!length(desc)) done("no descendants")
desc <- do.call(rbind, desc)
desc$days <- (tp(desc$uid) - tp(parent)) * days_per_p
desc <- desc[desc$days <= 60, ]
if (!nrow(desc)) done("no descendants within 60 days")
counts_of <- function(uid) {
  stem <- paste(meta$datasetname[match(uid, meta$uid)], meta$timepoint[match(uid, meta$uid)], sep = "_")
  hit <- inputs[startsWith(inputs, paste0(stem, "_l_"))]
  if (!length(hit)) return(NULL)
  x <- readRDS(file.path(paths$salehi_inputs, hit[[1]]))$x
  stats::setNames(x[, ncol(x)], rownames(x))
}
yi <- salehi_input(task$id, ends = TRUE, paths)
lscape <- readRDS(file.path(fit_dir, "landscape.Rds"))
k <- lscape$k
x0 <- stats::setNames(numeric(length(k)), k)
last <- yi$x[rownames(yi$x) %in% k, ncol(yi$x)]
x0[names(last)] <- last
if (sum(x0) <= 0) done("parent outside landscape")
x0 <- x0 / sum(x0)
horizon <- max(desc$days)
set.seed(rd_seed(task$id))
started <- proc.time()[["elapsed"]]
draws <- lapply(1:20, function(d) {
  l <- lscape
  l$mean <- stats::rnorm(nrow(l), l$mean, pmax(l$sd, 0))
  y <- alfakR::predict_evo(lscape = l, p = task$pm, times = seq(0, horizon, by = 1), x0 = x0, prediction_type = "ODE")
  m <- as.matrix(y[, -1, drop = FALSE])
  m <- m[, match(k, colnames(m)), drop = FALSE]
  m[is.na(m)] <- 0
  list(time = y$time, m = m)
})
rows <- lapply(seq_len(nrow(desc)), function(i) {
  y <- counts_of(desc$uid[i])
  if (is.null(y)) return(NULL)
  yl <- stats::setNames(numeric(length(k)), k)
  inl <- intersect(names(y), k)
  yl[inl] <- y[inl]
  n <- sum(yl)
  if (n <= 0) return(NULL)
  sims <- do.call(cbind, lapply(draws, function(d) {
    f <- d$m[which.min(abs(d$time - desc$days[i])), ]
    f <- pmax(f, 0); f <- f / sum(f)
    stats::rmultinom(10, n, f) / n
  }))
  centre <- rowMeans(sims)
  lo <- apply(sims, 1, stats::quantile, 0.025); hi <- apply(sims, 1, stats::quantile, 0.975)
  obs <- yl / n
  use <- yl > 0 | centre >= 1 / n
  data.frame(id = task$id, uid = desc$uid[i], days = desc$days[i], cells = n, coverage = n / sum(y),
             karyotypes = sum(use), covered = mean(obs[use] >= lo[use] & obs[use] <= hi[use]),
             covered_observed = mean((obs >= lo & obs <= hi)[yl > 0]), stringsAsFactors = FALSE)
})
done("ok", do.call(rbind, rows))
