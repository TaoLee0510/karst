#!/usr/bin/env Rscript
# Task tables of phase B (dev/realdata/PLAN.md), from the phase-A tables.
#   Rscript dev/realdata/B/make_tasks.R   (writes dev/realdata/tasks/b_*.tsv)
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
source(file.path(dev_repo, "dev", "realdata", "R", "realdata.R"))
a <- readRDS(file.path(rd_results, "A", "numbat.rds"))$datasets
salehi <- readRDS(file.path(rd_results, "A", "salehi.rds"))
task_dir <- file.path(dev_repo, "dev", "realdata", "tasks")
write_tasks <- function(x, name) {
  utils::write.table(x, file.path(task_dir, name), sep = "\t", quote = FALSE, row.names = FALSE)
  cat(name, nrow(x), "\n")
}
ok <- a[a$status == "ok", ]
numbat_variants <- c("rate1", "rate2", "rate3", "beta_q", "beta_4", "free", "delivered")
numbat <- expand.grid(variant = numbat_variants, i = seq_len(nrow(ok)), stringsAsFactors = FALSE)
numbat <- data.frame(kind = "numbat", cancer = ok$cancer[numbat$i], sample = ok$sample[numbat$i], variant = numbat$variant,
                     stringsAsFactors = FALSE)
split <- ok[ok$cells_first >= 200 & ok$cells_last >= 200, ]
numbat <- rbind(numbat, data.frame(kind = "numbat", cancer = rep(split$cancer, each = 2), sample = rep(split$sample, each = 2),
                                   variant = rep(c("half1", "half2"), nrow(split)), stringsAsFactors = FALSE))
write_tasks(numbat, "b_numbat.tsv")
loo <- ok[ok$cancer %in% c("GBM", "Ovarian", "HNSC"), ]
write_tasks(data.frame(kind = "loo", cancer = loo$cancer, sample = loo$sample, variant = "cohort", stringsAsFactors = FALSE),
            "b_loo.tsv")
sv <- expand.grid(variant = c("default", "beta_q", "beta_4", "free"), id = salehi$id, stringsAsFactors = FALSE)
sal <- data.frame(kind = "salehi", cancer = "salehi", sample = sv$id, variant = sv$variant, stringsAsFactors = FALSE)
ss <- salehi$id[salehi$cells_first >= 200 & salehi$cells_last >= 200]
sal <- rbind(sal, data.frame(kind = "salehi", cancer = "salehi", sample = rep(ss, each = 2),
                             variant = rep(c("half1", "half2"), length(ss)), stringsAsFactors = FALSE))
write_tasks(sal, "b_salehi.tsv")
# horizon test (forecast_score.R) and prediction intervals: the default fits
root <- file.path(rd_results, "salehi", "fits", "salehi")
horizon <- expand.grid(id = salehi$id[salehi$descendants > 0], minobs = c(5, 10, 20), stringsAsFactors = FALSE)
horizon <- data.frame(id = horizon$id, method = "karst", minobs = horizon$minobs, design = "ends", root = root,
                      support_roots = root, pm = 5e-5, nb = 1e7, stringsAsFactors = FALSE)
write_tasks(horizon, "b_horizon.tsv")
write_tasks(horizon[horizon$minobs == 5, ], "b_ppi.tsv")
