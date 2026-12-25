#!/usr/bin/env Rscript
# X0 check of dev/realdata/extend/PLAN.md: the re-run alfak landscapes against
# the paper benchmark's (results_cd342db/fits/salehi/<id>/ends/alfak, a link to
# the alfak2-era results). The list k must be identical (stop rule); the mean
# is reported (no seed in the original runs).
#   Rscript dev/realdata/extend/x0_check.R TASK_FILE 1
# Output: DEV_RESULTS/realdata/extend/x0_check.rds
source(file.path(Sys.getenv("DEV_REPO", getwd()), "dev", "R", "common.R"))
ids <- utils::read.delim(file.path(dev_repo, "dev", "realdata", "extend", "tasks", "alfak.tsv"), stringsAsFactors = FALSE)$id
old_root <- file.path(Sys.getenv("KARST_CLONE", "/share/lab_crd/taoli/Project/karst"), "benchmark", "paper",
                      "results_cd342db", "fits", "salehi")
new_root <- file.path(dev_results, "realdata", "extend", "alfak")
rows <- lapply(ids, function(id) {
  a <- file.path(old_root, id, "ends", "alfak", "minobs_10")
  b <- file.path(new_root, id, "minobs_10")
  st <- function(d) if (file.exists(file.path(d, "run.Rds"))) readRDS(file.path(d, "run.Rds"))$status else "missing"
  sa <- st(a); sb <- st(b)
  out <- data.frame(id = id, old_status = sa, new_status = sb, same_k = NA, n_k = NA, cor_mean = NA,
                    max_abs_diff = NA, sd_mean = NA, has_krig = file.exists(file.path(b, "landscape_data.Rds")),
                    new_seconds = if (sb != "missing") readRDS(file.path(b, "run.Rds"))$seconds else NA,
                    stringsAsFactors = FALSE)
  if (sa == "ok" && sb == "ok") {
    la <- readRDS(file.path(a, "landscape.Rds")); lb <- readRDS(file.path(b, "landscape.Rds"))
    out$same_k <- identical(sort(la$k), sort(lb$k))
    out$n_k <- nrow(lb)
    m <- match(la$k, lb$k)
    if (!anyNA(m)) {
      out$cor_mean <- stats::cor(la$mean, lb$mean[m])
      out$max_abs_diff <- max(abs(la$mean - lb$mean[m]))
      out$sd_mean <- stats::sd(la$mean)
    }
  }
  out
})
res <- do.call(rbind, rows)
print(table(old = res$old_status, new = res$new_status))
cat("same list where both ok:", sum(res$same_k, na.rm = TRUE), "of", sum(!is.na(res$same_k)), "\n")
print(summary(res[c("cor_mean", "max_abs_diff", "sd_mean", "new_seconds")]))
dev_save_rds(res, file.path(dev_results, "realdata", "extend", "x0_check.rds"))
