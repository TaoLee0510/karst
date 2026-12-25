#!/usr/bin/env Rscript
# Report only (user's question, 2026-11-21): where KARST's fitness on the extended
# list E comes from, by karyotype and by the cells of the later passages (the
# descendants within 60 days, as extend_forecast.R): the posterior inside the
# model domain, the common level of observed karyotypes left out of the domain,
# or the trend. Reads the 6ae2a24 round's KARST fits read only.
#   Rscript dev/realdata/extend/extend_sources.R TASK_FILE ID   (column: mode = all)
# Output: DEV_RESULTS/realdata/extend/sources.rds
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "realdata", "R", "realdata.R"))
rd_load_karst()
root <- file.path(dev_results, "realdata", "extend")
sa <- readRDS(file.path(dev_results, "realdata", "A", "salehi.rds"))
clone <- Sys.getenv("KARST_CLONE", "/share/lab_crd/taoli/Project/karst")
old <- setwd(file.path(dev_repo, "benchmark", "paper"))
Sys.setenv(BENCH_RESULTS = file.path(root, "bench_unused"))
for (f in list.files("R", full.names = TRUE)) source(f)
paths <- bench_paths()
setwd(old)
meta <- utils::read.csv(paths$salehi_meta, stringsAsFactors = FALSE)
lineages <- readRDS(paths$salehi_lineages)
inputs <- list.files(paths$salehi_inputs)
canon <- function(v) karst:::format_karyotypes(karst:::parse_karyotypes(v))
tp <- function(uid) as.numeric(sub("X", "", meta$timepoint[match(uid, meta$uid)]))
counts_of <- function(uid) {
  stem <- paste(meta$datasetname[match(uid, meta$uid)], meta$timepoint[match(uid, meta$uid)], sep = "_")
  hit <- inputs[startsWith(inputs, paste0(stem, "_l_"))]
  if (!length(hit)) return(NULL)
  x <- readRDS(file.path(paths$salehi_inputs, hit[[1]]))$x
  v <- stats::setNames(x[, ncol(x)], canon(rownames(x)))
  v <- v[v > 0]
  tapply(v, names(v), sum)
}
ids <- sub("[.]rds$", "", list.files(file.path(root, "fitness", "karst"), pattern = "[.]rds$"))
one <- function(id) {
  fz <- readRDS(file.path(root, "fitness", "karst", paste0(id, ".rds")))
  if (!identical(fz$status, "ok")) return(NULL)
  dir <- file.path(clone, "benchmark", "paper", "results_6ae2a24", "fits", "salehi", id, "ends", "karst", "minobs_10")
  fit <- readRDS(file.path(dir, "karst_fit.Rds"))
  lst <- readRDS(file.path(root, "lists", "two_step", paste0(id, ".rds")))
  E <- lst$E
  dom <- E %in% fit$summary$karyotype
  lvl <- !dom & E %in% fit$dropped & !is.null(fit$trend$observed_level)
  src <- ifelse(dom, "domain", ifelse(lvl, "observed_level", "trend"))
  # check against predict() on a sample
  s <- unique(c(which(dom)[seq_len(min(200, sum(dom)))], which(lvl)[seq_len(min(200, sum(lvl)))], seq_len(min(2000, length(E)))))
  pr <- stats::predict(fit, E[s])
  check <- all(pr$in_domain == dom[s])
  # cells of the later passages (descendants within 60 days)
  li <- lineages[[id]]; parent <- utils::tail(li$ids, 1)
  days_per_p <- ifelse(meta$PDX_id[match(parent, meta$uid)] %in% c("SA906", "SA039"), 5, 15)
  desc <- list(); frontier <- parent
  for (depth in 1:4) {
    frontier <- meta$uid[!is.na(meta$parent) & meta$parent %in% frontier]
    if (!length(frontier)) break
    desc[[depth]] <- data.frame(uid = frontier, depth = depth)
  }
  cells <- c(domain = 0, observed_level = 0, trend = 0, outside_E = 0); n_desc <- 0L
  if (length(desc)) {
    desc <- do.call(rbind, desc); desc$days <- (tp(desc$uid) - tp(parent)) * days_per_p; desc <- desc[desc$days <= 60, ]
    for (u in desc$uid) {
      v <- counts_of(u); if (is.null(v)) next
      n_desc <- n_desc + 1L
      j <- match(names(v), E)
      cells[["outside_E"]] <- cells[["outside_E"]] + sum(v[is.na(j)])
      for (k in c("domain", "observed_level", "trend")) cells[[k]] <- cells[[k]] + sum(v[!is.na(j)][src[j[!is.na(j)]] == k])
    }
  }
  kt <- table(factor(src, c("domain", "observed_level", "trend")), factor(ifelse(lst$in_original, "original", "new"), c("original", "new")))
  data.frame(id = id, line = sa$line[match(id, sa$id)], n_E = length(E), n_domain_fit = nrow(fit$summary),
             coverage_min = min(fit$diagnostics$domain_coverage$fraction),
             k_domain_orig = kt["domain", "original"], k_level_orig = kt["observed_level", "original"], k_trend_orig = kt["trend", "original"],
             k_domain_new = kt["domain", "new"], k_level_new = kt["observed_level", "new"], k_trend_new = kt["trend", "new"],
             cells_domain = cells[["domain"]], cells_level = cells[["observed_level"]], cells_trend = cells[["trend"]],
             cells_outside = cells[["outside_E"]], descendants = n_desc, check = check, stringsAsFactors = FALSE)
}
rows <- parallel::mclapply(ids, function(id) tryCatch(one(id), error = function(e) e), mc.cores = 8L, mc.preschedule = FALSE)
bad <- vapply(rows, inherits, logical(1), "error")
if (any(bad)) stop(sum(bad), " errors, first: ", conditionMessage(rows[[which(bad)[1]]]))
res <- do.call(rbind, rows)
dev_save_rds(res, file.path(root, "sources.rds"))
cat("trajectories", nrow(res), " predict check failures", sum(!res$check), "\n")
